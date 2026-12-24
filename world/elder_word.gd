class_name WElderWord
extends RefCounted
## What the one who speaks for a town tells the pilgrim of its safety, read from the world as it is now:
##   - how safe the town is: its roads' word, an open plea, raid camps standing near, a lit beacon keeping it,
##     the warden's lamps, the watch out on the roads;
##   - what would make it safer: answer the plea, break the camps, light the old fire, hold the wall, walk with
##     the cart, put down what prowls;
##   - how the roads in are: each old road that ends here, how safe it is (the worse of its two towns), and
##     whether a raid camp or a town's trouble sits on it.
## Who speaks for a town: its elder; at the Crossing, Marro, who holds it (bible, Saint Hesk's Crossing day book);
## with no elder, its warden; else the first of its named people.
##
## Every spoken piece is fixed words, so each can be recorded in the speaker's voice (tools/voices/export_lines.py
## reads SAY). What changes with the world (names, numbers, the plea's tale) is narration in brackets, which the
## talk window shows and the voice leaves out (WVoices.pieces).

var w

const SPEAKS_FOR := {"hesk": "hesk_marro"}   ## where the bible names who holds a town, over the rule below
const CAMP_NEAR := WTownRoads.SAFETY_REACH + 100.0   ## a raid camp this near a town costs its roads (as _safety_dawn)
const ON_ROAD := 120.0       ## a camp or a town's trouble this near an old road is on it

const ASK_SAFE := "Is the town safe?"
const ASK_BETTER := "What would make it safer?"
const ASK_ROADS := "How are the roads in?"

## The spoken pieces, by what they answer. Plain and short, as the bible's elders speak (Voices and barks, Elder).
const SAY := {
	"Peaceful": "We are as safe as I have known us. The watch walks the roads now, and shoots what comes near.",
	"Safe": "We are safe enough. The roads are kept, and the traders have the good stock in.",
	"Uneasy": "We are uneasy. The roads are not what they were, and the night may come to the wall.",
	"Dangerous": "We are not safe. The roads are bad, the gate is barred at night, and the traders ask more for less.",
	"plea": "We sent word for help. Nobody has come yet.",
	"camp": "There is a raid camp out on our roads. While it stands, every day is worse than the last.",
	"camps": "There are raid camps out on our roads. While they stand, every day is worse than the last.",
	"fire": "The old fire burns on the hill. While it does, the roads hold better than they would.",
	"lamps": "The warden's lamps are up on the wall. The watch sees further for them.",

	"do_plea": "Answer our plea first. The trouble is out on the road, where you were told.",
	"do_camp": "Break the raid camp. Nothing else you do will hold while it stands. There is a bounty in it.",
	"do_fire": "Light the old fire on the hill. Where a fire burns, the roads do not slip so fast.",
	"do_wall": "Be on the wall when the night comes. Those who hold it are remembered here.",
	"do_kill": "Kill what prowls near the town. Every one you put down makes the roads a little safer, and we remember who did it.",
	"do_cart": "Walk with the cart when it goes out at first light. A cart that comes in is worth more than a wall.",
	"do_lamps": "Do well by us for long enough, and the warden's lamps go up on the wall.",
	"do_keep": "Nothing more than you have done. But roads slip back when nobody walks them. Keep walking them.",

	"roads_safe": "Every road in is safe. Walk them by day all the same.",
	"roads_uneasy": "The roads in are passable. Keep your gun in your hand and do not stop.",
	"roads_some": "Not every road in is safe. Choose yours with care.",
	"roads_bad": "Every road in is bad. Come and go by day, or do not come and go.",
	"roads_camp": "There is a raid camp on the road. Go round it, or go through it and break it.",
	"roads_none": "The old roads never came this far. What we have are tracks, and they are only as safe as we are.",
}


func _init(world) -> void:
	w = world


## The one of a town's people who speaks for it.
static func speaker(k: String) -> String:
	if SPEAKS_FOR.has(k):
		return SPEAKS_FOR[k]
	var warden := ""
	var first := ""
	for pid in WPlaces.PEOPLE:
		var pd: Dictionary = WPlaces.PEOPLE[pid]
		if str(pd.get("at", "")) != k:
			continue
		match str(pd.get("role", "")):
			"elder":
				return pid
			"warden":
				if warden == "":
					warden = pid
		if first == "":
			first = pid
	return warden if warden != "" else first


## What one may ask the one who speaks for a town: [line, callable, talk group].
func talk_options(pid: String) -> Array:
	var k := str(WPlaces.PEOPLE.get(pid, {}).get("at", ""))
	if not WPlaces.SETTLEMENTS.has(k) or speaker(k) != pid:
		return []
	return [[ASK_SAFE, func(): return status(k), "safety"],
		[ASK_BETTER, func(): return better(k), "safety"],
		[ASK_ROADS, func(): return roads(k), "safety"]]


# ------------------------------------------------------------------ what is so now

## The raid camps standing near a town: their places.
func camps_near(k: String) -> Array:
	var out: Array = []
	if not w.events:
		return out
	var c := WPlaces.spos(k)
	for id in w.events.active:
		var e: Dictionary = w.events.active[id]
		if e.kind == "camp" and Vector2(e.pos.x, e.pos.z).distance_to(c) < CAMP_NEAR:
			out.append(Vector2(e.pos.x, e.pos.z))
	return out


## Whether an unlit beacon stands near enough to keep this town's roads once lit.
func fire_to_light(k: String) -> bool:
	if w.town_roads.beacon_keeps(k):
		return false
	for i in WPlaces.beacon_at.size():
		if not w.lit.has(i) and WPlaces.spos(k).distance_to(WPlaces.bpos(i)) < WTownRoads.BEACON_HOLD:
			return true
	return false


## The old roads that end at this town: [{to, word, value, camp, trouble}], nearest first.
func roads_of(k: String) -> Array:
	var out: Array = []
	var camps: Array = []
	if w.events:
		for id in w.events.active:
			var e: Dictionary = w.events.active[id]
			if e.kind == "camp":
				camps.append(Vector2(e.pos.x, e.pos.z))
	var troubles: Array = []
	for t in w.town_roads.pleas:
		var at: Vector3 = w.town_roads.plea_at(t)
		troubles.append(Vector2(at.x, at.z))
	for road in WPlaces.roads:
		var a := str(road[0])
		var b := str(road[1])
		if a != k and b != k:
			continue
		var o := b if a == k else a
		var pts := PackedVector2Array(road[2])
		var v := mini(w.town_roads.safety_of(k), w.town_roads.safety_of(o))
		out.append({"to": o, "value": v, "word": WTownRoads.safety_word(v),
			"camp": camps.any(func(p): return _near_line(p, pts)), "trouble": troubles.any(func(p): return _near_line(p, pts)),
			"len": WPlaces.spos(k).distance_to(WPlaces.spos(o))})
	out.sort_custom(func(x, y): return float(x.len) < float(y.len))
	return out


static func _near_line(p: Vector2, pts: PackedVector2Array) -> bool:
	for i in pts.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) < ON_ROAD:
			return true
	return false


# ------------------------------------------------------------------ what they say

func _q(key: String) -> String:
	return "\"%s\"" % SAY[key]


func _who(k: String) -> String:
	return str(WPlaces.PEOPLE.get(speaker(k), {}).get("name", "They"))


## The town's word for its roads, with the number once road safety has been shown.
func _measure(v: int) -> String:
	return WTownRoads.safety_word(v) + (" (%d)" % v if w.staged("standing") else "")


func status(k: String) -> String:
	var s: int = w.town_roads.safety_of(k)
	var out: Array = [_q(WTownRoads.safety_word(s))]
	out.append("(%s's roads: %s.)" % [WPlaces.place_name(k), _measure(s)])
	if w.town_roads.pleas.has(k):
		out.append(_q("plea"))
		out.append("(Its plea: %s)" % w.town_roads.plea_ask(k))
	var cn := camps_near(k).size()
	if cn > 0:
		out.append(_q("camp" if cn == 1 else "camps"))
	if w.town_roads.beacon_keeps(k):
		out.append(_q("fire"))
	if w.towns and w.towns.lamps_here(k):
		out.append(_q("lamps"))
	return "\n\n".join(out)


## What would help most, most pressing first, at most three.
func better(k: String) -> String:
	var s: int = w.town_roads.safety_of(k)
	var keys: Array = []
	if w.town_roads.pleas.has(k):
		keys.append("do_plea")
	if not camps_near(k).is_empty():
		keys.append("do_camp")
	if s >= WTownRoads.MILITIA_AT and keys.is_empty():
		return _q("do_keep")
	if fire_to_light(k):
		keys.append("do_fire")
	if s < WTownRoads.SAFETY_PLEA:
		keys.append("do_wall")
	keys.append("do_kill")
	if s >= 60 and not WPlaces.on_shore(k):
		keys.append("do_cart")
	if w.towns and not w.towns.lamps_here(k):
		keys.append("do_lamps")
	var out: Array = []
	for key in keys.slice(0, 3):
		out.append(_q(key))
	if "do_camp" in keys.slice(0, 3):
		out.append("(The camps about %s are on your map.)" % WPlaces.place_name(k))
	return "\n\n".join(out)


func roads(k: String) -> String:
	var rs := roads_of(k)
	if rs.is_empty():
		return "%s\n\n(%s's tracks: %s.)" % [_q("roads_none"), WPlaces.place_name(k), _measure(w.town_roads.safety_of(k))]
	var bad := rs.filter(func(r): return int(r.value) < WTownRoads.SAFETY_PLEA).size()
	var key := "roads_safe"
	if bad == rs.size():
		key = "roads_bad"
	elif bad > 0:
		key = "roads_some"
	elif rs.any(func(r): return int(r.value) < 60):
		key = "roads_uneasy"
	var each: Array = []
	for r in rs:
		var nm := WPlaces.place_name(str(r.to))
		if nm.begins_with("The "):
			nm = "the " + nm.substr(4)
		var t := "to %s, %s" % [nm, _measure(int(r.value)).to_lower()]
		if r.camp:
			t += ", a raid camp on it"
		if r.trouble:
			t += ", a town's trouble on it"
		each.append(t)
	var out: Array = [_q(key), "(%s traces the roads in on your map: %s.)" % [_who(k), "; ".join(each)]]
	if rs.any(func(r): return r.camp):
		out.append(_q("roads_camp"))
	return "\n\n".join(out)
