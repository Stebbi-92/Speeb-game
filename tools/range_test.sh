#!/bin/bash
# The shooting range (levels/range.gd): a round at the 1000 m gong, a bandit shot through with real rounds, and
# every foe the desk offers set out and struck. Usage: GODOT=/path/to/godot bash tools/range_test.sh
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
cd "$(dirname "$0")/.."
D=$(mktemp -d)
XDG_DATA_HOME=$D timeout 150 "$G" --headless --path . -- level=13 call=debug_range 2>&1
