class_name WWanted
extends RefCounted
## Wanted: the towns put a price on a named champion that walks their land. Each town keeps one notice up at a
## time: a named one (Orrin the Salt-Eater), a form of the land, last seen at a spot of that land 300 to 900 m
## out, where the danger is 2 or worse. The home towns of the waste post from the second fire; the far reaches
## and the towns of the Far Shores once one of the fellowship has come to them. The named one rises at its
## spot, a champion with its escort, when someone comes near (again after the dawn, if it was left alone).
## Slain, it leaves its mark; the mark, brought to the town, pays the price: coin, standing, and every third
## named one of a land a fitting. The town writes the name in its record, and puts up the next after a day,
## up to CAP. Every notice is drawn from the world's seed, the town and its count, so it is the same for all;
## the host keeps the record, tells everyone, and keeps it in the world's save.

const CAP := 4               ## notices a town puts up in all: not endless filler
const HOME_FROM := 2         ## the home towns post from the second fire: the long middle of the road
const WAIT_DAYS := 1         ## a day between a price paid and the next notice
const RMIN := 300.0          ## how far from the town a named one is seen
const RMAX := 900.0
const MIN_TIER := 2
const SPAWN_NEAR := 140.0    ## it rises when one of the fellowship comes this near its spot
const COIN_BASE := 8         ## the price: COIN_BASE + COIN_TIER for each step of danger
const COIN_TIER := 4
const REP := 3               ## standing in the town that posted it
const FITTING_EVERY := 3     ## every third named one of a land pays a fitting too
const HP_MULT := 1.5         ## a named one is tougher than a common champion (on top of the champion's own)
const LOST_DAYS := 8         ## a mark never brought in: the named one is said to walk again
const ESCORT := [2, 4]
## The keeping (0.40): after the page each town puts up KEEP_CAP more, past its first CAP: seen further out, on ground
## of danger KEEP_TIER or worse, tougher and better guarded, and paid better (always a fitting).
const KEEP_CAP := 3
const KEEP_RMIN := 500.0
const KEEP_RMAX := 1300.0
const KEEP_TIER := 3
const KEEP_COIN := 12
const KEEP_HP := 1.5
const KEEP_ESCORT := 2
## The way a named one goes (0.41): each notice draws one from the world's seed. "stands" waits at its spot;
## "walks" goes between two ruins of its land, a day at each (the notice gives the ring, not the spot); "night"
## rises only after dark; "robber" sits on a cart it took, and the town has a word for the thing that was on it;
## "ninth" (a Far Shore town's NINTH_N-th, where the shore has a bowl) walks with the herald the Mouth sent there.
## A town's first notice always stands. An older notice without a way stands.
const WAYS := ["stands", "walks", "night", "robber"]
const WAY_WEIGHT := [3, 2, 2, 2]
const NINTH_N := 3           ## a Far Shore town's fourth notice is the Ninth's man
const LATE_FIRES := 7        ## from this many fires, a home town's next notices go by the keeping's rules
const WALK_OFF := Vector2(22.0, 34.0)    ## a walking one stands this far off the ruin it walks to
const WALK_APART := Vector2(150.0, 700.0) ## and the two ruins are this far apart

## Names, and what the waste calls them by the land they walk.
const FIRST := ["Orrin", "Sull", "Maddoc", "Vesk", "Grell", "Odda", "Harl", "Teg", "Brisk", "Mother Kell", "Old Ruck", "Crake",
	"Yarrow", "Corse", "Nettle", "Holt", "Skarn", "Morrow", "Rusk", "Wace", "Gaunt", "Thole", "Scathe", "Sarra"]
const EPITHETS := {
	"ash": ["Cinder-Eyed", "Ash-Mouth", "Soot-Handed", "Last Ember", "Grey Walker"],
	"dunes": ["Rust-Tooth", "Red Wind", "Dune-Crawler", "Sand-Drinker", "Scour"],
	"salt": ["Salt-Eater", "Brine-Tongued", "White-Eyed", "Pan-Walker", "Bitter"],
	"forest": ["Bark-Skinned", "Root-Breaker", "Hollow Oak", "Thorn-Back", "Leaf-Hater"],
	"basalt": ["Stone-Knuckled", "Black Glass", "Scree-Runner", "Cold Forge", "Slag-Born"],
	"marsh": ["Tar-Drowned", "Reed-Hidden", "Bog-Fed", "Mire-Mother", "Sedge-Grin"],
	"frost": ["Rime-Bearded", "Ice-Hearted", "Snow-Blind", "Long Winter", "Frost-Bitten"],
	"sun": ["Sun-Flayed", "Red Noon", "Mirror-Blind", "Dust-Choked", "Mesa-Walker"],
	"steppe": ["Horn-Breaker", "Grass-Wolf", "Wind-Eared", "Far Rider", "Bone-Herder"],
	"quiet": ["Glass-Eyed", "Hushed", "Lens-Thief", "Pale Watcher", "Still"],
	"domes": ["Hatch-Breaker", "Rivet-Toothed", "Dome-Crawler", "Iron Lung", "Lamp-Smasher"],
}
const EPITHETS_ANY := ["Unburied", "Gallows-Bird", "Twice-Hanged", "Tooth-Counter", "Long Shadow", "Widow-Maker", "Ill-Met", "Grave-Robber"]
## Never put a price on these: too small to be named, out at sea, or a thing of its own
const NOT_NAMED := ["swarm", "mite", "saucer", "unseen", "elite", "box_cat", "spider", "serpent", "lampeater", "bloater"]
const TRAITS := ["swift", "plated", "burning", "warded"]   ## (never splitting: a named one dies as one)

var w
## town -> {"cur": the notice up now, or {}; "hunted": [names, oldest first]; "wait": the day the next may go
## up; "reached": one of the fellowship has come there; "tried": the day a notice last found no spot}
## A notice: {n, name, form, pos, land, tier, trait, coin, taken, slain, slain_day, day}
var towns := {}
var lands := {}      ## land key -> named ones paid for there (for every third's fitting)
var _foe := {}       ## (host) town -> the named one standing now
var _post_t := 0.0
var _spawn_t := {}   ## (host) town -> seconds until it may rise again
var _carts := {}     ## (every machine) town -> [the robber's cart, "town:n"]


func _init(world) -> void:
	w = world


func rec(k: String) -> Dictionary:
	if not towns.has(k):
		towns[k] = {"cur": {}, "hunted": [], "wait": 0, "reached": false, "tried": -1}
	return towns[k]


func cur(k: String) -> Dictionary:
	return towns.get(k, {}).get("cur", {})


func hunted(k: String) -> Array:
	return towns.get(k, {}).get("hunted", [])


func to_data() -> Dictionary:
	return {"towns": towns.duplicate(true), "lands": lands.duplicate()}


func from_data(d) -> void:
	towns = {}
	lands = {}
	if not d is Dictionary:
		return
	var t = d.get("towns", {})
	if t is Dictionary:
		for k in t:
			if WPlaces.SETTLEMENTS.has(str(k)) and t[k] is Dictionary:
				var r: Dictionary = t[k].duplicate(true)
				towns[str(k)] = {"cur": r.get("cur", {}) if r.get("cur") is Dictionary else {}, "hunted": r.get("hunted", []) if r.get("hunted") is Array else [],
					"wait": int(r.get("wait", 0)), "reached": bool(r.get("reached", false)), "tried": int(r.get("tried", -1))}
	var l = d.get("lands", {})
	if l is Dictionary:
		lands = l.duplicate()
	for k in towns:
		_name_token(k)
	dress()


# ------------------------------------------------------------------ who posts, and what

## Whether a town posts at all, and from what: [from this many fires, and only once reached].
static func rule_of(k: String) -> Dictionary:
	var s: Dictionary = WPlaces.SETTLEMENTS[k]
	var far: bool = s.has("shore") or bool(s.get("far", false))
	return {"from_beacons": 0 if s.has("shore") else HOME_FROM, "needs_reach": far, "cap": CAP}


## The land a town's named ones walk: its Far Shore, else the land it stands in.
func land_of(k: String) -> String:
	var s: Dictionary = WPlaces.SETTLEMENTS[k]
	if s.has("shore"):
		return str(s.shore)
	return w.land_at(w.gpos(WPlaces.spos(k)))


## The key a town's named ones count under for the fitting: a land of the waste, or a Far Shore.
func land_key(k: String) -> String:
	var s: Dictionary = WPlaces.SETTLEMENTS[k]
	return "shore:" + str(s.shore) if s.has("shore") else "home:" + land_of(k)


static func land_name(land: String) -> String:
	if WTerrain.BIOME_NAMES.has(land):
		return WTerrain.BIOME_NAMES[land]
	if WIsles.THEMES.has(land):
		return WIsles.THEMES[land].name
	return land.capitalize()


static func form_name(k: String) -> String:
	return str(Wasteland._form_spec(k).get("name", k.capitalize()))


static func token_of(k: String, n: int) -> String:
	return "wanted:%s:%d" % [k, n]


## The way a town's nth named one goes, as this world draws it (see WAYS).
func way_of(k: String, n: int) -> String:
	if n == 0:
		return "stands"
	var shore := str(WPlaces.SETTLEMENTS[k].get("shore", ""))
	if n == NINTH_N and shore != "" and not WBowls.of(shore).is_empty():
		return "ninth"
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:%s:%d:way" % [int(w.world_seed), k, n])
	var sum := 0
	for x: int in WAY_WEIGHT:
		sum += x
	var roll_n := r.randi() % sum
	for i in WAYS.size():
		roll_n -= int(WAY_WEIGHT[i])
		if roll_n < 0:
			return WAYS[i]
	return "stands"


## The town's nth notice, as this world draws it, or {} if its land has no spot for it. fires: as if this many
## had burned (-1: as many as ever did); from LATE_FIRES a home town's go by the keeping's rules.
func notice_for(k: String, n: int, fires := -1) -> Dictionary:
	var centre: Vector2 = WPlaces.spos(k)
	var land := land_of(k)
	var shore := str(WPlaces.SETTLEMENTS[k].get("shore", ""))
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:%s:%d:wanted" % [int(w.world_seed), k, n])
	var lit_n: int = fires if fires >= 0 else int(w.most_lit())
	var keep := n >= CAP or (shore == "" and lit_n >= LATE_FIRES)   # the keeping's: further out, on harder ground
	var way := way_of(k, n)
	var at = null
	for pass_i in 2:
		for t in 500:
			var p := centre + Vector2.from_angle(r.randf() * TAU) * (r.randf_range(KEEP_RMIN, KEEP_RMAX) if keep else r.randf_range(RMIN, RMAX))
			if _fits(p, k, land, shore, pass_i == 0, KEEP_TIER if keep and pass_i == 0 else MIN_TIER):
				at = p
				break
		if at != null:
			break
	if at == null:
		return {}
	var walk: Array = []
	if way == "walks":
		walk = _walk_spots(k, land, shore, KEEP_TIER if keep else MIN_TIER, keep)
		if walk.is_empty():
			way = "stands"   # no two ruins of its land to walk between: it stands
		else:
			at = (walk[0] as Array)[0]
	var v: Vector2 = at
	var pos: Vector3 = w.gpos(v)
	var plain: Array = w.forms_at(pos).filter(func(f): return not f in NOT_NAMED and not LesserSpeeb.BOSSES.has(f))
	if plain.is_empty():
		plain = ["rusher"]
	var nr := RandomNumberGenerator.new()
	nr.seed = hash("%d:%s:named" % [int(w.world_seed), k])
	var a := nr.randi()
	var b := nr.randi()
	var ep: Array = (EPITHETS.get(land, []) as Array) + EPITHETS_ANY
	var nm := "%s the %s" % [FIRST[(a + n * 7) % FIRST.size()], ep[(b + n * 5) % ep.size()]]
	var tier: int = w.tier_at(pos)
	var nt := {"n": n, "name": nm, "form": plain[r.randi() % plain.size()], "pos": pos, "land": w.land_at(pos), "tier": tier,
		"trait": TRAITS[r.randi() % TRAITS.size()], "coin": COIN_BASE + COIN_TIER * tier, "taken": false, "slain": false, "slain_day": -1, "day": int(w.day)}
	if keep:
		nt.keeping = true
		nt.tier = maxi(tier, KEEP_TIER)
		nt.coin = COIN_BASE + COIN_TIER * int(nt.tier) + KEEP_COIN
	nt.way = way
	var wr := RandomNumberGenerator.new()
	wr.seed = hash("%d:%s:%d:waydraw" % [int(w.world_seed), k, n])
	match way:
		"walks":
			nt.pos_b = w.gpos((walk[1] as Array)[0])
			nt.ruin_a = str((walk[0] as Array)[1])
			nt.ruin_b = str((walk[1] as Array)[1])
		"robber":
			nt.thing = str(WQuests.KEEPSAKES[wr.randi() % WQuests.KEEPSAKES.size()])
			nt.owner = str(WQuests.LOST[wr.randi() % WQuests.LOST.size()])
		"ninth":
			var crew := ninth_crew(shore)
			if not crew.is_empty():
				nt.form = crew[wr.randi() % crew.size()]
			nt.name = "%s the Ninth's Man" % FIRST[(a + n * 7) % FIRST.size()]
			nt.keeping = true   # tougher, better guarded, and always a fitting
			nt.tier = maxi(int(nt.tier), KEEP_TIER)
			nt.coin = COIN_BASE + COIN_TIER * int(nt.tier) + KEEP_COIN
	return nt


## The forms that walk with the herald of a shore (WHeralds), for the Ninth's man and its escort.
static func ninth_crew(shore: String) -> Array:
	for id in WHeralds.HERALDS:
		if str(WHeralds.HERALDS[id].land) == shore:
			return (WHeralds.HERALDS[id].crew as Array).duplicate()
	return []


## Two spots, each by a ruin of the town's land, for a walking named one: [[Vector2, ruin name], [Vector2, ruin name]],
## or [] if the land has no two such ruins the right way apart.
func _walk_spots(k: String, land: String, shore: String, min_tier: int, keep: bool) -> Array:
	var centre: Vector2 = WPlaces.spos(k)
	var lo := KEEP_RMIN if keep else RMIN
	var hi := (KEEP_RMAX if keep else RMAX) + 200.0
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:%s:walk" % [int(w.world_seed), k])
	var spots: Array = []
	for ru in w.ruins:
		if WPlaces.NAMED_RUINS.has(str(ru.id)) or ru.has("rare"):
			continue
		var rp := Vector2(ru.pos.x, ru.pos.z)
		var d := rp.distance_to(centre)
		if d < lo or d > hi:
			continue
		if shore != "" and str(ru.get("far", ru.get("isle", ""))) != shore:
			continue
		if shore == "" and (ru.has("far") or ru.has("isle") or w.land_at(w.gpos(rp)) != land):
			continue
		for t in 8:
			var p := rp + Vector2.from_angle(r.randf() * TAU) * r.randf_range(WALK_OFF.x, WALK_OFF.y)
			if _fits(p, k, land, shore, true, min_tier):   # (strict: a step off a ruin by the land's edge must not cross it)
				spots.append([p, str(ru.name)])
				break
	if spots.size() < 2:
		return []
	# The first pair the right way apart, from a start drawn by the seed
	var s0 := r.randi() % spots.size()
	for i in spots.size():
		var A: Array = spots[(s0 + i) % spots.size()]
		for B: Array in spots:
			var dd := (A[0] as Vector2).distance_to(B[0])
			if dd >= WALK_APART.x and dd <= WALK_APART.y and str(A[1]) != str(B[1]):
				return [A, B]
	return []


## Where a named one is today: a walking one is at its first ruin on even days and its second on odd ones.
func where(c: Dictionary) -> Vector3:
	if str(c.get("way", "stands")) == "walks" and c.get("pos_b") is Vector3 and int(w.day) % 2 == 1:
		return c.pos_b
	return c.pos


## Where the notice points: a walking one's ring (between its two ruins), else its spot.
func shown_at(c: Dictionary) -> Vector3:
	if str(c.get("way", "stands")) == "walks" and c.get("pos_b") is Vector3:
		var m: Vector3 = ((c.pos as Vector3) + (c.pos_b as Vector3)) * 0.5
		return w.gpos(Vector2(m.x, m.z))
	return c.pos


static func way_word(c: Dictionary) -> String:
	match str(c.get("way", "stands")):
		"walks":
			return "walks between %s and %s" % [c.get("ruin_a", "two ruins"), c.get("ruin_b", "")]
		"night":
			return "comes out only at night"
		"robber":
			return "sits on a cart it took"
		"ninth":
			return "walks with the Ninth's keeper"
	return ""


func _fits(p: Vector2, k: String, land: String, shore: String, strict: bool, min_tier := MIN_TIER) -> bool:
	var p3 := Vector3(p.x, 0, p.y)
	if shore != "":
		var il: Dictionary = w.terrain.isle_at(p.x, p.y, 1.0)
		if il.is_empty() or str(il.key) != shore:
			return false
	elif not w.terrain.isle_at(p.x, p.y, 1.3).is_empty() or maxf(absf(p.x), absf(p.y)) > WPlaces.HALF - 60.0:
		return false   # a home town's named one keeps to the waste
	var here: String = w.land_at(p3)
	if here == "sea" or w.terrain.is_water(p.x, p.y, 6.0):
		return false
	if strict and shore == "" and here != land:
		return false
	if w.terrain.height_at(p.x, p.y) < WIsles.SEA_Y + 2.0:
		return false
	if w.tier_at(p3) < min_tier or w.safe_at(w.gpos(p)) or w.settlement_at(p3, 140.0) != "":
		return false
	if w.terrain.normal_at(p.x, p.y).y < 0.8:
		return false
	return true


## A notice's mark is named for whom it was cut from.
func _name_token(k: String) -> void:
	var c := cur(k)
	if c.is_empty():
		return
	Items.dyn[token_of(k, int(c.n))] = {"name": "Mark of %s" % c.name, "kind": "quest", "stack": 1, "value": 0, "color": Color(0.62, 0.24, 0.18),
		"text": "Cut from %s, wanted by %s. Bring it there, and the price is paid.%s" % [c.name, WPlaces.SETTLEMENTS[k].name,
			(" Tied to it: %s, off the cart." % c.thing) if c.has("thing") else ""]}


# ------------------------------------------------------------------ the host: posting, rising, falling, paying

func host_tick(dt: float) -> void:
	if not Net.authority() or not w.ready_world:
		return
	_post_t -= dt
	if _post_t <= 0.0:
		_post_t = 5.0
		post_due()
		dress()
	for k in towns:
		var c := cur(k)
		if c.is_empty() or c.slain:
			continue
		var e = _foe.get(k)
		if e != null and is_instance_valid(e) and e.is_alive():
			continue
		_spawn_t[k] = float(_spawn_t.get(k, 0.0)) - dt
		if float(_spawn_t[k]) > 0.0:
			continue
		if str(c.get("way", "")) == "night" and not w.night:
			continue   # it keeps to its hole by day
		var pos: Vector3 = where(c)
		if w.targets().any(func(t): return Vector2(t.global_position.x, t.global_position.z).distance_to(Vector2(pos.x, pos.z)) < SPAWN_NEAR):
			_spawn_t[k] = 20.0
			rise(k)
	# A mark never brought in: after a long while, word comes that the named one walks again
	for k in towns:
		var c := cur(k)
		if not c.is_empty() and c.slain and int(w.day) - int(c.slain_day) >= LOST_DAYS:
			c.slain = false
			c.slain_day = -1
			_tell(k, "Word comes to %s: %s walks again. The price stands." % [WPlaces.SETTLEMENTS[k].name, c.name])


## Notices a town puts up in all: CAP, and KEEP_CAP more once the page is settled (the keeping).
func cap() -> int:
	return CAP + (KEEP_CAP if w.has_method("keeping") and w.keeping() else 0)


## Whether a town may post now.
func may_post(k: String) -> bool:
	var ru := rule_of(k)
	var r := rec(k)
	if not cur(k).is_empty() or hunted(k).size() >= cap() or int(w.day) < int(r.wait):
		return false
	if w.most_lit() < int(ru.from_beacons):   # by the most fires that ever burned, as every fire's opening goes
		return false
	if ru.needs_reach and not r.reached and not w.visited.has(k):
		return false
	return int(r.tried) != int(w.day)


## (Host) every town that may post, posts its next notice.
func post_due() -> void:
	var any := false
	for k in WPlaces.SETTLEMENTS:
		if not may_post(k):
			continue
		var r := rec(k)
		var nt := notice_for(k, hunted(k).size())
		if nt.is_empty():
			r.tried = int(w.day)   # no spot today; it looks again tomorrow
			continue
		r.cur = nt
		_name_token(k)
		any = true
	if any:
		sync()


func sync() -> void:
	w.shared("_w_wanted_all", [to_data()])
	dress()


## (Every machine) a robber's cart stands by its spot while its notice is up and it lives.
func dress() -> void:
	if w == null or not w.is_inside_tree() or w.terrain == null or not w.ready_world:
		return
	for k in _carts.keys():
		var c := cur(k)
		var key := "%s:%d" % [k, int(c.get("n", -1))]
		if c.is_empty() or c.slain or str(c.get("way", "")) != "robber" or str(_carts[k][1]) != key:
			if is_instance_valid(_carts[k][0]):
				_carts[k][0].queue_free()
			_carts.erase(k)
	for k in towns:
		var c := cur(k)
		if c.is_empty() or c.slain or str(c.get("way", "")) != "robber" or _carts.has(k):
			continue
		_carts[k] = [_cart(c), "%s:%d" % [k, int(c.n)]]


## A looted cart on its side, from the caravan's pieces, its load spilled.
func _cart(c: Dictionary) -> Node3D:
	var p: Vector3 = c.pos
	var at := Vector3(p.x + 4.0, 0, p.z + 1.0)
	at.y = w.terrain.height_at(at.x, at.z)
	var n := Node3D.new()
	n.name = "WantedCart"
	n.position = at
	w.add_child(n)
	n.rotation.y = float(absi(hash(str(c.name))) % 628) / 100.0
	var parts: Array = [
		[w.box(Vector3.ZERO, Vector3(2.0, 1.2, 3.6), w._m.darkwood, true), Vector3(0, 0.9, 0), Vector3(0, 0, 0.35)],
		[w.cyl(Vector3.ZERO, 0.55, 0.15, w._m.wood, false, -1.0, 10), Vector3(1.4, 0.6, 1.2), Vector3(0, 0, PI * 0.5)],
		[w.cyl(Vector3.ZERO, 0.55, 0.15, w._m.wood, false, -1.0, 10), Vector3(-1.9, 0.08, -1.6), Vector3(PI * 0.5, 0.4, 0)],
		[w.box(Vector3.ZERO, Vector3(0.9, 0.7, 0.9), w._m.wood, true), Vector3(2.4, 0.35, -1.0), Vector3(0, 0.6, 0)],
		[w.box(Vector3.ZERO, Vector3(0.8, 0.5, 0.8), w._m.cloth, false), Vector3(-2.2, 0.25, 1.3), Vector3(0, 0.3, 0)]]
	for pt: Array in parts:
		var mi: Node3D = pt[0]
		mi.reparent(n, false)
		mi.position = pt[1]
		mi.rotation = pt[2]
	return n


func _tell(k: String, text: String) -> void:
	sync()
	if text != "":
		w.shared("_w_wanted_news", [text])


## (Host) the named one rises at its spot, a champion with its escort.
func rise(k: String) -> LesserSpeeb:
	var c := cur(k)
	if c.is_empty() or c.slain:
		return null
	var pos: Vector3 = where(c)
	pos.y = w.terrain.height_at(pos.x, pos.z) + 1.4
	w._own_champion = true   # the town's named one has the way its notice gave it, not the land's chance one
	var e: LesserSpeeb = w.spawn_at(str(c.form), pos)
	w._own_champion = false
	if e == null:
		return null
	if e.champion == "":
		e.become_champion(str(c.trait))
	e.max_hp *= HP_MULT * (KEEP_HP if c.get("keeping", false) else 1.0)
	e.hp = e.max_hp
	e.set_meta("wanted", "%s:%d" % [k, int(c.n)])
	e.set_meta("wanted_name", str(c.name))
	if e._name_l:
		e._name_l.text = str(c.name)
	e.died.connect(_fell.bind(k, int(c.n), e))
	_foe[k] = e
	var roster: Array = w.forms_at(pos).filter(func(f): return not f in ["saucer", "unseen", "elite", "box_cat"] and not LesserSpeeb.BOSSES.has(f))
	if str(c.get("way", "")) == "ninth":
		var crew := ninth_crew(str(WPlaces.SETTLEMENTS[k].get("shore", "")))
		if not crew.is_empty():
			roster = crew   # the herald's own walk with it
	if not roster.is_empty():
		for i in randi_range(ESCORT[0], ESCORT[1]) + (KEEP_ESCORT if c.get("keeping", false) else 0):
			w._spawn_near(roster[randi() % roster.size()], pos, 3.0, 9.0, true)
	return e


## (Host) the named one is down: slain, it leaves its mark where it fell; gone at dawn, it will rise again.
func _fell(k: String, n: int, e) -> void:
	if not is_instance_valid(e) or not bool(e.get_meta("fell_slain", float(e.hp) <= 0.0)):
		return
	slain(k, n, e.global_position, int(e.last_hitter))


func slain(k: String, n: int, at: Vector3, by: int) -> void:
	var c := cur(k)
	if c.is_empty() or int(c.n) != n or c.slain:
		return
	c.slain = true
	c.slain_day = int(w.day)
	w.shared("_rq_satchel", [Net.me(), at + Vector3(-0.6, 0.2, 0), [[token_of(k, n), 1]], false])
	var who: String = Net.name_of(by) if Net.online and by != 0 else ""
	_tell(k, "%s is dead%s. Take the mark from the body to %s for the price." % [c.name, " by %s's hand" % who if who != "" else "", WPlaces.SETTLEMENTS[k].name])


## (Host) a pilgrim takes up a notice: the fellowship sees where it was last seen.
func take(by: int, k: String, n: int) -> void:
	var c := cur(k)
	if c.is_empty() or int(c.n) != n or c.taken:
		return
	c.taken = true
	var text := ""
	if Net.online:
		text = "%s has taken up %s's notice: %s." % [Net.name_of(by), WPlaces.SETTLEMENTS[k].name, c.name]
	_tell(k, text)


## (Host) a mark brought in: the price is paid to whoever brought it, the town's folk think better of the
## fellowship, the name goes into the record, and the next notice goes up after a day.
func claim(by: int, k: String, n: int) -> void:
	var c := cur(k)
	if c.is_empty() or int(c.n) != n:
		Net.call_peer(by, "_w_give", [[[token_of(k, n), 1]]])   # not this town's to pay: the mark goes back
		return
	# (0.53 playtest) the mark brought in is the proof, even where this world does not have it slain: a kill made
	# in a save from before, or one "walking again" after LOST_DAYS while a friend still carried its mark (who
	# then had to take up the notice again, the mark in their pack all the while). It stands no more.
	var up = _foe.get(k)
	if up != null and is_instance_valid(up) and up.is_alive():
		up.queue_free()
	var r := rec(k)
	var lk := land_key(k)
	lands[lk] = int(lands.get(lk, 0)) + 1
	var pay: Array = [["coin", int(c.coin)]]
	var fit := ""
	if int(lands[lk]) % FITTING_EVERY == 0:
		fit = "fittings_rare" if int(lands[lk]) % (FITTING_EVERY * 2) == 0 or int(c.tier) >= 4 else "fittings_fine"
		pay.append([fit, 1])
	elif c.get("keeping", false):
		fit = "fittings_fine"   # the keeping's always pay a fitting
		pay.append([fit, 1])
	r.hunted.append(str(c.name))
	r.cur = {}
	r.wait = int(w.day) + WAIT_DAYS
	_spawn_t.erase(k)
	_foe.erase(k)
	Net.call_peer(by, "_w_give", [pay])
	sync()
	w.shared("_w_wanted_paid", [k, str(c.name), by, int(c.coin), fit])


## Everyone: the price paid. The town's folk think better of the fellowship.
func on_paid(k: String, nm: String, by: int, coin: int, fit: String) -> void:
	var before := int(w.rep.get(k, 0))
	w.rep[k] = before + REP
	WNews.note(w, "band", k)   # "Wanted notice came down. That was you?"
	if Net.dedicated:
		return
	w.town_roads._honour_check(k, before)
	var tn: String = WPlaces.SETTLEMENTS[k].name
	var who: String = "" if by == Net.me() or not Net.online else "%s brings in the mark. " % Net.name_of(by)
	w.hud.title_card("Hunted for %s" % tn, nm)
	w.hud.notify("%s%s pays the price on %s: %d coin%s. Its folk think better of you." % [who, tn, nm, coin, (", and %s" % Items.iname(fit)) if fit != "" else ""])
	w.sfx("jingle_find", -6)
	w.award("ruin", 2.0)


# ------------------------------------------------------------------ what a pilgrim sees and says

## What the town panel says of a town's notice and record: lines of [text, kind] (kind "notice" or "record").
func panel_lines(k: String) -> Array:
	var out: Array = []
	if not WPlaces.SETTLEMENTS.has(k):
		return out
	var c := cur(k)
	if not c.is_empty():
		var me: Vector3 = w.player.global_position
		var pos: Vector3 = c.pos
		if c.slain:
			out.append(["Wanted: %s is dead. Bring the mark (%d coin)" % [c.name, int(c.coin)], "notice"])
		else:
			pos = shown_at(c)
			var ww := way_word(c)
			out.append(["Wanted: %s, a %s (danger %d), %d m %s%s (%d coin)" % [c.name, form_name(str(c.form)), int(c.tier),
				int(me.distance_to(pos)), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(pos.x, pos.z)), (", " + ww) if ww != "" else "", int(c.coin)], "notice"])
	var h := hunted(k)
	if not h.is_empty():
		out.append(["Hunted for %s: %s" % [WPlaces.SETTLEMENTS[k].name, ", ".join(h)], "record"])
	return out


## What one may say about the notice to anyone of the town: [words, what it does (returns what they answer)].
func talk_options(k: String) -> Array:
	var out: Array = []
	var c := cur(k)
	if c.is_empty():
		return out
	if w.inv.count(token_of(k, int(c.n))) > 0:
		# (0.53 playtest) the mark is the proof, slain or not as this world has it: a kill in an older save or
		# another world, or one word says "walks again" over, is still paid for
		out.append(["I bring the mark of %s." % c.name, say_claim.bind(k, int(c.n))])
	elif not c.taken and not c.slain:
		out.append(["The notice on %s. I will hunt them." % c.name, say_take.bind(k, int(c.n))])
	return out


func say_claim(k: String, n: int) -> String:
	var c := cur(k)
	if c.is_empty() or int(c.n) != n or w.inv.take(token_of(k, n), 1) < 1:
		return ""
	w.shared("_rq_wanted_claim", [Net.me(), k, n])
	var way := str(c.get("way", "stands"))
	if CLAIM.has(way):
		var lines: Array = CLAIM[way]
		return _fill(str(lines[absi(hash("%s:%d" % [k, n])) % lines.size()]), k, c)
	return "So %s is dead. We will cut the name into the post by the gate, under the others.\n\nHere is the price, as it was written: %d coin. Nobody will say %s did not pay." % [c.name, int(c.coin), WPlaces.SETTLEMENTS[k].name]


func say_take(k: String, n: int) -> String:
	var c := cur(k)
	if c.is_empty() or int(c.n) != n:
		return ""
	w.shared("_rq_wanted_take", [Net.me(), k, n])
	var way := str(c.get("way", "stands"))
	if TAKE.has(way):
		var lines: Array = TAKE[way]
		return _fill(str(lines[absi(hash("%s:%d" % [k, n])) % lines.size()]), k, c)
	var me: Vector3 = w.player.global_position
	var pos: Vector3 = c.pos
	return "%s. A %s of %s, bigger than the rest and meaner. Seen %s of here, %d paces out, with others about it.\n\nBring us the mark off the body and the price is yours: %d coin. Do not bring us the body." % [
		c.name, form_name(str(c.form)), land_name(str(c.land)).replace("The ", "the "), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(pos.x, pos.z)), int(me.distance_to(pos)), int(c.coin)]


## What a town says as a notice is taken up, and as its mark comes in, by the named one's way. {name}, {form},
## {land}, {dir}, {dist}, {coin}, {ruin_a}, {ruin_b}, {thing}, {owner}, {shore}, {bowl}, {town} are filled in.
const TAKE := {
	"walks": [
		"{name}. A {form} of {land}. It will not stay put. By day it walks between {ruin_a} and {ruin_b}, {dir} of here, about {dist} paces out.\n\nBring us the mark off the body: {coin} coin.",
		"{name} keeps moving. One day it is at {ruin_a}, the next at {ruin_b}. Look for it there, {dir} of here.\n\nThe mark is worth {coin} coin to us.",
		"A {form} of {land}, and it walks. {ruin_a}, then {ruin_b}, then back. Our herders call it {name}.\n\n{dir}, about {dist} paces. {coin} coin for the mark."],
	"night": [
		"{name}. A {form} of {land}. Nobody sees it by day. After dark it comes out, {dir} of here, {dist} paces out.\n\nGo at night. Bring us the mark: {coin} coin.",
		"{name} only walks at night. Sleep in the day if you mean to hunt it. It is {dir} of here, {dist} paces out.\n\n{coin} coin for the mark.",
		"We hear {name} at night, {dir} of here. In the morning there is nothing but tracks. A {form}, they say.\n\nGo after dark. {coin} coin."],
	"robber": [
		"{name}. A {form} of {land}. It took a cart on the road and sits on it still, {dir} of here, {dist} paces out.\n\nBring us the mark: {coin} coin. {owner}'s things were on that cart. {thing}, most of all.",
		"{name} robs the carts. The last one it took had {thing} on it, and {owner} wants it back. {dir} of here, {dist} paces out.\n\n{coin} coin for the mark."],
	"ninth": [
		"{name}. A {form}, but not like the others. It walks with the keeper the Mouth sent to {shore}, and it brings the forms against {bowl}.\n\nIt is {dir} of here, {dist} paces out. {coin} coin for the mark.",
		"{name} follows the cold lamp. Where it goes, the forms come up against {bowl}. Kill it, and the bowl has one less against it.\n\n{dir} of here, {dist} paces out. {coin} coin."],
}
const CLAIM := {
	"walks": [
		"So {name} has stopped walking. We will cut the name into the post by the gate.\n\nHere is the price: {coin} coin.",
		"The herders will be glad. {name} will not walk between the ruins again.\n\nHere is the price: {coin} coin."],
	"night": [
		"Killed in the dark. Good. The night watch can sleep.\n\nHere is the price: {coin} coin.",
		"So {name} is dead. We will leave the lamps lit tonight anyway. Old habit.\n\nHere is the price: {coin} coin."],
	"robber": [
		"So {name} is dead. {owner} comes out of the crowd and holds the mark a long time. 'And {thing}? Still on the cart? Then I will go for it.'\n\nHere is the price: {coin} coin.",
		"{name}, dead. {owner} will have {thing} back, and the carts can run again.\n\nHere is the price: {coin} coin."],
	"ninth": [
		"One of the Ninth's own, dead. {bowl} has one less against it.\n\nHere is the price: {coin} coin, and a fitting. {town} pays well for this one.",
		"{name} is dead. The lamp it followed is still out there. But it walks alone now.\n\nHere is the price: {coin} coin, and a fitting."],
}


func _fill(t: String, k: String, c: Dictionary) -> String:
	var me: Vector3 = w.player.global_position if w.player else Vector3.ZERO
	var pos: Vector3 = shown_at(c)
	var shore := str(WPlaces.SETTLEMENTS[k].get("shore", ""))
	var bd := WBowls.of(shore)
	var bowl := str(bd.get("name", "the bowl"))
	var subs := {"name": str(c.name), "form": form_name(str(c.form)), "land": land_name(str(c.land)).replace("The ", "the "),
		"dir": WPlaces.dir_word(Vector2(me.x, me.z), Vector2(pos.x, pos.z)), "dist": str(int(me.distance_to(pos))), "coin": str(int(c.coin)),
		"ruin_a": str(c.get("ruin_a", "one ruin")), "ruin_b": str(c.get("ruin_b", "another")), "thing": str(c.get("thing", "what was on it")),
		"owner": str(c.get("owner", "Someone")), "shore": str(bd.get("shore", "this shore")), "bowl": bowl.replace("The ", "the "),
		"town": str(WPlaces.SETTLEMENTS[k].name)}
	for key in subs:
		t = t.replace("{%s}" % key, str(subs[key]))
	# A line that starts with a lower-case word (a direction, "the") is set right
	var out := ""
	for para in t.split("\n\n"):
		out += ("\n\n" if out != "" else "") + (para.substr(0, 1).to_upper() + para.substr(1) if para != "" else para)
	return out


## For What Now: the nearest thing to do about a notice (a mark to bring in, one taken up to hunt, or a notice
## up in a town this pilgrim knows), as {kind, title, text, at}, or {}.
func goal(me: Vector3) -> Dictionary:
	var best := {}
	var bd := INF
	for k in towns:
		var c := cur(k)
		if c.is_empty():
			continue
		var tn: String = WPlaces.SETTLEMENTS[k].name
		var home: Vector3 = w.gpos(WPlaces.spos(k))
		var g := {}
		if w.inv.count(token_of(k, int(c.n))) > 0:
			g = {"kind": "near", "title": "The price on %s" % c.name, "text": "Bring the mark to %s: %d coin, and its folk's thanks." % [tn, int(c.coin)], "at": home}
		elif c.taken and not c.slain:
			var ww := way_word(c)
			g = {"kind": "near", "title": "Wanted: %s" % c.name, "text": "A %s of %s (danger %d), with others about it.%s %s pays %d coin for its mark." % [form_name(str(c.form)), land_name(str(c.land)).replace("The ", "the "), int(c.tier), (" It %s." % ww) if ww != "" else "", tn, int(c.coin)], "at": shown_at(c)}
		elif not c.taken and not c.slain and w.visited.has(k):
			g = {"kind": "near", "title": "A notice at %s" % tn, "text": "%s has put a price on %s: %d coin. Ask there." % [tn, c.name, int(c.coin)], "at": home}
		if g.is_empty():
			continue
		var d := (g.at as Vector3).distance_to(me)
		if d < bd:
			bd = d
			best = g
	return best


## For the compass and the map: [where, label] of each notice taken up, and of the town owed a mark carried.
func marks() -> Array:
	var out: Array = []
	for k in towns:
		var c := cur(k)
		if c.is_empty():
			continue
		if w.inv.count(token_of(k, int(c.n))) > 0:
			out.append([w.gpos(WPlaces.spos(k)), "Price: %s" % c.name])
		elif c.taken and not c.slain:
			out.append([shown_at(c), "Wanted: %s" % c.name])
	return out


## For the journal: the named ones hunted, or "".
func journal() -> String:
	var n := 0
	for k in towns:
		n += hunted(k).size()
	return "Named ones hunted:  %d" % n if n > 0 else ""
