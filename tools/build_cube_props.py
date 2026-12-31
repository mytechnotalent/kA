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
# File:    build_cube_props.py
# Desc:    Build every moving prop from cubes.
# Created: 2026
"""Build every moving prop from cubes and export each to assets/.

Run it headless::

    blender -b --factory-startup --python tools/build_cube_props.py

It writes the door, item, exit, drone, rotor and gun. Each is centred where
the engine draws it from. Blender's Z is up and its Y is the engine's -Z, so
the gun points along +Y.
"""

from __future__ import annotations

import sys
from collections.abc import Callable
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cube_kit as kit  # noqa: E402 (needs the path line above first)

#: How far each motor sits from the drone's centre; drone.s says the same.
MOTOR: float = 0.4375


def door() -> None:
    """A 2.5 by 3 by 0.5 m slab of 0.5 m cubes with a red lock.

    Returns:
        None.
    """
    for i in range(5):
        for j in range(6):
            x, z = -1.0 + i * 0.5, -1.25 + j * 0.5
            rim = i in (0, 4) or j in (0, 5)
            skin = "MetalPlates004" if rim else "MetalPlates001"
            kit.cube("leaf", (x, 0.0, z), 0.5, "PaintedMetal004" if i == 2 and j in (2, 3) else skin)


def item() -> None:
    """One gold 0.5 m cube.

    Returns:
        None.
    """
    kit.cube("core", (0.0, 0.0, 0.0), 0.5, "Metal007")


def exit_pillar() -> None:
    """A 3 m column of 0.5 m cubes, which the engine tints.

    Returns:
        None.
    """
    for i in range(6):
        kit.cube("beacon", (0.0, 0.0, -1.25 + i * 0.5), 0.5, "Metal032")


def motor(sx: float, sy: float) -> None:
    """One arm of small cubes from the body out to its motor.

    Args:
        sx: The side along X.
        sy: The side along Y.

    Returns:
        None.
    """
    for step in (0.28125, 0.34375):
        kit.cube("arm", (sx * step, sy * step, 0.0), 0.0625, "MetalPlates004")
    kit.cube("motor", (sx * MOTOR, sy * MOTOR, 0.0), 0.125, "Metal032")
    kit.cube("bell", (sx * MOTOR, sy * MOTOR, 0.09375), 0.0625, "Metal007")
    kit.cube("foot", (sx * MOTOR, sy * MOTOR, -0.09375), 0.0625, "MetalPlates004")


def drone() -> None:
    """A red 0.5 m cube on four arms, with an eye on each face of travel.

    Returns:
        None.
    """
    kit.cube("body", (0.0, 0.0, 0.0), 0.5, "PaintedMetal004")
    for side in (-1.0, 1.0):
        kit.cube("eye", (side * 0.25, 0.0, 0.0), 0.125, "Metal007")
        kit.cube("eye", (0.0, side * 0.25, 0.0), 0.125, "Metal007")
        for other in (-1.0, 1.0):
            motor(side, other)


def rotor() -> None:
    """A blade of small cubes through a gold hub.

    Returns:
        None.
    """
    kit.cube("hub", (0.0, 0.0, 0.0), 0.0625, "Metal007")
    for i in range(1, 4):
        for side in (-1.0, 1.0):
            kit.cube("blade", (side * (0.015625 + i * 0.046875), 0.0, 0.0), 0.046875, "MetalPlates004")


def gun() -> None:
    """A twin-barrel shotgun of small cubes, its muzzle 0.76 m ahead.

    Returns:
        None.
    """
    for i in range(16):
        for side in (-0.025, 0.025):
            kit.cube("barrel", (side, -0.02 + i * 0.05, 0.035), 0.05, "Metal032")
    for i in range(5):
        kit.cube("frame", (0.0, -0.18 + i * 0.09, -0.02), 0.09, "MetalPlates001")
    for i in range(4):
        kit.cube("pump", (0.0, 0.28 + i * 0.06, -0.015), 0.06, "Wood062")
        kit.cube("grip", (0.0, -0.2 - i * 0.03, -0.05 - i * 0.045), 0.06, "Wood062")


def matte() -> None:
    """Unplug every metalness picture: the engine has nothing to reflect.

    Returns:
        None.
    """
    for mat in bpy.data.materials:
        for link in [n for n in mat.node_tree.links if n.to_socket.name == "Metallic"]:
            mat.node_tree.links.remove(link)


def export(name: str, build: Callable[[], None]) -> None:
    """Build one prop in an empty file and write its .glb.

    Args:
        name: The file name without .glb.
        build: The function that places its cubes.

    Returns:
        None.
    """
    kit.clear()
    build()
    matte()
    bpy.ops.export_scene.gltf(filepath=str(kit.ROOT / "assets" / f"{name}.glb"), export_format="GLB",
                              export_yup=True, export_tangents=True, export_apply=True)


def main() -> None:
    """Export all six props.

    Returns:
        None.
    """
    for name, build in (("door", door), ("item", item), ("exit", exit_pillar),
                        ("drone", drone), ("rotor", rotor), ("gun", gun)):
        export(name, build)
        print(f"build_cube_props.py: wrote assets/{name}.glb")


if __name__ == "__main__":
    main()
