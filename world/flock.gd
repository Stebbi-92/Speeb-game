class_name WFlock
extends Node3D
## Chickens at a coop. Each coop keeps its flock in its piece (as "flock"); the host ticks it (laying,
## hatching, growing, molting) and shares it, and every pilgrim draws the birds pecking round the coop.
## A side path, like smoking: nothing needs eggs or birds, and birds never die of neglect. Left unfed
## they only stop laying.

const MAX_BIRDS := 6
const NEST := 12          ## eggs the nest box holds
const ROAM := 8.0         ## how far birds wander from the coop by day
const LAY_H := 24.0       ## a fed hen lays about one egg a day
const GRAIN_H := 12.0     ## hours of feed one grain gives the whole flock
const TUBER_H := 6.0
const FEED_CAP := 48.0    ## a full trough lasts about two days
const SIT_N := 3          ## eggs a hen sits on at once
const HATCH_H := 48.0
const GROW_H := 72.0
const OLD_DAYS := 20      ## past this a bird lays half as much
const MOLT_H := 96.0      ## about one feather every four days a bird
const VIEW := 90.0
const COLD := ["frost", "snow", "glacier", "tundra"]        ## birds are only drawn this near

var w
var _looks := {}   ## pid -> {"key": String, "birds": [{node, s, to, wait}]}
var _mats := {}


func setup(lvl) -> WFlock:
	w = lvl
	name = "Flock"
	return self


static func empty() -> Dictionary:
	return {"birds": [], "fed": 0.0, "eggs": 0, "k": 0.0, "mk": 0.0, "t": -1.0, "sit": [], "feathers": 0, "next": 1}


func of(pid: int) -> Dictionary:
	var pc: Dictionary = w.pieces.get(pid, {})
	if pc.is_empty() or pc.kind != "coop":
		return {}
	if not pc.get("flock") is Dictionary or pc.flock.is_empty():
		pc["flock"] = empty()
	return pc.flock


static func count(f: Dictionary, s: String) -> int:
	return f.get("birds", []).filter(func(b): return b.s == s).size()


func hungry(f: Dictionary) -> bool:
	return float(f.get("fed", 0.0)) <= w.world_hours()


## Hours of feed left in the trough.
func feed_left(f: Dictionary) -> float:
	return maxf(0.0, float(f.get("fed", 0.0)) - w.world_hours())


## How many grain (then tubers) it takes to fill the trough, as [grain, tuber], from what the pilgrim has.
func fill_need(f: Dictionary, grain_have: int, tuber_have: int) -> Array:
	var room := FEED_CAP - feed_left(f)
	var g := mini(grain_have, floori(room / GRAIN_H))
	room -= g * GRAIN_H
	var t := mini(tuber_have, floori(room / TUBER_H))
	return [g, t]


func age_days(b: Dictionary) -> float:
	return (w.world_hours() - float(b.born)) / 24.0


# ------------------------------------------------------------------ the host's keeping

## (host) Moves every flock on to now. Called every few seconds.
func tick() -> void:
	if not Net.authority():
		return
	var now: float = w.world_hours()
	for pid in w.pieces:
		if w.pieces[pid].kind != "coop":
			continue
		var f := of(pid)
		if float(f.t) < 0.0:
			f.t = now
			continue
		var dt := now - float(f.t)
		if dt < 0.05:
			continue
		var was := _key(f)
		var fed_h := clampf(float(f.fed) - float(f.t), 0.0, dt)
		var lay := 0.0
		for b in f.birds:
			if b.s == "hen":
				lay += (0.5 if age_days(b) > OLD_DAYS else 1.0) * lay_mult(pid)
		f.k = float(f.k) + lay * fed_h / LAY_H
		var n := floori(f.k)
		f.k = float(f.k) - n
		f.eggs = mini(NEST, int(f.eggs) + n)
		# Molted feathers turn up in the box now and then
		f.mk = float(f.mk) + f.birds.filter(func(b): return b.s != "chick").size() * dt / MOLT_H
		var fn := floori(f.mk)
		f.mk = float(f.mk) - fn
		f.feathers = mini(NEST, int(f.feathers) + fn)
		# Eggs a hen sat on hatch; chicks grow up
		var still: Array = []
		for s in f.sit:
			if now - float(s) >= HATCH_H and f.birds.size() < MAX_BIRDS:
				f.birds.append({"id": int(f.next), "s": "chick", "born": now})
				f.next = int(f.next) + 1
			else:
				still.append(s)
		f.sit = still
		for b in f.birds:
			if b.s == "chick" and now - float(b.born) >= GROW_H:
				b.s = "hen" if randf() < 0.7 else "rooster"
		f.t = now
		if _key(f) != was:
			w.shared("_w_flock", [pid, f.duplicate(true)])


## Laying, by the weather and the land: cold lands and rain slow it, a roof over the coop keeps it.
func lay_mult(pid: int) -> float:
	var pc: Dictionary = w.pieces[pid]
	var m := 1.0
	if w.weather != null and w.weather._roofed(pc.pos + Vector3(0, 1.6, 0)):
		return m
	if str(w.land_at(pc.pos)) in COLD:
		m *= 0.75
	if w.weather != null and w.weather.kind == "rain" and float(w.weather.k) > 0.5:
		m *= 0.8
	return m


static func _key(f: Dictionary) -> String:
	return "%d|%d|%d|%s" % [int(f.eggs), int(f.feathers), f.sit.size(), ",".join(f.birds.map(func(b): return "%d%s" % [int(b.id), b.s]))]


## (host) A pilgrim at the coop: let a bird loose, fill the trough, take eggs, set a hen sitting, crate a
## bird again or butcher one.
func rq(by: int, pid: int, act: String, arg) -> void:
	if not Net.authority():
		return
	var f := of(pid)
	var now: float = w.world_hours()
	if f.is_empty():
		match act:   # the coop is gone: give back what was handed over
			"loose":
				Net.call_peer(by, "_w_give", [[[str(arg), 1]]])
			"feed":
				Net.call_peer(by, "_w_give", [[["grain", int(arg[0])], ["tuber", int(arg[1])]]])
		return
	match act:
		"loose":
			if f.birds.size() >= MAX_BIRDS or not str(arg) in ["crate_hen", "crate_rooster"]:
				Net.call_peer(by, "_w_give", [[[str(arg), 1]]])
				return
			f.birds.append({"id": int(f.next), "s": "rooster" if arg == "crate_rooster" else "hen", "born": now - 24.0 * 4.0})
			f.next = int(f.next) + 1
			if float(f.t) < 0.0:
				f.t = now
		"feed":
			f.fed = minf(maxf(float(f.fed), now) + int(arg[0]) * GRAIN_H + int(arg[1]) * TUBER_H, now + FEED_CAP)
			if float(f.t) < 0.0:
				f.t = now
		"eggs":
			var give := []
			if int(f.eggs) > 0:
				give.append(["egg", int(f.eggs)])
			if int(f.feathers) > 0:
				give.append(["feather", int(f.feathers)])
			if give.is_empty():
				return
			if int(f.eggs) > 0 and w.get("quests"):
				w.quests.home_did("eggs", int(f.eggs))   # (the home tales: eggs taken from the nest box)
			f.eggs = 0
			f.feathers = 0
			Net.call_peer(by, "_w_give", [give])
		"sit":
			if count(f, "rooster") == 0 or count(f, "hen") == 0 or int(f.eggs) <= 0 or f.sit.size() >= SIT_N:
				return
			f.eggs = int(f.eggs) - 1
			f.sit.append(now)
			if w.get("quests"):
				w.quests.home_did("sit")
		"crate", "butcher":
			var at := -1
			for i in f.birds.size():
				if int(f.birds[i].id) == int(arg):
					at = i
			if at < 0:
				return
			var b: Dictionary = f.birds[at]
			if act == "crate" and b.s == "chick":
				return
			f.birds.remove_at(at)
			if act == "crate":
				Net.call_peer(by, "_w_give", [[["crate_rooster" if b.s == "rooster" else "crate_hen", 1]]])
			else:
				Net.call_peer(by, "_w_give", [[["raw_meat", 1 if b.s == "chick" else 2], ["feather", 1 if b.s == "chick" else 3]]])
	w.shared("_w_flock", [pid, f.duplicate(true)])


## (everyone) The flock as the host keeps it.
func set_flock(pid: int, f: Dictionary) -> void:
	if not w.pieces.has(pid):
		return
	w.pieces[pid]["flock"] = f
	if is_instance_valid(w.ui):
		w.ui.planter_changed(pid)
	w.autosave_soon(10.0)


## Takes up to n of a coop's birds (a raid, or a scavenger at dusk). Returns how many went.
func take(pid: int, n: int) -> int:
	var f := of(pid)
	if f.is_empty() or n <= 0:
		return 0
	var went := 0
	while went < n and not f.birds.is_empty():
		f.birds.remove_at(randi() % f.birds.size())
		went += 1
	if went > 0:
		w.shared("_w_flock", [pid, f.duplicate(true)])
	return went


# ------------------------------------------------------------------ the birds, drawn

## Whether the flock is out: by day and dry. At night and in rain they keep in the coop.
func out_now() -> bool:
	var c: float = w.clock
	if c < 6.0 or c > 20.0:
		return false
	return not (w.weather != null and w.weather.kind == "rain" and float(w.weather.k) > 0.5)


func _process(delta: float) -> void:
	if w == null or not is_instance_valid(w.player):
		return
	var me: Vector3 = w.player.global_position
	var out := out_now()
	var seen := {}
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind != "coop" or (pc.pos as Vector3).distance_to(me) > VIEW:
			continue
		seen[pid] = true
		var f: Dictionary = pc.get("flock", {})
		var key := _key(f) if not f.is_empty() else ""
		if not _looks.has(pid) or _looks[pid].key != key:
			_build(pid, pc, f, key)
		for b in _looks[pid].birds:
			_walk(b, pc.pos, delta, out)
	# A few birds peck about every town: scenery, nothing to take
	for k in WPlaces.SETTLEMENTS:
		var c: Vector2 = WPlaces.spos(k)
		if c == Vector2.ZERO:
			continue
		var r: float = float(WPlaces.SETTLEMENTS[k].get("radius", 30.0))
		var home := Vector3(c.x + r * 0.45, 0, c.y + r * 0.3)
		if home.distance_to(Vector3(me.x, 0, me.z)) > VIEW:
			continue
		var tk: String = "t:" + str(k)
		seen[tk] = true
		if not _looks.has(tk):
			var tf := {"birds": []}
			for i in 4:
				tf.birds.append({"id": str(k).hash() + i, "s": "rooster" if i == 0 else "hen"})
			home.y = w.terrain.height_at(home.x, home.z) if w.terrain else me.y
			_build(tk, {"pos": home}, tf, "town")
		for b in _looks[tk].birds:
			_walk(b, _looks[tk].home, delta, out, 5.0)
	for pid in _looks.keys():
		if not seen.has(pid):
			_drop(pid)


func _drop(pid) -> void:
	for b in _looks[pid].birds:
		if is_instance_valid(b.node):
			b.node.queue_free()
	_looks.erase(pid)


func _build(pid, pc: Dictionary, f: Dictionary, key: String) -> void:
	if _looks.has(pid):
		_drop(pid)
	var birds: Array = []
	for b in f.get("birds", []):
		var n := make_bird(str(b.s), int(b.id))
		add_child(n)
		var start: Vector3 = pc.pos + Vector3(randf_range(-2, 2), 0, randf_range(1.5, 3))
		n.global_position = start
		birds.append({"node": n, "s": b.s, "to": start, "wait": randf_range(0.0, 2.0)})
	_looks[pid] = {"key": key, "birds": birds, "home": pc.pos}


func _walk(b: Dictionary, home: Vector3, delta: float, out: bool, roam := ROAM) -> void:
	var n: Node3D = b.node
	n.visible = out
	if not out:
		n.global_position = home
		return
	b.wait = float(b.wait) - delta
	var p := n.global_position
	var to: Vector3 = b.to
	var flat := Vector3(to.x - p.x, 0, to.z - p.z)
	if flat.length() < 0.15:
		if b.wait <= 0.0:
			var a := randf() * TAU
			var r := randf_range(1.5, roam)
			b.to = home + Vector3(cos(a) * r, 0, sin(a) * r)
			b.wait = randf_range(1.0, 4.0)
		# Pecking while it waits
		n.get_child(0).rotation.x = -0.6 if fmod(Time.get_ticks_msec() * 0.004 + float(n.get_instance_id() % 7), 2.0) < 0.5 else 0.0
	else:
		var step := minf(flat.length(), (1.2 if b.s == "chick" else 0.9) * delta)
		p += flat.normalized() * step
		n.rotation.y = atan2(flat.x, flat.z)
		n.get_child(0).rotation.x = 0.0
	if w.terrain:
		p.y = w.terrain.height_at(p.x, p.z)
	n.global_position = p


func _mat(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		_mats[k] = m
	return _mats[k]


func _ball(parent: Node3D, r: float, scale: Vector3, at: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	mi.mesh = sm
	mi.scale = scale
	mi.position = at
	mi.material_override = _mat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _block(parent: Node3D, size: Vector3, at: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = at
	mi.rotation = rot
	mi.material_override = _mat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A bird drawn in code: a round body, a head that pecks, a beak, a comb, and a tail (a rooster's is tall
## and dark). Hens come in a few colours, chosen by their number.
func make_bird(s: String, id: int) -> Node3D:
	var root := Node3D.new()
	var head := Node3D.new()   # child 0: bobs down to peck
	root.add_child(head)
	var chick := s == "chick"
	var k := 0.5 if chick else 1.0
	var hens := [Color(0.62, 0.42, 0.24), Color(0.9, 0.87, 0.8), Color(0.3, 0.24, 0.2), Color(0.72, 0.58, 0.38)]
	var body_c: Color = Color(0.95, 0.85, 0.4) if chick else (Color(0.55, 0.3, 0.16) if s == "rooster" else hens[id % hens.size()])
	_ball(root, 0.16 * k, Vector3(1.0, 0.9, 1.3), Vector3(0, 0.24 * k, 0), body_c)
	head.position = Vector3(0, 0.36 * k, 0.15 * k)
	_ball(head, 0.075 * k, Vector3.ONE, Vector3.ZERO, body_c.lightened(0.05))
	_block(head, Vector3(0.03, 0.03, 0.07) * k, Vector3(0, -0.01 * k, 0.08 * k), Color(0.9, 0.62, 0.2))
	if not chick:
		_block(head, Vector3(0.02, 0.06 if s == "rooster" else 0.035, 0.08), Vector3(0, 0.08, 0.0), Color(0.8, 0.12, 0.1))
		_block(head, Vector3(0.02, 0.04, 0.025), Vector3(0, -0.06, 0.06), Color(0.8, 0.12, 0.1))
		var tail_c := Color(0.08, 0.16, 0.12) if s == "rooster" else body_c.darkened(0.15)
		_block(root, Vector3(0.05, 0.22 if s == "rooster" else 0.12, 0.12), Vector3(0, 0.36 if s == "rooster" else 0.32, -0.2), tail_c, Vector3(-0.5, 0, 0))
	for x in [-0.05, 0.05]:
		_block(root, Vector3(0.015, 0.12 * k, 0.015), Vector3(x * k, 0.06 * k, 0), Color(0.85, 0.65, 0.25))
	return root
