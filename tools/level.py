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
# File:    level.py
# Desc:    Turn a Blender file into the level the engine loads.
# Created: 2026
r"""Turn NAME.blend into assets/NAME.glb, the level file the engine reads.

Run it through level.sh, or directly::

    blender -b my.blend --python tools/level.py

Model normally in Blender (Z up, meters). Nothing in the .blend is changed.

Give any object a game role with the kA panel (``ka_addon.py``), or just name
it ``player``, ``drone``, ``item``, ``door`` or ``exit``. Empties
are easiest; a mesh with a role marks its spot and is replaced by the engine's
own model. The player, doors and exit stand on the floor below them; drones
and items stay exactly where you put them. With no player the start is the
middle of the level.

All lighting is Blender's: your lamps (Add > Light) and your world color are
baked as they are. Nothing is added, so a level with no light is dark.

Materials are yours: image textures or plain Principled colors, metalness and
roughness are exported as you made them, and nothing is textured for you. A
face with no material is plain grey. Procedural nodes do not export.
"""

from __future__ import annotations

import json
import math
import re
import struct
import tempfile
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

#: The engine folder.
ROOT: Path = Path(__file__).resolve().parent.parent
#: The level file, named after the .blend it comes from.
OUT: Path = ROOT / "assets" / f"{Path(bpy.data.filepath).stem}.glb"
#: Every game role an object can have.
KINDS: tuple[str, ...] = ("player", "drone", "item", "door", "exit")
#: The lightmap's width and height in pixels.
LIGHT_SIZE: int = 4096
#: The brightest baked light; level.fs multiplies by it.
LIGHT_RANGE: float = 4.0
#: Cycles samples for the bake.
LIGHT_SAMPLES: int = 1024
#: The compositor nodes of the denoiser, in the order they are wired.
DENOISE_NODES: tuple[str, ...] = ("CompositorNodeImage", "CompositorNodeDenoise", "NodeGroupOutput")
#: Straight down in Blender.
DOWN: Vector = Vector((0.0, 0.0, -1.0))


# ---------------------------------------------------------------------------
# Markers
# ---------------------------------------------------------------------------


def role(obj: bpy.types.Object) -> str | None:
    """Give the game role of an object, if it has one.

    The kA panel stores it in the ``ke`` property. Without that, the name
    decides: ``drone``, ``drone.001``, ``drone_left`` and ``drone 2`` are all
    drones, while ``doorframe`` is ordinary geometry.

    Args:
        obj: Any object.

    Returns:
        A name in ``KINDS``, or None for scenery.
    """
    if obj.get("ke") in KINDS:
        return obj["ke"]
    match = re.match(rf"({'|'.join(KINDS)})($|[._ 0-9-])", obj.name.lower())
    return match.group(1) if match and obj.type in {"EMPTY", "MESH"} else None


def marker_spot(obj: bpy.types.Object) -> Vector:
    """Give the spot an object with a role marks.

    Args:
        obj: An empty or a mesh.

    Returns:
        The empty's position, or the middle of the mesh.
    """
    if obj.type != "MESH":
        return obj.matrix_world.translation.copy()
    return obj.matrix_world @ (sum((Vector(c) for c in obj.bound_box), Vector()) / 8.0)


def read_markers() -> list[list]:
    """Read every object with a role as kind, position and turn about Z.

    A mesh with a role marks its spot only: the engine draws its own model
    there, so the mesh is left out of the level.

    Returns:
        One ``[kind, position, turn]`` list per marker, in name order.
    """
    objects = sorted(bpy.context.scene.objects, key=lambda o: o.name)
    return [[role(o), marker_spot(o), o.matrix_world.to_euler().z] for o in objects if role(o)]


def lamp_marker(obj: bpy.types.Object, boost: float) -> list:
    """Turn one lamp into a light marker.

    Args:
        obj: A lamp that renders.
        boost: How much to brighten it for the moving props.

    Returns:
        A ``["light", position, 0.0, color]`` list.
    """
    matrix = obj.matrix_world.copy()
    obj.parent, obj.matrix_world = None, matrix
    sun = obj.data.type == "SUN"
    at = matrix.translation + (matrix.to_3x3() @ Vector((0.0, 0.0, 8.0)) if sun else Vector())
    strength = min(obj.data.energy / (3.0 if sun else 1000.0) * boost, 2.0)
    return ["light", at, 0.0, [c * strength for c in obj.data.color]]


def read_lamps() -> list[list]:
    """Read your Blender lamps: they light the bake and the moving props.

    A scene with many gentle lamps can set ``ke_prop_light`` to brighten the
    moving props without changing the baked walls.

    Returns:
        One light marker per lamp that renders.
    """
    boost = bpy.context.scene.get("ke_prop_light", 1.0)
    lamps = [o for o in bpy.context.view_layer.objects if o.type == "LIGHT" and not o.hide_render]
    return [lamp_marker(o, boost) for o in lamps]


# ---------------------------------------------------------------------------
# Geometry
# ---------------------------------------------------------------------------


def level_meshes() -> list[bpy.types.Object]:
    """List every visible object that becomes part of the level.

    Returns:
        The objects that have a shape and no role.
    """
    kinds = {"MESH", "CURVE", "SURFACE", "FONT", "META"}
    meshes = [o for o in bpy.context.view_layer.objects if o.type in kinds and o.visible_get() and not role(o)]
    if not meshes:
        raise SystemExit("level.py: the .blend has no visible mesh")
    return meshes


def select_only(objects: list[bpy.types.Object]) -> None:
    """Select these objects and make the first one active.

    Args:
        objects: The objects to select.

    Returns:
        None.
    """
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


def join_meshes() -> bpy.types.Object:
    """Apply modifiers and transforms and join every visible mesh into one.

    Returns:
        The joined level object.
    """
    select_only(meshes := level_meshes())
    bpy.ops.object.make_single_user(object=True, obdata=True)
    bpy.ops.object.convert(target="MESH")
    if len(meshes) > 1:
        bpy.ops.object.join()
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return bpy.context.view_layer.objects.active


def tree_of(obj: bpy.types.Object) -> BVHTree:
    """Build a tree for casting rays at the level.

    Args:
        obj: The joined level.

    Returns:
        The tree.
    """
    return BVHTree.FromObject(obj, bpy.context.evaluated_depsgraph_get())


def find_spawn(obj: bpy.types.Object, markers: list[list]) -> Vector:
    """Give a point at the player's eye height, which is in the open air.

    Args:
        obj: The joined level.
        markers: The markers read from the file; gains a player if it has none.

    Returns:
        The point.
    """
    marked = next((m[1] for m in markers if m[0] == "player"), None)
    middle = sum((Vector(c) for c in obj.bound_box), Vector()) / 8.0
    hit = tree_of(obj).ray_cast(marked + Vector((0, 0, 0.1)) if marked else middle, DOWN)[0]
    if hit is None:
        raise SystemExit("level.py: no floor under the start; add an empty named player")
    if not marked:
        markers.append(["player", hit.copy(), 0.0])
    return hit + Vector((0.0, 0.0, 1.7))


def flood(first: bmesh.types.BMFace, seen: set) -> list:
    """Collect the faces connected to one face.

    Args:
        first: Where to start.
        seen: Faces already collected; grows.

    Returns:
        The faces of the piece.
    """
    piece, todo = [first], [first]
    while todo:
        near = [f for e in todo.pop().edges for f in e.link_faces if f not in seen]
        seen.update(near)
        todo.extend(near)
        piece.extend(dict.fromkeys(near))
    return piece


def islands(bm: bmesh.types.BMesh) -> list[list]:
    """Split the faces into connected pieces.

    Args:
        bm: The level's mesh.

    Returns:
        One face list per piece.
    """
    seen, pieces = set(), []
    for first in bm.faces:
        if first not in seen:
            seen.add(first)
            pieces.append(flood(first, seen))
    return pieces


def piece_tree(piece: list) -> BVHTree:
    """Build a tree for casting rays at one piece.

    Args:
        piece: The faces of one piece.

    Returns:
        The tree.
    """
    verts = [v.co.copy() for f in piece for v in f.verts]
    ends = np.cumsum([len(f.verts) for f in piece])
    polys = [list(range(e - len(f.verts), e)) for f, e in zip(piece, ends)]
    return BVHTree.FromPolygons(verts, polys)


def encloses(piece: list, point: Vector) -> bool:
    """Test whether a closed piece surrounds a point, by counting ray hits.

    Args:
        piece: The faces of one closed piece.
        point: The point to test.

    Returns:
        True if the point is inside.
    """
    tree, hits, at = piece_tree(piece), 0, point
    ray = Vector((0.5377, 0.6131, 0.5782)).normalized()
    while (hit := tree.ray_cast(at, ray)[0]) is not None:
        hits, at = hits + 1, hit + ray * 1e-4
    return hits % 2 == 1


def wrong_way(piece: list, spawn: Vector) -> list:
    """List the faces of a piece that look away from the open air.

    Args:
        piece: The faces of one piece.
        spawn: A point in the open air.

    Returns:
        The faces to turn around.
    """
    if all(len(e.link_faces) == 2 for f in piece for e in f.edges):
        return piece if encloses(piece, spawn) else []
    return [f for f in piece if f.normal.dot(spawn - f.calc_center_median()) < 0]


def face_the_player(bm: bmesh.types.BMesh, spawn: Vector) -> None:
    """Turn every face toward the open air, so rooms are visible from inside.

    A closed piece around the player is a room and faces inward; any other
    closed piece is a solid and faces outward. Loose sheets face the start.

    Args:
        bm: The level's mesh.
        spawn: A point in the open air.

    Returns:
        None.
    """
    for piece in islands(bm):
        bmesh.ops.recalc_face_normals(bm, faces=piece)
        bmesh.ops.reverse_faces(bm, faces=wrong_way(piece, spawn))
    bm.normal_update()


def twin_faces(bm: bmesh.types.BMesh) -> list:
    """Find the faces that lie flat against another face.

    Args:
        bm: The level's mesh.

    Returns:
        Every face that shares all its corners with another.
    """
    twins = {}
    for face in bm.faces:
        key = frozenset(tuple(round(c, 3) for c in v.co) for v in face.verts)
        twins.setdefault(key, []).append(face)
    return [f for pair in twins.values() if len(pair) > 1 for f in pair]


def on_bound(face: bmesh.types.BMFace, axis: int, low: list, high: list) -> bool:
    """Test whether a face lies on the bounds and looks outward along an axis.

    Args:
        face: The face.
        axis: 0, 1 or 2.
        low: The smallest corner of the level.
        high: The largest corner of the level.

    Returns:
        True if it is part of the outer skin.
    """
    bound = (high if face.normal[axis] > 0 else low)[axis]
    return abs(face.normal[axis]) > 0.9 and abs(face.calc_center_median()[axis] - bound) < 1e-3


def outer_skin(bm: bmesh.types.BMesh) -> list:
    """Find the faces on the outside of the building, seen from nowhere.

    Args:
        bm: The level's mesh.

    Returns:
        The faces lying on the bounds and looking outward.
    """
    low = [min(v.co[i] for v in bm.verts) for i in range(3)]
    high = [max(v.co[i] for v in bm.verts) for i in range(3)]
    return [f for f in bm.faces for i in range(3) if on_bound(f, i, low, high)]


def drop_hidden(bm: bmesh.types.BMesh) -> None:
    """Delete the faces nobody can ever see, where two cubes touch.

    A scene with the ``ke_sealed`` property is a closed building, so its outer
    skin goes too.

    Args:
        bm: The level's mesh, its faces already turned the right way.

    Returns:
        None.
    """
    bmesh.ops.delete(bm, geom=twin_faces(bm), context="FACES")
    if bpy.context.scene.get("ke_sealed"):
        bmesh.ops.delete(bm, geom=outer_skin(bm), context="FACES")


# ---------------------------------------------------------------------------
# Materials and UVs
# ---------------------------------------------------------------------------


def box_uv(face: bmesh.types.BMFace, uv: bmesh.types.BMLayerItem, tile: float) -> None:
    """Lay a tiling texture flat on a face, at its real size.

    Args:
        face: The face.
        uv: The mesh's first UV layer.
        tile: Meters covered by one copy of the texture.

    Returns:
        None.
    """
    axis = max(range(3), key=lambda k: abs(face.normal[k]))
    a, b = [(1, 2), (0, 2), (0, 1)][axis]
    for loop in face.loops:
        loop[uv].uv = (loop.vert.co[a] / tile, loop.vert.co[b] / tile)


def tile_bare_faces(bm: bmesh.types.BMesh) -> None:
    """Give every face that has no UVs a flat tiling.

    Args:
        bm: The level's mesh.

    Returns:
        None.
    """
    uv = bm.loops.layers.uv.verify()
    for face in bm.faces:
        if all(loop[uv].uv.length == 0 for loop in face.loops):
            box_uv(face, uv, 2.0)


def fill_slots(mesh: bpy.types.Mesh, mats: list) -> None:
    """Put Blender's ordinary grey wherever a face has no material.

    Args:
        mesh: The level's mesh.
        mats: Its material slots, some of which may be empty.

    Returns:
        None.
    """
    plain = bpy.data.materials.new("ka_plain") if None in mats else None
    if not mesh.materials:
        mesh.materials.append(plain)
    for i, mat in enumerate(mats):
        mesh.materials[i] = mat or plain
    mesh.update()


def write_back(bm: bmesh.types.BMesh, mesh: bpy.types.Mesh) -> None:
    """Store the edited mesh and let the working copy go.

    Args:
        bm: The working copy.
        mesh: The mesh to store it in.

    Returns:
        None.
    """
    bm.to_mesh(mesh)
    bm.free()


def dress(obj: bpy.types.Object, spawn: Vector) -> None:
    """Fix face directions and cut into triangles, keeping your materials.

    Args:
        obj: The joined level.
        spawn: A point in the open air.

    Returns:
        None.
    """
    mats, bm = list(obj.data.materials) or [None], bmesh.new()
    bm.from_mesh(obj.data)
    face_the_player(bm, spawn)
    drop_hidden(bm)
    tile_bare_faces(bm)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    write_back(bm, obj.data)
    fill_slots(obj.data, mats)


def floor_warning(marker: list, hit: Vector | None) -> None:
    """Warn about a marker with no floor, or an item lying on it.

    Args:
        marker: The marker.
        hit: The floor below it, or None.

    Returns:
        None.
    """
    if hit is None:
        print(f"level.py: warning: a {marker[0]} has no floor under it")
    elif marker[0] == "item" and marker[1].z - hit.z < 0.4:
        print("level.py: warning: an item is on the floor; raise it about 1.25 m to collect it")


def place_markers(obj: bpy.types.Object, markers: list[list]) -> list[list]:
    """Stand the player, doors and exit on the floor below them.

    Drones, items and lights stay exactly where you put them in Blender.

    Args:
        obj: The joined level.
        markers: The markers read from the file, lamps included.

    Returns:
        The finished markers.
    """
    tree = tree_of(obj)
    for marker in (m for m in markers if m[0] != "light"):
        hit = tree.ray_cast(marker[1] + Vector((0, 0, 0.1)), DOWN)[0]
        floor_warning(marker, hit)
        if hit is not None and marker[0] in ("player", "door", "exit"):
            marker[1] = hit
    return markers


# ---------------------------------------------------------------------------
# Light
# ---------------------------------------------------------------------------


def light_uv(obj: bpy.types.Object) -> None:
    """Give the level a second UV set in which no two faces overlap.

    Args:
        obj: The joined level.

    Returns:
        None.
    """
    layers = obj.data.uv_layers
    while len(layers) > 1:
        layers.remove(layers[1])
    layers[0].active_render = True
    layers.active = layers.new(name="Light")
    select_only([obj])
    unwrap()


def unwrap() -> None:
    """Unwrap the selected object into the active UV set.

    Returns:
        None.
    """
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.002)
    bpy.ops.object.mode_set(mode="OBJECT")


def use_gpu() -> None:
    """Turn on every Metal device for Cycles.

    Returns:
        None.
    """
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "METAL"
    prefs.get_devices()
    for device in prefs.devices:
        device.use = True


def setup_cycles() -> None:
    """Switch to Cycles on the GPU; your lights and world stay as they are.

    Returns:
        None.
    """
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    use_gpu()
    scene.cycles.device = "GPU"
    scene.cycles.samples = LIGHT_SAMPLES
    scene.render.bake.use_selected_to_active = False


def unmetal_node(tree: bpy.types.NodeTree, socket: bpy.types.NodeSocket) -> tuple:
    """Set one metalness input to zero.

    Args:
        tree: The material's node tree.
        socket: Its Metallic input.

    Returns:
        What to hand to ``remetal`` to put it back.
    """
    source = socket.links[0].from_socket if socket.is_linked else None
    saved = (tree, socket, source, socket.default_value)
    for link in list(socket.links):
        tree.links.remove(link)
    socket.default_value = 0.0
    return saved


def unmetal(materials: list[bpy.types.Material]) -> list[tuple]:
    """Make every material non-metal while the light is baked.

    A metal takes no diffuse light, so it would bake black.

    Args:
        materials: The level's materials.

    Returns:
        What to hand to ``remetal`` to put each one back.
    """
    trees = [m.node_tree for m in materials]
    return [unmetal_node(t, n.inputs["Metallic"]) for t in trees for n in t.nodes if n.type == "BSDF_PRINCIPLED"]


def remetal(saved: list[tuple]) -> None:
    """Give the materials their metalness back after the bake.

    Args:
        saved: What ``unmetal`` returned.

    Returns:
        None.
    """
    for tree, socket, source, value in saved:
        socket.default_value = value
        if source:
            tree.links.new(socket, source)


def denoise(image: bpy.types.Image, path: Path) -> None:
    """Remove the grain from the bake with Blender's compositor denoiser.

    Args:
        image: The baked light.
        path: Where to write the clean PNG.

    Returns:
        None.
    """
    tree = bpy.data.node_groups.new("ka_denoise", "CompositorNodeTree")
    tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    source, clean, out = (tree.nodes.new(k) for k in DENOISE_NODES)
    source.image, scene = image, bpy.context.scene
    tree.links.new(source.outputs["Image"], clean.inputs["Image"])
    tree.links.new(clean.outputs["Image"], out.inputs["Image"])
    scene.compositing_node_group = tree
    render_to(scene, path)


def plain_view(scene: bpy.types.Scene) -> None:
    """Make sure the saved picture is the baked numbers, with no look applied.

    Args:
        scene: The scene to set.

    Returns:
        None.
    """
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure, scene.view_settings.gamma = 0.0, 1.0
    scene.view_settings.use_curve_mapping = False


def png_output(scene: bpy.types.Scene, path: Path) -> None:
    """Point the render at an 8-bit RGB PNG of the lightmap's size.

    Args:
        scene: The scene to set.
        path: The PNG to write.

    Returns:
        None.
    """
    scene.render.resolution_x = scene.render.resolution_y = LIGHT_SIZE
    scene.render.resolution_percentage = 100
    settings = scene.render.image_settings
    settings.file_format, settings.color_mode, settings.color_depth = "PNG", "RGB", "8"
    scene.render.filepath = str(path)


def render_to(scene: bpy.types.Scene, path: Path) -> None:
    """Run the compositor and save its result as an 8-bit sRGB PNG.

    Args:
        scene: The scene holding the compositor tree.
        path: The PNG to write.

    Returns:
        None.
    """
    if not scene.camera:
        scene.camera = bpy.data.objects.new("ka_camera", bpy.data.cameras.new("ka_camera"))
        scene.collection.objects.link(scene.camera)
    scene.render.use_compositing, scene.render.use_sequencer = True, False
    scene.render.dither_intensity = 1.0
    plain_view(scene)
    png_output(scene, path)
    bpy.ops.render.render(write_still=True)


def bake_targets(materials: list[bpy.types.Material], image: bpy.types.Image) -> list[tuple]:
    """Give every material a node that receives the bake.

    Args:
        materials: The level's materials.
        image: The picture to bake into.

    Returns:
        Each material with its new node.
    """
    targets = [(m, m.node_tree.nodes.new("ShaderNodeTexImage")) for m in materials]
    for mat, node in targets:
        node.image = image
        mat.node_tree.nodes.active = node
    return targets


def drop_targets(targets: list[tuple]) -> None:
    """Take the bake nodes out of the materials again.

    Args:
        targets: What ``bake_targets`` returned.

    Returns:
        None.
    """
    for mat, node in targets:
        mat.node_tree.nodes.remove(node)


def scale_down(image: bpy.types.Image) -> None:
    """Divide the baked light so the brightest value fits in a PNG.

    Args:
        image: The baked light.

    Returns:
        None.
    """
    px = np.empty(LIGHT_SIZE * LIGHT_SIZE * 4, dtype=np.float32)
    image.pixels.foreach_get(px)
    px.reshape(-1, 4)[:, :3] /= LIGHT_RANGE
    image.pixels.foreach_set(px)


def bake_diffuse(materials: list[bpy.types.Material]) -> None:
    """Bake direct and bounced light with the materials made non-metal.

    Args:
        materials: The level's materials.

    Returns:
        None.
    """
    saved = unmetal(materials)
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=8)
    remetal(saved)


def bake_light(obj: bpy.types.Object) -> bytes:
    """Bake direct and bounced light into one image.

    Args:
        obj: The joined level, with its light UV set active.

    Returns:
        The lightmap as PNG bytes.
    """
    image = bpy.data.images.new("Lightmap", LIGHT_SIZE, LIGHT_SIZE, float_buffer=True)
    targets = bake_targets(materials := list(obj.data.materials), image)
    bake_diffuse(materials)
    scale_down(image)
    path = Path(tempfile.mkdtemp()) / "lightmap.png"
    denoise(image, path)
    drop_targets(targets)
    return path.read_bytes()


# ---------------------------------------------------------------------------
# Writing the file
# ---------------------------------------------------------------------------


def read_sky() -> list:
    """Read the world color, which fills the screen behind the level.

    Returns:
        A ``["sky", origin, 0.0, color]`` marker.
    """
    world = bpy.context.scene.world
    node = world.node_tree.nodes.get("Background") if world else None
    strength = node.inputs["Strength"].default_value if node else 0.0
    rgb = node.inputs["Color"].default_value[:3] if node else (0.0, 0.0, 0.0)
    return ["sky", Vector(), 0.0, [min(c * strength, 1.0) ** (1.0 / 2.2) for c in rgb]]


def marker_line(kind: str, at: Vector, turn: float, color: list) -> str:
    """Write one marker in the engine's axes (Y up).

    Args:
        kind: The role.
        at: Its position in Blender's axes.
        turn: Its turn about Blender's Z.
        color: Red, green and blue for a light or the sky, else empty.

    Returns:
        The line ``kind x y z yaw [r g b]``.
    """
    line = f"{kind} {at.x:.4f} {at.z:.4f} {-at.y:.4f} {-turn:.4f}"
    return line + "".join(f" {c:.4f}" for c in color)


def marker_text(markers: list[list]) -> bytes:
    """Write the markers as lines of text.

    Args:
        markers: The finished markers, in Blender's axes.

    Returns:
        The lines as bytes.
    """
    lines = [marker_line(m[0], m[1], m[2], m[3] if len(m) > 3 else []) for m in markers]
    return ("\n".join(lines) + "\n").encode()


def bare_png(data: bytes) -> bytes:
    """Drop a PNG's text chunks, where Blender notes your file's full path.

    Args:
        data: The PNG.

    Returns:
        The same picture without the notes.
    """
    at, out = 8, data[:8]
    while at < len(data):
        end = at + 12 + struct.unpack_from(">I", data, at)[0]
        out, at = out + (b"" if data[at + 4 : at + 8] in (b"tEXt", b"iTXt", b"zTXt") else data[at:end]), end
    return out


def chunk(name: bytes, body: bytes, pad: bytes) -> bytes:
    """Wrap bytes as one glTF chunk, padded to four.

    Args:
        name: The four-letter chunk name.
        body: The bytes.
        pad: The byte to pad with.

    Returns:
        The chunk.
    """
    body += pad * (-len(body) % 4)
    return struct.pack("<I4s", len(body), name) + body


def export_glb() -> None:
    """Export the selected level as a .glb.

    Returns:
        None.
    """
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", use_selection=True,
                              export_yup=True, export_tangents=True, export_extras=False)


def pack(markers: list[list], lightmap: bytes) -> None:
    """Export the level and append the marker and lightmap chunks to it.

    Args:
        markers: The finished markers.
        lightmap: The lightmap as PNG bytes.

    Returns:
        None.
    """
    export_glb()
    data = bytearray(OUT.read_bytes())
    data += chunk(b"KELV", marker_text(markers), b" ") + chunk(b"KEIM", bare_png(lightmap), b"\0")
    struct.pack_into("<I", data, 8, len(data))
    OUT.write_bytes(data)


def prepare() -> tuple[bpy.types.Object, list[list]]:
    """Read the markers, then join and dress the level.

    Returns:
        The level object and its finished markers.
    """
    markers = read_markers() + read_lamps()
    if not any(m[0] == "light" for m in markers):
        print("level.py: warning: the level has no lights, so it will be dark")
    obj = join_meshes()
    dress(obj, find_spawn(obj, markers))
    return obj, place_markers(obj, markers) + [read_sky()]


def main() -> None:
    """Convert the open .blend into the engine's level file.

    Returns:
        None.
    """
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    obj, markers = prepare()
    light_uv(obj)
    setup_cycles()
    pack(markers, bake_light(obj))
    print("level.py: wrote", OUT)
    print("level.py:", json.dumps({k: sum(m[0] == k for m in markers) for k in KINDS}))


if __name__ == "__main__":
    main()
