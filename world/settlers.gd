class_name WSettlers
extends RefCounted
## Wanderers who settle at your fire. A base that is snug (a lit fire, walls, a roof, a light) and has a
## spare bed draws one at dawn, now and then, up to three a fire. Each keeps to a trade and leaves what it
## brings in the base's chest each dawn; the keeper feeds the fires instead. Let the fire die and they go.

const MAX_AT := 3
const GROUND := 40.0      ## a fire's ground, as Wasteland.BASE_SAFE
const SNUG := 4          ## the comfort a base needs before anyone will stay
const CHANCE := 0.5      ## of a wanderer coming, each dawn, to a base with room
const BANNER_DRAW := 0.3  ## more, with a Fellowship Banner up at the fire
const KEEPER_MEND := 0.1  ## of each piece's whole strength a fire-keeper mends at dawn, within the fire's ground
## Settler towns (0.50): a base grows in steps. A camp keeps three settlers; named, with a well and a cooking
## station and three already there, it is a hamlet and keeps six. (The village, ten, comes with the Watch-fire.)
## A town's needs (food, fuel, safety) are never upkeep: one short only halves what each settler brings at dawn.
const STEPS := [
	{"name": "camp", "cap": 3},
	{"name": "hamlet", "cap": 6, "settlers": 3, "named": true, "pieces": ["well", "cookpot"]},
	{"name": "village", "cap": 10, "settlers": 6, "named": true, "pieces": ["well", "cookpot", "watch_fire", "gate"], "ring": 12},
	# Past the village (0.53), a place grows by what is built in it (WBuildGrand): a grand village with a High Seat is a
	# hold; a marvellous hold in balance, crowned with a dome or a tower roof, is a palace.
	{"name": "hold", "cap": 14, "settlers": 10, "named": true, "pieces": ["well", "cookpot", "watch_fire", "gate", "high_seat"], "ring": 12, "grandeur": 200},
	{"name": "palace", "cap": 18, "settlers": 14, "named": true, "pieces": ["well", "cookpot", "watch_fire", "gate", "high_seat"], "any": ["dome", "spire"], "ring": 12, "grandeur": 400, "balanced": true},
]
## The edge pieces that make a village's wall ring (a gate is asked for apart)
const RING_KINDS := ["wall", "stonewall", "palisade", "barricade", "dome_barricade", "iron_fence", "half_wall", "window", "doorway", "archway", "battlement"]
## A guard (0.50): shoots at a raider within reach of the fire at night; pressed hard, is knocked down until dawn, never killed
const GUARD_REACH := 40.0
const GUARD_SHOT := 22.0     ## harm a shot
const GUARD_EVERY := 2.0     ## seconds between shots
const GUARD_GRIT := 100.0
const GUARD_PRESS := 6.0     ## a raider this near the fire wears a guard down
const TRADER_EVERY := 7      ## a trader's caravan comes in every this many dawns
const NAME_AT := 3       ## settlers before the place may be named
const NEED_FUEL := 12.0  ## hours of wood in the fires (or this much deadwood in the chests) a town wants
const JOBS := {
	"woodcutter": {"name": "woodcutter", "goods": {"wood": 8}, "line": "There's still good timber, if you know where to cut."},
	"salter": {"name": "salt-digger", "goods": {"salt": 12}, "line": "Salt keeps. Salt pays. I dig."},
	"scavenger": {"name": "scavenger", "goods": {"scrap": 4, "cloth": 2}, "line": "The old roads still give, a little at a time."},
	"hunter": {"name": "hunter", "goods": {"hide": 1, "raw_meat": 2}, "line": "Hide and meat. The beasts are thinner every year."},
	# A town's own trades (0.50): they come only to a place grown to their step
	"farmer": {"name": "farmer", "goods": {"grain": 4}, "step": 1, "line": "Give me a planter and a season, and nobody here goes hungry."},
	"guard": {"name": "guard", "goods": {}, "step": 2, "line": "I'll walk the wall at night. Whatever comes, it comes past me first."},
	"trader": {"name": "trader", "goods": {}, "step": 2, "line": "Every week my people bring a cart through. You'll want to see what's on it."},
	"keeper": {"name": "fire-keeper", "goods": {}, "line": "I'll keep the fire, and patch what the night knocks. Go on, I've got it."},
}
## What each trade teaches the fellowship when one of its kind settles (a recipe's "needs").
const TEACHES := {"woodcutter": "book_rigging", "salter": "book_salter", "scavenger": "book_gunwright", "hunter": "book_herbal", "keeper": "book_lamp"}
## What each asks for, now and then: [item, how many]. Leave it in the base's chest; at dawn it is taken
## and paid for.
const WANTS := {
	"woodcutter": [["cloth", 4], ["scrap", 3], ["meat", 3]],
	"salter": [["wood", 12], ["cloth", 3], ["bandage", 2]],
	"scavenger": [["oil", 2], ["meat", 4], ["shells", 20]],
	"hunter": [["salt", 20], ["rounds", 30], ["bandage", 2]],
	"keeper": [["wood", 20], ["oil", 2], ["tar", 3]],
	"farmer": [["bone", 4], ["salt", 10], ["tuber_seed", 3]],
	"guard": [["rounds", 40], ["bandage", 3], ["meat", 4]],
	"trader": [["cloth", 6], ["salt", 20], ["oil", 2]],
}
## A favour done (WQuests.FAVOURS): a fitting and a little coin, left in the chest.
const FAVOUR_PAY := [["fittings_fine", 1], ["coin", 3]]
const PAYS := [["fittings_fine", 1], ["coin", 4], ["tempered", 1], ["clockwork", 1], ["salve", 2]]
const NAMES := ["Oda", "Brann", "Mira", "Tobben", "Selk", "Ivo", "Hesse", "Rook", "Anwen", "Dagny", "Petr", "Ulla", "Corran", "Fenn", "Yrsa", "Malin"]

var w
var list: Array = []     ## {id, fire, job, name, seed}
var _next := 1
var _nodes := {}         ## id -> the figure walking about the base
var _tally: Array = []   ## (host) this dawn's lines for the Ledger Board, as they happen
var _guard := {}         ## (host) settler id -> {"grit", "t" (seconds to the next shot), "down"}


func _init(world) -> void:
	w = world


## Beds within a fire's ground.
func beds_at(fire: int) -> int:
	var fp: Vector3 = w.pieces[fire].pos
	var n := 0
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if WBuilder.acts(pc.kind) == "bedroll" and Vector2(pc.pos.x, pc.pos.z).distance_to(Vector2(fp.x, fp.z)) < GROUND:
			n += 1
	return n


func at_fire(fire: int) -> Array:
	return list.filter(func(s): return int(s.fire) == fire)


## The chests within a fire's ground.
func chests_at(fire: int) -> Array:
	var fp: Vector3 = w.pieces[fire].pos
	var out: Array = []
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if WBuilder.acts(pc.kind) == "chest" and Vector2(pc.pos.x, pc.pos.z).distance_to(Vector2(fp.x, fp.z)) < GROUND and w.containers.has("p%d" % pid):
			out.append("p%d" % pid)
	return out


## Room for one more at this fire: a bed spare beyond the pilgrim's own, and a snug enough place.
func room_at(fire: int) -> bool:
	if not w.pieces.has(fire) or w.pieces[fire].kind != "campfire" or not w.burning(fire):
		return false
	var n := at_fire(fire).size()
	return n < cap_at(fire) and beds_at(fire) - 1 > n and w.comfort(w.pieces[fire].pos) >= SNUG


# ------------------------------------------------------------------ settler towns (0.50)

## The place's name, given by the fellowship once settlers have come ("" until then).
func town_name(fire: int) -> String:
	return str(w.pieces[fire].get("name", "")) if w.pieces.has(fire) and w.pieces[fire].kind == "campfire" else ""


## What this fire's place has grown to: 0 a camp, 1 a hamlet, 2 a village, 3 a hold, 4 a palace.
func step_at(fire: int) -> int:
	var st := 0
	for i in range(1, STEPS.size()):
		if missing_for(fire, i).is_empty():
			st = i
		else:
			break
	return st


func cap_at(fire: int) -> int:
	return int(STEPS[step_at(fire)].cap) if w.pieces.has(fire) else MAX_AT


## What a place lacks to be the given step, in plain words (empty: it is).
func missing_for(fire: int, i: int) -> Array:
	var out: Array = []
	if not w.pieces.has(fire) or i >= STEPS.size():
		return ["more than can be built yet"]
	var sd: Dictionary = STEPS[i]
	var fp: Vector3 = w.pieces[fire].pos
	var n := at_fire(fire).size()
	if n < int(sd.get("settlers", 0)):
		out.append("%d settlers (it has %d)" % [int(sd.settlers), n])
	if bool(sd.get("named", false)) and town_name(fire) == "":
		out.append("a name")
	for k in sd.get("pieces", []):
		if not w.builder.near_kind(fp, k, GROUND):
			out.append({"well": "a well", "cookpot": "a cooking station", "watch_fire": "a Watch-fire", "gate": "a gate in its wall"}.get(k, "a " + str(Items.PIECES.get(k, {}).get("name", k)).to_lower()))
	if int(sd.get("ring", 0)) > 0:
		var walls := ring_at(fire)
		if walls < int(sd.ring):
			out.append("a wall about it (%d of %d lengths)" % [walls, int(sd.ring)])
	if sd.has("any") and not (sd.any as Array).any(func(k): return w.builder.near_kind(fp, k, GROUND)):
		out.append("a white dome or a tower roof")
	if sd.has("grandeur") or sd.has("balanced"):
		var g := WBuildGrand.grandeur(w, fire)
		if int(g.score) < int(sd.get("grandeur", 0)):
			out.append("to be %s (grandeur %d of %d)" % [WBuildGrand.word(int(sd.grandeur)), int(g.score), int(sd.grandeur)])
		if bool(sd.get("balanced", false)) and not bool(g.balanced):
			out.append("to stand in balance (%d in a hundred of it mirrored, of %d)" % [roundi(float(g.balance) * 100.0), roundi(WBuildGrand.BALANCE_AT * 100.0)])
	return out


## The lengths of wall, fence or palisade standing within a fire's ground (a village wants a ring of them).
func ring_at(fire: int) -> int:
	var fp: Vector3 = w.pieces[fire].pos
	var n := 0
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind in RING_KINDS and Vector2(pc.pos.x, pc.pos.z).distance_to(Vector2(fp.x, fp.z)) < GROUND:
			n += 1
	return n


# ------------------------------------------------------------------ a village's guards (0.50)

## (host, twice a second) At night each guard who is up shoots at the nearest raider within reach of the fire, and is
## worn down by raiders pressing on the fire; worn out, they are knocked down until dawn. Never killed.
func guard_tick(dt: float) -> void:
	if not Net.authority() or not w.night:
		return
	for s in list:
		if str(s.job) != "guard" or not w.pieces.has(int(s.fire)):
			continue
		var g: Dictionary = _guard.get(int(s.id), {"grit": GUARD_GRIT, "t": 0.0, "down": false})
		_guard[int(s.id)] = g
		if g.down:
			continue
		var fp: Vector3 = w.pieces[int(s.fire)].pos
		var best = null
		var bd := GUARD_REACH
		var pressed := 0
		for e in w.enemies:
			if not is_instance_valid(e) or not e.is_alive():
				continue
			var d: float = e.global_position.distance_to(fp)
			if d < GUARD_PRESS:
				pressed += 1
			if d < bd:
				bd = d
				best = e
		g.t = float(g.t) - dt
		if best != null and float(g.t) <= 0.0:
			g.t = GUARD_EVERY
			best.hurt(GUARD_SHOT, (best.global_position - fp).normalized())
			w.shared("_w_guard_shot", [fp + Vector3(0, 1.5, 0), best.global_position])
		if pressed > 0:
			g.grit = float(g.grit) - 8.0 * pressed * dt
			if float(g.grit) <= 0.0:
				g.down = true
				w.shared("_w_note", ["%s the guard is knocked down. They will be up again at dawn." % s.name])


func guard_down(id: int) -> bool:
	return bool(_guard.get(id, {}).get("down", false))


## What a town (a hamlet or more) is short of, now: some of "food", "fuel", "safety". A camp wants nothing.
func short_at(fire: int) -> Array:
	if step_at(fire) < 1:
		return []
	var out: Array = []
	var cids := chests_at(fire)
	var food := 0
	var wood := 0
	for cid in cids:
		for it in w.containers[cid]:
			if it == null:
				continue
			if str(Items.info(str(it[0])).get("kind", "")) == "food":
				food += int(it[1])
			elif str(it[0]) == "wood":
				wood += int(it[1])
	if food < at_fire(fire).size():
		out.append("food")
	var hours := 0.0
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind in ["campfire", "cookpot", "stove"] and pc.pos.distance_to(w.pieces[fire].pos) < GROUND:
			hours = maxf(hours, w.fuel_left(pid))
	if hours < NEED_FUEL and wood < 10 and not w.builder.near_kind(w.pieces[fire].pos, "far_hearth", GROUND):
		out.append("fuel")
	if not w.snug_fire(fire):
		out.append("safety")
	return out


## The words a settler says of what is short.
static func short_words(short: Array) -> String:
	var bits: Array = []
	for k in short:
		bits.append({"food": "food in the chests", "fuel": "wood for the fires", "safety": "walls and a roof about the fire"}.get(k, k))
	return " and ".join(bits)


## The host, each dawn: the settled go about their trades, and a wanderer may come.
func host_dawn(chance := CHANCE) -> void:
	if not Net.authority():
		return
	_tally = []
	for id in _guard.keys():
		if bool(_guard[id].get("down", false)):
			for s in list:
				if int(s.id) == int(id):
					_tally.append("%s the guard was knocked down in the night, and is up again." % s.name)
	_guard.clear()
	for s in list.duplicate():
		var fire := int(s.fire)
		if not w.pieces.has(fire) or not w.burning(fire):
			w.shared("_w_settler_gone", [int(s.id), "%s has gone. The fire was cold." % s.name])
			continue
		_work(s)
		_want_dawn(s)
		_favour_dawn(s)
	for pid in w.pieces.keys():
		# A banner within the fire's ground is seen from far off: a wanderer is likelier to come
		if room_at(pid) and randf() < (chance + BANNER_DRAW if w.builder.near_kind(w.pieces[pid].pos, "banner", GROUND) else chance):
			var stp := step_at(pid)
			var jobs: Array = JOBS.keys().filter(func(j): return int(JOBS[j].get("step", 0)) <= stp)
			var job: String = jobs[randi() % jobs.size()]
			var nm: String = NAMES[randi() % NAMES.size()]
			var wl: Array = WANTS[job]
			w.shared("_w_settler", [{"id": _next, "fire": pid, "job": job, "name": nm, "seed": randi(), "want": wl[randi() % wl.size()]}])
			_tally.append("%s, a %s, came to the fire to stay." % [nm, JOBS[job].name])
			if at_fire(pid).size() == NAME_AT and town_name(pid) == "":
				w.shared("_w_note", ["Your settlers ask what the place is called. Sit by the fire to give it a name."])
	# Each town: what it is now, and what it is short of
	for fire in w.pieces.keys():
		if town_name(fire) == "" or at_fire(fire).is_empty():
			continue
		var stn := step_at(fire)
		var ln := "%s, a %s: %d of %d settlers." % [town_name(fire), STEPS[stn].name, at_fire(fire).size(), cap_at(fire)]
		var short := short_at(fire)
		if not short.is_empty():
			ln += " Short of %s, so the settlers brought half." % short_words(short)
		_tally.append(ln)
	# What each still wants, last, so the board ends on what to bring
	for s in list:
		var want = s.get("want")
		if want is Array and want.size() >= 2:
			_tally.append("%s the %s still wants %d %s." % [s.name, JOBS[s.job].name, int(want[1]), Items.iname(str(want[0])).to_lower()])
	w.shared("_w_ledger", [w.day, _tally])


## A settler's want: if what they asked for is in the base's chests at dawn, they take it and pay,
## and ask for something else.
func _want_dawn(s: Dictionary) -> void:
	var want = s.get("want")
	if not want is Array or want.size() < 2:
		# One who came before settlers asked for things: give them something to ask for
		var wl0: Array = WANTS[s.job]
		w.shared("_w_settler_paid", [int(s.id), "", 0, wl0[randi() % wl0.size()]])
		return
	var cids := chests_at(int(s.fire))
	var id := str(want[0])
	var n := int(want[1])
	var have := 0
	for cid in cids:
		for it in w.containers[cid]:
			if it != null and it[0] == id:
				have += int(it[1])
	if have < n:
		return
	for cid in cids:
		var data: Array = w.containers[cid]
		for i in data.size():
			if n > 0 and data[i] != null and data[i][0] == id:
				var t := mini(n, int(data[i][1]))
				data[i][1] = int(data[i][1]) - t
				n -= t
				if int(data[i][1]) <= 0:
					data[i] = null
		w.shared("_w_cont", [cid, data])
	var pay: Array = PAYS[randi() % PAYS.size()]
	_put(cids, str(pay[0]), int(pay[1]))
	_tally.append("%s the %s took the %d %s they asked for, and left %d %s." % [s.name, JOBS[s.job].name, int(want[1]), Items.iname(id).to_lower(), int(pay[1]), Items.iname(str(pay[0])).to_lower()])
	var wl: Array = WANTS[s.job]
	var next: Array = wl[randi() % wl.size()]
	w.shared("_w_settler_paid", [int(s.id), str(pay[0]), int(pay[1]), next])


## A settler's favour, once a world for each trade: asked at its first dawn at the fire (flag favour_<job>); done when
## the thing is in the base's chest at a dawn (flag favour_done_<job>).
func _favour_dawn(s: Dictionary) -> void:
	var fav = s.get("favour")
	if fav is Array and fav.size() >= 2:
		var cids := chests_at(int(s.fire))
		if _take(cids, str(fav[0]), int(fav[1])):
			for p in FAVOUR_PAY:
				_put(cids, str(p[0]), int(p[1]))
			w.shared("_w_settler_favour", [int(s.id), "done"])
		return
	if w.flags.has("favour_" + str(s.job)) or not WQuests.FAVOURS.has(str(s.job)):
		return
	w.shared("_w_settler_favour", [int(s.id), "ask"])


## Everyone: a favour asked, or done.
func on_favour(id: int, what: String) -> Dictionary:
	for s in list:
		if int(s.id) != id:
			continue
		var fd: Dictionary = WQuests.FAVOURS.get(str(s.job), {})
		if fd.is_empty():
			return {}
		if what == "ask":
			s["favour"] = [str(fd.item), int(fd.n)]
			w.flags["favour_" + str(s.job)] = true
		else:
			s.erase("favour")
			w.flags["favour_done_" + str(s.job)] = true
		if _nodes.has(id) and is_instance_valid(_nodes[id]):
			_nodes[id].queue_free()
			_nodes.erase(id)
		_show(s)
		return s
	return {}


## Whether a settler of this trade has a favour asked and not yet done.
func favour_open(job: String) -> bool:
	return list.any(func(s): return str(s.job) == job and s.get("favour") is Array)


## A favour's ask, in words, with its places named.
func favour_text(s: Dictionary) -> String:
	if not s.get("favour") is Array:
		return ""
	var fd: Dictionary = WQuests.FAVOURS.get(str(s.job), {})
	var ask: String = str(fd.get("ask", ""))
	if w.heaps:
		ask = str(w.heaps.fill(ask))
	return WPlaces.words("%s the %s asks a favour: \"%s\" Leave it in your base's chest." % [s.name, JOBS[s.job].name, ask])


## (host) A favour's find in a chest just filled: the salt-digger's pick at the salt heap, a revolver frame in a
## caravan wreck. Once each.
func on_open(crate_id: String) -> void:
	if not w.containers.has(crate_id) or not w.crates.has(crate_id):
		return
	var item := ""
	if favour_open("salter") and w.heaps and crate_id == str(w.heaps.at.get("salt", "")) + "_0":
		item = "salter_pick"
	elif favour_open("scavenger") and str(w.crates[crate_id].table) == "caravan":
		item = "revolver_frame"
	if item == "" or w.flags.has("favour_found_" + item):
		return
	var bag := Inventory.new(14)
	bag.from_data(w.containers[crate_id])
	bag.add(item, 1)
	w.containers[crate_id] = bag.to_data()
	w.shared("_w_flag", ["favour_found_" + item])


## Takes n of a thing out of these chests, if they hold that many between them.
func _take(cids: Array, id: String, n: int) -> bool:
	var have := 0
	for cid in cids:
		for it in w.containers[cid]:
			if it != null and it[0] == id:
				have += int(it[1])
	if have < n:
		return false
	for cid in cids:
		var data: Array = w.containers[cid]
		for i in data.size():
			if n > 0 and data[i] != null and data[i][0] == id:
				var t := mini(n, int(data[i][1]))
				data[i][1] = int(data[i][1]) - t
				n -= t
				if int(data[i][1]) <= 0:
					data[i] = null
		w.shared("_w_cont", [cid, data])
	return true


## What this settler asks for now, in words, or "".
static func want_text(s: Dictionary) -> String:
	var want = s.get("want")
	if not want is Array or want.size() < 2:
		return ""
	return "%s the %s asks for %d %s. Leave it in your base's chest; it is taken and paid for at dawn." % [s.name, JOBS[s.job].name, int(want[1]), Items.iname(str(want[0])).to_lower()]


func _work(s: Dictionary) -> void:
	var fire := int(s.fire)
	if s.job == "keeper":
		var mended := 0
		for pid in w.pieces.keys():
			var pc: Dictionary = w.pieces[pid]
			if pc.kind in ["campfire", "cookpot", "stove"] and pc.pos.distance_to(w.pieces[fire].pos) < GROUND and w.fuel_left(pid) < 48.0:
				w._rq_fuel(pid, 2)
			# and mends a little of all the fire's ground, so a kept base heals itself after a raid (0.50)
			if w.pieces.has(pid) and Vector2(pc.pos.x, pc.pos.z).distance_to(Vector2(w.pieces[fire].pos.x, w.pieces[fire].pos.z)) < GROUND:
				if w.builder.mend_by(pid, KEEPER_MEND):
					mended += 1
		_tally.append("%s the fire-keeper fed the fires%s." % [s.name, (" and mended %d %s" % [mended, "piece" if mended == 1 else "pieces"]) if mended > 0 else ""])
		return
	var cids := chests_at(fire)
	if cids.is_empty():
		return
	if s.job == "guard":
		_tally.append("%s the guard kept watch on the wall." % s.name)
		return
	if s.job == "trader":
		if (int(w.day) + int(s.seed)) % TRADER_EVERY == 0:
			var rng := RandomNumberGenerator.new()
			rng.seed = int(s.seed) + int(w.day)
			var got := Items.roll("caravan", 4, rng)
			var bits0: Array = []
			for it in got:
				_put(cids, str(it[0]), int(it[1]))
				bits0.append("%d %s" % [int(it[1]), Items.iname(str(it[0])).to_lower()])
			_tally.append("%s the trader's caravan came in, and left %s in the chest." % [s.name, ", ".join(bits0)])
		else:
			_tally.append("%s the trader's caravan is %d %s off." % [s.name, TRADER_EVERY - (int(w.day) + int(s.seed)) % TRADER_EVERY, "dawn" if TRADER_EVERY - (int(w.day) + int(s.seed)) % TRADER_EVERY == 1 else "dawns"])
		return
	if s.job == "farmer":
		# Takes in what is ripe in the planters about the fire, and sows each again with the same seed
		var took := 0
		for pid in w.pieces.keys():
			var pc: Dictionary = w.pieces[pid]
			if pc.kind != "planter" or str(pc.crop) == "" or w.crop_left(pid) > 0.0 or pc.pos.distance_to(w.pieces[fire].pos) > GROUND:
				continue
			var info: Dictionary = Items.info(str(pc.crop))
			_put(cids, str(info.grows), int(info["yield"][1]))
			w.shared("_w_plant", [pid, str(pc.crop), w.world_hours()])
			took += 1
		if took > 0:
			_tally.append("%s the farmer took in %d %s and sowed again." % [s.name, took, "planter" if took == 1 else "planters"])
	var goods: Dictionary = JOBS[s.job].goods
	var bits: Array = []
	# A town short of something brings half for each want (never nothing): needs slow the gifts, and no one leaves
	var cut := pow(0.5, short_at(fire).size()) * WBuildGrand.gift_mult(w, fire)   # and a grand place's bring more (0.53)
	for id in goods:
		var n := maxi(1, int(floor(float(goods[id]) * cut)))
		_put(cids, id, n)
		bits.append("%d %s" % [n, Items.iname(id).to_lower()])
	_tally.append("%s the %s left %s in the chest." % [s.name, JOBS[s.job].name, " and ".join(bits)])


## Into the first chest with room.
func _put(cids: Array, id: String, n: int) -> void:
	var stack := Items.stack_of(id)
	for cid in cids:
		var data: Array = w.containers[cid]
		for i in data.size():
			if n <= 0:
				break
			if data[i] != null and data[i][0] == id and int(data[i][1]) < stack:
				var t := mini(n, stack - int(data[i][1]))
				data[i][1] = int(data[i][1]) + t
				n -= t
		for i in data.size():
			if n <= 0:
				break
			if data[i] == null:
				var t := mini(n, stack)
				data[i] = [id, t]
				n -= t
		w.shared("_w_cont", [cid, data])
		if n <= 0:
			return


## Everyone: one more at the fire.
func add(s: Dictionary) -> void:
	for o in list:
		if int(o.id) == int(s.id):
			return
	list.append(s)
	_next = maxi(_next, int(s.id) + 1)
	_show(s)


func remove(id: int) -> void:
	list = list.filter(func(s): return int(s.id) != id)
	if _nodes.has(id) and is_instance_valid(_nodes[id]):
		_nodes[id].queue_free()
	_nodes.erase(id)


func _show(s: Dictionary) -> void:
	if Net.dedicated or not w.pieces.has(int(s.fire)):
		return
	var fp: Vector3 = w.pieces[int(s.fire)].pos
	var f := WTownsfolk.new().setup(w, fp + Vector3(2.5, 0, 2.5), 7.0, int(s.seed))
	f.lines = ["I'm %s. I'm the %s here now." % [s.name, JOBS[s.job].name], JOBS[s.job].line]
	var want = s.get("want")
	if s.get("favour") is Array:
		f.lines.append(WPlaces.words(str(WQuests.FAVOURS[s.job].ask) if not w.heaps else str(w.heaps.fill(str(WQuests.FAVOURS[s.job].ask)))))
	if want is Array and want.size() >= 2:
		f.lines.append("If you've %d %s to spare, leave it in the chest. I'll make it worth your while." % [int(want[1]), Items.iname(str(want[0])).to_lower()])
	w.add_child(f)
	# On the base's floor, if the fire stands on one (a ray from a little above the fire's foot, under any roof)
	f.global_position = w.ground_below(Vector3(fp.x + 2.5, maxf(fp.y, w.terrain.height_at(fp.x + 2.5, fp.z + 2.5)) + 0.5, fp.z + 2.5))
	_nodes[int(s.id)] = f


func to_data() -> Array:
	return list


func from_data(d) -> void:
	for id in _nodes.keys():
		remove(id)
	list = []
	if not d is Array:
		return
	for s in d:
		if s is Dictionary and JOBS.has(str(s.get("job", ""))):
			var one := {"id": int(s.id), "fire": int(s.fire), "job": str(s.job), "name": str(s.name), "seed": int(s.get("seed", 0))}
			if s.get("want") is Array:
				one["want"] = (s.want as Array).duplicate()   # what they asked for is kept, and joiners see it too
			if s.get("favour") is Array:
				one["favour"] = (s.favour as Array).duplicate()   # a favour asked (absent in older saves: none yet)
			add(one)
