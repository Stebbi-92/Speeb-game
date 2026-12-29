class_name WKitchen
extends RefCounted
## Cooking by hand (0.51). Food cooked at a base station is cooked, not made: the cook keeps the fire in
## its band, turns the meat, stirs the pot, judges when the bread comes out and seasons it. How well it went
## sets the dish's grade, from Burnt to Fine, and the grade scales what it heals and what its meal gives.
##
## Grades live in the item id: "good:roast" is a Good Roast Meat. A bare id is Plain, so everything bought,
## found, smoked, given or saved before 0.51 is Plain and nothing old changes (Items.info reads the grade).
##
## Each station cooks some ways and not others, and how far it lets a dish go: an open cooking station can
## roast, but only a grill roasts to Fine; it bakes in the coals, but only an oven bakes well.

const BURNT := 0
const ROUGH := 1
const PLAIN := 2
const GOOD := 3
const FINE := 4
const GRADES := ["burnt", "rough", "plain", "good", "fine"]
const GRADE_NAMES := ["Burnt", "Rough", "Plain", "Good", "Fine"]
## What a grade does to a dish: healing, how much it fills, its meal's gains, how long the meal lasts, its price
const GRADE_MULT := [
	{"heal": 0.4, "food": 0.6, "meal": 0.4, "mins": 0.6, "value": 0.3},
	{"heal": 0.75, "food": 0.85, "meal": 0.75, "mins": 0.85, "value": 0.7},
	{"heal": 1.0, "food": 1.0, "meal": 1.0, "mins": 1.0, "value": 1.0},
	{"heal": 1.2, "food": 1.1, "meal": 1.2, "mins": 1.15, "value": 1.35},
	{"heal": 1.4, "food": 1.2, "meal": 1.4, "mins": 1.3, "value": 1.8},
]
const GRADE_LINE := [
	"Burnt. Edible, just.",
	"Roughly cooked. It fills you, not much more.",
	"",
	"Well cooked: it does more for you, and for longer.",
	"Finely cooked: the best it can be. Much more for you, and for longer.",
]
## A grade's colour on its tile's rim and on the screen (madder for loss, turquoise and gold for gain)
const GRADE_COLORS := [Color(0.55, 0.22, 0.18), Color(0.62, 0.55, 0.45), Color(0, 0, 0, 0), Color(0.45, 0.78, 0.72), Color(0.86, 0.75, 0.42)]

## The four ways of cooking
const WAYS := {
	"simmer": {"name": "In the pot", "put": "Put it in the pot", "act": "Stir", "band": [0.42, 0.66], "secs": 22.0},
	"roast": {"name": "Over the coals", "put": "Lay it over the coals", "act": "Turn it", "band": [0.55, 0.80], "secs": 18.0, "p": 2.5},
	"fry": {"name": "In the pan", "put": "Put it in the pan", "act": "Turn it", "band": [0.60, 0.84], "secs": 10.0, "p": 2.5},
	"bake": {"name": "In the oven", "put": "Put it in", "act": "", "band": [0.50, 0.72], "secs": 26.0, "p": 2.0},
}
## Where each way can be cooked, and the best grade the place allows. wobble: how much the heat wanders by
## itself; lag: seconds for the heat to follow the fire (an oven is slow, a grill quick).
const STATIONS := {
	"cookpot": {"name": "Cooking Station", "ways": {"simmer": FINE, "roast": GOOD, "fry": GOOD, "bake": PLAIN}, "wobble": 0.30, "lag": 1.6},
	"town": {"name": "The town's fire", "ways": {"simmer": FINE, "roast": GOOD, "fry": GOOD, "bake": PLAIN}, "wobble": 0.30, "lag": 1.6},
	"stove": {"name": "Iron Stove", "ways": {"simmer": FINE, "fry": FINE, "bake": GOOD}, "wobble": 0.10, "lag": 2.2},
	"grill": {"name": "Grill", "ways": {"roast": FINE, "fry": GOOD}, "wobble": 0.16, "lag": 1.1},
	"oven": {"name": "Bake Oven", "ways": {"bake": FINE, "roast": GOOD}, "wobble": 0.08, "lag": 3.4},
	"far_hearth": {"name": "Long-Hearth", "ways": {"simmer": FINE, "roast": FINE, "fry": GOOD, "bake": GOOD}, "wobble": 0.10, "lag": 2.0},
}
## The base pieces that are kitchens (all act as a cooking station: WBuilder.ACTS)
const KINDS := ["oven", "grill", "far_hearth", "stove", "cookpot"]
## How each dish is cooked. Anything cooked at a fire that is not here (an alchemist's elixir) is made at once.
const DISH_WAY := {
	"roast": "roast", "skewers": "roast",
	"stew": "simmer", "broth": "simmer", "tea": "simmer", "feast": "simmer", "meat": "simmer",
	"fried_egg": "fry", "hash": "fry",
	"pie": "bake", "egg_pie": "bake", "bread": "bake", "oven_roast": "bake",
}
## Lots one cooking can take: a pot or an oven holds four
const BATCH := 4
## A cook's eye: the band and the seasoning window are this much wider either side
const COOK_EASE := 0.04


# ------------------------------------------------------------------ grades in item ids

## The id of a dish of a grade: Plain is the bare id.
static func qid(base: String, grade: int) -> String:
	return base if grade == PLAIN else "%s:%s" % [GRADES[clampi(grade, 0, 4)], base]


## A graded id's grade, or -1 when the id has none (Plain).
static func grade_in(id: String) -> int:
	var c := id.find(":")
	return GRADES.find(id.substr(0, c)) if c > 0 else -1


static func grade_of(id: String) -> int:
	var g := grade_in(id)
	return PLAIN if g < 0 else g


## The dish itself, without its grade: "good:roast" -> "roast".
static func base_of(id: String) -> String:
	return id.substr(id.find(":") + 1) if grade_in(id) >= 0 else id


## A graded dish's info, from its plain one.
static func graded(plain: Dictionary, grade: int) -> Dictionary:
	var m: Dictionary = GRADE_MULT[grade]
	var d := plain.duplicate(true)
	d.name = "%s %s" % [GRADE_NAMES[grade], plain.name]
	d.grade = grade
	if d.has("heal") and float(d.heal) > 0.0:
		d.heal = roundf(float(d.heal) * float(m.heal))
	if d.has("food"):
		d.food = roundf(float(d.food) * float(m.food))
	d.value = maxi(1, int(round(float(plain.get("value", 1)) * float(m.value))))
	if d.has("meal"):
		var ml: Dictionary = d.meal
		for k in ["hp", "stam"]:
			if ml.has(k):
				ml[k] = int(round(float(ml[k]) * float(m.meal)))
		for k in ["regen", "breath"]:
			if ml.has(k):
				ml[k] = snappedf(float(ml[k]) * float(m.meal), 0.01)
		ml.mins = int(round(float(ml.get("mins", 15)) * float(m.mins)))
	d.text = "%s %s" % [GRADE_LINE[grade], plain.get("text", "")]
	return d


## The first of these dishes the pack holds, of any grade, best first (feeding a cat, a squatter).
static func first_held(inv, bases: Array) -> String:
	for b in bases:
		for g in [FINE, GOOD, PLAIN, ROUGH, BURNT]:
			var id := qid(str(b), g)
			if inv.count(id) > 0:
				return id
	return ""


# ------------------------------------------------------------------ stations and dishes

static func way_of(r: Dictionary) -> String:
	if not r.get("fire", false) or str(Items.info(str(r.id)).get("kind", "")) != "food":
		return ""
	return str(DISH_WAY.get(str(r.id), "simmer"))


## Whether this station can cook it at all (a recipe's "at" names the only stations that can).
static func can_cook(station: String, r: Dictionary) -> bool:
	if r.has("at") and not station in (r.at as Array):
		return false
	var way := way_of(r)
	return way == "" or (STATIONS.get(station, STATIONS.cookpot).ways as Dictionary).has(way)


## The best grade this station allows for the way.
static func cap(station: String, way: String) -> int:
	return int((STATIONS.get(station, STATIONS.cookpot).ways as Dictionary).get(way, PLAIN))


static func station_name(station: String) -> String:
	return str(STATIONS.get(station, STATIONS.cookpot).name)


## Where a recipe that names its stations is cooked, by name: "Grill", "Bake Oven".
static func at_text(r: Dictionary) -> String:
	if not r.has("at"):
		return ""
	return " or ".join((r.at as Array).map(func(s): return station_name(str(s))))


## The grade food left to cook itself comes out at: Rough (anyone can leave a pot on the fire).
const UNWATCHED := ROUGH


# ------------------------------------------------------------------ one cooking

## One dish on the fire. Pure: stepped by the screen (WCookView) or by a test, given what is held down.
## Heat runs 0..1; the fire's aim is what the cook sets, and the heat follows it slowly, wandering a little.
## Inside ("core") cooks with the heat; outsides (two sides, or a crust) cook with the heat to a power, so
## a fire too hot burns the outside before the inside is done, and one too cool leaves it pale and slow.
class Run:
	extends RefCounted
	var dish := ""
	var way := "simmer"
	var station := "cookpot"
	var lots := 1
	var cook := false            ## the cook's trade: wider bands
	var phase := "warm"          ## warm (the fire, before it goes on) -> cook -> season -> done
	var heat := 0.3
	var aim := 0.3
	var noise := 0.0
	var t := 0.0                 ## seconds cooking
	var in_band := 0.0           ## of those, seconds the heat kept to its band
	var core := 0.0
	var sides := [0.0, 0.0]      ## roast and fry: the side down is sides[0]; bake: the crust is sides[0]
	var turns := 0
	var stick := 0.0             ## simmer: what catches on the bottom, until stirred
	var scorch := 0.0            ## simmer: burnt on, for good
	var seasons := false         ## whether it is seasoned at the end (salt or bloom in it)
	var needle := 0.0
	var _nt := 0.0
	var window := [0.4, 0.56]
	var season_score := 1.0
	var score := 0.0
	var grade := WKitchen.PLAIN
	var burnt := false
	var _act_cd := 0.0
	var rng := RandomNumberGenerator.new()

	func _init(dish_id: String, cook_way: String, at: String, n := 1, is_cook := false, seed := 0) -> void:
		dish = dish_id
		way = cook_way
		station = at if WKitchen.STATIONS.has(at) else "cookpot"
		lots = clampi(n, 1, WKitchen.BATCH)
		cook = is_cook
		rng.seed = seed if seed != 0 else randi()
		var cost: Dictionary = {}
		for r in Items.RECIPES:
			if str(r.id) == dish and r.get("fire", false):
				cost = r.cost
				break
		seasons = cost.has("salt") or cost.has("herb")
		var c := rng.randf_range(0.3, 0.7)
		var half := 0.08 + (WKitchen.COOK_EASE if cook else 0.0)
		window = [c - half, c + half]

	func band() -> Array:
		var b: Array = WKitchen.WAYS[way].band
		var e := WKitchen.COOK_EASE if cook else 0.0
		return [float(b[0]) - e, float(b[1]) + e]

	func mid() -> float:
		var b: Array = WKitchen.WAYS[way].band
		return (float(b[0]) + float(b[1])) * 0.5

	## How long it takes at the middle of the band; more lots take a little longer
	func secs() -> float:
		return float(WKitchen.WAYS[way].secs) * (1.0 + 0.12 * (lots - 1))

	func two_sided() -> bool:
		return way in ["roast", "fry"]

	## One step. up/down: the fire raised or eased (held); act: stir or turn (pressed).
	func step(dt: float, up := false, down := false, act := false) -> void:
		if phase == "done":
			return
		if phase == "season":
			_nt += dt
			needle = 0.5 - 0.5 * cos(_nt * 2.6)
			return
		var st: Dictionary = WKitchen.STATIONS[station]
		if up:
			aim = minf(1.0, aim + dt * 0.45)
		if down:
			aim = maxf(0.0, aim - dt * 0.45)
		# The heat wanders a little by itself (a gust, a log settling), more on an open fire
		noise += (-noise * 0.6 + rng.randf_range(-1.0, 1.0) * 0.9) * dt
		var target := clampf(aim + noise * float(st.wobble) * 0.5, 0.0, 1.0)
		heat = lerpf(heat, target, 1.0 - exp(-dt / float(st.lag)))
		_act_cd = maxf(0.0, _act_cd - dt)
		if act and _act_cd <= 0.0:
			_act()
		if phase != "cook":
			return
		t += dt
		var b := band()
		if heat >= float(b[0]) and heat <= float(b[1]):
			in_band += dt
		var m := mid()
		var core_rate := heat / (m * secs())
		match way:
			"simmer":
				# Below the band it barely cooks; above it, it catches unless stirred, and boils over
				core += dt * core_rate * (0.35 if heat < float(b[0]) else 1.0)
				stick = minf(1.0, stick + dt * maxf(0.0, heat - 0.2) * 0.16)
				if stick >= 0.75:
					scorch += dt * 0.12 * (stick - 0.5) * 2.0
				if heat > float(b[1]):
					scorch += dt * (heat - float(b[1])) * 0.6
				scorch = minf(1.0, scorch)
			"roast", "fry":
				var p := float(WKitchen.WAYS[way].p)
				var side_rate := pow(heat, p) / (pow(m, p) * secs() * 0.5)
				core += dt * core_rate
				sides[0] = float(sides[0]) + dt * side_rate
				sides[1] = float(sides[1]) + dt * side_rate * 0.06
			"bake":
				var p2 := float(WKitchen.WAYS[way].p)
				core += dt * core_rate
				sides[0] = float(sides[0]) + dt * pow(heat, p2) / (pow(m, p2) * secs())

	func _act() -> void:
		_act_cd = 0.35
		if phase == "warm":
			phase = "cook"
			return
		if phase != "cook":
			return
		if way == "simmer":
			stick = 0.0
		elif two_sided():
			sides = [sides[1], sides[0]]
			turns += 1

	## Take it off the fire (or out of the oven): seasoned next if it takes seasoning, else judged now.
	func take_off() -> void:
		if phase == "warm":
			return
		if phase == "cook":
			if seasons:
				phase = "season"
				_nt = 0.0
				return
			season_score = 1.0
			_judge()
		elif phase == "season":
			# Stopped where the needle stands: right in the window is perfect, falling away outside it
			var lo := float(window[0])
			var hi := float(window[1])
			var off := 0.0 if needle >= lo and needle <= hi else minf(absf(needle - lo), absf(needle - hi))
			season_score = clampf(1.0 - off * 3.0, 0.0, 1.0)
			_judge()

	## How well it went, 0..1, and the grade
	func _judge() -> void:
		phase = "done"
		var core_s := _core_score(core)
		var cooked := 0.0
		burnt = false
		match way:
			"simmer":
				var band_frac := in_band / maxf(1.0, t)
				cooked = 0.6 * core_s + 0.4 * band_frac - scorch * 0.9
				burnt = scorch >= 0.6
			"roast", "fry":
				var s := (_side_score(float(sides[0])) + _side_score(float(sides[1]))) * 0.5
				cooked = 0.5 * core_s + 0.5 * s
				burnt = maxf(float(sides[0]), float(sides[1])) >= 1.75
			"bake":
				cooked = 0.5 * core_s + 0.5 * _side_score(float(sides[0]))
				burnt = float(sides[0]) >= 1.75
		score = clampf(0.85 * cooked + 0.15 * season_score if seasons else cooked, 0.0, 1.0)
		var g := WKitchen.FINE
		if burnt:
			g = WKitchen.BURNT
		elif score < 0.45:
			g = WKitchen.ROUGH
		elif score < 0.68:
			g = WKitchen.PLAIN
		elif score < 0.86:
			g = WKitchen.GOOD
		grade = mini(g, WKitchen.cap(station, way)) if g != WKitchen.BURNT else WKitchen.BURNT

	## The inside: raw is the worst of it, a little over is fine, long over goes dry
	func _core_score(c: float) -> float:
		var lo := 0.85 - (0.05 if cook else 0.0)
		if c < lo:
			return pow(c / lo, 2.0) * 0.6
		if c <= 1.3:
			return 1.0
		return clampf(1.0 - (c - 1.3) * 1.5, 0.0, 1.0)

	## An outside: pale is poor, golden is right, dark is going, black is burnt
	func _side_score(s: float) -> float:
		var lo := 0.75 - (0.05 if cook else 0.0)
		var hi := 1.2 + (0.05 if cook else 0.0)
		if s < lo:
			return 0.35 + 0.65 * (s / lo)
		if s <= hi:
			return 1.0
		return clampf(1.0 - (s - hi) * 1.6, 0.0, 1.0)

	## What a cook standing by would say, now (the screen shows it under the pictures)
	func hint() -> String:
		var b := band()
		match phase:
			"warm":
				if heat < float(b[0]) - 0.05:
					return "Build the fire up first. %s when it is hot enough." % WKitchen.WAYS[way].put
				if heat > float(b[1]) + 0.05:
					return "Too fierce yet. Let it settle."
				return "The heat is right. %s." % WKitchen.WAYS[way].put
			"season":
				return "Season it. Stop the hand in the mark."
			"done":
				return WKitchen.GRADE_NAMES[grade] + "."
		if heat > float(b[1]) + 0.01:
			return "Too hot. Ease the fire back."
		if heat < float(b[0]) - 0.01:
			return "The heat is dropping. Feed the fire."
		match way:
			"simmer":
				if stick > 0.6:
					return "It is catching on the bottom. Stir it."
				if core >= 1.0:
					return "It is ready. Take it off."
			"roast", "fry":
				if float(sides[0]) >= 0.95 and float(sides[1]) < 0.9:
					return "That side is done. Turn it."
				if core >= 1.0 and float(sides[0]) >= 0.8 and float(sides[1]) >= 0.8:
					return "Done through. Take it off."
				if float(sides[0]) > 1.25:
					return "It is blackening. Turn it, or take it off."
			"bake":
				if core >= 1.0 and float(sides[0]) >= 0.8:
					return "Done through and golden. Take it out."
				if float(sides[0]) > 1.2:
					return "The crust is darkening."
		return "Keep the heat steady."
