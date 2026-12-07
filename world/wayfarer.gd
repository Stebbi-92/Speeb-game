class_name WWayfarer
extends RefCounted
## Hob the Round-Walker (0.37): an old pedlar who walks the Round, the pilgrims' road of the six home lands, one
## station in each (the home lands' rare places, WRares). He is met by the first station; his three tales
## (WQuests.STORIES round1-3) go out from one station to the next, and with each told he walks on to the next.
## He stands by the station his tales have reached, a little off it. Where a station has no room in this world he
## waits at Cinderwick's gate instead (and the tale that wants it is not told: WIsleFolk.tale_ready).
## Nothing of him is saved but the world's flags (done_round1..3), so an older world gets him as it is.

const WHO := "hob"
const AT := "round"   ## his place's key, for what he is offered and where he is spoken of from (WPlaces.settle_at)
## The station he stands by once 0, 1, 2 or 3 of his tales are told.
const STOPS := ["rare_ash", "rare_forest", "rare_marsh", "rare_basalt"]
const TALES := ["round1", "round2", "round3"]
const OFF := 13.0   ## how far off the station's middle he stands

var w
var stop := -1
var _t := 0.0


func _init(world) -> void:
	w = world


## How many of his tales are told, in this world.
func told() -> int:
	var n := 0
	for sid in TALES:
		if w.flags.has("done_" + sid):
			n += 1
	return n


## Where he stands at a stop (Vector2, on the ground near the station, or by Cinderwick).
func stop_pos(i: int) -> Vector2:
	var id: String = STOPS[clampi(i, 0, STOPS.size() - 1)]
	if not WPlaces.ruin_at.has(id):
		return WPlaces.spos("cinderwick") + Vector2(9.0, 16.0)
	var c: Vector2 = WPlaces.ruin_at[id]
	var r := RandomNumberGenerator.new()
	r.seed = hash(id + "hob")
	var a0 := r.randf() * TAU
	for k in 12:
		var q := c + Vector2.from_angle(a0 + k * TAU / 12.0) * OFF
		if not w.terrain.is_water(q.x, q.y, 2.0) and w.terrain.normal_at(q.x, q.y).y > 0.8:
			return q
	return c + Vector2.from_angle(a0) * OFF


func build() -> void:
	stop = told()
	var q := stop_pos(stop)
	WPlaces.settle_at[AT] = q
	var p: Vector3 = w.gpos(q)
	w._person(WHO, p, w.yaw_to(p, w.gpos(_station(stop))))


func _station(i: int) -> Vector2:
	var id: String = STOPS[clampi(i, 0, STOPS.size() - 1)]
	return WPlaces.ruin_at.get(id, WPlaces.spos("cinderwick"))


## (every machine) Now and then: a tale told since, and he walks on to the next station.
func local_tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 2.0
	var n := told()
	if n != stop:
		move_to(n)


func move_to(i: int) -> void:
	stop = i
	var q := stop_pos(i)
	WPlaces.settle_at[AT] = q
	var e: Dictionary = w.people.get(WHO, {})
	if e.is_empty() or not is_instance_valid(e.node):
		return
	var p: Vector3 = w.gpos(q)
	e.node.global_position = p
	e.node.rotation.y = w.yaw_to(p, w.gpos(_station(i)))
	e.pos = p
	e.yaw = e.node.rotation.y
	if e.has("label") and is_instance_valid(e.label):
		e.label.global_position = p + Vector3(0, 2.25, 0)
	w.quests.refresh_hud()
