// Gib Rush | Place packs on entry or once the original walker is activated.
// No runtime calls to monster_* constructors. Those functions precache assets,
// which is illegal after loading. Copy only the already initialized combat data.

// Run placement on a dedicated think tick, never inline in damage or
// trigger code. A nested findradius would corrupt splash traversal.
void() FoundTarget;
void(entity p) GR_SpawnQuip;
void(vector org) spawn_tfog;
.entity gr_ticket;
.float gr_seed_health, gr_packed, gr_source;
float gr_placed, gr_packs_pending, intermission_running;
.float gr_full_health, gr_is_backup, gr_needed, gr_retry;
.string gr_kind, gr_mesh;
entity gr_start, gr_player;

// Standard NetQuake reliable stat update, also used by QuakeSpasm.
float GR_SVC_UPDATESTAT = 3;
float GR_STAT_TOTALMONSTERS = 12;

float() GR_NearItem =
{
	local entity item;

	item = findradius(self.origin, self.size_x * 0.75 + 32);
	while (item)
	{
		if (item.flags & FL_ITEM)
			return TRUE;
		item = item.chain;
	}
	return FALSE;
};

float(entity actor, string kind) GR_InTrigger =
{
	local entity t;

	t = find(world, classname, kind);
	while (t)
	{
		if (actor.absmin_x <= t.absmax_x && actor.absmax_x >= t.absmin_x &&
		    actor.absmin_y <= t.absmax_y && actor.absmax_y >= t.absmin_y &&
		    actor.absmin_z <= t.absmax_z && actor.absmax_z >= t.absmin_z)
			return TRUE;
		t = find(t, classname, kind);
	}
	return FALSE;
};

// self is a fresh edict with the original monster's exact bounding box.
// droptofloor sweeps that hull against the BSP and living actors without
// touching triggers. Never walk a probe through a trigger or push a pile apart.
float(entity source, vector pos, entity start) GR_TryFloor =
{
	if (gr_start && vlen(pos - gr_start.origin) < GR_START_CLEARANCE)
		return FALSE;
	if (start && vlen(pos - start.origin) < GR_START_CLEARANCE)
		return FALSE;
	traceline(source.origin, pos, TRUE, source);
	if (trace_startsolid || trace_fraction < 1)
		return FALSE;

	// Check support halfway to distant candidates. Avoid placing a pack
	// across a pit just because a ray at chest height could cross it.
	if (vlen(pos - source.origin) > 96)
	{
		traceline((pos + source.origin) * 0.5, (pos + source.origin) * 0.5 - '0 0 48', TRUE, source);
		if (trace_startsolid || trace_fraction == 1 || trace_ent != world ||
		    trace_inwater || trace_plane_normal_z < 0.7)
			return FALSE;
	}

	// Try from step height, then from just above the floor in low rooms.
	setorigin(self, pos + '0 0 18');
	if (!droptofloor())
	{
		setorigin(self, pos + '0 0 1');
		if (!droptofloor())
			return FALSE;
	}
	if (self.groundentity != world || fabs(self.origin_z - source.origin_z) > 18)
		return FALSE;
	if (!checkbottom(self))
		return FALSE;
	if (pointcontents(self.origin) != CONTENT_EMPTY ||
	    pointcontents(self.origin + '0 0 -22') != CONTENT_EMPTY)
		return FALSE;
	if (GR_NearItem() || GR_InTrigger(self, "trigger_teleport") || GR_InTrigger(self, "trigger_hurt") ||
	    GR_InTrigger(self, "trigger_changelevel"))
		return FALSE;
	return TRUE;
};

// Shared by live copies and invisible wave timers. No script links,
// temporary damage state, patrol paths or ownership of an ambush.
void(entity source) GR_CopyCombat =
{
	self.angles = source.angles;
	self.spawnflags = source.spawnflags & 3; // hearing / ambush only
	self.skin = source.skin;
	self.gr_full_health = source.gr_full_health;
	if (!self.gr_full_health) self.gr_full_health = source.gr_seed_health;
	self.ideal_yaw = source.ideal_yaw;
	self.yaw_speed = source.yaw_speed;
	self.view_ofs = source.view_ofs;
	self.use = source.use;
	self.th_stand = source.th_stand;
	self.th_walk = source.th_walk;
	self.th_run = source.th_run;
	self.th_missile = source.th_missile;
	self.th_melee = source.th_melee;
	self.th_pain = source.th_pain;
	self.th_die = source.th_die;
};

// Ogres, Death Knights, Fiends, Vores and Shamblers. Use starting
// health so a wounded original still counts when it comes through a pad.
float(entity monster) GR_Heavy =
{
	return monster.gr_seed_health >= 200 || monster.gr_full_health >= 200;
};

// A relay and a teleporter can both announce the same original. Count
// each monster once, including mixed groups and successful wave arrivals.
.float gr_noticed, gr_arrival1, gr_arrival2, gr_arrival3;
.float gr_heavy1, gr_heavy2;
void(entity p, entity monster) GR_NoticeArrival =
{
	local float crowd;
	if (monster.gr_noticed || gr_packs_pending) return;
	monster.gr_noticed = TRUE;
	// Include this arrival. Four walkers in six seconds or three
	// heavy walkers in four seconds qualify, even in a mixed pack.
	crowd = p.gr_arrival3 && time <= p.gr_arrival3 + 6;
	if (GR_Heavy(monster))
	{
		if (p.gr_heavy2 && time <= p.gr_heavy2 + 4)
			crowd = TRUE;
		p.gr_heavy2 = p.gr_heavy1;
		p.gr_heavy1 = time;
	}
	if (crowd) GR_SpawnQuip(p);
	p.gr_arrival3 = p.gr_arrival2;
	p.gr_arrival2 = p.gr_arrival1;
	p.gr_arrival1 = time;
};

void(entity source, float wave) GR_WakeCopy =
{
	GR_CopyCombat(source);
	self.health = self.gr_full_health;
	self.takedamage = DAMAGE_AIM;
	self.flags = FL_MONSTER | FL_ONGROUND;
	if (wave)
	{
		self.classname = source.gr_kind;
		self.gr_is_backup = TRUE;
		setmodel(self, source.gr_mesh);
		gr_reinforced = gr_reinforced + 1;
		// Stock visual splash and sound only. Never call spawn_tdeath.
		// The monster is already in its final position when the fog appears.
		spawn_tfog(self.origin);
	}
	else
	{
		self.classname = source.classname;
		setmodel(self, source.model);
	}
	setsize(self, source.mins, source.maxs);
	self.pausetime = 99999999;
	self.th_stand();
	// A named guard awakened by a relay brings the whole group with it.
	if (!self.enemy && source.enemy.classname == "player" && source.enemy.health > 0)
	{
		self.enemy = source.enemy;
		self.think = FoundTarget;
		self.nextthink = time + 0.1;
	}
	self.nextthink = self.nextthink + random() * 0.5;
	total_monsters = total_monsters + 1;
	gr_extras = gr_extras + 1;
	GR_NoticeArrival(gr_player, self);
};

// Check the actual landing spot and the next quarter-second of motion.
// Use the closest point on the player's projected path, even at high speed.
float(entity client, vector pos) GR_ClearArrival =
{
	local vector delta;
	local float speed2, ahead;
	delta = pos - client.origin;
	speed2 = client.velocity * client.velocity;
	if (speed2 > 1)
	{
		ahead = (delta * client.velocity) / speed2;
		if (ahead > 0.25) ahead = 0.25;
		if (ahead > 0) delta = delta - client.velocity * ahead;
	}
	return vlen(delta) >= GR_WAVE_CLEARANCE;
};

// Keep the close pattern for open rooms. In a crowd, rotate the search
// and fan out over three wider rings. A wave starts on the wider rings.
float(float left, entity avoid, float wave) GR_Fill =
{
	local entity source;
	local float ring, attempt, yaw, radius, step, count, base;
	local vector dir, pos;

	source = self;
	base = source.size_x * 1.5 + 4;
	yaw = source.angles_y + 90;
	ring = 0;
	if (wave) ring = 2;
	while (left > 0 && ring < 5)
	{
		count = 8;
		step = 135;
		radius = base;
		if (ring == 1) radius = base * 1.65;
		if (ring >= 2)
		{
			count = 12;
			step = 150;
			radius = base * 1.65 + (ring - 1) * 50;
			if (radius > 288) radius = 288;
			yaw = yaw + 8 + random() * 14;
		}
		for (attempt = 0; attempt < count && left > 0; attempt = attempt + 1)
		{
			if (!wave && gr_extras - gr_reinforced >= GR_EXTRA_LIMIT)
				break;
			if (self == source)
			{
				self = spawn();
				self.solid = SOLID_SLIDEBOX;
				self.movetype = MOVETYPE_STEP;
				setsize(self, source.mins, source.maxs);
			}
			dir = '0 0 0';
			dir_y = yaw;
			makevectors(dir);
			yaw = yaw + step;
			pos = source.origin + v_forward * radius;
			if (GR_TryFloor(source, pos, avoid))
			{
				if (wave && !GR_ClearArrival(avoid, self.origin)) continue;
				GR_WakeCopy(source, wave);
				left = left - 1;
				self = source;
			}
		}
		ring = ring + 1;
	}
	if (self != source) remove(self);
	self = source;
	return left;
};

void(float triggered) GR_AddPack =
{
	local entity goal;
	local float left, added;

	if (gr_extras - gr_reinforced >= GR_EXTRA_LIMIT)
		return;
	left = gr_map_pack - 1;
	if (left < 1 || self.gr_packed || !self.gr_seed_health || self.health <= 0)
		return;
	if (!triggered && (self.targetname || self.killtarget || self.gr_ticket))
		return;
	if (!triggered && self.target)
	{
		goal = find(world, targetname, self.target);
		if (goal.classname != "path_corner")
			return;
	}
	// A walker waiting on a teleport pad must expand at its destination.
	if (GR_InTrigger(self, "trigger_teleport"))
		return;
	if (!triggered && self.groundentity != world)
		return;
	self.gr_packed = TRUE;
	// At map load, look for one heavy pack of three or more. Do not
	// combine unrelated monsters placed in different parts of the map.
	added = left - GR_Fill(left, gr_player, FALSE);
	if (!triggered && added >= 2 && GR_Heavy(self)) gr_heavy_entry = TRUE;
};

void() GR_SendTotal =
{
	WriteByte(MSG_ALL, GR_SVC_UPDATESTAT);
	WriteByte(MSG_ALL, GR_STAT_TOTALMONSTERS);
	WriteLong(MSG_ALL, total_monsters);
};

// Each think gets its own QuakeC instruction budget. A crowded map can
// exceed the runaway limit if one call searches all 52 spots per walker.
void() GR_EntryPackThink =
{
	local entity timer;
	timer = self;
	self = timer.owner;
	if (self.gr_source && self.movetype == MOVETYPE_STEP)
		GR_AddPack(FALSE);
	self = timer;
	remove(timer);

	// Sign-on sent the original count. Publish the final count just once.
	gr_packs_pending = gr_packs_pending - 1;
	if (!gr_packs_pending)
	{
		if (gr_extras) GR_SendTotal();
		GR_EntryReport();
		if (gr_extras >= 100 || gr_heavy_entry) GR_SpawnQuip(gr_player);
	}
};

// Queue only original walkers, once per map, after the items have settled.
void(entity start) GR_PlacePacks =
{
	local entity walker, timer;

	if (gr_placed || !GR_Active())
		return;
	gr_placed = TRUE;
	gr_normal = total_monsters;
	gr_start = start;
	gr_player = self;
	gr_map_pack = GR_PackSize();
	if (gr_map_pack > 1)
	{
		walker = nextent(world);
		while (walker)
		{
			if (walker.gr_source && walker.movetype == MOVETYPE_STEP)
			{
				timer = spawn();
				timer.owner = walker;
				timer.think = GR_EntryPackThink;
				timer.nextthink = time + 0.001;
				gr_packs_pending = gr_packs_pending + 1;
			}
			walker = nextent(walker);
		}
	}
	if (!gr_packs_pending)
		GR_EntryReport();
};

// A relay can fire during T_RadiusDamage or while a teleporter is moving
// the original. Run placement on a separate tick with the final origin.
void() GR_AmbushThink =
{
	local entity timer, source;
	local float before;

	timer = self;
	source = timer.owner;
	// A killed or removed monster's slot might have been reused.
	if (source && source.gr_ticket == timer)
	{
		source.gr_ticket = world;
		if (source.health > 0 && source.movetype == MOVETYPE_STEP &&
		    source.solid == SOLID_SLIDEBOX && (source.flags & FL_MONSTER))
		{
			before = gr_extras;
			self = source;
			GR_AddPack(TRUE);
			self = timer;
			if (gr_extras > before)
			{
				gr_triggered = gr_triggered + (gr_extras - before);
				// Sign-on already sent the total. Only count successful spawns.
				GR_SendTotal();
			}
		}
	}
	remove(timer);
};

void(entity source) GR_QueueAmbush =
{
	local entity timer;
	if (!gr_placed) return;
	// Even when the pack limit is reached, the original still arrived.
	if (source.gr_seed_health && source.health > 0 && (source.flags & FL_MONSTER))
		GR_NoticeArrival(gr_player, source);
	if (gr_map_pack <= 1 || gr_extras - gr_reinforced >= GR_EXTRA_LIMIT)
		return;
	// Clones never receive gr_seed_health. Repeat use and teleport events
	// for the same original collapse into at most one placement pass.
	if (!source.gr_seed_health || source.gr_packed || source.gr_ticket)
		return;
	timer = spawn();
	timer.classname = "gr_ambush";
	timer.owner = source;
	timer.think = GR_AmbushThink;
	timer.nextthink = time + 0.05;
	source.gr_ticket = timer;
};

// Snapshot the walker BEFORE its death code replaces the model with a
// head. Only a timer may probe the room, never the splash damage loop.
void() GR_WaveThink =
{
	local float blocked;
	if (intermission_running)
	{
		remove(self);
		return;
	}

	// Re-probe each arrival against the current world. Never reserve a
	// position in advance or leave a damaging trigger in the particle cloud.
	blocked = TRUE;
	if (gr_player.health > 0 && !gr_player.deadflag)
		blocked = GR_Fill(1, gr_player, TRUE);
	if (!blocked) GR_SendTotal();

	// One retry per missing walker. A permanently blocked wave still ends.
	if (blocked && !self.gr_retry)
	{
		self.gr_retry = TRUE;
		self.nextthink = time + 1.4;
		return;
	}
	self.gr_retry = FALSE;
	self.gr_needed = self.gr_needed - 1;
	if (self.gr_needed > 0)
		self.nextthink = time + GR_WAVE_GAP;
	else
		remove(self);
};

void(entity attacker) GR_WaveKill =
{
	local entity victim;
	if (gr_map_pack <= 1 || gr_waves >= GR_WAVE_LIMIT || !GR_Active() ||
	    attacker != gr_player || attacker.health <= 0 || attacker.deadflag ||
	    self.gr_is_backup || (!self.gr_seed_health && !self.gr_full_health))
		return;
	gr_wave_kills = gr_wave_kills + 1;
	if (gr_wave_kills < GR_WAVE_KILLS) return;
	gr_wave_kills = 0;
	gr_waves = gr_waves + 1;
	victim = self;
	self = spawn();
	self.classname = "gr_reinforcement";
	GR_CopyCombat(victim);
	self.gr_mesh = victim.model;
	self.gr_kind = victim.classname;
	self.enemy = attacker;
	self.gr_needed = GR_WAVE_SIZE;
	setsize(self, victim.mins, victim.maxs);
	setorigin(self, victim.origin);
	self.think = GR_WaveThink;
	self.nextthink = time + 0.85;
	self = victim;
};

// Gib Rush | Rebuild the player where the fatal hit landed, before the
// corpse or a detached head has had a chance to move. Keep two previously
// visited spots to avoid guessing which side of a wall the player was on.
.vector gr_fatal, gr_recent, gr_previous;
.float gr_facing, gr_steps, gr_rebuild;

void() GR_Footstep =
{
	if (!(self.flags & FL_ONGROUND) || self.groundentity != world || self.waterlevel)
		return;
	if (self.gr_steps && vlen(self.origin - self.gr_recent) < 64)
		return;
	self.gr_previous = self.gr_recent;
	self.gr_recent = self.origin;
	if (self.gr_steps < 2)
		self.gr_steps = self.gr_steps + 1;
};

void() GR_PauseStreak;
void() GR_MarkDeath =
{
	GR_PauseStreak();
	self.gr_fatal = self.origin;
	self.gr_facing = self.v_angle_y;
	self.gr_rebuild = TRUE;
};

// Called with the full player hull restored. setorigin and droptofloor
// relink without firing touches. Reject actors, moving floors and liquids.
float(vector pos) GR_ReturnFloor =
{
	setorigin(self, pos + '0 0 1');
	if (!droptofloor() || self.groundentity != world)
		return FALSE;
	if (fabs(self.origin_z - pos_z) > 48 || !checkbottom(self))
		return FALSE;
	if (pointcontents(self.origin) != CONTENT_EMPTY ||
	    pointcontents(self.origin - '0 0 23') != CONTENT_EMPTY)
		return FALSE;
	if (GR_InTrigger(self, "trigger_hurt") || GR_InTrigger(self, "trigger_teleport") ||
	    GR_InTrigger(self, "trigger_changelevel"))
		return FALSE;
	return TRUE;
};

// Only try new locations on the same side of the world geometry.
float(vector pos) GR_ReturnVisible =
{
	traceline(self.gr_fatal, pos, TRUE, self);
	return (!trace_startsolid && trace_fraction == 1 && !trace_inwater);
};

// Only ordinary grounded walkers. Leave bosses, explosive Spawns and
// scripted guards alone. Test the full player hull before dealing damage.
float(entity guard) GR_CanReplace =
{
	local entity saved_owner;
	local float ok;

	if (!(guard.flags & FL_MONSTER) || !(guard.flags & FL_ONGROUND) ||
	    (!guard.gr_seed_health && !guard.gr_full_health) ||
	    guard.movetype != MOVETYPE_STEP || guard.solid != SOLID_SLIDEBOX ||
	    guard.health <= 0 || !guard.takedamage || guard.groundentity != world ||
	    guard.classname == "monster_tarbaby" || guard.target || guard.killtarget ||
	    guard.targetname || fabs(guard.origin_z - self.gr_fatal_z) > 48)
		return FALSE;
	if (!GR_ReturnVisible(guard.origin)) return FALSE;

	// NetQuake ignores the moving entity's owner in a hull trace.
	// Ignore only this candidate. Restore ownership before any damage.
	saved_owner = self.owner;
	self.owner = guard;
	ok = GR_ReturnFloor(guard.origin);
	self.owner = saved_owner;
	return ok;
};

float() GR_ReturnTelefrag =
{
	local entity guard, victim;
	local float dist, nearest;
	local vector landing;

	nearest = 192;
	victim = world;
	guard = findradius(self.gr_fatal, nearest);
	while (guard)
	{
		dist = vlen(guard.origin - self.gr_fatal);
		if (dist < nearest)
		{
			if (GR_CanReplace(guard))
			{
				nearest = dist;
				victim = guard;
				landing = self.origin;
			}
		}
		guard = guard.chain;
	}
	if (!victim) return FALSE;

	// One direct kill after the radius walk, never a lingering touch field.
	// Count the death normally without awarding a rocket multikill.
	setorigin(self, landing);
	T_Damage(victim, self, self, 50000);
	if (victim.solid != SOLID_NOT) return FALSE;
	self.flags = self.flags | FL_ONGROUND;
	self.groundentity = world;
	return TRUE;
};

// A blocked return with no suitable victim may still have room to one
// side. Check eight directions at each of two distances before giving up.
float() GR_ReturnNearby =
{
	local float i, radius;
	local vector angles, pos;

	angles = '0 0 0';
	angles_y = self.gr_facing;
	for (radius = 48; radius <= 96; radius = radius + 48)
	{
		for (i = 0; i < 8; i = i + 1)
		{
			makevectors(angles);
			angles_y = angles_y + 45;
			pos = self.gr_fatal + v_forward * radius;
			if (!GR_ReturnVisible(pos)) continue;
			if (GR_ReturnFloor(pos))
				return TRUE;
		}
	}
	return FALSE;
};

float() GR_ReturnHere =
{
	local vector entrance;
	local float ok;

	entrance = self.origin;
	ok = GR_ReturnFloor(self.gr_fatal);
	if (!ok && self.gr_steps)
		ok = GR_ReturnFloor(self.gr_recent);
	if (!ok && self.gr_steps > 1)
		ok = GR_ReturnFloor(self.gr_previous);
	if (!ok) ok = GR_ReturnTelefrag();
	if (!ok) ok = GR_ReturnNearby();
	if (!ok)
	{
		setorigin(self, entrance);
		self.flags = self.flags - (self.flags & FL_ONGROUND);
		self.groundentity = world;
		self.gr_steps = 0;
		return FALSE;
	}
	self.angles = '0 0 0';
	self.angles_y = self.gr_facing;
	self.v_angle = self.angles;
	return TRUE;
};
