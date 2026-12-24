extends Node3D
## Picture aid: every piece of the towns' furniture (WFurniture) stood in two rows on a plank floor before a
## limewashed wall, lit as a room is by day. Saves SHOT_OUT_left.png and SHOT_OUT_right.png.
## Run: godot --path . res://tools/view_furniture.tscn

var cam: Camera3D


func _ready() -> void:
	var out := OS.get_environment("SHOT_OUT")
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.48, 0.66, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.64, 0.6)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 25, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 55
	add_child(cam)
	cam.make_current()
	var floor_m := StandardMaterial3D.new()
	floor_m.albedo_color = Color(0.3, 0.24, 0.19)
	var wall_m := StandardMaterial3D.new()
	wall_m.albedo_color = Color(0.6, 0.58, 0.53)
	for spec in [[Vector3(30, 0.1, 12), Vector3(0, -0.05, -2), floor_m], [Vector3(30, 5, 0.2), Vector3(0, 2.5, -4.2), wall_m]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[0]
		mi.mesh = bm
		mi.position = spec[1]
		mi.material_override = spec[2]
		add_child(mi)
	# every piece of every kind, the back row against the wall, the front row free-standing
	var back: Array = []
	var front: Array = []
	for kind in WFurniture.SETS:
		var n: int = (WFurniture.SETS[kind] as Array).size()
		for i in n:
			(back if kind in WFurniture.BACKED else front).append([kind, i])
	for row in [[back, -3.8], [front, -1.6]]:
		var items: Array = row[0]
		var x := -float(items.size() - 1) * 0.75
		for it in items:
			var f := WFurniture.make(it[0], it[1])
			f.position = Vector3(x, 0, float(row[1]) + (0.0 if it[0] in WFurniture.BACKED else 0.0))
			add_child(f)
			x += 1.5
	await _shot(Vector3(-5.5, 1.9, 2.6), Vector3(-5.5, 0.7, -3.0), "%s_left.png" % out)
	await _shot(Vector3(5.0, 1.9, 2.6), Vector3(5.0, 0.7, -3.0), "%s_right.png" % out)
	await _shot(Vector3(-6.2, 1.5, 0.6), Vector3(-6.6, 0.7, -2.6), "%s_close.png" % out)
	get_tree().quit()


func _shot(eye: Vector3, at: Vector3, path: String) -> void:
	cam.position = eye
	cam.look_at(at)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
