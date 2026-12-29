#!/bin/bash
# do all scripts compile? (about 3 seconds)
cd "$(dirname "$0")/.."
o=$(timeout 60 godot --headless --path game --import 2>&1 | grep -E 'SCRIPT ERROR|Parse Error|SHADER ERROR|Failed to load|res://.*:[0-9]+' | head -${1:-20}); [ -z "$o" ] || { echo "$o"; exit 1; }
