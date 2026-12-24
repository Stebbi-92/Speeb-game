extends Node3D
## Picture aid: a stretch of Saint Hesk's terraces (WCity._shell) on flat ground, without the world, in the town
## kit's look (or the old one with KIT=off). Saves SHOT_OUT_<view>.png for each view.
## Run: godot --path . res://tools/view_city.tscn

class Ground:
	func height_at(_x: float, _z: float) -> float:
		return 0.0

## Stands in for the waste where the city asks it something.
class Stub:
	var terrain := Ground.new()
	func mat(col: Color, rough: float, _a: float, _b: float) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		return m

var cam: Camera3D


func _ready() -> void:
	var out := OS.get_environment("SHOT_OUT")
	Game.town_art = OS.get_environment("KIT") != "off"
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.48, 0.66, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.74)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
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
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.5, 0.47, 0.43)
	ground.material_override = gm
	add_child(ground)
	var city := WCity.new()
	city.setup(Stub.new(), "hesk", Vector3.ZERO)
	add_child(city)
	city._kit = WTownKit.use("hesk")
	city._m = StandardMaterial3D.new()
	city._m.vertex_color_use_as_albedo = true
	city._m.roughness = 0.92
	city._gm = StandardMaterial3D.new()
	city._gm.albedo_color = Color(0.16, 0.14, 0.12)
	# the houses off the market's side of the city, east, within 30 m of a point on the inner ring street
	var at := Vector2(WCity.RINGS[0], 0).rotated(0.5)
	var blk := WCityBlock.new()
	for b in WCity.plan("hesk"):
		if (b.c as Vector2).distance_to(at) < 34.0:
			city._shell(blk, b)
	blk.commit(city, city._m, city._gm, 0.0, city._kit_mats())
	var a3 := Vector3(at.x, 0, at.y)
	var tang := Vector3(-at.y, 0, at.x).normalized()
	var views := {
		"shop": [Vector3.ZERO, Vector3.ZERO],   # (set below, at the nearest shop front)
		"street": [a3 + Vector3(0, 1.7, 0), a3 + tang * 20.0 + Vector3(0, 3.5, 0)],
		"street2": [a3 + Vector3(0, 1.7, 0), a3 - tang * 20.0 + Vector3(0, 4.5, 0)],
		"high": [a3 + Vector3(0, 22, 0) - Vector3(at.x, 0, at.y).normalized() * 18.0, a3 + Vector3(0, 0, 0)],
		"close": [a3 + Vector3(0, 1.7, 0) + tang * 2.0, a3 + Vector3(at.x, 0, at.y).normalized() * 3.5 + tang * 5.0 + Vector3(0, 3.0, 0)],
	}
	if not city.shops.is_empty():
		var sh: Array = city.shops[0]
		for s2 in city.shops:
			if (s2[0] as Vector3).distance_to(a3) < (sh[0] as Vector3).distance_to(a3):
				sh = s2
		var p: Vector3 = sh[0]
		var f: Vector3 = sh[1]
		views["shop"] = [p + f * 4.2 + f.cross(Vector3.UP) * 1.6 + Vector3(0, 1.6, 0), p + Vector3(0, 0.9, 0)]
		views["counter"] = [p + f * 1.6 + Vector3(0, 2.0, 0), p + f * 0.3 + Vector3(0, 0.8, 0)]
	var only := OS.get_environment("VIEWS").split(",", false)
	for v in views:
		if not only.is_empty() and not v in only:
			continue
		cam.position = views[v][0]
		cam.look_at(views[v][1])
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, v])
	get_tree().quit()
