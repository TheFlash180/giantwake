#!/bin/bash
# everything a fresh Linux machine needs to build, test and export the game (about 3 minutes)
set -e; cd "$(dirname "$0")/.."; V=4.8; B=https://godot-releases.nbg1.your-objectstorage.com/$V-stable
if ! command -v godot >/dev/null; then
  mkdir -p /opt/gd; curl -fsSL $B/Godot_v$V-stable_linux.x86_64.zip -o /tmp/gd.zip; unzip -oq /tmp/gd.zip -d /opt/gd; ln -sf /opt/gd/Godot_v$V-stable_linux.x86_64 /usr/local/bin/godot
fi
T=~/.local/share/godot/export_templates/$V.stable
if [ ! -d $T ]; then mkdir -p $T; curl -fsSL $B/Godot_v$V-stable_export_templates.tpz -o /tmp/t.zip; unzip -oqj /tmp/t.zip 'templates/version.txt' 'templates/windows_*x86_64*' 'templates/linux_release.x86_64' -d $T; fi
command -v makensis >/dev/null && command -v fluidsynth >/dev/null || { apt-get update -qq; apt-get install -yqq mesa-vulkan-drivers xvfb nsis ffmpeg fluidsynth fluid-soundfont-gm; }
python3 -c 'import numpy,scipy,PIL,numba' 2>/dev/null || pip install -q numpy scipy pillow numba
[ -d /opt/bpy ] || pip install -q --target /opt/bpy bpy    # only for remaking models
godot --headless --path game --import >/dev/null 2>&1; echo ready
