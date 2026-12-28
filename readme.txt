GIB RUSH
Single-player rocket mayhem for Quake 1

Fight packs of monsters with unlimited rockets. Collect the keys, find
the secrets and finish the original levels.

CONSOLE COMMANDS

    impulse 200     Show current and next pack sizes and map statistics
    impulse 201     Keep the original monster population
    impulse 202     Up to two monsters per pack
    impulse 203     Up to three monsters per pack
    impulse 204     Up to four monsters per pack (default)
    impulse 205     Up to five monsters per pack
    impulse 206     Up to six monsters per pack (maximum)

Pack size includes the original monster. For example, impulse 204 lets
one grunt become a group of up to four grunts. All settings keep the
rocket, gib and respawn features.

To try the largest packs, enter impulse 206, close the console and
resume play. Wait for confirmation. The next map will use that setting.
To replay this map with the new setting, enter restart after confirmation.
Restarting discards your progress on this map.

Your selection lasts for this session. Dying or loading a save leaves
existing packs intact.

Skill determines the original population. Each pack needs floor space.
Guards awakened by map triggers and walkers arriving by teleporter can
get a pack at that point. Each original gets at most one pack. Flyers,
swimmers and bosses stay as placed. Initial packs and later ambushes
share a limit of 192 extras per map.

MAP STATISTICS

When you enter a map or respawn, look for the count on screen and in
the console. For example, 20 originals plus 40 extras means 60 monsters
(300% of normal). This includes dead monsters. Later ambushes can raise
the total. All extras count toward the end-of-level kill statistics.

Enter impulse 200 to see the latest numbers, the current and next pack
sizes and these statistics.

    Extras from triggers   Copies added by triggers or teleporters
    Respawns               Times you have returned to play on this map
    Debris live            Monster heads and loose gibs currently active
    Peak                   Most debris pieces active at once
    Recycled               Old pieces removed to make room for new ones
    Skipped                Pieces suppressed by the per-frame limit

GAMEPLAY

* The rocket launcher fires every 0.55 seconds and deals four times
  normal damage to monsters. Watch your own splash damage. A Quad
  pickup stacks with the boost and increases self-damage too.
* Both launchers share the unlimited rocket supply. Press 7 to switch
  back to the rocket launcher.
* A lethal rocket hit gibs any monster with a gib death. A typical kill
  throws six chunks and a head. Gibs survive respawns and stay for up to
  three minutes of game time. New pieces replace the oldest at 256
  active pieces. Up to 28 pieces can appear per server frame.
* After about 1.25 seconds you respawn at the level entrance with 100
  health and two seconds of protection. You keep weapons, ammunition
  and unspent keys. You lose armor and temporary powers. Dead monsters
  stay dead and the map keeps running.

Start a fresh map when upgrading from 0.1.x.

SOURCE

Source included in src/.
Based on QuakeC 1.06 by id Software. Unofficial single-player mod.
