extends Node3D
## Picture aid: the Lamp-Horse (WHorse) on flat salt, without the world: the frame alone, half built, whole, whole
## at night with its lamp lit, with a rider up, and Wendel's Shed from the road and from its door.
## Saves SHOT_OUT_<view>.png for each. Run: godot --path . res://tools/view_horse.tscn

## Stands in for the waste where the machine and the shed ask it something.
class Stub extends Node3D:
	var inv := Inventory.new(14)
	var terrain := Flat.new()
	var night := false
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

class Flat:
	func height_at(_x: float, _z: float) -> float:
		return 0.0
	func road_at(_x: float, _z: float) -> float:
		return 1.0
	func is_water(_x: float, _z: float, _d := 0.0) -> bool:
		return false


var _out := ""


func _ready() -> void:
	_out = OS.get_environment("SHOT_OUT")
	var w := Stub.new()
	add_child(w)
	w._m = {"salt": w.mat(Color(0.9, 0.9, 0.88), 0.4), "darkwood": w.mat(Color(0.28, 0.2, 0.14)), "iron": w.mat(Color(0.3, 0.29, 0.28), 0.5, 0, 0, 0.6)}
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.78, 0.8, 0.82)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.58)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	ground.mesh = pm
	ground.material_override = w.mat(Color(0.86, 0.85, 0.8), 0.8)
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.make_current()
	var h: WHorse = WHorse.new().setup(w)
	h.parts = ["frame"]
	add_child(h)
	h.set_process(false)
	h._label.visible = false
	var look := func(from: Vector3, at: Vector3): cam.position = from; cam.look_at(at)
	look.call(Vector3(2.6, 1.4, 2.2), Vector3(0, 0.6, 0))
	await _shot("frame", h)
	h.parts = ["frame", "wheels", "tank"]
	await _shot("half", h)
	h.parts = WHorse.PARTS.duplicate()
	await _shot("whole", h)
	look.call(Vector3(3.2, 0.9, 0.0), Vector3(0, 0.6, 0))
	await _shot("side", h)
	# A rider up: a plain figure astride, for the size of it
	var rider := Node3D.new()
	h.add_child(rider)
	var cm := w.mat(Color(0.35, 0.3, 0.26))
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.2
	cap.height = 0.8
	body.mesh = cap
	body.material_override = cm
	body.position = Vector3(0, 1.35, -0.15)
	rider.add_child(body)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.26
	head.mesh = sm
	head.material_override = cm
	head.position = Vector3(0, 1.9, -0.1)
	rider.add_child(head)
	for s in [-1, 1]:
		var leg := MeshInstance3D.new()
		var lm := CapsuleMesh.new()
		lm.radius = 0.08
		lm.height = 0.8
		leg.mesh = lm
		leg.material_override = cm
		leg.position = Vector3(s * 0.2, 0.75, 0.1)
		leg.rotation.x = 0.5
		rider.add_child(leg)
	look.call(Vector3(2.8, 1.6, 2.6), Vector3(0, 0.9, 0))
	await _shot("ridden", h)
	rider.queue_free()
	# Night: the lamp lit
	env.environment.background_color = Color(0.03, 0.035, 0.05)
	env.environment.ambient_light_color = Color(0.05, 0.05, 0.07)
	sun.light_energy = 0.03
	h._lamp.light_energy = 2.2
	look.call(Vector3(-2.5, 1.6, -2.8), Vector3(0, 0.4, 4.0))
	await _shot("night", h)
	h.queue_free()
	env.environment.background_color = Color(0.78, 0.8, 0.82)
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.58)
	sun.light_energy = 1.0
	# Wendel's Shed
	var shed := Node3D.new()
	shed.position = Vector3(20, 0, 0)
	add_child(shed)
	var rr := RandomNumberGenerator.new()
	rr.seed = 3
	WRares._wendel_shed(w, shed, rr)
	look.call(Vector3(20 + 7, 3.5, 13), Vector3(20, 1.0, 0))
	await _shot("shed", null)
	look.call(Vector3(20 + 0.6, 1.6, 4.2), Vector3(20 + 0.6, 0.8, -1.0))
	await _shot("shed_door", null)
	look.call(Vector3(20 - 4, 3.0, -10), Vector3(20, 0.8, -5.0))
	await _shot("shed_cairn", null)
	get_tree().quit()


func _shot(view: String, h) -> void:
	if h != null:
		h._refresh()
		h._label.visible = false
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_out, view])
