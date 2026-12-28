# Gib Rush

A single-player Quake mod by [Jason Brownlee](https://jasonbrownlee.me/).

Remember that ogre on the other side of the bridge? Now he has friends. You've got a rocket launcher and an endless supply of rockets.

Gib Rush packs the original Quake levels with more monsters. Hunt down the keys, find the secrets and blast your way to the exit. Even the monsters teleporting in behind you can bring a whole pack.

**Your rockets fire faster and hit monsters for four times the usual damage.** Pick up Quad Damage and the two bonuses stack. Just leave a little room between you and whatever you're aiming at.

**Blow yourself up?** You'll respawn at the level entrance with 100 health, two seconds of protection and your rocket launcher ready to go. You keep your weapons, ammo and unused keys. You lose armor and power-ups.

The level keeps running. Dead monsters stay dead. Gibs stick around for up to three minutes, so you can follow the trail back to the fight.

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
