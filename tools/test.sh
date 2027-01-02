#!/bin/bash
# Runs the game's headless checks and says which passed. Usage: GODOT=/path/to/godot bash tools/test.sh
#   JOBS=n        run n checks at once (each game holds about 3 GB: on 16 GB, JOBS=3). The checks that time
#                 things, hold a port or start games of their own (SERIAL below, and every sh: script) still
#                 run one at a time, after the rest. Results are printed in list order at the end.
#   QUICK=1       leave out the longest checks (QUICK_SKIP) and load only some old saves: for a PR, not a release
#   SEED=n        every check raises the world of seed n (SEED=1111: the same world each run); by default each
#                 check raises a new one. Some checks fail on 1111 (the PR that added this lists them)
#   FROM=n UPTO=n ONLY="a b"   run only that stretch of the list, or only those names
#   RERUN=0       do not run a failure a second time
#   NOGROUP=1     run the checks of a group (group_begin ... group_end) one world each, as before
G=${GODOT:-/home/user/godot/Godot_v4.6.3-stable_linux.x86_64}
cd "$(dirname "$0")/.."
D=$(mktemp -d)
mkdir -p "$D/res"
JOBS=${JOBS:-1}
SEED=${SEED:-random}
SEEDARG=""; [ "$SEED" != random ] && SEEDARG="seed=$SEED"
# Checks that measure time or memory, or hold a fixed port: never beside another game
SERIAL=" uicost spawncost meter drawcount foethrift crowdthrift heskcrowd vram serverui "
# Left out by QUICK=1 (each takes a quarter of an hour or more); GATE=1's gatesoak is left out unless asked
QUICK_SKIP=" gatetowns strangerday bandsoak "
[ "$QUICK" = 1 ] && export OLDSAVE_QUICK=1
n_check=0
DEFER=()      # in a JOBS run, the serial checks, kept for the end (each a quoted command line)
GROUP=""      # inside group_begin ... group_end: the group's name, and its checks so far
G_IDX=(); G_NAME=(); G_CALL=(); G_PATS=()

selected() {   # n name: whether FROM / UPTO / ONLY leave this check in
	[ -n "$FROM" ] && [ $1 -lt $FROM ] && return 1
	[ -n "$UPTO" ] && [ $1 -gt $UPTO ] && return 1
	[ -n "$ONLY" ] && [[ " $ONLY " != *" $2 "* ]] && return 1
	[ "$QUICK" = 1 ] && [[ "$QUICK_SKIP" == *" $2 "* ]] && return 1
	return 0
}

game() {   # log, timeout, call words...: one game, in a fresh world; returns its exit code (124: timed out)
	local log=$1 t=$2; shift 2
	XDG_DATA_HOME=$(mktemp -d) timeout $t "$G" --headless --path . -- level=12 $SEEDARG "$@" > "$log" 2>&1
}

looks_ok() {   # log, patterns...: no script error, and every pattern is there
	local log=$1; shift
	grep -q "SCRIPT ERROR" "$log" && return 1
	local p
	for p in "$@"; do grep -qE "$p" "$log" || return 1; done
	return 0
}

run_check() {   # n name call T patterns...: runs one check and writes its result line to $D/res/<n>
	local n=$1 name=$2 call=$3 t=$4; shift 4
	local t0=$SECONDS rc=0 out="$D/res/$(printf %04d $n)"
	if [[ $call == sh:* ]]; then   # a check of its own, in a script (several programs at once)
		# (not FROM / UPTO / ONLY: they are this list's, and oldsave_test.sh reads its own FROM)
		env -u FROM -u UPTO -u ONLY GODOT=$G bash tools/${call#sh:} > "$D/$name.log" 2>&1
	else
		game "$D/$name.log" $t call=$call; rc=$?
	fi
	local dt=$((SECONDS-t0))
	# A check must end by itself: one killed by its timeout fails, even if its lines were all printed
	if [ $rc != 124 ] && looks_ok "$D/$name.log" "$@"; then echo "pass  $name  ${dt}s" > "$out"; return; fi
	local why=""; [ $rc = 124 ] && why="timed out after ${t}s, "
	# (0.52, the systems review C4) A failure is run once more on its own, and both results are shown: a pass the
	# second time is "flaky", counted apart, never as a pass. RERUN=0 turns it off.
	if [ "${RERUN:-1}" != 0 ] && [[ $call != sh:* ]]; then
		game "$D/$name.again.log" $t call=$call; local rc2=$?
		if [ $rc2 != 124 ] && looks_ok "$D/$name.again.log" "$@"; then
			echo "FLAKY $name  ${dt}s   ${why}failed, then passed on a second run   (logs: $D/$name.log, $D/$name.again.log)" > "$out"; return
		fi
		[ $rc2 = 124 ] && why="${why}timed out again, "
		echo "FAIL  $name  ${dt}s   ${why}failed twice   (logs: $D/$name.log, $D/$name.again.log)" > "$out"; return
	fi
	echo "FAIL  $name  ${dt}s   ${why}(log: $D/$name.log)" > "$out"
}

run_group() {   # group name, then "n|name|call|quoted patterns" per check: all of them in one world (main.gd's
	# list run), each read from its own stretch of the log. One that fails there is run again alone (run_check),
	# so a failure is still one check's, and a check that passes only alone is said so.
	local gname=$1; shift
	local t0=$SECONDS calls="" m=0 item c
	for item in "$@"; do
		IFS='|' read -r _ _ c _ <<< "$item"
		calls+="${calls:+;}$c"; m=$((m+1))
	done
	local glog="$D/group_$gname.log"
	LIST_EACH_SECS=240 game "$glog" $((120 + 240 * m)) "call=$calls"
	local dt=$((SECONDS-t0)) i=0
	for item in "$@"; do
		local n name q
		IFS='|' read -r n name c q <<< "$item"
		local slice="$D/$name.log"
		awk -v b="LISTRUN begin $i " -v e="LISTRUN end $i " 'index($0,b)==1{on=1;next} index($0,e)==1{if(index($0,"done"))print "LISTRUN_DONE"; on=0} on' "$glog" > "$slice"
		eval "local pats=($q)"
		local r="$D/res/$(printf %04d $n)"
		if grep -q LISTRUN_DONE "$slice" && looks_ok "$slice" "${pats[@]}"; then
			echo "pass  $name  (group $gname: $m checks in ${dt}s)" > "$r"
		else
			cp "$slice" "$D/$name.ingroup.log"
			run_check "$n" "$name" "$c" 240 "${pats[@]}"
			grep -q "^pass" "$r" && echo "pass  $name  (alone; it failed in group $gname: $D/$name.ingroup.log)" > "$r"
		fi
		i=$((i+1))
	done
}

throttle() { while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do wait -n; done; }

check() {   # name, call, then patterns that must all be in the output
	local name=$1 call=$2; shift 2
	n_check=$((n_check+1))
	selected $n_check "$name" || return
	if [ -n "$GROUP" ] && [ "$NOGROUP" != 1 ]; then
		G_IDX+=($n_check); G_NAME+=("$name"); G_CALL+=("$call"); G_PATS+=("$(printf '%q ' "$@")")
		return
	fi
	dispatch $n_check "$name" "$call" ${T:-240} "$@"
}

dispatch() {   # n name call T patterns...: now, beside others (JOBS), or kept for the serial end
	local n=$1 name=$2 call=$3
	if [ "$JOBS" -gt 1 ] && { [[ $call == sh:* ]] || [[ "$SERIAL" == *" $name "* ]]; }; then
		DEFER+=("$(printf '%q ' run_check "$@")"); return
	fi
	if [ "$JOBS" -gt 1 ]; then throttle; run_check "$@" & else run_check "$@"; cat "$D/res/$(printf %04d $n)"; fi
}

group_begin() { GROUP=$1; G_IDX=(); G_NAME=(); G_CALL=(); G_PATS=(); }

group_end() {
	local gname=$GROUP; GROUP=""
	local k=${#G_IDX[@]} items=() j
	[ $k = 0 ] && return
	if [ $k = 1 ]; then   # one left in by FROM / ONLY: as any other check
		eval "local p1=(${G_PATS[0]})"
		dispatch ${G_IDX[0]} "${G_NAME[0]}" "${G_CALL[0]}" 240 "${p1[@]}"
		return
	fi
	for ((j=0; j<k; j++)); do items+=("${G_IDX[j]}|${G_NAME[j]}|${G_CALL[j]}|${G_PATS[j]}"); done
	if [ "$JOBS" -gt 1 ]; then throttle; run_group "$gname" "${items[@]}" & else run_group "$gname" "${items[@]}"; for ((j=0; j<k; j++)); do cat "$D/res/$(printf %04d ${G_IDX[j]})"; done; fi
}
check talkmenu   debug_talkmenu "TALKMENU people=[0-9]+ worst=[1-9] \\(.*\\) over=0" "TALKMENU fake pinned_first=true folded=true inside=5 flat=true group=true back=true"
check known       debug_known "KNOWN done=true chose=true dropped=true talk=true" "KNOWN pim=1 pim_follows=true" "KNOWN kids=[1-9][0-9]* follows=true kept_up=true count=true stranger_follow=false aside=true stranger_aside=false"
check fortune     debug_fortune "FORTUNE houses=[1-9][0-9]* dark=1 shut=true lit=[1-9][0-9]* none_yet=true well=true kiln=true hesk=false" "FORTUNE home=true dig=true words=true lit_again=true once=true gained=2 widows=7 tar=2"
check shotintown  debug_shotintown "SHOTINTOWN ok=true"
check wallfolk    debug_wallfolk "WALLFOLK snow=true unsafe=true" "WALLFOLK ok=true"
check calendar    debug_calendar "CALENDAR ok=true"
check blink    debug_blink "BLINK ok=true"
check farday    debug_farday "FARDAY ok=true"
check folkask    debug_folkask "FOLKASK ok=true"
check inntalk    debug_inntalk "INNTALK ok=true"
check holy    debug_holy "HOLY ok=true"
check moving   debug_moving "MOVING ok=true"
check jarvigil debug_jarvigil "JARVIGIL ok=true"
check wardens  debug_wardens "WARDENS ok=true"
check secondpatrol debug_secondpatrol "SECONDPATROL ok=true"
check unlitroad debug_unlitroad "UNLITROAD ok=true"
check lampwalk debug_lampwalk "LAMPWALK ok=true"
check quietchoir debug_quietchoir "QUIETCHOIR ok=true"
check rookbrothers debug_rookbrothers "ROOKS ok=true"
check longline debug_longline "LONGLINE ok=true"
check penitents debug_penitents "PENITENTS ok=true"
check lampless debug_lampless "LAMPLESS ok=true"
check darksailers debug_darksailers "DARKSAIL ok=true"
check lowbrines debug_lowbrines "LOWBRINES ok=true"
check gullstack debug_gullstack "GULLSTACK ok=true"
check ninthbands debug_ninthbands "NINTH ok=true"
check bandjob  debug_bandjob "BANDJOB ok=true"
check fests    debug_fests "FESTS ok=true"
check rumours    debug_rumours "RUMOURS ok=true"
check bandtalk    debug_bandtalk "BANDTALK ok=true"
check calrumours debug_calrumours "CALRUMOURS ok=true"
check lonehouse    debug_lonehouse "LONEHOUSE ok=true"
check quickslot    debug_quickslot "QUICKSLOT ok=true"
check landsights    debug_landsights "LANDSIGHTS ok=true"
check landways2    debug_landways2 "LANDWAYS2 ok=true"
check namedday    debug_namedday "NAMEDDAY marks hal=true ione=true" "NAMEDDAY maud_fire=true tobin_pans=true wren_post=true body=true journal=true tobin_stall=true wren_gate=true stays=true"
check spoken    debug_spoken   "SPOKEN vid=cinderwick.maud head=true spoken=true flat=false facing=[4-6]\\.[0-9] dull=[0-9]+ murmur3d=true off=true pieces=\\[\"One.\", \"Two lines.\"\\]"
check lastword debug_lastword "LASTWORD unrecorded=true said=true placed=true sub=true off=true none=true gone=true six=6"
check chatter  debug_chatter  "CHATTER same=true town=true child=true hawker=true head=true started=true said=true spoke=true faced=true most=[12] heard=([3-9]|[1-9][0-9]+)"
check barks    debug_barks    "BARKS rain=true clear=true danger=true season=true feast=true kept=[1-9][0-9][0-9]+ kinds=1[0-3]"
check bandsoak debug_bandsoak "BANDSOAK same=true counts=true visits=[1-9][0-9]+ spoken=[1-9][0-9]* orphans=0 doubled=0 hung=0 misplaced=0 left_far=0"
check bandends debug_bandends "BANDENDS none=true untrusted=true pinned=true inside=true both=true marro=true" "BANDENDS kin_wanted=true kin_heard=true foe_kept=true wardens=true kept=true off=true gilt=true page=true" "BANDENDS priced=true claimed=true far=true wants=true causeway=true"
check bands    debug_bands    "BANDS far=true" "BANDS road=true" "BANDS off=true written=1[01] drawn=[1-9][0-9]* clear=true hours=true" "BANDS built=true held=true asked=true outcomes=paid,fed,fight,fight" "BANDS paid=true fed=true fought=true silent=true broken=true left=true kept=true fresh=true" "BANDS dressed=true owed=true thrice=true fire=true at_fire=true talk=true letter=true paper=true"
check news     debug_news     "NEWS quiet=true lit=true/true/true lost=true held=true mourned=true caravans=true seventh=true face=true first=true between=true to_face=true talk=(true|none) kept=[1-9][0-9][0-9][0-9]+ kinds=17"
check people   debug_people   "PEOPLE none=true met=true hours=true drawn=true old=true joiner=true"
check journalfull debug_journalfull "JOURNALFULL ok=true"
# The screens fit (the art bible's rule, the pack and its tabs, the HUD, the skills), in one world
group_begin screens
check chestui   debug_chestshot "CHESTUI fits=true slots=51"
check escape     debug_escape   "ESCAPE dialogs=1->0 menu_kept=true menu_closed=true"
check escapeall debug_escape_all "ESCAPEALL pack=true map=true build=true menu=true options=true closed=true"
check uirule    debug_uirule   "UIRULE all=true off_sizes=0"
check uiscale   debug_uiscale  "UISCALE bigger=true fit=true"
check packfit   debug_packfit  "PACKFIT fits=true"
check tabsfit    debug_tabsfit  "TABSFIT { \"craft\": 700, \"arms\": 700, \"wear\": 700, \"build\": 700 }"
check wearfit   debug_wearfit  "WEARFIT slots=9 over=0"
check skillfit  debug_skillfit "SKILLFIT all=true"
check hudfit    debug_hudfit   "HUDFIT layouts=32 all=true" "HUDFIT search=true"
check ghosts     debug_ghosts   "GHOSTS n=0"
group_end
check kitshots  debug_kitshots "KITSHOTS opened=(3[0-9]) missed=.* tradeback=true"
check ahead     debug_ahead    "AHEAD every=true fresh_next=true none_lit=true greyed=[1-9][0-9]* hidden=true third_next=true first_open=true sides=true"
check armsbench debug_armsbench "ARMSBENCH slots=[6-9] fit_named=true tried_only=true zoom_shown=true fitted=true off_named=true off=true most=[2-9] pictures=([0-9]+)/\\1" "ARMSBENCH clipped=0 \\[\\] armoury none=false near=true buildable=true open=\\[true, true, true, true, false, false, false\\]"
check gunlight debug_gunlight "GUNLIGHT fits=true longs=7 placed=true lens=true dark_off=true on=true off=true seen_further=true .* side_none=true"
check townclip debug_townclip "TOWNCLIP cinderwick solid=0 loose=0" "TOWNCLIP all solid=([0-9]|[1-5][0-9]) loose=0"
check folkclip debug_folkclip "FOLKCLIP all in_solid=([0-9]|[1-9][0-9]|[1-9][0-9][0-9]|1[0-4][0-9][0-9]) close=([0-9]{1,3}|[1-4][0-9]{3}) tiles=[1-9]"
check daybook  debug_daybook  "DAYBOOK inns=([0-9]+) kept=\\1 stalls=([0-9]+) kept=\\2 margery_in=true" "DAYBOOK tables=([1-9][0-9]*) sellers=\\1 facing=\\1" "DAYBOOK cinderwick folk=[0-9]+ busy=([5-9]|[1-9][0-9]) .*keeper_in=true" "DAYBOOK dusk stalls_empty=true night asleep=([0-9]+)/\\1" "DAYBOOK hands ok=true tools=.*hammer.* tobin=tend"
check signkeep debug_signkeep "SIGNKEEP places=(6[5-9]|[7-9][0-9]) bad=0 blocked=[0-3] roles=smith,trader,oilwright,baker,healer bought=true back=true shut=true"
check citylife  debug_citylife "CITYLIFE ok=true" "CITYLIFE people=true exchange=true pit=true card=true dagny=true house=true cloth=true sluice=true"
check heskcrowd debug_heskcrowd "HESKCROWD roll=1[2-9][0-9] byhour=\\[[0-9], [0-9]+, 1[2-9][0-9], .* day=1[2-9][0-9] near=[1-9][0-9]? mid=[1-9][0-9]+ near_bad=0 far_shown=0 agree=([0-9]+)/\\1 same_look=true" "HESKCROWD cost per_us=([0-9]|[1-4][0-9])\\.[0-9] .* asleep=true left=0" "HESKCROWD written=(1[0-9][0-9]) of=\\1 named_near=[1-9]"
check heskhearth debug_heskhearth "HESKHEARTH .* ok=true"
check sluicebits debug_sluicebits "SLUICEBITS solid=true ribbon=true prompt=true"
check residents debug_residents "RESIDENTS towns=16 placed=([0-9]+) written=\\1 short=\\[\\] voiced=\\1 hesk=0" "RESIDENTS joss_inn=true hugh_forge=true beards=0 missing=\\[\\] wet=0 bad_days=\\[\\]" "RESIDENTS rain_line=true moods=\\[\"rain\", \"stranger\"\\]" "RESIDENTS cinderwick here=2[0-9] seen=([0-9]+) busy=\\1 diggers=([1-9]) out=\\2 watch_at_gate=[1-9]"
check raidhurt debug_raidhurt "RAIDHURT nights least=1 most=3 kids=0 twice=0 walls=0 far=0 kinds=6 picked=[0-9]+ plain=true" "RAIDHURT may_die some=true kept=true wrong=\\[\\] unsure=false" "RAIDHURT death before=hurt after=dead named=hurt leg=hurt flagged=true away=true" "RAIDHURT speech said=true bandit=true none=true full=true calls=true" "RAIDHURT pilgrim harmable=0 bodies=true safe=true real=true" "RAIDHURT helped empty=true state=treated once=1 left=1 most=3 dead_stays=dead fallback=true" "RAIDHURT save kept=true nodes=0 back=1 dead_about=0 loaded=true dark=1 old=0"
check townsound  debug_townsound "TOWNSOUND village town=-1?[0-9] city=-(5[0-9]|60) crowd town=-(5[0-9]|60) city=-1?[0-9]" "TOWNSOUND smiths=[1-9][0-9]* forge day=true night=false"
check newsounds debug_newsounds "NEWSOUNDS door_open=4 door_close=4 door_iron_open=3 door_iron_close=3 door_locked=3 door_knock=3 drop=3 whistle=3" "NEWSOUNDS engine_loop=true whistled=true" "WOUNDSOUNDS missing=\[\] unheard=\[\] slowing=true"
check caravanwalk debug_caravanwalk "CARAVANWALK went=[1-9][0-9.]* spin=[0-9.]+ rolled=true walk=[1-9][0-9.]* stride=(0\.9|1\.0)[0-9]* feet=0\.0[0-4][0-9] wheels=0\.[01][0-9]{2}"
check caravans  debug_caravans "CARAVANS named=true label=true titled=true worn=true lost=true saved=true cart=told=true hit=true gone=true pay=[1-3][0-9]"
check roadshow   debug_roadshow "ROADSHOW bowed=true trumpet_up=true strummed=true" "ROADSHOW linked=true towns=[3-9][0-9]* walking=true walked=true feet=0\.0[0-4][0-9] marked=true" "ROADSHOW playing=true sound=true len=[0-9.]+ song=[0-9.]+ title=true kind=[a-z]+ same=true differ=true held=true standing=0\.[0-4][0-9] quiet=true lifted=true" "ROADSHOW camp=true sat=4 tuned=true up=6 clapped=[1-9][0-9]* hands=true clap_heard=true"
check elderword debug_elderword "ELDERWORD who=maud,hesk_marro,corvin,ileana asked=true not_tobin=true low=true wall=true high=true roads=([1-9])/\\1 safe=true camp=true do_camp=true some=true shore=true loose=0" "ELDERWORD menu folded=true inside=true"
check take_all   debug_takeall  "TAKEALL asked=3 hide=3 meat=2 bone=6 satchel_gone=true" "TAKEALL full asked=1 still_there=true" "TIDY wood=12"
check combat     debug_combat   "COMBAT wind frames=[1-9]" "COMBAT dodged hp ([0-9]+) -> \\1$" "COMBAT staggered=true wind_cancelled=true" "head ray hits=true body ray hits=false"
check guide      debug_guide    "GUIDE start step=0" "GUIDE saved step=[1-9]"
check guideearly debug_guideearly "GUIDEEARLY held=0 after_walk=6 town=true"
check guidedodge debug_guidedodge "GUIDEDODGE passed=true later_said=true"
check firsthour debug_firsthour "FIRST town arrived=true" "FIRST summary lines=[0-9]+ cut_short=0"
check worldname debug_worldname "WORLDNAME before=World II named=Ashfall Keep cleared=World II"
check tarpools debug_tarpools "TARPOOLS n=[0-9]+ bad=0 worst_gap=[0-9.]+ ok=true" "TARGROUND cells=[0-9]+ lifted=0.00 ok=true"
check base_stock debug_basestock "STOCK paid true"
check knock      debug_knock    "KNOCK idol start=[0-9.]+ furthest=(1[0-2]|[0-9])\\." "KNOCK rusher start=[0-9.]+ furthest=(1[0-3]|[0-9])\\."
check chest_name debug_chestname "CHESTNAME .*panel=container saved=mjikbr"
check blade      debug_blade    "BLADE out=true light=[1-9][0-9]* heavy=[1-9][0-9]* stamina [0-9]+ -> [0-9]+ stops=2 time=1.00" "BLADE guarded=[0-9.]+ open=[0-9.]+ stamina_after_guard<100=true" "BLADE winded=true refused=true" "BLADE sheathed=true"
check recoil     debug_recoil   "RECOIL same=true lifted=0\.[0-9]+ settled=0\.0"
check sway       debug_sway     "SWAY gun=\S+ raw=[0-9.]+ pro=[0-9.]+ scoped=[0-9.]+ less=true moved=true"
check marksman   debug_marksman "MARKSMAN ladder=12\.5 hands=2\.27 mg=[0-9.]+ pistol=[0-9.]+ mg100=([4-9][0-9]) pistol100=([0-3]?[0-9]) pistol7=(9[0-9]|100)" "MARKSMAN kneel=true rest=true walk=true run=true hip=true green_scared=(2\.[5-9]|3\.[0-9])[0-9] pro_scared=1\.[0-2][0-9] felt=1\.0" "MARKSMAN kicked=true came_back=true left=true flinch_green=(1[0-9][0-9]|2[0-9][0-9]) flinch_master=[0-5] sway=true moved=true" "MARKSMAN wild_green=([1-9][0-9]|[89])\.[0-9] wild_master=[0-3]\.[0-9] green_100yd=([0-9]|1[0-9])%" "MARKSMAN auto=3\.[0-9][0-9]/1\.[45][0-9] burst=[123]\.[0-9]+ semi=1\.00 kneel_green=0\.85 kneel_pro=0\.70 grip=1\.00/0\.55"
check gunparts   debug_gunparts "GUNPARTS shotgun=[1-9][0-9]* machine_gun=[1-9][0-9]* pistol9=[2-9][0-9]* rocket=[1-9]"
check range     sh:range_test.sh "RANGE rows=13 targets=78 ammo=true ears=true reach=1600" "RANGE 1000 m  Steel gong: hit" "RANGE gong marks=1" "RANGE Unlit Gunman, 10[0-9] m: .*slain" "RANGE far kept=true/true" "RANGE foes made=26 of=26" "RANGE hand green=3 trained=12" "RANGE done"
check practice   debug_practice "PRACTICE level [0-9] -> [1-9] dmg [0-9.]+ -> [0-9.]+ kept=true rose=true"
check anatomy  debug_anatomy "ANATFRAME unlit_gun .*legs=2 limbs=4 .*bar=false" "ANAT brain dead=true nerve=true" "ANATHEAD unlit_gun brain=dead/0.0 face=alive/[1-9][0-9.]* throat=alive/2.5 upper_cord=alive/0.1" "ANATHEAD hollow brain=dead/0.0 face=alive/[1-9][0-9.]* throat=alive/2.5 upper_cord=alive/0.1" "ANATHEAD goat brain=dead/0.0 face=alive/[1-9][0-9.]* throat=alive/2.5 upper_cord=alive/0.1" "ANATHEAD tusker brain=dead/0.0" "ANATHEAD hare brain=dead/0.0" "ANATBEAST grey_crab .*legs=8 clean=true" "ANATBEAST glass_beetle .*legs=6 clean=true" "ANATGUT unlit_gun lives=true senseless=true bleeds=true met=true hp=0\.[67]" "ANATGUT hollow lives=true senseless=true" "ANATGUT rusher lives=true senseless=true" "ANAT hearts=8 of 8" "ANAT heart acts=true down=(9|1[0-4])\.[0-9]" "ANAT limb alive=true hp=1.00 slow=0\.[2-6][0-9] artery=false" "ANAT spine alive=true back=true" "ANAT lungs n=2" "ANAT legray hit=true miss=true" "ANAT wire same=true" "ANAT says n=[1-9][0-9]* words=true" "ANAT dud trunk dead_in=0" "ANAT told n=1 heart=true bleeds=true once=true" "ANATBEAST goat .*clean=true" "ANATBEAST wild_horse .*clean=true" "ANATFRONT slim=true" "ANATSPINE shoulders/unlit_gun=legs shoulders/hollow=legs c7/unlit_gun=legs\+arms c7/hollow=legs\+arms c4/unlit_gun=down c4/hollow=down"
check wounds   debug_wounds "WOUNDS hits=true how=true eased=true rush=[0-9.]+ few=true" "WOUNDS small=true runs=true clots=true spares=true gift=true deep=true" "WOUNDS wrong=true broke=true tied=true bound=true kept=true" "WOUNDS leg=true arm=true chest=true knock=true fell=true packed=true" "WOUNDS kit=true kept=true old=true" "WOUNDS simple=true refused=true seen=true quick=true helped=true stops=true" "WOUNDS other=true care=true page=true" "WOUNDS dies=true woke=true"
check great     debug_greatones "GREAT boss_ash ring=[1-9][0-9]* lane=[1-9][0-9]* fire=0 spent=true wroth false->true spent_harm=200" "GREAT boss_dunes ring=0 lane=0 fire=[1-9][0-9]* spent=false wroth false->true"
check prayergreat debug_prayergreat "PRAYERGREAT health=true great_alive=true lost=0.0[3-5] reeled=true lesser_undone=true"
check greathits debug_greathits "GREATHITS ok=true"
check greatfall debug_greatfall "GREATFALL .*ok=true"
check greatshell debug_greatshell "boss_dunes_frame=true organs=true reeled=true" "boss_basalt_frame=true organs=true reeled=true" "GREATSHELL .*boss_dunes on=0.30 gap=1.50 pierce=0.60 blast=1.30 n=[1-9][0-9]*/[1-9]" "boss_basalt on=0.25 gap=1.20 pierce=0.50 blast=1.60 n=[1-9][0-9]*/[1-9]" "boss_ash on=0.30 gap=1.30 pierce=0.60 blast=1.50 n=[1-9][0-9]*/[1-9]" "marsh_fire=2.00 breaker_plate=900"
check patterns  debug_patterns "PATTERNS quake=3 .*line=[1-9][0-9]* .*ambush=1 moved"
check boxcat    debug_boxcat   "BOXCAT made=6 name=Box Cat boxed=true closed=true hp=[0-9]+ tall=(0\.[6-9]|1\.[0-3])" "BOXCATHIT own=true head=true trunk=true beside=false crit=true brain=true chest=true legs=2 limbs=4 lit=true"
# The forms drawn in code, every one in one world (a group: see group_begin)
group_begin sculpt
check sculptform debug_sculptform "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*walk[a-z,]* drift=0\.0[0-2][0-9] slips=[0-3]/[0-9]+ ground=0\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculpthauler "debug_sculptform foe=brute" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*walk[a-z,]* drift=0\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\.0[0-6][0-9]" "SCULPTLOAD loads=3 rope=true" "SCULPTFALL fell=true crowd=5->4"
check sculptcrawler "debug_sculptform foe=spider" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*walk[a-z,]* drift=0\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculpthowler "debug_sculptform foe=howler" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*walk[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptlurker "debug_sculptform foe=lurker" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=[0-5] head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=[0-5]->[0-5]"
check sculptlion "debug_sculptform foe=elite" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*walk[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptidol "debug_sculptform foe=idol" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*walk[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptchoir "debug_sculptform foe=spitter" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptmote "debug_sculptform foe=swarm" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptmite "debug_sculptform foe=mite" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptgun "debug_sculptform foe=unlit_gun" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptblade "debug_sculptform foe=unlit_blade" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptbreaker "debug_sculptform foe=unlit_brute" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptmark "debug_sculptform foe=unlit_mark" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptflame "debug_sculptform foe=unlit_flame" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptsalt "debug_sculptform foe=saltbone" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptsaltrifle "debug_sculptform foe=saltrifle" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptdeacon "debug_sculptform foe=deacon" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptwarden "debug_sculptform foe=warden" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptknight "debug_sculptform foe=knight" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculpttunnel "debug_sculptform foe=tunnel_unlit" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptcoat "debug_sculptform foe=stranger" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculpthlrifle "debug_sculptform foe=hl_rifle" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculpthlspear "debug_sculptform foe=hl_spear" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculpthlbow "debug_sculptform foe=hl_bow" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptweaver "debug_sculptform foe=ash_weaver" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*walk[a-z,]* drift=0\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptgaunt "debug_sculptform foe=gaunt" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=[0-5] head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.[01][0-9][0-9]" "SCULPTFALL fell=true crowd=[0-5]->[0-5]"
check sculptnykur "debug_sculptform foe=nykur" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=[0-5] head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-6][0-9]" "SCULPTFALL fell=true crowd=[0-5]->[0-5]"
check sculptsack "debug_sculptform foe=bloater" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=[0-5] head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-6][0-9]" "SCULPTFALL fell=true crowd=[0-5]->[0-5]"
check sculptkulsh "debug_sculptform foe=kulshedra" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=[0-5] head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-6][0-9]" "SCULPTFALL fell=true crowd=[0-5]->[0-5]"
check sculptharrow "debug_sculptform foe=harrow" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*walk[a-z,]* drift=0\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\.0[0-7][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptunseen "debug_sculptform foe=unseen" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*walk[a-z,]* drift=0\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptvigil "debug_sculptform foe=vigil" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*" "SCULPTFALL fell=true crowd=5->4"
check sculptwisp "debug_sculptform foe=wisp" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]*" "SCULPTFALL fell=true crowd=5->4"
check sculpthollow "debug_sculptform foe=hollow" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptdrowned "debug_sculptform foe=drowned" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-4][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptcolossus "debug_sculptform foe=colossus" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-6][0-9]" "SCULPTFALL fell=true crowd=5->4"
check sculptdraugr "debug_sculptform foe=draugr" "SCULPTFORM built=true near=3 far=5 far_hidden=5 crowd=5 head=true moved=[1-9][0-9.]* gaits=[a-z,]* drift=0\\.0[0-2][0-9] slips=[0-9]+/[0-9]+ ground=0\\.0[0-6][0-9]" "SCULPTFALL fell=true crowd=5->4"
group_end
check formhits "debug_formhits" "FORMHITS tried=50 missed=none"
check weave "debug_weave" "WEAVE right=true"
check looks "debug_looks" "LOOKS right=true"
check holds "debug_holds" "HOLDS poses=21 wrong=\\[\\]" "HOLDS lamed_limps=true gone_crawls=true"
check parmour "debug_player_armour" "PARMOUR right=true"
check tactics "debug_tactics" "TACTICS covered=true peeked=true round=true held=true rushed=true threw=true loosed=true jammed=true bolted=true crept=true"
check packs "debug_packs" "PACKS right=true"
check hearthless "debug_hearthless" "HEARTHLESS lone=true wait=true band=true waits=true roams=true camp=true camped=true cleared=true"
check beasthits "debug_beasthits" "BEASTHITS tried=12 missed=none ears_crest_clear=true"
check sculptbeast "debug_sculptbeast" "BEASTFORM built=19/19 gaits=[a-z,]*run[a-z,]* ground=0\\.0[0-7][0-9] samples=[1-9][0-9]+" "BEASTBITE struck=true bitten=true" "BEASTDEAD dead=true shown=true"
check limp       debug_limp     "LIMP n=[23][0-9] .* in_time=true .* rests=true .* bad=0 "
check foethrift  debug_foethrift "FOETHRIFT steps=true poses_once=true keeps_pace=true"
check crowdthrift debug_crowdthrift "CROWDTHRIFT budget=true aimed=true sounds=true kept=true rests=true wakes=true"
check foeheap debug_foeheap "FOEHEAP seen=true down=true climbs=true"
check struckpose debug_struckpose "STRUCKPOSE unlit_gun knocked=true went=true back=true dropped=true handed=true reels=true sways=true steady=true iced=true fine=true" "STRUCKPOSE rusher knocked=true went=true back=true dropped=true handed=true reels=true sways=true steady=true iced=true fine=true" "STRUCKPOSE spider .*fine=true" "MELEESTRIKE gathers=true blows=true" "STRUCKBEAST struck=true bone=(head|neck|jaw)"
check limpmore   debug_limpmore "LIMPCAP at_once=6 plain_lie=4 left=0" "LIMPRUN secs=true went=true dropped=true" "FAINT unlit_blade down=true hits=true up=true same=true stays=true" "FAINT howler down=true hits=true up=true same=true stays=true" "LIMPDEATHS stands=\[\]" "LIMPSPINE down=true up=true crawls=true worst_step=0\.[01]" "WOUNDPOSE unlit_gun lower=true back=true" "WOUNDPOSE rusher lower=true back=true" "LIMPBEASTS goat=limp wild_horse=limp steppe_wolf=limp tusker=limp hare=limp grey_crab=plain( |$)"
check packtabs  "debug_benchtabs tab=pack click=Wear busy" "BENCHBLOCKERS n=0" "BENCHTABS .*tab=wear open=pack"
check rugwalk   debug_rugwalk  "RUGWALK crossed=true"
check towndoors debug_towndoors "TOWNDOORS kinds=.*\"wood\": [1-9][0-9]+.*\"knock\": [1-9][0-9]+ .*shut_blocks=true opened=true clear=true prompt=Close the door reshut=true folk_open=true folk_shut=true" "TOWNDOORS noon=[1-9][0-9]*/[0-9]+ inns=[1-9][0-9]* morning=[1-9][0-9]* later=[1-9][0-9]* rain=0 night=0 changed=[1-9][0-9]*"
check blood     debug_blood    "BLOOD on=1 off=0"
check stain     sh:stain_check.sh "STAIN off laid=0 pools=0 drips=0" "STAIN caps .* ok=true" "STAIN merged=1$" "STAIN gone laid=0 pools=0 drips_kept=true" "STAIN wounds each=5 own_layer=true left=0" "STAIN wiped laid=1 drips=0" "STAIN bile across=1.70 down=1.70 tilted=true" "STAIN bile_gone=true"
check bile      debug_bile     "BILE inside=(9|10|11) edge=(9|10|11) outside=0 secs=(4\\.9|5\\.[0-3]) looks=[1-3] tar=1"
check foes      debug_foes     "FOES gunman shot=true" "FOES parried=true guarded_harm=[0-9]\." "FOES dead_gone=true"
check armour    debug_armour   "ARMOUR foe plate=120 body=[0-9]+ head=40 pierce=[0-9]+ broken=true" "ARMOUR worn left=[0-9]+ took=[0-9]+ mend=\{ \"scrap\": [0-9]+ \} whole=120 kept=7"
check minds     debug_minds    "MINDS calm=calm quiet=calm loud=(search|hunt) band=(search|hunt) saw=hunt hurt=flee back=hunt"
check stealth   debug_stealth  "STEALTH hidden spots=[1-9][0-9]* .*160=[2-9][0-9]%" "STEALTH calm stayed=true" "STEALTH notice first=search hunt_after=[0-9.]+ gradual=true shot=(search|hunt) hurt=hunt" "STEALTH strays=([1-9][0-9]*) unseen=\\1 calm=\\1" "STEALTH let_go=([1-9]) left=0 bags=0 kills=0"
check glass     debug_glass    "GLASS old=true new=false"
check cat       debug_cat      "CAT drains=true blocked=true tamed=true riding=true faster=true sprint=true spent=true shared=true followed=true off=true back=true" "CAT neck=true"
check saddle    debug_saddle   "SADDLE riding=true blocked=true down=true target_after=true"
check knightwalk debug_knightwalk "KNIGHTWALK knight=(0\.[5-9]|1\.[0-9])[0-9] warden=(0\.[5-9]|1\.[0-9])[0-9]"
check slidesight debug_slidesight "SLIDESIGHT on_slide=[2-9][0-9]* bare_slide=[0-9]+ rides=true"
check townsafe debug_townsafe "TOWNSAFE low=true held=true out=true raised=true"
check gateknock debug_gateknock "GATEKNOCK city=6/6 town=6/6 kit=true shut_hidden=true day_open=true walls=12"
check nestlook  debug_nestlook "NESTLOOK ball=false parts=(1[5-9]|2[0-9]) roots=(2[0-9]|3[0-9]) hit=true swelled=true solid=true"
check catgait  debug_catgait  "CATGAIT bad=\\[\\] flips=[0-3]$"
check paws     debug_paws     "PAWS all=true" "PAWS .*own:Walk.*own:Trot.*own:Gallop_Run.*friend:Gallop_Run"
check barter   debug_barter   "BARTER asked=true traded=true once=true coat=true"
check rollown  debug_rollown  "ROLLOWN grew=true recipes=\\[true, true\\] made=7 seed=true"
check smokekey  debug_smokekey 'SMOKEKEY key=O tap=true wheel=true ids=\["out", "signal", "ring", "roll:cigarettes"\] out=true rolled=true offers=true took=true once=true none=true waits=true/true' 'SMOKEKEY centred=true sizes=\["2560x1440", "1920x1080", "2133x1200", "1422x800"\]'
check smokelife debug_smokelife "SMOKELIFE nolight=true slow=true strong=true src=fire offfire=true fireside=true sat=true up=true curing=true cured=4 friend=true coin=true journal=true"
check smokeways debug_smokeways "SMOKEWAYS sign=true stub=true told=true roll=true tell=true leaf=true blend=true named=true stocked=true travelled=true bought=Shore Blend Cigarettes ring=true nine=true coat=true pass=true/true kept=true journal=true break=true/true act=true screen=true"
check pouch    debug_pouch    "POUCH placed=true kept_out=true loaded=true settled=true grown=true earpro=true cotton=true"
check cotton   debug_cotton   "COTTON fresh=true kept=true old=true new_not=true carried_not=true worn_not=true twisted=true"
check signal  debug_signal "SIGNAL offered=true not_unlit=true spent=true up=true shown=true red=true gone=true"
check wind  debug_wind "WIND varies=true still=true brisk=true gale=true dir=true turned=true fire=true cig=true friend=true"
check frostmark  debug_frostmark "FROSTMARK own=true stories=true chest=true chest_in=true warm=true fast=true dead=[1-9][0-9]* inside=[1-9][0-9]* rimefold=true vents=true"
check farisles   debug_farisles "FARISLES quiet own=true stories=true delve=true camp=true event=true domes own=true stories=true delve=true camp=true event=true" "FARISLES waste_kinds=true"
check steppe  debug_steppe "STEPPE own=true stories=true chest=true chest_in=true hums=true humming=true breath=true fords=true guard=[1-9][0-9]* inside=[1-9][0-9]* hornring=true herd=true"
check sunward  debug_sunward "SUNWARD own=true stories=true chest=true chest_in=true up=true foes=[1-9][0-9]* inside=[1-9][0-9]* shadewell=true dustwall=true"
check roadwalk  debug_roadwalk "ROADWALK legs=10 .* under10=true"
check chickens  debug_chickens "CHICKENS loose=true hungry=true filled=true laid=true sat=true took=true hatched=true grew=true crated=true butchered=true saved=true drawn=true open=true guarded=true raid=true tall_fails=true caught=true soft=true sold=true"
check childask  debug_childask "CHILDASK outside=true born=true held=true asked=true"
check births    debug_births   "BIRTHS held_unsafe=true held_lean=true due=true waited=true born=true bundle=true small=true grown=true unseen=true capped=true drawn=4 kept=true old=true" "BIRTHS base snug=[4-9] settlers=true food=true ate=true due=true born=true drawn=true cap=true"
check namerite  debug_namerite "NAMERITE asked=true shown=true offered=true refused=true short=true first=true closed=true greet=true mention=true ledger=true town=true kept=true"
check kits      debug_kits     "KITS home=true unfed=true fed=true capped=true away=true born=true small=true norides=true petted=true follows=true grown=true rides=true saved=true back=true goatkid=true thaw=true" "KITS friend_sees=true"
check kitnights debug_kit_nights "KITNIGHTS four=true on=true counts=true grown=true napped=true mended=true"
check density   debug_density  "DENSITY all samples=[0-9]* far=[0-3]%"
check calm     debug_calm     "CALM steadier=true shared=true lit=1.00 faded=true"
check cigrain  debug_cigrain  "CIGRAIN calm=[0-9.]+ windy=[0-9.]+ quicker=true ash=true out=true"
check cigtip   debug_cigtip   "CIGTIP fp=0\\.00[0-9]+ tp=0\\.00[0-9]+ thin=true worst=0\\.00[0-9]+ full=0\\.08[0-9] lens=\\[0\\.0[4-6][0-9], 0\\.02[0-9]\\] shrinks=true ash=true glow_on_cig=true"
check cigphys  debug_cigphys  "CIGPHYS flare=true dulled=true sags=true char=true ash_flies=true ash_gone=true flew=[1-9]\\.[0-9]+ on_ground=true butt=true damp=true out=true" "CIGPHYS nic rose=true rush=0\\.[2-9][0-9] sick=(0\\.[5-9][0-9]|1\\.00) shakier=true habit=0\\.[4-9][0-9] rush_habit=0\\.[0-9]+ faint=true bears=true craves=true drink=true kept=true faded=true"
check gunicons debug_gunicons "GUNICONS gun=[a-z_0-9]+ part=[a-z_]+barrel first=true once=true key_changed=true new_texture=true"
check quickheal debug_quickheal "QUICKHEAL first=true cure=true last=true kept=true key=F" "WHEEL shared_keys=0 wheel=true"
check boxanim   debug_boxanim  "BOXANIM .*in_time=true still=true crouched=true sprang=true"
check hitbox    debug_hitbox   "HITBOX all=true heads=true"
check meals     debug_meals    "MEALS hp=true stam=true three=true held=true swapped=true worn=true comfort=1 rested=true xp=true saved=true"
check lands     debug_lands    "LANDS tiers=6 harder=true bites=true warded=true stuff=true"
check landways  debug_landways "LANDWAYS sky=true dim=true hush=0\.5[0-9] open=1\.00 soft=0\.84 up=0\.[6-8][0-9] riding=1\.00 sand_storm=true ridged=true devils=[1-9][0-9]* same=true gave=true once=true bed=true simhush=true"
check growth    debug_growth   "GROWTH forest=[0-9]+ ash=[0-9]+ thick=true same=true tiles=[0-9]+ kinds=[1-4] trees=[0-9]+ batches=[0-9]+ capped=true"
check landsounds debug_landsounds "LANDSOUNDS ash_bed=true own_beds=true kinds=true played=true forest=[1-9][0-9]* roar=(true|none) files=true"
check landsounds2 debug_landsounds2 "LANDSOUNDS2 ok=true"
check shoreworld debug_shoreworld "SHOREWORLD ok=true"
check hardlands  debug_hardlands  "HARDLANDS ok=true"
check landhours debug_landhours "LANDHOURS own_dawn=true red_dusk=true green_dawn=true mist=true thick=true g_dusk=true g_night=true g_dawn=true g_land=true painted=true mossy=[1-9][0-9]+ stones=[1-9][0-9]+ in_dunes=true clear=true same=true solid=true spared=true outward=true"
check landweather debug_landweather "LANDWEATHER soaked=true dried=true slow=true mist=true no_mist_in_rain=true mist_gone=true"
check build     debug_build    "BUILD up=true kept=true bed=true stove=true shelf=true snug=true"
check basepack  debug_basepack "BASEPACK rungs=\\[0, 1, 1, 2, 3\\] modelled=5/5 drank=true snug_well=true hung=true smoked=true longer=true refused=true shown=true tallied=true board=true reach=true saved=true mends=true one=true"
check catwheel  debug_catwheel "CATWHEEL rung=2 modelled=true sits=true runs=true turns=true gained=true top0=100\\.[0-9]+ rests=true again=true capped=true kept_a_while=true fading=true faded=true hud=[01]\\.[0-9]+ kept=true old=true out=true gone_out=true told=true seen=true seen_out=true one=true"
check catsync  debug_catsync "CATSYNC stray_seen=true stray_moves=true tamed_seen=true at_cat=true"
check catwalls  debug_catwalls "CATWALLS in_wall=0 came=true stray_in=0 built_blocks=true"
check catfloor  debug_catfloor "CATFLOOR rode=true on_floor=true walked=true lifted=true horse=true"
check charttable debug_charttable "CHARTTABLE rung=0 modelled=true hold=true blank=true mine=true only_new=true fresh_blank=true read_both=true refused=true saved=true old_world=true gate=true pct=[0-9]+"
check mend      debug_mend     "MEND whole0=true hurt=true dear=[2-9] cheap=[1-9] halved=true paid=true mended=true spent=true kept=true reckoned=true keeper=true up_whole=true"
check stow      debug_stow     "STOW both=true stacks=2 in1=true left=true spill=true none=true"
check tiers     builder.debug_tiers "TIERS start=true first=19 refused=true built=true paid=true stone_barred=true rungs=\\[true, true, true, true\\] stone=true iron_barred=true iron=true glass_barred=true glass=true made=7/7 ward=true strong=20 anvil=true great=true shrine=true hall=true saved=true"
check campkit   debug_campkit  "CAMPKIT modelled=7/7 tent=true barrel=true anvil=true"
check stairwalk debug_stairwalk "STAIRWALK" "up=true"
check inn       debug_inn      "INN towns=true meal=true talk=true snug=true walls=true"
check fixes     debug_fixes    "FIXES map_ready=true map_open_fast=true slept=true woke=true"
check newfoes   debug_newfoes  "NEWFOES made=8 hit=8 burning=true slowed=true hurts=true slow_speed=true"
check questfoes debug_questfoes "QUESTFOES cleared=true"
check questmarks debug_questmarks "QUESTMARKS shown=true kept=true gone=true reload=true"
check review5   debug_review5  "REVIEW5 hesk_safe_stand=true past_old=true came=true counted=3 held=true kept_in=true gone_after=true stale=true empty_won=true convoy_rep=true" "REVIEW5B droppable=true gives_once=true near_miss=true bell_first_quiet=true bell_rang=true bowl_oil_kept=true"
check ending    debug_ending   "ENDING sealed=[1-9][0-9]* offered=true barred=true stair=true down=true crossed=true dark=true held=true killed=1[2-9] leaf7=true nowriter=true ending=keeper done=true" "ENDING up=true vote=writer,keeper,pilgrim"
check deep      debug_deep     "DEEP dark_safe=true rose=true sailed=true crate=true aboard=true crew=[3-9] stood=true gone=true eater_gone=true"
check fleet     debug_fleet    "FLEET all=true"
check vault     debug_vault    "VAULT count=[1-9][0-9]* down=true rooms=[4-5] gates=[2-4] cleared=true share=true up=true sleeps=true wound=true" "VAULT quiet=true"
check ruinshells debug_ruinshells "RUINSHELLS gone=true empty=0 towers=true tombs=true keeps=true camps=true heaps=true kala=true" "RUINSHELLS door=true side=true tower=true heap=true" "RUINSHELLS shells=[1-9][0-9]* tris=[0-9]+ each=[0-9]+ light=true"
check home      debug_home     "HOME gen=5 ash=25[0-9]/256 gentle_forms=true tiers=\[1, [1-4], [2-4], [2-4]\] lands=6 tiered=true knight_from=4"
check slug      debug_slug     "SLUG early=false landed=true flight_ms=true"
check regrow    debug_regrow   "REGROW far=true near_kept=true seen=true"
check power     debug_power    "POWER flat=true tiers=\\[1, 1.5, 2.2, 3, 3.6\\]"
check wear      debug_wear     "WEAR before=false on=true off=true moved=true told=true"
check sprint    debug_sprint   "SPRINT faster=true spends=true"
check crouch    debug_crouch   "CROUCH eye=1\.60>1\.0[0-9] tall=1\.75>1\.20 kept=true stood=true far=true>false wall=true>false steadier=true friend=0\.55 feet=\[0\.1, 0\.1\]" "CROUCH walked=1\.[0-9]+ planted=[1-9][0-9]* slip=0\.00[0-9]"
check sea       debug_sea      "SEA isles=9 dry=9 nodes=[1-9][0-9]+ ruins=9 open=true name=The Grey Sea" "SEA swimming=true afloat=true" "SEA tires=true" "SEA spawn_in_water=false"
check farsea    debug_farsea   "FARSEA far=5 clear=true dry=5 lands=salt,dunes,frost,sun,steppe" "FARSEA full=true" "FARSEA towns=8"
check turn      debug_turn     "TURN before=false after=true col=true host=tide" "TURN lands frost=\\[true, true, true\\] steppe=\\[true, true, true\\]"
check fouled    debug_fouled   "FOULED want6=true barred=true took=true back=true lit6=true want7=true clean=true ninth=true heart=true bowls=3"
check warded    debug_warded   "WARDED third=true hint=true barred=true not_kraken=true took=true back=true lit3=true fourth=true fifth=true same_refused=true other=true sixth=true"
check surveys   debug_surveys  "SURVEYS not_yet=true kind=true journal=true whole=true found=true once=true second=true finds_journal=true kept=true steps=true home=true"
check danger5   debug_danger5  "DANGER5 before=4 after=5 waste_max=[1-4] foe=true boss=true lists=true"
check farforged debug_farforged "FARFORGED finds=true forged=true costs=true kept=4 capped=4 plate=true arms=true models=3 glyphs=5"
check greatdrops debug_greatdrops "GREATDROPS fit=1 book=1 trophy=1 books_after_two=1 waste_book=true named=true gated=true toll=true power=true"
check verbs     debug_verbs    "VERBS none=true books=true travel=true bulwark=true second=true rally=true bearer=true relics=true/true/2 diver=true high=true" "WAYSTONES linked=true unanchored=true cross=true ore=true free=true"
check hall      debug_hall     "HALL hung=3 eye_hall=0.25 eye_full=1.00 far=true saved=true kept_one=1 down=true" "RENOWN step=true placed=true respec=true kept=true"
check keeping   debug_keeping  "KEEPING low=0.33 high=1.00 mults=true host=far far_in_waste=true roamed=true feast=true total=[0-9]+ done=true writer=true"
check stages   debug_stages   "STAGES none=true hid=true once=true caught=true"
check music    debug_music    "MUSIC all=true bus=true night=night town=town great=great swell=true old_loop=true raid=raid wall=wall after=town"
check friendparry debug_friendparry "FRIENDPARRY turned=true behind=true stale=true"
check spendshort debug_spendshort "SPENDSHORT emptied=true paid=true"
check farlairs  debug_farlairs "FARLAIRS lairs=5 level=5 named=5 trophies=5"
check lights    debug_lights   "LIGHTS houses=10 lanes=5 wet=10 kelp=true" "LIGHTS stands=true poured=true one=true half_safe=false safe=true kelp_in=true"
check boat      debug_boat     "BOAT launched=true boats=1 left_pack=0" "BOAT aboard=true helm=true" "BOAT moved=[1-9][0-9.]* carried=true" "BOAT off=true riders=0" "BOAT sail=2 sloop_speed=([5-9]|1[0-9])\." "BOAT wrecked=true thrown=true"
check boatyard  debug_boatyard "BOATYARD recipe=true old_recipe=false sums=true" "BOATYARD laid=true stocks=true built=1 left_pack=0 dry=true" "BOATYARD boardable=false short=true built=1 wood=7" "BOATYARD kept=true built=3" "BOATYARD built=5 whole=true sail_shown=true cradle=true light=false" "BOATYARD launched=true afloat=true cradle=false aboard=true" "BOATYARD refund=true saved_afloat=true" "BOATYARD longboat=true stocks=true wants=ribs"
check weather   debug_weather  "WEATHER long_night=true thaw=true cold=true warm=true choke=true covered=true hurt=true" "WEATHER gale_swell=true"
check books     debug_books    "BOOKS isle=true first=book_furrier hidden=true read=true shown=true again=false"
check serpent   debug_serpent  "SERPENT open_water_found=true" "SERPENT rose=true" "SERPENT boat_hurt=true"
check greatraid debug_great "GREAT seventh=true warn=1 tonight=0" "GREAT hosts=pilgrims,unlit,tide,iron" "GREAT spawned=[1-9][0-9]* alive=[0-9]+" "GREAT spoils=true"
check powers  debug_powers   "POWERS built=true refused=true laid=true lighter=true ended=true"
check tales   debug_tales    "TALES bad=\[\] told=([0-9]+)/\1"
check fartales debug_fartales "FARTALES all=true"
check keeps    debug_keeps    "KEEPS all=true"
check early9   debug_early9   "EARLY9 all=true"
check hometales debug_hometales "HOMETALES all=true"
check road4    debug_road4    "ROAD4 all=true"
check beasts5  debug_beasts5  "BEASTS5 all=true"
check beastpack debug_beastpack "BEASTPACK right=true"
check dodge debug_dodge "DODGE right=true"
check isles2   debug_isles2   "ISLES2 all=true"
check lostsoul debug_lostsoul "LOSTSOUL made=true sat=true stood=true facing=true open=true bind=true/true passed=true going=true bye=true walked=true gone=true home=true sorts=4 unfilled=0"
check lostvoice debug_lostvoice "LOSTVOICE sorts=4 checked=true missing=0 home_voice=true"
check talkvoice debug_talkvoice "TALKVOICE heard=10/10 bad= filled=true words=I only wanted you to rest. All of you."
check speechtext debug_speechtext "SPEECHTEXT default_off=true heard_hidden=true heard_shown=true murmur_shown=true"
check npcsteer debug_npcsteer "NPCSTEER shut=true open=true inside=true crossed=0 closest=(0\.[5-9]|[1-9])[0-9.]* solid=true lost_in_wall=0 round=true"
check farvar   debug_farvar   "FARVAR all=true"
check fargear  debug_fargear  "FARGEAR all=true"
check coals    debug_coals    "COALS all=true"
check vigils   debug_vigils   "VIGILS all=true"
check wanted   debug_wanted   "WANTED all=true"
check wantedold debug_wantedold "WANTEDOLD .* ok=true"
check sea4     debug_sea4     "SEA4 all=true"
check pace5    debug_pace5    "PACE5 all=true"
check pace6    debug_pace6    "PACE6 all=true"
check late7    debug_late7    "LATE7 all=true"
check late9    debug_late9    "LATE9 all=true"
check pace10   debug_pace10   "PACE10 all=true"
check wanted11 debug_wanted11 "WANTED11 all=true"
check post9    debug_post9    "POST9 all=true"
check nights11 debug_nights11 "NIGHTS11 all=true"
check festivals debug_festivals "FESTIVALS all=true"
check woundcoop sh:wound_coop.sh "WOUNDCOOP ok"
check sparedcoop sh:spared_coop.sh "SPAREDCOOP ok"
check bandscoop sh:bands_coop.sh "BANDSCOOP ok"
check festcoop  sh:fest_coop.sh "FESTCOOP ok"
check newarms   debug_newarms  "NEWARMS knife=\[[1-2], 42\] sword=\[[2-3], 107\] axe=\[3, 203\] glaive=\[[2-3], 195\] flamer_burnt=[3-4]/4 jets=true fuel=true"
check dev       debug_dev      "DEV opened=true buttons=[3-9][0-9] lands=6/6 unharmed=true spawned=[1-9][0-9]* killed=[1-9][0-9]* all_arms=true fast=true"
check brew      debug_brew     "BREW first=mend again=breath third= sour=true got=keen have=1 learned=true keener=true ward=true fireproof=true kept=true panel=true"
check ale       debug_ale      "ALE brewed=4 bottles=8 cant=true slow=true tipsy=Tipsy drunk=Drunk swayed=true numb=true dread=0.60 rough=true out=true woke=true kept=true hung=true sober=true panel=true"
check dread     debug_dread    "DREAD dark=([5-9]|1[0-9]) lamp=[2-7] drawn=true by_fire=[5-7][0-9] day=[2-4][0-9]"
check settlers  debug_settlers "SETTLERS snug=[4-8] room=true came=2 shown=2 brought=12 reloaded=true gone=true taught=true paid=true"
check towns     debug_towns    "TOWNS early_refused=true camp_full=true told=true named=true hamlet=true room=true halved=true stayed=true tallied=true fed=true marked=true label=true kept=true"
check village   debug_village  "VILLAGE hamlet=true told=true early_jobs=true village=true watched=true shot=true down=true alive=true up=true farmed=true traded=true"
check grand     debug_grand    "GRAND pieces drawn=11/11 ghosts=11/11 open=11/11" "GRAND rows floors=true" "GRAND hillside .*ok=true" "GRAND short laid=3 .* ok=true" "GRAND balance mirror=true mirrored=5/5 .* balanced=true" "GRAND plan kept=true .* turned=true ok=true" "GRAND steps .* step=3 " "GRAND ok=true"
check lastpack  debug_lastpack "LASTPACK costs=true rungs=true two=true shot=true spent=true dry=true full=true lit=true burnt=true emptied=true refilled=true laid=true once=true shared=true"
check basemap   debug_basemap  "BASEMAP merged=true named=true camp=true cold=true labels=true apart=true compass=true"
check kin       debug_kin      "KIN made=46/46 copies=46 in_lands=18 bad=\[\] kinds=8[0-9]"
check foecurve  debug_foecurve "FOECURVE ok=true pace=true spread=true curve=true ramp=true bands=true"
check gunfight debug_gunfight "GUNFIGHT ok=true"
check roundharm debug_roundharm "ROUNDHARM ok=true"
check roundplace debug_roundplace "ROUNDPLACE ok=true"
check reviewfix debug_reviewfix "REVIEWFIX ok=true"
check kraken    debug_kraken   "KRAKEN found=true pulled=true rose=true hp=[0-9]+ chest=true trophy=1 stays_down=true"
check spirit    debug_spirit   "SPIRIT came=true again_refused=true bitten=true left=[0-9]+ faded=true cold=true warm=true town_refused=true"
check trades    debug_trades   "TRADES untrained=1 first=true smithed=2 sword=8/9 away_refused=true changed=true paid=25 tinker_rounds=22 alch_brews=2 kept=alchemist"
check endings   debug_endings  "ENDINGS ruth=true forest=true early_refused=true met=true out=[0-7] pact=true first=jpage_1 pilgrim_open=true vow=true harder=1.30 unlit_quiet=true"
check meter     debug_meter    "METER shown=true text=[0-9]+ fps"
check newforms  debug_newforms "NEWFORMS made=13/13 named=13 choir_band=3" "NEWFORMS flicker went=true struck_hidden=false back=true vent_hid=true vent_up=true" "NEWFORMS husk blunt>blade=true shards=2 before=1 robbed=[1-9][0-9]* returned=true blinded=true frozen=true faded=true"
check crowd     debug_crowd    "CROWD one=10 four=2[0-9] eight=2[5-9] hp1=1.00 hp_up=true boss8=2.75 capped=true" "CROWD bed mine=true saved=true given=true freed=true label=''" "CROWD longboat seats=true recipe=true max=8 trials=4"
check floors     debug_floors   "FLOORS distinct heights [1-5]:"
check ammo      debug_ammo     "AMMO piles=[0-9]+ shown=[0-9]+ gathered=true cases=5 theirs=3"
check boons     debug_boons    "BOONS gift=true offered=3 opened=true took=true faster=true bigger=true kept=true next=true"
check whatnow   debug_whatnow  "WHATNOW n=3 kinds=road,near,grow road_at=true shown=true boon=true"
check subgoal    debug_subgoal  "SUBGOAL well=true to_well=true make=true carry=true"
check vows       debug_vows     "VOWS locked=true learn=3->6 sell=[0-9.]+->[0-9.]+ named=[0-9]+->[0-9]+ text=Vow of Glass, Vow of the Hunted, Vow of the Tithe"
check embers     debug_embers   "EMBERS far=true toward=true near_off=true"
check hudland    debug_hud_land "HUDLAND .*first=true moved=true"
check dream      debug_dream    "grew=true next_differs=true"
check pace       debug_pace     "PACE [0-9]+/0.65 [0-9]+/1.00 [0-9]+/1.40 rising=true"
check playlog    debug_playlog  "PLAYLOG begun=true first_beacon=true two_ruins=true gap=true ended=true"
check voices     debug_voices   "VOICES capped=true n=32 near_in=true frame_cap=true"
check bolts      debug_bolts    "BOLTS lights=6 shared=true freed=true"
check bgsave     debug_bgsave   "BGSAVE back=true after=true"
check oldsaves   sh:oldsave_test.sh "OLDSAVES n=[1-9][0-9]* all=true"
check newersave sh:newer_test.sh "NEWER kept=true not_moved=true none_new=true said=true"
check update     sh:update_test.sh "UPDATE code ok" "UPDATE textures ok" "UPDATE whole ok" "UPDATE old ok" "UPDATE forged ok"
check fogcap     debug_fogcap   "FOGCAP worst=[0-9.]+ capped=true"
check isleground debug_isleground "ISLEGROUND tried=[0-9]+ holes=0 off=0"
check figjoin   debug_figjoin  "FIGJOIN few=true"
check roadkeep  debug_roadkeep "ROADKEEP n=[0-9]+ moved=[1-9][0-9]* bad=0 rings=[1-9]"
check figlook   debug_figlook  "FIGLOOK shader=true kinds=true quick=true"
check heldaway  debug_heldaway "HELDAWAY stood=true walking=true work=true lamp_day=true lamp_night=true pot_walk=true pot_carry=true robe_hands=true"
check figpool   debug_figpool  "FIGPOOL off=true same=true fresh=true other=true posed=true capped=true quick=true"
check footfalls debug_footfalls "FOOTFALLS takes=true gear=8 ash=ash marsh=mud wade=wade gear_on=true"
check foesteps debug_foesteps "FOESTEPS soft=true heavy=true capped=true"
check farvoices debug_farvoices "FARVOICES takes=true swapped=true wyrm_pain=true idle=[45]/5 last=draugr_death,gaunt_death,kulshedra_death,nykur_death,wyrm_death "
check cries debug_cries "CRIES heard=true family=true takes=true voices=true howl=true yelps=[01] "
check townlights debug_townlights "TOWNLIGHTS lamps=true day_dim=true dusk_lit=true late_dark=true faded=true smokes_many=true noon=true afternoon_home=0 soft=true windows=true clear=true"
check kitstream debug_kitstream "KITSTREAM far_off=true hesk_on=true fewer=true back=true white=true"
check tradesigns debug_tradesigns "TRADESIGNS some=true tobin=true behind=true clear=true"
check access    debug_access   "ACCESS toggle=true/true/true sub=true cb=true"
check reports   debug_reports  "REPORTS found=true once=true clean=true crash=true none=true quiet=true private=true"
check polish2   debug_polish2  "POLISH2 words=true pad=true reset=true turned=true rest=true fell=true gone=true"
check gfx       debug_gfx      "GFX low=true back=true high=true scaled=true"
check drawcount debug_drawcount "DRAW cinderwick instances=[1-5][0-9][0-9] "
check vram      debug_vram "VRAM done .* ok=true"
check vramtex   sh:vram_check.sh "VRAMTEX raw=0 .* ok=true"
check uicost   debug_uicost   "UICOST caravan_us=[0-9.]+ kept_us=[0-9]{1,2}\\.[0-9] .* fog_us=[0-9]{1,3}\\.[0-9]"
check spawncost debug_spawncost "SPAWNCOST cold_worst=[0-9]+ cold_median=[0-9]+ warmed_worst=([0-9]{1,4}|1[0-4][0-9]{3}) warmed_median=[0-9]+ n=[1-9][0-9]*/[1-9][0-9]* at_load=[1-9]"
check folk      debug_folk     "FOLK hrafn=true kala=true named=4 drinks=true"
check scanfoes  debug_scanfoes "SCANFOES ok=0/0"
check falls     debug_falls    "FALLS limp=6 bones=([5-9]|1[0-9]) own=[0-9] left=0"
check feel      debug_feel     "FEEL rocked=true back=true heard=flesh,bone,glass told=burrow,choir,phase,ravens,stealth,vent"
check carry    debug_carry    "CARRY road=true town=true three=true keys=shotgun,sniper,pistol traded=true kept=true down=2" "CARRY wheel=1,2,3,4,5,6,0,1,2 back=1"
check fog       debug_fog      "FOG isle_dark=true little=true beacon=true carried=true"
check traces    debug_traces   "TRACES count=16 dry=16 paid=25 kept=4"
check roofrain  debug_roofrain "ROOFRAIN under=true out=true"
check chips     debug_chips    "CHIPS first=6 last=14 left=0 heard=crumble,thud floats=2 fell=1 gone=true"
check field     debug_field    "FIELD first=3 armed=true open=true kills=3 again=3"
check rework    debug_rework   "REWORK poise_held=true broke=true open=true champion=true warded=true pack=[3-6] rounds=true swept=true"
check nerve     debug_nerve    "NERVE falls_back=blood\\+air\\+arm\\+leg breaks=blood\\+air\\+arm bled" "NERVE .* bled=flee voice=road.bandit_[1-4] spoke=true"
check lore      debug_lore     "LORE parts=[1-9][0-9]+ bare=\\[\\]" "LORE first=.*\"(heart|lung)\".* brain=true" "LORE once=true kept=true foul=\\{ \"unlit_gun\": \\[\"brain\"\\] \\} old=\\{  ?\\}" "LORE page brute=true wisp=true unlit_gun=true"
check sparedback debug_sparedback "SPAREDBACK none=true early=true dark=true met=true waves=true high=true speaks=true marked=true walks=true gone=true once=true" "SPAREDSAID .*where not to walk.*used to eat with them.*No town has a door for me" "SPAREDVOICE listed=16/16"
check bednight  debug_bednight "BEDNIGHT roll_plain=true beds=\\[true, true, true, true, true\\] unpaid=true inn=true"
check tending   debug_tending  "TENDING own=\\{ \"light:leg\": \\[\"leg\", \"bandage\", true, true, true\\], \"break:arm\": \\[\"arm\", \"splint\", true, true, true\\] \\}" "TENDING friend at=leg hands=true gun=false kneels=true" "TENDING friend at= hands=false gun=true kneels=false" "TENDING townsfolk on=true off=true" "TENDING falls eye=32 scope=2[0-9][0-9]"
check undercare debug_undercare "UNDERCARE self tied=true posed=true alive=true left=true" "UNDERCARE struck stops=true" "UNDERCARE friend early=false down=true went=true bound=true one=true up=true leaves=true" "UNDERCARE hauled [2-9][0-9.]* m, body within [01]\\.[0-9]+ m" "UNDERCARE nerve before=0 early=0 held=true\\(true\\) ran=true off=true gone=true" "UNDERCARE town sheltered=true gone=true" "UNDERCARE raid fights_on=true"
check standfast debug_standfast "STANDFAST .* ok=true"
check spare     debug_spare    "SPARE before='' kind=bleed asked=true seen=true label='Tying off Hearthless Rifleman's wound' used=true" "SPARE up=true spared=true thanks=true left=1 xp=true flag=1" "SPARE goes=true worth_nothing=true" "SPARE past_help='' unlit='' down=true"
check bestiary  debug_bestiary "BESTIARY page=true fire=true hint=false once=true kept=true"
check hostleave debug_hostleave "HOSTLEAVE took=[0-9]+ quick=true offline=true"
check rocketdrop debug_rocketdrop "ROCKETDROP fell=(6\.[5-9]|7\.[0-4])[0-9]* nose_down=true fast=true far=true" "ROCKETDROP zeroed=true ends=true"
check blasts debug_blasts "BLASTS missing=\\[\\] covered=true reaches=true near=true jet=true" "BLASTS spared=true ring=true foam=false kept=true falls=true" "BLASTS late=true heard=true ends=true"
check audioprofile debug_audioprofile "AUDIOPROFILE idle=true lines=true back=true laid=([0-9]+) kept=\1 of=\1"
check bulletdrop debug_bulletdrop "BULLETDROP pistol=[0-9.]+ sniper=[0-9.]+ heavier_holds=true sights=true"
check ballistics debug_ballistics "BALLISTICS speed=885 sawn=79[0-9] can=89[0-9] drop300=0\.[78][0-9] v300=5[6-9][0-9] drop9=0\.4[0-9] live=true glance=true steep=true up=true first=true second=true through=[1-9] spray=true e50=0\.[78][0-9] blade=12\.5 round=10\.0 brute_hit=true pellet_kept=true trunk=0\.[4-9][0-9]"
check coveruse debug_coveruse "COVERUSE none=true tall=true shared=false stood=false knelt=true forward=false" "COVERUSE goes=true peeks=true known=true"
check coverstuff debug_coverstuff "COVERSTUFF plank=0\\.[6-9][0-9]/0\\.9[0-9]/0\\.[89][0-9] fence=0\\.[6-9][0-9]/[^ ]+ cart=0\\.[3-8][0-9]/0\\.[89][0-9]/[^ ]+ tin=0\\.[0-9]+/[^ ]+ straw=0\\.[0-9]+/0\\.[0-9]+/[^ ]+ logs=-/0\\.[1-6][0-9]/- mud=-/0\\.[0-9]+/- drum=-/0\\.[0-9]+/0\\.[0-9]+ stone=-/-/- sandbag=-/-/-" "COVERSPOTS behind=true wrong_way=true too_low=true gone=true passed=2 world=[1-9][0-9]{3,} stones=[1-9][0-9]{2,}"
check roadcalm debug_roadcalm "ROADCALM none=true held=true full=true runs=true fights_in_calm=0 retry_soon=true"
check leavings debug_leavings "LEAVINGS sites=[1-9][0-9]{2,} kinds=(1[5-9]|2[0-9])" "LEAVINGS ok stands_covered=true all_marked=true" "LEAVINGS on_road=0 in_town=0"
check gatewalk   debug_gatewalk "GATEWALK through=true solid=true"
check radio      debug_radio    "RADIO called=1 warned=true"
check director   debug_director "DIRECTOR base=1.00 after_fall=0.88 held=0.93 beacons=1.02"
check sightline  debug_sightline "SIGHTLINE found=true before=false marked=true"
check credit     debug_credit   "CREDIT far_half=true far_boon=false far_credit=false vigil=true near=true saved=true named=true"
check ember      debug_ember    "EMBER alone_refused=true carrying=true kindling=true out=true"
check cooklist   debug_cooklist "COOKLIST pot=[1-9][0-9]* bench=[0-9]+ odd=0"
check kitchen    debug_kitchen  "KITCHEN grades=true grill_roast=Fine pot_roast=Good stew=(Good|Fine) stew_left=(Burnt|Rough) roast_left=(Burnt|Rough) bread=Fine pie_pot=Plain fry=Fine" "KITCHEN where=true one_meal=true kept=true" "KITCHEN screen open=true cook=true to_cook=true" "KITCHEN grill lit=true at=grill opened=true cooked=1 got=fine:skewers n=4 paid=true rough=true"
check split      debug_split    "SPLIT half=true one=true all=true"
check buildmenu  debug_buildmenu "BUILDMENU open=true tab=build group=true"
check builtground debug_builtground "BUILTGROUND node_gone=true tree_gone=true rose=[1-9] on_floor=0 back=true"
check basespawn  debug_basespawn  "BASESPAWN lit=(true|false) rose=([1-4][0-9]) inside=0 anywhere_inside=0 far=([1-9][0-9]?)/\\3 map_ms=([0-9]|[1-2][0-9])\\.[0-9] looks_ms=[0-9]+\\.[0-9]+ gone=true" "BASESPAWN by_me=(1[0-9]|20) close=0"
check baseways   debug_baseways   "BASEWAYS rose=(1[0-9]|20) inside=0 far_kept=true ambush_in=false rise_in=false rescued_in=false"
check preyshare  debug_preyshare  "PREYSHARE two=2 alone=true me=[2-6] friend=[2-6] turned=true inside=0"
check giveup    debug_giveup     "GIVEUP hunted=true gave_up=true d0=[0-9.]+ settled=true home_d=[0-5]\.[0-9] unharmed=true rested=true going=true turned=true leashed=true cut=true raid_kept=true"
check basehome  debug_basehome   "BASEHOME guards=[1-6] guard_in=0 gave_home_out=true wander_in=0 far_kept=true"
check cartway   debug_cartway    "CARTWAY beside=true stopped=true held_still=true goes=true"
check buckreach debug_buckreach  "BUCKREACH slugs=true far=[0-9]+ past=true"
check foeaim    debug_foeaim     "FOEAIM still=[0-9.]+ run=[0-9.]+ away=[0-9.]+ fair=true up=true"
check bandhint  debug_bandhint   "BANDHINT kinds=([4-9]|1[0-9]) bad=0 no_mark=true"
check storeys    debug_storeys  "STOREYS stacked=true capped=true walls=12/12 roofed=true balcony=true upper=[0-9]+ footed=0 snug=true saved=true moved=true held=true"
check takedown   debug_takedown  "TAKEDOWN mode_on=true bare_gone=true asks=true first_kept=true second_gone=true spilled=true off_click=true off_wheel=true"
check buildstyles debug_buildstyles "BUILDSTYLES fresh=true learned=true kept=true styled=6/6 snug=true tip=true restyled=true barred=true up=true made=12/12 .* saved=true meshes=([0-9]+)/\\1"
check slotdrag   debug_slotdrag "SLOTDRAG clicked=true dragged=true"
check flamer     debug_flamer   "FLAMER roaring=true quiet_after=true particles=true" "FLAMER lit=true dark_after=true dark_swapped=true"
check firetouch  debug_firetouch "FIRETOUCH beside_ok=true hurt=true burning=true still=true out=true pool=true"
check firepool   debug_firepool "FIREPOOL burst=0\.[0-9]+ on_ground=true reach=4\.[0-9] burning=true harmed=true gave_way=true live=0 left=2 foe_cool=true"
check coast      debug_coast    "COAST gen=5 bays=[1-9] wet=\[\] shore_varies=true"
check warmup     debug_warmup   "WARMUP quiet=true hush_off=true flash_off=true" "WARMUP drawn=true gone=true"
check padprompts debug_padprompts "PADPROMPTS keys_bad=\\[\\] steps_bad=\\[\\] skills_key=Back wheel wheel_skills=true xp_line=true"
check stagewait  debug_stagewait  "STAGEWAIT held=true shown=true gold=true alarm_red=true name_fades=true"
check isleshot   debug_isleshot "ISLESHOT own=2"
check raidcamp   debug_raidcamp "CAMP dug=true foes=([6-9]|1[0-9]) broken=true paid=true"
check stuck      debug_stuck    "STUCK spots=[1-6] kept_ok=true back=true menu=true"
check treebody   debug_treebody "TREEBODY bodies=[0-9]+ shapes=[0-9]+ solid=true"
check fell       debug_fell     "FELL big land=[a-z]+ blows=1[0-2] aimed=true prompt='Cut the tree' chops=1[0-2] wood=[0-9]+ heartwood=[0-9]+ ok=true heard=chop,carve gone=true solid=false fell=1 stumps=1 batches=\+1 log_left=0" "FELL peer=true saved=true days=[3-6] early=true regrown=true dead_chops=[1-6] dead_wood=[0-9]+ dead_stumps=1"
check drawnprops debug_drawnprops "DRAWNPROPS drawn=23/23 off=\\[\\] unpainted=\\[\\]" "DRAWNPROPS trees=17 ok=true furniture=22 ok=true rounds=6 cases=true cig=true raft=true shrine=true gone=true woods=true land=true"
check doorwalk   debug_doorwalk "DOORWALK tried=8 inside=[7-8]"
check townkit  debug_townkitshot "TOWNKIT houses=9 kit_houses=9 drawn=true boil=true hesk=true lantern=true kiln=true mourners=true gallowmere=true emberhollow=true lastlight=true hearthholm=true rimefold=true shadewell=true saltreach=true lenscamp=true hornring=true hanging=true stillwater=true"
check heskstair  debug_heskstair "HESKSTAIR true/true/true true/true/true true/true/true true/true/true"
check townplans debug_townplans "TOWNPLANS towns=17 styles=7 shells=(3[0-9]|[4-7][0-9]) barns=[5-7] lone_kit=[5-7] farms=(3[0-9]|[4-7][0-9]) hesk_farms=true"
check events    debug_events   "EVENTS started=1 kind=[a-z]+ shown=true ended=true gave=true made=14"
check ownloot   debug_ownloot  "OWNLOOT alone=1 made=3 hidden=true seen=true kept=true"
check damaged  debug_damaged  "DAMAGED tmp_first=true unread=true moved=true kept=true"
check settingsnull debug_settingsnull "SETTINGSNULL later=true kept=true json_nan_null=true"
check deleteworld debug_deleteworld "DELETEWORLD gone=true other_kept=true"
check packcatload debug_packcatload "PACKCATLOAD size=3[2-9] kept_size=true last_kept=true scrap=7 cat_back=true"
check arbitrage debug_arbitrage "ARBITRAGE none=true"
check saltwell  debug_saltwell  "SALTWELL none=true town=[a-z]+ checked=[1-9][0-9]+ \\[\\]"
check econfix   debug_econfix   "ECONFIX thrift=true per=true furnace=true door=true brew=true block=0"
check recipes   sh:recipe_check.sh "RECIPECHECK ok=true"
check smelt     debug_smelt    "SMELT open_first=true recipes=true ore=true away=true where=Furnace built=true near=true charcoal=2 one=true smith=true spends=true kiln=true" "SMELT ui chest=true panel=true short=true started=true early=true ready=true took=true busy=true bar=true stop=true rows=5"
check recycle   debug_recycle  "RECYCLE kinds=true fair=true bench=true furnace=true away=true broke=true offered=true tossed=true errand=true"
check toasts    debug_toasts   "TOASTS merged=true all_seen=true"
check satchelage debug_satchelage "SATCHELAGE made=5 saved_day=true old_gone=true grave=true near=true fresh=true"
check dropin    debug_dropin   "DROPIN plain=0 four=4 tier=2 revolver=true mg=true machete=true shells=48"
check tradeask  debug_tradeask "TRADEASK plain=true asked=true had=true gone=true"
check tradeamount debug_tradeamount "TRADEAMOUNT shown=true bought=true capped=true sold=true junk=true"
check front     debug_front    "FRONT few=true right=true raiders=true fought=true open=true held=true"
check boatcrew  debug_boatcrew "BOATCREW stations=helm,sail,lookout,gun trim=true oars=true gun=true moved=true bearing=true"
check squads    debug_squads   "SQUADS early=true pair=true four=true fifth=true left=true none=true"
check ammoprice debug_ammoprice "AMMOPRICE buy_over_make=true sell_under_make=true shells_dearest=true"
check safety    debug_safety   "SAFETY up=true nearest=true slipped=true dug=true camp_hurts=true"
check roads     debug_roads    "ROADS stock=true plain=true dear=true shut=true stranger=true known=true plea=true friend=true gift=true once=true grumble=true watch=true route=true robbed=true"
check tomb      debug_tomb     "TOMB door_open=true wall=true roof=true"
check nights    debug_nights   "NIGHTS kinds=[5-7] early_plain=true same=true themed=true paid=true"
check darknight debug_darknight "DARKNIGHT moon=0\.0(0[0-9]|10) ambient=0\.0(0[0-9]|10) dark=true mark_hid=true lamp=true flare=true"
check lamphorse debug_lamphorse "LAMPHORSE shed=true shut=true finds=true taught=true down=true order=true whole=true drawn=true dry=true filled=true speeds=true rides=true fast=true burned=true heard=true engine=true stopped=true kept=true back=true" "LAMPWEAR .* ok=true"
check post debug_post "POST closed=true offered=true tale=true three=true nobed=true found=true ordered=true told=true starts=true leaves=true again=true" "POST drawn=true rolls=true marked=true set_upon=true held=true paid=true dropped=true chest=true folded=true late=true back=true kept=true cargo=true"
check postcarry debug_postcarry "POSTCARRY shut=true opens=true made=true lists=true panel=true empty=true sent=true straight=true roads=true arrived=true"
check ragbag    debug_ragbag   "RAGBAG tale cove=true before=false after=true books=true" "RAGBAG build taught=true down=true one=true order=true whole=true drawn=true filled=true no_cargo=true helm=true" "RAGBAG fly rose=true climbed=[0-9.]+ burns=true lit=true stays=true seat=true sags=true drifts=true" "RAGBAG reach home=true far_shut=true far_open=true shore_shut=true shore_open=true" "RAGBAG down dry=true thrown=true kept=true patched=true" "RAGBAG kept saved=true old=true"
check glitchfix debug_glitchfix "GLITCHFIX trees=true stray=0 hound_own_head=true dots=true hip=false aimed=true tucked=true back=true"
check hands debug_hands "HANDS guns=14 far=\[\] smg_rig=true locked=true home=true anim=true crane=true cig=true once=true burning=true seen=true"
# Hands are not shown (FPHands.SHOWN off since 0.20; Steve chose to leave them hidden, 2026-12-01):
# check handfit  debug_handfit  "HANDFIT rows=[1-9][0-9]* failing=[0-9]+ hard=0 "
# Hands are not shown (FPHands.SHOWN off since 0.20; Steve chose to leave them hidden, 2026-12-01):
# check gunlook debug_gunlook "HANDCHECK carbine worst stretch=0\.[0-9][0-9]% elbow=[0-9]+\.\.1[0-6][0-9] .*palm_miss=0\.0[0-4][0-9] wrong_bend=0" "HANDCHECK hand_cannon worst stretch=0\.[0-9][0-9]% elbow=[0-9]+\.\.1[0-6][0-9] .*palm_miss=0\.0[0-4][0-9] wrong_bend=0"
check newbodies debug_newbodies "NEWBODIES hollow=moves,ok saltbone=moves,ok,own_arms saltrifle=moves,ok deacon=moves,ok tusker form=ktusk drawn=true"
check wings debug_wings "WINGS took=true flew=true landed=true high<6=true"
check vigilwave debug_vigilwave "VIGILWAVE n=[1-9][0-9]* far=true one_side=true closing=true music=vigil"
check prowl     debug_prowl    "PROWL band=1 made=[1-9][0-9]* held=[1-3] capped=true near=([4-9][0-9]) far=([4-9][0-9]) watch_open=false vigil_open=false"
check autoloot debug_autoloot "AUTOLOOT took=true stayed=true back=true off=true"
check firstfight debug_firstfight "FIRSTFIGHT ok=true"
check gunskill debug_gunskill "GUNSKILL start=0 top=20 wider=true steadier=true blade_free=true top_mult=1.00" "GUNSKILL kinds=6 all_kinded=true carried=true apart=true gifts=true names=true"
check pacing   debug_pacing   "PACING all=true"
check stranger debug_stranger "STRANGER spoke=true warned=true drew=true gun=true fired=true"
check review3  debug_review3  "REVIEW3 ammo=2/2,5/5,9/9 pair=true alone=[0-9.]+ paired=[0-9.]+ pellets_tally=1"
check rockets  debug_rockets  "ROCKETS seen=tbg@6[67],og@15[12],rocket@11[67]" "ROCKETS flew=2[6-9][0-9]/true,15[0-2]/true,1[3-6][0-9]/true" "ROCKETS near=\\[1[3-8][0-9], (2[6-9][0-9]|3[0-4][0-9]), 1[3-9][0-9]\\] og_far=true wave=true dud=true burst=true picked=true plain=true gated=true"
check link        sh:link_test.sh "LINKTEST listed=true joined=true fellback=false LINKRATE link=true"
check server_world sh:server_test.sh "SERVERWORLD made=true idle_paused=true held=true joined=true ran=true saved=true repaused=true banned=true"
check server_api sh:"server_test.sh api" "SERVERAPI override=true,true,true options=true saved=true made=true worlds=apitest,second refused=true loaded=true restarted=true detail=true"
check listings debug_listings "LISTINGS kept=2 shapes_ok=true gate=true local=true release_key=true"
check serverui "none server port=24690 panelcheck" "PANEL tabs=Players,World,Settings,Updates,Log chips=9 settings=9 cfg=true order=true" "PANELPAUSE paused=true ticks=true log=true save=true confirm=true updater=true"
check greattown debug_greattown "GREATTOWN town=\S+ inside_spot=true town_spots=0 spawned_in=0 in_town=0" "GREATTOWN out spot=true spawned_out=[1-9][0-9]* near_out=[1-9][0-9]* stray_gone=true kept=true"
check skycheck sh:sky_check.sh "SKYCHECK (pass=ready shaders=[1-9][0-9] bad_off=[0-9]{4,} bad_on=[0-9]{1,3} nan_left=0|skipped)" "SKYCHECK (shader_errors=0|skipped)"
# Polish pass (docs/polish/LOG.md): regression checks for the bugs it fixes
check lostfind  debug_lostfind "LOSTFIND first=1 at_talk=true asked=true lit_again=true again=1 twice=0 done=true paid=true unlit=true"
check killbags   debug_killbags   "KILLBAGS bags=1 held=([4-9]|[1-9][0-9]) apart=true camp_gone=true"
check questsatchel debug_questsatchel "QUESTSATCHEL taken=true wanted=true kept=true plain_gone=true"
check qdrop     debug_qdrop "QDROP errand=true can=true,false,false gone=true kept=true,true freed=true untracked=true"
check tells     debug_tells "TELLS charge=0\\.(6|7|8)[0-9] lane=true spared=true struck=true leap=0\\.(2[5-9]|3[0-9]|4[0-5]) spit=0\\.(4[5-9]|5[0-9]|6[0-5]) gathered=1"
check killvoice debug_killvoice "KILLVOICE gate=true fresh=true cries=death_shriek,troll,hollow_death"
check struck   debug_struck "STRUCK hidden=true lit=true faded=true sparks=true tint=true dust=true"
check foeround debug_foeround "FOEROUND d=2[0-9] v0=8[0-9][0-9] fast=true hit=true hurt=true cracked=true ground=true"
check simshots debug_simshots "SIMSHOTS missing=\\[\\] sane=true" "SIMSHOTS fall .* carries=true crack=true subsonic_quiet=true" "SIMSHOTS heard full=true" "SIMSHOTS ears bare=(9|1[0-3]) foam=0 emuffs=0 ducked=12 back=0\\.0" "SIMHITS missing=\\[\\] order=true far=true played=true"
check earmark   debug_earmark    "EARMARK bare_shown=true told=true worn_shown=true kept=true"
check gunfeel  debug_gunfeel "GUNFEEL sniper=1/0\\.034 revolver=1/0\\.025 mg=0 smg=0 kill=0\\.051 capped=true mg_round=0\\.0[0-9]+ mini_round=0\\.0[0-9]+ heavier=true"
check boltscope debug_boltscope "BOLTSCOPE on_glass=true fired=true stayed=true worked=true again=true let_go=true hip=true"
check crowdnear debug_crowdnear "CROWDNEAR all=6 two=true event=14/24 turns=a,b,c compass=true,true"
check owed      debug_owed "OWED fresh=true paid=14 band=1 once=true kept=true"
check rescue    debug_rescue "RESCUE behind=0 near=0 ahead=([1-9]|10) lost=300,250 kept=true gone=true"
check salvage   debug_salvage "SALVAGE told=true shown=true crate=true scrap=true once=true gone=true"
check unstickrules debug_unstickrules "UNSTICKRULES first=true again=true fight=true flame=true"
check joinfight sh:joinfight_test.sh "JOINFIGHT ok"
check questbot  sh:questbot_test.sh "QUESTBOT ok"
check qbotcoop  sh:qbot_coop.sh "QBOTCOOP ok"
check shadowlights debug_shadowlights "SHADOWLIGHTS lamp_out=true lamp_lit=true hearths=[1-9][0-9]* noon_off=true night_on=true faded=true"
# The "complete" gate (Gameplay bible 15): folk in all 17 towns fit the hour and weather; one stranger's whole day;
# a band ended is heard of in a town; and (GATE=1 only: about 50 minutes and 14 GB) the long co-op soak.
T=1500 check gatetowns debug_gatetowns "GATETOWNS ok=true"
T=900 check strangerday debug_strangerday "STRANGERDAY ok=true"
check bandheard debug_bandheard "BANDHEARD ok=true"
[ "$GATE" = 1 ] && check gatesoak sh:gate_soak.sh "SOAKGATE agree=([0-9]+)/\\1" "SOAK bots=.* ok=true"
if [ "$JOBS" -gt 1 ]; then
	wait
	for c in "${DEFER[@]}"; do eval "$c"; done   # the serial ones, one at a time
	cat "$D"/res/* 2>/dev/null
fi
pass=$(cat "$D"/res/* 2>/dev/null | grep -c '^pass'); fail=$(cat "$D"/res/* 2>/dev/null | grep -c '^FAIL'); flaky=$(cat "$D"/res/* 2>/dev/null | grep -c '^FLAKY')
alone=$(cat "$D"/res/* 2>/dev/null | grep -c 'it failed in group')
echo "$pass passed, $fail failed$([ $flaky -gt 0 ] && echo ", $flaky flaky (failed once, passed on a second run)")$([ $alone -gt 0 ] && echo ", $alone passed only alone (see their group's log)")"
[ $fail = 0 ]
