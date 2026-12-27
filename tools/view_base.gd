extends Node3D
## Picture aid: every piece a pilgrim can build (Items.PIECE_ORDER), drawn by the builder itself (WBuilder._make_piece)
## and stood in a row on bare ash, without raising a world. Run under a real renderer:
##   xvfb-run godot --path . --resolution 1600x900 res://tools/view_base.tscn
## OUT (default /tmp/base), HOUR (noon or night), GROUP (one of Items.GROUPS, or all), STYLE (camp by default),
## TIER (0 timber, 1 stone, 2 iron). Writes OUT_<group>_<hour>.png, one picture for every eight pieces.

var cam: Camera3D
var _w: Node3D
var _b: WBuilder
var _shots: Array = []   ## [centre, name] to take
var _i := 0
var _t := 0
var _out := "/tmp/base"


func _ready() -> void:
	_out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/base"
	var hour := OS.get_environment("HOUR") if OS.get_environment("HOUR") != "" else "noon"
	var grp := OS.get_environment("GROUP") if OS.get_environment("GROUP") != "" else "all"
	var sty := OS.get_environment("STYLE") if OS.get_environment("STYLE") != "" else "camp"
	var tier := int(OS.get_environment("TIER")) if OS.get_environment("TIER") != "" else 0
	var night := hour == "night"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.27, 0.44, 0.72) if not night else Color(0.01, 0.012, 0.025)
	sm.sky_horizon_color = Color(0.8, 0.7, 0.57) if not night else Color(0.02, 0.022, 0.035)
	sm.ground_horizon_color = sm.sky_horizon_color
	sm.ground_bottom_color = Color(0.3, 0.27, 0.24)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7 if not night else 0.15
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.6, 0)
	sun.light_color = Color(1.0, 0.86, 0.68) if not night else Color(0.5, 0.56, 0.75)
	sun.light_energy = 1.45 if not night else 0.05
	sun.shadow_enabled = true
	add_child(sun)
	# The world the builder draws for: its materials only (Wasteland._materials), never raised
	_w = load("res://levels/wasteland.gd").new()
	_w._materials()
	_b = WBuilder.new()
	_b.w = _w
	_b.style = sty
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 60)
	floor_.mesh = pm
	floor_.material_override = _w._m.ground if false else _ash()
	add_child(floor_)
	var kinds: Array = []
	for k in Items.PIECE_ORDER:
		if grp == "all" or str(Items.PIECES[k].get("group", "")) == grp:
			kinds.append(k)
	var x := 0.0
	var row: Array = []
	for k in kinds:
		var n: Node3D
		n = _b._make_piece(k, false, tier, false, sty)
		add_child(n)
		n.position = Vector3(x, 0, 0)
		var lab := Label3D.new()
		lab.text = k
		lab.pixel_size = 0.006
		lab.position = Vector3(x, -0.05, 2.4)
		lab.rotation = Vector3(-PI * 0.5, 0, 0)
		lab.modulate = Color(1, 1, 1) if not night else Color(0.7, 0.7, 0.7)
		add_child(lab)
		row.append(x)
		x += 4.5
		if row.size() == 4:
			_shots.append([(row[0] + row[-1]) * 0.5, "%s_%s_%d" % [grp, hour, _shots.size()]])
			row.clear()
	if not row.is_empty():
		_shots.append([(row[0] + row[-1]) * 0.5, "%s_%s_%d" % [grp, hour, _shots.size()]])
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.make_current()


func _ash() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.39, 0.35)
	m.roughness = 1.0
	return m


func _process(_delta: float) -> void:
	if _i >= _shots.size():
		get_tree().quit()
		return
	var cx: float = _shots[_i][0]
	cam.position = Vector3(cx - 1.0, 3.6, 10.5)
	cam.look_at(Vector3(cx, 1.0, 0))
	_t += 1
	if _t == 6:
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_out, _shots[_i][1]])
		print("BASESHOT ", _shots[_i][1])
		_t = 0
		_i += 1
