extends SceneTree
## Testing aid: the grand pieces of 0.53 (WBuildGrand) alone, on a lawn at noon, without the world (quick to draw
## without a GPU): a row of every piece, then a small hall of them, snapped from several sides.
## Run: godot --path . --resolution 1280x720 --fixed-fps 60 -s tools/grand_view.gd   (OUT=/dir for the pictures)

var b
var root3: Node3D
var cam: Camera3D


func _mat(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := _mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


## A stand-in for the builder (WBuilder wants the whole game about it): its parts, and plain boxes for the frame.
class Rig extends Node3D:
	var w := {}
	var _ok_m: StandardMaterial3D

	func _part(n: Node3D, body: StaticBody3D, size: Vector3, pos: Vector3, m: Material, is_ghost: bool) -> MeshInstance3D:
		if m == null and not is_ghost:
			return null
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m if not is_ghost else _ok_m
		mi.position = pos
		n.add_child(mi)
		return mi

	func _cyl(n: Node3D, r: float, h: float, pos: Vector3, m: Material, is_ghost: bool) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = h
		cm.radial_segments = 8
		mi.mesh = cm
		mi.material_override = m if not is_ghost else _ok_m
		mi.position = pos
		n.add_child(mi)
		return mi

	func _cone(n: Node3D, r: float, h: float, pos: Vector3, m: Material, is_ghost: bool) -> MeshInstance3D:
		var mi := _cyl(n, r, h, pos, m, is_ghost)
		(mi.mesh as CylinderMesh).top_radius = 0.0
		return mi

	func _glow(n: Node3D, at: Vector3, energy: float, reach: float, col := Color(1.0, 0.72, 0.42)) -> void:
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = energy
		l.omni_range = reach
		l.position = at
		n.add_child(l)

	func make(k: String, footing: bool) -> Node3D:
		var n := Node3D.new()
		var body := StaticBody3D.new()
		n.add_child(body)
		var m: Dictionary = w._m
		match k:
			"floor":
				_part(n, body, Vector3(3, 1.2, 3), Vector3(0, -0.45, 0), m.wood, false)
			"stonewall":
				_part(n, body, Vector3(3, 3.0, 0.5), Vector3(0, 1.5, 0), m.stone, false)
			"window":
				_part(n, body, Vector3(3, 1.0, 0.5), Vector3(0, 0.5, 0), m.stone, false)
				_part(n, body, Vector3(3, 0.8, 0.5), Vector3(0, 2.6, 0), m.stone, false)
				for x in [-1.1, 1.1]:
					_part(n, body, Vector3(0.8, 1.2, 0.5), Vector3(x, 1.6, 0), m.stone, false)
			"roof":
				_part(n, body, Vector3(3.2, 0.25, 3.2), Vector3(0, 0.12, 0), m.thatch, false)
			_:
				WBuildGrand.draw(self, n, body, k, false, footing)
		return n


func _put(k: String, p: Vector3, yaw := 0.0, footing := true) -> Node3D:
	var n: Node3D = b.make(k, footing)
	b.add_child(n)
	n.position = p
	n.rotation.y = yaw
	return n


func _init() -> void:
	root3 = Node3D.new()
	get_root().add_child(root3)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.7, 0)
	sun.shadow_enabled = true
	root3.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	ground.mesh = pm
	ground.material_override = _mat(Color(0.4, 0.42, 0.3))
	ground.position.y = -0.01
	root3.add_child(ground)
	b = Rig.new()
	b._ok_m = _mat(Color(0.75, 0.9, 0.7, 0.35))
	b.w = {"_m": {"wood": _mat(Color(0.33, 0.26, 0.2)), "darkwood": _mat(Color(0.2, 0.16, 0.13)), "stone": _mat(Color(0.42, 0.4, 0.38)),
		"darkstone": _mat(Color(0.24, 0.23, 0.22)), "iron": _mat(Color(0.2, 0.2, 0.21), 0.5, 0.7), "cloth": _mat(Color(0.5, 0.44, 0.36)),
		"thatch": _mat(Color(0.48, 0.4, 0.26)), "soil": _mat(Color(0.17, 0.13, 0.1)), "leaf": _mat(Color(0.32, 0.4, 0.22)),
		"flame": _glow(Color(1.0, 0.95, 0.8), 6.0), "ember": _glow(Color(1.0, 0.45, 0.15), 3.0), "cold": _mat(Color(0.12, 0.11, 0.1))}}
	root3.add_child(b)
	cam = Camera3D.new()
	cam.fov = 60.0
	root3.add_child(cam)
	cam.make_current()
	# Frames are drawn only for the shots (no GPU here; run with --fixed-fps 60)
	RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _shot(name: String, eye: Vector3, at: Vector3) -> void:
	cam.position = eye
	cam.look_at(at, Vector3.UP)
	RenderingServer.render_loop_enabled = true   # (needs --fixed-fps 60)
	for i in 5:
		await RenderingServer.frame_post_draw
	var out := OS.get_environment("OUT")
	if out == "":
		out = "user://"
	get_root().get_texture().get_image().save_png(out.path_join("grand_%s.png" % name))
	print("snap ", name)
	RenderingServer.render_loop_enabled = false


func _run() -> void:
	# A row of every piece, 4 m apart, along x at z = 0
	var row := ["paving", "column", "archway", "battlement", "hedge", "flower_bed", "runner", "high_seat", "chandelier", "spire", "dome"]
	for i in row.size():
		var k: String = row[i]
		var y := 0.0
		if k in ["spire", "dome"]:
			y = 0.0   # on the ground here, to be seen whole
		_put(k, Vector3(i * 4.0, y, 0), 0.0)
	# The hall, at z = 20: a floor 5 by 4, stone walls with an archway front, battlements, roofs, a dome and spires
	var hz := 20.0
	for i in 5:
		for j in 4:
			_put("floor", Vector3((i + 0.5) * 3.0, 0.5, hz + (j + 0.5) * 3.0))
	for i in 5:
		_put("archway" if i == 2 else "stonewall", Vector3((i + 0.5) * 3.0, 0.5, hz))
		_put("stonewall", Vector3((i + 0.5) * 3.0, 0.5, hz + 12.0))
		_put("battlement", Vector3((i + 0.5) * 3.0, 3.5, hz), 0.0, false)
	for j in 4:
		for x in [0.0, 15.0]:
			_put("window" if j in [1, 2] else "stonewall", Vector3(x, 0.5, hz + (j + 0.5) * 3.0), PI * 0.5)
	for i in 5:
		for j in 4:
			var k := "roof"
			if i == 2 and j == 1:
				k = "dome"
			elif (i == 0 or i == 4) and j == 0:
				k = "spire"
			_put(k, Vector3((i + 0.5) * 3.0, 3.5, hz + (j + 0.5) * 3.0))
	for s in [-1.0, 1.0]:
		_put("column", Vector3(7.5 + s * 1.5, 0, hz - 3.0))
		_put("flower_bed", Vector3(7.5 + s * 4.0, 0, hz - 1.8))
		for j in 2:
			_put("hedge", Vector3(7.5 + s * 3.0, 0, hz - 4.5 - j * 3.0), PI * 0.5)
	for j in 3:
		_put("paving", Vector3(7.5, 0.0, hz - 1.5 - j * 3.0))
	_put("runner", Vector3(7.5, 0.68, hz + 4.5))
	_put("high_seat", Vector3(7.5, 0.68, hz + 10.5), PI)
	_put("chandelier", Vector3(7.5, 0.68, hz + 6.5))
	await process_frame
	await _shot("row_a", Vector3(10.0, 3.0, -9.0), Vector3(10.0, 1.0, 0))
	await _shot("row_b", Vector3(30.0, 3.5, -9.0), Vector3(30.0, 1.2, 0))
	await _shot("row_close", Vector3(4.0, 2.2, -4.5), Vector3(4.0, 1.0, 0))
	await _shot("row_seat", Vector3(28.0, 1.8, -3.5), Vector3(28.0, 1.0, 0))
	await _shot("row_seat_front", Vector3(28.6, 1.9, 3.6), Vector3(28.0, 1.1, 0))
	await _shot("row_hedge", Vector3(15.0, 1.8, -4.0), Vector3(16.0, 0.8, 0))
	await _shot("hall_front", Vector3(7.5, 2.2, hz - 16.0), Vector3(7.5, 2.5, hz))
	await _shot("hall_corner", Vector3(26.0, 9.0, hz - 10.0), Vector3(7.5, 3.0, hz + 6.0))
	await _shot("hall_inside", Vector3(7.5, 2.0, hz + 1.0), Vector3(7.5, 1.4, hz + 12.0))
	quit()
