class_name WStillStar
extends RefCounted
## The Still Star (0.39): the light the Order promised to raise on Quietglass, so that ships could find the far
## shores by night, and never raised. The Lamp Fleet sailed for it, and its captain steered for it for sixty years.
## After the Fleet Log is won, Corra Hale and the lens-seekers of Lens Camp build it at last, over three tales
## (WQuests star1-3): from the sixth fire the great lens drawn out of the lens works and lens-glass panes for its lamp
## room; from the seventh a cage of ice iron for its lamp, and the first night it burns, held against the drowned who
## come up the strand for every light of the Fleet.
## It stands on the camp's edge (STAR_SITE in WPlaces.ruin_at), and rises as the tales are done: a footing and
## scaffold, then the tower, then the lit lamp and its beam. Nothing is saved but the world's flags (done_star1-3),
## and the spot is found by no dice, so an older world gets it as it is.

const SITE := "star_site"
const TALES := ["star1", "star2", "star3"]
const FROM := 30.0    ## how far from the camp's middle it stands
const TO := 46.0

var w
var site := Vector2.INF
var _node: Node3D
var _stage := -1
var _t := 0.0


func _init(world) -> void:
	w = world


## Find its spot on the camp's edge: dry, firm ground, the first of a ring of tries from a fixed start.
func plan() -> void:
	site = Vector2.INF
	WPlaces.ruin_at.erase(SITE)
	if not WPlaces.SETTLEMENTS.has("lenscamp") or not w.people.has("corra"):
		return
	var c: Vector2 = WPlaces.spos("lenscamp")
	var il: Dictionary = w.terrain.isle_at(c.x, c.y, 1.2)
	if il.is_empty():
		return
	# Toward the sea from the camp: the light is for ships
	var out: Vector2 = c - (il.c as Vector2)
	var a0 := out.angle() if out.length() > 1.0 else 0.0
	for rad in [FROM, (FROM + TO) * 0.5, TO]:
		for k in 16:
			var a := a0 + (k / 2) * 0.35 * (1 if k % 2 == 0 else -1)
			var q := c + Vector2.from_angle(a) * float(rad)
			if w.terrain.height_at(q.x, q.y) < WIsles.SEA_Y + 1.2 or w.terrain.normal_at(q.x, q.y).y < 0.85:
				continue
			if w.people.values().any(func(e): return Vector2(e.pos.x, e.pos.z).distance_to(q) < 9.0):
				continue
			if w.ruins.any(func(r): return Vector2(r.pos.x, r.pos.z).distance_to(q) < 18.0):
				continue
			site = q
			WPlaces.ruin_at[SITE] = q
			return


func placed() -> bool:
	return site != Vector2.INF


## How far the building has come: 0 (nothing yet) to 3 (it burns).
func stage() -> int:
	var n := 0
	for sid in TALES:
		if w.flags.has("done_" + sid):
			n += 1
	return n


## (every machine) Now and then: built as far as the tales have come.
func local_tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 2.0
	var s := stage()
	if s != _stage:
		_stage = s
		build(s)


func build(s: int) -> void:
	if is_instance_valid(_node):
		_node.queue_free()
	_node = null
	if Net.dedicated or not placed() or s <= 0:
		return
	var n := Node3D.new()
	w.add_child(n)
	n.global_position = w.gpos(site)
	_node = n
	var stone: StandardMaterial3D = w.mat(Color(0.5, 0.53, 0.55), 0.9)
	var pale: StandardMaterial3D = w.mat(Color(0.82, 0.86, 0.88), 0.7)
	var grey: StandardMaterial3D = w.mat(Color(0.46, 0.5, 0.56), 0.75)
	var wood: StandardMaterial3D = w.mat(Color(0.36, 0.28, 0.2), 0.9)
	var iron: StandardMaterial3D = w.mat(Color(0.2, 0.21, 0.24), 0.6, 0.2, 0.25, 0.5)
	# The footing, sunk into the ground where it slopes
	w._add(n, w.cyl(Vector3.ZERO, 3.4, 2.4, stone, true, 3.1, 14), Vector3(0, -0.4, 0))
	var bands := 1 if s == 1 else 6
	for k in bands:
		w._add(n, w.cyl(Vector3.ZERO, 2.3 - k * 0.14, 2.6, grey if k % 2 == 1 else pale, k < 2, 2.3 - (k + 1) * 0.14, 14), Vector3(0, 0.8 + k * 2.6 + 1.3, 0))
	if s == 1:
		# Scaffold poles and a hoist, and the lens-seekers' stone stacked by it
		for k in 4:
			var a := TAU * k / 4.0 + 0.4
			w._add(n, w.box(Vector3.ZERO, Vector3(0.18, 9.0, 0.18), wood, false), Vector3(cos(a) * 2.9, 4.5, sin(a) * 2.9))
		w._add(n, w.box(Vector3.ZERO, Vector3(6.4, 0.16, 0.16), wood, false), Vector3(0, 8.8, 0))
		w._add(n, w.box(Vector3.ZERO, Vector3(1.4, 0.8, 1.0), stone, true), Vector3(4.4, 0.4, 1.2))
		w._add(n, w.box(Vector3.ZERO, Vector3(1.0, 0.6, 1.2), stone, true), Vector3(4.6, 0.3, -0.6))
	var lbl: Label3D = w.label3d("The Still Star" if s >= 3 else "The Still Star (building)", Vector3.ZERO, 0.5, Color(0.85, 0.88, 0.9), 0.0, true)
	w._add(n, lbl, Vector3(0, 3.6, 3.0))
	lbl.visibility_range_end = 40.0
	if s < 2:
		return
	var top := 0.8 + bands * 2.6
	w._add(n, w.cyl(Vector3.ZERO, 1.9, 0.3, iron, false, -1.0, 14), Vector3(0, top + 0.15, 0))
	var lm := StandardMaterial3D.new()
	var on := s >= 3
	lm.albedo_color = Color(0.92, 0.96, 1.0) if on else Color(0.45, 0.5, 0.55)
	lm.emission_enabled = on
	lm.emission = Color(0.85, 0.92, 1.0)
	lm.emission_energy_multiplier = 3.5
	w._add(n, w.cyl(Vector3.ZERO, 1.1, 1.8, lm, false, -1.0, 12), Vector3(0, top + 1.2, 0))
	w._add(n, w.cyl(Vector3.ZERO, 1.8, 1.0, iron, false, 0.1, 14), Vector3(0, top + 2.6, 0))
	if not on:
		return
	var light := OmniLight3D.new()
	light.position = Vector3(0, top + 1.2, 0)
	light.light_color = Color(0.85, 0.92, 1.0)
	light.omni_range = 70.0
	light.light_energy = 3.0
	n.add_child(light)
	var beam := Wasteland.landmark_column(Color(0.85, 0.92, 1.0, 0.24), 200.0, 0.9, true)
	n.add_child(beam)
	beam.position = Vector3(0, top + 3.0 + 100.0, 0)
