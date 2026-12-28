class_name WPost
extends RefCounted
## The Guild Post (0.50): Orla's riders on lamp-horses, who carry bundles of market goods from Saint Hesk's
## Crossing to a pilgrim's camp in cube-shaped dune-blue bags (docs/bible/02-gameplay.md, after the Rag-Bag).
## It opens with Orla's tale The Guild Post, once the Engine Vault's spare blocks are brought to her. At her yard,
## by day, she offers three of the day's bundles; the rider leaves at once (or when the gate opens next morning),
## rides the old roads and then the open ground to the campfire by the pilgrim's bedroll, and sets a post-crate
## down there. Like the day's caravan, a ride's place is worked out from the clock, never simulated: the order is
## all that is kept (in the pilgrim's own save), and every machine is told of it, so all see the rider. The engine
## is loud: past halfway, with a pilgrim near, the host sets foes on the rider, who stands until they are down.
## With nobody near, a rider is now and then driven back, and the goods come next morning at no charge.

const SPEED := 10.0          ## paces a second, on the road and off it (about a lamp-horse at a steady run)
const GATE := 0.5            ## hours after dawn the gate opens and the first rider goes out
const LAST_OUT := 14.0       ## no rider goes out after this hour: it would still be on the road at dusk
const DUSK_SPARE := 0.25     ## hours before dusk a ride must be in
const NEAR := 45.0           ## within this of the rider, one rides with it (as WTowns.CARAVAN_NEAR)
const AMBUSH := 0.5          ## how far along the ride it is set upon
const BACK_CHANCE := 0.17    ## with nobody near at halfway, the chance it is driven back (about one ride in six)
const FEE := 1.2             ## the market's price and a fifth for the carriage
const FIRE_NEAR := 40.0      ## the campfire must be this near the pilgrim's bedroll (a camp's ground)
const ROAD_REACH := 1000.0   ## and the camp this near an old road
const HELD_COIN := 5         ## paid to each who held the road with a rider set upon
const HELD_REP := 1
const SHOW := 300.0          ## a rider is drawn within this of the pilgrim
const MARK := 600.0          ## and marked on the compass within this
const CRATE := "post_crate"
const BOX := "post_box"           ## a camp's post box: goods left in it are carried to another camp (0.51)
const CARRY_BASE := 6             ## salt for a carry between camps
const CARRY_PER := 100.0          ## and one more for each this many paces of the way
const CAMP_APART := 150.0         ## a camp to carry to stands at least this far from the box
const CAMP_ONE := 60.0            ## fires nearer each other than this are one camp
const PAINT := Color(0.28, 0.47, 1.0)    ## Guild indigo, over the sailcloth texture (about #2F4A8A)
const BAG := Color(0.369, 0.706, 0.961)  ## dune blue, #5EB4F5: the Rust Dunes' bluest cloth, light and deep

## The bundles Orla's yard sends, three of them each day: [name, [[item, n], ...]]
const BUNDLES := {
	"camp": ["camp stores", [["meat", 6], ["cloth", 8], ["bandage", 3]]],
	"lamp": ["lamp stores", [["oil", 4], ["tar", 4]]],
	"iron": ["road iron", [["scrap", 20], ["bar_iron", 6]]],
	"salt": ["salt-pan goods", [["salt_crystal", 6], ["hide", 6]]],
	"trade": ["Guild trade goods", [["cigarettes", 20], ["ale_dark", 4], ["cloth", 6]]],
}

const SAY_ORDER := "\"Name the goods. The rider leaves from my yard. A fifth for the carriage, and it is fair.\""
const SAY_LATE := "\"Too late for today. It leaves at first light.\""
const SAY_EARLY := "\"The gate is not open yet. It leaves when it opens.\""
const SAY_DROP := "\"Post from the Crossing. It is paid. Mind the crate, it folds.\""
const SAY_HIT := "\"They heard the engine. Hold them, and I will wait.\""
const SAY_BACK := "\"I turned back. Your goods come tomorrow. No charge.\""
const SAY_CAIRN := "\"I fill Wendel's lamp when I pass the salt. Somebody should.\""

var w
var mine := {}     ## this pilgrim's order on the road, or {} (kept in their save)
var posted := 0    ## how many of this pilgrim's posts have come in
var rides := {}    ## every pilgrim's ride on the road, by its id, as its owner told it: {id, items, fire, pts, len, out}
var held := {}     ## seconds each ride has stood while it was set upon (the host's, told to all)
var hit := {}      ## the rides set upon (told to all)
var _foes := {}    ## (host) each ride's foes
var _paid := {}    ## (host) the rides whose holders were paid
var _dropped := {} ## (host) the rides whose crates were set down
var _rolled := {}  ## (owner) the rides whose halfway was passed
var _told := false ## (owner) this pilgrim's order has been told to the fellowship since the world came up
var _nodes := {}   ## each ride's rider, drawn
var _wheels := {}
var _last := {}    ## how far along each was last frame, so its wheels roll that far
var drop_n := 0    ## (for the checks) crates set down


func _init(world) -> void:
	w = world


func open() -> bool:
	return w.flags.has("done_guild_post")


# ------------------------------------------------------------------ the order, at Orla's yard

## What one may ask of Orla once the post is open: the day's three bundles, or where the post is.
func talk_options() -> Array:
	if not open():
		return []
	if not mine.is_empty():
		return [["Where is my post?", func(): return where(), "work"]]
	var out: Array = []
	for k in today():
		var b: Array = BUNDLES[k]
		out.append(["Post me %s: %s. (%d salt)" % [b[0], list_of(b[1]), price(k)], func(): return order(k), "work"])
	return out


## The day's three bundles, the same on every machine.
func today() -> Array:
	var keys: Array = BUNDLES.keys()
	var r := RandomNumberGenerator.new()
	r.seed = hash("post:%s:%d" % [w.world_seed, w.day])
	for i in keys.size():
		var j := r.randi_range(i, keys.size() - 1)
		var t = keys[i]
		keys[i] = keys[j]
		keys[j] = t
	return keys.slice(0, 3)


static func list_of(items: Array) -> String:
	var parts: Array = []
	for it in items:
		parts.append("%d %s" % [int(it[1]), Items.iname(str(it[0])).to_lower()])
	return ", ".join(parts)


## The market's price at the Crossing for the bundle, and a fifth for the carriage.
func price(k: String) -> int:
	var sum := 0
	for it in BUNDLES[k][1]:
		sum += w.ui.buy_price(str(it[0]), "hesk") * int(it[1])
	return ceili(sum * FEE)


## The campfire by this pilgrim's bedroll, or -1.
func home_fire() -> int:
	if not w.bedroll is Vector3:
		return -1
	var best := -1
	var bd := FIRE_NEAR
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind == "campfire":
			var d: float = (pc.pos as Vector3).distance_to(w.bedroll)
			if d < bd:
				bd = d
				best = pid
	return best


## Asking Orla to post a bundle: paid here, and the ride told to all.
func order(k: String) -> String:
	if not mine.is_empty():
		return where()
	var fire := home_fire()
	if fire < 0:
		return "\"Where do you sleep? Lay your bedroll by a campfire, and the rider will find it.\""
	var fp: Vector3 = w.pieces[fire].pos
	var route := route_to(Vector2(fp.x, fp.z))
	if route.is_empty():
		return "\"No road goes near your fire, or there is water in the way. The riders keep to the land.\""
	var len := path_len(route)
	var out := depart_at(len)
	if out < 0.0:
		return "\"That is too far for one day's ride. Camp nearer an old road.\""
	var cost := price(k)
	if w.inv.count("salt") < cost:
		return "\"%d salt, and you are short. Come back with it.\"" % cost
	w.inv.take("salt", cost)
	mine = {"id": "%s:%d:%d" % [Net.my_name(), w.day, posted], "items": BUNDLES[k][1].duplicate(true), "fire": [fp.x, fp.y, fp.z],
		"pts": _pts_data(route), "len": len, "out": out, "what": BUNDLES[k][0]}
	_tell()
	var when := ""
	var hour := fmod(out, 24.0)
	if out > w.world_hours() + 0.5 and int(out / 24.0) > w.day:
		when = "\n\n" + SAY_LATE
	elif out > w.world_hours() + 0.1:
		when = "\n\n" + SAY_EARLY
	return SAY_ORDER + when + "\n\n(The %s go to your camp by the old roads. About %d minutes' ride from %s.)" % [
		BUNDLES[k][0], ceili(len / SPEED / 60.0), "now" if when == "" else ("first light" if hour < 12.0 else "the gate")]


## When a ride of this length leaves, in world hours: now, when the gate opens, or the next morning; or -1 if no
## day is long enough for it.
func depart_at(len: float) -> float:
	var dawn: float = w.weather.dawn() + GATE
	var dusk: float = w.weather.dusk() - DUSK_SPARE
	var hours: float = len / SPEED / (w.DAY_SECONDS / 24.0)
	if dawn + hours > dusk:
		return -1.0
	var now: float = w.clock
	var base := float(w.day) * 24.0
	if now < dawn:
		return base + dawn
	if now <= LAST_OUT and now + hours <= dusk:
		return base + now
	return base + 24.0 + dawn


func where() -> String:
	if mine.is_empty():
		return "\"Nothing of yours is on the road.\""
	var a := along(mine)
	if a < 0.0:
		return "\"Your %s leave when the gate opens. Go home and wait.\"" % str(mine.what)
	return "\"Your %s are on the road, about %d paces out of %d.\"" % [str(mine.what), int(a / 10.0) * 10, int(float(mine.len) / 10.0) * 10]


# ------------------------------------------------------------------ the road

## The way from the Crossing to this camp: the old roads by the fewest paces, then open ground to the fire.
## Empty if no road comes within ROAD_REACH of it or water lies on the last stretch.
func route_to(to: Vector2) -> PackedVector2Array:
	if WPlaces.roads.is_empty() or not WPlaces.SETTLEMENTS.has("hesk"):
		return PackedVector2Array()
	# The paces from the Crossing to every town, by the roads (Dijkstra over the towns)
	var dist := {"hesk": 0.0}
	var via := {}
	var todo := ["hesk"]
	while not todo.is_empty():
		var best := 0
		for i in todo.size():
			if float(dist[todo[i]]) < float(dist[todo[best]]):
				best = i
		var k: String = todo.pop_at(best)
		for ri in WPlaces.roads.size():
			var road: Array = WPlaces.roads[ri]
			var other := ""
			if str(road[0]) == k:
				other = str(road[1])
			elif str(road[1]) == k:
				other = str(road[0])
			else:
				continue
			var d := float(dist[k]) + path_len(PackedVector2Array(road[2]))
			if not dist.has(other) or d < float(dist[other]):
				dist[other] = d
				via[other] = ri
				if not other in todo:
					todo.append(other)
	# The road that comes nearest the fire, and the point on it
	var near := INF
	var near_ri := -1
	var near_seg := 0
	var near_pt := Vector2.ZERO
	for ri in WPlaces.roads.size():
		var road: Array = WPlaces.roads[ri]
		if not dist.has(str(road[0])):
			continue
		var pts := PackedVector2Array(road[2])
		for i in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(to, pts[i], pts[i + 1])
			var d := q.distance_to(to)
			if d < near:
				near = d
				near_ri = ri
				near_seg = i
				near_pt = q
	if near_ri < 0 or near > ROAD_REACH:
		return PackedVector2Array()
	# Off the road, over the open ground: no water on the way
	var steps := ceili(near / 15.0)
	for s in steps + 1:
		var p := near_pt.lerp(to, float(s) / maxf(1.0, float(steps)))
		if w.terrain.is_water(p.x, p.y, 2.0):
			return PackedVector2Array()
	var nroad: Array = WPlaces.roads[near_ri]
	var npts := PackedVector2Array(nroad[2])
	var a := str(nroad[0])
	var b := str(nroad[1])
	# Into that road from whichever of its ends is nearer the Crossing by the roads
	var from_a := float(dist.get(a, INF)) + path_len(npts.slice(0, near_seg + 1)) + npts[near_seg].distance_to(near_pt)
	var from_b := float(dist.get(b, INF)) + path_len(npts.slice(near_seg + 1)) + npts[near_seg + 1].distance_to(near_pt)
	var out := PackedVector2Array()
	if from_a <= from_b:
		out = _towns_path(a, via)
		out.append_array(npts.slice(0, near_seg + 1))
	else:
		out = _towns_path(b, via)
		var back := npts.slice(near_seg + 1)
		back.reverse()
		out.append_array(back)
	out.append(near_pt)
	out.append(to)
	return out


## The roads from the Crossing to this town, joined end to end.
func _towns_path(k: String, via: Dictionary) -> PackedVector2Array:
	var chain: Array = []
	var at := k
	while via.has(at):
		var road: Array = WPlaces.roads[int(via[at])]
		var pts := PackedVector2Array(road[2])
		if str(road[1]) == at:
			chain.push_front(pts)
			at = str(road[0])
		else:
			pts.reverse()
			chain.push_front(pts)
			at = str(road[1])
	var out := PackedVector2Array()
	if chain.is_empty():
		out.append(WPlaces.settle_at.get(k, Vector2.ZERO))
		return out
	for pts in chain:
		out.append_array(pts)
	return out


## The way between two camps for a carry: straight over open ground when they are near enough and dry between,
## else to the nearest old road, along the roads by the fewest paces, and off again to the other fire. Empty if
## either camp is out of reach of a road, or water lies on an open stretch.
func route_between(a: Vector2, b: Vector2) -> PackedVector2Array:
	if a.distance_to(b) <= ROAD_REACH and _dry(a, b):
		return PackedVector2Array([a, b])
	var sa := _road_near(a)
	var sb := _road_near(b)
	if sa.is_empty() or sb.is_empty() or not _dry(a, sa.pt) or not _dry(sb.pt, b):
		return PackedVector2Array()
	var out := PackedVector2Array([a, sa.pt])
	if int(sa.ri) == int(sb.ri):
		# One road: along it between the two points
		var pts := PackedVector2Array(WPlaces.roads[int(sa.ri)][2])
		if int(sa.seg) <= int(sb.seg):
			out.append_array(pts.slice(int(sa.seg) + 1, int(sb.seg) + 1))
		else:
			var mid := pts.slice(int(sb.seg) + 1, int(sa.seg) + 1)
			mid.reverse()
			out.append_array(mid)
		out.append(sb.pt)
		out.append(b)
		return out
	var best := INF
	var best_path := PackedVector2Array()
	for ea in _ends(sa):
		var tree := _dijkstra(str(ea[0]))
		for eb in _ends(sb):
			if not tree.dist.has(str(eb[0])):
				continue
			var total: float = float(ea[1]) + float(tree.dist[str(eb[0])]) + float(eb[1])
			if total < best:
				best = total
				var mid := PackedVector2Array()
				mid.append_array(ea[2])
				mid.append_array(_towns_path(str(eb[0]), tree.via))
				var back: PackedVector2Array = eb[2]
				back.reverse()
				mid.append_array(back)
				best_path = mid
	if best == INF:
		return PackedVector2Array()
	out.append_array(best_path)
	out.append(sb.pt)
	out.append(b)
	return out


## The point of the old roads nearest this one: {ri, seg, pt, d}, or {} past ROAD_REACH.
func _road_near(p: Vector2) -> Dictionary:
	var near := {}
	var nd := ROAD_REACH
	for ri in WPlaces.roads.size():
		var pts := PackedVector2Array(WPlaces.roads[ri][2])
		for i in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			var d := q.distance_to(p)
			if d < nd:
				nd = d
				near = {"ri": ri, "seg": i, "pt": q, "d": d}
	return near


## From a point on a road to each of its two towns: [town, paces, the road's points from the point to the town].
func _ends(rn: Dictionary) -> Array:
	var road: Array = WPlaces.roads[int(rn.ri)]
	var pts := PackedVector2Array(road[2])
	var seg := int(rn.seg)
	var to_a := pts.slice(0, seg + 1)
	to_a.reverse()
	var to_b := pts.slice(seg + 1)
	return [[str(road[0]), path_len(PackedVector2Array([rn.pt]) + to_a), to_a], [str(road[1]), path_len(PackedVector2Array([rn.pt]) + to_b), to_b]]


## The paces from one town to every other by the roads, and the road each is reached by.
func _dijkstra(root: String) -> Dictionary:
	var dist := {root: 0.0}
	var via := {}
	var todo := [root]
	while not todo.is_empty():
		var best := 0
		for i in todo.size():
			if float(dist[todo[i]]) < float(dist[todo[best]]):
				best = i
		var k: String = todo.pop_at(best)
		for ri in WPlaces.roads.size():
			var road: Array = WPlaces.roads[ri]
			var other := ""
			if str(road[0]) == k:
				other = str(road[1])
			elif str(road[1]) == k:
				other = str(road[0])
			else:
				continue
			var d := float(dist[k]) + path_len(PackedVector2Array(road[2]))
			if not dist.has(other) or d < float(dist[other]):
				dist[other] = d
				via[other] = ri
				if not other in todo:
					todo.append(other)
	return {"dist": dist, "via": via}


## No water on the open stretch between two points.
func _dry(a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / 15.0)
	for s in steps + 1:
		var p := a.lerp(b, float(s) / maxf(1.0, float(steps)))
		if w.terrain.is_water(p.x, p.y, 2.0):
			return false
	return true


# ------------------------------------------------------------------ carrying between camps (0.51)

## The fellowship's other camps a post box can send to: a campfire with a chest or a bed in its ground, at
## least CAMP_APART from the box, one to a camp. [{fire, pos, label}], nearest first.
func camps(from: Vector3) -> Array:
	var out: Array = []
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind != "campfire":
			continue
		var fp: Vector3 = pc.pos
		if Vector2(fp.x, fp.z).distance_to(Vector2(from.x, from.z)) < CAMP_APART:
			continue
		if out.any(func(c): return (c.pos as Vector3).distance_to(fp) < CAMP_ONE):
			continue
		var kept := false
		for q in w.pieces:
			var k := WBuilder.acts(str(w.pieces[q].kind))
			if k in ["chest", "bedroll"] and str(w.pieces[q].kind) != CRATE and (w.pieces[q].pos as Vector3).distance_to(fp) < w.BASE_SAFE:
				kept = true
				break
		if not kept:
			continue
		out.append({"fire": pid, "pos": fp, "label": camp_label(from, fp)})
	out.sort_custom(func(x, y): return (x.pos as Vector3).distance_to(from) < (y.pos as Vector3).distance_to(from))
	return out


## A camp as the post box names it: "the camp by Cinderwick, 1,400 paces north-east".
func camp_label(from: Vector3, at: Vector3) -> String:
	var a := Vector2(at.x, at.z)
	var town := ""
	var td := INF
	for k in WPlaces.settle_at:
		var d: float = (WPlaces.settle_at[k] as Vector2).distance_to(a)
		if d < td and WPlaces.SETTLEMENTS.has(k):
			td = d
			town = str(WPlaces.SETTLEMENTS[k].name)
	var mine_word := " (yours)" if w.bedroll is Vector3 and (w.bedroll as Vector3).distance_to(at) < FIRE_NEAR else ""
	return "The camp by %s%s, %d paces %s" % [town, mine_word, int(at.distance_to(from) / 50.0) * 50, WPlaces.dir_word(Vector2(from.x, from.z), a)]


## The carriage for a carry of this length, in salt.
static func carry_price(len: float) -> int:
	return CARRY_BASE + ceili(len / CARRY_PER)


## Sending what lies in a post box to another camp: the goods go into the rider's bag at once, the carriage is
## paid, and the ride is told to all. What is said back.
func carry(box: int, fire: int) -> String:
	if not mine.is_empty():
		return "One of your rides is still on the road. " + where()
	if not open() or not w.pieces.has(box) or not w.pieces.has(fire):
		return "The rider cannot find that camp."
	var cid := "p%d" % box
	var inv := Inventory.new(int(Items.PIECES[BOX].get("slots", 8)))
	if w.containers.has(cid):
		inv.from_data(w.containers[cid])
	var items: Array = []
	for st in inv.slots:
		if st != null:
			items.append([str(st.id), int(st.n)])
	if items.is_empty():
		return "The box is empty. Leave in it what is to go."
	var bp: Vector3 = w.pieces[box].pos
	var fp: Vector3 = w.pieces[fire].pos
	var route := route_between(Vector2(bp.x, bp.z), Vector2(fp.x, fp.z))
	if route.size() < 2:
		return "No road goes near enough, or there is water in the way. The riders keep to the land."
	var len := path_len(route)
	var out := depart_at(len)
	if out < 0.0:
		return "That is too far for one day's ride."
	var cost := carry_price(len)
	if w.inv.count("salt") < cost:
		return "The carriage is %d salt, and you are short." % cost
	w.inv.take("salt", cost)
	w.shared("_w_cont", [cid, Inventory.new(inv.slots.size()).to_data()])
	mine = {"id": "%s:%d:%d" % [Net.my_name(), w.day, posted], "items": items, "fire": [fp.x, fp.y, fp.z], "pts": _pts_data(route),
		"len": len, "out": out, "what": "goods from the post box", "carry": true}
	_tell()
	var when := "leaves now" if out <= w.world_hours() + 0.05 else ("leaves when the gate opens" if int(out / 24.0) == w.day else "leaves at first light")
	return "Paid %d salt. A rider takes the goods in a blue bag and %s. About %d minutes' ride." % [cost, when, ceili(len / SPEED / 60.0)]


static func path_len(pts: PackedVector2Array) -> float:
	var l := 0.0
	for i in pts.size() - 1:
		l += pts[i].distance_to(pts[i + 1])
	return l


static func _pts_data(pts: PackedVector2Array) -> Array:
	var out: Array = []
	for p in pts:
		out.append([snappedf(p.x, 0.1), snappedf(p.y, 0.1)])
	return out


static func pts_of(r: Dictionary) -> PackedVector2Array:
	if r.has("_pv"):
		return r._pv
	var out := PackedVector2Array()
	for p in r.get("pts", []):
		out.append(Vector2(float(p[0]), float(p[1])))
	r["_pv"] = out
	return out


## How far along its way a ride is, in paces: -1 before it leaves, its length once it is in.
func along(r: Dictionary) -> float:
	if r.is_empty():
		return -1.0
	var hrs: float = w.world_hours() - float(r.out)
	if hrs < 0.0:
		return -1.0
	var secs: float = hrs / 24.0 * w.DAY_SECONDS - float(held.get(str(r.id), 0.0))
	return clampf(secs * SPEED, 0.0, float(r.len))


func pos_at(r: Dictionary, a: float) -> Vector3:
	var pts := pts_of(r)
	var left := a
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if left <= seg:
			return w.gpos(pts[i].lerp(pts[i + 1], left / maxf(seg, 0.01)))
		left -= seg
	return w.gpos(pts[pts.size() - 1])


func _tell() -> void:
	if mine.is_empty():
		return
	_told = true
	var r := mine.duplicate(true)
	r.erase("_pv")
	w.shared("_w_post", ["out", [r]])


# ------------------------------------------------------------------ what the fellowship is told

func on_shared(op: String, args: Array) -> void:
	match op:
		"out":
			var r: Dictionary = args[0] if args[0] is Dictionary else {}
			if str(r.get("id", "")) == "" or (r.get("pts", []) as Array).size() < 2:
				return
			r.erase("_pv")
			rides[str(r.id)] = r
		"done":
			var id := str(args[0])
			rides.erase(id)
			held.erase(id)
			hit.erase(id)
			_free(id)
		"hit":
			var id2 := str(args[0])
			hit[id2] = true
			if not Net.dedicated and rides.has(id2) and w.player and w.player.global_position.distance_to(pos_at(rides[id2], along(rides[id2]))) < 200.0:
				w.hud.notify("The post rider pulls up: " + SAY_HIT)
		"held":
			held[str(args[0])] = float(args[1])
		"paid":
			if not Net.dedicated and Net.me() in (args[1] as Array):
				w.give([["coin", HELD_COIN]])
				w.hud.notify("The road is clear. The post rider pays you %d coin, and the Crossing thinks better of you." % HELD_COIN)
				w.shared("_w_town_rep", [Net.my_name(), "hesk", HELD_REP])


# ------------------------------------------------------------------ the host's watch, each second

func host_tick(_delta: float) -> void:
	for id in rides.keys():
		var r: Dictionary = rides[id]
		var a := along(r)
		if a < 0.0 or a >= float(r.len):
			continue
		var at := pos_at(r, a)
		var near: Array = w.targets().filter(func(t): return t.global_position.distance_to(at) < NEAR)
		if not near.is_empty() or w.targets().any(func(t): return t.global_position.distance_to(at) < 150.0):
			w.noise(at, WHorse.HEARD)   # the engine is heard far off
		if not hit.has(id) and a >= float(r.len) * AMBUSH and not near.is_empty():
			w.shared("_w_post", ["hit", [id]])
			var foes: Array = []
			var roster: Array = w.forms_at(at)
			for i in 3 + mini(int(w.nights) / 4, 3):
				var e = w._spawn_near(roster[randi() % roster.size()], at, 18.0, 28.0, true)
				if e:
					e.set_meta("raid", true)
					if e.has_method("seek"):
						e.seek(at, 60.0)
					foes.append(e)
			_foes[id] = foes
		var standing: bool = (_foes.get(id, []) as Array).any(func(e): return is_instance_valid(e) and e.is_alive())
		if standing:
			held[id] = float(held.get(id, 0.0)) + 1.0
			w.shared("_w_post", ["held", [id, held[id]]])
		elif hit.has(id) and _foes.has(id) and not _paid.has(id):
			_paid[id] = true
			var by: Array = []
			for t in near:
				by.append(w.pid_of(t))
			w.shared("_w_post", ["paid", [id, by]])
	# A post-crate folds away once it is emptied
	for pid in w.pieces.keys():
		var pc: Dictionary = w.pieces[pid]
		if pc.kind != CRATE:
			continue
		var cid := "p%d" % pid
		if w.containers.has(cid):
			var inv := Inventory.new(16)
			inv.from_data(w.containers[cid])
			if inv.is_empty():
				w.containers.erase(cid)
				w.shared("_w_piece_gone", [pid])


## (host) A ride is in: its crate set down by the fire, with the goods in it.
func host_drop(by: int, id: String, fire: Array, items: Array) -> void:
	if not Net.authority() or _dropped.has(id) or fire.size() < 3:
		return
	_dropped[id] = true
	var fp := Vector3(float(fire[0]), float(fire[1]), float(fire[2]))
	var spot := fp + Vector3(2.2, 0, 1.4)
	for k in 8:
		var ang := k * TAU / 8.0
		var p := fp + Vector3(cos(ang), 0, sin(ang)) * 2.4
		if not w.pieces.values().any(func(pc): return (pc.pos as Vector3).distance_to(p) < 1.2):
			spot = p
			break
	spot = w.gpos(Vector2(spot.x, spot.z))
	var pid: int = w.piece_next
	w.piece_next += 1
	w.shared("_w_piece", [pid, CRATE, spot, atan2(fp.x - spot.x, fp.z - spot.z), float(Items.PIECES[CRATE].hp), "camp"])
	var inv := Inventory.new(int(Items.PIECES[CRATE].get("slots", 16)))
	var over: Array = []
	for it in items:
		var left := inv.add(str(it[0]), int(it[1]))
		if left > 0:
			over.append([str(it[0]), left])
	w.shared("_w_cont", ["p%d" % pid, inv.to_data()])
	if not over.is_empty():
		Net.call_peer(by, "_w_give", [over])
	drop_n += 1


# ------------------------------------------------------------------ this pilgrim's own order, and every rider drawn

func local_tick(delta: float) -> void:
	if not Net.dedicated and w.player:
		_own_tick()
		_draw(delta)


func _own_tick() -> void:
	if mine.is_empty():
		return
	if not _told:
		_tell()   # (a world loaded with a post on the road: the fellowship is told again)
	var id := str(mine.id)
	var a := along(mine)
	if a < 0.0:
		return
	if a >= float(mine.len):
		w.shared("_rq_post_drop", [Net.me(), id, mine.fire, mine.items])
		posted += 1
		var fp := Vector3(float(mine.fire[0]), float(mine.fire[1]), float(mine.fire[2]))
		var here: bool = w.player.global_position.distance_to(fp) < 80.0
		var at_word := "that camp's fire" if mine.get("carry", false) else "your fire"
		var say := ("The post rider swings the bag down at the fire. " + SAY_DROP) if here else "The %s are in, in a post-crate by %s." % [str(mine.what), at_word]
		if posted == 1:
			say += "\n\n" + SAY_CAIRN if here else ""
		w.hud.notify(say)
		mine = {}
		_rolled.erase(id)
		w.shared("_w_post", ["done", [id]])
		return
	if a >= float(mine.len) * AMBUSH and not _rolled.has(id):
		_rolled[id] = true
		var at := pos_at(mine, a)
		var anyone: bool = w.targets().any(func(t): return t.global_position.distance_to(at) < NEAR)
		var r := RandomNumberGenerator.new()
		r.seed = hash("postback:" + id + ":" + str(int(mine.get("back", 0))))
		if not anyone and not hit.has(id) and r.randf() < BACK_CHANCE:
			mine.back = int(mine.get("back", 0)) + 1
			mine.out = float(w.day + 1) * 24.0 + w.weather.dawn() + GATE
			mine.erase("_pv")
			held.erase(id)
			w.hud.notify("Word from the Crossing: " + SAY_BACK)
			_tell()


func _draw(delta: float) -> void:
	for id in rides.keys():
		var r: Dictionary = rides[id]
		var a := along(r)
		var show := a >= 0.0 and a < float(r.len) - 0.5
		var at := pos_at(r, a) if show else Vector3.ZERO
		show = show and at.distance_to(w.player.global_position) < SHOW
		if not show:
			_free(id)
			continue
		var n: Node3D = _nodes.get(id)
		if not is_instance_valid(n):
			n = make_rider(w, hash(id))
			w.add_child(n)
			_nodes[id] = n
			_wheels[id] = n.get_meta("wheels")
			_last[id] = -1.0
		var ahead := pos_at(r, minf(a + 3.0, float(r.len)))
		var to := ahead - at
		if Vector2(to.x, to.z).length() > 0.1:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), clampf(delta * 6.0, 0.0, 1.0))
		n.global_position = at
		var moved := 0.0 if float(_last[id]) < 0.0 else clampf(a - float(_last[id]), 0.0, 20.0)
		_last[id] = a
		for wh in _wheels[id]:
			(wh as Node3D).rotation.x += moved / 0.55
		var eng: AudioStreamPlayer3D = n.get_meta("engine")
		if eng and eng.stream and not eng.playing:
			eng.play()
		if eng:
			eng.pitch_scale = 1.0 if moved > 0.001 else 0.7


func _free(id: String) -> void:
	if is_instance_valid(_nodes.get(id)):
		(_nodes[id] as Node3D).queue_free()
	_nodes.erase(id)
	_wheels.erase(id)
	_last.erase(id)


## The nearest rider on the road, for the compass: [where, label], or [].
func mark() -> Array:
	if w.player == null:
		return []
	var best: Array = []
	var bd := MARK
	for id in rides:
		var r: Dictionary = rides[id]
		var a := along(r)
		if a < 0.0 or a >= float(r.len) - 0.5:
			continue
		var at := pos_at(r, a)
		var d: float = at.distance_to(w.player.global_position)
		if d < bd:
			bd = d
			best = [at, "Guild Post"]
	return best


## A post rider: a lamp-horse in Guild indigo, a rider in a grey road-coat, and the cube-shaped dune-blue bag on their
## back. Faces +Z, as the Lamp-Horse does.
static func make_rider(w, seed: int) -> Node3D:
	var n := Node3D.new()
	var body := Node3D.new()
	n.add_child(body)
	WHorse.draw_frame(w, body, WHorse.PARTS, WVessels.mat("sailcloth", PAINT))
	var wheels: Array = []
	for c in body.get_children():
		if c.has_meta("wheel"):
			wheels.append(c)
	n.set_meta("wheels", wheels)
	var look := Figure.seeded(seed)
	look.coat = 1    # a long coat: the Road Wardens' road-coat
	look.dye = 0     # in grey, without the red crest
	look.head = 2    # a wide-brim hat against the sun
	look.pack = 0    # (the bag is the post's own)
	var fig := Figure.new().setup(look)
	fig.seated = true
	fig.arms_forward = true
	fig.position = Vector3(0, 0.0, -0.22)
	n.add_child(fig)
	n.set_meta("figure", fig)
	n.add_child(make_bag(w))
	var lbl: Label3D = w.label3d("Guild Post", Vector3.ZERO, 0.3, Color(0.75, 0.85, 1.0), 0.0, true)
	lbl.get_parent().remove_child(lbl)
	n.add_child(lbl)
	lbl.position = Vector3(0, 2.4, 0)
	lbl.visibility_range_end = 40.0
	var eng := AudioStreamPlayer3D.new()
	eng.unit_size = 14.0
	eng.max_distance = 140.0
	eng.bus = Game.bus_of("horse_engine")
	var takes: Array = Level.takes_of("horse_engine")
	eng.stream = takes[0] if not takes.is_empty() else null
	n.add_child(eng)
	n.set_meta("engine", eng)
	return n


## The post's bag, worn high on the rider's back: oiled canvas over an ash frame, dyed dune blue, a strap-down lid
## and a brass Guild buckle. A cube about half a metre on each side.
static func make_bag(w) -> Node3D:
	var bag := Node3D.new()
	bag.name = "PostBag"
	bag.position = Vector3(0, 1.32, -0.6)
	bag.rotation.x = -0.12
	var cloth: StandardMaterial3D = w.mat(BAG, 0.85, 0.3)
	var lid: StandardMaterial3D = w.mat(BAG.darkened(0.12), 0.8, 0.3)
	var ash: StandardMaterial3D = w.mat(Color(0.72, 0.62, 0.46), 0.9, 0.3)
	var strap: StandardMaterial3D = w.mat(Color(0.32, 0.24, 0.17), 0.9, 0.3)
	var stain: StandardMaterial3D = w.mat(Color(0.86, 0.85, 0.8), 1.0, 0.5)
	var brass := WVessels.mat("brass")
	var parts := [
		[Vector3.ZERO, Vector3(0.5, 0.5, 0.5), cloth],                      # the bag
		[Vector3(0, 0.26, 0.0), Vector3(0.52, 0.04, 0.52), lid],           # its lid
		[Vector3(0, -0.24, 0.0), Vector3(0.505, 0.04, 0.505), stain],      # salt-stain at its foot
		[Vector3(0, 0, -0.253), Vector3(0.06, 0.52, 0.012), strap],        # the strap down its face (outward, -z)
		[Vector3(0, 0.1, -0.261), Vector3(0.09, 0.07, 0.012), brass],      # the Guild buckle
		[Vector3(-0.12, 0.05, 0.255), Vector3(0.045, 0.55, 0.02), strap],   # shoulder straps, against the back
		[Vector3(0.12, 0.05, 0.255), Vector3(0.045, 0.55, 0.02), strap],
	]
	for x in [-0.255, 0.255]:
		for y in [-0.24, 0.24]:
			parts.append([Vector3(x, y, 0), Vector3(0.025, 0.025, 0.51), ash])   # the ash frame's corners
	for p in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		mi.mesh = bm
		mi.material_override = p[2]
		mi.position = p[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		bag.add_child(mi)
	return bag


# ------------------------------------------------------------------ the save

func to_data() -> Dictionary:
	var m := mine.duplicate(true)
	m.erase("_pv")
	return {"order": m, "posted": posted}


func from_data(d) -> void:
	mine = {}
	posted = 0
	_told = false
	if d is Dictionary:
		var m = d.get("order", {})
		if m is Dictionary and str(m.get("id", "")) != "" and (m.get("pts", []) as Array).size() >= 2 and (m.get("fire", []) as Array).size() >= 3:
			mine = m
		posted = int(d.get("posted", 0))
