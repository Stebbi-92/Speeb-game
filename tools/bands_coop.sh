#!/usr/bin/env bash
# Two machines on one: a joiner meets the host's road bands (WBands): told the host's switch, the same rows, the band
# in its colour, hailed, the toll paid from the joiner's own pack and settled by the host. Usage: bash tools/bands_coop.sh
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
cd "$(dirname "$0")/.."
PORT=${PORT:-24690}
H=$(mktemp); C=$(mktemp)
XDG_DATA_HOME=$(mktemp -d) timeout 400 "$G" --headless --path . -- host=$PORT begin=12 call=debug_bandshost name=Host > "$H" 2>&1 &
HP=$!
for i in $(seq 1 90); do grep -q "BANDSHOST ready" "$H" && break; sleep 3; done
XDG_DATA_HOME=$(mktemp -d) timeout 250 "$G" --headless --path . -- join=127.0.0.1:$PORT call=debug_bandsclient name=Guest > "$C" 2>&1
sleep 4
kill $HP 2>/dev/null
grep -hE "SCRIPT ERROR|BANDSHOST|BANDSCLIENT" "$H" "$C"
if grep -q "BANDSHOST done=true paid=true" "$H" && grep -q "BANDSCLIENT told=true laid=true dressed=true hailed=true paid=true" "$C"; then
	echo "BANDSCOOP ok"
else
	echo "BANDSCOOP failed   (host: $H  joiner: $C)"; exit 1
fi
