extends Node
## Testing aid: plays the first minutes as a new player would, from the title screen, with real input
## (mouse clicks on the menu, keys to walk, a controller's buttons), and saves a screenshot at each beat
## as user://tour_<nn>_<beat>.png. Run it through tools/first_hour.sh (under Xvfb); main.gd adds it
## for the user argument tour (tour=pad starts on a controller). Not part of an exported game.

var _n := 0
var _pad := false
var _out := PackedStringArray()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pad = "tour=pad" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _main() -> Node:
	return Game.main


func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _until(cond: Callable, limit := 600.0) -> bool:
	var t := 0.0
	while not cond.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > limit:
			print("TOUR timed out at beat %d" % _n)
			return false
	return true


func _shot(beat: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "user://tour_%02d_%s.png" % [_n, beat]
	img.save_png(path)
	_out.append(path)
	print("TOUR shot %02d %s fps=%d" % [_n, beat, Engine.get_frames_per_second()])
	_n += 1


## Every button whose text is this, visible on screen
func _button(text: String) -> Button:
	return _find(get_tree().root, text)


func _find(n: Node, text: String) -> Button:
	if n is Button and n.is_visible_in_tree() and n.text.strip_edges() == text:
		return n
	for c in n.get_children():
		var b := _find(c, text)
		if b:
			return b
	return null


func _click(b: Control) -> void:
	var at := b.get_global_rect().get_center() * b.get_viewport().get_final_transform().get_scale()
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = Vector2(8, 0)
	Input.parse_input_event(m)
	await _wait(0.3)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await get_tree().process_frame


func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _tap(code: int) -> void:
	_key(code, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_key(code, false)


func _pad_btn(i: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = i
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _look(dx: float, dy := 0.0) -> void:
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(dx, dy)
	m.screen_relative = Vector2(dx, dy)
	Input.parse_input_event(m)


## Everything drawn within a few metres in front of the eye (what covers the middle of the screen)
func _probe() -> void:
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position
	var fwd := -cam.global_basis.z
	var found := []
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is GeometryInstance3D and n.is_visible_in_tree():
			var box: AABB = n.global_transform * n.get_aabb()
			var c := box.get_center()
			var to := c - eye
			if box.grow(0.5).has_point(eye + fwd * 1.5) or (to.length() < 6.0 and to.normalized().dot(fwd) > 0.8):
				found.append("%s %s d=%.1f size=%s" % [n.get_class(), n.get_path(), to.length(), str(box.size)])
				if n is CPUParticles3D:
					found.append("   emitting=%s amount=%d one_shot=%s life=%.2f mesh=%s mat=%s pos=%s local=%s vis=%d parent_kids=%d" % [n.emitting, n.amount, n.one_shot, n.lifetime, n.mesh, n.material_override, n.position, n.local_coords, RenderingServer.multimesh_get_visible_instances(n.get_base()), n.get_parent().get_child_count()])
	print("TOUR probe eye=%s fwd=%s" % [eye, fwd])
	var cs: Array = [cam]
	while not cs.is_empty():
		var n: Node = cs.pop_back()
		cs.append_array(n.get_children())
		if n is VisualInstance3D and n.is_visible_in_tree():
			var extra := ""
			if n is GeometryInstance3D:
				extra = "mat=%s tr=%.2f" % [n.material_override, n.transparency]
			found.append("CAM %s %s pos=%s %s" % [n.get_class(), cam.get_path_to(n), cam.to_local(n.global_position), extra])
	var mid := get_viewport().get_visible_rect().size * 0.5
	var st: Array = [get_tree().root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		st.append_array(n.get_children())
		if n is CanvasItem and n.is_visible_in_tree() and n is Control:
			var r: Rect2 = n.get_global_rect()
			if r.has_point(mid) and r.size.x < mid.x * 1.5:
				found.append("UI %s %s rect=%s script=%s" % [n.get_class(), n.get_path(), r, n.get_script().resource_path if n.get_script() else ""])
		elif n is Node2D and n.is_visible_in_tree():
			found.append("2D %s %s" % [n.get_class(), n.get_path()])
	for f in found:
		print("TOUR near ", f)


func _run() -> void:
	if "tour=probe" in OS.get_cmdline_user_args():
		await _until(func(): return is_instance_valid(_main().level) and _main().level.get("player") != null and not _main().hud.loading.visible)
		await _wait(2.0)
		_probe()
		await _shot("probe")
		get_tree().quit()
		return
	# The title, as it first comes up and once it has settled
	await _until(func(): return _main()._state == "title" and is_instance_valid(_main().level))
	await _wait(1.0)
	await _shot("title_fading_in")
	await _wait(4.0)
	if _pad:
		await _pad_btn(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.5)
	await _shot("title")
	var b := _button("The Ashen Waste")
	if b == null:
		print("TOUR no Ashen Waste button")
		get_tree().quit()
		return
	await _click(b)
	await _wait(1.5)
	await _shot("worlds")
	var begin := _button("Begin")
	if begin == null:
		print("TOUR no Begin button")
		get_tree().quit()
		return
	await _click(begin)
	await _wait(0.6)
	await _shot("leaving_title")
	await _until(func(): return _main().hud.loading.visible, 60.0)
	await _wait(1.0)
	await _shot("loading")
	await _wait(8.0)
	await _shot("loading_later")
	var hud = _main().hud
	await _until(func(): return not hud.loading.visible and is_instance_valid(_main().level) and _main().level.get("player") != null)
	await _shot("arrival")
	await _wait(2.0)
	await _shot("arrival_2s")
	await _wait(6.0)
	await _shot("arrival_8s")
	if _pad:
		await _pad_btn(JOY_BUTTON_A)
		await _wait(1.0)
		await _shot("pad_prompts")
	# Walk a little and look about
	_key(KEY_W, true)
	for i in 40:
		_look(6.0)
		await _wait(0.1)
	_key(KEY_W, false)
	await _wait(1.0)
	await _shot("walked")
	for i in 30:
		_look(-14.0)
		await _wait(0.05)
	await _wait(0.5)
	await _shot("looked_back")
	# The pause menu
	await _tap(KEY_ESCAPE)
	await _wait(1.0)
	await _shot("paused")
	await _tap(KEY_ESCAPE)
	await _wait(1.0)
	await _shot("resumed")
	# Cinderwick: walk in at its edge, then up to the elder, and speak with her
	var w = _main().level
	var c: Vector3 = w.gpos(WPlaces.spos("cinderwick"))
	w.player.place(c + Vector3(0, 1.0, 60), 0.0)
	await _wait(6.0)
	await _shot("cinderwick_edge")
	await _until(func(): return w.people.has("maud"), 60.0)
	if w.people.has("maud"):
		var m: Vector3 = (w.people["maud"].node as Node3D).global_position
		var from := m + Vector3(2.2, 0.0, 0.0)
		var d := m - from
		w.player.place(from + Vector3(0, 0.3, 0), atan2(-d.x, -d.z))
		await _wait(3.0)
		await _shot("elder_prompt")
		await _tap(KEY_E)
		await _wait(2.0)
		await _shot("elder_talk")
		await _tap(KEY_ESCAPE)
		await _wait(1.0)
	# A controller picked up: the prompts and the first steps should name its buttons
	await _pad_btn(JOY_BUTTON_DPAD_UP)
	var mv := InputEventJoypadMotion.new()
	mv.axis = JOY_AXIS_LEFT_Y
	mv.axis_value = -0.8
	Input.parse_input_event(mv)
	await _wait(2.0)
	mv = InputEventJoypadMotion.new()
	mv.axis = JOY_AXIS_LEFT_Y
	mv.axis_value = 0.0
	Input.parse_input_event(mv)
	await _wait(1.0)
	await _shot("pad_in_town")
	await _pad_btn(JOY_BUTTON_START)
	await _wait(1.0)
	await _shot("pad_paused")
	await _pad_btn(JOY_BUTTON_START)
	await _wait(1.0)
	# The text put on screen so far, in order, for reading the first minutes through
	for e in _main().hud.text_log:
		print("TOUR said %.1f %s %s" % [e[0] / 1000.0, e[1], e[2]])
	print("TOUR done shots=%d" % _n)
	get_tree().quit()
