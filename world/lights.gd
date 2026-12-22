class_name WLights
extends RefCounted
## The Lighthouse chain (0.16). The Lamp Fleet built lighthouses on rocks across the far sea to carry
## the beacons' light past the horizon. All are dark. Each is a small beacon: pour lamp oil, hold
## against what comes up out of the water, and it burns again. Two lit lighthouses on one way make
## a sea lane: a safe road over the water to a far isle, shown on the map, where the Grey Wyrm and
## the Lamp-Eater do not come. Out on one lane lies the Kelp Forest, where boats go slowly and the
## weed eels pull swimmers under.
## Each lane's pair has its own twist (0.40, TWISTS): the Quietglass lights are held in a fog that gutters the lamp
## (trim it), the Domes lights want the lamp-glass stripped from a barge wrecked on their rock, the Frostmark lights are
## one oil lamp and one lens lamp (lens glass, by day), the Reach lights bring up weed eels by day and the drowned by
## night, and the Steppe lights bring up the grey horses. A keeper's line is cut in each lamp room.

const OIL := 3                 ## lamp oil poured to light one
const HOLD_SECS := 40.0        ## how long the sea comes for it before it holds
const LANE_SAFE := 260.0       ## a lit lane keeps the deep this far off either side
const KELP_R := 170.0          ## the Kelp Forest's reach
const KELP_SLOW := 0.45        ## how fast a boat goes in it

var w
var houses: Array = []         ## {pos: Vector3, lane: isle key, name, node, lamp, light, area}
var lanes := {}                ## isle key -> [from: Vector2, to: Vector2, name]
var kelp := Vector3.INF        ## the Kelp Forest's middle, on the water
var _holding := {}             ## host: house index -> seconds left
var _kelp_t := 20.0
var _kelp_told := false
var _trim := {}                ## host: fog house index -> [seconds to the next guttering, seconds left to trim it (or -1)]
var guttering := {}            ## every machine: fog house index -> true while its lamp wants trimming

## Each lane's twist (by the far place it leads to; a world with other places takes them in turn, ORDER).
## kind, the hold, what is poured (a "lens" pair's second lamp takes lens glass), and the keeper's line.
const ORDER := ["quiet", "domes", "frost", "sun", "steppe"]
const TWISTS := {
	"quiet": {"kind": "fog", "hold": 40.0, "every": 12.0, "trim": 8.0, "lost": 10.0,
		"say": "The fog comes in off Quietglass while you hold, and the lamp gutters in it. Trim the wick each time it does.",
		"line": "Cut in the door-post, deep: WHEN THE FOG COMES, TRIM THE WICK. A DARK LAMP IN FOG IS A GRAVE. ISELIN, KEEPER."},
	"domes": {"kind": "wreck", "hold": 40.0, "oil": 1,
		"say": "A Dome barge lies broken across the rock below the lamp. Its lamp-glass may still be whole.",
		"line": "A brass plate by the lamp: THIS LIGHT IS KEPT BY THE THOUSAND DOMES. GLASS FROM STORES ONLY. Someone has scratched under it: STORES SANK."},
	"frost": {"kind": "lens", "hold": 30.0, "lens": 2,
		"say": "The second Frostmark light has no wick. A lens frame waits where the lamp should be: it wants Quietglass glass, and the sun.",
		"line": "Painted over the lamp room door: ONE LAMP OF OIL, ONE LAMP OF GLASS, SO THAT ONE IS ALWAYS LIT."},
	"sun": {"kind": "eels", "hold": 40.0,
		"say": "The water round the rock is thick with weed eels by day. At night they sink, and the drowned come up instead.",
		"line": "In chalk on the lamp-room wall: EELS RISE TO THE SUN. LIGHT IT AT NIGHT IF YOU MUST, AND PRAY."},
	"steppe": {"kind": "horses", "hold": 40.0,
		"say": "Grey horses come up out of the swell for the light, as they do on the grass for the bowl.",
		"line": "Scratched in the iron rail: THE GREY HORSES COME UP FOR LIGHT. STAND ON THE STEPS, NOT THE ROCK."},
}


func _init(world) -> void:
	w = world


func lit(i: int) -> bool:
	return w.flags.has("house_%d" % i)


## This lane's twist (TWISTS), and which of its pair a house is (0 or 1).
func twist(i: int) -> Dictionary:
	if i < 0 or i >= houses.size():
		return {}
	var lane := str(houses[i].lane)
	if TWISTS.has(lane):
		return TWISTS[lane]
	var keys: Array = lanes.keys()
	return TWISTS[ORDER[maxi(keys.find(lane), 0) % ORDER.size()]]


func pair_index(i: int) -> int:
	var k := 0
	for j in i:
		if houses[j].lane == houses[i].lane:
			k += 1
	return k


## What a house's lamp takes: [[item, n], ...].
func cost(i: int) -> Array:
	var tw := twist(i)
	if str(tw.get("kind", "")) == "lens" and pair_index(i) == 1:
		return [["lens_glass", int(tw.lens)]]
	if str(tw.get("kind", "")) == "wreck":
		return [["oil", int(tw.get("oil", OIL))]]
	return [["oil", OIL]]


func _cost_text(i: int) -> String:
	return ", ".join(cost(i).map(func(c): return "%d %s" % [int(c[1]), "lamp oil" if c[0] == "oil" else Items.iname(str(c[0])).to_lower()]))


## Whether a wrecked barge lies on this house's rock (the Domes lane), and whether it has been stripped.
func has_wreck(i: int) -> bool:
	return str(twist(i).get("kind", "")) == "wreck"


func stripped(i: int) -> bool:
	return w.flags.has("wreck_%d" % i)


## Lays the lanes out from the world's isles: one from the waste's coast to each far isle and
## Far Shore, with two lighthouses along it on open water, and the Kelp Forest off one of them.
func plan() -> void:
	houses.clear()
	lanes.clear()
	for il in w.terrain.isles:
		if not WIsles.far(il):
			continue
		var c: Vector2 = il.c
		var dir := c.normalized()
		var from := dir * 2300.0 * WPlaces.K
		var to := c - dir * (float(il.r) + 160.0)
		lanes[il.key] = [from, to, il.name]
		for k in 2:
			var t := 0.33 + k * 0.34
			var q := _open_spot(from.lerp(to, t), dir)
			if q != Vector2.INF:
				houses.append({"pos": Vector3(q.x, WIsles.SEA_Y, q.y), "lane": il.key, "name": "%s Light %s" % [str(il.name).trim_prefix("The "), ["I", "II"][k]]})
	# The Kelp Forest lies off one of the lanes, to one side of it, wherever the sea is open enough
	for key in lanes:
		var ln: Array = lanes[key]
		var mid: Vector2 = ln[0].lerp(ln[1], 0.5)
		var side: Vector2 = (ln[1] - ln[0]).normalized().orthogonal()
		for k in 12:
			var q: Vector2 = mid + side * (1.0 if k % 2 == 0 else -1.0) * (330.0 + (k / 2) * 70.0)
			if _kelp_fits(q):
				kelp = Vector3(q.x, WIsles.SEA_Y, q.y)
				return


func _kelp_fits(q: Vector2) -> bool:
	for a in 8:
		var e := q + Vector2(cos(a * TAU / 8.0), sin(a * TAU / 8.0)) * KELP_R
		if not w.terrain.is_water(e.x, e.y, 6.0):
			return false
	return w.terrain.is_water(q.x, q.y, 8.0) and w.terrain.isle_at(q.x, q.y, 1.6).is_empty()


## The nearest open water to a point, walked along the lane and out to its sides.
func _open_spot(p: Vector2, dir: Vector2) -> Vector2:
	for k in 12:
		for s in [1.0, -1.0]:
			var q: Vector2 = p + dir.orthogonal() * float(s) * k * 40.0
			if w.terrain.is_water(q.x, q.y, 8.0) and w.terrain.isle_at(q.x, q.y, 1.4).is_empty():
				return q
	return Vector2.INF


## Everyone: the towers on their rocks, dark or burning as the world remembers.
func build() -> void:
	if Net.dedicated:
		return
	var stone: StandardMaterial3D = w.mat(Color(0.32, 0.32, 0.3), 0.95)
	var white: StandardMaterial3D = w.mat(Color(0.86, 0.84, 0.78), 0.8)
	var red: StandardMaterial3D = w.mat(Color(0.55, 0.16, 0.12), 0.8)
	var iron: StandardMaterial3D = w.mat(Color(0.18, 0.18, 0.2), 0.6, 0.2, 0.25, 0.5)
	for i in houses.size():
		var h: Dictionary = houses[i]
		var n := Node3D.new()
		n.position = h.pos
		w.add_child(n)
		# The rock: wide and low, so a swimmer or a boat can come up onto it
		w._add(n, w.cyl(Vector3.ZERO, 9.0, 16.0, stone, true, 7.5, 12), Vector3(0, -8.0 + 0.6, 0))
		w._add(n, w.cyl(Vector3.ZERO, 13.0, 2.0, stone, true, 9.0, 12), Vector3(0, -1.0, 0))
		# The tower, banded, and the lamp room on top
		for k in 5:
			w._add(n, w.cyl(Vector3.ZERO, 1.9 - k * 0.12, 2.6, red if k % 2 == 1 else white, k == 0, 1.9 - (k + 1) * 0.12, 14), Vector3(0, 1.4 + k * 2.6 + 1.3, 0))
		w._add(n, w.cyl(Vector3.ZERO, 1.7, 0.3, iron, false, -1.0, 14), Vector3(0, 15.2, 0))
		var lamp: MeshInstance3D = w._add(n, w.cyl(Vector3.ZERO, 0.9, 1.6, w.mat(Color(0.5, 0.5, 0.45), 0.3), false, -1.0, 10), Vector3(0, 16.2, 0))
		w._add(n, w.cyl(Vector3.ZERO, 1.6, 1.0, iron, false, 0.1, 14), Vector3(0, 17.5, 0))
		var light := OmniLight3D.new()
		light.position = Vector3(0, 16.2, 0)
		light.light_color = Color(1.0, 0.85, 0.55)
		light.omni_range = 60.0
		light.light_energy = 0.0
		n.add_child(light)
		var lbl: Label3D = w._add(n, w.label3d(h.name, Vector3.ZERO, 0.6, Color(0.85, 0.82, 0.75), 0.0, true), Vector3(0, 4.5, 2.4))
		lbl.visibility_range_end = 45.0
		var a := Area3D.new()
		a.collision_layer = 16
		a.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 1.6
		sh.height = 3.0
		cs.shape = sh
		a.add_child(cs)
		a.position = Vector3(0, 2.2, 2.0)
		n.add_child(a)
		w.personal_interactable(a, "", func(): _touched(i))
		if has_wreck(i):
			_build_wreck(i, n)
		h.node = n
		h.lamp = lamp
		h.light = light
		h.area = a
		h.beam = null
		_show(i)
	if kelp != Vector3.INF:
		_build_kelp()


## A lit lighthouse burns, with a pale beam over it seen from far off; a dark one asks for oil.
func _show(i: int) -> void:
	var h: Dictionary = houses[i]
	if not h.has("node"):
		return
	var on := lit(i)
	h.light.light_energy = 3.0 if on else 0.0
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1.0, 0.9, 0.6) if on else Color(0.4, 0.4, 0.38)
	lm.emission_enabled = on
	lm.emission = Color(1.0, 0.8, 0.45)
	lm.emission_energy_multiplier = 3.0
	h.lamp.material_override = lm
	if on and h.beam == null:
		h.beam = Wasteland.landmark_column(Color(1.0, 0.88, 0.6, 0.22), 160.0, 0.8, true)
		h.node.add_child(h.beam)
		h.beam.position = Vector3(0, 18.0 + 80.0, 0)
	var prompt := "Light the lighthouse (%s)" % _cost_text(i)
	if has_wreck(i) and not stripped(i):
		prompt = "The lamp's glass is gone. Strip the barge on the rock below for one"
	if guttering.has(i):
		prompt = "Trim the wick"
	h.area.set_meta("prompt", "" if on or (_holding.has(i) and not guttering.has(i)) else prompt)
	if h.has("wreck_area") and is_instance_valid(h.wreck_area):
		(h.wreck_area as Area3D).set_meta("prompt", "" if stripped(i) else "Strip the wrecked barge for its lamp-glass")


## Once the world's memory is in: each lamp as it was left.
func refresh() -> void:
	for i in houses.size():
		_show(i)


func _touched(i: int) -> void:
	if guttering.has(i):
		w.shared("_rq_house_trim", [Net.me(), i])
		return
	if lit(i) or _holding.has(i):
		return
	var tw := twist(i)
	if has_wreck(i) and not stripped(i):
		w.hud.notify("The lamp's glass is gone, frame and all. A Dome barge lies broken on the rock below: strip it for one.")
		return
	for c in cost(i):
		if w.inv.count(str(c[0])) < int(c[1]):
			w.hud.notify("The lamp is dry. It wants %s." % _cost_text(i) if c[0] == "oil" else "The lens frame is empty. It wants %s, from Quietglass." % _cost_text(i))
			return
	if str(tw.get("kind", "")) == "lens" and pair_index(i) == 1 and w.night:
		w.hud.notify("A lens lamp drinks the day. Set its glass by daylight.")
		return
	w.shared("_rq_house", [Net.me(), i])   # what it takes is taken once the host says the wick took


## Host: the oil is poured; the sea comes for the light until it holds.
func start(by: int, i: int) -> void:
	if not Net.authority() or lit(i) or _holding.has(i) or i < 0 or i >= houses.size():
		return
	var tw := twist(i)
	_holding[i] = float(tw.get("hold", HOLD_SECS))
	if str(tw.get("kind", "")) == "fog":
		_trim[i] = [float(tw.every), -1.0]
	w.shared("_w_house_hold", [i, by])
	var at: Vector3 = houses[i].pos
	for wave in 2:
		w.get_tree().create_timer(2.0 + wave * 16.0, false).timeout.connect(func():
			if not is_instance_valid(w) or not _holding.has(i):
				return
			for kind in wave_kinds(i, wave):
				_rise(str(kind), at)
		)


## What comes up for a house's lamp in one wave (of two), by its lane's twist: the drowned and the kelp-wound up onto
## the rock and an eel in the water (as all did once); by day on the Reach lane a run of weed eels; on the Steppe lane
## the grey horses; in the fog fewer; at the wreck its drowned crew.
func wave_kinds(i: int, wave: int) -> Array:
	var at: Vector3 = houses[i].pos
	var n: int = WCrowd.scale_near(w, at, 3 + wave)
	var out: Array = []
	match str(twist(i).get("kind", "")):
		"eels":
			if not w.night:
				for k in n + 1:
					out.append("weed_eel")
				out.append("drowned")
				return out
		"horses":
			out.append("nykur")
			if wave == 1:
				out.append("nykur")
			for k in maxi(n - 2, 1):
				out.append("drowned")
			out.append("weed_eel")
			return out
		"fog":
			n = maxi(n - 1, 2)
		"wreck":
			for k in n:
				out.append("drowned")
			out.append("kelp_drowner")
			return out
	for k in n:
		out.append(["drowned", "kelp_drowner", "kelp_drowner", "drowned"][randi() % 4])
	out.append("weed_eel")
	return out


## Host: one up out of the water: onto the rock, or (an eel) in the water about it.
func _rise(kind: String, at: Vector3) -> void:
	var a := randf() * TAU
	var p := at + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 6.5) + Vector3(0, 1.6, 0)
	if kind == "weed_eel":
		p = at + Vector3(cos(a), 0, sin(a)) * randf_range(16.0, 24.0) + Vector3(0, 0.3, 0)
	elif kind == "nykur":
		p = at + Vector3(cos(a), 0, sin(a)) * randf_range(10.0, 14.0) + Vector3(0, 1.0, 0)
	var e = w.spawn_at(kind, p)
	if e:
		e.set_meta("raid", true)
		e.set_meta("house", true)


## Everyone: the oil is poured and the lamp smokes.
func holding(i: int, by: int) -> void:
	if by == Net.me():
		for c in cost(i):
			w.inv.take(str(c[0]), int(c[1]))   # the host starts each lamp only once, so this comes once
	var tw := twist(i)
	_holding[i] = float(tw.get("hold", HOLD_SECS))
	_show(i)
	if w.player.global_position.distance_to(houses[i].pos) < 150.0:
		var lens: bool = str(tw.get("kind", "")) == "lens" and pair_index(i) == 1
		w.hud.alert_banner(houses[i].name, "The glass takes the day. Hold the rock until it burns clear." if lens else "The wick takes. Hold the rock until the lamp burns clear. Things are coming up out of the water.")
		w.hud.say("%s\n\n%s" % [str(tw.get("say", "")), str(tw.get("line", ""))], 9.0)


## Host, once a second: a lamp held long enough, with a pilgrim still on the rock, burns.
func host_tick() -> void:
	for i in _holding.keys():
		_holding[i] -= 1.0
		_fog_tick(i)
		if _holding[i] > 0.0:
			continue
		_trim.erase(i)
		var near: bool = w.targets().any(func(t): return t.global_position.distance_to(houses[i].pos) < 45.0)
		w.shared("_w_house", [i, near])
	_kelp_tick()


## Host, once a second: the fog gutters the lamp now and then; untrimmed in time, the hold loses ground.
func _fog_tick(i: int) -> void:
	if not _trim.has(i):
		return
	var tw := twist(i)
	var tr: Array = _trim[i]
	if float(tr[1]) >= 0.0:
		tr[1] = float(tr[1]) - 1.0
		if float(tr[1]) < 0.0:
			_holding[i] = float(_holding[i]) + float(tw.lost)
			tr[0] = float(tw.every)
			w.shared("_w_house_gutter", [i, 2])
		return
	tr[0] = float(tr[0]) - 1.0
	if float(tr[0]) <= 0.0 and float(_holding[i]) > 3.0:
		tr[1] = float(tw.trim)
		w.shared("_w_house_gutter", [i, 1])


## Host: a keeper trimmed the wick in time.
func trim(i: int) -> void:
	if not Net.authority() or not _trim.has(i) or float(_trim[i][1]) < 0.0:
		return
	_trim[i] = [float(twist(i).every), -1.0]
	w.shared("_w_house_gutter", [i, 0])


## Everyone: 1 the fog gutters the lamp (trim it), 0 it was trimmed, 2 it went untrimmed and the hold lost ground.
func gutter(i: int, what: int) -> void:
	if what == 1:
		guttering[i] = true
	else:
		guttering.erase(i)
	_show(i)
	if w.player == null or w.player.global_position.distance_to(houses[i].pos) > 150.0:
		return
	match what:
		1:
			w.hud.notify("The fog comes down over the rock and the lamp gutters. Trim the wick!")
			w.sfx("bell", -6, houses[i].pos, 0.6)
		0:
			w.hud.notify("The wick is trimmed. The lamp stands up again in the fog.")
		2:
			w.hud.notify("Nobody trimmed it. The lamp sinks to a coal in the fog, and the sea comes on.")


## Host: a barge's lamp-glass stripped from its wreck (the Domes lane), with what else it had.
func strip(by: int, i: int) -> void:
	if not Net.authority() or not has_wreck(i) or stripped(i):
		return
	w.shared("_w_house_wreck", [i])
	Net.call_peer(by, "_w_give", [[["dome_steel", 2], ["scrap", 6], ["salt", 20]]])


func stripped_now(i: int) -> void:
	w.flags["wreck_%d" % i] = true
	_show(i)
	if w.player and w.player.global_position.distance_to(houses[i].pos) < 150.0:
		w.hud.notify("You work the lamp-glass out of the barge's wheelhouse, frame and all. It will fit the lighthouse lamp. There is steel to be had too.")


## Everyone: a fog lane's lamp being held thickens the air about it (with the world's own fog, see Wasteland).
func apply_env(env: Environment) -> void:
	if _holding.is_empty() or w.player == null:
		return
	for i in _holding:
		if str(twist(i).get("kind", "")) == "fog" and w.player.global_position.distance_to(houses[i].pos) < 260.0:
			env.fog_density = maxf(env.fog_density, 0.022)
			return


## The barge wrecked on a Domes-lane rock: a broken hull on its side at the water's edge, its wheelhouse open.
func _build_wreck(i: int, n: Node3D) -> void:
	var hull: StandardMaterial3D = w.mat(Color(0.3, 0.3, 0.32), 0.7, 0.2, 0.25, 0.4)
	var rust: StandardMaterial3D = w.mat(Color(0.42, 0.22, 0.12), 0.9)
	var wr := Node3D.new()
	n.add_child(wr)
	wr.position = Vector3(8.5, 0.0, -5.0)
	wr.rotation = Vector3(0.0, 0.6, 0.35)
	w._add(wr, w.box(Vector3.ZERO, Vector3(3.2, 1.6, 9.0), hull, true), Vector3(0, 0.4, 0))
	w._add(wr, w.box(Vector3.ZERO, Vector3(2.2, 1.8, 2.4), rust, true), Vector3(0, 1.9, -2.0))
	w._add(wr, w.box(Vector3.ZERO, Vector3(0.2, 3.0, 0.2), rust, false), Vector3(0, 3.2, 1.5))
	var a := Area3D.new()
	a.collision_layer = 16
	a.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 2.2
	cs.shape = sh
	a.add_child(cs)
	n.add_child(a)
	a.position = Vector3(6.5, 1.8, -3.6)
	w.personal_interactable(a, "", func(): w.shared("_rq_house_wreck", [Net.me(), i]))
	houses[i].wreck_area = a


## Everyone: the lamp burns, or gutters out with no one left to keep it.
func done(i: int, ok: bool) -> void:
	_holding.erase(i)
	_trim.erase(i)
	guttering.erase(i)
	if ok:
		w.flags["house_%d" % i] = true
		w.sfx("choir", -2, houses[i].pos)
		w.reveal_place(Vector2(houses[i].pos.x, houses[i].pos.z), 140.0)
		var lane: String = houses[i].lane
		if lane_lit(lane):
			w.hud.alert_banner("A sea lane is lit", "The way to %s is lit across the water. The deep keeps off it." % lanes[lane][2])
			w.reveal_place(lanes[lane][1], 200.0)
		else:
			w.hud.notify("%s burns again. Light the other on its lane to make a safe way across." % houses[i].name)
		w.autosave_soon(1.0)
	else:
		w.hud.notify("No one kept the rock. %s gutters out; the oil is spent." % houses[i].name)
	_show(i)
	if w.ui:
		w.ui.map_dirty = true


func lane_lit(lane: String) -> bool:
	var any := false
	for i in houses.size():
		if houses[i].lane == lane:
			any = true
			if not lit(i):
				return false
	return any


## Whether a point lies on a lit sea lane, where the deep does not come.
func lane_safe(p: Vector3) -> bool:
	for lane in lanes:
		if not lane_lit(lane):
			continue
		var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), lanes[lane][0], lanes[lane][1])
		if q.distance_to(Vector2(p.x, p.z)) < LANE_SAFE:
			return true
	return false


func in_kelp(p: Vector3) -> bool:
	return kelp != Vector3.INF and Vector2(p.x, p.z).distance_to(Vector2(kelp.x, kelp.z)) < KELP_R


# ------------------------------------------------------------------ the Kelp Forest

func _build_kelp() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.18
	cm.height = 1.0
	cm.radial_segments = 5
	cm.rings = 1
	mm.mesh = cm
	var r := RandomNumberGenerator.new()
	r.seed = w.world_seed + 5151
	var n := 900
	mm.instance_count = n
	for k in n:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * KELP_R
		var hgt := r.randf_range(1.5, 5.0)
		var b := Basis().rotated(Vector3.RIGHT, r.randf_range(-0.25, 0.25)).rotated(Vector3.UP, r.randf() * TAU).scaled(Vector3(1, hgt + 6.0, 1))
		mm.set_instance_transform(k, Transform3D(b, Vector3(cos(a) * d, hgt * 0.5 - 3.0, sin(a) * d)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.18, 0.26, 0.14)
	m.roughness = 0.9
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 700.0
	w.add_child(mi)
	mi.global_position = kelp


## Host: those in the kelp draw the Drowners up after them, now and then.
func _kelp_tick() -> void:
	if kelp == Vector3.INF:
		return
	_kelp_t -= 1.0
	if _kelp_t > 0.0:
		return
	_kelp_t = 18.0
	if w.enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("kelp")).size() >= 6:
		return
	for t in w.targets():
		if not in_kelp(t.global_position) or randf() > 0.5:
			continue
		for k in 2 + randi() % 2:
			var a := randf() * TAU
			var at: Vector3 = t.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(12.0, 20.0)
			at.y = WIsles.SEA_Y + 0.2
			var e = w.spawn_at("weed_eel", at)
			if e:
				e.set_meta("raid", true)
				e.set_meta("kelp", true)
		w.shared("_w_note", ["Something pulls at the kelp below you."])
		return


## Everyone, now and then: told once when they first come into the kelp.
func local_tick() -> void:
	if not _kelp_told and in_kelp(w.player.global_position):
		_kelp_told = true
		w.hud.title_card("", "The Kelp Forest")
		w.hud.notify("Kelp tall as trees, just under the water. Boats go slowly here, and things move under it.")
