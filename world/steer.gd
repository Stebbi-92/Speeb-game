class_name WSteer
extends RefCounted
## How the people who walk about (WTownsfolk, WLost, one walking on from the isles) keep out of walls, built
## things and each other, cheaply (the overhaul's frame budget: about 0.05 ms a person a frame, and no search of
## the scene every frame). Nothing here runs every frame:
##   - a place to walk to is taken only if the way there is clear: a few short rays along the ground, one every
##     SEG metres at knee height, against the solid world (layer 1), and the spot itself not inside or on top of
##     something (way_clear);
##   - walking, a ray a little ahead now and then (PROBE_EVERY): blocked, they stop and choose again, or a
##     walker on the open road turns aside to the first clear heading (detour);
##   - and those near one another step apart (apart), from a list kept by the folk themselves (no group search).
## The ground itself never blocks: a hit whose face looks up (a slope, a floor) is the ground.

const SEG := 4.0            ## metres between the rays that test a way along the ground
const KNEE := 0.7           ## how high above the ground a way is tested (under it: steps, rubble, the land)
const AHEAD := 1.1          ## how far ahead a walker looks
const PROBE_EVERY := 0.25   ## seconds between looks ahead
const GROUND_UP := 0.7      ## a face this upturned is ground to walk on, not a wall
const ROOM := 0.9           ## how near two walkers come before they step apart
const DETOURS := [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]   ## headings tried, in radians off the one wanted


## Whether something solid stands between two points at knee height (the ground excepted).
static func blocked(w, a: Vector3, b: Vector3, skip: Array = []) -> bool:
	if w == null or not w.is_inside_tree():
		return false
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = skip
	q.hit_back_faces = false
	var r := space.intersect_ray(q)
	# A built floor is walked up onto, however high its edge stands off the land (WTownsfolk._ground_y, 0.41)
	return not r.is_empty() and (r.normal as Vector3).y < GROUND_UP and not _floor(r)


## The way from here to there, along the ground, is clear, and the spot is open ground (not inside a house, not
## up on a crate). A handful of rays, so it is asked only when a walker chooses where to go.
static func way_clear(w, from: Vector3, to: Vector3, skip: Array = []) -> bool:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var n := maxi(1, ceili(flat.length() / SEG))
	var prev := Vector3(from.x, w.terrain.height_at(from.x, from.z) + KNEE, from.z)
	for i in range(1, n + 1):
		var p := from + flat * (float(i) / n)
		var cur := Vector3(p.x, w.terrain.height_at(p.x, p.z) + KNEE, p.z)
		if blocked(w, prev, cur, skip):
			return false
		prev = cur
	return open_spot(w, to, skip)


## Nothing solid over this spot's ground, up to head height: not inside a wall or a house's corner, nor under a
## roof's edge where one would stand in it. A floor to walk on (a face looking up, near the ground) is open.
static func open_spot(w, p: Vector3, skip: Array = []) -> bool:
	if w == null or not w.is_inside_tree():
		return true
	var g: float = w.terrain.height_at(p.x, p.z)
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, g + 2.0, p.z), Vector3(p.x, g + 0.05, p.z), 1)
	q.exclude = skip
	q.hit_from_inside = true   # (a spot inside a wall: the ray starts in it)
	var r := space.intersect_ray(q)
	if r.is_empty():
		return true
	# A floor under the feet (a step, a built floor) is somewhere to stand; anything higher is in the way
	return (r.normal as Vector3).y >= GROUND_UP and (float(r.position.y) < g + 0.6 or _floor(r))


## Where feet at p come down: on a built floor (its slab can stand a metre proud of the land on a slope), or on
## anything else up to a step above them; else the land. up: how far above the feet a floor is looked for (more,
## once, for one set down by the land alone before the camp around it stood). The way WTownsfolk._ground_y finds
## it, for a cat that walks about a base (it kept to the land, and so sank through the floor once you got down).
const STEP_UP := 0.5
const FLOOR_UP := 1.3

static func stand_y(w, p: Vector3, skip: Array = [], up := FLOOR_UP) -> float:
	if w == null:
		return p.y
	var g: float = w.terrain.height_at(p.x, p.z)
	if not w.is_inside_tree():
		return g
	var feet := maxf(p.y, g)
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, feet + up, p.z), Vector3(p.x, g - 0.5, p.z), 1)
	q.exclude = skip
	var r := space.intersect_ray(q)
	if not r.is_empty() and r.position.y > feet + STEP_UP and not _floor(r):
		# Too high a step, and no floor: look again from a step's height, under it
		q.from = Vector3(p.x, feet + STEP_UP, p.z)
		r = space.intersect_ray(q)
	return r.position.y if not r.is_empty() and r.position.y > g and (r.normal as Vector3).y >= GROUND_UP else g


## Whether a ray hit a built floor (the builder marks them "floor"), which folk walk on.
static func _floor(r: Dictionary) -> bool:
	var c = r.get("collider")
	return c is Object and is_instance_valid(c) and (c as Object).has_meta("floor")


## A walker's look ahead: whether the next AHEAD metres the way they face are clear.
## reach: how far (a long body, a cat's, looks further).
static func ahead_clear(w, at: Vector3, dir: Vector3, skip: Array = [], reach := AHEAD) -> bool:
	var d := Vector3(dir.x, 0, dir.z)
	if d.length() < 0.001:
		return true
	d = d.normalized()
	var a := Vector3(at.x, w.terrain.height_at(at.x, at.z) + KNEE, at.z)
	var e := at + d * reach
	var b := Vector3(e.x, w.terrain.height_at(e.x, e.z) + KNEE, e.z)
	return not blocked(w, a, b, skip)


## The way to go round what stands ahead: the heading nearest the one wanted that is clear for AHEAD * 2, or
## Vector3.ZERO when every way is shut (they wait, and look again).
static func detour(w, at: Vector3, want: Vector3, skip: Array = []) -> Vector3:
	var d := Vector3(want.x, 0, want.z)
	if d.length() < 0.001:
		return Vector3.ZERO
	d = d.normalized()
	for off in DETOURS:
		var h := d.rotated(Vector3.UP, off)
		var a := Vector3(at.x, w.terrain.height_at(at.x, at.z) + KNEE, at.z)
		var e := at + h * AHEAD * 2.0
		var b := Vector3(e.x, w.terrain.height_at(e.x, e.z) + KNEE, e.z)
		if not blocked(w, a, b, skip):
			return h
	return Vector3.ZERO


## A step apart from those too near: the sum of pushes away from each within ROOM (flat), to be added to the
## way one walks. `others` are positions; one's own is left out by distance.
static func apart(at: Vector3, others: Array, room := ROOM) -> Vector3:
	var push := Vector3.ZERO
	for o in others:
		var v := Vector3(at.x - o.x, 0, at.z - o.z)
		var l := v.length()
		if l > 0.001 and l < room:
			push += v / l * (room - l) / room
	return push
