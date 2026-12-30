# Gib Rush

A single-player Quake mod by [Jason Brownlee](https://jasonbrownlee.me/).

[![Gib Rush trailer](images/GibRush-Title.jpg)](https://youtu.be/5xign7kr80Y)

**[Watch the teaser](https://youtu.beQXrVNTRIQmY)** | \
**[Watch the trailer](https://youtu.be/5xign7kr80Y)** | \
**[Download Gib Rush](https://github.com/Jason2Brownlee/GibRush/releases)** | \
**[Install and configure](readme.txt)**

- Fight packs of up to six monsters on the original maps. Reinforcements teleport in mid-fight.
- Your only weapon is a rapid-fire rocket launcher with unlimited ammo and **4× damage** against monsters. Quad Damage stacks.
- Gib three or more monsters with one rocket for a multikill. Chain multikills for Bloodlust.
- The announcer calls out streaks. The game tracks your best rocket and longest streak.
- Your screen turns red and your heart pounds. Kill six monsters in four seconds and you can hear yourself laugh.
- You always gib on death. You respawn nearby with your keys. Dead monsters stay dead.
- Gibs stick around for up to three minutes.

Start with the defaults. Quake’s **skill** setting controls the starting monster count. To cap packs at four starting on the next map, type `impulse 204` in the console.

<details>
<summary>Build and release</summary>

Copy [local.mk.example](local.mk.example) to `local.mk` and set your paths. Make builds FTEQCC locally if needed.

```sh
make build       # Compile the mod
make run         # Play in a 1280x720 window
make play        # Play fullscreen by default
make snapshot    # Zip the source project
make clean       # Remove build/ and dist/
```

To release, set `VERSION` in [Makefile](Makefile), run `make dist`, then commit and push. [Create a release](https://github.com/Jason2Brownlee/GibRush/releases/new) tagged `v<VERSION>` and attach `dist/gibrush-<VERSION>.zip`.

</details>
