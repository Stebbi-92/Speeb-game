class_name WoundPose
## How a wounded body carries itself (0.46, bible, Gameplay 16: "a leg hit cripples"; what is hurt shows). Laid
## over a drawn form's own gait each time it is posed: a limp, or a leg dragged; the legs gone, and the body
## hauled along on its arms; an arm hanging; the weakness of blood lost, bent and swaying. Nothing here runs for
## a body with no wounds (SculptForm.wound all nought), nor for one the crowd draws.


## Which legs of a form are the bad ones, and which its arms' side: side -1 its left, 1 its right. The hindmost
## leg of that side (two of them, of six legs or more).
static func bad_legs(d: Dictionary, side: float) -> Array:
	var key := "bad_l" if side < 0.0 else "bad_r"
	if d.has(key):
		return d[key]
	var out := []
	for i in d.legs.size():
		if signf(d.legs[i].home.x) == side:
			out.append(i)
	out.sort_custom(func(a, b): return d.legs[a].home.y < d.legs[b].home.y)
	out.resize(mini(out.size(), 2 if d.legs.size() >= 6 else 1))
	d[key] = out
	return out


## The foreleg of that side, for a form that walks on its arms: a hurt arm is a limp there.
static func _bad_fore(d: Dictionary, side: float) -> int:
	if not d.get("arms", []).is_empty() or d.legs.size() < 4:
		return -1
	var best := -1
	for i in d.legs.size():
		if signf(d.legs[i].home.x) == side and (best < 0 or d.legs[i].home.y > d.legs[best].home.y):
			best = i
	return best


## How bad this leg is, 0..1.
static func of_leg(f: SculptForm, li: int) -> float:
	var k := 0.0
	if li in bad_legs(f._d, f.wound_side):
		k = f.wound.x
	if f.wound.z > 0.0 and li == _bad_fore(f._d, f.wound_side):
		k = maxf(k, f.wound.z)
	return k


## A bad leg's stride: shorter, and lower, until it only trails (SculptForm._fix asks before it sets the foot).
static func step(f: SculptForm, li: int, toe: Vector3) -> Vector3:
	var k := of_leg(f, li)
	if k <= 0.0:
		return toe
	var l: Dictionary = f._d.legs[li]
	var e: float = l.end.y
	return Vector3(lerpf(toe.x, l.home.x, 0.6 * k), e + (toe.y - e) * (1.0 - 0.9 * k), lerpf(toe.z, float(l.home.y) - 0.12 * k, 0.6 * k))


## The beat of a limp: quickly off the bad leg, slowly onto it again.
static func beat(f: SculptForm) -> float:
	var bad := bad_legs(f._d, f.wound_side)
	if bad.is_empty() or f.wound.x <= 0.0:
		return 1.0
	return 1.0 + 0.45 * f.wound.x * _on_bad(f, bad[0])


## 1 as the bad leg bears its weight, -1 as the good one does.
static func _on_bad(f: SculptForm, li: int) -> float:
	var gt: Dictionary = f._d.gaits[f.gait]
	if float(gt.v) <= 0.0 or gt.off.size() <= li:
		return 0.0
	return cos(TAU * (fposmod(f.ph + f._off, 1.0) + float(gt.off[li]) - float(gt.duty) * 0.5))


static func pose(f: SculptForm) -> void:
	var d := f._d
	var loc := f._loc
	var glob := f._glob
	var names: Array = d.names
	var w := f.wound
	var leg := w.x
	var back := w.y
	var arm := w.z
	var weak := w.w
	var side := f.wound_side
	var legs: Array = d.legs
	if legs.is_empty():
		_sag(f, weak)
		return
	var two: bool = legs.size() <= 3 or not d.get("arms", []).is_empty() and legs.size() == 2
	var hip: float = d.rest_g[legs[0].idx[0]].y
	var a := (f.ph + f._off) * TAU
	var bad := bad_legs(d, side)
	var on := _on_bad(f, bad[0]) if leg > 0.0 and not bad.is_empty() else 0.0
	var sway := sin(a if f.gait == "stand" else a * 0.5) * 0.05 * weak
	# the body: sunk, rolled to the bad side, and dropped onto it at each step
	var sink := hip * (0.035 * leg + 0.05 * leg * maxf(on, 0.0) + 0.07 * weak)
	var roll := -side * leg * (0.07 + 0.07 * on) + sway
	var pitch := 0.0
	if back > 0.0:
		if two:
			# down on its front, its chest held off the ground on its arms
			sink = lerpf(sink, hip * 0.84, back)
			pitch = 1.3 * back
			roll = lerpf(roll, 0.12 * sin(a), back)
		else:
			sink = lerpf(sink, hip * 0.3, back)
			pitch = -0.3 * back   # its hindquarters down and trailing
	var bi := 0
	loc[bi] = Transform3D(Basis.from_euler(Vector3(pitch, 0, roll)) * (loc[bi] as Transform3D).basis, (loc[bi] as Transform3D).origin - Vector3(0, sink, 0))
	if two:
		_turn(names, loc, "spine", Vector3(0.24 * weak * (1.0 - back) - 0.22 * back, 0, side * leg * 0.06))
		_turn(names, loc, "chest", Vector3(0.2 * weak * (1.0 - back) - 0.2 * back, 0, -side * arm * 0.08))
		_turn(names, loc, "neck", Vector3(0.22 * weak - 0.35 * back * (1.0 - 0.6 * weak), 0, 0))
		_turn(names, loc, "head", Vector3(0.38 * weak - 0.4 * back * (1.0 - 0.6 * weak), 0, sway * 2.0))
	else:
		_turn(names, loc, "neck", Vector3(0.5 * weak + 0.2 * back, 0, 0))
		_turn(names, loc, "head", Vector3(0.35 * weak, 0, sway * 2.0))
	if weak > 0.0:
		# short of breath (blood lost, a lung holed: Anatomy's weak): each breath drawn hard, quicker and deeper as
		# it fails, the chest lifting and the head coming up with it, the flanks heaving on one that goes on four
		var bt := Time.get_ticks_msec() * 0.001 * TAU * (1.0 + 1.2 * weak) + f._off * 9.0
		var heave := maxf(0.0, sin(bt)) * (0.03 + 0.05 * weak)
		_turn(names, loc, "chest" if d.at.has("chest") else "spine", Vector3(-heave * (1.0 if two else 0.6), 0, 0))
		_turn(names, loc, "head", Vector3(-heave * 0.6, 0, 0))
		if not two:
			loc[bi] = Transform3D((loc[bi] as Transform3D).basis, (loc[bi] as Transform3D).origin + Vector3(0, hip * 0.025 * heave / 0.08, 0))
	for i in loc.size():
		var p: int = d.parent[i]
		glob[i] = (glob[p] * loc[i]) if p >= 0 else loc[i]
	# its legs again under the body as it now stands
	var hind := bad_legs(d, -1.0) + bad_legs(d, 1.0) if back > 0.0 else []
	for li in legs.size():
		if f.toes.size() <= li:
			break
		var l: Dictionary = legs[li]
		var toe: Vector3 = f.toes[li][0]
		if l.get("nofoot", false):
			SculptForm._reach(d, l.idx, toe, l.pole, Vector3.INF, loc, glob)
		else:
			SculptForm._reach(d, l.idx, toe + (l.up as Vector3), l.pole, toe, loc, glob)
		if back > 0.0 and (two or li in hind):
			_trail(f, l, back, a)
	for i in d.get("arms", []).size():
		var ar: Dictionary = d.arms[i]
		var s := signf((d.rest_g[ar.idx[0]] as Vector3).x)
		if back > 0.0:
			_haul(f, ar, s, back, a, hip)
		if arm > 0.0 and s == side:
			var hang := Vector3(s * 0.1, -1.0, 0.04 + 0.1 * sin(a) * (0.0 if f.gait == "stand" else 1.0))
			_ease(d, ar.idx[0], hang, arm, loc, glob)
			_ease(d, ar.idx[1], Vector3(s * 0.02, -1.0, 0.12 + 0.12 * sin(a - 0.6) * (0.0 if f.gait == "stand" else 1.0)), arm, loc, glob)
			_ease(d, ar.idx[2], Vector3(0, -1.0, 0.1), arm, loc, glob)
	var gi := names.find("gun")
	if gi >= 0 and back > 0.0 and not f.stowed and d.arms.size() > 1:
		# what it carries goes flat along the ground in its hand
		var h: Transform3D = glob[d.arms[1].idx[2]]
		var flat := Transform3D(Basis(Vector3.UP, 0.25), Vector3(h.origin.x, maxf(h.origin.y, 0.06), h.origin.z))
		var was: Transform3D = glob[gi]
		glob[gi] = Transform3D(Basis(was.basis.get_rotation_quaternion().slerp(flat.basis.get_rotation_quaternion(), back)), was.origin.lerp(flat.origin, back))
		loc[gi] = (glob[d.parent[gi]] as Transform3D).affine_inverse() * glob[gi]
	if f.disarmed and two and d.get("arms", []).size() >= 2 and back <= 0.0:
		# nothing in its hands: one swings, the other is held to its side where it was hurt
		var ct: Transform3D = glob[names.find("chest")]
		for i in 2:
			var ar: Dictionary = d.arms[i]
			var s := signf((d.rest_g[ar.idx[0]] as Vector3).x)
			if s == side:
				SculptForm._reach(d, ar.idx, ct * (Vector3(s * 0.12, -0.26, 0.15) * hip), Vector3(s, -0.3, -0.6), Vector3.INF, loc, glob)
			else:
				var go := 0.0 if f.gait == "stand" else 0.22 * sin(a)
				_ease(d, ar.idx[0], Vector3(s * 0.14, -1.0, go), 1.0, loc, glob)
				_ease(d, ar.idx[1], Vector3(s * 0.04, -1.0, 0.18 + go), 1.0, loc, glob)
				_ease(d, ar.idx[2], Vector3(0, -1.0, 0.12 + go), 1.0, loc, glob)
	if f.care_k > 0.0 and two and d.get("arms", []).size() >= 2:
		_care(f, a)


## What people do for a wound (SculptForm.care; bible, Gameplay 16, "Under fire"): down on one knee, a strap drawn round
## one's own leg or arm and its stick turned; a dressing pressed to one's own body; the same for a friend who lies
## before one; and a friend hauled backward by the collar, bent low.
const TIE_LEG := 1
const TIE_ARM := 2
const PRESS := 3
const TEND := 4
const DRAG := 5
## and what a body does by itself, on its feet: both hands to an opened throat, or doubled over what tears at its belly
const THROAT := 6
const BELLY := 7
const UP := 8        ## getting up: on one knee, a hand to where it hurts (Limp.rise)
const HAIL := 9      ## no wound at all: an open hand held high and waved, by one who would not be shot (WSpared)

static func _care(f: SculptForm, a: float) -> void:
	var d := f._d
	var loc := f._loc
	var glob := f._glob
	var names: Array = d.names
	var what := f.care_now
	var k := smoothstep(0.0, 1.0, f.care_k)
	var legs: Array = d.legs
	var hip: float = d.rest_g[legs[0].idx[0]].y
	var side := f.wound_side
	var L1: float = legs[0]["len"][0]
	var L2: float = legs[0]["len"][1]
	var t := Time.get_ticks_msec() * 0.001 + f._off * 7.0
	var hip_y: float = (glob[legs[0].idx[0]] as Transform3D).origin.y
	var down := hip * 0.1 if what == DRAG else 0.12 * hip if what == BELLY else 0.05 * hip if what == THROAT else 0.0 if what == HAIL else maxf(hip_y - (L1 + 0.07 * hip), 0.0)
	var pitch: float = {TIE_LEG: 0.3, TIE_ARM: 0.12, PRESS: 0.2, TEND: 0.62, DRAG: 0.66, THROAT: 0.35, BELLY: 0.85, HAIL: 0.0}.get(what, 0.2)
	var tug := 0.0
	if what == DRAG:
		tug = maxf(0.0, sin(a * 2.0)) * 0.12   # it heaves with each step
	var root: Transform3D = loc[0]
	loc[0] = Transform3D(Basis(Vector3.RIGHT, pitch * 0.35 * k) * root.basis, root.origin - Vector3(0, down * k, 0))
	_turn(names, loc, "spine", Vector3((pitch * 0.55 - tug) * k, 0, 0))
	_turn(names, loc, "chest", Vector3(pitch * 0.3 * k, 0, 0))
	_turn(names, loc, "head", Vector3((0.0 if what == HAIL else 0.25 if what != DRAG else -0.5) * k, 0, 0))   # (one who drags looks up, to where the shots come from)
	for i in loc.size():
		var p: int = d.parent[i]
		glob[i] = (glob[p] * loc[i]) if p >= 0 else loc[i]
	for li in legs.size():
		var l: Dictionary = legs[li]
		if f.toes.size() <= li:
			break
		var toe: Vector3 = f.toes[li][0]
		var ankle := toe + (l.up as Vector3)
		if what < DRAG or what == UP:
			var h: Vector3 = glob[l.idx[0]].origin
			var g := f._ground(Vector3(h.x, 0, h.z))
			if signf(float(l.home.x)) == side:   # the hurt one is set before it, the other knee goes to the ground
				ankle = ankle.lerp(Vector3(h.x + side * 0.03, float((l.up as Vector3).y) + float(l.end.y) + g, h.z + L1 * 0.8), k)
				toe = ankle - (l.up as Vector3)
			else:
				ankle = ankle.lerp(Vector3(h.x, 0.08 * hip + g, h.z - L2 * 0.93), k)
				toe = toe.lerp(ankle + Vector3(0, -0.07, -0.05) * hip, k)
		SculptForm._reach(d, l.idx, ankle, l.pole, toe, loc, glob)
	var chest: Transform3D = glob[names.find("chest")]
	var gi := names.find("gun")
	var armed := gi >= 0 and not f.stowed and not f.disarmed
	for i in 2:
		var ar: Dictionary = d.arms[i]
		var s := signf((d.rest_g[ar.idx[0]] as Vector3).x)
		var to := Vector3.INF
		var turn := Vector3(cos(t * 5.0), 0.25, sin(t * 5.0)) * 0.045 * hip   # the stick, round and round
		match what:
			TIE_LEG:
				var bad: Dictionary = legs[0] if signf(float(legs[0].home.x)) == side else legs[1]
				var at: Vector3 = (glob[bad.idx[0]].origin as Vector3).lerp(glob[bad.idx[1]].origin, 0.5) + Vector3(0, 0.1 * hip, 0)
				to = at + turn if s != side else at + Vector3(side * 0.09 * hip, -0.05 * hip, 0)
			TIE_ARM:
				var bad: Dictionary = d.arms[0] if signf((d.rest_g[d.arms[0].idx[0]] as Vector3).x) == side else d.arms[1]
				if s != side:
					to = (glob[bad.idx[0]].origin as Vector3).lerp(glob[bad.idx[1]].origin, 0.6) + Vector3(-side * 0.03, 0, 0.09) * hip + turn
				else:
					to = glob[ar.idx[0]].origin + Vector3(s * 0.12, -0.3, 0.32) * hip
			PRESS, UP:
				to = chest * Vector3(s * 0.035 * hip + side * 0.05 * hip, (-0.12 - 0.05 * s) * hip, (0.2 + 0.012 * sin(t * 4.0)) * hip)
			TEND:
				to = Vector3(s * 0.09 * hip, (0.24 + 0.03 * sin(t * 6.0 + (PI if s > 0.0 else 0.0))) * hip, 0.55 * hip)
			DRAG:
				to = Vector3(s * 0.09 * hip, (0.46 + tug) * hip, 0.5 * hip)
			THROAT:
				to = glob[names.find("neck")] * (Vector3(s * 0.05, 0.03 - 0.03 * s, 0.1 + 0.006 * sin(t * 13.0)) * hip)
			BELLY:
				to = chest * (Vector3(s * 0.07, -0.26 - 0.04 * s, 0.17) * hip)
			HAIL:
				if i == 1:
					continue   # (its other hand: the one that held the gun is made to close about it)
				to = (glob[ar.idx[0]].origin as Vector3) + Vector3(s * (0.24 + 0.13 * sin(t * 5.0)), 0.4, 0.14) * hip
		if i == 1 and armed and what >= THROAT:   # what it carries hangs from that hand, forgotten
			to = (glob[ar.idx[0]].origin as Vector3) + Vector3(s * 0.16, -0.62, 0.16) * hip
		var hand: Vector3 = glob[ar.idx[2]].origin
		SculptForm._reach(d, ar.idx, hand.lerp(to, k), Vector3(s, -0.5, -0.5), Vector3.INF, loc, glob)
	if armed:
		# both its hands are wanted: what it carries hangs down its back
		var slung := chest * Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0.0, 0.0)) * Basis(Vector3.UP, 0.5), Vector3(0.02, -0.12, -0.21) * hip)
		if what >= THROAT:
			var h: Transform3D = glob[d.arms[1].idx[2]]
			slung = Transform3D(Basis.from_euler(Vector3(1.15, 0.15, 0.0)), h * Vector3(0, -0.07 * hip, 0))
		var was: Transform3D = glob[gi]
		glob[gi] = Transform3D(Basis(was.basis.get_rotation_quaternion().slerp(slung.basis.get_rotation_quaternion(), k)), was.origin.lerp(slung.origin, k))
		loc[gi] = (glob[d.parent[gi]] as Transform3D).affine_inverse() * glob[gi]


static func _turn(names: Array, loc: Array, n: String, r: Vector3) -> void:
	var i := names.find(n)
	if i >= 0 and r != Vector3.ZERO:
		var t: Transform3D = loc[i]
		loc[i] = Transform3D(t.basis * Basis.from_euler(r), t.origin)


## A bone eased from where it points toward dir.
static func _ease(d: Dictionary, i: int, dir: Vector3, k: float, loc: Array, glob: Array) -> void:
	var now: Vector3 = (glob[i] as Transform3D).basis * (d.axis[i] as Vector3)
	dir = dir.normalized()
	var to := now.lerp(dir, k) if k < 1.0 else dir
	if to.length() < 0.05:
		to = dir
	SculptForm._aim(i, d.parent_i[i], d.axis[i], to, loc, glob)


## A leg with nothing in it, drawn along behind.
static func _trail(f: SculptForm, l: Dictionary, k: float, a: float) -> void:
	var d := f._d
	var s := signf(l.home.x)
	var hip: Vector3 = f._glob[l.idx[0]].origin
	var L1: float = l["len"][0]
	var L2: float = l["len"][1]
	var y0: float = f._ground(Vector3(l.home.x, 0, hip.z - L1)) + 0.07 * (L1 + L2)
	var drop := clampf((hip.y - y0) / (L1 + L2), -0.3, 0.75)
	var out := s * (0.1 + 0.03 * sin(a))
	_ease(d, l.idx[0], Vector3(out, -drop - 0.06, -1.0), k, f._loc, f._glob)
	_ease(d, l.idx[1], Vector3(out * 0.6, -drop + 0.06, -1.0), k, f._loc, f._glob)
	_ease(d, l.idx[2], Vector3(s * 0.3, -0.12, -1.0), k, f._loc, f._glob)


## Arm over arm: one hand set ahead and drawn back under it, then the other.
static func _haul(f: SculptForm, ar: Dictionary, s: float, k: float, a: float, hip: float) -> void:
	var d := f._d
	var sh: Vector3 = f._glob[ar.idx[0]].origin
	var ph := a + (0.0 if s < 0.0 else PI)
	var reach: float = (d.rest_g[ar.idx[1]] as Vector3).distance_to(d.rest_g[ar.idx[0]]) + (d.rest_g[ar.idx[2]] as Vector3).distance_to(d.rest_g[ar.idx[1]])
	var to := Vector3(sh.x + s * 0.12 * reach, 0, sh.z + reach * (0.5 + 0.35 * cos(ph)))
	to.y = f._ground(to) + 0.05 * hip + 0.12 * hip * maxf(0.0, sin(ph) * -1.0)
	var hand: Vector3 = f._glob[ar.idx[2]].origin
	SculptForm._reach(d, ar.idx, hand.lerp(to, k), Vector3(s, 0.6, -0.4), Vector3.INF, f._loc, f._glob)
	_ease(d, ar.idx[2], Vector3(0, -0.1, 1), k, f._loc, f._glob)


## One with no legs to stand on (it flies): weak, it hangs lower and rolls.
static func _sag(f: SculptForm, weak: float) -> void:
	var t: Transform3D = f._loc[0]
	var a := (f.ph + f._off) * TAU
	f._loc[0] = Transform3D(Basis.from_euler(Vector3(0.15 * weak, 0, 0.16 * weak * sin(a) + 0.1 * f.wound.z * f.wound_side)) * t.basis, t.origin)
	_turn(f._d.names, f._loc, "head", Vector3(0.4 * weak, 0, 0))
	for i in f._loc.size():
		var p: int = f._d.parent[i]
		f._glob[i] = (f._glob[p] * f._loc[i]) if p >= 0 else f._loc[i]


## An imported body has bones of its own naming: it is carried whole, tipped to the bad side, dipping at each
## step, and lower as it weakens. at: the body's node; rest: its place unhurt; tall: its height; walked: how far
## it has gone (m), so its dips keep time with its steps.
static func carry(at: Node3D, rest: Transform3D, w: Vector4, side: float, tall: float, walked: float) -> void:
	var beat_ := sin(walked * PI / maxf(tall * 0.45, 0.1))
	var weak := w.w
	var sw := sin(Time.get_ticks_msec() * 0.0016) * 0.04 * weak
	var r := Basis.from_euler(Vector3(0.1 * weak - 0.18 * w.y, 0, -side * maxf(w.x, w.z * 0.5) * (0.06 + 0.05 * beat_) + sw))
	at.transform = Transform3D(r * rest.basis, rest.origin - Vector3(0, tall * (0.02 * w.x * (1.0 + maxf(beat_, 0.0)) + 0.14 * w.y + 0.03 * weak), 0))


# ---------------------------------------------------------------- struck, and reeling

## A round or a blow going home on a drawn body (bible, Gameplay 16, "a round strikes a place"; the juice table, "the
## form staggers"): the part it met is knocked along the round's way and springs back, over about half a second. A
## head snaps over, a chest is driven back and the shoulders fold round it, an arm is flung from what it held, a leg
## buckles under the body. Owners tip the whole body as well (LesserSpeeb.flinch); this is what its joints do.
## at, way: where the round went in and the way it went, in the world; k: how hard, 0..1.
const JOLT_S := 0.55   ## how long a jolt lasts, all told

static func struck(f: SculptForm, at: Vector3, way: Vector3, k: float) -> void:
	var d := f._d
	if f.dead or f.limp or f.far or f._glob.size() != d.names.size() or k <= 0.0:
		return
	var inv := f.global_transform.affine_inverse()
	var p := inv * at
	var w := inv.basis * way
	if w.length() < 1e-4:
		return
	w = w.normalized()
	# the bone whose length passes nearest where it went in (what it carries is not struck through its hand)
	var parent: Array = d.parent
	var gun: int = d.at.get("gun", -1)
	var best := -1
	var bd := INF
	for i in parent.size():
		if i == gun:
			continue
		var a: Vector3 = (f._glob[i] as Transform3D).origin
		var kid := parent.find(i)
		if kid == gun and gun >= 0:
			kid = -1
		var b: Vector3 = (f._glob[kid] as Transform3D).origin if kid >= 0 else a + (f._glob[i] as Transform3D).basis * (d.axis[i] as Vector3) * 0.1
		var dd := Geometry3D.get_closest_point_to_segment(p, a, b).distance_squared_to(p)
		if dd < bd:
			bd = dd
			best = i
	if best < 0:
		return
	if best == 0:
		best = int(d.at.get("spine", d.at.get("chest", 0)))   # (the root is the trunk's middle: the trunk takes it)
	var strong := clampf(k, 0.0, 1.0)
	if f.jolt_ms > 0 and Time.get_ticks_msec() - f.jolt_ms < 90:
		strong = maxf(strong, f.jolt_k)   # (a burst or a load of shot: one knock, the hardest of them)
	f.jolt_bone = best
	f.jolt_at = p
	f.jolt_way = w
	f.jolt_k = strong
	f.jolt_ms = Time.get_ticks_msec()


## How far into its jolt it is: out fast, back slower, a little past where it was, then still. 0 when it is done.
static func _jolt_now(f: SculptForm) -> float:
	var t := (Time.get_ticks_msec() - f.jolt_ms) * 0.001
	if t >= JOLT_S:
		f.jolt_ms = 0
		return 0.0
	var out := sin(minf(t / 0.05, 1.0) * PI * 0.5) * exp(-maxf(t - 0.05, 0.0) / 0.11)
	var back := 0.18 * sin(clampf((t - 0.14) / (JOLT_S - 0.14), 0.0, 1.0) * PI)
	return out - back


## Laid over its pose (after WoundPose.pose) while it is struck or reeling.
static func react(f: SculptForm) -> void:
	var d := f._d
	if f._glob.size() != d.names.size():
		return
	var spread := 0.0
	var again := false
	if f.reel > 0.0:
		spread = _reel(f, smoothstep(0.0, 1.0, f.reel))
		again = true
	if f.jolt_ms > 0:
		var e := _jolt_now(f)
		if e != 0.0:
			_jolt(f, e * f.jolt_k)
			again = true
	if again and not d.legs.is_empty():
		# (whatever moved above the hips, the feet stay where they stood and the legs reach them)
		_regather(f)
		_legs_again(f, spread)


## The struck bone knocked along the round's way, and the two above it a little with it; a leg gives instead.
static func _jolt(f: SculptForm, e: float) -> void:
	var d := f._d
	var i := f.jolt_bone
	if i < 0 or i >= d.names.size():
		return
	var nm: String = d.names[i]
	for li in d.legs.size():
		if i in d.legs[li].idx:
			# a leg struck gives under the body: it drops toward that side and is knocked the round's way, the
			# knee bending (its foot stays where it stood), and the trunk bows to it
			var s := signf(float(d.legs[li].home.x))
			var hip: float = d.rest_g[d.legs[0].idx[0]].y
			var r: Transform3D = f._loc[0]
			f._loc[0] = Transform3D(Basis.from_euler(Vector3(0.16 * e * f.jolt_way.z, 0, -s * 0.14 * e)) * r.basis, r.origin - Vector3(0, hip * 0.11 * absf(e), 0))
			_turn(d.names, f._loc, "chest", Vector3(0.2 * e, 0, 0))
			_turn(d.names, f._loc, "neck", Vector3(0.15 * e, 0, 0))
			return
	# how far it swings: a head snaps, a trunk gives less, a limb is flung furthest
	var how := 0.5
	if nm in ["head", "neck", "jaw", "crown"]:
		how = 0.75
	elif nm in ["spine", "chest", "pelvis", "abdomen", "body"]:
		how = 0.35
	else:
		for ar in d.get("arms", []):
			if i in ar.idx:
				how = 1.0
	var pivot: Vector3 = (f._glob[i] as Transform3D).origin
	var arm := f.jolt_at - pivot
	if arm.length() < 0.04:
		arm = (f._glob[i] as Transform3D).basis * (d.axis[i] as Vector3) * 0.1   # (struck at its joint: the bone's length takes it)
	var ax := arm.cross(f.jolt_way)
	if ax.length() < 1e-4:
		ax = Vector3.UP.cross(f.jolt_way)
	if ax.length() < 1e-4:
		return
	ax = ax.normalized()
	var share := 1.0
	var b := i
	for step in 3:
		if b <= 0:
			break
		if step > 0:
			var in_leg := false
			for l in d.legs:
				in_leg = in_leg or b in l.idx
			if in_leg:
				break
		_swing(f, b, ax, how * share * e)
		share *= 0.45
		b = int(d.parent[b])
	# a trunk struck hard: the shoulders fold round it, the head goes with the blow
	if how == 0.35:
		_turn(d.names, f._loc, "neck", Vector3(0.25 * e, 0, 0))
		_regather(f)


## A bone turned about its own joint by ang about ax (in the form's own space), all below it following.
static func _swing(f: SculptForm, i: int, ax: Vector3, ang: float) -> void:
	var g: Transform3D = f._glob[i]
	var ng := Transform3D(Basis(ax, ang) * g.basis, g.origin)
	var p: int = f._d.parent[i]
	f._loc[i] = ((f._glob[p] as Transform3D).affine_inverse() * ng) if p >= 0 else ng
	_regather(f)


## Reeling from a heavy blow, a cord struck or the skull rung (its owner's stagger): it sways on its feet round and
## round, knees soft, head lolling; one on two legs throws its arms out to keep its balance, one on four spreads its
## feet and hangs its head, shaking it. Hands back how far its feet are spread (of a leg's length).
static func _reel(f: SculptForm, r: float) -> float:
	var d := f._d
	var names: Array = d.names
	var t := Time.get_ticks_msec() * 0.001 + f._off * 5.0
	var legs: Array = d.legs
	if legs.is_empty():
		var rt: Transform3D = f._loc[0]
		f._loc[0] = Transform3D(Basis.from_euler(Vector3(0.18 * r * sin(t * 2.1), 0, 0.25 * r * sin(t * 2.7))) * rt.basis, rt.origin)
		_turn(names, f._loc, "head", Vector3(0.3 * r, 0, 0))
		_regather(f)
		return 0.0
	var hip: float = d.rest_g[legs[0].idx[0]].y
	var two: bool = legs.size() <= 3 or not d.get("arms", []).is_empty() and legs.size() == 2
	var root: Transform3D = f._loc[0]
	var roll := (0.11 if two else 0.07) * r * sin(t * 2.6)
	var pitch := r * ((0.07 if two else 0.04) * sin(t * 1.7 + 0.6) + (0.05 if two else 0.0))
	f._loc[0] = Transform3D(Basis.from_euler(Vector3(pitch, 0.05 * r * sin(t * 1.3), roll)) * root.basis, root.origin - Vector3(0, hip * (0.08 if two else 0.05) * r, 0))
	if two:
		_turn(names, f._loc, "spine", Vector3(0.06 * r, 0, -roll * 0.6))
		_turn(names, f._loc, "neck", Vector3(0.18 * r, 0, 0))
		_turn(names, f._loc, "head", Vector3(0.22 * r + 0.1 * r * sin(t * 2.2), 0.15 * r * sin(t * 1.1), 0.32 * r * sin(t * 2.6 - 0.9)))
	else:
		_turn(names, f._loc, "neck", Vector3(0.35 * r, 0, 0))
		_turn(names, f._loc, "head", Vector3(0.2 * r, 0.3 * r * sin(t * 7.0) * (0.55 + 0.45 * sin(t * 0.9)), 0.12 * r * sin(t * 2.6)))
	_regather(f)
	if two:
		var armed: bool = d.at.has("gun") and not f.stowed and not f.disarmed
		var arms: Array = d.get("arms", [])
		for ai in arms.size():
			var ar: Dictionary = arms[ai]
			var s := signf((d.rest_g[ar.idx[0]] as Vector3).x)
			if armed and ai == 1:
				continue   # (its gun hand keeps its grip; the other lets go and goes out)
			var flail := 0.18 * sin(t * 2.6 + (0.0 if s < 0.0 else PI))
			_ease(d, ar.idx[0], Vector3(s * 0.8, -0.55 + flail, 0.2), r * 0.85, f._loc, f._glob)
			_ease(d, ar.idx[1], Vector3(s * 0.55, -0.2 + flail, 0.5), r * 0.85, f._loc, f._glob)
	return 0.0 if two else 0.14 * r


## Every bone's place in its own space again, from the local poses.
static func _regather(f: SculptForm) -> void:
	var par: Array = f._d.parent
	for i in f._loc.size():
		var p: int = par[i]
		f._glob[i] = (f._glob[p] * f._loc[i]) if p >= 0 else f._loc[i]


## Its legs reaching their feet again under the body as it now stands; spread: feet set out to the sides, by so
## much of each leg's length.
static func _legs_again(f: SculptForm, spread: float) -> void:
	var d := f._d
	for li in d.legs.size():
		if f.toes.size() <= li:
			break
		var l: Dictionary = d.legs[li]
		var toe: Vector3 = f.toes[li][0]
		if spread > 0.0:
			toe += Vector3(signf(float(l.home.x)) * spread * (float(l["len"][0]) + float(l["len"][1])), 0, 0)
		if l.get("nofoot", false):
			SculptForm._reach(d, l.idx, toe, l.pole, Vector3.INF, f._loc, f._glob)
		else:
			SculptForm._reach(d, l.idx, toe + (l.up as Vector3), l.pole, toe, f._loc, f._glob)
