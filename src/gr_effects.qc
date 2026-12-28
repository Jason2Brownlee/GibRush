// Gib Rush | Single-player resurrection and one-rocket awards.
// Use separate player channels so subsequent sounds do not cut off the
// weapon or the screams. NetQuake supports channels 0 through 7.
float GR_ECHO_A = 5;
float GR_ECHO_B = 6;
float GR_ANNOUNCER = 7;
float GR_CALL_GAP = 5;
.float gr_echo, gr_echo_at;
.float gr_muted, gr_call_at, gr_call_ready, gr_pending;
.entity gr_lethal_rocket;
.float gr_gibs;

void() GR_PrecacheVoice =
{
	precache_sound("gibrush/excellent.wav");
	precache_sound("gibrush/impressive.wav");
	precache_sound("gibrush/perfect.wav");
	precache_sound("gibrush/voc_holyshit.wav");
};

string(float n) GR_Award =
{
	if (n >= 10)
		return "gibrush/voc_holyshit.wav";
	if (n >= 8)
		return "gibrush/perfect.wav";
	if (n >= 6)
		return "gibrush/impressive.wav";
	if (n >= 4)
		return "gibrush/excellent.wav";
	return string_null;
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

// Called once after direct and radius damage. Never add unrelated kills
// or combine several rockets. Let the initial explosion subside first.
void(entity rocket) GR_GradeBlast =
{
	local entity p;
	p = rocket.owner;
	if (p.classname != "player" || p.health <= 0 || p.gr_muted || p.gr_echo)
		return;
	if (time < p.gr_call_ready || !GR_Award(rocket.gr_gibs))
		return;
	if (rocket.gr_gibs <= p.gr_pending)
		return;
	if (!p.gr_pending)
		p.gr_call_at = time + 0.32;
	p.gr_pending = rocket.gr_gibs;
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
	if (self.gr_pending && time >= self.gr_call_at)
	{
		if (!self.gr_muted && !self.gr_echo)
		{
			sound(self, GR_ANNOUNCER, GR_Award(self.gr_pending), 1, ATTN_NONE);
			self.gr_call_ready = time + GR_CALL_GAP;
		}
		self.gr_pending = 0;
	}
};
