class_name WDarkSailers
extends RefCounted
## The Dark-Sailers (the road ledger, 15): the Lamp Fleet's heirs, a sloop's crew of six in oilskins with a
## lamp-and-star badge. Captain Edda Mor, the last admiral's granddaughter; Sander, a ship's boy of sixty who sailed on
## the last voyage; Hild at the helm; Rasmus on the gun; Kari and Kell at the oars. They keep a cove on the near coast
## where the Lighthouse chain sets out, and sail the chain by night, dark. They want the sea lanes lit again.
##
## Met at the cove: "You sail lit? Fool. Sit down." The turn: once a lighthouse of the chain burns again, Edda shows
## the pilgrim the rest of it (the nearest dark one goes on the compass). The ends: light every lighthouse (Edda gives
## the pilgrim her grandmother's flagship plans: "My grandmother lost her star. You found her a road instead."), or
## let Sander go to tell the truth about the night the star went out to Corra Hale at Lens Camp, his niece.
##
## Where they are comes from the clock; what is settled is in the flags.

const ID := "dark_sailers"
const CREW := ["Captain Edda Mor", "Sander", "Hild", "Rasmus", "Kari", "Kell"]
const SHOW := 220.0
const MEET := 10.0
const MEET_SEA := 26.0
const OUT := 0.3              ## how far along the first lane they sail by midnight

const SAY_MEET := "\"You sail lit? Fool. Sit down.\""
const SAY_AGAIN := "\"Sit down, I said. And put that lamp out.\""
const SAY_CHART := "\"So one of them burns again.\" Edda unrolls a chart of the whole chain, the dark lights ringed in red. \"Here, and here, and here. Light them and we'll sail lit.\""
const SAY_SANDER := "Sander wants to say something."
const SAY_LATER := "I'll keep lighting."
const SAY_SANDER_GOES := "Sander takes his cap off. \"I know who put out the light we took for the star. I'll tell it to Corra first. She's my sister's girl.\" He rows for Lens Camp alone."
const SAY_LANES := "\"My grandmother lost her star. You found her a road instead.\" Edda gives you a roll of oilcloth: the Lamp Fleet's flagship, drawn to the last nail."
const SAY_CORRA_ASK := "Has Sander come to see you?"
const SAY_CORRA := "\"Uncle Sander. He sat where you're sitting and told me about the night the light they steered by went dark. He thinks it was his own captain.\" Corra looks at the lens a long time. \"I'll build it anyway. Better, now.\""

var w
var said: Array = []          ## (testing aid)
var cove := Vector3.INF
var lane := []                ## [from, to] of the lane they sail
var _laid := false
var _nodes := {}
var _met_key := ""


func _init(world) -> void:
	w = world


## Their cove: where the first lane of the chain, walked back toward the waste, comes ashore.
func lay() -> void:
	_laid = true
	cove = Vector3.INF
	if w.get("lights") == null or w.lights.lanes.is_empty() or w.get("terrain") == null:
		return
	var keys: Array = w.lights.lanes.keys()
	keys.sort()
	var ln: Array = w.lights.lanes[keys[0]]
	lane = [ln[0], ln[1]]
	var dir: Vector2 = (ln[0] as Vector2).normalized()
	var last := Vector2.INF
	for i in 400:
		var p := dir * (10.0 * i)
		if float(w.terrain.height_at(p.x, p.y)) < WIsles.SEA_Y + 0.6:
			break
		last = p
	if last != Vector2.INF:
		cove = w.gpos(last)


func ready() -> bool:
	if not _laid:
		lay()
	return cove != Vector3.INF


func ended() -> String:
	for e in ["lanes", "sander"]:
		if w.flags.has("bandend_%s_%s" % [ID, e]):
			return e
	return ""


func night_now() -> bool:
	var h := float(w.clock)
	return h >= float(w.weather.dusk()) or h < float(w.weather.dawn())


func lit_count() -> int:
	var n := 0
	for i in w.lights.houses.size():
		if w.lights.lit(i):
			n += 1
	return n


func all_lit() -> bool:
	return not w.lights.houses.is_empty() and lit_count() == w.lights.houses.size()


## The sloop: off the cove by day; out along the lane and back by night.
func sloop_at() -> Vector3:
	var off: Vector3 = w.gpos(Vector2(cove.x, cove.z) + (lane[0] as Vector2).normalized() * 40.0) if not lane.is_empty() else cove
	off.y = WIsles.SEA_Y
	if not night_now() or lane.is_empty():
		return off
	var h := float(w.clock)
	var dk := float(w.weather.dusk())
	var hs := h - dk if h >= dk else h + 24.0 - dk
	var nl := 24.0 - dk + float(w.weather.dawn())
	var t := hs / (nl * 0.5)
	t = t if t <= 1.0 else 2.0 - t
	var far: Vector2 = (lane[0] as Vector2).lerp(lane[1], OUT)
	var p := Vector2(off.x, off.z).lerp(far, clampf(t, 0.0, 1.0))
	return Vector3(p.x, WIsles.SEA_Y, p.y)


## Edda: at the cove by day, aboard by night. Sander, once gone, is at Lens Camp.
func edda_at() -> Vector3:
	return cove + Vector3(2.0, 0, 0) if not night_now() else sloop_at()


func crew() -> Array:
	return CREW.filter(func(c): return c != "Sander") if ended() == "sander" else CREW


func local_tick(_delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null or not ready():
		return
	var pp: Vector3 = w.player.global_position
	var near := minf(cove.distance_to(pp), sloop_at().distance_to(pp))
	if near > SHOW:
		_free()
		return
	_draw()
	var ea := edda_at()
	var reach := MEET_SEA if night_now() else MEET
	var key := "%d:%s:%s:%s" % [int(w.day), str(w.flags.has("darksail_turn")), str(all_lit()), ended()]
	if ea.distance_to(pp) < reach and _met_key != key and w.ui != null and not w.ui.is_open():
		_met_key = key
		meet()


func meet() -> void:
	var e := ended()
	if e == "lanes":
		_tell("Captain Edda Mor: \"Lit lanes, and a road home. Sit, if you like.\"")
		return
	if not w.flags.has("bandmet_" + ID):
		w.shared("_w_flag", ["bandmet_" + ID])
		_tell("Captain Edda Mor: " + SAY_MEET)
		return
	if all_lit():
		lanes_done()
		return
	if lit_count() > 0 and not w.flags.has("darksail_turn"):
		w.shared("_w_flag", ["darksail_turn"])
		said.append(SAY_CHART)
		if e == "":
			w.ui.open_meeting({"name": "Captain Edda Mor", "title": "Of the Dark-Sailers, the Lamp Fleet's heirs", "say": SAY_CHART,
				"replies": [[SAY_LATER, func(): w.ui.close_all()], [SAY_SANDER, func(): w.ui.close_all(); sander_goes()]]})
		else:
			_tell("Captain Edda Mor: " + SAY_CHART)
		return
	if w.flags.has("darksail_turn") and e == "":
		w.ui.open_meeting({"name": "Captain Edda Mor", "title": "Of the Dark-Sailers, the Lamp Fleet's heirs", "say": SAY_AGAIN,
			"replies": [[SAY_LATER, func(): w.ui.close_all()], [SAY_SANDER, func(): w.ui.close_all(); sander_goes()]]})
		return
	_tell("Captain Edda Mor: " + SAY_AGAIN)


func lanes_done() -> void:
	w.shared("_w_flag", ["bandend_%s_lanes" % ID])
	w.shared("_w_flag", ["edda_plans"])
	_tell("Captain Edda Mor: " + SAY_LANES)


func sander_goes() -> void:
	w.shared("_w_flag", ["bandend_%s_sander" % ID])
	_tell(SAY_SANDER_GOES)


## Corra's word, once Sander has gone to her.
func corra_options() -> Array:
	if ended() != "sander" or w.flags.has("darksail_corra"):
		return []
	return [[SAY_CORRA_ASK, func(): return corra()]]


func corra() -> String:
	w.shared("_w_flag", ["darksail_corra"])
	said.append(SAY_CORRA)
	return SAY_CORRA


## The nearest dark lighthouse, for the compass, once Edda has shown the chart: [where, label].
func mark() -> Array:
	if not w.flags.has("darksail_turn") or ended() == "lanes" or w.player == null or w.get("lights") == null:
		return []
	var pp: Vector3 = w.player.global_position
	var best := -1
	var bd := INF
	for i in w.lights.houses.size():
		if w.lights.lit(i):
			continue
		var d := (w.lights.houses[i].pos as Vector3).distance_to(pp)
		if d < bd:
			bd = d
			best = i
	if best < 0:
		return []
	return [w.lights.houses[best].pos, str(w.lights.houses[best].name)]


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	var who := crew()
	if _nodes.is_empty() or not is_instance_valid(_nodes.root) or _nodes.who != who:
		_build(who)
	var sl := sloop_at()
	var boat: Node3D = _nodes.boat
	var was := boat.global_position
	boat.global_position = sl
	var mv := Vector2(sl.x - was.x, sl.z - was.z)
	if mv.length() > 0.01 and mv.length() < 10.0:
		boat.rotation.y = atan2(mv.x, mv.y)
	var night := night_now()
	var figs: Array = _nodes.figs
	for i in figs.size():
		var f: Figure = figs[i]
		var p: Vector3
		if night:
			p = boat.global_transform * Vector3(0.6 * (i % 2 * 2 - 1), 0.9, 2.2 - 0.9 * i)
			f.rotation.y = boat.rotation.y
			f.sit = 0.0 if i == 0 else 1.0
			if f.sit > 0.5:
				p.y -= Figure.SIT_DROP * 0.6
		else:
			var th := TAU * float(i) / figs.size()
			p = cove + Vector3(sin(th), 0, cos(th)) * 2.2
			p.y = w.terrain.height_at(p.x, p.z) - (Figure.SIT_DROP if i > 0 else 0.0)
			f.rotation.y = atan2(cove.x - p.x, cove.z - p.z)
			f.sit = 0.0 if i == 0 else 1.0
		f.global_position = p
		f.stride = 0.0


func _build(who: Array) -> void:
	_free()
	var root := Node3D.new()
	root.name = "DarkSailers"
	w.add_child(root)
	var boat := Node3D.new()
	root.add_child(boat)
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.14, 0.13, 0.12)
	var sail := StandardMaterial3D.new()
	sail.albedo_color = Color(0.22, 0.22, 0.24)
	sail.cull_mode = BaseMaterial3D.CULL_DISABLED
	_box(boat, Vector3(2.2, 0.9, 7.0), Vector3(0, 0.2, 0), hull)
	_box(boat, Vector3(1.4, 0.7, 1.6), Vector3(0, 0.3, 3.9), hull)
	_box(boat, Vector3(0.14, 7.0, 0.14), Vector3(0, 4.0, 0.6), hull)
	_box(boat, Vector3(0.04, 5.0, 3.4), Vector3(0, 4.2, -1.2), sail)
	var figs: Array = []
	for i in who.size():
		var look := Figure.seeded(hash("darksail:" + str(who[i])))
		look.coat = 3      # oilskins
		look.dye = 4       # slate
		look.head = 2 if i == 0 else 3
		if str(who[i]) == "Sander":
			look.hair = 3
		var f := Figure.new().setup(look)
		f.arms_forward = false
		root.add_child(f)
		figs.append(f)
		# The lamp-and-star badge
		var bm := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.09, 0.09, 0.02)
		bm.mesh = sb
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.85, 0.75, 0.4)
		mm.metallic = 0.8
		bm.material_override = mm
		bm.position = Vector3(0.12, 1.35, 0.2)
		f.add_child(bm)
	var lbl := Label3D.new()
	lbl.text = "The Dark-Sailers"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.006
	lbl.modulate = Color(0.72, 0.76, 0.82)
	lbl.position = Vector3(0, 2.3, 0)
	lbl.visibility_range_end = 40.0
	figs[0].add_child(lbl)
	_nodes = {"root": root, "boat": boat, "figs": figs, "who": who}


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)
