class_name WLampless
extends RefCounted
## The Lampless (the road ledger, 14): four of the Unlit with oil-black hands, Mattie Sorrel their leader, who was
## Benedek's apprentice until five years ago and was told he would never be oilwright (Benedek does not remember
## saying it). Grue, a breaker; Dwyn, a gunman; Annet, who poured the bad batch. They keep a dry well south of the
## Lantern Well and walk its cart roads by night. They want Benedek's measure, to make oil that will not catch.
##
## Met on the road by night: a kindness ("Cart's heavy? Leave it with us. Go home."). The turn: Benedek tells the
## pilgrim a barrel of the Well's beacon oil would not light at the vigil, and it was marked with an eye. The ends, at
## Mattie: bring him to Benedek (Benedek says the words he forgot, Mattie stays at the Well as apprentice, and
## Benedek renders the pilgrim beacon oil); break the Lampless (they rise as foes at their well; the oil is safe and
## Benedek never knows why); or, with Mother Ruth's pact, give Mattie the measure (the Unlit foul one flask of the
## pilgrim's beacon oil).
##
## Where they walk comes from the day and the clock; what is settled is in the flags.

const ID := "lampless"
const NAMES := ["Mattie Sorrel", "Grue", "Dwyn", "Annet"]
const SOUTH := 260.0          ## their dry well, this far south of the Well
const SHOW := 160.0
const MEET := 8.0
const OUT_H := 4.0            ## hours from dusk to the road's far end; then back by dawn
const FOES := 4
const GIVE_UP := 150.0
const OILS := 2               ## beacon oil Benedek renders, with Mattie back

const SAY_MEET := "\"Cart's heavy? Leave it with us. Go home.\""
const SAY_BENEDEK_ASK := "Any trouble at the Well?"
const SAY_BENEDEK_TURN := "\"A barrel of my beacon oil would not light at the vigil. Not a spark. Somebody had cut an eye in the lid.\" He wipes his hands. \"An eye. Who does that?\""
const SAY_ASK := "Mattie turns his black hands over. \"He told me I'd never be oilwright. Said it in front of everyone. Doesn't even remember.\""
const SAY_BRING := "Come and tell him that yourself."
const SAY_BREAK := "No more fouled barrels."
const SAY_GIVE := "Here is the measure."
const SAY_WALK := "Mattie walks to the Well beside you. Benedek hears him out, and is a long time quiet."
const SAY_SORRY := "\"I said that? To you?\" Benedek takes off his gloves. \"I was wrong. Stay. I need hands that love the work.\""
const SAY_FIGHT := "Grue cracks his knuckles. \"Then go home in pieces.\""
const SAY_BROKEN := "The Lampless are done. No barrel at the Well will be marked again."
const SAY_GIVEN := "Mattie says the measure back to you twice, then a third time, and smiles for the first time."
const SAY_FOULED := "One flask of your beacon oil has gone thin and grey. It will not catch. There is an eye scratched in the stopper."
const SAY_APPRENTICE := "\"Mattie's measuring better than I do. Here, two flasks. Go and light something.\""

var w
var said: Array = []          ## (testing aid)
var camp := Vector3.INF
var _laid := false
var _nodes := {}
var _met_key := ""
var _foes: Array = []         ## (host) the Lampless, roused
var _foul_day := -1


func _init(world) -> void:
	w = world


func lay() -> void:
	_laid = true
	camp = Vector3.INF
	if not WPlaces.SETTLEMENTS.has("lanternwell") or w.get("terrain") == null:
		return
	var wl := WPlaces.spos("lanternwell")
	var p := wl + Vector2(0, SOUTH)
	if p.y > 840.0:
		p = wl + Vector2(SOUTH, 0) * (1.0 if wl.x < 0.0 else -1.0)   # (the Well near the world's south edge: off to one side instead)
	camp = w.gpos(p)


func ready() -> bool:
	if not _laid:
		lay()
	return camp != Vector3.INF


func ended() -> String:
	for e in ["benedek", "broken", "measure"]:
		if w.flags.has("bandend_%s_%s" % [ID, e]):
			return e
	return ""


func night_now() -> bool:
	var h := float(w.clock)
	return h >= float(w.weather.dusk()) or h < float(w.weather.dawn())


## Tonight's cart road: one of the roads out of the Well, a new one each night. [pts, length], or [].
func tonight() -> Array:
	var rs: Array = []
	for r in WPlaces.roads:
		var pts := PackedVector2Array(r[2])
		if pts.size() < 2:
			continue
		if str(r[0]) == "lanternwell":
			rs.append(pts)
		elif str(r[1]) == "lanternwell":
			pts.reverse()
			rs.append(pts)
	if rs.is_empty():
		return []
	var n := int(w.day) - (1 if float(w.clock) < float(w.weather.dawn()) else 0)
	var pts: PackedVector2Array = rs[posmod(n, rs.size())]
	return [pts, WLongLine._len(pts)]


## Where they are (the first of them): on tonight's road by night (out until OUT_H, back by dawn), at the dry well by
## day; nowhere once broken; Mattie at the Well once he is back with Benedek.
func where() -> Vector3:
	var e := ended()
	if e == "broken":
		return Vector3.INF
	if e == "benedek":
		var b := WPlaces.spos("lanternwell") + Vector2(2.0, -8.0)
		return w.gpos(b)
	if not night_now():
		return camp + Vector3(2.5, 0, 0)
	var rd := tonight()
	if rd.is_empty():
		return camp + Vector3(2.5, 0, 0)
	var h := float(w.clock)
	var hs := h - float(w.weather.dusk()) if h >= float(w.weather.dusk()) else h + 24.0 - float(w.weather.dusk())
	var night_len := 24.0 - float(w.weather.dusk()) + float(w.weather.dawn())
	var t := hs / OUT_H if hs < OUT_H else 1.0 - (hs - OUT_H) / maxf(1.0, night_len - OUT_H)
	var ln := float(rd[1]) * 0.85
	return w.gpos(WRoadKeep.round(w, WWardens.at_along(rd[0], clampf(t, 0.0, 1.0) * ln + 30.0)))


## Who is about: all four; Mattie alone once he stays at the Well.
func who() -> Array:
	return ["Mattie Sorrel"] if ended() == "benedek" else NAMES


func local_tick(_delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null or not ready():
		return
	var pp: Vector3 = w.player.global_position
	var at := where()
	_foul_tick()
	if at == Vector3.INF or at.distance_to(pp) > SHOW:
		_free()
		return
	_draw(at)
	var key := "%d:%s:%s" % [int(w.day), str(w.flags.has("lampless_turn")), ended()]
	if at.distance_to(pp) < MEET and _met_key != key and w.player.vessel == null and w.ui != null and not w.ui.is_open() and ended() == "":
		_met_key = key
		meet()


func meet() -> void:
	if ended() != "":
		return
	if not w.flags.has("bandmet_" + ID):
		w.shared("_w_flag", ["bandmet_" + ID])
		w.shared("_w_flag", ["lampless_met_%d" % int(w.day)])
		_tell("Mattie Sorrel: " + SAY_MEET)
		return
	if not w.flags.has("lampless_turn"):
		_tell("Mattie Sorrel: " + SAY_MEET)
		return
	var replies: Array = [[SAY_BRING, func(): w.ui.close_all(); bring()], [SAY_BREAK, func(): w.ui.close_all(); break_them()]]
	if w.flags.has("unlit_pact"):
		replies.append([SAY_GIVE, func(): w.ui.close_all(); give_measure()])
	said.append(SAY_ASK)
	w.ui.open_meeting({"name": "Mattie Sorrel", "title": "Of the Lampless, once Benedek's apprentice", "say": SAY_ASK, "replies": replies})


## Benedek's word: the turn, once the pilgrim has met the Lampless; and, with Mattie back, oil now and then.
func benedek_options() -> Array:
	var out: Array = []
	if w.flags.has("bandmet_" + ID) and not w.flags.has("lampless_turn") and ended() == "":
		out.append([SAY_BENEDEK_ASK, func(): return turn()])
	if ended() == "benedek" and not w.flags.has("lampless_oil_%d" % (int(w.day) / 7)):
		out.append(["How is Mattie doing?", func(): return apprentice_oil()])
	return out


func turn() -> String:
	w.shared("_w_flag", ["lampless_turn"])
	said.append(SAY_BENEDEK_TURN)
	return SAY_BENEDEK_TURN


func apprentice_oil() -> String:
	w.shared("_w_flag", ["lampless_oil_%d" % (int(w.day) / 7)])
	w.inv.add("beacon_oil", OILS)
	said.append(SAY_APPRENTICE)
	return SAY_APPRENTICE


func bring() -> void:
	w.shared("_w_flag", ["bandend_%s_benedek" % ID])
	_tell(SAY_WALK)
	_tell("Benedek: " + SAY_SORRY)


func break_them() -> void:
	w.shared("_w_flag", ["lampless_fight"])
	_tell("Grue: " + SAY_FIGHT)


func give_measure() -> void:
	if not w.flags.has("unlit_pact"):
		return
	w.shared("_w_flag", ["bandend_%s_measure" % ID])
	w.shared("_w_flag", ["lampless_foul_owed"])
	_tell(SAY_GIVEN)


## Given the measure, the Unlit foul one flask of the pilgrim's beacon oil, at the next dusk it is carried.
func _foul_tick() -> void:
	if not w.flags.has("lampless_foul_owed") or not night_now() or _foul_day == int(w.day):
		return
	_foul_day = int(w.day)
	if w.inv.count("beacon_oil") < 1:
		return
	w.inv.take("beacon_oil", 1)
	w.inv.add("oil", 1)
	w.flags.erase("lampless_foul_owed")
	w.shared("_w_flag", ["lampless_fouled"])
	_tell(SAY_FOULED)


## (host) The Lampless, roused, rise at their dry well; all down, they are broken. Let alone, it is put by.
func host_tick(dt: float) -> void:
	if not w.flags.has("lampless_fight") or ended() != "" or not ready():
		return
	var at := where()
	if _foes.is_empty():
		var rr := RandomNumberGenerator.new()
		rr.seed = hash([int(w.world_seed), ID, int(w.day)])
		for k in WHearthless.roster(rr, FOES, WHearthless.early(w)):
			var e = w._spawn_near(k, at, 5.0, 10.0, true)
			if e == null:
				continue
			e.set_meta("raid", true)
			if e.has_method("seek"):
				e.seek(at, 40.0)
			_foes.append(e)
		if not _foes.is_empty():
			w.shared("_w_band_dress", [_foes.map(func(f): return int(f.net_id)), Color(0.05, 0.05, 0.05), "arm"])
		return
	var up := _foes.filter(func(f): return is_instance_valid(f) and f.is_alive())
	if up.is_empty():
		_foes.clear()
		w.shared("_w_flag", ["bandend_%s_broken" % ID])
		said.append(SAY_BROKEN)
		w.shared("_w_band_says", [ID, at, SAY_BROKEN])
		return
	if not w.targets().any(func(t): return is_instance_valid(t) and (t as Node3D).global_position.distance_to(at) < GIVE_UP):
		for f in up:
			f.die(false)
		_foes.clear()
		w.flags.erase("lampless_fight")


# ------------------------------------------------------------------ drawing

func _draw(at: Vector3) -> void:
	var names := who()
	if _nodes.is_empty() or not is_instance_valid(_nodes.root) or _nodes.who != names:
		_build(names)
	var night := night_now() and ended() == ""
	var figs: Array = _nodes.figs
	for i in figs.size():
		var f: Figure = figs[i]
		var p := at + Vector3(-1.4 * i, 0, 1.1 * (i % 2))
		if not night and ended() == "":
			var th := TAU * float(i) / figs.size()
			p = camp + Vector3(sin(th), 0, cos(th)) * 2.4
		p.y = w.terrain.height_at(p.x, p.z)
		var was := f.global_position
		var mv := Vector2(p.x - was.x, p.z - was.z)
		if mv.length() > 0.001 and mv.length() < 3.0:
			f.rotation.y = atan2(mv.x, mv.y)
		elif not night and ended() == "":
			f.rotation.y = atan2(camp.x - p.x, camp.z - p.z)
		f.sit = 1.0 if not night and ended() == "" else 0.0
		if f.sit > 0.5:
			p.y -= Figure.SIT_DROP
		f.global_position = p
		f.stride = 1.0 if night and mv.length() > 0.0005 and mv.length() < 3.0 else 0.0
		f.walk += clampf(mv.length(), 0.0, 1.0) * Figure.WALK_PER_M
	(_nodes.well as Node3D).visible = ended() == ""


func _build(names: Array) -> void:
	_free()
	var root := Node3D.new()
	root.name = "Lampless"
	w.add_child(root)
	var figs: Array = []
	for i in names.size():
		var look := Figure.seeded(hash("lampless:" + str(names[i])))
		look.coat = 4 if names[i] == "Grue" else 1
		look.dye = 7
		look.head = 0 if names[i] == "Mattie Sorrel" else 3
		look.trinket = 1 if names[i] == "Dwyn" else 0
		var f := Figure.new().setup(look)
		f.arms_forward = names[i] == "Dwyn"
		root.add_child(f)
		figs.append(f)
		# Oil-black hands
		for s in [-1.0, 1.0]:
			var hm := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.07
			sm.height = 0.14
			hm.mesh = sm
			var mm := StandardMaterial3D.new()
			mm.albedo_color = Color(0.03, 0.03, 0.03)
			mm.roughness = 0.2
			hm.material_override = mm
			hm.position = Vector3(0.3 * s, 0.85, 0.05)
			f.add_child(hm)
	var lbl := Label3D.new()
	lbl.text = "The Lampless" if names.size() > 1 else "Mattie Sorrel"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.006
	lbl.modulate = Color(0.7, 0.68, 0.64)
	lbl.position = Vector3(0, 2.3, 0)
	lbl.visibility_range_end = 40.0
	figs[0].add_child(lbl)
	# Their dry well: a ring of stones, no rope
	var well := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.2
	cm.bottom_radius = 1.3
	cm.height = 0.9
	well.mesh = cm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.4, 0.37, 0.33)
	well.material_override = wm
	root.add_child(well)
	well.global_position = Vector3(camp.x, w.terrain.height_at(camp.x, camp.z) + 0.4, camp.z)
	_nodes = {"root": root, "figs": figs, "who": names, "well": well}


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)
