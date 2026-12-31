#!/bin/bash
# =============================================================
# FILE: launch.sh
#
# DESCRIPTION:
# What a double click on kA.app runs.
#
# BRIEF:
# The engine opens its files by relative paths, so this steps into
# the Resources folder of the app before the engine takes over.
#
# AUTHOR: Kevin Thomas
# CREATION DATE: December 31, 2026
# UPDATE DATE: December 31, 2026
# =============================================================

# Folder of the program inside the app
HERE="$(cd "$(dirname "$0")" && pwd)"

# The assets and shaders of the app
cd "$HERE/../Resources"

# Become the engine, so the Dock keeps the icon of the app
exec "$HERE/engine" assets/cube_level.glb
