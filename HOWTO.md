# kA HOWTO (Blender 5.2.3 LTS, Mac)

Make levels and items for kA in Blender. Every command below is run from the folder you cloned.

Every task is a numbered list. Do the steps in order.

- [0. Before anything](#0-before-anything)
- [The cube level](#the-cube-level)
- [1. Build and play](#1-build-and-play)
- [2. Texture a piece](#2-texture-a-piece)
- [3. Add walls](#3-add-walls)
- [4. Install the kA panel](#4-install-the-ka-panel)
- [5. Make a first level: door, enemies, item, exit](#5-make-a-first-level-door-enemies-item-exit)
- [6. Lights](#6-lights)
- [7. Your own inventory item](#7-your-own-inventory-item)
- [8. How the shaders work](#8-how-the-shaders-work)
- [9. When code is needed](#9-when-code-is-needed)
- [10. Troubleshooting](#10-troubleshooting)

### Words used here

| Word | Meaning |
|---|---|
| **3D view** | the big window where you see your model |
| **Outliner** | the list of object names, top right |
| **Properties** | the panel under the Outliner, with a column of icon tabs |
| **Object Mode / Edit Mode** | moving whole objects / editing corners and faces. **Tab** switches |
| **Shift+A** | the Add menu. It opens wherever your mouse is |

---

## 0. Before anything

1. In Blender, click **File > Open**.
2. Open `new_level.blend` from your `kA` folder.
3. Check that the window title shows the file inside your `kA` folder.
4. With the mouse over the 3D view, press **Tab** until the top left of that view says **Object Mode**.

---

## The cube level

A finished game made only of cubes: three rooms, two doors, six drones, six inventory pieces and an exit.

```bash
./play.sh cube_level
```

Gather all 6 pieces, open each door with **E**, then press **E** at the green pillar.

| To rebuild | Run |
|---|---|
| the level | `blender -b --factory-startup --python tools/build_cube_level.py` then `./level.sh cube_level.blend` |
| the cube door, item, exit, drone, rotor and gun | `blender -b --factory-startup --python tools/build_cube_props.py` |

`tools/build_cube_level.py` holds the room layout, lamps, tables and markers as lists at the top. It stops if the level is not mirrored left to right. Rebuilding overwrites `cube_level.blend`, so save hand edits under another name.

---

## 1. Build and play

1. In Blender, press **Cmd+S**.
2. In Terminal:

```bash
./level.sh
./play.sh new_level
```

| You changed | Run |
|---|---|
| the `.blend` | `./level.sh` then `./play.sh new_level` |
| a `.s` file | `./build.sh` then `./play.sh` |
| what `kA.app` holds | `./app.sh` |
| nothing | `./play.sh` |

In the game: **WASD** move, mouse aim, **left click** shoot, **E** doors and exit, **Esc** quit.

---

## 2. Texture a piece

This example puts wood on a new crate. The same steps work on any object.

### Step A: make a crate

1. Put the mouse over the 3D view.
2. Press **Shift+A**, then **Mesh > Cube**.
3. Press **N**. In the sidebar click the **Item** tab.
4. Set **Location** to X `8`, Y `10`, Z `2`.

On your current floor (top at Z = 1) a 2 m cube centered at Z = 2 sits flat on it.

### Step B: open the Shading screen

1. Keep the crate selected (orange outline).
2. At the very top of the Blender window, click the **Shading** tab.
3. The bottom half is now the **Shader Editor**.
4. In the Shader Editor's top bar, click **New**. A new cube may already have a material; if you see a name there instead of **New**, skip this.
5. You now see two boxes (called **nodes**): **Principled BSDF** and **Material Output**. They are already connected.

### Step C: add the color picture

1. Put the mouse over the Shader Editor.
2. Press **Shift+A**, then **Texture > Image Texture**.
3. Move the mouse to the **left** of Principled BSDF and click to drop the node.
4. On the new node, click **Open**.
5. In the path bar at the top of the file window, go to the `textures/Planks020` folder inside your `kA` folder.
6. Double-click `Planks020_1K-JPG_Color.png`.
7. Leave **Color Space** as **sRGB**.
8. Drag from the yellow dot **Color** (right side of Image Texture) to the dot **Base Color** (left side of Principled BSDF).

The crate in the view above now shows wood.

### Step D: add the bumps (optional)

1. Press **Shift+A**, then **Texture > Image Texture**. Click to drop it below the first one.
2. Click **Open** and double-click `Planks020_1K-JPG_NormalGL.png` (same folder).
3. On this node, change **Color Space** to **Non-Color**.
4. Press **Shift+A**, then **Displacement > Normal Map**. Drop it between the new image node and Principled BSDF.
5. Drag from this image node's **Color** to the Normal Map's **Color**.
6. Drag from the Normal Map's **Normal** to Principled BSDF's **Normal**.

```
Image Texture (Color.png,    sRGB)      Color  ──────────────────────────> Base Color ┐
                                                                                      ├ Principled BSDF ──> Material Output
Image Texture (NormalGL.png, Non-Color) Color ──> Color  Normal Map  Normal ──> Normal ┘
```

You can stop here. On level pieces, **Roughness** and **Metallic** pictures make no visible difference in the game. (On items they do: see section 7.)

### Step E: fit the picture to the faces (UVs)

1. Click the **Layout** tab at the top to go back.
2. With the mouse over the 3D view and the crate selected, open **Object > Apply > All Transforms**.
3. Press **Tab** (Edit Mode).
4. Press **A** (select all faces).
5. Press **U**, then click **Cube Projection**.
6. A small box appears at the bottom left of the view. Click it open and set **Cube Size** to `2`.
7. Press **Tab** (back to Object Mode).

**Cube Size** is how many meters one copy of the picture covers. Bigger number, bigger planks.

For round or odd shapes, choose **Smart UV Project...** in step 5 instead.

Never tile with a **Mapping** node. The engine ignores it.

### Step F: see it

1. Press **Cmd+S**.
2. Run `./level.sh`, then `./play.sh new_level`.

### Plain color instead of a picture

1. Select the object.
2. In **Properties**, click the **Material** tab (a sphere icon near the bottom of the icon column).
3. Click **New**.
4. Click the color bar beside **Base Color** and pick a color. Done. No UVs needed.

### Texture only some faces of one mesh

Your floor and pillars are **one** object, so do this to give them different materials.

1. Select the mesh and press **Tab** (Edit Mode).
2. Press **3** (face select). Click a face. **Shift+click** adds more faces.
3. In the **Material** tab, click **+** at the right of the slot list.
4. Click **New**, and set up the material (steps C and D, using the Shading tab).
5. Back in Edit Mode, with the faces still selected, click **Assign** in the Material tab.
6. With those faces selected, press **U > Cube Projection**, **Cube Size** `2`.
7. Press **Tab**.

### Other textures

Folders in `textures/`: `Concrete044C`, `Metal007`, `Metal032`, `MetalPlates001`, `MetalPlates004`, `PaintedMetal004`, `Planks020`, `Plaster001`, `Tiles074`, `Wood062`.

Procedural nodes (Noise, Brick, Voronoi) do **not** reach the game. Glow, transparency and reflections do not show either.

---

## 3. Add walls

Every ordinary mesh is solid. No role and no code.

1. Be in **Object Mode**. (A cube added in Edit Mode gets glued into the mesh you are editing.)
2. Press **Shift+A**, then **Mesh > Cube**.
3. Press **N** and click the **Item** tab.
4. Type the **Location** (where its center is).
5. Type the **Dimensions** (its size in meters).
6. Open **Object > Apply > All Transforms**.

Your floor's top is at Z = 1. So a wall 4 m tall needs Location Z = `3`.

- **Copy:** **Shift+D**, move, click.
- **Stairs:** make each step 0.4 m high or lower.
- **Ramps:** gentler than 45°.

---

## 4. Install the kA panel

The panel turns objects into game things. Do this once, and again whenever `tools/ka_addon.py` changes.

1. Click **Blender > Settings** (or **Edit > Preferences**).
2. Click **Add-ons** on the left.
3. Click the small **down arrow** at the top right of that window.
4. Click **Install from Disk...**
5. Choose `tools/ka_addon.py` inside your `kA` folder.
6. Make sure the box beside **kA Level Tools** is ticked.
7. Close the window.
8. With the mouse over the 3D view press **N**. Click the **kA** tab.

### The one rule

- **Nothing selected:** a button **adds** a new marker at the 3D cursor.
- **Something selected:** a button **turns that object into** the role.

So press **Option+A** (deselect all) before adding. If you turn your floor into a door by mistake, press **Cmd+Z**.

### Put the 3D cursor at exact numbers

1. Press **N** and click the **View** tab.
2. Under **3D Cursor**, type the **Location**.

---

## 5. Make a first level: door, enemies, item, exit

This uses your current floor. It splits it into two halves with a door in the middle. Press **Cmd+S** first.

### The wall

1. Press **Shift+A > Mesh > Cube**.
2. **N > Item** tab: Location X `4.625`, Y `20`, Z `3`. Dimensions X `11.25`, Y `0.5`, Z `4`.
3. **Object > Apply > All Transforms**.
4. Press **Shift+A > Mesh > Cube** again.
5. Location X `18.375`, Y `20`, Z `3`. Dimensions X `11.25`, Y `0.5`, Z `4`.
6. **Object > Apply > All Transforms**.

There is now a gap 2.5 m wide in the middle.

Close the space above the door:

1. Press **Shift+A > Mesh > Cube**.
2. Location X `11.5`, Y `20`, Z `4.5`. Dimensions X `2.5`, Y `0.5`, Z `1`.
3. **Object > Apply > All Transforms**.

### The things

For **each row**: press **Option+A**, set the 3D cursor (**N > View > 3D Cursor > Location**), then click the button on the **kA** tab.

| # | 3D cursor X, Y, Z | Button |
|---|---|---|
| 1 | `11.5`, `8`, `1` | **Player start** |
| 2 | `11.5`, `20`, `1` | **Door** |
| 3 | `11.5`, `28`, `1` | **Item** |
| 4 | `7`, `32`, `1` | **Drone** |
| 5 | `16`, `32`, `1` | **Drone** |
| 6 | `11.5`, `36`, `1` | **Exit** |

Always give the cursor the **floor** height (1). The panel lifts items and drones for you.

Then press **Cmd+S**, run `./level.sh`, then `./play.sh new_level`. Walk to the door, press **E**, grab the item, and press **E** at the exit. Type **G**, **O**, **D** to stop taking damage.

### Player start

- It faces Blender's +Y. To turn it: select it, press **R**, **Z**, type an angle, **Enter**.
- Have only one.

### Doors

- The doorway must be **2.5 m** wide.
- Wall runs along **X**: leave the door as it is. Wall runs along **Y**: select it, press **R**, **Z**, `90`, **Enter**.
- It slides toward +X (or -Y when turned), so have wall there.
- Diagonal doors do not work. Limit: 32.

### Enemies

| | |
|---|---|
| Speed | 1.3 m/s (you walk at 4) |
| Chases | always |
| Walls and shut doors | block them |
| Damage | 22 per second when close; you have 100 |
| To kill | one shot, within 16 m |
| Limit | 32 |

A drone stays at the height you give it. Much above 3 m it cannot reach you.

### Items and exit

- Walk into an item to collect it. Limit: 32.
- Collect all, stand at the exit, press **E** to win. It turns from red to green when ready.
- Keep the exit a few meters from any door, because **E** tries the door first.

---

## 6. Lights

1. Press **Shift+A**, then **Light > Point** (or **Area**).
2. Press **G** to move it. **G** then **Z** moves it up and down.
3. In **Properties**, click the **Data** tab (a light bulb icon).
4. Set **Color** and **Power** (try `1000` to `3000` W).
5. Press **Cmd+S**, run `./level.sh`, then `./play.sh new_level`.

- A lamp must be **above** the floor. Below it, you see nothing.
- The **World** color adds soft light everywhere and is the background.
- Moving things use the first 16 lamps. The level uses all.
- To compare with Blender: **Properties > Render** tab > **Color Management** > **View Transform** > **Standard**.

---

## 7. Your own inventory item

The **Item** marker says *where*. The file `assets/item.glb` says *what it looks like*. All items share that one file.

### Step A: back up the original

```bash
cp assets/item.glb assets/item_original.glb
```

### Step B: model it

1. **File > New > General**.
2. Click the default cube and keep it, or press **X** to delete it and add your own shape.
3. Keep it centered at Location `0`, `0`, `0`. It spins around that point.
4. Make it about `0.6` m across (**N > Item > Dimensions**).
5. Give it a material (section 2). Here **Roughness** and **Metallic** do count.
6. Press **A**, then **Object > Apply > All Transforms**.
7. **File > Save As** `my_item.blend` in your `kA` folder.

### Step C: export it

1. Click your item (**A** selects everything).
2. **File > Export > glTF 2.0 (.glb/.gltf)**.
3. In the file window's right side, set **Format** to **glTF Binary (.glb)**.
4. Open **Include** and tick **Selected Objects**.
5. Open **Transform** and leave **+Y Up** ticked.
6. Open **Data**, then **Mesh**, and tick **Tangents**.
7. Go to the `assets` folder inside your `kA` folder, name the file `item.glb`, and export.

This export is by hand. `./level.sh` is only for levels.

### Step D: see it

1. Put at least one **Item** in your level (section 5).
2. Run `./level.sh` if you changed the level, then `./play.sh new_level`.

To get the cube back: `cp assets/item_original.glb assets/item.glb`. Running `tools/build_cube_props.py` also overwrites your item.

A key, health pack and ammo that act differently are **not** supported yet. That needs code.

---

## 8. How the shaders work

A **shader** is a small program on the graphics card.

1. `src/shaders/level.vs` runs once per **corner**. It finds where the corner lands on screen.
2. `src/shaders/level.fs` runs once per **pixel**. It picks the color.

For the **level**:

```
screen color = your material color × light baked in Blender
```

For **moving things** (doors, drones, items, exit) there is no baked light, so the shader adds up your lamps live. They cast no shadows. The **gun** has its own steady light, so it does not flicker as you turn.

**Try it:** in `src/shaders/level.fs`, add this as the last line inside `main()`, run `./play.sh`, then delete it again. No build needed.

```glsl
finalColor.rgb *= vec3(1.0, 0.6, 0.6);
```

---

## 9. When code is needed

| Blender only | Needs code |
|---|---|
| walls, floors, stairs | a new kind of enemy or item |
| placing player, drones, doors, items, exit | speed, damage, health, range |
| textures, colors, lights | keys, ammo, new weapons, more exits |

### Change a number

1. Open the file in the table (they are all in `src/`).
2. Find the name or line shown and change the number. Keep the comment in column 55.
3. Save.
4. `./build.sh` (it checks the standard first, then builds)
5. `./play.sh`

| What | Where | Now |
|---|---|---|
| Walk speed | `player.s`, `.player_walk_Ways`: `fmov s1, #4.0` | 4.0 |
| Eye height | `player.s` `player_eye` **and** `game.s` `game_eye` | 1.7 |
| Mouse speed | `player.s` `player_mouse` | 0.0025 |
| Health | `constants.s` `HEALTH_MAX` | 100 |
| Enemy damage | `game.s`, `.game_hurt_Drain`: `fmov s0, #22.0` | 22.0 |
| Enemy speed | `drone.s` `drone_speed` | 1.3 |
| Shot range | `drone.s`, `.drone_in_cone_Range`: `fmov s1, #16.0` | 16.0 |
| Time between shots | `weapon.s` `weapon_times` (first number) | 0.55 |
| Door reach | `door.s` `door_range` | 2.6 |
| Pickup distance | `item.s` `item_range` | 1.4 |
| Highest step | `world.s` `world_step_up` | 0.45 |

`fmov` accepts only some numbers (such as 0.5, 1.5, 4.0, 22.0). If the assembler refuses yours, add it to the `.const` section of that file and load it the way the other constants are loaded.

### Add a new feature

1. Add the role name to `KINDS` in `tools/level.py` and `ROLES` in `tools/ka_addon.py`. Reinstall the panel.
2. Write its behavior in a new `.s` file in `src/`. `item.s` is the smallest example.
3. Call it from `game.s`.
4. Add the module to `MODULES` in `build.sh`.
5. Keep the standard: header block, `@brief @details @param @retval` on every global function, `.Function_Step:` labels, a `//` comment in column 55 on every line of code. `python3 tools/check_standard.py --fix` lines the columns up.
6. `./build.sh`, `./level.sh`, `./play.sh new_level`.

---

## 10. Troubleshooting

| Problem | Fix |
|---|---|
| Change not in the game | **Cmd+S**, then `./level.sh` and `./play.sh new_level` |
| Still not there | check that you saved the `.blend` you converted |
| Code change not in the game | `./build.sh` |
| `No assets/... yet` | `./level.sh` |
| `no floor under the start` | put the Player start above a floor |
| Texture missing | it must be an **Image Texture** node wired to **Base Color** |
| Texture stretched or one flat color | section 2, step E |
| A whole object vanished | it has a role: select it, **kA > Clear role** |
| Very dark | more lamps or more power, above the floor |
| Bake too slow | lower `LIGHT_SAMPLES` or `LIGHT_SIZE` near the top of `tools/level.py` |
| `UNSUPPORTED ... unit` in Terminal | a macOS graphics notice; harmless in testing |
