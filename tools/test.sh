#!/bin/bash
# tools/test.sh climb [--giant=marrow --trace]   a robot plays, without pictures and faster than real time (FPS=20: with that many pictures a second)
cd "$(dirname "$0")/.."; t=$1; shift
export XDG_DATA_HOME=$(mktemp -d); trap 'rm -rf "$XDG_DATA_HOME"' EXIT   # some tests write and break saves: never the player's own
timeout ${T:-110} godot --headless --path game --fixed-fps ${FPS:-60} --disable-render-loop -- --test=$t --bare "$@" 2>&1 | grep -vE '^(Godot|$)|leaked|RID alloc|ObjectDB|at: '; exit ${PIPESTATUS[0]}
