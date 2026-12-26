class_name Stain
extends Node3D
## Liquid on surfaces: blood thrown on a wall, dripped along a trail, gathered under a body or run from a
## wound, and the bile and tar foes throw. Each stain is a picture projected onto whatever is there (a Decal),
## so it lies along the ground, up a step, over a stone and down a wall, with its own uneven edge. Fresh it is
## wet: smooth, and swollen at its rim. Blood dries, darker and dull. The pictures are made by
## tools/make_stains.py and tools/make_blood.py.
## One Stain stands in each level and owns every mark in it (but wounds, which go with their body), a set
## number of each sort, the oldest given up for the newest. Blood is never laid with Game.blood off, and what
## is there is wiped away when it is turned off. A server with no screen lays none.
## Where the renderer has no decals (Compatibility; Mobile, which draws few) the picture is laid on a small
## sheet of mesh, each corner of it dropped onto the surface.

const LAID := 48             ## thrown splashes at once
const POOLS := 20            ## pools under bodies at once
const DRIPS := 1200          ## drops remembered at once: a long trail
const DRIPS_DRAWN := 96      ## of them, the nearest to the eye that are drawn
const WOUNDS := 40           ## holes in bodies at once, all bodies together
const WOUNDS_EACH := 5       ## and in any one body
const DRIP_SECS := 300.0
const DRIP_SEEN := 45.0      ## how far off a drop is drawn
const FADE := 8.0            ## a stain's last seconds, fading
const DRIES := 50.0          ## how long blood takes to dry
const GLOSS := 8             ## steps from wet to dry
const WET := 0.12
const DRY := 0.85
const PICS := {"splat": 4, "pool": 3, "drip": 4, "wound": 3, "bile": 2}
## Bodies' own layers of drawing, for their wounds: a wound paints only what is on its body's layer, so never
## the ground or the next body (but for one in eight sharing its layer, and then only where they touch).
const BODY_LAYER := 11
const BODY_LAYERS := 8


## One stain laid.
class Mark:
	var node: VisualInstance3D
	var at: Transform3D       ## its middle; y out of the surface, -z the way it was thrown
	var size: Vector3
	var color: Color
	var born := 0.0
	var secs := 40.0
	var grow := 0.0           ## seconds it takes to spread
	var run := Vector3.ZERO   ## how far its middle creeps downhill as it spreads
	var dries := true
	var blood := true
	var tone := -1            ## how dry it was last shown
	var least := 0            ## and how glossy it is when fresh: a small drop is never a mirror, or it shows white
	var pic := ""


static var _here: Stain
static var _tex := {}
static var _gloss: Array[Texture2D] = []
static var _next_layer := 0
static var _wounds: Array = []     ## [decal, body], oldest first

var now := 0.0
var _laid: Array[Mark] = []
var _pools: Array[Mark] = []
var _drips: Array[Mark] = []
var _free := {}                    ## sort -> marks' nodes with nothing to show
var _made := {}                    ## sort -> how many nodes were ever made for it
var _look := 0.0
var _eye := Vector3.INF
var _fresh := false


# ------------------------------------------------------------------ laying it

## A splash of blood thrown on a surface (its normal n), running along `way`; it dries, and is gone after `secs`.
static func lay(level: Node, pos: Vector3, normal: Vector3, way: Vector3, color: Color, size: float, secs := 40.0) -> void:
	if Game.blood:
		_throw(level, pos, normal, way, color, size, secs, true)


## A splash of tar, black and glossy, that does not dry: where a crawler's gob comes down.
static func tar(level: Node, pos: Vector3, way: Vector3, size: float, secs := 12.0) -> void:
	var st := of(level)
	if st == null:
		return
	# On what it was flying at, or else on the ground under it
	var g := FirePool.ground(st.get_world_3d().direct_space_state, pos - way.normalized() * 0.5, pos + way.normalized() * 0.6)
	if g.is_empty():
		g = FirePool.ground(st.get_world_3d().direct_space_state, pos + Vector3.UP * 0.3, pos + Vector3.DOWN * 3.0)
	if not g.is_empty():
		_throw(level, g[0], g[1], way, Color(0.035, 0.028, 0.022), size, secs, false)


static func _throw(level: Node, pos: Vector3, normal: Vector3, way: Vector3, color: Color, size: float, secs: float, blood: bool) -> void:
	var st := of(level)
	if st == null:
		return
	var m := Mark.new()
	m.at = Transform3D(_facing(normal, way), pos)
	m.size = Vector3(size, 0.7, size * 1.25)
	m.color = color
	m.secs = secs
	m.blood = blood
	m.dries = blood
	m.least = 2 if blood else 0
	st._add(m, "splat", st._laid, LAID)


## A drop on a trail, on whatever is under pos: seen near by, there for about five minutes. `size` is how wide
## the splash of it is, in metres (0.1 a drop, 0.3 a gush). Drops one on another make one bigger stain.
static func drip(level: Node, pos: Vector3, color: Color, size: float) -> void:
	if not Game.blood:
		return
	var st := of(level)
	if st == null:
		return
	if not st._drips.is_empty():
		var last: Mark = st._drips[-1]
		if last.color == color and Vector2(last.at.origin.x - pos.x, last.at.origin.z - pos.z).length() < last.size.x * 0.35 and absf(last.at.origin.y - pos.y) < 2.0:
			var wide := minf(sqrt(last.size.x * last.size.x + size * size * 0.3), 0.6)
			last.size = Vector3(wide, last.size.y, wide)
			last.born = st.now
			if last.node:
				_put(last.node, last.at, last.size, last.pic)
			return
	var g := FirePool.ground(st.get_world_3d().direct_space_state, pos + Vector3.UP * 0.2, pos + Vector3.DOWN * 4.0)
	if g.is_empty():
		return
	var m := Mark.new()
	var a := randf() * TAU
	m.at = Transform3D(_facing(g[1], Vector3(sin(a), 0.01, cos(a))), g[0])
	m.size = Vector3(size, 0.3, size)
	m.color = color
	m.secs = DRIP_SECS
	m.least = 3
	m.born = st.now
	m.pic = "drip_%d" % (randi() % int(PICS.drip) + 1)
	st._drips.append(m)
	if st._drips.size() > DRIPS:
		st._put_by(st._drips.pop_front(), "drip")
	st._fresh = true


## Blood gathering under a body at pos: it spreads for grow_secs to `size` metres across, creeping downhill on
## a slope, and is gone after `secs`.
static func pool(level: Node, pos: Vector3, color: Color, size: float, grow_secs: float, secs: float) -> void:
	if not Game.blood:
		return
	var st := of(level)
	if st == null:
		return
	var lie := st.lie(pos, size * 0.5)
	if lie.is_empty():
		return
	var n: Vector3 = lie.normal
	var down := Vector3.DOWN.slide(n)   # as long as the slope is steep
	var a := randf() * TAU
	var m := Mark.new()
	m.at = Transform3D(_facing(n, -down if down.length() > 0.08 else Vector3(sin(a), 0.01, cos(a))), lie.at)
	m.size = Vector3(size, lie.deep, size * (1.0 + down.length() * 0.8))
	m.run = down * size * 0.45
	m.color = color
	m.secs = secs
	m.grow = maxf(grow_secs, 0.01)
	m.least = 1
	st._add(m, "pool", st._pools, POOLS)


## A hole in a struck body and the blood run from it, at `at` in the world, normal out of the body. It rides on
## the nearest bone, paints only that body, and goes with it. `size` is the picture's width: the hole itself is
## about an eighth of it. For a body near the eye only (FormCrowd draws the far ones, with no wounds).
static func wound(body: Node3D, at: Vector3, normal: Vector3, color: Color, size: float) -> void:
	if Net.dedicated or not Game.blood or not is_instance_valid(body) or not body.is_inside_tree() or not has_decals():
		return
	var mine: Array = _wounds.filter(func(e): return is_instance_valid(e[0]) and e[1] == body.get_instance_id())
	for e in mine:   # a hole on a hole is one hole
		if (e[0] as Decal).global_position.distance_to(at) < size * 0.15:
			return
	var d: Decal
	if mine.size() >= WOUNDS_EACH:
		d = mine[0][0]
		_wounds.erase(mine[0])
	else:
		d = Decal.new()
		d.cull_mask = 1 << (BODY_LAYER + _layer_of(body))
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		d.normal_fade = 0.4
		d.distance_fade_enabled = true
		d.distance_fade_begin = 24.0
		d.distance_fade_length = 6.0
	var on := _bone_near(body, at)
	if d.get_parent() == null:
		on.add_child(d)
	elif d.get_parent() != on:
		d.get_parent().remove_child(d)
		on.add_child(d)
	var pic := "wound_%d" % (randi() % int(PICS.wound) + 1)
	_put(d, Transform3D(_facing(normal, Vector3.UP), at), Vector3(size, maxf(size * 0.9, 0.16), size), pic)
	d.modulate = color
	d.texture_orm = gloss(1)
	_wounds.append([d, body.get_instance_id()])
	while _wounds.size() > WOUNDS:
		var old = _wounds.pop_front()[0]
		if is_instance_valid(old):
			old.queue_free()


# ------------------------------------------------------------------ for the tests

static func wound_count() -> int:
	return _wounds.filter(func(e): return is_instance_valid(e[0]) and not (e[0] as Node).is_queued_for_deletion()).size()


## What is laid in a level: {laid, pools, drips, drawn, nodes}.
static func counts(level: Node) -> Dictionary:
	var st := of(level)
	if st == null:
		return {}
	return {"laid": st._laid.size(), "pools": st._pools.size(), "drips": st._drips.size(),
		"drawn": st._drips.filter(func(m): return m.node != null).size(), "nodes": st.get_child_count()}


# ------------------------------------------------------------------ keeping it

## The level's own Stain, made when it is first needed; null where nothing is drawn.
static func of(level: Node) -> Stain:
	if Net.dedicated or level == null or not is_instance_valid(level) or not level.is_inside_tree():
		return null
	if _here == null or not is_instance_valid(_here) or _here.get_parent() != level or _here.is_queued_for_deletion():
		_here = Stain.new()
		_here.name = "Stains"
		level.add_child(_here)
	return _here


## Every picture is put on the decals' shared sheet at once: the sheet is made anew when one is added, which
## would cost a frame in the middle of a fight.
func _ready() -> void:
	if not has_decals():
		return
	for sort in PICS:
		for i in int(PICS[sort]):
			var d := Decal.new()
			_dress(d, "%s_%d" % [sort, i + 1])
			d.texture_orm = gloss(i % GLOSS)
			d.visible = false
			add_child(d)
	for k in GLOSS:
		var d := Decal.new()
		d.texture_orm = gloss(k)
		d.visible = false
		add_child(d)


func _process(delta: float) -> void:
	now += delta
	for m in _pools:
		if now - m.born < m.grow + 0.2:
			_spread(m)
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	if not Game.blood:
		_wipe()
	_age(_laid, "splat")
	_age(_pools, "pool")
	while not _drips.is_empty() and now - _drips[0].born > _drips[0].secs:
		_put_by(_drips.pop_front(), "drip")
	_choose_drips()


func _add(m: Mark, sort: String, into: Array[Mark], most: int) -> void:
	while into.size() >= most:
		_put_by(into.pop_front(), sort)
	m.born = now
	m.pic = "%s_%d" % [sort, randi() % int(PICS[sort]) + 1]
	into.append(m)
	_show(m, sort)


func _show(m: Mark, sort: String) -> void:
	m.node = _take(sort)
	m.tone = -1
	if m.grow > 0.0:
		_spread(m)
	else:
		_put(m.node, m.at, m.size, m.pic)
	_tint(m)
	m.node.visible = true


func _take(sort: String) -> VisualInstance3D:
	var idle: Array = _free.get_or_add(sort, [])
	if not idle.is_empty():
		return idle.pop_back()
	_made[sort] = int(_made.get(sort, 0)) + 1
	var n := blank(80.0 if sort != "drip" else DRIP_SEEN)
	add_child(n)
	return n


func _put_by(m: Mark, sort: String) -> void:
	if m.node == null:
		return
	m.node.visible = false
	(_free.get_or_add(sort, []) as Array).append(m.node)
	m.node = null


## A pool part spread: quick at first, then slower and slower.
func _spread(m: Mark) -> void:
	var k := clampf((now - m.born) / m.grow, 0.0, 1.0)
	k = 1.0 - (1.0 - k) * (1.0 - k)
	var s := lerpf(0.22, 1.0, k)
	var t := m.at
	t.origin += m.run * k
	_put(m.node, t, Vector3(m.size.x * s, m.size.y, m.size.z * s), m.pic)


func _age(list: Array[Mark], sort: String) -> void:
	for i in range(list.size() - 1, -1, -1):
		var m: Mark = list[i]
		if now - m.born > m.secs + FADE:
			_put_by(m, sort)
			list.remove_at(i)
		else:
			_tint(m)


## Its colour and gloss by its age: wet and bright, then dull and dark, then fading.
func _tint(m: Mark) -> void:
	var age := now - m.born
	var dry := clampf((age - m.grow) / DRIES, 0.0, 1.0) if m.dries else 0.0
	var last := m.secs + (FADE if m.secs < DRIP_SECS else 0.0)
	var left := clampf((last - age) / FADE, 0.0, 1.0)
	var tone := int(dry * (GLOSS - 1) + 0.5)
	if tone == m.tone and left >= 1.0:
		return
	m.tone = tone
	var k := float(tone) / (GLOSS - 1)
	# dry blood is browner as well as darker
	var c := m.color.lerp(Color(m.color.r * 0.55, m.color.g * 0.55 + m.color.r * 0.05, m.color.b * 0.5), k)
	shade(m.node, Color(c, left * lerpf(1.0, 0.92, k)), maxi(tone, m.least))


## The nearest drops are the ones drawn; looked at again when one has fallen or the eye has moved.
func _choose_drips() -> void:
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	if not _fresh and eye.distance_to(_eye) < 2.0:
		for m in _drips:
			if m.node:
				_tint(m)
		return
	_fresh = false
	_eye = eye
	var near: Array = []
	for m in _drips:
		var d := m.at.origin.distance_squared_to(eye)
		if d < DRIP_SEEN * DRIP_SEEN:
			near.append([d, m])
		elif m.node:
			_put_by(m, "drip")
	if near.size() > DRIPS_DRAWN:
		near.sort_custom(func(a, b): return a[0] < b[0])
		for e in near.slice(DRIPS_DRAWN):
			_put_by(e[1], "drip")
		near.resize(DRIPS_DRAWN)
	for e in near:
		var m: Mark = e[1]
		if m.node == null:
			_show(m, "drip")
		else:
			_tint(m)


## Blood was turned off: none is left lying.
func _wipe() -> void:
	for i in range(_laid.size() - 1, -1, -1):
		if _laid[i].blood:
			_put_by(_laid[i], "splat")
			_laid.remove_at(i)
	for m in _pools:
		_put_by(m, "pool")
	_pools.clear()
	for m in _drips:
		_put_by(m, "drip")
	_drips.clear()
	for e in _wounds:
		if is_instance_valid(e[0]):
			(e[0] as Node).queue_free()
	_wounds.clear()


## How a round of ground of radius r under p lies: {at, normal, deep: how thick a decal must be to reach all of
## it}, or {} with none near.
func lie(p: Vector3, r: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var g := FirePool.ground(space, p + Vector3.UP * 0.4, p + Vector3.DOWN * 4.0)
	if g.is_empty():
		return {}
	var mid: Vector3 = g[0]
	var n: Vector3 = g[1]
	var sum := n
	var pts: Array = []
	for k in 6:
		var a := TAU * k / 6.0
		var q := mid + Vector3(cos(a), 0, sin(a)) * r * 0.75
		var h := FirePool.ground(space, q + Vector3.UP * (0.3 + r * 0.6), q + Vector3.DOWN * (0.4 + r * 0.8))
		if not h.is_empty():
			pts.append(h[0])
			sum += h[1]
	n = sum.normalized()
	var off := 0.0
	for q in pts:
		off = maxf(off, absf(((q as Vector3) - mid).dot(n)))
	return {"at": mid, "normal": n, "deep": clampf(off * 2.0 + 0.45, 0.6, 2.4)}


# ------------------------------------------------------------------ one mark, however it is drawn

## Whether this renderer draws decals.
static func has_decals() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


## A mark with nothing on it yet: seen as far off as `far`.
static func blank(far: float) -> VisualInstance3D:
	if has_decals():
		var d := Decal.new()
		d.upper_fade = 0.3
		d.lower_fade = 0.3
		d.normal_fade = 0.0   # none, so a step's upright and a stone's side are stained too, thinner
		d.distance_fade_enabled = true
		d.distance_fade_begin = far * 0.75
		d.distance_fade_length = far * 0.25
		return d
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.normal_enabled = true
	m.texture_repeat = false
	m.render_priority = -1
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = far
	return mi


## Lays a mark at t (y out of the surface), `size` across, thick and long, showing `pic`.
static func _put(n: VisualInstance3D, t: Transform3D, size: Vector3, pic: String) -> void:
	n.global_transform = t
	if n is Decal:
		(n as Decal).size = size
		_dress(n, pic)
		return
	var mi := n as MeshInstance3D
	var m: StandardMaterial3D = mi.material_override
	m.albedo_texture = tex(pic)
	m.normal_texture = tex(pic + "_n")
	mi.mesh = _sheet(n, t, size)


static func _dress(d: Decal, pic: String) -> void:
	var tx := tex(pic)
	if d.texture_albedo == tx:
		return
	d.texture_albedo = tx
	d.texture_normal = tex(pic + "_n")
	d.texture_emission = tex(pic + "_e") if pic.begins_with("bile") else null


## Its colour (alpha how much of it is left) and its gloss: tone 0 is wet, GLOSS - 1 dry.
static func shade(n: VisualInstance3D, c: Color, tone: int) -> void:
	if n is Decal:
		(n as Decal).modulate = c
		(n as Decal).texture_orm = gloss(tone)
		return
	var m: StandardMaterial3D = (n as MeshInstance3D).material_override
	m.albedo_color = c
	m.roughness = lerpf(WET, DRY, float(tone) / (GLOSS - 1))


## A decal's gloss is a picture; one flat scrap for each step from wet to dry serves every stain.
static func gloss(tone: int) -> Texture2D:
	if _gloss.is_empty():
		for k in GLOSS:
			var im := Image.create(32, 32, false, Image.FORMAT_RGB8)
			im.fill(Color(1.0, lerpf(WET, DRY, float(k) / (GLOSS - 1)), 0.0))
			_gloss.append(ImageTexture.create_from_image(im))
	return _gloss[clampi(tone, 0, GLOSS - 1)]


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load("res://assets/textures/blood/%s.png" % name)
	return _tex[name]


## Axes for a mark on a surface: y out of it, -z (the picture's top) along `way` as near as the surface lets it.
static func _facing(normal: Vector3, way: Vector3) -> Basis:
	var y := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var z := -way.slide(y)
	if z.length_squared() < 0.0001:
		z = y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD)
	z = z.normalized()
	return Basis(y.cross(z), y, z)


## (No decals) a sheet of mesh in place of one, its points dropped onto the surface: one square for a drop.
static func _sheet(n: Node3D, t: Transform3D, size: Vector3) -> ArrayMesh:
	var k := 1 if size.x < 0.5 else 6
	var space := n.get_world_3d().direct_space_state
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var tg := PackedFloat32Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in k + 1:
		for i in k + 1:
			var u := Vector2(float(i) / k, float(j) / k)
			var p := Vector3((u.x - 0.5) * size.x, 0.0, (u.y - 0.5) * size.z)
			var up := Vector3.UP
			if k > 1:
				var g := FirePool.ground(space, t * (p + Vector3.UP * size.y * 0.5), t * (p + Vector3.DOWN * size.y * 0.5))
				if not g.is_empty():
					p = t.affine_inverse() * (g[0] as Vector3)
					up = t.basis.inverse() * (g[1] as Vector3)
			v.append(p + Vector3.UP * 0.012)
			nn.append(up)
			tg.append_array([1.0, 0.0, 0.0, 1.0])
			uv.append(u)
	for j in k:
		for i in k:
			var a := j * (k + 1) + i
			idx.append_array([a, a + 1, a + k + 1, a + 1, a + k + 2, a + k + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TANGENT] = tg
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


# ------------------------------------------------------------------ bodies

## The layer a body's wounds paint, its own: all that is drawn of the body is put on it as well.
static func _layer_of(body: Node3D) -> int:
	if body.has_meta("stain_layer"):
		return body.get_meta("stain_layer")
	var k := _next_layer
	_next_layer = (_next_layer + 1) % BODY_LAYERS
	body.set_meta("stain_layer", k)
	for g in body.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).layers |= 1 << (BODY_LAYER + k)
	return k


## What a wound at `at` hangs on: the bone whose length passes nearest, or (a body of loose parts) the part.
static func _bone_near(body: Node3D, at: Vector3) -> Node3D:
	var best := INF
	var on: Node3D = body
	for sk: Skeleton3D in body.find_children("*", "Skeleton3D", true, false):
		if not sk.is_visible_in_tree():
			continue
		var p := sk.global_transform.affine_inverse() * at
		var bone := -1
		for i in sk.get_bone_count():
			var par := sk.get_bone_parent(i)
			if par < 0:
				continue
			var a := sk.get_bone_global_pose(par).origin
			var q := Geometry3D.get_closest_point_to_segment(p, a, sk.get_bone_global_pose(i).origin)
			# (the joint itself, or past the end of the limb, belongs to the bone that starts there)
			var d := q.distance_squared_to(p)
			if d < best:
				best = d
				bone = i if q.is_equal_approx(sk.get_bone_global_pose(i).origin) else par
		if bone >= 0:
			var nm := "Stain%d" % bone
			var ba := sk.get_node_or_null(nm) as BoneAttachment3D
			if ba == null:
				ba = BoneAttachment3D.new()
				ba.name = nm
				ba.bone_idx = bone
				sk.add_child(ba)
			on = ba
	if on != body:
		return on
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var box := mi.get_aabb()
		var p := mi.global_transform.affine_inverse() * at
		var d := (mi.global_transform * p.clamp(box.position, box.end)).distance_squared_to(at)
		if d < best:
			best = d
			on = mi
	return on
