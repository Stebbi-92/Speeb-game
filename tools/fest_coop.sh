#!/usr/bin/env bash
# The festivals in co-op: the host keeps the Long Day games, a guest finds the keeper at the fire, runs the
# posts, and is given the standing and the prize. Usage: bash tools/fest_coop.sh
G=${GODOT:-${G:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}}
PORT=${PORT:-24640}
H=$(mktemp); C=$(mktemp)
XDG_DATA_HOME=$(mktemp -d) timeout 280 "$G" --headless --path . -- host=$PORT begin=12 call=debug_festhost name=Host > "$H" 2>&1 &
HP=$!
for i in $(seq 1 70); do grep -q "FESTHOST up" "$H" && break; sleep 3; done
XDG_DATA_HOME=$(mktemp -d) timeout 220 "$G" --headless --path . -- join=127.0.0.1:$PORT call=debug_festguest name=Guest > "$C" 2>&1
sleep 2
kill $HP 2>/dev/null
grep -E "^FESTHOST" "$H"
grep -E "^FESTGUEST" "$C"
if grep -q "FESTHOST ran=.* unpaid_before_dusk=true paid=true" "$H" && grep -q "FESTGUEST ready=true keeper=maud at_fire=true asked=true kept=true prize=true" "$C"; then
	echo "FESTCOOP ok"
else
	echo "FESTCOOP FAIL   (host: $H  guest: $C)"; exit 1
fi
