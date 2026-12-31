#!/bin/bash
# =============================================================
# FILE: level.sh
#
# DESCRIPTION:
# Turn a Blender file into the level the engine loads.
#
# BRIEF:
# ./level.sh              converts new_level.blend.
# ./level.sh my.blend     converts another file.
# It only builds the level; ./play.sh launches the game.
#
# AUTHOR: Kevin Thomas
# CREATION DATE: December 31, 2026
# UPDATE DATE: December 31, 2026
# =============================================================

# Stop at the first failed command
set -euo pipefail

# The engine folder, and the Blender file to convert
HERE="$(cd "$(dirname "$0")" && pwd)"
BLEND="${1:-$HERE/new_level.blend}"
BLEND="$(cd "$(dirname "$BLEND")" && pwd)/$(basename "$BLEND")"

# Convert the .blend into assets/NAME.glb
blender -b "$BLEND" --python-exit-code 1 --python "$HERE/tools/level.py"
