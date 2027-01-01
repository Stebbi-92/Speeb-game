class_name WUnlitRoad
extends RefCounted
## The Unlit on the road (bible: Peoples and factions, "The Unlit"): they do not hail like raiders. A few of Mother
## Ruth's people stand by an old road, hooded and still, their faces turned away, and offer a kindness instead: a
## bandage, a place at a cold fire, a word. Three accepted, and Mother Ruth sends for the pilgrim. Refused, they leave
## quietly, and put out the next lamp the pilgrim passes. One who made Ruth's pact they let by.
##
## Where they stand comes from the day alone: on some days, at a point along one road, by day and into the night, so
## every machine sees them in the same place. What is kept is in the flags (the kindnesses taken, Ruth's word, the
## lamp owed), which are saved and told to the fellowship.

const EVERY := 3            ## a day in this many has them on the road
const SQUAD := 3
const MEET := 7.0           ## they speak to one this near
const SHOW := 150.0
const SENDS_AT := 3         ## kindnesses taken before Ruth sends for the pilgrim
const SNUFF_R := 14.0       ## the lamp owed goes out as the pilgrim passes this near it

const KINDS := [
	["bandage", "One of them holds out a clean bandage, and does not look at you. \"You're bleeding. Take it.\"", "bandage"],
	["fire", "They have a fire, unlit, a ring of cold stones. \"Sit with us a while. Rest.\"", "rest"],
	["word", "\"Enough,\" one says, softly. \"You could stop. Nobody would blame you.\"", "word"],
]
const SAY_TAKE := "Take it."
const SAY_REFUSE := "No."
const SAY_TAKEN := "\"Rest,\" they say, and nothing else."
const SAY_LEAVE := "They go without a word, into the ash."
const SAY_SENT := "One leans close, and whispers. \"Mother Ruth would see you. She waits in the Dead Forest.\""
const SAY_PACT := "\"Rest, keeper,\" they say, and let you by."
const SAY_SNUFF := "The lamp beside you gutters and goes out. No wind touched it."

var w
var met_day := -1           ## the day they were last met (one meeting a day)
var gone_day := -1          ## the day they left, refused
var _nodes := {}            ## {root, figs} while drawn
var said: Array = []        ## (testing aid)


func _init(world) -> void:
	w = world


## Where they stand today: a point a third of the way along one of the old roads, or INF on a day they are not out.
func at_today() -> Vector3:
	var d := int(w.day)
	if WPlaces.roads.is_empty() or posmod(d, EVERY) != 1 or gone_day == d:
		return Vector3.INF
	var road: Array = WPlaces.roads[posmod(hash("unlit:%d" % d), WPlaces.roads.size())]
	var pts := PackedVector2Array(road[2])
	if pts.size() < 2:
		return Vector3.INF
	var ln := 0.0
	for i in pts.size() - 1:
		ln += pts[i].distance_to(pts[i + 1])
	var p := WWardens.at_along(pts, ln / 3.0)
	return w.gpos(p + Vector2(6.0, 0.0))   # (to one side of the road, not on it)


func taken() -> int:
	var n := 0
	for i in SENDS_AT:
		if w.flags.has("unlit_kind_%d" % (i + 1)):
			n += 1
	return n


func local_tick(_delta: float) -> void:
	if Net.dedicated or w.player == null:
		return
	var at := at_today()
	var pp: Vector3 = w.player.global_position
	if at == Vector3.INF or at.distance_to(pp) > SHOW:
		_free()
	else:
		_draw(at, pp)
		if at.distance_to(pp) < MEET and met_day != int(w.day) and w.player.vessel == null and w.ui != null and not w.ui.is_open():
			meet()
	_snuff_tick(pp)


## They stand still, hooded, facing away from the pilgrim.
func _draw(at: Vector3, pp: Vector3) -> void:
	if _nodes.is_empty() or not is_instance_valid(_nodes.root):
		var root := Node3D.new()
		root.name = "UnlitRoad"
		w.add_child(root)
		var figs: Array = []
		for i in SQUAD:
			var look := Figure.seeded(hash("unlit:%d:%d" % [int(w.day), i]))
			look.build = 0   # narrow
			look.head = 1    # hooded
			look.coat = 0    # a robe
			look.dye = 7     # black
			look.held = 0
			var f := Figure.new().setup(look)
			f.arms_forward = false
			root.add_child(f)
			figs.append(f)
		_nodes = {"root": root, "figs": figs}
	for i in SQUAD:
		var f: Figure = _nodes.figs[i]
		var th := TAU * float(i) / SQUAD
		var p := at + Vector3(sin(th), 0, cos(th)) * 1.4
		p.y = w.terrain.height_at(p.x, p.z)
		f.global_position = p
		f.rotation.y = atan2(p.x - pp.x, p.z - pp.z)   # faces turned away


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


## Met: one with the pact is let by; else today's kindness is offered.
func meet() -> void:
	met_day = int(w.day)
	if w.flags.has("unlit_pact"):
		_tell(SAY_PACT)
		return
	var k: Array = KINDS[posmod(int(w.day) / EVERY, KINDS.size())]
	said.append(str(k[1]))
	w.ui.open_meeting({"name": "The Unlit", "title": "Hooded, by the road, faces turned away", "say": str(k[1]),
		"replies": [[SAY_TAKE, func(): w.ui.close_all(); accept()], [SAY_REFUSE, func(): w.ui.close_all(); refuse()]]})


func accept() -> void:
	var k: Array = KINDS[posmod(int(w.day) / EVERY, KINDS.size())]
	match str(k[2]):
		"bandage":
			w.inv.add("bandage", 1)
		"rest":
			w.player.stamina = w.player.stamina_max
	var n := taken()
	if n < SENDS_AT:
		w.shared("_w_flag", ["unlit_kind_%d" % (n + 1)])
	_tell(SAY_TAKEN)
	if n + 1 >= SENDS_AT and not w.flags.has("ruth_sent"):
		w.shared("_w_flag", ["ruth_sent"])
		_tell(SAY_SENT)


func refuse() -> void:
	gone_day = int(w.day)
	w.shared("_w_flag", ["unlit_snub_%d" % int(w.day)])
	_tell(SAY_LEAVE)
	_free()


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)


## Refused, they put out the next lit town lamp the pilgrim passes: it stays dark until dawn.
## The refusal not yet paid for with a lamp: its flag, or "".
func owed() -> String:
	for f in w.flags:
		var fs := str(f)
		if fs.begins_with("unlit_snub_") and not w.flags.has("unlit_snuffed_" + fs.trim_prefix("unlit_snub_")):
			return fs
	return ""


func _snuff_tick(pp: Vector3) -> void:
	var due := owed()
	if due == "" or w.get("town_build") == null:
		return
	for e in w.town_build._lamps:
		var l = e[0]
		if is_instance_valid(l) and int(e[5]) > 0 and (l as Node3D).global_position.distance_to(pp) < SNUFF_R:
			w.town_build.snuffed[l] = int(w.day) + (1 if float(w.clock) >= float(w.weather.dawn()) else 0)
			w.shared("_w_flag", ["unlit_snuffed_" + due.trim_prefix("unlit_snub_")])
			_tell(SAY_SNUFF)
			return


## Ruth's place, for the compass, once she has sent for the pilgrim and until they have met her: [where, label].
func mark() -> Array:
	if not w.flags.has("ruth_sent") or w.flags.has("ruth_met") or w.get("endings") == null or w.endings.ruth_at == Vector3.INF:
		return []
	return [w.endings.ruth_at, "Mother Ruth"]
