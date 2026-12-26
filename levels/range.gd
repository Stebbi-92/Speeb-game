extends Level
## The shooting range: a long flat field for trying arms. Steel and wood targets stand in rows from 25 to 1000
## metres; the guns never run dry and electronic earmuffs are worn from the start. At the range desk on the
## firing line one may choose any gun and part, change what is over the ears, and set out foes (the Unlit, who
## are the waste's bandits, and the lesser forms) at a distance, still or free. Every hit is told in the log at
## the right: on steel and wood, the round's flight; on a foe, what it did to it (the wound model's report when
## scripts/anatomy.gd is there, else the harm and what is left).
## Not a place of the story: it is a test ground, reached from the main menu.

const ROWS := [25, 50, 100, 150, 200, 300, 400, 500, 600, 700, 800, 900, 1000]
## Each row's targets, left to right: [kind, name, x across the row at 100 m]
const SET := [["gong", "Steel gong", -15.0], ["plate", "Steel plate", -9.0], ["torso", "Steel silhouette", -3.0],
	["bull", "Wood bullseye", 3.0], ["cutout", "Wood silhouette", 9.0], ["boards", "Pine boards", 15.0]]
## The foes the desk can set out: the Unlit (people; the waste's bandits) and the lesser forms
const BANDITS := ["unlit_gun", "unlit_blade", "unlit_brute", "unlit_mark", "unlit_flame"]
const FORMS := ["rusher", "spitter", "idol", "swarm", "mite", "spider", "brute", "howler", "bloater", "lurker", "hollow",
	"saltbone", "saltrifle", "vigil", "warden", "deacon", "drowned", "wisp", "knight", "elite", "colossus"]
const DESK_X := -14.0     ## the range desk stands at the left end of the line
const LINE_Z := 0.0       ## the firing line; the range runs down -Z from it
const LOG_N := 9          ## lines kept in the hit log

var reach := 1600.0       ## (Arms.spec) rounds fly this far here, not just their gun's usual reach
var free_ammo := true     ## (Net.unlimited_ammo)
var ears_kept := true     ## (WEars.kept)
var foes_hurt := false    ## whether a foe set out can harm the pilgrim
var foe_dist := 50.0      ## where the next foe is set out
var targets_all: Array = []
var _log: Array = []
var _log_label: Label
var _head_label: Label
var _loadout_was := {}
var _wounds := {}         ## foe -> the wound model's last report on it (Anatomy.on_wound)
var _anatomy: GDScript = null
var desk: Control = null


func build() -> void:
	numeral = ""
	place = "The Shooting Range"
	combat = false            # no gatherings come; foes are only those set out at the desk
	spiders = false
	_loadout_was = Game.loadout.duplicate(true)
	Game.all_arms = true
	Game.loadout["wear"] = {"ears": "electronic_earmuffs"}
	setup_env(Color(0.36, 0.52, 0.78), Color(0.80, 0.83, 0.84), Color(0.42, 0.39, 0.33), Color(0.78, 0.81, 0.84), 0.00025, 0.6)
	add_sun(Vector3(-48, 35, 0), Color(1.0, 0.96, 0.88), 1.3)
	sun.directional_shadow_max_distance = 200
	kill_y = -30
	_lay_ground()
	_lay_line()
	for d in ROWS:
		_lay_row(float(d))
	ambient("amb_birds", -18)
	ambient("wind", -22)
	spawn_pos = Vector3(0, 0.1, LINE_Z + 1.5)
	spawn_yaw = 0.0
	if ResourceLoader.exists("res://scripts/anatomy.gd"):
		_anatomy = load("res://scripts/anatomy.gd")
		if _anatomy.get("on_wound") != null:
			_anatomy.set("on_wound", _on_wound)


func intro() -> void:
	_make_log()
	hud.set_objective("At the range desk (%s on the bench): arms, hearing and foes" % Game.key_text("interact"))
	await hud.title_card("", place)


func _exit_tree() -> void:
	if _anatomy and _anatomy.get("on_wound") != null:
		_anatomy.set("on_wound", Callable())
	Game.all_arms = false
	Game.loadout = _loadout_was
	Game.save()
	if is_instance_valid(_log_label):
		_log_label.get_parent().queue_free()
	super._exit_tree()


func trial_tick(_delta: float) -> void:
	# No one falls here: struck down (or struck at all, while foes may not hurt), the pilgrim is whole again
	if player.health <= 0.0 or (player.health < player.max_health and not foes_hurt):
		if player.health <= 0.0:
			_tell("You fell. The range sets you back on your feet.")
		player.health = player.max_health
		hud.set_health(1.0, foes_hurt)


## Whether a foe set out can harm the pilgrim (Level.damage_player harms only where there is combat). No
## gatherings come either way: _combat_tick is the range's own.
func let_foes_hurt(on: bool) -> void:
	foes_hurt = on
	combat = on
	hud.set_health(player.health / player.max_health, on)


func _combat_tick(_delta: float) -> void:
	enemies = enemies.filter(func(e): return is_instance_valid(e))


func fail(message: String, _sound := "deny") -> void:
	_tell(message)   # nothing is failed at the range


# ---- The land ----

func _lay_ground() -> void:
	var grass := mat(Color(0.36, 0.42, 0.24), 0.95, 0.4, 0.05)
	box(Vector3(0, -0.5, -520), Vector3(700, 1, 1240), grass)
	# The berms: low walls of earth along both sides, and a high one behind the last row to stop the rounds
	var earth := mat(Color(0.45, 0.37, 0.27), 0.95, 0.5, 0.08)
	box(Vector3(-110, 2.5, -520), Vector3(12, 5, 1160), earth)
	box(Vector3(110, 2.5, -520), Vector3(12, 5, 1160), earth)
	box(Vector3(0, 14, -1090), Vector3(260, 28, 40), earth)
	# Mown lanes down to each row, a lighter green
	var mown := mat(Color(0.43, 0.49, 0.29), 0.95, 0.3, 0.05)
	box(Vector3(0, 0.005, -500), Vector3(80, 0.01, 1000), mown, false)


func _lay_line() -> void:
	var gravel := mat(Color(0.62, 0.60, 0.55), 0.95, 0.5, 0.3)
	box(Vector3(0, 0.03, LINE_Z + 3.0), Vector3(30, 0.06, 8), gravel)
	var wood := mat(Color(0.55, 0.40, 0.26), 0.85, 0.3, 0.4)
	var white := mat(Color(0.93, 0.93, 0.91), 0.6, 0.05)
	# The benches along the line, to rest a rifle on
	for x in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		box(Vector3(x, 0.85, LINE_Z), Vector3(1.6, 0.08, 0.8), wood)
		for sx in [-0.7, 0.7]:
			box(Vector3(x + sx, 0.42, LINE_Z), Vector3(0.08, 0.84, 0.7), wood)
	# The range desk in the middle, white, with its sign
	var top := box(Vector3(DESK_X, 0.88, LINE_Z), Vector3(2.0, 0.08, 0.9), white)
	for sx in [-0.9, 0.9]:
		box(Vector3(DESK_X + sx, 0.43, LINE_Z), Vector3(0.1, 0.86, 0.8), wood)
	box(Vector3(DESK_X, 1.4, LINE_Z - 0.3), Vector3(1.4, 0.34, 0.04), white, false)
	label3d("RANGE DESK", Vector3(DESK_X, 1.4, LINE_Z - 0.27), 0.3, Color(0.2, 0.2, 0.2))
	interact_area(top.position + Vector3(0, 0.3, 0.3), 1.6, "Open the range desk", open_desk, 0.0, false)
	# The line itself, painted on the gravel
	box(Vector3(0, 0.065, LINE_Z - 0.6), Vector3(30, 0.01, 0.12), white, false)


## One row of targets at d metres, set wider and made larger the further out it is, and its sign.
func _lay_row(d: float) -> void:
	var k := 0.45 + d / 600.0                 # how much larger than at the near rows
	var wide := 0.5 + d / 400.0               # how far apart along the row
	var z := LINE_Z - d
	for s in SET:
		var t := Target.new()
		t.level = self
		t.kind = s[0]
		t.nick = s[1]
		t.dist = d
		t.k = k
		t.position = Vector3(float(s[2]) * wide, 0.0, z)
		add_child(t)
		targets_all.append(t)
	var post := mat(Color(0.30, 0.26, 0.22), 0.9, 0.3)
	var sx := -21.0 * wide
	box(Vector3(sx, 1.2 * k, z), Vector3(0.12 * k, 2.4 * k, 0.12 * k), post)
	box(Vector3(sx, 2.4 * k, z + 0.07 * k), Vector3(1.3 * k, 0.6 * k, 0.04), mat(Color(0.95, 0.85, 0.2), 0.7, 0.05), false)
	label3d("%d m" % int(d), Vector3(sx, 2.4 * k, z + 0.1 * k), 0.42 * k, Color(0.1, 0.1, 0.1))
	if d >= 100.0:
		interact_area(Vector3(sx, 1.0, z + 1.0), 1.4, "Back to the firing line", back_to_line, 0.0, false)


func back_to_line() -> void:
	player.place(spawn_pos, spawn_yaw)


## Walks the pilgrim out to stand a few metres before the row at d.
func go_to_row(d: float) -> void:
	player.place(Vector3(-21.0 * (0.5 + d / 400.0) + 1.5, 0.1, LINE_Z - d + 6.0), 0.0)


## Takes every mark off the targets and stills them.
func clean_targets() -> void:
	for t in targets_all:
		t.clean()
	_tell("The targets are painted over.")


# ---- Foes ----

## Sets a foe of this kind out on the middle of the range, foe_dist from the line.
func set_out(kind: String) -> LesserSpeeb:
	var p := Vector3(randf_range(-2.0, 2.0), 0.2, LINE_Z - foe_dist)
	var e := spawn_at(kind, p)
	_tell("%s set out at %d m%s." % [_foe_name(e), int(foe_dist), "" if not combat_frozen else ", holding still"])
	return e


func clear_foes() -> void:
	var n := 0
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
			n += 1
	enemies.clear()
	foes.clear()
	_wounds.clear()
	_tell("%d foes taken off the range." % n)


func _foe_name(e) -> String:
	var spec: Dictionary = LesserSpeeb.KINDS.get(str(e.get("kind")), {})
	return str(spec.get("name", e.get("kind")))


func _on_wound(who, rep) -> void:
	_wounds[who] = rep


## (Arms.deal) A blow or shot landed on something here: on a target or a foe. Told in the log.
func range_hit(t, dmg: float, full: bool, head: bool, hp0, harm: String) -> void:
	var info: Dictionary = Arms.hit_info
	var shot: bool = harm in ["bullet", "shot"] and int(info.get("frame", -1)) == Engine.get_process_frames()
	var flight := ""
	if shot:
		flight = _flight_text(info)
	if t is Target:
		_tell("%d m  %s: hit%s" % [int(t.dist), t.nick, ("  ·  " + flight) if flight != "" else ""])
		return
	if not (t is LesserSpeeb):
		return
	var parts: Array = []
	var rep = _wounds.get(t)
	_wounds.erase(t)
	if rep is Dictionary:
		parts.append(_wound_text(rep))
	else:
		# Before the wound model: the harm dealt and what is left of it
		parts.append(("head, " if head else "") + "%.0f harm" % dmg + ("" if shot or harm in ["bullet", "shot", ""] else " (%s)" % harm))
		var hp1 = t.get("hp")
		if hp0 != null and hp1 != null:
			parts.append("%.0f → %.0f of %.0f" % [float(hp0), maxf(float(hp1), 0.0), float(t.get("max_hp"))])
		if float(t.get("plate")) > 0.0:
			parts.append("plate %.0f left" % float(t.get("plate")))
		if not full:
			parts.append("turned aside by plate or guard")
	if t.has_method("is_alive") and not t.is_alive():
		parts.append("slain")
	var dist := player.global_position.distance_to((t as Node3D).global_position)
	_tell("%s, %d m: %s%s" % [_foe_name(t), int(info.get("dist", dist)) if shot else int(dist), ", ".join(parts),
		("  ·  " + flight) if flight != "" else ""])


## The wound model's report (Anatomy.Body.report) in a line: what each round went through, and the body after.
func _wound_text(rep: Dictionary) -> String:
	var out: Array = []
	for w in rep.get("ways", []):
		var bits: Array = []
		for o in w.get("organs", []):
			bits.append(str(o))
		for key in ["bone", "artery"]:
			var x = w.get(key)
			if x is String and x != "":
				bits.append(x)
			elif x is bool and x:
				bits.append(key)
		if bits.is_empty():
			bits.append("flesh")
		if w.has("deep"):
			bits.append("%.0f cm deep" % (float(w.deep) * 100.0))
		out.append(" ".join(bits))
	var s := "; ".join(out) if not out.is_empty() else str(rep.get("kind", "struck"))
	var after: Array = []
	if rep.has("bleeds") and float(rep.bleeds) > 0.0:
		after.append("bleeds %.1f%%/s" % (float(rep.bleeds) * 100.0))
	if rep.has("blood"):
		after.append("blood %.0f%%" % (float(rep.blood) * 100.0))
	if rep.has("air") and float(rep.air) < 1.0:
		after.append("air %.0f%%" % (float(rep.air) * 100.0))
	if rep.get("back", false):
		after.append("legs gone")
	if float(rep.get("out_t", 0.0)) > 0.0:
		after.append("stunned %.1fs" % float(rep.out_t))
	if rep.get("faint", false):
		after.append("fainted")
	if rep.get("nerve", false):
		after.append("dropped at once")
	if rep.get("dead", false):
		after.append("dead")
	return s + ((" (" + ", ".join(after) + ")") if not after.is_empty() else "")


## How the round got there: its speed and energy as it struck, and how long it flew.
func _flight_text(info: Dictionary) -> String:
	var g := str(info.get("gun", ""))
	var v := float(info.get("v", 0.0))
	var row := Calibres.row(g)
	var bits: Array = ["%.0f m/s" % v]
	if row.has("mass_g"):
		var e := 0.5 * float(row.mass_g) * 0.001 * v * v
		bits.append(("%.2f kJ" % (e / 1000.0)) if e >= 1000.0 else ("%.0f J" % e))
	if Calibres.has(g):
		var fl: Array = Calibres.flight(g, Calibres.speed(g, Game.mounts_of(g)), float(info.get("dist", 0.0)))
		bits.append("%.2f s" % float(fl[1]))
	return "  ".join(bits)


# ---- The log ----

func _make_log() -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.02, 0.55)
	sb.set_content_margin_all(12)
	sb.set_corner_radius_all(4)
	p.add_theme_stylebox_override("panel", sb)
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.position = Vector2(-700, 90)
	p.custom_minimum_size = Vector2(680, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	p.add_child(v)
	_head_label = hud._label("", 16, hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	v.add_child(_head_label)
	_log_label = hud._label("Hits are told here.", 15, hud.PALE, HORIZONTAL_ALIGNMENT_LEFT)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.custom_minimum_size = Vector2(656, 0)
	v.add_child(_log_label)
	hud.root.add_child(p)
	_show_head()


func _show_head() -> void:
	if not is_instance_valid(_head_label):
		return
	var ears := str(Game.loadout.get("wear", {}).get("ears", ""))
	_head_label.text = "Range log   ·   Hearing: %s   ·   Foes %s, %s" % [WArms.WEAR[ears].name if WArms.WEAR.has(ears) else "bare ears",
		"hold still" if combat_frozen else "move", "can hurt you" if foes_hurt else "cannot hurt you"]


## A line in the range log (and printed, for the headless checks).
func _tell(text: String) -> void:
	_log.push_front(text)
	if _log.size() > LOG_N:
		_log.resize(LOG_N)
	if is_instance_valid(_log_label):
		_log_label.text = "\n".join(_log)
	_show_head()
	if OS.get_cmdline_user_args().size() > 0:
		print("RANGE ", text)


# ---- The desk ----

func open_desk() -> void:
	if is_instance_valid(desk):
		return
	desk = load("res://scripts/range_desk.gd").new()
	desk.site = self
	desk.hud = hud
	hud.root.add_child(desk)
	player.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	await desk.tree_exited
	if not is_inside_tree():
		return
	get_tree().paused = false
	player.input_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if player.weapon:
		player.weapon.hold_fire = true
	_show_head()


## Puts this on the ears (or "" for nothing), as the desk asks.
func wear_ears(id: String) -> void:
	if not Game.loadout.get("wear") is Dictionary:
		Game.loadout["wear"] = {}
	if id == "":
		Game.loadout.wear.erase("ears")
	else:
		Game.loadout.wear["ears"] = id
	WEars.of(self).clear()
	_show_head()


## The gun in hand's drop at each row, held level and zeroed as it is: [metres, drop below the line (cm), mrad, s, m/s],
## or [metres] alone where the round is spent before it gets there.
func drop_card() -> Array:
	var out: Array = []
	if player == null or player.weapon == null:
		return out
	var g: String = player.weapon.gun()
	if not Calibres.has(g):
		return out
	var v0 := Calibres.speed(g, Game.mounts_of(g))
	var lift := Calibres.zero_lift(g, v0)
	for d in ROWS:
		var fl: Array = Calibres.flight(g, v0, float(d))
		if float(fl[1]) >= 7.9 or float(fl[2]) < 40.0:
			out.append([d])   # spent before it gets there (Arms.Slug falls out of the air under 40 m/s)
			continue
		var below := float(fl[0]) - tan(lift) * float(d)
		out.append([d, below * 100.0, below / float(d) * 1000.0, float(fl[1]), float(fl[2])])
	return out


# ---- Testing aid (tools/test.sh: level=13 call=debug_range) ----

func debug_range() -> void:
	await get_tree().create_timer(1.0).timeout
	var ok_ammo := Net.unlimited_ammo()
	var ok_ears := WEars.kept() and str(WEars.worn().get("mic", {}).get("hi", "")) != ""
	print("RANGE rows=%d targets=%d ammo=%s ears=%s reach=%.0f" % [ROWS.size(), targets_all.size(), ok_ammo, ok_ears, float(player.weapon.spec().range)])
	# Fire a sniper round straight at the 1000 m steel gong, aimed as the drop card says
	Game.loadout.primary = "sniper"
	player.weapon.equip_loadout()
	player.weapon._spec_cache.clear()
	var gong: Target = null
	for t in targets_all:
		if t.dist == 1000.0 and t.kind == "gong":
			gong = t
	var aim: Vector3 = gong.face.global_position
	var from := player.cam.global_position
	var below: float = float(Calibres.flight("sniper", Calibres.speed("sniper"), from.distance_to(aim))[0])   # (no zero lift on this round)
	_debug_fire("sniper", aim + Vector3(0, below, 0))
	await get_tree().create_timer(3.5).timeout
	print("RANGE gong marks=%d swing=%.3f" % [gong.marks, absf(gong.swing_v) + absf(gong.swing)])
	var card := drop_card()
	print("RANGE card rows=%d far_drop_cm=%.0f far_s=%.2f" % [card.size(), float(card[-1][1]), float(card[-1][3])])
	# A bandit at 100 m, shot through the chest with real rounds: the wound model's report, where it is
	combat_frozen = true
	foe_dist = 100.0
	var man := set_out("unlit_gun")
	await get_tree().create_timer(1.5).timeout
	for i in 3:
		if is_instance_valid(man) and man.is_alive():
			_debug_fire("sniper", man.global_position + Vector3(0, 1.25, 0))
			await get_tree().create_timer(0.6).timeout
	clear_foes()
	# Every foe that can be set out, set out and struck
	combat_frozen = true
	foe_dist = 25.0
	var made := 0
	for kind in (BANDITS + FORMS):
		var e := set_out(kind)
		await get_tree().process_frame
		if is_instance_valid(e):
			made += 1
			Arms.hit_info = {"at": e.global_position, "v": 800.0, "dist": 25.0, "gun": "sniper", "frame": Engine.get_process_frames()}
			LesserSpeeb.harm_arm = "sniper"
			Arms.deal({e: 40.0}, Vector3.FORWARD, "bullet", {})
	await get_tree().create_timer(1.0).timeout
	print("RANGE foes made=%d of=%d log=%d" % [made, (BANDITS + FORMS).size(), _log.size()])
	clear_foes()
	print("RANGE done")
	get_tree().quit()


## Testing aid (with shots=): rounds into the near rows and a bandit set out, for the pictures.
func debug_look() -> void:
	for t in targets_all:
		if t.dist <= 50.0:
			for i in 4:
				_debug_fire("sniper", t.face.global_position + Vector3(randf_range(-0.1, 0.1) * t.k, randf_range(-0.1, 0.1) * t.k, 0))
	combat_frozen = true
	foe_dist = 25.0
	var man := set_out("unlit_gun")
	man.global_position.x = 3.0
	await get_tree().create_timer(1.0).timeout
	if "desk" in OS.get_cmdline_user_args():
		open_desk()


## Testing aid: one round of gun g from the eye straight at `at` (held level: no zero lift, the aim allows the drop).
func _debug_fire(g: String, at: Vector3) -> void:
	var from := player.cam.global_position
	var dir := (at - from).normalized()
	var b := Arms.Slug.new()
	b.arms = player.weapon
	b.gun_id = g
	b.origin = from
	b.dir = dir
	b.speed = Calibres.speed(g)
	b.grav = Arms.GRAVITY
	b.left = reach
	b.dmg = float(ArmsDB.GUNS[g].dmg)
	b.flesh = Calibres.flesh_m(g, b.speed)
	b.shooter = player
	add_child(b)
	b.global_position = from + dir * Arms.NEAR


## A static target: steel hung from a frame or stood on a post, or wood on stakes. It takes the shot (it has
## `hurt`, so the hit is marked) and keeps where each round struck; hung steel swings.
class Target extends Node3D:
	var level: Node
	var kind := "gong"
	var nick := ""
	var dist := 100.0
	var k := 1.0
	var face: MeshInstance3D       ## what is shot at
	var pivot: Node3D               ## what swings (hung steel)
	var steel := true
	var marks := 0
	var swing := 0.0
	var swing_v := 0.0
	var _hang := 0.6
	var _marks: Array = []
	const MARKS_MAX := 80

	func _ready() -> void:
		steel = kind in ["gong", "plate", "torso"]
		var white: StandardMaterial3D = level.mat(Color(0.94, 0.94, 0.92), 0.55, 0.05, 0.25, 0.3)
		var frame: StandardMaterial3D = level.mat(Color(0.33, 0.28, 0.22), 0.9, 0.3)
		var pine: StandardMaterial3D = level.mat(Color(0.80, 0.66, 0.46), 0.85, 0.35, 0.6)
		pivot = Node3D.new()
		add_child(pivot)
		match kind:
			"gong", "plate":
				# Two posts and a bar; the steel hangs from it on two chains
				var top := 1.9 * k
				for sx in [-0.55 * k, 0.55 * k]:
					_post(Vector3(sx, top * 0.5, 0), Vector3(0.09 * k, top, 0.09 * k), frame)
				_post(Vector3(0, top, 0), Vector3(1.3 * k, 0.08 * k, 0.08 * k), frame)
				pivot.position = Vector3(0, top, 0)
				var size := 0.5 * k
				_hang = 0.35 * k + size * 0.5
				for cx in [-0.15 * k, 0.15 * k]:
					var c := MeshInstance3D.new()
					var cm := BoxMesh.new()
					cm.size = Vector3(0.015 * k, 0.35 * k, 0.015 * k)
					c.mesh = cm
					c.material_override = frame
					c.position = Vector3(cx, -0.175 * k, 0)
					pivot.add_child(c)
				if kind == "gong":
					var cyl := CylinderMesh.new()
					cyl.top_radius = size * 0.5
					cyl.bottom_radius = size * 0.5
					cyl.height = 0.02
					cyl.radial_segments = 32
					var sh := CylinderShape3D.new()
					sh.radius = size * 0.5
					sh.height = 0.02
					face = _face(cyl, sh, Vector3(0, -_hang, 0), Vector3(PI * 0.5, 0, 0), white)
				else:
					var bm := BoxMesh.new()
					bm.size = Vector3(size, size, 0.02)
					var sh := BoxShape3D.new()
					sh.size = bm.size
					face = _face(bm, sh, Vector3(0, -_hang, 0), Vector3.ZERO, white)
			"torso":
				# A man's chest and head in steel on a post
				_post(Vector3(0, 0.35 * k, 0.05), Vector3(0.1 * k, 0.7 * k, 0.1 * k), frame)
				var bm := BoxMesh.new()
				bm.size = Vector3(0.45 * k, 0.6 * k, 0.02)
				var sh := BoxShape3D.new()
				sh.size = bm.size
				face = _face(bm, sh, Vector3(0, 1.0 * k, 0), Vector3.ZERO, white)
				var hm := CylinderMesh.new()
				hm.top_radius = 0.11 * k
				hm.bottom_radius = 0.11 * k
				hm.height = 0.02
				var hs := CylinderShape3D.new()
				hs.radius = 0.11 * k
				hs.height = 0.02
				_face(hm, hs, Vector3(0, 1.42 * k, 0), Vector3(PI * 0.5, 0, 0), white)
			"bull":
				# A pine board on two stakes, a paper bullseye on its face
				for sx in [-0.3 * k, 0.3 * k]:
					_post(Vector3(sx, 0.45 * k, 0.04 * k), Vector3(0.06 * k, 0.9 * k, 0.05 * k), pine)
				var bm := BoxMesh.new()
				bm.size = Vector3(0.8 * k, 0.8 * k, 0.03 * k)
				var sh := BoxShape3D.new()
				sh.size = bm.size
				face = _face(bm, sh, Vector3(0, 1.2 * k, 0), Vector3.ZERO, pine)
				var paper: StandardMaterial3D = level.mat(Color(0.95, 0.94, 0.9), 0.9, 0.05)
				var ink: StandardMaterial3D = level.mat(Color(0.08, 0.08, 0.08), 0.9, 0.05)
				var r := 0.34 * k
				for i in 6:
					var ring := MeshInstance3D.new()
					var cm := CylinderMesh.new()
					cm.top_radius = r * (1.0 - i * 0.16)
					cm.bottom_radius = cm.top_radius
					cm.height = 0.002
					cm.radial_segments = 32
					ring.mesh = cm
					ring.material_override = ink if i % 2 == 1 or i == 5 else paper
					ring.rotation.x = PI * 0.5
					ring.position = Vector3(0, 0, 0.015 * k + 0.0015 * (i + 1))
					face.add_child(ring)
			"cutout":
				# A man's shape cut from plywood, on a stake
				_post(Vector3(0, 0.4 * k, 0.03 * k), Vector3(0.06 * k, 0.8 * k, 0.04 * k), pine)
				var ply: StandardMaterial3D = level.mat(Color(0.62, 0.50, 0.34), 0.85, 0.3, 0.6)
				var bm := BoxMesh.new()
				bm.size = Vector3(0.5 * k, 0.75 * k, 0.02 * k)
				var sh := BoxShape3D.new()
				sh.size = bm.size
				face = _face(bm, sh, Vector3(0, 1.15 * k, 0), Vector3.ZERO, ply)
				var hm := BoxMesh.new()
				hm.size = Vector3(0.22 * k, 0.26 * k, 0.02 * k)
				var hs := BoxShape3D.new()
				hs.size = hm.size
				_face(hm, hs, Vector3(0, 1.67 * k, 0), Vector3.ZERO, ply)
			"boards":
				# Four pine boards stood side by side: rounds go through, and the hole is seen on both
				for i in 4:
					var bm := BoxMesh.new()
					bm.size = Vector3(0.2 * k, 1.6 * k, 0.045)
					var sh := BoxShape3D.new()
					sh.size = bm.size
					var f := _face(bm, sh, Vector3((i - 1.5) * 0.21 * k, 0.8 * k, 0), Vector3.ZERO, pine)
					if i == 0:
						face = f

	func _post(at: Vector3, size: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m
		mi.position = at
		add_child(mi)
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = size
		cs.shape = s
		sb.add_child(cs)
		mi.add_child(sb)

	func _face(mesh: Mesh, shape: Shape3D, at: Vector3, rot: Vector3, m: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = at
		mi.rotation = rot
		pivot.add_child(mi)
		var sb := StaticBody3D.new()
		sb.set_meta("foe", self)
		sb.set_meta("mat", "iron" if steel else "wood")
		var cs := CollisionShape3D.new()
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
		return mi

	## (Arms.deal) It takes every round; the round stops in it.
	func hurt(_amount: float, _dir: Vector3) -> bool:
		return true

	func matter() -> String:
		return "iron" if steel else "wood"

	## (Arms) A round struck at `at`, going along dir at v m/s: a mark where it struck, and hung steel swings.
	func struck(at: Vector3, dir: Vector3, v: float) -> void:
		marks += 1
		var on: MeshInstance3D = face
		var best := INF
		for c in pivot.get_children():
			if c is MeshInstance3D and c.get_child_count() > 0:
				var dd: float = (c as Node3D).global_position.distance_to(at)
				if dd < best:
					best = dd
					on = c
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		var r := (0.022 if steel else 0.008) * maxf(1.0, k)
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = 0.001
		cm.radial_segments = 10
		m.mesh = cm
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_color = Color(0.38, 0.38, 0.40) if steel else Color(0.05, 0.04, 0.03)
		m.material_override = sm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var n := -dir
		m.global_position = at + n * 0.012
		m.look_at(m.global_position + n, Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT)
		m.rotate_object_local(Vector3.RIGHT, PI * 0.5)   # the disc's flat face toward the shooter
		m.reparent(on)
		_marks.append(m)
		if _marks.size() > MARKS_MAX:
			_marks.pop_front().queue_free()
		if kind in ["gong", "plate"]:
			# The round's push on a plate of some 15 kg on its chains
			var mass := 15.0 * k * k
			var push := 0.0096 * v / mass
			swing_v += push / maxf(_hang, 0.1)

	func clean() -> void:
		for m in _marks:
			if is_instance_valid(m):
				m.queue_free()
		_marks.clear()
		marks = 0
		swing = 0.0
		swing_v = 0.0
		pivot.rotation.x = 0.0

	func _physics_process(delta: float) -> void:
		if swing == 0.0 and swing_v == 0.0:
			return
		# A pendulum, slowly stilled
		swing_v += -9.81 / maxf(_hang, 0.1) * sin(swing) * delta
		swing_v *= exp(-0.6 * delta)
		swing += swing_v * delta
		if absf(swing) < 0.0005 and absf(swing_v) < 0.002:
			swing = 0.0
			swing_v = 0.0
		pivot.rotation.x = -swing
