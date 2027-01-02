extends SceneTree
## Pictures of a form drawn in code (SculptForm), on a plain ash floor in daylight: posed near, then the same
## pack drawn by its crowd. Run under a real renderer:
##   xvfb-run godot --path . --resolution 1280x720 -s tools/view_forms.gd     (OUT=/tmp/forms, KIND=stalker)
## Writes OUT_near.png, OUT_close.png and OUT_crowd.png.

var forms: Array[SculptForm] = []
var cam: Camera3D
var t := 0.0
var step := 0
var H := 1.0   ## how big the kind is, to frame it
var ropes: Array = []   ## the hauler's: [form, rope, load]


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
	env.tonemap_exposure = float(OS.get_environment("EXPOSURE")) if OS.get_environment("EXPOSURE") != "" else 1.0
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
	H = float({"hauler": 2.0, "crawler": 1.25, "howler": 1.8, "lurker": 1.1, "lion": 1.9, "idol": 1.8, "choir": .7, "mote": .25, "mite": .25, "ugun": 1.8, "ublade": 1.8, "ubrute": 2.1, "umark": 1.8, "uflame": 1.8, "hhollow": 1.7, "hdrowned": 1.7, "hcolossus": 2.8, "sbones": 1.75, "srifle": 1.75, "udeacon": 1.8, "uwarden": 2.3, "uknight": 2.2, "uvigil": 1.8, "ewisp": .8, "utunnel": 1.8, "xrifle": 1.8, "xpistol": 1.8, "xshot": 1.8, "xbow": 1.8, "xknife": 1.8, "xspear": 1.8, "ucoat": 1.8, "klynx": .9, "kdune": .7, "klens": .9, "kfox": .6, "kwolf": .95, "kdog": .8, "kgoat": 1.3, "kkid": 1.1, "kmusk": 1.3, "kibex": 1.5, "ksaiga": 1.0, "kshgoat": 1.2, "ktusk": 1.2, "khare": .6, "ksand": .6, "kpale": .6, "kcrab": .5, "kbeetle": .5, "aweaver": 2.2, "gharrow": 2.4, "uunseen": 2.5, "ggaunt": 2.0, "ddraugr": 2.1, "hnykur": 2.0, "hwild": 2.0, "kkulsh": 2.6, "esack": 1.3, "swyrm": 2.2, "seel": 2.2, "slamp": 2.2, "sbell": 2.2, "gmatron": 1.7, "gchoir": 2.4, "gbasalt": 2.2, "gwatch": 2.7, "gtar": 2.4}.get(kind, 1.0))
	for i in 5:
		var f := SculptForm.new()
		w.add_child(f)
		f.setup(kind, 1.12)
		if kind == "kbeetle":
			var gm := StandardMaterial3D.new()   # (its back of glass, as the beast wears it: WBeast._glass_mat)
			gm.albedo_color = Color(0.78, 0.9, 0.98, 0.55)
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.metallic = 0.3
			gm.roughness = 0.06
			gm.emission_enabled = true
			gm.emission = Color(0.55, 0.75, 0.9)
			gm.emission_energy_multiplier = 0.25
			SculptBeast.glass_dome(f, gm)
		if float(SculptForm.data(kind).get("vary", 0.0)) > 0.0:   # (people: each in a look of their own, as FoeBody gives them)
			var r := RandomNumberGenerator.new()
			r.seed = (int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 1) * 31 + i
			SculptFolk.own_look(f, SculptForm.data(kind), r)
		f.stowed = OS.has_environment("STOW") and i % 2 == 0   # (the man in the coat: every other one, his gun put away)
		f.position = Vector3((i - 2) * 1.5, 0, -i * 0.7) * H
		if kind in ["choir", "mote", "mite"]:
			f.position.y = H * .8   # (flying)
		f.pace = [0.0, 1.0, 1.0, 5.0, 5.0][i] * (0.75 if kind == "hauler" else 1.0)
		f.aloft = OS.has_environment("ALOFT")   # (a winged one, all gliding)
		if OS.has_environment("STRIKE"):
			f.strike = float(OS.get_environment("STRIKE")) * (i + 1) / 5.0   # (each further through its strike)
		if OS.has_environment("FALL"):   # (a great one's own fall: each further through it, held there)
			f.dead = true
			f.set_meta("fall_at", (i + 1) / 5.0 - .001)
			f.fall_t = f.get_meta("fall_at")
		forms.append(f)
		if kind == "hauler" and f.pace > 0.0 and f.pace < 2.0:
			var ld := MeshInstance3D.new()
			ld.mesh = SculptForm.load_mesh()
			ld.material_override = FormCrowd.skin_material(kind)
			w.add_child(ld)
			ld.scale = Vector3.ONE * 1.12
			ld.position = f.position + Vector3(0, 0, -3.3)
			var rp := MeshInstance3D.new()
			rp.mesh = SculptForm.rope_mesh()
			rp.material_override = ld.material_override
			w.add_child(rp)
			ropes.append([f, rp, ld])
	cam = Camera3D.new()
	cam.fov = 50
	w.add_child(cam)


func _process(delta: float) -> bool:
	t += delta
	for f in forms:
		if f.has_meta("fall_at"):
			f.fall_t = f.get_meta("fall_at") - .004
	if step == 0:
		cam.look_at_from_position(Vector3(4.2, 1.9, 4.6) * H, Vector3(0, 0.45, -1.4) * H)
	for f in forms:
		if OS.has_environment("LOOK"):
			f.look_to = cam.global_position   # (LOOK=1: each turns its head to the camera)
		f.tick(1.0 / 30.0)
	for r in ropes:
		var front: Vector3 = r[2].global_transform * Vector3(0, 0.15, 0.9)
		var d: Vector3 = r[0].hand_at(1) - front
		r[1].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1.12, d.length(), 1.12)), front)
	var out := OS.get_environment("OUT")
	if out == "":
		out = "/tmp/forms"
	if t > 1.0 and step == 0:
		root.get_texture().get_image().save_png(out + "_near.png")
		cam.look_at_from_position(forms[1].global_position + Vector3(1.5, 0.75, 1.1) * H, forms[1].global_position + Vector3(0, 0.5, 0.1) * H)
		step = 1
	elif t > 1.6 and step == 1:
		root.get_texture().get_image().save_png(out + "_close.png")
		cam.look_at_from_position(Vector3(4.2, 1.9, 4.6) * H, Vector3(0, 0.45, -1.4) * H)
		SculptForm.near_m = 1.0
		step = 2
	elif t > 2.4 and step == 2:
		root.get_texture().get_image().save_png(out + "_crowd.png")
		print("VIEWFORMS crowd=%d" % FormCrowd.drawn)
		# and the first, standing, face to face
		SculptForm.near_m = 32.0
		var f0: SculptForm = forms[0]
		var fy := float(OS.get_environment("FACE_Y")) if OS.has_environment("FACE_Y") else 0.6   # a height to look at, over H
		var fd := float(OS.get_environment("FACE_D")) if OS.has_environment("FACE_D") else 1.0   # and how near
		var fz := float(OS.get_environment("FACE_Z")) if OS.has_environment("FACE_Z") else 0.0   # and how far forward
		var fu := float(OS.get_environment("FACE_UP")) if OS.has_environment("FACE_UP") else 0.0   # and how far above it
		cam.look_at_from_position(f0.global_position + Vector3(0.35 * fd, fy + 0.02 + fu, 0.75 * fd + fz) * H, f0.global_position + Vector3(0, fy, fz) * H)
		step = 3
	elif t > 3.0 and step == 3:
		root.get_texture().get_image().save_png(out + "_face.png")
		quit()
	return false
