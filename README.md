# Gib Rush

A single-player Quake mod by [Jason Brownlee](https://jasonbrownlee.me/).

Remember that ogre on the other side of the bridge? Now he has friends. You've got one weapon. A rocket launcher that never runs dry.

Gib Rush packs the original Quake levels with more monsters. Hunt down the keys, find the secrets and blast your way to the exit. Even the monsters teleporting in behind you can bring a whole pack.

**Your rockets fire faster and hit monsters for four times the usual damage.** Pick up Quad Damage and the two bonuses stack. Just leave a little room between you and whatever you're aiming at.

The launcher stays in your hands for the whole game. Run straight over a nailgun and keep firing.

**Gib four monsters with one rocket** and the announcer weighs in. See what he says when you get ten.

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

## Announcer

Use `impulse 207` to mute or unmute the announcer for the current map. He waits at least five seconds between calls. The biggest hit earns a swear.

| Monsters gibbed by one rocket | Call |
| --- | --- |
| 4–5 | Excellent! |
| 6–7 | Impressive! |
| 8–9 | Perfect! |
| 10 or more | Holy shit! |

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

Announcer by **Fuzztooth** (mancubus.net) for [OpenArena](https://openarena.ws/). © 2008 Fuzztooth and © 2005–2012 OpenArena Team. The four original WAVs are distributed under the GNU GPL version 2 or later. See [source and credits](sound/gibrush/SOURCE.txt), [notices](sound/gibrush/openarena-copyright.txt) and [licence](sound/gibrush/GPL-2.txt). The resurrection uses sounds from your own copy of Quake.
