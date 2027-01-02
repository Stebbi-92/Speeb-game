class_name Level
extends Node3D
## A land of the pilgrimage. Subclasses override build(), and optionally trial_tick() and reset_trial().

var player: Player
var hud
var env: Environment
var sun: DirectionalLight3D
var spawn_pos := Vector3.ZERO
## Whose gun the round now striking a pilgrim came from (LesserSpeeb.Bolt sets it for its hit), so worn weave knows
## a pistol's from a rifle's (WArms.weave_soak); "" otherwise
var round_gun := ""
var round_at := Vector3.INF   ## (B1) where a foe's round now landing struck, or INF for a blow with no point
var spawn_yaw := 0.0
var kill_y := -40.0
var numeral := ""
var place := ""
var verse := ""
var completed := false
var failing := false
var lesser_codes: Array = []
var _ambient: Array = []
var _rng := RandomNumberGenerator.new()

# Combat: the lesser forms that hunt Brelm through the trial lands
var combat := true
var combat_frozen := false
var max_alive := 5
var spawn_interval := 4.0
var spitter_chance := 0.35
var spiders := true
var armed := true
var enemies: Array = []
var _spawn_t := 5.0
var _shrines: Array = []
var kills := 0
var falls := 0
var witnessed := 0
var elite_spawned := false
var elite_at := 14
var _music: AudioStreamPlayer
var enemy_time := 1.0
var wave := 0
var wave_timeout := 45.0
var _next_wave := 5.0
var _wave_queue: Array = []
var _gathering := false
var _first_wave_shown := false
var anchors: Array = []
var streak := 0
var life_kills := 0          ## forms slain since last falling: kill streaks
var streaks_ready: Array = []
var _streak_t := 0.0
var shots := 0
var hits := 0
var trial_time := 0.0
var _struck_in_judgment := false
# The Other Hermit and the Unblinking Eye walk the trial lands
var velm: Velm
var _velm_t := 25.0
var _velm_shown := 0.0
var _velm_looked := 0.0
var velm_scripted := false
var _steps_t := 20.0
var _still_t := 0.0
var _eye_t := 75.0
var eye_watching := false
var _veiled: Array = []
var _regen_wait := 0.0
# The fellowship: other pilgrims, the lesser forms as the host runs them, and the shared steps of the trial
var avatars := {}
var foes := {}
var downed := false
var eye_seen_by_any := false
var _foe_next := 1
var _net_events: Array = []
var _pose_t := 0.0
var _foes_t := 0.0
var _roster_t := 0.0
var _known: Dictionary = {}   ## who was in the fellowship when last looked, by id -> name
var _down_peers := {}
var _pfail := false
var _survive_done := false
var _eye_verdict := -1
var _trial_sent := ""
var team_kills := 0
var _gone := {}


var raising := false   ## true while build() is still at work over several frames


func _ready() -> void:
	hud = Game.main.hud
	_rng.seed = 7
	# Raising a great land may take many frames: nothing in it stirs till it is whole
	raising = true
	var mode := process_mode
	process_mode = Node.PROCESS_MODE_DISABLED
	await build()
	process_mode = mode
	raising = false
	apply_quality()
	player = Player.new()
	add_child(player)
	player.place(spawn_pos, spawn_yaw)
	player.set_armed(armed)
	player.reset_max_health()
	if not Net.dedicated:
		WarnMark.warm(self)   # (the warnings' pictures on the decal sheet now, not at the first blow)
	if env and not Net.dedicated:
		_scrub(Game.quality != 0)
	if Net.dedicated:
		_ghost()
	if combat:
		_music = ambient("combat", -60)
	for e in _shrines:
		e.face_target = player
	hud.set_health(1.0, combat)
	hud.reset_fx()
	hud.name_label.text = "Brelm"
	await get_tree().process_frame
	hud.fade_to(0.0, 2.5)
	_place_story()
	if Net.online and not Net.is_host():
		Net.ask_checkpoint()
	if armed and not Net.dedicated and not Game.wasteland and OS.get_cmdline_user_args().is_empty():
		_choose_arms()
	intro()


## Counts a form slain toward the kill streaks, and readies the ones earned.
func life_kill() -> void:
	life_kills += 1
	if Game.wasteland and WRules.get_rule("air") == 0:
		return
	for k in Streaks.ORDER:
		if life_kills == int(Streaks.KINDS[k].kills):
			streaks_ready.append(k)
			sfx("bell", -6)
			hud.notify("%s ready. Press %s for air support." % [Streaks.KINDS[k].name, Game.key_text("streak")])
			if player.weapon:
				player.weapon._ui()


## A fall ends the run: the air support earned in it is lost with it, and the count starts again from nothing.
func _lose_streaks() -> void:
	if streaks_ready.is_empty():
		return
	streaks_ready.clear()
	if hud and hud.streak_menu_open():
		hud.close_streak_menu()
	if player and player.weapon:
		player.weapon._ui()


## Calls the oldest earned streak onto the point under the crosshair.
func call_streak() -> void:
	if hud.streak_menu_open():
		hud.close_streak_menu()
		return
	if Game.wasteland and WRules.get_rule("air") == 0:
		hud.notify("Air support is off in this world.")
		return
	if streaks_ready.is_empty():
		hud.notify("Nothing answers yet. Slay %d without falling to call the sky down." % maxi(1, int(Streaks.KINDS.airstrike.kills) - life_kills))
		return
	var kinds: Array = []
	for k in Streaks.ORDER:
		if k in streaks_ready:
			kinds.append(k)
	if kinds.size() == 1:
		_call_streak(kinds[0])
		return
	# More than one is ready: the air support menu, to choose which comes
	player.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var counts := {}
	for k in streaks_ready:
		counts[k] = counts.get(k, 0) + 1
	var k = await hud.open_streak_menu(kinds, counts)
	if not is_inside_tree():
		return
	player.input_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if player.weapon:
		player.weapon.hold_fire = true
	if k != null and k in streaks_ready:
		_call_streak(k)


func _call_streak(k: String) -> void:
	streaks_ready.erase(k)
	var cam := player.cam
	var fwd := -cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + fwd * 400.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = r.position if not r.is_empty() else cam.global_position + fwd * 60.0
	Streaks.call_in(self, k, at, fwd, true)
	Net.fx("streak:" + k, at, fwd)
	hud.notify("%s called." % Streaks.KINDS[k].name)
	sfx("deny", -12, null, 1.6)
	if player.weapon:
		player.weapon._ui()


## Before each trial the pilgrim chooses what to carry. Alone, the world waits; in a fellowship it does not.
func _choose_arms() -> void:
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree() or player == null:
		return
	var ui: LoadoutUI = hud.show_loadout()
	var hold := not Net.online
	if hold:
		get_tree().paused = true
	player.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await ui.done
	if hold:
		get_tree().paused = false
	if not is_inside_tree():
		return
	if player.weapon:
		player.weapon.equip_loadout()
		if not Game.wasteland:
			player.weapon.refill()
		player.relics.refresh()
	player.input_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func build() -> void:
	pass


const SATURATION := 1.2
const CONTRAST := 1.06


## The graphics presets. Low: short, coarse shadows and no glow, for slower machines. Standard: the
## world as made. High: ambient occlusion and a richer bloom.
func apply_quality() -> void:
	if env == null:
		return
	var high := Game.quality == 2
	var low := Game.quality == 0
	env.ssao_enabled = high
	env.ssao_intensity = 1.6
	# (no indirect light from the screen: on some cards it gives back numbers that are not numbers, and the
	# glow then floods the sky with flat blue, yellow, red or cyan)
	env.ssil_enabled = false
	if not has_meta("glow0"):
		set_meta("glow0", env.glow_intensity)
	env.glow_enabled = not low
	env.glow_intensity = maxf(float(get_meta("glow0")), 0.8) if high else float(get_meta("glow0"))
	env.glow_bloom = 0.08 if high else 0.0
	env.adjustment_enabled = absf(Game.brightness - 1.0) > 0.01
	env.adjustment_brightness = Game.brightness
	_scrub(not low)
	# The grade: a little more colour and contrast than the light alone gives, so the lands read as lands and
	# not as one grey; the Colour setting scales it (at 0.83 it is close to the old flat picture). It is done
	# in the scrub pass, on the clean picture before the glow and the tonemap: the environment's own
	# saturation and a lookup table both worked after them, where a stray bright pixel became a flat
	# magenta, cyan or yellow disc
	if _scrub_fx:
		_scrub_fx.saturation = SATURATION * Game.colour
		_scrub_fx.contrast = CONTRAST
	RenderingServer.directional_shadow_atlas_set_size(2048 if low else 4096, true)
	if sun:
		if not sun.has_meta("reach0"):
			sun.set_meta("reach0", sun.directional_shadow_max_distance)
		sun.shadow_blur = 1.5 if high else 1.0
		sun.directional_shadow_max_distance = minf(float(sun.get_meta("reach0")), 45.0) if low else float(sun.get_meta("reach0"))
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if low else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS


var _scrub_mi: MeshInstance3D
var _scrub_fx: WScrubPass


## With glow on, every pixel made "not a number" or endless (by some card's driver, in the sky, the rain or any
## see-through thing) is put back before the glow can spread it over the sky as a flat disc of magenta, cyan,
## blue, red or yellow. Where the renderer can run a compute pass, a compositor pass does it after everything
## see-through is drawn (see WScrubPass); elsewhere, the old screen-wide card (scrub.gdshader), hung on the
## player's eye so it is always in view, does what a blended card can.
func _scrub(on: bool) -> void:
	if _scrub_fx == null and WScrubPass.supported():
		var we: WorldEnvironment = null
		for n in find_children("*", "WorldEnvironment", true, false):
			if (n as WorldEnvironment).environment == env:
				we = n
				break
		if we:
			_scrub_fx = WScrubPass.new()
			var comp := Compositor.new()
			comp.compositor_effects = [_scrub_fx]
			we.compositor = comp
	if _scrub_fx:
		_scrub_fx.enabled = on
	var cam: Camera3D = player.get("cam") if player else null
	if cam == null:
		return
	if _scrub_mi == null or not is_instance_valid(_scrub_mi):
		_scrub_mi = MeshInstance3D.new()
		_scrub_mi.name = "Scrub"
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		_scrub_mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://world/scrub.gdshader")
		m.render_priority = Material.RENDER_PRIORITY_MIN   # first of the see-through things, so they draw over it
		_scrub_mi.material_override = m
		_scrub_mi.extra_cull_margin = 16384.0
		_scrub_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_scrub_mi.position = Vector3(0, 0, -0.5)
		cam.add_child(_scrub_mi)
	_scrub_mi.visible = on and (_scrub_fx == null or _scrub_fx.failed)


## Whether bad pixels are being scrubbed now (by the compute pass, or the card where there is none).
func scrub_on() -> bool:
	if _scrub_fx and _scrub_fx.enabled and not _scrub_fx.failed:
		return true
	return _scrub_mi != null and is_instance_valid(_scrub_mi) and _scrub_mi.visible


func intro() -> void:
	if place != "":
		await hud.title_card(numeral, place)
	if verse != "" and not completed:
		hud.say(verse, 9.0)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if Net.online:
		_net_tick(delta)
	if failing:
		return
	if Net.dedicated:
		_ghost_tick()
		_combat_tick(delta)
		return
	if player.global_position.y < kill_y and not _pfail:
		on_fall()
		return
	for v in _veiled:
		if v.t > 0.0:
			v.t -= delta
			if v.t <= 0.0 and is_instance_valid(v.node):
				v.node.visible = false
	if not completed:
		trial_time += delta
		if not _pfail and not downed:
			trial_tick(delta)
		_combat_tick(delta)
		if _haunted():
			_velm_tick(delta)
			_eye_tick(delta)
	if streak > 0:
		_streak_t -= delta
		if _streak_t <= 0.0:
			streak = 0
			hud.set_streak(0)


func _combat_tick(delta: float) -> void:
	if not combat:
		return
	_regen_wait -= delta
	if _regen_wait <= 0.0 and player.health < player.max_health and not downed and not Net.dedicated:
		player.health = minf(player.max_health, player.health + (4.0 if Game.blessed("speebchef") else 1.5) * Game.difficulty_scale("regen") * delta)
		hud.set_health(player.health / player.max_health, true)
	hud.set_blessings(player)
	enemies = enemies.filter(func(e): return is_instance_valid(e))
	if _music:
		var near := 0
		for e in enemies:
			if e.global_position.distance_to(player.global_position) < 26.0:
				near += 1
		_music.volume_db = move_toward(_music.volume_db, -8.0 if near > 0 and not combat_frozen else -60.0, delta * (30.0 if near > 0 else 8.0))
	if combat_frozen or not Net.authority():
		return
	# Members of the current gathering arrive one after another, not all at once
	if not _wave_queue.is_empty():
		_spawn_t -= delta
		if _spawn_t <= 0.0:
			_spawn_t = 0.55
			_spawn_enemy(_wave_queue.pop_front())
	if _gathering:
		return
	# Between trials the forms come in gatherings: clear one and there is rest; tarry and another comes regardless
	_next_wave -= delta
	if _wave_queue.is_empty() and alive_count() == 0:
		_next_wave = minf(_next_wave, spawn_interval * 3.0)
	if _next_wave <= 0.0:
		if alive_count() < wave_size() * 2:
			_next_wave = wave_timeout
			wave += 1
			_begin_wave(wave_size(), wave > 1 and randf() < 0.3)
			if _first_wave_shown:
				hud.notify("More lesser forms gather." if alive_count() == 0 else "Brelm tarried. More lesser forms gather.")
			_first_wave_shown = true
		else:
			_next_wave = 5.0


func wave_size() -> int:
	return maxi(2, max_alive + int(Game.difficulty_scale("alive")))


func alive_count() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and e.is_alive():
			n += 1
	return n


## Queues a gathering of n lesser forms. A saucer, when it comes, counts as one of them.
func _begin_wave(n: int, saucer: bool) -> void:
	if not Net.authority():
		return
	var roster: Array = []
	if saucer:
		roster.append("saucer")
	if not _gathering and kills + team_kills >= elite_at and not elite_spawned:
		elite_spawned = true
		roster.append("elite")
		hud.notify("A greater form descends, crowned in red.")
		sfx("deny", -2)
	while roster.size() < n:
		var r := randf()
		if r < 0.14:
			roster.append_array(["swarm", "swarm", "swarm"])
		elif r < 0.26:
			roster.append("idol")
		elif r < 0.42:
			roster.append("spider" if spiders else "rusher")
		elif r < 0.47 and Game.level_index >= 5 and not roster.has("unseen"):
			roster.append("unseen")
		else:
			roster.append("spitter" if randf() < spitter_chance else "rusher")
	_wave_queue.append_array(roster)
	_spawn_t = minf(_spawn_t, 0.3)


## A lesser form takes shape somewhere out of reach, in open air.
func _spawn_enemy(kind: String) -> void:
	var space := get_world_3d().direct_space_state
	var high := kind == "saucer"
	var center := focus_pos()
	for attempt in 16:
		var a := randf() * TAU
		var d := randf_range(14.0, 24.0)
		var p := center + Vector3(cos(a) * d, randf_range(6.0, 8.0) if high else randf_range(1.2, 2.6), sin(a) * d)
		var q := PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.7
		q.shape = s
		q.transform = Transform3D(Basis(), p)
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var down := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -20 if high else -12, 0), 1)
		if space.intersect_ray(down).is_empty() and not ((high and attempt > 10) or (kind != "spider" and attempt > 8)):
			continue
		# It must take shape where a pilgrim could reach it, never behind a wall
		if not reachable(p):
			continue
		spawn_at(kind, p)
		if high:
			hud.notify("A saucer descends, and smaller forms stir within it.")
		return
	# Nowhere open at that distance: it comes closer, still in plain sight, or waits for the next moment
	var spot = open_spot_near(center, 5.0, 12.0, kind == "saucer")
	if spot != null:
		spawn_at(kind, spot)
	else:
		_wave_queue.append(kind)


## Is there a clear line from where a pilgrim stands to this point? Forms that take shape behind walls never reach anyone.
func reachable(p: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	for t in (targets() if not targets().is_empty() else [player]):
		var eye: Vector3 = t.global_position + Vector3(0, 1.4, 0)
		var q := PhysicsRayQueryParameters3D.create(eye, p, 1)
		if space.intersect_ray(q).is_empty():
			return true
	return false


## A free, reachable point near a pilgrim, or null.
func open_spot_near(center: Vector3, rmin: float, rmax: float, high := false):
	var space := get_world_3d().direct_space_state
	for attempt in 24:
		var a := randf() * TAU
		var d := randf_range(rmin, rmax)
		var p := center + Vector3(cos(a) * d, randf_range(4.0, 6.0) if high else randf_range(1.2, 2.2), sin(a) * d)
		var q := PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.7
		q.shape = s
		q.transform = Transform3D(Basis(), p)
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			continue
		if reachable(p):
			return p
	return null


## A pilgrim's base, where nothing rises or comes up out of nowhere (the waste keeps them: see Wasteland.in_base).
## Other places have none.
func in_base(_p: Vector3) -> bool:
	return false


## Where a form bound for p rises instead, so that it is never in a base: p itself where there is none.
func out_of_base(p: Vector3, _toward := Vector3.ZERO) -> Vector3:
	return p


func spawn_at(kind: String, p: Vector3) -> LesserSpeeb:
	var codes: Array = Game.lesser.keys()
	var t0 := Time.get_ticks_usec() if WPerf.on else 0
	var e := LesserSpeeb.new().setup(codes[randi() % codes.size()], kind, self)
	e.position = p
	e.net_id = _foe_next
	_foe_next += 1
	foes[e.net_id] = e
	add_child(e)
	if WPerf.on:
		WPerf.took("spawn:" + kind, t0)
	enemies.append(e)
	sfx("hiss", -10, p)
	return e


## Testing aid: a lesser form hanging before Brelm, still.
func debug_enemy() -> void:
	combat_frozen = true
	var ks := ["rusher", "spider", "idol", "spitter"]
	for i in ks.size():
		var e := LesserSpeeb.new().setup(Game.lesser.keys()[randi() % 80], ks[i], self)
		add_child(e)
		enemies.append(e)
		var fwd := -player.global_transform.basis.z
		e.global_position = player.global_position + fwd * (4.0 + i * 1.5) + Vector3(-3.0 + i * 2.0, 1.5, 0)


var _voice: AudioStreamPlayer
## What each kill line says (tools/make_kill_lines.py recorded them), for subtitles.
const KILL_LINES := ["Back to the void.", "Be weighed.", "Balance is restored.", "Speeb sees you.", "Return to the stillness.",
	"You were judged.", "Not today.", "The scales tip.", "Silence.", "Survive that.",
	"Another trial.", "Do not whine.", "Unblinking.", "Begone, lesser one.", "Your form is undone.",
	"I am still standing.", "Judgment is swift.", "Into obscurity.", "Be still.", "The paw has spoken."]
var _last_line := -1
## The lines spoken lately, so none comes back soon.
var _recent_lines: Array[int] = []
## When Brelm last spoke over a kill (seconds, engine time), and the kills since.
var _line_at := -1000.0
var _kills_since_line := 0
## Brelm never speaks twice within this many seconds over the fallen...
const LINE_GAP := 20.0
## ...and, inside a minute, only after this many kills. A lone kill after a quiet spell is spoken over.
const LINE_EVERY := 5
const LINE_QUIET := 60.0


## Whether a kill now is one Brelm speaks over: not in the thick of every fight, and never back to back.
func kill_line_due(now: float) -> bool:
	_kills_since_line += 1
	var since := now - _line_at
	if since < LINE_GAP:
		return false
	if since < LINE_QUIET and _kills_since_line < LINE_EVERY:
		return false
	_line_at = now
	_kills_since_line = 0
	return true


## A kill: Brelm speaks over it when one is due.
func kill_spoken() -> void:
	if kill_line_due(Game.ms() / 1000.0):
		kill_line()


## Brelm speaks over each fallen form, his voice high and wavering.
func kill_line() -> void:
	if not Game.voice_lines:
		return
	if _voice == null:
		_voice = AudioStreamPlayer.new()
		_voice.volume_db = -3
		_voice.bus = "Voices"   # Brelm's own lines answer the voices slider like everyone else's
		add_child(_voice)
	var i := randi() % 20
	while i in _recent_lines:
		i = (i + 1) % 20
	_recent_lines.append(i)
	if _recent_lines.size() > 8:
		_recent_lines.pop_front()
	_last_line = i
	_voice.stream = load("res://assets/audio/kills/kill_%02d.ogg" % i)
	_voice.pitch_scale = randf_range(0.88, 1.3)
	_voice.play()
	hud.subtitle("Brelm", KILL_LINES[i])


func on_enemy_slain(e: LesserSpeeb) -> void:
	life_kill()
	kills += 1
	kill_spoken()
	Game.add_kill(e.kind)
	# The Litany: forms undone in quick succession
	streak += 1
	_streak_t = 3.5
	hud.set_streak(streak)
	if streak > Game.stats.best_streak:
		Game.stats.best_streak = streak
	for n in [5, 10, 20]:
		if streak == n:
			Game.reveal_deed("streak%d" % n)
	if streak % 5 == 0:
		sfx("choir", -14, null, 1.0 + minf(streak / 5 - 1, 3) * 0.06)
		if player.relics:
			player.relics.add_faith(0.15)
	if e.kind in ["saucer", "elite"]:
		player.shake(0.7)
	# The last form of a gathering falls slowly
	if _gathering and _wave_queue.is_empty() and alive_count() == 0 and not Net.online:
		slow_motion(0.25, 0.7)
	if player.relics:
		player.relics.add_faith(0.04 if e.kind in ["swarm", "mite"] else 0.125)
	if e.kind in ["saucer", "elite"] or randf() < 0.05:
		shared("_drop", ["milk", e.global_position, 1])
	if Game.blessed("emospeeb") and combat:
		player.health = minf(player.max_health, player.health + 8.0)
		hud.set_health(player.health / player.max_health, true)
	if e.kind == "elite":
		player.health = player.max_health
		hud.set_health(1.0, true)
		shared("_drop", ["shells", e.global_position, 12])
		hud.notify("The greater form is undone. Strength returns to Brelm.")
	elif e.kind == "saucer":
		shared("_drop", ["shells", e.global_position, 8])
		hud.notify("The saucer falls silent and is undone.")
	elif not e.kind in ["swarm", "mite"] or randf() < 0.3:
		var low: bool = player.weapon and player.weapon.low_ammo()
		if randf() < (0.7 if low else 0.35):
			shared("_drop", ["shells", e.global_position, 4])


## What a fallen form leaves is seen by the whole fellowship, and each pilgrim may take their own share of it.
func _drop(what: String, at: Vector3, n: int) -> void:
	if Net.dedicated:
		return
	if what == "milk":
		milk_pickup(at)
	else:
		_offering(at, n)


## A form held back by something in its way. The open waste lets it tear at what was built.
func on_blocked(_e: LesserSpeeb, _col: Object, _dmg: float) -> bool:
	return false


## A form undone by another pilgrim of the fellowship still counts toward the land's gatherings.
func team_kill(_e: LesserSpeeb) -> void:
	team_kills += 1


## A small offering of shells, left where a lesser form fell.
func _offering(at: Vector3, n: int) -> void:
	var space := get_world_3d().direct_space_state
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3(0, -20, 0), 1))
	var pos: Vector3 = r.position + Vector3(0, 0.35, 0) if not r.is_empty() else at
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.0
	cs.shape = sh
	a.add_child(cs)
	var brass := glow_mat(Color(0.95, 0.7, 0.3), 1.5)
	var red := mat(Color(0.55, 0.08, 0.06), 0.6, 0.0)
	for i in mini(n, 6):
		var shell := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.045
		cm.bottom_radius = 0.045
		cm.height = 0.2
		shell.mesh = cm
		shell.material_override = red
		shell.position = Vector3((i % 3 - 1) * 0.1, 0, (i / 3) * 0.1)
		var cap := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.048
		cc.bottom_radius = 0.048
		cc.height = 0.05
		cap.mesh = cc
		cap.material_override = brass
		cap.position.y = -0.09
		shell.add_child(cap)
		a.add_child(shell)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.4)
	l.light_energy = 0.8
	l.omni_range = 2.5
	a.add_child(l)
	add_child(a)
	a.global_position = pos
	var tw := a.create_tween().set_loops()
	tw.tween_property(a, "rotation:y", TAU, 3.0).from(0.0)
	a.body_entered.connect(func(b):
		if b is Player and b.weapon:
			b.weapon.add_shells(n)
			sfx("shell", -2)
			hud.notify("+%d shells" % n)
			a.queue_free())


## The Meowifestation comes in judgment before it is revealed. It is not fought: it is survived.
func survive(code: String, pos: Vector3, attack: String, dur := 35.0, ground_y := 0.0) -> void:
	var e := Emoji3D.new().setup(code, 2.4)
	e.position = pos
	e.glow = 0.35
	e.face_target = player
	e.scale = Vector3.ONE * 0.01
	add_child(e)
	var light := omni(pos, Color(1, 0.95, 0.85), 2.0, 12)
	create_tween().tween_property(e, "scale", Vector3.ONE, 2.0).set_trans(Tween.TRANS_SINE)
	sfx("bell", -4)
	fade_ambient(-20, 3.0)
	var heart := ambient("heartbeat", -12)
	checkpoint(player.global_position + Vector3(0, 0.2, 0), player.yaw)
	var name: String = Game.NAMES.get(code, "Speeb")
	hud.say("%s regards him, and the lesser forms gather. Undo every one of them. Do not try to please him. Only survive him." % name, 6.0)
	# A set number of gatherings. Clear one and the next comes; tarry, and the next comes anyway.
	var waves := clampi(roundi(dur / 11.0), 3, 6)
	var size := wave_size() + 2
	var tarry := 25.0
	combat_frozen = false
	_gathering = true
	_struck_in_judgment = false
	_wave_queue.clear()
	var wave_n := 0
	var clock := 0.0
	var rest := 1.5
	var slain0 := kills + team_kills
	var t := 0.0
	_survive_done = false
	# In a fellowship only the host gathers the forms; the others hold until the host says it is done
	var follower := Net.online and not Net.is_host()
	var atk := 2.0
	var home := pos
	while true:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		if failing:
			wave_n = 0
			clock = 0.0
			rest = 4.0
			slain0 = kills + team_kills
			atk = 3.0
			e.position = home
			continue
		t += dt
		clock += dt
		atk -= dt * enemy_time
		if follower:
			if _survive_done or not Net.online:
				break
		# Should the last forms linger out of reach too long, they are unmade
		if not follower and wave_n >= waves and _wave_queue.is_empty() and clock > 70.0 and alive_count() > 0:
			for x in enemies:
				if is_instance_valid(x) and x.is_alive():
					x.die(false)
		var cleared := _wave_queue.is_empty() and alive_count() == 0 and not follower
		if cleared:
			if wave_n >= waves:
				break
			rest -= dt
		if not follower and ((cleared and rest <= 0.0) or (wave_n > 0 and wave_n < waves and clock >= tarry)):
			if not cleared:
				hud.notify("Brelm tarried. The next gathering comes regardless.")
			wave_n += 1
			clock = 0.0
			rest = 2.5
			_begin_wave(size, wave_n >= 2)
		if not follower:
			var left := _wave_queue.size() + alive_count() + (waves - wave_n) * size
			var done_n := kills + team_kills - slain0
			var obj := "Undo the gathering before %s  ·  %d of %d" % [name, maxi(wave_n, 1), waves]
			var met := "Forms remaining: %d" % left
			var val := float(done_n) / float(maxi(1, done_n + left))
			hud.set_objective(obj)
			hud.set_meter(met, val)
			if Net.online and obj + met != _trial_sent:
				_trial_sent = obj + met
				Net.trial_state(obj, met, val, false)
		if Net.dedicated:
			continue
		var this_attack := attack
		if attack == "all":
			this_attack = ["volley", "rain", "blink", "pulse"][int(t / 6.0) % 4]
		if atk <= 0.0:
			match this_attack:
				"volley":
					atk = 1.6
					_judgment_bolt(e.global_position, player.global_position + Vector3(0, 1.2, 0), 11.0)
				"rain":
					atk = 0.9
					_falling_stone(player.global_position + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5)) * Vector3(1, 0, 1) + Vector3(0, ground_y, 0))
				"blink":
					atk = 2.8
					var a := randf() * TAU
					e.position = player.global_position + Vector3(cos(a) * 9.0, 3.0, sin(a) * 9.0)
					e.rebase()
					light.position = e.position
					sfx("glitch", -4)
					hud.set_fx("glitch", 0.6)
					get_tree().create_timer(0.25, false).timeout.connect(func(): hud.set_fx("glitch", 0.0))
					for k in [-0.25, 0.0, 0.25]:
						var target := player.global_position + Vector3(0, 1.2, 0)
						var dir := (target - e.global_position).normalized().rotated(Vector3.UP, k)
						_judgment_bolt(e.global_position, e.global_position + dir * 10.0, 12.0)
				"pulse":
					atk = 3.6
					_pulse(Vector3(home.x, ground_y, home.z))
	_gathering = false
	if Net.is_host():
		Net.trial_state("", "", 0.0, true)
	if not _struck_in_judgment:
		Game.reveal_deed("flawless")
	Game.reveal_deed("first_trial")
	hud.set_meter("", 0)
	hud.set_objective("")
	combat_frozen = true
	clear_enemies()
	create_tween().tween_property(heart, "volume_db", -60.0, 2.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(e, "scale", Vector3.ONE * 0.01, 1.5)
	tw.tween_property(light, "light_energy", 0.0, 1.5)
	await tw.finished
	e.queue_free()
	await get_tree().create_timer(1.0, false).timeout


func _judgment_bolt(from: Vector3, to: Vector3, speed: float) -> void:
	var b := LesserSpeeb.Bolt.new()
	b.level = self
	b.velocity = (to - from).normalized() * speed
	b.damage = 16.0
	add_child(b)
	b.global_position = from
	sfx("spit", -8, from)


func _falling_stone(at: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 8, 0), at + Vector3(0, -20, 0), 1))
	if r.is_empty():
		return
	var ground_pt: Vector3 = r.position
	var mark := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.35
	tm.outer_radius = 1.5
	mark.mesh = tm
	mark.material_override = glow_mat(Color(1.0, 0.2, 0.1), 2.0)
	mark.position = ground_pt + Vector3(0, 0.05, 0)
	mark.scale = Vector3(1, 0.05, 1)
	add_child(mark)
	var stone := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 1.6, 1.6)
	stone.mesh = bm
	stone.material_override = mat(Color(0.45, 0.43, 0.4), 0.9, 0.3, 0.5)
	stone.position = ground_pt + Vector3(0, 22, 0)
	stone.rotation = Vector3(randf(), randf(), randf())
	add_child(stone)
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(stone, "position", ground_pt + Vector3(0, 0.8, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		sfx("crumble", -14, ground_pt)
		var d := player.global_position - ground_pt
		if Vector2(d.x, d.z).length() < 1.7 and absf(d.y) < 2.0:
			damage_player(24.0, ground_pt)
		mark.queue_free())
	tw.tween_interval(1.0)
	tw.tween_property(stone, "scale", Vector3.ONE * 0.01, 0.6)
	tw.tween_callback(stone.queue_free)


## A ring of judgment spreading across the ground. Leap over it.
func _pulse(center: Vector3) -> void:
	sfx("bell", -14)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 64
	ring.mesh = tm
	ring.material_override = glow_mat(Color(1.0, 0.85, 0.5), 3.0)
	ring.position = center + Vector3(0, 0.3, 0)
	ring.scale = Vector3(1.0, 4.0, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var hit := [false]
	var r := 0.5
	while r < 26.0 and is_inside_tree():
		await get_tree().physics_frame
		r += get_physics_process_delta_time() * 6.5 * enemy_time
		tm.inner_radius = r - 0.22
		tm.outer_radius = r + 0.22
		var d := player.global_position - center
		var dist := Vector2(d.x, d.z).length()
		if not hit[0] and absf(dist - r) < 0.55 and player.global_position.y - center.y < 0.55 and not failing:
			hit[0] = true
			damage_player(20.0, center)
	ring.queue_free()


## The Riftwalker's gift: the lesser forms move as through deep water.
func riftwalk() -> void:
	sfx("glitch", -4)
	enemy_time = 0.3
	hud.set_fx("glitch", 0.3)
	hud.set_fx("desat", 0.5)
	await get_tree().create_timer(4.5, false).timeout
	enemy_time = 1.0
	hud.set_fx("glitch", 0.0)
	hud.set_fx("desat", 0.0)


func clear_enemies() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.die(false)
	enemies.clear()
	_wave_queue.clear()
	for b in get_children():
		if b is LesserSpeeb.Bolt:
			b.queue_free()


## The account of the trial: what was done, and how it was weighed.
func show_results(verdict: String) -> void:
	var acc := float(hits) / float(maxi(shots, 1))
	var score := 0
	score += 2 if verdict == "Balanced" else 0
	score += 1 if falls == 0 else 0
	score += 1 if acc >= 0.55 else 0
	score += 1 if Game.difficulty >= 1 else 0
	score += 1 if Game.difficulty == 2 else 0
	var grade: String = ["Dust", "Ash", "Bronze", "Silver", "Gold", "Radiant", "Unblinking"][clampi(score, 0, 6)]
	var mins := int(trial_time) / 60
	var secs := int(trial_time) % 60
	var rows := [
		["Time in the land", "%d:%02d" % [mins, secs]],
		["Lesser forms undone", str(kills)],
		["Shots that found their mark", "%d%%" % roundi(acc * 100.0) if shots > 0 else "No shot fired"],
		["Falls", str(falls)],
		["Lesser forms witnessed", str(witnessed)],
		["Judgment", verdict],
	]
	await hud.show_results("The Trial Is Weighed", rows, grade)


func slow_motion(scale: float, real_secs: float) -> void:
	Engine.time_scale = scale
	hud.set_fx("desat", 0.35)
	await get_tree().create_timer(real_secs, true, false, true).timeout
	Engine.time_scale = 1.0
	hud.set_fx("desat", 0.0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Game.set_room_ring(false)   # the next place begins out of doors


var underfoot := false   ## (R7) while set, the harm is from what the pilgrim stands in (bile, fire, steam): no dodge beats it


## Harm from what the pilgrim stands in: bile, a fire, a scalding vent. A dodge does not step out of it.
func harm_underfoot(amount: float, from: Vector3, how := "") -> void:
	underfoot = true
	damage_player(amount, from, how)
	underfoot = false


func damage_player(amount: float, from: Vector3, _how := "") -> void:
	if failing or completed or not combat or downed or _pfail or Net.dedicated:
		return
	_struck_in_judgment = true
	player.shake(0.45)
	if Game.blessed("runespeeb") and player.ward_ready:
		player.ward_ready = false
		player.ward_cd = 20.0
		sfx("bell", -10)
		hud.notify("The Oath Ward breaks, and holds.")
		return
	amount *= Game.difficulty_scale("damage")
	player.health -= amount
	_regen_wait = 7.0
	var local := player.global_transform.basis.inverse() * (from - player.global_position)
	hud.damage_from(atan2(local.x, -local.z))
	sfx("hurt", -2)
	hud.set_health(maxf(player.health, 0.0) / player.max_health, true)
	hud.hurt_flash()
	var push := player.global_position - from
	push.y = 0
	player.velocity += push.normalized() * 3.0
	if player.health <= 0.0:
		if Net.online:
			_go_down()
		else:
			fail("Brelm fell beneath the lesser forms. Survive one, you are changed. Fall, and you begin again.", "")


## A small cloud of dust where a pellet strikes stone.
func puff(pos: Vector3, normal: Vector3) -> void:
	if Game.film_ms > 0.0:
		_film_puff(pos, normal)
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.68, 0.64, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + normal * 0.05
	var tw := create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * 3.0, 0.5)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.5)
	tw.chain().tween_callback(mi.queue_free)


## The same cloud while the trailer is filmed: soft, and lit like the ground (the plain one glows in the dark).
func _film_puff(pos: Vector3, normal: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.3)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = LesserSpeeb.smoke_tex()
	m.albedo_color = Color(0.62, 0.54, 0.44, 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.metallic_specular = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + normal * 0.1
	var tw := create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * 3.2, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mi, "global_position", mi.global_position + normal * 0.25, 0.7)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.7)
	tw.chain().tween_callback(mi.queue_free)


## Fur scattering where a lesser form is undone, and motes of gold rising from it.
func burst(pos: Vector3, color: Color) -> void:
	var gold := glow_mat(Color(1.0, 0.82, 0.4), 4.0)
	for i in 10:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.04
		sm.height = 0.08
		sm.radial_segments = 6
		sm.rings = 3
		mi.mesh = sm
		mi.material_override = gold
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = pos + Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.3), randf_range(-0.4, 0.4))
		var tw := create_tween().set_parallel()
		tw.tween_property(mi, "global_position", mi.global_position + Vector3(randf_range(-0.6, 0.6), randf_range(1.2, 2.6), randf_range(-0.6, 0.6)), 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 1.4).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(mi.queue_free)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.8, 0.45)
	fl.light_energy = 3.0
	fl.omni_range = 5.0
	add_child(fl)
	fl.global_position = pos
	var ft := create_tween()
	ft.tween_property(fl, "light_energy", 0.0, 0.5)
	ft.tween_callback(fl.queue_free)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	for i in 14:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE * randf_range(0.06, 0.14)
		mi.mesh = bm
		mi.material_override = m
		add_child(mi)
		mi.global_position = pos
		var to := pos + Vector3(randf_range(-1, 1), randf_range(-0.6, 1.2), randf_range(-1, 1)) * 1.4
		var tw := create_tween().set_parallel()
		tw.tween_property(mi, "global_position", to, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.9)
		tw.chain().tween_callback(mi.queue_free)


func trial_tick(_delta: float) -> void:
	pass


func on_fall() -> void:
	fail("The ground gave way beneath him, and the gaze of Speeb did not waver.")


func reset_trial() -> void:
	pass


## The trial is failed: the land resets, and Brelm stands again where he last stood firm.
func fail(message: String, sound := "deny") -> void:
	if failing or completed:
		return
	life_kills = 0
	_lose_streaks()
	# In a fellowship a failed step sends back only the one who failed; the others walk on
	if Net.online and not _wiping:
		_personal_fail(message, sound)
		return
	failing = true
	falls += 1
	player.input_locked = true
	if sound != "":
		sfx(sound, -4)
	await hud.fade_to(1.0, 1.4)
	clear_enemies()
	_wave_queue.clear()
	_next_wave = 8.0
	hud.clear_say()
	hud.raise_text(true)
	hud.say(message, 4.5)
	await get_tree().create_timer(5.5, false).timeout
	hud.raise_text(false)
	reset_trial()
	player.place(spawn_pos, spawn_yaw)
	player.reset_max_health()
	player.weapon_reset()
	hud.set_health(1.0, combat)
	_spawn_t = 6.0
	player.input_locked = false
	failing = false
	hud.fade_to(0.0, 1.5)


## The yaw that faces from one point toward another.
func yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)


func checkpoint(pos: Vector3, yaw: float) -> void:
	spawn_pos = pos
	spawn_yaw = yaw


# ------------------------------------------------------------------ environment

func setup_env(sky_top: Color, sky_horizon: Color, ground: Color, fog_color: Color, fog_density: float, ambient := 0.6, exposure := 1.0) -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = sky_top
	sm.sky_horizon_color = sky_horizon
	sm.ground_bottom_color = ground
	sm.ground_horizon_color = sky_horizon
	sm.sun_angle_max = 8
	sm.sky_curve = 0.12
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = ambient
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = exposure
	env.fog_enabled = fog_density > 0.0
	env.fog_light_color = fog_color
	env.fog_density = fog_density
	env.fog_sky_affect = 0.6
	env.fog_aerial_perspective = 0.3
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.ssao_enabled = true
	env.ssao_intensity = 1.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func set_sky_stars(amount := 1.0) -> void:
	# A dome of distant points, for nights without moon.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	mm.mesh = q
	mm.instance_count = int(900 * amount)
	var r := RandomNumberGenerator.new()
	r.seed = 99
	for i in mm.instance_count:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(0.05, 1), r.randf_range(-1, 1)).normalized() * 700.0
		var t := Transform3D(Basis.looking_at(-d), d)
		t = t.scaled_local(Vector3.ONE * r.randf_range(0.4, 1.6))
		mm.set_instance_transform(i, t)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 0.95)
	m.disable_fog = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func add_sun(rot_deg: Vector3, color: Color, energy: float, shadows := true) -> DirectionalLight3D:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = rot_deg
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = shadows
	sun.directional_shadow_max_distance = 120
	add_child(sun)
	return sun


func omni(pos: Vector3, color: Color, energy: float, rng := 10.0, shadows := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadows
	add_child(l)
	return l


# ------------------------------------------------------------------ materials and shapes

func mat(color: Color, rough := 0.9, noise_amt := 0.35, scale := 0.25, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if noise_amt > 0.0:
		var n := FastNoiseLite.new()
		n.seed = _rng.randi()
		n.frequency = 0.02
		n.fractal_octaves = 5
		var tex := NoiseTexture2D.new()
		tex.noise = n
		tex.seamless = true
		tex.width = 256
		tex.height = 256
		var g := Gradient.new()
		g.set_color(0, Color(1 - noise_amt, 1 - noise_amt, 1 - noise_amt))
		g.set_color(1, Color(1, 1, 1))
		tex.color_ramp = g
		m.albedo_texture = tex
		var nt := NoiseTexture2D.new()
		nt.noise = n
		nt.seamless = true
		nt.as_normal_map = true
		nt.bump_strength = 6.0
		nt.width = 256
		nt.height = 256
		m.normal_enabled = true
		m.normal_texture = nt
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
	return m


func water_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.85
	m.roughness = 0.03
	return m


## A pawprint: one pad and four toes. Laid on the ground, or carved upright into a wall when upright is true.
func pawprint(pos: Vector3, yaw: float, scale: float, m: Material, upright := false) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	if upright:
		n.rotation.x = PI / 2
	add_child(n)
	var parts := [[Vector2(0, 0.1), 0.32], [Vector2(-0.3, -0.25), 0.12], [Vector2(-0.11, -0.38), 0.12], [Vector2(0.11, -0.38), 0.12], [Vector2(0.3, -0.25), 0.12]]
	for p in parts:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = p[1] * scale
		cm.bottom_radius = p[1] * scale
		cm.height = 0.02
		cm.radial_segments = 20
		mi.mesh = cm
		mi.material_override = m
		mi.position = Vector3(p[0].x * scale, 0.012, p[0].y * scale)
		if p[1] > 0.2:
			mi.scale = Vector3(1.1, 1, 0.8)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n


func glow_mat(color: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _body(mi: MeshInstance3D, shape: Shape3D, collide: bool) -> MeshInstance3D:
	add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func box(pos: Vector3, size: Vector3, m: Material, collide := true, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	var s := BoxShape3D.new()
	s.size = size
	return _body(mi, s, collide)


func cyl(pos: Vector3, radius: float, height: float, m: Material, collide := true, top := -1.0, sides := 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius if top < 0 else top
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	var s: Shape3D
	if top >= 0.0 and absf(top - radius) > 0.01:
		s = cm.create_convex_shape()
	else:
		s = CylinderShape3D.new()
		s.radius = radius
		s.height = height
	return _body(mi, s, collide)


func sphere(pos: Vector3, radius: float, m: Material, collide := false, squash := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0 * squash
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	var s := SphereShape3D.new()
	s.radius = radius * squash
	return _body(mi, s, collide)


func ground(size: float, m: Material, y := 0.0) -> MeshInstance3D:
	return box(Vector3(0, y - 0.5, 0), Vector3(size, 1, size), m)


func label3d(text: String, pos: Vector3, size := 0.5, color := Color(0.9, 0.88, 0.8), yaw := 0.0, billboard := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/Marcellus-Regular.ttf")
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation.y = yaw
	l.shaded = false
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	add_child(l)
	return l


## A hooded figure, kneeling or standing: the strangers, clerics and kings of the Book.
func figure(pos: Vector3, yaw: float, robe: Color, kneel := false) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	var m := mat(robe, 1.0, 0.2, 0.6)
	var h := 0.9 if kneel else 1.5
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.18
	cm.bottom_radius = 0.45
	cm.height = h
	body.mesh = cm
	body.material_override = m
	body.position.y = h * 0.5
	n.add_child(body)
	var hood := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.5
	hood.mesh = sm
	hood.material_override = m
	hood.position = Vector3(0, h + 0.15, 0.03)
	n.add_child(hood)
	var face := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.15
	fm.height = 0.3
	face.mesh = fm
	face.material_override = mat(Color(0.02, 0.02, 0.02), 1.0, 0.0)
	face.position = Vector3(0, h + 0.12, 0.12)
	n.add_child(face)
	if kneel:
		n.rotation.x = 0.0
		body.rotation_degrees.x = 12
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = h + 0.4
	cs.shape = cap
	cs.position.y = (h + 0.4) * 0.5
	sb.add_child(cs)
	n.add_child(sb)
	n.set_meta("body", sb)
	return n


## A person, dressed (Figure), in the place of the old robed shape: a look (Figure.OPTIONS), standing or knelt
## (sat back on the heels: Figure.sit). Same body and "body" meta as figure(), and the Figure as "fig".
func person(pos: Vector3, yaw: float, look: Dictionary, kneel := false) -> Node3D:
	var n := figure(pos, yaw, Color.WHITE)
	for c in n.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	var f := Figure.new().setup(look)
	f.arms_forward = false
	if kneel:
		f.sit = 1.0
		f.position.y = -Figure.SIT_DROP
	n.add_child(f)
	n.set_meta("fig", f)
	return n


## A Silent Cleric's look: hooded, in a pilgrim's robe of bone, clean-shaven (seed: which of them).
static func cleric_look(seed: int) -> Dictionary:
	var l := Figure.seeded(seed, 6)
	l.head = 1
	l.coat = 0
	l.face = 0
	l.pack = 0
	l.trinket = 2
	return l


# ------------------------------------------------------------------ interaction

## A shared interaction is taken by the whole fellowship, in the order the host receives it.
## Personal ones (a leaf, a relic, a lesser form witnessed) belong to the one who reaches for them.
func make_interactable(obj: CollisionObject3D, prompt: String, cb: Callable, hold := 0.0, shared := true) -> void:
	obj.set_meta("prompt", prompt)
	obj.set_meta("hold", hold)
	if Net.online and shared:
		var id := _net_events.size()
		_net_events.append({"cb": cb, "obj": obj, "trigger": false})
		obj.set_meta("on_interact", func(): Net.event(id))
	else:
		obj.set_meta("on_interact", cb)


func personal_interactable(obj: CollisionObject3D, prompt: String, cb: Callable, hold := 0.0) -> void:
	make_interactable(obj, prompt, cb, hold, false)


func interact_area(pos: Vector3, radius: float, prompt: String, cb: Callable, hold := 0.0, shared := true) -> Area3D:
	var a := Area3D.new()
	a.position = pos
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = radius
	cs.shape = s
	a.add_child(cs)
	add_child(a)
	make_interactable(a, prompt, cb, hold, shared)
	return a


func trigger_area(pos: Vector3, size: Vector3, cb: Callable, once := true, shared := true) -> Area3D:
	var a := Area3D.new()
	a.position = pos
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	a.add_child(cs)
	add_child(a)
	var fired := [false]
	if Net.online and shared:
		# Whoever crosses first carries the whole fellowship with them
		var id := _net_events.size()
		var ev := {"cb": cb, "obj": a, "trigger": true, "once": once, "fired": fired}
		_net_events.append(ev)
		a.body_entered.connect(func(b):
			if b is Player and not (once and fired[0]):
				Net.event(id))
		return a
	a.body_entered.connect(func(b):
		if b is Player and not (once and fired[0]):
			fired[0] = true
			cb.call())
	return a


## A lesser form of Speeb, hidden in the land, waiting to be recorded in the Book of Emojis.
func lesser(code: String, pos: Vector3, size := 1.4) -> Emoji3D:
	if not Game.lesser.has(code):
		return null
	pos.y += 0.35
	var e := Emoji3D.new().setup(code, size)
	e.position = pos
	e.bob = 0.08
	e.glow = 0.3
	add_child(e)
	_shrines.append(e)
	# A golden halo marks the forms that are to be witnessed, not fought
	var halo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.26 * size
	tm.outer_radius = 0.31 * size
	halo.mesh = tm
	halo.material_override = glow_mat(Color(1.0, 0.8, 0.35), 4.0)
	halo.position = pos + Vector3(0, size * 0.72, 0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	var l := omni(pos + Vector3(0, size * 0.5, 0.4), Color(1.0, 0.85, 0.55), 1.2, 4.5)
	var info: Dictionary = Game.lesser[code]
	var seen := Game.found.has(code)
	var a := interact_area(pos, size * 0.55, "Witness :%s:" % code if not seen else "%s (recorded)" % info.name, func(): pass, 0.0, false)
	if seen:
		a.set_meta("recorded", true)
	personal_interactable(a, a.get_meta("prompt"), func():
		var fresh := Game.find_emoji(code)
		if not a.has_meta("recorded"):
			a.set_meta("recorded", true)
			witnessed += 1
		hud.notify("%s\n%s" % [info.name, info.decree] if fresh else info.name)
		sfx("bell", -18 if fresh else -26)
		a.set_meta("prompt", "%s (recorded)" % info.name))
	lesser_codes.append(code)
	return e


# ------------------------------------------------------------------ the other hermit

func _haunted() -> bool:
	return combat and Game.level_index >= 1 and Game.level_index <= 9 and not failing and not _gathering and not player.input_locked


func _velm_tick(delta: float) -> void:
	if velm == null:
		velm = Velm.new()
		velm.visible = false
		add_child(velm)
	# Footsteps behind him when he stands still, which stop when he turns
	if player.cur_speed < 0.2:
		_still_t += delta
	else:
		_still_t = 0.0
	_steps_t -= delta
	if _steps_t <= 0.0 and _still_t > 1.5:
		_steps_t = randf_range(30.0, 55.0)
		var behind := player.global_position + player.global_transform.basis.z * 4.0
		for i in 3:
			get_tree().create_timer(i * 0.55, false).timeout.connect(func(): sfx("step", 2, behind - player.global_transform.basis.z * (i * 0.5), 0.8))
	if velm_scripted:
		return
	if velm.visible:
		_velm_shown += delta
		velm.rotation.y = yaw_to(velm.global_position, player.global_position) + PI
		var to := velm.global_position + Vector3(0, 1.6, 0) - player.cam.global_position
		var fwd := -player.cam.global_transform.basis.z
		if fwd.dot(to.normalized()) > 0.985:
			_velm_looked += delta
		if _velm_looked > 0.5 or to.length() < 12.0 or _velm_shown > 14.0:
			velm.vanish()
			sfx("ripple", -14, null, 0.6)
			if not Game.stats.has("velm_seen"):
				Game.stats["velm_seen"] = 1
				hud.say("A hooded figure stood in the distance, watching. When he looked again, there was no one.", 6.0)
		return
	_velm_t -= delta
	if _velm_t > 0.0:
		return
	_velm_t = randf_range(40.0, 80.0)
	var at = _velm_spot()
	if at == null:
		return
	velm.global_position = at
	velm.rotation.y = yaw_to(at, player.global_position) + PI
	_velm_shown = 0.0
	_velm_looked = 0.0
	velm.appear(2.0)


## Somewhere in sight but far off, on firm ground.
func _velm_spot():
	var space := get_world_3d().direct_space_state
	var fwd := -player.global_transform.basis.z
	fwd.y = 0
	for attempt in 24:
		var a := atan2(fwd.x, fwd.z) + randf_range(-1.0, 1.0)
		var d := randf_range(18.0, 30.0)
		var p := player.global_position + Vector3(sin(a) * d, 4.0, cos(a) * d)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -12, 0), 1))
		if hit.is_empty() or hit.normal.y < 0.7:
			continue
		var head: Vector3 = hit.position + Vector3(0, 1.8, 0)
		var los := PhysicsRayQueryParameters3D.create(player.cam.global_position, head, 1)
		los.exclude = [player.get_rid()]
		if not space.intersect_ray(los).is_empty():
			continue
		return hit.position
	return null


# ------------------------------------------------------------------ the unblinking eye

func _eye_tick(delta: float) -> void:
	if eye_watching or combat_frozen or (Net.online and not Net.is_host()):
		return
	_eye_t -= delta
	if _eye_t <= 0.0:
		_eye_t = randf_range(110.0, 170.0)
		if Net.online:
			Net.eye()
		else:
			_unblinking_eye()


## The world stops. An eye opens in the sky. Brelm must not move until it has finished judging.
func _unblinking_eye() -> void:
	if eye_watching:
		return
	eye_watching = true
	eye_seen_by_any = false
	_eye_verdict = -1
	var was_frozen := combat_frozen
	combat_frozen = true
	var eye := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(90, 90)
	eye.mesh = qm
	var em := ShaderMaterial.new()
	em.shader = preload("res://scripts/eye.gdshader")
	eye.material_override = em
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(eye)
	var fwd := -player.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	eye.global_position = player.global_position + fwd * 140.0 + Vector3(0, 55.0, 0)
	eye.look_at(player.global_position + Vector3(0, 1.6, 0), Vector3.UP)
	eye.rotate_object_local(Vector3.UP, PI)
	for p in _ambient:
		create_tween().tween_property(p, "volume_db", p.volume_db - 30.0, 1.0)
	var saved_db: Array = _ambient.map(func(p): return p.volume_db)
	sfx("deny", -2, null, 0.6)
	var heart := ambient("heartbeat", -6)
	hud.set_fx("desat", 0.7)
	hud.set_fx("vignette", 0.7)
	hud.say("The world stopped. Far above, something opened.\nBe still.", 4.0)
	var tw := create_tween()
	tw.tween_method(func(v): em.set_shader_parameter("open", v), 0.0, 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	await tw.finished
	var seen := false
	var t := 0.0
	var start := player.global_position
	while t < 5.0:
		await get_tree().physics_frame
		if failing or completed or not is_instance_valid(eye):
			break
		t += get_physics_process_delta_time()
		em.set_shader_parameter("pupil", 0.18 + sin(t * 0.8) * 0.03)
		if not Net.dedicated and not downed and (player.cur_speed > 0.6 or player.global_position.distance_to(start) > 0.8 or Input.is_action_pressed("fire") or Input.is_action_just_pressed("jump")):
			seen = true
			break
		if eye_seen_by_any or _eye_verdict >= 0:
			break
	# In a fellowship, one who moves is seen for all
	if Net.online:
		if Net.is_host():
			var w := 0.0
			while w < 0.4 and not seen:
				await get_tree().physics_frame
				w += get_physics_process_delta_time()
				seen = seen or eye_seen_by_any
			seen = seen or eye_seen_by_any
			Net.eye_result(seen)
		else:
			if seen:
				Net.eye_seen()
			var w := 0.0
			while _eye_verdict < 0 and w < 4.0 and Net.online:
				await get_tree().physics_frame
				w += get_physics_process_delta_time()
			if _eye_verdict >= 0:
				seen = _eye_verdict == 1
	var tw2 := create_tween()
	tw2.tween_method(func(v): em.set_shader_parameter("open", v), 1.0, 0.0, 0.35 if not seen else 0.9)
	await tw2.finished
	eye.queue_free()
	heart.queue_free()
	_ambient.erase(heart)
	for i in _ambient.size():
		create_tween().tween_property(_ambient[i], "volume_db", saved_db[i] + 30.0, 2.0)
	hud.set_fx("desat", 0.0)
	hud.set_fx("vignette", 0.0)
	if not _gathering:
		combat_frozen = was_frozen
	eye_watching = false
	if failing or completed or _gathering:
		return
	if seen:
		sfx("roar", -6, null, 0.6)
		hud.set_fx("dark", 0.5)
		create_tween().tween_method(func(v): hud.set_fx("dark", v), 0.5, 0.0, 3.0)
		hud.say("Speeb saw. And the lesser forms were loosed upon him.", 5.0)
		_begin_wave(wave_size() + 2, true)
		_next_wave = wave_timeout
	else:
		sfx("bell", -8)
		hud.say("Speeb blinked. Nothing was asked of him, and he had given nothing.", 5.0)
		if player.relics:
			player.relics.add_faith(0.35)
		Game.reveal_deed("stillness")


# ------------------------------------------------------------------ the margins

const Story := preload("res://scripts/story.gd")


func _key() -> String:
	return Game.LEVELS[Game.level_index]


## A free, floored spot at roughly the given distance from where Brelm begins.
func _find_spot(rmin: float, rmax: float, seed_i: int) -> Variant:
	var space := get_world_3d().direct_space_state
	var r := RandomNumberGenerator.new()
	r.seed = 977 + seed_i
	for attempt in 60:
		var a := r.randf() * TAU
		var d := r.randf_range(rmin, rmax) * (1.0 - attempt / 90.0)
		var p := spawn_pos + Vector3(cos(a) * d, 2.5, sin(a) * d)
		var ray := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -6, 0), 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or absf(hit.position.y - spawn_pos.y) > 2.5 or hit.normal.y < 0.8:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.8
		q.shape = sh
		q.transform = Transform3D(Basis(), hit.position + Vector3(0, 1.1, 0))
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var los := PhysicsRayQueryParameters3D.create(spawn_pos + Vector3(0, 1.2, 0), hit.position + Vector3(0, 1.0, 0), 1)
		if not space.intersect_ray(los).is_empty() and seed_i == 0:
			continue
		return hit.position
	return null


func _place_story() -> void:
	var k := _key()
	if not (Story.SHADES.has(k) or Story.LEAVES.has(k)):
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if Story.SHADES.has(k):
		var at = _find_spot(3.5, 6.0, 0)
		if at != null:
			_shade(k, at)
	if Story.LEAVES.has(k) and not Game.leaves.has(k):
		var at = _find_spot(9.0, 18.0, 1)
		if at != null:
			_leaf(k, at)


## A wayfarer's shade: pale, hooded, and willing to speak to one who stops.
func _shade(k: String, at: Vector3) -> void:
	var d: Dictionary = Story.SHADES[k]
	# A person, as they were, gone pale and see-through: hooded like the clerics they walked among
	var f := person(at, yaw_to(at, spawn_pos), cleric_look(k.hash()))
	for c in f.find_children("*", "MeshInstance3D", true, false):
		if not c.material_override is StandardMaterial3D:
			continue
		var m: StandardMaterial3D = c.material_override.duplicate()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.55
		m.emission_enabled = true
		m.emission = Color(0.35, 0.4, 0.5)
		m.emission_energy_multiplier = 0.4
		c.material_override = m
	omni(at + Vector3(0, 2.2, 0.4), Color(0.7, 0.78, 0.95), 0.8, 5.0)
	var body: StaticBody3D = f.get_meta("body")
	# A shade does not bar the way; only the gaze finds it
	body.collision_layer = 16
	var line := [0]
	var speaking := [false]
	personal_interactable(body, "Hear %s" % d.name.to_lower(), func():
		if speaking[0]:
			return
		speaking[0] = true
		var lines: Array = d.lines
		hud.say("%s:\n\"%s\"" % [d.name, lines[line[0]]], 7.0)
		sfx("bell", -24)
		line[0] += 1
		if line[0] >= lines.size():
			line[0] = 0
			Game.shades_heard[k] = true
			Game.save()
			if Game.shades_heard.size() >= Story.SHADES.size():
				Game.reveal_deed("shades")
		await get_tree().create_timer(1.5, false).timeout
		speaking[0] = false)


## A Leaf of the Hermit's journal, fallen where he once stood.
func _leaf(k: String, at: Vector3) -> void:
	var n := Node3D.new()
	n.position = at + Vector3(0, 1.0, 0)
	add_child(n)
	var page := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.32, 0.42, 0.01)
	page.mesh = bm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.88, 0.82, 0.66)
	pm.emission_enabled = true
	pm.emission = Color(1.0, 0.85, 0.55)
	pm.emission_energy_multiplier = 0.5
	page.material_override = pm
	page.rotation.z = 0.15
	n.add_child(page)
	for i in 4:
		var ink := MeshInstance3D.new()
		var im := BoxMesh.new()
		im.size = Vector3(0.22 - (0.06 if i == 3 else 0.0), 0.012, 0.012)
		ink.mesh = im
		ink.material_override = mat(Color(0.15, 0.1, 0.08), 1.0, 0.0)
		ink.position = Vector3(0, 0.12 - i * 0.07, 0.006)
		page.add_child(ink)
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "rotation:y", TAU, 9.0).from(0.0)
	var bob := n.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(n, "position:y", n.position.y + 0.15, 1.8)
	bob.tween_property(n, "position:y", n.position.y, 1.8)
	var l := omni(at + Vector3(0, 1.4, 0), Color(1.0, 0.85, 0.55), 1.0, 4.0)
	var a := interact_area(at + Vector3(0, 1.0, 0), 0.7, "Read the leaf", func(): pass, 0.0, false)
	var d: Array = Story.LEAVES[k]
	personal_interactable(a, "Read the leaf", func():
		Game.leaves[k] = true
		Game.save()
		sfx("carve", -8)
		hud.notify("%s of the Hermit's journal\n(%d of %d gathered)" % [d[0], Game.leaves.size(), Story.LEAVES.size()])
		hud.say("\"%s\"" % d[1], 11.0)
		if Game.leaves.size() >= Story.LEAVES.size():
			Game.reveal_deed("leaves")
		n.queue_free()
		l.queue_free()
		a.queue_free())


# ------------------------------------------------------------------ relics

## A ring of old iron that the Claw of Ascent can hold. Brelm is drawn to the landing beneath it.
func anchor(pos: Vector3, landing: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.55
	ring.mesh = tm
	ring.material_override = mat(Color(0.35, 0.3, 0.26), 0.5, 0.2, 0.25, 0.8)
	ring.rotation.x = PI / 2
	n.add_child(ring)
	var glow := MeshInstance3D.new()
	var gm := TorusMesh.new()
	gm.inner_radius = 0.56
	gm.outer_radius = 0.6
	glow.mesh = gm
	glow.material_override = glow_mat(Color(1.0, 0.85, 0.5), 2.0)
	glow.rotation.x = PI / 2
	n.add_child(glow)
	omni(pos, Color(1.0, 0.85, 0.55), 1.0, 5.0)
	n.set_meta("landing", landing)
	anchors.append(n)
	return n


## Hides a thing from the eye; the censer's smoke shows it for a while.
func veil(node: Node3D) -> void:
	node.visible = false
	_veiled.append({"node": node, "t": 0.0})


func cense(at: Vector3, reach: float) -> void:
	for v in _veiled:
		if is_instance_valid(v.node) and v.node.global_position.distance_to(at) < reach:
			if v.t <= 0.0:
				v.node.visible = true
			v.t = 7.0


## A relic set upon the road, glowing, to be taken up once.
func relic_pickup(id: String, pos: Vector3) -> void:
	if Game.relics.has(id):
		return
	var maker := Relics.new()
	var model: Node3D = maker.call("_build_" + id)
	maker.free()
	model.position = pos
	model.scale = Vector3.ONE * 4.0
	add_child(model)
	var tw := model.create_tween().set_loops()
	tw.tween_property(model, "rotation:y", TAU, 6.0).from(0.0)
	var halo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.48
	halo.mesh = tm
	halo.material_override = glow_mat(Color(1.0, 0.8, 0.35), 3.0)
	halo.position = pos + Vector3(0, 1.3, 0)
	add_child(halo)
	var l := omni(pos + Vector3(0, 0.8, 0.5), Color(1.0, 0.85, 0.55), 1.6, 6.0)
	var a := interact_area(pos + Vector3(0, 0.4, 0), 0.9, "Take up the %s" % Game.RELIC_NAMES[id], func(): pass, 0.0, false)
	personal_interactable(a, a.get_meta("prompt"), func():
		Game.gain_relic(id)
		sfx("relic", -2)
		hud.notify("%s  [%d]\n%s" % [Game.RELIC_NAMES[id], Game.RELICS.find(id) + 1, Game.RELIC_TEXT[id]])
		model.queue_free()
		halo.queue_free()
		l.queue_free()
		a.queue_free()
		player.relics.select(Game.RELICS.find(id)))


## A bowl of milk left as an offering. Brelm may carry three.
func milk_pickup(at: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3(0, -20, 0), 1))
	var pos: Vector3 = r.position + Vector3(0, 0.3, 0) if not r.is_empty() else at
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.0
	cs.shape = sh
	a.add_child(cs)
	var maker := Relics.new()
	var model: Node3D = maker._build_milk()
	maker.free()
	model.position = Vector3.ZERO
	model.scale = Vector3.ONE * 3.0
	a.add_child(model)
	var l := OmniLight3D.new()
	l.light_color = Color(0.95, 0.95, 1.0)
	l.light_energy = 0.9
	l.omni_range = 2.5
	a.add_child(l)
	add_child(a)
	a.global_position = pos
	a.body_entered.connect(func(b):
		if b is Player and Game.milk < Game.MILK_MAX:
			Game.milk += 1
			Game.save()
			sfx("relic", -10)
			hud.notify("A bowl of milk  (%d)  [6]" % Game.milk)
			if b.relics:
				b.relics.refresh()
			a.queue_free())


# ------------------------------------------------------------------ sound

## A small light carried at Brelm's side, for the dark places.
func lantern(energy := 1.2, color := Color(1.0, 0.8, 0.55)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 9
	l.shadow_enabled = true
	l.position = Vector3(0.3, -0.25, -0.2)
	player.head.add_child(l)
	return l


## A carved rune of thin glowing strokes, upon a face pointing along +Z of the given basis.
func rune(pos: Vector3, yaw: float, scale: float, m: Material) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	var strokes := 2 + _rng.randi() % 3
	for i in strokes:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07 * scale, _rng.randf_range(0.5, 1.0) * scale, 0.04)
		mi.mesh = bm
		mi.material_override = m
		mi.position = Vector3(_rng.randf_range(-0.3, 0.3) * scale, _rng.randf_range(-0.2, 0.2) * scale, 0)
		mi.rotation.z = [0.0, 0.0, 0.6, -0.6, PI / 2][_rng.randi() % 5]
		n.add_child(mi)
	return n


func ambient(name: String, vol_db := -6.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s = load("res://assets/audio/%s.ogg" % name).duplicate()   # a looping copy: the loaded file is shared with one-shots
	s.loop = true
	p.stream = s
	p.bus = "World"
	p.volume_db = vol_db
	p.autoplay = true
	add_child(p)
	_ambient.append(p)
	return p


static var _takes := {}   ## each sound's recorded takes: name -> [streams]

## The mix: each sound's own correction on top of where it is played, so the recordings sit together
## (measured 2026-11-23 by the loudest 300 ms of each file). Guns go from the softest round to the
## heaviest; a far shot is a little under the near one, so it doesn't jump louder as it passes 35 m;
## creatures sit just under your own gun; the quiet ones that went unheard come up.
const MIX := {
	# each gun's own shot is set by its round (Arms.SHOT_DB); its far take sits by the near one
	"sniper_far": 3.0, "revolver_far": 3.0, "pistol45_far": -2.0, "minigun_far": 3.0, "rifle_far": 3.0,
	"pistol_far": -3.9, "smg_far": -6.5, "autoshotgun_far": -2.0, "shotgun_far": -1.0, "mg_far": 1.5, "pistol9_far": 0.0,
	"growl_0": -3.0, "growl_1": -3.0, "growl_2": -3.0, "shriek_0": -3.0, "shriek_1": -3.0, "shriek_2": -3.0, "shriek_3": -3.0,
	"roar": -3.0, "screech": -3.0, "great_roar": -2.0, "critter_1": -5.0, "critter_2": -5.0,
	"fall": -6.0, "hurt": -2.0, "beam": -4.0,
}


## The takes of a sound: name_1, name_2 ... if there are several, else the one file.
static func takes_of(name: String, family := true) -> Array:
	if _takes.has(name):
		return _takes[name]
	var out: Array = _own_takes(name)
	if out.is_empty() and family:
		# A family name ("growl", "shriek", "critter") plays any of its members (growl_0, growl_1 ...), each with
		# its own takes. Without this a cry asked for by family (the foes' last cries) was never heard.
		for j in 6:
			out.append_array(takes_of("%s_%d" % [name, j], false))
	_takes[name] = out
	return out


static func _own_takes(name: String) -> Array:
	var out: Array = []
	var i := 1
	while ResourceLoader.exists("res://assets/audio/%s_%d.ogg" % [name, i]):
		out.append(_snd("res://assets/audio/%s_%d.ogg" % [name, i]))
		i += 1
	if out.is_empty():
		var path := "res://assets/audio/%s.wav" % name
		if not ResourceLoader.exists(path):
			path = "res://assets/audio/%s.ogg" % name
		if ResourceLoader.exists(path):
			out.append(_snd(path))
	return out


## A sound file: taken from the background read when it was read ahead (prefetch_sounds), else read now.
static func _snd(path: String) -> Resource:
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		var r = ResourceLoader.load_threaded_get(path)
		if r != null:
			return r
	return load(path)


## Every sound read on background threads once the world stands (some 40 MB, kept packed as they are on disk):
## the first growl, bite or shot of each kind was read from disk on the frame it was heard, and in a raid the
## first of each cost a frame (0.44).
static func prefetch_sounds() -> void:
	var d := DirAccess.open("res://assets/audio")
	if d == null:
		return
	for f in d.get_files():
		f = f.trim_suffix(".import").trim_suffix(".remap")
		if not (f.ends_with(".ogg") or f.ends_with(".wav")):
			continue
		var path := "res://assets/audio/" + f
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(path)


var hush := false   ## while true no sound is made (the shader warm-up under the opening fade)


func sfx(name: String, vol_db := 0.0, pos = null, pitch := 1.0) -> void:
	if hush:
		return
	if WPerf.on:
		var t0 := Time.get_ticks_usec()
		_sfx(name, vol_db, pos, pitch)
		WPerf.add("sfx", Time.get_ticks_usec() - t0)
		return
	_sfx(name, vol_db, pos, pitch)


func _sfx(name: String, vol_db: float, pos, pitch: float) -> void:
	vol_db += float(MIX.get(name, 0.0))
	# Heard from far off, a shot has its own recording: the crack gone, the roll of it left
	if pos != null and get_viewport().get_camera_3d() and get_viewport().get_camera_3d().global_position.distance_to(pos) > 45.0 \
			and not takes_of(name + "_far").is_empty():
		name += "_far"
		vol_db += float(MIX.get(name, 0.0))
	var all := takes_of(name)
	if all.is_empty():
		return
	var s = all[randi() % all.size()]
	if s is AudioStreamOggVorbis and s.loop:
		# A one-shot never loops, even if something set the shared file looping (a drone that never ended)
		s = s.duplicate()
		s.loop = false
	if all.size() > 1:
		pitch *= randf_range(0.97, 1.03)
		vol_db += randf_range(-1.0, 0.5)
	var bus := Game.bus_of(name)
	if pos == null:
		if bus == "Guns" and _carry(name) > 0.0 and room:
			vol_db += ROOM_DB   # one's own shot in a room: the walls throw it straight back
		var p := _ear_free()
		p.stream = s
		p.bus = bus
		p.volume_db = vol_db
		p.pitch_scale = pitch
		p.play()
	else:
		# How far it reaches: past its reach it is not heard at all, and it fades out over the last stretch
		var reach := _reach(name)
		var cam := get_viewport().get_camera_3d()
		var off: float = cam.global_position.distance_to(pos) if cam else 0.0
		# A shot through a wall: fired indoors and heard outside, or the other way, the walls take some 15 dB
		# and nearly all of the crack, leaving a dull thud that does not carry half as far
		var walled := false
		if cam and _carry(name) > 0.0 and _carry(name) < 60.0 and enclosed(pos) != enclosed(cam.global_position):
			walled = true
			vol_db -= WALL_DB
			reach *= 0.5
		# The Dead Forest swallows a shot (WLands.hush_at): it carries as far for the ear as for the foes that hear
		# it (Wasteland.noise), about 6 dB down deep in the trees
		var lands_n = get("lands")
		if cam and lands_n != null and _carry(name) > 0.0 and _carry(name) < 60.0:
			var hk: float = minf(lands_n.hush_at(pos), lands_n.hush_at(cam.global_position))
			if hk < 0.999:
				vol_db += 20.0 * log(hk) / log(10.0)
				reach *= hk
		if off >= reach.y:
			return
		vol_db -= 30.0 * smoothstep(reach.x, reach.y, off)
		# Starting a sound costs about half a millisecond (its Ogg playback is set up each time): a pack's cries,
		# bites and steps all on one frame were a stall. A few begin each frame; past them only the near and loud
		# do (0.44)
		var fr := Engine.get_process_frames()
		if fr != _starts_frame:
			_starts_frame = fr
			_starts = 0
		_starts += 1
		if _starts > STARTS_A_FRAME and (off > 12.0 or vol_db < -8.0) and _carry(name) <= 0.0:
			return
		# No more than MAX_VOICES at once: a new sound takes the place of the faintest, or is not heard
		var loud := _heard_db(vol_db, pos)
		_voices = _voices.filter(func(v): return is_instance_valid(v) and v.playing)
		if _voices.size() >= MAX_VOICES:
			var qi := -1
			var qd := INF
			for i in _voices.size():
				var d := _heard_db(_voices[i].volume_db, _voices[i].global_position)
				if d < qd:
					qd = d
					qi = i
			if qi < 0 or qd >= loud:
				return
			_voices[qi].stop()
			_voices.remove_at(qi)
		var p := _voice_free()
		p.stream = s if _carry(name) > 0.0 else Pcm.of(s)
		p.bus = bus
		p.volume_db = vol_db
		p.position = pos
		p.pitch_scale = pitch
		p.unit_size = 8
		p.max_distance = reach.y
		p.max_db = 3.0
		p.attenuation_filter_cutoff_hz = 5000.0
		p.attenuation_filter_db = -24.0
		var far := _carry(name)
		if far > 0.0:
			# Shots, blasts and aircraft carry a long way: heard across the waste, muffled by the distance
			p.unit_size = far
			# a shot close by may be as hot as it was played, and no hotter: so a heavy round stays louder than a light one
			p.max_db = vol_db + 2.0 if far < 60.0 else 8.0
			p.attenuation_filter_cutoff_hz = 700.0 if walled else 3500.0
			# the air takes the highs, not the whole shot: a far take already has no crack (Godot's default, -24 dB
			# at the far edge, sank a shot a couple of hundred metres off into silence)
			p.attenuation_filter_db = -10.0
		p.play()
		_voices.append(p)


## The players the world's sounds are played by, used over and over. (Each sound had one of its own, made and freed
## with it: a raid makes some seventy sounds a second, and each coming and going had the engine sort all that is
## stepped. In the test of forty foes, 27 December, it was near a third of the frame.)
var _players: Array[AudioStreamPlayer3D] = []
var _flat_players: Array[AudioStreamPlayer] = []   ## and those with no place in the world: one's own
var _players_at: Node3D

func _sounds_at() -> Node3D:
	if _players_at == null:
		_players_at = Node3D.new()
		_players_at.name = "Sounds"
		add_child(_players_at)
	return _players_at


func _ear_free() -> AudioStreamPlayer:
	for p in _flat_players:
		if not p.playing:
			return p
	var p := AudioStreamPlayer.new()
	_sounds_at().add_child(p)
	_flat_players.append(p)
	return p


func _voice_free() -> AudioStreamPlayer3D:
	for p in _players:
		if not p.playing:
			return p
	var p := AudioStreamPlayer3D.new()
	p.area_mask = 0   # (no area here changes a sound: it need not look for one each step)
	_sounds_at().add_child(p)
	_players.append(p)
	return p


## Where a sound played in the world starts to fade (x) and where it is gone (y), in metres from the
## listener. Shots fade by distance as real ones do and are cut off only far out (up to a kilometre); blasts and
## aircraft go further; roars and bells a fair way; every small sound stays near where it was made.
static func _reach(name: String) -> Vector2:
	var c := _carry(name)
	if c >= 60.0:
		return Vector2(200.0, 400.0)
	if name.begins_with("supp_rifle"):
		return Vector2(60.0, 140.0)   # suppressed, a rifle's bullet still cracks past: heard a fair way off
	if name.begins_with("supp"):
		return Vector2(20.0, 50.0)    # a suppressed pistol, SMG or shotgun: a loud slap close by, soon lost
	if c > 0.0:
		# a shot carries by its round: a pistol's or SMG's crack the least, a rifle's further, the Mosin's furthest
		# (0.39) A real shot is heard a mile off in still air, falling only by distance (6 dB each time it doubles):
		# so a far shot now just grows fainter and duller, and is cut off only far out (docs/gunshot_acoustics.md)
		for g in ["pistol", "smg"]:
			if name.begins_with(g):
				return Vector2(300.0, 700.0)
		for g in ["rifle", "mg", "minigun"]:
			if name.begins_with(g):
				return Vector2(450.0, 1000.0)
		if name.begins_with("sniper"):
			return Vector2(550.0, 1200.0)
		return Vector2(400.0, 900.0)   # shotguns, the revolver, the rocket
	for n in ["great_roar", "horror", "roar", "bell", "unseen_scream", "crumble", "fall_heavy", "kulshedra_roar", "kulshedra_death",
			"wyrm_", "lampeater_", "draugr_moan", "draugr_death", "land_crack", "land_vent", "land_rockfall", "sergeant_call"]:
		if name.begins_with(n):
			return Vector2(60.0, 130.0)
	if name.begins_with("land_dunesong"):
		return Vector2(140.0, 300.0)   # a booming dune is heard far over the sand (WLands)
	if name.begins_with("land_saltcrack"):
		return Vector2(120.0, 260.0)   # nothing stands in the way on the Salt Flats (WLands)
	if name.begins_with("land_icegroan") or name.begins_with("land_geyser"):
		return Vector2(140.0, 300.0)   # the Frostmark's glacier and geysers, heard across the lava (WLands)
	if name.begins_with("land_bell"):
		return Vector2(220.0, 460.0)   # a bell post rung by the wind, heard far over the Pale Steppe's grass
	if name.begins_with("land_canyonfall"):
		return Vector2(60.0, 140.0)    # the Reach's canyon walls throw it on
	if name.begins_with("step_"):
		return Vector2(15.0, 35.0)   # a cat's paws (the only placed "step_" sound): heard near, not across the dunes
	return Vector2(30.0, 65.0)


## How far a sound carries (its unit size, in metres), for the loud ones; 0 for the rest.
static func _carry(name: String) -> float:
	for a in ["flyby", "brrt", "rotor", "jet", "boom", "bomb", "gunship"]:
		if name.begins_with(a):
			return 60.0
	for g in ["shotgun", "autoshotgun", "smg", "mg", "rifle", "sniper", "pistol", "revolver", "minigun", "rocket"]:
		if name.begins_with(g):
			return 45.0   # full as played out to 45 m, then 6 dB less each time the distance doubles
	if name.begins_with("supp_rifle"):
		return 18.0
	if name.begins_with("supp"):
		return 8.0
	return 0.0


## Indoors and out (measured shots, see docs/gunshot_acoustics.md): a room's hard walls send the blast back, so a
## shot indoors is a few dB louder at the shooter and rings on; a shot heard through a wall loses about 15 dB and its
## highs; a suppressor takes some 20-30 dB, but not a rifle bullet's supersonic crack.
const ROOM_DB := 3.0
const WALL_DB := 15.0
var room := false   ## the listener is under a roof or below ground: shots ring (see set_room)


## Whether a spot is closed in (under a roof, in a hall below the waste). Levels that have insides say so.
func enclosed(_at: Vector3) -> bool:
	return false


## The listener has gone in or out: the guns' room ring follows.
func set_room(on: bool) -> void:
	if on == room:
		return
	room = on
	Game.set_room_ring(on)


const MAX_VOICES := 32   ## sounds in the world playing at once
const STARTS_A_FRAME := 4   ## world sounds begun in one frame before the far and faint ones wait their turn
static var _starts_frame := -1
static var _starts := 0
var _voices: Array = []


## Roughly how loud a sound is where the listener stands, for choosing which to drop.
func _heard_db(vol_db: float, at: Vector3) -> float:
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(at) if cam else 0.0
	return vol_db - 20.0 * log(maxf(d, 8.0) / 8.0) / log(10.0)


func fade_ambient(to_db: float, dur := 2.0) -> void:
	for p in _ambient:
		create_tween().tween_property(p, "volume_db", to_db, dur)


# ------------------------------------------------------------------ revelation

## The Meowifestation descends. Its decree is spoken. Then Brelm goes on.
func reveal(code: String, pos: Vector3, size := 3.0, descend := true, then := Callable(), present: Emoji3D = null) -> Emoji3D:
	if not completed and not Net.dedicated:
		Game.gain_pxp(400)
	completed = true
	if downed:
		_rise(1.0)
	player.input_locked = true
	clear_enemies()
	hud.set_health(1.0, false)
	hud.set_objective("")
	hud.set_meter("", 0)
	hud.clear_say()
	Game.find_emoji(code)
	var verdict := Game.judge(Game.level_index, kills, falls, witnessed)
	var nine_seen := 0
	for c in Game.NINE:
		if Game.found.has(c):
			nine_seen += 1
	if nine_seen >= 9:
		Game.reveal_deed("all_nine")
	if Game.balanced_count() >= 3:
		Game.reveal_deed("balanced")
	if Game.difficulty == 2:
		Game.reveal_deed("unblinking")
	var e := present
	if e == null:
		e = Emoji3D.new().setup(code, size, size * 0.12)
		e.position = pos + (Vector3(0, 8, 0) if descend else Vector3.ZERO)
		e.glow = 0.0
		add_child(e)
		if not descend:
			e.scale = Vector3.ONE * 0.01
	e.face_target = player
	var l := omni(pos + Vector3(0, 0, 0), Color(1, 0.97, 0.9), 0.0, size * 5.0)
	var halo := omni(pos + Vector3(0, size, 0), Color(1, 0.95, 0.85), 0.0, size * 3.0)
	player.look_toward(pos, 2.5)
	sfx("bell", -2)
	fade_ambient(-30, 4.0)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if present:
		tw.tween_interval(4.0)
	elif descend:
		tw.tween_property(e, "position", pos, 5.0)
	else:
		tw.tween_property(e, "scale", Vector3.ONE, 4.0)
	tw.tween_property(l, "light_energy", 1.4, 4.0)
	tw.tween_property(halo, "light_energy", 0.9, 4.0)
	tw.tween_method(e.set_glow, e.glow, 0.22, 4.0)
	await tw.finished
	e.rebase()
	e.bob = 0.06
	var voice := AudioStreamPlayer.new()
	voice.stream = load("res://assets/audio/voice/%s.mp3" % code)
	voice.bus = "Voices"
	add_child(voice)
	voice.play()
	hud.show_reveal(code)
	if Game.BLESSINGS.has(code):
		var b: Array = Game.BLESSINGS[code]
		hud.notify("Blessing received: %s\n%s" % [b[0], b[1]])
	if then.is_valid():
		await then.call(e)
	var waited := 0.0
	var shown := false
	while true:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if waited > 8.0 and not shown:
			shown = true
			hud.reveal_hint.text = "Judgment of this trial: %s      [%s]  Continue the pilgrimage" % [verdict, Game.key_text("interact")]
		if shown and Input.is_action_just_pressed("interact"):
			break
		if not voice.playing and waited > 8.0:
			await get_tree().create_timer(3.0, false).timeout
			break
	hud.hide_reveal()
	create_tween().tween_property(voice, "volume_db", -60.0, 2.5)
	await show_results(verdict)
	if Net.online and not Net.is_host():
		hud.say("The fellowship waits upon %s to walk on." % Net.server_name, 30.0)
	Game.main.next_level()
	return e


# ------------------------------------------------------------------ the fellowship

## Something for the other pilgrims to stand near; on a dedicated server the ghost walks with whoever is there.
func focus_pos() -> Vector3:
	var t := targets()
	if t.is_empty():
		return player.global_position
	return t[randi() % t.size()].global_position


const FOE_SYNC_NEAR := 170.0    ## a pilgrim is told of the foes within this far (a great one, further)
const FOE_SYNC_MAX := 48        ## and of at most this many, the nearest first
const FOE_SYNC_BATCH := 12      ## in packets of this many, so each fits in one network packet (about 80 bytes a foe, under 1392)

## Host: each pilgrim hears only of the foes near them, nearest first, in small packets. A foe a
## pilgrim is not told of for a while fades from their world, and comes back when it is near again.
func _send_foes_near(live: Array) -> void:
	var states := {}
	for id in avatars:
		var a = avatars[id]
		if not is_instance_valid(a):
			continue
		var at: Vector3 = a.global_position
		var near := []
		for e in live:
			var d: float = (e.global_position as Vector3).distance_to(at)
			var reach := FOE_SYNC_NEAR * (2.5 if str(e.get("boss")) != "" else 1.0)
			if d < reach:
				near.append([d, e])
		near.sort_custom(func(x, y): return x[0] < y[0])
		var batch := []
		for k in mini(near.size(), FOE_SYNC_MAX):
			var e = near[k][1]
			if not states.has(e):
				states[e] = e.net_state()
			batch.append(states[e])
			if batch.size() >= FOE_SYNC_BATCH:
				Net.send_foes_to(int(id), batch)
				batch = []
		if not batch.is_empty():
			Net.send_foes_to(int(id), batch)


## Who the lesser forms may hunt: every pilgrim still standing.
func targets() -> Array:
	var out := []
	if not Net.dedicated and not downed and not _pfail:
		out.append(player)
	for id in avatars:
		var a = avatars[id]
		if is_instance_valid(a) and a.visible and not a.downed:
			out.append(a)
	return out


## A loud thing happened at a place: every foe that listens and is near enough hears it.
func noise(at: Vector3, radius: float) -> void:
	for e in enemies:
		if is_instance_valid(e) and e.has_method("hear"):
			e.hear(at, radius)


## The pilgrim (peer id) this is: this machine's own, or a friend's figure.
func peer_of(t: Node3D) -> int:
	if t == player:
		return Net.me()
	for id in avatars:
		if avatars[id] == t:
			return int(id)
	return -1


## The standing figure of this pilgrim (peer id), or null.
func target_of(peer: int) -> Node3D:
	if peer == Net.me():
		return player
	var a = avatars.get(peer)
	return a if a != null and is_instance_valid(a) else null


## How many foes go for this pilgrim just now (LesserSpeeb._choose_prey), counted once a frame.
var _beset := {}
var _beset_frame := -1

func beset_by(t: Node3D) -> int:
	var f := Engine.get_physics_frames()
	if f != _beset_frame:
		_beset_frame = f
		_beset.clear()
		for e in enemies:
			var pr = e.get("_prey") if is_instance_valid(e) else null
			if pr != null and e.is_alive():
				_beset[pr] = int(_beset.get(pr, 0)) + 1
	return int(_beset.get(t, 0))


## A foe has turned from one pilgrim to another: counted at once, so that foes thinking in the same frame (a band
## that rose together) do not all fall on the same one.
func note_prey(was: Node3D, now: Node3D) -> void:
	if _beset_frame != Engine.get_physics_frames() or was == now:
		return
	if was != null and _beset.has(was):
		_beset[was] = maxi(0, int(_beset[was]) - 1)
	if now != null:
		_beset[now] = int(_beset.get(now, 0)) + 1


func nearest_target(from: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := INF
	for t in targets():
		if sheltered(t.global_position):
			continue
		var d: float = from.distance_squared_to(t.global_position)
		if d < bd:
			bd = d
			best = t
	return best


## Whether one standing here is beyond any foe's reach (the open world's settlements).
func sheltered(_p: Vector3) -> bool:
	return false


## The nearest pilgrim a foe may not hunt just now (within a town's watch), or null: one it chased to a town's
## edge prowls about it (see Enemy._shut_out) rather than standing still.
func nearest_shut_out(from: Vector3, within := 150.0) -> Node3D:
	var best: Node3D = null
	var bd := within * within
	for t in targets():
		if not sheltered(t.global_position):
			continue
		var d: float = from.distance_squared_to(t.global_position)
		if d < bd:
			bd = d
			best = t
	return best


## The watch that keeps one standing here, as (centre x, how far it reaches from the centre, centre z), or
## Vector3.INF where none does (the open world's settlements).
func shelter_ring(_p: Vector3) -> Vector3:
	return Vector3.INF


## How much harder the foes strike just now (the open world's nights).
func foe_harm() -> float:
	return 1.0


## how: what struck, for the wound it may leave in the waste (WWounds.how_of); "" when nothing says.
func hurt_target(t: Node3D, amount: float, from: Vector3, how := "") -> void:
	if sheltered(t.global_position):
		return
	amount *= foe_harm()
	if t == player:
		damage_player(amount, from, how)
	elif t is Companion:
		Net.hurt(t.peer_id, amount, from, how)


## The dedicated server's own pilgrim is a ghost: unseen, untouchable, walking with the fellowship.
func _ghost() -> void:
	player.visible = false
	player.collision_layer = 0
	player.collision_mask = 0
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	player.cam.current = false


func _ghost_tick() -> void:
	for id in avatars:
		var a = avatars[id]
		if is_instance_valid(a) and a.visible:
			player.global_position = a.global_position
			player.yaw = a.rotation.y - PI
			return


## Your cat as friends see it: under you while you ride ("face|barding"), or where it waits ("face|barding|@|x|y|z|turn"),
## with its pace on the end while it is in a Cat Wheel ("...|turn|pace").
func _cat_pose() -> String:
	if player.mount is WCat:
		return "%s|%s" % [player.mount.face, player.mount.barding]
	var c = get("cat")
	if c != null and is_instance_valid(c) and c.is_inside_tree():
		var p: Vector3 = c.global_position
		return "%s|%s|@|%.2f|%.2f|%.2f|%.2f" % [c.face, c.barding, p.x, p.y, p.z, c.rotation.y] + _wheel_tail(c)
	return ""


## A cat's pace in its wheel, on the end of its pose ("|pace"), or "" when it is not in one.
func _wheel_tail(c) -> String:
	var pace: float = c.wheel_pace() if c is WCat else -1.0
	return "|%.1f" % pace if pace >= 0.0 else ""


## The stray cat about you (not yet won over), for friends to see too: "face|fed|x|y|z|yaw", or "".
func _stray_pose() -> String:
	var c = get("_stray")
	if c == null or not is_instance_valid(c) or not c.is_inside_tree() or not c.wild:
		return ""
	var p: Vector3 = c.global_position
	return "%s|%d|%.2f|%.2f|%.2f|%.2f" % [c.face, c.fed, p.x, p.y, p.z, c.rotation.y]


## Your cats' names, for the labels friends see over them: [your cat's, your kit's].
func _cat_names() -> Array:
	var out := []
	for k in ["cat", "kit"]:
		var c = get(k)
		out.append(str(c.cat_name) if c != null and is_instance_valid(c) else "")
	return out


## Your second cat (a kit following you, or the cat waiting while you ride its grown kit), for friends to see:
## "face|barding|size|x|y|z|yaw" (and "|pace" in a Cat Wheel), or "".
func _kit_pose() -> String:
	var k = get("kit")
	if k == null or not is_instance_valid(k) or not k.is_inside_tree():
		return ""
	var p: Vector3 = k.global_position
	return "%s|%s|%.2f|%.2f|%.2f|%.2f|%.2f" % [k.face, "" if k.young() else k.barding, lerpf(WCat.KIT_SMALL, 1.0, k.grown_k()), p.x, p.y, p.z, k.rotation.y] + _wheel_tail(k)


var _beat_t := 1.0
var _host_quiet := false

## Who has gone quiet: a pilgrim not heard from for ten seconds stops standing about in the world (and
## being hunted), and the host's silence is said on screen instead of the world simply freezing.
func _silence_tick(delta: float) -> void:
	_beat_t -= delta
	if _beat_t > 0.0:
		return
	_beat_t = 1.0
	if Net.is_host():
		Net.beat()
	for id in avatars:
		var a = avatars[id]
		if is_instance_valid(a) and a.visible and Net.silent_for(int(id)) > 10.0:
			a.visible = false   # comes back with its next pose
	if not Net.is_host() and not Net.dedicated:
		var quiet: bool = Net.silent_for(1) > 4.0
		if quiet and not _host_quiet:
			hud.notify("The host is not answering. Waiting for them...")
		elif not quiet and _host_quiet:
			hud.notify("The host answers again.")
		_host_quiet = quiet


func _net_tick(delta: float) -> void:
	_silence_tick(delta)
	_pose_t -= delta
	if _pose_t <= 0.0 and not Net.dedicated:
		_pose_t = 0.05
		var r = player.relics
		Net.send_pose([player.global_position, player.yaw, player.pitch, downed, player.health / player.max_health,
			r.current() if r and player.armed and not r.holstered else "", player.armed and not (r and r.holstered), r.lantern_lit if r else false,
			player.weapon.gun() if player.weapon else "shotgun",
			Game.mounts_of(player.weapon.gun()) if player.weapon else [],
			_cat_pose(), _smoking_now(), player.crouched, _kit_pose(), _smoke_left(), bool(player.get("on_break")), _wound_codes(), _tending(), _stray_pose(), _cat_names()])
	if Net.is_host():
		_foes_t -= delta
		if _foes_t <= 0.0:
			_foes_t = 1.0 / 15.0
			var live := []
			for id in foes.keys():
				var e = foes[id]
				if not is_instance_valid(e) or not e.is_alive():
					foes.erase(id)
					continue
				live.append(e)
			_send_foes_near(live)
	else:
		# A form the host has not spoken of for a while is gone
		var now := Game.ms()
		for id in foes.keys():
			var e = foes[id]
			if not is_instance_valid(e):
				foes.erase(id)
			elif now - e.heard_at > 4000:   # out of reach for a while (or packets lost): let it go
				foes.erase(id)
				e.die(false)
	_roster_t -= delta
	if _roster_t <= 0.0:
		_roster_t = 0.25
		var rows := []
		if Net.online:
			for id in Net.players:
				var nm: String = Net.name_of(id) + ("  ·  Renown %d" % int(renowns[id]) if int(renowns.get(id, 0)) > 0 else "")
				if id == Net.me():
					rows.append([nm, player.health / player.max_health, downed, Net.color_of(id), "you"])
				elif avatars.has(id) and is_instance_valid(avatars[id]):
					var a = avatars[id]
					var tag := squad_tag(id)
					rows.append([nm, a.hp, a.downed, Net.color_of(id), "%d m" % int(a.global_position.distance_to(player.global_position)) + ("  squad" if tag != "" else "")])
				else:
					rows.append([nm, 1.0, false, Net.color_of(id), ""])
		hud.set_fellowship(rows)
		_watch_roster()


## A word shown beside a companion in the fellowship's list (the waste marks squadmates).
func squad_tag(_id: int) -> String:
	return ""


## Says on screen when someone joins or leaves the fellowship.
func _watch_roster() -> void:
	if not Net.online:
		_known.clear()
		return
	var now := {}
	for id in Net.players:
		now[id] = Net.name_of(id)
	if _known.is_empty():
		_known = now
		return
	for id in now:
		if not _known.has(id):
			hud.feed("%s joined" % now[id], Net.color_of(id).lightened(0.3))
	for id in _known:
		if not now.has(id):
			hud.feed("%s left" % _known[id], Color(0.7, 0.68, 0.64))
	_known = now


## The wounds one's friends are told of (the waste's own, WWounds.codes).
func _wound_codes() -> Array:
	return []


## The wound one is treating just now, for one's friends to see it done (the waste's own, WWounds.at_work).
func _tending() -> String:
	return ""


## Whether one has a cigarette lit just now (the waste's own; others see it at one's mouth).
func _smoking_now() -> bool:
	var sm = get("smoking")
	return sm != null and is_instance_valid(sm) and bool(sm.lit)


## How much of one's lit cigarette is left, 0..1, so friends see it burn down as it does here.
func _smoke_left() -> float:
	var sm = get("smoking")
	return float(sm.left_k()) if sm != null and is_instance_valid(sm) and bool(sm.lit) else 0.0


func net_pose(id: int, data: Array) -> void:
	if not Net.players.has(id):
		return
	var a = avatars.get(id)
	if a == null or not is_instance_valid(a):
		a = Companion.new().setup(id)
		add_child(a)
		avatars[id] = a
	a.pose(data)
	if Net.is_host():
		var was: bool = _down_peers.get(id, false)
		_down_peers[id] = a.downed
		if a.downed and not was:
			_check_wipe()


func net_joined(_id: int) -> void:
	pass


func net_left(id: int) -> void:
	if avatars.has(id):
		if is_instance_valid(avatars[id]):
			avatars[id].queue_free()
		avatars.erase(id)
	_down_peers.erase(id)
	if Net.is_host():
		_check_wipe()


## Each pilgrim's renown, shown beside their name in the fellowship list (the waste's own; peer -> steps).
var renowns := {}
func _w_renown(by: int, n: int) -> void:
	renowns[by] = n


## A foe's firearms, by the gun each is like: [sound, pitch].
## Each kind of foe fires the gun its spec names ("gun"): the Unlit gunman's carbine, the marksman's rifle, the man in
## the coat's sawn-off, the Hearthless's old pistols, carbines and shotguns (with Game.sim_shots, the model's takes).
const FOE_GUNS := {"shotgun": ["shotgun", 0.95], "sniper": ["sniper", 1.0], "lmg": ["mg", 0.85], "carbine": ["rifle", 1.0],
	"pistol": ["pistol", 1.0], "pistol9": ["pistol9", 1.0], "revolver": ["revolver", 1.0], "smg": ["pistol9", 1.08],
	"hand_cannon": ["shotgun", 0.85], "machine_gun": ["mg", 1.0]}

## A shot by one of the world's own (a town's watch, a guard at a fire, a built gun, Gallowmere's rifles), aimed
## from `from` at `to`: with the code-made shots it is heard as any other gun of its kind (sim_shot, the crack if it
## passes near, the ears); else the old recording.
func folk_shot(g: String, from: Vector3, to: Vector3, old: String, old_db: float) -> void:
	if Game.sim_shots and GunSim.GUNS.has(g):
		WEars.shot(self, g, false, from, sim_shot(g, false, from, (to - from).normalized()))
	else:
		sfx(old, old_db, from)


## A foe fires: as loud as its round, and it rings the ears near it as a pilgrim's gun would. Foes act on the host
## alone, so the host tells the others, and each hears it (and minds their own ears) where they stand.
## aim (0.50.1): the line the round really flies along (LesserSpeeb._shoot_at), so its crack is where it passes
## the listener; without one (an old caller) it goes by a step or two off.
func foe_shot(g: String, from: Vector3, tell := true, aim := Vector3.ZERO) -> void:
	if not FOE_GUNS.has(g):
		return
	if Game.sim_shots and GunSim.GUNS.has(g):
		var cam := get_viewport().get_camera_3d()
		var dir := aim.normalized()
		if cam and dir == Vector3.ZERO:
			var to := cam.global_position - from
			var side := to.cross(Vector3.UP).normalized()
			if side == Vector3.ZERO:
				side = Vector3.RIGHT
			var miss := side * randf_range(-3.0, 3.0) + Vector3.UP * randf_range(-0.5, 1.5)
			dir = (to + miss).normalized()
		var l := sim_shot(g, false, from, dir)
		WEars.shot(self, g, false, from, l)
	else:
		sfx(FOE_GUNS[g][0], Arms.shot_db(g) + Arms.FOE_DB, from, FOE_GUNS[g][1])
		WEars.shot(self, g, false, from)
	if tell:
		Net.fx("foegun:" + g, from, aim)


## Someone else's shot with the code-made sounds (Game.sim_shots): heard where the listener is, as loud as the
## model gives it there (GunSim.at: distance, ground, air and the wind's eddies), louder ahead of the muzzle and
## quieter behind it, through a wall 15 dB less and dull. It arrives when sound would get there (343 m/s), and a
## supersonic round that passes near cracks first (sim_crack). Returns the peak dB SPL at the listener's ear
## (-1 when not heard), for the ears (WEars).
func sim_shot(g: String, quiet: bool, from: Vector3, dir := Vector3.ZERO) -> float:
	var cam := get_viewport().get_camera_3d()
	var row: Dictionary = GunSim.GUNS.get(g, {})
	if cam == null or row.is_empty():
		return -1.0
	var to := cam.global_position
	var d := maxf(from.distance_to(to), 0.5)
	var l := GunSim.at(g, d)
	if quiet:
		l += float(row.supp) - float(row.ear)
	if dir != Vector3.ZERO:
		# the blast is some 6 dB louder straight ahead of the muzzle than to its side, as much quieter behind
		l += 6.0 * dir.normalized().dot((to - from) / d)
	var walled := enclosed(from) != enclosed(to)
	if walled:
		l -= WALL_DB
	# The Dead Forest swallows a shot (WLands.hush_at), for the ear as for the foes (Wasteland.noise): a radius
	# scaled by h is 20 log10 h dB under spherical spreading, about -6 dB deep in the trees, and dull
	var hk := 1.0
	var lands_n = get("lands")
	if lands_n != null:
		hk = minf(lands_n.hush_at(from), lands_n.hush_at(to))
		if hk < 0.999:
			l += 20.0 * log(hk) / log(10.0)
	var take := "gs_%s_%s" % [g, "near" if d < 80.0 and not walled and hk >= 0.9 else "far"]
	var vol := GunSim.vol(take, l) + far_lift(l, float(row.supp if quiet else row.ear))
	if vol < -70.0:
		return -1.0
	_sim_play(take, vol, from, d / Calibres.SOUND)
	Game.duck_world(clampf((l - 130.0) * 0.6, 0.0, 20.0), 0.4 + minf(d, 400.0) / 200.0)
	if dir != Vector3.ZERO and not walled:
		sim_crack(g, from, dir.normalized(), to)
	return l + (3.0 if room else 0.0)


## How much louder someone else's shot is played than the ear's mapping gives (GunSim.heard), by its level l and
## its gun's level at the shooter's own ear (top). A real ear squeezes the top of its range: a rifle fired a few
## steps off is nearly as deafening as one's own, though it is 15 dB less. GunSim's mapping keeps 0.85 of every dB
## below the pivot and shot by peak a near take came out some 13 dB under one's own shot at 5 m, where a friend's
## sounded quiet (0.50). So from the shooter's own level down to KNEE a shot keeps NEAR_KEEP of the drop, and
## below the knee FAR_KEEP more: for a rifle some 3 dB at 2 m, 5 at 5 m, 9 at 15 m, 11 at 40 m, 15 at 250 m. The
## ears' dose, the world's duck and the crack go by the level itself.
const NEAR_KEEP := 0.5
const FAR_KEEP := 0.7
const KNEE := 130.0

static func far_lift(l: float, top := 160.0) -> float:
	return (GunSim.KEEP - NEAR_KEEP) * maxf(top - maxf(l, KNEE), 0.0) + (GunSim.KEEP - FAR_KEEP) * maxf(KNEE - l, 0.0)


## A supersonic round passing the listener: its N-wave (Whitham's rule from the round's size and its speed where
## its cone left it: Calibres.flight), sent from that point on its line, a moment before the shot itself.
func sim_crack(g: String, from: Vector3, dir: Vector3, to: Vector3) -> void:
	var cr := Calibres.row(g)
	if cr.is_empty():
		return
	var rel := to - from
	var x := rel.dot(dir)
	var y := maxf((rel - dir * x).length(), 0.5)
	if x < 2.0 or y > 60.0:
		return
	var v0 := Calibres.speed(g, [])
	var x_e := x
	var m := 0.0
	for i in 5:
		var v: float = float(Calibres.flight(g, v0, maxf(x_e, 0.0))[2])
		m = v / Calibres.SOUND
		if m <= 1.02:
			return
		x_e = x - y / sqrt(m * m - 1.0)
	if x_e < 0.5:
		return
	var f: Array = Calibres.flight(g, v0, x_e)
	m = float(f[2]) / Calibres.SOUND
	if m <= 1.02:
		return
	var m2 := m * m - 1.0
	var dd := float(cr.dia_mm) / 1000.0
	var ll := float(cr.len_mm) / 1000.0
	var dp := 0.53 * 101325.0 * pow(m2, 0.125) * dd / (pow(y, 0.75) * pow(ll, 0.25)) * sqrt(minf(1.0, (m - 1.0) / 0.15))
	var t_us := 1.82e6 * m * pow(y, 0.25) * dd / (Calibres.SOUND * pow(m2, 0.375) * pow(ll, 0.25))
	var take := "gs_crack_a" if t_us < 150.0 else ("gs_crack_b" if t_us < 225.0 else "gs_crack_c")
	var l := 20.0 * log(dp / 2e-5) / log(10.0)
	var arrive := float(f[1]) + y * m / sqrt(m2) / Calibres.SOUND
	_sim_play(take, crack_vol(take, l), from + dir * x_e, arrive)
	Game.duck_world(clampf((l - 130.0) * 0.4, 0.0, 10.0), 0.3)


## (0.53 playtest: the cracks could not be heard) How loud a crack of peak level l is played. It was played by its
## peak alone, as a shot is, but a crack is over in a fifth of a millisecond: at the same peak its take carries some
## 16 to 22 dB less than a shot's, and the shots are lifted by far_lift where the crack was not, so a round passing
## two paces off came out well under the far report of the gun that fired it, where a real ear hears it first and
## loudest. It gets the same squeeze as a shot (far_lift, from a rifle's level at the ear) and CRACK_LIFT over it,
## kept under full scale so the Guns bus limiter does not flatten it.
const CRACK_LIFT := 2.0
const CRACK_TOP := -1.0   ## the loudest it is played (dB on the take, whose own peak is about -2 dBFS)

static func crack_vol(take: String, l: float) -> float:
	return minf(GunSim.vol(take, l) + far_lift(l, 160.0) + CRACK_LIFT, CRACK_TOP)


## A round striking something, heard as the model gives it (HitSim, tools/impactsynth.py): steel rings by its
## modes, a body is pushed out by the bullet's cavity, earth and water are thrown and fall back, stone spalls,
## wood splits. The round as it lands (its class and speed) sets how hard; the listener's distance, the air and
## a wall between how loud. A shotgun's pellets strike as one (its takes are all nine).
static var _last_hit_ms := {}
const HIT_SURFACES := {"iron": "iron", "stone": "stone", "wood": "wood", "earth": "earth", "water": "water", "sand": "earth",
	"flesh": "flesh", "metal": "armour", "glass": "glass", "bone": "bone", "shell": "shell"}


func sim_hit(surface: String, g: String, v: float, at: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not HIT_SURFACES.has(surface):
		return
	var now := Game.ms()
	if HitSim.klass(g) == "b" and now - int(_last_hit_ms.get(g, -1000)) < 40:
		return
	_last_hit_ms[g] = now
	var to := cam.global_position
	var d := maxf(at.distance_to(to), 0.5)
	var h: Array = HitSim.at(HIT_SURFACES[surface], g, v, d)
	if str(h[0]) == "":
		return
	var l := float(h[1])
	if enclosed(at) != enclosed(to):
		l -= WALL_DB
	var vol := HitSim.vol(l)
	if vol < -70.0:
		return
	_sim_play(str(h[0]), vol, at, d / Calibres.SOUND)


## A round glancing off and tumbling away: its whine (louder as its speed cubed), heard from where it glanced.
func sim_rico(v: float, at: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or v < 120.0:
		return
	var d := maxf(at.distance_to(cam.global_position), 1.0)
	var l := HitSim.RICO_L1 + 30.0 * log(v * 0.55 / 440.0) / log(10.0) - 20.0 * log(d) / log(10.0) - 0.01 * d
	var vol := HitSim.vol(l)
	if vol > -70.0:
		_sim_play("gs_rico", vol, at, d / Calibres.SOUND)


## A code-made burst (BlastSim: a grenade, a rocket's warhead, a 30 mm shell, a Hellfire), as loud as its charge
## makes it at the listener, when its sound gets there: near, further off and far away are takes of their own (the
## land rolls a far one back), in the room one stands in it rings, through a wall only its lows come, and what
## stands between bends it over, some 6 dB down. It counts for the ears (WEars) as it arrives.
func sim_blast(kind: String, at: Vector3) -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not BlastSim.FALL.has(kind):
		return -1.0
	var to := cam.global_position
	var d := maxf(at.distance_to(to), 0.7)
	var l := BlastSim.at(kind, d)
	var in_at := enclosed(at)
	var in_ear := enclosed(to)
	var hk := _hush(at, to)
	l += 20.0 * log(hk) / log(10.0)
	var where := "near" if d < 25.0 else ("mid" if d < 145.0 else "far")
	if hk < 0.9 and where == "near":
		where = "mid"
	if in_at != in_ear:
		l -= float(BlastSim.WALL.get(kind, 20.0))
		where = "wall"
	elif in_at and d < 30.0 and BlastSim.REF.has("gs_blast_%s_room" % kind):
		where = "room"
		l += 4.0
	elif d < 150.0:
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), to, 1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			l -= 6.0
			if where == "near":
				where = "mid"
	_sim_arrive("gs_blast_%s_%s" % [kind, where], l, at, d / Calibres.SOUND, "blast_" + kind)
	return l


## The RPG's launch, or one round of the gunship's cannon, heard from where it was fired (dir: the way the cannon
## points, louder ahead).
func sim_fired(what: String, at: Vector3, dir := Vector3.ZERO) -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return -1.0
	var to := cam.global_position
	var d := maxf(at.distance_to(to), 0.7)
	var l := BlastSim.at("launch" if what == "rocket" else what, d)
	if dir != Vector3.ZERO:
		l += 6.0 * dir.normalized().dot((to - at) / d)
	var hk := _hush(at, to)
	l += 20.0 * log(hk) / log(10.0)
	var walled := enclosed(at) != enclosed(to)
	if walled:
		l -= WALL_DB
	_sim_arrive("gs_%s_%s" % [what, "near" if d < 90.0 and not walled and hk >= 0.9 else "far"], l, at, d / Calibres.SOUND, what)
	return l


## How much of a shot the lands between keep (1 all of it; the Dead Forest, less).
func _hush(at: Vector3, to: Vector3) -> float:
	var lands_n = get("lands")
	return clampf(minf(lands_n.hush_at(at), lands_n.hush_at(to)), 0.1, 1.0) if lands_n != null else 1.0


## Plays a take as it arrives, and lets it tell on the world's sound and on the ears then.
func _sim_arrive(take: String, l: float, at: Vector3, after: float, ears: String) -> void:
	var vol := BlastSim.vol(take, l)
	if vol > -70.0:
		_sim_play(take, vol, at, after)
	if l < 130.0:
		return
	var felt := func():
		if is_inside_tree():
			Game.duck_world(clampf((l - 130.0) * 0.6, 0.0, 20.0), 0.5)
			WEars.shot(self, ears, false, at, l)
	if after > 0.02:
		get_tree().create_timer(after, false).timeout.connect(felt)
	else:
		felt.call()


## Plays a code-made take where it was made, `after` seconds from now, at a level already worked out for the
## listener (no distance falloff of the engine's own).
## (0.49.1) Two things of the engine's took the crack away and dulled every shot. A 3D player fades its first few
## milliseconds in, and a crack is over in one: so a crack is played from a copy with LEAD of silence before it,
## started that much sooner. And its distance filter (a shelf off everything over 5 kHz, -24 dB by default) works
## even with the falloff turned off, deeper the quieter the sound is played: it took 10-20 dB off a crack and the
## highs off every shot. The takes already have the air's dulling for their distance, so it is off here.
func _sim_play(take: String, vol: float, at: Vector3, after: float) -> void:
	var all := takes_of(take)
	if all.is_empty():
		return
	var lead := LEAD if take.begins_with("gs_crack") else 0.0
	after -= lead
	var play := func():
		if not is_inside_tree():
			return
		var p := AudioStreamPlayer3D.new()
		var s: AudioStream = all[randi() % all.size()]
		p.stream = _led(s) if lead > 0.0 else s
		p.bus = "Guns"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.attenuation_filter_db = 0.0
		p.volume_db = vol + randf_range(-0.7, 0.3)
		p.pitch_scale = randf_range(0.98, 1.02)
		p.max_distance = 0.0
		p.position = at
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
	if after > 0.01:
		get_tree().create_timer(after, false).timeout.connect(play)
	else:
		play.call()


const LEAD := 0.03   ## seconds of silence before a crack, past the 3D player's fade-in (about 10 ms was enough)
static var _led_takes := {}   ## a crack take's path -> its copy with LEAD before it


## Take s with LEAD seconds of silence before it (made once, unpacked: the six crack takes are 0.17 s each).
static func _led(s: AudioStream) -> AudioStream:
	var k := s.resource_path
	if _led_takes.has(k):
		return _led_takes[k]
	var out: AudioStream = s
	if s is AudioStreamOggVorbis:
		var w := Pcm.unpacked(s)
		if w != null:
			var pad := PackedByteArray()
			pad.resize(int(LEAD * w.mix_rate) * (4 if w.stereo else 2))
			pad.fill(0)
			w.data = pad + w.data
			out = w
	_led_takes[k] = out
	return out


func net_fx(id: int, kind: String, a: Vector3, b: Vector3) -> void:
	var av = avatars.get(id)
	if kind.begins_with("foegun:"):
		foe_shot(kind.substr(7), a, false, b)
		return
	if kind.begins_with("gun:"):
		# Another pilgrim's shot: its sound, its flash, and where it struck
		var parts := kind.split(":")
		var g: Dictionary = ArmsDB.GUNS.get(parts[1], ArmsDB.GUNS.shotgun)
		var quiet := parts.size() > 2 and parts[2] == "s"   # (a rocket's third part is which rocket it is)
		if g.mode == "flame":
			# Their flamethrower roars where they stand for as long as it keeps coming
			Arms.flame_jet(self, a + b * 0.9 - Vector3(0, 0.25, 0), b, true)   # one breath in three is sent: each spans three
			if av and is_instance_valid(av):
				var fs: AudioStreamPlayer3D = av.get_node_or_null("FlameRoar")
				if fs == null:
					fs = AudioStreamPlayer3D.new()
					fs.name = "FlameRoar"
					fs.stream = Arms.flame_loop()
					fs.unit_size = 10
					fs.max_distance = 70.0
					fs.volume_db = Arms.FLAME_DB
					fs.bus = Game.bus_of("flame")
					av.add_child(fs)
				if not fs.playing:
					fs.play()
				fs.set_meta("until", Game.ms() + 350)
				get_tree().create_timer(0.4, false).timeout.connect(func():
					if is_instance_valid(fs) and Game.ms() >= int(fs.get_meta("until", 0)):
						fs.stop())
			return
		if Game.sim_shots and GunSim.GUNS.has(parts[1]):
			WEars.shot(self, parts[1], quiet, a, sim_shot(parts[1], quiet, a, b))
		elif Game.sim_shots and g.mode == "rocket":
			sim_fired("rocket", a)
		else:
			sfx(Arms.supp_sound(parts[1]) if quiet else str(g.sound), Arms.shot_db(parts[1], quiet) + Arms.REMOTE_DB, a, Arms.shot_pitch(parts[1]))
			WEars.shot(self, parts[1], quiet, a)
		if av and is_instance_valid(av) and not quiet:
			av.muzzle()
		if g.mode == "rocket":
			var r := Arms.Rocket.new()
			r.shown_only = true
			var rk: Dictionary = ArmsDB.ROCKETS.get(parts[2] if parts.size() > 2 else "rockets", ArmsDB.ROCKETS.rockets)
			r.fly = rk.fly
			r.kind = str(rk.kind)
			r.vel = Arms.Rocket.fired(b, r.fly)
			r.position = a + b * 0.9
			add_child(r)
			Arms.back_blast(self, a, b)
			return
		# Their spent case flies out of the side of the gun, for everyone to see
		var cd := Arms.case_delay(parts[1])
		if cd >= 0.0 and player and a.distance_to(player.global_position) < 60.0:
			var fwd := b.normalized()
			var right := fwd.cross(Vector3.UP).normalized()
			if right.length() < 0.5:
				right = Vector3.RIGHT
			var gb := Basis(right, (-fwd).cross(right).normalized(), -fwd)
			var at := a + fwd * 0.45 + right * 0.18 - Vector3(0, 0.22, 0)
			var gid := parts[1]
			if cd > 0.0:
				get_tree().create_timer(cd, false).timeout.connect(func(): Arms.throw_case(self, gid, at, gb))
			else:
				Arms.throw_case(self, gid, at, gb)
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(a, a + b * minf(float(g.range), 120.0), 1)
		var r2 := space.intersect_ray(q)
		if not r2.is_empty():
			puff(r2.position, r2.normal)
		return
	if kind == "firepool":
		# Where a fellow's fire bottle broke, by their count: their bottle here gives way to it
		FirePool.claim(self, a)
		Arms.Thrown.burn(self, a, b.x, 0.0, b.y, false)
		return
	if kind.begins_with("throw:"):
		var t := Arms.Thrown.make(self, kind.substr(6), a, b, true)
		t.fuse = {"grenade": 2.2, "fire": 1.4, "flare": 45.0, "mine": 600.0}.get(kind.substr(6), 3.0)
		if kind == "throw:mine":
			# A fellow's mine shows until its burst is seen
			get_tree().create_timer(120.0, false).timeout.connect(func(): if is_instance_valid(t): t.queue_free())
		return
	if kind.begins_with("streak:"):
		Streaks.call_in(self, kind.substr(7), a, b, false)
		return
	match kind:
		"shot":
			sfx("shotgun", -6, a)
			if av and is_instance_valid(av):
				av.muzzle()
			var space := get_world_3d().direct_space_state
			var q := PhysicsRayQueryParameters3D.create(a, a + b * 60.0, 1)
			var r := space.intersect_ray(q)
			if not r.is_empty():
				puff(r.position, r.normal)
		"blast":
			Arms.blast_fx(self, a, b.x, str(Arms.BURSTS.keys()[clampi(int(b.y), 0, Arms.BURSTS.size() - 1)]))
		"pray":
			sfx("choir", -2, a)
			if player.relics:
				var gold := StandardMaterial3D.new()
				gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				gold.albedo_color = Color(1.0, 0.86, 0.45)
				var side := b.cross(Vector3.UP).normalized()
				for i in 30:
					var ang := randf() * TAU
					var rr := sqrt(randf()) * 0.55
					var dir := (b + side * cos(ang) * rr + Vector3.UP * sin(ang) * rr * 0.7).normalized()
					player.relics._cherub(self, a, dir, gold, randf() * 0.25)


func net_downed(id: int, on: bool) -> void:
	if avatars.has(id) and is_instance_valid(avatars[id]):
		avatars[id].downed = on
	if on:
		hud.notify("%s has fallen. Hold [%s] over them to raise them." % [Net.name_of(id), Game.key_text("interact")])
	if Net.is_host():
		_down_peers[id] = on
		if on:
			_check_wipe()


## When every pilgrim has fallen, the trial begins again for all of them.
func _check_wipe() -> void:
	if failing or completed or Net.players.is_empty():
		return
	for id in Net.players:
		var down: bool = downed if id == Net.me() else _down_peers.get(id, false)
		if not down:
			return
	_down_peers.clear()
	Net.wipe()


func _go_down() -> void:
	if downed:
		return
	life_kills = 0
	_lose_streaks()
	downed = true
	if "_fell_tonight" in self and get("night"):
		set("_fell_tonight", true)
	if "fell_day" in self:
		set("fell_day", int(get("day")))
	player.health = 0.0
	player.input_locked = true
	player.velocity = Vector3.ZERO
	create_tween().tween_property(player.head, "position:y", 0.45, 0.8).set_trans(Tween.TRANS_SINE)
	hud.set_fx("desat", 0.85)
	hud.set_fx("dark", 0.35)
	hud.set_health(0.0, true)
	sfx("hurt", 0, null, 0.7)
	hud.say("You have fallen. Your companions may yet raise you.", 6.0)
	Net.downed(true)
	_pose_t = 0.0
	if Net.is_host():
		_check_wipe()


func _rise(fraction: float) -> void:
	if not downed:
		return
	downed = false
	player.health = player.max_health * fraction
	player.input_locked = false
	create_tween().tween_property(player.head, "position:y", 1.6, 0.8).set_trans(Tween.TRANS_SINE)
	hud.set_fx("desat", 0.0)
	hud.set_fx("dark", 0.0)
	hud.set_health(player.health / player.max_health, combat)
	_regen_wait = 3.0
	Net.downed(false)
	_pose_t = 0.0


func net_revived(by: int, strength := 0.5) -> void:
	if not downed or failing:
		return
	if OS.is_debug_build() or OS.get_cmdline_user_args().size() > 0:
		print("raised by %s" % Net.name_of(by))
	_rise(strength)
	sfx("bell", -8)
	hud.clear_say()
	hud.notify("%s raised you." % Net.name_of(by))


var _wiping := false


func net_wipe() -> void:
	if failing:
		return
	if OS.get_cmdline_user_args().size() > 0:
		print("the whole fellowship fell")
	if downed:
		downed = false
		player.head.position.y = 1.6
		hud.set_fx("desat", 0.0)
		hud.set_fx("dark", 0.0)
		player.input_locked = false
	_wiping = true
	await fail("The whole fellowship fell beneath the lesser forms. Survive one, you are changed. Fall together, and together you begin again.", "")
	_wiping = false
	Net.downed(false)


## A step failed alone: only this pilgrim is sent back; the trial goes on for the others.
func _personal_fail(message: String, sound: String) -> void:
	if _pfail:
		return
	_pfail = true
	falls += 1
	player.input_locked = true
	if sound != "":
		sfx(sound, -4)
	await hud.fade_to(1.0, 1.4)
	hud.clear_say()
	hud.raise_text(true)
	hud.say(message, 4.5)
	await get_tree().create_timer(5.5, false).timeout
	hud.raise_text(false)
	reset_trial()
	if downed:
		_rise(1.0)
	player.place(spawn_pos, spawn_yaw)
	player.reset_max_health()
	hud.set_health(1.0, combat)
	player.input_locked = false
	_pfail = false
	hud.fade_to(0.0, 1.5)


## Calls a method of the land for everyone in the fellowship (or just here, when walking alone).
var guard_up := {}   ## (host) peer -> when a friend last raised their guard, in msec


func _w_guard_up(id: int) -> void:
	if Net.authority():
		guard_up[id] = Game.ms()


## (all) A friend's guard turned a foe's blow on the host's side: the ring of it there, and the one who
## parried feels it in their hands.
func _w_parried(id: int, at: Vector3) -> void:
	sfx("parry", 0, at)
	if id == Net.me() and player:
		player.shake(0.2)
		if hud:
			hud.hitmarker(false, true)


## (host) Whether a friend raised their guard just now, facing this foe: a perfect guard, across the wire.
## A little slack is given for the time the word took to come.
func friend_guarded(c: Node3D, foe: Vector3) -> bool:
	if not c is Companion:
		return false
	var at: int = int(guard_up.get(c.peer_id, -100000))
	if Game.ms() - at > int((Arms.PERFECT_GUARD + 0.15) * 1000.0):
		return false
	var yaw: float = float(c.get("_yaw"))
	var cf := Vector3(-sin(yaw), 0.0, -cos(yaw))   # the way the friend looks (their model is turned about)
	var to := foe - c.global_position
	to.y = 0.0
	return cf.dot(to.normalized()) > 0.3


func shared(method: String, args := []) -> void:
	if Net.online:
		Net.call_shared(method, args)
	else:
		callv(method, args)


func net_event_allowed(id: int) -> bool:
	if id < 0 or id >= _net_events.size():
		return false
	var ev: Dictionary = _net_events[id]
	if not is_instance_valid(ev.obj):
		return false
	if ev.trigger:
		return not (ev.once and ev.fired[0])
	return str(ev.obj.get_meta("prompt", "")) != ""


func net_run_event(id: int) -> void:
	if id < 0 or id >= _net_events.size():
		return
	var ev: Dictionary = _net_events[id]
	if ev.trigger:
		if ev.once and ev.fired[0]:
			return
		ev.fired[0] = true
	ev.cb.call()


func net_foes(batch: Array) -> void:
	var now := Game.ms()
	for st in batch:
		var id: int = st[0]
		if _gone.has(id):
			continue
		var e = foes.get(id)
		if e != null and (not is_instance_valid(e) or not e.is_alive()):
			foes.erase(id)
			e = null
		if e == null:
			e = LesserSpeeb.new().setup(st[2], st[1], self)
			e.net_id = id
			e.puppet = true
			e.position = st[3]
			foes[id] = e
			add_child(e)
			enemies.append(e)
		elif not is_instance_valid(e):
			continue
		e.heard_at = now
		e.net_apply(st)


func net_foe_died(id: int, slain: bool, killer: int, limp := false) -> void:
	var e = foes.get(id)
	foes.erase(id)
	_gone[id] = true
	if e and is_instance_valid(e):
		e.credit = killer == Net.me()
		e.cns_drop = limp
		e.die(slain)


func net_hit(by: int, id: int, amount: float, dir: Vector3, kind := "", head := false, pierce := 1.0, heavy := false, arm := "", ways := PackedFloat32Array()) -> void:
	var e = foes.get(id)
	if e == null or not is_instance_valid(e) or not e.is_alive():
		return
	e.last_hitter = by
	var was := [LesserSpeeb.harm_kind, LesserSpeeb.harm_head, LesserSpeeb.harm_pierce, LesserSpeeb.harm_heavy, LesserSpeeb.harm_arm]
	LesserSpeeb.harm_arm = arm
	LesserSpeeb.harm_heavy = heavy
	LesserSpeeb.harm_kind = kind
	LesserSpeeb.harm_head = head
	LesserSpeeb.harm_pierce = pierce
	LesserSpeeb.harm_ways = {e: LesserSpeeb.ways_from(e, ways)} if not ways.is_empty() else {}
	LesserSpeeb.harm_by = by   # (whose blow it was, for whom it goes for next)
	e.hurt(amount, dir)
	LesserSpeeb.harm_by = -1
	LesserSpeeb.harm_ways = {}
	if is_instance_valid(e):
		for m in ["blast_kpa", "blast_frags"]:
			if e.has_meta(m):
				e.remove_meta(m)
	LesserSpeeb.harm_kind = was[0]
	LesserSpeeb.harm_head = was[1]
	LesserSpeeb.harm_pierce = was[2]
	LesserSpeeb.harm_heavy = was[3]
	LesserSpeeb.harm_arm = was[4]
	if e.is_alive():
		e.last_hitter = Net.me()


func net_bolt(from: Vector3, vel: Vector3, dmg: float, look := "") -> void:
	var b := LesserSpeeb.Bolt.new()
	b.level = self
	b.velocity = vel
	b.damage = dmg
	b.look = look
	if look == "round":
		b.life = 3.0
	add_child(b)
	b.global_position = from


func net_trial_state(obj: String, meter: String, value: float, done: bool) -> void:
	if done:
		_survive_done = true
		return
	hud.set_objective(obj)
	hud.set_meter(meter, value)


func net_eye_result(seen: bool) -> void:
	_eye_verdict = 1 if seen else 0


## One who joins late is brought to where the fellowship last stood firm.
func net_place(pos: Vector3, yaw: float) -> void:
	checkpoint(pos, yaw)
	player.place(pos, yaw)


# ------------------------------------------------------------------ testing aids

func _debug_grant(slot_id: String) -> void:
	for r in ["lantern", "claw", "censer"]:
		Game.relics[r] = true
	Game.milk = 3
	player.relics.select(Game.RELICS.find(slot_id))


func debug_hands() -> void:
	_debug_grant("hands")
	debug_enemy()
	await get_tree().create_timer(2.5, false).timeout
	player.relics._pray(self)


func debug_claw() -> void:
	_debug_grant("claw")
	var a: Node3D = anchors[0]
	player.place(get("steps")[11] + Vector3(0, 0.4, 0), 0.0)
	player.face(a.global_position)
	await get_tree().create_timer(1.5, false).timeout
	player.relics._use(self)


func debug_lantern() -> void:
	_debug_grant("lantern")
	player.relics.lantern_lit = true


func debug_censer() -> void:
	_debug_grant("censer")
	player.relics.censer_lit = true


func debug_gather() -> void:
	var t0 := Game.ms()
	var killer := func():
		while true:
			await get_tree().create_timer(1.5, false).timeout
			for e in enemies:
				if is_instance_valid(e) and e.is_alive():
					e.hurt(9999.0, Vector3.FORWARD)
					break
	killer.call()
	player.health = 99999.0
	await survive("speebchef", player.global_position + Vector3(0, 3, -8), "pulse")
	print("GATHERING DONE kills=%d secs=%.1f" % [kills, (Game.ms() - t0) / 1000.0])
	get_tree().quit()


## Testing aid: where do forms take shape? Counts any that land out of every pilgrim's sight.
func debug_spawns() -> void:
	combat_frozen = true
	var bad := 0
	for i in 40:
		_spawn_enemy("elite" if i % 2 == 0 else "rusher")
	await get_tree().physics_frame
	for e in enemies:
		if is_instance_valid(e) and not reachable(e.global_position):
			bad += 1
	print("SPAWNS %d, out of sight %d" % [enemies.size(), bad])
	get_tree().quit()


func debug_bling() -> void:
	combat_frozen = true
	clear_enemies()
	Game.revealed.erase("saucer")
	Game.reveal_deed("saucer")
	hud.set_streak(7)
	await get_tree().create_timer(4.0, false).timeout
	show_results("Balanced")


func debug_spider() -> void:
	combat_frozen = true
	for i in 2:
		var e := LesserSpeeb.new().setup(Game.lesser.keys()[randi() % 80], "spider", self)
		add_child(e)
		enemies.append(e)
		var fwd := -player.global_transform.basis.z
		e.global_position = player.global_position + fwd * (3.5 + i * 2.0) + Vector3(-1.0 + i * 2.0, 0.6, 0)
		e.rotation.y = PI * 0.25 * (1 - i * 2)


func debug_eye() -> void:
	combat_frozen = true
	clear_enemies()
	_unblinking_eye()


## Testing aid for the fellowship: this pilgrim turns toward the nearest lesser form and fires.
func debug_bot() -> void:
	var k := -1
	while is_inside_tree():
		await get_tree().physics_frame
		if kills != k:
			k = kills
			print("bot: %d undone, %d foes known" % [kills, enemies.filter(func(e): return is_instance_valid(e) and e.is_alive()).size()])
		var best = null
		var bd := 40.0
		for e in enemies:
			if is_instance_valid(e) and e.is_alive():
				var d: float = e.global_position.distance_to(player.global_position)
				if d < bd:
					bd = d
					best = e
		if best and player.weapon and not player.input_locked:
			player.face(best.global_position)
			player.weapon.shells = maxi(player.weapon.shells, 2)
			player.weapon._try_fire()


## Testing aids for the fellowship: fall at once; raise every fallen companion.
func debug_fall() -> void:
	if Net.online:
		_go_down()
	else:
		damage_player(9999.0, player.global_position + Vector3(1, 0, 0))
	print("fall: downed=%s" % downed)
	while downed:
		await get_tree().physics_frame
	print("risen: health=%d" % player.health)


func debug_raise() -> void:
	await get_tree().create_timer(8.0, false).timeout
	print("raise: %d companions known" % avatars.size())
	for id in avatars:
		print("raise: %s downed=%s" % [Net.name_of(id), avatars[id].downed])
		if avatars[id].downed:
			Net.revive(id)


func debug_velm() -> void:
	combat_frozen = true
	clear_enemies()
	_velm_t = 0.0


## Testing aid: a form falls before this pilgrim; the fellowship should see what it leaves.
func debug_drop() -> void:
	shared("_drop", ["shells", player.global_position + Vector3(2, 0, 0), 4])
	await get_tree().create_timer(4.0).timeout
	var n := 0
	for c in get_children():
		if c is Area3D and c.get_child_count() > 2 and c.has_signal("body_entered") and c.get_children().any(func(k): return k is OmniLight3D and k.light_color == Color(1.0, 0.75, 0.4)):
			n += 1
	print("DROPS SEEN ", n)


## Testing aid: tries every gun, the melee, a grenade and each gadget against forms set before Brelm.
func debug_arms() -> void:
	await get_tree().create_timer(1.0).timeout
	Game.plevel = ArmsDB.MAX_LEVEL
	var w: Arms = player.weapon
	var fwd := -player.global_transform.basis.z
	for g in ArmsDB.GUNS:
		Game.loadout.primary = g if ArmsDB.GUNS[g].slot == "primary" else "shotgun"
		Game.loadout.secondary = g if ArmsDB.GUNS[g].slot == "secondary" else "pistol"
		Game.loadout.mounts = {g: [ArmsDB.GUNS[g].mounts[0]]} if not ArmsDB.GUNS[g].mounts.is_empty() else {}
		w.equip_loadout()
		w.refill()
		if w.gun() != g:
			w.swap()
		var e := spawn_at("idol" if g == "rocket" else "rusher", player.global_position + fwd * 8.0)
		combat_frozen = true
		await get_tree().create_timer(0.3).timeout
		var hp0: float = e.hp
		for i in 12:
			if not is_instance_valid(e) or not e.is_alive():
				break
			_debug_aim(e.global_position + Vector3(0, 0.5, 0))
			w._spin = 1.0
			w._cool = 0.0
			w._try_fire()
			await get_tree().create_timer(0.05).timeout
		await get_tree().create_timer(1.2).timeout
		var alive: bool = is_instance_valid(e) and e.is_alive()
		print("ARMS %s (%s): mag %d reserve %d, form hp %.0f -> %s" % [g, Game.mount_of(g), w.shells, w.reserve, hp0, ("%.0f" % e.hp) if alive else "slain"])
		if is_instance_valid(e):
			e.queue_free()
	var e2 := spawn_at("idol", player.global_position + fwd * 2.0)
	combat_frozen = true
	_debug_aim(e2.global_position + Vector3(0, 0.5, 0))
	await get_tree().create_timer(0.1).timeout
	var h := e2.hp
	w.strike()
	await get_tree().create_timer(0.5).timeout
	print("ARMS melee %s: %.0f -> %s" % [w.melee, h, ("%.0f" % e2.hp) if is_instance_valid(e2) else "slain"])
	if is_instance_valid(e2):
		_debug_aim(e2.global_position + Vector3(0, -1.5, 0))
		h = e2.hp
	w.throw_grenade()
	await get_tree().create_timer(3.5).timeout
	print("ARMS grenade: %.0f -> %s, player hp %.0f, grenades left %d" % [h, ("%.0f" % e2.hp) if is_instance_valid(e2) and e2.is_alive() else "slain", player.health, w.grenades])
	for gd in ArmsDB.GADGETS:
		w.gadget = gd
		w.charges = 2
		player.health = 50.0
		w.use_gadget()
		await get_tree().create_timer(2.0).timeout
		print("ARMS gadget %s: charges %d hp %.0f" % [gd, w.charges, player.health])
	w.shells = 0
	w._st[w.gun()].reserve = 0
	w._quiet = 10.0
	await get_tree().create_timer(12.0).timeout
	print("ARMS dry %s comes back to reserve %d" % [w.gun(), w.reserve])
	get_tree().quit()


func _debug_aim(at: Vector3) -> void:
	var d := at - player.cam.global_position
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.rotation.y = player.yaw
	player.head.rotation.x = player.pitch


func debug_loadoutshot() -> void:
	Game.plevel = 7
	Game.loadout.primary = "machine_gun"
	Game.loadout.mounts = {"machine_gun": ["red_dot", "foregrip", "ext_mag"], "shotgun": ["foregrip"]}
	player.weapon.equip_loadout()
	player.relics.refresh()
	await get_tree().create_timer(4.0).timeout
	hud.show_loadout()


## Testing aid: earns and calls each kill streak onto forms gathered before Brelm.
func debug_streaks() -> void:
	await get_tree().create_timer(1.0).timeout
	var fwd := -player.global_transform.basis.z
	for k in Streaks.ORDER:
		var es: Array = []
		for i in 5:
			es.append(spawn_at("rusher", player.global_position + fwd * (30.0 + i * 3.0) + Vector3(randf_range(-3, 3), 0, 0)))
		combat_frozen = true
		await get_tree().create_timer(0.5).timeout
		streaks_ready.append(k)
		_debug_aim(player.global_position + fwd * 36.0)
		call_streak()
		await get_tree().create_timer(14.0 if k != "gunship" else 40.0).timeout
		var alive := es.filter(func(e): return is_instance_valid(e) and e.is_alive()).size()
		print("STREAK %s: %d of 5 forms still stand, player hp %.0f" % [k, alive, player.health])
		for e in es:
			if is_instance_valid(e):
				e.queue_free()
	get_tree().quit()


## Test: the air support menu with three kinds ready.
func debug_airshot() -> void:
	streaks_ready = ["airstrike", "gunrun", "airstrike", "gunship"]
	call_streak()


## Testing aid: one great one (BOSS=boss_ash) stood still ahead, seen from the side (ROT turns it).
func debug_bossline() -> void:
	combat_frozen = true
	var fwd := -player.global_transform.basis.z
	var e := LesserSpeeb.new().setup(Game.lesser.keys()[3], OS.get_environment("BOSS"), self)
	add_child(e)
	enemies.append(e)
	e.global_position = player.global_position + fwd * float(OS.get_environment("AWAY") if OS.get_environment("AWAY") != "" else "12") + Vector3(0, float(e.spec.radius), 0)
	e.look_at(player.global_position + Vector3(0, float(e.spec.radius), 0), Vector3.UP)
	e.rotate_y(PI + float(OS.get_environment("ROT")))
	_debug_aim(e.global_position + Vector3(0, 1.0, 0))
	await get_tree().create_timer(1.0).timeout
	e.scale = Vector3.ONE
	if e._scan:
		e._scan_tick(0.0)


func debug_streakshot() -> void:
	await get_tree().create_timer(2.0).timeout
	var fwd := -player.global_transform.basis.z
	var h := Streaks._helicopter()
	add_child(h)
	h.global_position = player.global_position + fwd * 30.0 + Vector3(-8, 12, 0)
	h.look_at(player.global_position + Vector3(0, 8, 0), Vector3.UP)
	var j := Streaks._jet(true)
	add_child(j)
	j.global_position = player.global_position + fwd * 60.0 + Vector3(18, 22, 0)
	j.look_at(j.global_position + Vector3(-1, -0.2, 0.3), Vector3.UP)
	var f := Streaks._jet(false)
	add_child(f)
	f.global_position = player.global_position + fwd * 70.0 + Vector3(-25, 30, 0)
	f.look_at(f.global_position + Vector3(1, 0.1, 0.4), Vector3.UP)
	_debug_aim(player.global_position + fwd * 30.0 + Vector3(0, 12, 0))
	await get_tree().create_timer(1.0).timeout
	Arms.blast_fx(self, player.global_position + fwd * 25.0 + Vector3(6, 0.5, 0), 7.0)


func debug_appearance() -> void:
	var a := AppearanceUI.new()
	a.hud = hud
	hud.root.add_child(a)


func debug_figures() -> void:
	var fwd := -player.global_transform.basis.z
	var side := player.global_transform.basis.x
	for i in 5:
		var f := Figure.new().setup(Figure.seeded(i * 7919 + 3))
		f.arms_forward = i % 2 == 0
		add_child(f)
		f.global_position = player.global_position + fwd * 4.5 + side * (i - 2) * 1.1
		f.look_at(player.global_position, Vector3.UP)
		f.rotate_y(PI)


## Test: fellow pilgrims holding each gun, level and raised, seen from the front and the side.
func debug_heldshot() -> void:
	combat_frozen = true
	player.weapon.enabled = false
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.5
	sun.rotation = Vector3(-0.7, player.yaw + 0.5, 0)
	add_child(sun)
	var fwd := -player.global_transform.basis.z
	var side := player.global_transform.basis.x
	var gs := ["shotgun", "machine_gun", "pistol", "sniper", "minigun"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("guns="):
			gs = Array(a.substr(5).split(","))
	for i in gs.size():
		var c := Companion.new().setup(1)
		add_child(c)
		var at := player.global_position + fwd * 2.6 + side * (i - (gs.size() - 1) * 0.5) * 1.0
		var yaw: float = player.yaw + PI + [0.0, 1.57, 0.8, 1.57, -1.57][i % 5]
		c.pose([at, yaw, [0.0, 0.0, 0.0, 0.5, -0.5][i % 5], false, 1.0, "shotgun", true, false, gs[i]])
		c._label.visible = false


## Testing aid (rendered, any land): first person standing and crouched behind a low wall, with a figure
## beyond it, then friends standing, crouched and crouch-walking seen from the side and the front.
## A floor of its own is laid high over the land, so nothing else is in the way. Saves <SHOT_OUT>_*.png.
func debug_crouchshot() -> void:
	var out := OS.get_environment("SHOT_OUT")
	combat_frozen = true
	Game.toggles["soft"] = false
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	sun.rotation = Vector3(-0.8, 0.6, 0)
	add_child(sun)
	var at := player.global_position + Vector3(0, 200, 0)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.5, 0.46, 0.4)
	var floor_b := _debug_slab(at + Vector3(0, -0.25, 0), Vector3(60, 0.5, 60), grey)
	player.place(at + Vector3(0, 0.05, 0), 0.0)
	await get_tree().create_timer(0.8).timeout
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.36, 0.33, 0.3)
	var wall := _debug_slab(at + Vector3(0, 0.5, -1.2), Vector3(3.0, 1.0, 0.35), stone)
	var foe := Figure.new().setup(Figure.seeded(17))
	add_child(foe)
	foe.global_position = at + Vector3(0, 0, -8.0)
	player.pitch = -0.04
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "_fp_standing.png")
	print("CROUCHSHOT standing eye=%.2f" % (player.head.global_position.y - at.y))
	Input.action_press("soft")
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "_fp_crouched.png")
	print("CROUCHSHOT crouched eye=%.2f" % (player.head.global_position.y - at.y))
	if player.weapon:
		player.weapon.debug_aim = true
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "_fp_crouched_aim.png")
		player.weapon.debug_aim = false
	Input.action_release("soft")
	wall.free()
	foe.queue_free()
	await get_tree().create_timer(0.5).timeout
	# Friends, from 4 m: standing, crouched, and crouched walking to and fro
	hud.root.visible = false
	if player.weapon:
		player.weapon.enabled = false
	var cs := []
	for i in 3:
		var c := Companion.new().setup(1)
		add_child(c)
		c._label.visible = false
		cs.append(c)
	var spots := [-1.3, 0.0, 1.3]
	var views := [["side", 0.0, Vector3.ZERO, -PI / 2], ["front", 90.0, Vector3(4.0, 0, -4.0), -PI / 2]]
	for v in views:
		player.place(at + (v[2] as Vector3) + Vector3(0, 0.05, 0), deg_to_rad(float(v[1])))
		player.pitch = -0.12
		for f in 120:
			for i in 3:
				var z: float = -4.0 + (fmod(f * 1.3 / 60.0, 1.2) - 0.6 if i == 2 else 0.0)
				(cs[i] as Companion).pose([at + Vector3(spots[i], 0, z), float(v[3]) if i != 2 else PI, 0.0, false, 1.0, "shotgun", true, false,
					"sniper" if i == 1 else "shotgun", [], "", false, i > 0])
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "_friends_%s.png" % v[0])
	floor_b.free()
	print("CROUCHSHOT done")
	get_tree().quit()


## Testing aid: a plain block that things stand on and see against.
func _debug_slab(at: Vector3, size: Vector3, mat: Material = null) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	b.add_child(mi)
	add_child(b)
	b.global_position = at
	return b


## Test: one's own arms on a few guns and a blade, through the hold, the aim and the reload, measured every
## frame by tools/hand_check.gd: no bone stretched, no hand short of its grip, elbows and wrists and forearms
## within what an arm can do, no elbow jumping round. Prints HANDCHECK lines and a HANDFIT summary.
func debug_handfit() -> void:
	combat_frozen = true
	clear_enemies()
	Game.plevel = ArmsDB.MAX_LEVEL
	var ck: Node = load("res://tools/hand_check.gd").new()
	add_child(ck)
	await ck.run(player.weapon, ["shotgun", "pistol", "minigun", "hatchet"], ["idle", "aim", "fire", "reload", "guard"])
	get_tree().quit()


## Test: every gun laid out side on, bare above and fully fitted below.
func debug_gunshot() -> void:
	combat_frozen = true
	player.weapon.enabled = false
	hud.root.visible = false
	var cam := player.cam
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.2
	add_child(sun)
	sun.global_rotation = cam.global_rotation + Vector3(-0.5, 0.5, 0)
	var maker := Arms.new()
	var gs := ArmsDB.GUNS.keys()
	var full := "fitted" in OS.get_cmdline_user_args()
	for i in gs.size():
		var m := maker._build(gs[i], ArmsDB.GUNS[gs[i]].mounts.filter(func(x): return x != "scope") if full else [])
		cam.add_child(m)
		m.position = Vector3(-0.75 + (i % 2) * 1.5, 0.55 - (i / 2) * 0.36, -1.7)
		m.rotation.y = -PI / 2 + 0.3
	maker.free()


## Test: the top of the gun named by GUN, slice by slice along it (1 cm), as it is built with FIT= parts:
## for each slice the highest point near the middle and the middle of the points near that top, to find
## where its sights and rail truly run. Prints PROFILE lines and the eye the gun is aimed by.
func debug_gunprofile() -> void:
	var g := OS.get_environment("GUN")
	var maker := Arms.new()
	var n: Node3D = maker._build(g, Array(OS.get_environment("FIT").split(",", false)))
	add_child(n)
	var pts := PackedVector3Array()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.is_visible_in_tree() or m.mesh == null:
			continue
		var t: Transform3D = n.global_transform.affine_inverse() * m.global_transform
		for si in m.mesh.get_surface_count():
			for p in m.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				pts.append(t * p)
	print("PROFILE eye=%.4f eye_x=%.4f eye_rot=%s tip=%s n=%d" % [n.get_meta("eye", 0.0), n.get_meta("eye_x", 0.0), n.get_meta("eye_rot", Vector3.ZERO), n.get_meta("tip", Vector3.ZERO), pts.size()])
	var bins := {}
	for p in pts:
		if absf(p.x) > 0.04:
			continue
		var k := int(floor(p.z * 100.0))
		if not bins.has(k) or p.y > bins[k]:
			bins[k] = p.y
	var ks := bins.keys()
	ks.sort()
	for k in ks:
		var top: float = bins[k]
		var lo := 1.0
		var hi := -1.0
		for p in pts:
			if int(floor(p.z * 100.0)) == k and p.y > top - 0.004 and absf(p.x) <= 0.04:
				lo = minf(lo, p.x)
				hi = maxf(hi, p.x)
		print("PROFILE z=%.2f top=%.4f x=%.4f..%.4f mid=%.4f" % [k / 100.0, top, lo, hi, (lo + hi) * 0.5])
	# The whole gun's spread across, for each height band, to see where its body's middle is
	var xs := {}
	for p in pts:
		var hk := int(floor(p.y * 50.0))
		if not xs.has(hk):
			xs[hk] = [p.x, p.x]
		xs[hk][0] = minf(xs[hk][0], p.x)
		xs[hk][1] = maxf(xs[hk][1], p.x)
	var hs := xs.keys()
	hs.sort()
	for hk in hs:
		print("PROFILE y=%.2f x=%.4f..%.4f mid=%.4f" % [hk / 50.0, xs[hk][0], xs[hk][1], (xs[hk][0] + xs[hk][1]) * 0.5])
	maker.free()
	get_tree().quit()


## Test: each gun with each of its parts fitted that can be seen (sights, muzzles, grips, magazines, barrels,
## stocks), four to a picture, seen from a little above and to the side. GUNS= limits the guns; SHOT_OUT is the prefix.
## Picture aid: another pilgrim (as co-op shows them) holding each gun, from the side and from ahead, drawn flat.
## Env GUNS (comma list, all if empty), SHOT_OUT. Saves <SHOT_OUT>_<gun>_<side|front>.png.
func debug_mateshot() -> void:
	combat_frozen = true
	player.weapon.enabled = false
	hud.root.visible = false
	var cam := Camera3D.new()
	player.cam.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.3
	cam.near = 0.01
	cam.far = 20.0
	cam.make_current()
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.0
	add_child(sun)
	sun.global_rotation = cam.global_rotation + Vector3(-0.6, 0.5, 0)
	var only := OS.get_environment("GUNS").split(",", false)
	var c := Companion.new().setup(999)
	cam.add_child(c)
	await get_tree().process_frame
	c._has_pose = true
	c.visible = true
	for g in ArmsDB.GUNS.keys():
		if not only.is_empty() and not g in only:
			continue
		c._show_gun(g, [])
		c._gun.visible = true
		c._fig.hold = true
		c._fig.arms_forward = true
		for view in ["side", "front"]:
			# The camera looks down -Z: the figure stands 5 m off, side on (or facing it), its chest framed
			c.position = Vector3(0, -1.25, -5.0)
			c._to = c.global_position
			c.rotation.y = -PI / 2 if view == "side" else 0.0
			c._yaw = c.rotation.y - PI
			c._last = c.global_position
			for f in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%s_%s.png" % [OS.get_environment("SHOT_OUT"), g, view])
			print("MATESHOT %s %s" % [g, view])
	get_tree().quit()


func debug_fitshot() -> void:
	combat_frozen = true
	player.weapon.enabled = false
	hud.root.visible = false
	# Drawn flat (no depth), so what touches and what floats is read true
	var cam := Camera3D.new()
	player.cam.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.01
	cam.far = 10.0
	cam.make_current()
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.0
	add_child(sun)
	sun.global_rotation = cam.global_rotation + Vector3(-0.7, 0.6, 0)
	var maker := Arms.new()
	var only := OS.get_environment("GUNS").split(",", false)
	var seen := ["sight", "muzzle", "grip", "mag", "barrel", "stock", "light"]
	for g in ArmsDB.GUNS.keys():
		if not only.is_empty() and not g in only:
			continue
		var sets: Array = [[]]
		var ponly := OS.get_environment("PARTS").split(",", false)   # PARTS= only these parts (and the bare gun)
		for m in WArms.mounts_for(g):
			if ArmsDB.ATTACHMENTS.has(m) and ArmsDB.ATTACHMENTS[m].slot in seen and (ponly.is_empty() or m in ponly):
				sets.append([m])
		for i in sets.size():
			var slot: String = "sight" if sets[i].is_empty() else ArmsDB.ATTACHMENTS[sets[i][0]].slot
			var views := ["side"]
			if slot == "sight":
				views = ["side", "zoom", "back", "top"]
			elif slot == "muzzle" or slot == "grip":
				views = ["side", "zoom"]
			elif slot == "light":
				views = ["side", "zoom", "top"]
			var vonly := OS.get_environment("VIEWS").split(",", false)
			for view in views:
				if not vonly.is_empty() and not view in vonly:
					continue
				var gun := maker._build(g, sets[i])
				var bb := AABB()
				var first := true
				var aim := Vector3(0, 0, 0)
				for mi in gun.find_children("*", "MeshInstance3D", true, false):
					var ab: AABB = WTrees._chain(mi, gun) * (mi as MeshInstance3D).get_aabb()
					bb = ab if first else bb.merge(ab)
					first = false
					if mi.has_meta("reticle"):
						aim = WTrees._chain(mi, gun).origin
				var part := Vector3.ZERO
				for c in gun.find_children("*", "Node3D", true, false):
					if c.has_meta("bb"):
						part = WTrees._chain(c, gun).origin
				var L := clampf(bb.size.z, 0.15, 1.6)
				var at := bb.get_center()
				cam.size = maxf(L * 0.62, bb.size.y * 1.15)
				if view == "zoom":
					cam.size = 0.13
					if slot == "sight":
						at = aim if aim != Vector3.ZERO else Vector3(0, bb.end.y - 0.03, bb.get_center().z)
					elif part != Vector3.ZERO:
						at = part
						cam.size = 0.16 if slot == "muzzle" else 0.2
				cam.add_child(gun)
				match view:
					"side", "zoom":
						gun.rotation = Vector3(0, PI / 2 if slot == "light" else -PI / 2, 0)   # the light is on the left
					"back":
						gun.rotation = Vector3.ZERO
						cam.size = 0.16
						at = Vector3(0, bb.end.y - 0.05, 0)
					"top":
						gun.rotation = Vector3(PI / 2, 0, 0)
						if slot == "light" and part != Vector3.ZERO:
							at = Vector3(part.x, 0, part.z)
							cam.size = 0.3
						if slot == "sight" and aim != Vector3.ZERO:
							at = Vector3(0, 0, aim.z)
							cam.size = 0.2
				gun.position = gun.basis * -at + Vector3(0, 0, -3.0)
				for f in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s_%s_%s_%s.png" % [OS.get_environment("SHOT_OUT"), g, "bare" if sets[i].is_empty() else sets[i][0], view])
				print("FITSHOT %s %s %s" % [g, sets[i], view])
				gun.queue_free()
	maker.free()
	get_tree().quit()


## Test: the shotgun fed shell by shell, held at k= (0 to 1) so a picture catches the shell on its way in.
func debug_reloadshot() -> void:
	var g := "shotgun"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("gun="):
			g = a.substr(4)
	Game.loadout.primary = g if ArmsDB.GUNS[g].slot == "primary" else "shotgun"
	Game.loadout.secondary = g if ArmsDB.GUNS[g].slot == "secondary" else "pistol"
	player.weapon.equip_loadout()
	if player.weapon.gun() != g:
		player.weapon.swap()
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.0
	add_child(sun)
	sun.global_rotation = player.cam.global_rotation + Vector3(-0.6, 0.6, 0)
	var k := 0.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("k="):
			k = float(a.substr(2))
	player.weapon.reload_mult = 10000.0
	player.weapon.shells = 0
	player.weapon.reserve = 40
	player.weapon._start_reload()
	player.weapon._reload_t = player.weapon._reload_len * (1.0 - k)


## Test: the guns named by GUN (a comma list; the carbine and the hand cannon if none; FIT= what is fitted) in one's own
## hands, our arms drawn on them, through each of PHASES (hip, aim, fire, case, switch, rl<k> for a reload held at k): a
## picture of each saved as <SHOT_OUT>_<phase>.png (none without SHOT_OUT, or with no screen), and the arms measured at
## each: HANDCHECK lines give, per phase and arm, how far each bone is from its own length (stretch, %), the elbow's
## bend (degrees, 180 straight) and whether it bends down and out as an elbow does, the wrist's bend off its rest
## (flex and to the side, degrees; and in brackets off the forearm's own line), and how far the palm is from where it
## was sent. A last line per gun gives the worst of each over all phases. CLOSE=1 narrows the view onto the hands.
func debug_gunlook() -> void:
	while get("ready_world") == false:
		await get_tree().create_timer(0.5).timeout
	combat_frozen = true
	if hud:
		hud.root.visible = false
	var gs: Array = Array((OS.get_environment("GUN") if OS.get_environment("GUN") != "" else "carbine,hand_cannon").split(","))
	var fit: Array = Array(OS.get_environment("FIT").split(",", false))
	var phases: Array = Array((OS.get_environment("PHASES") if OS.get_environment("PHASES") != "" else "hip,aim,fire,rl0.15,rl0.3,rl0.5,rl0.7,rl0.88,switch").split(","))
	var out := OS.get_environment("SHOT_OUT") if DisplayServer.get_name() != "headless" else ""
	var w: Arms = player.weapon
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.0
	add_child(sun)
	sun.global_rotation = player.cam.global_rotation + Vector3(-0.6, 0.6, 0)
	if OS.get_environment("CLOSE") == "1":
		player.cam.fov = 45.0
	if OS.get_environment("DARK") == "1":
		# Night: no sun, the sky and ambient all but out, and the gun light on (if one is fitted)
		sun.light_energy = 0.0
		for c in find_children("*", "DirectionalLight3D", true, false):
			(c as DirectionalLight3D).light_energy = 0.0
		if env:
			env.ambient_light_energy = 0.05
			env.background_energy_multiplier = 0.05
		w.light_on = true
	for g in gs:
		Game.plevel = ArmsDB.MAX_LEVEL
		Game.loadout.primary = g if ArmsDB.GUNS[g].slot == "primary" else "shotgun"
		Game.loadout.secondary = g if ArmsDB.GUNS[g].slot == "secondary" else "pistol"
		Game.loadout.mounts = {g: fit}
		var am = Game.arms_now().get("mounts")
		if am is Dictionary:
			am[g] = fit
		w.equip_loadout()
		if w.gun() != g:
			w.swap()
		if w.gun() != g:
			# (in the waste the carried arms are the pilgrim's own: the gun is put in hand directly)
			if not w._st.has(g):
				w._st[g] = {"mag": 5, "reserve": 10}
			w.guns = [g, w.guns[w.guns.size() - 1]]
			w.cur = 0
			w._models.erase(g)
			w._show_model()
		await get_tree().create_timer(0.6, false).timeout
		var h: FPHands = w.hands
		h.debug_pose = "look"   # our arms drawn for this, though they are off in play
		var worst := {"stretch": 0.0, "elbow_min": 180.0, "elbow_max": 0.0, "flex": 0.0, "side": 0.0, "miss": 0.0, "wrong_bend": 0}
		for ph in phases:
			w.debug_aim = ph == "aim"
			w._reloading = false
			w._reload_rest(1.0)
			w.reload_mult = 1.0
			w._switch = 0.0
			w._flash_mesh.visible = false
			if ph.begins_with("rl"):
				var k := float(ph.substr(2))
				w.reload_mult = 10000.0
				w.shells = 0
				w.reserve = 40
				w._start_reload()
				# Run up to k, so what happens on the way (spent shells thrown) happens
				for i in 12:
					w._reload_t = w._reload_len * (1.0 - k * (i + 1) / 12.0)
					await get_tree().process_frame
			elif ph == "switch":
				w._switch = 0.15
			# Settle by time, not frames: a headless run's frames are far shorter
			var settle := 0.0
			while settle < (0.8 if ph == "aim" else 0.4):
				if ph == "switch":
					w._switch = 0.15
				await get_tree().process_frame
				settle += get_process_delta_time()
			if ph == "switch":
				w._switch = 0.15
			if ph == "fire" or ph == "case":
				w._quiet = 0.03
				w._flash_mesh.visible = true
				w._flash_mesh.scale = Vector3.ONE * float(w.FLASH_SIZE.get(g, 0.18))
				var tip: Vector3 = w._model.get_meta("tip")
				if w.BORES.has(g):
					tip.x += float(w.BORES[g])
				w._flash_mesh.position = w._model.transform * tip
				if ph == "case" and Arms.case_delay(g) >= 0.0:
					w._eject()
					w._eject()
				await get_tree().process_frame
			if out != "":
				# CLOSEUP=ox,oy,oz/tx,ty,tz: also seen from that point in the gun's own frame, looking at the other
				var close := OS.get_environment("CLOSEUP")
				var near: Camera3D = null
				if close != "":
					var ab := close.split("/")
					var o := ab[0].split_floats(",")
					var t := ab[1].split_floats(",") if ab.size() > 1 else PackedFloat64Array([0, 0, 0])
					var mt: Transform3D = w._model.global_transform
					near = Camera3D.new()
					near.fov = 30.0
					near.near = 0.005
					add_child(near)
					near.global_position = mt * Vector3(o[0], o[1], o[2])
					near.look_at(mt * Vector3(t[0], t[1], t[2]), mt.basis.y.normalized())
					near.current = true
					if OS.get_environment("NOHANDS") != "":
						h.set_process(false)
						h.visible = false   # the gun alone, for a part the hands would hide
					if w._model.has_meta("brk_shells"):
						for sh in w._model.get_meta("brk_shells") as Array:
							var shn := sh as MeshInstance3D
							var tt: Transform3D = mt.affine_inverse() * shn.global_transform
							var bx: AABB = tt * shn.mesh.get_aabb()
							print("SHELL %s at %s size %s" % [ph, bx.get_center(), bx.size])
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, ph])
				if near:
					near.queue_free()
					player.cam.current = true
					h.set_process(true)
			_hand_measure(w, h, ph, worst)
		w.debug_aim = false
		w._reloading = false
		w._reload_rest(1.0)
		w.reload_mult = 1.0
		h.debug_pose = ""
		print("HANDCHECK %s worst stretch=%.2f%% elbow=%.0f..%.0f wrist_flex=%.0f wrist_side=%.0f palm_miss=%.3f wrong_bend=%d" % [g, worst.stretch, worst.elbow_min, worst.elbow_max, worst.flex, worst.side, worst.miss, worst.wrong_bend])
	get_tree().quit()


## One measure of our arms as they are drawn now (see debug_gunlook).
func _hand_measure(w: Arms, h: FPHands, ph: String, worst: Dictionary) -> void:
	var sk: Skeleton3D = h._sk
	if sk == null or not h.visible:
		print("HANDCHECK %s %s no arms drawn" % [w.gun(), ph])
		return
	var p := w.hand_pose("look")
	var cam: Transform3D = player.cam.global_transform
	var gp := func(b: int) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(b).origin
	var gr := func(b: int) -> Vector3: return sk.global_transform * sk.get_bone_global_rest(b).origin
	for sd in ["R", "L"]:
		var d: Dictionary = h._side[sd]
		var S: Vector3 = gp.call(d.arm)
		var E: Vector3 = gp.call(d.elbow)
		var W: Vector3 = gp.call(d.wrist)
		var l1: float = (gr.call(d.arm) as Vector3).distance_to(gr.call(d.elbow))
		var l2: float = (gr.call(d.elbow) as Vector3).distance_to(gr.call(d.wrist))
		var stretch: float = maxf(absf(S.distance_to(E) / l1 - 1.0), absf(E.distance_to(W) / l2 - 1.0)) * 100.0
		var elbow := rad_to_deg((S - E).angle_to(W - E))
		# An elbow bends down and out, never up or in across the body
		var mid := (S + W) * 0.5
		var off_c: Vector3 = cam.basis.inverse() * (E - mid)
		var out_ok := off_c.x * (1.0 if sd == "R" else -1.0) > -0.02
		var down_ok := off_c.y < 0.02
		# The wrist: the hand's line off the forearm's, against the same at rest
		var names := {}
		for i in sk.get_bone_count():
			var nm := sk.get_bone_name(i)
			if nm.begins_with(sd + "_"):
				names[nm.get_slice("_", 1)] = i
		var Hn := FPHands._frame((gp.call(names.middle1) as Vector3) - W, (gp.call(names.point1) as Vector3) - (gp.call(names.pink1) as Vector3), sd)
		var Hr := FPHands._frame((gr.call(names.middle1) as Vector3) - (gr.call(d.wrist) as Vector3), (gr.call(names.point1) as Vector3) - (gr.call(names.pink1) as Vector3), sd)
		var u_n: Vector3 = Hn.inverse() * (W - E).normalized()
		var u_r: Vector3 = Hr.inverse() * ((gr.call(d.wrist) as Vector3) - (gr.call(d.elbow) as Vector3)).normalized()
		var flex := rad_to_deg(atan2(u_n.z, u_n.x) - atan2(u_r.z, u_r.x))
		var side := rad_to_deg(atan2(u_n.y, u_n.x) - atan2(u_r.y, u_r.x))
		var palm: Vector3 = W + sk.global_transform.basis * (sk.get_bone_global_pose(d.wrist).basis.orthonormalized() * (d.palm as Vector3))
		var miss: float = palm.distance_to(p[sd].at) if p.has(sd) else -1.0
		# (and the same against the forearm's own line, as the bones have no bend at the wrist at rest)
		var flex_abs := rad_to_deg(atan2(u_n.z, u_n.x))
		var side_abs := rad_to_deg(atan2(u_n.y, u_n.x))
		print("HANDCHECK %s %s %s stretch=%.2f%% elbow=%.0f out=%s down=%s wrist_flex=%.0f wrist_side=%.0f (line %.0f/%.0f) palm_miss=%.3f" % [w.gun(), ph, sd, stretch, elbow, out_ok, down_ok, flex, side, flex_abs, side_abs, miss])
		worst.stretch = maxf(worst.stretch, stretch)
		worst.elbow_min = minf(worst.elbow_min, elbow)
		worst.elbow_max = maxf(worst.elbow_max, elbow)
		worst.flex = maxf(worst.flex, absf(flex))
		worst.side = maxf(worst.side, absf(side))
		worst.miss = maxf(worst.miss, miss)
		worst.wrong_bend += 0 if out_ok and down_ok else 1


## Test: looking down the sights of the gun named by gun=, with fit= listing what is on it.
func debug_aimshot() -> void:
	combat_frozen = true
	var g := "shotgun"
	var fit: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("gun="):
			g = a.substr(4)
		if a.begins_with("fit="):
			fit = Array(a.substr(4).split(","))
		if a.begins_with("turn="):
			player.yaw += float(a.substr(5))
	Game.plevel = ArmsDB.MAX_LEVEL
	if "waste" in OS.get_cmdline_user_args():
		Game.wasteland = true   # the waste's build: a sniper rifle without its scope
	Game.loadout.primary = g if ArmsDB.GUNS[g].slot == "primary" else "shotgun"
	Game.loadout.secondary = g if ArmsDB.GUNS[g].slot == "secondary" else "pistol"
	Game.loadout.mounts = {g: fit}
	player.weapon.equip_loadout()
	if player.weapon.gun() != g:
		player.weapon.swap()
	player.weapon.debug_aim = not "hip" in OS.get_cmdline_user_args()
	if "flash" in OS.get_cmdline_user_args():
		var w = player.weapon
		w._flash_mesh.visible = true
		w._flash_mesh.scale = Vector3.ONE * float(w.FLASH_SIZE.get(g, 0.18))
	var sun := DirectionalLight3D.new()
	sun.light_energy = 2.0
	add_child(sun)
	sun.global_rotation = player.cam.global_rotation + Vector3(-0.6, 0.6, 0)


func debug_scanshot() -> void:
	combat_frozen = true
	var fwd := -player.global_transform.basis.z
	var side := player.global_transform.basis.x
	var ks: Array = LesserSpeeb.SCANS.keys()
	for i in ks.size():
		var e := LesserSpeeb.new().setup(Game.lesser.keys()[i % Game.lesser.size()], ks[i], self)
		add_child(e)
		enemies.append(e)
		e.global_position = player.global_position + fwd * (5.0 + i * 4.0) + side * (i - 1) * 1.2 + Vector3(0, 1.0, 0)
		e.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)
		e.rotate_y(PI)


func debug_catshot() -> void:
	combat_frozen = true
	var fwd := -player.global_transform.basis.z
	var side := player.global_transform.basis.x
	var ks: Array = ["rusher", "idol", "spitter"]
	if OS.get_environment("CATS") != "":
		ks = Array(OS.get_environment("CATS").split(","))
	for i in 3:
		var e := LesserSpeeb.new().setup(Game.lesser.keys()[(i * 17 + 5) % Game.lesser.size()], ks[i], self)
		add_child(e)
		enemies.append(e)
		var spread := float(OS.get_environment("SPREAD")) if OS.get_environment("SPREAD") != "" else 1.1
		var away := float(OS.get_environment("AWAY")) if OS.get_environment("AWAY") != "" else 2.6
		e.global_position = player.global_position + fwd * away + side * (i - 1) * spread + Vector3(0, 1.5, 0)
		e.look_at(player.global_position + Vector3(0, 1.5, 0), Vector3.UP)
		e.rotate_y(PI + float(OS.get_environment("ROT")))


## Test: an unseen form must hold still while looked upon and come on when the eye turns away.
func debug_unseen() -> void:
	await get_tree().create_timer(1.0).timeout
	var fwd := -player.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var sp = open_spot_near(player.global_position, 14.0, 20.0)
	var e := spawn_at("unseen", sp if sp != null else player.global_position + fwd * 18.0 + Vector3(0, 1.5, 0))
	fwd = (e.global_position - player.global_position) * Vector3(1, 0, 1)
	fwd = fwd.normalized()
	_debug_aim(e.global_position)
	await get_tree().create_timer(2.0).timeout
	var a := e.global_position
	await get_tree().create_timer(2.0).timeout
	var watched_move := e.global_position.distance_to(a)
	print("UNSEEN frozen=%s targets=%d watched=%s" % [combat_frozen, targets().size(), e._watched])
	_debug_aim(player.global_position - fwd * 10.0 + Vector3(0, 1.5, 0))
	await get_tree().create_timer(1.5).timeout
	var b := e.global_position
	print("UNSEEN after turn watched=%s vel=%s et=%s idle=%s" % [e._watched, e.velocity, enemy_time, nearest_target(e.global_position)])
	await get_tree().create_timer(0.8).timeout
	var away_move := e.global_position.distance_to(b) if is_instance_valid(e) else -1.0
	print("UNSEEN watched_move=%.2f away_move=%.2f dist=%.1f" % [watched_move, away_move, e.global_position.distance_to(player.global_position) if is_instance_valid(e) else -1.0])
	get_tree().quit()


func debug_unseenshot() -> void:
	combat_frozen = true
	var fwd := -player.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var e := spawn_at("unseen", player.global_position + fwd * 4.0 + player.global_transform.basis.x * 0.8 + Vector3(0, 1.4, 0))
	e.look_at(player.global_position + Vector3(0, 1.4, 0), Vector3.UP)
	e.rotate_y(PI)
	var f := spawn_at("unseen", player.global_position + fwd * 12.0 - player.global_transform.basis.x * 3.0 + Vector3(0, 1.4, 0))
	f.look_at(player.global_position + Vector3(0, 1.4, 0), Vector3.UP)
	f.rotate_y(PI)



## The ground breaking about a great one: a ring of dust running outward.
func _w_slam_fx(at: Vector3, r: float) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.0
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.55, 0.45, 0.38, 0.7)
	ring.material_override = m
	add_child(ring)
	ring.global_position = at - Vector3(0, 1.2, 0)
	ring.scale = Vector3(1, 0.3, 1)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(r, 0.6, r), 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.6)
	tw.chain().tween_callback(ring.queue_free)
	if player and player.global_position.distance_to(at) < r * 2.5:
		player.shake(0.8)


## A warning on the ground of where a great one's blow will fall. kind 0: a ring, 1: a lane
## (angle and half width given), 2: a burning circle. It fills in as the blow draws near.
var marks_seen := {}   ## warnings shown, by kind, for the tests


## The warnings of the far forms' ways (see FoeTraits): [sound, loudness, pitch, colour of the puff (none if clear)].
const TELLS := {
	"phase": ["glitch", -3.0, 0.75, Color(0.75, 0.7, 0.95, 0.7)],
	"burrow": ["crumble", 0.0, 0.6, Color(0.5, 0.44, 0.36, 0.85)],
	"vent": ["hiss", -5.0, 0.5, Color(0.92, 0.93, 0.95, 0.6)],
	"ravens": ["critter_2", 0.0, 0.6, Color(0.05, 0.05, 0.06, 0.9)],
	"choir": ["choir", -8.0, 1.4, Color(0, 0, 0, 0)],
	"stealth": ["cloth", -4.0, 0.8, Color(0, 0, 0, 0)],
	"mire": ["drink", -2.0, 0.55, Color(0.2, 0.24, 0.14, 0.8)],
	"lure": ["lantern", -6.0, 1.4, Color(0.6, 0.95, 0.6, 0.7)],
}
var tells_seen := {}


## Everyone: a far form's warning, where its way is about to happen.
func _w_tell(what: String, at: Vector3) -> void:
	if not TELLS.has(what):
		return
	tells_seen[what] = int(tells_seen.get(what, 0)) + 1
	var tl: Array = TELLS[what]
	sfx(tl[0], tl[1], at, tl[2])
	var c: Color = tl[3]
	if c.a <= 0.0 or Net.dedicated:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 24
	p.lifetime = 1.4
	p.explosiveness = 0.5
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, -0.6, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.8
	var qm := QuadMesh.new()
	qm.size = Vector2(0.35, 0.35)
	# Soft round puffs that fade near the eye (the waste's weather flecks' own shader), in the tell's colour
	var m := ShaderMaterial.new()
	m.shader = load("res://world/weather_fleck.gdshader")
	qm.material = m
	p.color = c
	p.mesh = qm
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	add_child(p)
	p.global_position = at
	get_tree().create_timer(2.0, false).timeout.connect(p.queue_free)


func _w_warn(at: Vector3, r: float, t: float, kind: int, angle := 0.0, half := 1.0) -> void:
	marks_seen[kind] = int(marks_seen.get(kind, 0)) + 1
	if Game.film_ms > 0.0:
		return   # (the trailer shows the blow, not its mark on the ground)
	var y := at.y
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 6, 0), at - Vector3(0, 12, 0), 1))
	if not hit.is_empty():
		y = hit.position.y
	var tr = get("terrain")
	if tr != null and tr.has_method("height_at"):
		y = maxf(y, tr.height_at(at.x, at.z))
	if Stain.has_decals() and not Net.dedicated:
		# pressed into the ground, a fill running out to its edge as the blow gathers (WarnMark)
		var ground := func(x: float, z: float) -> float:
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + 6.0, z), Vector3(x, y - 12.0, z), 1))
			var g: float = h.position.y if not h.is_empty() else y
			if tr != null and tr.has_method("height_at"):
				g = maxf(g, tr.height_at(x, z))
			return g
		WarnMark.make(self, at, r, t, kind, angle, half, ground)
		return
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = [Color(1.0, 0.45, 0.15, 0.2), Color(1.0, 0.2, 0.15, 0.2), Color(1.0, 0.35, 0.05, 0.2)][kind]
	if kind == 1:
		var q := PlaneMesh.new()
		q.size = Vector2(half * 2.0, r * 2.0)
		mi.mesh = q
		mi.rotation.y = angle
	else:
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = 0.6
		c.radial_segments = 40
		mi.mesh = c
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(at.x, y + (0.15 if kind == 1 else 0.0), at.z)
	var tw := create_tween()
	tw.tween_property(m, "albedo_color:a", 0.6, t * 0.85).set_ease(Tween.EASE_IN)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.25)
	tw.tween_callback(mi.queue_free)


## A gunman's tracer: a thin line of light from its muzzle to where the shot went.
func _w_tracer(a: Vector3, b: Vector3) -> void:
	if a.distance_to(b) < 0.1:
		return
	# A shot at the eye stops short of it: a line of light ending in the eye filled the view with a pale sheet
	var cam := get_viewport().get_camera_3d()
	if cam and Geometry3D.get_closest_point_to_segment(cam.global_position, a, b).distance_to(cam.global_position) < 1.0:
		var to_cam := cam.global_position - a
		var along := to_cam.dot((b - a).normalized())
		if along > 0.0:
			b = a + (b - a).normalized() * maxf(along - 2.5, 0.0)
		if a.distance_to(b) < 0.5:
			return
	var mi := Arms.light_line(a.distance_to(b), Color(1.0, 0.85, 0.5, 0.9))
	add_child(mi)
	mi.global_position = (a + b) * 0.5
	mi.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3(0.2, 0.2, 1.0), 0.12)
	tw.tween_callback(mi.queue_free)


## A gunman takes aim: a bright glint at its muzzle, the warning before the burst.
func _w_glint(id: int) -> void:
	var e = foes.get(id)
	if not is_instance_valid(e) or e._fb == null or e._fb.muzzle == null:
		return
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.4)
	l.light_energy = 3.0
	l.omni_range = 2.0
	e._fb.muzzle.add_child(l)
	var spark := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	spark.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.95, 0.7)
	spark.material_override = m
	e._fb.muzzle.add_child(spark)
	sfx("draw", -8, e.global_position, 1.3)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.75)
	tw.tween_callback(l.queue_free)
	tw.tween_callback(spark.queue_free)


func _w_boss_wroth(b: String) -> void:
	if hud and LesserSpeeb.BOSSES.has(b):
		hud.notify("%s grows wroth. Its ways come quicker." % LesserSpeeb.BOSSES[b].name)


## The great one nearest this pilgrim, for the bar across the top of the sight.
func _boss_watch() -> void:
	var best = null
	var bd := 70.0
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.boss != "":
			var d: float = e.global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = e
	hud.boss_bar(LesserSpeeb.BOSSES[best.boss].name if best else "", best.hp_frac if best else 0.0)


## Testing aid: throws a fire bottle ahead and saves pictures of it burning: at the burst, then on through
## its life to the char it leaves. firemode= takes night, slope and foe (a form stood in the fire).
func debug_firenade() -> void:
	while get("ready_world") == false:
		await get_tree().create_timer(1.0).timeout
	var mode := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("firemode="):
			mode = a.substr(9)
	if has_method("_debug_home"):
		await call("_debug_home")
	await get_tree().create_timer(1.0).timeout
	if get("clock") != null:
		set("clock", 22.5 if "night" in mode else 13.0)
		call("_apply_time", true)
	var space := get_world_3d().direct_space_state
	var down := func(p: Vector3) -> Vector3:
		var g := FirePool.ground(space, p + Vector3.UP * 60.0, p + Vector3.DOWN * 60.0)
		return p if g.is_empty() else g[0]
	var at := player.global_position
	var yaw := player.rotation.y
	if "slope" in mode:
		# A hillside near: stand on it looking along it, so the fire lies across the slope
		var best := -1.0
		var c0 := player.global_position
		for ring in range(1, 14):
			for k in 16:
				var a2 := k * TAU / 16.0
				var p: Vector3 = c0 + Vector3(cos(a2), 0, sin(a2)) * ring * 10.0
				var gx: float = (down.call(p + Vector3(1, 0, 0)).y - down.call(p - Vector3(1, 0, 0)).y) * 0.5
				var gz: float = (down.call(p + Vector3(0, 0, 1)).y - down.call(p - Vector3(0, 0, 1)).y) * 0.5
				var sl := Vector2(gx, gz).length()
				if sl > 0.3 and sl < 0.7 and sl > best:
					best = sl
					var along := Vector3(-gz, 0, gx).normalized()
					at = p - along * 9.0
					yaw = atan2(-along.x, -along.z)
		print("FIRENADE slope=%.2f" % best)
	at = down.call(at) + Vector3.UP * 0.2
	player.place(at, yaw)
	await get_tree().create_timer(0.8).timeout
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var foe: Node3D = null
	if "foe" in mode:
		var fp: Vector3 = down.call(player.global_position + fwd * 8.5 + fwd.cross(Vector3.UP) * 0.8)
		foe = spawn_at("hollow", fp)
		foe.set_physics_process(false)
		foe.hp = 100000.0
		foe.max_hp = 100000.0
	Game.main.hud.visible = false
	var wp: Arms = player.weapon
	wp.grenade = "incendiary"
	wp.grenades = 3
	player.pitch = -0.3
	await get_tree().process_frame
	await get_tree().process_frame
	wp.throw_grenade()
	var bottle: Node = null
	for c in get_children():
		if c is Arms.Thrown:
			bottle = c
	var t := 0.0
	while is_instance_valid(bottle) and t < 3.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		player.pitch = lerpf(player.pitch, -0.25, 0.1)
	print("FIRENADE burst after %.2f s" % t)
	player.pitch = -0.25
	var tag := mode.replace(",", "_") if mode != "" else "day"
	var shot := 0
	var last := 0.0
	for w in [0.15, 0.45, 1.0, 4.0, 6.6, 8.2, 12.0]:
		await get_tree().create_timer(w - last, false).timeout
		last = w
		get_viewport().get_texture().get_image().save_png("user://fire_%s_%d.png" % [tag, shot])
		print("FIRENADE shot %d at %.2f fps=%d burning=%s" % [shot, w, Engine.get_frames_per_second(), foe != null and foe.has_meta("ablaze")])
		shot += 1
	get_tree().quit()
