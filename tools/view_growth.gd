extends Node3D
## Picture aid: what grows low on each land (WGrowth), a patch of each land's tufts at their weights on its own
## ground colour, by day or night, without raising a world. Run under a real renderer:
##   xvfb-run godot --path . --resolution 1600x900 res://tools/view_growth.tscn
## OUT (default /tmp/growth), HOUR (noon or night). Writes OUT_<land>_<hour>.png for the forest, ash and dunes.

const GROUND := {"forest": Color(0.24, 0.26, 0.21), "ash": Color(0.48, 0.44, 0.39), "dunes": Color(0.62, 0.36, 0.22)}
var cam: Camera3D
var _lands := ["forest", "ash", "dunes"]
var _i := 0
var _t := 0
var _out := ""
var _hour := ""


func _ready() -> void:
	_out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/growth"
	_hour = OS.get_environment("HOUR") if OS.get_environment("HOUR") != "" else "noon"
	var night := _hour == "night"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7) if not night else Color(0.01, 0.012, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.62, 0.66) if not night else Color(0.05, 0.06, 0.09)
	env.ambient_light_energy = 0.8 if not night else 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	sun.light_energy = 1.4 if not night else 0.04
	sun.shadow_enabled = true
	add_child(sun)
	var g := WGrowth.new()
	var atlas := WGrowth.atlas()
	for li in _lands.size():
		var land: String = _lands[li]
		var base := Vector3(li * 40.0, 0, 0)
		var fl := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(30, 30)
		fl.mesh = pm
		var fm := StandardMaterial3D.new()
		fm.albedo_color = GROUND[land]
		fm.roughness = 1.0
		fl.material_override = fm
		fl.position = base
		add_child(fl)
		var spec: Array = WGrowth.LANDS[land]
		var kinds: Array = spec[1]
		var all_w := 0.0
		for kd in kinds:
			all_w += float(kd[1])
		var r := RandomNumberGenerator.new()
		r.seed = 7 + li
		var n := 260
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = WGrowth._tuft_mesh()
		mm.instance_count = n
		for i in n:
			var pick: Array = kinds[0]
			var roll := r.randf() * all_w
			for kd in kinds:
				roll -= float(kd[1])
				if roll <= 0.0:
					pick = kd
					break
			var s := r.randf_range(float(pick[3]), float(pick[4]))
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s, s))
			var p := base + Vector3(r.randf_range(-9, 9), 0, r.randf_range(-9, 9))
			mm.set_instance_transform(i, Transform3D(b, p))
			mm.set_instance_color(i, pick[2])
			mm.set_instance_custom_data(i, Color(float(pick[0]), r.randf(), float(pick[5]) if pick.size() > 5 else 0.0, 0.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = load("res://world/growth.gdshader")
		m.set_shader_parameter("atlas", atlas)
		m.set_shader_parameter("reach", 400.0)
		m.set_shader_parameter("kinds", float(WGrowth.KINDS))
		m.set_shader_parameter("accents", PackedColorArray(WGrowth.ACCENT))
		mi.material_override = m
		add_child(mi)
	g.free()
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	_aim()


func _aim() -> void:
	var base := Vector3(_i * 40.0, 0, 0)
	cam.position = base + Vector3(0, 1.4, 5.5)
	cam.look_at(base + Vector3(0, 0.3, 0))


func _process(_d: float) -> void:
	_t += 1
	if _t < 20:
		return
	var f := "%s_%s_%s.png" % [_out, _lands[_i], _hour]
	get_viewport().get_texture().get_image().save_png(f)
	print("GROWTHSHOT ", f)
	_t = 0
	_i += 1
	if _i >= _lands.size():
		get_tree().quit()
		return
	_aim()
