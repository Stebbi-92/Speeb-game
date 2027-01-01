class_name WQuietChoir
extends RefCounted
## The Quiet Choir (the road ledger, 5), and Ivar the Lampman, whose lamps they put out.
##
## Ivar walks the Dead Forest's road at dusk with his ladder and lights its six lamps one by one; they burn until
## dawn. Deacon Lisbet Vey's Choir (five, of the Unlit, a closed eye in ash on the hood) keep a ring of dead oaks
## beside that road, with no fire, and walk out behind him at dusk, putting the lamps out as they pass. Lisbet and
## Ivar trimmed Ember Hollow's lamps together; she thinks she is saving him: she wants him brought to Mother Ruth, so
## he will stop lighting.
##
## Met at their ring by day: no hail, a kindness ("You're cold. Sit here. No fire, but no harm."). The turn: the second
## dusk after, Ivar is missing; his ladder lies in the road, and he sits among them. The ends, at Lisbet: take him back
## by force (the Choir fight; the forest road stays lit), by talk (with Mother Ruth's pact, Lisbet lets him go and
## leaves the forest), or let him go with them (the road goes dark for good, and a new lampman takes up the ladder a
## week later).
##
## Where everyone is comes from the clock and the day; what is settled is in the flags.

const ID := "quiet_choir"
const LAMPS := 6
const WALK_H := 2.0          ## hours from dusk the lampman takes to walk the road
const CHOIR_LAG := 0.6       ## hours behind him the Choir set out
const SHOW := 170.0
const MEET := 9.0
const CAMP_OFF := 26.0       ## their ring stands this far off the road's middle
const TURN_AFTER := 2        ## days after they are met that Ivar goes missing
const NEW_AFTER := 7         ## days after he went with them that a new lampman comes
const FOES := 5
const GIVE_UP := 150.0       ## no one this near the fight: it is let go, to be taken up again

const SAY_KIND := "\"You're cold. Sit here. No fire, but no harm.\""
const SAY_SIT := "Sit."
const SAY_WALK_ON := "Walk on."
const SAY_SAT := "You sit with them in the dark ring a while. Nobody speaks. You get up rested."
const SAY_LADDER := "Ivar's ladder lies across the road. No lamp is lit tonight."
const SAY_HELD := "\"He'll stop lighting now. Mother Ruth will see to it. It's a kindness, though he can't see it yet.\""
const SAY_FORCE := "Give him back, or I take him."
const SAY_PACT := "Ruth and I have a pact. Let him go."
const SAY_LET := "Go with them, then, Ivar."
const SAY_FIGHT := "Lisbet does not raise her voice. \"Then you are the dark's, too.\" The Choir stand."
const SAY_FREED := "Dusk soon. Lamps won't light themselves."   ## Ivar, freed, picking up his ladder
const SAY_TALKED := "Lisbet looks at you a long time. \"Then Ruth has you already.\" She lets him go, and the Choir walk out of the forest."
const SAY_WENT := "Ivar goes with them, into the trees, and does not look back."
const SAY_NEW := "Someone has taken up Ivar's ladder. The forest road's lamps are lit again."

var w
var said: Array = []          ## (testing aid)
var road := {}                ## {pts, len, camp: Vector2, dir: Vector2} once laid
var _laid := false
var _nodes := {}
var _met_day := -1
var _ladder_told := -1
var _new_told := false
var _foes: Array = []         ## (host) the Choir, roused
var _fight_t := 0.0


func _init(world) -> void:
	w = world


## The forest road: of the roads between towns, the one whose middle is deepest in the Dead Forest.
func lay() -> void:
	_laid = true
	road = {}
	if w.get("terrain") == null:
		return
	var best := 0.35
	for r in WPlaces.roads:
		var pts := PackedVector2Array(r[2])
		if pts.size() < 2:
			continue
		var ln := 0.0
		for i in pts.size() - 1:
			ln += pts[i].distance_to(pts[i + 1])
		var mid := WWardens.at_along(pts, ln * 0.5)
		var k: float = w.terrain.weights(mid.x, mid.y)[3]
		if k > best:
			best = k
			var ahead := WWardens.at_along(pts, ln * 0.5 + 4.0)
			var dir := (ahead - mid).normalized()
			var side := Vector2(-dir.y, dir.x)
			road = {"pts": pts, "len": ln, "camp": mid + side * CAMP_OFF, "mid": mid}


func ready() -> bool:
	if not _laid:
		lay()
	return not road.is_empty()


func ended() -> String:
	_fresh()
	if _memo.has("end"):
		return _memo["end"]
	var out := ""
	for e in ["force", "talk", "went"]:
		if w.flags.has("bandend_%s_%s" % [ID, e]):
			out = e
			break
	_memo["end"] = out
	return out


func _day_flag(prefix: String) -> int:
	_fresh()
	if _memo.has(prefix):
		return _memo[prefix]
	var out := -1
	for f in w.flags:
		var fs := str(f)
		if fs.begins_with(prefix):
			out = int(fs.substr(prefix.length()))
			break
	_memo[prefix] = out
	return out


## (0.53) What the flags say, looked up once a frame (the road is drawn every frame, and asked who is taken, who
## lights it and whether it has ended a dozen times over, each a walk through every flag of the world); looked up
## again whenever a flag comes or goes.
var _memo := {}
var _memo_at := Vector2i(-1, -1)

func _fresh() -> void:
	var at := Vector2i(Engine.get_process_frames(), w.flags.size())
	if at != _memo_at:
		_memo_at = at
		_memo.clear()


func met_day() -> int:
	return _day_flag("choir_met_")


## Ivar held at their ring: from the turn's dusk until it is ended.
func taken() -> bool:
	var m := met_day()
	if m < 0 or ended() != "":
		return false
	var td := m + TURN_AFTER
	return int(w.day) > td or (int(w.day) == td and hours_since_dusk() >= 0.0)


## Hours since tonight's dusk (from dusk until dawn), or -1 by day.
func hours_since_dusk() -> float:
	var h := float(w.clock)
	var dk := float(w.weather.dusk())
	if h >= dk:
		return h - dk
	if h < float(w.weather.dawn()):
		return h + 24.0 - dk
	return -1.0


## Who lights the road tonight: "ivar", "new" (a week after he went with them), or "" (none).
func lampman() -> String:
	if taken():
		return ""
	if ended() == "went":
		var wd := _day_flag("choir_went_")
		return "new" if wd >= 0 and int(w.day) >= wd + NEW_AFTER else ""
	return "ivar"


## The Choir walk the road behind him until it is ended.
func choir_walks() -> bool:
	return ended() == "" and not taken()


## How far along the road (0 to 1) someone setting out lag hours after dusk is, or -1 if not out.
func _along(lag: float) -> float:
	var hs := hours_since_dusk()
	if hs < lag:
		return -1.0
	return clampf((hs - lag) / WALK_H, 0.0, 1.0)


func lamp_at(k: int) -> float:
	return float(k + 1) / float(LAMPS + 1)


## Whether lamp k burns now: the lampman has passed it tonight, and the Choir have not.
func lamp_lit(k: int) -> bool:
	if lampman() == "":
		return false
	var a := _along(0.0)
	if a < 0.0 or a < lamp_at(k):
		return false
	if choir_walks():
		var c := _along(CHOIR_LAG)
		if c >= lamp_at(k):
			return false
	return true


func lit_count() -> int:
	var n := 0
	for k in LAMPS:
		if lamp_lit(k):
			n += 1
	return n


func _road_pos(t: float, side := 0.0) -> Vector3:
	var p := WWardens.at_along(road.pts, float(road.len) * t)
	if side != 0.0:
		var q := WWardens.at_along(road.pts, minf(float(road.len), float(road.len) * t + 3.0))
		var d := (q - p).normalized()
		p += Vector2(-d.y, d.x) * side
	return w.gpos(WRoadKeep.round(w, p))


func camp() -> Vector3:
	return w.gpos(road.camp) if road.has("camp") else Vector3.INF


func lisbet_at() -> Vector3:
	return camp() + Vector3(0, 0, 1.6)


## Where the lampman is tonight while he walks, or INF.
func lampman_at() -> Vector3:
	var a := _along(0.0)
	if lampman() == "" or a < 0.0 or hours_since_dusk() > WALK_H + 0.5:
		return Vector3.INF
	return _road_pos(a, 1.4)


func local_tick(_delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null or not ready():
		return
	var pp: Vector3 = w.player.global_position
	var near_road := Vector2(pp.x, pp.z).distance_to(road.mid) < float(road.len) * 0.5 + SHOW
	if not near_road:
		_free()
		return
	_draw(pp)
	var night := hours_since_dusk() >= 0.0
	if not night and lisbet_at().distance_to(pp) < MEET and _met_day != int(w.day) and w.player.vessel == null and w.ui != null and not w.ui.is_open():
		_met_day = int(w.day)
		meet()
	if taken() and night and _ladder_told != int(w.day) and _road_pos(0.5).distance_to(pp) < 22.0:
		_ladder_told = int(w.day)
		_tell(SAY_LADDER)
	if lampman() == "new" and not _new_told and lit_count() > 0 and _road_pos(0.5).distance_to(pp) < 60.0:
		_new_told = true
		_tell(SAY_NEW)


# ------------------------------------------------------------------ drawing

func _draw(pp: Vector3) -> void:
	if _nodes.is_empty() or not is_instance_valid(_nodes.root):
		_build()
	var night := hours_since_dusk() >= 0.0
	for k in LAMPS:
		var lp: Node3D = _nodes.lamps[k]
		var on := lamp_lit(k)
		(lp.get_meta("light") as OmniLight3D).visible = on
		(lp.get_meta("flame") as MeshInstance3D).visible = on
	# The lampman, walking with his ladder
	var la := lampman_at()
	var lm: Figure = _nodes.ivar
	lm.visible = la != Vector3.INF or taken()
	if la != Vector3.INF:
		_walk_to(lm, la)
	elif taken():
		_sit_at(lm, camp(), pp)
	# The ladder, in the road while he is held
	(_nodes.ladder as Node3D).visible = taken()
	# The Choir: on the road behind him at dusk; else in their ring
	var c := _along(CHOIR_LAG)
	var out := choir_walks() and c >= 0.0 and hours_since_dusk() <= CHOIR_LAG + WALK_H + 0.5
	var gone := ended() in ["force", "talk"]
	var figs: Array = _nodes.choir
	for i in figs.size():
		var f: Figure = figs[i]
		f.visible = not gone
		if gone:
			continue
		if out:
			var t := clampf(c - 0.012 * i, 0.0, 1.0)
			_walk_to(f, _road_pos(t, -1.0 + 0.7 * (i % 3)))
		else:
			var th := TAU * float(i) / figs.size()
			_sit_at(f, camp() + Vector3(sin(th), 0, cos(th)) * 1.6, camp())


func _walk_to(f: Figure, at: Vector3) -> void:
	at.y = w.terrain.height_at(at.x, at.z)
	var was := f.global_position
	var mv := Vector2(at.x - was.x, at.z - was.z)
	if mv.length() > 0.001 and mv.length() < 3.0:
		f.rotation.y = atan2(mv.x, mv.y)
	if at != was:
		f.global_position = at
	f.sit = 0.0
	f.stride = 1.0 if mv.length() > 0.0005 and mv.length() < 3.0 else 0.0
	f.walk += clampf(mv.length(), 0.0, 1.0) * Figure.WALK_PER_M


func _sit_at(f: Figure, at: Vector3, face: Vector3) -> void:
	at.y = w.terrain.height_at(at.x, at.z) - Figure.SIT_DROP
	# (0.53) set only when it changes: a figure moved is its every limb told, and the ring sits still all night
	if not f.global_position.is_equal_approx(at):
		f.global_position = at
	var yaw := atan2(face.x - at.x, face.z - at.z)
	if not is_equal_approx(f.rotation.y, yaw):
		f.rotation.y = yaw
	f.sit = 1.0
	f.stride = 0.0


func _build() -> void:
	_free()
	var root := Node3D.new()
	root.name = "QuietChoir"
	w.add_child(root)
	# Six lamps on posts, beside the road
	var lamps: Array = []
	for k in LAMPS:
		var at := _road_pos(lamp_at(k), 2.6)
		at.y = w.terrain.height_at(at.x, at.z)
		lamps.append(_lamp_post(root, at))
	# Their ring of dead oaks, no fire
	var oak_m := StandardMaterial3D.new()
	oak_m.albedo_color = Color(0.16, 0.14, 0.12)
	oak_m.roughness = 1.0
	for i in 7:
		var th := TAU * float(i) / 7.0 + 0.2
		var at := camp() + Vector3(sin(th), 0, cos(th)) * 6.5
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.18
		cm.bottom_radius = 0.42
		cm.height = 5.5 + float(i % 3)
		mi.mesh = cm
		mi.material_override = oak_m
		root.add_child(mi)
		mi.global_position = Vector3(at.x, w.terrain.height_at(at.x, at.z) + cm.height * 0.5 - 0.2, at.z)
		mi.rotation = Vector3(0.08 * sin(th * 3.0), 0, 0.08 * cos(th * 2.0))
	# The Choir: Lisbet first, hooded in ash grey
	var names := ["Deacon Lisbet Vey", "Ansgar", "A Weaver", "A Weaver", "Hollin"]
	var choir: Array = []
	for i in names.size():
		var look := Figure.seeded(hash("choir:" + str(i)))
		look.head = 1
		look.coat = 0
		look.dye = 0
		look.trinket = 0
		look.build = 0 if i == 4 else look.build
		var f := Figure.new().setup(look)
		f.arms_forward = false
		root.add_child(f)
		choir.append(f)
	var lbl := Label3D.new()
	lbl.text = "The Quiet Choir"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.006
	lbl.modulate = Color(0.72, 0.72, 0.74)
	lbl.position = Vector3(0, 2.3, 0)
	lbl.visibility_range_end = 40.0
	choir[0].add_child(lbl)
	# Ivar (or whoever has his ladder), a lantern at the belt
	var il := Figure.seeded(hash("ivar the lampman"))
	il.head = 2
	il.coat = 1
	il.dye = 5
	il.pack = 2
	il.trinket = 3
	var ivar := Figure.new().setup(il)
	ivar.arms_forward = false
	root.add_child(ivar)
	ivar.add_child(_ladder_mesh(Vector3(0, 1.2, -0.35), Vector3(0.25, 0, 0)))
	# His ladder, dropped across the road
	var ladder := Node3D.new()
	root.add_child(ladder)
	var mid := _road_pos(0.5)
	ladder.global_position = Vector3(mid.x, w.terrain.height_at(mid.x, mid.z) + 0.08, mid.z)
	ladder.add_child(_ladder_mesh(Vector3.ZERO, Vector3(PI * 0.5, 0.7, 0)))
	_nodes = {"root": root, "lamps": lamps, "choir": choir, "ivar": ivar, "ladder": ladder}


func _ladder_mesh(pos: Vector3, rot: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation = rot
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.3, 0.18)
	for s in [-0.2, 0.2]:
		var rail := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 2.4, 0.05)
		rail.mesh = b
		rail.material_override = m
		rail.position.x = s
		n.add_child(rail)
	for r in 6:
		var rung := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.4, 0.04, 0.04)
		rung.mesh = b
		rung.material_override = m
		rung.position.y = -1.0 + 0.4 * r
		n.add_child(rung)
	return n


func _lamp_post(root: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.global_position = at
	var post := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.09
	cm.height = 2.6
	post.mesh = cm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.2, 0.18, 0.16)
	post.material_override = pm
	post.position.y = 1.3
	n.add_child(post)
	var flame := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.2, 0.26, 0.2)
	flame.mesh = bm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.82, 0.5)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.68, 0.3)
	fm.emission_energy_multiplier = 2.0
	flame.material_override = fm
	flame.position.y = 2.7
	n.add_child(flame)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = 1.2
	l.omni_range = 11.0
	l.position.y = 2.6
	n.add_child(l)
	n.set_meta("light", l)
	n.set_meta("flame", flame)
	return n


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)


# ------------------------------------------------------------------ Lisbet

func meet() -> void:
	var e := ended()
	if e in ["force", "talk"]:
		return
	if taken():
		var replies: Array = [[SAY_FORCE, func(): w.ui.close_all(); force()]]
		if w.flags.has("unlit_pact"):
			replies.append([SAY_PACT, func(): w.ui.close_all(); talk()])
		replies.append([SAY_LET, func(): w.ui.close_all(); let_go()])
		said.append(SAY_HELD)
		w.ui.open_meeting({"name": "Deacon Lisbet Vey", "title": "Of the Quiet Choir, once a lamp-trimmer at Ember Hollow", "say": SAY_HELD, "replies": replies})
		return
	said.append(SAY_KIND)
	w.ui.open_meeting({"name": "Deacon Lisbet Vey", "title": "Of the Quiet Choir, once a lamp-trimmer at Ember Hollow", "say": SAY_KIND,
		"replies": [[SAY_SIT, func(): w.ui.close_all(); sit()], [SAY_WALK_ON, func(): w.ui.close_all(); _mark_met()]]})


func _mark_met() -> void:
	if not w.flags.has("bandmet_" + ID):
		w.shared("_w_flag", ["bandmet_" + ID])
	if met_day() < 0 and ended() == "":
		w.shared("_w_flag", ["choir_met_%d" % int(w.day)])


func sit() -> void:
	_mark_met()
	w.player.stamina = w.player.stamina_max
	w.player.health = maxf(float(w.player.health), minf(100.0, float(w.player.health) + 25.0))
	_tell(SAY_SAT)


func force() -> void:
	w.shared("_w_flag", ["choir_fight"])
	_tell(SAY_FIGHT)


func talk() -> void:
	if not w.flags.has("unlit_pact"):
		return
	w.shared("_w_flag", ["bandend_%s_talk" % ID])
	_tell(SAY_TALKED)


func let_go() -> void:
	w.shared("_w_flag", ["bandend_%s_went" % ID])
	w.shared("_w_flag", ["choir_went_%d" % int(w.day)])
	_tell(SAY_WENT)


## (host) The Choir roused: they rise as foes about their ring; all down, Ivar is free. Let alone, it is put by.
func host_tick(dt: float) -> void:
	if not w.flags.has("choir_fight") or ended() != "" or not ready():
		return
	var at := camp()
	if _foes.is_empty():
		var rr := RandomNumberGenerator.new()
		rr.seed = hash([int(w.world_seed), ID, int(w.day)])
		for k in WHearthless.roster(rr, FOES, WHearthless.early(w)):
			var e = w._spawn_near(k, at, 4.0, 10.0, true)
			if e == null:
				continue
			e.set_meta("raid", true)
			if e.has_method("seek"):
				e.seek(at, 40.0)
			_foes.append(e)
		_fight_t = 0.0
		if not _foes.is_empty():
			w.shared("_w_band_dress", [_foes.map(func(f): return int(f.net_id)), Color(0.42, 0.42, 0.42), "head"])
		return
	_fight_t += dt
	var up := _foes.filter(func(f): return is_instance_valid(f) and f.is_alive())
	if up.is_empty():
		_foes.clear()
		w.shared("_w_flag", ["bandend_%s_force" % ID])
		said.append(SAY_FREED)
		w.shared("_w_band_says", [ID, at, SAY_FREED])
		return
	var near := false
	for t in w.targets():
		if is_instance_valid(t) and (t as Node3D).global_position.distance_to(at) < GIVE_UP:
			near = true
	if not near:
		for f in up:
			f.die(false)
		_foes.clear()
		w.flags.erase("choir_fight")


## Lisbet's ring, for the compass, while Ivar is held there: [where, label].
func mark() -> Array:
	if not ready() or not taken():
		return []
	return [camp(), "The Quiet Choir"]
