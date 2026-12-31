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
# File:    ka_addon.py
# Desc:    The Blender panel that gives objects their game role.
# Created: 2026
"""The kA panel for Blender: give the selected objects a role in the game.

Install once: Edit > Preferences > Add-ons > the arrow menu > Install from
Disk, and pick this file. The panel is in the 3D view's sidebar (press N),
on the kA tab.

With objects selected, a button gives them that role. With nothing selected,
it drops a new marker at the 3D cursor. Roles are read by ``level.py``.
"""

from __future__ import annotations

import bpy

#: What Blender shows in its add-on list.
bl_info = {"name": "kA Level Tools", "author": "Kevin Thomas", "version": (1, 0, 0),
           "blender": (4, 2, 0), "category": "Object"}

#: Each role: its key, button label, and how its empty is drawn.
ROLES: tuple[tuple[str, str, str], ...] = (
    ("player", "Player start", "SINGLE_ARROW"),
    ("door", "Door", "CUBE"),
    ("drone", "Drone", "SPHERE"),
    ("item", "Item", "PLAIN_AXES"),
    ("exit", "Exit", "CONE"),
)


#: How far above the 3D cursor a new marker appears, in meters.
LIFT: dict[str, float] = {"drone": 1.4, "item": 1.25}


class KA_OT_role(bpy.types.Operator):
    """Give the selection this role, or add a marker at the 3D cursor"""

    bl_idname = "ka.role"
    bl_label = "Set kA role"
    bl_options = {"REGISTER", "UNDO"}

    kind: bpy.props.StringProperty()

    def execute(self, context: bpy.types.Context) -> set[str]:
        """Tag the selected objects, or make a tagged empty.

        Args:
            context: Blender's context.

        Returns:
            The operator result set.
        """
        targets = list(context.selected_objects) or [self.add_marker(context)]
        for obj in targets:
            obj["ke"] = self.kind
            obj.name = self.kind
            obj.show_name = True
        return {"FINISHED"}

    def add_marker(self, context: bpy.types.Context) -> bpy.types.Object:
        """Make an empty for this role at the 3D cursor.

        Args:
            context: Blender's context.

        Returns:
            The new object.
        """
        empty = bpy.data.objects.new(self.kind, None)
        empty.empty_display_type = next(r[2] for r in ROLES if r[0] == self.kind)
        empty.location = context.scene.cursor.location
        empty.location.z += LIFT.get(self.kind, 0.0)
        context.collection.objects.link(empty)
        return empty


class KA_OT_clear(bpy.types.Operator):
    """Make the selected objects ordinary scenery again"""

    bl_idname = "ka.clear"
    bl_label = "Clear role"
    bl_options = {"REGISTER", "UNDO"}

    def execute(self, context: bpy.types.Context) -> set[str]:
        """Remove the role and the role name from the selection.

        Args:
            context: Blender's context.

        Returns:
            The operator result set.
        """
        for obj in context.selected_objects:
            if "ke" in obj:
                obj.name = f"was_{obj['ke']}"
                del obj["ke"]
                obj.show_name = False
        return {"FINISHED"}


class KA_PT_panel(bpy.types.Panel):
    """The kA tab in the 3D view's sidebar"""

    bl_label = "kA roles"
    bl_space_type = "VIEW_3D"
    bl_region_type = "UI"
    bl_category = "kA"

    def draw(self, context: bpy.types.Context) -> None:
        """Lay out one button per role.

        Args:
            context: Blender's context.

        Returns:
            None.
        """
        for kind, label, _ in ROLES:
            self.layout.operator("ka.role", text=label).kind = kind
        self.layout.separator()
        self.layout.operator("ka.clear")


#: Everything Blender has to register.
CLASSES: tuple[type, ...] = (KA_OT_role, KA_OT_clear, KA_PT_panel)


def register() -> None:
    """Add the panel and its buttons.

    Returns:
        None.
    """
    for cls in CLASSES:
        bpy.utils.register_class(cls)


def unregister() -> None:
    """Remove the panel and its buttons.

    Returns:
        None.
    """
    for cls in reversed(CLASSES):
        bpy.utils.unregister_class(cls)


if __name__ == "__main__":
    register()
