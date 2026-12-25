class_name SculptForm
extends Node3D
## A form drawn wholly in code (Stefan, 25 December: "B near, C far"): bones made in code, one skin melted
## from rounded parts over them and weighted to them, and a shader that paints it (scripts/form_paint.gdshaderinc).
## Near, it is posed every frame here: gait cycles with its feet set down on the ground and held there while
## the body goes on, each leg reaching its foot by two bones. Far, it is hidden and FormCrowd draws it instead,
## every far form of a kind in one MultiMesh, playing the same moves baked into a texture.
## The skins and the baked moves are made by tools/make_forms.gd into assets/models/foes/sculpt/, from the
## parts below, so the form, its skin and its crowd never drift apart. The first is the Ash Stalker.

const DIR := "res://assets/models/foes/sculpt/"
const FRAMES := 20                       ## baked frames per gait cycle
const GAITS := ["stand", "walk", "run"]  ## baked for the crowd, in this order
static var on := true                    ## forms=old on the command line brings back the old bodies
static var near_m := 32.0                ## nearer than this a form is posed here; further, the crowd draws it
static var _kinds := {}

var kind := "stalker"
var gait := "stand"
var ph := 0.0                ## its gait's phase, 0..1
var pace := 0.0              ## metres a second, from its owner
var strike := -1.0           ## 0..1 through a pounce, or -1
var dead := false            ## fallen: it holds its last pose and is drawn as itself, near or far
var far := false
var skel: Skeleton3D
var mesh: MeshInstance3D
var _d: Dictionary           ## the kind's data (see data())
var _loc: Array = []         ## each bone's local pose this frame
var _glob: Array = []        ## and in the form's own space
var _off := 0.0              ## its own place in the stride, so a pack does not step together
var toes := []               ## (testing aid) each foot this frame, in its own space: [place, down]
var ground_at := Callable()  ## (x, z) -> the ground's height in the world there; unset, level with where it stands
var _was_at := Vector3.INF
var _way := Vector2(0, 1)    ## the way it goes, in its own space
var _feet := []              ## per leg: [where it is held in the world (or null), where it left the ground (own space, or null)]


# ---------------------------------------------------------------- the forms

## Ash Stalker: the Order's runners, still carrying a message no one will read. A lean, low runner of ash and
## bone, the ribs and spine standing out of a charred hide, long arms with flat hands and elbows behind (a
## person's arms gone wrong), a cat's lean skull. Its eyes are the Ash Plains' warning hue.
## bones: [name, parent, rest place]; caps: [bone, a, b, r1, r2, material, rigid]; legs: chain, home (x, z),
## ankle above the toe, which way the knee bows, lift, toe at rest.
static func stalker() -> Dictionary:
	var B := [["body", "", Vector3(0, .6, 0)], ["pelvis", "body", Vector3(0, .6, -.4)], ["spine", "body", Vector3(0, .64, -.05)],
		["chest", "spine", Vector3(0, .63, .3)], ["neck", "chest", Vector3(0, .68, .5)], ["head", "neck", Vector3(0, .78, .66)],
		["jaw", "head", Vector3(0, .73, .7)], ["tail1", "pelvis", Vector3(0, .64, -.56)], ["tail2", "tail1", Vector3(0, .6, -.86)],
		["tail3", "tail2", Vector3(0, .53, -1.14)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("chest", Vector3(0, .65, .34), Vector3(0, .62, .08), .12, .1)
	cap.call("spine", Vector3(0, .62, .1), Vector3(0, .61, -.28), .085, .08)
	cap.call("pelvis", Vector3(0, .62, -.28), Vector3(0, .62, -.5), .095, .1)
	for i in 5:   # the starved ribs stand out of the hide
		var z := .4 - i * .07
		var y := .66 - i * .005
		for s in [-1.0, 1.0]:
			cap.call("chest", Vector3(s * .03, y + .1, z - .02), Vector3(s * .145, y - .01, z), .02, .018, 1)
			cap.call("chest", Vector3(s * .145, y - .01, z), Vector3(s * .09, y - .12, z + .04), .018, .014, 1)
	var z := .42
	while z > -.6:
		var y := .73 + .02 * cos(z * 3.0)
		cap.call("chest" if z > .1 else ("spine" if z > -.3 else "pelvis"), Vector3(0, y, z), Vector3(0, y, z), .032, .032, 1)
		z -= .11
	cap.call("neck", Vector3(0, .66, .44), Vector3(0, .76, .64), .07, .055)
	cap.call("head", Vector3(0, .8, .64), Vector3(0, .78, .82), .095, .06, 1)
	cap.call("head", Vector3(0, .76, .8), Vector3(0, .74, .9), .045, .03, 1)
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .055, .85, .66), Vector3(s * .09, .97, .62), .035, .006)   # ears
		cap.call("head", Vector3(s * .045, .815, .78), Vector3(s * .045, .815, .78), .021, .021, 3, true)   # eyes
		for t in 2:
			var tx: float = s * (.022 + t * .012)
			cap.call("jaw", Vector3(tx, .715, .86 - t * .04), Vector3(tx, .685, .865 - t * .04), .008, .002, 7, true)
	cap.call("jaw", Vector3(0, .71, .7), Vector3(0, .705, .86), .04, .028, 1)
	cap.call("tail1", Vector3(0, .64, -.55), Vector3(0, .6, -.86), .045, .035)
	cap.call("tail2", Vector3(0, .6, -.86), Vector3(0, .53, -1.14), .035, .022)
	cap.call("tail3", Vector3(0, .53, -1.14), Vector3(0, .47, -1.38), .022, .008)
	var legs := []
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		B.append(["thigh" + S, "pelvis", Vector3(s * .12, .6, -.45)])
		B.append(["shin" + S, "thigh" + S, Vector3(s * .15, .34, -.3)])
		B.append(["meta" + S, "shin" + S, Vector3(s * .15, .15, -.53)])
		cap.call("thigh" + S, Vector3(s * .12, .6, -.43), Vector3(s * .15, .36, -.31), .085, .05)
		cap.call("shin" + S, Vector3(s * .15, .34, -.3), Vector3(s * .15, .15, -.53), .042, .03)
		cap.call("shin" + S, Vector3(s * .15, .34, -.3), Vector3(s * .15, .34, -.3), .038, .038, 1)
		cap.call("meta" + S, Vector3(s * .15, .15, -.53), Vector3(s * .15, .02, -.46), .03, .035)
		cap.call("meta" + S, Vector3(s * .15, .02, -.46), Vector3(s * .15, .02, -.43), .04, .036)
		for d in [-1.0, 0.0, 1.0]:
			cap.call("meta" + S, Vector3(s * .15 + d * .025, .02, -.41), Vector3(s * .15 + d * .03, .0, -.36), .011, .002, 7, true)
		legs.append({"chain": ["thigh" + S, "shin" + S, "meta" + S], "home": Vector2(s * .15, -.44), "up": Vector3(0, .15, -.07),
			"pole": Vector3(0, 0, 1), "lift": .12, "end": Vector3(s * .15, 0, -.43)})
		B.append(["arm" + S, "chest", Vector3(s * .14, .6, .34)])
		B.append(["fore" + S, "arm" + S, Vector3(s * .17, .34, .25)])
		B.append(["hand" + S, "fore" + S, Vector3(s * .16, .08, .34)])
		cap.call("arm" + S, Vector3(s * .13, .62, .36), Vector3(s * .17, .34, .25), .075, .042)
		cap.call("fore" + S, Vector3(s * .17, .34, .25), Vector3(s * .16, .08, .34), .038, .028)
		cap.call("fore" + S, Vector3(s * .17, .34, .25), Vector3(s * .17, .34, .25), .036, .036, 1)
		cap.call("hand" + S, Vector3(s * .16, .08, .34), Vector3(s * .16, .02, .4), .028, .034)
		for d in [-1.0, 0.0, 1.0]:
			cap.call("hand" + S, Vector3(s * .16, .02, .4), Vector3(s * .16 + d * .04, .012, .47), .014, .01, 1)
			cap.call("hand" + S, Vector3(s * .16 + d * .04, .012, .47), Vector3(s * .16 + d * .046, .0, .5), .008, .002, 7, true)
		legs.append({"chain": ["arm" + S, "fore" + S, "hand" + S], "home": Vector2(s * .16, .42), "up": Vector3(0, .08, -.06),
			"pole": Vector3(0, -.2, -1), "lift": .1, "end": Vector3(s * .16, 0, .42)})
	return {"key": "stalker", "warn": Color("e0762e"), "cell": .016, "k": .035, "sigma": .022, "bones": B, "caps": C, "legs": legs,
		# v: the pace a gait is drawn for (m/s), f: strides a second, duty: how long each foot is down, off: each leg's place
		# (hind L, fore L, hind R, fore R: a cat's walk; a bound when it runs)
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .6, "off": [0, .5, .25, .75]},
			"walk": {"v": 1.05, "f": 1.0, "duty": .64, "off": [0, .25, .5, .75]},
			"run": {"v": 5.2, "f": 2.6, "duty": .36, "off": [0, .52, .1, .62]},
			"strike": {"v": 0.0, "f": 1.0 / 1.6, "duty": 1.0, "off": [0, 0, 0, 0]}}}


static func _sm(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## The body's own movement in a gait, on top of the feet: bob, sway, the spine's flex, the tail.
## rot and add: per bone, a turn (radians about x, y, z) and a shift. Returns the feet's shift and lift (or []).
static func stalker_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var feet := []
	match g:
		"stand":
			add["chest"] = Vector3(0, .008 * sin(a * 2.0), 0)
			rot["head"] = Vector3(.1 * sin(a), .5 * _sm(.2, .3, ph_) - .8 * _sm(.55, .65, ph_) + .3 * _sm(.85, .95, ph_), 0)
		"walk":
			add["body"] = Vector3(0, -.01 * cos(a * 4.0) - .03, 0)
			rot["body"] = Vector3(0, 0, .03 * sin(a))
			rot["chest"] = Vector3(0, .05 * sin(a), 0)
			rot["pelvis"] = Vector3(0, -.05 * sin(a), 0)
			rot["head"] = Vector3(.05 * sin(a * 2.0), 0, 0)
		"run":
			add["body"] = Vector3(0, .05 * sin(a + 1.0) - .06, 0)
			rot["spine"] = Vector3(.16 * sin(a + .4), 0, 0)
			rot["chest"] = Vector3(-.1 * sin(a + .4), 0, 0)
			rot["pelvis"] = Vector3(-.12 * sin(a + .4), 0, 0)
			rot["neck"] = Vector3(-.06 * sin(a), 0, 0)
			rot["head"] = Vector3(-.06 * sin(a + .4), 0, 0)
		"strike":
			var crouch := _sm(0, .35, ph_) * (1.0 - _sm(.42, .5, ph_))
			var leap := _sm(.4, .52, ph_) * (1.0 - _sm(.62, .95, ph_))
			add["body"] = Vector3(0, -.14 * crouch + .16 * leap, -.06 * crouch + .45 * leap)
			rot["body"] = Vector3(.12 * crouch - .2 * leap, 0, 0)
			rot["head"] = Vector3(.25 * crouch - .1 * leap, 0, 0)
			rot["jaw"] = Vector3(.6 * leap, 0, 0)
			feet = [[0, 0], [.45 * leap, .25 * leap], [0, 0], [.45 * leap, .25 * leap]]
	var sway := .1 if g == "run" else .3
	var tails := ["tail1", "tail2", "tail3"]
	for i in 3:
		rot[tails[i]] = Vector3((-.15 if g == "run" else .12) + .05 * sin(a * 2.0 - i), sway * sin(a * (2.0 if g == "stand" else 1.0) - i * .9), 0)
	return feet


# ---------------------------------------------------------------- data and the rig

## A kind's data: its parts, bones (indices, rest places, which way each points), legs and, once made, its skins.
static func data(k: String) -> Dictionary:
	if _kinds.has(k):
		return _kinds[k]
	var d: Dictionary = stalker()
	var names := []
	var parent := []
	var rest_g := []
	for b in d.bones:
		names.append(b[0])
	for b in d.bones:
		parent.append(names.find(b[1]))
		rest_g.append(b[2])
	var rest_l := []
	for i in names.size():
		rest_l.append(rest_g[i] - (rest_g[parent[i]] if parent[i] >= 0 else Vector3.ZERO))
	var axis := []
	axis.resize(names.size())
	for l in d.legs:
		var ch: Array = l.chain
		var idx := []
		for n in ch:
			idx.append(names.find(n))
		l["idx"] = idx
		for i in idx.size():
			var to: Vector3 = rest_g[idx[i + 1]] if i + 1 < idx.size() else l.end
			axis[idx[i]] = (to - rest_g[idx[i]]).normalized()
		l["len"] = [rest_g[idx[1]].distance_to(rest_g[idx[0]]), rest_g[idx[2]].distance_to(rest_g[idx[1]])]
	for i in names.size():
		if axis[i] == null:
			var kid := parent.find(i)
			axis[i] = (rest_g[kid] - rest_g[i]).normalized() if kid >= 0 else Vector3.UP
	d["names"] = names
	d["parent"] = parent
	d["rest_g"] = rest_g
	d["rest_l"] = rest_l
	d["axis"] = axis
	for suffix in ["", "_low"]:
		var p: String = DIR + k + suffix + ".res"
		if ResourceLoader.exists(p):
			d["mesh" + suffix] = load(p)
	if ResourceLoader.exists(DIR + k + "_moves.res"):
		d["moves"] = load(DIR + k + "_moves.res")
	_kinds[k] = d
	return d


## Poses the bones for a phase of a gait: loc (local) and glob (in the form's own space), as Transform3D arrays.
## fix (near forms only): (leg, toe, down, how far through its swing) -> where the toe is really to go, so a
## foot that is down holds its place in the world while the form turns, and every foot finds the ground.
## way: the way it goes, in its own space (x, z), so a stride runs along it whether it goes ahead, aside or back.
static func pose_into(d: Dictionary, ph_: float, g: String, loc: Array, glob: Array, toes = null, fix := Callable(), way := Vector2(0, 1)) -> void:
	var names: Array = d.names
	var parent: Array = d.parent
	var n := names.size()
	loc.resize(n)
	glob.resize(n)
	var rot := {}
	var add := {}
	var feet := stalker_pose(ph_, g, rot, add)
	for i in n:
		var nm: String = names[i]
		var t := Transform3D(Basis.IDENTITY, d.rest_l[i] + add.get(nm, Vector3.ZERO))
		if rot.has(nm):
			t.basis = Basis.from_euler(rot[nm], EULER_ORDER_XYZ)
		loc[i] = t
		glob[i] = (glob[parent[i]] * t) if parent[i] >= 0 else t
	var gt: Dictionary = d.gaits[g]
	var S: float = float(gt.v) * float(gt.duty) / float(gt.f)
	var li := 0
	for l in d.legs:
		var p := fposmod(ph_ + float(gt.off[li]), 1.0)
		var st := 0.0      # how far ahead (along way) the foot is of its home
		var y := 0.0
		var q := 0.0
		if S > 0.0:
			if p < gt.duty:
				st = S / 2.0 - (p / gt.duty) * S
			else:
				q = (p - float(gt.duty)) / (1.0 - float(gt.duty))
				st = -S / 2.0 + q * q * (3.0 - 2.0 * q) * S
				y = float(l.lift) * minf(1.0, S * 2.0) * sin(PI * q)
		var zz: float = l.home.y + way.y * st
		var xx: float = l.home.x + way.x * st
		if feet.size() > li:
			zz += feet[li][0]
			y += feet[li][1]
		var toe := Vector3(xx, l.end.y + y, zz)
		var down: bool = S <= 0.0 or p < gt.duty
		if fix.is_valid():
			toe = fix.call(li, toe, down and (feet.size() <= li or feet[li][1] <= 0.0), q)
		if toes != null:
			toes.append([toe, S > 0.0 and p < gt.duty])
		var curl := minf(1.0, y * 6.0)
		var ankle: Vector3 = toe + l.up + Vector3(0, .03 * curl, .05 * curl)
		_reach(d, l.idx, ankle, l.pole, toe, loc, glob)
		li += 1


## A chain of three bones reaches: the first two set the ankle where it is asked (the knee bowed toward pole),
## the third points at the toe. Then the chain's kin below follow.
static func _reach(d: Dictionary, idx: Array, target: Vector3, pole: Vector3, toe: Vector3, loc: Array, glob: Array) -> void:
	var H: Vector3 = glob[idx[0]].origin
	var L1: float = d.rest_g[idx[1]].distance_to(d.rest_g[idx[0]])
	var L2: float = d.rest_g[idx[2]].distance_to(d.rest_g[idx[1]])
	var d0 := target - H
	var dist := clampf(d0.length(), 1e-3, (L1 + L2) * .999)
	var u := d0.normalized()
	var a := (L1 * L1 - L2 * L2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(0.0, L1 * L1 - a * a))
	var v := (pole - u * pole.dot(u)).normalized()
	var K := H + u * a + v * h
	var E := H + u * dist
	_aim(d, idx[0], K - H, loc, glob)
	_aim(d, idx[1], E - K, loc, glob)
	_aim(d, idx[2], toe - E, loc, glob)


static func _aim(d: Dictionary, i: int, dir: Vector3, loc: Array, glob: Array) -> void:
	var pi_: int = d.parent[i]
	var pq: Quaternion = glob[pi_].basis.get_rotation_quaternion() if pi_ >= 0 else Quaternion.IDENTITY
	var q := Quaternion(d.axis[i] as Vector3, dir.normalized())
	loc[i].basis = Basis(pq.inverse() * q)
	glob[i] = (glob[pi_] * loc[i]) if pi_ >= 0 else loc[i]


# ---------------------------------------------------------------- the node

static var _args_read := false


static func ready_for(k: String) -> bool:
	if not _args_read:
		_args_read = true
		if "forms=old" in OS.get_cmdline_user_args():
			on = false
	return on and data(k).has("mesh")


func setup(k: String, size: float) -> SculptForm:
	kind = k
	_d = data(k)
	_off = randf()
	scale = Vector3.ONE * size
	skel = Skeleton3D.new()
	add_child(skel)
	var skin := Skin.new()
	for i in _d.names.size():
		skel.add_bone(_d.names[i])
		if _d.parent[i] >= 0:
			skel.set_bone_parent(i, _d.parent[i])
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, _d.rest_l[i]))
		skin.add_bind(i, Transform3D(Basis.IDENTITY, -(_d.rest_g[i] as Vector3)))
	mesh = MeshInstance3D.new()
	mesh.mesh = _d.mesh
	mesh.skin = skin
	skel.add_child(mesh)
	mesh.skeleton = NodePath("..")
	mesh.material_override = FormCrowd.skin_material(k)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tick(0.0)
	return self


## Its gait by its pace (or a pounce), posed near; hidden and handed to the crowd far.
func tick(delta: float) -> void:
	if dead:
		far = false
		visible = true
		return
	# its pace as it really goes over the ground, whatever its owner says (it may be shoved, or slide)
	if is_inside_tree() and delta > 0.0:
		var at := global_position
		if _was_at != Vector3.INF:
			var mv := Vector3(at.x - _was_at.x, 0, at.z - _was_at.z)
			var seen := mv.length() / delta
			pace = maxf(pace, minf(seen, 14.0))
			if seen > 0.2:
				var lm := global_transform.basis.inverse() * mv
				_way = _way.lerp(Vector2(lm.x, lm.z).normalized(), minf(1.0, delta * 10.0)).normalized()
		_was_at = at
	var g := "stand"
	if strike >= 0.0:
		g = "strike"
	elif pace > 2.4:
		g = "run"
	elif pace > 0.25:
		g = "walk"
	if g != gait:
		gait = g
	var gt: Dictionary = _d.gaits[gait]
	# the stride keeps time with the ground: so many strides a second as its pace asks of this gait
	var f: float = gt.f
	if float(gt.v) > 0.0:
		f *= clampf(pace / (float(gt.v) * scale.x), 0.45, 2.2)
	ph = fposmod(ph + delta * f, 1.0)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	far = cam != null and cam.global_position.distance_to(global_position) > near_m
	visible = not far
	if far:
		return
	toes.clear()
	if _feet.size() != _d.legs.size():
		_feet.clear()
		for l in _d.legs:
			_feet.append([null, null])
	pose_into(_d, strike if gait == "strike" else fposmod(ph + _off, 1.0), gait, _loc, _glob, toes, _fix, _way if gait != "stand" else Vector2(0, 1))
	for i in _loc.size():
		skel.set_bone_pose_position(i, _loc[i].origin)
		skel.set_bone_pose_rotation(i, _loc[i].basis.get_rotation_quaternion())


## A foot held where it was set while it is down (let go if the body has gone too far from it), carried
## from where it lifted to its new mark while it swings, and set on the ground under it either way.
func _fix(li: int, toe: Vector3, down: bool, q: float) -> Vector3:
	if not is_inside_tree():
		return toe
	var st: Array = _feet[li]
	var at := toe + Vector3(0, _ground(toe), 0)
	if down:
		if st[0] == null:
			st[0] = global_transform * at
		var own: Vector3 = global_transform.affine_inverse() * (st[0] as Vector3)
		if Vector2(own.x - toe.x, own.z - toe.z).length() > 0.22:
			st[0] = global_transform * at   # stretched too far: set down again under it
			own = at
		own.y = at.y
		st[1] = own
		return own
	st[0] = null
	if st[1] == null:
		return at
	var e := q * q * (3.0 - 2.0 * q)
	var from: Vector3 = st[1]
	return Vector3(lerpf(from.x, at.x, e), at.y, lerpf(from.z, at.z, e))


## How far the ground under a toe (in its own space) lies above or below the plane it stands on.
func _ground(toe: Vector3) -> float:
	if not ground_at.is_valid() or not is_inside_tree():
		return 0.0
	var w := global_transform * Vector3(toe.x, 0, toe.z)
	var gy: float = ground_at.call(w.x, w.z)
	return clampf((gy - global_position.y) / maxf(scale.x, 0.01), -0.3, 0.3)


## Far, it hands itself to its kind's crowd each frame (the crowd draws after every form has).
func _process(_delta: float) -> void:
	if far and not dead and is_visible_in_tree() == false and get_parent() and get_parent().is_visible_in_tree():
		FormCrowd.add(kind, global_transform, fposmod(ph + _off, 1.0) if gait != "strike" else 0.0, GAITS.find(gait if gait != "strike" else "stand"))


## Where its head is, in the world (for its owner's head-shots and its face).
func head_at() -> Vector3:
	var i: int = _d.names.find("head")
	if _glob.size() <= i:
		return global_position
	return global_transform * (_glob[i] as Transform3D) * Vector3(0, .02, .1)
