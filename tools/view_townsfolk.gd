extends Node3D
## Picture aid: the townsfolk's sculpted bodies (the pilot, SculptFolk "tman") beside the figures they stand in for,
## the same townsmen of one town (their own coats and caps from the same seeds), by day, without raising a world.
## Run under a real renderer:
##   xvfb-run godot --path . --resolution 1600x900 res://tools/view_townsfolk.tscn
## OUT (default /tmp/townsfolk), TOWN (cinderwick by default). Writes OUT_line.png, OUT_close.png and OUT_face.png.

var cam: Camera3D
var _forms: Array = []
var _t := 0
var _shot := 0
var _out := ""


func _ready() -> void:
	_out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/townsfolk"
	var town := OS.get_environment("TOWN") if OS.get_environment("TOWN") != "" else "cinderwick"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("6fa3d8")
	sm.sky_horizon_color = Color("e8dcc4")
	sm.ground_horizon_color = Color("e8dcc4")
	sm.ground_bottom_color = Color("8a7f72")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 30)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("8a7f72")
	fl.material_override = fm
	add_child(fl)
	var n := 0
	var seed := 7000
	while n < 6:
		seed += 13
		var who := "folk%d" % seed
		var look: Dictionary = Figure.townsman(who.hash(), town)
		if not int(look.get("face", 0)) in [1, 2, 3]:
			continue
		var f := SculptForm.new()
		add_child(f)
		f.setup("tman", 1.0)
		f.keep_near = true
		var r := RandomNumberGenerator.new()
		r.seed = who.hash()
		SculptFolk.own_look(f, SculptForm.data("tman"), r)
		var dye: Color = Figure.DYES[clampi(int(look.get("dye", 0)), 0, Figure.DYES.size() - 1)]
		var own := f.own
		own.w = SculptFolk.pack_dye(Color(dye.r / 0.42, dye.g / 0.42, dye.b / 0.42))
		f.own = own
		f.position = Vector3(n * 1.1 - 2.75, 0, 0)
		f.pace = 1.3 if n % 2 == 1 else 0.0
		_forms.append(f)
		var fig := Figure.new().setup(look)
		fig.position = Vector3(n * 1.1 - 2.75, 0, -2.6)
		add_child(fig)
		n += 1
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.position = Vector3(0, 1.6, 7.0)
	cam.look_at(Vector3(0, 0.9, -1.0))


func _process(delta: float) -> void:
	for f in _forms:
		(f as SculptForm).tick(delta)
	_t += 1
	if _t < 30:
		return
	_t = 0
	var names := ["line", "close", "face"]
	var f := "%s_%s.png" % [_out, names[_shot]]
	get_viewport().get_texture().get_image().save_png(f)
	print("TOWNSFOLKSHOT ", f)
	_shot += 1
	if _shot >= names.size():
		get_tree().quit()
		return
	var lead: Node3D = _forms[0]
	if _shot == 1:
		cam.position = lead.global_position + Vector3(0.9, 1.3, 2.6)
		cam.look_at(lead.global_position + Vector3(0.6, 0.95, 0))
	else:
		cam.position = lead.global_position + Vector3(0.0, 1.62, 0.75)
		cam.look_at(lead.global_position + Vector3(0, 1.6, 0))
