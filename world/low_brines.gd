class_name WLowBrines
extends RefCounted
## The Low Brines (the road ledger, 16): wreckers. Cobb Brine, Gaffer's cousin, who never stopped doing what the
## Brines did sixty years ago; his sons Wat and Hew; Old Effie; and a boat called the Kindly. They keep a cave under
## Brine Cove and, on dark nights, light a false lamp with a red glass on the rocks off Kalaja. They want cargo: they
## say the sea owes them. Cobb's father lit the lamp the night the olive ship struck, and Gaffer has always known.
##
## Met: a light where no light should be. The turn: Nell Brine asks the pilgrim to put her cousins' lamp out for good.
## The ends: put it out (on the rocks, by night; Nell and Solveig speak for the first time in sixty years), tell
## Solveig (she rows to the cave herself), or take a share from Cobb (rich, and the Keeper's Croft never trades with
## the pilgrim again).
##
## Their nights come from the day; what is settled is in the flags.

const ID := "low_brines"
const NAMES := ["Cobb Brine", "Wat", "Hew", "Old Effie"]
const EVERY := 2              ## one night in this many they light it
const SEE := 140.0            ## the red lamp is seen from this near
const SHOW := 180.0
const MEET := 9.0
const SNUFF := 4.5            ## near enough the lamp to put it out
const OUT := 55.0             ## the rocks, this far out from the cove
const SHARE := 120

const SAY_SEEN := "A light where no light should be: a red lamp, low on the rocks off Kalaja."
const SAY_COBB := "\"The sea owes us. We're only collecting.\""
const SAY_NELL_ASK := "There's a red lamp on the rocks at night."
const SAY_NELL := "Nell does not look up from the rope she is splicing. \"Cobb's. Same as his father's. Put it out for good, would you? I can't. They're family.\""
const SAY_OUT := "You knock the red glass off the rocks and the lamp goes into the sea. Out on the water, the Brines' oars stop, then turn for home."
const SAY_AFTER := "Nell rows to the Keeper's Croft. Solveig comes down to the strand to meet her, and for the first time in sixty years a Brine and a keeper's daughter speak."
const SAY_SOLVEIG_ASK := "The Brines still light false lamps."
const SAY_SOLVEIG := "Solveig sets down her oil can. \"Still.\" She takes her father's oars from the wall, and rows for the cave under Brine Cove herself."
const SAY_SHARE := "Cut me in."
const SAY_NO := "Not tonight."
const SAY_SHARED := "Cobb grins and counts out %d salt from the last ship. \"Welcome to the strand.\" Somewhere across the water, the Croft's lamp goes dark to you."
const SAY_SHUT := "\"Not to you. Not after what you took from the Brines' rocks.\""

var w
var said: Array = []          ## (testing aid)
var cave := Vector3.INF
var rocks := Vector3.INF
var _laid := false
var _nodes := {}
var _seen_day := -1
var _met_key := ""


func _init(world) -> void:
	w = world


## Their cave: on the strand below Brine Cove, toward the open sea; the rocks, out from it.
func lay() -> void:
	_laid = true
	cave = Vector3.INF
	if w.get("isle_folk") == null or not w.isle_folk.at.has("cove") or w.get("terrain") == null:
		return
	var c: Vector2 = w.isle_folk.at["cove"]
	var il: Dictionary = w.isle_folk._isle("kala")
	var dir := (c - (il.c as Vector2)).normalized() if not il.is_empty() else Vector2(1, 0)
	if dir == Vector2.ZERO:
		dir = Vector2(1, 0)
	var last := c
	for i in 60:
		var p := c + dir * (4.0 * i)
		if float(w.terrain.height_at(p.x, p.y)) < WIsles.SEA_Y + 0.4:
			break
		last = p
	cave = w.gpos(last)
	var r := last + dir * OUT
	rocks = Vector3(r.x, WIsles.SEA_Y + 0.6, r.y)


func ready() -> bool:
	if not _laid:
		lay()
	return cave != Vector3.INF


func ended() -> String:
	for e in ["out", "solveig", "share"]:
		if w.flags.has("bandend_%s_%s" % [ID, e]):
			return e
	return ""


func night_now() -> bool:
	var h := float(w.clock)
	return h >= float(w.weather.dusk()) or h < float(w.weather.dawn())


## Whether the red lamp burns now: their night, and not put out for good.
func lamp_lit() -> bool:
	if not night_now() or ended() in ["out", "solveig"]:
		return false
	var n := int(w.day) - (1 if float(w.clock) < float(w.weather.dawn()) else 0)
	return posmod(n, EVERY) == 0


## Cobb: by the lamp's rocks on their night (in the Kindly), else at the cave mouth.
func cobb_at() -> Vector3:
	if lamp_lit():
		return rocks.lerp(cave, 0.35)
	return cave + Vector3(1.5, 0, 0)


func local_tick(_delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null or not ready():
		return
	var pp: Vector3 = w.player.global_position
	if minf(cave.distance_to(pp), rocks.distance_to(pp)) > SHOW:
		_free()
		return
	_draw()
	if lamp_lit() and rocks.distance_to(pp) < SEE and _seen_day != int(w.day):
		_seen_day = int(w.day)
		if not w.flags.has("bandmet_" + ID):
			w.shared("_w_flag", ["bandmet_" + ID])
		_tell(SAY_SEEN)
	if lamp_lit() and rocks.distance_to(pp) < SNUFF and w.flags.has("lowbrine_turn") and ended() == "":
		put_out()
	var key := "%d:%s:%s" % [int(w.day), str(w.flags.has("lowbrine_turn")), ended()]
	if cobb_at().distance_to(pp) < MEET and _met_key != key and w.ui != null and not w.ui.is_open():
		_met_key = key
		meet()


func meet() -> void:
	var e := ended()
	if e == "" and w.flags.has("lowbrine_turn"):
		said.append(SAY_COBB)
		w.ui.open_meeting({"name": "Cobb Brine", "title": "Of the Low Brines, who light the false lamps", "say": SAY_COBB,
			"replies": [[SAY_SHARE, func(): w.ui.close_all(); take_share()], [SAY_NO, func(): w.ui.close_all()]]})
		return
	if e in ["", "share"]:
		if not w.flags.has("bandmet_" + ID):
			w.shared("_w_flag", ["bandmet_" + ID])
		_tell("Cobb Brine: " + SAY_COBB)


## Nell's and Solveig's word.
func word(pid: String) -> Array:
	if not w.flags.has("bandmet_" + ID) or ended() != "":
		return []
	if pid == "nell" and not w.flags.has("lowbrine_turn"):
		return [[SAY_NELL_ASK, func(): return nell()]]
	if pid == "solveig" and w.flags.has("lowbrine_turn"):
		return [[SAY_SOLVEIG_ASK, func(): return tell_solveig()]]
	return []


func nell() -> String:
	w.shared("_w_flag", ["lowbrine_turn"])
	said.append(SAY_NELL)
	return SAY_NELL


func put_out() -> void:
	w.shared("_w_flag", ["bandend_%s_out" % ID])
	_tell(SAY_OUT)
	_tell(SAY_AFTER)


func tell_solveig() -> String:
	w.shared("_w_flag", ["bandend_%s_solveig" % ID])
	said.append(SAY_SOLVEIG)
	return SAY_SOLVEIG


func take_share() -> void:
	w.shared("_w_flag", ["bandend_%s_share" % ID])
	w.inv.add("salt", SHARE)
	_tell(SAY_SHARED % SHARE)


## The Keeper's Croft will not deal with one who took a share (WTowns.refuses).
func croft_shut(pid: String) -> bool:
	return ended() == "share" and str(WPlaces.PEOPLE.get(pid, {}).get("at", "")) == "croft"


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if _nodes.is_empty() or not is_instance_valid(_nodes.root):
		_build()
	var on := lamp_lit()
	(_nodes.lamp as Node3D).visible = on
	(_nodes.lamp_light as OmniLight3D).visible = on
	var boat: Node3D = _nodes.boat
	var bp := rocks.lerp(cave, 0.35) if on else cave + (rocks - cave).normalized() * 6.0
	boat.global_position = Vector3(bp.x, WIsles.SEA_Y, bp.z)
	boat.rotation.y = atan2(rocks.x - cave.x, rocks.z - cave.z)
	var figs: Array = _nodes.figs
	for i in figs.size():
		var f: Figure = figs[i]
		var p: Vector3
		if on:
			p = boat.global_transform * Vector3(0.0, 0.5, 1.2 - 0.8 * i)
			f.rotation.y = boat.rotation.y
			f.sit = 1.0 if i > 0 else 0.0
			if f.sit > 0.5:
				p.y -= Figure.SIT_DROP * 0.6
		else:
			p = cave + Vector3(1.5 + 1.2 * i, 0, 0.8 * (i % 2))
			p.y = w.terrain.height_at(p.x, p.z)
			f.rotation.y = atan2(rocks.x - p.x, rocks.z - p.z)
			f.sit = 0.0
		f.global_position = p
		f.stride = 0.0


func _build() -> void:
	_free()
	var root := Node3D.new()
	root.name = "LowBrines"
	w.add_child(root)
	# The cave mouth: dark rock
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.2, 0.2, 0.21)
	var back := Vector3(cave.x, w.terrain.height_at(cave.x, cave.z), cave.z) - (rocks - cave).normalized() * 3.0
	_box(root, Vector3(5.0, 3.2, 2.0), back + Vector3(0, 1.4, 0), rock)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.02, 0.02, 0.02)
	_box(root, Vector3(2.2, 2.0, 0.3), back + (rocks - cave).normalized() * 1.05 + Vector3(0, 1.0, 0), dark)
	# The rocks and the red lamp
	_box(root, Vector3(3.0, 1.6, 2.4), Vector3(rocks.x, WIsles.SEA_Y + 0.2, rocks.z), rock)
	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.3, 0.4, 0.3)
	lamp.mesh = lm
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.9, 0.2, 0.15)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.18, 0.1)
	red.emission_energy_multiplier = 3.0
	lamp.material_override = red
	root.add_child(lamp)
	lamp.global_position = rocks + Vector3(0, 1.3, 0)
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.25, 0.15)
	ll.light_energy = 2.5
	ll.omni_range = 30.0
	root.add_child(ll)
	ll.global_position = rocks + Vector3(0, 1.6, 0)
	# The Kindly
	var boat := Node3D.new()
	root.add_child(boat)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.24, 0.18)
	_box(boat, Vector3(1.4, 0.5, 4.2), Vector3(0, 0.15, 0), wood)
	var figs: Array = []
	for i in NAMES.size():
		var look := Figure.seeded(hash("lowbrine:" + NAMES[i]))
		look.coat = 4 if i == 3 else 3
		look.dye = 5
		look.head = 3
		if i == 3:
			look.hair = 3
		var f := Figure.new().setup(look)
		f.arms_forward = false
		root.add_child(f)
		figs.append(f)
	var lbl := Label3D.new()
	lbl.text = "The Low Brines"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.006
	lbl.modulate = Color(0.85, 0.6, 0.55)
	lbl.position = Vector3(0, 2.3, 0)
	lbl.visibility_range_end = 40.0
	figs[0].add_child(lbl)
	_nodes = {"root": root, "lamp": lamp, "lamp_light": ll, "boat": boat, "figs": figs}


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos   # (the root stands at the world's origin; the boat's parts are its own)
	parent.add_child(mi)


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)
