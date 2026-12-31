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
# File:    cube_kit.py
# Desc:    Cubes and materials shared by the level and the props.
# Created: 2026
"""Cubes and materials shared by the cube level and the cube props.

Everything here does in code what HOWTO.md does by hand: Add > Mesh > Cube,
then a material with Image Texture nodes for colour, roughness, metalness and
the OpenGL normal map.
"""

from __future__ import annotations

from pathlib import Path

import bmesh
import bpy

#: The engine folder.
ROOT: Path = Path(__file__).resolve().parent.parent
#: One mesh for every size and material, shared by its cubes.
MESHES: dict[tuple[float, str], bpy.types.Mesh] = {}
#: Each picture of a set: its file kind, its shader input, and if it is numbers.
PICTURES: tuple[tuple[str, str, bool], ...] = (
    ("Color", "Base Color", False), ("Roughness", "Roughness", True), ("Metalness", "Metallic", True),
)


def picture(mat: bpy.types.Material, name: str, kind: str, data: bool) -> bpy.types.Node | None:
    """Add one Image Texture node, if the texture set has that picture.

    Args:
        mat: The material to add to.
        name: The texture set, such as ``Tiles074``.
        kind: ``Color``, ``Roughness``, ``Metalness`` or ``NormalGL``.
        data: True for numbers rather than colours.

    Returns:
        The node, or None.
    """
    path = ROOT / "textures" / name / f"{name}_1K-JPG_{kind}.png"
    if not path.exists():
        return None
    node = mat.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = bpy.data.images.load(str(path), check_existing=True)
    node.image.colorspace_settings.name = "Non-Color" if data else "sRGB"
    return node


def bump(mat: bpy.types.Material, name: str, shader: bpy.types.Node) -> None:
    """Connect a texture set's normal map through a Normal Map node.

    Args:
        mat: The material.
        name: The texture set.
        shader: Its Principled BSDF node.

    Returns:
        None.
    """
    node = mat.node_tree.nodes.new("ShaderNodeNormalMap")
    mat.node_tree.links.new(picture(mat, name, "NormalGL", True).outputs["Color"], node.inputs["Color"])
    mat.node_tree.links.new(node.outputs["Normal"], shader.inputs["Normal"])


def wire(mat: bpy.types.Material, name: str, shader: bpy.types.Node) -> None:
    """Connect a texture set's pictures to the Principled BSDF.

    Args:
        mat: The material.
        name: The texture set.
        shader: Its Principled BSDF node.

    Returns:
        None.
    """
    link = mat.node_tree.links.new
    for kind, socket, data in PICTURES:
        node = picture(mat, name, kind, data)
        if node:
            link(node.outputs["Color"], shader.inputs[socket])
    bump(mat, name, shader)


def material(name: str) -> bpy.types.Material:
    """Give the material of a texture set, making it the first time.

    Args:
        name: The texture set.

    Returns:
        The material, named after the set.
    """
    if name not in bpy.data.materials:
        mat = bpy.data.materials.new(name)
        shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        wire(mat, name, shader)
    return bpy.data.materials[name]


def new_mesh(size: float, name: str) -> bpy.types.Mesh:
    """Make the mesh of a cube of one size and material.

    Args:
        size: The edge length in meters.
        name: The texture set.

    Returns:
        The new mesh.
    """
    mesh, bm = bpy.data.meshes.new(f"cube_{size}_{name}"), bmesh.new()
    bmesh.ops.create_cube(bm, size=size)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material(name))
    return mesh


def cube_mesh(size: float, name: str) -> bpy.types.Mesh:
    """Give the mesh of a cube of one size and material.

    Args:
        size: The edge length in meters.
        name: The texture set.

    Returns:
        The shared mesh.
    """
    if (size, name) not in MESHES:
        MESHES[(size, name)] = new_mesh(size, name)
    return MESHES[(size, name)]


def cube(label: str, at: tuple[float, float, float], size: float, name: str) -> bpy.types.Object:
    """Place one cube in the scene.

    Args:
        label: The object's name; never a game role.
        at: The cube's centre.
        size: The edge length in meters.
        name: The texture set.

    Returns:
        The new object.
    """
    obj = bpy.data.objects.new(label, cube_mesh(size, name))
    obj.location = at
    bpy.context.scene.collection.objects.link(obj)
    return obj


def clear() -> None:
    """Empty the file.

    Returns:
        None.
    """
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MESHES.clear()
