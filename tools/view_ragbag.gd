extends Node3D
## Picture aid: the Rag-Bag (WAirship) on flat ground, without the world: the hull alone, half built, whole on
## the ground, aloft from below with its burner lit, and at night; then the sloop and the longboat. Saves SHOT_OUT_<view>.png for each.
## Run: godot --path . res://tools/view_ragbag.tscn

## Stands in for the waste where the craft asks it something.
class Stub extends Node3D:
	var inv := Inventory.new(14)
	var terrain := Flat.new()
	var night := false
	var player = null
	var _m := {}
	func mat(c: Color, rough := 0.9, _noise := 0.35, _sc := 0.25, metal := 0.0) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		return m
	func box(pos: Vector3, size: Vector3, m: Material, _collide := true, _rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m
		mi.position = pos
		add_child(mi)
		return mi
	func cyl(pos: Vector3, radius: float, height: float, m: Material, _collide := true, top := -1.0, sides := 16) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = radius if top < 0 else top
		cm.bottom_radius = radius
		cm.height = height
		cm.radial_segments = sides
		mi.mesh = cm
		mi.material_override = m
		mi.position = pos
		add_child(mi)
		return mi
	func personal_interactable(_o, _p, _cb, _h := 0.0) -> void:
		pass

class Flat:
	func height_at(_x: float, _z: float) -> float:
		return 0.0
	func is_water(_x: float, _z: float, _d := 0.0) -> bool:
		return false


var _out := ""


func _ready() -> void:
	_out = OS.get_environment("SHOT_OUT")
	var w := Stub.new()
	add_child(w)
	w._m = {"darkwood": w.mat(Color(0.28, 0.2, 0.14)), "wood": w.mat(Color(0.45, 0.34, 0.24)), "cloth": w.mat(Color(0.5, 0.44, 0.36), 1.0)}
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.72, 0.84)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.58)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	ground.mesh = pm
	ground.material_override = w.mat(Color(0.5, 0.47, 0.4), 0.95)
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 55
	add_child(cam)
	cam.make_current()
	var a: WAirship = WAirship.new().setup(w, 1, WAirship.KIND)
	a.parts = ["hull"]
	a.fuel = 4.0
	add_child(a)
	a.set_physics_process(false)
	var look := func(from: Vector3, at: Vector3): cam.position = from; cam.look_at(at)
	look.call(Vector3(5.5, 3.0, 6.0), Vector3(0, 0.6, 0))
	await _shot("hull", a)
	a.parts = ["hull", "bag", "rigging"]
	look.call(Vector3(14, 6, 18), Vector3(0, 5, 0))
	await _shot("half", a)
	a.parts = WAirship.PARTS.duplicate()
	await _shot("whole", a)
	a.position.y = 24.0
	a.burning = true
	look.call(Vector3(18, 2, 26), Vector3(0, 28, 0))
	await _shot("aloft", a)
	look.call(Vector3(6, 1.6, 7), Vector3(0, 26, 0))
	await _shot("under", a)
	env.environment.background_color = Color(0.03, 0.035, 0.06)
	env.environment.ambient_light_color = Color(0.05, 0.05, 0.07)
	sun.light_energy = 0.03
	look.call(Vector3(18, 2, 26), Vector3(0, 28, 0))
	await _shot("night", a)
	a.queue_free()
	env.environment.background_color = Color(0.62, 0.72, 0.84)
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.58)
	sun.light_energy = 1.0
	# The boats, dressed from the same kit
	var x := 0.0
	for kind in ["sloop", "longboat"]:
		var b: WBoat = WBoat.new().setup(w, 2, kind)
		add_child(b)
		b.position = Vector3(x, 0.4, 0)
		b.set_physics_process(false)
		b.set_process(false)
		x += 8.0
	look.call(Vector3(14, 5, 12), Vector3(4, 2, 0))
	await _shot("boats", null)
	look.call(Vector3(-4.5, 2.6, -5.5), Vector3(0, 1.6, 0))
	await _shot("sloop", null)
	get_tree().quit()


func _shot(view: String, a: WAirship) -> void:
	if a != null:
		a._draw()
		a._show(1.0)
		a._gauge.visible = false
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_out, view])
