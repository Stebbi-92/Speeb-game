class_name WDayBook
extends RefCounted
## The day books at work (bible: Day books; overhaul Phase 2, first slice): where a townsperson is and what
## they are doing at this hour, worked out from their trade, the clock and the weather, never simulated, so
## every co-op machine agrees without being told. Each town's places are noted as it is built (its inns and
## their counters, its stalls, its smithy, its well, its doors), and each town is given the people its
## buildings need: an innkeeper behind every inn's counter, a keeper behind each stall, a smith at the forge.
## The merchants among the named people stand behind tables of their wares.
##
## The acts (ACTS) are named ids, played today by Figure (arms only) and kept here so the rigged bodies to
## come can play the same names.

var w

## What a person may be doing where they stand. Every act is an id; the pose is today's Figure's arms (the near
## arm, then the far one with the hand that holds), as Euler angles, moved through a cycle of `beat` seconds.
## "sit" also sets Figure.sit. A rigged body plays the same ids its own way.
const ACTS := {
	"tend": "hands on the counter, now and then setting the wares straight (a merchant at their table)",
	"serve": "wiping the counter in slow rounds, then still (an innkeeper)",
	"stir": "stirring a pot, one arm going round (a cook, an innkeeper at the stove)",
	"hammer": "the hammer raised and brought down, steady (a smith)",
	"sweep": "both hands low on a broom, swinging from side to side (a sweeper)",
	"draw": "hand over hand on the well rope (drawing water)",
	"scrub": "bent to the tub, both hands working (washing)",
	"dig": "both arms bringing a pick down (a digger)",
	"carry": "a load held before them in both arms (a porter, the pot to the pans)",
	"warm": "both hands held out to the fire",
	"browse": "one hand reaching to the wares, then back (a buyer at a stall)",
	"drink": "a cup raised to the mouth now and then (the evening, the inn yard)",
	"watch": "hands behind the back, looking out (the watch, the grieving)",
	"pray": "hands together before the chest (chapel, graves)",
	"sit": "sat on the ground, arms on the knees",
	"talk": "standing, turned to whoever they talk with",
}

## Each trade's day (bible: Day books, "Trades shift the blocks"): from an hour, a place and an act, until the
## next hour. Places: work (their trade's post), fire (the town's hearth), inn (inside, at the tables), yard
## (before the inn's door), well, home (indoors: unseen), about (the streets, as the folk always walked them).
## "dawn" and "dusk" are the season's, read from the weather.
const TRADES := {
	"innkeeper": [[3.0, "work", "stir"], [7.0, "work", "serve"], ["dawn+1", "well", "draw"], ["dawn+1.4", "work", "serve"],
		[14.0, "work", "stir"], [15.0, "work", "serve"], ["dusk", "yard", "watch"], ["dusk+0.3", "work", "serve"], [1.0, "home", ""]],
	"stallkeeper": [[6.0, "about", ""], [7.0, "work", "tend"], [12.0, "inn", "drink"], [13.0, "work", "tend"], ["dusk", "inn", "drink"], [22.0, "home", ""]],
	"smith": [[6.0, "about", ""], [7.0, "work", "hammer"], [12.0, "well", "drink"], [13.0, "work", "hammer"], [18.0, "inn", "drink"], [22.0, "home", ""]],
	"water": [[5.0, "well", "draw"], [7.0, "about", "carry"], [9.0, "well", "scrub"], [12.0, "fire", "talk"], [13.0, "about", ""], [16.0, "well", "draw"], ["dusk", "fire", "warm"], [21.0, "home", ""]],
	"sweeper": [[6.0, "about", "sweep"], [12.0, "fire", "talk"], [13.0, "about", "sweep"], ["dusk", "fire", "warm"], [21.0, "home", ""]],
	"elder": [[6.0, "fire", "talk"], [12.0, "fire", "warm"], [13.0, "about", ""], ["dusk", "fire", "warm"], [22.0, "home", ""]],
	"drinker": [[9.0, "about", ""], [12.0, "yard", "drink"], [14.0, "about", ""], ["dusk", "yard", "drink"], [1.0, "home", ""]],
	"child": [[6.0, "fire", "sit"], [10.0, "about", ""], [12.0, "home", ""], [13.0, "about", ""], ["dusk", "home", ""]],
	"buyer": [[6.0, "about", ""], [8.0, "stall", "browse"], [10.0, "about", ""], [13.0, "stall", "browse"], [15.0, "about", ""], ["dusk", "inn", "drink"], [22.0, "home", ""]],
	# The written residents' trades (bible: the day books' rolls; WResidents.trade_of). Three more places: gate (just
	# inside a gate, looking out), edge (outside the wall by a gate: the pans, the pits, the graves, the herds, the
	# carts), craft (at the side of the gate road within: the pans and vats, the wheel, the rope).
	"digger": [[4.0, "edge", "dig"], [12.0, "edge", "sit"], [13.0, "edge", "dig"], ["dusk-1", "fire", "warm"], [21.0, "home", ""]],
	"watch": [[6.0, "gate", "watch"], [12.0, "fire", "talk"], [13.0, "gate", "watch"], ["dusk", "home", ""]],
	"nightwatch": [[7.0, "home", ""], [14.0, "about", ""], [16.0, "inn", "drink"], ["dusk", "gate", "watch"]],
	"nightcraft": [[7.0, "home", ""], [14.0, "about", ""], ["dusk", "craft", "stir"]],
	"drawer": [[5.0, "well", "draw"], [12.0, "fire", "talk"], [13.0, "well", "draw"], ["dusk", "inn", "drink"], [22.0, "home", ""]],
	"boiler": [[4.0, "craft", "stir"], [12.0, "fire", "talk"], [13.0, "craft", "stir"], ["dusk", "fire", "warm"], [21.0, "home", ""]],
	"stoker": [[5.0, "craft", "carry"], [12.0, "fire", "talk"], [13.0, "craft", "carry"], ["dusk", "fire", "warm"], [21.0, "home", ""]],
	"maker": [[7.0, "craft", "tend"], [12.0, "yard", "talk"], [13.0, "craft", "tend"], ["dusk", "fire", "warm"], [22.0, "home", ""]],
	"carter": [[4.0, "edge", "carry"], [9.0, "about", "carry"], [12.0, "inn", "drink"], [13.0, "edge", "carry"], ["dusk", "inn", "drink"], [22.0, "home", ""]],
	"cook": [[3.0, "fire", "stir"], [9.0, "about", "carry"], [11.0, "fire", "stir"], [14.0, "about", ""], [17.0, "fire", "stir"], ["dusk", "yard", "talk"], [21.0, "home", ""]],
	"mourner": [[5.0, "edge", "pray"], [12.0, "fire", "talk"], [13.0, "edge", "dig"], ["dusk-1", "fire", "pray"], ["dusk+1", "fire", "warm"], [22.0, "home", ""]],
	"forager": [[5.0, "edge", "browse"], [12.0, "edge", "sit"], [13.0, "edge", "carry"], ["dusk-1", "fire", "warm"], [21.0, "home", ""]],
	"lamp": [[6.0, "about", ""], [12.0, "fire", "talk"], [13.0, "about", ""], ["dusk", "gate", "warm"], ["dusk+1", "fire", "warm"], [23.0, "home", ""]],
}

## The trades whose post is the gate: they stand to it in rain and ash (the watch doubles in a storm).
const GATE_KEEPS := ["watch", "nightwatch", "lamp"]

## The roles the folk of a town take, in turn (WTownPeople.place_folk): the first is the first walker's.
const FOLK_ROLES := ["water", "buyer", "sweeper", "elder", "drinker"]

## The named people who sell (Items.STOCK's roles) and so stand behind a table of their wares; and those who
## sell elsewhere than at a table of their own (a reeve walks the stalls, a ferry is a boat, a pedlar a pack).
const TABLE_ROLES := ["trader", "oilwright", "quartermaster", "healer"]
const NO_TABLE := ["odile", "ronja", "hob", "kestrel", "ketil", "nell", "solveig", "gaffer", "osk", "ash_lena", "brynja"]
## The named people who keep an inn, and so stand at its counter, not in its yard.
const INNKEEPERS := ["margery"]
## What the named people do at their post, by their role: by day, and in the evening.
## When a resident's post is taken: the day they keep instead.
const NO_POST := {"inns": "cook", "stalls": "buyer", "smithies": "maker"}
const NAMED_ACTS := {"trader": ["tend", "talk"], "oilwright": ["tend", "talk"], "quartermaster": ["tend", "talk"],
	"healer": ["tend", "pray"], "smith": ["hammer", "talk"], "elder": ["talk", "warm"], "gravekeeper": ["watch", "pray"],
	"warden": ["watch", "watch"], "scout": ["watch", "watch"], "archivist": ["tend", "tend"], "captain": ["watch", "watch"]}

var spots := {}   ## each town's places as built: k -> {c, inns, stalls, smithies, wells, doors}
var keepers: Array = []   ## the folk given a post (for the tests)
var residents: Array = []   ## the written residents put in their towns (WResidents)
var _named_t := 0.0


func _init(world) -> void:
	w = world


func _town(k: String) -> Dictionary:
	if not spots.has(k):
		spots[k] = {"c": Vector3.ZERO, "inns": [], "stalls": [], "smithies": [], "wells": [], "doors": [], "marks": []}
	return spots[k]


## Noted as a town is built (WTownBuild): a place, with where its worker stands and faces, and the way in.
## stand: where they stand; face: the yaw they face there; way: the points to walk through to it, from outside.
## more: what else the place keeps (a stall's front, an inn's seat among its tables).
func note(k: String, kind: String, stand: Vector3, face: float, way: Array = [], more := {}) -> void:
	if k == "":
		return
	var d := {"stand": stand, "face": face, "way": way, "taken": false}
	d.merge(more)
	_town(k)[kind].append(d)


func note_door(k: String, out: Vector3, inside: Vector3) -> void:
	if k != "":
		_town(k).doors.append([out, inside])


# ------------------------------------------------------------------ the hours

## The hour named in a day book ("dawn+1", "dusk", 14.0) as a clock hour.
func hour_of(h) -> float:
	if h is String:
		var s: String = h
		var base: float = w.weather.dawn() if s.begins_with("dawn") else w.weather.dusk()
		var plus := s.find("+")
		var less := s.find("-")
		return base + (float(s.substr(plus + 1)) if plus >= 0 else (-float(s.substr(less + 1)) if less >= 0 else 0.0))
	return float(h)


## Where a trade is, and doing what, at hour h: [place, act]. The weather changes it: in rain or an ash storm
## the outdoor work stops and folk go in (bible: What changes a day); the inn's work goes on.
func block(trade: String, h: float, kind := "clear") -> Array:
	var day: Array = TRADES.get(trade, [])
	if day.is_empty():
		return ["about", ""]
	var best: Array = day[-1]
	var best_h := -INF
	var last: Array = day[0]
	var last_h := -INF
	for b in day:
		var bh := hour_of(b[0])
		if bh <= h and bh > best_h:
			best_h = bh
			best = b
		if bh > last_h:
			last_h = bh
			last = b
	if best_h == -INF:
		best = last   # before the first hour of the day: still the last block of the night before
	var out := [str(best[1]), str(best[2])]
	if kind in ["rain", "ashstorm"] and out[0] in ["about", "fire", "well", "stall", "yard", "edge", "craft", "gate"] \
			and not (out[0] == "gate" and trade in GATE_KEEPS):
		out = ["inn", "drink"] if trade in ["drinker", "stallkeeper", "smith", "buyer", "carter", "digger", "forager"] else ["home", ""]
	elif kind == "frost" and out[0] in ["about", "well", "yard", "edge"]:
		out = ["fire", "warm"]   # snow keeps them by the fire (bible: Day books, "What changes their day")
	return out


# ------------------------------------------------------------------ a town's people

## Once a town is built: the innkeepers behind their counters, the stalls' keepers, the smith, and the named
## innkeepers moved in behind the counter (Margery kept the yard); then the town's written residents (WResidents)
## at their trades' days. A resident whose trade has a post (Joss at Cinderwick's inn, Hugh at its forge) takes it
## in place of a nameless keeper. Called from WTownPeople.place_folk. (Saint Hesk's people are WCity's.)
func settle(k: String, c: Vector3) -> void:
	var t := _town(k)
	t.c = c
	var s: Dictionary = WPlaces.SETTLEMENTS[k]
	var n := 0
	# The written residents, by the post their trade wants (or none)
	var want := {"inns": [], "stalls": [], "smithies": []}
	var loose: Array = []
	if not s.get("city", false):
		for r in WResidents.for_town(k):
			var tr: Array = WResidents.trade_of(r)
			if tr[1] != "":
				want[tr[1]].append(r)
			else:
				loose.append([r, tr[0]])
	# A named innkeeper takes the first inn's counter; every other inn gets a keeper of its own
	var named_inn := ""
	for pid in INNKEEPERS:
		if WPlaces.PEOPLE.has(pid) and str(WPlaces.PEOPLE[pid].at) == k:
			named_inn = pid
	var inns: Array = t.inns.duplicate()
	# (the city's own inn is the far one: the Lamplit Inn, out in its quarter)
	inns.sort_custom(func(a, b): return (a.stand as Vector3).distance_to(c) > (b.stand as Vector3).distance_to(c))
	for inn in inns:
		if named_inn != "":
			_post_named(named_inn, inn)
			inn.taken = true
			named_inn = ""
			continue
		_keeper(k, "innkeeper", inn, n, [], want.inns.pop_front() if not want.inns.is_empty() else {})
		n += 1
	# The stalls: a keeper behind each, while the market is open (a city's market has hawkers too)
	var j := 0
	for st in t.stalls:
		var cries: Array = []
		if s.get("city", false) and j < 4:
			# The market's hawkers cry their wares from behind their own stalls, not loose among the buyers
			var cl: Array = WCity.CALLS
			cries = [cl[(j * 3) % cl.size()], cl[(j * 3 + 1) % cl.size()], cl[(j * 3 + 2) % cl.size()]]
		_keeper(k, "stallkeeper", st, n, cries, want.stalls.pop_front() if not want.stalls.is_empty() else {})
		n += 1
		j += 1
	# A smith at the forge, where the town has no named smith of its own (a written smith works it either way)
	var smiths := WPlaces.PEOPLE.values().filter(func(p): return str(p.at) == k and str(p.get("role", "")) == "smith" and not p.get("city", false))
	for sm in t.smithies:
		if not want.smithies.is_empty():
			_keeper(k, "smith", sm, n, [], want.smithies.pop_front())
			n += 1
		elif smiths.is_empty() or s.get("city", false):
			_keeper(k, "smith", sm, n)
			n += 1
	# Those whose post was taken keep a day near it; then everyone else, about their trade's day
	for kind in want:
		for r in want[kind]:
			loose.append([r, NO_POST[kind]])
	for rl in loose:
		_resident(k, rl[0], rl[1], n)
		n += 1
	# Those who have come home to it since (WFortune: a band ended well into this town)
	_settled[k] = true
	if w.get("fortune") != null:
		w.fortune.settle(k)


var _settled := {}

## Whether town k's folk have been put in it.
func settled(k: String) -> bool:
	return _settled.has(k)


## The written residents put in town k so far (for WTownPeople, which brings fewer nameless folk where there are some).
func residents_in(k: String) -> int:
	return residents.filter(func(f): return is_instance_valid(f) and str(f.get_meta("town_key", "")) == k).size()


## A townsperson given a post and a day of their trade; one of the written (r) where one works it.
func _keeper(k: String, trade: String, post: Dictionary, i: int, cries: Array = [], r := {}) -> WTownsfolk:
	var c: Vector3 = _town(k).c
	var f := WTownsfolk.new().setup(w, c, 6.0, hash([k, trade, i]))
	if not r.is_empty():
		WResidents.dress(f, r)
	f.book = trade
	f.calls = cries
	f.post = post
	post.taken = true
	f.town_c = c
	w.add_child(f)
	f.global_position = post.stand
	f.rotation.y = float(post.face)
	f.show_prompt()
	keepers.append(f)
	if not r.is_empty():
		f.set_meta("town_key", k)
		residents.append(f)
	return f


## One of the written residents with no post: in town, about their trade's day from the first look at the clock.
func _resident(k: String, r: Dictionary, trade: String, i: int) -> WTownsfolk:
	var c: Vector3 = _town(k).c
	var rr: float = w.ward_r(k) if w.has_method("ward_r") else 20.0
	var f := WTownsfolk.new().setup(w, c, rr * 0.6, hash([k, str(r.id)]))
	WResidents.dress(f, r)
	f.book = trade
	f.town_c = c
	w.add_child(f)
	var a := float(posmod(str(r.id).hash(), 628)) / 100.0
	var at := c + Vector3(cos(a), 0, sin(a)) * rr * (0.2 + 0.15 * float(i % 3))
	at.y = w.terrain.height_at(at.x, at.z)
	f.global_position = at
	f.set_meta("town_key", k)
	residents.append(f)
	return f


## A named innkeeper, moved from the yard to stand behind the counter (Margery serves; she does not loiter).
func _post_named(pid: String, inn: Dictionary) -> void:
	var e: Dictionary = w.people.get(pid, {})
	if e.is_empty() or not is_instance_valid(e.node):
		return
	var n: Node3D = e.node
	var p: Vector3 = inn.stand
	n.global_position = p
	n.rotation.y = float(inn.face)
	e.pos = p
	e.yaw = float(inn.face)
	if is_instance_valid(e.get("label")):
		(e.label as Node3D).global_position = p + Vector3(0, 2.25, 0)


## A place of the kind nearest p in town k ({} when the town has none).
func nearest(k: String, kind: String, p: Vector3) -> Dictionary:
	var best := {}
	var bd := INF
	for q in _town(k).get(kind, []):
		var d := (q.stand as Vector3).distance_to(p)
		if d < bd:
			bd = d
			best = q
	return best


## A spot for the places the written residents' days add (WTownsfolk._spot_for asks here for any place it does not
## know): {stand, face, way}, or {} to walk about. Each person keeps their own spot (drawn from who), so the watch
## stand on both sides of a gate and the diggers spread along the pans. The gates are north and south of the
## middle at the ward's edge (WTownBuild); the gate road between them is kept clear of houses.
## gate: just inside a gate, looking out. edge: outside the wall by a gate (the pans, the pits, the graves, the herds),
## reached through it. craft: at the side of the gate road within (the pans and vats, the wheel, the rope).
func place_spot(k: String, p: String, who: String) -> Dictionary:
	if k == "" or not WPlaces.SETTLEMENTS.has(k) or not p in ["gate", "edge", "craft", "muster", "graves"]:
		return {}
	var c: Vector3 = _town(k).c
	var r: float = w.ward_r(k)
	var h := absi(who.hash())
	var g := 1.0 if h % 2 == 0 else -1.0   # which gate: south (+Z) or north
	var side := 1.0 if (h / 2) % 2 == 0 else -1.0
	var u := float((h / 4) % 1000) / 1000.0
	match p:
		"gate":
			var at := c + Vector3(side * (1.2 + u * 0.8), 0, g * (r - 2.2 - u))
			at.y = w.terrain.height_at(at.x, at.z)
			return {"stand": at, "face": 0.0 if g > 0.0 else PI}
		"muster":
			# The night at the wall (WTownsfolk.at_wall): the able along the inside of the wall by a gate, looking out,
			# the gate road between them kept clear for those going out to hold it
			var at := c + Vector3(side * (2.8 + u * 6.0), 0, g * (r - 2.5 - float((h / 7) % 4) * 1.1))
			at.y = w.terrain.height_at(at.x, at.z)
			return {"stand": at, "face": 0.0 if g > 0.0 else PI}
		"graves":
			# A funeral (WCalendar.funeral): the town about its graves, a ring facing in. Mourner's Rest's are its
			# graveyard (WTownMarks); elsewhere the graves lie outside the south gate, off the road to the east
			var gv := c + Vector3(9.0, 0, r + 7.0)
			var mk: Array = _town(k).get("marks", [])
			if k == "mourners" and not mk.is_empty():
				# before the graveyard's lych-gate, side by side in rows, facing it (not in among the markers)
				var mc: Vector3 = mk[0].stand
				var out := Vector3(c.x - mc.x, 0, c.z - mc.z)
				out = out.normalized() if out.length() > 0.5 else Vector3(0, 0, 1)
				var at0 := mc + out * (float(mk[0].get("fr", 5.0)) + 1.6 + float((h / 7) % 3) * 0.9) \
						+ out.cross(Vector3.UP) * (side * u * 5.0)
				at0.y = w.terrain.height_at(at0.x, at0.z)
				return {"stand": at0, "face": atan2(mc.x - at0.x, mc.z - at0.z)}
			var a := float(h % 628) / 100.0
			var at := gv + Vector3(cos(a), 0, sin(a)) * (2.4 + u * 2.6)
			at.y = w.terrain.height_at(at.x, at.z)
			var inside := c + Vector3(0, 0, r - 3.0)
			var outside := c + Vector3(0, 0, r + 3.0)
			inside.y = w.terrain.height_at(inside.x, inside.z)
			outside.y = w.terrain.height_at(outside.x, outside.z)
			return {"stand": at, "face": atan2(gv.x - at.x, gv.z - at.z), "way": [inside, outside]}
		"craft":
			var at := c + Vector3(side * (1.3 + u * 0.6), 0, g * r * (0.5 + 0.3 * float((h / 7) % 5) / 4.0))
			at.y = w.terrain.height_at(at.x, at.z)
			return {"stand": at, "face": -side * PI * 0.5}
		"edge":
			# Outside, off the road to one side; by the other gate where this one looks onto the sea. Where the
			# town's roads are Dangerous, by the south gate only (WTownsfolk.unsafe)
			if WTownsfolk.unsafe(w, k):
				g = 1.0
			for tries in 2:
				var gg := g if tries == 0 else -g
				var at := c + Vector3(side * (3.0 + u * 6.0), 0, gg * (r + 4.0 + float((h / 7) % 6)))
				at.y = w.terrain.height_at(at.x, at.z)
				if at.y < WIsles.SEA_Y + 1.5:
					continue
				var inside := c + Vector3(0, 0, gg * (r - 3.0))
				var outside := c + Vector3(0, 0, gg * (r + 3.0))
				inside.y = w.terrain.height_at(inside.x, inside.z)
				outside.y = w.terrain.height_at(outside.x, outside.z)
				return {"stand": at, "face": atan2(-side, 0.0) + float((h / 11) % 5 - 2) * 0.4, "way": [inside, outside]}
			return place_spot(k, "craft", who)
	return {}


## The door nearest p in town k, as [outside, inside], or [] if none is known.
func door_near(k: String, p: Vector3) -> Array:
	var best: Array = []
	var bd := INF
	for d in _town(k).doors:
		var dd := (d[0] as Vector3).distance_to(p)
		if dd < bd:
			bd = dd
			best = d
	return best


## The named people's acts, by the hour, for those near a pilgrim (twice a second, not every frame).
## The named people's own days (bible: Cinderwick's day book; "Named people leave their fixed spot"). Each block is
## [from hour, place, act, the journal's words]; "post" is where they stood as the town was raised (their table, their
## door). The places are the folk's own (WTownsfolk.spot_of): the fire, the gate, the edge. A named person moves only
## while no pilgrim is near where they are or where they go, so no one is seen to blink across the square; their talk
## follows them (the body they are spoken to by goes with them), and the journal says where they are, and where next.
## Rain and ash send them back to their post.
const NAMED_DAYS := {
	"maud": [[6.0, "fire", "talk", "holding court at the fire"], [12.0, "post", "talk", "at her door"],
		["dusk", "fire", "warm", "at the fire with whoever is there"], [22.0, "post", "talk", "at her door"]],
	"tobin": [[4.5, "edge", "dig", "out at the pans, digging"], [12.0, "post", "tend", "at his stall"],
		["dusk", "fire", "talk", "drinking at the fire, talking too much"], [22.0, "post", "tend", "by his stall"]],
	"wren": [[7.0, "post", "watch", "by the watch-house"], ["dusk", "gate", "watch", "on the wall by the gate"]],
	# "mark": before the town's own building (WTownMarks): the well-house, the bottle kiln, the graveyard, the chapel,
	# the pit-head, the tower, the bell frame
	"benedek": [[5.5, "post", "tend", "at the vats"], [6.0, "mark", "draw", "measuring the night's draw at the well-house"], [9.0, "post", "tend", "at the vats"],
		["dusk", "edge", "watch", "walking the derricks with a covered lamp"], [23.0, "post", "tend", "at the vats"]],
	"sister_agna": [["dawn", "post", "tend", "at her door, tending whoever comes"], ["dusk", "post", "pray", "at her door, at her prayers"]],
	"hal": [[6.0, "post", "hammer", "at the forge"], ["dusk", "mark", "warm", "feeding the kiln himself, then sitting at its mouth"], [22.0, "post", "hammer", "at the forge"]],
	"ione": [[5.0, "mark", "pray", "at the graves, walking the rows"], ["dusk", "mark", "pray", "lighting the lamps at the graves"], [22.0, "post", "pray", "at her door"]],
	"corvin": [[6.0, "post", "watch", "hearing petitions at the hall"], ["dusk", "mark", "pray", "in the chapel, alone, until late"], [1.0, "post", "watch", "at the hall"]],
	"ash_lena": [[6.0, "post", "watch", "sitting on the empty jetty"], ["dusk", "edge", "watch", "walking the lake bed with a lamp"], [22.0, "post", "watch", "by her house"]],
	# The far towns (bible: Day books, the far reaches and the far shores)
	"brannoch": [[5.0, "edge", "dig", "out on the deep pans"], [14.0, "post", "talk", "weighing the salt, shouting every weight"],
		["dusk", "fire", "talk", "at the fire, loudest"], [22.0, "post", "talk", "by his hut on the stilts"]],
	"tamsin": [["dawn", "edge", "tend", "walking the pans' edge with her kit"], [11.0, "post", "tend", "at her hut by the ladder"],
		["dusk", "fire", "talk", "at the fire, telling Brannoch off"], [22.0, "post", "tend", "at her hut by the ladder"]],
	"gorm": [[6.0, "mark", "watch", "at the pit-head"], [12.0, "post", "hammer", "at the forge"],
		["dusk", "edge", "talk", "on the crater rim, boasting"], [22.0, "post", "hammer", "at the forge"]],
	"pell": [[6.0, "mark", "carry", "down the shafts with the lamps"], ["dusk", "mark", "watch", "sitting at the shaft mouth, watching"],
		[22.0, "post", "tend", "in his hut at the shaft mouth"]],
	"aud": [["dawn", "post", "tend", "asleep, then cleaning the lens"], ["dusk", "mark", "watch", "up the tower until dawn"]],
	"thora": [[5.5, "edge", "tend", "out on the cold river with the nets"], [13.0, "post", "tend", "smoking the catch"], ["dusk", "fire", "warm", "at the hall fire, smelling of smoke"]],
	"idris": [[6.0, "edge", "tend", "running water down to the caravans"], [12.0, "post", "tend", "asleep in the shade"], ["dusk", "edge", "tend", "running back up, still full"]],
	"bair": [[6.0, "post", "tend", "feeding the cats"], [13.0, "post", "tend", "grooming the cats"], ["dusk", "post", "tend", "asleep among the cats"]],
	"sigrun": [[6.0, "post", "talk", "hearing disputes at the hall"], [13.0, "fire", "talk", "walking the hearths, naming each"],
		["dusk", "post", "talk", "at the hall fire, law-talk"]],
	"doran": [[6.0, "mark", "watch", "walking the bell posts"], [9.0, "post", "tend", "at the bell tent"],
		["dusk", "mark", "watch", "walking the bell posts"], [21.0, "post", "tend", "at the bell tent"]],
}
const NAMED_HIDE := 35.0   ## no pilgrim this near the spot they leave, or the one they go to, while they move

## [place, act, words] for named pid at hour h, or [] for one with no day of their own.
func named_block(pid: String, h: float) -> Array:
	var day: Array = NAMED_DAYS.get(pid, [])
	if day.is_empty():
		return []
	var best: Array = day[-1]
	var best_h := -INF
	for b in day:
		var bh := hour_of(b[0])
		if bh <= h and bh > best_h:
			best_h = bh
			best = b
	var hb := WCalendar.holy_block(w, pid, h)   # their town's holy day (bible: the Calendar, section 5)
	if not hb.is_empty():
		return hb
	var kind := str(w.weather.kind) if w.get("weather") != null else "clear"
	if kind in ["rain", "ashstorm"] and str(best[1]) != "gate":
		return ["post", str(best[2]), "in out of the weather"]
	return [str(best[1]), str(best[2]), str(best[3])]


## The next block of their day after hour h: [hour, words], or [].
func named_next(pid: String, h: float) -> Array:
	var day: Array = NAMED_DAYS.get(pid, [])
	if day.is_empty():
		return []
	var nxt: Array = []
	var nh := INF
	for b in day:
		var bh := hour_of(b[0])
		var ahead := bh - h if bh > h else bh + 24.0 - h
		if ahead > 0.01 and ahead < nh:
			nh = ahead
			nxt = [fmod(bh, 24.0), str(b[3])]
	return nxt


## Where a named person stands for a place of their day: {stand, face}, or {} where the town has no such place yet.
func named_spot(pid: String, place: String) -> Dictionary:
	var e: Dictionary = w.people.get(pid, {})
	if e.is_empty():
		return {}
	if place == "post":
		return {"stand": e.get("post_pos", e.pos), "face": float(e.get("post_yaw", e.get("yaw", 0.0)))}
	var k := str(WPlaces.PEOPLE[pid].at)
	if not spots.has(k) or (spots[k].c as Vector3) == Vector3.ZERO:
		return {}
	if place == "fire":
		return WTownsfolk.fire_spot(w, pid, spots[k].c)
	if place == "mark":
		if (spots[k].marks as Array).is_empty():
			return {}
		var mk: Dictionary = spots[k].marks[0]
		var mc: Vector3 = mk.stand
		var c: Vector3 = spots[k].c
		var out := Vector3(c.x - mc.x, 0, c.z - mc.z)
		out = out.normalized() if out.length() > 0.5 else Vector3(0, 0, 1)
		# (two who keep the same building stand side by side before it, not in one another)
		var at := mc + out * (float(mk.get("fr", 5.0)) + 1.2) + out.cross(Vector3.UP) * float(posmod(pid.hash(), 3) - 1) * 1.4
		return {"stand": at, "face": atan2(mc.x - at.x, mc.z - at.z)}
	return place_spot(k, place, pid)


var named_moves := 0   ## (for the checks)
var named_still := false   ## (for the checks of posts and tables: the named people kept at their posts)

func _named_day(pid: String, e: Dictionary, pp: Vector3) -> void:
	var b := named_block(pid, float(w.clock))
	if b.is_empty():
		return
	if not e.has("post_pos"):
		e["post_pos"] = e.pos
		e["post_yaw"] = float(e.get("yaw", 0.0))
	if str(e.get("place", "post")) == b[0]:
		return
	var sp := named_spot(pid, str(b[0]))
	if sp.is_empty():
		return
	var to: Vector3 = sp.stand
	if pp.distance_to(e.pos) < NAMED_HIDE or pp.distance_to(to) < NAMED_HIDE:
		return   # (seen: they go when no one is looking)
	var n: Node3D = e.node
	if not is_instance_valid(n):
		return
	to.y = w.terrain.height_at(to.x, to.z)
	n.global_position = to
	n.rotation.y = float(sp.get("face", 0.0))
	e.pos = to
	e.yaw = float(sp.get("face", 0.0))
	e["place"] = str(b[0])
	if is_instance_valid(e.get("label")):
		(e.label as Node3D).global_position = to + Vector3(0, 2.25, 0)
	named_moves += 1


func tick(delta: float) -> void:
	_named_t -= delta
	if _named_t > 0.0 or w.player == null:
		return
	_named_t = 0.5
	for pid in NAMED_DAYS:
		if w.people.has(pid) and not named_still:
			_named_day(pid, w.people[pid], w.player.global_position)
	var pp: Vector3 = w.player.global_position
	var h := float(w.clock)
	var evening: bool = h >= w.weather.dusk() or h < w.weather.dawn()
	for pid in w.people:
		var e: Dictionary = w.people[pid]
		if not is_instance_valid(e.get("fig")) or (e.pos as Vector3).distance_to(pp) > 60.0:
			continue
		var role := str(WPlaces.PEOPLE.get(pid, {}).get("role", ""))
		var acts: Array = NAMED_ACTS.get(role, ["talk", "talk"])
		if INNKEEPERS.has(pid):
			acts = ["serve", "serve"]
		var fig: Figure = e.fig
		fig.act = str(acts[1] if evening else acts[0])
		var nb := named_block(pid, h)
		if not nb.is_empty() and str(e.get("place", "post")) == nb[0]:
			fig.act = str(nb[1])


# ------------------------------------------------------------------ the poses, on today's Figure

## The arms for an act at time t (seconds): [near arm, far arm] as Euler angles, or [] to leave them be.
## phase is the person's own offset, so no two at one fire move as one. lean is how far the body tips forward.
static func arms(act: String, t: float, phase := 0.0) -> Array:
	var u := t + phase
	match act:
		"tend":
			# Hands resting on the near edge of the counter; every few seconds one hand reaches over the wares to
			# set something straight (the far hand, then a while later the near one), and back
			var c7 := fmod(u, 7.0) / 7.0
			var far_r := smoothstep(0.5, 0.6, c7) * (1.0 - smoothstep(0.78, 0.88, c7))
			var near_r := smoothstep(0.1, 0.18, c7) * (1.0 - smoothstep(0.28, 0.36, c7)) * 0.7
			var slide := sin(u * 1.7) * 0.25
			return [Vector3(-0.5 - near_r * 0.5, 0, 0.15 + near_r * 0.15), Vector3(-0.5 - far_r * 0.55, 0, -0.15 - far_r * (0.1 + slide))]
		"serve":
			var r := maxf(0.0, sin(u * 0.35))   # a while wiping, a while still
			return [Vector3(-0.65, 0, 0.15), Vector3(-0.85 + sin(u * 3.2) * 0.18 * r, 0, -0.1 + cos(u * 3.2) * 0.22 * r)]
		"stir":
			return [Vector3(-0.5, 0, 0.12), Vector3(-0.95 + sin(u * 2.6) * 0.15, 0, -0.15 + cos(u * 2.6) * 0.2)]
		"hammer":
			# Raised slowly, brought down fast: one stroke a second
			var s := fmod(u, 1.1) / 1.1
			var up := smoothstep(0.0, 0.7, s) if s < 0.7 else 1.0 - smoothstep(0.7, 0.82, s)
			return [Vector3(-0.85, 0, 0.2), Vector3(-0.6 - up * 1.9, 0, -0.08)]
		"sweep":
			var sw := sin(u * 2.2) * 0.35
			return [Vector3(-0.55, 0, 0.25 + sw), Vector3(-0.7, 0, -0.25 + sw)]
		"draw":
			var hh := sin(u * 2.4)
			return [Vector3(-1.4 - hh * 0.55, 0, 0.12), Vector3(-1.4 + hh * 0.55, 0, -0.12)]
		"scrub":
			var sc := sin(u * 4.0) * 0.18
			return [Vector3(-0.95 + sc, 0, 0.2), Vector3(-0.95 - sc, 0, -0.2)]
		"dig":
			var d := fmod(u, 1.6) / 1.6
			var lift := smoothstep(0.0, 0.6, d) if d < 0.6 else 1.0 - smoothstep(0.6, 0.75, d)
			return [Vector3(-0.5 - lift * 2.0, 0, 0.3), Vector3(-0.4 - lift * 2.1, 0, -0.3)]
		"carry":
			return [Vector3(-1.15, 0, 0.35), Vector3(-1.15, 0, -0.35)]
		"warm":
			var wv := sin(u * 0.7) * 0.06
			return [Vector3(-1.2 + wv, 0, 0.18), Vector3(-1.2 - wv, 0, -0.18)]
		"browse":
			var reach := maxf(0.0, sin(u * 0.6))
			return [Vector3(-0.1, 0, -0.05), Vector3(-0.3 - reach * 0.9, 0, -0.1)]
		"drink":
			# The cup held at the waist, raised to the mouth now and then
			var sip := smoothstep(0.75, 0.95, maxf(0.0, sin(u * 0.45)))
			return [Vector3(-0.05, 0, -0.05), Vector3(-0.8 - sip * 1.6, 0, -0.35 - sip * 0.25)]
		"watch":
			return [Vector3(0.35, 0, 0.12), Vector3(0.35, 0, -0.12)]
		"pray":
			return [Vector3(-1.0, 0, 0.55), Vector3(-1.0, 0, -0.55)]
		"talk":
			# Speaking with the hands: now one, now both lifted before them and turned out on a word, then let fall;
			# still between (the art bible's talk, for the day books)
			var g1 := smoothstep(0.55, 0.8, sin(u * 1.3)) * (0.7 + 0.3 * sin(u * 5.0))
			var g2 := smoothstep(0.75, 0.95, sin(u * 0.8 + 1.7))
			return [Vector3(-0.15 - g2 * 0.75, 0, 0.08 + g2 * 0.25), Vector3(-0.2 - g1 * 0.95, 0, -0.1 - g1 * 0.3)]
	return []


## How far they turn their head and shoulders now and then at a standing act (an innkeeper looking over the room,
## a merchant watching who passes), in radians; 0 for an act that keeps the eyes on the work.
static func glance(act: String, t: float, phase := 0.0) -> float:
	if not act in ["tend", "serve", "watch", "drink", "talk", "warm"]:
		return 0.0
	var u := t * 0.21 + phase * 3.0
	return (sin(u) + sin(u * 2.3) * 0.4) * 0.22


## How far the body leans forward over its work for an act, in radians.
static func lean(act: String) -> float:
	return {"scrub": 0.35, "sweep": 0.15, "draw": 0.1, "dig": 0.25, "tend": 0.12, "serve": 0.1, "stir": 0.1, "browse": 0.12, "pray": 0.12}.get(act, 0.0)
