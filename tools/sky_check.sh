#!/bin/bash
# The sky and shader check (tools/sky_check.gd) needs a real renderer: Vulkan, under a virtual screen. With no
# Vulkan driver it says so and passes (the headless checks cannot draw). Lavapipe is used where it is installed.
G=${GODOT:-/home/user/godot/Godot_v4.3-stable_linux.x86_64}
cd "$(dirname "$0")/.."
ICD=${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json}
if [ ! -f "$ICD" ] || ! command -v xvfb-run >/dev/null; then
	echo "SKYCHECK skipped (no Vulkan driver or no xvfb-run)"
	exit 0
fi
unset VK_DRIVER_FILES
export VK_ICD_FILENAMES=$ICD GALLIVM_PERF=no_aos_sampling LP_PERF=no_rast_linear
L=$(mktemp)
XDG_DATA_HOME=$(mktemp -d) timeout 300 xvfb-run -a -s "-screen 0 640x360x24" "$G" --path . --rendering-driver vulkan --resolution 640x360 --script res://tools/sky_check.gd > "$L" 2>&1
grep -E "SKYCHECK|SCRIPT ERROR|SHADER ERROR|scrub pass" "$L"
echo "SKYCHECK shader_errors=$(grep -c 'SHADER ERROR' "$L")"
rm -f "$L"
