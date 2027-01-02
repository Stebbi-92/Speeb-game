extends Node
## Films the trailer (docs/trailer/plan.md). Made by main.gd when the game is started with film=<what>; started by
## tools/trailer/film.py, which also cuts and mixes what this films.
##   film=all | film=<shot>,<shot>   the shots to film, in this order (tools/trailer/shots.gd)
##   film=live                       keep the world up and wait for orders in <out>/order.json, {n, shots, stills}: the shots
##                                   are read again from disk for each, so they can be worked on without raising it again
##   film=map                        say where things are in this world, and quit
##   stills=<seconds>                no film: a picture every so many seconds of each shot (quick, for checking)
##   skip=<n>, light=1               a rough cut: only every n-th frame drawn, and drawn cheaply
##   out=<folder>                    where marks.json and the stills go
## Each shot is set up out of sight, given a moment to settle, then played by a hand on the mouse and keys (hand.gd)
## or a camera on a rail. marks.json says which frames of the film are which shot.

const Hand := preload("res://tools/trailer/hand.gd")
const Shots := preload("res://tools/trailer/shots.gd")
const HANDLE := 0.5     ## filmed before and after each shot, for the cut (s)

var w                   ## the waste
var p                   ## its player
var hand
var shots
var timeline := {}
var out := ""
var skip := 1
var light := false
var _draw := false      ## the picture is wanted now (a shot rolls, or is about to)
var every := 0.0        ## stills: seconds between them
var marks: Array = []
var rail: Camera3D
var _rail := {}         ## the rail under way: {path, look, t, len, fov, sd}
var _beats: Array = []
var _t := -1.0          ## the shot's own time (s); before 0 is the handle
var _len := 0.0
var _rolling := false
var _frame0 := 0
var _still_due := 0.0
var _warming := false
var res := Vector2i.ZERO   ## the picture's size, in pixels
var _fight = null       ## the foe being shot at, and how
var _dodge := {}
var _log: Array = []
var _name := ""
var _still_n := 0
var god := true
var title_box: CanvasLayer
var _title_from := -1.0


func _ready() -> void:
	get_tree().node_added.connect(func(n):
		if n is Label3D:
			untag.call_deferred(n))
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	process_physics_priority = -100
	Game.film_ms = float(Time.get_ticks_msec())
	var what := "all"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("film="):
			what = a.substr(5)
		elif a.begins_with("stills="):
			every = float(a.substr(7))
		elif a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("skip="):
			skip = maxi(1, int(a.substr(5)))
		elif a.begins_with("res="):
			var wh := a.substr(4).split("x")
			res = Vector2i(int(wh[0]), int(wh[1]))
		elif a == "light=1":
			light = true
	timeline = JSON.parse_string(FileAccess.get_file_as_string("res://tools/trailer/timeline.json"))
	# A fresh world every time, and nobody's own settings or saves
	Game.world_slot = "trailer"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://wasteland/world_trailer.dat" + suffix))
	Game.new_world_seed = int(timeline.seed)
	_settings()
	# Nothing is drawn while the world is raised and the stages are set (main.gd looks at this once its loading
	# screen is up). It needs --fixed-fps, and a shot is drawn for a while before it rolls, for what builds up
	# over drawn frames.
	OS.set_environment("NODRAW", "1")
	_run.call_deferred(what)


func _settings() -> void:
	Game.quality = 2
	Game.fov = 78.0
	Game.sensitivity = 0.0022
	Game.subtitles = false
	Game.speech_text = false
	Game.guide = false
	Game.spoken_voices = true
	Game.voice_lines = true
	Game.head_bob = true
	Game.sim_shots = true
	Game.ear_ringing = true
	Game.ear_tone = true
	Game.audio_profile = 0
	Game.embers_on = false
	Game.auto_loot = false
	Game.volume = 0.9
	for k in Game.bus_vol:
		Game.bus_vol[k] = 1.0
	Game.bus_vol["Music"] = 0.0      # the trailer has its own
	Game.bus_vol["Interface"] = 0.0
	Game.apply_volume()
	if light:
		Game.quality = 0
	if res != Vector2i.ZERO:
		# The film's size is the project's own window size, which film.py overrides; the words on it keep their share of it
		get_window().content_scale_factor = res.x / 1600.0
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if light else Viewport.MSAA_4X
	Engine.max_fps = 0


func _run(what: String) -> void:
	while not is_instance_valid(Game.main.level) or Game.main.level.get("ready_world") != true or Game.main.level.get("player") == null:
		await get_tree().process_frame
	w = Game.main.level
	p = w.player
	while Game.main._busy:
		await get_tree().process_frame
	say("world ready, seed %d" % w.world_seed)
	shots = Shots.new()
	shots.d = self
	shots.w = w
	shots.p = p
	if what == "map":
		shots.map()
		get_tree().quit()
		return
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	hand = Hand.new(p, 77)
	rail = Camera3D.new()
	rail.far = 3000.0
	rail.near = 0.1
	w.add_child(rail)
	_dress("machine_gun", "shotgun")
	await wait(1.0)
	if what == "live":
		await _live()
		get_tree().quit()
		return
	var names: Array = []
	if what == "all":
		for s in timeline.shots:
			names.append(str(s.id))
	else:
		names = Array(what.split(","))
	for n in names:
		await _shoot(n)
	_write_marks(true)
	say("done")
	# (straight out: no save of this world is wanted)
	get_tree().quit()


## The pilgrim's arms for the whole film, and the electronic earmuffs in the pack.
func _dress(long: String, other: String, ears := true) -> void:
	var a: Dictionary = w.arms
	for g in ArmsDB.GUNS:
		if not g in a.owned:
			a.owned.append(g)
	a.primary = long
	a.primary2 = other
	a.secondary = "pistol"
	a.mounts = {"machine_gun": ["red_dot", "foregrip", "gun_light"], "shotgun": ["red_dot", "gun_light"], "sniper": ["scope"], "rocket": [], "pistol": []}   # (Stefan: a red dot on the shotgun and the machine gun, and nothing suppressed)
	if ears:
		a.wear["ears"] = "electronic_earmuffs"
	else:
		a.wear.erase("ears")
		w.inv.add("electronic_earmuffs", 1)
	a.ears_last = "electronic_earmuffs"
	for i in ["shells", "rounds", "rifle", "rockets", "beacon_oil"]:
		if w.inv.count(i) < 20:
			w.inv.add(i, 120 if not i in ["beacon_oil", "rockets"] else 4)
	w.rearm()
	p.weapon.light_on = false


## Films what order.json asks for, each time its number goes up, until it asks for nothing ("quit").
func _live() -> void:
	var last := -1
	var path := out.path_join("order.json")
	say("live")
	while true:
		await get_tree().create_timer(0.3, true, false, true).timeout
		var o = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if not o is Dictionary or int(o.get("n", -1)) <= last:
			OS.delay_msec(100)
			continue
		last = int(o.n)
		if o.has("quit"):
			return
		timeline = JSON.parse_string(FileAccess.get_file_as_string("res://tools/trailer/timeline.json"))
		every = float(o.get("stills", 1.0))
		shots = _fresh("res://tools/trailer/shots.gd").new()
		shots.d = self
		shots.w = w
		shots.p = p
		hand = _fresh("res://tools/trailer/hand.gd").new(p, 77)
		if o.has("peek"):
			await shots.peek(o.peek)
		for n in o.get("shots", []):
			await _shoot(n)
		say("order %d done" % last)


func _fresh(path: String) -> GDScript:
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string(path)
	g.reload()
	return g


## A name that floats and turns to the eye is made too small to draw (on a graphics card it is drawn even on no layer).
func untag(l) -> void:
	if is_instance_valid(l) and (l as Label3D).billboard != BaseMaterial3D.BILLBOARD_DISABLED:
		l.layers = 0
		l.pixel_size = 0.000001


func say(t: String) -> void:
	print("FILM ", t)
	if out == "":
		return
	var path := out.path_join("film.log")
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line("%s  %s" % [Time.get_time_string_from_system(), t])


func wait(s: float) -> void:
	var n := int(ceilf(s * 60.0))
	for i in n:
		await get_tree().physics_frame


# ------------------------------------------------------------------ a shot

func _shoot(id: String) -> void:
	var ln := 4.0
	for s in timeline.shots:
		if str(s.id) == id:
			ln = float(s.len)
	if not shots.has_method(id):
		say("no such shot: " + id)
		return
	_clear_stage()
	seed(hash(id))                      # the same chances each time it is filmed
	hand.rng.seed = hash(id)
	_name = id
	_log = []
	_beats = []
	var set_it = await shots.call(id, ln)     # sets the stage and gives back {beats, settle, rail, hud}
	_beats = set_it.get("beats", [])
	_beats.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	_hud(bool(set_it.get("hud", false)))
	_title_from = float(set_it.get("title", -1.0))
	_rail = set_it.get("rail", {})
	if not _rail.is_empty():
		_rail_to(-HANDLE)
		rail.current = true
	else:
		p.cam.current = true
	# The ground, the town's folk, the haze and the light come to rest before the film rolls
	await wait(float(set_it.get("settle", 3.0)))
	p.weapon.shells = int(set_it.get("shells", p.weapon.capacity()))      # (the shot before may have left it empty)
	# Drawn in full for a moment: the sky's light on things follows the sky over some frames
	_warming = true
	await wait(0.25 if light or every > 0.0 else 1.0)
	_warming = false
	_draw = every <= 0.0
	if set_it.has("ready"):
		set_it.ready.call()
	_t = -HANDLE
	_len = ln
	_still_due = 0.0
	_still_n = 0
	_rolling = true
	_frame0 = Engine.get_process_frames()
	_write_marks(false)
	say("roll %s at frame %d" % [id, _frame0])
	while _t < _len + HANDLE:
		await get_tree().physics_frame
	_rolling = false
	_draw = false
	RenderingServer.render_loop_enabled = false
	marks.append({"id": id, "from": _frame0, "to": Engine.get_process_frames(), "handle": HANDLE, "len": _len, "log": _log})
	_write_marks(false)
	hand.let_go()
	_fight = null
	_dodge = {}
	shots.strike()


func _write_marks(done: bool) -> void:
	if out == "":
		return
	var f := FileAccess.open(out.path_join("marks.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"done": done, "rolling": _frame0 if _rolling else -1, "frames": Engine.get_process_frames(), "shots": marks}, " "))
	f.close()


func _clear_stage() -> void:
	for e in w.enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	w.enemies.clear()
	p.health = p.max_health
	for id in w.satchels.keys():     # what the last shot's foes dropped
		w._w_satchel_gone(id)
	w.wounds.clear()
	p.crouched = false
	p.velocity = Vector3.ZERO
	w.food = 100.0
	w.rest = 100.0


func _hud(on: bool) -> void:
	var h = Game.main.hud
	h.visible = true
	h.root.visible = on
	# The glass of a scope is drawn on the HUD, and is no part of it: it stays when the rest is hidden
	if h.scope_view.get_parent() == h.root:
		h.scope_view.reparent(h, false)
		h.move_child(h.scope_view, 0)
	h.reset_fx()
	h.overlay.visible = true
	h.fade.color.a = 0.0


## Nothing on a real mouse or keyboard may touch the take.
func _input(_e: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _physics_process(dt: float) -> void:
	if p == null or not is_instance_valid(p) or hand == null:
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if god:
		p.max_health = 1000000.0      # a blow is felt, and never ends the take
		p.health = p.max_health
	w.food = 100.0
	w.rest = 100.0
	if not _rolling:
		return
	_t += dt
	while not _beats.is_empty() and float(_beats[0][0]) <= _t:
		var b: Array = _beats.pop_front()
		_log.append([snappedf(_t, 0.01), str(b[1])])
		_do(b)
	if _fight != null:
		_fight_tick(dt)
	if not _dodge.is_empty():
		_dodge_tick(dt)
	hand.tick(dt)
	if not _rail.is_empty():
		_rail_to(_t)


## The name over the last shot: it comes up with the last of the song, and stays when the picture goes dark.
func _title(t: float) -> void:
	if t < 0.0:
		if title_box:
			title_box.visible = false
		return
	if title_box == null:
		title_box = CanvasLayer.new()
		title_box.layer = 100
		add_child(title_box)
		var dark := ColorRect.new()
		dark.name = "Dark"
		dark.color = Color.BLACK
		dark.set_anchors_preset(Control.PRESET_FULL_RECT)
		title_box.add_child(dark)
		var l := Label.new()
		l.name = "Name"
		l.text = "BRELM"
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var f := FontVariation.new()
		f.base_font = Game.main.hud.title_font
		f.spacing_glyph = 34
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", 150)
		l.add_theme_color_override("font_color", Color(0.97, 0.92, 0.82))
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_outline_size", 18)
		title_box.add_child(l)
	title_box.visible = true
	title_box.get_node("Name").modulate.a = smoothstep(0.35, 1.3, t)
	title_box.get_node("Dark").modulate.a = smoothstep(3.6, 4.6, t)


func _process(dt: float) -> void:
	Game.film_ms += dt * 1000.0
	_title(_t - _title_from if _rolling and _title_from >= 0.0 else -1.0)
	if _warming:
		RenderingServer.render_loop_enabled = true
	elif every > 0.0:
		if _rolling:
			_still()
	elif _name != "":
		RenderingServer.render_loop_enabled = _draw and Engine.get_process_frames() % skip == 0


func _still() -> void:
	# The engine draws only the frames a picture is wanted from (and a few before, for what builds up over frames)
	var due := _still_due - _t
	RenderingServer.render_loop_enabled = due < 0.03
	if _t >= _still_due:
		_still_due += every
		if _t < _len + 0.02:
			var img := get_viewport().get_texture().get_image()
			img.save_jpg(out.path_join("%s_%02d.jpg" % [_name, _still_n]), 0.88)
			_log.append([snappedf(_t, 0.01), "still yaw=%.3f pitch=%.3f pos=%s gun=%s %d up=%d" % [p.yaw, p.pitch, p.global_position.snapped(Vector3.ONE * 0.1),
				p.weapon.gun(), p.weapon.shells, shots.foes.filter(func(e): return _up(e)).size()]])
			_still_n += 1


# ------------------------------------------------------------------ the beats

## [time, what, ...]: see shots.gd for how they read.
func _do(b: Array) -> void:
	match str(b[1]):
		"look":       # a place, a thing or a Callable; then how unhurried, how near, how far the gaze strays
			var at = b[2]
			hand.look(_eye_on(at), b[3] if b.size() > 3 else 1.0, b[4] if b.size() > 4 else 0.03, b[5] if b.size() > 5 else 0.0)
		"ahead":      # eyes on the way
			hand.look(func(): return hand.ahead(), b[2] if b.size() > 2 else 1.4, 0.05, 0.03)
		"walk":
			hand.walk(b[2], b.size() > 3 and bool(b[3]))
		"stop":
			hand.stop()
		"down":
			hand.press(b[2], true)
		"up":
			hand.press(b[2], false)
		"tap":
			hand.tap(b[2])
		"draw":
			p.weapon.draw_named(b[2])
		"do":
			(b[2] as Callable).call()
		"fight":      # foes in the order they are to be shot: {foes, rounds, aim, gap}
			_fight = {"foes": b[2].foes, "i": 0, "n": 0, "rest": 0.0, "rounds": int(b[2].get("rounds", 3)), "aim": bool(b[2].get("aim", true)),
				"gap": float(b[2].get("gap", 0.25)), "near": float(b[2].get("near", 0.016)), "held": 0.0, "on": null,
				"pace": float(b[2].get("pace", 1.0)), "steady": bool(b[2].get("steady", false)), "spot": {}, "loose": 1.0, "dwell": 0.0, "burst": 1}
			_fight.foes = (b[2].foes as Array).duplicate()
		"dodge":      # the feet look after themselves from here on; {side: which way first, rolls: whether to roll}
			var o: Dictionary = b[2] if b.size() > 2 else {}
			_dodge = {"t": 0.0, "side": -float(o.get("side", 1)), "roll": 0.0, "rolls": bool(o.get("rolls", true))}
		"ceasefire":
			_fight = null
			hand.press("fire", false)
			hand.press("aim", false)
		_:
			say("no such beat: %s" % b[1])


func _eye_on(at) -> Callable:
	if at is Callable:
		return at
	if at is Vector3:
		return func(): return at
	return func(): return (at as Node3D).global_position + Vector3(0, 1.3, 0) if is_instance_valid(at) else null


## Where a person aims on a foe this time. Nobody puts every round through the middle of the chest: the sights
## come up on whatever is nearest or biggest, so it is the chest, the belly, a shoulder, the hips or the head,
## and a little beside it. {up: along the back from hips (0) to neck (1), side and lift: metres}
func _spot() -> Dictionary:
	var r: RandomNumberGenerator = hand.rng
	var at: Array = [[0.62, 0.0], [0.3, 0.0], [0.85, 0.17], [0.85, -0.17], [0.05, 0.08], [1.3, 0.0]][r.rand_weighted(PackedFloat32Array([0.28, 0.22, 0.15, 0.15, 0.1, 0.1]))]
	return {"up": float(at[0]) + r.randfn(0.0, 0.1), "side": float(at[1]) + r.randfn(0.0, 0.06)}


## That place on the foe as it is drawn just now.
func _place(e, spot: Dictionary) -> Vector3:
	var size := float(e.spec.get("size", 1.0))
	var right: Vector3 = p.cam.global_transform.basis.x * float(spot.side) * size
	var fr := Anatomy.frame_of(e)
	if fr.has("hips") and fr.has("neck"):
		return (fr.hips as Vector3).lerp(fr.neck as Vector3, float(spot.up)) + right
	return e.global_position + Vector3(0, (0.7 + 0.6 * float(spot.up)) * size, 0) + right


func _up(e) -> bool:
	return is_instance_valid(e) and e.is_alive() and not (e.has_method("is_down") and e.is_down())


## One foe after another, as a person does it: see it, get onto it, sights up, fire once it looks near enough (and
## it is not always), a breath, a look at whether it fell, the next. The place aimed at changes from burst to burst.
func _fight_tick(dt: float) -> void:
	var f: Dictionary = _fight
	var wpn = p.weapon
	var r: RandomNumberGenerator = hand.rng
	f.rest = float(f.rest) - dt
	while int(f.i) < f.foes.size() and not _up(_foe(f)):
		f.i = int(f.i) + 1
		f.n = 0
		if f.on != null:
			f.rest = r.randf_range(0.18, 0.42) * float(f.pace)     # seeing it fall
		f.on = null
		hand.press("fire", false)
	if int(f.i) >= f.foes.size():
		_fight = null              # (the sights stay up: nobody lowers them the moment the last one falls)
		hand.press("fire", false)
		return
	var e = _foe(f)
	# Whatever has got within arm's reach comes first, whoever was next
	if not hand._keys.get("fire", false):
		for k in range(int(f.i) + 1, f.foes.size()):
			var o = f.foes[k]
			if _up(o) and p.global_position.distance_to(o.global_position) < minf(4.0, p.global_position.distance_to(e.global_position) - 2.0):
				f.foes[k] = e
				f.foes[int(f.i)] = o
				e = o
				break
	if f.on != e:
		if f.on != null or int(f.i) > 0:
			f.rest = maxf(float(f.rest), r.randf_range(0.1, 0.26) * float(f.pace))     # the eye finds it before the hand does
		f.on = e
		_aim_at(f, e)
	hand.press("aim", bool(f.aim) and not wpn._reloading)
	var auto: bool = not wpn.spec().mode in ["semi", "bolt", "pump"] and wpn.fire_mode() != "semi"
	if hand._keys.get("fire", false):
		f.held = float(f.held) + dt
		if not auto or int(f.n) + int(f.shells0) - wpn.shells >= int(f.burst):
			if auto or float(f.held) > 0.06:
				hand.press("fire", false)
				f.rest = float(f.gap) * r.randf_range(0.7, 1.7)
				_aim_at(f, e)
		return
	if float(f.rest) > 0.0 or wpn._reloading or wpn._cool > 0.0 or wpn._switch > 0.0:
		return
	var to: Vector3 = _place(e, f.spot) - p.cam.global_position
	var off: float = (-p.cam.global_transform.basis.z).angle_to(to.normalized())
	# As near as it looks to need at this distance, by how hurried this shot is, and the longer it takes the less it waits
	f.wait = float(f.wait) + dt
	var hurry: float = 1.0 if bool(f.steady) else 1.0 + clampf(float(f.wait) - 0.3, 0.0, 0.6) * 1.6
	if off < hurry * (maxf(0.2 / maxf(to.length(), 1.0), 0.004) + float(f.near) * 0.3) * float(f.loose) and (not bool(f.aim) or wpn._aim > 0.85):
		f.dwell = float(f.dwell) - dt
		if float(f.dwell) > 0.0:
			return
		f.shells0 = wpn.shells
		f.n = 0
		f.held = 0.0
		f.burst = maxi(1, roundi(float(f.rounds) * r.randf_range(0.6, 1.5)))
		hand.press("fire", true)


## A new place on a foe to aim at, and how careful this shot is.
func _aim_at(f: Dictionary, e) -> void:
	var r: RandomNumberGenerator = hand.rng
	var spot := _spot()
	f.spot = spot
	f.loose = r.randf_range(0.7, 1.3) if r.randf() > 0.25 else r.randf_range(1.6, 2.6)     # (one in four is let off too soon)
	f.dwell = r.randf_range(0.02, 0.16) * float(f.pace)
	f.wait = 0.0
	var turn: float = 0.9 * r.randf_range(0.85, 1.25) * float(f.pace)
	hand.look(func(): return _place(e, spot) if is_instance_valid(e) else null, turn, maxf(float(f.near) * 0.8, 0.012 if bool(f.steady) else 0.02), 0.0 if bool(f.steady) else 0.012)
	if bool(f.steady):             # (a long shot is taken with care: high on the chest)
		hand.fine = float(f.near) * 0.6
		f.spot.up = 0.7
		f.spot.side = 0.0
		f.loose = 1.0


## The feet in a fight. Nobody stands still with something coming at them: a few steps to one side and then the
## other, back when it is near, a roll away when it is nearly on them, and now and then a moment's stand to shoot.
func _dodge_tick(dt: float) -> void:
	var r: RandomNumberGenerator = hand.rng
	var near := INF
	var at := Vector3.ZERO
	for e in shots.foes:
		if _up(e) and p.global_position.distance_to(e.global_position) < near:
			near = p.global_position.distance_to(e.global_position)
			at = e.global_position
	_dodge.t = float(_dodge.t) - dt
	_dodge.roll = float(_dodge.roll) - dt
	hand.press("dash", false)
	if near < 2.7 and float(_dodge.roll) <= 0.0 and bool(_dodge.rolls) and p.is_on_floor() and not p.weapon._switch > 0.0:
		_dodge.roll = r.randf_range(2.4, 3.4)
		_go(-float(_dodge.side), -1.0, 0.5)
		hand.press("dash", true)
		return
	if float(_dodge.t) > 0.0:
		return
	if r.randf() < 0.7:
		_dodge.side = -float(_dodge.side)
	var side := float(_dodge.side)
	if near < 6.0:
		_go(side if r.randf() < 0.8 else 0.0, -1.0, r.randf_range(0.45, 0.9))
	elif near < 15.0:
		_go(side, -1.0 if r.randf() < 0.25 else 0.0, r.randf_range(0.5, 1.0))
	elif r.randf() < 0.3:
		_go(0.0, 0.0, r.randf_range(0.25, 0.5))
	else:
		_go(side, 1.0 if r.randf() < 0.25 else 0.0, r.randf_range(0.5, 1.1))


## Steps that way for so long, or, if that leads into a tree's boughs, whichever other way keeps clear of them.
func _go(side: float, ahead: float, secs: float) -> void:
	_dodge.t = secs
	for k in [Vector2(side, ahead), Vector2(-side, ahead), Vector2(side, 0), Vector2(-side, 0), Vector2(side, 1), Vector2(-side, 1)]:
		if _room(k, secs):
			if k.x != 0.0:
				_dodge.side = signf(k.x)
			hand.keys = k
			return
	hand.keys = Vector2.ZERO


func _room(k: Vector2, secs: float) -> bool:
	if k == Vector2.ZERO:
		return true
	var b: Basis = p.cam.global_transform.basis
	var way: Vector3 = b.x * k.x - b.z * k.y
	var here := Vector2(p.global_position.x, p.global_position.z)
	var there := here + Vector2(way.x, way.z).normalized() * (4.0 * secs + 0.5)
	for t in shots.trees:
		if t.distance_to(there) < 5.5 and t.distance_to(there) < t.distance_to(here):
			return false
	return true


func _foe(f: Dictionary):
	var e = f.foes[int(f.i)]
	return e.call() if e is Callable else e


# ------------------------------------------------------------------ the rail

## {path: [points], look: [points] or a Callable, fov, ease, shake}: a smooth way through the points, a little alive.
func _rail_to(t: float) -> void:
	var k := clampf((t + HANDLE) / (_len + HANDLE * 2.0 if _len > 0.0 else 5.0), 0.0, 1.0)
	if str(_rail.get("ease", "")) == "out":
		k = 1.0 - pow(1.0 - k, 2.0)
	var at := _along(_rail.path, k)
	var to: Vector3 = _rail.look.call(k) if _rail.look is Callable else _along(_rail.look, k)
	rail.global_position = at
	rail.look_at(to, Vector3.UP)
	rail.fov = float(_rail.get("fov", 60.0))
	var s := float(_rail.get("shake", 0.25))
	# The slow lift and drift of something flown by hand
	rail.rotation += Vector3(sin(t * 0.9 + 1.0) * 0.5 + sin(t * 2.3) * 0.2, sin(t * 0.7) * 0.6 + sin(t * 1.9 + 2.0) * 0.2, sin(t * 0.6 + 0.5) * 0.5) * 0.006 * s


static func _along(pts: Array, k: float) -> Vector3:
	if pts.size() == 1:
		return pts[0]
	var f := k * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	var a: Vector3 = pts[maxi(i - 1, 0)]
	var b: Vector3 = pts[i]
	var c: Vector3 = pts[i + 1]
	var e: Vector3 = pts[mini(i + 2, pts.size() - 1)]
	return b.cubic_interpolate(c, a, e, f - i)
