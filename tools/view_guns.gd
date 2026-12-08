extends Node3D
## Testing aid: the scanned guns under their plain-shape selves, seen from the right; saves a picture.
## xvfb-run godot --path . res://tools/view_guns.tscn

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 60, 0)
	add_child(sun)
	var a := Arms.new()
	var i := 0
	var sets := [["minigun", []], ["rocket", []], ["flamer", []], ["pistol", ["reflex", "compensator"]], ["machine_gun", ["holo", "suppressor", "angled_grip"]],
		["lmg", ["combat_scope", "flash_hider", "foregrip"]], ["shotgun", ["red_dot", "muzzle_brake", "slim_grip"]]]
	if "parts" in OS.get_cmdline_user_args():
		sets = [["machine_gun", ["red_dot", "heavy_suppressor", "foregrip"]], ["sniper", ["scope", "suppressor"]], ["pistol", ["red_dot", "suppressor"]],
			["machine_gun", ["scope", "compensator", "slim_grip"]], ["shotgun", ["holo", "suppressor"]]]
	if "far" in OS.get_cmdline_user_args():
		# The far parts beside the waste's parts they grow from
		sets = [["shotgun", ["long_barrel", "heavy_stock", "angled_grip", "holo"]], ["shotgun", ["ice_iron_barrel", "whalebone_stock", "horn_grip", "lens_sight"]],
			["machine_gun", ["combat_scope", "rapid_receiver", "light_stock"]], ["machine_gun", ["sunglass_sight", "sun_receiver", "rider_stock"]],
			["machine_gun", ["heavy_barrel", "heavy_receiver"]], ["machine_gun", ["hush_barrel", "dome_receiver"]]]
	for a2 in OS.get_cmdline_user_args():
		if a2.begins_with("only="):
			sets = [[a2.substr(5), []]]
	for st in sets:
		var g: String = st[0]
		for gild in [true, false]:
			Game.gilded = gild
			var n: Node3D = a._build(g, st[1])
			n.position = Vector3(0, 0.3 if gild else 0.0, -i * 1.8)
			add_child(n)
			var tip := MeshInstance3D.new()
			tip.mesh = BoxMesh.new()
			(tip.mesh as BoxMesh).size = Vector3.ONE * 0.02
			tip.position = n.position + (n.get_meta("tip") as Vector3)
			add_child(tip)
			var hand := tip.duplicate()
			hand.position = n.position
			var red := StandardMaterial3D.new()
			red.albedo_color = Color.RED
			hand.material_override = red
			add_child(hand)
		i += 1
	Game.gilded = false
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.4
	cam.rotation_degrees = Vector3(0, 90, 0)
	cam.position = Vector3(3, 0.15, -3.6)
	add_child(cam)
	cam.current = true
	if sets.size() == 1:
		cam.size = 1.4
		cam.position = Vector3(3, 0.15, 0.0)
	for a3 in OS.get_cmdline_user_args():
		if a3.begins_with("at="):
			# Close on one set (and its gilded self above it)
			cam.size = 1.0
			cam.position = Vector3(3, 0.15, -int(a3.substr(3)) * 1.8 - 0.15)
	for f in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/guns_view.png")
	get_tree().quit()
