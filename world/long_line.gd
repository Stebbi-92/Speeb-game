class_name WLongLine
extends RefCounted
## Orla's Long Line (the road ledger, 12): three wagons under Orla's red and nine guards, Bertil Crane their master,
## driving the Crossing to Cinderwick, the Lantern Well, the Kiln and back over eight days: a day on the road, a day
## in the town's yard, each leg. They want to get through a season without losing a wagon.
##
## Met: "Walking our way? Walk at the back. Pay's at the end." Walk a leg with them to the next yard and Bertil pays.
## The turn: another day on the road with them, past halfway, the pilgrim sees that one of Marro's sealed crates on the
## third wagon is an Order thing (it is bound for the Unlit). The ends, at Bertil: let it go through (Marro's
## customers are pleased; Bertil passes on Marro's thanks), give it to Orla (she wants to know who is buying), or break
## it open on the road (Bertil is sacked for it, and comes to sit at the pilgrim's fire).
##
## Where the Line is comes from the day and the clock; what is settled is in the flags.

const ID := "long_line"
const ROUTE := ["hesk", "cinderwick", "lanternwell", "kiln", "hesk"]
const LOOP := 8               ## days round
const OUT_AFTER := 1.0        ## hours after dawn they set out
const IN_BEFORE := 1.5        ## hours before dusk they are in
const SHOW := 180.0
const MEET := 9.0
const WITH := 45.0            ## near enough to be walking with them
const GAP := 8.0              ## paces between wagons
const GUARDS := 9
const PAY := 15
const THANKS := 30
const CREW := ["Bertil Crane", "Tess", "Gammer Holt", "Jory Wain"]
const RED := Color(0.62, 0.12, 0.1)

const SAY_MEET := "Walking our way? Walk at the back. Pay's at the end."
const SAY_PAID := "Bertil counts %d coin into your hand at the yard gate. \"Same again, any leg.\""
const SAY_CRATE := "One of Marro's sealed crates on the third wagon has an Order seal under the wax, and it is warm to the touch. It is bound for the Unlit."
const SAY_ASK := "\"You saw it, then.\" Bertil keeps his eyes on the road. \"I drove the eleventh wagon's partner. I know what Marro ships. What do you want done?\""
const SAY_THROUGH := "Let it go through."
const SAY_ORLA := "Orla should see it."
const SAY_BREAK := "Break it open, here."
const SAY_WENT := "\"Marro's customers will be pleased.\" Bertil hands you %d coin with Marro's thanks, and does not look at you."
const SAY_TO_ORLA := "Bertil sends Jory back to the Crossing with the crate. \"Orla will want to know who's buying.\""
const SAY_BROKE := "The crate splits. Inside, wrapped in a vestment, a painted icon with its eyes open. Bertil sighs. \"Orla will have my wagons for this. Well. Twenty years was enough.\""
const SAY_FIRE := "\"Your fire's warmer than the yard's. I'll keep it a while, if you'll have me.\""

var w
var said: Array = []          ## (testing aid)
var _nodes := {}
var _met_key := ""
var _walk_day := -1
var _paid_day := -1
var _seen_day := -1
var _by_fire: Figure          ## Bertil at the pilgrim's fire, once sacked


func _init(world) -> void:
	w = world


func ended() -> String:
	for e in ["through", "orla", "broke"]:
		if w.flags.has("bandend_%s_%s" % [ID, e]):
			return e
	return ""


## Today's leg: [from, to, on the road today].
func leg() -> Array:
	var d := posmod(int(w.day), LOOP)
	var k := d / 2
	return [ROUTE[k], ROUTE[k + 1], d % 2 == 0]


## The road between two towns, from the first: [pts, length].
func road(a: String, b: String) -> Array:
	for r in WPlaces.roads:
		var pts := PackedVector2Array(r[2])
		if pts.size() < 2:
			continue
		if str(r[0]) == a and str(r[1]) == b:
			return [pts, _len(pts)]
		if str(r[0]) == b and str(r[1]) == a:
			pts.reverse()
			return [pts, _len(pts)]
	var pts2 := PackedVector2Array([WPlaces.spos(a), WPlaces.spos(b)])
	return [pts2, _len(pts2)]


static func _len(pts: PackedVector2Array) -> float:
	var ln := 0.0
	for i in pts.size() - 1:
		ln += pts[i].distance_to(pts[i + 1])
	return ln


## How far along today's road the lead wagon is, 0 to 1 (0 in the yard before setting out; 1 in the next yard).
func along() -> float:
	var lg := leg()
	if not bool(lg[2]):
		return 1.0
	var a := float(w.weather.dawn()) + OUT_AFTER
	var b := float(w.weather.dusk()) - IN_BEFORE
	return clampf((float(w.clock) - a) / maxf(1.0, b - a), 0.0, 1.0)


func moving() -> bool:
	var t := along()
	return bool(leg()[2]) and t > 0.0 and t < 1.0


## A place along today's road, k paces behind the lead, side paces to its right.
func at(k := 0.0, side := 0.0) -> Vector3:
	var lg := leg()
	var rd := road(str(lg[0]), str(lg[1]))
	var pts: PackedVector2Array = rd[0]
	var ln := float(rd[1])
	# in a yard: drawn up a little off the town's middle, on the road out
	var t := along()
	var d := clampf(ln * t, 0.0, ln)
	d = clampf(d, 20.0, ln - 20.0) if ln > 60.0 else d
	d = maxf(0.0, d - k)
	var p := WWardens.at_along(pts, d)
	var q := WWardens.at_along(pts, minf(ln, d + 2.0))
	var dir := (q - p).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(0, 1)
	p += Vector2(-dir.y, dir.x) * side
	return w.gpos(WRoadKeep.round(w, p))


func lead_at() -> Vector3:
	return at(0.0, 0.0)


## The crew (and Bertil, until he is sacked).
func crew() -> Array:
	return CREW.slice(1) if ended() == "broke" else CREW


func local_tick(_delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null or WPlaces.roads.is_empty():
		return
	var pp: Vector3 = w.player.global_position
	var la := lead_at()
	var d := la.distance_to(pp)
	if d > SHOW:
		_free()
	else:
		_draw(la)
	_fire_tick(pp)
	var lg := leg()
	# Walking with them, and paid at the yard
	if moving() and d < WITH and w.flags.has("bandmet_" + ID):
		_walk_day = int(w.day)
	if bool(lg[2]) and along() >= 1.0 and _walk_day == int(w.day) and _paid_day != int(w.day) and d < WITH and ended() != "broke":
		_paid_day = int(w.day)
		w.inv.add("coin", PAY)
		_tell(SAY_PAID % PAY)
	# The turn: another day on the road with them, past halfway, by the third wagon
	if moving() and along() > 0.5 and ended() == "" and not w.flags.has("longline_turn") and _seen_day != int(w.day):
		var md := _met_day()
		if md >= 0 and md != int(w.day) and at(GAP * 2.0).distance_to(pp) < 20.0:
			_seen_day = int(w.day)
			w.shared("_w_flag", ["longline_turn"])
			_tell(SAY_CRATE)
	var bert := _bertil_at()
	var key := "%d:%s:%s" % [int(w.day), str(w.flags.has("longline_turn")), ended()]
	if bert != Vector3.INF and bert.distance_to(pp) < MEET and _met_key != key and w.player.vessel == null and w.ui != null and not w.ui.is_open():
		_met_key = key
		meet()


func _met_day() -> int:
	for f in w.flags:
		var fs := str(f)
		if fs.begins_with("longline_met_"):
			return int(fs.substr(13))
	return -1


## Bertil: walking at the lead; once sacked, at the pilgrim's fire.
func _bertil_at() -> Vector3:
	if ended() == "broke":
		return fire_at()
	return at(-2.0, 1.2)


## The pilgrim's fire, where Bertil sits once he is sacked, or INF.
func fire_at() -> Vector3:
	if w.get("post") == null:
		return Vector3.INF
	var fid: int = w.post.home_fire()
	if fid < 0 or not w.pieces.has(fid):
		return Vector3.INF
	return (w.pieces[fid].pos as Vector3) + Vector3(1.8, 0, 0.6)


func meet() -> void:
	var e := ended()
	if e == "broke":
		_tell("Bertil Crane: " + SAY_FIRE)
		return
	if not w.flags.has("bandmet_" + ID):
		w.shared("_w_flag", ["bandmet_" + ID])
		w.shared("_w_flag", ["longline_met_%d" % int(w.day)])
		_tell("Bertil Crane: \"%s\"" % SAY_MEET)
		return
	if e == "" and w.flags.has("longline_turn"):
		said.append(SAY_ASK)
		w.ui.open_meeting({"name": "Bertil Crane", "title": "Caravan master of Orla's Long Line", "say": SAY_ASK,
			"replies": [[SAY_THROUGH, func(): w.ui.close_all(); let_through()], [SAY_ORLA, func(): w.ui.close_all(); to_orla()],
				[SAY_BREAK, func(): w.ui.close_all(); break_open()]]})
		return
	_tell("Bertil Crane: \"%s\"" % SAY_MEET)


func let_through() -> void:
	w.shared("_w_flag", ["bandend_%s_through" % ID])
	w.inv.add("coin", THANKS)
	_tell(SAY_WENT % THANKS)


func to_orla() -> void:
	w.shared("_w_flag", ["bandend_%s_orla" % ID])
	w.shared("_w_flag", ["marro_buyer_told"])
	_tell(SAY_TO_ORLA)


func break_open() -> void:
	w.shared("_w_flag", ["bandend_%s_broke" % ID])
	w.inv.add("icon", 1)
	_tell(SAY_BROKE)


## The Line, near, for the compass: [where, label], within 600 m.
func mark() -> Array:
	if w.player == null or WPlaces.roads.is_empty() or not moving():
		return []
	var la := lead_at()
	if la.distance_to(w.player.global_position) > 600.0:
		return []
	return [la, "Orla's Long Line"]


# ------------------------------------------------------------------ drawing

func _draw(la: Vector3) -> void:
	var who := crew()
	if _nodes.is_empty() or not is_instance_valid(_nodes.root) or _nodes.who != who:
		_build(who)
	var mv := moving()
	var wag: Array = _nodes.wagons
	for i in wag.size():
		var p := at(GAP * i)
		var q := at(GAP * i - 2.0)
		_place(wag[i], p, q)
	var figs: Array = _nodes.figs
	for i in figs.size():
		var f: Figure = figs[i]
		var p: Vector3
		var face: Vector3
		var nm: String = str(_nodes.names[i])
		if nm == "Bertil Crane":
			p = _bertil_at()
		elif nm == "Gammer Holt":
			p = at(GAP * 0.0 - 1.6, -0.4)
		elif nm == "Tess":
			p = at(GAP * 1.0 + 2.5, 1.6)
		elif nm == "Jory Wain":
			p = at(GAP * 2.0 + 2.5, -1.6)
		else:
			var g := i - who.size()
			p = at(GAP * (float(g) / 3.0) + 1.0, 2.6 if g % 2 == 0 else -2.6)
		face = p + (lead_at() - at(4.0)).normalized()
		_walk(f, p, face, mv)


func _place(n: Node3D, p: Vector3, q: Vector3) -> void:
	p.y = w.terrain.height_at(p.x, p.z)
	n.global_position = p
	var d := q - p
	if Vector2(d.x, d.z).length() > 0.01:
		n.rotation.y = atan2(d.x, d.z)


func _walk(f: Figure, p: Vector3, face: Vector3, moving_now: bool) -> void:
	p.y = w.terrain.height_at(p.x, p.z)
	var was := f.global_position
	var mv := Vector2(p.x - was.x, p.z - was.z)
	f.global_position = p
	if Vector2(face.x - p.x, face.z - p.z).length() > 0.01:
		f.rotation.y = atan2(face.x - p.x, face.z - p.z)
	f.stride = 1.0 if moving_now and mv.length() > 0.0005 and mv.length() < 3.0 else 0.0
	f.walk += clampf(mv.length(), 0.0, 1.0) * Figure.WALK_PER_M


func _build(who: Array) -> void:
	_free()
	var root := Node3D.new()
	root.name = "LongLine"
	w.add_child(root)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.22, 0.15)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = RED
	cloth.roughness = 0.95
	var wagons: Array = []
	for i in 3:
		var n := Node3D.new()
		root.add_child(n)
		_mesh(n, BoxMesh.new(), Vector3(1.9, 0.5, 3.8), Vector3(0, 0.95, 0), wood)
		_mesh(n, BoxMesh.new(), Vector3(1.8, 1.1, 3.4), Vector3(0, 1.75, 0), cloth)
		for s in [-1.0, 1.0]:
			for e in [-1.3, 1.3]:
				var wh := CylinderMesh.new()
				wh.top_radius = 0.55
				wh.bottom_radius = 0.55
				wh.height = 0.12
				var mi := _mesh(n, wh, Vector3.ZERO, Vector3(1.0 * s, 0.55, e), wood)
				mi.rotation.z = PI * 0.5
		if i == 2:
			# Marro's crates, roped on behind
			var cm := StandardMaterial3D.new()
			cm.albedo_color = Color(0.5, 0.38, 0.24)
			_mesh(n, BoxMesh.new(), Vector3(1.2, 0.7, 0.8), Vector3(0, 1.55, -2.2), cm)
		wagons.append(n)
	var names: Array = who.duplicate()
	for g in GUARDS:
		names.append("guard")
	var figs: Array = []
	for i in names.size():
		var look := Figure.seeded(hash("longline:%s:%d" % [names[i], i]))
		if str(names[i]) == "guard":
			look.coat = 2
			look.dye = 1     # Orla's red
			look.head = 2
		elif str(names[i]) == "Bertil Crane":
			look.coat = 3
			look.dye = 1
			look.head = 2
			look.face = 3
		elif str(names[i]) == "Gammer Holt":
			look.hair = 3
		var f := Figure.new().setup(look)
		f.arms_forward = false   # (the guards' arms were held out before them with nothing in their hands)
		root.add_child(f)
		figs.append(f)
		if str(names[i]) == "Bertil Crane":
			var lbl := Label3D.new()
			lbl.text = "Orla's Long Line"
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.pixel_size = 0.006
			lbl.modulate = Color(0.9, 0.62, 0.55)
			lbl.position = Vector3(0, 2.3, 0)
			lbl.visibility_range_end = 40.0
			f.add_child(lbl)
	_nodes = {"root": root, "wagons": wagons, "figs": figs, "names": names, "who": who}


func _mesh(parent: Node3D, m: PrimitiveMesh, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	if m is BoxMesh:
		(m as BoxMesh).size = size
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## Bertil, sacked, sat at the pilgrim's fire.
func _fire_tick(pp: Vector3) -> void:
	var fa := fire_at() if ended() == "broke" else Vector3.INF
	if fa == Vector3.INF or fa.distance_to(pp) > SHOW:
		if is_instance_valid(_by_fire):
			_by_fire.queue_free()
		_by_fire = null
		return
	if not is_instance_valid(_by_fire):
		var look := Figure.seeded(hash("longline:Bertil Crane:0"))
		look.coat = 3
		look.dye = 1
		look.head = 2
		look.face = 3
		_by_fire = Figure.new().setup(look)
		_by_fire.arms_forward = false
		w.add_child(_by_fire)
	_by_fire.global_position = Vector3(fa.x, w.terrain.height_at(fa.x, fa.z) - Figure.SIT_DROP, fa.z)
	_by_fire.rotation.y = atan2(-1.8, -0.6)
	_by_fire.sit = 1.0


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)
