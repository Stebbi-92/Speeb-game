#!/bin/bash
# The making recipes agree with each other (tools/recipe_check.gd).
"${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}" --headless --path . -s tools/recipe_check.gd
