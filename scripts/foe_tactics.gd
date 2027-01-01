class_name FoeTactics
extends RefCounted
## How a foe that walks on its own legs fights, beyond going straight at its prey (the overhaul's "smarter foes"):
##   - round what stands in its way: a look ahead now and then, and a turn to the nearest clear heading (go_round);
##   - a gunman keeps its range, goes to cover when it is pressed, hurt or reloading, and leans out of it to shoot;
##     outmatched (badly hurt, or alone and hit hard), it falls back from the gunfire instead (gun_want);
##   - one that fights close comes at its prey from behind and the sides, each to its own place about it, and
##     jinks aside from a gun held on it as it comes (close_want);
##   - those that fight close and go for the same prey share the ring about it out between them, each its own place,
##     spaced evenly and kept in the order they stand in, so a pack surrounds its prey instead of queueing in
##     front of it; the forms as well as the people (ring_want, ring_place);
##   - one of the people (the Unlit, the Hearthless) runs clear of a grenade that has come down near it, and steps
##     out of fire on the ground (clear_want); the forms, unmade, do not care, and come on through both;
##   - one of a band that fights close but carries only a knife or a spear (the Hearthless, "hold back") keeps back
##     near the band's guns until they are down, then rushes in (hold_back).
## Cheap by design (the raid's frame budget): nothing here looks at the world every frame. A foe looks ahead a few
## times a second and seeks cover at most once in COVER_EVERY seconds, and all foes together cast at most
## RAYS_A_FRAME rays in one frame; past that a foe goes on as it was and looks again later. One is made for a foe
## the first time it needs one (of), and nothing of it is saved or sent: the host moves the foes.
## How much of it they use goes by the world's "Enemy skill" (WRules.get_rule("skill")): Forgiving foes only take
## cover to reload and never circle behind, Ruthless ones lean out sooner and come from behind more often.

const LOOK_EVERY := 0.3      ## seconds between a foe's looks ahead
const AHEAD := 1.6           ## how far ahead it looks (metres, past its own width)
const KNEE := 0.7            ## how high above its feet it looks (under that it steps or climbs over)
const DETOUR_FOR := 0.9      ## how long it keeps to a way round once it has found one
const TURNS := [0.55, -0.55, 1.1, -1.1, 1.65, -1.65]   ## headings tried round what is ahead, off the one wanted
const COVER_EVERY := 1.6     ## seconds between a gunman's looks for cover
const COVER_NEAR := 3.0      ## cover is something solid this near the spot, between it and the prey
const COVER_UP := 1.25       ## a spot is covered if the prey's chest cannot be seen from this high above its feet
const COVER_LOW := 0.8       ## the same for one who kneels there to see to a wound (FoeCare)
const COVER_KNOWN := 12.0    ## how far it goes for a place it knows will hide it (WCoverSpots)
const COVER_RING := [4.5, 7.0]   ## how far from where it stands it looks for cover
const PEEK_OUT := 1.4        ## how far aside it leans out of cover to shoot
const RAYS_A_FRAME := 24     ## all foes together
const GROUND_UP := 0.7       ## a face this upturned is ground, not a wall
const WANT_FOR := 0.12       ## seconds a chosen way is kept before it is chosen again (nearer than WANT_NEAR, every step)
const WANT_NEAR := 4.0
const RING_NEAR := 14.0      ## within this of its prey one that fights close goes to its own place in the ring
const RING_EVERY := 250      ## (msec) between sharing the places out again
const RING_IN := 2.5         ## each look, it aims this much nearer its prey than it stands, along its own place
const RING_SWING := 0.7      ## (radians) the most it swings round its prey toward its place in one look

static var _frame := -1
static var _rays := 0
## (testing aid) how often each thing has been done since the tests last cleared it
static var counts := {}

var _look_t := 0.0
var _detour := Vector3.ZERO
var _detour_t := 0.0
var _cover := Vector3.INF
var _cover_t := 0.0
var _hide_t := 0.0
var _peek_t := 0.0
var _peek_side := 1.0
var _pressed := 0.0          ## how hard it has been hit of late, as a share of its life (fades)
var _reload_t := 0.0
var _jink_t := 0.0
var _jink := 0.0
var _allies := 1
var _allies_t := 0.0
var _fall_t := 0.0
var _want := Vector3.ZERO    ## the way it last chose, kept for WANT_FOR (the way is chosen a few times a second)
var _want_t := 0.0
var state := ""              ## what it is doing now: "", "cover", "peek", "fall", "hold", "rush", "ring" (for tests, and looks)


## The tactics of one foe, made the first time they are asked for.
static func of(foe: Node) -> FoeTactics:
	var t = foe.get("_tac")
	if t == null:
		t = FoeTactics.new()
		foe.set("_tac", t)
		t._look_t = randf() * LOOK_EVERY   # (so a crowd that rises together does not all look in the same frame)
		t._cover_t = randf() * COVER_EVERY
		t._peek_side = 1.0 if randf() < 0.5 else -1.0
	return t


static func _tally(what: String) -> void:
	counts[what] = int(counts.get(what, 0)) + 1


## A ray against the solid world (layer 1), within the frame's budget. Returns {} when nothing is hit, null when
## the budget is spent (the caller tries again later). Ground (an upturned face) is passed through.
static func _ray(foe: Node3D, a: Vector3, b: Vector3, skip: Array = []):
	var f := Engine.get_physics_frames()
	if f != _frame:
		_frame = f
		_rays = 0
	if _rays >= RAYS_A_FRAME:
		return null
	_rays += 1
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = skip
	q.hit_back_faces = false
	var r := foe.get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and (r.normal as Vector3).y >= GROUND_UP:
		return {}
	return r


static var _rule_frame := -1
static var _rule_v := 1

## The same, for a foe's own nerve (LesserSpeeb.nerve_at).
static func rule() -> int:
	return clampi(_rule(), 0, 2)


## The world's "Enemy skill", looked up once a frame for all foes.
static func _rule() -> int:
	var f := Engine.get_physics_frames()
	if f != _rule_frame:
		_rule_frame = f
		_rule_v = WRules.get_rule("skill") if Game.wasteland else 1
	return _rule_v


## Its feet, under its middle (a foe's origin stands its radius above the ground).
static func _feet(foe: Node3D) -> Vector3:
	return foe.global_position - Vector3(0, float(foe.spec.get("radius", 0.45)), 0)


## Whether a pilgrim is holding a gun on it (looking down the sights, or near enough so, at it).
static func aimed_at(foe: Node3D, p: Node3D) -> bool:
	var lv = foe.level
	if p == null or lv == null or p != lv.player or lv.player.cam == null:
		return false
	var to: Vector3 = foe.global_position - lv.player.cam.global_position
	var d := to.length()
	if d < 0.5:
		return false
	return (-lv.player.cam.global_transform.basis.z).dot(to / d) > 0.965


## The way a pilgrim faces, flat.
static func facing(p: Node3D) -> Vector3:
	var f := Vector3.ZERO
	var c = p.get("cam")
	if c is Camera3D and is_instance_valid(c):
		f = -(c as Camera3D).global_transform.basis.z
	else:
		f = -p.global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


## Struck: it is pressed the harder the more of its life the blow took.
func struck(share: float) -> void:
	_pressed = minf(1.0, _pressed + share)


## Its gun is empty: it wants cover while it loads again.
func reloading(secs: float) -> void:
	_reload_t = secs


# ---------------------------------------------------------------- round what stands in the way

## The way it means to go, turned round what stands ahead of it. Looks ahead now and then; between looks it
## keeps to the way round it found. Flying and floating foes go over things and never ask.
func go_round(foe: Node3D, want: Vector3, delta: float) -> Vector3:
	var flat := Vector3(want.x, 0, want.z)
	var sp := flat.length()
	if sp < 0.5:
		return want
	_detour_t -= delta
	_look_t -= delta
	if _detour_t > 0.0 and _detour != Vector3.ZERO:
		var turned := _detour * sp
		return Vector3(turned.x, want.y, turned.z)
	if _look_t > 0.0:
		return want
	_look_t = LOOK_EVERY
	var d := flat / sp
	var r := float(foe.spec.get("radius", 0.45))
	var a := _feet(foe) + Vector3(0, KNEE, 0)
	var skip := [foe.get_rid()]
	var hit = _ray(foe, a, a + d * (AHEAD + r), skip)
	if hit == null or hit.is_empty():
		_detour = Vector3.ZERO
		return want
	# Something stands ahead. A low thing (clear at head height) it climbs or steps over as before
	var top := a + Vector3(0, 1.3 * maxf(float(foe.spec.get("size", 1.0)), 1.0), 0)
	var over = _ray(foe, top, top + d * (AHEAD + r), skip)
	if over != null and over.is_empty():
		return want
	for off in TURNS:
		var h := d.rotated(Vector3.UP, off)
		var clear = _ray(foe, a, a + h * (AHEAD * 1.5 + r), skip)
		if clear == null:
			return want
		if clear.is_empty():
			_detour = h
			_detour_t = DETOUR_FOR
			_tally("detour")
			return Vector3(h.x * sp, want.y, h.z * sp)
	return want


# ---------------------------------------------------------------- a gunman

## Where a gunman goes: keeps its range, takes cover when pressed, hurt or loading, leans out to shoot, and falls
## back outmatched. `keep` is the range it likes; `side` the way it strafes. Returns the velocity it wants.
func gun_want(foe: Node3D, p: Node3D, fd: float, fdir: Vector3, speed: float, keep: float, side: Vector3, delta: float) -> Vector3:
	_want_t -= delta
	_acc += delta
	if _want_t > 0.0:
		return _want
	_want_t = WANT_FOR
	_want = _gun_want(foe, p, fd, fdir, speed, keep, side, _acc)
	_acc = 0.0
	return _want


var _acc := 0.0   ## the time since the way was last chosen, for the clocks it keeps

func _gun_want(foe: Node3D, p: Node3D, fd: float, fdir: Vector3, speed: float, keep: float, side: Vector3, delta: float) -> Vector3:
	_pressed = maxf(0.0, _pressed - delta * 0.06)
	_reload_t -= delta
	_cover_t -= delta
	_allies_t -= delta
	var rule := _rule()
	if _allies_t <= 0.0:
		_allies_t = 2.0
		_allies = _count_allies(foe, 25.0)
	var hurt_bad: bool = foe.hurt_k() > foe.nerve_at(LesserSpeeb.HURT_BAD)   # (blood, breath and limbs too, not the trunk alone)
	var outmatched := hurt_bad or (_pressed > 0.45 and _allies == 0)
	var wants_cover := _reload_t > 0.0 or (rule >= 1 and (_pressed > 0.12 or hurt_bad or fd < keep * 0.5))
	# Its cover is no good once the prey has gone round it, or it has strayed from it
	if _cover != Vector3.INF:
		var from_p := _cover - p.global_position
		from_p.y = 0.0
		if from_p.length() < 6.0 or _cover.distance_to(foe.global_position) > 14.0:
			_cover = Vector3.INF
	if wants_cover and _cover == Vector3.INF and _cover_t <= 0.0:
		_cover_t = COVER_EVERY
		_cover = _find_cover(foe, p, fd, keep)
		if _cover != Vector3.INF:
			_hide_t = randf_range(1.0, 2.2) * (1.3 if rule == 0 else (0.7 if rule == 2 else 1.0))
			_tally("cover")
	if _cover != Vector3.INF and (wants_cover or _peek_t > 0.0 or _hide_t > 0.0):
		return _cover_want(foe, p, speed, wants_cover, delta)
	_cover = Vector3.INF if not wants_cover else _cover
	if outmatched and fd < keep:
		# No cover to be had and the fight is going against it: back off from the gunfire, weaving, to its range
		# (0.53 playtest: it used to back off for as long as it was hurt, out across the open waste with its back
		# all but turned; past its range there is nowhere better to be, so it stands and fights there, below)
		if state != "fall":
			_tally("fall")
		state = "fall"
		_fall_t = 3.0
		return -fdir * speed * 1.05 + side * speed * 0.5
	state = ""
	if outmatched:
		return side * speed * 0.8   # hurt, at its range and in the open: it holds there, moving across, and shoots
	var aimed := rule >= 1 and aimed_at(foe, p)
	if fd > keep + 6.0:
		return fdir * speed + (side * speed * 0.6 if aimed else Vector3.ZERO)
	if fd < keep - 6.0:
		return -fdir * speed * 0.9 + side * 1.5
	# At its range it moves across, and quicker when a gun is held on it
	return side * speed * (0.95 if aimed else 0.6)


func _cover_want(foe: Node3D, p: Node3D, speed: float, still_wanted: bool, delta: float) -> Vector3:
	var to := _cover - foe.global_position
	to.y = 0.0
	if _peek_t > 0.0:
		# Leaning out to shoot: to one side of the cover, across the line to the prey
		_peek_t -= delta
		state = "peek"
		var across := (p.global_position - _cover).cross(Vector3.UP).normalized() * _peek_side * PEEK_OUT
		var out := _cover + across - foe.global_position
		out.y = 0.0
		if _peek_t <= 0.0:
			_hide_t = randf_range(0.9, 2.0) if still_wanted else 0.0
			if not still_wanted:
				_cover = Vector3.INF
		return out.limit_length(1.0) * speed * 0.7 if out.length() > 0.3 else Vector3.ZERO
	state = "cover"
	if to.length() > 0.6:
		return to.normalized() * speed * 1.1
	# In cover: it waits, loads, and then leans out (the gun can be seen from there)
	_hide_t -= delta
	if _hide_t <= 0.0 and _reload_t <= 0.0:
		_peek_t = randf_range(2.0, 3.2)
		_peek_side = -_peek_side if randf() < 0.4 else _peek_side
		_tally("peek")
	return Vector3.ZERO


## The nearest spot a few steps off that something solid hides from the prey, that it can walk to, and from
## which it is still within reach of a shot. up: how high its own head will be there (one who kneels needs less to
## hide behind). INF when none is found (or the frame's rays are spent).
func _find_cover(foe: Node3D, p: Node3D, fd: float, keep: float, up := COVER_UP) -> Vector3:
	var feet := _feet(foe)
	var chest: Vector3 = p.global_position + Vector3(0, 1.2, 0)
	var away := feet - p.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.BACK
	var skip := [foe.get_rid()]
	if p is CollisionObject3D:
		skip.append((p as CollisionObject3D).get_rid())
	# The ways tried: across the line to the prey first, then a little back, then a little on
	var tries := [PI * 0.5, -PI * 0.5, PI * 0.25, -PI * 0.25, PI * 0.75, -PI * 0.75, 0.0]
	var ring: float = COVER_RING[0] if fd < keep * 1.3 else COVER_RING[1]
	_tally("cover_try")
	var known = _known_cover(foe, p, fd, keep, up, feet, chest, skip)
	if known == null:
		return Vector3.INF
	if known != Vector3.INF:
		_tally("cover_known")
		return known
	for off in tries:
		var spot: Vector3 = feet + away.rotated(Vector3.UP, off) * ring
		var to_p := Vector3(p.global_position.x - spot.x, 0, p.global_position.z - spot.z).length()
		if to_p < 8.0 or to_p > keep + 18.0:
			continue
		var eye := spot + Vector3(0, up, 0)
		var seen = _ray(foe, eye, chest, skip)
		if seen == null:
			return Vector3.INF
		if seen.is_empty() or eye.distance_to(seen.position) > COVER_NEAR or eye.distance_to(seen.position) < 0.5:
			_tally("cover_open" if seen.is_empty() else "cover_far")
			continue
		var way = _ray(foe, feet + Vector3(0, KNEE, 0), spot + Vector3(0, KNEE, 0), skip)
		if way == null:
			return Vector3.INF
		if not way.is_empty():
			continue
		return Vector3(spot.x, foe.global_position.y, spot.z)
	return Vector3.INF


## The nearest place behind something known to hide a body (WCoverSpots: a cart, a wall, a stone, sacks), when it can
## walk straight there, no friend has it already, and it need not run at the prey for it. INF for none, null when the
## frame's rays are spent.
func _known_cover(foe: Node3D, p: Node3D, fd: float, keep: float, up: float, feet: Vector3, chest: Vector3, skip: Array):
	var got = WCoverSpots.near(feet, p.global_position, COVER_KNOWN, 1.4 if up >= COVER_UP else WCoverSpots.LOW)
	if not got is Dictionary:
		return Vector3.INF
	var spot: Vector3 = got.at
	var to_p := Vector2(p.global_position.x - spot.x, p.global_position.z - spot.z).length()
	if to_p < 8.0 or to_p > keep + 18.0 or to_p < fd - 5.0 or absf(spot.y - feet.y) > 2.5:
		return Vector3.INF
	for e in foe.level.enemies:
		if e == foe or not is_instance_valid(e) or not e.is_alive():
			continue
		if (e as Node3D).global_position.distance_squared_to(spot) < 2.2 or (e._tac != null and e._tac._cover != Vector3.INF and e._tac._cover.distance_squared_to(spot) < 2.2):
			return Vector3.INF
	var seen = _ray(foe, spot + Vector3(0, minf(up, float(got.h) - 0.1), 0), chest, skip)
	if seen == null:
		return null
	if seen.is_empty():
		return Vector3.INF   # (he shoots down over it from higher ground)
	var way = _ray(foe, feet + Vector3(0, KNEE, 0), spot + Vector3(0, KNEE, 0), skip)
	if way == null:
		return null
	return Vector3(spot.x, foe.global_position.y, spot.z) if way.is_empty() else Vector3.INF


## How many of its own side stand within reach of it (the living foes, itself not counted).
static func _count_allies(foe: Node3D, reach: float) -> int:
	var n := 0
	var r2 := reach * reach
	for e in foe.level.enemies:
		if e != foe and is_instance_valid(e) and e.is_alive() and (e as Node3D).global_position.distance_squared_to(foe.global_position) < r2:
			n += 1
			if n >= 3:
				break
	return n


# ---------------------------------------------------------------- a pack about its prey

static var _ring_at := -100000
static var _ring_lv: Object = null
static var _ring := {}       ## a foe's instance id -> the angle about its prey of its own place (atan2 of z over x)

## The angle about its prey (atan2(z, x) of the way out from the prey) of this foe's own place in the ring, or NAN
## when it has none (it goes alone at its prey, or it is not one that fights close).
static func ring_place(foe: Node) -> float:
	_share_ring(foe.level)
	return float(_ring.get(foe.get_instance_id(), NAN))


## Shares the ring about each prey out between those that go for it close (LesserSpeeb.rings), a few times a
## second for all foes together: each its own place, evenly spaced, in the order they already stand about the prey
## (so none crosses another's way to its place), the whole ring turned to sit as near as it can to where they stand.
static func _share_ring(lv: Object) -> void:
	var now := Time.get_ticks_msec()
	if lv == _ring_lv and now - _ring_at < RING_EVERY:
		return
	_ring_at = now
	_ring_lv = lv
	_ring.clear()
	if lv == null:
		return
	var by := {}
	var far := (RING_NEAR + 4.0) * (RING_NEAR + 4.0)
	for e in lv.enemies:
		if not is_instance_valid(e) or not e.has_method("rings") or not e.rings():
			continue
		var p = e.get("_prey")
		if p == null or not is_instance_valid(p):
			p = lv.player
		if p == null:
			continue
		var off: Vector3 = (e as Node3D).global_position - (p as Node3D).global_position
		off.y = 0.0
		if off.length_squared() > far:
			continue
		if not by.has(p):
			by[p] = []
		by[p].append([atan2(off.z, off.x), e.get_instance_id()])
	for p in by:
		var ring_of: Array = by[p]
		var n := ring_of.size()
		if n < 2:
			continue
		ring_of.sort_custom(func(a, b): return a[0] < b[0])
		var step := TAU / n
		# The ring's turn: the mean of each one's angle less its place's share of the ring
		var sx := 0.0
		var sz := 0.0
		for i in n:
			var a: float = ring_of[i][0] - i * step
			sx += cos(a)
			sz += sin(a)
		var base := atan2(sz, sx)
		for i in n:
			_ring[ring_of[i][1]] = wrapf(base + i * step, -PI, PI)
		_tally("ring")


## Whether it stands at (or near enough to) its own place in the ring about its prey, or has none: a pack's
## stalkers and crawlers spring only from their own places, so they come at you from all round, not all from in front.
static func in_place(foe: Node3D, p: Node3D) -> bool:
	if _rule() < 1:
		return true
	var a := ring_place(foe)
	if is_nan(a):
		return true
	var off := foe.global_position - p.global_position
	return absf(angle_difference(atan2(off.z, off.x), a)) < RING_SWING


## Where one that fights close goes when it has a place in the ring about its prey: round to its own place as it
## closes, aiming each look a little nearer than it stands, so it comes in on a curve from its own side, and bites
## from there. Null when it has no place, or is too far off for one (it goes as it would).
func ring_want(foe: Node3D, p: Node3D, fd: float, fdir: Vector3, speed: float) -> Variant:
	if _rule() < 1 or fd > RING_NEAR:
		return null
	var a := ring_place(foe)
	if is_nan(a):
		return null
	# It swings round the prey toward its place a step at a time, keeping its distance while its place is far round,
	# and closes once it is nearly there (straight at a place across the ring would take it past the prey's nose)
	var off := foe.global_position - p.global_position
	var cur := atan2(off.z, off.x)
	var diff := angle_difference(cur, a)
	var ang := cur + clampf(diff, -RING_SWING, RING_SWING)
	var r := fd - RING_IN if absf(diff) < RING_SWING else maxf(fd - 0.6, 3.0)
	var at := p.global_position + Vector3(cos(ang), 0.0, sin(ang)) * maxf(1.1, r)   # (in at the bite, on its own side)
	var to := at - foe.global_position
	to.y = 0.0
	state = "ring"
	if to.length() < 0.3:
		return fdir * speed * 0.6
	return to.normalized() * speed

# ---------------------------------------------------------------- clear of a grenade, out of the fire

const CLEAR_EVERY := 0.2     ## seconds between one's looks for a grenade or a fire near it
const CLEAR_PAST := 2.0      ## it runs to this far past a grenade's burst
const GRENADE_R := 6.0       ## a frag's burst (ArmsDB.GRENADES.frag.radius)
const SEEN_DOWN := 6.0       ## a grenade going slower than this has come down (or near enough): it is seen
var _clear_t := 0.0
var _clear_from := Vector3.INF   ## what it runs from just now
var _clear_r := 0.0
var _clear_late := 0.0       ## the moment it takes to see it and move

## One of the people near a grenade that has come down, or standing in fire: the way out of it (away from it, a
## little aside, at a run), until it stands clear. Null when there is nothing to run from. How soon it sees a
## grenade goes by "Enemy skill": Forgiving foes never run from one, Ruthless ones see it in the air.
func clear_want(foe: Node3D, speed: float, delta: float) -> Variant:
	var rule := _rule()
	_clear_t -= delta
	if _clear_t <= 0.0:
		_clear_t = CLEAR_EVERY
		var was := _clear_from
		_clear_from = Vector3.INF
		var at := foe.global_position
		var best := INF
		if rule >= 1:
			for g in Arms.Thrown.live:
				if not is_instance_valid(g) or not g.is_inside_tree():
					continue
				var gp: Vector3 = g.global_position
				var dg := Vector2(gp.x - at.x, gp.z - at.z).length()
				if dg > GRENADE_R + CLEAR_PAST or absf(gp.y - at.y) > 4.0:
					continue
				if (g.linear_velocity as Vector3).length() > SEEN_DOWN and not (rule >= 2 and g.flown() > 0.35):
					continue   # still in the air: not yet seen where it will come down
				if dg < best:
					best = dg
					_clear_from = gp
					_clear_r = GRENADE_R + CLEAR_PAST
		if _clear_from == Vector3.INF:
			for f in FirePool.burning:
				if not is_instance_valid(f) or not f.is_inside_tree():
					continue
				var fp: Vector3 = f.global_position
				var df := Vector2(fp.x - at.x, fp.z - at.z).length()
				if df < float(f.radius) + 0.8 and absf(fp.y - at.y) < 3.0 and df < best:
					best = df
					_clear_from = fp
					_clear_r = float(f.radius) + 1.4
		if _clear_from != Vector3.INF and was == Vector3.INF:
			_clear_late = randf_range(0.15, 0.4) * (0.6 if rule >= 2 else 1.0)
			_tally("clear")
	if _clear_from == Vector3.INF:
		return null
	_clear_late -= delta
	if _clear_late > 0.0:
		return null
	var off := foe.global_position - _clear_from
	off.y = 0.0
	if off.length() > _clear_r:
		_clear_from = Vector3.INF
		return null
	var out := off.normalized() if off.length() > 0.2 else Vector3(cos(_peek_side), 0, sin(_peek_side))
	out = (out + out.cross(Vector3.UP) * _peek_side * 0.3).normalized()
	state = "clear"
	return out * speed * 1.35


# ---------------------------------------------------------------- one that fights close

## Where one that fights close goes: straight on from far off; nearer, to its own place about its prey, behind
## or to the side of where the prey faces; and aside from a gun held on it as it comes. `flank` is its own share
## of the ring (-1..1). Returns the velocity it wants.
func close_want(foe: Node3D, p: Node3D, fd: float, fdir: Vector3, speed: float, flank: float, delta: float, heavy: bool) -> Vector3:
	_want_t -= delta
	_jink_t -= delta
	if _want_t > 0.0 and fd > WANT_NEAR:
		return _want
	_want_t = WANT_FOR
	_want = _close_want(foe, p, fd, fdir, speed, flank, heavy)
	return _want


func _close_want(foe: Node3D, p: Node3D, fd: float, fdir: Vector3, speed: float, flank: float, heavy: bool) -> Vector3:
	var rule := _rule()
	var want := fdir * speed
	if fd <= 12.0:
		var back := -facing(p)
		var spread := 1.0 if rule >= 2 else 1.4   # (a ruthless crowd keeps nearer behind its prey)
		var slot_dir := back.rotated(Vector3.UP, flank * spread * PI * 0.5) if rule >= 1 else Vector3(cos(flank * PI), 0, sin(flank * PI))
		var slot := p.global_position + slot_dir * (1.6 if fd < 4.0 else 4.5)
		var placed := ring_place(foe) if rule >= 1 else NAN
		if not is_nan(placed):
			# One of several on the same prey: its own place in the ring, come to on a curve
			var off := foe.global_position - p.global_position
			var cur := atan2(off.z, off.x)
			var diff := angle_difference(cur, placed)
			var ang := cur + clampf(diff, -RING_SWING, RING_SWING)
			var r := (1.6 if fd < 4.0 else maxf(1.6, fd - RING_IN)) if absf(diff) < RING_SWING else maxf(fd - 0.6, 3.0)
			slot = p.global_position + Vector3(cos(ang), 0.0, sin(ang)) * r
		var to_slot := slot - foe.global_position
		to_slot.y = 0.0
		want = to_slot.normalized() * speed * (1.0 if fd > 3.0 else 0.6)
	# A gun held on it: it jinks from side to side as it closes (the heavy ones just come on)
	if not heavy and rule >= 1 and fd > 4.0 and fd < 25.0 and aimed_at(foe, p):
		if _jink_t <= 0.0:
			_jink_t = randf_range(0.45, 0.9)
			_jink = -signf(_jink) if _jink != 0.0 else (1.0 if randf() < 0.5 else -1.0)
			_tally("jink")
		want += fdir.cross(Vector3.UP) * _jink * speed * 0.75
	return want


## One that fights close in a band with guns (a Hearthless knifeman): while the band's guns still stand it keeps
## back near them, out of the line; when none is left, it rushes in. Returns null to fight as any other.
func hold_back(foe: Node3D, p: Node3D, fd: float, fdir: Vector3, speed: float, delta: float):
	var band = foe.get_meta("band") if foe.has_meta("band") else null
	if band == null:
		return null
	_allies_t -= delta
	if _allies_t <= 0.0:
		_allies_t = 1.0
		_allies = 0
		for e in foe.level.enemies:
			if e != foe and is_instance_valid(e) and e.is_alive() and e.has_meta("band") and e.get_meta("band") == band and str(e.spec.get("role", "")) == "gun":
				_allies += 1
	if _allies == 0:
		if state != "rush":
			_tally("rush")
			state = "rush"
			foe.set_meta("rushing", true)
		return null
	state = "hold"
	var keep := 16.0
	if fd > keep + 4.0:
		return fdir * speed * 0.7
	if fd < keep - 4.0:
		return -fdir * speed * 0.8
	return fdir.cross(Vector3.UP) * sin(foe.get("_t") * 0.7) * speed * 0.4
