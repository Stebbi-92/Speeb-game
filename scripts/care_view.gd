class_name CareView
extends Node3D
## What the hands are at while a wound is treated, low in one's own sight: the bandage going round and round, the
## strap's stick being turned, the moss pressed in, the splint laid on, the wax smoothed down. The wound itself is
## below the sight's edge (one's own arms are not drawn: FPHands.SHOWN). Under the eye, and gone with the care.

const AT := Vector3(-0.02, -0.37, -0.56)   ## where the wound is, as the eye has it
const ROUND := 0.13                        ## how wide the bandage goes about it

var item := ""
var k := 0.0          ## how far the care has come, 0..1 (its owner says)
var _t := 0.0
var _in := 0.0
var _thing: Node3D
var _tail: MeshInstance3D


func setup(id: String) -> CareView:
	item = id
	return self


func _ready() -> void:
	position = AT
	_thing = Node3D.new()
	add_child(_thing)
	var linen := _mat(Color(0.8, 0.76, 0.66), 0.95)
	var leather := _mat(Color(0.3, 0.2, 0.13), 0.7)
	var wood := _mat(Color(0.46, 0.34, 0.22), 0.8)
	match item:
		"tourniquet":
			_part(_cyl(0.011, 0.17), Vector3(0, 0.1, 0), Vector3(0, 0, PI * 0.5), wood)
			_tail = _part(_box(Vector3(0.05, 0.007, 0.2)), Vector3(0, 0.075, 0), Vector3.ZERO, leather, self)
			_part(_box(Vector3(0.026, 0.03, 0.05)), Vector3(0, 0.088, 0), Vector3.ZERO, leather)
		"ash_moss":
			var moss := _mat(Color(0.36, 0.4, 0.3), 1.0)
			for i in 7:
				var a := TAU * i / 7.0
				_part(_ball(0.026 + 0.006 * (i % 3)), Vector3(cos(a) * 0.03, 0.005 * (i % 2), sin(a) * 0.026), Vector3(a, a * 2.0, 0), moss)
		"splint":
			for x in [-0.045, 0.045]:
				_part(_box(Vector3(0.028, 0.012, 0.34)), Vector3(x, 0, 0), Vector3(0, 0, -x * 4.0), wood)
			for z in [-0.09, 0.09]:
				_part(_box(Vector3(0.14, 0.018, 0.03)), Vector3(0, 0.004, z), Vector3.ZERO, linen)
		"wax_patch":
			_part(_box(Vector3(0.12, 0.006, 0.1)), Vector3.ZERO, Vector3.ZERO, _mat(Color(0.74, 0.62, 0.36), 0.35))
		_:
			_part(_cyl(0.03, 0.075), Vector3.ZERO, Vector3(PI * 0.5, 0, 0), linen)
			_part(_cyl(0.009, 0.077), Vector3.ZERO, Vector3(PI * 0.5, 0, 0), _mat(Color(0.5, 0.45, 0.37), 1.0))
			_tail = _part(_box(Vector3(1.0, 0.004, 0.07)), Vector3.ZERO, Vector3.ZERO, linen, self)
	_process(0.0)


func _process(delta: float) -> void:
	_t += delta
	_in = minf(1.0, _in + delta * 4.0)
	position = AT + Vector3(0, -0.16 * (1.0 - smoothstep(0.0, 1.0, _in)), 0)
	match item:
		"tourniquet":
			# Half a turn, a breath, half a turn: tighter and slower as it comes to the end
			var n := lerpf(0.0, 5.0, 1.0 - pow(1.0 - k, 1.6))
			_thing.rotation.y = PI * (floorf(n) + smoothstep(0.15, 0.85, n - floorf(n)))
			_thing.position.y = 0.012 * sin(PI * (n - floorf(n)))
		"ash_moss", "wax_patch":
			# Pressed in, held, and pressed again
			var p := absf(sin(_t * 2.6))
			_thing.position = Vector3(0.012 * sin(_t * 1.3), 0.12 - 0.045 * p - 0.03 * k, 0.0)
			_thing.scale = Vector3(1.0 + 0.12 * p, 1.0 - 0.3 * p, 1.0 + 0.12 * p)
			_thing.rotation = Vector3(0.35, 0.2 * sin(_t * 1.3), 0)
		"splint":
			# Laid along the limb, then drawn snug from side to side
			var s := smoothstep(0.0, 0.25, k)
			_thing.position = Vector3(0, lerpf(0.2, 0.1, s), 0)
			_thing.rotation = Vector3(0.25, 0.3 * (1.0 - s) + 0.05 * sin(_t * 5.0) * s, 0.06 * sin(_t * 2.5) * s)
		_:
			var a := _t * 5.2
			var at := Vector3(cos(a) * ROUND, sin(a) * ROUND, 0.05 * sin(_t * 0.9))
			_thing.position = at
			_thing.rotation.z = a * 1.6
			_tail.position = Vector3(at.x * 0.5 - sin(a) * 0.02, at.y * 0.5 + cos(a) * 0.02, at.z)
			_tail.rotation.z = a
			_tail.scale.x = ROUND


func _part(m: Mesh, at: Vector3, rot: Vector3, mat: Material, to: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at
	mi.rotation = rot
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(to if to else _thing).add_child(mi)
	return mi


static func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


static func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 14
	c.rings = 1
	return c


static func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 1.7
	s.radial_segments = 8
	s.rings = 5
	return s
