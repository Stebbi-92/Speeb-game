class_name WTownPeople
extends RefCounted
## The people of a town: its named people at their spots (and how they turn to whoever speaks with them), the
## folk who walk its streets (WTownsfolk), and what the inn gives (a meal, its talk, a bed). Moved out of
## world/wasteland.gd as it was (overhaul Phase 2 groundwork): nothing here plays any differently. A day for
## each of them (where they are by the hour) is to live here.

var w: Wasteland
var _rumoured := {}           ## ruins already told of at an inn, this session


func _init(world: Wasteland) -> void:
	w = world


## The named people of a town, each at their own spot, turned to its fire.
func place_named(k: String, c: Vector3) -> void:
	for pid in WPlaces.PEOPLE:
		var pd: Dictionary = WPlaces.PEOPLE[pid]
		if pd.at != k:
			continue
		var p := c + Vector3(pd.off.x, 0, pd.off.y)
		p.y = w.terrain.height_at(p.x, p.z)
		# Turned to its fire: a Figure faces its +Z (yaw_to turns -Z to the fire, which left them facing the wall)
		var face := w.yaw_to(p, c) + PI
		_person(pid, p, face)
		if TRADE_SIGNS.has(str(pd.get("role", ""))):
			signs.append(trade_sign(k, str(pd.role), p, face, trade_name(pid)))
		if WDayBook.TABLE_ROLES.has(str(pd.get("role", ""))) and not WDayBook.NO_TABLE.has(pid) and not WDayBook.INNKEEPERS.has(pid):
			tables.append(trade_table(k, pid, p, (w.people[pid].node as Node3D).global_basis.z))


## The table a merchant stands behind (bible: Day books, "Trader and stall-keeper: stall or shop"): a trestle of
## planks just before them, the way they face (toward the town's fire), their wares on it, so whoever comes to
## buy meets them across it.
var tables: Array = []   ## the merchants' tables put up (for the tests)


func trade_table(k: String, pid: String, p: Vector3, front: Vector3) -> Node3D:
	var n := Node3D.new()
	w.add_child(n)
	front.y = 0.0
	var fwd := front.normalized() if front.length() > 0.1 else Vector3(0, 0, 1)
	var at := p + fwd * 0.72   # (its near edge a hand's reach before them, their hands on it, clear of their body)
	at.y = w.terrain.height_at(at.x, at.z)
	n.position = at
	n.rotation.y = atan2(fwd.x, fwd.z)   # its +Z toward the buyers, as a stall's (and as a Figure faces)
	var wood := _sign_mat(Color(0.36, 0.25, 0.16))
	var dark := _sign_mat(Color(0.22, 0.15, 0.1))
	var cloth := _sign_mat([Color(0.5, 0.18, 0.12), Color(0.55, 0.45, 0.2), Color(0.25, 0.32, 0.36), Color(0.4, 0.38, 0.3)][absi(hash(pid)) % 4], 1.0)
	n.add_child(_bx(Vector3(0, 0.84, 0), Vector3(2.0, 0.06, 0.62), wood))
	n.add_child(_bx(Vector3(0, 0.82, 0.3), Vector3(2.02, 0.22, 0.02), cloth))   # a cloth hung over its front
	for x in [-0.9, 0.9]:
		for z in [-0.24, 0.24]:
			n.add_child(_bx(Vector3(x, 0.41, z), Vector3(0.07, 0.82, 0.07), dark))
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(pid + "table")
	# Its wares, smaller than a stall's heap: a table's worth, laid out along it
	var list: Array = WDress.WARES.get(k, WDress.WARES["_"])
	for i in 4:
		var it: Array = list[rr.randi() % list.size()]
		WDress.kp(n, it[0], it[1], Vector3(-0.72 + i * 0.48, 0.87, rr.randf_range(-0.1, 0.1)), rr.randf() * TAU, float(it[2]) * 0.55, false, Vector3.ZERO, 60.0)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 0.87, 0.62)
	cs.shape = bs
	cs.position.y = 0.435
	sb.add_child(cs)
	n.add_child(sb)
	return n


## What hangs over a trade (art bible, Places: signs are painted pictures): a hammer for the smith, a bowl for
## the healer, a sack and scales for the trader, a jar for the oilwright, two crossed guns for the
## quartermaster, painted as the inns' are (WTownKit.sign_board), and the business's name under the picture.
const TRADE_SIGNS := ["smith", "healer", "trader", "oilwright", "quartermaster"]
const TRADE_NOUN := {"smith": "Forge", "healer": "Remedies", "trader": "Goods", "oilwright": "Oils", "quartermaster": "Arms"}


## Where the trade's own word would not fit what they do (invented for the signs: Stefan to see them).
const TRADE_NAME_OF := {"tobin": "Tobin's Salt", "brannoch": "Brannoch's Salt", "pell": "Pell's Lamp Oil",
	"iska": "Iska's Guns", "orla": "Orla's Caravan Stores", "fen": "Fen's Provisions", "orm": "Orm's Stores",
	"wenna": "Wenna's Lenses", "teodor": "Teodor's Lenses", "brann": "Hatch's Salvage", "mira": "Mira's Dome Works",
	"marah": "Marah's Water", "ennis": "Ennis's Stores", "kestrel": "Kestrel's Stores", "corra": "Corra's Remedies",
	"sabri": "Sabri's Stores", "gaffer": "Brine's Salvage"}


## A named trader's business, by their name: "Old Hal's Forge", "Sister Agna's Remedies".
static func trade_name(pid: String) -> String:
	if TRADE_NAME_OF.has(pid):
		return TRADE_NAME_OF[pid]
	var pd: Dictionary = WPlaces.PEOPLE[pid]
	return "%s's %s" % [str(pd.name), TRADE_NOUN.get(str(pd.get("role", "")), "Goods")]
static var _sign_mats := {}
var signs: Array = []   ## the trade signs hung (for the tests)


func _sign_mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var key := str(c) + str(metal)
	if not _sign_mats.has(key):
		_sign_mats[key] = w.mat(c, rough, 0.3, 0.4, metal)
	return _sign_mats[key]


## A post behind the person, an arm, and a board on two chains with the trade's picture on both faces.
func trade_sign(k: String, role: String, p: Vector3, yaw: float, name := "") -> Node3D:
	var n := Node3D.new()
	w.add_child(n)
	var back := Vector3(0, 0, -1).rotated(Vector3.UP, yaw)   # (yaw turns the Figure's front, +Z, to the town's middle)
	var side := back.cross(Vector3.UP)
	var at := p + back * 1.5 + side * 1.1
	at.y = w.terrain.height_at(at.x, at.z)
	n.position = at
	n.rotation.y = yaw + PI * 0.5   # the board edge-on to the person, its faces to either side
	var wood := _sign_mat(Color(0.22, 0.15, 0.1))
	var iron := _sign_mat(Color(0.18, 0.17, 0.16), 0.5, 0.6)
	var top := 2.9
	n.add_child(_bx(Vector3(0, top * 0.5 - 0.1, 0), Vector3(0.14, top + 0.2, 0.14), wood))
	n.add_child(_bx(Vector3(0, top - 0.12, 0.55), Vector3(0.1, 0.1, 1.2), wood))
	var brace := _bx(Vector3(0, top - 0.42, 0.18), Vector3(0.07, 0.07, 0.6), wood)
	brace.rotation.x = PI * 0.25
	n.add_child(brace)
	for cz in [0.35, 0.85]:
		n.add_child(_bx(Vector3(0, top - 0.32, cz), Vector3(0.02, 0.3, 0.02), iron))
	var cy := top - 0.82
	WTownKit.sign_board(n, Vector3(0, cy, 0.6), PI * 0.5, WTownKit.SIGN_OF_ROLE.get(role, "goods"), name, 0.7)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.2, top, 0.2)
	cs.shape = bs
	cs.position.y = top * 0.5
	sb.add_child(cs)
	n.add_child(sb)
	return n


func _bx(pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	return mi


## The folk who live in a town, about their day: its written residents (WDayBook.settle), and three nameless folk
## at a far town or a shore town, five at the rest (two where the written already walk).
## c: the town's middle; r: its inner ward (Wasteland.ward_r).
func place_folk(k: String, c: Vector3, r: float) -> void:
	var s: Dictionary = WPlaces.SETTLEMENTS[k]
	# First the people the town's buildings need, at their posts: an innkeeper, the stalls' keepers, a smith
	w.day_book.settle(k, c)
	# Where the town's written residents walk (WResidents), two of the nameless folk are enough to fill the gaps
	var many := 3 if s.get("far", false) or s.has("shore") else 5
	if w.day_book.residents_in(k) >= 5:
		many = 2
	for i in many:
		var f := WTownsfolk.new().setup(w, c, r * 0.6, hash(k) + i * 101)
		# Each with a day of their own: drawing water, buying at the stalls, sweeping, the fire, the inn yard
		f.book = WDayBook.FOLK_ROLES[i % WDayBook.FOLK_ROLES.size()]
		f.town_c = c
		w.add_child(f)
		var a := i * TAU / 5.0 + 0.4
		f.global_position = c + Vector3(cos(a), 0, sin(a)) * r * 0.35
		f.global_position.y = w.terrain.height_at(f.global_position.x, f.global_position.z)


## A hot meal from the inn's pot, for salt.
func inn_meal() -> void:
	if w.inv.count("salt") < 6:
		w.hud.notify("A hot meal costs 6 salt.")
		return
	var id: String = WTownBuild.INN_MEALS[randi() % WTownBuild.INN_MEALS.size()]
	if w.inv.add(id, 1) > 0:
		w.hud.notify("Your pack is full.")
		return
	w.inv.take("salt", 6)
	w.sfx("drink", -6)
	w.hud.notify("You buy %s. Eat it while it is hot." % String(Items.info(id).name).to_lower())


## What people say over their cups: where a ruin lies that you have not found, marked on your map. Heard at the
## tables in the talk window's frame and keys (WUI.open_meeting; the roadmap's "Inns"), and the innkeeper asked
## after: what the town is short of this week.
func inn_talk(k: String) -> void:
	var said: Array = [_inn_talk_one(k)]
	if w.night:
		said.append(_inn_talk_one(k))   # the talk is better after dark, over the second cup (0.41)
	var bands: Array = WBandTalk.heard(w, k)   # and of how a band's story ended, nearby (the road ledger, 1)
	if not bands.is_empty():
		said.append("At the next table: \"%s\"" % bands[randi() % bands.size()])
	if Net.dedicated or w.get("ui") == null or not w.ui.has_method("open_meeting"):
		for l in said:
			w.hud.notify(l)
		return
	w.ui.open_meeting({"name": "At the tables", "title": "The talk of the road, at %s" % WPlaces.place_name(k), "say": "\n\n".join(said),
		"replies": [["Ask the innkeeper what's wanted.", func(): _innkeeper(k)],
			["A hot meal (6 salt).", func(): w.ui.close_all(); inn_meal()]]})


## The innkeeper, asked at the counter what the town lacks: this week's needs (WTowns.needs) still unfilled.
func _innkeeper(k: String) -> void:
	var want: Array = []
	if w.get("towns") != null:
		var nd: Array = w.towns.needs(k)
		for i in nd.size():
			if not w.flags.has(w.towns.need_flag(k, i)):
				want.append(Items.iname(nd[i][0]))
	var line := "Nothing wanted this week. Eat something, you look thin." if want.is_empty() \
		else "This week we're short of %s. Bring some to the coffer and it pays over the odds." % _and(want)
	var keeper: Node3D = null
	for f in w.day_book.keepers:
		if is_instance_valid(f) and f.town == k and f.book == "innkeeper":
			keeper = f.fig
			break
	w.ui.open_meeting({"name": "The innkeeper", "title": "Behind the counter, at %s" % WPlaces.place_name(k), "say": line,
		"node": keeper, "replies": [["A hot meal (6 salt).", func(): w.ui.close_all(); inn_meal()]]})


static func _and(xs: Array) -> String:
	if xs.size() <= 1:
		return "".join(xs)
	return ", ".join(xs.slice(0, xs.size() - 1)) + " and " + str(xs[-1])


func _inn_talk_one(k: String) -> String:
	var c := WPlaces.spos(k)
	var best = null
	var bd := INF
	for r in w.ruins:
		if w.known_ruins.has(r.id) or _rumoured.has(r.id):
			continue
		var d := Vector2(r.pos.x, r.pos.z).distance_to(c)
		if d < bd:
			bd = d
			best = r
	if best == null:
		return "The talk is of nothing you do not already know."
	_rumoured[best.id] = true
	w.known_ruins[best.id] = true
	var dir := WPlaces.dir_word(c, Vector2(best.pos.x, best.pos.z))
	w.award("rumour")
	return "They say %s lies about %d paces to the %s. It is marked on your map." % [best.name, int(bd / 10.0) * 10, dir]


var night_in_inn := false   ## this pilgrim took an inn's bed for the night (its rest lasts longer)


## A night in an inn's bed: the snuggest rest in the waste. You do not wake here if you fall.
func inn_bed(k := "") -> void:
	night_in_inn = w.night
	if k != "" and int(w.rep.get(k, 0)) >= WTownRoads.HONOUR_BED:
		w.hud.notify("\"No salt from you, %s. The bed is yours.\"" % w.town_roads.honour_title(k))
		w.ui.ask_rest("inn")
		return
	if w.inv.count("salt") < 4:
		w.hud.notify("A bed costs 4 salt.")
		return
	w.inv.take("salt", 4)
	w.ui.ask_rest("inn")


## A soul of the waste, who may be spoken with.
func _person(pid: String, p: Vector3, yaw: float) -> void:
	var pd: Dictionary = WPlaces.PEOPLE[pid]
	var f := w.figure(p, yaw, pd.robe)
	# The people of the waste are dressed each in their own way; the robed shape only keeps their place
	for c in f.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	var dressed := Figure.new().setup(Figure.named(pid, str(pd.at)))
	dressed.arms_forward = false
	f.add_child(dressed)
	var body: StaticBody3D = f.get_meta("body")
	body.collision_layer = 1 | 16
	body.set_meta("person", true)   # (one who moves about: not built into the town's walk grid, WWalkGrid)
	w.personal_interactable(body, "Speak with %s" % pd.name, func(): w.ui.open_dialogue(pid))
	var lbl := w.label3d("%s\n%s" % [pd.name, pd.title], p + Vector3(0, 2.25, 0), 0.32, Color(0.92, 0.88, 0.78), 0.0, true)
	lbl.visibility_range_end = 18.0
	# Close enough to speak, the name fades: at arm's length it filled the middle of the screen over their face
	lbl.visibility_range_begin = 3.5
	lbl.visibility_range_begin_margin = 1.5
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	w.people[pid] = {"node": f, "pos": p, "fig": dressed, "yaw": yaw, "label": lbl}
	if str(pd.get("role", "")) == "smith":
		# The hammer and the forge, a little behind them (overhaul Phase 1: towns heard as they work)
		var sm := AudioStreamPlayer3D.new()
		var st = load("res://assets/audio/amb_smithy.ogg").duplicate()
		st.loop = true
		sm.stream = st
		sm.unit_size = 4.0
		sm.max_distance = 40.0
		sm.volume_db = -6.0
		sm.bus = "World"
		f.add_child(sm)
		sm.position = Vector3(0, 1.2, -2.0)
		w._smithies.append(sm)


## Someone speaking to the pilgrim turns to face them, and their mouth moves while the words come.
func speaker_says(pid: String, secs: float) -> void:
	var e: Dictionary = w.people.get(pid, {})
	if e.is_empty() or not is_instance_valid(e.node) or w.player == null:
		return
	var f: Node3D = e.node
	var to := w.player.global_position - f.global_position
	_turn(f, atan2(to.x, to.z))
	var fig: Figure = e.fig
	if is_instance_valid(fig):
		fig.talk_t = secs


## The voice of a talk-window person, in their head (WVoices), or null if they are not standing about.
func speaker_voice(pid: String) -> WVoices:
	var e: Dictionary = w.people.get(pid, {})
	if e.is_empty() or not is_instance_valid(e.node):
		return null
	var at: Node3D = e.fig if is_instance_valid(e.get("fig")) else e.node
	return WVoices.on(at, WVoices.of_person(pid), pid)


## When the talk ends they go back to how they stood, after a moment.
func speaker_done(pid: String) -> void:
	var e: Dictionary = w.people.get(pid, {})
	if e.is_empty() or not is_instance_valid(e.node):
		return
	if is_instance_valid(e.fig):
		e.fig.talk_t = 0.0
	_turn(e.node, float(e.yaw), 2.5)


func _turn(n: Node3D, yaw: float, wait := 0.0) -> void:
	if n.has_meta("turn"):
		var old: Tween = n.get_meta("turn")
		if old and old.is_valid():
			old.kill()
	var from := n.rotation.y
	var tw := n.create_tween()
	if wait > 0.0:
		tw.tween_interval(wait)
	tw.tween_method(func(t: float): n.rotation.y = lerp_angle(from, yaw, t), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	n.set_meta("turn", tw)
