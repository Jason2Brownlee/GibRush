// Gib Rush | Place packs on entry or once the original walker is activated.
// No runtime calls to monster_* constructors. Those functions precache assets,
// which is illegal after loading. Copy only the already initialized combat data.

// Run on first entry or on a dedicated think tick, never inline in damage
// or trigger code. A nested findradius would corrupt splash traversal.
void() FoundTarget;
.entity gr_ticket;
.float gr_seed_health, gr_packed, gr_source;
float gr_placed;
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
	if (GR_NearItem() || GR_InTrigger(self, "trigger_teleport") || GR_InTrigger(self, "trigger_hurt"))
		return FALSE;
	return TRUE;
};

void(entity source) GR_WakeCopy =
{
	self.classname = source.classname;
	self.angles = source.angles;
	self.spawnflags = source.spawnflags & 3; // hearing / ambush only
	self.skin = source.skin;
	self.health = source.gr_seed_health;
	self.takedamage = DAMAGE_AIM;
	self.flags = FL_MONSTER | FL_ONGROUND;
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
	// No target, targetname, killtarget, path or delayed startup to recurse.
	setmodel(self, source.model);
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
};

void(float triggered) GR_AddPack =
{
	local entity source, goal, avoid;
	local float left, attempt, yaw, radius;
	local vector dir;

	if (gr_extras >= GR_EXTRA_LIMIT)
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
	avoid = world;
	if (triggered)
		avoid = gr_player;
	self.gr_packed = TRUE;
	source = self;
	yaw = source.angles_y + 90;
	radius = source.size_x * 1.5 + 4;

	// Eight bearings per ring. A 135-degree step spreads the first few
	// successes apart. Reuse one probe until it fits or we run out of room.
	attempt = 0;
	while (left > 0 && attempt < 16 && gr_extras < GR_EXTRA_LIMIT)
	{
		self = spawn();
		self.solid = SOLID_SLIDEBOX;
		self.movetype = MOVETYPE_STEP;
		setsize(self, source.mins, source.maxs);
		while (attempt < 16)
		{
			if (attempt == 8)
				radius = radius * 1.65;
			dir = '0 0 0';
			dir_y = yaw;
			makevectors(dir);
			yaw = yaw + 135;
			attempt = attempt + 1;
			if (GR_TryFloor(source, source.origin + v_forward * radius, avoid))
			{
				GR_WakeCopy(source);
				left = left - 1;
				break;
			}
		}
		if (!self.health)
			remove(self);
		self = source;
	}
};

// Walkers mark themselves during the settling frames. PutClientInServer
// runs after item placement and before Quake sends STAT_TOTALMONSTERS.
// Only originals are marked. A respawn cannot repopulate the level.

void(entity start) GR_PlacePacks =
{
	local entity client;

	if (gr_placed || !GR_Active())
		return;
	gr_placed = TRUE;
	// Queue the entry banner once, even with packs disabled. PlayerPostThink
	// sends it after sign-on. Returning from death skips this block.
	self.gr_report_pending = TRUE;
	gr_normal = total_monsters;
	gr_start = start;
	gr_player = self;
	gr_map_pack = GR_PackSize();
	if (gr_map_pack <= 1)
		return;

	client = self;
	self = nextent(world);
	while (self)
	{
		if (self.gr_source && self.movetype == MOVETYPE_STEP)
			GR_AddPack(FALSE);
		if (gr_extras >= GR_EXTRA_LIMIT)
			break;
		self = nextent(self);
	}
	self = client;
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
				WriteByte(MSG_ALL, GR_SVC_UPDATESTAT);
				WriteByte(MSG_ALL, GR_STAT_TOTALMONSTERS);
				WriteLong(MSG_ALL, total_monsters);
			}
		}
	}
	remove(timer);
};

void(entity source) GR_QueueAmbush =
{
	local entity timer;
	if (!gr_placed || gr_map_pack <= 1 || gr_extras >= GR_EXTRA_LIMIT)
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

void() GR_EndStreak;
void() GR_MarkDeath =
{
	GR_EndStreak();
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
