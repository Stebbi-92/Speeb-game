class_name WFountain
## A fountain that works: a round stone basin with a pedestal and a small bowl at its middle, a jet that leaps
## from the bowl's top and spills over its lip, and four little arcs from the basin's rim that meet at the
## pedestal (Speeb adores symmetry). The pool ripples where the water falls into it, and it burbles softly.
## The same water is set on a built fountain (WBuilder) and on a town square's (WDress.kp).

static var _water_m: ShaderMaterial
static var _drop_m: StandardMaterial3D
static var _mist_m: StandardMaterial3D
static var _stone_m: Material
static var _gold_m: StandardMaterial3D
static var _drop_mesh: SphereMesh
static var _burble: AudioStream


## Dresses a fountain basin of outer radius r whose rim stands rim_h above n's origin: the pedestal and bowl,
## the pool and the water. A ghost (the placing preview) gets only the stone, drawn in ghost_m.
static func dress(n: Node3D, r: float, rim_h: float, is_ghost := false, ghost_m: Material = null, body: StaticBody3D = null) -> void:
	var stone: Material = ghost_m if is_ghost else _stone()
	var gold: Material = ghost_m if is_ghost else _gold()
	var pool_y := rim_h * 0.78
	# the pedestal: a plinth in the pool, a fluted column, a collar, and the bowl on top
	var col_h := 0.85 + r * 0.2
	var col_r := r * 0.11
	_cyl(n, col_r * 1.7, 0.16, Vector3(0, pool_y + 0.02, 0), stone, 12)
	_cyl(n, col_r, col_h, Vector3(0, pool_y + col_h * 0.5, 0), stone, 12)
	_cyl(n, col_r * 1.35, 0.08, Vector3(0, pool_y + col_h * 0.55, 0), stone, 12)
	var top := pool_y + col_h
	var bowl_r := r * 0.36
	# (its top stops 2 cm under the water's face at top + 0.16: flush, the two fought and the stone showed
	# through the water in flickering wedges as the camera moved)
	var bowl := _cyl(n, bowl_r, 0.18, Vector3(0, top + 0.05, 0), stone, 20)
	(bowl.mesh as CylinderMesh).bottom_radius = col_r * 1.1
	_torus(n, bowl_r * 0.93, bowl_r * 1.02, Vector3(0, top + 0.16, 0), stone)
	# its finial: a little rounded knob the jet leaps from
	var knob := _cyl(n, col_r * 0.55, 0.22, Vector3(0, top + 0.24, 0), stone, 10)
	(knob.mesh as CylinderMesh).top_radius = col_r * 0.3
	var bud := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = col_r * 0.42
	bm.height = col_r * 0.84
	bm.radial_segments = 12
	bm.rings = 6
	bud.mesh = bm
	bud.material_override = stone
	bud.position = Vector3(0, top + 0.36, 0)
	n.add_child(bud)
	# Speeb's pawprint in gold on four sides of the column, as on the Pawprint Stone
	for i in 4:
		var a := i * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		var py := pool_y + col_h * 0.3
		var pad := _cyl(n, col_r * 0.32, 0.02, out * (col_r + 0.005) + Vector3(0, py, 0), gold, 10)
		pad.look_at_from_position(pad.position, pad.position + out, Vector3.UP)
		pad.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		for t in 3:
			var ta := -0.7 + t * 0.7
			var side := out.cross(Vector3.UP)
			var tp := out * (col_r + 0.005) + Vector3(0, py, 0) + side * sin(ta) * col_r * 0.5 + Vector3(0, cos(ta) * col_r * 0.5, 0)
			var toe := _cyl(n, col_r * 0.13, 0.02, tp, gold, 8)
			toe.look_at_from_position(toe.position, toe.position + out, Vector3.UP)
			toe.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	# four small spouts on the rim, each a lip of stone leaning in
	var spout_at := r * 0.74
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		var sp := _cyl(n, 0.075, 0.16, Vector3(sin(a), 0, cos(a)) * spout_at + Vector3(0, rim_h + 0.05, 0), stone, 10)
		sp.rotation = Vector3(-0.7, a, 0)
		(sp.mesh as CylinderMesh).top_radius = 0.05
	if body != null and not is_ghost:
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = col_r * 1.4
		cy.height = col_h + 0.4
		cs.shape = cy
		cs.position = Vector3(0, pool_y + cy.height * 0.5, 0)
		body.add_child(cs)
	if is_ghost:
		return
	# the water: the pool and the bowl's own, rippling
	_disc(n, r * 0.74, pool_y, 0.0)
	_disc(n, bowl_r * 0.9, top + 0.15, 1.0)
	var jet_y := top + 0.44
	# the jet: a quick leap up from the knob, falling back into the bowl in a soft spray
	var jet := _drops(150, 1.25, 0.042)
	jet.position = Vector3(0, jet_y, 0)
	jet.direction = Vector3.UP
	jet.spread = 5.0
	jet.initial_velocity_min = 3.0
	jet.initial_velocity_max = 3.5
	n.add_child(jet)
	# the veil: what the bowl spills over its lip, dropping in a ring to the pool
	var veil := _drops(170, 0.75, 0.032)
	veil.position = Vector3(0, top + 0.16, 0)
	veil.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	veil.emission_ring_axis = Vector3.UP
	veil.emission_ring_radius = bowl_r * 1.02
	veil.emission_ring_inner_radius = bowl_r * 0.98
	veil.emission_ring_height = 0.0
	veil.direction = Vector3.UP
	veil.spread = 30.0
	veil.initial_velocity_min = 0.3
	veil.initial_velocity_max = 0.6
	veil.radial_accel_min = 0.6
	veil.radial_accel_max = 1.0
	n.add_child(veil)
	# four arcs from the rim spouts, landing in the pool by the column
	var g := 9.8
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		var from := Vector3(sin(a), 0, cos(a)) * spout_at + Vector3(0, rim_h + 0.12, 0)
		var land := Vector3(sin(a), 0, cos(a)) * (col_r * 2.2)
		var d := Vector2(from.x - land.x, from.z - land.z).length()
		var drop := from.y - pool_y
		# leave at 55 degrees and come down at the landing spot: d = v cos t * T, -drop = v sin t * T - g T^2 / 2
		var th := deg_to_rad(55.0)
		var v := d / cos(th) * sqrt(g / (2.0 * (d * tan(th) + drop)))
		var arc := _drops(70, 2.0 * v * sin(th) / g + 0.12, 0.03)
		arc.position = from
		arc.direction = (Vector3(-sin(a), 0, -cos(a)) * cos(th) + Vector3.UP * sin(th)).normalized()
		arc.spread = 1.2
		arc.initial_velocity_min = v * 0.97
		arc.initial_velocity_max = v * 1.02
		n.add_child(arc)
	# a little white splash where the jets meet the pool
	var fizz := _mist(28)
	fizz.position = Vector3(0, pool_y + 0.02, 0)
	fizz.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	fizz.emission_ring_axis = Vector3.UP
	fizz.emission_ring_radius = bowl_r * 1.1
	fizz.emission_ring_inner_radius = col_r * 1.6
	fizz.emission_ring_height = 0.0
	n.add_child(fizz)
	# and its burble, soft and close
	if _burble == null:
		var st = load("res://assets/audio/amb_river.ogg").duplicate()
		st.loop = true
		_burble = st
	var snd := AudioStreamPlayer3D.new()
	snd.stream = _burble
	snd.bus = "World"
	snd.volume_db = -16.0
	snd.unit_size = 2.0
	snd.max_distance = 16.0
	snd.autoplay = true
	snd.position = Vector3(0, pool_y + 0.3, 0)
	n.add_child(snd)


## The water for a town square's fountain: the kit basin (a metre across its rim, 0.28 tall) is already set in n,
## and n is scaled to the square, so it is dressed at the kit's own size.
static func on_kit(n: Node3D) -> void:
	dress(n, 1.0, 0.28)


# ------------------------------------------------------------------ the parts

static func _cyl(n: Node3D, r: float, h: float, pos: Vector3, m: Material, seg := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	n.add_child(mi)
	return mi


static func _torus(n: Node3D, ri: float, ro: float, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = ri
	tm.outer_radius = ro
	tm.rings = 24
	tm.ring_segments = 6
	mi.mesh = tm
	mi.material_override = m
	mi.position = pos
	n.add_child(mi)


## A disc of rippling water, radius r, at height y. Its rings run out from the middle, where the water falls.
static func _disc(n: Node3D, r: float, y: float, phase: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	cm.radial_segments = 32
	cm.rings = 1
	cm.cap_bottom = false
	mi.mesh = cm
	var m: ShaderMaterial = _water().duplicate()
	m.set_shader_parameter("radius", r)
	m.set_shader_parameter("phase", phase)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, y, 0)
	n.add_child(mi)


## Water drops: small round beads that fall, catch the light and fade as they land.
static func _drops(amount: int, life: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.randomness = 0.3
	p.local_coords = true
	if _drop_mesh == null:
		_drop_mesh = SphereMesh.new()
		_drop_mesh.radius = 0.5
		_drop_mesh.height = 1.0
		_drop_mesh.radial_segments = 6
		_drop_mesh.rings = 3
	p.mesh = _drop_mesh
	if _drop_m == null:
		_drop_m = StandardMaterial3D.new()
		_drop_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_drop_m.vertex_color_use_as_albedo = true
		_drop_m.albedo_color = Color(1, 1, 1)
		_drop_m.roughness = 0.08
		_drop_m.metallic_specular = 0.9
		_drop_m.emission_enabled = true
		_drop_m.emission = Color(0.42, 0.62, 0.72)
		_drop_m.emission_energy_multiplier = 0.35
	p.material_override = _drop_m
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = size * 0.7
	p.scale_amount_max = size * 1.2
	var c := Curve.new()
	c.add_point(Vector2(0, 0.7))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0.75))
	p.scale_amount_curve = c
	var gr := Gradient.new()
	gr.set_color(0, Color(0.86, 0.96, 1.0, 0.9))
	gr.set_color(1, Color(0.7, 0.88, 1.0, 0.5))
	p.color_ramp = gr
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 70.0
	return p


## A short white fizz where falling water meets the pool.
static func _mist(amount: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.6
	p.randomness = 0.5
	p.local_coords = true
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	p.mesh = q
	if _mist_m == null:
		_mist_m = StandardMaterial3D.new()
		_mist_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mist_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mist_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mist_m.vertex_color_use_as_albedo = true
		var gt := GradientTexture2D.new()   # (a soft round puff)
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var gg := Gradient.new()
		gg.set_color(0, Color(1, 1, 1, 1))
		gg.set_color(1, Color(1, 1, 1, 0))
		gt.gradient = gg
		_mist_m.albedo_texture = gt
	p.material_override = _mist_m
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, -2.0, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.9
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.set_color(1, Color(0.9, 0.96, 1.0, 0.0))
	gr.add_point(0.2, Color(1, 1, 1, 0.55))
	p.color_ramp = gr
	var c := Curve.new()
	c.add_point(Vector2(0, 0.5))
	c.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 50.0
	return p


static func _water() -> ShaderMaterial:
	if _water_m == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;
uniform float radius = 1.0;
uniform float phase = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = lp.xz / max(radius, 0.01);
	float d = length(p);
	float t = TIME * 1.6 + phase;
	// rings running out from the middle, and four smaller sets where the arcs land
	float w = sin(d * 26.0 - t * 4.0) * (1.0 - d) * 0.6;
	for (int i = 0; i < 4; i++) {
		float a = 0.785398 + float(i) * 1.570796;
		vec2 c = vec2(sin(a), cos(a)) * 0.36;
		float e = length(p - c);
		w += sin(e * 46.0 - t * 6.0) * max(0.0, 1.0 - e * 3.2) * 0.5;
	}
	float edge = smoothstep(0.86, 1.0, d);
	vec3 deep = vec3(0.10, 0.34, 0.42);
	vec3 shallow = vec3(0.30, 0.62, 0.68);
	ALBEDO = mix(deep, shallow, edge * 0.6 + 0.5 + w * 0.15);
	ALPHA = 0.86;
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.8;
	EMISSION = vec3(0.04, 0.12, 0.14) + vec3(0.3, 0.4, 0.42) * smoothstep(0.55, 1.0, w);
	vec3 nrm = normalize(vec3(dFdx(w) * 8.0, 1.0, dFdy(w) * 8.0));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(nrm, 0.0)).xyz, 0.35));
}
"""
		_water_m = ShaderMaterial.new()
		_water_m.shader = sh
	return _water_m


static func _stone() -> Material:
	if _stone_m == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.84, 0.8)   # (the pale smooth stone of Speeb's places)
		m.roughness = 0.85
		_stone_m = m
	return _stone_m


static func _gold() -> StandardMaterial3D:
	if _gold_m == null:
		_gold_m = StandardMaterial3D.new()
		_gold_m.albedo_color = Color(0.86, 0.68, 0.3)
		_gold_m.metallic = 0.6
		_gold_m.roughness = 0.4
		_gold_m.emission_enabled = true
		_gold_m.emission = Color(0.4, 0.3, 0.1)
		_gold_m.emission_energy_multiplier = 0.2
	return _gold_m
