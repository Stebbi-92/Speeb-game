class_name WTownPeople
extends RefCounted
## The people of a town: its named people at their spots (and how they turn to whoever speaks with them), the
## folk who walk its streets (WTownsfolk), and what the inn gives (a meal, its talk, a bed). Moved out of
## world/wasteland.gd as it was (overhaul Phase 2 groundwork): nothing here plays any differently. A day for
## each of them (where they are by the hour) is to live here.

var w: Wasteland
var _rumoured := {}           ## ruins already told of at an inn, this session


func _init(world: Wasteland) -> void:
	w = world


## The named people of a town, each at their own spot, turned to its fire.
func place_named(k: String, c: Vector3) -> void:
	for pid in WPlaces.PEOPLE:
		var pd: Dictionary = WPlaces.PEOPLE[pid]
		if pd.at != k:
			continue
		var p := c + Vector3(pd.off.x, 0, pd.off.y)
		p.y = w.terrain.height_at(p.x, p.z)
		_person(pid, p, w.yaw_to(p, c))


## The folk who live in a town, about their day: three at a far town or a shore town, five at the rest.
## c: the town's middle; r: its inner ward (Wasteland.ward_r).
func place_folk(k: String, c: Vector3, r: float) -> void:
	var s: Dictionary = WPlaces.SETTLEMENTS[k]
	for i in (3 if s.get("far", false) or s.has("shore") else 5):
		var f := WTownsfolk.new().setup(w, c, r * 0.6, hash(k) + i * 101)
		w.add_child(f)
		var a := i * TAU / 5.0 + 0.4
		f.global_position = c + Vector3(cos(a), 0, sin(a)) * r * 0.35
		f.global_position.y = w.terrain.height_at(f.global_position.x, f.global_position.z)


## A hot meal from the inn's pot, for salt.
func inn_meal() -> void:
	if w.inv.count("salt") < 6:
		w.hud.notify("A hot meal costs 6 salt.")
		return
	var id: String = WTownBuild.INN_MEALS[randi() % WTownBuild.INN_MEALS.size()]
	if w.inv.add(id, 1) > 0:
		w.hud.notify("Your pack is full.")
		return
	w.inv.take("salt", 6)
	w.sfx("drink", -6)
	w.hud.notify("You buy %s. Eat it while it is hot." % String(Items.info(id).name).to_lower())


## What people say over their cups: where a ruin lies that you have not found, marked on your map.
func inn_talk(k: String) -> void:
	_inn_talk_one(k)
	if w.night:
		_inn_talk_one(k)   # the talk is better after dark, over the second cup (0.41)


func _inn_talk_one(k: String) -> void:
	var c := WPlaces.spos(k)
	var best = null
	var bd := INF
	for r in w.ruins:
		if w.known_ruins.has(r.id) or _rumoured.has(r.id):
			continue
		var d := Vector2(r.pos.x, r.pos.z).distance_to(c)
		if d < bd:
			bd = d
			best = r
	if best == null:
		w.hud.notify("The talk is of nothing you do not already know.")
		return
	_rumoured[best.id] = true
	w.known_ruins[best.id] = true
	var dir := WPlaces.dir_word(c, Vector2(best.pos.x, best.pos.z))
	w.hud.notify("They say %s lies about %d paces to the %s. It is marked on your map." % [best.name, int(bd / 10.0) * 10, dir])
	w.award("rumour")


var night_in_inn := false   ## this pilgrim took an inn's bed for the night (its rest lasts longer)


## A night in an inn's bed: the snuggest rest in the waste. You do not wake here if you fall.
func inn_bed(k := "") -> void:
	night_in_inn = w.night
	if k != "" and int(w.rep.get(k, 0)) >= WTownRoads.HONOUR_BED:
		w.hud.notify("\"No salt from you, %s. The bed is yours.\"" % w.town_roads.honour_title(k))
		w.ui.ask_rest("inn")
		return
	if w.inv.count("salt") < 4:
		w.hud.notify("A bed costs 4 salt.")
		return
	w.inv.take("salt", 4)
	w.ui.ask_rest("inn")


## A soul of the waste, who may be spoken with.
func _person(pid: String, p: Vector3, yaw: float) -> void:
	var pd: Dictionary = WPlaces.PEOPLE[pid]
	var f := w.figure(p, yaw, pd.robe)
	# The people of the waste are dressed each in their own way; the robed shape only keeps their place
	for c in f.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	var dressed := Figure.new().setup(Figure.townsman(pid.hash(), str(pd.at)))
	dressed.arms_forward = false
	f.add_child(dressed)
	var body: StaticBody3D = f.get_meta("body")
	body.collision_layer = 1 | 16
	w.personal_interactable(body, "Speak with %s" % pd.name, func(): w.ui.open_dialogue(pid))
	var lbl := w.label3d("%s\n%s" % [pd.name, pd.title], p + Vector3(0, 2.25, 0), 0.32, Color(0.92, 0.88, 0.78), 0.0, true)
	lbl.visibility_range_end = 18.0
	w.people[pid] = {"node": f, "pos": p, "fig": dressed, "yaw": yaw, "label": lbl}
	if str(pd.get("role", "")) == "smith":
		# The hammer and the forge, a little behind them (overhaul Phase 1: towns heard as they work)
		var sm := AudioStreamPlayer3D.new()
		var st = load("res://assets/audio/amb_smithy.ogg").duplicate()
		st.loop = true
		sm.stream = st
		sm.unit_size = 4.0
		sm.max_distance = 40.0
		sm.volume_db = -6.0
		sm.bus = "World"
		f.add_child(sm)
		sm.position = Vector3(0, 1.2, -2.0)
		w._smithies.append(sm)


## Someone speaking to the pilgrim turns to face them, and their mouth moves while the words come.
func speaker_says(pid: String, secs: float) -> void:
	var e: Dictionary = w.people.get(pid, {})
	if e.is_empty() or not is_instance_valid(e.node) or w.player == null:
		return
	var f: Node3D = e.node
	var to := w.player.global_position - f.global_position
	_turn(f, atan2(to.x, to.z))
	var fig: Figure = e.fig
	if is_instance_valid(fig):
		fig.talk_t = secs


## The voice of a talk-window person, in their head (WVoices), or null if they are not standing about.
func speaker_voice(pid: String) -> WVoices:
	var e: Dictionary = w.people.get(pid, {})
	if e.is_empty() or not is_instance_valid(e.node):
		return null
	var at: Node3D = e.fig if is_instance_valid(e.get("fig")) else e.node
	return WVoices.on(at, WVoices.of_person(pid), pid)


## When the talk ends they go back to how they stood, after a moment.
func speaker_done(pid: String) -> void:
	var e: Dictionary = w.people.get(pid, {})
	if e.is_empty() or not is_instance_valid(e.node):
		return
	if is_instance_valid(e.fig):
		e.fig.talk_t = 0.0
	_turn(e.node, float(e.yaw), 2.5)


func _turn(n: Node3D, yaw: float, wait := 0.0) -> void:
	if n.has_meta("turn"):
		var old: Tween = n.get_meta("turn")
		if old and old.is_valid():
			old.kill()
	var from := n.rotation.y
	var tw := n.create_tween()
	if wait > 0.0:
		tw.tween_interval(wait)
	tw.tween_method(func(t: float): n.rotation.y = lerp_angle(from, yaw, t), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	n.set_meta("turn", tw)
