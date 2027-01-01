class_name WPerf
extends Node
## Debug-only performance log and benchmark driver. Off unless the game is started with perf=<file>
## (or bench=..., which implies it). Nothing here runs in normal play: the hooks elsewhere are a single
## `if WPerf.on` check.
##
##   perf=<file>          log one CSV row a second (+ <file>.hitches.txt, <file>.summary.json)
##   bench=route          drive the player along a fixed route through several lands (BENCH_SECS, default 300)
##   bench=soak           the same route over and over for soak_min= minutes (default 30), for leaks
##   bench=arms           time the first build of every gun (the "new weapon" stutter), then quit
##   bench=foes           time making every foe kind: first, second, and again once the others are gone
##   bench=hesk           walk Saint Hesk's Crossing at noon: the market and both ring streets (secs, default 240)
##   bench=towns          the new town buildings, inside and out: Cinderwick's boiling house and a home, then
##                        Saint Hesk's: two townhouses and the inn walked in at the door, up the stair and round
##                        the upper floor, then the inner ring street of terraces (secs, default 240);
##                        townart=0 builds the towns the old way, for a before-and-after
##   bench=storm          the route at night in a storm (weather=, default ashstorm; secs, default 300)
##   bench=raid           a fellowship's great raid: the host and its guests at a camp off Cinderwick on the
##                        seventh night, the three waves and their leads (guests=, default 1; secs, default 330)
##   bench=guest          a guest for bench=raid: joins (join=) and keeps by the host's side, unable to die
##   res=WxH, windowed=1  the bench's picture: the 3D drawn at that size (default 1920x1080), fullscreen
##   (every bench turns vertical sync and the frame cap off, so the frame times are the game's own)
##   speed=<m/s>          route pace (default 11, about a cat's gallop)
##   secs=<n>             route length in seconds (default 300)
## See tools/bench.sh (Linux/cloud) and tools/bench.ps1 (Windows PC).

static var on := false
static var _marks: PackedStringArray = []   ## what happened since the last frame began
static var _inst: WPerf = null
static var _cost_us: Dictionary = {}   ## while the bench drives: the whole time each measured thing took, in µs
static var _cost_n: Dictionary = {}    ## and how many times it ran

const HITCH_MS := 50.0

var path := ""
var mode := ""             ## "", "route", "soak", "arms", "foes", "hesk", "storm", "raid", "guest"
var speed := 11.0
var secs := 300.0
var soak_min := 30.0

var _t0_us := 0
var _last_us := 0
var _sec_ft := PackedFloat32Array()   ## frame times (ms) in the current second
var _all_ft := PackedFloat32Array()   ## every frame time while the bench drives (for the summary)
var _sec_t := 0.0
var _csv: FileAccess
var _hitch: FileAccess
var _hitches := 0
var _last_nodes := 0
var _load := {}            ## load stage -> seconds since launch (when it was last reached)
var _load_spent := {}      ## load stage -> seconds spent in it, from each time it was reached to the next stage's (0.53)
var _load_was := ""        ## (the stage last reached, and when)
var _load_was_s := 0.0
var _ready_s := -1.0
var _mem_rows: Array = []  ## [seconds, static MB, rss MB] once a minute while soaking
var _arms_ms := {}
var _prefetched_ms := {}     ## gun -> its making once its model was read in the background
var _rearm_ms: Array = []   ## a change of arms after the first builds, twice: the worst frame's making
var _foes_ms := {}       ## kind -> [first, second, after the others are gone] spawn ms
var _route_note := ""
var opts := {}             ## the rest of the bench's options, as given (weather, guests, res, windowed, hour)
const SECS := {"route": 300.0, "soak": 300.0, "hesk": 240.0, "towns": 240.0, "storm": 300.0, "raid": 330.0, "guest": 3600.0}
var _gpu_sec := PackedFloat32Array()   ## the GPU's time drawing each frame (ms) in the current second
var _gpu_all := PackedFloat32Array()   ## and every one while the bench drives
var _cpu_draw_all := PackedFloat32Array()   ## the CPU's side of drawing each frame, while the bench drives
var _vp_rid := RID()
## Every frame of the run in full, to say what the slowest ones waited on: written beside the rest as perf.csv.frames.csv
const FRAME_COLS := ["ms", "steps", "physics", "process", "solving", "deferred", "drawing", "view_cpu", "gpu", "foes", "awaits"]
var _frames := PackedFloat32Array()
var _steps := 0
var _draw_from := 0
var _draw_us := 0        ## the engine's drawing, on the main thread: from just before the frame is drawn to when it has been handed over
var _foes_now := 0
var _scene := {}           ## what the scene held: folk near, foes at most, the weather, the hour, guests
var _proc_peak := {}       ## the whole process's memory, as Windows counts it (filled in by bench.ps1)


## Called from main.gd with the user args. Adds the logger to the tree when asked for.
static func from_args(args: PackedStringArray, root: Node) -> void:
	var p := ""
	var m := ""
	var opts := {}
	for a in args:
		if a.begins_with("perf="):
			p = a.substr(5)
		elif a.begins_with("bench="):
			m = a.substr(6)
		elif "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if p == "" and m == "":
		return
	if p == "":
		p = "user://perf_%s.csv" % m
	var w := WPerf.new()
	w.name = "Perf"
	w.path = p
	w.mode = m
	w.speed = float(opts.get("speed", 11.0))
	w.secs = float(opts.get("secs", 0.0))
	if w.secs <= 0.0:
		w.secs = float(SECS.get(m, 300.0))
	w.opts = opts
	if opts.has("townart"):
		Game.town_art = str(opts.townart) != "0"   # (before the world is raised; not saved)
	w.soak_min = float(opts.get("soak_min", 30.0))
	on = true
	_inst = w
	if m != "" and not opts.has("keep"):
		# Each bench raises the same fresh world from its seed: the last bench's world is let go first
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://wasteland/world_bench.dat" + suffix))
	root.add_child.call_deferred(w)


## Notes something that happened this frame, so a hitch can say what was going on.
static func mark(what: String) -> void:
	if on and _marks.size() < 64:
		_marks.append(what)


## Notes something that just took a measured time (t0 from Time.get_ticks_usec()).
static func took(what: String, t0: int) -> void:
	if on:
		mark("%s=%.0fms" % [what, (Time.get_ticks_usec() - t0) / 1000.0])


## The same, only when it took longer than over_ms (for things that run every frame).
## Every call is also added to the run's costs, so the summary can say where the frames went.
static func took_over(what: String, t0: int, over_ms := 15.0) -> void:
	if not on:
		return
	var us := Time.get_ticks_usec() - t0
	if _inst and _inst._driving:
		_cost_us[what] = int(_cost_us.get(what, 0)) + us
		_cost_n[what] = int(_cost_n.get(what, 0)) + 1
	if us / 1000.0 > over_ms:
		took(what, t0)


## Adds us µs to the run's cost of what, while the bench drives (for parts of a step, timed by the caller).
static func add(what: String, us: int) -> void:
	if _inst and _inst._driving:
		_cost_us[what] = int(_cost_us.get(what, 0)) + us
		_cost_n[what] = int(_cost_n.get(what, 0)) + 1


## The costiest things measured while the bench drove: [what, ms a second of the run, calls a second, µs a call].
func costs(top := 32) -> Array:
	var secs_run := maxf(_drive_s, 0.001)
	var rows: Array = []
	for k in _cost_us:
		var ms_s := float(_cost_us[k]) / 1000.0 / secs_run
		rows.append([k, snappedf(ms_s, 0.01), snappedf(float(_cost_n[k]) / secs_run, 0.1), snappedf(float(_cost_us[k]) / maxf(float(_cost_n[k]), 1.0), 0.1)])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	return rows.slice(0, top)


## What each load stage took, in seconds (to the tenth).
func _spent_rounded() -> Dictionary:
	var out := {}
	for k in _load_spent:
		out[k] = snappedf(float(_load_spent[k]), 0.1)
	return out


## A load stage reached (seconds since launch).
static func stage(what: String) -> void:
	if on and _inst:
		var now := Time.get_ticks_msec() / 1000.0
		_inst._load[what] = now
		# (0.53) What each stage took: the bench's report had told it from the stages' last times in order, which
		# put each stretch under the name of the stage that ended it ("Stores are hidden" was the lairs and nodes)
		var was := _inst._load_was if _inst._load_was != "" else "(starting, and the world planned)"
		_inst._load_spent[was] = float(_inst._load_spent.get(was, 0.0)) + now - _inst._load_was_s
		_inst._load_was = what
		_inst._load_was_s = now
		mark("load:" + what)


## Brackets each frame's physics and process phases: this node runs first in both, its End child last.
class End extends Node:
	var p: WPerf
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 100000
		process_physics_priority = 100000
	func _process(_d: float) -> void:
		p._proc_end = Time.get_ticks_usec()
		p._proc_us += p._proc_end - p._proc_from
		_flushed.call_deferred()
	## Called once the calls put off this frame have run before it (the skeletons posed among them)
	func _flushed() -> void:
		p._defer_us = Time.get_ticks_usec() - p._proc_end
	func _physics_process(_d: float) -> void:
		p._phys_end = Time.get_ticks_usec()
		p._phys_us += p._phys_end - p._phys_from

var _proc_from := 0
var _proc_end := 0   ## when the last process phase ended: from there to the next is drawing, skeletons, deferred calls
var _proc_us := 0
var _defer_us := 0   ## of that: the deferred calls, the skeletons' posing among them
var _phys_from := 0
var _phys_us := 0


var _phys_end := 0   ## when the last step's scripts were done: from there to the next step, or the frame, is the physics server's own
var _solve_us := 0
var _await_from := 0   ## (0.53) when the frame's process_frame signal went out...
var _await_us := 0     ## ...and what ran from there to the scripts' _process: those waiting on it (await process_frame),
                       ## the calls put off in physics, the moved nodes told. It was counted as solving, and hid a map
                       ## picture drawn at 8 ms a frame for the first 13 s of every world


func _physics_process(_d: float) -> void:
	_steps += 1
	_phys_from = Time.get_ticks_usec()
	_solved(_phys_from)


func _solved(now: int) -> void:
	if _phys_end > 0:
		_solve_us += now - _phys_end
		_phys_end = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100000   # first in every frame, so the gap between calls is the whole frame
	process_physics_priority = -100000
	var e := End.new()
	e.p = self
	add_child(e)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	_csv = FileAccess.open(path, FileAccess.WRITE)
	_hitch = FileAccess.open(path + ".hitches.txt", FileAccess.WRITE)
	_csv.store_line("t,frames,avg_ms,p95_ms,p99_ms,max_ms,hitches,static_mb,rss_mb,video_mb,draw_calls,objects,primitives,nodes,orphans,foes,tiles_near,tiles_far,tile_jobs,tiles_built,phys_active,x,z,land,gpu_ms,folk_near,shadow_draws")
	# The GPU's own time per frame (and the CPU's side of drawing), so a slow frame says which of them it waited on
	if DisplayServer.get_name() != "headless":
		_vp_rid = get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	# (connected first, so it runs before any script that awaits the frame)
	get_tree().process_frame.connect(func():
		var t := Time.get_ticks_usec()
		_solved(t)
		_await_from = t)
	RenderingServer.frame_pre_draw.connect(func(): _draw_from = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): _draw_us += Time.get_ticks_usec() - _draw_from)
	_t0_us = Time.get_ticks_usec()
	_last_us = _t0_us
	print("PERF on path=%s mode=%s" % [ProjectSettings.globalize_path(path), mode])
	if mode != "":
		_drive()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ft := (now - _last_us) / 1000.0
	_last_us = now
	_solved(now)
	if _await_from > 0:
		_await_us = now - _await_from
		_await_from = 0
	# Of the frame just ended: the scripts' and physics' physics phase, and their process phase (the rest is
	# drawing, deferred calls, freeing and the engine's own work between)
	var phys_ms := _phys_us / 1000.0
	var proc_ms := _proc_us / 1000.0
	_phys_us_was = _phys_us
	_proc_us_was = _proc_us
	_phys_us = 0
	_proc_us = 0
	_proc_from = now
	_sec_ft.append(ft)
	if _driving:
		_all_ft.append(ft)
		_drive_s += ft / 1000.0
		# What the engine did outside the scripts' two phases: the deferred calls, the skeletons posed, the
		# frame's drawing on the CPU, the physics server's own step (0.44)
		var between := maxi(0, now - _proc_end - _phys_us_was) if _proc_end > 0 else 0
		for k in [["(all physics)", _phys_us_was], ["(all process)", _proc_us_was], ["(engine between)", between], ["(engine deferred)", mini(_defer_us, between)], ["(engine solving)", mini(_solve_us, between)], ["(awaiting the frame)", mini(_await_us, between)]]:
			_cost_us[k[0]] = int(_cost_us.get(k[0], 0)) + int(k[1])
			_cost_n[k[0]] = int(_cost_n.get(k[0], 0)) + 1
		var view := 0.0
		var gpu := 0.0
		if _vp_rid.is_valid():
			view = RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid) + RenderingServer.get_frame_setup_time_cpu()
			gpu = RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
		_cost_us["(engine drawing)"] = int(_cost_us.get("(engine drawing)", 0)) + _draw_us
		_cost_n["(engine drawing)"] = int(_cost_n.get("(engine drawing)", 0)) + 1
		_frames.append_array([ft, _steps, phys_ms, proc_ms, _solve_us / 1000.0, _defer_us / 1000.0, _draw_us / 1000.0, view, gpu, _foes_now, _await_us / 1000.0])
	_steps = 0
	_draw_us = 0
	_solve_us = 0
	_await_us = 0
	if _vp_rid.is_valid():
		var g := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
		_gpu_sec.append(g)
		if _driving:
			_gpu_all.append(g)
			_cpu_draw_all.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid) + RenderingServer.get_frame_setup_time_cpu())
	if ft > HITCH_MS and _hitch:
		_hitches += 1
		# Where the frame went, as the engine counts it (the last frame's process and physics time), and how
		# many nodes came or went in it
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		# Linux: was the main thread working that whole time, or waiting (a lock, the disk) or pushed aside?
		var why := ""
		if _linux:
			var tn := _thread_now()
			why = "  cpu=%dms waits=%d preempted=%d" % [(tn[0] - _last_thread[0]) * 10, tn[1] - _last_thread[1], tn[2] - _last_thread[2]]
			_marks.append(why.strip_edges())
		_hitch.store_line("%.2f s  %.1f ms  physics=%.1f process=%.1f other=%.1f nodes%+d  %s" % [(now - _t0_us) / 1e6, ft,
			phys_ms, proc_ms, ft - phys_ms - proc_ms, nodes - _last_nodes, ", ".join(_marks) if not _marks.is_empty() else "-"])
		_hitch.flush()
	_marks.clear()
	if _linux:
		_last_thread = _thread_now()
	_last_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_sec_t += ft / 1000.0
	if _sec_t >= 1.0:
		_sec_t = 0.0
		_row()


static func pct(sorted: PackedFloat32Array, q: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[clampi(int(ceil(q * sorted.size())) - 1, 0, sorted.size() - 1)]


func _row() -> void:
	var s := _sec_ft.duplicate()
	s.sort()
	var sum := 0.0
	for f in s:
		sum += f
	var w := _world()
	var foes := 0
	var tn := 0
	var tf := 0
	var jobs := 0
	var x := 0.0
	var z := 0.0
	var land := ""
	if w:
		for e in w.enemies:
			if is_instance_valid(e) and e.is_alive():
				foes += 1
		if w.terrain:
			var tc: Dictionary = w.terrain.tiles_now()
			tn = tc[0]
			tf = tc[1]
			jobs = w.terrain._jobs.size()
		if is_instance_valid(w.player) and w.player.is_inside_tree():
			x = w.player.global_position.x
			z = w.player.global_position.z
			if w.ready_world:
				land = w.land_at(w.player.global_position)
	var gsum := 0.0
	for g in _gpu_sec:
		gsum += g
	var gpu_ms := gsum / _gpu_sec.size() if _gpu_sec.size() else -1.0
	_gpu_sec.clear()
	var folk := _folk_near(w, 60.0) if w and w.ready_world and is_instance_valid(w.player) else 0
	_csv.store_line("%.1f,%d,%.2f,%.2f,%.2f,%.2f,%d,%.0f,%.0f,%.0f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%.0f,%.0f,%s,%.2f,%d,%d" % [
		(Time.get_ticks_usec() - _t0_us) / 1e6, s.size(), sum / maxf(s.size(), 1), pct(s, 0.95), pct(s, 0.99), s[s.size() - 1] if s.size() else 0.0,
		_hitches, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, rss_mb(),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		foes, tn, tf, jobs, WTerrain.tiles_built, int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)), x, z, land, gpu_ms, folk,
		# (0.53) of the draw calls, those drawing the shadows (the sun's cascades and any lamp's): the rest are the picture
		RenderingServer.viewport_get_render_info(_vp_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME) if _vp_rid.is_valid() else 0])
	_foes_now = foes
	if _driving:
		_scene["foes_peak"] = maxi(int(_scene.get("foes_peak", 0)), foes)
		_scene["folk_near_peak"] = maxi(int(_scene.get("folk_near_peak", 0)), folk)
		# Saint Hesk's crowd (WCityCrowd): how many it drew (full figures and from afar), at most and on average
		var cr = w.city.crowd if w and w.get("city") and w.city.get("crowd") else null
		if cr and not cr.asleep:
			var seen: int = cr.near_n + cr.mid_n
			_scene["crowd_peak"] = maxi(int(_scene.get("crowd_peak", 0)), seen)
			_scene["crowd_near_peak"] = maxi(int(_scene.get("crowd_near_peak", 0)), cr.near_n)
			_scene["crowd_rows"] = int(_scene.get("crowd_rows", 0)) + 1
			_scene["crowd_sum"] = int(_scene.get("crowd_sum", 0)) + seen
		_scene["draw_calls_peak"] = maxi(int(_scene.get("draw_calls_peak", 0)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_csv.flush()
	_sec_ft.clear()


var _linux := OS.get_name() == "Linux"
var _last_thread := [0, 0, 0]


## The main thread's own CPU time (in 10 ms ticks) and how often it gave way (waited) or was made to.
static func _thread_now() -> Array:
	var out := [0, 0, 0]
	var f := FileAccess.open("/proc/thread-self/stat", FileAccess.READ)
	if f:
		var st := f.get_line()
		var parts := st.substr(st.rfind(")") + 2).split(" ")
		out[0] = int(parts[11]) + int(parts[12])   # utime + stime
	f = FileAccess.open("/proc/thread-self/status", FileAccess.READ)
	if f:
		while not f.eof_reached():
			var l := f.get_line()
			if l.begins_with("voluntary_ctxt_switches:"):
				out[1] = int(l.get_slice(":", 1))
			elif l.begins_with("nonvoluntary_ctxt_switches:"):
				out[2] = int(l.get_slice(":", 1))
	return out


## Resident memory of the whole process (Linux only; -1 elsewhere, where static + video memory stand in).
static func rss_mb() -> float:
	if OS.get_name() != "Linux":
		return -1.0
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return -1.0
	while not f.eof_reached():   # /proc files say they are empty: read them line by line
		var l := f.get_line()
		if l.begins_with("VmRSS:"):
			return float(l.substr(6).strip_edges().split(" ")[0]) / 1024.0   # "VmRSS:   123456 kB"
	return -1.0


func _world() -> Node:
	var m := get_tree().root.get_node_or_null("Main")
	if m == null:
		return null
	var lv = m.get("level")
	return lv if is_instance_valid(lv) and lv is Wasteland else null


# ------------------------------------------------------------------ the bench drive

var _driving := false
var _drive_s := 0.0      ## seconds of frames while the bench drove (for costs())
var _phys_us_was := 0
var _proc_us_was := 0


func _drive() -> void:
	var w: Wasteland = null
	while w == null or not w.ready_world or not is_instance_valid(w.player) or not w.player.is_inside_tree():
		await get_tree().process_frame
		w = _world()
	_ready_s = Time.get_ticks_msec() / 1000.0
	print("PERF world_ready %.1f s" % _ready_s)
	_picture()
	# Let the opening settle (title card, first ground) before the clock starts
	await get_tree().create_timer(5.0).timeout
	seed(424242)   # the same foes and rolls each run, as far as the world allows
	if mode == "arms":
		await _arms(w)
	elif mode == "foes":
		await _foes(w)
	elif mode == "hesk":
		await _hesk(w)
	elif mode == "towns":
		await _towns(w)
	elif mode == "storm":
		await _storm(w)
	elif mode == "raid":
		await _raid(w)
	elif mode == "guest":
		await _guest(w)
	else:
		await _route(w, soak_min * 60.0 if mode == "soak" else secs)
	_finish(w)


## The bench's picture: the 3D drawn at res= (1920x1080 unless told), fullscreen unless windowed=1, with
## vertical sync and the frame cap off. Set through the game's own options (not saved: the bench keeps its own
## user folder in any case).
func _picture() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := str(opts.get("res", "1920x1080")).split("x")
	var res := Vector2i(int(want[0]), int(want[1])) if want.size() == 2 else Vector2i(1920, 1080)
	var ri := Game.RESOLUTIONS.find(res)
	Game.resolution = ri if ri >= 0 else 2
	Game.display_mode = 0 if str(opts.get("windowed", "0")) == "1" else 1
	Game.vsync = false
	Game.fps_cap = Game.FPS_CAPS.find(0)
	Game.apply_display()
	_scene["picture"] = "%s %s, 3D at %d%%" % [str(Game.RESOLUTIONS[Game.resolution]), Game.DISPLAY_MODES[Game.display_mode],
		roundi(get_viewport().scaling_3d_scale * 100.0)]


## Townsfolk within reach of the player (the city's crowd, a town's extras), as a scene's measure of life.
func _folk_near(w: Wasteland, reach: float) -> int:
	var n := 0
	var at: Vector3 = w.player.global_position
	for f in get_tree().get_nodes_in_group("townsfolk"):
		if f is Node3D and f.visible and f.is_inside_tree() and f.global_position.distance_to(at) < reach:
			n += 1
	return n


## Holds a scene still while it runs: the hour, and the bench rider's health.
func _hold(w: Wasteland, hour: float) -> void:
	if hour >= 0.0:
		w.clock = hour
	w.player.health = w.player.max_health


## The weather set on every machine, for longer than any bench runs.
func _weather(w: Wasteland, kind: String) -> void:
	w.shared("_w_weather", [kind, 1.0e6, 0.7])
	_scene["weather"] = kind


## Waits out a few seconds after a move (new ground built, the city raised, the weather set in), the
## frames still logged but not counted.
func _settle(w: Wasteland, s: float, hour: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		_hold(w, hour)


## Saint Hesk's Crossing at noon: from the market along the outer ring street all the way round, in by the
## east street to the inner ring and round that, past the squares and their folk; at a walk, looking ahead.
func _hesk(w: Wasteland) -> void:
	var hour := float(opts.get("hour", 12.0))
	_weather(w, "clear")
	var c := WPlaces.spos("hesk")
	var pts: Array = [c + Vector2(70, 0), c + Vector2(82, 0)]
	for ring in [82.0, 58.0]:
		for i in range(1, 49):
			var a := i * TAU / 48.0
			pts.append(c + Vector2(cos(a), sin(a)) * ring)
		if ring == 82.0:
			pts.append(c + Vector2(70, 0))
	pts.append(c + Vector2(70, 0))
	w.player.place(_ground(w, pts[0]), 0.0)
	_scene["hour"] = hour
	await _settle(w, 20.0, hour)
	if speed == 11.0:
		speed = 4.0   # a brisk walk through the streets, not a gallop
	await _route(w, secs, pts, hour)


## A storm at night: the route (as bench=route) at an hour past dusk, in an ash storm unless weather= says
## otherwise, with the night's forms coming on as they will.
func _storm(w: Wasteland) -> void:
	var hour := float(opts.get("hour", 23.0))
	_weather(w, str(opts.get("weather", "ashstorm")))
	_scene["hour"] = hour
	await _settle(w, 15.0, hour)
	await _route(w, secs, [], hour)


## A fellowship's great raid. The host waits for its guests (guests=, default 1), takes them to a camp 300 m off
## Cinderwick, lights a fire there, and lets the seventh night fall: the great raid comes 20 s after, in three
## waves 100 s apart, its leads with the last. The host stands by the fire and turns slowly, looking about
## (secs counts from the raid's first wave). Nobody can die; the foes are left standing, so the last minute is the most.
func _raid(w: Wasteland) -> void:
	var want := int(opts.get("guests", 1))
	var t := 0.0
	while Net.online and Net.players.size() < want + 1 and t < 240.0:
		await get_tree().create_timer(1.0).timeout
		t += 1.0
	_scene["guests"] = Net.players.size() - 1 if Net.online else 0
	print("PERF raid guests=%d (wanted %d) after %.0f s" % [_scene.guests, want, t])
	var camp := w.gpos(WPlaces.spos("cinderwick") + Vector2(300, 0))
	w.player.place(camp + Vector3(0, 1.0, 4.0), 0.0)
	await _settle(w, 8.0, 12.0)
	w.builder._rq_build(1, "campfire", camp, 0.0)
	_weather(w, "clear")
	w.nights = 6           # the next night is the seventh: the great raid
	var hour := 22.0
	_scene["hour"] = hour
	t = 0.0
	while w.great.is_empty() and t < 60.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		_hold(w, hour)
	_scene["host"] = str(w.great.get("host", "none"))
	print("PERF raid begun host=%s after %.0f s" % [_scene.host, t])
	_driving = true
	t = 0.0
	var yaw := 0.0
	while t < secs:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		_hold(w, hour)
		yaw = wrapf(yaw + dt * 0.35, -PI, PI)
		w.player.velocity = Vector3.ZERO
		w.player.yaw = yaw
		w.player.rotation.y = yaw
	_driving = false
	_route_note = "great raid (%s) at a camp off Cinderwick, %d guest(s), %.0f s" % [_scene.host, _scene.guests, secs]


## A guest for bench=raid: keeps within a few metres of the host's pilgrim, unable to die, until the host
## ends the fellowship (or secs pass).
func _guest(w: Wasteland) -> void:
	var t := 0.0
	_driving = true
	while t < secs and Net.online:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		w.player.health = w.player.max_health
		var host = w.avatars.get(1)
		if is_instance_valid(host) and host.global_position.distance_to(w.player.global_position) > 8.0:
			w.player.place(host.global_position + Vector3(3.0, 0.5, 0.0), 0.0)
	_driving = false
	_route_note = "guest by the host's side for %.0f s" % t


func _ground(w: Wasteland, at: Vector2) -> Vector3:
	return Vector3(at.x, w.terrain.height_at(at.x, at.y) + 1.0, at.y)


## The route: start, the nearest town, then the beacons nearest-first: several lands, sea edges and
## towns. Walked as a rider would, on the ground, facing the way ahead.
func _route_points(w: Wasteland) -> Array:
	var pts: Array = [WPlaces.start]
	var town := ""
	var td := INF
	for k in WPlaces.SETTLEMENTS:
		var d := WPlaces.spos(k).distance_to(WPlaces.start)
		if d < td:
			td = d
			town = k
	pts.append(WPlaces.spos(town))
	var left: Array = WPlaces.beacon_points().duplicate()
	while not left.is_empty():
		var at: Vector2 = pts[-1]
		left.sort_custom(func(a, b): return at.distance_to(a) < at.distance_to(b))
		pts.append(left.pop_front())
	return pts


## The town buildings, inside and out, at noon: in each chosen house, from the street in at the door, round the
## room (and in Saint Hesk's, up the stair and round the upper floor) and out again, at a slow walk, looking
## ahead; a few seconds to settle between towns (not counted); then Hesk's inner ring street for the rest.
## With townart=0 the same houses are walked as the old builds stand (their door and room are the same).
func _towns(w: Wasteland) -> void:
	var hour := float(opts.get("hour", 12.0))
	_weather(w, "clear")
	_scene["hour"] = hour
	_scene["town_art"] = Game.town_art
	if speed == 11.0:
		speed = 1.8
	var t_end := secs
	var spent := 0.0
	for k in ["cinderwick", "hesk"]:
		# The houses walked: Cinderwick's boiling house and the home nearest the fire; Hesk's two townhouses
		# nearest its fire and its inn. Without the kit, the same houses from the town's plan.
		var picks: Array = []
		for b in _town_homes(w, k):
			if picks.size() >= (2 if k == "cinderwick" else 3):
				break
			picks.append(b)
		for h in picks:
			var pts := _house_walk(w, h)
			w.player.global_position = pts[0]
			await _settle(w, 3.0, hour)
			spent += await _walk3(w, pts, hour)
	# The rest of the time down Hesk's inner ring street
	var c := WPlaces.spos("hesk")
	var ring: Array = []
	for i in 25:
		var a := 0.15 + i * TAU / 48.0
		ring.append(c + Vector2(cos(a), sin(a)) * 58.0)
	w.player.place(_ground(w, ring[0]), 0.0)
	await _settle(w, 3.0, hour)
	await _route(w, maxf(t_end - spent, 30.0), ring, hour)
	_route_note = "%d houses walked through (%s), then the ring street; new town buildings %s" % [_walked, "Cinderwick, Saint Hesk's", "on" if Game.town_art else "off"]


var _walked := 0


## A town's houses (kind house or inn), the boiling house (Cinderwick) or the inn (Hesk) first, then nearest the fire first:
## {at, yaw, W, D, door_x, stair, inn, boil}, at the floor's middle.
func _town_homes(w: Wasteland, k: String) -> Array:
	var c3 := w.gpos(WPlaces.spos(k))
	var out: Array = []
	var G := WBuilder.GRID
	for b in w.town_build._town_plan(k):
		if not b.kind in ["house", "inn"]:
			continue
		var W: float = float(b.w) * G
		var D: float = float(b.d) * G
		var at := c3 + Vector3(b.off.x, 0, b.off.y)
		var h := {"at": at, "yaw": float(b.yaw), "W": W, "D": D, "door_x": -W * 0.5 + (int(b.w) / 2 + 0.5) * G, "stair": 0.0,
			"inn": b.kind == "inn", "boil": k == "cinderwick" and WTownKit.is_boil(w.town_build, k, b)}
		for kh in WTownKit.homes:
			if Vector2(kh.at.x, kh.at.z).distance_to(Vector2(at.x, at.z)) < 0.5:
				h.at = kh.at
				h.stair = kh.stair
		if h.at.y == 0.0:
			h.at.y = w.terrain.height_at(at.x, at.z) + 0.05
		out.append(h)
	out.sort_custom(func(a, b):
		var ra: int = 0 if (a.boil or (a.inn and k == "hesk")) else 1
		var rb: int = 0 if (b.boil or (b.inn and k == "hesk")) else 1
		if ra != rb:
			return ra < rb
		return Vector2(a.at.x - c3.x, a.at.z - c3.z).length() < Vector2(b.at.x - c3.x, b.at.z - c3.z).length())
	return out


## The eye's path through one house, in the world: from the street to the door, in, round the room, up the
## stair and round the upper floor where there is one, and out again the same way.
func _house_walk(_w: Wasteland, h: Dictionary) -> Array:
	var W: float = h.W
	var D: float = h.D
	var dx: float = h.door_x
	var s: float = h.stair
	var loc: Array = [Vector3(dx, 0, D * 0.5 + 6.0), Vector3(dx, 0, D * 0.5 + 0.8), Vector3(dx, 0, D * 0.5 - 1.4)]
	if s != 0.0:
		var st := WTownKit._hesk_stair(W, D, s)
		var zc: float = (float(st[2]) + float(st[3])) * 0.5
		var x0: float = st[0]
		var x1: float = st[1]
		var up := WTownKit.HK_FLOOR
		loc += [Vector3(x0 - s * 0.8, 0, float(st[3]) + 0.4), Vector3(x0 - s * 0.4, 0, zc), Vector3(x0, 0.2, zc), Vector3(x1, up, zc),
			Vector3(x1 + s * 0.55, up, zc), Vector3(x1 + s * 0.55, up, D * 0.5 - 1.0), Vector3(-s * (W * 0.5 - 1.2), up, D * 0.5 - 1.0),
			Vector3(-s * (W * 0.5 - 1.2), up, 0.0), Vector3(x1 + s * 0.55, up, D * 0.5 - 1.0), Vector3(x1 + s * 0.55, up, zc),
			Vector3(x1, up, zc), Vector3(x0, 0.2, zc), Vector3(x0 - s * 0.8, 0, float(st[3]) + 0.4)]
	else:
		loc += [Vector3(W * 0.25, 0, 0.0), Vector3(-W * 0.25, 0, -D * 0.5 + 1.6), Vector3(-W * 0.25, 0, 0.5)]
	loc += [Vector3(dx, 0, D * 0.5 - 1.4), Vector3(dx, 0, D * 0.5 + 0.8), Vector3(dx, 0, D * 0.5 + 6.0)]
	var bas := Basis(Vector3.UP, float(h.yaw))
	var out: Array = []
	for p in loc:
		out.append(h.at + bas * (p as Vector3) + Vector3(0, 1.0, 0))
	return out


## Walks the eye along points in the world (heights as given), looking ahead; returns the seconds it took.
func _walk3(w: Wasteland, pts: Array, hour: float) -> float:
	_walked += 1
	var t := 0.0
	var leg := 0
	var at: Vector3 = pts[0]
	_driving = true
	while leg < pts.size() - 1:
		var dt := get_physics_process_delta_time()
		await get_tree().physics_frame
		t += dt
		var to: Vector3 = pts[leg + 1]
		var step := speed * dt
		var d := at.distance_to(to)
		if d <= step:
			at = to
			leg += 1
		else:
			at += (to - at) / d * step
		var flat := Vector2(to.x - at.x, to.z - at.z)
		if flat.length() > 0.05:
			var yaw := atan2(-flat.x, -flat.y)
			w.player.yaw = yaw
			w.player.rotation.y = yaw
		w.player.global_position = at
		w.player.velocity = Vector3.ZERO
		_hold(w, hour)
	_driving = false
	return t


func _route(w: Wasteland, run_secs: float, pts: Array = [], hour := -1.0) -> void:
	if pts.is_empty():
		pts = _route_points(w)
	var lands := {}
	var dist := 0.0
	var leg := 0
	var dir := 1
	var at: Vector2 = pts[0]
	var t := 0.0
	var next_mem := 0.0
	_driving = true
	var keep_clock := w.clock if hour < 0.0 else hour
	while t < run_secs:
		var dt := get_physics_process_delta_time()
		await get_tree().physics_frame
		t += dt
		if leg + dir < 0 or leg + dir >= pts.size():
			dir = -dir   # back the other way: a soak goes round and round
		var to: Vector2 = pts[leg + dir]
		var step := speed * dt
		var d := at.distance_to(to)
		if d <= step:
			at = to
			leg += dir
		else:
			at += (to - at) / d * step
		dist += step
		var p := Vector3(at.x, 0, at.y)
		if w.terrain.is_water(at.x, at.y, 0.5):
			p.y = maxf(w.terrain.height_at(at.x, at.y), w.sea.surface(at.x, at.y) if w.sea else 0.0) + 1.2
		else:
			p.y = w.terrain.height_at(at.x, at.y) + 1.0
		var yaw := atan2(-(to.x - at.x), -(to.y - at.y))
		w.player.global_position = p
		w.player.velocity = Vector3.ZERO
		w.player.yaw = yaw
		w.player.rotation.y = yaw
		w.player.health = w.player.max_health   # the bench rider never falls
		w.clock = keep_clock                      # a fixed hour: day light, the same waves each run
		lands[w.land_at(p)] = true
		if mode == "soak" and t >= next_mem:
			next_mem += 60.0
			_mem_rows.append([snappedf(t, 0.1), snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1), snappedf(rss_mb(), 0.1),
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT))])
			print("PERF soak t=%d min static_mb=%.0f rss_mb=%.0f nodes=%d" % [int(t / 60.0), _mem_rows[-1][1], _mem_rows[-1][2], _mem_rows[-1][3]])
	_driving = false
	_route_note = "%.0f m through %s" % [dist, ", ".join(lands.keys())]


## Every gun built for the first time, one at a time, as picking it up would: how long each stalls a frame.
func _arms(w: Wasteland) -> void:
	var wp: Arms = w.player.weapon
	_driving = true
	# One gun read on a background thread first (Arms.prefetch, as _warm_guns does): what its making costs then
	for g in ["rocket", "minigun"]:
		var path := Arms.prefetch(g)
		while path != "" and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		var had0: Array = wp.guns
		if not wp._st.has(g):
			wp._st[g] = {"mag": Arms.mag_of(g), "reserve": Arms.mag_of(g) * 4}
		wp.guns = [g]
		wp.cur = 0
		var t2 := Time.get_ticks_usec()
		mark("arms:prefetched:" + g)
		wp._show_model()
		_prefetched_ms[g] = snappedf((Time.get_ticks_usec() - t2) / 1000.0, 0.01)
		wp.guns = had0
	for g in ArmsDB.GUNS:
		await get_tree().process_frame
		await get_tree().process_frame
		if wp._models.has(g):
			continue
		var t0 := Time.get_ticks_usec()
		var had: Array = wp.guns
		if not wp._st.has(g):   # as taking it up would: its magazine and reserve
			wp._st[g] = {"mag": Arms.mag_of(g), "reserve": Arms.mag_of(g) * 4}
		wp.guns = [g]
		wp.cur = 0
		mark("arms:" + g)
		wp._show_model()
		_arms_ms[g] = snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.01)
		wp.guns = had
	# A change of arms (the menus' rearm): every carried gun freed and made again, the one in hand at once,
	# the rest a frame apart as _warm_guns does (which skips itself without a screen, so it is done here).
	# Each entry: the worst single frame's making, in ms.
	wp.guns = ["sniper", "smg", "pistol"]
	for g in wp.guns:
		if not wp._st.has(g):
			wp._st[g] = {"mag": Arms.mag_of(g), "reserve": Arms.mag_of(g) * 4}
	for i in 2:
		await get_tree().process_frame
		var carried: Array = wp.guns.duplicate()
		for k in wp._models:
			wp._models[k].queue_free()
		wp._models.clear()
		await get_tree().process_frame
		var worst := 0.0
		for j in carried.size():
			wp.cur = j
			var t1 := Time.get_ticks_usec()
			mark("arms:rearm:" + str(carried[j]))
			wp._show_model()
			worst = maxf(worst, (Time.get_ticks_usec() - t1) / 1000.0)
			await get_tree().process_frame
		_rearm_ms.append(snappedf(worst, 0.01))
	print("PERF rearm worst frame %s ms" % [_rearm_ms])
	_driving = false


## Every foe kind made three times, 60 m off, as the world's spawns do (spawn_at): the first of its kind,
## a second while the first still stands, and a third once both are gone (is its model kept, or loaded again?).
func _foes(w: Wasteland) -> void:
	_driving = true
	w.player.max_health = 1000000.0
	for k in LesserSpeeb.KINDS:
		var times: Array = []
		var made: Array = []
		for n in 3:
			if n == 2:   # wait for the first two to be let go
				for i in 600:
					if not made.any(func(e): return is_instance_valid(e)):
						break
					await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			var a := randf() * TAU
			var q := w.player.global_position + Vector3(cos(a), 0, sin(a)) * 60.0
			q.y = w.terrain.height_at(q.x, q.z) + 2.0
			var t0 := Time.get_ticks_usec()
			mark("foes:" + k)
			var e = w.spawn_at(k, q)
			times.append(snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.01))
			if is_instance_valid(e):
				made.append(e)
				if n > 0:
					for x in made:
						if is_instance_valid(x):
							x.die(false)
		_foes_ms[k] = times
		print("PERF foe %s first=%.1f ms second=%.1f ms after_gone=%.1f ms" % [k, times[0], times[1], times[2]])
	_driving = false


func _avg(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return -1.0
	var t := 0.0
	for x in a:
		t += x
	return snappedf(t / a.size(), 0.01)


func _p(a: PackedFloat32Array, q: float) -> float:
	if a.is_empty():
		return -1.0
	var s := a.duplicate()
	s.sort()
	return snappedf(pct(s, q), 0.01)


func _finish(w: Wasteland) -> void:
	var s := _all_ft.duplicate()
	s.sort()
	var sum := 0.0
	var over := 0
	for f in s:
		sum += f
		if f > HITCH_MS:
			over += 1
	var sm := {
		"mode": mode, "seed": w.world_seed, "engine": Engine.get_version_info().string, "renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) + " " + RenderingServer.get_video_adapter_api_version(),
		"gpu": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(), "os": OS.get_name(),
		"window": str(get_viewport().get_visible_rect().size), "world_ready_s": snappedf(_ready_s, 0.1),
		"load_stages": _load, "load_spent": _spent_rounded(), "frames": s.size(), "avg_ms": snappedf(sum / maxf(s.size(), 1), 0.01),
		"p95_ms": snappedf(pct(s, 0.95), 0.01), "p99_ms": snappedf(pct(s, 0.99), 0.01), "max_ms": snappedf(s[s.size() - 1] if s.size() else 0.0, 0.01),
		"hitches_over_50ms": over, "static_mb_end": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"static_mb_peak": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0, 0.1),
		"rss_mb_end": snappedf(rss_mb(), 0.1), "video_mb_end": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"texture_mb_end": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),   # (0.53) the pictures' share of video memory
		"buffer_mb_end": snappedf(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, 0.1),     # and the shapes' (meshes, instances)
		"gpu_avg_ms": _avg(_gpu_all), "gpu_p95_ms": _p(_gpu_all, 0.95), "cpu_draw_p95_ms": _p(_cpu_draw_all, 0.95),
		"fps_avg": snappedf(1000.0 / maxf(sum / maxf(s.size(), 1), 0.001), 0.1), "fps_1pct_low": snappedf(1000.0 / maxf(pct(s, 0.99), 0.001), 0.1),
		"scene": _scene,
		"route": _route_note, "soak_mem": _mem_rows, "arms_first_build_ms": _arms_ms, "arms_rearm_ms": _rearm_ms, "arms_prefetched_ms": _prefetched_ms, "foes_spawn_ms": _foes_ms,
		"costs": costs(),
	}
	var f := FileAccess.open(path + ".summary.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(sm, "  "))
	f.close()
	var ff := FileAccess.open(path + ".frames.csv", FileAccess.WRITE)
	ff.store_line(",".join(FRAME_COLS))
	var n := FRAME_COLS.size()
	@warning_ignore("integer_division")
	for i in _frames.size() / n:
		ff.store_line(",".join(Array(_frames.slice(i * n, i * n + n)).map(func(v): return str(snappedf(v, 0.01)))))
	ff.close()
	print("PERF summary " + JSON.stringify(sm))
	_csv.flush()
	get_tree().quit()
