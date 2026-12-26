#!/usr/bin/env bash
# Two machines on one: a host binds a joiner's wound with the treat key, stops their bleeding out when they fall,
# and is treated by them in turn (WWounds). Usage: bash tools/wound_coop.sh
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
cd "$(dirname "$0")/.."
PORT=${PORT:-24650}
H=$(mktemp); C=$(mktemp)
XDG_DATA_HOME=$(mktemp -d) timeout 400 "$G" --headless --path . -- host=$PORT begin=12 call=debug_woundhost name=Host > "$H" 2>&1 &
HP=$!
for i in $(seq 1 90); do grep -q "WOUNDHOST ready" "$H" && break; sleep 3; done
XDG_DATA_HOME=$(mktemp -d) timeout 300 "$G" --headless --path . -- join=127.0.0.1:$PORT call=debug_woundclient name=Guest > "$C" 2>&1
sleep 4
kill $HP 2>/dev/null
grep -hE "SCRIPT ERROR|WOUNDHOST|WOUNDCLIENT" "$H" "$C"
if grep -q "WOUNDHOST saw=true bound=true left=1" "$H" && grep -q "WOUNDHOST stopped=true left=0" "$H" && grep -q "WOUNDHOST helped=true" "$H" \
	&& grep -q "WOUNDCLIENT bound=true stopped=true up=true helps=true" "$C"; then
	echo "WOUNDCOOP ok"
else
	echo "WOUNDCOOP failed   (host: $H  joiner: $C)"; exit 1
fi
