#!/bin/sh
# Builds every target in export_presets.cfg into build/ and zips them for
# sharing. Needs Godot's export templates (in Godot: Editor > Manage Export
# Templates > Download, once).
#   tools/export.sh [path-to-godot]
set -e
cd "$(dirname "$0")/.."
G="${1:-/Applications/Godot.app/Contents/MacOS/Godot}"
rm -rf build
mkdir -p build/web build/mac build/linux build/pi build/dist
# Keep Godot from importing its own build output as project files.
touch build/.gdignore
"$G" --headless --path . --import >/dev/null 2>&1 || true
# Pre-render the soundtrack and sound effects so the game doesn't synthesise them while running
# (that stalls the single-threaded web build), then import the new .wav files.
"$G" --headless --path . -s res://tools/bake_music.gd
"$G" --headless --path . -s res://tools/bake_sfx.gd
"$G" --headless --path . --import >/dev/null 2>&1 || true
"$G" --headless --path . --export-release "Web" build/web/index.html
python3 tools/stamp_web.py build/web
"$G" --headless --path . --export-release "macOS" "build/mac/Greek Fighter.zip"
"$G" --headless --path . --export-release "Linux" build/linux/greek-fighter.x86_64
"$G" --headless --path . --export-release "Raspberry Pi 64-bit" build/pi/greek-fighter.arm64
"$G" --headless --path . --export-release "Raspberry Pi 32-bit" build/pi/greek-fighter.arm32
cp retropie/install.sh retropie/update.sh retropie/README.md build/pi/

cp "build/mac/Greek Fighter.zip" build/dist/greek-fighter-mac.zip
(cd build/web && zip -qr ../dist/greek-fighter-web.zip .)
(cd build/linux && zip -qr ../dist/greek-fighter-linux.zip .)
(cd build/pi && zip -qr ../dist/greek-fighter-retropie.zip .)
ls -lh build/dist
