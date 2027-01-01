extends Node
## Holds the HUD and swaps the land Brelm walks in.

const Hud := preload("res://scripts/hud.gd")

var hud
var level: Node = null
var music: AudioStreamPlayer
var _busy := false
var _state := "title"
var _click: AudioStreamPlayer
var _press: AudioStreamPlayer


## Every button in every menu gives a soft click when pressed, and with a controller a fainter tick
## as the choice moves from one thing to the next.
func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.has_meta("quiet"):
		n.pressed.connect(_play_click)
	if n is Control and n.focus_mode == Control.FOCUS_ALL and not n.has_meta("quiet"):
		n.focus_entered.connect(_play_focus)


var _focus_snd: AudioStreamPlayer
var _focus_t := 0


func _play_focus() -> void:
	if not Game.using_pad or not is_instance_valid(_focus_snd) or Time.get_ticks_msec() - _focus_t < 40:
		return
	_focus_t = Time.get_ticks_msec()
	_focus_snd.pitch_scale = randf_range(0.95, 1.05)
	_focus_snd.play()


func _play_click() -> void:
	var takes := Level.takes_of("ui_click")
	if takes.is_empty() or not is_instance_valid(_click):
		return
	_click.stream = takes[randi() % takes.size()]
	_click.pitch_scale = randf_range(0.96, 1.04)
	_click.play()
	# Under the click, a low soft knock, so a choice lands with some weight
	if is_instance_valid(_press):
		_press.pitch_scale = randf_range(0.9, 1.0)
		_press.play()


## Quitting: what the game keeps outside the tree is let go, so the exit reports no leaks.
func _exit_tree() -> void:
	AmmoLook.release()
	WProps.release()


func _ready() -> void:
	Game.main = self
	hud = Hud.new()
	add_child(hud)
	music = AudioStreamPlayer.new()
	music.volume_db = -8
	music.bus = "Music"   # the prologue's music answers the Music slider (it played on Master, past every slider but the main one)
	add_child(music)
	_click = AudioStreamPlayer.new()
	_click.bus = "Interface"
	_click.volume_db = -16
	add_child(_click)
	_press = AudioStreamPlayer.new()
	_press.bus = "Interface"
	_press.volume_db = -22
	_press.stream = load("res://assets/audio/ui_press.ogg")
	add_child(_press)
	_focus_snd = AudioStreamPlayer.new()
	_focus_snd.bus = "Interface"
	_focus_snd.volume_db = -24
	_focus_snd.stream = load("res://assets/audio/ui_focus.ogg")
	add_child(_focus_snd)
	get_tree().node_added.connect(_on_node_added)
	var args := OS.get_cmdline_user_args()
	WPerf.from_args(args, get_tree().root)   # debug only: perf= / bench= (see world/perf.gd)
	for a in args:
		if a.begins_with("bench="):
			Game.world_slot = "bench"   # a bench never opens or saves over the player's own worlds
	Net.session_ended.connect(_on_session_ended)
	if "server" in args:
		_start_dedicated(args)
		return
	var lvl := -1
	for a in args:
		if a.begins_with("level="):
			lvl = int(a.substr(6))
		elif a.begins_with("pos="):
			_debug_pos = a.substr(4).split_floats(",")
		elif a.begins_with("seed="):
			Game.new_world_seed = absi(int(a.substr(5)))   # a fresh world raised from this seed (the road bot's same worlds)
	for a in args:
		if a.begins_with("call="):
			_debug_call(a.substr(5))
		if a.begins_with("shots="):
			_debug_shots(a.substr(6).split(","))
	# Testing aids for the fellowship: host=PORT, join=ADDRESS[:PORT], name=NAME
	for a in args:
		if a.begins_with("name="):
			Game.player_name = a.substr(5)
	for a in args:
		if a.begins_with("lobby="):
			Game.lobby_url = a.substr(6)
	for a in args:
		if a.begins_with("word="):
			Net.join_word = a.substr(5)
	for a in args:
		if a.begins_with("joincode="):
			Net.debug_code = a.substr(9)
	for a in args:
		if a.begins_with("host="):
			Net.host(int(a.substr(5)), "Test fellowship", "public" in args, false, "private" in args, Net.join_word)
		elif a.begins_with("join="):
			var hp := Net.split_address(a.substr(5))
			Net.join(hp[0], hp[1])
		elif a.begins_with("code="):
			Net.join_code_lookup(a.substr(5))
	if "browse" in args:
		_debug_browse()
	for a in args:
		if a.begins_with("tour") and ResourceLoader.exists("res://tools/first_hour.gd"):   # testing aid: tools/first_hour.sh
			add_child(load("res://tools/first_hour.gd").new())
	for a in args:
		if a.begins_with("film=") and ResourceLoader.exists("res://tools/trailer/director.gd"):   # the trailer: tools/trailer/film.py
			add_child(load("res://tools/trailer/director.gd").new())
	for a in args:
		if a.begins_with("begin="):
			_debug_begin(int(a.substr(6)))
	if lvl >= 0:
		start_level(lvl)
	elif Net.online or Net._joining:
		show_lobby()
	else:
		show_title()
	if "options" in args:
		hud.show_options.call_deferred()


var _debug_pos := PackedFloat64Array()


## Testing aid: looks for fellowships and prints what answered.
func _debug_browse() -> void:
	await get_tree().create_timer(1.0).timeout
	Net.refresh_servers()
	await get_tree().create_timer(3.0).timeout
	print("found: %s" % JSON.stringify(Net.servers))


## Testing aid: once in a fellowship and allowed to choose, waits for the others and begins a trial.
func _debug_begin(i: int) -> void:
	while not (Net.online and Net.may_choose()):
		await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	Net.begin(i)


## Testing aid: calls a method on the level once it has loaded.
func _debug_call(method: String) -> void:
	while not (is_instance_valid(level) and level.get("player")):
		await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	if method.begins_with("alpha_"):   # the alpha hardening tests (world/alpha_tests.gd, tools/alpha_tests.sh)
		WAlphaTests.run(level, method)
		return
	if ";" in method:   # a list run in one world: call="debug_a;debug_sculptform foe=brute" (tools/test.sh groups)
		level.run_list(method.split(";", false))
		return
	if "." in method:
		# A method of one of the level's parts: call=builder.debug_tiers
		level.get(method.get_slice(".", 0)).call(method.get_slice(".", 1))
	else:
		level.call(method)


## Testing aid: saves screenshots at the given seconds, then quits.
func _debug_shots(times: PackedStringArray) -> void:
	var t0 := 0.0
	while _debug_pos.size() >= 4:
		await get_tree().process_frame
		t0 += get_process_delta_time()
		if is_instance_valid(level) and level.get("player") and level.player.is_inside_tree():
			await get_tree().process_frame
			level.player.place(Vector3(_debug_pos[0], _debug_pos[1], _debug_pos[2]), deg_to_rad(_debug_pos[3]))
			if _debug_pos.size() >= 5:
				level.player.pitch = deg_to_rad(_debug_pos[4])
			_debug_pos = PackedFloat64Array()
	for i in times.size():
		var t := float(times[i])
		await get_tree().create_timer(t - t0, true, false, true).timeout
		t0 = t
		print("shot %d fps=%d pos=%s" % [i, Engine.get_frames_per_second(), str(level.player.global_position) if level and level.get("player") else ""])
		var img := get_viewport().get_texture().get_image()
		img.save_png("user://shot_%d.png" % i)
	get_tree().quit()


func in_game() -> bool:
	return _state == "game" and level != null


func _swap(node: Node) -> void:
	if level:
		level.queue_free()
		await get_tree().process_frame
	level = node
	if node:
		add_child(node)


func show_title() -> void:
	if Net.online or Net._joining:
		Net.leave("")
	get_tree().paused = false
	_state = "title"
	await hud.fade_to(1.0, 0.8)
	hud.clear_all()
	await _swap(load("res://scripts/title.gd").new())
	hud.fade_to(0.0, 2.0)


func begin_pilgrimage() -> void:
	_state = "intro"
	await hud.fade_to(1.0, 1.5)
	hud.clear_all()
	await _swap(null)
	music.stream = load("res://assets/audio/prologue.mp3")
	music.volume_db = 0
	music.play()
	var paras := [
		"Before the stars were spun, before the worlds were kindled, there was only silence.\nAnd in that silence, a single pawprint etched itself into the formless void.",
		"From that sacred mark rose Speeb, the White Cat of Unblinking Judgment, clad in fur whiter than the secret heart of stars.\nWithout word or roar, with no tempest nor trumpet, Speeb blinked, and by that blink, existence was summoned.",
		"He was neither god of war nor love, neither deceiver nor sage, but the pure balance of being.\nHis gaze, unblinking and cold, weighed all without favor.",
		"His Emojis, cryptic and subtle, bore forth into the world, veiling his decrees to the mortal eye.\nThus began the unfolding of destiny, thus began the Trials of Balance.",
		"Let every reader set down their pride and tremble,\nfor these are the words of Speeb, sealed by claw and by silence.",
		"Among the Silent Clerics there arose one whose hunger for understanding outstripped all restraint.\nHis name was Brelm.",
	]
	var durs := [12.0, 17.0, 12.0, 14.0, 11.0, 9.0]
	var skip := [false]
	var cb := func(): skip[0] = true
	hud.fade.color.a = 1.0
	hud.raise_text(true)
	for i in paras.size():
		if skip[0]:
			break
		var n := 0.0
		hud.say(paras[i], durs[i] - 2.0)
		while n < durs[i] and not skip[0]:
			await get_tree().process_frame
			n += get_process_delta_time()
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("pause"):
				cb.call()
	hud.clear_say()
	hud.raise_text(false)
	var tw := create_tween()
	tw.tween_property(music, "volume_db", -60.0, 2.0)
	await tw.finished
	music.stop()
	music.volume_db = -8
	start_level(0)


func start_level(i: int, from_net := false) -> void:
	# In a fellowship the host begins each land for everyone
	if Net.online and not from_net:
		if Net.may_choose():
			Net.begin(i)
		return
	if _busy:
		if from_net:
			await get_tree().process_frame
			while _busy:
				await get_tree().process_frame
		else:
			return
	_busy = true
	get_tree().paused = false
	Net.loading()
	if Net.dedicated:
		Net._log("The fellowship walks %s." % (Game.LEVEL_NAMES[i] if i < Game.LEVEL_NAMES.size() else Game.MORE_NAMES[i - 10]))
	elif OS.get_cmdline_user_args().size() > 0:
		print("land %d begins (fellowship: %s)" % [i, Net.online])
	Game.level_index = i
	if i > Game.reached and i <= 10:
		Game.reached = i
		Game.save()
	if not Net.dedicated:
		await hud.fade_to(1.0, 1.2)
	hud.clear_all()
	_state = "game"
	var lname: String = Game.LEVEL_NAMES[i] if i < Game.LEVEL_NAMES.size() else Game.MORE_NAMES[i - 10]
	if not Net.dedicated and DisplayServer.get_name() != "headless":
		await hud.show_loading(lname, "The waste is raised" if i == 12 else ("The targets are set out" if i == Game.RANGE else "The land is raised"))
	var script: GDScript = load("res://levels/%s.gd" % Game.LEVELS[i])
	# Testing aid: no frames drawn while the world is raised (a software renderer takes seconds a frame); the
	# call draws the frames it wants (debug_landshots)
	if OS.get_environment("NODRAW") == "1":
		RenderingServer.render_loop_enabled = false
	await _swap(script.new())
	while is_instance_valid(level) and level.get("raising"):
		await get_tree().process_frame
	# One joining a fellowship: the loading screen stays up till the host's world has come and been raised
	var wait := 0.0
	while is_instance_valid(level) and level.get("snap_wait") and wait < 240.0:
		await get_tree().process_frame
		wait += get_process_delta_time()
	if hud.loading.visible:
		# Let the land settle a moment behind the screen, then lift it
		await get_tree().create_timer(0.4).timeout
		hud.hide_loading()
	_busy = false


func next_level() -> void:
	if Net.online and not Net.is_host():
		return
	if Game.LEVELS[Game.level_index] in ["epilogue", "tenth"]:
		if Net.online:
			Net.end_of_road()
		else:
			show_credits()
	else:
		start_level(Game.level_index + 1)


func restart_level() -> void:
	start_level(Game.level_index)


func _judgment_text() -> String:
	var out := ""
	for i in range(1, 10):
		out += "%s:  %s\n" % [Game.LEVEL_NAMES[i], Game.judgments.get(str(i), "Unwalked")]
	if not Game.tenth_unlocked():
		out += "\nRecord %d lesser forms in the Book of Emojis to open the Tenth Trial." % Game.TENTH_NEEDS
	return out


func show_credits() -> void:
	if Net.dedicated:
		server_idle()
		return
	_state = "credits"
	await hud.fade_to(1.0, 3.0)
	hud.clear_all()
	await _swap(null)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.raise_text(true)
	var lines := [
		["Brelm", "The Hermit of Nine Visions"],
		["", ("He walked in Balance, and Speeb blinked.\nBrelm dissolved into the Stillness, beyond judgment, beyond toil." if Game.balanced_count() >= 6 else "No one knows what became of Brelm thereafter.\nSome say he dissolved into the Stillness.\nOthers say he wanders unseen, weighed forever beneath the gaze of Speeb.")],
		["Judgments", _judgment_text()],
		["", "Thus is Brelm remembered: not as a saint to be emulated,\nbut as a warning carved deep into the bones of the faithful."],
		["The Church of Speeb", "From the Book of Speeb, Chapter Five: The Trials of Brelm the Hermit.\nThe Nine Meowifestations are read aloud by the Church's own voices.\n\nwww.speeb.org"],
		["", "Speeb sees. Speeb is.\nDo not try to please him. Only survive him."],
	]
	for pair in lines:
		hud.card_num.text = pair[0]
		hud.card_place.text = ""
		hud.say(pair[1], 7.0)
		var tw := create_tween()
		tw.tween_property(hud.card_box, "modulate:a", 1.0 if pair[0] != "" else 0.0, 1.5)
		await get_tree().create_timer(9.0).timeout
		tw = create_tween()
		tw.tween_property(hud.card_box, "modulate:a", 0.0, 1.0)
		await tw.finished
	hud.raise_text(false)
	if Net.online:
		show_lobby()
	else:
		show_title()


# ------------------------------------------------------------------ the fellowship

## The gathering place: the title in the dark, with the fellowship's roster before it.
func show_lobby() -> void:
	if Net.dedicated:
		server_idle()
		return
	get_tree().paused = false
	_state = "lobby"
	await hud.fade_to(1.0, 0.8)
	hud.clear_all()
	await _swap(load("res://scripts/title.gd").new())
	hud.fade_to(0.0, 1.5)


func _on_session_ended(reason: String) -> void:
	if Net.dedicated or admin or not is_inside_tree():   # a server that stops or restarts shows no title
		return
	if _state in ["game", "lobby", "credits"]:
		await show_title()
	if reason != "":
		hud.notify(reason)


## A dedicated server: no pilgrim of its own. By default it keeps one open world of the waste running
## (paused while no one is here); with persist=0 it waits for a fellowship, then hosts their trials.
## Its settings come from user://server.cfg (or config=<path>), and the command line overrides them.
func _start_dedicated(args: PackedStringArray) -> void:
	Engine.max_fps = 60
	AudioServer.set_bus_mute(0, true)
	var conf: Dictionary = ServerAdmin.from_args(args)
	Game.lobby_url = str(conf.lobby)
	Game.difficulty = int(conf.difficulty)
	print("Brelm dedicated server %s" % ProjectSettings.get_setting("application/config/version", ""))
	# A restart may find the last run still letting go of the port: try a few times
	var tries := 0
	while Net.host(int(conf.port), str(conf.name), bool(conf.listed), true, false, str(conf.password)) != OK:
		tries += 1
		if tries >= 8:
			printerr(Net.last_error)
			get_tree().quit(1)
			return
		await get_tree().create_timer(0.5).timeout
	admin = ServerAdmin.new()
	admin.name = "ServerAdmin"
	admin.config_path = str(conf._path)
	conf.erase("_path")
	admin.conf = conf
	add_child(admin)
	admin.apply_start()   # before the world is raised, so it pauses (or not) as told
	for ip in Net.local_addresses():
		Net._log("Local address: %s:%d" % [ip, int(conf.port)])
	if DisplayServer.get_name() != "headless" or "panelcheck" in args:
		_server_window(args)
		for a in args:
			if a.begins_with("shots="):
				_debug_shots(a.substr(6).split(","))
	else:
		admin.start_console()
	if conf.persist:
		Net.world_start(str(conf.world), ServerAdmin.seed_of(str(conf.seed)))
	else:
		server_idle()


const ServerAdmin := preload("res://scripts/server_admin.gd")
var admin: Node   ## a dedicated server's upkeep (scripts/server_admin.gd)


## Run with a window (as the Windows launcher does), the server shows its management window.
## Closing the window saves the world and stops the server.
func _server_window(args: PackedStringArray) -> void:
	Engine.max_fps = 30
	var win := get_window()
	if DisplayServer.get_name() != "headless":
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED   # pixels as they are: the window is a tool, not a scene
		win.size = Vector2i(1100, 700)
		win.min_size = Vector2i(820, 520)
		win.title = "Brelm server: %s" % Net.server_name
		win.move_to_center()
		get_tree().auto_accept_quit = false   # the panel saves the world first
		get_viewport().disable_3d = true   # no one looks at the world here: draw only the window
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS   # the log goes on while the world is paused
	add_child(layer)
	var panel: Control = load("res://scripts/server_panel.gd").new()
	panel.admin = admin
	layer.add_child(panel)
	for a in args:
		if a.begins_with("panelshots="):
			panel.debug_shots(a.substr(11))
	if "panelcheck" in args:
		panel.debug_check()


func server_idle() -> void:
	if Net.persist:
		Net._begin_world()   # the server's world is never put away: an ending raises it again from its save
		return
	_state = "lobby"
	await _swap(null)
	Net._log("Waiting for players. The first to join chooses the trial.")
