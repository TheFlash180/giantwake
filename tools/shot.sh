#!/bin/bash
# tools/shot.sh name "x,yAboveGround,z,tx,ty,tz" [more options]  -> shots/name.png
cd "$(dirname "$0")/.."; mkdir -p shots; n=$1; c=$2; shift 2
timeout 170 xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-method forward_plus --audio-driver Dummy --resolution ${RES:-960x540} --windowed -- --shot="$PWD/shots/$n.png" --cam="$c" "$@" 2>&1 | grep -vE '^(Godot|Vulkan|$)|leaked|at: ' | head -30
