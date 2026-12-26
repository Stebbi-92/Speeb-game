class_name WNestLook
## How a nest looks (the "burn it out" step: WWasteland.make_nest): no longer a red ball, but a grown thing. A
## mound of husk and ash heaped up over the ground, ridged and lumped, split by veins of red light that crawl
## with a slow pulse; sacs swelling in its flanks; a wet maw at its crown; spines of old bone through its hide;
## roots creeping out across the ground. Only the look: its solid sphere and its life are as they were.

const HIDE_SHADER := """
shader_type spatial;
uniform vec4 hide : source_color = vec4(0.16, 0.07, 0.06, 1.0);
uniform vec4 crust : source_color = vec4(0.3, 0.26, 0.22, 1.0);
uniform vec4 vein : source_color = vec4(1.0, 0.16, 0.05, 1.0);
uniform float glow = 1.8;
uniform float scale = 1.6;
varying vec3 op;
float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { op = VERTEX; }
void fragment() {
	vec3 p = op * scale;
	float n = n3(p * 1.3) * 0.6 + n3(p * 3.1) * 0.3 + n3(p * 7.0) * 0.1;
	// ridged lines: where the noise crosses its middle
	float r = 1.0 - abs(n3(p * 1.7 + vec3(0.0, TIME * 0.05, 0.0)) * 2.0 - 1.0);
	float r2 = 1.0 - abs(n3(p * 4.2 + 11.0) * 2.0 - 1.0);
	float v = smoothstep(0.93, 0.985, r) + smoothstep(0.95, 0.99, r2) * 0.4;
	float pulse = 0.65 + 0.35 * sin(TIME * 2.4 - op.y * 2.5);
	float up = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 base = mix(hide.rgb, crust.rgb, smoothstep(0.45, 0.75, n) * (0.4 + 0.6 * up));
	ALBEDO = mix(base, vein.rgb * 0.4, v);
	ROUGHNESS = mix(0.85, 0.35, v + (1.0 - smoothstep(0.3, 0.5, n)) * 0.4);
	SPECULAR = 0.4;
	EMISSION = vein.rgb * v * glow * pulse;
}
"""

const SAC_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform vec4 tint : source_color = vec4(1.0, 0.28, 0.08, 1.0);
uniform float phase = 0.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float pulse = 0.6 + 0.4 * sin(TIME * 2.4 + phase);
	// a membrane: dark where it is thick (the edge), lit from within where thin, its veins showing
	float vn = abs(sin(UV.x * 40.0 + sin(UV.y * 9.0) * 2.0) * sin(UV.y * 23.0));
	ALBEDO = tint.rgb * 0.18;
	ROUGHNESS = 0.15;
	SPECULAR = 0.9;
	EMISSION = tint.rgb * (0.2 + (1.0 - rim) * 1.3) * pulse * (0.75 + 0.25 * smoothstep(0.2, 0.0, vn));
}
"""

static var _hide_sh: Shader
static var _sac_sh: Shader


static func _shader(code: String) -> Shader:
	var s := Shader.new()
	s.code = code
	return s


## A lumpy body: a sphere pushed in and out by noise, flattened on its underside, scaled to size.
static func blob(size: Vector3, rough: float, nz: FastNoiseLite, seg := 28) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = seg
	sm.rings = seg / 2
	var arr := sm.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var v := vs[i]
		var d := 1.0 + rough * (nz.get_noise_3dv(v * 1.4) + 0.45 * nz.get_noise_3dv(v * 3.3 + Vector3(9, 9, 9)))
		v *= d
		if v.y < -0.35:
			v.y = lerpf(v.y, -0.35, 0.8)
		vs[i] = v * size
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	return st.commit()


## The nest's body as one mesh node (what pulses when hit), centred where the old ball was (1.2 m up), with
## its sacs, maw and spines under it; the roots go on `root`, on the ground.
static func build(root: Node3D, rr: RandomNumberGenerator) -> MeshInstance3D:
	if _hide_sh == null:
		_hide_sh = _shader(HIDE_SHADER)
		_sac_sh = _shader(SAC_SHADER)
	var nz := FastNoiseLite.new()
	nz.seed = rr.randi()
	nz.frequency = 0.9
	var hide := ShaderMaterial.new()
	hide.shader = _hide_sh
	var body := MeshInstance3D.new()
	body.mesh = blob(Vector3(1.75, 1.35, 1.75), 0.32, nz)
	body.material_override = hide
	body.position.y = 1.0
	# Lesser mounds grown against it
	for i in 3:
		var a := TAU * i / 3.0 + rr.randf_range(-0.5, 0.5)
		var lm := MeshInstance3D.new()
		var s := rr.randf_range(0.6, 0.95)
		lm.mesh = blob(Vector3(s, s * 0.8, s), 0.35, nz, 20)
		lm.material_override = hide
		lm.position = Vector3(cos(a) * 1.5, -0.55, sin(a) * 1.5)
		body.add_child(lm)
	# The sacs, swelling half out of its flanks, each on its own beat
	for i in 6:
		var a := TAU * i / 6.0 + rr.randf_range(-0.3, 0.3)
		var y := rr.randf_range(-0.2, 0.6)
		var sac := MeshInstance3D.new()
		var s := rr.randf_range(0.28, 0.45)
		sac.mesh = blob(Vector3(s, s * 1.15, s), 0.12, nz, 16)
		var sm := ShaderMaterial.new()
		sm.shader = _sac_sh
		sm.set_shader_parameter("phase", rr.randf() * TAU)
		sac.material_override = sm
		var rad := 1.55 * sqrt(maxf(0.15, 1.0 - y * y / 1.6))
		sac.position = Vector3(cos(a) * rad, y, sin(a) * rad)
		body.add_child(sac)
	# The maw at its crown: a lipped ring of hide about a glowing throat
	var lip := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.28
	tm.outer_radius = 0.58
	tm.rings = 18
	tm.ring_segments = 8
	lip.mesh = tm
	lip.material_override = hide
	lip.position = Vector3(0.15, 1.18, -0.1)
	lip.scale = Vector3(1.0, 0.7, 0.85)
	body.add_child(lip)
	var throat := MeshInstance3D.new()
	var tmm := ShaderMaterial.new()
	tmm.shader = _sac_sh
	tmm.set_shader_parameter("tint", Color(1.0, 0.4, 0.12))
	throat.mesh = blob(Vector3(0.36, 0.12, 0.32), 0.1, nz, 12)
	throat.material_override = tmm
	throat.position = Vector3(0.15, 1.1, -0.1)
	body.add_child(throat)
	# Spines of old bone through the hide, leaning out
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.62, 0.57, 0.48)
	bone.roughness = 0.7
	for i in 9:
		var a := TAU * i / 9.0 + rr.randf_range(-0.3, 0.3)
		var el := rr.randf_range(0.2, 1.0)
		var dir := Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el))
		var spine := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		var ln := rr.randf_range(0.5, 1.1)
		cm.bottom_radius = rr.randf_range(0.05, 0.09)
		cm.top_radius = 0.0
		cm.height = ln
		cm.radial_segments = 6
		cm.rings = 1
		spine.mesh = cm
		spine.material_override = bone
		var y := dir * Vector3(1.6, 1.25, 1.6) + dir * ln * 0.35
		spine.position = y
		var up := dir.normalized()
		var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		spine.basis = Basis(x, up, x.cross(up))
		body.add_child(spine)
	# Roots creeping out over the ground, each a run of tapering pieces
	var vein := ShaderMaterial.new()
	vein.shader = _hide_sh
	vein.set_shader_parameter("glow", 1.4)
	vein.set_shader_parameter("scale", 3.0)
	for i in 8:
		var a := TAU * i / 8.0 + rr.randf_range(-0.3, 0.3)
		var at := Vector3(cos(a), 0, sin(a)) * 1.4
		var ang := a
		var r := 0.2
		for seg in 4:
			var ln := rr.randf_range(0.7, 1.2)
			var d := Vector3(cos(ang), -0.05, sin(ang))
			var piece := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.bottom_radius = r
			cm.top_radius = r * 0.7
			cm.height = ln
			cm.radial_segments = 6
			cm.rings = 1
			piece.mesh = cm
			piece.material_override = vein
			piece.position = at + d * ln * 0.5 + Vector3(0, r * 0.4, 0)
			var x := d.cross(Vector3.UP).normalized()
			piece.basis = Basis(x, d.normalized(), x.cross(d.normalized()))
			piece.scale = Vector3(1.0, 1.0, 0.6)
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(piece)
			at += d * ln * 0.92
			ang += rr.randf_range(-0.5, 0.5)
			r *= 0.7
	return body
