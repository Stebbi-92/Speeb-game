class_name WPenitents
extends RefCounted
## The Penitents (the road ledger, 13): four of Gallowmere's young in black coats with a white strip at the cuff.
## Aldo Kross, eighteen, Warden Saul Kross's son, leads them; Rosa's older brother Teo, Hesper (who carries the lamp)
## and Ban walk with him. They sleep in Gallowmere by day and walk its roads by night, guarding pilgrims who do not
## want them. They want to pay for what their grandparents did. Aldo has read his great-grandmother Ebba's name in
## the ledgers and does not know what she wrote. Corvin does.
##
## They are not on the road until the pilgrim has heard Corvin's bargain (the main road's Act III: "You put out the
## beacons"). Before that Gallowmere's young stay home, and nobody walks its roads for the town's sake.
##
## Met on the road by night ("We're from Gallowmere. I know. Let us walk with you anyway."): they fall in behind the
## pilgrim until dawn, or until the pilgrim leaves Gallowmere's roads. The turn: Corvin asks the pilgrim to send them
## home before something tells Aldo, and tells what Ebba wrote and where the bowl is. The ends, at Aldo: tell him the
## truth about Ebba's bowl (he goes to the Kiln to see Hal's bell, and Hal learns too); send them home (they keep
## walking, without the pilgrim); or let them walk with the pilgrim to the lip at the ninth vigil (they stand on the
## lip with Gallowmere, and its rifles shoot more often: WMouth).
##
## Where they walk comes from the day and the clock; what is settled is in the flags.

const ID := "penitents"
const NAMES := ["Aldo Kross", "Teo", "Hesper", "Ban"]
const HOME_OFF := Vector2(10.0, 12.0)   ## where they sleep by day, off Gallowmere's middle
const KILN_OFF := Vector2(2.5, -4.0)    ## Aldo at the Kiln, by Hal, once he knows
const SHOW := 160.0
const MEET := 8.0
const OUT_H := 4.0            ## hours from dusk to the road's far end; then back by dawn
const BEHIND := 5.0           ## how far behind the pilgrim they walk
const WITH_REACH := 450.0     ## they walk with a pilgrim this far from Gallowmere, and no further
const CATCH_UP := 9.0         ## metres a second they close on the pilgrim

const SAY_MEET := "\"We're from Gallowmere. I know. Let us walk with you anyway.\""
const SAY_AGAIN := "\"If you see a lamp on the road at night, it's us.\""
const SAY_LIP_NIGHT := "\"Home. All four of us. Count us.\""
const SAY_GONE := "The Penitents walk on at the edge of the lamp. They do not come any closer."
const SAY_CORVIN_ASK := "Your young ones walk the roads at night. Aldo Kross and the rest."
const SAY_CORVIN_TURN := "Corvin does not look up from the ledger.\n\n\"Saul's boy. He has read his great-grandmother's name in these books, and he thinks that walking the road pays for it.\n\nHe does not know what she wrote. Ebba Kross took down the terms, the night we made the bargain. The Mouth cannot write, so she wrote for it, on the inside of a beacon bowl. That bowl is at the Kiln now. Old Hal is melting it into his bell, and he has never looked inside.\n\nSend them home before something tells Aldo. Please.\""
const SAY_ASK := "Aldo looks at you for a long moment. \"Corvin's talked to you. I can see it on you. What did he say?\""
const SAY_TRUTH := "Your great-grandmother wrote the bargain down. It is inside a bowl at the Kiln."
const SAY_HOME := "Go home, Aldo. All four of you."
const SAY_LIP := "Walk with me to the lip, when the ninth is lit."
const SAY_TOLD := "Aldo is quiet a long time. Hesper holds the lamp up to his face, and he turns away from it.\n\n\"Then I'll go and read it myself.\""
const SAY_SENT := "\"We'll go home.\" Aldo does not look at you. \"And then we'll go out again. Without you.\""
const SAY_WITH := "\"The lip.\" Aldo's hand goes to the white strip at his cuff. \"All four of us. We'll be there before you.\""
const SAY_HAL_ASK := "Aldo Kross came to see your bell."
const SAY_HAL := "Hal puts down the tongs.\n\n\"The Kross boy read me the inside of that bowl before it went in the pot. Forty years at this fire, and I never once looked inside it.\n\nThe bell can wait. I have not decided what it will be.\""
const SAY_ALDO_KILN := "\"I read it three times. She had a good hand. That's the worst of it.\""

var w
var said: Array = []          ## (testing aid)
var _nodes := {}
var _met_key := ""
var _with := -999             ## (this machine) the night they walk with this pilgrim
var _at := Vector3.INF        ## where they are drawn, walking with the pilgrim


func _init(world) -> void:
	w = world


## The step of the main road where Corvin tells the bargain.
static func bargain_step() -> int:
	for i in WQuests.MAIN.size():
		if str(WQuests.MAIN[i].get("who", "")) == "corvin":
			return i
	return WQuests.MAIN.size()


## Whether the pilgrim has heard Corvin's bargain, so that Gallowmere's young have gone out on the roads.
func open() -> bool:
	if w.get("quests") == null:
		return false
	if w.flags.has("done_main"):
		return true
	return int(w.quests.main_stage()) > bargain_step()


func ready() -> bool:
	return WPlaces.SETTLEMENTS.has("gallowmere") and w.get("terrain") != null


func ended() -> String:
	for e in ["truth", "home", "lip"]:
		if w.flags.has("bandend_%s_%s" % [ID, e]):
			return e
	return ""


func night_now() -> bool:
	var h := float(w.clock)
	return h >= float(w.weather.dusk()) or h < float(w.weather.dawn())


## Which night it is: the day it began.
func night_no() -> int:
	return int(w.day) - (1 if float(w.clock) < float(w.weather.dawn()) else 0)


func home() -> Vector3:
	return w.gpos(WPlaces.spos("gallowmere") + HOME_OFF)


## Tonight's road: one of the roads out of Gallowmere, a new one each night. [pts, length], or [].
func tonight() -> Array:
	var rs: Array = []
	for r in WPlaces.roads:
		var pts := PackedVector2Array(r[2])
		if pts.size() < 2:
			continue
		if str(r[0]) == "gallowmere":
			rs.append(pts)
		elif str(r[1]) == "gallowmere":
			pts.reverse()
			rs.append(pts)
	if rs.is_empty():
		return []
	var pts: PackedVector2Array = rs[posmod(night_no(), rs.size())]
	return [pts, WLongLine._len(pts)]


## A place on a road of tonight(), f of the way along its length. (testing aid)
func gpos_on(rd: Array, f: float) -> Vector3:
	return w.gpos(WWardens.at_along(rd[0], float(rd[1]) * f))


## Where they are (the first of them): nowhere until Corvin's bargain is heard; at home in Gallowmere by day; on
## tonight's road by night (out until OUT_H, back by dawn); Aldo alone at the Kiln once he knows.
func where() -> Vector3:
	if not open() or not ready():
		return Vector3.INF
	if ended() == "truth":
		var hal: Dictionary = WPlaces.PEOPLE.get("hal", {})
		var k := str(hal.get("at", "kiln"))
		if not WPlaces.SETTLEMENTS.has(k):
			return Vector3.INF
		return w.gpos(WPlaces.spos(k) + Vector2(hal.get("off", Vector2.ZERO)) + KILN_OFF)
	if not night_now():
		return home()
	var rd := tonight()
	if rd.is_empty():
		return home()
	var h := float(w.clock)
	var dusk := float(w.weather.dusk())
	var hs := h - dusk if h >= dusk else h + 24.0 - dusk
	var night_len := 24.0 - dusk + float(w.weather.dawn())
	var t := hs / OUT_H if hs < OUT_H else 1.0 - (hs - OUT_H) / maxf(1.0, night_len - OUT_H)
	var ln := float(rd[1]) * 0.6
	return w.gpos(WRoadKeep.round(w, WWardens.at_along(rd[0], clampf(t, 0.0, 1.0) * ln + 25.0)))


## Who is about: all four; Aldo alone once he has gone to the Kiln.
func who() -> Array:
	return ["Aldo Kross"] if ended() == "truth" else NAMES


## Whether they walk with this pilgrim now: tonight, met, and not sent home.
func walking_with() -> bool:
	if _with != night_no() or not night_now() or ended() in ["truth", "home"]:
		return false
	var pp: Vector3 = w.player.global_position
	return Vector2(pp.x, pp.z).distance_to(WPlaces.spos("gallowmere")) < WITH_REACH


func local_tick(delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null or not ready():
		return
	var at := where()
	if at == Vector3.INF:
		_free()
		return
	var pp: Vector3 = w.player.global_position
	if walking_with():
		var back := Vector3(sin(w.player.rotation.y), 0, cos(w.player.rotation.y)) * BEHIND
		var want := pp + back
		if _at == Vector3.INF or _at.distance_to(want) > 30.0:
			_at = want
		else:
			_at = _at.move_toward(want, CATCH_UP * maxf(delta, 0.0))
		at = _at
	else:
		_at = Vector3.INF
	if at.distance_to(pp) > SHOW:
		_free()
		return
	_draw(at)
	var key := "%d:%s:%s" % [night_no(), str(w.flags.has("penitents_turn")), ended()]
	if (night_now() or ended() == "truth") and at.distance_to(pp) < MEET and _met_key != key and w.player.vessel == null and w.ui != null and not w.ui.is_open():
		_met_key = key
		meet()


func meet() -> void:
	var e := ended()
	if e == "truth":
		_tell("Aldo Kross: " + SAY_ALDO_KILN)   # (at the Kiln, by Hal's bell)
		return
	if e == "home":
		_tell(SAY_GONE)
		return
	_with = night_no()
	if not w.flags.has("bandmet_" + ID):
		w.shared("_w_flag", ["bandmet_" + ID])
		_tell("Aldo Kross: " + SAY_MEET)
		return
	if e == "lip":
		_tell("Aldo Kross: " + SAY_LIP_NIGHT)
		return
	if not w.flags.has("penitents_turn"):
		_tell("Aldo Kross: " + SAY_AGAIN)
		return
	var replies: Array = [[SAY_TRUTH, func(): w.ui.close_all(); tell_truth()], [SAY_HOME, func(): w.ui.close_all(); send_home()]]
	if not w.lit.has(8):
		replies.append([SAY_LIP, func(): w.ui.close_all(); to_the_lip()])
	said.append(SAY_ASK)
	w.ui.open_meeting({"name": "Aldo Kross", "title": "Of the Penitents, Warden Saul Kross's son", "say": SAY_ASK, "replies": replies})


## Corvin's word: the turn, once the pilgrim has met the Penitents.
func corvin_options() -> Array:
	var out: Array = []
	if open() and w.flags.has("bandmet_" + ID) and not w.flags.has("penitents_turn") and ended() == "":
		out.append([SAY_CORVIN_ASK, func(): return turn()])
	return out


## Hal's word, once Aldo has come to the Kiln.
func hal_options() -> Array:
	var out: Array = []
	if ended() == "truth" and not w.flags.has("penitents_hal"):
		out.append([SAY_HAL_ASK, func(): return hal_learns()])
	return out


func turn() -> String:
	w.shared("_w_flag", ["penitents_turn"])
	said.append(SAY_CORVIN_TURN)
	return SAY_CORVIN_TURN


func hal_learns() -> String:
	w.shared("_w_flag", ["penitents_hal"])
	said.append(SAY_HAL)
	return SAY_HAL


func tell_truth() -> void:
	w.shared("_w_flag", ["bandend_%s_truth" % ID])
	_with = -999
	_tell("Aldo Kross: " + SAY_TOLD)


func send_home() -> void:
	w.shared("_w_flag", ["bandend_%s_home" % ID])
	_with = -999
	_tell("Aldo Kross: " + SAY_SENT)


func to_the_lip() -> void:
	if w.lit.has(8):
		return
	w.shared("_w_flag", ["bandend_%s_lip" % ID])
	_tell("Aldo Kross: " + SAY_WITH)


## Whether they stand on the lip at the ninth vigil (WMouth).
func on_lip() -> bool:
	return ended() == "lip"


# ------------------------------------------------------------------ drawing

## One of them: a Gallowmere look, in a black coat, bare-headed, hands empty.
static func look_of(nm: String) -> Dictionary:
	var look := Figure.townsman(("penitents:" + nm).hash(), "gallowmere")
	look.coat = 1
	look.dye = 7
	look.cloak = 0
	look.head = 0
	look.held = 0
	return look


func _draw(at: Vector3) -> void:
	var names := who()
	if _nodes.is_empty() or not is_instance_valid(_nodes.root) or _nodes.who != names:
		_build(names)
	var night := night_now()
	var kiln := ended() == "truth"
	var with := walking_with()
	var figs: Array = _nodes.figs
	for i in figs.size():
		var f: Figure = figs[i]
		var p := at + Vector3(-1.3 * i, 0, 1.0 * (i % 2))
		if with:
			var side := Vector3(cos(w.player.rotation.y), 0, -sin(w.player.rotation.y))
			var back := Vector3(sin(w.player.rotation.y), 0, cos(w.player.rotation.y))
			p = at + side * (float(i % 2) * 2.0 - 1.0) * 1.1 + back * 1.6 * float(i / 2)
		elif not night and not kiln:
			var th := TAU * float(i) / figs.size()
			p = at + Vector3(sin(th), 0, cos(th)) * 2.2
		p.y = w.terrain.height_at(p.x, p.z)
		var was := f.global_position
		var mv := Vector2(p.x - was.x, p.z - was.z)
		if mv.length() > 0.001 and mv.length() < 3.0:
			f.rotation.y = atan2(mv.x, mv.y)
		elif not night and not kiln:
			f.rotation.y = atan2(at.x - p.x, at.z - p.z)
		f.sit = 1.0 if not night and not kiln else 0.0
		if f.sit > 0.5:
			p.y -= Figure.SIT_DROP
		f.global_position = p
		f.stride = 1.0 if mv.length() > 0.0005 and mv.length() < 3.0 else 0.0
		f.walk += clampf(mv.length(), 0.0, 1.0) * Figure.WALK_PER_M
	var lamp: OmniLight3D = _nodes.get("lamp")
	if lamp != null and is_instance_valid(lamp):
		lamp.visible = night and not kiln


func _build(names: Array) -> void:
	_free()
	var root := Node3D.new()
	root.name = "Penitents"
	w.add_child(root)
	var figs: Array = []
	var lamp: OmniLight3D = null
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.92, 0.91, 0.88)
	for i in names.size():
		var f := Figure.new().setup(look_of(str(names[i])))
		root.add_child(f)
		figs.append(f)
		# The white strip at the cuff, so they are known on the road
		for s in [-1.0, 1.0]:
			var cm := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.055
			cy.bottom_radius = 0.055
			cy.height = 0.05
			cm.mesh = cy
			cm.material_override = white
			cm.position = Vector3(0.3 * s, 0.9, 0.04)
			f.add_child(cm)
		if names[i] == "Hesper":
			# She carries the lamp at the back
			lamp = OmniLight3D.new()
			lamp.light_color = Color(1.0, 0.78, 0.5)
			lamp.light_energy = 1.1
			lamp.omni_range = 7.0
			lamp.position = Vector3(0.35, 1.1, 0.2)
			f.add_child(lamp)
	var lbl := Label3D.new()
	lbl.text = "The Penitents" if names.size() > 1 else "Aldo Kross"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.006
	lbl.modulate = Color(0.82, 0.8, 0.76)
	lbl.position = Vector3(0, 2.3, 0)
	lbl.visibility_range_end = 40.0
	figs[0].add_child(lbl)
	_nodes = {"root": root, "figs": figs, "who": names, "lamp": lamp}


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)
