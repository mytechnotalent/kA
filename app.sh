#!/bin/bash
# =============================================================
# FILE: app.sh
#
# DESCRIPTION:
# Wrap the built engine as the macOS app kA.app.
#
# BRIEF:
# The app holds the engine, its shaders, its assets and its icon,
# so it starts with a double click from any folder. build.sh runs
# this script; run it again after ./level.sh to put the new level
# into the app.
#
# AUTHOR: Kevin Thomas
# CREATION DATE: December 31, 2026
# UPDATE DATE: December 31, 2026
# =============================================================

# Stop at the first failed command
set -euo pipefail

# Folder of the engine
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"

# Start from an empty app
rm -rf kA.app
mkdir -p kA.app/Contents/MacOS kA.app/Contents/Resources/src build/kA.iconset

# The engine, the launcher and the description of the app
cp engine kA.app/Contents/MacOS/engine
cp tools/launch.sh kA.app/Contents/MacOS/kA
chmod +x kA.app/Contents/MacOS/kA
cp tools/Info.plist kA.app/Contents/Info.plist

# Everything the engine loads while it runs
cp LICENSE CREDITS.md kA.app/Contents/Resources/
cp kA-icon.png kA.app/Contents/Resources/kA-icon.png
cp -R assets kA.app/Contents/Resources/assets
cp -R src/shaders kA.app/Contents/Resources/src/shaders

# The icon in every size that macOS asks for
for SIZE in 16 32 128 256 512; do
    sips -z $SIZE $SIZE kA-icon.png --out build/kA.iconset/icon_${SIZE}x${SIZE}.png >/dev/null
    sips -z $((SIZE * 2)) $((SIZE * 2)) kA-icon.png --out build/kA.iconset/icon_${SIZE}x${SIZE}@2x.png >/dev/null
done
iconutil -c icns build/kA.iconset -o kA.app/Contents/Resources/kA.icns

# Sign it for this Mac, so that macOS sees one whole app
codesign --force --deep --sign - kA.app
touch kA.app
echo "Built: kA.app"
