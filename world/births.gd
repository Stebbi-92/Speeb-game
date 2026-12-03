class_name WBirths
extends RefCounted
## Children born in the towns. A town that is safe (its roads Safe or better), fed (the caravans run
## between safe towns, and it is not the lean Salt Frost) and keeps its hearth lit counts a good dawn.
## After enough good dawns a child is due; it is born when one of the fellowship comes by day, or, if no
## one comes for a few days, without them. Those there are asked to name it (the first answer wins, and
## the host decides); if nobody answers, the town names it. Each town has at most MAX_KIDS, so its crowd
## stays small. The host keeps the record and tells everyone; it is kept in the world's save.

const SAFE_AT := 60          ## the roads must be Safe or Peaceful
const GOOD_DAWNS := 5        ## good dawns for one child: days, not minutes
const MAX_KIDS := 4          ## children a town can have; the crowd and its draw calls stay bounded
const DUE_WAIT := 3          ## days a due child waits for a visitor before it is born unseen
const NEAR := 70.0           ## paces past a town's wall that count as being there
const ASK_SECS := 90.0       ## how long the fellowship has to answer before the town names it
const BABE_H := 72.0         ## carried as a bundle for its first three days
const GROW_H := 288.0        ## and grown as tall as it will get (a youth) in twelve
const DRAW_NEAR := 260.0     ## children are drawn only while a pilgrim is this near their town
const LEAN := 3              ## the Salt Frost (WWeather.SEASONS): a lean season, when no one is born
const NAME_MAX := 16

## Names from each land's own words, offered when a child is to be named.
const LAND_NAMES := {
	"ash": ["Ember", "Cinder", "Wick", "Tallow", "Kindle", "Ashling", "Soot", "Hearth"],
	"dunes": ["Rust", "Ochre", "Dune", "Sienna", "Ferrin", "Redd", "Sirocco", "Umber"],
	"salt": ["Brine", "Rime", "Glint", "Halla", "Saltby", "Crystal", "Pan", "Pearl"],
	"forest": ["Bramble", "Rowan", "Alder", "Thorn", "Moss", "Heartwood", "Fern", "Sorrel"],
	"basalt": ["Flint", "Scoria", "Pumice", "Basil", "Obby", "Cragg", "Slate", "Tephra"],
	"marsh": ["Reed", "Sedge", "Fen", "Heron", "Tarra", "Mire", "Rush", "Wren"],
	"frost": ["Hild", "Eira", "Ylva", "Frosti", "Snaer", "Isa", "Rimi", "Kolla"],
	"steppe": ["Yeva", "Tolui", "Aruun", "Bell", "Sarnai", "Horn", "Gerel", "Khulan"],
	"sun": ["Zahra", "Mesa", "Shade", "Dial", "Sola", "Amber", "Kesh", "Noon"],
	"quiet": ["Lens", "Still", "Hush", "Glass", "Clara", "Lumen", "Pale", "Vesper"],
	"domes": ["Hatch", "Cog", "Vault", "Bolt", "Dome", "Rivet", "Lamp", "Tink"],
}
## Kept out of a name the fellowship gives (a pilgrim's word is checked; the town would not say it).
const BLOCK := ["fuck", "shit", "cunt", "nigg", "fag", "rape", "nazi", "hitler", "slut", "whore", "bitch", "dick", "cock", "penis", "porn", "sex", "kill", "dead", "piss", "twat", "wank", "retard"]

var w
var towns := {}     ## town -> {"good": int, "due": int (the day it fell due, or -1), "kids": [{id, name, by, born, seed}]}
var next := 1
var _asks := {}     ## (host) child id -> seconds left to answer
var asking := -1    ## (each pilgrim) the child this pilgrim is being asked to name, or -1
var _nodes := {}    ## (each pilgrim) child id -> [node, stage]
var _greeted := {}  ## child id -> the day it last greeted this pilgrim


func _init(world) -> void:
	w = world


func rec(k: String) -> Dictionary:
	if not towns.has(k):
		towns[k] = {"good": 0, "due": -1, "kids": []}
	return towns[k]


func kids_of(k: String) -> Array:
	return towns.get(k, {}).get("kids", [])


func kid(id: int) -> Dictionary:
	for k in towns:
		for c in towns[k].kids:
			if int(c.id) == id:
				return c
	return {}


## What land a town stands in, for its names.
func land_of(k: String) -> String:
	var s: Dictionary = WPlaces.SETTLEMENTS.get(k, {})
	if s.has("shore"):
		return str(s.shore)
	if w.terrain:
		var p := WPlaces.spos(k)
		return str(w.terrain.biome_name(p.x, p.y))
	return "ash"


## Whether a town has a good dawn today: its roads are safe, it is fed and its hearth burns.
func good(k: String) -> bool:
	return w.safety_of(k) >= SAFE_AT and fed(k) and hearth_lit(k)


## Fed: the caravans run between safe towns and its fields bear, except in the lean Salt Frost.
func fed(k: String) -> bool:
	return w.safety_of(k) >= SAFE_AT and WWeather.season_of(int(w.day)) != LEAN


## Every town keeps its hearth lit; a town that is not drawn (a server with no one near) still has one.
func hearth_lit(k: String) -> bool:
	if not w.settle_nodes.has(k):
		return true
	var f = w.settle_nodes[k].get("fire")
	return f == null or not is_instance_valid(f) or f.visible


## Names to offer for a child: three from the land's own words, none already given in that town.
func offer(k: String, seed: int) -> Array:
	var pool: Array = LAND_NAMES.get(land_of(k), LAND_NAMES.ash).duplicate()
	var used := kids_of(k).map(func(c): return str(c.name))
	pool = pool.filter(func(n): return not n in used)
	if pool.is_empty():
		pool = LAND_NAMES.ash.duplicate()
	var out: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = seed
	while out.size() < 3 and not pool.is_empty():
		out.append(pool.pop_at(r.randi() % pool.size()))
	return out


## A name made safe and short: letters, spaces, an apostrophe or a dash; at most NAME_MAX; capitalised.
## "" if nothing fit to keep is left.
static func clean(n: String) -> String:
	var re := RegEx.create_from_string("[^\\p{L} '\\-]")
	n = re.sub(n, "", true)
	n = " ".join(Array(n.split(" ", false))).strip_edges().left(NAME_MAX).strip_edges()
	var letters := RegEx.create_from_string("\\p{L}").search_all(n).size()
	if letters < 2:
		return ""
	var low := n.to_lower().replace(" ", "").replace("'", "").replace("-", "")
	for b in BLOCK:
		if b in low:
			return ""
	return n.left(1).to_upper() + n.substr(1)


# ------------------------------------------------------------------ the host's keeping

## (host) Each dawn every town counts a good day or not; enough of them and a child is due.
func dawn() -> void:
	if not Net.authority():
		return
	for k in WPlaces.SETTLEMENTS:
		if not good(k):
			continue
		var r := rec(k)
		r.good = int(r.good) + (2 if w.feast_town(int(w.day)) == k else 1)   # a feast day feeds twice over
		if int(r.good) >= GOOD_DAWNS and int(r.due) < 0 and r.kids.size() < MAX_KIDS:
			r.good = 0
			r.due = int(w.day)
	if Net.online:
		w.shared("_w_births_all", [to_data()])


## (host) Each second: a due child is born when a pilgrim is in its town by day (or born unseen after a
## few days); a child nobody named in time is named by its town.
func host_tick(dt: float) -> void:
	if not Net.authority():
		return
	for k in towns:
		for c in towns[k].kids:
			if str(c.name) == "" and not _asks.has(int(c.id)):
				_asks[int(c.id)] = ASK_SECS   # (one left unnamed when the world was last kept)
	for id in _asks.keys():
		_asks[id] = float(_asks[id]) - dt
		if float(_asks[id]) <= 0.0:
			_asks.erase(id)
			var c := kid(int(id))
			if not c.is_empty() and str(c.name) == "":
				w.shared("_w_child_named", [int(id), offer(str(c.town), int(c.seed))[0], ""])
	for k in towns:
		var r: Dictionary = towns[k]
		if int(r.due) < 0:
			continue
		if not w.night and _pilgrim_in(k):
			born(k, true)
		elif int(w.day) - int(r.due) >= DUE_WAIT:
			born(k, false)


func _pilgrim_in(k: String) -> bool:
	var c := WPlaces.spos(k)
	var reach: float = float(WPlaces.SETTLEMENTS[k].radius) + NEAR
	for t in w.targets():
		if Vector2(t.global_position.x, t.global_position.z).distance_to(c) < reach:
			return true
	return false


## (host) A child is born: asked of those there, or (unseen) named by the town at once.
func born(k: String, ask: bool) -> void:
	var r := rec(k)
	r.due = -1
	if r.kids.size() >= MAX_KIDS:
		return
	var c := {"id": next, "town": k, "name": "", "by": "", "born": w.world_hours(), "seed": randi() % 1000000}
	if not ask:
		c.name = offer(k, int(c.seed))[0]
	else:
		_asks[int(c.id)] = ASK_SECS
	w.shared("_w_child_born", [c, ask])


## (host) A pilgrim names a child: the first fit name wins.
func ask_name(by: int, id: int, n: String) -> void:
	if not Net.authority():
		return
	var c := kid(id)
	var nm := clean(n)
	if c.is_empty() or str(c.name) != "" or nm == "":
		return
	_asks.erase(id)
	w.shared("_w_child_named", [id, nm, w.bed_name(by)])


# ------------------------------------------------------------------ everyone

## Everyone: a child is born. Those near are asked to name it.
func on_born(c: Dictionary, ask: bool) -> void:
	var k := str(c.town)
	if not WPlaces.SETTLEMENTS.has(k) or not kid(int(c.id)).is_empty():
		return
	var r := rec(k)
	r.due = -1
	r.kids.append({"id": int(c.id), "town": k, "name": str(c.name), "by": str(c.by), "born": float(c.born), "seed": int(c.seed)})
	next = maxi(next, int(c.id) + 1)
	if Net.dedicated or w.player == null or w.hud == null:
		return
	var tn: String = WPlaces.SETTLEMENTS[k].name
	var near: bool = Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(WPlaces.spos(k)) < float(WPlaces.SETTLEMENTS[k].radius) + NEAR + 40.0
	if ask and near:
		w.hud.title_card("A child is born", tn)
		w.hud.notify("A child is born in %s. Its people ask you to name it." % tn)
		asking = int(c.id)
	elif str(c.name) != "":
		w.hud.notify("A child was born in %s while you were away. The town named it %s." % [tn, c.name])
	else:
		w.hud.notify("A child is born in %s." % tn)
	w.autosave_soon(2.0)


## Everyone: a child has its name.
func on_named(id: int, n: String, by: String) -> void:
	var c := kid(id)
	if c.is_empty():
		return
	c.name = n
	c.by = by
	if _nodes.has(id):
		_drop(id)   # drawn again with its name
	if Net.dedicated or w.hud == null:
		return
	if asking == id:
		asking = -1
		if w.ui and w.ui._panel_name == "child":
			w.ui.close_all()
	var tn: String = WPlaces.SETTLEMENTS[str(c.town)].name
	var near: bool = w.player and Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(WPlaces.spos(str(c.town))) < float(WPlaces.SETTLEMENTS[str(c.town)].radius) + NEAR + 40.0
	if by == "":
		w.hud.notify("No one gave a name, so %s names the child %s." % [tn, n] if near else "%s names its newest child %s." % [tn, n])
	elif by == w.bed_name():
		w.hud.notify("You name the child %s. %s will remember it." % [n, tn])
	else:
		w.hud.notify("%s names the child %s." % [by, n])
	w.autosave_soon(2.0)


## A pilgrim's answer to the naming (from the prompt): sent to the host, who takes the first.
func answer(id: int, n: String) -> bool:
	var nm := clean(n)
	if nm == "":
		return false
	w.shared("_rq_child_name", [Net.me(), id, nm])
	return true


## Each pilgrim, each second: the naming prompt when free to show it, and the children drawn while near.
func tick(dt: float) -> void:
	host_tick(dt)
	if Net.dedicated or w.player == null:
		return
	if asking >= 0 and w.ui and not w.ui.is_open() and not w.player.input_locked:
		var c := kid(asking)
		if c.is_empty() or str(c.name) != "":
			asking = -1
		else:
			w.ui.ask_child(asking)
	var me := Vector2(w.player.global_position.x, w.player.global_position.z)
	for k in towns:
		var near := me.distance_to(WPlaces.spos(k)) < DRAW_NEAR
		for c in towns[k].kids:
			var id := int(c.id)
			if not near:
				if _nodes.has(id):
					_drop(id)
				continue
			var stage := stage_of(c)
			if _nodes.has(id) and (not is_instance_valid(_nodes[id][0]) or _nodes[id][1] != stage):
				_drop(id)
			if not _nodes.has(id):
				_draw(c, stage)
			_greet(c)


## "babe" (carried), or the child's height as a step of tenths, so it is drawn again as it grows.
func stage_of(c: Dictionary) -> String:
	var age: float = w.world_hours() - float(c.born)
	if age < BABE_H:
		return "babe"
	return "child%d" % int(roundf(size_of(c) * 10.0))


## How tall a child stands, to an adult's 1.0: a small child at first, a youth once grown.
func size_of(c: Dictionary) -> float:
	var t := clampf((w.world_hours() - float(c.born) - BABE_H) / (GROW_H - BABE_H), 0.0, 1.0)
	return lerpf(0.5, 0.85, t)


func _drop(id: int) -> void:
	if _nodes.has(id) and is_instance_valid(_nodes[id][0]):
		_nodes[id][0].queue_free()
	_nodes.erase(id)


## A babe is carried in a bundle by one of the town's folk; a child walks about the hearth.
func _draw(c: Dictionary, stage: String) -> void:
	var k := str(c.town)
	var centre: Vector3 = w.gpos(WPlaces.spos(k))
	var r: float = float(WPlaces.SETTLEMENTS[k].radius)
	var f := WTownsfolk.new().setup(w, centre, r * (0.25 if stage == "babe" else 0.4), int(c.seed) + 7)
	if stage == "babe":
		f.bundle = true
	else:
		f.size = size_of(c)
	f.on_talk = func(): return talk_line(c)
	w.add_child(f)
	var a := float(int(c.seed) % 628) / 100.0
	f.global_position = w.gpos(Vector2(centre.x, centre.z) + Vector2(cos(a), sin(a)) * r * 0.2)
	f.set_meta("child", int(c.id))
	_nodes[int(c.id)] = [f, stage]


## What a child (or the one who carries it) says, by its name.
func talk_line(c: Dictionary) -> String:
	var n := str(c.name)
	var age: float = w.world_hours() - float(c.born)
	if age < BABE_H:
		if n == "":
			return "Hush, it's sleeping. It has no name yet."
		return "This is %s. Say hello, %s. %s" % [n, n, "You named this one, walker. We won't forget it." if str(c.by) != "" else "Born safe, behind our walls."]
	var who := "the walkers named me" if str(c.by) != "" else "the hearth named me"
	return ["I'm %s! Ma says %s." % [n, who], "%s, that's me. When I'm big I'll light a beacon." % n, "Hello! I'm %s. I was born here." % n][int(w.day) % 3]


## A child greets a pilgrim who passes close, once a day, by name.
func _greet(c: Dictionary) -> void:
	var id := int(c.id)
	if str(c.name) == "" or int(_greeted.get(id, -1)) == int(w.day) or not _nodes.has(id):
		return
	var f: Node3D = _nodes[id][0]
	if not is_instance_valid(f) or f.global_position.distance_to(w.player.global_position) > 5.0:
		return
	_greeted[id] = int(w.day)
	var babe: bool = w.world_hours() - float(c.born) < BABE_H
	w.hud.notify(("\"Look, %s, a walker.\" Little %s blinks up at you." % [c.name, c.name]) if babe else ("%s waves at you. \"Hello, walker!\"" % c.name))


## A word about the town's children, for its folk to say now and then, or "".
func folk_line(k: String) -> String:
	var ks := kids_of(k).filter(func(c): return str(c.name) != "")
	if ks.is_empty():
		return ""
	var c: Dictionary = ks[randi() % ks.size()]
	var lines := ["Little %s is walking now. Into everything." % c.name, "Have you met %s? Born here, safe behind the walls." % c.name,
		"%s kept us up all night again. Worth it." % c.name, "When the roads are safe, children come. %s did." % c.name]
	if str(c.by) != "":
		lines.append("%s named our %s. We say it at the hearth every night." % [c.by, c.name])
	return lines[randi() % lines.size()]


## The town's record of its children, for those who ask its people: "Born here: Ember, Rust", or "".
func ledger(k: String) -> String:
	var ns: Array = kids_of(k).filter(func(c): return str(c.name) != "").map(func(c): return str(c.name))
	if ns.is_empty():
		return ""
	return "Born here: " + ", ".join(ns)


# ------------------------------------------------------------------ kept

func to_data() -> Dictionary:
	return {"towns": towns.duplicate(true), "next": next}


func from_data(d) -> void:
	for id in _nodes.keys():
		_drop(id)
	towns = {}
	next = 1
	if not d is Dictionary:
		return
	next = maxi(1, int(d.get("next", 1)))
	var t = d.get("towns", {})
	if not t is Dictionary:
		return
	for k in t:
		if not WPlaces.SETTLEMENTS.has(str(k)) or not t[k] is Dictionary:
			continue
		var r := rec(str(k))
		r.good = int(t[k].get("good", 0))
		r.due = int(t[k].get("due", -1))
		for c in t[k].get("kids", []):
			if c is Dictionary and r.kids.size() < MAX_KIDS:
				r.kids.append({"id": int(c.get("id", next)), "town": str(k), "name": clean(str(c.get("name", ""))), "by": str(c.get("by", "")).left(24),
					"born": float(c.get("born", 0.0)), "seed": int(c.get("seed", 0))})
				next = maxi(next, int(c.get("id", 0)) + 1)
