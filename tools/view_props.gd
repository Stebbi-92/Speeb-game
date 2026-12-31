extends Node3D
## Picture aid: the props drawn in code (WProps), in rows on bare ground, each grown or shrunk to about a metre so
## all show alike, by day and by night under a lantern's light. NAMES (comma-separated, optional) picks which;
## SCALE=0 shows each at its own size; tree:<kind>:<shape> shows a tree of WTrees. COLS, GAP (m) and EYE (x,y,z)
## lay out the rows and place the eye. Saves SHOT_OUT_day.png and SHOT_OUT_night.png.
## Run: godot --path . res://tools/view_props.tscn

var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var lamp: OmniLight3D
var eye_off := Vector3.ZERO


func _ready() -> void:
	var out := OS.get_environment("SHOT_OUT")
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 25, 0)
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.make_current()
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	ground.material_override = WProps.mat("stone", Color(0.62, 0.56, 0.5), 2.0)
	add_child(ground)
	var names: Array = WProps.NAMES
	if OS.get_environment("NAMES") != "":
		names = Array(OS.get_environment("NAMES").split(","))
	var fit := OS.get_environment("SCALE") != "0"
	var cols := int(OS.get_environment("COLS")) if OS.get_environment("COLS") != "" else 6
	var gap := float(OS.get_environment("GAP")) if OS.get_environment("GAP") != "" else 1.5
	var rows := int(ceil(names.size() / float(cols)))
	for i in names.size():
		var n: Node3D
		var bb: AABB
		if str(names[i]).begins_with("tree:"):   # tree:<kind>:<shape>, a tree of WTrees
			var tk: Array = WTrees.kinds(str(names[i]).split(":")[1])[int(str(names[i]).split(":")[2])]
			n = MeshInstance3D.new()
			(n as MeshInstance3D).mesh = tk[0]
			bb = (tk[0] as Mesh).get_aabb()
		elif names[i] in ["raft", "shrine"] or str(names[i]).begins_with("ammo:") or str(names[i]).begins_with("furn:"):
			# the raft (WBoat), the shrine (WBuilder), a round (ammo:<calibre>) or a piece of furniture (furn:<piece>)
			var m: Mesh
			if names[i] == "raft":
				m = WBoat.raft_mesh()
			elif names[i] == "shrine":
				m = WBuilder.shrine_mesh()
			elif str(names[i]).begins_with("furn:"):
				m = WFurniture.piece_mesh(str(names[i]).substr(5))
			n = AmmoLook.round_of(str(names[i]).substr(5)) if str(names[i]).begins_with("ammo:") else MeshInstance3D.new()
			if m:
				(n as MeshInstance3D).mesh = m
				bb = m.get_aabb()
			else:
				bb = AABB(Vector3(-0.01, -0.04, -0.01), Vector3(0.02, 0.08, 0.02))
		else:
			n = WProps.node(names[i])
			bb = WProps.mesh(names[i]).get_aabb()
		var s := 1.0 / maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) if fit else 1.0
		n.scale = Vector3.ONE * s
		n.position = Vector3((i % cols - (cols - 1) * 0.5) * gap, -bb.position.y * s if bb.position.y > 0 else 0.0, -(i / cols) * gap * 1.07)
		add_child(n)
		var l := Label3D.new()
		l.text = names[i]
		l.font_size = 24
		l.pixel_size = 0.004
		l.position = n.position + Vector3(0, -0.02, 0.62)
		l.rotation_degrees.x = -70
		add_child(l)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.omni_range = 9.0
	lamp.position = Vector3(0, 2.2, -(rows - 1) * 0.8 + 1.0)
	lamp.shadow_enabled = true
	add_child(lamp)
	var mid := Vector3(0, 0.3, -(rows - 1) * 0.8) * (gap / 1.5)
	if OS.get_environment("EYE") != "":   # x,y,z from the middle
		var e := OS.get_environment("EYE").split(",")
		eye_off = Vector3(float(e[0]), float(e[1]), float(e[2]))
		mid.y = eye_off.y * 0.35
	for night in [false, true]:
		env.background_color = Color(0.05, 0.07, 0.12) if night else Color(0.48, 0.66, 0.86)
		env.ambient_light_color = Color(0.3, 0.36, 0.5) if night else Color(0.66, 0.64, 0.6)
		env.ambient_light_energy = 0.25 if night else 0.45
		sun.light_color = Color(0.55, 0.62, 0.85) if night else Color(1.0, 0.93, 0.82)
		sun.light_energy = 0.12 if night else 1.0
		lamp.light_energy = 2.2 if night else 0.0
		await _shot(mid + (eye_off if eye_off != Vector3.ZERO else Vector3(0, 3.4 + rows * 0.5, 3.2 + rows * 0.4)), mid, "%s_%s.png" % [out, "night" if night else "day"])
	get_tree().quit()


func _shot(eye: Vector3, at: Vector3, path: String) -> void:
	cam.position = eye
	cam.look_at(at)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
