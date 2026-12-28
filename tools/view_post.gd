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

	func label3d(text: String, pos: Vector3, size := 0.5, color := Color(0.9, 0.88, 0.8), _yaw := 0.0, billboard := false) -> Label3D:
		var l := Label3D.new()
		l.text = text
		l.position = pos
		l.pixel_size = size * 0.01
		l.modulate = color
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
		add_child(l)
		return l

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
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.72, 0.8, 0.9)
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
	var r: Node3D = WPost.make_rider(w, 12345)
	add_child(r)
	for l in r.find_children("*", "Label3D", true, false):
		l.visible = false
	var look := func(from: Vector3, at: Vector3): cam.position = from; cam.look_at(at)
	look.call(Vector3(3.6, 1.5, 0.4), Vector3(0, 1.0, 0))
	await _shot("side")
	look.call(Vector3(2.0, 2.0, -3.0), Vector3(0, 1.2, 0))
	await _shot("back")
	look.call(Vector3(1.8, 1.6, 3.2), Vector3(0, 1.0, 0))
	await _shot("front")
	look.call(Vector3(1.0, 2.0, -1.5), Vector3(0, 1.6, -0.5))
	await _shot("bag")
	get_tree().quit()


func _shot(view: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_out, view])
