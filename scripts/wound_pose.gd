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
