#!/bin/bash
# tools/build.sh   makes build/Giantwake-Setup.exe, a Windows zip and a Linux copy
set -e
cd "$(dirname "$0")/.."; tools/check.sh
V=$(grep -oP 'config/version="\K[^"]+' game/project.godot); sed -i -E "s/(file_version|product_version)=\"[^\"]*\"/\1=\"$V.0\"/" game/export_presets.cfg
rm -rf build; mkdir -p build/windows build/linux
godot --headless --path game -s "$PWD/tools/licences.gd" -- "$PWD/build/windows/LICENCES.txt" > /dev/null 2>&1; cp build/windows/LICENCES.txt build/linux/
for p in Windows:windows/Giantwake.exe Linux:linux/Giantwake.x86_64; do godot --headless --path game --export-release ${p%%:*} "$PWD/build/${p##*:}" 2>&1 | grep -E "ERROR|WARNING" | sort | uniq -c | head -8 || true; done
(cd packaging && makensis -V2 -DVERSION=$V -DSRC=../build/windows -DOUT=../build/Giantwake-Setup.exe giantwake.nsi)
ls -la build build/windows build/linux
