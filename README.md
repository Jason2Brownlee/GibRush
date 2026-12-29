# Gib Rush

![Gib Rush](images/GibRush-Title.jpg)

* Teaser: https://youtu.be/QXrVNTRIQmY?si=kpb6HdH3l3NISIXD
* Trailer: https://youtu.be/5xign7kr80Y?si=sCXYdbGH5kvQ28wM
* Download: https://github.com/Jason2Brownlee/GibRush/releases

A single-player Quake mod by [Jason Brownlee](https://jasonbrownlee.me/).

Remember that ogre on the other side of the bridge? Now he has friends. You've got one weapon. A rocket launcher that never runs dry.

Gib Rush packs the original Quake levels with more monsters. Hunt down the keys, find the secrets and blast your way to the exit. Even the monsters teleporting in behind you can bring a whole pack.

**Your rockets fire faster and hit monsters for four times the usual damage.** Pick up Quad Damage and the two bonuses stack. Just leave a little room between you and whatever you're aiming at.

The launcher stays in your hands for the whole game. Run straight over a nailgun and keep firing.

Gib three monsters with one rocket for a **Multi Kill**. Get four for an **Ultra Kill**. Catch two packs crossing a doorway and see how many you can get with a single shot.

Land another multikill within three seconds and **Bloodlust** kicks in. Keep going for Rampage and Unstoppable. The faster you tear through a crowd, the deeper the screen turns red. Stop firing and the red slowly drains away.

Kill six monsters in four seconds and you might hear someone laughing through the explosions. **That’s you.**

Listen between shots. Your heart pounds faster as the kills pile up and you take hits. Clear the room and you'll hear yourself catch your breath.

Every dozen walkers you kill can bring in four more of the last monster you dropped. They teleport in one at a time, about two seconds apart. You can run straight through the flashes without getting telefragged. Watch out for what comes through.

Even a grunt can blow you to pieces. Your head goes flying, then a second burst of gibs erupts where you stood.

**Blow yourself up?** Hell spits you right back out. You hear the crack of a telefrag, then your own scream as the screen flashes red and blood rains down. You’re back where you died, facing the same way.

If your spot is blocked or unsafe, you can land a few steps back or at the level entrance. You return with 100 health, two seconds of protection and your unused keys. You lose armor and power-ups.

The level keeps running. Dead monsters stay dead. Gibs stick around for up to three minutes, so you can admire your handiwork.

[Download Gib Rush](https://github.com/Jason2Brownlee/GibRush/releases) · [Mod homepage](https://github.com/Jason2Brownlee/GibRush)

## How many monsters?

The default pack size is six. For smaller fights, enter `impulse 204` in the Quake console to try packs of four. Close the console and wait for confirmation. Your choice takes effect on the next map and lasts for the rest of the session.

| Command | What you get |
| --- | --- |
| `impulse 201` | Original monsters, same ridiculous rockets |
| `impulse 202` | Packs of up to two |
| `impulse 203` | Packs of up to three |
| `impulse 204` | Packs of up to four |
| `impulse 205` | Packs of up to five |
| `impulse 206` | Packs of up to six (default) |

To try the new setting on this map, enter `restart` after confirmation. **Unlike dying, restarting wipes your progress on the map.**

The monster count appears on screen once when you enter a level. Use `impulse 200` to check the current total at any time.

Pack size includes the original monster. If a pack won't fit, the monsters spread out into nearby open space. Flyers, swimmers and bosses keep their usual numbers.

Each map has room for up to 192 extra pack members, including ambushes. Reinforcements get a separate allowance of up to 48. They count toward the kill total and can't call in more reinforcements. A pack size of one turns both off.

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

Every qualifying shot gets a banner. The announcer can call out a streak milestone instead of the individual hit.

The laugh follows your kill rate. One rocket can take out six monsters, or you can pick them off one at a time. Every monster you kill in the last four seconds counts, even if it stays in one piece. Laughs are at least four seconds apart. Muting the announcer leaves all player sounds on.

| Command | Effect |
| --- | --- |
| `impulse 200` | Check monster counts, reinforcements and personal bests |
| `impulse 207` | Mute or unmute the announcer |
| `impulse 208` | Toggle the Bloodlust tint |

Both toggles take effect immediately and last for the current map.

## Development

Gib Rush is based on QuakeC 1.06 by id Software. Copy [local.mk.example](local.mk.example) to `local.mk` and set your local paths. See [DEVELOPMENT.md](DEVELOPMENT.md) for implementation and test notes.

| Command | Action |
| --- | --- |
| `make build` | Compile the mod |
| `make run` | Build and test in a 1280 × 720 window |
| `make play` | Build and play fullscreen at 1920 × 1080 with a 60 FPS cap |
| `make test` | Run the gameplay tests |
| `make snapshot` | Zip the source repository |

## Playing and recording on macOS

Run `make play` from the project directory. It uses the same QuakeSpasm paths, map, skill and pack settings as `make run`. Try `make play MAP=start` for the episode selection hub or `make play MAP=e1m2 SKILL=2 PACK=6` to jump into a fight.

QuakeSpasm may fall back to a saved video mode if your display lacks 1080p at 60 Hz. Check the actual size in Video Options. Try `make play PLAY_MODE=windowed` for a 1080p window or `make play PLAY_RES=1280x720` for lighter fullscreen play. Set either variable in `local.mk` to keep it. Both targets share `gibrush-dev`. QuakeSpasm may save the frame cap and fullscreen preference in its config.

For OBS on macOS 13 or later, match both canvas and output to the game resolution, select 60 FPS and add a **macOS Screen Capture** source in **Application Capture** mode. Choose QuakeSpasm, fit it to the canvas and check that only game audio is active. Use Apple VT H.264 hardware encoding and Hybrid MP4 if available. Test a busy room and a fast turn before recording a full level. OBS handles recording separately.

## Release

1. Set `VERSION` in [Makefile](Makefile).
2. Run `make dist`.
3. Commit and push the changes.
4. [Create a GitHub release](https://github.com/Jason2Brownlee/GibRush/releases/new), tag it `v<VERSION>` and attach `dist/gibrush-<VERSION>.zip`.

## Author

[Jason Brownlee](https://jasonbrownlee.me/) · [Jason.Brownlee05@gmail.com](mailto:Jason.Brownlee05@gmail.com)
