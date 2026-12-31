# Gib Rush

[![Gib Rush trailer](images/GibRush-Title.jpg)](https://youtu.be/5xign7kr80Y)

**[Watch the teaser](https://youtu.be/QXrVNTRIQmY)** | **[Watch the trailer](https://youtu.be/5xign7kr80Y)** | **[Download Gib Rush](https://github.com/Jason2Brownlee/GibRush/releases)** | **[Install and configure](readme.txt)**

One rocket launcher. Unlimited ammo. Up to six monsters where Quake put one.

Fight your way to the exit in single-player Quake, or try to clear the map. The **Monsters** counter in the upper left shows the percentage killed. Reinforcements can knock that percentage back down just as you're closing in on 100%. The announcer whispers how many monsters are left, and the count appears on screen.

- Fire a rocket every 0.55 seconds. Direct hits and splash deal **4× damage** to monsters. Quad Damage stacks.
- Weapon and ammo pickups are gone. Health, armor, keys and power-ups still matter.
- Gib at least three monsters with one rocket for a multikill. Land another multikill within three seconds for **Bloodlust**. Streak banners appear at 5, 7, 10 and 15 multikills.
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

To release, set `VERSION` in [Makefile](Makefile), run `make dist`, then commit and push. [Create a release](https://github.com/Jason2Brownlee/GibRush/releases/new) tagged `v<VERSION>` and attach `dist/gibrush-<VERSION>.zip`.

</details>
