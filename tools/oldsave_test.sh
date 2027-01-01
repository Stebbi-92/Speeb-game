#!/usr/bin/env bash
# Saves kept by older versions of Brelm still load in this one: each fixture in tools/fixtures/saves/<tag>
# (a world, its pilgrim and the game's own save, made by tools/save_fixtures.sh) is put in a fresh
# user folder and played into. Prints one OLDSAVE line per fixture, then OLDSAVES all=true|false.
# Only saves from FROM on are checked (Stefan, 21 December 2026: 0.38 is far enough back).
# Usage: bash tools/oldsave_test.sh            FROM=v0.17.0-alpha bash tools/oldsave_test.sh   for all of them
# OLDSAVE_QUICK=1 (tools/test.sh QUICK=1): only the newest three and every fifth one before them.
FROM=${FROM:-v0.38.0-alpha}
G=${GODOT:-${G:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}}
cd "$(dirname "$0")/.."
all=true; n=0
fxs=()
for fx in $(ls -d tools/fixtures/saves/*/ | sort -V); do
	tag=$(basename "$fx")
	[ "$(printf '%s\n' "$FROM" "$tag" | sort -V | head -1)" = "$FROM" ] || continue
	fxs+=("$fx")
done
if [ "$OLDSAVE_QUICK" = 1 ]; then
	k=${#fxs[@]}; some=()
	for ((i=0; i<k; i++)); do
		if [ $i -ge $((k-3)) ] || [ $(((k-1-i) % 5)) = 0 ]; then some+=("${fxs[i]}"); fi
	done
	fxs=("${some[@]}")
fi
for fx in "${fxs[@]}"; do
	tag=$(basename "$fx")
	DATA=$(mktemp -d); U="$DATA/godot/app_userdata/Brelm- The Hermit of Nine Visions"
	mkdir -p "$U/wasteland"
	cp "$fx"/*.dat "$U/wasteland/"
	[ -f "$fx/brelm.save" ] && cp "$fx/brelm.save" "$U/"
	L=$(mktemp)
	XDG_DATA_HOME=$DATA OLDSAVE_FROM=$tag OLDSAVE_EXPECT="$PWD/$fx/expect.txt" timeout 200 "$G" --headless --path . -- level=12 call=debug_oldsave > "$L" 2>&1
	grep -h "SCRIPT ERROR" "$L" | head -3
	if grep -q "^OLDSAVE from=$tag same=true kept=true" "$L"; then :; else all=false; fi
	grep -E '^(OLDSAVE|  [a-z])' "$L" | head -12
	grep -q "^OLDSAVE" "$L" || echo "OLDSAVE from=$tag none   (log: $L)"
	n=$((n + 1))
done
echo "OLDSAVES n=$n all=$all"
