extends SceneTree
## Testing aid: the fountains alone, on a lawn at noon, without the world (quick to draw without a GPU).
## Run: godot --path . --resolution 960x540 -s tools/fountain_view.gd   (OUT=/dir for the pictures)


func _init() -> void:
	var root3 := Node3D.new()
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
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	root3.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.45, 0.3)
	ground.material_override = gm
	root3.add_child(ground)
	# the built one, as WBuilder makes it
	var b := Node3D.new()
	root3.add_child(b)
	var k: Node3D = (load("res://assets/models/isles/town/fountain-round.glb") as PackedScene).instantiate()
	k.scale = Vector3(1.4, 2.0, 1.4)
	b.add_child(k)
	WFountain.dress(b, 1.4, 0.56)
	# a town square's, as WDress.kp sets it
	var t: Node3D = (load("res://assets/models/isles/town/fountain-round.glb") as PackedScene).instantiate()
	t.scale = Vector3.ONE * 1.6
	t.position = Vector3(6, 0, 0)
	root3.add_child(t)
	WFountain.on_kit(t)
	var cam := Camera3D.new()
	cam.fov = 55.0
	root3.add_child(cam)
	var out := OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp"
	var views := [[Vector3(0.6, 1.6, 5.0), Vector3(0, 0.9, 0)], [Vector3(1.4, 2.2, 3.0), Vector3(0, 1.0, 0)], [Vector3(3.0, 3.4, 10.0), Vector3(3.0, 0.8, 0)], [Vector3(6.4, 1.8, 5.5), Vector3(6, 1.2, 0)]]
	await process_frame
	for i in views.size():
		cam.look_at_from_position(views[i][0], views[i][1])
		for f in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png(out + "/fountain_%d.png" % i)
		print("FOUNTAINVIEW ", i)
	quit()
