#!/bin/bash
# Plays the first minutes from the title screen as a new player, under Xvfb, and copies each beat's
# screenshot out as <outdir>/<nn>_<beat>.jpg. Usage: bash tools/first_hour.sh <outdir> [pad] [more user args]
# A fresh user folder each run, so the game starts as on a new machine (no worlds, no settings).
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
OUT=${1:-/tmp/first_hour}; shift
MODE=tour; [ "$1" = pad ] && { MODE=tour=pad; shift; }; [ "$1" = probe ] && { MODE="tour=probe level=12"; shift; }
cd "$(dirname "$0")/.."
mkdir -p "$OUT"
D=$(mktemp -d)
# Forward+ on the software Vulkan driver where there is one (the game's own renderer), else the engine falls back
[ -f /opt/lavapipe/lvp_icd.json ] && export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json GALLIVM_PERF=no_aos_sampling,no_lod_ellipse
XDG_DATA_HOME=$D timeout ${T:-2400} xvfb-run -a -s "-screen 0 ${RES:-1600x900}x24" "$G" --path . --resolution ${RES:-1600x900} -- $MODE "$@" 2>&1 \
	| grep -E "TOUR|SCRIPT ERROR|ERROR:|at: " | grep -vE "ALSA|audio_driver|init_output|audio_server" | head -80
U="$D/godot/app_userdata/Brelm- The Hermit of Nine Visions"
for f in "$U"/tour_*.png; do [ -f "$f" ] && python3 -c "
from PIL import Image; import sys
Image.open(sys.argv[1]).convert('RGB').save(sys.argv[2], quality=88)" "$f" "$OUT/$(basename "$f" .png | sed 's/tour_//').jpg"; done
ls "$OUT"
