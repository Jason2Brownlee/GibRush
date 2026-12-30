GIB RUSH  0.9.9
A single-player Quake mod by Jason Brownlee

One rocket launcher. Unlimited ammo. Up to six monsters where Quake
put one. Reach the exit or go for 100% kills. Watch out for the next
wave just when you think you've cleared the map.

PLAY

Extract the release ZIP into your Quake folder so gibrush sits beside
id1. Start QuakeSpasm with -game gibrush, or type "game gibrush" in the
console. Start a new single-player game and pick your usual skill.

Your rocket launcher fires every 0.55 seconds. Direct hits and splash
deal 4x damage to monsters. Quad Damage stacks. The HUD stays at 100
rockets. Weapon and ammo pickups and dropped backpacks are gone. Walk
over the old pickup spots to fire any map triggers attached to them.
Health, armor, keys and power-ups still work.

MULTIKILLS AND STREAKS

Gib at least three monsters with one rocket for a multikill. The direct
hit and splash count together. Each qualifying rocket adds one to your
streak and gives you three seconds to land the next multikill. Smaller
hits neither extend nor break the streak.

    GIBS PER ROCKET              MULTIKILLS IN A ROW
      3      Multi Kill             2    Bloodlust
      4      Ultra Kill             3    Rampage
      5      Massacre               4    Unstoppable
      6      Bloodbath              5    Domination
      7      Annihilation           7    Relentless
      8-9    Gib Rush              10    Godlike
     10-11   Carnage               15    Immortal
     12-14   Obliteration
     15+     Armageddon

The announcer can call the hit or the streak. Big awards take priority
and some calls get skipped in a busy fight. Only Domination, Relentless,
Godlike and Immortal flash in the center when you reach them.

Death pauses the streak clock. If you die with a second left, you get
that second back when you respawn. The red tint and recent kill history
resume too. The streak starts over on a new map. Your best rocket and
longest streak carry through normal level exits. Use impulse 200 to
check them.

BACK FROM HELL

You always gib. You return automatically after about 1.25 seconds with
100 health, your keys and two seconds of protection. You lose armor
and temporary power-ups. Dead monsters stay dead. Monsters chasing you
can pick up the chase as soon as you're back.

Gib Rush tries the death spot and your recent footsteps first. If
blocked, you may telefrag a nearby monster. The game checks nearby
ground before falling back to the map entrance.

MONSTERS

The console reports pack size and population once on map entry.
"Monsters" in the upper left shows the percentage killed, rounded down.
New ambushes and reinforcements increase the total, so the percentage
can drop. You can still use the exit before reaching 100%.

Packs include the original walker and as many copies as will fit.
Flyers, swimmers and bosses keep their original numbers. Scripted
packs can spring out mid-map. The limit is 192 extra pack monsters.

With packs enabled, every 12 walkers you kill can bring in up to four
more, one at a time. Reinforcements don't count toward the next wave.
There are up to 12 waves per map. Blocked arrivals can be skipped.

SOUND AND EFFECTS

Multikills redden the screen. Kills and damage raise your heartbeat.
Six kills in four seconds can trigger one of five laughs, even across
several rockets. After a fight you may hear heavy breathing. During
quiet stretches you may hear a breath or sigh.

Kill six monsters in four seconds with at least 12 gib pieces in view
and you may hear "Ludicrous gibs!", "Packet overflow!" or "It's gibs
with a capital G!" instead of a laugh. These voice-only quips wait
for a gap in the awards. The announcer picks one at random and skips
the last one you heard. Respawns have their own screams and lines.

You may hear "Holy crap!" when four walkers arrive in six seconds
or three heavy monsters arrive in four seconds. Fiends, Shamblers,
Vores, Death Knights and Ogres all count as heavy. A map opening with
100 or more extras or a pack of three or more heavy monsters can also
trigger the line. It plays at most once every eight seconds.

Gibs last up to three minutes. The game keeps up to 256 pieces and
creates at most 28 per frame. Older pieces make way for new ones.

CONSOLE COMMANDS

Open the console (~) to change skill or pack size.

    skill 0        Easy
    skill 1        Normal
    skill 2        Hard
    skill 3        Nightmare (same monster spawns as Hard)

    impulse 201    Original monsters only, no reinforcements
    impulse 202    Packs of up to two
    impulse 203    Packs of up to three
    impulse 204    Packs of up to four
    impulse 205    Packs of up to five
    impulse 206    Packs of up to six (default)

After an impulse, close the console and wait for confirmation.
Pack size lasts for the session. Both settings take effect on the
next map. To apply them now, type "restart" in the console.
This resets your progress on the current map.

    impulse 200    Show counts, pack sizes, records and debris stats
    impulse 207    Toggle the announcer and combat quips
    impulse 208    Toggle the red Bloodlust tint

Both toggles apply immediately and last for this map. Muting the
announcer leaves screams, laughter, breathing and heartbeat on.

https://github.com/Jason2Brownlee/GibRush
Jason.Brownlee05@gmail.com

Based on QuakeC 1.06 by id Software. Source included in src/.
