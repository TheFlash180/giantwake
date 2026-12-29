#!/bin/bash
# tools/test.sh climb [--giant=marrow --trace]   a robot plays, without pictures and faster than real time
cd "$(dirname "$0")/.."; t=$1; shift
timeout ${T:-110} godot --headless --path game --fixed-fps 60 --disable-render-loop -- --test=$t --bare "$@" 2>&1 | grep -vE '^(Godot|$)|leaked|RID alloc|ObjectDB|at: '; exit ${PIPESTATUS[0]}
