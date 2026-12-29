GIB RUSH  0.8.3
A single-player Quake mod by Jason Brownlee

- Fight packs of monsters and teleporting reinforcements.
- Your only weapon is a rapid-fire rocket launcher with unlimited
  ammo and 4x damage against monsters. Quad Damage stacks.
- Gib three or more monsters with one rocket for a multikill.
  Score another within three seconds for Bloodlust.
- Respawn near where you died. You keep your keys and kills.
  You lose armor and power-ups.

PLAY

Extract the ZIP into your Quake folder so gibrush sits beside id1.
Start QuakeSpasm with -game gibrush, or type "game gibrush" in the
console. Start a new single-player game and pick your usual skill.

MONSTER COUNT

Try the defaults first. Skill sets the starting monsters on each map.
Gib Rush adds walkers in packs of up to six, including the original,
where space allows. Flyers, swimmers and bosses stay at normal numbers.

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

STATS AND EFFECTS

    impulse 200    Show monster counts, pack sizes and personal bests
    impulse 207    Toggle the announcer
    impulse 208    Toggle the red Bloodlust tint

Both toggles apply immediately and last for this map.
Muting the announcer leaves your heartbeat, laughter and breathing on.

https://github.com/Jason2Brownlee/GibRush
Jason.Brownlee05@gmail.com

Based on QuakeC 1.06 by id Software. Source included in src/.
