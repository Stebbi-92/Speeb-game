class_name WSmoke
extends Node3D
## A cigarette, lit and left to burn while you keep at whatever you are doing: building, fighting, walking.
## It sits at the corner of your mouth, its lit end just in sight below; smoke rises off it, and now and
## then you draw on it (the end glows) and let the smoke go. It burns down on its own.
## "Cigarette packs" (Noah, CC-BY 4.0) gives the cigarette.

const PATH := "res://assets/models/items/cigarettes/cigarettes.glb"
const BURN := 180.0      ## seconds one lasts
const DRAW_EVERY := 11.0 ## seconds between draws on it
const LENGTH := 0.084    ## a cigarette's length, in metres
const STUB := 0.3        ## what is left of its length when burnt down: the filter and a little paper
const ASH := 0.006       ## the longest the ash grows on the lit end before it falls
## Where it sits, from the eye: the filter at the mouth below the view, the lit end before it and a touch to
## the right, standing up into the lower middle of the view (above the hotbar), so the glow sits on its end
const MOUTH := Vector3(0.008, -0.09, -0.09)
const TIP := Vector3(0.02, -0.07, -0.17)

signal went_out   ## burnt down, rained out or pinched out
signal stubbed(at: Vector3)   ## its end dropped where you stand (burnt down or pinched out)

## The world a cigarette is smoked in, for one with no player of its own (a friend's, as seen here): its
## smoke leans with the same wind the sails take.
static var world: Node

var lit := false
var left := 0.0
var spec: Dictionary = {"burn": 1.0, "power": 1.0, "linger": 8.0}   ## the kind of leaf (see the wasteland's CIGS)
var player: Node3D
var _cig: MeshInstance3D   ## the cigarette, its own length along -Z from the filter; its lit end, ash and glow ride on it
var _len_node: Node3D   ## where it sits from the eye: the filter at the mouth, turned toward TIP
var _shaped := 1.0      ## how much of its length the cigarette is drawn at
var _ember: MeshInstance3D
var _ember_mat: StandardMaterial3D
var _glow: OmniLight3D
var _rise: GPUParticles3D
var _breath: GPUParticles3D
var _draw_t := 0.0
var _drawing := 0.0     ## 0..1 while drawing on it
var _ash: MeshInstance3D   ## the grey ash at the lit end, growing till it falls
var _ash_k := 0.0       ## how long the ash has grown, 0..1
var _wet := 0.0         ## seconds out in the rain; past a few it is out
var _world_t := 0.0
var _gust := Vector3.ZERO   ## where the wind takes the smoke
var _rate := 1.0        ## how fast it burns now


func _ready() -> void:
	visible = false
	_len_node = Node3D.new()
	add_child(_len_node)
	_cig = _make_cig()
	_len_node.add_child(_cig)
	_ash = MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.0034
	am.bottom_radius = 0.0034
	am.height = 1.0
	am.radial_segments = 8
	am.rings = 1
	_ash.mesh = am
	var asm := StandardMaterial3D.new()
	asm.albedo_color = Color(0.55, 0.54, 0.52)
	asm.roughness = 1.0
	_ash.material_override = asm
	_ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cig.add_child(_ash)
	_ember_mat = StandardMaterial3D.new()
	_ember_mat.albedo_color = Color(0.25, 0.08, 0.03)
	_ember_mat.emission_enabled = true
	_ember_mat.emission = Color(1.0, 0.35, 0.08)
	_ember_mat.emission_energy_multiplier = 1.5
	_ember = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.0042
	s.height = 0.006
	_ember.mesh = s
	_ember.material_override = _ember_mat
	_ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cig.add_child(_ember)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.45, 0.15)
	_glow.omni_range = 0.22
	_glow.light_energy = 0.15
	_glow.shadow_enabled = false
	_cig.add_child(_glow)   # on the cigarette itself, at its lit end, so it cannot drift off it
	_rise = _smoke(18, 4.0, 0.014, false)
	add_child(_rise)
	_breath = _smoke(26, 2.6, 0.035, true)
	add_child(_breath)
	_shape(1.0)
	_len_node.transform = _seat()
	_place_tip()


## The cigarette's pieces from the pack's model, baked once: each surface's arrays with its points already
## where they sit on a cigarette whose filter is at the origin and whose length runs along -Z (LENGTH long),
## and its material. Shared by every cigarette.
static var _baked: Array = []


## The cigarette from the pack's model, its filter at the origin and its length along -Z, a cigarette's size.
## Its true axis is taken from the paper's own cylinder, not from a box drawn square round it in the model:
## the model lays it at a slant, and a square box's longest side ran some 16 degrees off the paper, which set
## the lit end a couple of centimetres to the side of where its glow was put.
static func bake() -> Array:
	if not _baked.is_empty() or not ResourceLoader.exists(PATH):
		return _baked
	var inst: Node3D = (load(PATH) as PackedScene).instantiate()
	var cig: Node3D = null
	for c in inst.find_children("*", "Node3D", true, false):
		if String(c.name).begins_with("cigarette"):
			cig = c
			break
	if cig == null:
		inst.free()
		return _baked
	var parts := []   # [mesh, transform in the model, filter?]
	var body_len := -1.0
	var axis := Vector3.ZERO
	var centre := Vector3.ZERO
	var filt := Vector3.ZERO
	for mi in cig.find_children("*", "MeshInstance3D", true, false):
		var tr := Arms._chain(mi, inst)
		var m: Mesh = (mi as MeshInstance3D).mesh
		var la: AABB = m.get_aabb()
		if String(mi.name).contains("filter"):
			filt = tr * la.get_center()
		var k := 0
		for i in 3:
			if la.size[i] > la.size[k]:
				k = i
		var u := Vector3.ZERO
		u[k] = la.size[k]
		var long := (tr.basis * u).length()
		if long > body_len:   # the paper: the longest piece, its own long side is the cigarette's axis
			body_len = long
			axis = (tr.basis * u).normalized()
			centre = tr * la.get_center()
		parts.append([mi, tr])
	# Its two ends along that axis, from every point of every piece
	var lo := INF
	var hi := -INF
	for p in parts:
		var m: Mesh = (p[0] as MeshInstance3D).mesh
		for s in m.get_surface_count():
			for v in (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var d: float = ((p[1] as Transform3D) * v - centre).dot(axis)
				lo = minf(lo, d)
				hi = maxf(hi, d)
	if (filt - centre).dot(axis) > (lo + hi) * 0.5:
		axis = -axis   # from the filter toward the lit end
		var t := lo
		lo = -hi
		hi = -t
	var filter_end := centre + axis * lo
	var sc := LENGTH / maxf(hi - lo, 0.0001)
	var turn := Basis(Quaternion(axis, Vector3(0, 0, -1)))
	for p in parts:
		var mi: MeshInstance3D = p[0]
		var tr: Transform3D = p[1]
		var to := Transform3D(turn.scaled(Vector3.ONE * sc) * tr.basis, turn * ((tr.origin - filter_end) * sc))
		var nb := (turn * tr.basis).orthonormalized()
		for s in mi.mesh.get_surface_count():
			var src: Array = mi.mesh.surface_get_arrays(s)
			var arr: Array = []   # only what a plain paper needs: points, normals, its picture's place, the order
			arr.resize(Mesh.ARRAY_MAX)
			for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
				arr[k] = src[k]
			var vs: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
			for i in vs.size():
				vs[i] = to * vs[i]
			arr[Mesh.ARRAY_VERTEX] = vs
			if arr[Mesh.ARRAY_NORMAL] != null:
				var ns: PackedVector3Array = (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
				for i in ns.size():
					ns[i] = (nb * ns[i]).normalized()
				arr[Mesh.ARRAY_NORMAL] = ns
			_baked.append([arr, mi.get_active_material(s)])
	inst.free()
	return _baked


## The cigarette's own mesh, shaped by _shape as it burns.
func _make_cig() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "Cigarette"
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## The cigarette, burnt down to k of its length (1 a whole one): the paper's points past the burning line
## are drawn back onto it, so the filter keeps its size and the lit end comes back toward the mouth.
## Remade only when it has burnt a little further (some fifty times over a whole one).
func _shape(k: float) -> void:
	if absf(k - _shaped) < 0.012 and _cig.mesh != null:
		return
	_shaped = k
	var cut := -LENGTH * k
	var am := ArrayMesh.new()
	for b in bake():
		var arr: Array = (b[0] as Array).duplicate()
		var vs: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		for i in vs.size():
			if vs[i].z < cut:
				vs[i].z = cut
		arr[Mesh.ARRAY_VERTEX] = vs
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, b[1])
	_cig.mesh = am


## Where its lit end is now, on the cigarette itself (its filter at the origin, its length along -Z).
func tip_local() -> Vector3:
	return Vector3(0, 0, -LENGTH * _shaped)


## How much of it is left to burn, 0..1 (what a friend's figure is told, so theirs burns down alike).
func left_k() -> float:
	return clampf(left / maxf(BURN * float(spec.get("burn", 1.0)), 0.001), 0.0, 1.0) if lit else 0.0


## A friend's cigarette, told how much of theirs is left.
func set_left_k(k: float) -> void:
	if lit:
		left = clampf(k, 0.0, 1.0) * BURN * float(spec.get("burn", 1.0))


## Soft grey smoke: a slow rising thread, or a breath let out (a short burst, forward and up).
func _smoke(n: int, life: float, size: float, breath: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.local_coords = false   # it stays where it was let out as you walk on
	p.one_shot = breath
	p.explosiveness = 0.85 if breath else 0.0
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 0.4, -1) if breath else Vector3(0, 1, 0)
	m.spread = 22.0 if breath else 8.0
	m.initial_velocity_min = 0.35 if breath else 0.03
	m.initial_velocity_max = 0.6 if breath else 0.08
	m.gravity = Vector3(0, 0.12, 0)
	m.damping_min = 0.4
	m.damping_max = 0.8
	m.scale_min = 0.8
	m.scale_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.3))
	grow.add_point(Vector2(1, 3.0 if breath else 4.0))
	var gt := CurveTexture.new()
	gt.curve = grow
	m.scale_curve = gt
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.8, 0.8, 0.82, 0.0))
	ramp.set_color(1, Color(0.75, 0.75, 0.78, 0.0))
	ramp.add_point(0.12, Color(0.82, 0.82, 0.85, 0.32 if breath else 0.22))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	m.color_ramp = rt
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	m.turbulence_noise_scale = 2.0
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = g
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 64
	soft.height = 64
	mat.albedo_texture = soft
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Lights one: it burns for BURN seconds.
func light(who: Node3D = null, kind: Dictionary = {}, left_now := -1.0) -> void:
	player = who
	if not kind.is_empty():
		spec = kind
	lit = true
	left = BURN * float(spec.get("burn", 1.0)) if left_now < 0.0 else left_now
	# Thick leaf gives a heavier thread of smoke
	var thick: bool = "thick" in spec.get("traits", [])
	_rise.amount = 34 if thick else 18
	(_rise.draw_pass_1 as QuadMesh).size = Vector2.ONE * (0.034 if thick else 0.022)
	_draw_t = 2.0
	visible = true
	_rise.emitting = true


## Puts it out at once (its end flicked away).
func put_out() -> void:
	if lit:
		went_out.emit.call_deferred()
		if player != null and left > 1.0 and is_inside_tree():
			stubbed.emit(_ground_at())
	lit = false
	_rise.emitting = false
	visible = false


func _process(delta: float) -> void:
	if not lit:
		return
	_world_tick(delta)
	if not lit:
		return
	left -= delta * _rate
	if player and player.has_method("calm_for"):
		player.calm_for(float(spec.get("linger", 8.0)))   # steady nerves while it burns, fading after
		player.set("calm_power", float(spec.get("power", 1.0)))
	if left <= 0.0:
		_drop_butt()
		put_out()
		return
	# It burns down: the lit end comes back toward the mouth, from a whole one to a stub at the filter
	_shape(lerpf(1.0, STUB, burnt_k()))
	# The ash: it grows on the lit end and holds a while, then falls (sooner on the run, or when the gun kicks)
	_ash_k = minf(1.0, _ash_k + delta * _rate / 26.0)
	var jolt := player != null and (float(player.get("cur_speed")) > 5.0 or (player.get("weapon") != null and float(player.weapon.get("_kick")) > 0.4))
	if _ash_k >= 1.0 or (jolt and _ash_k > 0.35):
		_ash_k = 0.0
	_place_tip()
	(_rise.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.12, 0) + _gust
	(_breath.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.12, 0) + _gust
	_breath.position = MOUTH + Vector3(0, 0.04, -0.3)   # let out ahead, not in the eye
	# Now and then a draw on it: the end glows, and a moment later the smoke is let go
	_draw_t -= delta
	if _draw_t <= 0.0:
		_draw_t = DRAW_EVERY + randf_range(-2.0, 2.0)
		_drawing = 1.0
	if _drawing > 0.0:
		var was := _drawing
		_drawing = maxf(0.0, _drawing - delta / 2.2)
		if was > 0.25 and _drawing <= 0.25:
			_breath.restart()
			_breath.emitting = true
	var glow := 1.0 + 2.5 * sin(clampf(1.0 - _drawing, 0.0, 1.0) * PI) * float(_drawing > 0.0)
	_ember_mat.emission_energy_multiplier = 1.5 * glow
	_glow.light_energy = 0.12 * glow
	# Out of the way down the sights
	var arms = player.get("weapon") if player else null
	var aiming: bool = arms != null and float(arms.get("_aim")) > 0.3
	_len_node.visible = not aiming


## How far it has burnt, 0 (just lit) to 1 (down to the filter).
func burnt_k() -> float:
	return clampf(1.0 - left / maxf(BURN * float(spec.get("burn", 1.0)), 0.001), 0.0, 1.0)


## The cigarette's seat from the eye: the filter at MOUTH, its length toward TIP.
func _seat() -> Transform3D:
	return Transform3D(Basis.looking_at((TIP - MOUTH).normalized(), Vector3.UP), MOUTH)


## The lit end, ash and glow at the cigarette's burning end as it now is, and its smoke rising off it.
func _place_tip() -> void:
	var tip := tip_local()
	var ash_len := maxf(ASH * _ash_k, 0.0002)
	_ash.visible = _ash_k > 0.05
	_ash.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, ash_len, 1)), tip + Vector3(0, 0, -ash_len * 0.5))
	_ember.position = tip
	_glow.position = tip + Vector3(0, 0, -0.002)   # just off the burning face, so its light falls on the paper and ash
	_rise.position = _len_node.transform * (tip + Vector3(0, 0, -ash_len))


## The weather about it: it burns quicker on the run and in a wind, the wind takes its smoke, and rain
## with no roof overhead puts it out.
func _world_tick(delta: float) -> void:
	_rate = 1.0
	var lvl = player.get_parent() if player else world
	if not is_instance_valid(lvl):
		lvl = null
	var steady: bool = "steady" in spec.get("traits", [])
	if player != null and float(player.get("cur_speed")) > 5.0:
		_rate += 0.4
	if _drawing > 0.0:
		_rate += 2.0   # a draw burns it quicker
	var weather = lvl.get("weather") if lvl else null
	var sea = lvl.get("sea") if lvl else null
	var blow := 0.0
	if weather:
		var spec: Dictionary = weather.KINDS.get(weather.kind, {})
		blow = float(spec.get("wind", 0.4)) * float(weather.k) * (1.0 - float(weather.inside))
		if player != null and weather.kind == "rain" and float(weather.k) > 0.5 and not weather.sheltered:
			_wet += delta
			if _wet > (12.0 if steady else 4.0):
				_wet = 0.0
				if player == lvl.get("player") and lvl.get("hud"):
					lvl.hud.notify("The rain puts your cigarette out.")
				put_out()
				return
		else:
			_wet = maxf(0.0, _wet - delta)
	if not steady:
		_rate += blow * 0.6
	# The same wind the sails feel, so its lean and speed can be read (still under a roof)
	var shut: float = float(weather.inside) if weather else 0.0
	_gust = WFire.gust * (1.0 - shut)


## Burnt down: the end is dropped, and glows a moment on the ground before it dies.
func _drop_butt() -> void:
	var lvl = player.get_parent() if player else null
	if lvl == null or not is_inside_tree():
		return
	var at := _ground_at()
	stubbed.emit(at)
	var butt := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.004
	bm.bottom_radius = 0.004
	bm.height = 0.025
	butt.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.55, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.3, 0.05)
	mat.emission_energy_multiplier = 1.2
	butt.material_override = mat
	lvl.add_child(butt)
	butt.global_position = at
	butt.rotation = Vector3(PI * 0.5, randf() * TAU, 0)
	var tw := butt.create_tween()
	tw.tween_property(mat, "emission_energy_multiplier", 0.0, 6.0)
	tw.tween_interval(20.0)
	tw.tween_callback(butt.queue_free)


## Where the end falls: at your feet, a little before you, on the ground.
func _ground_at() -> Vector3:
	if player == null:
		return global_position
	var lvl = player.get_parent()
	var at: Vector3 = (player as Node3D).global_position - (player as Node3D).global_transform.basis.z * 0.5
	var y: float = lvl.terrain.height_at(at.x, at.z) + 0.005 if lvl != null and lvl.get("terrain") else at.y
	return Vector3(at.x, y, at.z)
