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

## Names, and what the waste calls them by the land they walk.
const FIRST := ["Orrin", "Sull", "Maddoc", "Vesk", "Grell", "Odda", "Harl", "Teg", "Brisk", "Mother Kell", "Old Ruck", "Fenn",
	"Yarrow", "Corse", "Dagna", "Holt", "Iska", "Morrow", "Pell", "Wace", "Gaunt", "Thole", "Ebb", "Sarra"]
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


## The town's nth notice, as this world draws it, or {} if its land has no spot for it.
func notice_for(k: String, n: int) -> Dictionary:
	var centre: Vector2 = WPlaces.spos(k)
	var land := land_of(k)
	var shore := str(WPlaces.SETTLEMENTS[k].get("shore", ""))
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:%s:%d:wanted" % [int(w.world_seed), k, n])
	var keep := n >= CAP   # one of the keeping's: further out, on harder ground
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
	return nt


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
		"text": "Cut from %s, wanted by %s. Bring it there, and the price is paid." % [c.name, WPlaces.SETTLEMENTS[k].name]}


# ------------------------------------------------------------------ the host: posting, rising, falling, paying

func host_tick(dt: float) -> void:
	if not Net.authority() or not w.ready_world:
		return
	_post_t -= dt
	if _post_t <= 0.0:
		_post_t = 5.0
		post_due()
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
		var pos: Vector3 = c.pos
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


func _tell(k: String, text: String) -> void:
	sync()
	if text != "":
		w.shared("_w_wanted_news", [text])


## (Host) the named one rises at its spot, a champion with its escort.
func rise(k: String) -> LesserSpeeb:
	var c := cur(k)
	if c.is_empty() or c.slain:
		return null
	var pos: Vector3 = c.pos
	pos.y = w.terrain.height_at(pos.x, pos.z) + 1.4
	var e: LesserSpeeb = w.spawn_at(str(c.form), pos)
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
	if c.is_empty() or int(c.n) != n or not c.slain:
		Net.call_peer(by, "_w_give", [[[token_of(k, n), 1]]])   # not this town's to pay: the mark goes back
		return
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
	if Net.dedicated:
		return
	w._honour_check(k, before)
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
			out.append(["Wanted: %s, a %s (danger %d), %d m %s (%d coin)" % [c.name, form_name(str(c.form)), int(c.tier),
				int(me.distance_to(pos)), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(pos.x, pos.z)), int(c.coin)], "notice"])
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
	if c.slain and w.inv.count(token_of(k, int(c.n))) > 0:
		out.append(["I bring the mark of %s." % c.name, say_claim.bind(k, int(c.n))])
	elif not c.taken and not c.slain:
		out.append(["The notice on %s. I will hunt them." % c.name, say_take.bind(k, int(c.n))])
	return out


func say_claim(k: String, n: int) -> String:
	var c := cur(k)
	if c.is_empty() or int(c.n) != n or w.inv.take(token_of(k, n), 1) < 1:
		return ""
	w.shared("_rq_wanted_claim", [Net.me(), k, n])
	return "So %s is dead. We will cut the name into the post by the gate, under the others.\n\nHere is the price, as it was written: %d coin. Nobody will say %s did not pay." % [c.name, int(c.coin), WPlaces.SETTLEMENTS[k].name]


func say_take(k: String, n: int) -> String:
	var c := cur(k)
	if c.is_empty() or int(c.n) != n:
		return ""
	w.shared("_rq_wanted_take", [Net.me(), k, n])
	var me: Vector3 = w.player.global_position
	var pos: Vector3 = c.pos
	return "%s. A %s of %s, bigger than the rest and meaner. Seen %s of here, %d paces out, with others about it.\n\nBring us the mark off the body and the price is yours: %d coin. Do not bring us the body." % [
		c.name, form_name(str(c.form)), land_name(str(c.land)).replace("The ", "the "), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(pos.x, pos.z)), int(me.distance_to(pos)), int(c.coin)]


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
		if c.slain and w.inv.count(token_of(k, int(c.n))) > 0:
			g = {"kind": "near", "title": "The price on %s" % c.name, "text": "Bring the mark to %s: %d coin, and its folk's thanks." % [tn, int(c.coin)], "at": home}
		elif c.taken and not c.slain:
			g = {"kind": "near", "title": "Wanted: %s" % c.name, "text": "A %s of %s (danger %d), with others about it. %s pays %d coin for its mark." % [form_name(str(c.form)), land_name(str(c.land)).replace("The ", "the "), int(c.tier), tn, int(c.coin)], "at": c.pos}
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
		if c.slain and w.inv.count(token_of(k, int(c.n))) > 0:
			out.append([w.gpos(WPlaces.spos(k)), "Price: %s" % c.name])
		elif c.taken and not c.slain:
			out.append([c.pos, "Wanted: %s" % c.name])
	return out


## For the journal: the named ones hunted, or "".
func journal() -> String:
	var n := 0
	for k in towns:
		n += hunted(k).size()
	return "Named ones hunted:  %d" % n if n > 0 else ""
