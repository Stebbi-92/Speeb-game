class_name FoeCare
extends RefCounted
## What people do for their wounded, and when they have had enough (bible, Gameplay 16, "Under fire"). The living
## people among the foes: the Unlit see to themselves; the Hearthless, who go in bands, see to each other too. It
## follows the order real soldiers are taught for care under fire (TCCC):
##   1. fight first: one who is hurt and can still shoot goes on shooting, from cover (FoeTactics);
##   2. he moves himself: nobody goes out to one who can walk;
##   3. he treats himself: behind something, a strap round the arm or leg that is bleeding him out. Nothing else is
##      treated under fire; a dressing for the chest or the belly waits for a lull;
##   4. only in a lull (nobody shot at or struck for LULL seconds, no pilgrim close by) does one friend, never two,
##      go out to one who is down, haul him by the collar to cover, and bind him there. Shot at, he lets go and fights;
##   5. nobody goes out to one who is past help.
## One who has been bound has done with fighting: he limps off. And a band that has lost half of itself may lose heart
## (loss): each of them may break and run for good. A downed man can also be bound by a pilgrim, or left (spare).
## Host only. Everyone else sees the pose (SculptForm.care, told with the wounds) and the body moved.
## Not for a raid: those at a beacon or a wall come on until they fall.

const LULL := [8.0, 6.0, 4.5]          ## seconds of quiet that make a break in the fighting, by Enemy skill
const HEARD := 90.0                    ## a shot this near is under fire
const LOUD := 60.0                     ## and one that carries no further than this is not noticed
const TIE_S := 5.0
const PRESS_S := 6.0
const BIND_S := 6.0
const REACH := 36.0                    ## how far one goes for a friend
const CLOSE_BY := 12.0                 ## a pilgrim nearer than this to the fallen, and nobody goes
const HAUL := 1.25                     ## metres a second, dragging a man
const BREAKS := [0.6, 0.4, 0.22]       ## the chance that one loses heart as his band falls, by Enemy skill
const GONE := 110.0                    ## run this far, he is gone
const LIE_S := 45.0                    ## a downed Hearthless lies this long before it is too late

static var _heat := {}                 ## band (or a foe's own id) -> when it was last under fire
static var _at_it := {}                ## band -> the one who is out for a friend
static var counts := {}                ## (testing aid) what has been done

var state := ""        ## "", "cover", "tie", "press", "go", "drag", "bind", "broke", "spared"
var facing := false    ## it looks another way than it goes (hauling a man backward)
var cas: Node3D        ## the friend it is seeing to
var _t := 0.0
var _spot := Vector3.INF
var _look_t := 0.0
var _wait := 0.0       ## seconds until it tries again
var _went := 0.0


static func of(foe) -> FoeCare:
	if foe._care == null:
		foe._care = FoeCare.new()
		foe._care._look_t = randf()
	return foe._care


static func _tally(what: String) -> void:
	counts[what] = int(counts.get(what, 0)) + 1


static func _now() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


static func _key(foe) -> String:
	return "b%d" % int(foe.get_meta("band")) if foe.has_meta("band") else "f%d" % foe.get_instance_id()


## Shot at, or struck: no time for anything else.
static func under_fire(foe) -> void:
	if _heat.size() > 200:
		_heat.clear()
	_heat[_key(foe)] = _now()


static func quiet(foe) -> bool:
	return _now() - float(_heat.get(_key(foe), -1000.0)) > LULL[FoeTactics.rule()]


static func _band(foe) -> Array:
	if not foe.has_meta("band"):
		return []
	var b = foe.get_meta("band")
	return foe.level.enemies.filter(func(e): return e != foe and is_instance_valid(e) and e.is_alive() and e.has_meta("band") and e.get_meta("band") == b)


## Struck: whatever it was at, it stops, and fights.
func struck(foe) -> void:
	under_fire(foe)
	if state in ["tie", "press", "go", "drag", "bind", "cover"]:
		_drop(foe)
		_wait = 1.6


func _drop(foe) -> void:
	if is_instance_valid(cas) and cas.has_meta("helper") and cas.get_meta("helper") == foe:
		cas.remove_meta("helper")
		foe.remove_collision_exception_with(cas)
	cas = null
	if _at_it.get(_key(foe)) == foe:
		_at_it.erase(_key(foe))
	state = ""
	facing = false
	_spot = Vector3.INF
	foe.care_pose(0)


func _begin(foe, what: String, pose := 0) -> void:
	state = what
	_t = 0.0
	foe.care_pose(pose)
	_tally(what)


## Where it goes for a wound's sake, or null to fight on. Called as it would think (LesserSpeeb._think).
func think(foe, delta: float, p: Node3D, fd: float, speed: float):
	_wait -= delta
	_t += delta
	match state:
		"broke", "spared":
			return _away(foe, delta, p, fd, speed)
		"cover":
			return _to_cover(foe, delta, p, fd, speed)
		"tie", "press":
			if fd < 4.0:
				_drop(foe)
				_wait = 2.0
				return null
			if _t >= (TIE_S if state == "tie" else PRESS_S):
				if state == "tie":
					foe.body.close("artery")
				else:
					foe.body.dress()
				_tally(state + "_done")
				_drop(foe)
			return Vector3.ZERO
		"go", "drag", "bind":
			return _help(foe, delta, p, speed)
	if _wait > 0.0:
		return null
	if foe.body and foe.body.wounded():
		var c = _own(foe, p, fd)
		if c != null:
			return c
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.8
		if foe.has_meta("band") and _find(foe, p, fd):
			return Vector3.ZERO
	return null


# ---------------------------------------------------------------- his own wound

## A limb that is bleeding him out: to cover, and a strap round it. Anything else he can dress waits for a lull.
func _own(foe, p: Node3D, fd: float):
	if fd < 6.0 or foe.body.arms or float(foe._carry[2]) >= 0.9 and not foe.body.bleeds_from("artery"):
		return null
	if foe.body.bleeds_from("artery"):
		_spot = FoeTactics.of(foe)._find_cover(foe, p, fd, float(foe.spec.get("keep", 16.0)), FoeTactics.COVER_LOW)
		_begin(foe, "cover")
		return Vector3.ZERO
	if foe.body.wants_dressing() and quiet(foe) and fd > 16.0:
		_begin(foe, "press", WoundPose.PRESS)
		return Vector3.ZERO
	return null


func _to_cover(foe, delta: float, p: Node3D, fd: float, speed: float):
	if not foe.body.bleeds_from("artery"):
		_drop(foe)
		return null
	if fd < 5.0:
		_drop(foe)
		_wait = 1.5
		return null   # too close to turn one's back on
	var to: Vector3 = (_spot - foe.global_position) if _spot != Vector3.INF else Vector3.ZERO
	to.y = 0.0
	# (cover not found: a few steps off from the fire, and there, low)
	if (_spot != Vector3.INF and to.length() < 0.8) or _t > (5.0 if _spot != Vector3.INF else 1.6):
		var leg: bool = foe.body.artery_leg
		_begin(foe, "tie", WoundPose.TIE_LEG if leg else WoundPose.TIE_ARM)
		return Vector3.ZERO
	if _spot == Vector3.INF:
		to = foe.global_position - p.global_position
		to.y = 0.0
	return FoeTactics.of(foe).go_round(foe, to.normalized() * speed * 1.1, delta)


# ---------------------------------------------------------------- a friend

func _find(foe, p: Node3D, fd: float) -> bool:
	if fd < 9.0 or not quiet(foe) or float(foe._carry[2]) > 0.4 or foe.hurt_k() > 0.55:
		return false
	var out = _at_it.get(_key(foe))
	if out != null and is_instance_valid(out) and out.is_alive() and out != foe:
		return false
	var best = null
	var bd := REACH
	for e in _band(foe):
		if not e.can_be_bound() or e.has_meta("helper"):
			continue
		var d: float = e.global_position.distance_to(foe.global_position)
		if d < bd and e.global_position.distance_to(p.global_position) > CLOSE_BY:
			bd = d
			best = e
	if best == null:
		return false
	cas = best
	cas.set_meta("helper", foe)
	foe.add_collision_exception_with(cas)   # (he bends over him; they do not shove each other apart)
	_at_it[_key(foe)] = foe
	_begin(foe, "go")
	return true


func _help(foe, delta: float, p: Node3D, speed: float):
	if not is_instance_valid(cas) or not cas.can_be_bound() or cas.global_position.distance_to(p.global_position) < CLOSE_BY * 0.7:
		_drop(foe)
		return null
	var hot := not quiet(foe)
	var to: Vector3 = cas.global_position - foe.global_position
	to.y = 0.0
	match state:
		"go":
			if hot or _t > 12.0:
				_drop(foe)   # the break is over: nobody else is to be hit for him
				_wait = 2.0
				return null
			if to.length() > 1.0:
				return FoeTactics.of(foe).go_round(foe, to.normalized() * speed * 1.1, delta)
			_spot = Vector3.INF
			if not _hidden(foe, cas.global_position, p):
				_spot = FoeTactics.of(foe)._find_cover(foe, p, foe.global_position.distance_to(p.global_position), float(foe.spec.get("keep", 16.0)), FoeTactics.COVER_LOW)
				if _spot == Vector3.INF:
					var off: Vector3 = foe.global_position - p.global_position
					off.y = 0.0
					_spot = foe.global_position + off.normalized() * 6.0
			if _spot == Vector3.INF:
				_begin(foe, "bind", WoundPose.TEND)
			else:
				_begin(foe, "drag", WoundPose.DRAG)
				_went = 0.0
			return Vector3.ZERO
		"drag":
			var way: Vector3 = _spot - foe.global_position
			way.y = 0.0
			if hot and way.length() > 2.5:
				_drop(foe)
				_wait = 2.0
				return null
			if way.length() < 0.7 or _t > 11.0:
				facing = false
				_begin(foe, "bind", WoundPose.TEND)
				return Vector3.ZERO
			facing = true
			way = FoeTactics.of(foe).go_round(foe, way.normalized() * HAUL, delta)
			_turn_to(foe, to, delta)
			# the man comes after, by his collar
			if to.length() > 0.55:
				var at: Vector3 = foe.global_position + to.normalized() * 0.55
				cas.haul_to(Vector3(at.x, foe.global_position.y, at.z))
			return way
		"bind":
			_turn_to(foe, to, delta)
			if hot and _t < BIND_S * 0.6:
				_drop(foe)
				_wait = 2.0
				return null
			if _t >= BIND_S:
				var c := cas
				_tally("bound")
				_drop(foe)
				c.bound()
				of(c).leave(c, "broke")
			return Vector3.ZERO
	return null


static func _turn_to(foe, to: Vector3, delta: float) -> void:
	if to.length() > 0.1:
		foe.rotation.y = lerp_angle(foe.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 7.0))


## Whether something solid stands between a man lying there and the pilgrim.
static func _hidden(foe, at: Vector3, p: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), p.global_position + Vector3(0, 1.2, 0), 1)
	q.exclude = [foe.get_rid()] + ([p.get_rid()] if p is CollisionObject3D else [])
	return not foe.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ---------------------------------------------------------------- done with fighting

## One of a band is down or dead: any of the rest may lose heart, once half of them are.
static func loss(foe) -> void:
	if not foe.has_meta("band") or not Net.authority():
		return
	var n := int(foe.get_meta("band_n", 0))
	if n < 2:
		return
	var up: Array = _band(foe).filter(func(e): return not e.is_down() and not e.gives_up())
	if up.is_empty() or (n - up.size()) * 2 < n:
		return
	for e in up:
		if not _way_out(e):
			continue   # (0.53 playtest) a gun on him across open ground: running is death, so he fights on
		if randf() < BREAKS[FoeTactics.rule()]:
			of(e).leave(e, "broke")


## Whether one who has lost heart can get away: no pilgrim within WAY_OUT, or none who can see him (he has cover
## at his back to go by). In the open under a pilgrim's gun he fights for his life instead; asked again at the next
## loss, so a band pressed hard still breaks once it can.
const WAY_OUT := 35.0
static func _way_out(foe) -> bool:
	var lvl = foe.get("level")
	if lvl == null or not lvl.has_method("nearest_target"):
		return true
	var p: Node3D = lvl.nearest_target(foe.global_position)
	if p == null or not is_instance_valid(p):
		return true
	if foe.global_position.distance_to(p.global_position) > WAY_OUT:
		return true
	var q := PhysicsRayQueryParameters3D.create(foe.global_position + Vector3(0, 1.2, 0), p.global_position + Vector3(0, 1.2, 0), 1)
	q.exclude = [foe.get_rid()] + ([p.get_rid()] if p is CollisionObject3D else [])
	return not foe.get_world_3d().direct_space_state.intersect_ray(q).is_empty()   # something stands between


func leave(foe, how: String) -> void:
	_drop(foe)
	_begin(foe, how)
	foe._stand_down()


## Off, away from every pilgrim, for good; and once far enough, gone.
func _away(foe, delta: float, p: Node3D, fd: float, speed: float):
	if state == "spared" and _t < 3.5:
		_turn_to(foe, p.global_position - foe.global_position, delta)
		return Vector3.ZERO   # getting up, he looks at the one who bound him
	if fd > GONE or (_t > 30.0 and fd > 60.0 and not foe.sees(p)) or _t > 90.0 and fd > 45.0:
		foe.set_meta("beaten", true)
		foe.die(false)
		return Vector3.ZERO
	if state == "broke" and foe.body and foe.body.bleeds_from("artery") and not foe.body.arms and fd > 25.0:
		# far enough: he ties it off, and runs on
		if foe._care_pose == 0:
			foe.care_pose(WoundPose.TIE_LEG if foe.body.artery_leg else WoundPose.TIE_ARM)
			_went = 0.0
		_went += delta
		if _went >= TIE_S:
			foe.body.close("artery")
			_tally("tie_done")
			foe.care_pose(0)
		return Vector3.ZERO
	foe.care_pose(0)
	var off: Vector3 = foe.global_position - p.global_position
	off.y = 0.0
	return FoeTactics.of(foe).go_round(foe, off.normalized() * speed * (1.15 if state == "broke" else 0.7), delta)
