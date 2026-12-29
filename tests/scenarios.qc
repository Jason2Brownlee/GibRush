// Included ONLY in the test build. The dedicated server has no clients.
// Drive player slot 1 directly. Do not send it client commands or prints.
entity test_player;
float test_kills, test_first_deadline;
entity test_guard, test_reserve;

void(float ok, string why) GR_Expect =
{
	if (!ok)
		error(why);
};

void() GR_TestFinish =
{
	GR_Expect(gr_live == GR_DEBRIS_LIMIT && gr_recycled > 0, "FIFO failed");
	GR_Expect(gr_oldest.gr_expires > test_first_deadline, "oldest debris was not recycled");
	GR_Expect(gr_oldest.gr_expires >= time + 170, "debris lifespan too short");
	// Advance only the cleanup clock, keeping the test fast.
	GR_CullDebris(time + 165);
	GR_Expect(gr_live == GR_DEBRIS_LIMIT, "early expiry");
	GR_CullDebris(time + GR_GIB_LIFE + 1);
	GR_Expect(!gr_live && !gr_oldest && !gr_newest, "debris survived its deadline");
	GR_Expect(!find(world, classname, "gr_chunk"), "leaked chunks");
	GR_Expect(test_player.health == 100, "player was removed or hurt");
	GR_Expect(killed_monsters == test_kills, "kills changed after respawn");
	self = test_player;
	SetChangeParms();
	GR_Expect(parm10 == 8 && parm11 == 4, "records lost at level exit");
	GR_Expect(!(parm1 & (IT_KEY1 | IT_KEY2)), "keys leaked to next level");
	dprint("GR TEST PASS\n");
	localcmd("quit\n");
};

// Saturate both caps over consecutive frames, then check cleanup against their deadlines.
void() GR_TestBurst =
{
	local float i;
	for (i = 0; i < 40; i = i + 1)
		ThrowGib("progs/gib1.mdl", -99);
	GR_Expect(gr_burst <= GR_BURST_LIMIT, "burst cap exceeded");
	GR_Expect(gr_live <= GR_DEBRIS_LIMIT, "live cap exceeded");
	// A whole burst can share the same deadline. Replace at least that many.
	if (gr_live < GR_DEBRIS_LIMIT || gr_recycled < GR_BURST_LIMIT)
	{
		self.nextthink = time + 0.05;
		return;
	}
	GR_Expect(gr_skipped > 0, "no dropped debris under stress");
	dprint("GR TEST peak debris ");
	dprint(ftos(gr_peak));
	dprint("\n");
	self.think = GR_TestFinish;
	self.nextthink = time + 0.1;
};

void() GR_TestAmbush =
{
	local entity e, victim;
	local float before;

	GR_Expect(gr_triggered == 2 * (gr_map_pack - 1), "relay or teleport pack missing");
	GR_Expect(total_monsters == 4 * gr_map_pack, "live kill total wrong");
	GR_Expect(gr_normal == 4 && GR_Percent() == 100 * gr_map_pack, "reported percent wrong");
	if (gr_map_pack > 1)
	{
		GR_Expect(test_guard.gr_packed && test_reserve.gr_packed, "unmarked ambush");
		GR_QueueAmbush(test_guard);
		GR_QueueAmbush(test_reserve);
		GR_Expect(!test_guard.gr_ticket && !test_reserve.gr_ticket, "repeat activation");
		e = nextent(world);
		while (e)
		{
			if (e.classname == "monster_army" && e.origin_x > 1450 && e != test_reserve)
				victim = e;
			e = nextent(e);
		}
		GR_Expect(victim && !victim.targetname && !victim.target, "missing or scripted clone");
		GR_QueueAmbush(victim);
		GR_Expect(!victim.gr_ticket, "recursive ambush");
		before = killed_monsters;
		T_Damage(victim, world, world, 300);
		GR_Expect(killed_monsters == before + 1, "ambush kill missing");
		test_kills = killed_monsters;
	}
	self.think = GR_TestBurst;
	self.nextthink = time + 0.05;
};

void() GR_TestReturn =
{
	local entity timer;
	timer = self;
	self = test_player;
	self.button0 = 1;
	PlayerPreThink();
	GR_Expect(!self.deadflag && self.health == 100, "automatic return failed");
	GR_Expect(vlen(self.origin - '-650 0 24') < 1 && self.angles_y == 123, "wrong resurrection point");
	GR_Expect(self.gr_best == 8 && self.gr_longest == 4, "lost personal best on death");
	GR_Expect(!self.gr_chain && !self.gr_heat && !self.gr_shade, "stale Bloodlust");
	GR_Expect(!self.gr_kill1 && !self.gr_kill5, "kill window survived death");
	GR_Expect(!self.gr_rebuild, "repeated resurrection");
	GR_Expect(self.weapon == IT_ROCKET_LAUNCHER && self.currentammo == 100, "bad respawn loadout");
	GR_Expect((self.items & IT_KEY1) && !(self.items & IT_NAILGUN), "key or weapon lock lost");
	GR_Expect(!self.gr_pending && !self.gr_laugh_at, "stale voice after death");
	GR_Expect(self.gr_alt_scream && self.gr_rain_at > time, "first scream or rain missing");
	GR_Expect(self.gr_call_ready >= time + 2.24, "announcer can cover the scream");
	self.gr_rain_at = time;
	GR_EffectsFrame();
	GR_Expect(!self.gr_rain_at && self.health == 100, "resurrection did not finish");
	GR_Expect(!self.ammo_nails && !self.armorvalue, "ammo or armor reset");
	GR_Expect(total_monsters == 2 * GR_PackSize() + 2, "packs generated twice");
	GR_Expect(killed_monsters == test_kills, "map reset");
	T_Damage(self, world, world, 200);
	GR_Expect(self.health == 100, "no spawn grace");
	GR_Expect(gr_live > 0, "lost debris on return");
	GR_Expect(!self.gr_report_pending, "respawn repeated the entry banner");
	GR_Expect(gr_oldest.gr_expires == test_first_deadline, "respawn replaced old debris");
	// Reject a hazard and an occupied fallback, then try the older footprint.
	self.gr_steps = 2;
	self.gr_recent = find(world, targetname, "guard").origin;
	self.gr_previous = '-850 0 24';
	self = spawn();
	self.classname = "trigger_hurt";
	setsize(self, '-32 -32 -24', '32 32 40');
	setorigin(self, test_player.origin);
	self = test_player;
	GR_Expect(GR_ReturnHere() && self.origin_x == -850, "unsafe return");
	self.gr_steps = 0;
	setorigin(self, '-256 0 25');
	GR_Expect(!GR_ReturnHere() && self.origin_x == -256, "entrance fallback failed");
	remove(find(world, classname, "trigger_hurt"));
	// One ordinary relay and one real teleport touch. Duplicate notifications
	// before the timer fires must still generate just one pack per original.
	test_guard = find(world, targetname, "guard");
	GR_Expect(!test_reserve.gr_packed, "pack created in holding pen");
	activator = test_player;
	self = spawn();
	self.target = "guard";
	SUB_UseTargets();
	self.target = "arrival";
	other = test_reserve;
	teleport_touch();
	remove(self);
	if (gr_map_pack > 1)
		GR_Expect(test_guard.gr_ticket && test_reserve.gr_ticket, "missing relay or teleport hook");
	GR_QueueAmbush(test_guard);
	GR_QueueAmbush(test_reserve);
	test_player.flags = test_player.flags | FL_NOTARGET;
	self = timer;
	self.think = GR_TestAmbush;
	// Allow a full server tick after both queued placement timers.
	self.nextthink = time + 0.20;
};

void() GR_TestRun =
{
	local entity timer, grunt, ogre, key, rocket, e, b;
	local float size, n;
	timer = self;
	// Model the trigger bounds around an unnamed waiting monster. The
	// collision fixture has no brush submodels, so invoke the touch below.
	test_reserve = find(world, targetname, "reserve");
	test_reserve.targetname = string_null;
	e = spawn();
	e.classname = "trigger_teleport";
	setsize(e, '-32 -32 -24', '32 32 40');
	setorigin(e, test_reserve.origin);
	size = GR_PackSize();
	if (!cvar("temp1"))
		GR_Expect(size == 6, "expected six monsters per pack by default");
	self = test_player = nextent(world);
	SetNewParms();
	PutClientInServer();
	self.flags = self.flags | FL_NOTARGET;
	GR_Expect(self.weapon == IT_ROCKET_LAUNCHER && self.currentammo == 100, "bad starting loadout");
	GR_Expect(!(self.items & (IT_AXE | IT_SHOTGUN)), "starting guns");
	self.items = self.items | IT_NAILGUN;
	self.weapon = IT_NAILGUN;
	self.ammo_nails = 50;
	W_SetCurrentAmmo();
	GR_Expect(!(self.items & IT_NAILGUN) && !self.ammo_nails && self.weapon == IT_ROCKET_LAUNCHER, "pickup changed weapon");
	for (n = 1; n <= 12; n = n + 1)
	{
		if (n != 9 && n != 11)
		{
			self.impulse = n;
			W_WeaponFrame();
			GR_Expect(!self.impulse && self.weapon == IT_ROCKET_LAUNCHER, "weapon switching");
		}
	}
	GR_Expect(!GR_Award(2,1) && GR_Award(3,1) == "rush/multi.wav", "multi tier");
	GR_Expect(GR_Award(4,1) == "rush/ultra.wav" && GR_Award(8,1) == "rush/rush.wav", "ultra and rush");
	GR_Expect(GR_Award(3,2) == "rush/lust.wav" && GR_Award(4,3) == "rush/rampage.wav", "streak calls");
	GR_Expect(GR_Award(5,4) == "rush/unstoppable.wav", "fourth chain call");
	GR_Expect(GR_Award(5,1) == "rush/massacre.wav" && GR_Award(6,1) == "rush/bath.wav", "massacre and bloodbath");
	GR_Expect(GR_Award(7,1) == "rush/annihilate.wav", "annihilation");
	// Dispatch pack and voice controls even while firing.
	self.attack_finished = time + 1;
	self.impulse = 207;
	W_WeaponFrame();
	GR_Expect(self.gr_muted && !self.impulse, "mute failed");
	self.impulse = 207;
	W_WeaponFrame();
	GR_Expect(!self.gr_muted, "unmute failed");
	for (n = 1; n <= 6; n = n + 1)
	{
		self.impulse = 200 + n;
		W_WeaponFrame();
		GR_Expect(!self.impulse && GR_PackSize() == n, "pack selection failed");
		GR_Expect(gr_map_pack == size, "live pack changed");
	}
	self.impulse = 200;
	W_WeaponFrame();
	GR_Expect(!self.impulse && GR_PackSize() == 6, "status changed selection");
	self.impulse = 200 + size;
	W_WeaponFrame();
	self.attack_finished = time;
	GR_Expect(gr_extras == 2 * (size - 1), "pack count or scripted guard");
	GR_Expect(total_monsters == gr_extras + 4, "bad kill denominator");
	GR_Expect(gr_normal == 4 && self.gr_report_pending, "missing entry report");
	GR_Expect(GR_Percent() == 50 * (size + 1), "baseline percentage");
	self.gr_report_pending = FALSE;
	dprint("GR TEST extra monsters ");
	dprint(ftos(gr_extras));
	dprint("\n");

	key = find(world, classname, "item_key1");
	GR_Expect(key && key.solid == SOLID_TRIGGER, "key failed to settle");
	e = nextent(world);
	while (e)
	{
		if (e.flags & FL_MONSTER)
		{
			GR_Expect(vlen(e.origin - key.origin) >= 32, "key covered");
			b = nextent(e);
			while (b)
			{
				if (b.flags & FL_MONSTER)
					GR_Expect(fabs(e.origin_x - b.origin_x) >= e.maxs_x + b.maxs_x ||
						fabs(e.origin_y - b.origin_y) >= e.maxs_y + b.maxs_y, "overlapping monsters");
				b = nextent(b);
			}
		}
		e = nextent(e);
	}
	grunt = find(world, classname, "monster_army");
	ogre = find(world, classname, "monster_ogre");
	W_Attack();
	rocket = find(world, classname, "missile");
	GR_Expect(rocket && self.ammo_rockets == 100 && self.currentammo == 100, "rocket ammo");
	setorigin(rocket, grunt.origin);
	self = rocket;
	other = grunt;
	T_MissileTouch();
	GR_Expect(killed_monsters == size, "direct hit or splash failed");
	GR_Expect(rocket.gr_gibs == size, "counted pieces instead of gibbed monsters");
	GR_Expect((size >= 3 && test_player.gr_pending == size) || (size < 3 && !test_player.gr_pending), "bad call queue");
	self = test_player;
	GR_Expect(self.gr_laugh_at > time || size < 6, "six kills in one blast must qualify");
	GR_Expect(!self.gr_laugh_at || size >= 6, "too few kills for a laugh");
	GR_EffectsFrame();
	GR_Expect(!self.gr_call_ready, "announcer spoke before blast ended");
	self.gr_call_at = time;
	GR_EffectsFrame();
	if (size >= 3)
	{
		GR_Expect(self.gr_call_ready > time && !self.gr_pending, "award did not play");
		// Finish this reaction before testing the ordinary call queue.
		if (size >= 6)
		{
			self.gr_laugh_at = time;
			GR_PlayerLaugh();
			GR_Expect(self.gr_laugh_at && !self.gr_alt_laugh, "six-kill call interrupted");
			self.gr_laugh_at = 0;
		}
		// A cooling-down laugh still lets an announcer call queue.
		self.gr_laugh_ready = time + 1;
		GR_GradeBlast(rocket);
		self.gr_laugh_ready = 0;
		self.gr_call_at = time;
		GR_Speak();
		GR_Expect(self.gr_pending == size && self.gr_chain == 2, "cooldown queue");
		self.gr_voice_until = time - 1;
		GR_Speak();
		GR_Expect(!self.gr_pending, "stale voice");
	}
	else
		GR_Expect(!self.gr_call_ready, "announced one kill");
	self = rocket;
	GR_Expect(grunt.health == -99 && grunt.solid == SOLID_NOT, "grunt did not gib");
	GR_Expect(gr_live == size * 7 || gr_live == GR_BURST_LIMIT, "wrong gib count");

	// Exactly lethal after the multiplier. The usual ogre threshold is -80.
	T_Damage(ogre, rocket, test_player, 50);
	GR_Expect(ogre.health == -99 && ogre.solid == SOLID_NOT, "ogre did not gib");
	test_kills = killed_monsters;
	test_first_deadline = gr_oldest.gr_expires;
	self = test_player;
	T_Damage(self, rocket, self, 20);
	GR_Expect(self.health == 80, "self damage multiplied");
	GR_Expect(self.gr_best == size, "wrong record");
	// Six singles spanning exactly four seconds qualify even with no
	// multikill chain. An older kill and monster infighting do not count.
	GR_EndStreak();
	GR_RecordKill(self, 9);
	for (n = 0; n < 5; n = n + 1)
		GR_RecordKill(self, 10 + n * 0.8);
	GR_Expect(!self.gr_laugh_at, "old kill still counted");
	GR_RecordKill(grunt, 13.5);
	GR_Expect(!self.gr_laugh_at && !grunt.gr_kill1, "non-player kill counted");
	GR_RecordKill(self, 14);
	GR_Expect(self.gr_laugh_at > 14 && !self.gr_chain, "six singles missed");
	self.gr_laugh_at = time - 3;
	GR_PlayerLaugh();
	GR_Expect(!self.gr_laugh_at && !self.gr_alt_laugh, "stale laugh");
	// Inject synthetic scores into the same grading path, without further kills.
	GR_EndStreak();
	rocket.gr_gibs = 3;
	GR_GradeBlast(rocket);
	GR_Fade();
	GR_Expect(self.gr_shade == 18 && self.gr_chain == 1, "initial tint");
	GR_Expect(!self.gr_laugh_at, "laugh from grading alone");
	GR_ToggleVoice();
	GR_GradeBlast(rocket);
	GR_Fade();
	GR_Expect(!self.gr_laugh_at, "Bloodlust alone scheduled laughter");
	for (n = 0; n < 6; n = n + 1)
		GR_RecordKill(self, time);
	GR_Expect(self.gr_laugh_at > time && !self.gr_pending, "muted player laugh missing");
	GR_Expect(self.gr_shade == 36 && self.gr_chain == 2, "tint stacking");
	GR_Expect(GR_HeatAt(self, self.gr_hold + 1) == 24, "timed decay");
	rocket.gr_gibs = 8;
	self.gr_laugh_at = time + 0.05;
	GR_RecordKill(self, time);
	GR_GradeBlast(rocket);
	GR_Expect(self.gr_laugh_at == time + 0.05 && !self.gr_pending, "queued laugh postponed");
	self.gr_call_ready = time + 1;
	self.gr_laugh_at = time;
	GR_PlayerLaugh();
	GR_Expect(self.gr_laugh_at && !self.gr_alt_laugh, "talked over a live call");
	self.gr_call_ready = time;
	GR_PlayerLaugh();
	GR_Expect(!self.gr_laugh_at && self.gr_alt_laugh && self.gr_laugh_ready == time + 4, "first laugh or cooldown");
	GR_GradeBlast(rocket);
	GR_RecordKill(self, time);
	GR_Expect(!self.gr_laugh_at, "repeated laugh too early");
	GR_Fade();
	GR_Expect(self.gr_best == 8 && self.gr_longest == 4 && !self.gr_pending, "muted scoring");
	GR_Expect(self.gr_shade == GR_MAX_TINT && !GR_HeatAt(self, self.gr_hold + 8), "tint bounds");
	self.gr_hold = time - 9;
	self.gr_chain_until = time - 1;
	self.gr_tint_at = 0;
	GR_Fade();
	GR_Expect(!self.gr_chain && !self.gr_heat && !self.gr_shade, "fade failed");
	self.impulse = 208;
	W_WeaponFrame();
	GR_GradeBlast(rocket);
	GR_Expect(self.gr_chain == 1 && !self.gr_heat, "tint off changed scoring");
	self.impulse = 208;
	W_WeaponFrame();
	GR_ToggleVoice();
	GR_GradeBlast(rocket);
	GR_Expect(self.gr_heat > 0 && self.gr_pending == 8, "voice and tint restored");
	GR_GradeBlast(rocket);
	GR_Expect(!self.gr_laugh_at, "laugh cooldown ignored");
	// Keep fighting during cooldown. A new single kill at the boundary
	// can trigger the second laugh without any new multikill.
	for (n = 1; n < 6; n = n + 1)
		GR_RecordKill(self, time + n * 0.6);
	GR_Expect(!self.gr_laugh_at, "cooldown ended early");
	GR_RecordKill(self, time + 4);
	GR_Expect(self.gr_laugh_at > time + 4 && !self.gr_pending, "no repeat laugh");
	self.gr_laugh_at = self.gr_call_ready = time;
	GR_PlayerLaugh();
	GR_Expect(!self.gr_alt_laugh && self.gr_call_ready > time + 2.78, "alternate laugh");
	self.gr_laugh_at = time + 0.5; // death must cancel any queued laugh
	self.items = self.items | key.items | IT_NAILGUN;
	self.ammo_nails = 37;
	setorigin(self, '-650 0 24');
	self.v_angle_y = 123;
	T_Damage(self, world, world, 200);
	GR_Expect(self.deadflag && self.health <= 0, "player cannot die");
	self = timer;
	self.think = GR_TestReturn;
	self.nextthink = time + GR_RETURN_DELAY + 0.1;
};

void() gr_test =
{
	self.think = GR_TestRun;
	// Exercise the early sign-on case before any regular game frame.
	self.nextthink = time + 0.19;
};
