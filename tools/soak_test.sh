#!/usr/bin/env bash
# A long co-op soak on one machine: a headless host and BOTS headless bots (default 2) that play restlessly
# for SOAK_MIN minutes (default 20). Passes when nobody crashed or dropped away, nobody hit a script error,
# every bot ends on the host's day, and the host's node count did not keep growing.
# Usage: SOAK_MIN=20 BOTS=3 bash tools/soak_test.sh
G=${GODOT:-${G:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}}
PORT=${PORT:-24640}
BOTS=${BOTS:-2}   # each game takes about 4.5 GB here: a 16 GB machine holds the host and two bots
export SOAK_MIN=${SOAK_MIN:-20}
T=$(( ${SOAK_MIN%.*} * 60 + 400 ))
D=$(mktemp -d)
XDG_DATA_HOME=$(mktemp -d) timeout $T "$G" --headless --path . -- host=$PORT begin=12 call=debug_soakhost name=Host > "$D/host.log" 2>&1 &
HP=$!
for i in $(seq 1 80); do grep -q "SOAKHOST ready" "$D/host.log" && break; sleep 3; done
BP=()
for b in $(seq 1 $BOTS); do
	XDG_DATA_HOME=$(mktemp -d) timeout $T "$G" --headless --path . -- join=127.0.0.1:$PORT call=debug_soakbot name=Bot$b > "$D/bot$b.log" 2>&1 &
	BP+=($!)
	sleep 5
done
st=0
for p in "${BP[@]}"; do wait $p || st=$?; done
wait $HP; hs=$?
ok=1
end=$(grep -o "SOAKHOST end .*" "$D/host.log")
[ -z "$end" ] && ok=0
[ $hs -ne 0 ] && ok=0
hday=$(echo "$end" | grep -oE "day=[0-9]+" | cut -d= -f2)
grew=$(echo "$end" | grep -oE "nodes_grew=-?[0-9]+" | cut -d= -f2)
most=$(echo "$end" | grep -oE "most=[0-9]+" | cut -d= -f2)
[ "${most:-0}" -lt $((BOTS + 1)) ] && ok=0
[ "${grew:-99999}" -gt 3000 ] && ok=0
same=0
for b in $(seq 1 $BOTS); do
	f="$D/bot$b.log"
	grep -q "SCRIPT ERROR" "$f" && { echo "script error in bot$b"; ok=0; }
	grep -qE "signal [0-9]+|Program crashed" "$f" && { echo "bot$b crashed"; ok=0; }
	bend=$(grep -o "SOAKBOT end .*" "$f")
	echo "bot$b: ${bend:-no end}"
	echo "$bend" | grep -q "connected=true" || ok=0
	[ "$(echo "$bend" | grep -oE "day=[0-9]+" | cut -d= -f2)" = "$hday" ] && same=$((same+1))
done
grep -q "SCRIPT ERROR" "$D/host.log" && { echo "script error on host"; ok=0; }
grep -qE "signal [0-9]+|Program crashed" "$D/host.log" && { echo "host crashed"; ok=0; }
echo "$end"
if [ "$SOAK_GATE" = 1 ]; then
	# (tools/gate_soak.sh) The living world after the long run: every bot agrees with the host on the day, the weather
	# and every townsperson's day; the host's road ledger is whole
	hg=$(grep -o "SOAKGATE host .*" "$D/host.log")
	echo "$hg"
	hd=$(echo "$hg" | grep -oE "day=[0-9]+ kind=[a-z]+ folk=[0-9]+ folk_hash=-?[0-9]+")
	agree=0
	for b in $(seq 1 $BOTS); do
		bg=$(grep -o "SOAKGATE bot .*" "$D/bot$b.log")
		echo "bot$b: ${bg:-no digest}"
		[ -n "$hd" ] && [ "$(echo "$bg" | grep -oE "day=[0-9]+ kind=[a-z]+ folk=[0-9]+ folk_hash=-?[0-9]+")" = "$hd" ] && agree=$((agree+1))
	done
	echo "$hg" | grep -qE "rows=([0-9]+)/\1 doubled=0 orphans=0 hung=0 counts=true" || ok=0
	[ $agree = $BOTS ] || ok=0
	echo "SOAKGATE agree=$agree/$BOTS"
fi
echo "SOAK bots=$BOTS minutes=$SOAK_MIN same_day=$same/$BOTS ok=$([ $ok = 1 ] && [ $same = $BOTS ] && echo true || echo false)   (logs: $D)"
