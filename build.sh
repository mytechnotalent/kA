#!/bin/bash
# =============================================================
# FILE: build.sh
#
# DESCRIPTION:
# Build kA, the engine written in ARM64 assembler.
#
# BRIEF:
# The assembler turns every .s file of the engine into an object,
# and the linker joins them with raylib and the macOS frameworks
# into one program, engine, and ./app.sh wraps it as kA.app. It
# only builds; ./play.sh or a double click launches.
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

# Refuse to build code that breaks the standard
python3 -I tools/check_standard.py

# Every module of the engine
MODULES="main game world player door item sfx box drone weapon effects level collide icon"

# The macOS frameworks that raylib needs
FRAMEWORKS="-framework Cocoa -framework IOKit -framework CoreVideo -framework CoreAudio -framework OpenGL -framework QuartzCore -framework Metal"

# Assemble every module
mkdir -p build
OBJECTS=""
for MODULE in $MODULES; do
    as -arch arm64 -I src "src/$MODULE.s" -o "build/$MODULE.o"
    OBJECTS="$OBJECTS build/$MODULE.o"
done

# Link the engine
cc -arch arm64 $OBJECTS lib/libraylib.a $FRAMEWORKS -o engine
echo "Built: engine"

# Wrap the engine as a macOS app with its own icon
./app.sh
