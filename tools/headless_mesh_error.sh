#!/bin/bash
# Shows that the 'Parameter "m" is null' error at mesh_get_surface_count (servers/rendering/dummy/...) is Godot
# 4.3's headless dummy renderer's own, not the game's: a tiny project frees one MeshInstance3D (a BoxMesh with a
# surface material) and the error appears headless, and not with a real renderer (lavapipe under xvfb).
# Usage: bash tools/headless_mesh_error.sh
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
P=$(mktemp -d)
printf 'config_version=5\n[application]\nrun/main_scene="res://main.tscn"\n' > "$P/project.godot"
cat > "$P/main.tscn" <<'T'
[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://probe.gd" id="1"]
[node name="Main" type="Node3D"]
script = ExtResource("1")
T
cat > "$P/probe.gd" <<'T'
extends Node3D
func _ready() -> void:
	var a := MeshInstance3D.new()
	a.mesh = BoxMesh.new()
	add_child(a)
	a.set_surface_override_material(0, StandardMaterial3D.new())
	await get_tree().process_frame
	print("PROBE freeing the mesh instance")
	a.free()
	await get_tree().process_frame
	print("PROBE end")
	get_tree().quit()
T
echo "headless (dummy renderer):"
timeout 120 "$G" --headless --path "$P" 2>&1 | grep -E "PROBE|ERROR|at: mesh"
if [ -f "${VK_ICD:-/opt/lavapipe/lvp_icd.json}" ] && command -v xvfb-run > /dev/null; then
	echo "real renderer (lavapipe, xvfb):"
	VK_ICD_FILENAMES=${VK_ICD:-/opt/lavapipe/lvp_icd.json} timeout 120 xvfb-run -a "$G" --path "$P" 2>&1 | grep -E "PROBE|ERROR: Param|at: mesh"
fi
rm -rf "$P"
