#!/bin/bash
# =============================================================
# FILE: play.sh
#
# DESCRIPTION:
# Launch the game on a level that level.sh has built.
#
# BRIEF:
# ./play.sh               plays cube_level.
# ./play.sh my            plays assets/my.glb.
# The engine is compiled first only if it is not there yet.
#
# AUTHOR: Kevin Thomas
# CREATION DATE: December 31, 2026
# UPDATE DATE: December 31, 2026
# =============================================================

# Stop at the first failed command
set -euo pipefail

# Folder of the engine, where the assets and shaders live
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"

# The level to play, by name
LEVEL="assets/${1:-cube_level}.glb"

# Say what to do if the level has not been built
if [ ! -f "$LEVEL" ]; then
    echo "No $LEVEL yet: run ./level.sh first"
    exit 1
fi

# Compile the engine if this is the first launch
if [ ! -x kA.app/Contents/MacOS/engine ]; then
    ./build.sh
fi

# Play from inside the app, so the Dock shows its icon
kA.app/Contents/MacOS/engine "$LEVEL"
