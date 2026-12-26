class_name WFireKit
## What holds a fire, and what fell burning: made of real parts in place of the glowing balls and boxes that stood
## in for them. A lantern (iron cage, glass, a small flame), a brazier (bowl, legs, a bed of coals and its fire), a
## bed of coals for a beacon's bowl, and a fallen star (a crater, its rim thrown up, cracks still glowing, and the
## star itself: pale blue shards about a white heart, humming with light). Only the look: what was solid stays.

static var _m := {}


static func _mat(key: String, col: Color, rough := 0.8, metal := 0.0, glow := 0.0, glow_col := Color.BLACK) -> StandardMaterial3D:
	if _m.has(key):
		return _m[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = glow_col if glow_col != Color.BLACK else col
		m.emission_energy_multiplier = glow
	_m[key] = m
	return m


static func iron() -> StandardMaterial3D:
	return _mat("iron", Color(0.13, 0.12, 0.115), 0.55, 0.7)


static func _box(n: Node3D, size: Vector3, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	n.add_child(mi)
	return mi


static func _cyl(n: Node3D, r0: float, r1: float, h: float, at: Vector3, m: Material, sides := 12, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r0
	cm.top_radius = r1
	cm.height = h
	cm.radial_segments = sides
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	n.add_child(mi)
	return mi


## A lump of stone or coal: a squat, uneven solid of a few faces (not a ball), r across, its middle at its origin.
static func lump_mesh(r: float, rr: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := 5 + rr.randi() % 2
	var top := Vector3(rr.randf_range(-0.2, 0.2) * r, r * rr.randf_range(0.45, 0.75), rr.randf_range(-0.2, 0.2) * r)
	var bot := Vector3(0, -r * 0.35, 0)
	var mid: Array = []
	for i in ring:
		var a := TAU * i / ring + rr.randf_range(-0.25, 0.25)
		var d := r * rr.randf_range(0.7, 1.05)
		mid.append(Vector3(cos(a) * d, rr.randf_range(-0.1, 0.2) * r, sin(a) * d))
	for i in ring:
		var a: Vector3 = mid[i]
		var b: Vector3 = mid[(i + 1) % ring]
		for t in [[top, b, a], [bot, a, b]]:
			var nrm: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
			if nrm.dot((t[0] + t[1] + t[2]) / 3.0) < 0.0:
				t = [t[0], t[2], t[1]]
				nrm = -nrm
			for v in t:
				st.set_normal(nrm)
				st.add_vertex(v)
	return st.commit()


## A bed of coals r across: dark lumps, the ones under glowing, heaped toward the middle. Its foot at the origin.
static func coal_bed(r: float, rr: RandomNumberGenerator, lit := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Coals"
	var dark := _mat("coal", Color(0.07, 0.065, 0.06), 0.95)
	var hot := _mat("ember", Color(0.35, 0.08, 0.02), 0.9, 0.0, 4.0, Color(1.0, 0.32, 0.06))
	var ash := _mat("ash", Color(0.42, 0.4, 0.38), 1.0)
	var count := int(clampf(r * r * 18.0, 8.0, 46.0))
	for i in count:
		var a := rr.randf() * TAU
		var d := sqrt(rr.randf()) * r * 0.85
		var s := rr.randf_range(0.09, 0.2) * clampf(r, 0.4, 1.6)
		var mi := MeshInstance3D.new()
		mi.mesh = lump_mesh(s, rr)
		var pick := rr.randf()
		mi.material_override = hot if lit and (pick < 0.45 or d < r * 0.35) else (ash if pick > 0.85 else dark)
		mi.position = Vector3(cos(a) * d, s * 0.25 + (1.0 - d / r) * r * 0.22, sin(a) * d)
		mi.rotation = Vector3(rr.randf_range(-0.4, 0.4), rr.randf() * TAU, rr.randf_range(-0.4, 0.4))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n


## An iron lantern about 0.5 m tall, its foot at the origin: a base, four corner posts and a hood over warm glass,
## a ring to hang it by, and a small flame inside. glass: the panes' material (they glow).
static func lantern(glass: Material = null, s := 1.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Lantern"
	var im := iron()
	if glass == null:
		glass = _mat("lantern_glass", Color(1.0, 0.82, 0.5), 0.2, 0.0, 1.6, Color(1.0, 0.68, 0.32))
	var w := 0.3 * s
	var h := 0.36 * s
	_box(n, Vector3(w + 0.06 * s, 0.05 * s, w + 0.06 * s), Vector3(0, 0.025 * s, 0), im)
	_box(n, Vector3(w * 0.7, 0.03 * s, w * 0.7), Vector3(0, 0.065 * s, 0), im)
	_box(n, Vector3(w - 0.02 * s, h, w - 0.02 * s), Vector3(0, 0.05 * s + h * 0.5, 0), glass)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_box(n, Vector3(0.035, h + 0.02, 0.035) * s, Vector3(cx * w * 0.5, 0.05 * s + h * 0.5, cz * w * 0.5), im)
	# a bar across each pane, and the hood
	for k in 2:
		var ry := PI * 0.5 * k
		_box(n, Vector3(w, 0.022 * s, 0.022 * s), Vector3(0, 0.05 * s + h * 0.55, 0) + Vector3(0, 0, w * 0.5).rotated(Vector3.UP, ry), im, Vector3(0, ry, 0))
		_box(n, Vector3(w, 0.022 * s, 0.022 * s), Vector3(0, 0.05 * s + h * 0.55, 0) - Vector3(0, 0, w * 0.5).rotated(Vector3.UP, ry), im, Vector3(0, ry, 0))
	_box(n, Vector3(w + 0.08 * s, 0.04 * s, w + 0.08 * s), Vector3(0, 0.07 * s + h, 0), im)
	_cyl(n, (w + 0.04 * s) * 0.72, 0.03 * s, 0.16 * s, Vector3(0, 0.17 * s + h, 0), im, 4, Vector3(0, PI * 0.25, 0))
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.035 * s
	tm.outer_radius = 0.055 * s
	tm.rings = 10
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = im
	ring.position = Vector3(0, 0.3 * s + h, 0)
	ring.rotation.x = PI * 0.5
	n.add_child(ring)
	var f := WFire.make(0.16 * s, false, false, Color(1.0, 0.6, 0.2))
	f.position = Vector3(0, 0.09 * s, 0)
	f.set_process(false)   # (behind glass: it burns no one, and hundreds of lamps need not each be ticked)
	n.add_child(f)
	return n


## An iron brazier about 1 m tall on three legs, its foot at the origin, coals in its bowl and a fire on them
## (flame: how tall). Gives back the node; its fire is under it as "Fire".
static func brazier(rr: RandomNumberGenerator, flame := 0.9, s := 1.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Brazier"
	var im := iron()
	var top := 0.95 * s
	for k in 3:
		var a := TAU * k / 3.0
		var foot := Vector3(cos(a), 0, sin(a)) * 0.42 * s
		var up := Vector3(cos(a), 0, sin(a)) * 0.24 * s + Vector3(0, top - 0.25 * s, 0)
		var mid := (foot + up) * 0.5
		var d := up - foot
		var leg := _box(n, Vector3(0.05 * s, d.length(), 0.05 * s), mid, im)
		leg.basis = _upright(d)
		_box(n, Vector3(0.12, 0.03, 0.12) * s, foot + Vector3(0, 0.015 * s, 0), im)
	# A ring tying the legs, the bowl, its rim
	var tie := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.3 * s
	tm.outer_radius = 0.33 * s
	tm.rings = 16
	tm.ring_segments = 5
	tie.mesh = tm
	tie.material_override = im
	tie.position = Vector3(0, 0.4 * s, 0)
	n.add_child(tie)
	_cyl(n, 0.2 * s, 0.46 * s, 0.3 * s, Vector3(0, top - 0.15 * s, 0), im, 14)
	var rim := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.43 * s
	rm.outer_radius = 0.49 * s
	rm.rings = 18
	rm.ring_segments = 5
	rim.mesh = rm
	rim.material_override = im
	rim.position = Vector3(0, top, 0)
	n.add_child(rim)
	var coals := coal_bed(0.4 * s, rr)
	coals.position = Vector3(0, top - 0.08 * s, 0)
	n.add_child(coals)
	var f := WFire.make(flame, true, true)
	f.name = "Fire"
	f.position = Vector3(0, top - 0.02 * s, 0)
	n.add_child(f)
	return n


## A basis whose y runs along d (for a leg or a rod between two points).
static func _upright(d: Vector3) -> Basis:
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


const STAR_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform vec4 tint : source_color = vec4(0.62, 0.86, 1.0, 1.0);
uniform float energy = 3.0;
uniform float phase = 0.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float pulse = 0.8 + 0.2 * sin(TIME * 2.3 + phase) + 0.08 * sin(TIME * 7.1 + phase * 3.0);
	ALBEDO = tint.rgb * 0.5;
	ROUGHNESS = 0.15;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	EMISSION = tint.rgb * energy * pulse * (0.55 + rim * 1.2);
}
"""
static var _star_sh: Shader


static func _star_mat(tint: Color, energy: float, phase: float) -> ShaderMaterial:
	if _star_sh == null:
		_star_sh = Shader.new()
		_star_sh.code = STAR_SHADER
	var m := ShaderMaterial.new()
	m.shader = _star_sh
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("phase", phase)
	return m


## A shard: two six-sided points base to base (long, thin), r thick, length long, its middle at `at`, along the
## holder's y (given back, to be turned).
static func _shard(n: Node3D, r: float, length: float, at: Vector3, m: Material) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	n.add_child(holder)
	for sgn in [1.0, -1.0]:
		var part := length * (0.62 if sgn > 0.0 else 0.38)
		var mi := _cyl(holder, r, 0.0, part, Vector3(0, sgn * part * 0.5, 0), m, 6)
		if sgn < 0.0:
			mi.rotation.x = PI
	return holder


## A fallen star, its crater's middle at the origin: a scorched bowl and its rim of thrown-up stone, cracks
## glowing out from it, and the star in the middle, half sunk: a cluster of pale shards about a white heart, with
## motes rising off it and a light that breathes. stone: the crater's material. Solid as the old one was.
static func star(rr: RandomNumberGenerator, stone: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "Star"
	var scorch := _mat("scorch", Color(0.05, 0.048, 0.05), 1.0)
	# The bowl: a scorched floor, sunk a little, and the ground pushed up round it
	_cyl(n, 3.6, 3.0, 0.12, Vector3(0, -0.02, 0), scorch, 18)
	var nr := 16
	for i in nr:
		var a := TAU * i / nr + rr.randf_range(-0.12, 0.12)
		var d := rr.randf_range(3.3, 3.9)
		var mi := MeshInstance3D.new()
		var s := rr.randf_range(0.3, 0.55)
		mi.mesh = lump_mesh(s, rr)
		mi.material_override = stone
		mi.position = Vector3(cos(a) * d, s * 0.2, sin(a) * d)
		# tipped up and out, as the blow threw them
		mi.rotation = Vector3(0, -a, 0)
		mi.rotate_object_local(Vector3(0, 0, 1), -rr.randf_range(0.2, 0.5))
		mi.scale = Vector3(rr.randf_range(0.9, 1.3), rr.randf_range(0.5, 0.8), rr.randf_range(1.0, 1.5))
		n.add_child(mi)
	for i in 10:
		var a := rr.randf() * TAU
		var d := rr.randf_range(4.2, 6.5)
		var mi := MeshInstance3D.new()
		var s := rr.randf_range(0.12, 0.3)
		mi.mesh = lump_mesh(s, rr)
		mi.material_override = stone
		mi.position = Vector3(cos(a) * d, s * 0.15, sin(a) * d)
		mi.rotation = Vector3(rr.randf(), rr.randf() * TAU, rr.randf())
		n.add_child(mi)
	# The cracks, glowing out across the floor
	var crack := _star_mat(Color(0.55, 0.82, 1.0), 1.1, rr.randf() * 6.0)
	for i in 6:
		var a := TAU * i / 6.0 + rr.randf_range(-0.3, 0.3)
		var at := 0.9
		var ang := a
		for seg in 3:
			var l := rr.randf_range(0.6, 1.1)
			var mid := Vector3(cos(ang), 0, sin(ang)) * (at + l * 0.5)
			_box(n, Vector3(l, 0.02, 0.04 - seg * 0.01), mid + Vector3(0, 0.045, 0), crack, Vector3(0, -ang, 0))
			at += l * 0.9
			ang += rr.randf_range(-0.35, 0.35)
	# The star: a white heart, half sunk, and the shards grown out of it
	var heart := _star_mat(Color(0.92, 0.97, 1.0), 4.5, 0.0)
	var core := MeshInstance3D.new()
	core.mesh = lump_mesh(0.55, rr)
	core.material_override = heart
	core.position = Vector3(0, 0.3, 0)
	core.scale = Vector3(1.0, 1.3, 1.0)
	n.add_child(core)
	var shard_m := _star_mat(Color(0.6, 0.85, 1.0), 3.0, 1.7)
	for i in 11:
		var a := TAU * i / 11.0 + rr.randf_range(-0.2, 0.2)
		var tilt := rr.randf_range(0.25, 0.9)
		var length := rr.randf_range(0.7, 1.6) * (1.0 - tilt * 0.35)
		var dir := Vector3(sin(tilt) * cos(a), cos(tilt), sin(tilt) * sin(a))
		_shard(n, rr.randf_range(0.08, 0.17), length, Vector3(0, 0.35, 0) + dir * length * 0.45, shard_m).basis = _upright(dir)
	# A few that broke off and lie about
	for i in 5:
		var a := rr.randf() * TAU
		var d := rr.randf_range(1.2, 2.6)
		_shard(n, rr.randf_range(0.04, 0.08), rr.randf_range(0.25, 0.5), Vector3(cos(a) * d, 0.08, sin(a) * d), shard_m).rotation = Vector3(PI * 0.5, rr.randf() * TAU, 0)
	# Still solid, about as the old one was
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.85
	cs.shape = sp
	cs.position = Vector3(0, 0.5, 0)
	body.add_child(cs)
	n.add_child(body)
	# Motes rising off it
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = 3.0
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	p.mesh = q
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.vertex_color_use_as_albedo = true
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = pm
	p.position = Vector3(0, 0.6, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.9
	p.direction = Vector3.UP
	p.spread = 30.0
	p.gravity = Vector3(0, 0.25, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.6
	var g := Gradient.new()
	g.set_color(0, Color(0.8, 0.95, 1.0, 1.0))
	g.set_color(1, Color(0.4, 0.7, 1.0, 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 90.0
	n.add_child(p)
	return n
