extends Node3D
## Picture aid: a town's palisade and south gate (WTownWall) on flat ground, without the world, in the town kit's
## look (or the old plain stakes, posts and leaf with KIT=off). TOWN (cinderwick), SHUT=1 bars the gate.
## Saves SHOT_OUT_<view>.png for each view (VIEWS limits them).
## Run: godot --path . res://tools/view_gate.tscn

const R := 34.0

var cam: Camera3D


func _ready() -> void:
	var out := OS.get_environment("SHOT_OUT")
	var k := OS.get_environment("TOWN") if OS.get_environment("TOWN") != "" else "cinderwick"
	var kit := OS.get_environment("KIT") != "off"
	var shut := OS.get_environment("SHUT") == "1"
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
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.3, 0.26)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.2, 0.15, 0.11)
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k)
	# The stakes about the south gate (as WTownBuild._build_settlement lays them, on a plain ring)
	var n := int(TAU * R / 0.9)
	var post_gap := 0.14 + (0.3 + 0.22 + 0.05) / R
	var stakes: Array = []
	for i in n:
		var a := TAU * i / n
		if absf(wrapf(a - PI * 0.5, -PI, PI)) > 1.0 or absf(wrapf(a - PI * 0.5, -PI, PI)) < post_gap:
			continue
		var p := Vector3(cos(a) * R, 0, sin(a) * R)
		var hgt := rr.randf_range(3.2, 4.2)
		if kit:
			stakes.append({"p": p, "h": hgt, "a": a})
		else:
			_cyl(p + Vector3(0, hgt * 0.5 - 0.4, 0), 0.22, 0.14, hgt, 6, wood)
	if kit:
		WTownWall.palisade(self, k, Vector3.ZERO, R, stakes, rr)
	var ga := PI * 0.5
	var gp := Vector3(0, 0, R)
	var gw := 2.0 * R * sin(0.12)
	var px := R * sin(0.14)
	var pz := R * (cos(0.14) - 1.0)
	if kit:
		var W := 2.0 * px - WTownWall.POST_W - 0.04
		var lp := gp + Vector3(0, 1.8, pz)
		var m := WTownWall.mesher(k)
		if shut:
			WTownWall.shut_pair(m, k, W, rr)
		else:
			WTownWall.open_pair(m, k, W * 0.5, W * 0.5, rr)
		WTownWall.place(self, m, k, lp, "Leaves")
		var fm := WTownWall.mesher(k)
		WTownWall.frame(fm, k, px, pz, [0.0, 0.0], rr)
		WTownWall.place(self, fm, k, gp, "Frame")
	else:
		if shut:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(gw, 3.6, 0.3)
			b.mesh = bm
			b.material_override = dark
			b.position = gp + Vector3(0, 1.8, 0)
			add_child(b)
		for side in [-1.0, 1.0]:
			var a: float = ga + side * 0.14
			_cyl(Vector3(cos(a) * R, 2.4, sin(a) * R), 0.3, 0.3, 5.2, 8, dark)
	for side in [-1.0, 1.0]:
		var a: float = ga + side * 0.14
		var lan := WFireKit.lantern(null, 1.3)
		lan.position = Vector3(cos(a) * R, 5.0, sin(a) * R)
		add_child(lan)
	var views := {
		"out": [gp + Vector3(2.5, 1.7, 9.0), gp + Vector3(0, 2.4, 0)],
		"in": [gp + Vector3(-1.5, 1.7, -9.0), gp + Vector3(0, 2.4, 0)],
		"close": [gp + Vector3(1.4, 1.7, 3.0), gp + Vector3(-0.6, 2.2, 0)],
		"side": [Vector3(cos(ga + 0.45), 0, sin(ga + 0.45)) * (R + 7.0) + Vector3(0, 1.7, 0), gp + Vector3(0, 1.8, 0)],
		"rail": [Vector3(cos(ga + 0.3), 0, sin(ga + 0.3)) * (R - 4.0) + Vector3(0, 1.7, 0), Vector3(cos(ga + 0.55), 0, sin(ga + 0.55)) * R + Vector3(0, 1.5, 0)],
		"far": [gp + Vector3(10.0, 6.0, 26.0), gp + Vector3(0, 1.0, -6.0)],
	}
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


func _cyl(at: Vector3, r0: float, r1: float, h: float, sides: int, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r0
	cm.top_radius = r1
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = m
	mi.position = at
	add_child(mi)
