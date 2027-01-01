class_name WCityCrowd
extends Node3D
## Saint Hesk's Crossing's crowd (overhaul Phase 2, "Folk in three tiers"; bible: Day books, Saint Hesk's
## Crossing, "The drawn roll" and "The city by the hour"). The terrace houses each draw a household from the
## seed and the house's place, and those of them out of doors make the city's crowd: 120 to 180 in view by day,
## fewer in the evening, a handful at night. Each has a trade's day (WDayBook) worked out from the clock, so
## every machine sees the same city without being told and nothing goes into the save.
##
## Three tiers, by how far a pilgrim is:
##   near (under 40 m)  a full townsperson (WTownsfolk): the figure, its acts, voice, talk and smokes
##   middle (to 150 m)  the same body baked into one mesh (Figure.baked), its limbs swung by a shader
##                      (scripts/folk_far.gdshader), walking where its day puts it: one draw, no node work
##   far                no body: where they are is worked out from the clock when someone comes near
## A person keeps their look, voice and smokes between the tiers, and the near figure starts where the middle
## one stood, so nobody jumps as you walk up to them.

const NEAR := 40.0        ## within this a person is a full townsperson
const NEAR_OUT := 48.0    ## and beyond this goes back to the crowd (a little further, so no one flickers)
const MID := 150.0        ## the crowd is drawn out to this
const WAKE := 320.0       ## beyond this from the city's middle the whole crowd sleeps, unseen
const MAX_NEAR := 36      ## at most this many full townspeople at once (the nearest)
const ROLL := 190         ## the out-of-doors people of the drawn roll
const PROMOTE_PER_FRAME := 1   ## (one: a whole townsperson is a few ms to make, and two in a frame showed as a stutter)
const BAKE_PER_FRAME := 2
const REPLAN_PER_FRAME := 8   ## at most this many look at their day in one frame (an hour's turn sent the whole
                              ## roll to find their way at once); the rest a frame or two later

## The terraces' rows (WCity.ROWS, in order) as the bible names them, and the trades drawn in each, by weight
## (bible: The drawn roll, "Who lives in a house, by row").
const ROW_NAMES := ["Guild row", "shop row", "craft row", "carters' row", "wall lane"]
const ROW_TRADES := [
	[["clerk", 4], ["servant", 3], ["kin", 2], ["cook", 1]],
	[["stallkeeper", 3], ["shopkeeper", 3], ["baker", 2], ["child", 2]],
	[["gunhand", 3], ["cooper", 2], ["tailor", 2], ["cobbler", 1], ["smithhand", 1], ["child", 2]],
	[["porter", 4], ["carter", 3], ["caravanhand", 2], ["washer", 2], ["child", 2]],
	[["labourer", 4], ["pithand", 3], ["washer", 2], ["newcomer", 1], ["child", 2]],
]
## Each drawn trade's day: the first of these that WDayBook.TRADES knows (the day books add trades as they come).
const BOOK_OF := {
	"clerk": ["clerk", "buyer"], "servant": ["servant", "water"], "kin": ["buyer"], "cook": ["cook", "water"],
	"stallkeeper": ["shopkeeper", "buyer"], "shopkeeper": ["shopkeeper", "sweeper"], "baker": ["baker", "water"],
	"child": ["child"], "gunhand": ["gunwright", "buyer"], "cooper": ["crafter", "sweeper"], "tailor": ["crafter", "buyer"],
	"cobbler": ["crafter", "sweeper"], "smithhand": ["gunwright", "buyer"], "porter": ["porter", "carter", "water"],
	"carter": ["carter", "water"], "caravanhand": ["carter", "drinker"], "washer": ["washer", "water"],
	"labourer": ["labourer", "digger", "sweeper"], "pithand": ["pithand", "drinker"], "newcomer": ["beggar", "drinker"],
	"elder": ["elder"],
}

## What the arms do at each act, seen from afar (folk_far.gdshader's `arm`): the near arm's rest, the far arm's,
## how far they move and how fast, after WDayBook.arms.
const ARM := {"tend": [-0.5, -0.5, 0.08, 0.9], "serve": [-0.65, -0.85, 0.18, 3.2], "stir": [-0.5, -0.95, 0.15, 2.6],
	"hammer": [-0.85, -1.5, 0.9, 5.7], "sweep": [-0.55, -0.7, 0.35, 2.2], "draw": [-1.4, -1.4, 0.55, 2.4],
	"scrub": [-0.95, -0.95, 0.18, 4.0], "dig": [-1.5, -1.5, 1.0, 3.9], "carry": [-1.15, -1.15, 0.0, 1.0],
	"warm": [-1.2, -1.2, 0.06, 0.7], "browse": [-0.1, -0.6, 0.45, 0.6], "drink": [-0.05, -1.2, 0.6, 0.45],
	"watch": [0.35, 0.35, 0.0, 1.0], "pray": [-1.0, -1.0, 0.0, 1.0], "talk": [0.0, 0.0, 0.06, 0.8]}

var w
var city
var k := ""
var c := Vector3.ZERO
var roll: Array = []        ## the drawn roll: one Dictionary a person (see _draw_roll)
var near_n := 0             ## full townspeople drawn from the roll now
var mid_n := 0              ## the roll drawn from afar now
var baked_n := 0
var written_n := 0          ## how many of the roll are the city's written residents (WResidents)
var asleep := true
var cost_us := 0            ## (testing aid) what the last tick took
var _frame := 0
var _last_now := -INF
var _promoted := 0
var _baked_now := 0
static var _far_mat: ShaderMaterial


func setup(world, the_city) -> WCityCrowd:
	w = world
	city = the_city
	k = city.k
	c = city.c
	name = "Crowd"
	_draw_roll()
	return self


## The crowd's bodies baked while the world is raised (the loader calls this between its steps until it says it
## is done): each was ~2 ms to bake, two a frame on first coming into the city, which was the towns bench's worst
## few seconds on arriving in Saint Hesk's (0.53). Baked ones are kept (Figure.baked), so _show only finds them.
var _baked_ahead := 0

func bake_ahead(budget_us: int) -> bool:
	var t0 := Time.get_ticks_usec()
	while _baked_ahead < roll.size():
		var p: Dictionary = roll[_baked_ahead]
		_baked_ahead += 1
		Figure.baked(_look_of(p))
		if Time.get_ticks_usec() - t0 > budget_us:
			break
	return _baked_ahead >= roll.size()


func _look_of(p: Dictionary) -> Dictionary:
	var look := Figure.townsman(str(p.who).hash(), k)
	look.merge(p.look_fix, true)
	return look


static func far_material() -> ShaderMaterial:
	if _far_mat == null:
		_far_mat = ShaderMaterial.new()
		_far_mat.shader = preload("res://scripts/folk_far.gdshader")
	return _far_mat


# ------------------------------------------------------------------ the drawn roll

## Every other house draws a household; about one in eight is dark (away with a caravan, gone, or dead). Of
## each household one or two are out of doors about their trade, until the roll is full. The same houses and
## the same people on every machine: all of it from the city's key.
func _draw_roll() -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k) + 4242
	var plots: Array = city.plots.duplicate()
	# (shuffled the same way everywhere, so the crowd is spread over the whole city, not one row of it)
	for i in range(plots.size() - 1, 0, -1):
		var j := rr.randi_range(0, i)
		var t = plots[i]
		plots[i] = plots[j]
		plots[j] = t
	var n := 0
	# First the written residents (bible: the city's 121 written people; WResidents), each in a house of the row
	# their trade belongs to; the drawn households fill the rest of the roll
	var by_row := [[], [], [], [], []]
	for b in plots:
		by_row[clampi(int(b.row), 0, 4)].append(b)
	var used := {}
	for r in WResidents.for_town(k):
		var row := resident_row(r)
		var houses: Array = by_row[row]
		if houses.is_empty():
			continue
		var b: Dictionary = houses[posmod(str(r.id).hash(), houses.size())]
		used[b] = true
		roll.append(_person(n, b, row, rr, r))
		n += 1
	written_n = n
	for hi in plots.size():
		if roll.size() >= ROLL:
			break
		if hi % 2 == 1 or rr.randf() < 0.125 or used.has(plots[hi]):
			continue   # (every other house; and a dark one; and none a written household already lives in)
		var b: Dictionary = plots[hi]
		var row := clampi(int(b.row), 0, ROW_TRADES.size() - 1)
		var o := rr.randf()
		var out := 1 if o < 0.35 else (2 if o < 0.9 else 3)
		for m in out:
			if roll.size() >= ROLL:
				break
			roll.append(_person(n, b, row, rr))
			n += 1


func _person(n: int, b: Dictionary, row: int, rr: RandomNumberGenerator, r := {}) -> Dictionary:
	var trade := "" if not r.is_empty() else _pick_trade(row, rr)
	if r.is_empty() and trade != "child" and rr.randf() < 0.1:
		trade = "elder"
	var seed := hash(k) + 20000 + n * 131
	var who := "folk%d" % seed
	var book := ""
	var look_fix := {}
	if not r.is_empty():
		who = str(r.id)
		trade = "child" if bool(r.get("child", false)) else str(r.get("trade", ""))
		var tr: Array = WResidents.trade_of(r)
		# (the city's inn, stalls and forge are kept by its keepers: a written innkeeper, seller or smith keeps
		# the day a resident does whose post is taken)
		book = str(WDayBook.NO_POST.get(tr[1], tr[0])) if tr[1] != "" else str(tr[0])
		if not WDayBook.TRADES.has(book):
			book = "buyer"
		var dummy := WTownsfolk.new()
		WResidents.dress(dummy, r)
		look_fix = dummy.look_fix
		dummy.free()
	# Their front door, a step out from the house's front, on the street
	var fwd := Vector2(sin(float(b.yaw)), cos(float(b.yaw)))
	var door2: Vector2 = b.get("door2", (b.c as Vector2) + fwd * (float(b.dp) * 0.5 + 0.6))   # (at the door the house has: WCity._shell)
	var door := _at(door2)
	var ring: float = [WCity.RINGS[0], WCity.RINGS[0], WCity.RINGS[1], WCity.RINGS[1], WCity.LANE][row]
	var pr := RandomNumberGenerator.new()
	pr.seed = seed
	# Their own hours out of doors, as the drawn folk have; those whose trade is the night's keep its hours
	var night_trade := book in ["nightwatch", "nightcraft", "drinker"]
	return {"out": Vector2(-1, -1) if night_trade else out_hours(trade, pr), "res": r, "look_fix": look_fix,
		"i": n, "seed": seed, "who": who, "row": row, "trade": trade, "book": _book_for(trade) if book == "" else book,
		"size": 0.72 if trade == "child" else 1.0, "speed": pr.randf_range(1.0, 1.6) * (1.15 if trade == "child" else 1.0),
		"ring": ring, "home_a": atan2(door2.y, door2.x), "slack": (WCity.LANE_HALF - 0.8) if row == 4 else (WCity.RING_HALF - 1.0),
		"house": {"stand": door, "face": float(b.yaw) + PI}, "phase": pr.randf() * TAU, "seg": pr.randf_range(30.0, 45.0),
		"mi": null, "node": null, "state": "", "place": "", "act": "", "spot": {}, "path": PackedVector3Array(),
		"lens": PackedFloat32Array(), "t0": 0.0, "check": pr.randf() * 2.0, "off_a": 0.0, "off_l": 0.0,
		"mem": {}, "d": INF, "pos": door, "yaw": 0.0, "moving": false, "pose": Vector4(-1, -1, -1, -1),
		"ends": Vector4.ZERO, "ends_k": -999999999, "ends_night": false, "sep": Vector3.ZERO, "put": Vector4.INF}


## The terrace row a written resident's household lives in, by their trade (bible: Day books, Saint Hesk's
## Crossing, "Quarters and squares"): the Guild row for its clerks and factors, the shop row for those who sell,
## the craft row for the makers, the carters' row for those who carry, the wall lane for the poorest.
const ROW_WORDS := [
	[0, ["guild", "factor", "clerk", "steward", "loans", "scales", "copyist", "archive", "bookbinder", "apothecary"]],
	[1, ["seller", "merchant", "hawker", "shop", "baker", "inn", "pot-boy", "niece", "serves", "cook", "singer"]],
	[2, ["gunwright", "smith", "maker", "dyer", "tailor", "seamstress", "cooper", "cobbler", "armour", "butcher", "surgeon"]],
	[3, ["porter", "carter", "caravan", "washer", "ostler", "rider", "cats", "warden", "toll"]],
	[4, ["beggar", "pit", "labourer", "cast-out", "night-soil", "newly", "bookmaker"]],
]


static func resident_row(r: Dictionary) -> int:
	var t := str(r.get("trade", ""))
	for rw in ROW_WORDS:
		for word in rw[1]:
			if t.contains(word):
				return rw[0]
	return posmod(str(r.get("id", "")).hash(), 5)


func _pick_trade(row: int, rr: RandomNumberGenerator) -> String:
	var ts: Array = ROW_TRADES[row]
	var tot := 0
	for t in ts:
		tot += int(t[1])
	var r := rr.randi_range(0, tot - 1)
	for t in ts:
		r -= int(t[1])
		if r < 0:
			return str(t[0])
	return str(ts[0][0])


static func _book_for(trade: String) -> String:
	for b in BOOK_OF.get(trade, ["buyer"]):
		if WDayBook.TRADES.has(b):
			return b
	return "buyer"


## A point off the city's middle, on the ground.
func _at(p: Vector2) -> Vector3:
	return Vector3(c.x + p.x, w.terrain.height_at(c.x + p.x, c.z + p.y), c.z + p.y)


# ------------------------------------------------------------------ the clock

## Seconds of the world's time, from its day and hour (DAY_SECONDS to a day): the same on every machine.
func _now() -> float:
	return (float(int(w.get("day")) - 1) * 24.0 + float(w.clock)) * Wasteland.DAY_SECONDS / 24.0


## Where a trade is at hour h, doing what, and since when: [place, act, start hour (may be before 0)]. As
## WDayBook.block, which it follows, with the hour the block began so a walk there can be timed; and home
## outside their own hours (out_hours).
func _block(p: Dictionary, h: float, kind: String) -> Array:
	var out := block_of(w, str(p.book), h, kind, p.out, str(p.who))
	return out


## The hours a drawn person is out of doors at all, [up, in] (in may pass midnight, as 24.5): the city by the
## hour (bible: Day books, Saint Hesk's Crossing): a few up before first light, most by eight, the streets
## emptying from dusk to ten, and only the late ones (the pit-hands, the drinkers) out past it.
static func out_hours(trade: String, rr: RandomNumberGenerator) -> Vector2:
	var u := rr.randf()
	var up := rr.randf_range(4.5, 6.0) if u < 0.15 else (rr.randf_range(6.0, 7.0) if u < 0.55 else rr.randf_range(7.0, 8.5))
	var late := trade in ["pithand", "caravanhand", "newcomer", "labourer"]
	var v := rr.randf()
	var down: float
	if trade == "child":
		down = rr.randf_range(18.0, 19.5)
	elif v < (0.1 if late else 0.25):
		down = rr.randf_range(18.5, 19.5)
	elif v < (0.35 if late else 0.6):
		down = rr.randf_range(19.5, 20.5)
	elif v < (0.65 if late else 0.88):
		down = rr.randf_range(20.5, 22.0)
	else:
		down = rr.randf_range(22.0, 25.0)
	return Vector2(up, down)


const HEARTH_ONE_IN := 6   ## of the drawn crowd whose trade's day has them at the fire, one in this many goes

## A drawn person's block at hour h: their trade's (WDayBook.block), or home outside their hours. [place, act,
## the hour it began]. The same for the crowd far off and the full figure near (WTownsfolk.hours).
static func block_of(w, book: String, h: float, kind: String, hours: Vector2, who := "") -> Array:
	var up := hours.x
	var down := hours.y
	var own := up >= 0.0   # (the written residents keep their trade's own hours: (-1, -1))
	var in_day := not own or (h >= up and h < down)
	var past := own and down > 24.0 and h < down - 24.0
	if not in_day and not past:
		return ["home", "", down - 24.0 if h < up else down]
	var out: Array = w.day_book.block(book, h, kind)
	if own and out[0] == "fire" and posmod(hash(who + "hearth"), HEARTH_ONE_IN) != 0:
		# (0.53 playtest) The village trades' days send nearly everyone to the fire at noon and at dusk, and the city's
		# one hearth, in the inner ward's market, drew the whole crowd into a ring. A city is not a village: a few
		# stand at the hearth, the rest keep to the streets.
		out = ["about", ""]
	var day: Array = WDayBook.TRADES.get(book, [])
	var best_h := -INF
	var last_h := -INF
	for b in day:
		var bh: float = w.day_book.hour_of(b[0])
		if bh <= h and bh > best_h:
			best_h = bh
		last_h = maxf(last_h, bh)
	if best_h == -INF:
		best_h = last_h - 24.0 if last_h > -INF else h   # still the night before's last block
	# (they came out at their own hour, not their trade's)
	var since := (up if in_day else up - 24.0) if own else -INF
	out.append(maxf(best_h, since))
	return out


# ------------------------------------------------------------------ each frame

func tick(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_frame += 1
	_promoted = 0
	_baked_now = 0
	var pp: Vector3 = w.player.global_position
	if Vector2(pp.x - c.x, pp.z - c.z).length() > WAKE:
		if not asleep:
			_sleep()
		return
	asleep = false
	var now := _now()
	if absf(now - _last_now) > 30.0:
		# The clock jumped (a night's rest, a wait): everyone is simply where the hour has them, no walk there
		for p in roll:
			p.state = ""
	_last_now = now
	var h := float(w.clock)
	var kind: String = str(w.weather.kind) if w.get("weather") else "clear"
	var night := bool(w.get("night"))
	near_n = 0
	mid_n = 0
	var pf := WPerf.on
	var plans := 0
	var us_plan := 0
	var us_move := 0
	var us_show := 0
	var lost: WWounded.Raid = w.towns.hurt if w.get("towns") else null
	if lost != null and lost.missing.is_empty():
		lost = null
	for p in roll:
		if lost != null and lost.is_missing(k, p.who):
			# (hurt at the gate tonight, or dead of it: not about the city)
			if p.node == null and p.mi != null:
				(p.mi as Node3D).visible = false
			if p.node == null:
				continue
		var d := (p.pos as Vector3).distance_to(pp)
		p.d = d
		# Their day: looked at every two seconds or so (each at their own moment, so not all in one frame)
		p.check = float(p.check) - delta
		if (float(p.check) <= 0.0 and plans < REPLAN_PER_FRAME) or p.state == "":
			p.check = 2.0
			plans += 1
			var tr := Time.get_ticks_usec() if pf else 0
			_replan(p, now, h, kind)
			if pf:
				us_plan += Time.get_ticks_usec() - tr
		var node = p.node
		if node != null and not is_instance_valid(node):
			p.node = null
			node = null
		if node != null:
			if d > NEAR_OUT:
				_demote(p)
			else:
				p.pos = (node as Node3D).global_position
				near_n += 1
				continue
		if p.state == "hidden":
			if p.mi != null:
				(p.mi as Node3D).visible = false
			continue
		# Far off the middle ones move only every other frame
		var tm := Time.get_ticks_usec() if pf else 0
		if d < 90.0 or (_frame + int(p.i)) % 2 == 0:
			_move(p, now, night, delta)
		if pf:
			us_move += Time.get_ticks_usec() - tm
		if d < NEAR and _promoted < PROMOTE_PER_FRAME and near_n < MAX_NEAR:
			var tp := Time.get_ticks_usec()
			_promote(p)
			if pf:
				WPerf.took_over("crowd.promote", tp, 4.0)
			if p.node != null:
				near_n += 1
				continue
		tm = Time.get_ticks_usec() if pf else 0
		_show(p, d < MID)
		if pf:
			us_show += Time.get_ticks_usec() - tm
	var ta := Time.get_ticks_usec() if pf else 0
	if _frame % 2 == 0:
		_apart()
	if pf:
		# (the crowd's frame in its parts, for the bench)
		WPerf.add("crowd.plan", us_plan)
		WPerf.add("crowd.move", us_move)
		WPerf.add("crowd.show", us_show)
		WPerf.add("crowd.apart", Time.get_ticks_usec() - ta)
	cost_us = Time.get_ticks_usec() - t0
	if WPerf.on:
		WPerf.took_over("crowd", t0, 99.0)


## Nobody about the city: every body put away (they keep their days; they are where the clock says when you
## come back).
func _sleep() -> void:
	asleep = true
	for p in roll:
		if p.node != null:
			_demote(p)
		if p.mi != null:
			(p.mi as Node3D).visible = false
	near_n = 0
	mid_n = 0


## Where their day has them now, and the way there from where the last block had them.
func _replan(p: Dictionary, now: float, h: float, kind: String) -> void:
	var b := _block(p, h, kind)
	var place: String = b[0]
	if place == p.place and p.state != "":
		return
	var first: bool = p.state == ""
	p.place = place
	p.act = b[1]
	var start_h: float = b[2]
	var t_start := now - (h - start_h) * Wasteland.DAY_SECONDS / 24.0
	var spot := _spot(p, place)
	p.spot = spot
	if spot.is_empty():
		p.path = PackedVector3Array()
		if not first and p.state in ["at", "hidden"] and p.node == null:
			if p.state == "hidden" and w.get("doors"):
				w.doors.pass_near(p.pos)   # (out of their door)
			# Out of the door or off the square, back to their own street, and about it from there
			var onto: Vector3 = _about_pos(p, now + 30.0, bool(w.get("night")))[0]
			p.path = _route(p.pos, onto)
			p.lens = _lens(p.path)
			p.t0 = now
			p.state = "walk"
			return
		p.state = "about"
		return
	# Walked from where they were (the last block's place, or the street) to the new one
	var from: Vector3 = p.pos
	if first:
		var prev: Array = _block(p, fposmod(start_h - 0.02, 24.0), kind)
		var ps := _spot(p, prev[0])
		from = _about_pos(p, t_start, false)[0] if ps.is_empty() else _target(ps)
	if not first and p.state == "hidden" and w.get("doors"):
		w.doors.pass_near(p.pos)   # (out of their door, or the inn's)
	p.path = _route(from, _target(spot))
	p.lens = _lens(p.path)
	p.t0 = t_start if first else now
	p.state = "walk"


func _spot(p: Dictionary, place: String) -> Dictionary:
	if place == "about":
		return {}
	return WTownsfolk.spot_of(w, k, str(p.who), place, p.pos, {}, c, p.house, c)


## Where on the way they stop: the door, for a place indoors (they go in there), else where they stand.
func _target(spot: Dictionary) -> Vector3:
	if spot.get("home", false):
		return spot.stand
	var way: Array = spot.get("way", [])
	if not way.is_empty():
		return way[0]
	return spot.stand


## The city's ways: the ring streets and the lane, joined by the streets from the citadel's four gates, and the
## squares that open off them. From a to b: out to the nearest street, round it to the gate street nearest the
## way, along that to the street b lies on, round to b, and in. Never through a house.
func _route(a: Vector3, b: Vector3) -> PackedVector3Array:
	var pa := Vector2(a.x - c.x, a.z - c.z)
	var pb := Vector2(b.x - c.x, b.z - c.z)
	var ra := pa.length()
	var rb := pb.length()
	var aa := atan2(pa.y, pa.x)
	var ab := atan2(pb.y, pb.x)
	var out: Array = [pa]
	var r1 := _street_r(ra)
	var r2 := _street_r(rb)
	if pa.distance_to(pb) < 12.0:
		out.append(pb)
		return _round(_world(out))
	if r1 == r2 and r1 > 0.0:
		out.append(Vector2(cos(aa), sin(aa)) * r1)
		_arc(out, r1, aa, ab)
	else:
		# Round to the gate street nearest the way, and along it
		var best := 0.0
		var bd := INF
		for q in 4:
			var ax := q * PI * 0.5
			var dd := absf(angle_difference(aa, ax)) * maxf(r1, 1.0) + absf(angle_difference(ax, ab)) * maxf(r2, 1.0)
			if dd < bd:
				bd = dd
				best = ax
		if r1 > 0.0:
			out.append(Vector2(cos(aa), sin(aa)) * r1)
			_arc(out, r1, aa, best)
		else:
			out.append(Vector2(cos(best), sin(best)) * 6.0)
		var rr2 := r2 if r2 > 0.0 else 6.0
		out.append(Vector2(cos(best), sin(best)) * rr2)
		if r2 > 0.0:
			_arc(out, r2, best, ab)
	out.append(pb)
	return _round(_world(out))


## A way round what stands across it, where the city's walk grid knows the ground (WWalkGrid): a stall, a cart,
## a well in a square, the inner ward's market about the hearth. Elsewhere the streets themselves are the way.
func _round(path: PackedVector3Array) -> PackedVector3Array:
	if not WPlaces.SETTLEMENTS.has(k) or path.size() < 2:
		return path
	var g := WWalkGrid.of(w, k)
	var out := PackedVector3Array([path[0]])
	for i in range(1, path.size()):
		var a := out[out.size() - 1]
		var b := path[i]
		if WWalkGrid.known(g, a) and WWalkGrid.known(g, b) and not WWalkGrid.line_open(g, a, b):
			for q in WWalkGrid.way(g, a, b):
				out.append(q)
			if out[out.size() - 1] != b:
				out.append(b)
		else:
			out.append(b)
	return out


## The street a point (that far from the middle) is on or opens onto: a ring street, the lane, or 0 for the
## citadel within its wall.
static func _street_r(r: float) -> float:
	if r < WCity.CITADEL + 2.0:
		return 0.0
	var best := 0.0
	var bd := INF
	for s in [WCity.RINGS[0], WCity.RINGS[1], WCity.LANE]:
		if absf(r - float(s)) < bd:
			bd = absf(r - float(s))
			best = s
	return best


static func _arc(out: Array, r: float, from_a: float, to_a: float) -> void:
	var da := angle_difference(from_a, to_a)
	var n := maxi(1, int(absf(da) * r / 4.0))
	for i in range(1, n + 1):
		var a := from_a + da * float(i) / float(n)
		out.append(Vector2(cos(a), sin(a)) * r)


func _world(pts: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in pts:
		out.append(_at(q))
	return out


static func _lens(path: PackedVector3Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var s := 0.0
	out.append(0.0)
	for i in range(1, path.size()):
		s += path[i].distance_to(path[i - 1])
		out.append(s)
	return out


## Walking about their own street, as the folk do: a few houses this way or that, a stop, and on again (fewer
## after dark), worked out from the clock alone. [where, facing, walking]
func _about_pos(p: Dictionary, now: float, night: bool) -> Array:
	var seg: float = p.seg
	var u := (now + float(p.phase) * 10.0) / seg
	var kk := floori(u)
	var f := u - kk
	var r: float = p.ring
	# (0.53) The step's two ends are the same all through it: worked out once a step (four hashes of a new array
	# each, for most of the crowd every frame), not every frame
	var ends: Vector4 = p.ends
	if int(p.ends_k) != kk or bool(p.ends_night) != night:
		var span := (6.0 if night else 15.0) / r
		ends = Vector4(float(p.home_a) + _wob(p, kk - 1) * span, float(p.home_a) + _wob(p, kk) * span,
			_wob(p, kk * 7 + 3 - 7) * float(p.slack), _wob(p, kk * 7 + 3) * float(p.slack))
		p.ends = ends
		p.ends_k = kk
		p.ends_night = night
	var a0 := ends.x
	var a1 := ends.y
	var l0 := ends.z
	var l1 := ends.w
	var dist := absf(a1 - a0) * r + absf(l1 - l0)
	var go := minf(0.85, dist / float(p.speed) / seg)
	var t := clampf(f / maxf(go, 0.001), 0.0, 1.0)
	var a := lerpf(a0, a1, t) + float(p.off_a)
	var lat := lerpf(l0, l1, t) + float(p.off_l)
	var at := _at(Vector2(cos(a), sin(a)) * (r + lat))
	var walking := f < go and dist > 0.3
	var tang := Vector2(-sin(a), cos(a)) * signf(a1 - a0) * r + Vector2(cos(a), sin(a)) * (l1 - l0)
	return [at, atan2(tang.x, tang.y), walking]


## A number from -1 to 1 of this person's own, for step k of their walk about.
static func _wob(p: Dictionary, kk: int) -> float:
	return float(posmod(hash([int(p.seed), kk]), 2001)) / 1000.0 - 1.0


func _move(p: Dictionary, now: float, night: bool, delta: float) -> void:
	match str(p.state):
		"about":
			p.off_a = float(p.off_a) * exp(-delta / 20.0)
			p.off_l = float(p.off_l) * exp(-delta / 20.0)
			var r := _about_pos(p, now, night)
			p.pos = r[0]
			p.yaw = r[1]
			p.moving = r[2]
		"walk":
			var path: PackedVector3Array = p.path
			var lens: PackedFloat32Array = p.lens
			var s := (now - float(p.t0)) * float(p.speed)
			if path.size() < 2 or s >= lens[lens.size() - 1]:
				_arrived(p)
				return
			var i := lens.bsearch(s, true)
			i = clampi(i, 1, path.size() - 1)
			var seg := lens[i] - lens[i - 1]
			var f := (s - lens[i - 1]) / maxf(seg, 0.001)
			var at := path[i - 1].lerp(path[i], f)
			var to := path[i] - path[i - 1]
			p.pos = at
			p.yaw = atan2(to.x, to.z)
			p.moving = true
		"at":
			p.moving = false


func _arrived(p: Dictionary) -> void:
	var spot: Dictionary = p.spot
	p.moving = false
	if spot.is_empty():
		_anchor_about(p, p.pos, _now())   # (back on their street)
		p.state = "about"
		return
	if spot.get("home", false) or not (spot.get("way", []) as Array).is_empty():
		p.state = "hidden"   # in at their door, or at the inn's
		p.pos = _target(spot)
		if w.get("doors"):
			w.doors.pass_near(p.pos)   # (the door opens for them, and shuts behind)
		return
	p.state = "at"
	p.pos = spot.stand
	p.yaw = float(spot.face)


## Their body from afar: made when first wanted (a figure or two a frame), put where their day has them.
func _show(p: Dictionary, seen: bool) -> void:
	if not seen:
		if p.mi != null:
			(p.mi as Node3D).visible = false
		return
	var mi: MeshInstance3D = p.mi
	if mi == null:
		if _baked_now >= BAKE_PER_FRAME:
			return
		_baked_now += 1
		mi = MeshInstance3D.new()
		mi.mesh = Figure.baked(_look_of(p))
		mi.material_override = far_material()
		mi.visibility_range_end = MID + 10.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		p.mi = mi
		p.pose = Vector4.ZERO
		baked_n += 1
	mi.visible = true
	mid_n += 1
	var at: Vector3 = p.pos
	var sep: Vector3 = p.get("sep", Vector3.ZERO)
	# (one standing where they stand is not placed again: most of the crowd at any hour, and each placing is a
	# height looked up and the renderer told the body moved; the towns bench, 0.52)
	var put := Vector4(at.x + sep.x, at.y, at.z + sep.z, float(p.yaw))
	if put != p.get("put", Vector4.INF):
		p.put = put
		if sep != Vector3.ZERO:
			at += sep
			at.y = w.terrain.height_at(at.x, at.z)
		mi.global_transform = Transform3D(Basis(Vector3.UP, float(p.yaw)).scaled(Vector3.ONE * float(p.size)), at)
	var act: String = p.act if p.state == "at" else ""
	var pose := Vector4(1.0 if p.moving else 0.0, 1.0 if act == "sit" else 0.0, float(p.speed) * 5.5, float(p.phase))
	if pose != p.get("pose"):
		p.pose = pose
		mi.set_instance_shader_parameter("pose", pose)
		var ar: Array = ARM.get(act, [0.0, 0.0, 0.0, 1.0])
		mi.set_instance_shader_parameter("arm", Vector4(ar[0], ar[1], ar[2], ar[3]))


## Those of the crowd seen from afar keep a body's width from one another: where two days bring two to one spot
## (a stall's front, the ring at the fire) or two walk the same line of a street, each is drawn a little aside
## (`sep`, eased in and out, never onto shut ground: WWalkGrid), while where they are by the clock is unchanged.
## Every other frame, by cells of a metre, so it costs a few lookups a person.
const APART := 0.62

var _folk_by: Array = []   ## (_apart) the townsfolk about the city, looked out again once a second
var _folk_by_at := 0

func _apart() -> void:
	# (0.53) Cells keyed by a whole number and the points kept in one packed list, where each entry was a new
	# two-item array in a cell keyed by a vector, and each miss of the nine cells about a person made an empty array:
	# the same pushes, a good part cheaper (the towns bench had it at 0.8 ms every other frame)
	var cells := {}
	var pts := PackedVector3Array()
	var shown: Array = []
	for p in roll:
		if p.state == "hidden" or p.node != null or p.mi == null or not (p.mi as Node3D).visible:
			continue
		var at: Vector3 = (p.pos as Vector3) + (p.sep as Vector3)
		var key := _cell_of(at)
		var l = cells.get(key)
		if l == null:
			cells[key] = [pts.size()]
		else:
			(l as Array).append(pts.size())
		pts.append(at)
		shown.append(p)
	# and the townspeople drawn near (the crowd's, the written residents, the folk), who stand where they stand:
	# those about the city looked out of every town's folk once a second, not every other frame (the whole
	# world's townsfolk were gone through each time, the costliest part of the crowd's frame)
	if _frame >= _folk_by_at:
		_folk_by_at = _frame + 60
		_folk_by.clear()
		for f in get_tree().get_nodes_in_group("townsfolk"):
			var fp0: Vector3 = (f as Node3D).global_position
			if absf(fp0.x - c.x) < MID + 30.0 and absf(fp0.z - c.z) < MID + 30.0:
				_folk_by.append(f)
	for f in _folk_by:
		if not is_instance_valid(f):
			continue
		var fp: Vector3 = (f as Node3D).global_position
		if (f as Node3D).visible and absf(fp.x - c.x) < MID and absf(fp.z - c.z) < MID:
			var key := _cell_of(fp)
			var l = cells.get(key)
			if l == null:
				cells[key] = [pts.size()]
			else:
				(l as Array).append(pts.size())
			pts.append(fp)
	var g: Dictionary = WWalkGrid.of(w, k) if WPlaces.SETTLEMENTS.has(k) else {}
	for si in shown.size():
		var p: Dictionary = shown[si]
		var at: Vector3 = pts[si]
		var key := _cell_of(at)
		var push := Vector3.ZERO
		for off in CELL_NEAR:
			var l = cells.get(key + off)
			if l == null:
				continue
			for oi in l:
				if oi == si:
					continue
				var op: Vector3 = pts[oi]
				var v := Vector3(at.x - op.x, 0, at.z - op.z)
				var d := v.length()
				if d < APART:
					if d < 0.01:
						# (on the very same spot: apart by who they are, the same way on every machine)
						v = Vector3(1, 0, 0).rotated(Vector3.UP, float(posmod(int(p.seed), 628)) / 100.0)
						d = 0.01
					push += v / d * (APART - d)
		var base: Vector3 = p.pos
		var sep: Vector3 = p.sep
		var want := (sep + push * 0.8).limit_length(0.9)
		at = base
		if not g.is_empty() and WWalkGrid.known(g, at) and not WWalkGrid.open_at(g, at):
			# (their day has them where something stands, chosen before the grid knew the ground: drawn beside it)
			var to := WWalkGrid.nearest_open(g, at, 2.5)
			want = Vector3(to.x - at.x, 0, to.z - at.z) if to != Vector3.INF else Vector3.ZERO
		elif want != Vector3.ZERO and not g.is_empty() and not WWalkGrid.open_at(g, at + want):
			want = Vector3.ZERO
		elif push == Vector3.ZERO:
			want *= 0.9   # (no one near: back toward where the day has them)
		p.sep = sep.lerp(want, 0.35)


## A metre's cell of the ground, as one whole number (the world is well within ±40 km), and the nine about one.
const CELL_ROW := 100000
const CELL_NEAR := [-CELL_ROW - 1, -CELL_ROW, -CELL_ROW + 1, -1, 0, 1, CELL_ROW - 1, CELL_ROW, CELL_ROW + 1]

static func _cell_of(at: Vector3) -> int:
	return (floori(at.x) + 40000) * CELL_ROW + floori(at.z) + 40000


# ------------------------------------------------------------------ near: a full townsperson

## Come near enough to speak with: the full townsperson, where the crowd's figure stood, about the same day.
func _promote(p: Dictionary) -> void:
	_promoted += 1
	var f := WTownsfolk.new().setup(w, c, 1.0, int(p.seed))
	if not (p.res as Dictionary).is_empty():
		WResidents.dress(f, p.res)   # their name, own voice and lines, a child's size, a face that fits
	f.book = p.book
	f.town_c = c
	f.house = p.house
	f.size = p.size
	f.crowd_i = p.i
	f.hours = p.out
	f.route = _ring_pts(float(p.ring))
	f.route_slack = p.slack
	var pa := Vector2(p.pos.x - c.x, p.pos.z - c.z)
	f.route_i = posmod(int(round(atan2(pa.y, pa.x) / TAU * f.route.size())), f.route.size())
	var mem: Dictionary = p.mem
	if not mem.is_empty():
		f._smoked_day = int(mem.smoked)
		f._greet_day = int(mem.greet)
		f._asked = bool(mem.asked)
	city.add_child(f)
	f.global_position = (p.pos as Vector3) + (p.get("sep", Vector3.ZERO) as Vector3)
	f.rotation.y = float(p.yaw)
	p.node = f
	if p.mi != null:
		(p.mi as Node3D).visible = false


## Gone far enough off: back into the crowd, from where they had got to.
func _demote(p: Dictionary) -> void:
	var f: WTownsfolk = p.node
	p.node = null
	if not is_instance_valid(f):
		return
	p.mem = {"smoked": f._smoked_day, "greet": f._greet_day, "asked": f._asked}
	var at := f.global_position
	p.pos = at
	p.yaw = f.rotation.y
	if p.state == "about":
		_anchor_about(p, at, _now())
	_retire.call_deferred(f)


## The end of a frame: their figure kept for when they come near again (Figure.put_by), the rest let go.
func _retire(f: WTownsfolk) -> void:
	if not is_instance_valid(f):
		return
	if is_instance_valid(f.fig) and f.look_fix.is_empty() and not f.bundle:
		Figure.put_by(f.fig)
	f.queue_free()


## Walking about from where they stand now: round the street from here, drifting back onto their day's path
## over the next half minute or so (unseen, at this range), instead of a jump to it.
func _anchor_about(p: Dictionary, at: Vector3, now: float) -> void:
	p.off_a = 0.0
	p.off_l = 0.0
	var r := _about_pos(p, now, bool(w.get("night")))
	var pa := Vector2(at.x - c.x, at.z - c.z)
	var pr := Vector2((r[0] as Vector3).x - c.x, (r[0] as Vector3).z - c.z)
	p.off_a = angle_difference(atan2(pr.y, pr.x), atan2(pa.y, pa.x))
	p.off_l = clampf(pa.length() - pr.length(), -4.0, 4.0)


static var _rings := {}


func _ring_pts(r: float) -> Array:
	var key := [k, r]
	if _rings.has(key):
		return _rings[key]
	var pts: Array = []
	var m := int(TAU * r / 6.0)
	for i in m:
		var a := i * TAU / m
		pts.append(_at(Vector2(cos(a), sin(a)) * r))
	_rings[key] = pts
	return pts


## (testing aid) How many of the roll are out of doors at hour h in this weather.
func out_at(h: float, kind := "clear") -> int:
	var n := 0
	for p in roll:
		var b: Array = block_of(w, str(p.book), h, kind, p.out, str(p.who))
		if not b[0] in ["home", "inn"]:
			n += 1
	return n
