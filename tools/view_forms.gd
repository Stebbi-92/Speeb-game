extends SceneTree
## Pictures of a form drawn in code (SculptForm), on a plain ash floor in daylight: posed near, then the same
## pack drawn by its crowd. Run under a real renderer:
##   xvfb-run godot --path . --resolution 1280x720 -s tools/view_forms.gd     (OUT=/tmp/forms, KIND=stalker)
## Writes OUT_near.png, OUT_close.png and OUT_crowd.png.

var forms: Array[SculptForm] = []
var cam: Camera3D
var t := 0.0
var step := 0


func _init() -> void:
	var w := Node3D.new()
	root.add_child(w)
	current_scene = w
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
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0)
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	w.add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	floor_.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("8a7f72")
	fm.roughness = 0.95
	floor_.material_override = fm
	w.add_child(floor_)
	var kind := OS.get_environment("KIND")
	if kind == "":
		kind = "stalker"
	for i in 5:
		var f := SculptForm.new()
		w.add_child(f)
		f.setup(kind, 1.12)
		f.position = Vector3((i - 2) * 1.5, 0, -i * 0.7)
		f.pace = [0.0, 1.0, 1.0, 5.0, 5.0][i]
		forms.append(f)
	cam = Camera3D.new()
	cam.fov = 50
	w.add_child(cam)


func _process(delta: float) -> bool:
	t += delta
	if step == 0:
		cam.look_at_from_position(Vector3(4.2, 1.9, 4.6), Vector3(0, 0.45, -1.4))
	for f in forms:
		f.tick(1.0 / 30.0)
	var out := OS.get_environment("OUT")
	if out == "":
		out = "/tmp/forms"
	if t > 1.0 and step == 0:
		root.get_texture().get_image().save_png(out + "_near.png")
		cam.look_at_from_position(forms[1].global_position + Vector3(1.5, 0.75, 1.1), forms[1].global_position + Vector3(0, 0.5, 0.1))
		step = 1
	elif t > 1.6 and step == 1:
		root.get_texture().get_image().save_png(out + "_close.png")
		cam.look_at_from_position(Vector3(4.2, 1.9, 4.6), Vector3(0, 0.45, -1.4))
		SculptForm.near_m = 1.0
		step = 2
	elif t > 2.4 and step == 2:
		root.get_texture().get_image().save_png(out + "_crowd.png")
		print("VIEWFORMS crowd=%d" % FormCrowd.drawn)
		quit()
	return false
