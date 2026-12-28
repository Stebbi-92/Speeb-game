#!/usr/bin/env bash
# Two machines on one: a bandit once spared waits by the road of a host's world, and a joiner hears him out (WSpared).
# Usage: bash tools/spared_coop.sh
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
cd "$(dirname "$0")/.."
PORT=${PORT:-24670}
H=$(mktemp); C=$(mktemp)
XDG_DATA_HOME=$(mktemp -d) timeout 400 "$G" --headless --path . -- host=$PORT begin=12 call=debug_sparedhost name=Host > "$H" 2>&1 &
HP=$!
for i in $(seq 1 90); do grep -q "SPAREDHOST ready" "$H" && break; sleep 3; done
XDG_DATA_HOME=$(mktemp -d) timeout 250 "$G" --headless --path . -- join=127.0.0.1:$PORT call=debug_sparedclient name=Guest > "$C" 2>&1
sleep 4
kill $HP 2>/dev/null
grep -hE "SCRIPT ERROR|SPAREDHOST|SPAREDCLIENT" "$H" "$C"
if grep -q "SPAREDHOST done=true marks=1 leaving=true" "$H" && grep -q "SPAREDCLIENT refused=true saw=true marks=1 leaving=true" "$C"; then
	echo "SPAREDCOOP ok"
else
	echo "SPAREDCOOP failed   (host: $H  joiner: $C)"; exit 1
fi
