class_name Limp
extends Node
## A body gone limp (0.46, bible, Gameplay 16: a brain hit drops a body at once): from the frame
## the nerves stop, nothing holds it up, and it goes down under gravity as a string of joints. Each main bone is a
## point; points keep their distances (a trunk holds its shape, a knee folds one way only, a neck and an elbow so
## far), find the ground under them, and the bones are turned to follow. No physics bodies, no clips, no chance in
## it: the same blow on the same pose falls the same way. It works on the forms drawn in code (SculptForm) and on
## any imported skeleton, two legs or eight.
##
## Lengths never change: every bone is only turned under its parent, and the first alone is moved, so no limb is
## drawn out however hard the points are pulled.
##
## At most MAX_LIVE fall at once, and none begins past NEAR; its owner gives the rest a plain fall timed the same
## way (see LesserSpeeb._drop_plain). Once it lies still it costs nothing.

const G := 9.8
const MAX_LIVE := 6        ## bodies falling by their joints at once (the knocked out are let over it: see start)
const NEAR := 32.0         ## from the eye, unaided: past it a drawn form is the crowd's anyway. A scope brings it nearer (near)
const STEP := 1.0 / 60.0
const RISE := 0.4 * STEP
const ROLL := 16.0
const ITER := 7            ## times the distances are put right each step
const MOST := 24           ## points to a body, about
const SETTLE := 1.4        ## longest it may stir after the time its fall should have taken

static var live := 0       ## falling now
static var started := 0    ## (for the tests) begun in all
static var refused := 0    ## (for the tests) turned away: too many falling, too far, or no bones to go by
static var worst_us := 0   ## (for the tests) the dearest frame of one body

var sk: Skeleton3D
var form: SculptForm
var resting := false       ## it lies still
var t := 0.0               ## seconds since it went limp
var fall_s := 0.0          ## what sqrt(2h/g) gives for its head
var _hist := PackedFloat32Array()    # (for the tests) how high its head was, each step
var _h0 := 0.0                       # (how high its head was, let go)
var _mark := 0                       # (the point that tells it: the head; the trunk, of those that go on many legs)
var _lean := Vector3.FORWARD
var _normal := Vector3.UP   # the ground's, under it
var landed_s := -1.0       ## when its head first touched the ground
var used_us := 0           ## (for the tests) what it has cost in all
var frames := 0
var ground := Callable()   ## (x, z) -> the ground's height there
var moved := Callable()    ## called as it falls, for an owner whose head or marks ride it
var keep_hits := false     ## its hit shapes follow it down (one knocked out may still be struck)

var _P := PackedVector3Array()      # where each point is, in the world
var _Q := PackedVector3Array()      # and was a step ago
var _W := PackedFloat32Array()      # how lightly it is moved (a trunk heavy, a hand light)
var _R := PackedFloat32Array()      # its flesh about it: how near the ground it comes
var _GY := PackedFloat32Array()     # the ground under it, looked up in turn
var _bone := PackedInt32Array()     # its bone, or -1 (the end of a last bone)
var _up := PackedInt32Array()       # the point it hangs from
var _k1 := PackedInt32Array()       # the points its bone is turned by: two for a trunk, one for a limb
var _k2 := PackedInt32Array()
var _d1 := PackedVector3Array()     # where the first lay from it when it fell
var _f0: Array[Quaternion] = []     # the frame of the two, turned back
var _g0: Array[Quaternion] = []     # its bone's own turn in the world when it fell
var _pg0: Array[Quaternion] = []    # (turned back) its parent bone's
var _off := PackedVector3Array()    # where it lay from the point it hangs from, when it fell
var _rot: Array[Quaternion] = []    # how far it has turned since
var _pos := PackedVector3Array()    # where its bone is drawn (its lengths true)
var _LA := PackedInt32Array()       # the distances kept: from, to, least, most
var _LB := PackedInt32Array()
var _LN := PackedFloat32Array()
var _LX := PackedFloat32Array()
var _hinge: Array = []              # [hip, knee, ankle, which way it bends (when it fell), the trunk point it goes by]
var _ext := {}                      # trunk point -> its flesh's outline, on its bone's own axes (_outline)
var _head := -1
var _loose := -1                    # what it carried, let go: a point at its grip and the next at its end
var _loose_bone := -1
var _owner := PackedInt32Array()
var _acc := 0.0
var _turn := 0
var _parts := PackedInt32Array()    # the points whose bones are turned by two others
var _between := {}                  # a trunk's other points -> the two parts either side
var _ghost := {}                    # the stays (_waist)
var _limbs := PackedInt32Array()    # the links that are its limbs', and their true least lengths
var _limb_n := PackedFloat32Array()
var _slack := true
var _was := PackedVector3Array()
var _level := PackedInt32Array()    # (many legs) its trunk's points: it comes down flat on its belly
var _two := false                   # it stood on two legs
var _sides: Array = []              # (on four) what stands out to either side of its trunk, and which side: it rolls over by them
var _props := false                 # many-legged: its legs would stand it up like a table
var _tmax := 3.0
var _counted := false
var _wall_n := Vector3.ZERO         # a wall before it: it leans there and slides down, not through
var _wall_d := 0.0
var _rise := -1.0
var _rise_s := 1.0
var _kneels := false
var _by := 1.0                      # by what share of its rise its bones are where its form has them
var _from: Array = []


## Lets this body go. opt: form (its SculptForm, if it is one), ground ((x, z) -> height), push (the blow's way and
## strength, m/s: small), vel (how it was moving), force (one knocked out: it falls so even far or among many).
## Null when too many are falling, it is too far to see, or it has no bones to go by.
static func start(s: Skeleton3D, opt := {}) -> Limp:
	if s == null or not s.is_inside_tree() or s.get_bone_count() < 3:
		refused += 1
		return null
	var force: bool = opt.get("force", false)
	var cam := s.get_viewport().get_camera_3d()
	if not force and (live >= MAX_LIVE or (cam and cam.global_position.distance_to(s.global_position) > near(cam))):
		refused += 1
		return null
	var l := Limp.new()
	l.sk = s
	l.form = opt.get("form")
	l.ground = opt.get("ground", Callable())
	l.process_priority = 10   # after whatever else would pose it
	if not l._begin(opt.get("push", Vector3.ZERO), opt.get("vel", Vector3.ZERO)):
		l.free()
		refused += 1
		return null
	s.add_child(l)
	l._count(true)
	started += 1
	return l


## How far off a body still falls by its joints: as far as this eye sees it as large as one at NEAR, unaided. So one
## shot through a scope, 200 m away, goes down as one shot at the gate does.
static func near(cam: Camera3D) -> float:
	return NEAR * clampf(tan(deg_to_rad(37.5)) / tan(deg_to_rad(cam.fov) * 0.5), 1.0, 12.0)


func _count(on: bool) -> void:
	if on != _counted:
		_counted = on
		live += 1 if on else -1


func _exit_tree() -> void:
	_count(false)


# ---------------------------------------------------------------- made once, as it goes limp

## Which bones carry it: [bone, ...] parents first, and the first of them.
func _choose(at: PackedVector3Array) -> Array:
	var n := sk.get_bone_count()
	var under := PackedInt32Array()   # how many bones are below each
	under.resize(n)
	var order := []
	var stack := Array(sk.get_parentless_bones())
	while not stack.is_empty():
		var b: int = stack.pop_back()
		order.append(b)
		for c in sk.get_bone_children(b):
			stack.append(c)
	for i in range(order.size() - 1, -1, -1):
		var b: int = order[i]
		under[b] += 1
		var p := sk.get_bone_parent(b)
		if p >= 0:
			under[p] += under[b]
	# The first: past the empty roots an imported rig stands on, to the bone where its body parts
	var root: int = sk.get_parentless_bones()[0]
	for b in sk.get_parentless_bones():
		if under[b] > under[root]:
			root = b
	if form == null:
		var going := true
		while going:
			going = false
			for c in sk.get_bone_children(root):
				if under[c] >= 0.85 * (under[root] - 1) and under[c] > 6:
					root = c
					going = true
					break
	var must := {}
	if form:
		for l in form._d.legs + form._d.get("arms", []):
			for b in l.idx:
				must[b] = true
		must[form._d.names.find("head")] = true
	else:
		for b in Slump.roles_of(sk).values():
			must[b] = true
	var bb := AABB(at[root], Vector3.ZERO)
	for b in order:
		bb = bb.expand(at[b])
	var least := bb.size.length() * 0.05
	var out := []
	for tries in 6:
		out = [root]
		_owner.resize(n)
		_owner.fill(-1)
		_owner[root] = 0
		for b in order:
			if b == root:
				continue
			var p := sk.get_bone_parent(b)
			var o := _owner[p] if p >= 0 else -1
			if o < 0:
				continue   # (beside its body: a helper, or a control nothing is drawn by)
			if form and b == _loose_bone:
				_owner[b] = o
				continue
			if must.has(b) and at[b].distance_to(at[out[o]]) > 0.01 or at[b].distance_to(at[out[o]]) > least:
				_owner[b] = out.size()
				out.append(b)
			else:
				_owner[b] = o
		if out.size() <= MOST:
			break
		least *= 1.4
	return out


## The points of a trunk part's flesh that stand out furthest, any way it may be turned: [[place, thickness], ...]
## on its bone's own axes.
static func _outline(cs: Array, k: float) -> Array:
	var out := []
	var had := {}
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x == 0 and y == 0 and z == 0 or absi(x) + absi(y) + absi(z) == 2:
					continue
				var d := Vector3(x, y, z).normalized()
				var best := -INF
				var got := []
				for c in cs:
					for q in [[c[0], c[2]], [c[1], c[3]]]:
						var s := (q[0] as Vector3).dot(d) + float(q[1])
						if s > best:
							best = s
							got = [(q[0] as Vector3) * k, float(q[1]) * k]
				if not had.has(got[0]):
					had[got[0]] = true
					out.append(got)
	return out


func _begin(push: Vector3, vel: Vector3) -> bool:
	var S := sk.global_transform
	var n := sk.get_bone_count()
	var at := PackedVector3Array()
	at.resize(n)
	var turn: Array[Quaternion] = []
	turn.resize(n)
	for b in n:
		var g := S * sk.get_bone_global_pose(b)
		at[b] = g.origin
		turn[b] = g.basis.get_rotation_quaternion()
		if not g.origin.is_finite():
			return false
	var names: Array = form._d.names if form else []
	if form and not form.stowed:
		_loose_bone = names.find("gun")
	var chosen := _choose(at)
	if chosen.size() < 3:
		return false
	var k := S.basis.get_scale().x if form else 1.0
	# The points, and what hangs from what
	var kids := []
	for i in chosen.size():
		var b: int = chosen[i]
		var u := _owner[sk.get_bone_parent(b)] if i > 0 else -1
		_point(at[b], b, u, turn[b], turn[sk.get_bone_parent(b)] if sk.get_bone_parent(b) >= 0 else S.basis.get_rotation_quaternion())
		kids.append([])
		if u >= 0:
			kids[u].append(i)
	var hb := names.find("head") if form else -1
	if hb < 0:
		for b in n:
			if _owner[b] >= 0 and "head" in sk.get_bone_name(b).to_lower():
				hb = b
				break
	_head = _owner[hb] if hb >= 0 else -1
	var tall := 0.0
	for i in chosen.size():
		for j in i:
			tall = maxf(tall, _P[i].distance_to(_P[j]))
	# The flesh about each, from the parts it was made of; an imported body's by its size
	var caps := {}
	if form:
		for c in form._d.caps:
			var bi: int = names.find(c[0])
			if bi == _loose_bone or maxf(c[3], c[4]) < 0.012:
				continue   # (nor what is too fine to hold it off the ground: a thread, a drip, a claw)
			var o := _owner[bi] if bi >= 0 else -1
			if o >= 0:
				if not caps.has(o):
					caps[o] = []
				# (where each part is as it stands now, on the axes of the bone that carries it)
				var g0: Vector3 = form._d.rest_g[bi]
				var into := turn[chosen[o]].inverse()
				var from := into * (at[bi] - at[chosen[o]]) / k
				into = into * turn[bi]
				caps[o].append([from + into * ((c[1] as Vector3) - g0), from + into * ((c[2] as Vector3) - g0), float(c[3]), float(c[4])])
	var trunk := {}
	var x := maxi(_head, 0)
	while x >= 0:
		trunk[x] = true
		x = _up[x]
	for i in chosen.size():
		if kids[i].size() >= 2:
			trunk[i] = true
	var most := chosen.size()
	for i in most:
		_R[i] = tall * 0.035
		if caps.has(i):
			var sum := 0.0
			for c in caps[i]:
				sum += c[2] + c[3]
			_R[i] = sum / (2.0 * caps[i].size()) * k
			if trunk.has(i):
				_ext[i] = _outline(caps[i], k)
		elif trunk.has(i):
			_R[i] = tall * 0.075
		_W[i] = 1.0 if trunk.has(i) else (1.4 if trunk.has(_up[i]) else 5.0)
	# A last bone's far end (a foot's toe, a skull's brow), so it lies down too
	for i in most:
		if not kids[i].is_empty():
			continue
		var b: int = chosen[i]
		var far := Vector3.ZERO
		var rad := _R[i]
		if form:
			var best := 0.0
			for c in caps.get(i, []):
				for q in [[c[0], c[2]], [c[1], c[3]]]:
					if (q[0] as Vector3).length() > best:
						best = (q[0] as Vector3).length()
						far = turn[b] * (q[0] as Vector3) * k
						rad = float(q[1]) * k
			var line := (turn[b].inverse() * far).normalized()
			for c in caps.get(i, []):
				for q in [[c[0], c[2]], [c[1], c[3]]]:
					var v: Vector3 = q[0]
					if v.dot(line) > 0.5 * best:
						rad = maxf(rad, ((v - line * v.dot(line)).length() * 0.8 + float(q[1])) * k * 0.9)
		else:
			for c in n:
				if _owner[c] == i and at[c].distance_to(at[b]) > far.length():
					far = at[c] - at[b]
			if far.length() < tall * 0.04:
				far = (at[b] - _P[_up[i]]).normalized() * tall * 0.07 if _up[i] >= 0 else Vector3.ZERO
			rad *= 0.6
		if far.length() < 0.03:
			continue
		_point(at[b] + far, -1, i, Quaternion(), Quaternion())
		_R[_P.size() - 1] = rad
		_W[_P.size() - 1] = 2.0 if i == _head else 6.0
		kids.append([])
		kids[i].append(_P.size() - 1)
	# What each bone is turned by
	for i in most:
		var ks: Array = kids[i]
		if ks.is_empty():
			continue
		var a: int = ks[0]
		var c := -1
		var best := 0.0
		for p in ks.size():
			for q in range(p + 1, ks.size()):
				var cr := (_P[ks[p]] - _P[i]).cross(_P[ks[q]] - _P[i]).length()
				if cr > best:
					best = cr
					a = ks[p]
					c = ks[q]
		_k1[i] = a
		_d1[i] = _P[a] - _P[i]
		if c >= 0 and best > 1e-4 and best > 0.15 * (_P[a] - _P[i]).length() * (_P[c] - _P[i]).length():
			_k2[i] = c
			_f0[i] = _frame(_P[a] - _P[i], _P[c] - _P[i]).inverse()
			_parts.append(i)
	# a limb is as thick as its flesh stands from the line of its bone
	for i in most:
		if trunk.has(i) or not caps.has(i) or _k1[i] < 0:
			continue
		var line := (turn[chosen[i]].inverse() * _d1[i]).normalized()
		var thick := 0.0
		for c in caps[i]:
			for q in [[c[0], c[2]], [c[1], c[3]]]:
				var v: Vector3 = q[0]
				if v.dot(line) >= -float(q[1]):
					thick = maxf(thick, (v - line * v.dot(line)).length() + float(q[1]))
		_R[i] = clampf(thick * k * 0.85, _R[i], _R[i] * 2.5)
	_bind(kids, trunk, most)
	_waist(trunk, most)
	_hinges(kids, trunk, most, S.basis.get_rotation_quaternion())
	if _loose_bone >= 0:
		_let_go(at[_loose_bone], turn[_loose_bone], names, k)
	for j in _LA.size():
		if _loose < 0 or _LA[j] < _loose:
			if not trunk.has(_LB[j]) and _up[_LB[j]] >= 0 and not trunk.has(_up[_LB[j]]):
				_limbs.append(j)
				_limb_n.append(_LN[j])
	var limbs := 0
	for i in most:
		if not trunk.has(i) and _up[i] >= 0 and trunk.has(_up[i]) and not kids[i].is_empty():
			limbs += 1
	_props = (form._d.legs.size() >= 6 or form._d.legs.is_empty() and limbs > 4) if form else limbs > 8
	# On four legs its trunk lies level: down, it rolls onto its side
	var long := _P[maxi(_head, 0)] - _P[0]
	_two = absf(long.y) > 0.6 * long.length() and form != null and not form._d.legs.is_empty() or not _props and absf(long.y) > 0.6 * long.length()
	if _two:
		_props = false
	elif _props and form and not form._d.legs.is_empty():
		for i in range(1, most):
			if trunk.has(i) or trunk.has(_up[i]):
				_level.append(i)
	if not _props and not _two and _head > 0:
		var across := long.cross(Vector3.UP).normalized()
		var way := 1.0 if across.dot(push + sk.global_basis.x * 0.05) >= 0.0 else -1.0
		for i in most:
			if not trunk.has(i) and _up[i] >= 0 and trunk.has(_up[i]) and absf((_P[i] - _P[_up[i]]).dot(across)) > 0.02:
				_sides.append([i, -way * signf((_P[i] - _P[_up[i]]).dot(across))])
	_kick(push, vel, trunk, tall)
	return true


func _point(p: Vector3, b: int, u: int, g: Quaternion, pg: Quaternion) -> void:
	_P.append(p)
	_Q.append(p)
	_W.append(5.0)
	_R.append(0.03)
	_GY.append(-INF)
	_bone.append(b)
	_up.append(u)
	_k1.append(-1)
	_k2.append(-1)
	_d1.append(Vector3.ZERO)
	_f0.append(Quaternion())
	_g0.append(g)
	_pg0.append(pg.inverse())
	_off.append(p - _P[u] if u >= 0 else Vector3.ZERO)
	_rot.append(Quaternion())
	_pos.append(p)


func _link(a: int, b: int, lo: float, hi := -1.0) -> void:
	var d := _P[a].distance_to(_P[b])
	_LA.append(a)
	_LB.append(b)
	_LN.append(d * lo)
	_LX.append(d * (hi if hi >= 0.0 else lo))


## The distances kept.
func _bind(kids: Array, trunk: Dictionary, most: int) -> void:
	for i in range(1, _P.size()):
		if _up[i] >= 0:
			_link(_up[i], i, 1.0)
	for i in most:
		var ks: Array = kids[i]
		# where a body parts, its parts keep their places about it: each to the next two round it
		for a in ks.size():
			for s in ([1, 2] if ks.size() > 3 else [1]):
				var b: int = (a + s) % ks.size()
				if b != a and not (ks.size() == 2 and a == 1):
					_link(ks[a], ks[b], 1.0)
		if _up[i] < 0:
			continue
		# and past each joint, how far it may fold
		var u := _up[i]
		for c in ks:
			var whole := _P[u].distance_to(_P[i]) + _P[i].distance_to(_P[c])
			var now := _P[u].distance_to(_P[c])
			var lo := 0.36
			if trunk.has(c) and trunk.has(i):
				lo = 0.94 if c != _head else 0.8
			elif i == _head:
				lo = 0.8
			elif _bone[c] < 0:
				lo = 0.62
			elif trunk.has(i):
				lo = 0.5
			_LA.append(u)
			_LB.append(c)
			_LN.append(minf(lo * whole, now))
			_LX.append(whole)
	# A trunk does not wring: what stands beside it below keeps near what stands beside it above
	for i in range(1, most):
		if not trunk.has(i) or kids[i].size() < 2:
			continue
		var u := _up[i]
		while u >= 0 and kids[u].size() < 2:
			u = _up[u]
		if u < 0:
			continue
		var n := 0
		for c in kids[i]:
			if trunk.has(c) or _bone[c] < 0:
				continue
			var near := -1
			for o in kids[u]:
				if not trunk.has(o) and _bone[o] >= 0 and (near < 0 or _P[o].distance_to(_P[c]) < _P[near].distance_to(_P[c])):
					near = o
			if near >= 0 and n < 4:
				n += 1
				_link(near, c, 0.82, 1.15)


## The parts of a trunk that lie between two others, and what keeps it from being wrung: a stay stood up out of
## each end of it, as long as it is, and the two tied loosely together. (Points like the rest, but of no weight,
## and the ground does not stop them.)
func _waist(trunk: Dictionary, most: int) -> void:
	var ends := []
	for i in _parts:
		if trunk.has(i):
			ends.append(i)
	for i in most:
		if not trunk.has(i) or _k2[i] >= 0 or ends.is_empty():
			continue
		var by := ends.duplicate()
		by.sort_custom(func(a, b): return _P[a].distance_squared_to(_P[i]) < _P[b].distance_squared_to(_P[i]))
		_between[i] = [by[0], by[1] if by.size() > 1 else by[0]]
	if ends.size() < 2:
		return
	var a: int = ends[0]
	var b: int = ends[1]
	var axis := _P[b] - _P[a]
	var side := Vector3.ZERO
	for e in [_k1[b], _k2[b]]:
		var v := _P[e] - _P[b]
		v -= axis.normalized() * v.dot(axis.normalized())
		if v.length() > side.length() and not trunk.has(e):
			side = v
	if side.length() < 0.01 or axis.length() < 0.05:
		return
	var up := axis.cross(side).normalized() * axis.length() * 0.9
	var ties := []
	for e in [a, b]:
		_point(_P[e] + up, -1, -1, Quaternion(), Quaternion())
		var f := _P.size() - 1
		_W[f] = 8.0
		_ghost[f] = true
		ties.append(f)
		for o in [e, _k1[e], _k2[e]]:
			_link(o, f, 1.0)
	_link(ties[0], ties[1], 0.9, 1.1)


## The knees and elbows, which bend one way.
func _hinges(kids: Array, trunk: Dictionary, most: int, face: Quaternion) -> void:
	var poles := {}
	if form:
		for l in form._d.legs:
			poles[l.idx[1]] = face * (l.pole as Vector3).normalized()
	for i in most:
		var u := _up[i]
		if u < 0 or trunk.has(i) or trunk.has(u) or kids[i].is_empty() or _up[u] < 0 or not trunk.has(_up[u]):
			continue
		var c: int = kids[i][0]
		var way := _P[i] - (_P[u] + _P[c]) * 0.5
		var along := (_P[c] - _P[u]).normalized()
		way -= along * way.dot(along)
		if way.length() < 0.05 * _P[u].distance_to(_P[c]):
			if not poles.has(_bone[i]):
				continue
			way = poles[_bone[i]]
		_hinge.append([u, i, c, way.normalized(), _up[u]])


## What it held slips from its hands.
func _let_go(at: Vector3, turn: Quaternion, names: Array, k: float) -> void:
	var far := Vector3.ZERO
	var g0: Vector3 = form._d.rest_g[names.find("gun")]
	for c in form._d.caps:
		if c[0] == "gun":
			for q in [c[1], c[2]]:
				if ((q as Vector3) - g0).length() > far.length():
					far = (q as Vector3) - g0
	if far.length() < 0.05:
		_loose_bone = -1
		return
	_loose = _P.size()
	_point(at, -1, -1, turn, Quaternion())
	_point(at + turn * far * k, -1, -1, Quaternion(), Quaternion())
	_d1[_loose] = turn * far * k
	for i in 2:
		_W[_loose + i] = 1.0
		_R[_loose + i] = 0.035 * k
	_link(_loose, _loose + 1, 1.0)


## How it sets off: as it was going, nudged by the blow, its knees giving, its trunk just off its balance.
func _kick(push: Vector3, vel: Vector3, trunk: Dictionary, tall: float) -> void:
	vel = Vector3(vel.x, minf(vel.y, 0.0), vel.z).limit_length(5.0)
	push = push.limit_length(1.2)
	var lean := Vector3(push.x + vel.x * 0.5, 0, push.z + vel.z * 0.5)
	var ahead := sk.global_basis.z
	if lean.length() < 0.2:
		lean = Vector3(ahead.x, 0, ahead.z)
	lean = lean.normalized()
	var low := _P[0].y
	var high := maxi(_head, 0)
	for i in _P.size():
		_GY[i] = _ground(_P[i])
		var v := vel + push * (1.0 if trunk.has(i) else 0.5)
		if trunk.has(i) or (_up[i] >= 0 and _P[i].y > low):
			v += lean * maxf(_P[i].y - low, 0.0) * (2.4 if _hinge.size() <= 4 and form == null or form and form._d.legs.size() < 4 else (0.0 if _props else 1.4)) / sqrt(maxf(tall, 0.3) / 1.7)
		_Q[i] = _P[i] - v * STEP
	for h in _hinge:
		var i: int = h[1]
		_Q[i] -= (h[3] as Vector3) * 1.6 * sqrt(tall / 1.7) * STEP
	var fall := _P[high].y - _GY[high]
	for i in _ghost:
		_R[i] = -100.0
		_GY[i] = -1000.0
	for i in _P.size():
		if _ghost.has(i):
			continue
		fall = maxf(fall, _P[i].y - _GY[i])
	fall_s = sqrt(2.0 * maxf(_P[high].y - _GY[high] - _R[high], 0.02) / G)
	_h0 = _P[_head].y - _GY[_head] if _head >= 0 else 0.0
	_mark = 0 if _head < 0 or _props and _P[0].y - _GY[0] > _P[_head].y - _GY[_head] else _head
	_hist = PackedFloat32Array([_P[_mark].y - _GY[_mark]])
	_lean = lean
	_tmax = sqrt(2.0 * maxf(fall, 0.02) / G) + SETTLE


# ---------------------------------------------------------------- falling

func _ground(p: Vector3) -> float:
	if not ground.is_valid():
		return sk.global_position.y
	return float(ground.call(p.x, p.z))


func _process(delta: float) -> void:
	if not is_instance_valid(sk):
		queue_free()
		return
	var t0 := Time.get_ticks_usec()
	if _rise >= 0.0:
		_rising(delta)
		return
	_acc = minf(_acc + delta, STEP * 6.0)
	var did := false
	while _acc >= STEP and not resting:
		_acc -= STEP
		_step()
		did = true
	if did:
		_pose()
		if keep_hits:
			_follow()
		if moved.is_valid():
			moved.call()
	var us := Time.get_ticks_usec() - t0
	used_us += us
	frames += 1
	worst_us = maxi(worst_us, us)
	if WPerf.on:
		WPerf.add("foe.limp", us)
	if resting:
		_count(false)
		set_process(false)


func _step() -> void:
	t += STEP
	_turn += 1
	var P := _P
	var Q := _Q
	var W := _W
	var RR := _R
	var GY := _GY
	var n := P.size()
	var drop := Vector3(0, -G * STEP * STEP, 0)
	var stir := 1.0
	var keep := 0.996 if t < fall_s + 0.35 else 0.9   # (down, it settles)
	for i in n:
		var p := P[i]
		var v := p - Q[i]
		if v.y > RISE:
			v.y = RISE   # (nothing in it lifts it: a part pushed out of the ground is not thrown up)
		Q[i] = p
		P[i] = p + v * keep + drop
		if (i + _turn) % 3 == 0 and RR[i] > 0.0:
			GY[i] = _ground(p)
	if _head > 0 and landed_s < 0.0 and t > fall_s * 0.7 and not _props:
		# sat down on its heels, it does not sit: its trunk goes on over
		var over := _lean * 9.0 * STEP * STEP
		var x0 := _head
		var x := x0
		while x > 0:
			P[x] += over * clampf((P[x].y - P[0].y) * 2.0, 0.0, 1.5)
			x = _up[x]
		# nor is its head held up on what folded beneath it: it keeps the pace of a thing dropped
		var late := P[x0].y - GY[x0] - maxf(_h0 - 0.5 * G * t * t, RR[x0] + 0.03)
		if late > 0.0:
			P[x0] += _lean * late * 0.08 - Vector3(0, late * 0.3, 0)
	for i in _level:
		var u := _up[i]
		var off := P[i] - P[u]
		var d := (P[u].y + _off[i].y - (_normal.x * off.x + _normal.z * off.z) / _normal.y - P[i].y) * 0.25
		P[i].y += d
		P[u].y -= d
	if not _sides.is_empty() and t < fall_s + 0.45:
		for s in _sides:
			P[s[0]] += Vector3(0, float(s[1]) * ROLL * STEP * STEP, 0)
	if _turn % 8 == 1:
		_slope()
	for i in _ext:
		RR[i] = _flesh(i)
	var LA := _LA
	var LB := _LB
	var LN := _LN
	var LX := _LX
	var m := LA.size()
	for h in _hinge:
		# a knee gone behind the line from hip to ankle is brought round again
		var a: int = h[0]
		var b: int = h[1]
		var c: int = h[2]
		var f: Vector3 = _rot[h[4]] * (h[3] as Vector3)
		var o := (P[b] - (P[a] + P[c]) * 0.5).dot(f)
		if o < 0.0:
			P[b] -= f * o * 0.6
			P[c] += f * o * 0.3
	if _slack:
		# Its limbs bear nothing while it falls: a leg gives way under it as a rope would, and has its length again
		# by the time it lies (they are drawn at their own lengths all the while)
		var give := clampf((t - fall_s) / 0.3, 0.0, 1.0)
		for j in _limbs.size():
			LN[_limbs[j]] = _limb_n[j] * lerpf(0.5, 1.0, give)
		_slack = give < 1.0
		if not _slack and (_props or form and form._d.legs.size() > 4):
			for j in _limbs.size():
				LN[_limbs[j]] = _limb_n[j] * 0.5   # (many legs would stand it up again like a table: theirs stay slack, and lie flat)
	if _pull != Vector3.INF:
		var c := _collar()
		P[c] = P[c].move_toward(_pull, 0.06)
		Q[c] = P[c]
	for it in ITER:
		for j in m:
			var a := LA[j]
			var b := LB[j]
			var d := P[b] - P[a]
			var l := d.length()
			var want := clampf(l, LN[j], LX[j])
			if l == want or l < 1e-5:
				continue
			var wa := W[a]
			var wb := W[b]
			d *= (l - want) / (l * (wa + wb))
			P[a] += d * wa
			P[b] -= d * wb
		for i in n:
			var y := GY[i] + RR[i]
			if P[i].y < y:
				P[i].y = y
	if _wall_n != Vector3.ZERO:
		for i in n:
			var o := P[i].dot(_wall_n) - _wall_d - RR[i]
			if o < 0.0:
				P[i] -= _wall_n * o
	# A leg is no prop to it now: a foot that would hold it up slides out from under
	if (_props or t > fall_s * 0.8 or form and form._d.legs.size() > 4) and t < _tmax - 0.4:
		var c := P[0]
		for i in range(1, n):
			var u := _up[i]
			if u < 0 or _ext.has(i) or P[i].y > GY[i] + RR[i] + 0.01:
				continue
			var high := P[u].y - P[i].y - RR[u]
			if high > 0.05:
				# (many legs spread all round it; two trail behind the way it falls)
				var o := -_lean if _two else P[i] - c
				o.y = 0.0
				if o.length_squared() > 1e-6:
					P[i] += o.normalized() * minf(high * 0.25, 0.05)
	# On the ground it grips, and does not bounce
	for i in n:
		var p := P[i]
		if p.y <= GY[i] + RR[i] + 0.004:
			var q := Q[i]
			var g := 0.6 if _ext.has(i) or t > fall_s + 0.35 else 0.2   # (a limb slides out from under it)
			Q[i] = Vector3(lerpf(q.x, p.x, g), p.y, lerpf(q.z, p.z, g))
	if landed_s < 0.0:
		if _head >= 0 and P[_head].y <= GY[_head] + RR[_head] + 0.03:
			landed_s = t
	_hist.append(P[_mark].y - GY[_mark])
	if _turn % 10 == 0:
		# (still, when nothing of it has gone a centimetre and a half in ten steps)
		stir = 0.0
		for i in n:
			stir = maxf(stir, P[i].distance_squared_to(_was[i])) if _was.size() == n else 1.0
		_was = P.duplicate()
		if stir < 0.000225 and t > fall_s and _pull == Vector3.INF:
			resting = true
	if t > _tmax and _pull == Vector3.INF:
		resting = true


## The way the ground lies under it.
func _slope() -> void:
	var c := _P[0]
	var gx := (_ground(c + Vector3(0.4, 0, 0)) - _ground(c - Vector3(0.4, 0, 0))) / 0.8
	var gz := (_ground(c + Vector3(0, 0, 0.4)) - _ground(c - Vector3(0, 0, 0.4))) / 0.8
	if absf(gx) > 1.2 or absf(gz) > 1.2:
		return   # (a step or an edge, not a slope)
	_normal = Vector3(-gx, 1.0, -gz).normalized()


## How far a trunk's flesh reaches toward the ground, as it is turned now.
func _flesh(i: int) -> float:
	var d := (_rot[i] * _g0[i]).inverse() * -_normal
	var r := 0.0
	for e in _ext[i]:
		r = maxf(r, d.dot(e[0]) + e[1])
	return r / _normal.y - 0.015


static func _frame(a: Vector3, b: Vector3) -> Quaternion:
	var x := a.normalized()
	var z := a.cross(b).normalized()
	return Quaternion(Basis(x, z.cross(x), z))


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	a = a.normalized()
	b = b.normalized()
	var d := a.dot(b)
	if d > 0.999999:
		return Quaternion()
	if d < -0.99999:
		var s := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
		return Quaternion(s, PI)
	return Quaternion(a, b)


## The bones turned to the points.
func _pose() -> void:
	var S := sk.global_transform
	for i in _parts:
		# where a body parts, three points say how it is turned
		var d := _P[_k1[i]] - _P[i]
		var e := _P[_k2[i]] - _P[i]
		if d.cross(e).length_squared() > 1e-10:
			_rot[i] = (_frame(d, e) * _f0[i]).normalized()
	for i in _bone.size():
		var b := _bone[i]
		if b < 0:
			continue
		var u := _up[i]
		var pr := _rot[u] if u >= 0 else Quaternion()
		var r := pr
		var a := _k1[i]
		if _k2[i] >= 0:
			r = _rot[i]
		elif a >= 0:
			if _between.has(i):
				# (between them, a trunk turns with the parts on either side of it, so it is not wrung at the waist)
				var w: Array = _between[i]
				r = _rot[w[0]].slerp(_rot[w[1]], 0.5)
			var d := _P[a] - _P[i]
			if d.length_squared() > 1e-10:
				r = _arc(r * _d1[i], d) * r
		_rot[i] = r.normalized()
		sk.set_bone_pose_rotation(b, (_pg0[i] * pr.inverse() * _rot[i] * _g0[i]).normalized())
		if u >= 0:
			_pos[i] = _pos[u] + pr * _off[i]
		else:
			_pos[i] = _P[i]
			var pb := sk.get_bone_parent(b)
			var into := S * sk.get_bone_global_pose(pb) if pb >= 0 else S
			sk.set_bone_pose_position(b, into.affine_inverse() * _P[i])
	if _loose >= 0:
		var pb := sk.get_bone_parent(_loose_bone)
		var o := _owner[pb]
		var d := _P[_loose + 1] - _P[_loose]
		var gb := _arc(_d1[_loose], d) * _g0[_loose]
		var into := S * sk.get_bone_global_pose(pb)
		sk.set_bone_pose_rotation(_loose_bone, (into.basis.get_rotation_quaternion().inverse() * gb).normalized())
		sk.set_bone_pose_position(_loose_bone, into.affine_inverse() * _P[_loose])


## A form's own record of where its bones are, and the shapes shots land on, kept with it.
func _follow() -> void:
	if form == null or (_turn % 4 != 0 and not resting):
		return
	for i in form._glob.size():
		form._glob[i] = sk.get_bone_global_pose(i)
	form._follow_hits()


## Where its hips lie, in the world.
func hips_at() -> Vector3:
	return _P[0]


## Where its head is, in the world.
func head_at() -> Vector3:
	return _pos[_head] if _head >= 0 else _pos[0]


# ---------------------------------------------------------------- hauled along

var _pull := Vector3.INF
var _grip := 1.0

## The point it is held by: where its neck leaves its trunk.
func _collar() -> int:
	var i := _head
	while i > 0 and not _ext.has(i):
		i = _up[i]
	return maxi(i, 0)


## Drawn along by the collar: the top of its trunk is held at a place, and the rest trails after it over the ground.
func haul(at: Vector3) -> void:
	if _rise >= 0.0 or _head < 0:
		return
	if _pull == Vector3.INF:
		_grip = _W[_collar()]
		_W[_collar()] = 0.03   # (held fast: the body comes to the hand, not the hand to the body)
	_pull = at
	resting = false
	set_process(true)


## Let go: it lies as it comes to rest.
func let_lie() -> void:
	if _pull == Vector3.INF:
		return
	_pull = Vector3.INF
	_W[_collar()] = _grip
	_tmax = t + 1.5


## A wall it would fall through: a point on it and the way it faces.
func wall(at: Vector3, n: Vector3) -> void:
	_wall_n = n.normalized()
	_wall_d = at.dot(_wall_n)


# ---------------------------------------------------------------- getting up

## It gets up again (one only knocked out), to the pose its form would have now, or the one it fell from.
func rise(secs := 1.0) -> void:
	if _rise >= 0.0:
		return
	_from.clear()
	for b in sk.get_bone_count():
		_from.append([sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b)])
	_rise = 0.0
	_rise_s = maxf(secs, 0.05)
	if form and form.care == 0 and form._d.legs.size() == 2 and form._d.get("arms", []).size() >= 2 and form.wound.y <= 0.0:
		# one on two legs gets a knee under it first, a hand to where it hurts, and stands from there
		_kneels = true
		_by = 0.7
		form.care = WoundPose.UP
		form.care_now = WoundPose.UP
		form.care_k = 1.0
	_count(false)
	set_process(true)


## (imported bodies) the pose it stood in, for it to rise to
var stood: Array = []


func _rising(delta: float) -> void:
	_rise += delta
	var u := minf(_rise / _rise_s, 1.0)
	if _kneels and form and _rise > _rise_s * 0.5:
		_kneels = false
		if form.care == WoundPose.UP:
			form.care = 0   # from its knee to its feet
	for b in _from.size():
		# its trunk comes up from the hips, its head last
		var e := smoothstep(0.0, 1.0, minf(u / _by, 1.0))
		var p := Vector3.ZERO
		var q := Quaternion()
		if form:
			var l: Transform3D = form._loc[b]
			p = l.origin
			q = l.basis.get_rotation_quaternion()
		elif b < stood.size():
			p = stood[b][0]
			q = stood[b][1]
		else:
			continue
		sk.set_bone_pose_position(b, (_from[b][0] as Vector3).lerp(p, e))
		sk.set_bone_pose_rotation(b, (_from[b][1] as Quaternion).slerp(q, e))
	if form:
		for i in form._glob.size():
			form._glob[i] = sk.get_bone_global_pose(i)
	if moved.is_valid():
		moved.call()
	if u >= 1.0:
		if form:
			form.posed = 0   # (posed once more, seen or not: no one is left on one knee behind one's back)
		resting = true
		queue_free()


## (for the tests) how long its head was in coming down to where it lies (to within a hand of it), and what
## sqrt(2h/g) gives for that way: [seconds, seconds].
func timing() -> Array:
	var end := _hist[-1]
	var h := maxf(_hist[0] - end, 0.01)
	var near := minf(maxf(h * 0.06, 0.1), h * 0.5)
	for i in _hist.size():
		if _hist[i] - end < near:
			return [i * STEP, sqrt(2.0 * (h - near) / G), h]
	return [t, sqrt(2.0 * h / G), h]


var _low_at := ""


## (for the tests) the least and most its drawn flesh stands from the ground, and how far its bones are from their
## own lengths: [lowest gap of all, lowest gap of its trunk, a NaN met].
func measure() -> Array:
	var low := INF
	var body := INF
	var bad := false
	var S := sk.global_transform
	if form:
		var k := S.basis.get_scale().x
		for c in form._d.caps:
			if maxf(c[3], c[4]) < 0.012:
				continue
			var bi: int = form._d.names.find(c[0])
			var g := S * sk.get_bone_global_pose(bi)
			var rg: Vector3 = form._d.rest_g[bi]
			for q in [[c[1], c[3]], [c[2], c[4]]]:
				var p: Vector3 = g * ((q[0] as Vector3) - rg)
				if not p.is_finite():
					bad = true
					continue
				var gap := p.y - float(q[1]) * k - _ground(p)
				if gap < low:
					low = gap
					_low_at = c[0]
				if _ext.has(_owner[bi]):
					body = minf(body, gap)
	else:
		for b in sk.get_bone_count():
			if _owner[b] < 0:
				continue
			var p := S * sk.get_bone_global_pose(b).origin
			if not p.is_finite():
				bad = true
				continue
			low = minf(low, p.y - _ground(p))
			body = low
	return [low, body, bad]
