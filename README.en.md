[![AETHER · Genesis — play in your browser](docs/case/media/cover.png)](https://nomadmisha.github.io/aether-genesis/)

<h1 align="center">AETHER · Genesis</h1>
<p align="center">
  <strong><a href="https://nomadmisha.github.io/aether-genesis/">Play in browser</a></strong>　 · 　<a href="https://nomadmisha.github.io/aether-genesis/case/?lang=en">Interactive case study</a>　 · 　<a href="https://github.com/NomadMisha/aether-genesis/releases/download/v0.3.0/AETHER-Genesis-0.3.0.apk">Android APK</a>　 · 　<a href="README.md">Русский</a>
</p>

A landscape match-three game for Android and the web. Each of the six pieces has a distinct silhouette and tone. The pitch rises with each wave of a cascade.

[![First level — watch the in-engine recording](docs/case/media/board.png)](https://nomadmisha.github.io/aether-genesis/case/?lang=en#film)

**[Try the plane](https://nomadmisha.github.io/aether-genesis/?flight=1)** · [Watch eight seconds of gameplay](https://nomadmisha.github.io/aether-genesis/case/?lang=en#flight)

Swipe the highlighted ruby down, then swipe the plane up. A 2×2 square of matching stones folds into a plane of the same colour. Takeoff hits its four immediate neighbours, then the plane strikes one surviving stone of that colour. Practice leaves your saved game intact. The AETHER Flight test APK installs alongside 0.2.0 with separate progress.

**Try the first move.** In row three, slide the blue drop between two emeralds down one cell. This single swap collects seven drops and creates a comet. Swipe or tap consecutive neighbours to swap.

On iPad, open the [game](https://nomadmisha.github.io/aether-genesis/) in Safari in landscape. The [0.3.0 Android build](https://github.com/NomadMisha/aether-genesis/releases/tag/v0.3.0) requires Android 7.0 or later. Each platform saves its own progress locally. The in-game interface is in Russian.

## Designing a board with 112 pieces

The initial board fills all 14 columns and eight rows. Goals and remaining moves stay on the left. Four artifacts sit on the right. Select an artifact and hold a cell to preview the effect before releasing.

The art direction, **Celestial Minimalism**, reserves thin gold lines for controls and concentrated colour for the playable pieces. A dark sky keeps the eye on the falling stones.

<p align="center">
  <a href="https://nomadmisha.github.io/aether-genesis/case/?lang=en#stones"><img src="production/finished/Ignis.png" width="15%" alt="Ruby"><img src="production/finished/Terra.png" width="15%" alt="Emerald"><img src="production/finished/Aqua.png" width="15%" alt="Drop"><img src="production/finished/Solaris.png" width="15%" alt="Sun"><img src="production/finished/Aether.png" width="15%" alt="Amethyst"><img src="production/finished/Luna.png" width="15%" alt="Moon"></a>
</p>

**Materials.** The ruby, the glass drop with suspended bubbles and the nacre crescent share one [Blender lighting rig](production/AETHER.blend). Cycles calculates refraction offline. Godot draws the finished pieces from one texture atlas.

**Motion.** A normal swap takes 158 ms. Fall time scales with the square root of the distance. A brief compression marks each landing. An invalid swap springs back without spending a move.

**Sound.** Each stone has its own overtone structure and decay. [Play the six sounds](https://nomadmisha.github.io/aether-genesis/case/?lang=en#stones) in any order.

## Explore the project

| Directory | Contents |
| --- | --- |
| [game](game/) | Godot 4.8 project, GDScript, art, sound and Android and Web export presets |
| [production](production/) | Blender studio, renders, vector sources, synthesizer and build scripts |
| [docs](docs/) | Playable WebAssembly export and [case study](docs/case/) |
| [qa](qa/) | Screenshots, test logs and 120 deterministic level replays |

## Run locally

Open [game/project.godot](game/project.godot) in Godot 4.8 and press F5. Alternatively, serve the prebuilt game with Python 3 from the repository root.

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory docs
```

Open `http://127.0.0.1:8000/` for the game or `http://127.0.0.1:8000/case/?lang=en` for the case study. To rebuild with Godot 4.8 stable and its export templates, run `python3 production/web.py`. Run `bash production/check.sh` to verify input and replays.

The automated suite completed the first 120 generated levels in 1,158 actions. The APK signature was verified. The compiled game extracted from the APK passed the Godot tests on desktop. Android runtime testing for 0.3.0 and human difficulty tuning are pending.

[Build notes in Russian](DEVELOPMENT.md) · [Engine and third-party notices](game/NOTICE.txt) · [Manrope](game/fonts/OFL.txt)
