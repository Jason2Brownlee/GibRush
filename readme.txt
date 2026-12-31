GIB RUSH  0.9.11
A single-player Quake mod by Jason Brownlee

One rocket launcher. Unlimited ammo. Up to six monsters where Quake
put one. Fight your way to the exit or go for 100% kills.

Rockets deal 4x damage to monsters. Gib three or more with one shot
for a multikill. Chain multikills within three seconds for Bloodlust.
As the screen turns red, monsters near your crosshair light up.

Reinforcements can teleport in and knock your kill percentage back
down. If you die, you respawn near the action with your keys.
Dead monsters stay dead.

INSTALL

1. Extract the release ZIP into your Quake folder so gibrush sits
   beside id1. Check that gibrush/progs.dat is there.
2. Start QuakeSpasm with -game gibrush or enter "game gibrush"
   in the console (~).
3. Start a new single-player game and choose your difficulty.

CONFIGURE

Open the console (~) during play. Close it after each impulse and
wait for confirmation.

    skill 0        Easy
    skill 1        Normal
    skill 2        Hard
    skill 3        Nightmare

    impulse 201    Original monsters only, no reinforcements
    impulse 202    Packs of up to two
    impulse 203    Packs of up to three
    impulse 204    Packs of up to four
    impulse 205    Packs of up to five
    impulse 206    Packs of up to six (default)

Skill and pack size take effect on the next map. Enter "restart" to
apply them now and start the current map over. Pack size lasts until
you quit Quake.

    impulse 207    Toggle the announcer and combat quips
    impulse 208    Toggle Bloodlust tint and monster lights

Both toggles take effect immediately and last for the current map.

https://github.com/Jason2Brownlee/GibRush
Jason.Brownlee05@gmail.com

Based on QuakeC 1.06 by id Software. Source included in src/.
