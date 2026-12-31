#!/usr/bin/env python3
# MIT License
#
# Copyright (c) 2026 Kevin Thomas
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
#
# Author:  Kevin Thomas
# Email:   kevin@mytechnotalent.com
# GitHub:  https://github.com/mytechnotalent
# File:    build_cube_level.py
# Desc:    Build the mirrored cube level.
# Created: 2026
"""Build the cube level from nothing and save it as cube_level.blend.

Run it headless, then convert and play::

    blender -b --factory-startup --python tools/build_cube_level.py
    ./level.sh cube_level.blend
    ./play.sh cube_level

Only cubes: walls, floor and ceiling are 1 m cubes; door frames and tables are
0.5 m cubes. The level mirrors left to right about X = 0, and the script stops
if any cube, lamp or marker lacks its mirror twin. Blender's Y is forward.

Three rooms in a row, 15 m wide and 4 m high: the armory, the great hall with
four pillars and four tables, and the vault with the exit.
"""

from __future__ import annotations

import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cube_kit as kit  # noqa: E402 (needs the path line above first)
import ka_addon  # noqa: E402

#: The last wall cube on each side, in X.
SIDE: int = 8
#: The first and last wall rows along Y.
ENDS: tuple[int, int] = (-1, 33)
#: The wall rows that hold a door.
DOOR_ROWS: tuple[int, int] = (9, 23)
#: The room height in cubes.
HIGH: int = 4
#: The floor textures of the three rooms: first Y row, last Y row, set.
FLOORS: tuple[tuple[int, int, str], ...] = ((-1, 9, "Tiles074"), (10, 23, "MetalPlates004"),
                                            (24, 33, "Tiles074"))
#: The pillar cells on the right side; the left side mirrors them.
PILLARS: tuple[tuple[int, int], ...] = ((3, 14), (3, 18))
#: The tables, by centre.
TABLES: tuple[tuple[int, int], ...] = ((0, 5), (5, 13), (-5, 13), (5, 19), (-5, 19), (0, 27))
#: The game markers: role, floor position.
MARKERS: tuple[tuple[str, float, float, float], ...] = (
    ("player", 0, 1, 0), ("door", 0, 9, 0), ("door", 0, 23, 0), ("exit", 0, 31, 0),
    *(("item", x, y, 0.2) for x, y in TABLES),
    ("drone", -6, 16, 0.8), ("drone", 6, 16, 0.8), ("drone", -2, 21, 0.8),
    ("drone", 2, 21, 0.8), ("drone", -4, 30, 0.8), ("drone", 4, 30, 0.8),
)
#: The lamps' power in watts and their places on the right side or middle.
LAMPS: tuple[tuple[float, float, float], ...] = (
    (4, 2, 110.0), (4, 7, 110.0), (0, 8, 40.0), (5, 11, 130.0), (0, 16, 130.0),
    (5, 21, 130.0), (0, 22, 40.0), (4, 26, 110.0), (0, 31, 90.0),
)


def shell() -> None:
    """Lay the floor, the ceiling and the outer walls.

    Returns:
        None.
    """
    for x in range(-SIDE, SIDE + 1):
        for y in range(ENDS[0], ENDS[1] + 1):
            skin = next(t for a, b, t in FLOORS if a <= y <= b)
            kit.cube("floor", (x, y, -0.5), 1.0, skin)
            kit.cube("ceiling", (x, y, HIGH + 0.5), 1.0, "Plaster001")
            if abs(x) == SIDE or y in ENDS:
                column("wall", x, y, "Concrete044C")


def column(label: str, x: int, y: int, skin: str, bottom: int = 0) -> None:
    """Stack 1 m cubes from a height to the ceiling.

    Args:
        label: The objects' name.
        x: The cell in X.
        y: The cell in Y.
        skin: The texture set.
        bottom: The first cube's height.

    Returns:
        None.
    """
    for z in range(bottom, HIGH):
        kit.cube(label, (x, y, z + 0.5), 1.0, skin)


def door_wall(y: int) -> None:
    """Build a wall across the building with a 3 by 3 m gap for a door.

    Args:
        y: The wall's row.

    Returns:
        None.
    """
    for x in range(-SIDE + 1, SIDE):
        column("wall", x, y, "Concrete044C", 3 if abs(x) <= 1 else 0)
    for face in (-0.5, 0.5):
        door_frame(y + face)


def door_frame(y: float) -> None:
    """Frame one face of a door gap with 0.5 m cubes.

    The jambs leave a 2 m opening; the 2.5 m door hides its edges behind them
    and slides into the wall between the two faces.

    Args:
        y: The frame's depth.

    Returns:
        None.
    """
    for i in range(6):
        for x in (-1.25, 1.25):
            kit.cube("frame", (x, y, 0.25 + i * 0.5), 0.5, "Metal032")
        kit.cube("frame", (-1.25 + i * 0.5, y, 3.25), 0.5, "Metal032")


def table(x: int, y: int) -> None:
    """Build one table of 0.5 m cubes: a 1.5 by 1 m top on four legs.

    Args:
        x: The centre in X.
        y: The centre in Y.

    Returns:
        None.
    """
    for dx in (-0.5, 0.0, 0.5):
        for dy in (-0.25, 0.25):
            kit.cube("table", (x + dx, y + dy, 0.75), 0.5, "Planks020")
    for dx in (-0.5, 0.5):
        for dy in (-0.25, 0.25):
            kit.cube("table", (x + dx, y + dy, 0.25), 0.5, "Wood062")


def furnish() -> None:
    """Add the door walls, the pillars and the tables.

    Returns:
        None.
    """
    for row in DOOR_ROWS:
        door_wall(row)
    for x, y in PILLARS:
        column("pillar", x, y, "PaintedMetal004")
        column("pillar", -x, y, "PaintedMetal004")
    for x, y in TABLES:
        table(x, y)


def lamp(x: float, y: float, watts: float) -> None:
    """Hang one lamp under the ceiling.

    Args:
        x: Its X.
        y: Its Y.
        watts: Its power.

    Returns:
        None.
    """
    data = bpy.data.lights.new("lamp", "POINT")
    data.energy, data.color, data.shadow_soft_size = watts, (1.0, 0.93, 0.84), 0.3
    obj = bpy.data.objects.new("lamp", data)
    obj.location = (x, y, HIGH - 0.4)
    bpy.context.scene.collection.objects.link(obj)


def place() -> None:
    """Hang the lamps and place the markers with the kA panel's own button.

    Returns:
        None.
    """
    for x, y, watts in LAMPS:
        for side in ({x, -x}):
            lamp(side, y, watts)
    ka_addon.register()
    for kind, x, y, up in MARKERS:
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.scene.cursor.location = (x, y, up)
        bpy.ops.ka.role(kind=kind)


def world() -> None:
    """Set the dim world colour seen if anything were open.

    Returns:
        None.
    """
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("world")
    back = scene.world.node_tree.nodes["Background"]
    back.inputs["Color"].default_value = (0.01, 0.012, 0.016, 1.0)
    scene["ke_sealed"] = True
    scene["ke_prop_light"] = 12.0


def signature(obj: bpy.types.Object, flip: float) -> tuple:
    """Describe an object so that mirror twins read the same.

    Args:
        obj: The object.
        flip: -1.0 to describe its mirror image, else 1.0.

    Returns:
        What it is and where it is.
    """
    what = obj.get("ke") or (obj.data.name if obj.type == "MESH" else f"{obj.data.energy:.0f}W")
    at = obj.location
    return (what, round(at.x * flip, 3) + 0.0, round(at.y, 3), round(at.z, 3))


def check_symmetry() -> None:
    """Stop unless every object has its mirror twin.

    Returns:
        None.
    """
    objects = list(bpy.context.scene.objects)
    here = sorted(signature(o, 1.0) for o in objects)
    there = sorted(signature(o, -1.0) for o in objects)
    if here != there:
        raise SystemExit(f"not symmetric: {sorted(set(here) ^ set(there))[:6]}")
    cubes = sum(o.type == "MESH" for o in objects)
    print(f"build_cube_level.py: {cubes} cubes, {len(objects) - cubes} lamps and markers, symmetric")


def save() -> None:
    """Save the file with its texture paths relative, so any clone can open it.

    Returns:
        None.
    """
    path = str(kit.ROOT / "cube_level.blend")
    bpy.ops.wm.save_as_mainfile(filepath=path)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_as_mainfile(filepath=path)


def main() -> None:
    """Build, check and save the level.

    Returns:
        None.
    """
    kit.clear()
    shell()
    furnish()
    world()
    place()
    bpy.context.view_layer.update()
    check_symmetry()
    save()


if __name__ == "__main__":
    main()
