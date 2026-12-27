class_name BileSplash
extends Node3D
## A gob of bile come down: how LesserSpeeb.BilePool looks. A splash, then a glossy yellow-green pool lying on
## whatever is there, its uneven edge where the harm ends; it bubbles while it burns, and when it burns no more
## its glow goes and it shrinks to a dull stain. Only for the eye.

const EDGE := 0.80       ## the pictures' mean edge, of their half width (tools/make_stains.py)
const BUBBLES := 11
const DRYING := 4.0      ## how long the dead stain takes to go

static var _ball: Mesh
static var _skin: StandardMaterial3D

var radius := 1.7
var last := 5.0          ## how long it burns
var t := 0.0             ## its age: its pool's while that burns, then its own
var pool = null          ## the harm it shows
var mark: VisualInstance3D
var _lie := {}
var _basis: Basis
var _size: Vector3
var _pic := ""
var _mm: MultiMesh
var _spots: Array = []   ## each bubble: [foot, out of the surface, how wide, its period, its own start]
var _quiet := false


## Lays it on the ground under `harm`, a LesserSpeeb.BilePool (nothing is drawn with no ground near).
static func make(level: Node, harm, r: float, secs: float) -> BileSplash:
	var st := Stain.of(level)
	if st == null or not is_instance_valid(harm):
		return null
	var b := BileSplash.new()
	b.pool = harm
	b.radius = r
	b.last = secs
	level.add_child(b)
	b._build(st, harm.global_position)
	return b


func _build(st: Stain, at: Vector3) -> void:
	_lie = st.lie(at, radius)
	if _lie.is_empty():
		queue_free()
		return
	global_position = _lie.at
	# The harm is a round seen from above: on a slope it is drawn out along the fall of the ground, so its edge
	# is still where the harm ends
	var n: Vector3 = _lie.normal
	var a := randf() * TAU
	var down := Vector3.DOWN.slide(n)
	_basis = Stain._facing(n, -down if down.length() > 0.05 else Vector3(sin(a), 0.01, cos(a)))
	var wide := radius * 2.0 / EDGE
	_size = Vector3(wide, _lie.deep, wide / maxf(n.y, 0.5))
	_pic = "bile_%d" % (randi() % int(Stain.PICS.bile) + 1)
	mark = Stain.blank(110.0)
	add_child(mark)
	_lay(0.55)
	Stain.shade(mark, Color.WHITE, 0)
	_glow(0.0)
	_burst()
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(global_position) < 45.0:
		_bubble()


func _lay(k: float) -> void:
	Stain._put(mark, Transform3D(_basis, _lie.at), Vector3(_size.x * k, _size.y, _size.z * k), _pic)


func _glow(e: float) -> void:
	if mark is Decal:
		(mark as Decal).emission_energy = e
	else:
		var m: StandardMaterial3D = (mark as MeshInstance3D).material_override
		m.emission_enabled = true
		m.emission_texture = Stain.tex(_pic + "_e")
		m.emission_energy_multiplier = e


func _process(delta: float) -> void:
	if mark == null:
		return
	t = pool._t if is_instance_valid(pool) else maxf(t, last) + delta
	if t < 0.16:
		_lay(lerpf(0.55, 1.0, sqrt(t / 0.16)))
	elif not _quiet:
		_quiet = true
		_lay(1.0)
	if t < last + DRYING and _behind():
		return   # (all below is reckoned from t: it is as it should be the moment it is looked at again)
	var dead := clampf((t - last) / DRYING, 0.0, 1.0)
	_glow(0.3 * smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(last * 0.75, last, t)) * (0.9 + 0.1 * sin(t * 7.0)))
	if dead > 0.0:
		_lay(lerpf(1.0, 0.72, dead))
		Stain.shade(mark, Color(0.62, 0.55, 0.4, 1.0 - smoothstep(0.35, 1.0, dead)), 1 + int(dead * (Stain.GLOSS - 2)))
	if _mm:
		_boil()
	if t >= last + DRYING:
		queue_free()


## Whether it lies wholly behind the eye.
func _behind() -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and ((_lie.at as Vector3) - cam.global_position).dot(cam.global_basis.z) > maxf(_size.x, _size.z) + 1.0


## The drops thrown up where it lands.
func _burst() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 18
	p.lifetime = 0.7
	p.direction = _lie.normal
	p.spread = 62.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 4.4
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.25
	p.scale_amount_max = 1.0
	var s := SphereMesh.new()
	s.radius = 0.05
	s.height = 0.1
	s.radial_segments = 8
	s.rings = 4
	p.mesh = s
	p.material_override = skin()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	add_child(p)
	p.global_position = (_lie.at as Vector3) + (_lie.normal as Vector3) * 0.08


## Slow bubbles, each swelling out of the pool and bursting, over and over while it burns.
func _bubble() -> void:
	var space := get_world_3d().direct_space_state
	for i in BUBBLES:
		var q := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * radius * 0.85 * sqrt(randf())
		var g := FirePool.ground(space, global_position + q + Vector3.UP * 0.9, global_position + q + Vector3.DOWN * 1.2)
		if not g.is_empty():
			_spots.append([to_local(g[0]), g[1], randf_range(0.04, 0.13), randf_range(0.6, 1.5), randf()])
	if _spots.is_empty():
		return
	if _ball == null:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 1.0
		s.is_hemisphere = true
		s.radial_segments = 14
		s.rings = 6
		_ball = s
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = _ball
	_mm.instance_count = _spots.size()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = skin()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -radius * 1.2, Vector3.ONE * radius * 2.4)
	add_child(mi)
	_boil()


func _boil() -> void:
	for i in _spots.size():
		var b: Array = _spots[i]
		var u := t / float(b[3]) + float(b[4])
		var k := u - floorf(u)
		# none new in the last moments: it is going still
		var r: float = float(b[2]) * sqrt(k) if t + (1.0 - k) * float(b[3]) < last else 0.0
		var up: Vector3 = b[1]
		_mm.set_instance_transform(i, Transform3D(Stain._facing(up, Vector3.FORWARD).scaled(Vector3.ONE * maxf(r, 0.0001)), (b[0] as Vector3) - up * r * 0.25))


static func skin() -> StandardMaterial3D:
	if _skin == null:
		_skin = StandardMaterial3D.new()
		_skin.albedo_color = Color(0.72, 0.78, 0.16, 0.72)
		_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_skin.roughness = 0.08
		_skin.emission_enabled = true
		_skin.emission = Color(0.3, 0.36, 0.05)
		_skin.emission_energy_multiplier = 0.5
	return _skin
