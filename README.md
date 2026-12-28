# Gib Rush

Gib Rush is a single-player Quake 1 mod built on QuakeC 1.06. Fight packs of monsters with an infinite rocket launcher while you collect keys, find secrets and complete the original levels.

## Console commands

**Enter `impulse 206` for the largest packs.** Close the console and resume play until you see the confirmation. Your selection applies when the next map starts. To replay the current map with the new setting, enter `restart` after confirmation. Restarting discards current map progress.

| Command | Effect |
| --- | --- |
| `impulse 200` | Show this map's pack size, the next setting and map statistics |
| `impulse 201` | Original monster population with all other mod features |
| `impulse 202` | Up to two monsters per pack |
| `impulse 203` | Up to three monsters per pack |
| `impulse 204` | Up to four monsters per pack (default) |
| `impulse 205` | Up to five monsters per pack |
| `impulse 206` | Up to six monsters per pack (maximum) |

The number includes the original monster. For example, `impulse 204` allows one grunt and up to three extra grunts. Pack selection lasts for the current session. Dying or loading a save leaves existing packs intact.

To put the maximum setting on a key, use `bind p "impulse 206"`. This replaces any existing binding on P.

## Monster counts and ambushes

At map start and after each death, the center of the screen shows the actual population so far. For example, a map with 20 original monsters and 40 successful additions shows

```text
60 monsters (300% of normal)
+40 extra so far
```

The console also prints the original count, extras, total and percentage. The total includes dead monsters. **Every extra counts toward the end-of-level kill total**, including extras that arrive later. You can check the latest count with `impulse 200`.

Skill determines the original population. Most walkers get their pack at map start. A guard awakened by a map trigger or a monster arriving through a teleporter can get its pack then, using this map's pack size. Each original gets at most one pack. Only the original can fire its scripted targets.

Copies need clear floor space. Flyers, swimmers and bosses stay as placed. A door that simply reveals monsters may already have a pack behind it. The map shares a limit of 192 extras across initial packs and ambushes. Once the limit is reached, later ambushes keep their original size.

## Check the results

Enter `impulse 200` in the Quake console to print statistics for the current map.

| Statistic | Meaning |
| --- | --- |
| Original, extra, total and percentage | Map population for this skill, including kills and any later additions |
| Extras from triggers | How many of the extras came from triggered or teleported monsters |
| Respawns | Times you have returned to play on this map |
| Debris live | Monster heads and loose gibs currently counted against the limit |
| Peak | Highest number of those pieces active at once |
| Recycled | Older pieces removed to make room for new gibs |
| Skipped | New pieces suppressed by the per-frame limit |

## Gameplay

- Rockets fire every 0.55 seconds and deal four times normal damage to monsters. Your own splash damage still hurts. A Quad pickup stacks with the boost.
- Both launchers share the unlimited rocket supply. Weapon pickups leave the rocket launcher selected if you are using it.
- Lethal rockets gib monsters that have a gib death. A typical kill throws six chunks and a head. Gibs and monster heads survive respawns and stay for up to three minutes of game time. The oldest pieces go first when there are 256 active. A single server frame can add up to 28 pieces.
- Death returns you to the level entrance with 100 health and two seconds of protection. You keep weapons, ammo and unspent keys. You lose armor and timed powers. Kills and map progress persist.

**Upgrading from 0.1.x?** Start a fresh map to initialize the new counters and debris tracking.

## Development

Set `PACK = 6` in `local.mk` for your usual test runs, or use `make run PACK=6` for one run. This sets the initial pack size before the first map loads. You can override it during play with the impulses above. To change the default for releases, edit `GR_DEFAULT_PACK` in [src/gibrush.qc](src/gibrush.qc) and rebuild. Use `PACK=0` to test that default.

See [local.mk.example](local.mk.example) for local settings and [DEVELOPMENT.md](DEVELOPMENT.md) for the implementation, tests and release process.

## Publish a release

1. Set `VERSION` in [Makefile](Makefile) to the new number without a leading `v`, for example `0.2.0`. Update the player notes in [readme.txt](readme.txt). Packaging fills in the version automatically.
2. Check `git remote get-url origin`. The release includes a link to that GitHub repository. If the remote is missing or points elsewhere, set `REPO_URL = https://github.com/OWNER/REPOSITORY` in `local.mk` using your actual repository.
3. Run `make test` with QuakeSpasm and your Quake data installed. Play through a map, then commit and push the tested changes. Build from that same clean checkout with `make release`.
4. Inspect the player ZIP. For version 0.2.0, run `unzip -l dist/gibrush-0.2.0.zip` to check for `gibrush/progs.dat`, `gibrush/src/` and `gibrush/readme.txt`. Run `unzip -p dist/gibrush-0.2.0.zip gibrush/readme.txt` to verify the version and GitHub link.
5. Open **Releases** in the GitHub repository and [draft a new release](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository). Choose or create the matching tag (for example `v0.2.0`) on the tested commit. Add release notes, attach `dist/gibrush-0.2.0.zip` and publish. GitHub's automatic source archives omit the compiled mod.

For another development iteration, run `make snapshot`. This creates the source-only repository ZIP, such as `dist/gibrush-project-0.2.0.zip`, including any uncommitted source edits. Neither target uploads anything.
