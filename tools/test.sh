#!/bin/bash
# tools/test.sh climb [--giant=marrow --trace]   a robot plays, without pictures and faster than real time (FPS=20: with that many pictures a second)
cd "$(dirname "$0")/.."; t=$1; shift
export XDG_DATA_HOME=$(mktemp -d); trap 'rm -rf "$XDG_DATA_HOME"' EXIT   # some tests write and break saves: never the player's own
# a script error, or no result at all, is a failure whatever the test itself says
O=$XDG_DATA_HOME/out
timeout ${T:-110} godot --headless --path game --fixed-fps ${FPS:-60} --disable-render-loop -- --test=$t --bare "$@" 2>&1 | grep --line-buffered -vE '^(Godot|$)|leaked|RID alloc|ObjectDB|^ +at: ' | tee $O | sed -u 's/^RESULT ok$/(the test says ok)/'
E=$(grep -c 'SCRIPT ERROR' $O)
if [ $E -gt 0 ]; then echo "RESULT FAIL $E script errors"; exit 1; fi
grep -q '^RESULT' $O || { echo "RESULT FAIL no result: too slow (T=) or crashed"; exit 1; }
grep -q '^RESULT ok' $O && echo "RESULT ok" || exit 1
