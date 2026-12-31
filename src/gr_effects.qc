// Gib Rush | Solo resurrection, rocket awards and Bloodlust.
float GR_LAUGH_GAP = 4; // seconds from the last actual laugh
float GR_LAUGH_WINDOW = 4; // six player kills within this many seconds
float GR_REACTION_DELAY = 0.23; // let the blast subside
float GR_ANNOUNCER = 7;
float GR_CALL_GAP = 1.85; // longest call is 1.80 seconds
float GR_CHAIN_WINDOW = 3;
float GR_MAX_TINT = 80;   // Heat cap. GR_Tint applies half as much alpha.
float GR_FADE = 12;       // tint units per second
.float gr_rain_at, gr_laugh_at, gr_laugh_ready;
.float gr_last_laugh, gr_last_scream, gr_last_return_call;
.float gr_idle_at, gr_threat_until;
// Expiry times for the previous five kills, newest first. The next kill
// makes six if the oldest one is still in the rolling window.
.float gr_kill1, gr_kill2, gr_kill3, gr_kill4, gr_kill5;
.float gr_muted, gr_call_at, gr_call_ready, gr_pending;
.float gr_pending_chain, gr_voice_until, gr_duck_until;
.float gr_chain, gr_chain_until, gr_paused_at;
.float gr_no_tint, gr_heat, gr_hold, gr_shade, gr_tint_at;
.entity gr_lethal_rocket;
.float gr_gibs;
.float gr_blast_check, gr_blast_expire, gr_blast_ready, gr_last_joke;
.float gr_quip_ready;

// Channels 5 and 6 leave the player voice and award calls free.
float GR_HEART = 5;
float GR_BREATH = 6;
float GR_PULSE_MAX = 12;
float GR_RECOVER_DELAY = 4;
.float gr_pulse, gr_activity, gr_beat_at, gr_winded, gr_breath_until;

float(entity p, float now) GR_PulseAt =
{
	local float strength;
	strength = p.gr_pulse - (now - p.gr_activity);
	if (strength < 0) return 0;
	return strength;
};

float(float strength) GR_BeatInterval =
{
	// 75 to 150 BPM. One sample contains both halves of a heartbeat.
	return 60 / (75 + 75 * strength / GR_PULSE_MAX);
};

void(entity p, float now, float amount) GR_Stress =
{
	if (p.gr_breath_until > now)
		sound(p, GR_BREATH, "misc/null.wav", 1, ATTN_NONE);
	p.gr_breath_until = 0;
	p.gr_pulse = GR_PulseAt(p, now) + amount;
	if (p.gr_pulse > GR_PULSE_MAX) p.gr_pulse = GR_PULSE_MAX;
	p.gr_activity = now;
	if (p.gr_pulse >= 7) p.gr_winded = TRUE;
};

// Wait for a quiet stretch. Shooting, visible pursuit and submersion
// reset the timer. Damage and kills also stop breath sounds in GR_Stress.
void() GR_IdleBreath =
{
	if (self.waterlevel >= 3 || self.button0 || self.show_hostile > time ||
	    self.gr_threat_until > time || self.pain_finished > time)
	{
		if (self.gr_breath_until > time)
			sound(self, GR_BREATH, "misc/null.wav", 1, ATTN_NONE);
		self.gr_breath_until = self.gr_idle_at = 0;
		return;
	}
	if (self.gr_pulse || self.gr_pending || self.gr_laugh_at ||
	    time < self.gr_call_ready || time < self.gr_breath_until)
	{
		self.gr_idle_at = 0;
		return;
	}
	if (!self.gr_idle_at)
		self.gr_idle_at = time + 18 + random() * 17;
	if (time < self.gr_idle_at) return;

	self.gr_idle_at = 0;
	if (random() < 0.5)
	{
		sound(self, GR_BREATH, "rush/idle.wav", 0.45, ATTN_NORM);
		self.gr_breath_until = time + 3.6;
	}
	else
	{
		sound(self, GR_BREATH, "rush/sigh.wav", 0.42, ATTN_NORM);
		self.gr_breath_until = time + 1.26;
	}
};

// Strong presence even on small speakers. Fade only the last two seconds.
float(float strength) GR_BeatVolume =
{
	if (strength < 2) return strength * 0.4;
	return 0.8 + 0.2 * (strength - 2) / (GR_PULSE_MAX - 2);
};

void(float now) GR_Heartbeat =
{
	local float strength;
	if (!self.gr_pulse) return;
	strength = GR_PulseAt(self, now);
	if (self.gr_winded && now >= self.gr_activity + GR_RECOVER_DELAY &&
	    now >= self.gr_call_ready && !self.gr_laugh_at && !self.gr_pending)
	{
		self.gr_winded = FALSE;
		if (self.waterlevel < 3)
		{
			sound(self, GR_BREATH, "rush/breath.wav", 0.75, ATTN_NORM);
			self.gr_breath_until = now + 3.29;
		}
	}
	if (strength <= 0)
	{
		self.gr_pulse = self.gr_beat_at = self.gr_winded = 0;
		return;
	}
	// Ignore isolated kills. Once audible, let the pulse fade to silence.
	if (!self.gr_beat_at && strength < 4) return;
	if (now < self.gr_beat_at) return;
	sound(self, GR_HEART, "rush/beat.wav", GR_BeatVolume(strength), ATTN_NONE);
	self.gr_beat_at = now + GR_BeatInterval(strength);
};

// Empty slots stay silent and never compete with awards or laughs.
string gr_joke1, gr_joke2, gr_joke3, gr_joke4, gr_joke5;
float gr_joke_count;

// Pack the available clips into consecutive slots at map load so
// optional recordings can be omitted in any combination.
void(string clip) GR_AddGibQuip =
{
	gr_joke_count = gr_joke_count + 1;
	if (gr_joke_count == 1) gr_joke1 = clip;
	else if (gr_joke_count == 2) gr_joke2 = clip;
	else if (gr_joke_count == 3) gr_joke3 = clip;
	else if (gr_joke_count == 4) gr_joke4 = clip;
	else gr_joke5 = clip;
};

void() GR_PrecacheVoice =
{
#ifdef GR_LUDICROUS
	GR_AddGibQuip(precache_sound("rush/ludicrous.wav"));
#endif
#ifdef GR_OVERFLOW
	GR_AddGibQuip(precache_sound("rush/overflow.wav"));
#endif
#ifdef GR_CAPITALG
	GR_AddGibQuip(precache_sound("rush/capitalg.wav"));
#endif
#ifdef GR_HOLYCRAP
	GR_AddGibQuip(precache_sound("rush/holycrap.wav"));
#endif
	GR_AddGibQuip(precache_sound("rush/dude.wav"));
	precache_sound("rush/left10.wav");
	precache_sound("rush/left5.wav");
	precache_sound("rush/left3.wav");
	precache_sound("rush/left2.wav");
	precache_sound("rush/left1.wav");
	precache_sound("rush/beat.wav");
	precache_sound("rush/breath.wav");
	precache_sound("rush/return1.wav");
	precache_sound("rush/return2.wav");
	precache_sound("rush/return3.wav");
	precache_sound("rush/cantstop.wav");
	precache_sound("rush/devil.wav");
	precache_sound("rush/backhell.wav");
	precache_sound("rush/denied.wav");
	precache_sound("rush/idle.wav");
	precache_sound("rush/sigh.wav");
	precache_sound("rush/laugh1.wav");
	precache_sound("rush/laugh2.wav");
	precache_sound("rush/laugh3.wav");
	precache_sound("rush/laugh4.wav");
	precache_sound("rush/laugh5.wav");
	precache_sound("rush/laugh6.wav");
	precache_sound("rush/laugh7.wav");
	precache_sound("rush/laugh8.wav");
	precache_sound("rush/laugh9.wav");
	precache_sound("misc/null.wav");
	precache_sound("rush/multi.wav");
	precache_sound("rush/ultra.wav");
	precache_sound("rush/massacre.wav");
	precache_sound("rush/bath.wav");
	precache_sound("rush/annihilate.wav");
	precache_sound("rush/rush.wav");
	precache_sound("rush/lust.wav");
	precache_sound("rush/rampage.wav");
	precache_sound("rush/unstoppable.wav");
	precache_sound("rush/carnage.wav");
	precache_sound("rush/obliterate.wav");
	precache_sound("rush/armageddon.wav");
	precache_sound("rush/domination.wav");
	precache_sound("rush/relentless.wav");
	precache_sound("rush/godlike.wav");
	precache_sound("rush/immortal.wav");
};

// Streaks count qualifying rockets, not the number of monsters killed.
// Only the four upper ranks earn a single, short center banner.
string(float streak) GR_Milestone =
{
	if (streak == 5) return "rush/domination.wav";
	if (streak == 7) return "rush/relentless.wav";
	if (streak == 10) return "rush/godlike.wav";
	if (streak == 15) return "rush/immortal.wav";
	return string_null;
};

float(float n, float streak) GR_Priority =
{
	// Pair the blast and streak tiers. A smaller hit must not displace
	// a waiting Armageddon or Immortal call.
	if (streak == 15) return 4;
	if (streak == 10) return 3;
	if (streak == 7) return 2;
	if (streak == 5) return 1;
	if (n >= 15) return 4;
	if (n >= 12) return 3;
	if (n >= 10) return 2;
	return 0;
};

string(float n, float streak) GR_Award =
{
	local string milestone;
	if (n < 3) return string_null;
	milestone = GR_Milestone(streak);
	if (milestone) return milestone;
	if (n >= 15) return "rush/armageddon.wav";
	if (n >= 12) return "rush/obliterate.wav";
	if (n >= 10) return "rush/carnage.wav";
	// Give streak milestones a turn, then go back to individual hits.
	if (streak == 2) return "rush/lust.wav";
	if (streak == 3) return "rush/rampage.wav";
	if (streak == 4) return "rush/unstoppable.wav";
	if (n >= 8) return "rush/rush.wav";
	if (n == 7) return "rush/annihilate.wav";
	if (n == 6) return "rush/bath.wav";
	if (n == 5) return "rush/massacre.wav";
	if (n == 4) return "rush/ultra.wav";
	return "rush/multi.wav";
};

// EF_DIMLIGHT also lights nearby walls. Limit it to two visible targets
// near the crosshair and leave any pre-existing lights alone.
entity gr_focus1, gr_focus2;
.float gr_lit;
.float gr_focus_at;

void(entity target) GR_Unlight =
{
	if (!target || !target.gr_lit) return;
	target.effects = target.effects - (target.effects & EF_DIMLIGHT);
	target.gr_lit = FALSE;
};

void() GR_ClearFocus =
{
	GR_Unlight(gr_focus1);
	GR_Unlight(gr_focus2);
	gr_focus1 = gr_focus2 = world;
};

// Called only from PlayerPostThink, outside damage and findradius walks.
void() GR_Focus =
{
	local entity m;
	local vector eye, delta, aim;
	local float score, first, second, depth;

	GR_ClearFocus();
	eye = self.origin + self.view_ofs;
	makevectors(self.v_angle);
	aim = v_forward;
	first = second = 0.75;
	m = findradius(eye, 960);
	while (m)
	{
		if ((m.flags & FL_MONSTER) && m.health > 0 && m.takedamage &&
		    m.modelindex && !(m.effects & (EF_DIMLIGHT | EF_BRIGHTLIGHT)))
		{
			delta = m.origin + (m.mins + m.maxs) * 0.5 - eye;
			depth = delta * aim;
			if (depth > 48)
			{
				score = depth / vlen(delta);
				if (score > second)
				{
					traceline(eye, eye + delta, TRUE, self);
					if (!trace_startsolid && trace_fraction == 1)
					{
						if (score > first)
						{
							gr_focus2 = gr_focus1;
							second = first;
							gr_focus1 = m;
							first = score;
						}
						else
						{
							gr_focus2 = m;
							second = score;
						}
					}
				}
			}
		}
		m = m.chain;
	}
	if (gr_focus1)
	{
		gr_focus1.gr_lit = TRUE;
		gr_focus1.effects = gr_focus1.effects | EF_DIMLIGHT;
	}
	if (gr_focus2)
	{
		gr_focus2.gr_lit = TRUE;
		gr_focus2.effects = gr_focus2.effects | EF_DIMLIGHT;
	}
};

// Local single-player only. QuakeSpasm uses this blend in air, with its
// normal contents colours taking precedence underwater. No fake damage.
// Start on a fresh line. At map load the engine can leave an unterminated
// command in the buffer. Only append the numeric alpha and a newline.
void(float shade) GR_Tint =
{
	if (shade <= 0) GR_ClearFocus();
	// Dedicated servers have no view commands.
	if (!cvar("viewsize")) return;
	if (shade <= 0)
		localcmd("\nv_cshift 130 80 50 0\n");
	else
	{
		localcmd("\nv_cshift 122 44 38 ");
		localcmd(ftos(floor(shade * 0.5))); // at most 40/255
		localcmd("\n");
	}
};

float(entity p, float now) GR_HeatAt =
{
	local float h;
	h = p.gr_heat;
	if (now > p.gr_hold)
		h = h - (now - p.gr_hold) * GR_FADE;
	if (h < 0) return 0;
	return h;
};

void() GR_Fade =
{
	local float shade;
	if (self.gr_chain && time > self.gr_chain_until)
		self.gr_chain = 0;
	if (time < self.gr_tint_at || !self.gr_heat)
		return;
	self.gr_tint_at = time + 0.1;
	shade = floor(GR_HeatAt(self, time));
	if (!shade)
		self.gr_heat = 0;
	if (shade >= 24 && time >= self.gr_focus_at)
	{
		self.gr_focus_at = time + 0.2;
		GR_Focus();
	}
	else if (shade < 24 && self.gr_shade >= 24)
		GR_ClearFocus();
	if (shade != self.gr_shade)
	{
		self.gr_shade = shade;
		GR_Tint(shade);
	}
};

// Only one pending count. A later kill supersedes it, even in one splash.
// Wait for actual placements, since a blocked wave may add nothing.
.float gr_count_at, gr_last_count;

// Schedule after any monster death, including infighting and Chthon.
void() GR_QueueCount =
{
	if (!GR_Active() || !gr_player || gr_player.gr_muted) return;
	if (total_monsters - killed_monsters <= 10)
		gr_player.gr_count_at = time + GR_REACTION_DELAY;
};

void() GR_Countdown =
{
	local float left, duration;
	local string clip;

	if (!self.gr_count_at || time < self.gr_count_at) return;
	if (self.gr_muted || intermission_running)
	{
		self.gr_count_at = 0;
		return;
	}
	if (time < self.gr_call_ready || gr_packs_pending) return;
	if (self.gr_pending && GR_Priority(self.gr_pending, self.gr_pending_chain)) return;
	if (find(world, classname, "gr_reinforcement") || find(world, classname, "gr_ambush"))
	{
		self.gr_count_at = time + 0.25;
		return;
	}

	self.gr_count_at = 0;
	left = total_monsters - killed_monsters;
	if (self.gr_last_count && left >= self.gr_last_count) return;
	if (left == 10)     { clip = "rush/left10.wav"; duration = 2.1; }
	else if (left == 5) { clip = "rush/left5.wav"; duration = 2.1; }
	else if (left == 3) { clip = "rush/left3.wav"; duration = 1.35; }
	else if (left == 2) { clip = "rush/left2.wav"; duration = 1.1; }
	else if (left == 1) { clip = "rush/left1.wav"; duration = 1.2; }
	else return;

	self.gr_last_count = left;
	self.gr_laugh_at = self.gr_pending = self.gr_blast_check = 0;
	if (self.gr_breath_until > time)
		sound(self, GR_BREATH, "misc/null.wav", 1, ATTN_NONE);
	self.gr_breath_until = 0;
	sound(self, GR_ANNOUNCER, clip, 1, ATTN_NONE);
	self.gr_call_ready = time + duration;
	self.gr_duck_until = self.gr_call_ready;
};

// Called once per monster death, independently of rocket gib awards.
// Keep counting through cooldown, but only a new kill can start a laugh.
void(entity p, float now) GR_RecordKill =
{
	if (!GR_Active() || p.classname != "player" || p.deadflag || p.health <= 0)
		return;

	GR_Stress(p, now, 2);
	if (p.gr_kill5 > 0 && p.gr_kill5 >= now)
	{
		// Defer the view check until the deaths have actually thrown
		// their gibs and the rocket has been graded. Coalesce splash kills.
		if (gr_joke_count && !p.gr_muted && now >= p.gr_blast_ready)
		{
			if (!p.gr_blast_check) p.gr_blast_check = now + GR_REACTION_DELAY;
			p.gr_blast_expire = now + 4;
		}
		if (!p.gr_laugh_at && now >= p.gr_laugh_ready)
		{
			if (!GR_Priority(p.gr_pending, p.gr_pending_chain))
				p.gr_pending = 0;
			p.gr_laugh_at = now + GR_REACTION_DELAY;
		}
	}
	p.gr_kill5 = p.gr_kill4;
	p.gr_kill4 = p.gr_kill3;
	p.gr_kill3 = p.gr_kill2;
	p.gr_kill2 = p.gr_kill1;
	p.gr_kill1 = now + GR_LAUGH_WINDOW;
};

// Freeze gameplay timers, but discard queued sounds from the old life.
void() GR_PauseStreak =
{
	self.gr_paused_at = time;
	self.gr_blast_check = 0;
	if (time > self.gr_chain_until) self.gr_chain = 0;
	if (self.gr_beat_at > time)
		sound(self, GR_HEART, "misc/null.wav", 1, ATTN_NONE);
	if (self.gr_breath_until > time)
		sound(self, GR_BREATH, "misc/null.wav", 1, ATTN_NONE);
	self.gr_pulse = self.gr_beat_at = self.gr_winded = self.gr_breath_until = 0;
	self.gr_pending = self.gr_shade = self.gr_tint_at = 0;
	self.gr_rain_at = self.gr_laugh_at = self.gr_duck_until = 0;
	GR_Tint(0);
};

// A button press can shorten the wait. Shift deadlines by the actual
// time spent dead, preserving both the remaining window and tint decay.
void() GR_ResumeStreak =
{
	local float delay;
	if (!self.gr_paused_at) return;
	delay = time - self.gr_paused_at;
	self.gr_paused_at = 0;
	if (self.gr_chain) self.gr_chain_until = self.gr_chain_until + delay;
	if (self.gr_heat) self.gr_hold = self.gr_hold + delay;
	if (self.gr_kill1) self.gr_kill1 = self.gr_kill1 + delay;
	if (self.gr_kill2) self.gr_kill2 = self.gr_kill2 + delay;
	if (self.gr_kill3) self.gr_kill3 = self.gr_kill3 + delay;
	if (self.gr_kill4) self.gr_kill4 = self.gr_kill4 + delay;
	if (self.gr_kill5) self.gr_kill5 = self.gr_kill5 + delay;
	self.gr_progress_at = 0;
};

void() GR_ToggleVoice =
{
	self.impulse = 0;
	self.gr_pending = 0;
	self.gr_blast_check = 0;
	self.gr_count_at = 0;
	self.gr_muted = !self.gr_muted;
	if (self.gr_muted)
	{
		sound(self, GR_ANNOUNCER, "misc/null.wav", 1, ATTN_NONE);
		bprint("Announcer off for this map\n");
	}
	else
		bprint("Announcer on\n");
};

void() GR_ToggleTint =
{
	self.impulse = 0;
	self.gr_no_tint = !self.gr_no_tint;
	self.gr_heat = self.gr_shade = 0;
	GR_Tint(0);
	if (self.gr_no_tint)
		bprint("Bloodlust vision off for this map\n");
	else
		bprint("Bloodlust vision on\n");
};

void(entity p) GR_Banner =
{
	if (!p.netname) return;
	if (p.gr_chain == 5) centerprint(p, "DOMINATION!");
	else if (p.gr_chain == 7) centerprint(p, "RELENTLESS!");
	else if (p.gr_chain == 10) centerprint(p, "GODLIKE!");
	else if (p.gr_chain == 15) centerprint(p, "IMMORTAL!");
	else return;
	if (p.gr_quip_ready < time + cvar("scr_centertime"))
		p.gr_quip_ready = time + cvar("scr_centertime");
	p.gr_progress_at = 0;
};

// Pick from 1..count, skipping the previous choice without rerolling.
float(float count, float last) GR_PickVoice =
{
	local float n;
	if (last) count = count - 1;
	n = 1 + floor(random() * count);
	if (n > count) n = count;
	if (last && n >= last) n = n + 1;
	return n;
};

// Approximate the view on the server. Only walk the bounded debris FIFO
// after a kill burst, never in the damage loop or on every render frame.
// A full queue behind a door or down the previous corridor does not count.
float() GR_GibsInView =
{
	local entity piece;
	local vector eye, delta;
	local float depth, seen;

	if (gr_live < 12) return FALSE;
	eye = self.origin + self.view_ofs;
	makevectors(self.v_angle);
	piece = gr_oldest;
	seen = 0;
	while (piece)
	{
		delta = piece.origin - eye;
		depth = delta * v_forward;
		if (depth > 0 && depth <= 1024 && fabs(delta * v_right) <= depth &&
		    fabs(delta * v_up) <= depth * 0.75)
		{
			traceline(eye, piece.origin, TRUE, self);
			if (!trace_startsolid && trace_fraction == 1)
			{
				seen = seen + 1;
				if (seen >= 12) return TRUE;
			}
		}
		piece = piece.gr_after;
	}
	return FALSE;
};

// Respawn lines and combat quips share a channel and timing only.
void(string clip) GR_PlayLine =
{
	sound(self, GR_ANNOUNCER, clip, 1, ATTN_NONE);
	self.gr_call_ready = time + 2.35;
	if (clip == "rush/dude.wav") self.gr_call_ready = time + 1.5;
#ifdef GR_CAPITALG
	// Give the longer punchline room to finish on the letter G.
	if (clip == "rush/capitalg.wav") self.gr_call_ready = time + 2.85;
#endif
	self.gr_duck_until = self.gr_call_ready;
	self.gr_quip_ready = time + 6;
};

// Wait for the current sound and any queued award. Use one reaction
// per burst so a quip and a laugh do not play back to back.
void() GR_Quips =
{
	if (!self.gr_blast_check) return;
	if (time > self.gr_blast_expire)
	{
		self.gr_blast_check = 0;
		return;
	}
	if (time < self.gr_blast_check || self.gr_muted || self.gr_pending ||
	    time < self.gr_call_ready || time < self.gr_quip_ready ||
	    time < self.gr_breath_until)
		return;
	self.gr_blast_check = 0;
	if (self.gr_laugh_at)
	{
		if (random() < 0.5) return;
	}
	if (!GR_GibsInView()) return;
	self.gr_laugh_at = 0;

	if (gr_joke_count == 1) self.gr_last_joke = 1;
	else self.gr_last_joke = GR_PickVoice(gr_joke_count, self.gr_last_joke);
	if (self.gr_last_joke == 1) GR_PlayLine(gr_joke1);
	else if (self.gr_last_joke == 2) GR_PlayLine(gr_joke2);
	else if (self.gr_last_joke == 3) GR_PlayLine(gr_joke3);
	else if (self.gr_last_joke == 4) GR_PlayLine(gr_joke4);
	else GR_PlayLine(gr_joke5);
	self.gr_blast_ready = time + 6;
};

// One entry per rocket, after both direct and splash damage. Score before
// checking voice settings so a quiet, muted or closely spaced hit still counts.
void(entity rocket) GR_GradeBlast =
{
	local entity p;
	local float n, streak, priority;

	p = rocket.owner;
	n = rocket.gr_gibs;
	if (p.classname != "player" || p.health <= 0 || p.deadflag || n < 3)
		return;
	if (time > p.gr_chain_until)
		p.gr_chain = 0;
	p.gr_chain = p.gr_chain + 1;
	p.gr_chain_until = time + GR_CHAIN_WINDOW;
	GR_Banner(p);
	if (!p.gr_no_tint)
	{
		p.gr_heat = GR_HeatAt(p, time) + 6 * n;
		if (p.gr_heat > GR_MAX_TINT)
			p.gr_heat = GR_MAX_TINT;
		p.gr_hold = time + 0.8;
		p.gr_tint_at = 0;
	}

	if (p.gr_muted) return;
	streak = p.gr_chain;
	priority = GR_Priority(n, streak);

	// One slot only. A major call can wait out a laugh, and a newer
	// milestone can replace it. Ordinary hits still expire quickly.
	if (p.gr_pending && time <= p.gr_voice_until &&
	    GR_Priority(p.gr_pending, p.gr_pending_chain) > priority)
		return;
	if (!priority && p.gr_laugh_at && (time < p.gr_call_ready ||
	    time + GR_REACTION_DELAY > p.gr_laugh_at))
		return;
	p.gr_pending = n;
	p.gr_pending_chain = streak;
	p.gr_call_at = time + GR_REACTION_DELAY;
	p.gr_voice_until = time + 1.30;
	if (priority) p.gr_voice_until = time + GR_CHAIN_WINDOW;
};

// Both reactions use the player's normal voice channel. A pain grunt or
// death sound can interrupt a laugh. The announcer waits for a clear gap.
void() GR_PlayerLaugh =
{
	local float n, duration;
	local string clip;

	if (!self.gr_laugh_at)
		return;
	if (self.deadflag || self.health <= 0 || time > self.gr_laugh_at + 2.5)
	{
		self.gr_laugh_at = 0;
		return;
	}
	if (time < self.gr_laugh_at || time < self.gr_call_ready)
		return;

	if (self.gr_pending && GR_Priority(self.gr_pending, self.gr_pending_chain))
		return;
	self.gr_pending = self.gr_laugh_at = self.gr_blast_check = 0;
	n = GR_PickVoice(9, self.gr_last_laugh);
	self.gr_last_laugh = n;
	if (n == 1)      { clip = "rush/laugh1.wav"; duration = 1.90; }
	else if (n == 2) { clip = "rush/laugh2.wav"; duration = 2.85; }
	else if (n == 3) { clip = "rush/laugh3.wav"; duration = 1.62; }
	else if (n == 4) { clip = "rush/laugh4.wav"; duration = 2.98; }
	else if (n == 5) { clip = "rush/laugh5.wav"; duration = 2.60; }
	else if (n == 6) { clip = "rush/laugh6.wav"; duration = 1.76; }
	else if (n == 7) { clip = "rush/laugh7.wav"; duration = 1.77; }
	else if (n == 8) { clip = "rush/laugh8.wav"; duration = 2.52; }
	else             { clip = "rush/laugh9.wav"; duration = 2.61; }
	sound(self, CHAN_VOICE, clip, 0.92, ATTN_NORM);
	self.gr_call_ready = time + duration;
	self.gr_laugh_ready = time + GR_LAUGH_GAP;
	self.gr_duck_until = self.gr_call_ready;
};

void() GR_Speak =
{
	if (!self.gr_pending)
		return;
	if (self.gr_muted || time > self.gr_voice_until)
	{
		self.gr_pending = 0;
		return;
	}
	if (time < self.gr_call_at || time < self.gr_call_ready)
		return;
	sound(self, GR_ANNOUNCER, GR_Award(self.gr_pending, self.gr_pending_chain), 1, ATTN_NONE);
	self.gr_call_ready = time + GR_CALL_GAP;
	self.gr_duck_until = time + 1.35;
	self.gr_pending = 0;
};

void() GR_BloodRain =
{
	local vector top;
	local float i;
	makevectors(self.v_angle);
	top = self.origin + '0 0 36' + v_forward * 24;
	for (i = -2; i <= 2; i = i + 1)
		particle(top + v_right * (i * 10), '0 0 -128', 73, 24);
};

// Play one reaction per return. Share the cooldown with awards and laughs.
void() GR_ReturnVoice =
{
	local float n;
	local string clip;

	if (!self.gr_muted && random() < 0.4)
	{
		sound(self, CHAN_VOICE, "misc/null.wav", 1, ATTN_NONE);
		n = GR_PickVoice(4, self.gr_last_return_call);
		self.gr_last_return_call = n;
		if (n == 1) clip = "rush/cantstop.wav";
		else if (n == 2) clip = "rush/devil.wav";
		else if (n == 3) clip = "rush/backhell.wav";
		else clip = "rush/denied.wav";
		GR_PlayLine(clip);
		return;
	}

	n = GR_PickVoice(3, self.gr_last_scream);
	self.gr_last_scream = n;
	if (n == 1)
	{
		clip = "rush/return1.wav";
		self.gr_call_ready = time + 2.30;
	}
	else if (n == 2)
	{
		clip = "rush/return2.wav";
		self.gr_call_ready = time + 1.90;
	}
	else
	{
		clip = "rush/return3.wav";
		self.gr_call_ready = time + 2.95;
	}
	sound(self, CHAN_VOICE, clip, 0.96, ATTN_NORM);
};

void() GR_Rebirth =
{
	self.gr_pending = 0;
	// Visual teleport splash only. No damage trigger or second telefrag.
	WriteByte(MSG_BROADCAST, SVC_TEMPENTITY);
	WriteByte(MSG_BROADCAST, TE_TELEPORT);
	WriteCoord(MSG_BROADCAST, self.origin_x);
	WriteCoord(MSG_BROADCAST, self.origin_y);
	WriteCoord(MSG_BROADCAST, self.origin_z);
	// A fast return (including the kill command) can interrupt a call.
	if (time < self.gr_call_ready)
		sound(self, GR_ANNOUNCER, "misc/null.wav", 1, ATTN_NONE);
	sound(self, CHAN_BODY, "player/teledth1.wav", 0.32, ATTN_NORM);
	GR_ReturnVoice();
	self.gr_idle_at = 0;
	self.gr_duck_until = self.gr_call_ready;
	self.gr_laugh_at = 0;
	// The client shows a short red pain tint. Health, armor and aim stay intact.
	self.dmg_inflictor = self;
	self.dmg_take = 10;
	self.punchangle_x = -6;
	GR_BloodRain();
	self.gr_rain_at = time + 0.27;
};

// PlayerPostThink runs after movement. No additional edicts, forced input
// or changes to the normal weapon, death and respawn timers.
void() GR_EffectsFrame =
{
	if (self.gr_rain_at && time >= self.gr_rain_at)
	{
		GR_BloodRain();
		self.gr_rain_at = 0;
	}
	GR_Fade();
	GR_Countdown();
	GR_Speak();
	GR_Quips();
	GR_PlayerLaugh();
	GR_Heartbeat(time);
	GR_IdleBreath();
};
