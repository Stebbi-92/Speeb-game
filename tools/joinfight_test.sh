#!/usr/bin/env bash
# Join in the middle of a fight: a headless host keeps a vigil burning at a beacon, a headless newcomer
# joins, and must see the vigil (its flame and time left) as the host does, and one of the townsfolk hurt in a
# raid, whom it then helps. Usage: bash tools/joinfight_test.sh
G=${GODOT:-${G:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}}
cd "$(dirname "$0")/.."
PORT=${PORT:-24640}
H=$(mktemp); C=$(mktemp)
XDG_DATA_HOME=$(mktemp -d) timeout 220 "$G" --headless --path . -- host=$PORT begin=12 call=debug_fighthost name=Host > "$H" 2>&1 &
HP=$!
for i in $(seq 1 70); do grep -q "FIGHTHOST ready" "$H" && break; sleep 3; done
XDG_DATA_HOME=$(mktemp -d) timeout 150 "$G" --headless --path . -- join=127.0.0.1:$PORT call=debug_fightclient name=Guest > "$C" 2>&1
kill $HP 2>/dev/null
grep -h "FIGHTHOST\|FIGHTCLIENT\|FIGHTHELP" "$H" "$C"
grep -q "FIGHTCLIENT ready=true vigil=true left=[1-9][0-9]* flame=true wounded=1" "$C" && grep -q "FIGHTHELP state=\[\"treated\"\] standing=1" "$C" && echo "JOINFIGHT ok" || echo "JOINFIGHT failed (host: $H newcomer: $C)"
