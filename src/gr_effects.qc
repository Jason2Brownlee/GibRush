// Gib Rush | Solo resurrection, rocket awards and Bloodlust.
float GR_ECHO_A = 5;
float GR_ECHO_B = 6;
float GR_ANNOUNCER = 7;
float GR_CALL_GAP = 1.85; // longest call is 1.80 seconds
float GR_CHAIN_WINDOW = 3;
float GR_MAX_TINT = 80;   // Quake uses a 0..255 blend
float GR_FADE = 12;       // tint units per second
.float gr_echo, gr_echo_at;
.float gr_muted, gr_classic, gr_call_at, gr_call_ready, gr_pending;
.float gr_pending_chain, gr_voice_until, gr_duck_until;
.float gr_chain, gr_chain_until;
.float gr_no_tint, gr_heat, gr_hold, gr_shade, gr_tint_at;
.entity gr_lethal_rocket;
.float gr_gibs;

void() GR_PrecacheVoice =
{
	precache_sound("rush/multi.wav");
	precache_sound("rush/ultra.wav");
	precache_sound("rush/massacre.wav");
	precache_sound("rush/bath.wav");
	precache_sound("rush/annihilate.wav");
	precache_sound("rush/rush.wav");
	precache_sound("rush/lust.wav");
	precache_sound("rush/rampage.wav");
	precache_sound("rush/unstoppable.wav");
	precache_sound("rush/excellent.wav");
	precache_sound("rush/impressive.wav");
	precache_sound("rush/perfect.wav");
	precache_sound("rush/voc_holyshit.wav");
};

string(float n) GR_Title =
{
	if (n >= 8) return "GIB RUSH!";
	if (n == 7) return "ANNIHILATION!";
	if (n == 6) return "BLOODBATH!";
	if (n == 5) return "MASSACRE!";
	if (n == 4) return "ULTRA KILL!";
	return "MULTI KILL!";
};

string(float streak) GR_Rank =
{
	if (streak >= 4) return "UNSTOPPABLE";
	if (streak == 3) return "RAMPAGE";
	return "BLOODLUST";
};

string(float n, float streak, float classic) GR_Award =
{
	if (n < 3) return string_null;
	if (classic)
	{
		if (n >= 8) return "rush/voc_holyshit.wav";
		if (n >= 6) return "rush/perfect.wav";
		if (n >= 4) return "rush/impressive.wav";
		return "rush/excellent.wav";
	}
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

// Local single-player only. QuakeSpasm uses this blend in air, with its
// normal contents colours taking precedence underwater. No fake damage.
// Start on a fresh line. At map load the engine can leave an unterminated
// command in the buffer. Only append the numeric alpha and a newline.
void(float shade) GR_Tint =
{
	// Dedicated servers have no view commands.
	if (!cvar("viewsize")) return;
	if (shade <= 0)
		localcmd("\nv_cshift 130 80 50 0\n");
	else
	{
		localcmd("\nv_cshift 110 0 0 ");
		localcmd(ftos(shade));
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
	if (shade != self.gr_shade)
	{
		self.gr_shade = shade;
		GR_Tint(shade);
	}
};

void() GR_EndStreak =
{
	self.gr_pending = self.gr_chain = self.gr_heat = self.gr_shade = 0;
	self.gr_echo = self.gr_duck_until = 0;
	GR_Tint(0);
};

void() GR_ToggleVoice =
{
	self.impulse = 0;
	self.gr_pending = 0;
	self.gr_muted = !self.gr_muted;
	if (self.gr_muted)
		bprint("Announcer off for this map\n");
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
		bprint("Bloodlust tint off for this map\n");
	else
		bprint("Bloodlust tint on\n");
};

void() GR_SwitchVoice =
{
	self.impulse = self.gr_pending = 0;
	self.gr_classic = !self.gr_classic;
	if (self.gr_classic)
		bprint("OpenArena announcer selected\n");
	else
		bprint("Gib Rush announcer selected\n");
};

void(entity p, float n, float record) GR_Banner =
{
	local string mark;
	// The dedicated test fixture uses an unconnected slot without a name.
	if (!p.netname)
		return;
	mark = "   Best ";
	if (record) mark = "   NEW BEST ";
	if (p.gr_chain > 1 && record)
		centerprint(p, GR_Title(n), "  ", ftos(n), " gibs  NEW BEST!\n", GR_Rank(p.gr_chain), " x", ftos(p.gr_chain));
	else if (p.gr_chain > 1)
		centerprint(p, GR_Title(n), "  ", ftos(n), " gibs\n", GR_Rank(p.gr_chain), " x", ftos(p.gr_chain));
	else
		centerprint(p, GR_Title(n), "\n", ftos(n), " gibs", mark, ftos(p.gr_best));
};

// One entry per rocket, after both direct and splash damage. Score before
// checking voice settings so a quiet, muted or closely spaced hit still counts.
void(entity rocket) GR_GradeBlast =
{
	local entity p;
	local float n, record;

	p = rocket.owner;
	n = rocket.gr_gibs;
	if (p.classname != "player" || p.health <= 0 || p.deadflag || n < 1)
		return;
	record = (n > p.gr_best);
	if (record)
		p.gr_best = n;
	if (n < 3)
		return;
	if (time > p.gr_chain_until)
		p.gr_chain = 0;
	p.gr_chain = p.gr_chain + 1;
	p.gr_chain_until = time + GR_CHAIN_WINDOW;
	if (p.gr_chain > p.gr_longest)
		p.gr_longest = p.gr_chain;
	GR_Banner(p, n, record);
	if (!p.gr_no_tint)
	{
		p.gr_heat = GR_HeatAt(p, time) + 6 * n;
		if (p.gr_heat > GR_MAX_TINT)
			p.gr_heat = GR_MAX_TINT;
		p.gr_hold = time + 0.8;
		p.gr_tint_at = 0;
	}

	// Keep just the latest eligible hit while another phrase is playing.
	// Never play a stale award after the fight. Records get their own title.
	if (p.gr_muted || p.gr_echo)
		return;
	p.gr_pending = n;
	p.gr_pending_chain = p.gr_chain;
	if (record) p.gr_pending_chain = 0;
	p.gr_call_at = time + 0.23;
	p.gr_voice_until = time + 1.30;
};

void() GR_Speak =
{
	if (!self.gr_pending)
		return;
	if (self.gr_muted || self.gr_echo || time > self.gr_voice_until)
	{
		self.gr_pending = 0;
		return;
	}
	if (time < self.gr_call_at || time < self.gr_call_ready)
		return;
	sound(self, GR_ANNOUNCER, GR_Award(self.gr_pending, self.gr_pending_chain, self.gr_classic), 1, ATTN_NONE);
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

void() GR_Rebirth =
{
	self.gr_pending = 0;
	// Visual teleport splash only. No damage trigger or second telefrag.
	WriteByte(MSG_BROADCAST, SVC_TEMPENTITY);
	WriteByte(MSG_BROADCAST, TE_TELEPORT);
	WriteCoord(MSG_BROADCAST, self.origin_x);
	WriteCoord(MSG_BROADCAST, self.origin_y);
	WriteCoord(MSG_BROADCAST, self.origin_z);
	sound(self, CHAN_BODY, "player/teledth1.wav", 0.48, ATTN_NORM);
	sound(self, CHAN_VOICE, "player/lburn1.wav", 0.65, ATTN_NORM);
	// The client shows a short red pain tint. Health, armor and aim stay intact.
	self.dmg_inflictor = self;
	self.dmg_take = 10;
	self.punchangle_x = -6;
	GR_BloodRain();
	self.gr_echo = 1;
	self.gr_echo_at = time + 0.11;
};

// PlayerPostThink runs after movement. No additional edicts, forced input
// or changes to the normal weapon, death and respawn timers.
void() GR_EffectsFrame =
{
	if (self.gr_echo && time >= self.gr_echo_at)
	{
		if (self.gr_echo == 1)
		{
			sound(self, GR_ECHO_A, "player/lburn2.wav", 0.42, ATTN_NORM);
			self.gr_echo = 2;
			self.gr_echo_at = time + 0.16;
		}
		else
		{
			sound(self, GR_ECHO_B, "player/lburn1.wav", 0.28, ATTN_NORM);
			GR_BloodRain();
			self.gr_echo = 0;
		}
	}
	GR_Fade();
	GR_Speak();
};
