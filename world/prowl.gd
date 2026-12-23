class_name WProwl
extends RefCounted
## The night's prowlers (0.43): between the night's rounds, small bands walk the open dark and cross the paths of
## those out in it, so a night on the roads is never an empty walk. They are met, not sent: they come up ahead of
## you and cross your way, and only hunt you if they see you. Like the rounds they grow with the reach (none in a
## town's watch), and they keep away from a burning beacon, a bowl's vigil, a camp's ground and the great raid,
## so the fights you choose to keep are no harder for them.

const EVERY := [0.0, 75.0, 55.0, 45.0]   ## seconds between bands for one pilgrim, by the town's reach (0: the watch)
const SIZE := [0, 2, 3, 3]               ## the most in one band, by the reach (the fewest is one)
const HELD := [0, 3, 4, 5]               ## the most prowlers awake about one pilgrim at once, by the reach
const NEAR := 120.0                      ## a prowler this near a pilgrim counts as theirs
const OUT := [55.0, 70.0]                ## how far ahead a band comes up
const CROSS := 22.0                      ## and how far to the side of your way it crosses
const FIRST := 40.0                      ## the dark gives a breath after dusk before the first band

var w
var _t := {}   ## pilgrim id -> seconds to the next band


func _init(world) -> void:
	w = world


func nightfall() -> void:
	_t.clear()


## Host, by night, each tick.
func host_tick(delta: float) -> void:
	if not w.night or w.flags.get("ending", "") == "unlit":
		return
	if not w.great.is_empty():
		return   # the seventh night's host is enough
	for t in w.targets():
		var id: int = t.get_instance_id()
		var left: float = float(_t.get(id, FIRST)) - delta
		if left > 0.0:
			_t[id] = left
			continue
		var p: Vector3 = t.global_position
		var rb: int = w.reach_band(p)
		_t[id] = (float(EVERY[rb]) if rb > 0 else 30.0) * randf_range(0.8, 1.25) * float(WRules.pace()[1])
		if rb > 0 and open_here(p):
			_band(t, rb)


## Out in the open dark, and not keeping a fire someone chose to fight for.
func open_here(p: Vector3) -> bool:
	if w.sheltered_at(p) or w.safe_at(p) or w.base_at(p, 0.0, true) >= 0:
		return false
	for i in w.vigils:
		if int(i) < w.beacon_nodes.size() and (w.beacon_nodes[int(i)].pos as Vector3).distance_to(p) < w.VIGIL_NEAR:
			return false
	for land in w.bowl_vigils:
		var sb: Dictionary = w.shrine_bowl(land)
		if not sb.is_empty() and (sb.pos as Vector3).distance_to(p) < w.VIGIL_NEAR:
			return false
	return true


func count_near(p: Vector3) -> int:
	var n := 0
	for e in w.enemies:
		if is_instance_valid(e) and e.is_alive() and e.has_meta("prowl") and e.global_position.distance_to(p) < NEAR:
			n += 1
	return n


## One band, come up ahead of the pilgrim and crossing their way. Returns those it brought.
func _band(t: Node3D, rb: int) -> Array:
	var made: Array = []
	var p := t.global_position
	var room := int(HELD[rb]) - count_near(p)
	if room <= 0 or w.alive_count() >= WCrowd.ALIVE_CAP - 10:
		return made
	var size := randi_range(1, int(SIZE[rb]))
	if w.nights < 2:
		size = mini(size, 2)   # the first nights are for learning the dark
	if w.flags.get("ending", "") == "writer":
		size = maxi(1, int(size / 2.0))
	size = mini(maxi(1, int(round(size * WCrowd.share(w, p)))), room)
	# Ahead of where they are going; anywhere about them if they stand still
	var v = t.get("velocity")
	var ahead := Vector3(v.x, 0, v.z) if v is Vector3 else Vector3.ZERO
	ahead = ahead.normalized() if ahead.length() > 1.0 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	ahead = ahead.rotated(Vector3.UP, randf_range(-0.6, 0.6))
	var from := p + ahead * randf_range(OUT[0], OUT[1])
	var side := ahead.cross(Vector3.UP) * CROSS * (1.0 if randf() < 0.5 else -1.0)
	var to := p + ahead * 12.0 + side
	var roster: Array = w.forms_at(from)
	if roster.is_empty():
		return made
	var band: Array = w.pack_at(from) if size >= 3 else []
	for i in size:
		var kind: String = band[i] if i < band.size() else roster[randi() % roster.size()]
		var e = w._spawn_near(kind, from, 1.0, 6.0)
		if e == null:
			continue
		e.set_meta("prowl", true)
		if w.nights >= 2:
			w._night_grit(e)
		if e.has_method("seek"):
			e.seek(to + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), 30.0)
		made.append(e)
	return made
