class_name WSmoke
extends Node3D
## A cigarette, lit and left to burn while you keep at whatever you are doing: building, fighting, walking.
## It sits at the corner of your mouth, its lit end just in sight below; smoke rises off it, and now and
## then you draw on it (the end flares) and let the smoke go. It burns down on its own.
## "Cigarette packs" (Noah, CC-BY 4.0) gives the cigarette.
##
## How it behaves, after how a real one does:
## - The coal smoulders deep red (some 600 C at its face) and flares orange-yellow under a draw (near 900 C);
##   a wind feeds it the same way, and it flickers. Behind it the paper chars in a dark ring.
## - The thread of smoke off the lit end rises smooth for a hand's width, then breaks into curls (a still
##   plume goes from laminar to turbulent as it climbs); under a roof it hangs and layers. Smoke off the end
##   is thin and bluish, smoke breathed out is thicker and whiter. Breathed out on the move, it keeps some of
##   your speed; now and then it goes out through the nose instead.
## - The ash grows on the end, sags as it lengthens, and falls when it is too long, when you run or the gun
##   kicks, or when you cough: it drops, drifts with the wind and crumbles where it lands.
## - Rain on the coal hisses and dims it before it puts it out.
## - Flicked away, the end flies, bounces and rolls, throwing a few sparks where it first strikes, and glows a
##   while where it comes to rest. What smoking does to you (the nicotine) is WNicotine's.

const PATH := "res://assets/models/items/cigarettes/cigarettes.glb"
const BURN := 180.0      ## seconds one lasts
const DRAW_EVERY := 11.0 ## seconds between draws on it
const LENGTH := 0.084    ## a cigarette's length, in metres
const STUB := 0.3        ## what is left of its length when burnt down: the filter and a little paper
const ASH := 0.012       ## the longest the ash grows on the lit end before it falls (about a centimetre)
const ASH_GROW := 30.0   ## seconds the ash takes to grow that long, burning steadily
const SAG := 0.35        ## how far a full length of ash bends down off the line of the cigarette (radians)
const PAPER_R := 0.0035  ## the paper's radius, until the model is measured (paper_r)
## Where it sits, from the eye: the filter at the mouth below the view, the lit end before it and a touch to
## the right, standing up into the lower middle of the view (above the hotbar), so the glow sits on its end
const MOUTH := Vector3(0.008, -0.09, -0.09)
const TIP := Vector3(0.02, -0.07, -0.17)
const NOSE := Vector3(0.0, -0.035, -0.07)
## The coal's colour, smouldering and under a full draw
const COAL_IDLE := Color(0.85, 0.16, 0.03)
const COAL_DRAW := Color(1.0, 0.52, 0.14)
## Smoke off the lit end (fine, scatters blue) and smoke breathed out (thicker, whiter)
const SIDE_TINT := Color(0.7, 0.74, 0.84)
const BREATH_TINT := Color(0.88, 0.88, 0.88)
## How many puffs make each smoke. Many faint ones laid close, each overlapping the next by most of its width,
## so the smoke reads as one smooth veil and thread, not a string of dots (a few strong ones did that).
const RISE_N := 200
const RISE_SIZE := 0.03   ## a rising puff's card, drawn small at first (the thread is thin at the coal)
const BREATH_N := 140
const NOSE_N := 80

signal went_out   ## burnt down, rained out or pinched out
signal stubbed(at: Vector3)   ## its end came to rest there (burnt down or pinched out)
signal drew(depth: float)     ## a draw on it: how deep, about 0.6 to 1.2 (a full one is 1)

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
var _char: MeshInstance3D   ## the dark ring of charred paper just behind the coal
var _glow: OmniLight3D
var _rise: GPUParticles3D
var _breath: GPUParticles3D
var _nose: GPUParticles3D
var _draw_t := 0.0
var _drawing := 0.0     ## 0..1 while drawing on it
var _puff := 1.0        ## how deep this draw is
var _ash: MeshInstance3D   ## the grey ash at the lit end, growing till it falls
var _ash_k := 0.0       ## how long the ash has grown, 0..1
var _ash_hold := 1.0    ## how long this ash holds before it falls of its own weight (each one differs)
var _wet := 0.0         ## seconds out in the rain; past a few it is out
var _wet_limit := 4.0
var _hiss_t := 0.0
var _world_t := 0.0
var _gust := Vector3.ZERO   ## where the wind takes the smoke
var _blow := 0.0        ## the wind on the coal, 0..1
var _rate := 1.0        ## how fast it burns now
var _heat := 0.0        ## the coal's heat, 0 smouldering .. 1 a full draw
var _flick_t := 0.0     ## for the coal's flicker
var _shut := 0.0        ## how far under a roof (still air)
var coughed := 0.0      ## seconds since a cough shook it (counts down)


func _ready() -> void:
	visible = false
	_len_node = Node3D.new()
	add_child(_len_node)
	_cig = _make_cig()
	_len_node.add_child(_cig)
	_ash = MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.0031   # it narrows a little toward its end
	am.bottom_radius = 0.0034
	am.height = 1.0
	am.radial_segments = 8
	am.rings = 3
	_ash.mesh = am
	var asm := StandardMaterial3D.new()
	asm.albedo_color = Color(0.74, 0.73, 0.7)   # pale grey, as tobacco ash is
	asm.roughness = 1.0
	_ash.material_override = asm
	_ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cig.add_child(_ash)
	_char = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = PAPER_R + 0.0001
	cm.bottom_radius = PAPER_R + 0.0001
	cm.height = 0.0012
	cm.radial_segments = 10
	cm.rings = 1
	_char.mesh = cm
	var chm := StandardMaterial3D.new()
	chm.albedo_color = Color(0.2, 0.12, 0.06)   # scorched brown, not black
	chm.roughness = 1.0
	_char.material_override = chm
	_char.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cig.add_child(_char)
	_ember_mat = StandardMaterial3D.new()
	_ember_mat.albedo_color = Color(0.25, 0.08, 0.03)
	_ember_mat.emission_enabled = true
	_ember_mat.emission = COAL_IDLE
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
	_rise = _smoke(RISE_N, 4.5, RISE_SIZE, "rise")
	add_child(_rise)
	_breath = _smoke(BREATH_N, 2.8, 0.06, "breath")
	add_child(_breath)
	_nose = _smoke(NOSE_N, 2.2, 0.05, "nose")
	add_child(_nose)
	_shape(1.0)
	# The ash a hair narrower than the paper, the char a hair wider, so each shows where it should
	am.top_radius = paper_r * 0.88
	am.bottom_radius = paper_r * 0.97
	cm.top_radius = paper_r * 1.04
	cm.bottom_radius = paper_r * 1.04
	_len_node.transform = _seat()
	_place_tip()


## The cigarette's pieces from the pack's model, baked once: each surface's arrays with its points already
## where they sit on a cigarette whose filter is at the origin and whose length runs along -Z (LENGTH long),
## and its material. Shared by every cigarette.
static var _baked: Array = []
static var paper_r := PAPER_R   ## the paper's own radius, measured off the model when it is baked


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
			if not String(mi.name).contains("filter"):
				var r := 0.0
				for v in vs:
					if v.z < -LENGTH * 0.5:   # the paper's half toward the lit end
						r = maxf(r, Vector2(v.x, v.y).length())
				if r > 0.001:
					paper_r = r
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


## Smoke: the slow thread off the lit end ("rise"), a breath let out through the mouth ("breath"), or
## through the nose ("nose": two thin jets, down and forward).
func _smoke(n: int, life: float, size: float, kind: String) -> GPUParticles3D:
	var breath := kind != "rise"
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.local_coords = false   # it stays where it was let out as you walk on
	p.one_shot = breath
	p.explosiveness = 0.35 if breath else 0.0   # a breath goes out over a second or so, not all at once
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	var m := ParticleProcessMaterial.new()
	match kind:
		"breath":
			m.direction = Vector3(0, 0.25, -1)
			m.spread = 14.0
			m.initial_velocity_min = 0.5
			m.initial_velocity_max = 0.9
			m.inherit_velocity_ratio = 0.7   # breathed out walking, it keeps some of your speed
		"nose":
			m.direction = Vector3(0, -0.7, -1)
			m.spread = 9.0
			m.initial_velocity_min = 0.35
			m.initial_velocity_max = 0.6
			m.inherit_velocity_ratio = 0.7
		_:
			# A warm thread: it leaves the coal slowly and climbs on its own heat
			m.direction = Vector3(0, 1, 0)
			m.spread = 3.0
			m.initial_velocity_min = 0.08
			m.initial_velocity_max = 0.14
	m.gravity = Vector3(0, 0.12, 0)
	m.damping_min = 0.4 if breath else 0.05
	m.damping_max = 0.8 if breath else 0.15
	# Near alike in size, so the thread keeps an even edge rather than going lumpy
	m.scale_min = 0.85 if breath else 0.9
	m.scale_max = 1.2 if breath else 1.1
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4 if breath else 0.2))
	if not breath:
		grow.add_point(Vector2(0.18, 0.3))   # thin while it rises smooth, then it spreads
	grow.add_point(Vector2(1, 3.0 if breath else 2.4))
	var gt := CurveTexture.new()
	gt.curve = grow
	m.scale_curve = gt
	var tint := BREATH_TINT if breath else SIDE_TINT
	var ramp := Gradient.new()
	ramp.set_color(0, Color(tint.r, tint.g, tint.b, 0.0))
	ramp.set_color(1, Color(tint.r * 0.95, tint.g * 0.95, tint.b * 0.97, 0.0))
	# Each puff faint (they lie many deep), thinning as it spreads so the smoke fades out, not off
	var a := 0.09 if breath else 0.085
	ramp.add_point(0.08, Color(tint.r, tint.g, tint.b, a))
	ramp.add_point(0.45, Color(tint.r, tint.g, tint.b, a * 0.7))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	m.color_ramp = rt
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	m.turbulence_noise_scale = 5.0   # broad slow swirls, so puffs side by side curl together as one strand
	if not breath:
		# Laminar, then turbulent: no curl for the first hand's width, then it breaks up
		var inf := Curve.new()
		inf.add_point(Vector2(0.0, 0.0))
		inf.add_point(Vector2(0.14, 0.02))
		inf.add_point(Vector2(0.35, 0.8))
		inf.add_point(Vector2(1.0, 1.0))
		var it := CurveTexture.new()
		it.curve = inf
		m.turbulence_influence_over_life = it
		m.turbulence_influence_min = 0.16   # all alike, or neighbours part and the thread breaks into beads
		m.turbulence_influence_max = 0.16
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _soft_mat()
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static var _soft: StandardMaterial3D


## A soft round puff, drawn facing you, for every smoke and dust.
static func _soft_mat() -> StandardMaterial3D:
	if _soft != null:
		return _soft
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	# Falling off as a bell does, not in a straight line: no rim to each puff for the eye to find
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	for k in [[0.2, 0.8], [0.4, 0.45], [0.6, 0.18], [0.8, 0.04]]:
		g.add_point(k[0], Color(1, 1, 1, k[1]))
	var soft := GradientTexture2D.new()
	soft.gradient = g
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 64
	soft.height = 64
	mat.albedo_texture = soft
	_soft = mat
	return mat


## Lights one: it burns for BURN seconds.
func light(who: Node3D = null, kind: Dictionary = {}, left_now := -1.0) -> void:
	player = who
	if not kind.is_empty():
		spec = kind
	lit = true
	left = BURN * float(spec.get("burn", 1.0)) if left_now < 0.0 else left_now
	# Thick leaf gives a heavier thread of smoke
	var thick: bool = "thick" in spec.get("traits", [])
	_rise.amount = int(RISE_N * 1.5) if thick else RISE_N
	(_rise.draw_pass_1 as QuadMesh).size = Vector2.ONE * (RISE_SIZE * 1.5 if thick else RISE_SIZE)
	_draw_t = 2.0
	_ash_k = 0.0
	_ash_hold = randf_range(0.7, 1.0)
	_wet = 0.0
	visible = true
	_len_node.visible = true
	_rise.emitting = true


## Puts it out at once. how: "pinch" (flicked away, still lit), "burnt" (down to the filter, dropped),
## "rain" (out and wet, let fall) or "slip" (it falls from your lips, lit).
func put_out(how := "pinch") -> void:
	if lit:
		went_out.emit.call_deferred()
		if player != null and (left > 1.0 or how == "burnt") and is_inside_tree():
			stubbed.emit(_flick(how))
	lit = false
	_rise.emitting = false
	visible = false


## A cough: the smoke comes out in broken bursts, the ash shakes off, the view jolts, and anyone near hears.
func cough(hard := 1.0) -> void:
	if not lit:
		return
	coughed = 1.5
	_drawing = minf(_drawing, 0.2)   # the draw is cut short
	_breath.restart()
	(_breath.process_material as ParticleProcessMaterial).initial_velocity_max = 1.6
	_breath.emitting = true
	if _ash_k > 0.15:
		_shed_ash()
	if player == null:
		return
	if player.has_method("shake"):
		player.shake(0.12 + 0.12 * hard)
	var lvl = player.get_parent()
	if lvl and lvl.has_method("sfx"):
		lvl.sfx("cough", -6.0 + 4.0 * hard, null, randf_range(0.95, 1.05))
	if lvl and lvl.has_method("noise"):
		lvl.noise(player.global_position, 8.0 + 10.0 * hard)


func _process(delta: float) -> void:
	coughed = maxf(0.0, coughed - delta)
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
		left = 0.0
		put_out("burnt")
		return
	# It burns down: the lit end comes back toward the mouth, from a whole one to a stub at the filter
	_shape(lerpf(1.0, STUB, burnt_k()))
	# The ash: it grows on the lit end and holds a while, then falls of its weight (sooner on the run, when
	# the gun kicks, or when you cough)
	_ash_k = minf(1.0, _ash_k + delta * _rate / ASH_GROW)
	var jolt := player != null and (float(player.get("cur_speed")) > 5.0 or (player.get("weapon") != null and float(player.weapon.get("_kick")) > 0.4))
	if _ash_k >= _ash_hold or (jolt and _ash_k > 0.35):
		_shed_ash()
	_place_tip()
	(_rise.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.12, 0) + _gust
	(_breath.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.12, 0) + _gust
	(_nose.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.12, 0) + _gust
	# Under a roof the air is still: the thread rises smooth further and hangs
	var rm := _rise.process_material as ParticleProcessMaterial
	rm.turbulence_noise_strength = lerpf(0.6, 0.25, _shut)
	_breath.position = MOUTH + Vector3(0, 0.04, -0.3)   # let out ahead, not in the eye
	_nose.position = NOSE + Vector3(0, 0, -0.18)
	# Now and then a draw on it: the end flares, and a moment later the smoke is let go
	_draw_t -= delta
	if _draw_t <= 0.0:
		_draw_t = DRAW_EVERY + randf_range(-2.0, 2.0)
		_drawing = 1.0
		_puff = randf_range(0.6, 1.2)
		if player != null:
			var lvl = player.get_parent()
			if lvl and lvl.has_method("sfx"):
				lvl.sfx("cig_draw", -4.0 + 4.0 * _puff)
		drew.emit(_puff)
	if _drawing > 0.0:
		var was := _drawing
		_drawing = maxf(0.0, _drawing - delta / 2.2)
		if was > 0.25 and _drawing <= 0.25 and coughed <= 0.0:
			_exhale()
	# The coal: hot under a draw (more for a deep one) or a wind, dull between, always a little alive
	var want := sin(clampf(1.0 - _drawing, 0.0, 1.0) * PI) * float(_drawing > 0.0) * clampf(_puff, 0.5, 1.2)
	want = maxf(want, _blow * 0.35)
	_heat = move_toward(_heat, want, delta * (4.0 if want > _heat else 1.2))   # it flares quick, dulls slow
	_flick_t += delta
	var flicker := 1.0 + 0.12 * sin(_flick_t * 23.0) * sin(_flick_t * 7.3 + 1.1) + 0.25 * _blow * sin(_flick_t * 31.0)
	var damp := 1.0 - 0.75 * clampf(_wet / maxf(_wet_limit, 0.1), 0.0, 1.0)   # rain on it dims it
	var glow := flicker * damp
	_ember_mat.emission = COAL_IDLE.lerp(COAL_DRAW, _heat)
	_ember_mat.emission_energy_multiplier = 1.4 * glow   # (the colour carries the heat: more energy only whites it out)
	_glow.light_energy = 0.12 * glow * (1.0 + 3.0 * _heat)   # but it lights the paper and ash more
	_glow.light_color = Color(1.0, 0.38 + 0.2 * _heat, 0.12 + 0.08 * _heat)
	# Out of the way down the sights
	var arms = player.get("weapon") if player else null
	var aiming: bool = arms != null and float(arms.get("_aim")) > 0.3
	_len_node.visible = not aiming


## The smoke let go after a draw: mostly through the mouth, now and then through the nose; a deeper draw,
## more of it.
func _exhale() -> void:
	var nose := randf() < 0.25
	var ps: GPUParticles3D = _nose if nose else _breath
	ps.amount = int(float(NOSE_N if nose else BREATH_N) * clampf(_puff, 0.6, 1.2))
	(ps.process_material as ParticleProcessMaterial).initial_velocity_max = (0.6 if nose else 0.9) * (0.8 + 0.3 * _puff)
	ps.restart()
	ps.emitting = true
	if player != null:
		var lvl = player.get_parent()
		if lvl and lvl.has_method("sfx"):
			lvl.sfx("cig_exhale", -10.0 + 4.0 * _puff)


## How far it has burnt, 0 (just lit) to 1 (down to the filter).
func burnt_k() -> float:
	return clampf(1.0 - left / maxf(BURN * float(spec.get("burn", 1.0)), 0.001), 0.0, 1.0)


## The cigarette's seat from the eye: the filter at MOUTH, its length toward TIP.
func _seat() -> Transform3D:
	return Transform3D(Basis.looking_at((TIP - MOUTH).normalized(), Vector3.UP), MOUTH)




## The lit end, ash and glow at the cigarette's burning end as it now is, and its smoke rising off it. The
## ash sags toward the ground as it grows (whichever way your head is turned).
func _place_tip() -> void:
	var tip := tip_local()
	var ash_len := maxf(ASH * _ash_k, 0.0002)
	_ash.visible = _ash_k > 0.05
	var axis := Vector3(0, 0, -1)
	var dir := axis
	if _cig.is_inside_tree():
		var down: Vector3 = _cig.global_basis.inverse() * Vector3.DOWN
		var side := down - axis * down.dot(axis)
		if side.length() > 0.01:
			dir = (axis + side.normalized() * tan(SAG * _ash_k * _ash_k)).normalized()
	var turn := Basis(Quaternion(Vector3.UP, dir))
	_ash.transform = Transform3D(turn * Basis.from_scale(Vector3(1, ash_len, 1)), tip + dir * ash_len * 0.5)
	_char.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), tip + Vector3(0, 0, 0.0008))
	_ember.position = tip
	_glow.position = tip + Vector3(0, 0, -0.002)   # just off the burning face, so its light falls on the paper and ash
	_rise.position = _len_node.transform * (tip + dir * ash_len)


## The lit end, where it is in the world.
func tip_global() -> Vector3:
	return _cig.global_transform * tip_local() if _cig.is_inside_tree() else global_position


## The ash falls: what has grown drops off the end, drifts down with the wind and crumbles where it lands.
func _shed_ash() -> void:
	var k := _ash_k
	_ash_k = 0.0
	_ash_hold = randf_range(0.7, 1.0)
	if k < 0.12 or not is_inside_tree() or not _ash.visible:
		return
	var lvl: Node = player.get_parent() if player else world
	if lvl == null or not is_instance_valid(lvl):
		return
	var piece := MeshInstance3D.new()
	piece.mesh = _ash.mesh
	piece.material_override = _ash.material_override
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var at: Transform3D = _ash.global_transform
	var v := _carry() + Vector3(randf_range(-0.1, 0.1), -0.1, randf_range(-0.1, 0.1))
	# Ash is light and loose: it falls slow (drag), takes the wind, and breaks at the first touch
	var fl := Flown.new()
	fl.setup(piece, at, _fly(at.origin, v, 3.5, 0.0, 0.0, _gust * 0.8), false, "ash")
	lvl.add_child(fl)


## How fast the cigarette is moving with you (for what falls or is thrown from it).
func _carry() -> Vector3:
	if player is CharacterBody3D:
		return (player as CharacterBody3D).velocity
	return Vector3.ZERO


## A flight through the air from p at velocity v: gravity, drag (per second), the wind it drifts with, and
## what it strikes (anything solid, else the ground). bounce: how much of its speed it keeps off a hit (0
## stops at the first); grip: how much of its speed along the ground a hit takes. Returns {path: points
## a 60th of a second apart, hits: indices of the points it struck at, normal: the last surface's up}.
func _fly(p: Vector3, v: Vector3, drag: float, bounce: float, grip: float, wind := Vector3.ZERO) -> Dictionary:
	var dt := 1.0 / 60.0
	var path := PackedVector3Array([p])
	var hits: Array = []
	var up := Vector3.UP
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	var lvl = player.get_parent() if player else world
	var terrain = lvl.get("terrain") if lvl and is_instance_valid(lvl) else null
	var skip: Array = [(player as CollisionObject3D).get_rid()] if player is CollisionObject3D else []
	var rest := 0
	for i in 480:
		v += (Vector3(0, -9.8, 0) + (wind - v) * drag) * dt
		var nx := p + v * dt
		var hit := {}
		if space:
			var q := PhysicsRayQueryParameters3D.create(p, nx)
			q.exclude = skip
			q.collide_with_areas = false
			hit = space.intersect_ray(q)
		if hit.is_empty() and terrain != null:
			var gy: float = terrain.height_at(nx.x, nx.z)
			if nx.y < gy:
				hit = {"position": Vector3(nx.x, gy, nx.z), "normal": Vector3.UP}
		if hit.is_empty():
			p = nx
			path.append(p)
			continue
		up = hit.normal
		p = (hit.position as Vector3) + up * 0.004
		path.append(p)
		hits.append(path.size() - 1)
		var vn := up * v.dot(up)
		var vt := v - vn
		v = vt * (1.0 - grip) - vn * bounce
		if bounce <= 0.0 or v.length() < 0.35:
			# Settled: roll a little way on, if it still has speed along the ground
			if bounce > 0.0 and vt.length() > 0.05:
				var roll := vt * (1.0 - grip)
				for j in 20:
					roll *= 0.88
					var nr := p + roll * dt
					if terrain != null and up.y > 0.9 and lvl.get("terrain") == terrain:
						nr.y = maxf(nr.y, float(terrain.height_at(nr.x, nr.z)) + 0.004)
					p = nr
					path.append(p)
			rest = path.size()
			break
		if v.dot(up) < 0.05:   # too slow to leave the ground again: it slides
			v -= up * v.dot(up)
	return {"path": path, "hits": hits, "normal": up}


## Its end leaves the mouth. Pinched out it is flicked away, still lit; burnt down it drops at your feet;
## rained out it falls dark; slipped it tumbles from your lips. It flies, strikes, bounces and rolls, and
## where it rests is where its stub lies. Returns where.
func _flick(how: String) -> Vector3:
	var lvl = player.get_parent() if player else null
	if lvl == null or not is_inside_tree():
		return _ground_at()
	var from := tip_global().lerp(global_transform * MOUTH, 0.6)
	var b := global_transform.basis
	var fwd := -b.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := b.x
	var v := _carry()
	match how:
		"pinch":
			v += fwd * randf_range(2.6, 3.6) + right * randf_range(0.4, 1.2) + Vector3.UP * randf_range(1.4, 2.0)
		"burnt":
			v += fwd * 0.6 + Vector3.UP * 0.4
		_:
			v += fwd * 0.4 + right * randf_range(-0.2, 0.2)
	var fl := _fly(from, v, 0.4, 0.32, 0.35)
	var butt := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.004
	bm.bottom_radius = 0.004
	bm.height = 0.025
	butt.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.55, 0.3)
	mat.emission_enabled = how != "rain"
	mat.emission = COAL_IDLE
	mat.emission_energy_multiplier = 1.4
	butt.material_override = mat
	butt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f := Flown.new()
	f.setup(butt, Transform3D(Basis(Vector3.UP, randf() * TAU), from), fl, how != "rain", "butt")
	lvl.add_child(f)
	var path: PackedVector3Array = fl.path
	return path[path.size() - 1]


## The weather about it: it burns quicker on the run and in a wind (which also tears the odd spark off a
## hard draw), the wind takes its smoke, and rain with no roof overhead hisses on the coal, dims it, and puts
## it out.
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
	var blow := 0.0
	if weather:
		var wk: Dictionary = weather.KINDS.get(weather.kind, {})
		blow = float(wk.get("wind", 0.4)) * float(weather.k) * (1.0 - float(weather.inside))
		_wet_limit = 12.0 if steady else 4.0
		if player != null and weather.kind == "rain" and float(weather.k) > 0.5 and not weather.sheltered:
			_wet += delta
			_hiss_t -= delta
			if _hiss_t <= 0.0:
				_hiss_t = randf_range(0.4, 1.1)
				if lvl.has_method("sfx"):
					lvl.sfx("cig_sizzle", -14.0)
			if _wet > _wet_limit:
				_wet = 0.0
				if player == lvl.get("player") and lvl.get("hud"):
					lvl.hud.notify("The rain puts your cigarette out.")
				put_out("rain")
				return
		else:
			_wet = maxf(0.0, _wet - delta)
	_blow = clampf(blow, 0.0, 1.0)
	if not steady:
		_rate += blow * 0.6
	# The same wind the sails feel, so its lean and speed can be read (still under a roof)
	_shut = float(weather.inside) if weather else 0.0
	_gust = WFire.gust * (1.0 - _shut)
	# A hard draw in a strong wind tears a spark or two off the coal
	if _drawing > 0.5 and blow > 0.6 and randf() < delta * 0.8 and is_inside_tree():
		WSmoke.sparks(lvl if lvl else get_parent(), tip_global(), 2, _gust * 0.5)


## Where the end falls: at your feet, a little before you, on the ground.
func _ground_at() -> Vector3:
	if player == null:
		return global_position
	var lvl = player.get_parent()
	var at: Vector3 = (player as Node3D).global_position - (player as Node3D).global_transform.basis.z * 0.5
	var y: float = lvl.terrain.height_at(at.x, at.z) + 0.005 if lvl != null and lvl.get("terrain") else at.y
	return Vector3(at.x, y, at.z)


## A few sparks off a coal where it strikes, or torn off it in a wind: they fly, fall and die in half a second.
static func sparks(parent: Node, at: Vector3, n: int, push := Vector3.ZERO) -> void:
	if parent == null or not parent.is_inside_tree() or Net.dedicated:
		return
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.9
	p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.direction = (Vector3.UP + push).normalized()
	m.spread = 70.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 1.8
	m.gravity = Vector3(0, -6.0, 0)
	m.damping_min = 0.5
	m.damping_max = 1.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.75, 0.3, 1.0))
	ramp.set_color(1, Color(0.8, 0.15, 0.02, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	m.color_ramp = rt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.006, 0.006)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## A little grey puff where ash crumbles.
static func dust(parent: Node, at: Vector3) -> void:
	if parent == null or not parent.is_inside_tree() or Net.dedicated:
		return
	var p := GPUParticles3D.new()
	p.amount = 8
	p.lifetime = 1.2
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 80.0
	m.initial_velocity_min = 0.03
	m.initial_velocity_max = 0.1
	m.gravity = Vector3(0, -0.05, 0)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.6, 0.6, 0.58, 0.5))
	ramp.set_color(1, Color(0.6, 0.6, 0.58, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	m.color_ramp = rt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	q.material = _soft_mat()
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


## Something off the cigarette in flight (its flicked end, a fall of ash): it follows the path worked out for
## it, tumbling, then lies where it came to rest. A lit end throws sparks where it first strikes and glows a
## while; ash crumbles to dust.
class Flown extends Node3D:
	var path := PackedVector3Array()
	var hits: Array = []
	var lit := false
	var what := "butt"
	var t := 0.0
	var spin := Vector3.ZERO
	var piece: MeshInstance3D
	var _struck := false
	var _resting := false
	var normal := Vector3.UP

	func setup(m: MeshInstance3D, at: Transform3D, fl: Dictionary, glowing: bool, kind: String) -> void:
		piece = m
		add_child(m)
		path = fl.path
		hits = fl.hits
		normal = fl.normal
		lit = glowing
		what = kind
		transform = at
		spin = Vector3(randf_range(-14, 14), randf_range(-6, 6), randf_range(-14, 14)) * (0.3 if kind == "ash" else 1.0)

	func _process(delta: float) -> void:
		if _resting:
			return
		t += delta
		var i := mini(int(t * 60.0), path.size() - 1)
		var j := mini(i + 1, path.size() - 1)
		var f := t * 60.0 - float(i)
		position = path[i].lerp(path[j], clampf(f, 0.0, 1.0))
		if not hits.is_empty() and i >= int(hits[0]) and not _struck:
			_struck = true
			if what == "ash":
				WSmoke.dust(get_parent(), position)
				queue_free()
				return
			if lit:
				WSmoke.sparks(get_parent(), position, 6)
		if i >= path.size() - 1:
			_rest()
			return
		var k := 0.4 if _struck else 1.0   # it tumbles in the air, rolls once down
		basis = (basis * Basis.from_euler(spin * delta * k)).orthonormalized()

	func _rest() -> void:
		_resting = true
		if what == "ash":
			WSmoke.dust(get_parent(), position)
			queue_free()
			return
		# It lies along the ground, its long side flat
		var n := normal if normal.length() > 0.5 else Vector3.UP
		var along := n.cross(Vector3(randf() - 0.5, 0, randf() - 0.5).normalized())
		if along.length() < 0.01:
			along = Vector3.RIGHT
		basis = Basis(Quaternion(Vector3.UP, along.normalized()))
		position += n * 0.0035
		var mat := piece.material_override as StandardMaterial3D
		var tw := create_tween()
		if lit and mat:
			tw.tween_property(mat, "emission_energy_multiplier", 0.0, 6.0)
		tw.tween_interval(20.0)
		tw.tween_callback(queue_free)
