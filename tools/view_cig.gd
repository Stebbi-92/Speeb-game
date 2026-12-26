extends Node3D
## Testing aid: the cigarette as you see it (whole, half burnt, a stub), close by its lit end (smouldering,
## drawn on, its smoke rising) and on a friend's head, and the
## belt's gun pictures before and after a part is fitted; saves pictures to SHOT_OUT.

func _ready() -> void:
	var out := OS.get_environment("SHOT_OUT")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.75, 0.68, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 72
	cam.near = 0.05
	cam.position = Vector3(0, 1.7, 0)
	add_child(cam)
	cam.make_current()
	var c := WSmoke.new()
	cam.add_child(c)
	c.light(null)
	c._draw_t = 99.0
	for k in [["whole", 1.0], ["half", 0.45], ["stub", 0.03]]:
		c.left = float(k[1]) * WSmoke.BURN
		c._ash_k = 0.0 if k[1] == 1.0 else 0.8
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, k[0]])
	# Close by its lit end: smouldering, then flaring under a draw, its ash sagging; then from further back,
	# its thread of smoke rising smooth and breaking into curls (smoke needs drawn frames to build up)
	c.left = 0.6 * WSmoke.BURN
	c._ash_k = 0.0
	c._ash_hold = 9.0
	var tip: Vector3 = c.tip_global()
	var close := Camera3D.new()   # its own camera: the cigarette rides on the first
	close.fov = 50
	close.near = 0.005
	add_child(close)
	close.make_current()
	close.global_position = tip + Vector3(-0.06, 0.012, 0.02)
	close.look_at(tip)
	for i in 30:
		c._ash_k = 0.9
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_close_idle.png" % out)
	c._draw_t = 0.0
	for i in 40:
		c._ash_k = 0.9
		await get_tree().process_frame
	c._draw_t = 99.0
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_close_draw.png" % out)
	close.global_position = tip + Vector3(-0.6, 0.25, 0.0)
	close.look_at(tip + Vector3(0, 0.25, 0))
	for i in 150:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_thread.png" % out)
	cam.make_current()
	# On a friend: a head, their eye, and the cigarette at their mouth, seen from beside them
	var fig := Node3D.new()
	fig.position = Vector3(0, 0, -3)
	add_child(fig)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.1
	hm.height = 0.24
	head.mesh = hm
	head.position = Vector3(0, 1.68, 0)
	fig.add_child(head)
	var eye := Node3D.new()
	eye.position = Vector3(0, 1.742, 0.05)
	eye.rotation.y = PI
	fig.add_child(eye)
	var f := WSmoke.new()
	eye.add_child(f)
	f.light(null)
	f._draw_t = 99.0
	cam.position = Vector3(0.35, 1.72, -2.75)
	cam.look_at(Vector3(0, 1.66, -3.0))
	for k in [["friend_whole", 1.0], ["friend_stub", 0.05]]:
		f.set_left_k(k[1])
		f._ash_k = 0.8
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, k[0]])
	# The belt's gun pictures
	var arms := Arms.new()
	var gi := WGunIcons.new()
	add_child(gi)
	gi.arms = arms
	var shots := [["shotgun", []], ["shotgun", ["long_barrel", "padded_stock", "reflex", "compensator"]], ["pistol", []], ["pistol", ["long_barrel", "reflex"]]]
	var i := 0
	for s in shots:
		var t: Texture2D = null
		for n in 30:
			t = gi.texture(s[0], s[1])
			if t:
				break
			await get_tree().process_frame
		if t:
			t.get_image().save_png("%s_icon%d.png" % [out, i])
		i += 1
	print("VIEWCIG done")
	get_tree().quit()
