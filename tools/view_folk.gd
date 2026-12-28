extends Node3D
## Testing aid: a line of folk in different dress, and their faces up close; saves two pictures
## (OUT, default /tmp/folk_view_*.png). Run under xvfb: see the overhaul plan's NPC look work.

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.58, 0.52)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.58)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.4, 0.33)
	ground.material_override = gm
	add_child(ground)
	var looks := [Figure.townsman(11, "cinderwick"), Figure.townsman(4242, "gallowmere"), Figure.seeded(7),
		Figure.townsman(97, "hearthholm"), Figure.seeded(31), Figure.townsman(7777, ""), Figure.seeded(5, 3),
		Figure.townsman(123456, "cinderwick")]
	if OS.get_environment("FOLK") == "cinderwick":
		looks = [Figure.named("maud", "cinderwick"), Figure.named("tobin", "cinderwick"), Figure.named("wren", "cinderwick"),
			Figure.townsman(11, "cinderwick"), Figure.townsman(222, "cinderwick"), Figure.townsman(3333, "cinderwick"),
			Figure.townsman(44444, "cinderwick"), Figure.townsman(5555, "cinderwick")]
	if OS.get_environment("FOLK") == "armour":
		# (the armours a pilgrim may wear, each over the same pilgrim: WArms.WEAR "look")
		looks = []
		var worn := [{}, {"armour": 1}, {"armour": 2, "hands": 2}, {"armour": 3, "shins": 1}, {"armour": 4}, {"armour": 5},
			{"armour": 6, "head": 0, "helm": 1}, {"armour": 7, "head": 0, "helm": 1, "hands": 2, "shins": 1}]
		for wl in worn:
			var l := Figure.seeded(5, 5)
			l.head = 0
			l.merge(wl, true)
			looks.append(l)
	for i in looks.size():
		var f := Figure.new().setup(looks[i])
		f.arms_forward = false
		f.position = Vector3((i - 3.5) * 0.85, 0, 0)
		add_child(f)
	var out := OS.get_environment("OUT")
	if out == "":
		out = "/tmp/folk_view"
	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0, 1.1, 8.2)
	add_child(cam)
	cam.current = true
	for f in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out + "_line.png")
	var cx := -2.15 if OS.get_environment("FOLK") == "cinderwick" else -1.7
	if OS.get_environment("CX") != "":
		cx = float(OS.get_environment("CX"))   # (the close shot about another of the line: the i-th stands at (i - 3.5) * 0.85)
	cam.fov = 34 if OS.get_environment("FOLK") == "cinderwick" else 24
	var cy := float(OS.get_environment("CY")) if OS.get_environment("CY") != "" else 1.2   # (1.6 for the faces)
	cam.position = Vector3(cx, cy + 0.2, 2.6)
	cam.look_at(Vector3(cx, cy, 0))
	for f in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out + "_close.png")
	get_tree().quit()
