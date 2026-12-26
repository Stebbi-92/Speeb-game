#!/bin/bash
# Bakes Nerd Survivor's walk and run onto a scanned body whose own clips do not step. Only the donor's motion
# is used, never its mesh. Usage: tools/make_scan_moves.sh <nerd_survivor.glb> [godot]
#  - the Gaunt (horror_monster.glb, its own "Walk" a stagger in place): walk, run and idle, limb for limb
SRC=$1
G=${2:-godot}
cd "$(dirname "$0")/.."
SRC=$SRC TGT=res://assets/models/foes/horror_monster/horror_monster.glb PREFIX="AboveMonsterRig_Bind_" ONLY_MAPPED=1 \
	CLIPS="Walk=Walk Forward,Run=Run Forward,Idle=Loop Idle Default" \
	OUT=res://assets/models/foes/horror_monster/gaunt_moves.res \
	$G --headless --path . -s tools/bake_stranger_moves.gd | grep -E "PACE|SAVE"
