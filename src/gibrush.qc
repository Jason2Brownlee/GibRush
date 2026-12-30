// Gib Rush | QuakeC 1.06 | single-player rules and tuning
// Search for "GR_" at the call sites in id's code. Keep NetQuake builtins.

// temp1 selects the TOTAL size of each pack at map load. 0 = default.
float GR_DEFAULT_PACK = 6;
float GR_MAX_PACK = 6;
float GR_EXTRA_LIMIT = 192;     // entry and scripted packs
float GR_WAVE_KILLS = 12;       // solo walker kills per reinforcement wave
float GR_WAVE_SIZE = 4;
float GR_WAVE_GAP = 1.8;        // seconds between individual arrivals
float GR_WAVE_LIMIT = 12;       // waves per map, including failed placements
float GR_WAVE_CLEARANCE = 192;
float gr_reinforced, gr_waves, gr_wave_kills;
float GR_START_CLEARANCE = 128;
float GR_ROCKET_DAMAGE = 4;     // monsters only, after stock splash falloff
float GR_ROCKET_DELAY = 0.55;
float GR_RETURN_DELAY = 1.25;
float GR_SPAWN_GRACE = 2;

// Every bouncing chunk AND monster head counts. Player heads are the player.
float GR_DEBRIS_LIMIT = 256;
float GR_BURST_LIMIT = 28;      // new pieces per server frame
float GR_GIB_COPIES = 2;        // 3 standard calls x 2 = 6 loose pieces
float GR_GIB_LIFE = 180;        // seconds of game time, space permitting
float GR_GIB_SPREAD = 380;      // horizontal speed, per axis

float gr_extras, gr_returns, gr_map_pack, gr_heavy_entry;
float gr_normal, gr_triggered, gr_recycled;
.float gr_report_pending;
.float gr_best, gr_longest;
entity gr_oldest, gr_newest;
.entity gr_after;
.float gr_expires;
float gr_live, gr_peak, gr_burst, gr_frame, gr_skipped;
.float dmgtime; // moved from client.qc so GR_Respawn can reset it
.float gr_return_at, gr_safe_until;

float() GR_Active =
{
	return (!deathmatch && !coop);
};

float() GR_PackSize =
{
	local float n;
	n = floor(cvar("temp1"));
	if (n < 1)
		return GR_DEFAULT_PACK;
	if (n > GR_MAX_PACK)
		return GR_MAX_PACK;
	return n;
};

// Use the live map total. Round down so 100% requires the last kill.
float() GR_KillPercent =
{
	if (total_monsters <= 0) return 0;
	if (killed_monsters >= total_monsters) return 100;
	return floor(100 * killed_monsters / total_monsters);
};

// QuakeSpasm draws console notifications in the upper left. A trailing
// carriage return lets the next print replace only this temporary line.
// Refresh before the default three-second timeout, even between fights.
.float gr_progress_at, gr_progress_percent;
.string gr_quip;
.float gr_quip_until, gr_blast_ready, gr_spawn_ready;

// Share the notification line so the next percentage refresh keeps the
// punchline visible. The two cooldowns keep busy rooms from spamming it.
void(entity p, string line) GR_Quip =
{
	p.gr_quip = line;
	p.gr_quip_until = time + 2.5;
	p.gr_progress_at = 0;
};

void(entity p) GR_SpawnQuip =
{
	// A new pack takes precedence over a joke about the last blast.
	if (time < p.gr_spawn_ready || p.deadflag || p.health <= 0) return;
	GR_Quip(p, "Holy shit!");
	p.gr_spawn_ready = time + 8;
};

void() GR_Progress =
{
	local float percent;

	if (total_monsters <= 0) return;
	if (self.gr_quip && time >= self.gr_quip_until)
	{
		self.gr_quip = string_null;
		self.gr_progress_at = 0;
	}
	percent = GR_KillPercent();
	if (time < self.gr_progress_at && percent == self.gr_progress_percent)
		return;
	if (self.gr_quip)
		bprint("Monsters ", ftos(percent), "% ", self.gr_quip, "\r");
	else
		bprint("Monsters ", ftos(percent), "%\r");
	self.gr_progress_percent = percent;
	self.gr_progress_at = time + 2;
};

void() GR_SpendRocket =
{
	if (GR_Active())
		self.ammo_rockets = 100;
	else
		self.ammo_rockets = self.ammo_rockets - 1;
	self.currentammo = self.ammo_rockets;
};

void() GR_Loadout =
{
	// Preserve keys, armor, suit, runes and powers across loadout changes.
	self.items = self.items - (self.items & (IT_AXE | IT_SHOTGUN |
		IT_SUPER_SHOTGUN | IT_NAILGUN | IT_SUPER_NAILGUN |
		IT_GRENADE_LAUNCHER | IT_LIGHTNING));
	self.items = self.items | IT_ROCKET_LAUNCHER;
	self.ammo_shells = self.ammo_nails = self.ammo_cells = 0;
	self.weapon = IT_ROCKET_LAUNCHER;
	self.ammo_rockets = 100;
};

void() GR_ResumeStreak;

// No restart, no new map entities. Reuse Quake's normal player initialization.
// Carry unspent keys. GR_Loadout supplies the launcher on every return.
void() GR_Respawn =
{
	SetNewParms();
	parm1 = self.items & (IT_KEY1 | IT_KEY2);

	// A tossed head can still be spinning, underwater or mid-teleport.
	self.velocity = self.avelocity = self.punchangle = '0 0 0';
	self.jump_flag = self.teleport_time = self.pain_finished = 0;
	self.waterlevel = self.dmgtime = 0;
	self.watertype = CONTENT_EMPTY;
	self.dmg_take = self.dmg_save = 0;
	self.button0 = self.button1 = self.button2 = self.impulse = 0;
	self.gr_return_at = 0;
	// A return telefrag can score a kill during PutClientInServer.
	GR_ResumeStreak();
	PutClientInServer();
	self.gr_safe_until = time + GR_SPAWN_GRACE;
	self.attack_finished = time + 0.3;
	gr_returns = gr_returns + 1;
};

// Use the map's actual difficulty-filtered total. A later ambush can
// increase the numerator. A respawn never resets either counter.
float() GR_Percent =
{
	if (gr_normal <= 0)
		return 0;
	return floor(100 * total_monsters / gr_normal + 0.5);
};

void() GR_ReportPopulation =
{
	bprint("Gib Rush | ", ftos(gr_normal), " original + ", ftos(gr_extras),
		" extra = ", ftos(total_monsters), " monsters");
	if (gr_normal > 0)
		bprint(" (", ftos(GR_Percent()), "% of normal)");
	bprint("\n");
};

// Host_Spawn clears the client message after PutClientInServer. Wait for
// the first playable frame. QuakeSpasm supports multiple strings per print.
void() GR_EntryReport =
{
	self.gr_report_pending = FALSE;
	if (gr_normal > 0)
		centerprint(self, ftos(total_monsters), " monsters (", ftos(GR_Percent()),
			"% of normal)\n+", ftos(gr_extras), " extra so far");
	else
		centerprint(self, "No monsters on this map");
	GR_ReportPopulation();
	if (gr_extras >= 100 || gr_heavy_entry) GR_SpawnQuip(self);
};

// FIFO of non-solid heads and chunks. Never borrow .chain, which belongs
// to findradius during a rocket blast. Links and deadlines survive saves.
void() GR_DropOldest =
{
	local entity piece;
	piece = gr_oldest;
	gr_oldest = piece.gr_after;
	if (!gr_oldest)
		gr_newest = world;
	gr_live = gr_live - 1;
	remove(piece);
};

void(float now) GR_CullDebris =
{
	while (gr_oldest && gr_oldest.gr_expires <= now)
		GR_DropOldest();
};

float() GR_ReserveDebris =
{
	if (gr_frame != framecount)
	{
		gr_frame = framecount;
		gr_burst = 0;
	}
	if (gr_burst >= GR_BURST_LIMIT)
	{
		gr_skipped = gr_skipped + 1;
		return FALSE;
	}
	// Evict a single old piece so the next kill still produces fresh gibs.
	if (gr_live >= GR_DEBRIS_LIMIT)
	{
		GR_DropOldest();
		gr_recycled = gr_recycled + 1;
	}
	gr_burst = gr_burst + 1;
	gr_live = gr_live + 1;
	if (gr_live > gr_peak)
		gr_peak = gr_live;
	return TRUE;
};

void(entity piece) GR_Fling =
{
	piece.velocity_x = (random() * 2 - 1) * GR_GIB_SPREAD;
	piece.velocity_y = (random() * 2 - 1) * GR_GIB_SPREAD;
	piece.velocity_z = 260 + random() * 300;
	piece.avelocity_x = random() * 900;
	piece.avelocity_y = random() * 900;
	piece.avelocity_z = random() * 900;
	// Remove old scripting links from reused heads after monster_death_use.
	// A later killtarget must not remove a queue entry behind our back.
	piece.targetname = string_null;
	piece.think = SUB_Null;
	piece.nextthink = -1;
	piece.gr_expires = time + GR_GIB_LIFE;
	piece.gr_after = world;
	if (gr_newest)
		gr_newest.gr_after = piece;
	else
		gr_oldest = piece;
	gr_newest = piece;
};

void(string gibname) GR_Chunks =
{
	local entity piece;
	local float i;

	for (i = 0; i < GR_GIB_COPIES; i = i + 1)
	{
		if (!GR_ReserveDebris())
			return;
		piece = spawn();
		piece.classname = "gr_chunk";
		piece.movetype = MOVETYPE_BOUNCE;
		piece.solid = SOLID_NOT;
		setmodel(piece, gibname);
		setsize(piece, '0 0 0', '0 0 0');
		setorigin(piece, self.origin + '0 0 12');
		GR_Fling(piece);
		if (self.classname == "gr_aftershock")
			piece.velocity = piece.velocity * 1.55;
	}
};

// Player deaths get a second burst at the fatal spot. Delay it so the
// first rocket blast cannot consume both frames' debris allowance.
void() GR_Aftershock =
{
	local float i;
	particle(self.origin, '0 0 110', 73, 96);
	for (i = 0; i < 5; i = i + 1)
	{
		GR_Chunks("progs/gib1.mdl");
		if (gr_burst >= GR_BURST_LIMIT) break;
	}
	remove(self);
};

float() crandom;
void() GR_Shatter =
{
	local entity burst;
	self.velocity = '0 0 510' + crandom() * '230 0 0' + crandom() * '0 230 0';
	self.avelocity = crandom() * '0 950 0';
	particle(self.origin + '0 0 24', '0 0 90', 73, 160);
	burst = spawn();
	burst.classname = "gr_aftershock";
	setorigin(burst, self.origin + '0 0 18');
	burst.think = GR_Aftershock;
	burst.nextthink = time + 0.09;
};

void() GR_Head =
{
	// ThrowHead reuses the victim. Never schedule removal of a client!
	if (!(self.flags & FL_MONSTER))
		return;
	if (GR_ReserveDebris())
	{
		GR_Fling(self);
		particle(self.origin + '0 0 24', '0 0 64', 73, 20);
	}
	else
	{
		// Some death functions still use self after ThrowHead returns.
		self.modelindex = 0;
		self.think = SUB_Remove;
		self.nextthink = time + 0.1;
	}
};

// Keep the map's original setting separate from the next map's setting.
// The engine retains temp1 across map changes and restart in this session.
void() GR_Status =
{
	if (total_monsters > 0)
	{
		bprint("Killed ", ftos(killed_monsters), " of ", ftos(total_monsters),
			" monsters (", ftos(GR_KillPercent()), "%)\n");
	}
	bprint("Pack size this map ");
	bprint(ftos(gr_map_pack));
	bprint(" | next map ");
	bprint(ftos(GR_PackSize()));
	bprint("\n");
	GR_ReportPopulation();
	bprint("Best rocket ", ftos(self.gr_best), " gibs | longest multikill streak ", ftos(self.gr_longest), "\n");
	bprint("Extras from triggers ");
	bprint(ftos(gr_triggered));
	bprint(" | reinforcements ");
	bprint(ftos(gr_reinforced));
	bprint(" | respawns ");
	bprint(ftos(gr_returns));
	bprint("\nDebris live ");
	bprint(ftos(gr_live));
	bprint(" | peak ");
	bprint(ftos(gr_peak));
	bprint(" | recycled ");
	bprint(ftos(gr_recycled));
	bprint(" | skipped ");
	bprint(ftos(gr_skipped));
	bprint("\n");
};

// Single-player only. Never restart or change existing monsters on a keypress.
void() GR_PackImpulse =
{
	local float n;
	n = self.impulse - 200;
	self.impulse = 0;
	if (n == 0)
	{
		GR_Status();
		return;
	}
	cvar_set("temp1", ftos(n));
	bprint("Next pack size ");
	bprint(ftos(GR_PackSize()));
	bprint("\nApplies on next map or restart.\n");
};
