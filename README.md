![image](https://github.com/mytechnotalent/kA/blob/main/kA.png?raw=true)

## FREE Reverse Engineering Self-Study Course [HERE](https://github.com/mytechnotalent/Reverse-Engineering-Tutorial)

<br>

# kA

A first person 3D game engine written in ARM64 assembler for Apple Silicon Macs. The window, drawing, sound and input come from raylib; the game itself is assembly.

Everything about a level is made in Blender. The engine loads the level, bakes nothing and holds nothing about any single map, so it plays **any** level you build and convert.

<br>

# Download and play

Do not want to build it? Grab **kA.app** from the [Releases](https://github.com/mytechnotalent/kA/releases) page. It is a real Mac app with everything inside, and the zip adds the Blender files and textures.

1. Download `kA-1.0.0.zip` and unzip it.
2. macOS holds back programs from the internet, so clear that mark once. In Terminal: `cd ~/Downloads/kA-1.0.0 && xattr -dr com.apple.quarantine kA.app`
3. Double click **kA.app**. Drag it to Applications if you like, and keep it in the Dock.

It needs an Apple Silicon Mac. It was built and tested on macOS 27.

<br>

# Build

You need Apple's Command Line Tools (`xcode-select --install`), which bring the assembler, the linker and `python3`.

```sh
./build.sh
./play.sh
```

`build.sh` first checks the code standard, then assembles every file in `src`, links it with the raylib library already in `lib`, and wraps the result as `kA.app` with its icon.

<br>

# The level

`cube_level` is made only of cubes and mirrored left to right: an armory, a great hall with pillars and tables, and a vault. Gather all 6 pieces, shoot the drones before they reach you, open each door and use the green pillar.

| Input | Action |
| --- | --- |
| W / S | Move forward / back |
| A / D | Strafe left / right |
| Mouse, or arrow keys | Turn and look |
| Left mouse | Fire |
| E | Open a door, or use the exit |
| Esc | Quit |

<br>

# Make your own level

You need [Blender](https://www.blender.org) 5.2.3 LTS, with `blender` on your `PATH`.

```sh
./level.sh my.blend      # writes assets/my.glb
./play.sh my             # plays it
./app.sh                 # puts the levels of assets into kA.app
```

[`HOWTO.md`](HOWTO.md) goes click by click: textures, walls, doors, drones, items, lights and the exit.

<br>

# Run

```sh
./play.sh                 # the cube level
./play.sh new_level       # the starter level
./engine assets/my.glb    # any level file
open kA.app               # the app, which plays the cube level
```

<br>

# Code layout

| Area | Purpose |
| --- | --- |
| `src/*.s` | The engine in ARM64 assembler: level loading, world, collision, player, doors, drones, items, weapon, effects, sound, the app icon and game rules |
| `src/constants.s` | Shared numbers and structure layouts |
| `src/shaders` | The two GLSL shaders |
| `tools/` | Python helpers: convert a `.blend`, the Blender panel, build the cube level and props, fetch sounds, draw the logo, check the standard |
| `assets/`, `textures/` | Levels, models, sounds and CC0 textures |
| `lib/` | The prebuilt static raylib library |
| `build.sh`, `app.sh`, `level.sh`, `play.sh` | Build the engine, wrap it as `kA.app`, convert a level, play |

Every file follows the project's strict standard: a header block, one job per function, a block above each function and, in assembler, a comment on every line of code. `python3 tools/check_standard.py` checks it, and `build.sh` refuses to build code that breaks it.

<br>

# Credits

The engine is by Kevin Thomas. See [`CREDITS.md`](CREDITS.md) for the textures, sounds and raylib, each with its license. The bundled sounds may be used with the game but **not sold** on their own.

<br>

# License

[MIT](https://github.com/mytechnotalent/kA/blob/main/LICENSE)
