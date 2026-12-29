#!/bin/bash
# do all scripts compile? (about 5 seconds)
cd "$(dirname "$0")/.."
o=$( (timeout 100 godot --headless --path game --import; timeout 60 godot --headless --path game res://tests/check.tscn) 2>&1 | grep -E 'SCRIPT ERROR|Parse Error|Compile Error|SHADER ERROR|Failed to load|res://.*:[1-9]' | head -${1:-20}); [ -z "$o" ] || { echo "$o"; exit 1; }
