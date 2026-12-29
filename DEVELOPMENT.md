# Working on Gib Rush

## 0.8.0 heartbeat, reinforcements and player gibs

### Heartbeat and recovery

In [gr_effects.qc](src/gr_effects.qc), `GR_Stress` adds two points per player kill. A surviving hit adds 1.5 points, or four for at least 25 damage after armor. Invulnerability and spawn protection prevent this increase. Pulse strength falls by one point per second and caps at 12. It starts sounding at four points. `GR_Heartbeat` varies both the volume and the spacing of a single double beat on channel 5. The target rate ranges from 75 to 150 BPM, rounded to the next server frame.

At seven points the player needs to catch his breath. After four quiet seconds, the original recovery breaths and a softer sigh of relief play on channel 6, once any laugh or announcement has finished. Further combat cuts the breath short. Death clears both effects. The heartbeat and recovery WAVs were made with OpenAI Sound, then trimmed and mixed for the game. Keep the beat under 0.4 seconds. The recovery clip runs for 3.28 seconds.

In 0.8.1 each thump is pitched down separately, with added bass at 74 and 88 Hz. A layer of the 0.8.0 recording keeps the attack audible on smaller speakers. The two hit times and sample duration are unchanged. `GR_BeatVolume` keeps the pulse at 80–100% until the final two seconds of decay. While it is at that level, `W_FireRocket` reduces the launch sound to 55%. The explosion, master volume and other game sounds are unchanged.

### Reinforcements

Tune `GR_WAVE_KILLS`, `GR_WAVE_SIZE`, `GR_WAVE_LIMIT` and `GR_WAVE_CLEARANCE` in [gibrush.qc](src/gibrush.qc). The default is four walkers per 12 player kills of eligible walkers. The count survives death. Pack size one disables waves. Reinforcement kills count for awards and level completion but cannot earn a wave. At most 12 waves can be requested per map, even if every placement fails.

`GR_WaveKill` copies the last victim's fighting data, model name, hull and location before the death routine turns it into a head. A timer waits 0.85 seconds, then `GR_WaveThink` tries the outer rings at least 192 units away from the player. One walker arrives at a time. The next attempt follows after `GR_WAVE_GAP` (1.8 seconds). A blocked arrival gets one retry 1.4 seconds later with fresh bearings, then the wave moves on. Each wave lasts about six seconds on open ground. Multiple waves can overlap. The timer skips placement while the player is dead and cancels on intermission. Only a successful placement increases the kill total. No wave fires map targets or extends the original pack budget.

After the hull settles, `GR_ClearArrival` checks clearance along the next quarter-second of player motion. `GR_WakeCopy` calls the stock `spawn_tfog` for the splash and sound at the successful landing point. It never calls `spawn_tdeath` or moves the player. Only the monster itself can attack. Map teleporters retain their usual behavior.

### Player death

In solo play, even an exactly lethal hit or the console `kill` command goes through `GibPlayer`. `GR_Shatter` throws the player head upward and sprays blood. After 0.09 seconds `GR_Aftershock` throws up to ten faster pieces at the death site. Both bursts share the normal debris limits. The second burst has a fresh chance to allocate pieces if the killing rocket filled the first frame. The head remains the client entity. The respawn position is recorded before either burst.

## 0.6.0 player voice

The four new vocal effects are original nonverbal takes made with OpenAI Sound. [gr_effects.qc](src/gr_effects.qc) plays them on the player's normal `CHAN_VOICE` channel with normal attenuation. Pain and death sounds can interrupt a laugh. The announcer stays on channel 7. Muting it with `impulse 207` leaves both player reactions enabled.

`GR_Rebirth` alternates `return1.wav` and `return2.wav` on successive deaths. A quiet double is mixed into each scream. The second blood spray still comes 0.27 seconds after the first. On a fast respawn, the mod clears an unfinished announcement with Quake's silent sample.

In 0.6.2, `Killed` calls `GR_RecordKill` once per monster. Only kills credited to the living solo player count. Five expiry times on the player cover the previous five kills. If the oldest is still valid when the next kill arrives, six kills fit within `GR_LAUGH_WINDOW` (four seconds, including the boundary). This works across individual hits and non-gib deaths. Bloodlust and multikill awards still use `GR_GradeBlast`.

`GR_LAUGH_GAP` sets a four-second minimum between laughs. The window keeps moving during cooldown, and a fresh kill must trigger the next laugh. Death clears the window and cancels a queued reaction. If the triggering shot earns an announcement and the voice is free, the announcement plays first. Later shots cannot postpone the laugh. `GR_PlayerLaugh` alternates `laugh1.wav` and `laugh2.wav` and discards reactions delayed by more than 2.5 seconds.

The player and announcer share the `gr_call_ready` deadline. When replacing a WAV, check the deadlines against its duration and keep the filename in the packaging manifest.

## 0.5.0 multikills, records and Bloodlust

[gr_effects.qc](src/gr_effects.qc) scores one rocket at a time before applying voice settings. Three or more gibbed monsters earn a center print. `GR_Title` and `GR_Award` select the text and voice. The second, third and fourth qualifying shots within `GR_CHAIN_WINDOW` seconds of the previous one earn Bloodlust, Rampage and Unstoppable. Among announcer calls, new single-shot records get priority. `GR_Speak` lets the explosion play for 0.23 seconds, spaces lines at least 1.85 seconds apart and drops pending lines older than 1.3 seconds. Only the newest pending hit is kept.

The player holds the best rocket and longest streak. `SetChangeParms` passes them through spare slots 10 and 11. `PutClientInServer` restores both before gear resets on map changes, and keeps the current fields on resurrection. A fresh game starts a new run. There is no separate record file.

`GR_HeatAt` gives each qualifying blast six blend units per gib, capped at 80 of 255. The tint holds for 0.8 seconds then fades at 12 units per second. `GR_Fade` updates QuakeSpasm's local `v_cshift` at about 10 Hz or less, only when the shade changes. Liquids take precedence. Death, level entry, intermission and disconnect clear the blend. The tint respects engine colour settings. To manually clear it, use `v_cshift 130 80 50 0`.

The runtime mixes in `sound/rush/` use mono PCM at 44.1 kHz. Voice peaks were already near full scale, so the new mixes use compression. `W_FireRocket` lowers the launch sample to 62% for 1.35 seconds during a call and for the duration of a player reaction. The master volume stays unchanged. Test the balance with held fire. Impulse 207 toggles the announcer and impulse 208 toggles the tint.

## 0.4.0 rockets, resurrection and announcer

[gr_effects.qc](src/gr_effects.qc) holds the resurrection sequence and voice cues. `GR_Rebirth` plays Quake's telefrag sample and a player scream, emits a teleport splash, nudges the view and sets a cosmetic damage flash. `GR_EffectsFrame` repeats the blood rain. The player keeps aiming and takes no actual damage from these effects.

`T_Damage` tags a monster's lethal player rocket. `ThrowHead` credits that rocket once before the debris cap applies. `T_MissileTouch` grades the blast after direct and splash damage. Only gib deaths count. The announcer uses channel 7, waits 0.23 seconds for the explosion and skips calls during death and the resurrection sequence. Adjust tiers in `GR_Award` and spacing in `GR_CALL_GAP`. Impulse 207 toggles the player's map-local mute flag and cancels any pending line.

`W_WeaponFrame` consumes selection and cycle impulses. `W_SetCurrentAmmo` reapplies `GR_Loadout` after pickups so the map can still run pickup triggers without giving the player a second gun. These changes only apply to solo play.

The manifest in [scripts/project.py](scripts/project.py) installs [nine announcer clips and six player sounds](sound/rush/) created with OpenAI Sound alongside the compiled mod. Keep the sound directory with the project when testing or distributing it.

## 0.3.0 resurrection

`GR_MarkDeath` saves the fatal hit position and view yaw before corpse physics. `GR_Footstep` remembers two dry, grounded positions at least 64 units apart. Once `PutClientInServer` restores the player hull, `GR_ReturnHere` tries the death site, those footprints, then the level entrance. It rejects large drops, occupied space, liquids, moving floors and several dangerous trigger types. A clear floor can still be in the path of a crusher or a projectile.


## 0.2.0 population reports, ambushes and persistent gibs

Start a fresh map after upgrading. The new fields track the original population, pending ambushes and a queue of expiring gibs. The mod needs no extra engine settings.

`GR_PlacePacks` records the skill-filtered `total_monsters` as `gr_normal` before adding copies. `GR_Percent` rounds the ratio of the current total to that baseline to a whole percentage. On a zero-monster map the report omits the percentage. `GR_PlacePacks` queues the center print once per map before checking the pack size. `PlayerPostThink` sends it on the first playable frame after sign-on. Respawns send the count to the console only. The console and `impulse 200` share `GR_ReportPopulation`.

## 0.1.1 pack controls

`W_WeaponFrame` handles impulses 200–206 before the attack cooldown. The status command (200) prints the current and next pack sizes. Impulses 201–206 set the next pack size using the existing `temp1` variable. `GR_PlacePacks` records the initial setting in `gr_map_pack` once per map. The server processes impulses when play resumes, so wait for the confirmation before restarting a map. The tests exercise all seven impulses during weapon cooldown.

## 0.1.0 baseline

The starting point is the supplied `progs106.zip`. Its SHA-256 is
`73fed47f2a1cc1f70acd29e72ed0b7304d2aef819275b3cd86de4c59adb855ef`.
The original binary is excluded. The project retains the 1.06 sources, including the files outside the original compile list. [src/progs.src](src/progs.src) defines the build order. The supplied ZIP had no license file. This project makes no new licensing claim over id Software’s code. Review the distribution terms before publishing.

## Where to edit

Start with the constants at the top of [gibrush.qc](src/gibrush.qc). Search for `GR_` and `gr_` in the original files to follow the calls. Keep changes to stock files small so future revisions can be compared with the 1.06 source.

| File | Changes |
| --- | --- |
| [gibrush.qc](src/gibrush.qc) | Single-player settings, shared rocket reserve, respawn, debris accounting and console statistics |
| [gr_packs.qc](src/gr_packs.qc) | Placement tests, copies, delayed ambushes and updates to the kill total |
| [monsters.qc](src/monsters.qc), [shalrath.qc](src/shalrath.qc) | Mark eligible walkers, start vores with other walkers, count each fish once in solo play |
| [client.qc](src/client.qc) | Place packs once, equip the launcher, replace solo restart and handle the return timer |
| [player.qc](src/player.qc) | Start the death timer, free the solo debug variable and route heads and chunks through shared limits |
| [weapons.qc](src/weapons.qc), [items.qc](src/items.qc) | Fire rate, rocket lock, pickup behavior and impulses 200–208 |
| [combat.qc](src/combat.qc) | Boost direct and splash damage, force gib thresholds on lethal rockets and check respawn protection |
| [triggers.qc](src/triggers.qc) | Queue an ambush after a walker teleports |
| [world.qc](src/world.qc) | Expire debris from the oldest end of the queue in StartFrame |
| [defs.qc](src/defs.qc) | Declare droptofloor with zero arguments and allow multi-string bprint and centerprint calls |
| [progs.src](src/progs.src) | Compile the three Gib Rush modules after subs.qc |

## Placement and map logic

Quake filters map entities by difficulty. Each surviving walker marks itself after its stock floor check. On the first call to `PutClientInServer`, the map items have settled and the engine has yet to send the kill total. This is the window for adding monsters. Solo items schedule their drop at 0.15 seconds, safely inside the second 0.1-second settling frame. Scheduling at exactly 0.2 can round past that frame and leave a key vulnerable to an early clone. The saved `gr_placed` flag prevents a second pass on death.

`GR_Fill` tries 16 close positions on two rings sized to the monster. When those fill up, it tries up to 36 more positions on three rotated rings, out to 288 units. For distant spots it checks for floor midway across the gap. A clear line and midpoint are heuristics. They cannot guarantee a walkable path on every map.

The probe uses the same hull as the original. Checks cover ground support, step height, floor contents, items, the player start, teleporters, exits and hurt triggers. A failed probe is reused, then removed. Initial packs and triggered ambushes share a budget of 192 extras, with up to 48 more reserved for reinforcements.

A successful probe receives the original's precached model, attack functions, movement functions, health and ambush bits. It starts standing. Only the original can walk its patrol or fire a map target. Initial placement skips named monsters, those with non-patrol targets or kill targets, and those waiting on a teleport pad. Calling a monster constructor here would attempt to precache during play.

### Triggered walkers

`monster_use` queues a pack when a player successfully wakes a monster through a map target. `teleport_touch` queues one at the arrival point. A short-lived timer runs `GR_AmbushThink` after the trigger code has finished so that placement cannot overwrite a rocket's active `findradius` chain. It checks that the original is still a live walker and still owns the timer. A walker on a teleport pad can try again on arrival.

`gr_ticket` merges simultaneous events. `gr_packed` prevents repeat packs, and only originals have `gr_seed_health`. Copies get the original's starting health and can join its attack. Placement keeps clear of both the player and the entrance. Opening a door alone does not invoke either hook.

Each successful copy increases `total_monsters`. For a pack added after sign-on, `svc_updatestat` sends the new `STAT_TOTALMONSTERS` to the client. The original `Killed` path counts each death. No kill is awarded for placing a copy.

## Combat and limits

- The launcher fires every 0.55 seconds. The multiplier is applied inside `T_Damage` after the stock radius and distance checks. QuakeC assignment can bind more tightly than logical AND. Keep the parentheses around the whole `gr_rocket` expression.
- A lethal boosted hit sets monster health to -99 before the stock kill path. Quake still handles kill counts, targets and each monster's death routine. Real Quad is a separate multiplier. The rocket boost leaves player damage and shootable switches alone.
- Each usual three-chunk death can produce six loose pieces plus a head. The queue holds up to 256 active pieces for 180 seconds of game time. At capacity, `GR_DropOldest` frees a slot for each new piece. Pieces beyond 28 in one server frame are skipped. Tune `GR_DEBRIS_LIMIT`, `GR_GIB_LIFE` and `GR_BURST_LIMIT` in `src/gibrush.qc`. Only queue code should remove tracked pieces. A gibbed player's head is the player entity and must never be removed.
- `temp1` was a death-animation debug override. In single-player it selects pack size at map load. Use `PACK=0` to try changes to `GR_DEFAULT_PACK`. A pack of one leaves the other mod rules active.

## Build and verify

Run `make build` and inspect `build/compile.log`. A compiler error or incompatible binary header fails the build. The 1996 sources produce existing warnings, including unused locals, missing return values and callback signatures. Compare new warnings with a previous build.

The optional `make compiler` target builds the pinned [FTEQCC source](https://deb.debian.org/debian/pool/main/f/fteqcc/) locally. Set `QCC` to bypass downloading. The toolchain uses a C compiler, zlib, curl, tar and shasum or sha256sum.

`make test` needs QuakeSpasm and the full game data. It makes a temporary game directory, links your id1 folder, generates a flat collision-only map and compiles [scenarios.qc](tests/scenarios.qc) into a separate test binary. It starts a dedicated process with listening disabled by the test configuration. Two inactive player slots let physics advance. The script drives the first slot with solo rules, checks the default of six and explicit packs of 1, 4 and 6 and exits. Test code never enters a release.

The scenarios cover hull overlap, a nearby key, a named guard, a simulated holding pad and teleport touch, duplicate triggers, updated population totals, direct and splash kills, an exactly lethal ogre hit, ordinary self-damage, held-fire respawn, retained keys, weapon lock, award tiers, mute, cooldown, respawn audio, laugh timing and cancellation, heartbeat ramp and fade, breath interruption, exactly lethal player gibs, outer ring placement, blocked waves and retries, staggered fog effects and running clearance, nonrecursive reinforcements, transition key removal and debris recycling and expiry. The expiry check advances the cleanup time directly. The tests simulate key ownership and rocket impact. They do not exercise input, rendering, campaign puzzles or a real network connection.

For a manual pass on a new build, try the following.

1. Run `make run MAP=e1m1 SKILL=1 PACK=6`. Fire through the first group. Check the center and console counts and the ammo display and try switching with number keys and the mouse wheel. Confirm the launcher stays equipped. Try three- and four-gib hits with the announcer on and off. Check the streak, tint fade and record on the next level.
2. Pick up a key, open a route and die while holding fire. Verify that the monster count stays off the screen when you return. Check your location, facing, scream, blood shower, surviving key, kill total and brief protection. Try two deaths to compare the screams. Mute the announcer and kill six monsters in four seconds to hear the laugh. Try single kills, pairs and one large blast. Keep killing after the cooldown to hear the other take. Try a lava death to check the fallback. Try `kill` too. Check for the second burst of gibs. Listen for a slowing heartbeat and a single recovery breath after a big fight. Use `impulse 200` to check the reinforcement count.
3. Use `impulse 200` during a crowd fight and a few seconds later. Check that the first gibs survive a death and that the recycled count rises as the queue fills. Check a quiet area again after three minutes of game time. Look for blocked doors, stuck packs, missing items and actual packet overflow messages.
4. Save and reload mid-fight. Finish a level and check the next map. Try E1M7 and the final map for scripted boss progression.

A developer warning about exceeding the original 1,024-byte packet size can appear on large fights. QuakeSpasm's local limit is higher. An actual overflow, missing actors or a slowdown warrants a smaller pack and a report with map, skill, engine version and location.

## 0.2.0 test record

Linux checks used FTEQCC and an instrumented QuakeSpasm 0.97.0 server with synthetic maps and placeholder models. The QuakeC code ran in the engine's VM with server physics and message writing enabled.

- Pack sizes 1, 4 and 6 passed. At size 4 the synthetic map started with 4 originals and 6 extras. The relay and teleporter each added 3. The two client stat messages carried totals of 13 and 16.
- With 295 monsters in one visible area, 11 waves of 24 kills filled the 256-piece queue and recycled older debris. The largest observed local update was 4,698 bytes.
- In a separate run with held fire, the entry and respawn messages reported 270 monsters, 346% of normal (78 originals plus 192 extras). Keys and kills survived respawn. The largest observed local update was 6,048 bytes.

These fixtures do not cover the macOS renderer, campaign scripts, saves or every map's packet load.

## Historical prototype test record

The 0.1.0 build was checked on Linux with FTEQCC 20251105 and an instrumented QuakeSpasm 0.97.0 server. The fixture supplied a flat BSP and placeholder model bounds. It used the engine’s QuakeC interpreter, collision, physics and entity message writer. No retail game assets were available.

- The three automated pack sizes passed. A direct hit killed the grunt group. An exactly lethal hit gibbed the ogre. The debris counter returned to zero.
- In a separate stress run, 103 map monsters plus 192 extras shared one visible area. Four bursts of 24 kills reached the 72-piece cap. The largest measured local update was 3,562 bytes.
- A simulation using the compiled release with 270 monsters, ten walker types and held fire exercised real projectile travel and key pickup. The player died with 27 kills and returned with the same kill count and key. The largest measured local update was 4,030 bytes.

These are synthetic server checks. The macOS app, campaign routes, audiovisual result, save/load behavior and performance on community maps still need playtesting.

## Publish or continue in another chat

`make snapshot` creates a clean source project from the working tree, including uncommitted code. Upload that ZIP with the map, skill, pack size, observations and desired change. It omits your local paths, PAKs, saves, compiler and build results. Extend the file list in [scripts/project.py](scripts/project.py) if you add another kind of file.

For release steps, see [README.md](README.md#release). The release target adds the Makefile version to `readme.txt`. The mod homepage is in both READMEs.
