#!/bin/bash
# The performance bench (debug only, see world/perf.gd). Raises the same world from a fixed seed, then:
#   bash tools/bench.sh            route: rides a fixed path through several lands for SECS (300) seconds
#   bash tools/bench.sh soak       the same route round and round for SOAK_MIN (30) minutes, for leaks
#   bash tools/bench.sh arms       the first build of every gun, one at a time
#   bash tools/bench.sh foes       every foe kind made three times: first, second, and once the others are gone
#   bash tools/bench.sh hesk       a walk through Saint Hesk's Crossing at noon (240 s)
#   bash tools/bench.sh storm      the route at night in an ash storm (300 s; WEATHER=rain|gale|frost for another)
#   bash tools/bench.sh raid       a co-op great raid: this host and a headless guest at a camp (330 s)
# Writes OUT (default /tmp/brelm-bench-<mode>-<time>)/perf.csv, perf.csv.hitches.txt, perf.csv.summary.json
# and the game's log. HEADLESS=0 draws a window (needs a display and a GPU for numbers that mean anything).
# Env: GODOT, SEED (1111), SECS (the mode's own length), SOAK_MIN, SPEED (11 m/s; 4 in hesk), WEATHER, PORT (24690),
# RES (1920x1080, windowed runs only).
G=${GODOT:-/home/user/godot/Godot_v4.3-stable_linux.x86_64}
MODE=${1:-route}
SEED=${SEED:-1111}
cd "$(dirname "$0")/.."
OUT=${OUT:-/tmp/brelm-bench-$MODE-$(date +%Y%m%d-%H%M%S)}
mkdir -p "$OUT"
DATA=$(mktemp -d)   # its own user folder: no saves or settings of a real player are touched
case $MODE in
	soak) LIMIT=$(( ${SOAK_MIN:-30} * 60 + 900 )) ;;
	*) LIMIT=$(( ${SECS:-300} + 900 )) ;;
esac
FLAGS=(--headless)
[ "${HEADLESS:-1}" = 0 ] && FLAGS=(--resolution "${RES:-1920x1080}")
echo "bench $MODE, seed $SEED -> $OUT"
START=(level=12)
GP=
if [ "$MODE" = raid ]; then
	# The host raises the world as a fellowship; a headless guest joins it and keeps by the host's side
	PORT=${PORT:-24690}
	START=(host=$PORT begin=12 name=Host)
	( sleep 20; XDG_DATA_HOME=$(mktemp -d) timeout $LIMIT "$G" --headless --path . -- join=127.0.0.1:$PORT name=Guest bench=guest \
		perf="$OUT/guest.csv" > "$OUT/guest.log" 2>&1 ) &
	GP=$!
fi
EXTRA=()
[ -n "$WEATHER" ] && EXTRA+=(weather=$WEATHER)
[ -n "$SPEED" ] && EXTRA+=(speed=$SPEED)
[ "${HEADLESS:-1}" = 0 ] && EXTRA+=(res=${RES:-1920x1080} windowed=1)
XDG_DATA_HOME=$DATA timeout $LIMIT "$G" "${FLAGS[@]}" --path . -- "${START[@]}" seed=$SEED bench=$MODE perf="$OUT/perf.csv" \
	secs=${SECS:-0} soak_min=${SOAK_MIN:-30} "${EXTRA[@]}" > "$OUT/game.log" 2>&1
st=$?
[ -n "$GP" ] && { sleep 5; pkill -f "bench=guest" 2>/dev/null; wait $GP 2>/dev/null; }
grep -E "^PERF (world_ready|soak)" "$OUT/game.log"
if [ -f "$OUT/perf.csv.summary.json" ]; then
	python3 -I - "$OUT/perf.csv.summary.json" <<'EOF'
import json, sys
s = json.load(open(sys.argv[1]))
if s.get('scene'):
    print(f"scene: {s['scene']}")
print(f"world ready {s['world_ready_s']} s | frames {s['frames']} | avg {s['avg_ms']} ms | p95 {s['p95_ms']} | p99 {s['p99_ms']} | max {s['max_ms']} | hitches>50ms {s['hitches_over_50ms']}")
print(f"memory: static {s['static_mb_end']} MB (peak {s['static_mb_peak']}), rss {s['rss_mb_end']} MB, video {s['video_mb_end']} MB | {s['route']}")
if s.get('arms_first_build_ms'):
    a = sorted(s['arms_first_build_ms'].items(), key=lambda kv: -kv[1])
    print("slowest first gun builds (ms): " + ", ".join(f"{k} {v}" for k, v in a[:8]))
    print(f"made after a background read: {s.get('arms_prefetched_ms')} ms")
    print(f"change of arms (3 carried guns made again), worst frame, twice: {s.get('arms_rearm_ms')} ms")
if s.get('foes_spawn_ms'):
    a = sorted(s['foes_spawn_ms'].items(), key=lambda kv: -kv[1][0])
    print("slowest foe spawns, first/second/after-gone (ms): " + ", ".join(f"{k} {v[0]}/{v[1]}/{v[2]}" for k, v in a[:12]))
EOF
	grep -c . "$OUT/perf.csv.hitches.txt" | xargs echo "hitch lines:"
	exit 0
fi
echo "bench did not finish (exit $st); see $OUT/game.log"
exit 1
