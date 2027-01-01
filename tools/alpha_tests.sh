#!/bin/bash
# The alpha hardening tests (world/alpha_tests.gd): world streaming, save/load round trip (also mid-stream), seams
# and far-from-origin precision, same seed = same world, edge cases, and a boot-walk-quit smoke test.
# Usage: bash tools/alpha_tests.sh            all of them (about 10 minutes, two at a time)
#        ONLY="smoke seed" bash tools/alpha_tests.sh
#        SMOKE_GPU=1 ...   the smoke test with a real (software Vulkan) renderer under xvfb: ~11 min here
# Each test raises a fresh world in its own data folder. Exit status 0 only when every test passes.
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
cd "$(dirname "$0")/.."
D=$(mktemp -d)
SEED=${SEED:-1111}
touch "$D/verdicts"
want() { [ -z "$ONLY" ] || [[ " $ONLY " == *" $1 "* ]]; }

game() {   # log, data dir, args...
	local log=$1 data=$2; shift 2
	XDG_DATA_HOME=$data timeout ${TO:-300} "$G" --headless --path . -- level=12 "$@" > "$log" 2>&1
}

verdict() {   # name, ok (1/0), detail
	if [ "$2" = 1 ]; then echo "pass  $1  $3" | tee -a "$D/verdicts"; else echo "FAIL  $1  $3" | tee -a "$D/verdicts"; fi
}

# A test's own lines decide it: every check ok, "done failed=0", and no script error
judge() {   # name, log
	local ok=1
	grep -q "ALPHA $1 done failed=0" "$2" || ok=0
	grep -q "SCRIPT ERROR" "$2" && ok=0
	verdict "$1" $ok "(log: $2)"
	grep -E "^ALPHA $1 .* ok=false" "$2" | sed 's/^/      /'
	grep -m3 -A2 "SCRIPT ERROR" "$2" | sed 's/^/      /'
}

run_simple() {   # name
	want "$1" || return 0
	game "$D/$1.log" "$(mktemp -d)" seed=$SEED call=alpha_$1
	judge "$1" "$D/$1.log"
}

run_save() {
	want save || return 0
	local data
	data=$(mktemp -d)
	game "$D/save_write.log" "$data" seed=$SEED call=alpha_save_write
	judge save_write "$D/save_write.log"
	game "$D/save_check.log" "$data" call=alpha_save_check
	judge save_check "$D/save_check.log"
}

run_seed() {
	want seed || return 0
	game "$D/seed_a.log" "$(mktemp -d)" seed=$SEED call=alpha_seed &
	game "$D/seed_b.log" "$(mktemp -d)" seed=$SEED call=alpha_seed
	wait
	game "$D/seed_c.log" "$(mktemp -d)" seed=$((SEED + 1)) call=alpha_seed
	local a b c
	a=$(grep -o "ALPHA seed fingerprint .*" "$D/seed_a.log" | cut -d' ' -f5-)
	b=$(grep -o "ALPHA seed fingerprint .*" "$D/seed_b.log" | cut -d' ' -f5-)
	c=$(grep -o "ALPHA seed fingerprint .*" "$D/seed_c.log" | cut -d' ' -f5-)
	[ -n "$a" ] && [ "$a" = "$b" ]; verdict seed_same $([ -n "$a" ] && [ "$a" = "$b" ] && echo 1 || echo 0) "($D/seed_a.log, seed_b.log)"
	[ "$a" != "$b" ] && diff <(echo "$a" | tr ' ' '\n') <(echo "$b" | tr ' ' '\n') | sed 's/^/      /'
	# Another seed: another ground and other places (the named towns keep their names, not their spots)
	local differ=1
	for k in ground ruins nodes; do
		[ "$(echo "$a" | grep -o "$k=[0-9a-f]*")" = "$(echo "$c" | grep -o "$k=[0-9a-f]*")" ] && differ=0
	done
	verdict seed_other_differs $([ -n "$c" ] && echo $differ || echo 0) "($D/seed_c.log)"
}

run_smoke() {
	want smoke || return 0
	local t0 t1 st
	t0=$(date +%s)
	if [ "${SMOKE_GPU:-0}" = 1 ]; then
		XDG_DATA_HOME=$(mktemp -d) VK_ICD_FILENAMES=${VK_ICD:-/opt/lavapipe/lvp_icd.json} timeout 1500 xvfb-run -a -s "-screen 0 1280x720x24" \
			"$G" --path . --resolution 1280x720 -- level=12 seed=$SEED call=alpha_smoke > "$D/smoke.log" 2>&1
	else
		game "$D/smoke.log" "$(mktemp -d)" seed=$SEED call=alpha_smoke
	fi
	st=$?
	t1=$(date +%s)
	judge smoke "$D/smoke.log"
	# Leaving cleanly: the process ends by itself, at once, with nothing complaining on the way out
	local q after errs
	q=$(grep -n "ALPHA smoke quitting" "$D/smoke.log" | cut -d: -f1)
	errs=0
	dummy=0
	if [ -n "$q" ]; then
		# Headless runs use Godot's dummy renderer, which reports "Parameter "m" is null" from its own mesh
		# storage (servers/rendering/dummy/...) whenever a mesh instance with a surface material is freed.
		# It is the engine's, not the game's: tools/headless_mesh_error.sh shows it with one plain box mesh,
		# and a real renderer (SMOKE_GPU=1) prints none. Only an error raised in that dummy file is set aside;
		# every other error counts.
		dummy=$(tail -n +"$q" "$D/smoke.log" | grep -A1 '^ERROR: Parameter "m" is null' | grep -c "servers/rendering/dummy/storage/mesh_storage.h")
		errs=$(tail -n +"$q" "$D/smoke.log" | grep -c "^ERROR\|^SCRIPT ERROR")
		errs=$((errs - dummy))
	fi
	local ok=1
	[ $st -ne 0 ] && ok=0
	[ -z "$q" ] && ok=0
	[ "$errs" -gt 0 ] && ok=0
	verdict smoke_clean_exit $ok "exit=$st errors_after_quit=$errs (dummy renderer's own: $dummy) total=$((t1 - t0))s"
	[ "$errs" -gt 0 ] && tail -n +"$q" "$D/smoke.log" | grep "^ERROR\|^SCRIPT ERROR" | grep -v '"m" is null' | head -8 | sed 's/^/      /'
}

# Two at a time (each game takes ~4.7 GB here)
want streaming && { run_simple streaming & }
run_save
wait
want seams && { run_simple seams & }
run_simple edges
wait
run_simple holster
run_simple ears
run_simple earkey
run_simple cache
run_simple vaultstair
run_simple saveformat
run_simple foes
run_simple sleepless
run_simple crates_clear
run_simple lair_call
run_simple recoil
run_simple beltreload
run_simple vigil_clear
run_simple mastery
run_simple techniques
run_simple nights
run_simple firemode
run_simple chamber
run_simple jams
run_simple pierce
run_simple handling
run_simple padwheel
run_simple folkfloor
run_simple vaultfoes
run_simple basefloor
run_simple smokesit
run_simple reach
run_simple towns
run_simple prowl
run_simple city
run_simple falls
run_seed
run_smoke
pass=$(grep -c "^pass" "$D/verdicts"); fail=$(grep -c "^FAIL" "$D/verdicts")
echo "$pass passed, $fail failed"
[ "$fail" = 0 ]
