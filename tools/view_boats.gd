extends Node3D
## Picture aid: the sloop and the longboat (WBoat, WBoatMesh) on flat ground, without the world: each whole from
## the bow and the quarter, on deck, at half sail, and on the stocks stage by stage. Saves SHOT_OUT_<view>.png for each.
## Run: godot --path . res://tools/view_boats.tscn

const Stub := preload("res://tools/view_ragbag.gd").Stub

var _out := ""
var _cam: Camera3D


func _ready() -> void:
	_out = OS.get_environment("SHOT_OUT")
	var w = Stub.new()
	add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.72, 0.84)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.58)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	# the sea's face, at the waterline of a boat riding at y = 0
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	sea.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.25, 0.34, 0.38, 0.8)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.roughness = 0.2
	sea.material_override = sm
	sea.position.y = WBoatMesh.WATERLINE
	add_child(sea)
	_cam = Camera3D.new()
	_cam.fov = 50
	add_child(_cam)
	_cam.make_current()
	var boats := {}
	var x := 0.0
	for kind in ["sloop", "longboat"]:
		var b: WBoat = WBoat.new().setup(w, 2, kind)
		add_child(b)
		b.position = Vector3(x, 0, 0)
		b.set_physics_process(false)
		boats[kind] = b
		x += 9.0
	var sl: WBoat = boats.sloop
	var lb: WBoat = boats.longboat
	for b in [sl, lb]:
		b._cloth_n.scale.y = 1.0
		b._sail_n.rotation.y = 0.35
	await _shot("both", Vector3(22, 6, 16), Vector3(4.5, 2.5, 0))
	lb.visible = false
	await _shot("sloop_q", Vector3(7, 3.2, 7), Vector3(0, 2.2, 0))
	await _shot("sloop_bow", Vector3(2.5, 1.6, 8.5), Vector3(0, 1.4, 0))
	await _shot("sloop_stern", Vector3(-3.5, 2.2, -7.5), Vector3(0, 1.4, -1.0))
	await _shot("sloop_deck", Vector3(0.4, 3.4, -4.8), Vector3(0, 1.0, 1.0))
	sl._cloth_n.scale.y = 0.12
	await _shot("sloop_furled", Vector3(7, 3.2, 7), Vector3(0, 2.2, 0))
	sl.visible = false
	lb.visible = true
	await _shot("long_q", Vector3(9 + 10, 4.0, 9), Vector3(9, 2.2, 0))
	await _shot("long_bow", Vector3(9 + 3, 1.8, 11), Vector3(9, 1.5, 0))
	await _shot("long_deck", Vector3(9 + 0.5, 3.6, -7.0), Vector3(9, 1.0, 1.5))
	await _shot("long_side", Vector3(9 + 14, 1.2, 0), Vector3(9, 1.5, 0))
	# on the stocks, stage by stage
	sea.visible = false
	for b in [sl, lb]:
		b.stocks = true
		b.position.y = WBoat.STOCKS_LIFT
	lb.visible = false
	sl.visible = true
	for n in [1, 2, 3, 4]:
		sl.built = n
		sl._show_stages()
		await _shot("sloop_stocks%d" % n, Vector3(6, 3.0, 6), Vector3(0, 1.2, 0))
	sl.visible = false
	lb.visible = true
	lb.built = 2
	lb._show_stages()
	await _shot("long_stocks2", Vector3(9 + 8, 3.5, 8), Vector3(9, 1.2, 0))
	get_tree().quit()


func _shot(view: String, from: Vector3, at: Vector3) -> void:
	_cam.position = from
	_cam.look_at(at)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_out, view])
