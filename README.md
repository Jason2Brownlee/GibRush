# Gib Rush

[![Gib Rush trailer](images/GibRush-Title.jpg)](https://youtu.be/5xign7kr80Y)

**[Watch the teaser](https://youtu.be/QXrVNTRIQmY)** | **[Watch the trailer](https://youtu.be/5xign7kr80Y)** | **[Download Gib Rush](https://github.com/Jason2Brownlee/GibRush/releases)** | **[Install and configure](readme.txt)**

One rocket launcher. Unlimited ammo. Up to six monsters where Quake put one.

Fight your way to the exit in single-player Quake, or try to clear the map. The **Monsters** counter in the upper left shows the percentage killed. Reinforcements can knock that percentage back down just as you're closing in on 100%.

- Fire a rocket every 0.55 seconds. Direct hits and splash deal **4× damage** to monsters. Quad Damage stacks. Your HUD stays at 100 rockets.
- Weapon and ammo pickups are gone. Health, armor, keys and power-ups still matter.
- Gib at least three monsters with one rocket for a multikill. Land another multikill within three seconds for **Bloodlust**.
- Your screen reddens and your heart pounds. Kill six monsters in four seconds and you might start laughing. Gibs can stick around for up to three minutes.
- You always gib on death. You usually come back near the action with your keys, two seconds of protection and the monsters still after you.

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

The build detects optional recordings in `sound/rush/` individually. Use mono 16-bit PCM WAV files at 44.1 kHz, up to 2.3 seconds each (2.8 seconds for `capitalg.wav`).

| File | Event |
| --- | --- |
| `holycrap.wav` | “Holy crap!” for a large group or a heavy pack |
| `ludicrous.wav` | “Ludicrous gibs!” after a burst of kills |
| `overflow.wav` | “Packet overflow!” for the same event |
| `capitalg.wav` | “It’s gibs with a capital G!” for the same event |

Missing lines stay silent. The mod never substitutes a respawn clip or prints the quip as text.

To release, set `VERSION` in [Makefile](Makefile), run `make dist`, then commit and push. [Create a release](https://github.com/Jason2Brownlee/GibRush/releases/new) tagged `v<VERSION>` and attach `dist/gibrush-<VERSION>.zip`.

</details>
