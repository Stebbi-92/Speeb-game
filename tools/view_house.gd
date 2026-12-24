extends Node3D
## Picture aid: a town kit's houses (WTownKit) on flat ash, without the world: three Cinderwick houses, one of
## them the boiling house, seen from 50 m, from the street, at the door, inside, from behind and at night.
## Saves SHOT_OUT_<view>.png for each. Run: godot --path . res://tools/view_house.tscn

## Stands in for the waste where the kit asks it something.
class Stub:
	var _town_smokes := 3
	func _ground_under(_n: Node3D, _local: Vector3) -> float:
		return -0.25
	func _smoke(_at: Vector3) -> void:
		pass
	## (the furniture as plain boxes of about its size, to see that it stands clear)
	func _furnish(n: Node3D, kind: String, pos: Vector3, yaw: float) -> StaticBody3D:
		var sz: Vector3 = {"bed": Vector3(1.0, 0.5, 2.0), "table": Vector3(1.6, 0.76, 0.9), "chair": Vector3(0.45, 0.9, 0.45),
			"stove": Vector3(0.7, 0.95, 0.7), "shelf": Vector3(0.4, 1.8, 1.2), "rug": Vector3(1.6, 0.02, 2.2), "floorlamp": Vector3(0.3, 1.6, 0.3)}.get(kind, Vector3.ONE)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.45, 0.3, 0.2) if kind != "rug" else Color(0.5, 0.15, 0.12)
		mi.material_override = m
		mi.position = pos + Vector3(0, sz.y * 0.5, 0)
		mi.rotation.y = yaw
		n.add_child(mi)
		return null

var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment


func _ready() -> void:
	var out := OS.get_environment("SHOT_OUT")
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.48, 0.66, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.74)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 70
	cam.near = 0.05
	add_child(cam)
	cam.make_current()
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.54, 0.5, 0.45)
	gm.roughness = 1.0
	ground.material_override = gm
	ground.position.y = -0.25
	add_child(ground)
	var w := Stub.new()
	var kit := OS.get_environment("KIT")
	if kit == "":
		kit = "cinderwick"
	var specs := [[Vector3(0, 0, 0), 6.0, 9.0, true, 0.0], [Vector3(-11, 0, 2), 6.0, 6.0, false, 0.15], [Vector3(10, 0, 3), 9.0, 6.0, false, -0.2]]
	var lamps := []
	for i in specs.size():
		var s: Array = specs[i]
		var n := Node3D.new()
		n.position = s[0]
		n.rotation.y = s[4]
		add_child(n)
		var W: float = s[1]
		var D: float = s[2]
		var fb := StaticBody3D.new()
		n.add_child(fb)
		var plinth := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(W + 0.4, 0.3, D + 0.4)
		plinth.mesh = bm
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.6, 0.57, 0.52)
		plinth.material_override = sm
		plinth.position.y = -0.17
		n.add_child(plinth)
		var rr := RandomNumberGenerator.new()
		rr.seed = 1000 + i * 77
		var cells := int(round(W / 3.0))
		var door_x := -W * 0.5 + (cells / 2 + 0.5) * 3.0
		if kit == "hesk":
			WTownKit.hesk_house(w, kit, n, fb, W, D, door_x, rr)
			WTownKit.hesk_inside(w, n, W, D, rr)
			lamps.append(_lamp(n))
			continue
		var ceil := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(W + 0.3, 0.12, D + 0.3)
		ceil.mesh = cm
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.3, 0.22, 0.16)
		ceil.material_override = dm
		ceil.position.y = 3.06
		n.add_child(ceil)
		WTownKit.cinder_house(w, "cinderwick", n, fb, W, D, door_x, rr, s[3])
		if s[3]:
			WTownKit.boil_inside(w, "cinderwick", n, fb, W, D, rr)
		lamps.append(_lamp(n))
	var views := {
		"far": [Vector3(30, 14, 40), Vector3(0, 4, 0)],
		"street": [Vector3(4, 1.7, 14), Vector3(0, 3.5, 0)],
		"door": [Vector3(1.6, 1.6, 7.2), Vector3(0, 1.4, 4.5)],
		"inside": [Vector3(-1.5, 1.6, -3.0), Vector3(0, 1.3, 4.5)],
		"boil": [Vector3(0.8, 1.7, 3.2), Vector3(0, 0.9, -3.8)],
		"back": [Vector3(-9, 2.0, -15), Vector3(0, 7.0, -5)],
		"racks": [Vector3(4.5, 1.7, -9.5), Vector3(1.2, 1.0, -6.2)],
		"corner": [Vector3(5.5, 1.2, 6.8), Vector3(3.2, 1.6, 4.7)],
	}
	if kit == "hesk":
		views.erase("boil")
		views.erase("racks")
		views["stair"] = [Vector3(-1.0, 1.6, 3.4), Vector3(0.5, 1.6, -4.0)]
		views["upper"] = [Vector3(1.5, 4.8, 3.3), Vector3(-1.0, 3.6, -1.0)]
		views["well"] = [Vector3(-2.0, 4.9, 0.5), Vector3(1.0, 2.0, -3.6)]
		views["far"] = [Vector3(30, 16, 40), Vector3(0, 5, 0)]
		views["steps"] = [Vector3(-2.0, 1.5, -0.5), Vector3(0.5, 1.2, -4.2)]
		views["head"] = [Vector3(-1.5, 4.9, -1.0), Vector3(2.4, 3.0, -4.0)]
	var only := OS.get_environment("VIEWS").split(",", false)
	for v in views:
		if not only.is_empty() and not v in only:
			continue
		await _shot(views[v][0], views[v][1], "%s_%s.png" % [out, v])
	if only.is_empty() or "night" in only:
		sun.light_energy = 0.08
		sun.light_color = Color(0.55, 0.62, 0.9)
		env.background_color = Color(0.03, 0.04, 0.09)
		env.ambient_light_energy = 0.12
		for l in lamps:
			l.visible = true
		await _shot(Vector3(4, 1.7, 12), Vector3(0, 2.5, 0), "%s_night.png" % out)
	get_tree().quit()


func _lamp(n: Node3D) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = 0.9
	l.omni_range = 5.5
	l.position = Vector3(0, 2.4, 0)
	l.visible = false
	n.add_child(l)
	return l


func _shot(eye: Vector3, at: Vector3, path: String) -> void:
	cam.position = eye
	cam.look_at(at)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
