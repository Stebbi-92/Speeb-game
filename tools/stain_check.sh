#!/bin/bash
# Liquid on surfaces (tools/stain_check.gd). Plain, it counts (headless, a check of tools/test.sh). With
# SHOTS=<folder> it saves pictures there, on Vulkan under a virtual screen (OLD=1: as liquid was drawn before).
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
cd "$(dirname "$0")/.."
export XDG_DATA_HOME=$(mktemp -d)
if [ -z "$SHOTS" ]; then
	timeout 120 "$G" --headless --path . res://tools/stain_check.tscn
	exit
fi
export VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json}
timeout 550 xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path . --rendering-driver ${DRIVER:-vulkan} ${METHOD:+--rendering-method $METHOD} --resolution 1280x720 res://tools/stain_check.tscn
