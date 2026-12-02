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
var _cig: Node3D        ## the cigarette, turned so its own length runs along -Z from the filter
var _len_node: Node3D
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
	add_child(_ash)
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
	add_child(_ember)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.45, 0.15)
	_glow.omni_range = 0.22
	_glow.light_energy = 0.15
	_glow.shadow_enabled = false
	add_child(_glow)
	_rise = _smoke(18, 4.0, 0.014, false)
	add_child(_rise)
	_breath = _smoke(26, 2.6, 0.035, true)
	add_child(_breath)


## The cigarette from the pack's model, its filter at the origin and its length along -Z, a cigarette's size.
func _make_cig() -> Node3D:
	var holder := Node3D.new()
	if not ResourceLoader.exists(PATH):
		return holder
	var inst: Node3D = (load(PATH) as PackedScene).instantiate()
	var cig: Node3D = null
	for c in inst.find_children("*", "Node3D", true, false):
		if String(c.name).begins_with("cigarette"):
			cig = c
			break
	if cig == null:
		inst.free()
		return holder
	# Its pieces, where they sit in the model, and which end the filter is
	var parts := []
	var bb := AABB()
	var first := true
	var filt := Vector3.ZERO
	for mi in cig.find_children("*", "MeshInstance3D", true, false):
		var tr := Arms._chain(mi, inst)
		var a: AABB = tr * (mi as MeshInstance3D).get_aabb()
		bb = a if first else bb.merge(a)
		first = false
		if String(mi.name).contains("filter"):
			filt = a.get_center()
		parts.append([(mi as MeshInstance3D).mesh, tr, (mi as MeshInstance3D).get_active_material(0)])
	var axis := 0
	for i in 3:
		if bb.size[i] > bb.size[axis]:
			axis = i
	var along := Vector3.ZERO
	along[axis] = 1.0
	var c := bb.get_center()
	if (filt - c).dot(along) > 0.0:
		along = -along   # from the filter toward the lit end
	var filter_end: Vector3 = c - along * bb.size[axis] * 0.5
	var sc := LENGTH / maxf(bb.size[axis], 0.0001)
	var turn := Basis(Quaternion(along, Vector3(0, 0, -1)))
	for p in parts:
		var m := MeshInstance3D.new()
		m.mesh = p[0]
		m.material_override = p[2]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tr: Transform3D = p[1]
		m.transform = Transform3D(turn.scaled(Vector3.ONE * sc) * tr.basis, turn * ((tr.origin - filter_end) * sc))
		holder.add_child(m)
	inst.free()
	return holder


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
	# It burns down: the lit end comes back toward the mouth
	var burnt := 1.0 - left / (BURN * float(spec.get("burn", 1.0)))
	var length := lerpf(1.0, 0.45, burnt)
	var dir := (TIP - MOUTH).normalized()
	_len_node.transform = Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(1, 1, length)), MOUTH)
	var tip := MOUTH + dir * LENGTH * length
	# The ash: it grows on the lit end and holds a while, then falls (sooner on the run, or when the gun kicks)
	_ash_k = minf(1.0, _ash_k + delta * _rate / 26.0)
	var ash_len := 0.012 * _ash_k
	_ash.visible = _ash_k > 0.05
	_ash.transform = Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, ash_len, 1)), tip + dir * ash_len * 0.5)
	var jolt := player != null and (float(player.get("cur_speed")) > 5.0 or (player.get("weapon") != null and float(player.weapon.get("_kick")) > 0.4))
	if _ash_k >= 1.0 or (jolt and _ash_k > 0.35):
		_ash_k = 0.0
	_ember.position = tip
	_glow.position = tip
	_rise.position = tip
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
	_ember.visible = not aiming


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
