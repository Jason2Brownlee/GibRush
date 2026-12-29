# Gib Rush

A single-player Quake mod by [Jason Brownlee](https://jasonbrownlee.me/).

Remember that ogre on the other side of the bridge? Now he has friends. You've got one weapon. A rocket launcher that never runs dry.

Gib Rush packs the original Quake levels with more monsters. Hunt down the keys, find the secrets and blast your way to the exit. Even the monsters teleporting in behind you can bring a whole pack.

**Your rockets fire faster and hit monsters for four times the usual damage.** Pick up Quad Damage and the two bonuses stack. Just leave a little room between you and whatever you're aiming at.

The launcher stays in your hands for the whole game. Run straight over a nailgun and keep firing.

Gib three monsters with one rocket for a **Multi Kill**. Get four for an **Ultra Kill**. Catch two packs crossing a doorway and see how many you can get with a single shot.

Land another multikill within three seconds and **Bloodlust** kicks in. Keep going for Rampage and Unstoppable. The faster you tear through a crowd, the deeper the screen turns red. Stop firing and the red slowly drains away.

**Blow yourself up?** Hell spits you right back out. A telefrag crack, a flash of red, three overlapping screams and two showers of blood. Then you're back where you died, facing the same way.

If your spot is blocked or unsafe, you can land a few steps back or at the level entrance. You return with 100 health, two seconds of protection and your unused keys. You lose armor and power-ups.

The level keeps running. Dead monsters stay dead. Gibs stick around for up to three minutes, so you can admire your handiwork.

[Download Gib Rush](https://github.com/Jason2Brownlee/GibRush/releases) · [Mod homepage](https://github.com/Jason2Brownlee/GibRush)

## How many monsters?

The default pack size is four. Want six ogres on that bridge? Open the Quake console and enter `impulse 206`. Close the console and wait for confirmation. Your choice takes effect on the next map and lasts for the rest of the session.

| Command | What you get |
| --- | --- |
| `impulse 201` | Original monsters, same ridiculous rockets |
| `impulse 202` | Packs of up to two |
| `impulse 203` | Packs of up to three |
| `impulse 204` | Packs of up to four (default) |
| `impulse 205` | Packs of up to five |
| `impulse 206` | Packs of up to six |

To try the new setting on this map, enter `restart` after confirmation. **Unlike dying, restarting wipes your progress on the map.**

Pack size includes the original monster. Extras need room to spawn. Flyers, swimmers and bosses keep their usual numbers. Each map gets up to 192 extra monsters, and every one counts toward the kill total.

## Multikills and Bloodlust

| Monsters gibbed from one rocket | Award |
| --- | --- |
| 3 | Multi Kill |
| 4 | Ultra Kill |
| 5 | Massacre |
| 6 | Bloodbath |
| 7 | Annihilation |
| 8 or more | Gib Rush |

The center print shows each award, the number of monsters gibbed and any **NEW BEST**. Your best single rocket and longest streak survive deaths and normal level exits. Starting a new game resets them.

A streak counts rockets that gib at least three monsters each. Land them no more than three seconds apart. Smaller hits leave the timer alone. Death ends the streak. The red tint starts on the first multikill and has no effect on health, damage or aim.

Every qualifying shot gets a banner. The announcer gives each line time to finish and can call out a streak milestone instead of the individual hit.

| Command | Effect |
| --- | --- |
| `impulse 200` | Check your best rocket and longest streak in the console |
| `impulse 207` | Mute or unmute the announcer |
| `impulse 208` | Toggle the Bloodlust tint |
| `impulse 209` | Switch between the new Gib Rush voice and the OpenArena voice |

The three toggles take effect immediately and last for the current map.

## Development

Gib Rush is based on QuakeC 1.06 by id Software. Copy [local.mk.example](local.mk.example) to `local.mk` and set your local paths. See [DEVELOPMENT.md](DEVELOPMENT.md) for implementation and test notes.

| Command | Action |
| --- | --- |
| `make build` | Compile the mod |
| `make run PACK=6` | Build and play with the largest packs |
| `make test` | Run the gameplay tests |
| `make snapshot` | Zip the source repository |

## Release

1. Set `VERSION` in [Makefile](Makefile).
2. Run `make dist`.
3. Commit and push the changes.
4. [Create a GitHub release](https://github.com/Jason2Brownlee/GibRush/releases/new), tag it `v<VERSION>` and attach `dist/gibrush-<VERSION>.zip`.

## Author

[Jason Brownlee](https://jasonbrownlee.me/) · [Jason.Brownlee05@gmail.com](mailto:Jason.Brownlee05@gmail.com)

## Sound credits

The nine new Gib Rush calls use an AI-generated voice created with OpenAI Sound. The alternate announcer is **Fuzztooth** (mancubus.net) from [OpenArena](https://openarena.ws/). © 2008 Fuzztooth and © 2005–2012 OpenArena Team. The four OpenArena originals and their louder mixes are distributed under GNU GPL version 2 or later. See [source and credits](sound/gibrush/SOURCE.txt), [notices](sound/gibrush/openarena-copyright.txt) and [licence](sound/gibrush/GPL-2.txt). The resurrection uses sounds from your own copy of Quake.
