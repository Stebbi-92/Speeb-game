#!/usr/bin/env bash
# The road bot on WORLDS fresh worlds (default 3): each world's places dumped from the game, then the
# beacon road played on it in simulated hours (tools/roadbot.py). Prints each world's ROADBOT lines.
# Usage: WORLDS=3 bash tools/roadbot.sh [out-dir]   (SEEDS="11 22 33" raises those worlds instead of fresh ones)
cd "$(dirname "$0")/.."
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
OUT=${1:-$(mktemp -d)}
mkdir -p "$OUT"
SEEDS=($SEEDS)
for n in $(seq 1 ${WORLDS:-3}); do
	SD=${SEEDS[$((n-1))]:-}
	DUMP="$OUT/world$n.json" XDG_DATA_HOME=$(mktemp -d) timeout 300 "$G" --headless --path . -- level=12 ${SD:+seed=$SD} call=debug_worlddump > "$OUT/dump$n.log" 2>&1
	grep -h "WORLDDUMP" "$OUT/dump$n.log" | sed "s/^/world$n: /"
	python3 tools/roadbot.py "$OUT/world$n.json" --log "$OUT/normal$n.log" --json "$OUT/out$n.json" | sed "s/^/world$n: /"
done
echo "(logs: $OUT)"
