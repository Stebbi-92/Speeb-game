class_name WEvents
extends Node
## Roaming events: every few minutes something happens somewhere near the fellowship, a short goal
## between the long ones. A caravan cries for help, a star falls, a cache is found, a swarm gathers.
## The host decides where and when; everyone sees it on the compass and shares what it gives.

const EVERY := Vector2(300.0, 540.0)   ## seconds between events (host)
const LAST := 420.0                    ## an event left alone fades after this long
## An event rises 140-300 m from one pilgrim: it is sized for those within this reach of it, not for friends
## across the sea (polish 1.2).
const NEAR_EVENT := 360.0
const KINDS := {
	"caravan": {"name": "A caravan under attack", "say": "Shots and screaming: a caravan is under attack", "color": Color(1.0, 0.75, 0.3, 0.2)},
	"star": {"name": "A fallen star", "say": "Something bright fell out of the sky", "color": Color(0.6, 0.85, 1.0, 0.22)},
	"cache": {"name": "A supply cache", "say": "A flare goes up: someone left a cache, and it will not stay hidden long", "color": Color(0.95, 0.4, 0.3, 0.2)},
	"swarm": {"name": "A box cat swarm", "say": "Screaming from the ruins: box cats are gathering", "color": Color(0.85, 0.85, 0.6, 0.2)},
	"camp": {"name": "A raid camp", "say": "Left alone, the raiders dug in: a raid camp", "color": Color(0.9, 0.2, 0.15, 0.24)},
	"geysers": {"name": "The vents wake", "say": "The ground roars: the steam vents are bursting, and something comes up with them", "color": Color(0.85, 0.92, 1.0, 0.24)},
	"lightsout": {"name": "The lights go out", "say": "Every sign in the city goes dark at once, and something walks in the dark", "color": Color(0.7, 0.85, 1.0, 0.22)},
	"hatches": {"name": "The domes open", "say": "Hatches bang open across the dunes: the tunnels are emptying", "color": Color(0.8, 0.7, 0.5, 0.22)},
	"herd": {"name": "The ghost herd", "say": "Hooves on the wind: a ghost herd is crossing the grass, and things run with it", "color": Color(0.88, 0.9, 0.95, 0.24)},
	"dustwall": {"name": "The dust wall", "say": "The sky goes red: a dust wall is crossing the Reach, and a caravan caught in it is calling for help", "color": Color(0.85, 0.35, 0.2, 0.26)},
	"convoy": {"name": "A trade caravan", "say": "A trade caravan between two safe towns has been set upon", "color": Color(0.5, 0.9, 0.6, 0.22)},
	"crew": {"name": "A crew on the ice", "say": "A sled crew is down on the ice, and the rime walkers have found them", "color": Color(0.8, 0.9, 1.0, 0.22)},
	"mirror": {"name": "A mirror flash", "say": "A flash off a mesa, again and again: someone is signalling", "color": Color(1.0, 0.85, 0.5, 0.22)},
	"thieves": {"name": "Horse thieves", "say": "Hooves and shouting: thieves are running off a herd", "color": Color(0.75, 0.6, 0.4, 0.22)},
}
## Each far land's own events, only where they start on that land.
const OWN := {"frost": ["geysers", "crew"], "sun": ["dustwall", "mirror"], "steppe": ["herd", "thieves"], "quiet": ["lightsout"], "domes": ["hatches"]}
const OWN_CHANCE := 0.5   ## of events on a far land, the share that is one of its own (0.6 where it has two)
## A crew on the ice: the two of them follow a pilgrim this near, at this pace, to Rimefold.
const CREW_TOWN := "rimefold"
const CREW_FOLLOW := 30.0
const CREW_SPEED := 6.0
const CREW_HOME := 45.0
const CREW_LAST := 900.0
## A mirror flash: the striders come down when one of the fellowship comes this near the cache.
const MIRROR_NEAR := 30.0
## Horse thieves run round a ring like Old Tarkhan's herd (WBowls HERD_*): ride close for a few seconds to stop them.
const THIEF_RING := 80.0
## (Caravan overhaul) A caravan set upon is somebody's: a named master, carts of what the town it left makes, bound
## for the town it was going to (WTowns.CARGO, MASTERS). Its wagon holds out while its attackers live: the whole band
## takes it in CV_HOLD seconds, fewer of them longer. Taken, its town goes without; saved, the load comes in.
const CV_KINDS := ["caravan", "convoy", "dustwall"]
const CV_HOLD := 240.0
const CV_LAST := 900.0      ## a backstop: it is over by then, whatever is left of the wagon
const CV_ROAD := 40.0       ## a caravan set upon is on an old road when one runs this near where it rises
const CV_BY := {"caravan": "forms", "convoy": "Unlit gunmen", "dustwall": "things out of the dust"}
## A fight whose foes could not rise at all (the waste already full) is won by a pilgrim coming this near it.
const EMPTY_NEAR := 25.0
const CV_SAVED_WAIT := 300.0   ## a caravan saved waits this long for a word before it goes on alone
const CV_LEAVE_S := 28.0       ## and takes this long to roll out of sight once it goes
const CV_LEAVE_SPEED := 1.5    ## metres a second, at a carter's walk

## What is said as an event starts, by kind and by land ("waste" for the home lands, "any" for anywhere).
const SAYS := {
	"caravan": {
		"waste": ["Shots and screaming: a caravan is under attack", "A salt wagon is on its side, and its drivers are shooting", "Someone is ringing a cart bell, over and over: a caravan needs help"],
		"frost": ["A sled train is stuck in the snow, and things are coming out of the fog at it", "Shouting on the ice: a sled caravan is under attack", "A horn from the lava fields: traders are fighting for their sleds"],
		"sun": ["A water caravan is pinned under a mesa, and its guards are few", "Shots in the canyon: a caravan is under attack", "Mules screaming in the heat: a caravan is set upon"],
		"steppe": ["Wagons in a ring on the grass, and things circling them", "A trader's horn on the wind: a caravan is under attack", "Smoke in the grass: a caravan is fighting for its life"],
		"quiet": ["A glass-cart is stuck in the old street, and its drivers are shooting", "Shouting among the dark signs: a caravan is under attack", "A lamp waving in the ruins: traders need help"],
		"domes": ["A dome-steel wagon is stuck in the sand, and things are climbing on it", "Shots by the hatches: a caravan is under attack", "A trader's flare over the domes: a caravan is set upon"]},
	"star": {
		"waste": ["Something bright fell out of the sky", "A streak of light, and a thump you feel in your feet", "A star came down, and the ash is still glowing"],
		"frost": ["Something bright fell on the ice, and the steam is still rising", "A star came down on the lava, and the snow round it is gone", "A light fell into the fog, and it is still shining"],
		"sun": ["Something fell on the mesa, bright even in the sun", "A star came down in the dust, and the sand has turned to glass", "A white streak, and a crack like a gun: something fell"],
		"steppe": ["A star came down in the grass, and the grass is burning", "Something bright fell over the hills", "The herds ran: something fell out of the sky"],
		"quiet": ["Something bright fell among the dark towers", "A star came down in the old street, and every window lit up", "A light fell, and the glass hummed"],
		"domes": ["A star came down on a dome, and rang it like a bell", "Something bright fell in the sand by the hatches", "A white light fell, and the sand is still smoking"]},
	"cache": {
		"waste": ["A flare goes up: someone left a cache, and it will not stay hidden long", "A rag on a pole: a scavenger's cache", "A red flare: somebody's hoard, and somebody else will find it soon"],
		"frost": ["A flare over the ice: a cache under the snow", "A pole in the snow with a rag on it: a cache", "A flare by the vents: someone left a stash"],
		"sun": ["A flare from a ledge: a cache in the shade", "A cairn on the sand, and a flare beside it: a cache", "A rag on a pole: a cistern-runner's cache"],
		"steppe": ["A flare in the grass: a herder's cache", "A rag on a lance: a cache in the grass", "A red flare: a rider left a stash"],
		"quiet": ["A flare over the dark street: a cache", "A rag in a broken window: a cache", "A red flare in the ruins: somebody's stash"],
		"domes": ["A flare by a hatch: a cache", "A rag on a steel post: a stash", "A red flare over the domes: a cache, and others saw it too"]},
	"swarm": {
		"waste": ["Screaming from the ruins: box cats are gathering", "Something is crying in the ruins like a child: box cats", "Boxes moving on their own: a box cat swarm"],
		"frost": ["Crying on the ice: box cats are gathering", "Boxes in the snow, moving: box cats", "Screaming by the vents: a box cat swarm"],
		"sun": ["Crying in the canyon: box cats are gathering", "Boxes in the dust, moving: box cats", "Screaming under the mesa: a box cat swarm"],
		"steppe": ["Crying in the grass: box cats are gathering", "Boxes moving in the grass: box cats", "Screaming on the hill: a box cat swarm"],
		"quiet": ["Crying in the old street: box cats are gathering", "Boxes in the doorways, moving: box cats", "Screaming among the signs: a box cat swarm"],
		"domes": ["Crying by the hatches: box cats are gathering", "Boxes on the sand, moving: box cats", "Screaming in the domes: a box cat swarm"]},
	"camp": {"any": ["Left alone, the raiders dug in: a raid camp", "Nobody came, and now they have walls: a raid camp", "They stayed, and built: a raid camp"]},
	"convoy": {"any": ["A trade caravan between two safe towns has been set upon", "The road between two towns: a trade caravan is under attack", "Traders on the safe road, and it is not safe: a caravan is set upon"]},
	"geysers": {"any": ["The ground roars: the steam vents are bursting, and something comes up with them", "The vents scream and spout, and shapes climb out of the steam", "Steam from every crack: the vents wake"]},
	"dustwall": {"any": ["The sky goes red: a dust wall is crossing the Reach, and a caravan caught in it is calling for help", "A red wall rolls over the sand, and a caravan is inside it", "The dust is coming, and a caravan did not get out of its way"]},
	"herd": {"any": ["Hooves on the wind: a ghost herd is crossing the grass, and things run with it", "Grey horses on the hill, and no sound: the ghost herd", "The grass lies flat in a long line: the ghost herd is crossing"]},
	"lightsout": {"any": ["Every sign in the city goes dark at once, and something walks in the dark", "The lights go out, all of them, and something moves", "Dark in the old street, and footsteps"]},
	"hatches": {"any": ["Hatches bang open across the dunes: the tunnels are emptying", "Steel banging under the sand: the hatches are opening", "The hatches open, one after another"]},
	"crew": {"any": ["A sled crew is down on the ice, and the rime walkers have found them", "Two of a sled crew are waving from the ice. The fog is coming in", "A broken sled, two people beside it, and something in the fog"]},
	"mirror": {"any": ["A flash off a mesa, again and again: someone is signalling", "A mirror is flashing from the rocks. Somebody wants to be found", "Light off glass, on and off: a signal from the rocks"]},
	"thieves": {"any": ["Hooves and shouting: thieves are running off a herd", "Riders driving a herd that is not theirs", "A herder is shouting after riders: horse thieves"]},
}
const CAMP_LAST := 1200.0   ## a raid camp stays until it is broken, or for twenty minutes
## What each gives every pilgrim near when it is done: [item, low, high].
const GIVES := {
	"caravan": [["salt", 30, 60], ["rounds", 10, 24], ["fittings_fine", 1, 2]],
	"star": [["salt_crystal", 3, 6], ["tempered", 1, 2], ["clockwork", 1, 1]],
	"cache": [["rifle", 20, 40], ["shells", 8, 16], ["bandage", 2, 3], ["oil", 2, 4]],
	"swarm": [["salt", 20, 40], ["meat", 2, 4], ["fittings_fine", 1, 1]],
	"convoy": [["salt", 40, 70], ["coin", 2, 4], ["fittings_fine", 1, 2]],
	"geysers": [["ice_iron", 2, 4], ["salt_crystal", 2, 4], ["fittings_fine", 1, 2]],
	"lightsout": [["lens_glass", 2, 4], ["salt_crystal", 1, 3], ["clockwork", 1, 1]],
	"hatches": [["dome_steel", 2, 4], ["rounds", 12, 24], ["fittings_fine", 1, 2]],
	"herd": [["steppe_horn", 2, 4], ["hide", 2, 4], ["fittings_fine", 1, 2]],
	"dustwall": [["sunglass", 2, 4], ["salt", 30, 60], ["fittings_fine", 1, 2]],
	"crew": [["ice_iron", 2, 4], ["meat", 2, 4], ["fittings_fine", 1, 2]],
	"mirror": [["sunglass", 2, 4], ["rifle", 15, 30], ["fittings_fine", 1, 2]],
	"thieves": [["steppe_horn", 2, 4], ["coin", 2, 4], ["fittings_fine", 1, 2]],
	"camp": [["salt", 60, 110], ["rounds", 20, 40], ["fittings_fine", 2, 3], ["tempered", 1, 2], ["bandage", 2, 4]],
}

## How much more an event gives at each danger (1 to 5): its counts are multiplied (fittings by less), and from
## danger 4 a far land's event gives that land's own stuff besides, and a better fitting now and then.
const TIER_MULT := [1.0, 1.0, 1.25, 1.6, 2.0, 2.6]


## What an event gives one pilgrim, scaled to the danger where it was won. far_stuff: the far land's own (or "").
static func gives_for(kind: String, tier: int, far_stuff := "", rng: RandomNumberGenerator = null) -> Array:
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var t := clampi(tier, 1, 5)
	var k: float = TIER_MULT[t]
	var out: Array = []
	for g in GIVES.get(kind, []):
		var n := r.randi_range(int(g[1]), int(g[2]))
		var item := str(g[0])
		if item.begins_with("fittings_"):
			n = maxi(n, int(round(n * (1.0 + (k - 1.0) * 0.5))))
			if item == "fittings_fine" and t >= 5 and r.randf() < 0.35:
				item = "fittings_rare"
		else:
			n = maxi(1, int(round(n * k)))
		out.append([item, n])
	if t >= 4 and far_stuff != "" and not out.any(func(x): return x[0] == far_stuff):
		out.append([far_stuff, r.randi_range(1, 2) + (1 if t >= 5 else 0)])
	return out

var w
var active := {}      ## id -> {kind, pos, left, node, foes (host), done}
var _next_id := 1
var _t := 200.0       ## the first comes a few minutes in


func setup(lvl) -> WEvents:
	w = lvl
	_t = randf_range(150.0, 240.0)
	return self


## Host: counts down to the next event, keeps each one going, and ends it when it is done.
func host_tick(delta: float) -> void:
	if not w.ready_world:
		return
	_t -= delta
	var cap := 2 if w.targets().size() >= 4 else 1
	if _t <= 0.0:
		_t = randf_range(EVERY.x, EVERY.y)
		if active.values().filter(func(x): return x.kind != "camp").size() < cap:
			_start_one()
	for id in active.keys():
		var e: Dictionary = active[id]
		e.left -= delta
		if e.left <= 0.0:
			w.shared("_w_event_end", [id, bool(e.get("saved", false)), -1])
			if e.kind in ["caravan", "swarm", "convoy", "dustwall"] and _alive(e) > 0:
				_left_to_them(e)
			continue
		if e.get("saved", false):
			continue   # (0.53 playtest) the fight is over: it waits for a word from the pilgrim, then goes on its way
		if e.kind in CV_KINDS and not e.get("foes", []).is_empty():
			# The wagon is worn down while they live; at nothing they have it, and it is lost
			var n0 := maxi(1, int(e.get("n0", e.foes.size())))
			e.cond = maxf(0.0, float(e.get("cond", 100.0)) - 100.0 / CV_HOLD * float(_alive(e)) / float(n0) * delta)
			if e.cond <= 0.0 and _alive(e) > 0:
				w.shared("_w_event_end", [id, false, -1])
				_left_to_them(e)
				continue
			if float(e.get("cond_told", 100.0)) - e.cond >= 5.0:
				e.cond_told = e.cond
				w.shared("_w_event_step", [id, "cond", [e.cond]])
		if e.kind in ["caravan", "swarm", "camp", "convoy", "geysers", "lightsout", "hatches", "herd", "dustwall", "thieves"] and e.has("foes"):
			if e.foes.size() > 0 and _alive(e) == 0:
				if e.kind in CV_KINDS:
					# (0.53 playtest: it vanished the moment the last fell) saved: it waits to be spoken to
					w.shared("_w_event_step", [id, "saved", []])
				else:
					w.shared("_w_event_end", [id, true, -1])
				continue
			# None of its foes could rise (the waste was full): it is won by coming to it, not lost to the clock
			if e.foes.is_empty() and (e.kind != "thieves" or e.get("caught", false)) and w.targets().any(func(t): return (t as Node3D).global_position.distance_to(e.pos) < EMPTY_NEAR):
				if e.kind in CV_KINDS:
					w.shared("_w_event_step", [id, "saved", []])
				else:
					w.shared("_w_event_end", [id, true, -1])
				continue
		match str(e.kind):
			"crew":
				if not e.get("follow", false) and _alive(e) == 0:
					w.shared("_w_event_step", [id, "follow", []])
				elif e.get("follow", false) and Vector2(e.pos.x, e.pos.z).distance_to(WPlaces.spos(CREW_TOWN)) < CREW_HOME:
					w.shared("_w_event_end", [id, true, -1])
			"mirror":
				if not e.get("sprung", false) and w.targets().any(func(t): return (t as Node3D).global_position.distance_to(e.pos) < MIRROR_NEAR):
					e.sprung = true
					for k in WCrowd.scale_near(w, e.pos, randi_range(3, 5)):
						var f = w._spawn_one("canyon_strider" if k % 3 != 2 else "saltrifle", e.pos, 10.0, 18.0, true)
						if f:
							e.foes.append(f)
					w.shared("_w_event_step", [id, "ambush", []])
			"thieves":
				if e.get("caught", false):
					continue
				var hp: Vector3 = e.pos
				if w.targets().any(func(t): return Vector2((t as Node3D).global_position.x, (t as Node3D).global_position.z).distance_to(Vector2(hp.x, hp.z)) < WBowls.HERD_CATCH):
					e.held = float(e.get("held", 0.0)) + delta
				if float(e.get("held", 0.0)) >= WBowls.HERD_CATCH_SECS:
					for k in WCrowd.scale_near(w, hp, randi_range(3, 5)):
						var f = w._spawn_one(["unlit_gun", "unlit_blade", "unlit_gun", "grass_stalker"][k % 4], hp, 3.0, 10.0, true)
						if f:
							e.foes.append(f)
					w.shared("_w_event_step", [id, "caught", [hp]])


## Host: an event left to its foes: the nearest town's roads the less safe, and they dig in where it was.
func _left_to_them(e: Dictionary) -> void:
	var tn: String = w.town_roads.town_near(e.pos, WTownRoads.SAFETY_REACH + 200.0)
	if tn != "":
		w.shared("_w_safety", [tn, -WTownRoads.SAFETY_FLED, ""])
	_dig_in(e.pos)


func _alive(e: Dictionary) -> int:
	var n := 0
	for f in e.get("foes", []):
		if is_instance_valid(f) and f.is_alive():
			n += 1
	return n


## Host: an event left alone grows into a raid camp where it was: more of them, an elite at its heart,
## and more to take when it is broken.
func _dig_in(p: Vector3) -> void:
	var nid := _next_id
	w.shared("_w_event_start", [nid, "camp", p])
	_next_id = maxi(_next_id, nid + 1)
	var e: Dictionary = active.get(nid, {})
	if e.is_empty():
		return
	e["foes"] = []
	var roster: Array = w.forms_at(p)
	for k in randi_range(6, 9):
		var f = w._spawn_one(roster[randi() % roster.size()], p, 4.0, 16.0, true)
		if f:
			e.foes.append(f)
	var boss = w._spawn_one("elite", p, 2.0, 6.0, true)
	if boss:
		e.foes.append(boss)


func _start_one(near = null) -> void:
	var ts: Array = w.targets()
	if ts.is_empty():
		return
	var from: Vector3 = near if near is Vector3 else (ts[randi() % ts.size()] as Node3D).global_position
	var kinds := KINDS.keys()
	kinds.erase("camp")   # a camp only grows out of an event left alone
	kinds.erase("convoy")
	# Between two towns whose roads are safe, trade caravans run, and are set upon
	var route: Array = w.convoy_route(from)
	if not route.is_empty() and randf() < 0.4:
		kinds = ["convoy"]
	if w.night:
		kinds.erase("star")   # a star is a day's find; the night has enough
	# Each far land has its own (see OWN): on the Frostmark, the vents wake, or a crew is down on the ice
	for own: Array in OWN.values():
		for o in own:
			kinds.erase(o)
	var at_land: String = w.land_at(from)
	if not OWN.has(at_land):
		at_land = str(w.terrain.isle_at(from.x, from.z, 1.2).get("key", ""))   # the far isles have no land of their own
	if OWN.has(at_land):
		var own: Array = (OWN[at_land] as Array).duplicate()
		if w.night:
			own.erase("mirror")   # no flash without the sun
		if at_land == "frost" and not WPlaces.SETTLEMENTS.has(CREW_TOWN):
			own.erase("crew")
		if not own.is_empty() and randf() < (OWN_CHANCE if own.size() < 2 else 0.6):
			kinds = own
	var kind: String = kinds[randi() % kinds.size()]
	for attempt in 30:
		var a := randf() * TAU
		var d := randf_range(140.0, 300.0)
		var x: float = from.x + cos(a) * d
		var z: float = from.z + sin(a) * d
		if kind == "caravan" and attempt < 12:
			# Caravans keep to the old roads: on one, where one runs near enough
			var rs := _road_spot(from, attempt)
			if rs != Vector2.INF:
				x = rs.x
				z = rs.y
		if kind == "convoy":
			# On the road between the two towns, somewhere along it
			var q: Vector2 = (route[0] as Vector2).lerp(route[1], randf_range(0.25, 0.75))
			x = q.x + randf_range(-20.0, 20.0)
			z = q.y + randf_range(-20.0, 20.0)
		var past_rim: bool = absf(x) > WPlaces.HALF - 30.0 or absf(z) > WPlaces.HALF - 30.0
		if w.terrain.is_water(x, z, 1.0) or (past_rim and w.terrain.isle_at(x, z, 1.0).is_empty()):
			continue   # on the isles and the Far Shores, past the waste's rim, events come too
		var p := Vector3(x, w.terrain.height_at(x, z), z)
		if w.safe_at(p) or w.settlement_at(p, 60.0) != "":
			continue
		var nid := _next_id
		w.shared("_w_event_start", [nid, kind, p])
		_next_id = maxi(_next_id, nid + 1)
		var e: Dictionary = active.get(nid, {})
		if e.is_empty():
			return
		e["foes"] = []
		match kind:
			"caravan", "convoy":
				var roster: Array = w.forms_at(p) if kind == "caravan" else ["unlit_gun", "unlit_gun", "unlit_blade", "unlit_mark"]
				for k in randi_range(4, 7):
					var f = w._spawn_one(roster[randi() % roster.size()], p, 4.0, 14.0, true)
					if f:
						e.foes.append(f)
				e.n0 = e.foes.size()
			"swarm":
				for k in WCrowd.scale_near(w, p, randi_range(4, 6), NEAR_EVENT):
					var f = w._spawn_one("box_cat", p, 3.0, 12.0, true)
					if f:
						e.foes.append(f)
			"geysers":
				for k in WCrowd.scale_near(w, p, randi_range(4, 6), NEAR_EVENT):
					var f = w._spawn_one("geyser_wight" if k % 3 != 2 else "rime_walker", p, 3.0, 12.0, true)
					if f:
						e.foes.append(f)
			"lightsout":
				var dark: Array = ["flicker", "flicker", "archivist_hand", "glass_crawler"]
				for k in WCrowd.scale_near(w, p, randi_range(4, 6), NEAR_EVENT):
					var f = w._spawn_one(dark[k % dark.size()], p, 3.0, 12.0, true)
					if f:
						e.foes.append(f)
			"hatches":
				for k in WCrowd.scale_near(w, p, randi_range(5, 7), NEAR_EVENT):
					var f = w._spawn_one("tunnel_unlit" if k % 3 != 2 else "unlit_gun", p, 2.0, 12.0, true)
					if f:
						e.foes.append(f)
			"herd":
				# The herd itself (each ghost brings its own few), and the stalkers that run in the grass beside it
				for k in randi_range(1, 2):
					var f = w._spawn_one("herd_ghost", p, 6.0, 14.0, true)
					if f:
						e.foes.append(f)
				for k in WCrowd.scale_near(w, p, randi_range(2, 4), NEAR_EVENT):
					var f = w._spawn_one("grass_stalker" if k % 3 != 2 else "howler", p, 4.0, 14.0, true)
					if f:
						e.foes.append(f)
			"dustwall":
				# They come out of the dust, from all round the caravan
				var dust := ["canyon_strider", "dust_choir", "gaunt", "canyon_strider", "saltrifle"]
				for k in WCrowd.scale_near(w, p, randi_range(4, 6), NEAR_EVENT):
					var f = w._spawn_one(dust[k % dust.size()], p, 12.0, 22.0, true)
					if f:
						e.foes.append(f)
				e.n0 = e.foes.size()
			"crew":
				# The fog's own come at the crew; put them down, and the crew get up to walk
				for k in WCrowd.scale_near(w, p, randi_range(3, 5), NEAR_EVENT):
					var f = w._spawn_one("rime_walker" if k % 3 != 2 else "raven_mask", p, 6.0, 14.0, true)
					if f:
						e.foes.append(f)
			"mirror", "thieves":
				pass   # the striders come when one comes near; the thieves turn when caught
			"star", "cache":
				var roster: Array = w.forms_at(p)
				for k in randi_range(1, 3):
					var f = w._spawn_one(roster[randi() % roster.size()], p, 8.0, 16.0, true)
					if f:
						e.foes.append(f)
		return


## Host: one carrying an ash-radio picks up a call for help near them, if the waste is quiet enough.
func broadcast(near: Vector3) -> bool:
	var cap := 2 if w.targets().size() >= 4 else 1
	if active.values().filter(func(x): return x.kind != "camp").size() > cap:
		return false
	_start_one(near)
	return true


## Everyone: the event appears, with its smoke on the horizon and word of it.
func start(id: int, kind: String, p: Vector3) -> void:
	if active.has(id) or not KINDS.has(kind):
		return
	_next_id = maxi(_next_id, id + 1)
	var k: Dictionary = KINDS[kind]
	var extra := {}
	var n := Node3D.new()
	w.add_child(n)
	n.global_position = p
	var col: MeshInstance3D = w.landmark_column(k.color, 160.0, 0.7)
	col.position = Vector3(0, 80, 0)
	n.add_child(col)
	match kind:
		"caravan", "convoy":
			_part(n, w.box(Vector3.ZERO, Vector3(2.0, 1.2, 3.6), w._m.darkwood, true), Vector3(0, 1.0, 0), Vector3(0, 0, 0.25))
			for s in [-1, 1]:
				for f in [-1, 1]:
					_part(n, w.cyl(Vector3.ZERO, 0.55, 0.15, w._m.wood, false, -1.0, 10), Vector3(1.05 * s, 0.55, 1.2 * f), Vector3(0, 0, PI * 0.5))
			_part(n, w.box(Vector3.ZERO, Vector3(0.9, 0.7, 0.9), w._m.wood, true), Vector3(2.6, 0.35, 0.8), Vector3.ZERO)
			_part(n, w.box(Vector3.ZERO, Vector3(0.8, 0.6, 0.8), w._m.cloth, true), Vector3(-2.4, 0.3, -1.1), Vector3(0, 0.4, 0))
		"star":
			# Its crater, rim, glowing cracks and the star itself, shards about a white heart (WFireKit.star)
			var srr := RandomNumberGenerator.new()
			srr.seed = id * 53 + 7
			n.add_child(WFireKit.star(srr, w._m.darkstone))
			var l := OmniLight3D.new()
			l.light_color = Color(0.6, 0.85, 1.0)
			l.light_energy = 2.0
			l.omni_range = 14.0
			l.position = Vector3(0, 1.5, 0)
			n.add_child(l)
		"cache":
			_part(n, w.box(Vector3.ZERO, Vector3(1.2, 0.7, 0.8), w._m.rust, true), Vector3(0, 0.35, 0), Vector3.ZERO)
			_part(n, w.box(Vector3.ZERO, Vector3(1.0, 0.5, 0.7), w._m.cloth, true), Vector3(0.2, 0.95, 0.1), Vector3(0, 0.3, 0))
		"camp":
			for k2 in 3:
				var a := TAU * k2 / 3.0
				_part(n, w.box(Vector3.ZERO, Vector3(2.4, 1.6, 2.4), w._m.cloth, true), Vector3(cos(a) * 6.0, 0.8, sin(a) * 6.0), Vector3(0, a, 0.0))
			for k2 in 6:
				var a := TAU * k2 / 6.0 + 0.3
				_part(n, w.box(Vector3.ZERO, Vector3(0.25, 2.2, 0.25), w._m.darkwood, true), Vector3(cos(a) * 10.0, 1.1, sin(a) * 10.0), Vector3(0.25, a, 0))
			var fire := OmniLight3D.new()
			fire.light_color = Color(1.0, 0.5, 0.2)
			fire.light_energy = 2.5
			fire.omni_range = 16.0
			fire.position = Vector3(0, 1.2, 0)
			n.add_child(fire)
		"geysers":
			# Cracks across the black stone, each spouting, rime on the edges
			var rr := RandomNumberGenerator.new()
			rr.seed = id * 31
			for k2 in 6:
				var a := TAU * k2 / 6.0 + rr.randf_range(-0.3, 0.3)
				var at := Vector3(cos(a), 0, sin(a)) * rr.randf_range(3.0, 11.0)
				at.y = w.terrain.height_at(p.x + at.x, p.z + at.z) - p.y
				_part(n, w.box(Vector3.ZERO, Vector3(rr.randf_range(1.8, 3.0), 0.12, 0.4), w._m.cold, false), at + Vector3(0, 0.03, 0), Vector3(0, rr.randf() * TAU, 0))
				var plume := WDress.steam(n, at + Vector3(0, 0.3, 0), rr.randf_range(1.4, 2.2), 14)
				plume.initial_velocity_min = 3.0
				plume.initial_velocity_max = 5.5
		"lightsout":
			# Sign posts gone dark about a square, one panel still fighting to stay lit
			var rr := RandomNumberGenerator.new()
			rr.seed = id * 37
			for k2 in 5:
				var a := TAU * k2 / 5.0 + rr.randf_range(-0.3, 0.3)
				var at := Vector3(cos(a), 0, sin(a)) * rr.randf_range(5.0, 10.0)
				at.y = w.terrain.height_at(p.x + at.x, p.z + at.z) - p.y
				_part(n, w.box(Vector3.ZERO, Vector3(0.3, 5.0, 0.3), w._m.iron, false), at + Vector3(0, 2.5, 0), Vector3.ZERO)
				_part(n, w.box(Vector3.ZERO, Vector3(3.0, 1.2, 0.1), w._m.cold, false), at + Vector3(0, 4.6, 0), Vector3(0, -a + PI * 0.5, 0))
				if k2 == 0:
					WDress.light_panel(w, n, at + Vector3(0, 4.6, 0.1), Vector3(2.8, 1.0, 0.06), Color(0.6, 0.85, 1.0), rr, 10.0)
		"hatches":
			# Round hatches flung open in the sand, dust still hanging over them
			var rr := RandomNumberGenerator.new()
			rr.seed = id * 41
			for k2 in 5:
				var a := TAU * k2 / 5.0 + rr.randf_range(-0.3, 0.3)
				var at := Vector3(cos(a), 0, sin(a)) * rr.randf_range(4.0, 11.0)
				at.y = w.terrain.height_at(p.x + at.x, p.z + at.z) - p.y
				_part(n, w.cyl(Vector3.ZERO, 0.9, 0.3, WDress.concrete(w), false), at + Vector3(0, 0.1, 0), Vector3.ZERO)
				_part(n, w.cyl(Vector3.ZERO, 0.62, 0.32, w._m.cold, false), at + Vector3(0, 0.12, 0), Vector3.ZERO)
				_part(n, w.cyl(Vector3.ZERO, 0.75, 0.08, w._m.rust, false), at + Vector3(0, 0.75, 0.75), Vector3(1.2, 0, 0))
				WDress.steam(n, at + Vector3(0, 0.4, 0), 1.0, 6)
		"herd":
			# A wide track of grass trodden flat, the way the herd went, and the bones of one that fell
			var rr := RandomNumberGenerator.new()
			rr.seed = id * 37
			var dir := rr.randf() * TAU
			for k2 in 7:
				var along := Vector3(cos(dir), 0, sin(dir)) * (k2 - 3) * 4.0 + Vector3(-sin(dir), 0, cos(dir)) * rr.randf_range(-2.5, 2.5)
				along.y = w.terrain.height_at(p.x + along.x, p.z + along.z) - p.y
				_part(n, w.box(Vector3.ZERO, Vector3(4.6, 0.06, rr.randf_range(2.0, 3.4)), w._m.soil, false), along + Vector3(0, 0.03, 0), Vector3(0, -dir + rr.randf_range(-0.2, 0.2), 0))
			var at := Vector3(1.5, w.terrain.height_at(p.x + 1.5, p.z + 1.0) - p.y + 0.06, 1.0)
			n.add_child(WDress.horse_skull(w, at, rr.randf() * TAU))
		"dustwall":
			# A caravan's wagon on its side, its lamp still lit, and a red wall of dust rolling over it
			_part(n, w.box(Vector3.ZERO, Vector3(2.0, 1.2, 3.6), w._m.darkwood, true), Vector3(0, 0.9, 0), Vector3(0, 0.3, 1.2))
			for s2 in [-1, 1]:
				_part(n, w.cyl(Vector3.ZERO, 0.55, 0.15, w._m.wood, false, -1.0, 10), Vector3(1.6, 0.55 + s2 * 0.2, 1.3 * s2), Vector3(0, 0.3, 0))
			_part(n, w.box(Vector3.ZERO, Vector3(0.8, 0.6, 0.8), w._m.cloth, true), Vector3(-2.4, 0.3, -1.1), Vector3(0, 0.4, 0))
			_part(n, w.box(Vector3.ZERO, Vector3(0.9, 0.7, 0.9), w._m.wood, true), Vector3(2.8, 0.35, -1.6), Vector3(0, 0.9, 0))
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(1.0, 0.6, 0.3)
			lamp.light_energy = 1.6
			lamp.omni_range = 12.0
			lamp.position = Vector3(-1.2, 1.6, 1.0)
			n.add_child(lamp)
			n.add_child(_dust_wall())
		"swarm":
			for k2 in 5:
				var a := TAU * k2 / 5.0
				_part(n, w.box(Vector3.ZERO, Vector3(0.7, 0.7, 0.7), w._m.cloth, false), Vector3(cos(a) * 3.0, 0.35, sin(a) * 3.0), Vector3(0, a, 0))
		"crew":
			# A sled on its side, its load in the snow, and the two of the crew crouched by it
			_part(n, w.box(Vector3.ZERO, Vector3(1.4, 0.5, 3.0), w._m.wood, true), Vector3(0, 0.45, 0), Vector3(0, 0.2, 1.2))
			_part(n, w.box(Vector3.ZERO, Vector3(0.1, 0.1, 3.4), w._m.iron, false), Vector3(0.75, 0.1, 0.2), Vector3(0, 0.2, 0))
			_part(n, w.box(Vector3.ZERO, Vector3(0.8, 0.6, 0.8), w._m.cloth, false), Vector3(-1.8, 0.3, 0.9), Vector3(0, 0.5, 0))
			_part(n, w.box(Vector3.ZERO, Vector3(0.7, 0.5, 0.7), w._m.wood, false), Vector3(-1.2, 0.25, -1.6), Vector3(0, 1.1, 0))
			var crew: Array = []
			for c2 in 2:
				var at2 := p + Vector3(1.6 + c2 * 1.1, 0, -0.8 + c2 * 1.4)
				at2.y = w.terrain.height_at(at2.x, at2.z)
				var f: Node3D = w.figure(at2, randf() * TAU, Color(0.3, 0.32, 0.36))
				for c in f.get_children():
					if c is MeshInstance3D:
						c.queue_free()
				var dressed := Figure.new().setup(Figure.townsman(id * 7 + c2, CREW_TOWN))
				dressed.arms_forward = false
				f.add_child(dressed)
				f.set_meta("fig", dressed)
				var body = f.get_meta("body") if f.has_meta("body") else null
				if body is CollisionObject3D:
					body.collision_layer = 0
				crew.append(f)
			extra.crew = crew
		"mirror":
			# A cache in the rocks, and a sheet of glass on a pole throwing the sun about
			_part(n, w.box(Vector3.ZERO, Vector3(1.2, 0.7, 0.8), w._m.rust, true), Vector3(0, 0.35, 0), Vector3.ZERO)
			_part(n, w.box(Vector3.ZERO, Vector3(0.12, 3.2, 0.12), w._m.darkwood, false), Vector3(1.6, 1.6, 0.4), Vector3.ZERO)
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.9, 0.95, 1.0)
			glass.metallic = 1.0
			glass.roughness = 0.05
			glass.emission_enabled = true
			glass.emission = Color(1.0, 0.95, 0.8)
			_part(n, w.box(Vector3.ZERO, Vector3(0.9, 0.7, 0.04), glass, false), Vector3(1.6, 3.2, 0.4), Vector3(0.4, 0.6, 0))
			var fl := OmniLight3D.new()
			fl.light_color = Color(1.0, 0.95, 0.8)
			fl.light_energy = 0.0
			fl.omni_range = 30.0
			fl.position = Vector3(1.6, 3.4, 0.6)
			n.add_child(fl)
			extra.flash = fl
			extra.glass = glass
		"thieves":
			# The stolen herd and two riders, running round the hill as the ghost herd runs round the bowl
			var herd := Node3D.new()
			n.add_child(herd)
			var hide := StandardMaterial3D.new()
			hide.albedo_color = Color(0.42, 0.3, 0.2)
			for h2 in 5:
				var hn := Node3D.new()
				herd.add_child(hn)
				hn.position = Vector3(float(h2 % 3 - 1) * 2.4, 0.0, -float(h2 / 3) * 3.2)
				_part(hn, w.box(Vector3.ZERO, Vector3(0.55, 0.7, 1.7), hide, false), Vector3(0, 1.35, 0), Vector3.ZERO)
				_part(hn, w.box(Vector3.ZERO, Vector3(0.3, 0.75, 0.35), hide, false), Vector3(0, 1.85, 0.85), Vector3(-0.6, 0, 0))
				_part(hn, w.box(Vector3.ZERO, Vector3(0.25, 0.3, 0.6), hide, false), Vector3(0, 2.2, 1.15), Vector3.ZERO)
				for lg in 4:
					_part(hn, w.box(Vector3.ZERO, Vector3(0.14, 1.0, 0.14), hide, false), Vector3(0.2 if lg % 2 == 0 else -0.2, 0.5, 0.65 if lg < 2 else -0.65), Vector3.ZERO)
				if h2 < 2:
					_part(hn, w.cyl(Vector3.ZERO, 0.22, 0.9, w._m.cloth, false), Vector3(0, 2.15, 0), Vector3.ZERO)
					_part(hn, w.sphere(Vector3.ZERO, 0.18, w._m.cloth, false), Vector3(0, 2.75, 0), Vector3.ZERO)
			var rr2 := RandomNumberGenerator.new()
			rr2.seed = id * 43
			extra.herd = herd
			extra.ang = rr2.randf() * TAU
			extra.dir = 1.0 if rr2.randf() < 0.5 else -1.0
			extra.centre = p
	if kind in CV_KINDS:
		extra.cv = caravan_of(id, p)
		extra.cond = 100.0
		extra.cond_told = 100.0
		extra.carters = _carters(n, id, p, str(extra.cv.from))
		var lbl := Label3D.new()
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.pixel_size = 0.008
		lbl.font_size = 40
		lbl.outline_size = 8
		lbl.position = Vector3(0, 3.4, 0)
		lbl.visibility_range_end = 90.0
		lbl.modulate = Color(0.95, 0.85, 0.6)
		n.add_child(lbl)
		extra.label = lbl
	if kind == "convoy":
		# One may rob it instead: rich pickings, but both towns hear of it
		var cid := id
		var ra: Area3D = w.interact_area(p + Vector3(0, 1.0, 0), 2.6, "Rob the caravan (both towns will hear of it)", func():
			w.shared("_rq_rob", [Net.me(), cid]), 0.0, false)
		n.set_meta("area", ra)
	if kind in ["star", "cache", "mirror"]:
		var eid := id
		# Close about the thing itself: the look ray finds no shape it starts inside, so a wide sphere (as it was,
		# 2.4 m) could only be used from a few steps back, never standing at the cache
		var a: Area3D = w.interact_area(p + Vector3(0, 0.6, 0), 1.2 if kind == "star" else 0.95, "Take it" if kind == "star" else "Open the cache", func():
			w.shared("_w_event_end", [eid, true, Net.me()]), 0.6, false)
		n.set_meta("area", a)
	active[id] = {"kind": kind, "pos": p, "left": CAMP_LAST if kind == "camp" else (CREW_LAST if kind == "crew" else (CV_LAST if kind in CV_KINDS else LAST)), "node": n, "done": false, "t": 0.0}
	active[id].merge(extra)
	if kind in CV_KINDS:
		_cv_label(active[id])
	if kind == "thieves":
		_herd_place(active[id])
	var me: Vector3 = w.player.global_position
	if not Net.dedicated:
		var said := "%s, %d m %s." % [say_for(kind, p, id), int(Vector2(p.x - me.x, p.z - me.z).length()), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(p.x, p.z))]
		if kind in CV_KINDS:
			var cv: Dictionary = active[id].cv
			said += " %s's %s, bound for %s, set upon by %s. Save the wagon before they take it." % [cv.master, WTowns.carts_of(cv.cargo), WPlaces.place_name(cv.to), CV_BY[kind]]
		w.hud.notify(said)
		w.sfx("bell", -10, null, 1.3)


## The word an event starts with: one of its kind's lines for the land where it is (SAYS), else its one say.
func say_for(kind: String, p: Vector3, id: int) -> String:
	var by: Dictionary = SAYS.get(kind, {})
	var land := land_key(p)
	var lines: Array = by.get(land, by.get("any", by.get("waste", [])))
	if lines.is_empty():
		return str(KINDS[kind].say)
	return str(lines[absi(id * 7 + int(w.day)) % lines.size()])


## The land an event's lines are of: a far land (by the shore or the far isle), else "waste".
func land_key(p: Vector3) -> String:
	var l: String = w.land_at(p)
	if OWN.has(l):
		return l
	if w.terrain:
		var key := str(w.terrain.isle_at(p.x, p.z, 1.2).get("key", ""))
		if OWN.has(key):
			return key
	return "waste"


## Every machine, each frame: a crew walks after the one leading it, the thieves run their ring, the mirror flashes.
func _process(delta: float) -> void:
	if w == null or not w.ready_world:
		return
	if not _leaving.is_empty():
		_leave_tick(delta)
	for id in active:
		var e: Dictionary = active[id]
		e.t = float(e.get("t", 0.0)) + delta
		match str(e.kind):
			"crew":
				_crew_walk(e, delta)
			"thieves":
				if not e.get("caught", false):
					e.ang = wrapf(float(e.ang) + float(e.dir) * WBowls.HERD_SPEED / THIEF_RING * delta, 0.0, TAU)
					_herd_place(e)
			"mirror":
				var fl = e.get("flash")
				if is_instance_valid(fl):
					var on: bool = fmod(float(e.t), 1.6) < 0.25 and not w.night
					fl.light_energy = 6.0 if on else 0.0
					(e.glass as StandardMaterial3D).emission_energy_multiplier = 8.0 if on else 0.2


## The crew: once their foes are down they get up, and walk after the nearest of the fellowship.
func _crew_walk(e: Dictionary, delta: float) -> void:
	if not e.get("follow", false):
		return
	var crew: Array = e.get("crew", [])
	for i in crew.size():
		var f = crew[i]
		if not is_instance_valid(f):
			continue
		var fp: Vector3 = f.global_position
		var lead = null
		var ld := CREW_FOLLOW
		for t in w.targets():
			var d := (t as Node3D).global_position.distance_to(fp)
			if d < ld:
				ld = d
				lead = t
		var fig = f.get_meta("fig") if f.has_meta("fig") else null
		if lead == null or ld < 2.5 + i * 1.5:
			if fig:
				fig.stride = 0.0
			continue
		var to: Vector3 = (lead as Node3D).global_position - fp
		to.y = 0.0
		var step := minf(CREW_SPEED * delta, to.length() - 2.0)
		var np := fp + to.normalized() * step
		np.y = w.terrain.height_at(np.x, np.z)
		f.global_position = np
		f.rotation.y = atan2(to.x, to.z)
		if fig:
			fig.stride = 1.0
			fig.walk += step * Figure.WALK_PER_M
	var f0 = crew[0] if not crew.is_empty() else null
	if is_instance_valid(f0):
		e.pos = f0.global_position


## Where the thieves are now on their ring.
func _herd_place(e: Dictionary) -> void:
	var c: Vector3 = e.centre
	var q := Vector2(c.x, c.z) + Vector2.from_angle(float(e.ang)) * THIEF_RING
	var hp := Vector3(q.x, w.terrain.height_at(q.x, q.y), q.y)
	e.pos = hp
	var h = e.get("herd")
	if is_instance_valid(h):
		h.global_position = hp
		h.rotation.y = -float(e.ang) - (0.0 if float(e.dir) > 0.0 else PI)


## Everyone: a step in an event, from the host (the crew get up; the striders come down; the thieves are caught).
func step(id: int, what: String, a: Array) -> void:
	if not active.has(id):
		return
	var e: Dictionary = active[id]
	var near: bool = not Net.dedicated and w.player and w.player.global_position.distance_to(e.pos) < 150.0
	match what:
		"cond":
			var was := float(e.get("cond", 100.0))
			e.cond = float(a[0])
			_cv_label(e)
			if near and e.has("cv"):
				if was > 50.0 and e.cond <= 50.0:
					w.hud.notify("%s's wagon is half broken. The carters are shouting for help." % e.cv.master)
				elif was > 25.0 and e.cond <= 25.0:
					w.hud.notify("%s's wagon will not hold much longer!" % e.cv.master)
		"saved":
			_cv_saved(id, e, near)
		"follow":
			e.follow = true
			if near:
				w.hud.notify("The crew get up. 'Rimefold is that way. Do not walk too fast.' Lead them home.")
		"ambush":
			e.sprung = true
			if near:
				w.hud.notify("It was bait. Striders come down off the rocks.")
		"caught":
			e.caught = true
			if a.size() > 0 and a[0] is Vector3:
				e.pos = a[0]
				var h = e.get("herd")
				if is_instance_valid(h):
					h.global_position = a[0]
			if near:
				w.hud.notify("You run them down. The thieves turn to fight for the herd.")


## The dust wall: a broad red cloud rolling across, thick about the caravan and thinning off to the sides.
func _dust_wall() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	var q := QuadMesh.new()
	q.size = Vector2(9, 9)
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = LesserSpeeb.smoke_tex()
	p.material_override = LesserSpeeb.soften(m)
	p.position = Vector3(-26, 4, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4, 4, 28)
	p.direction = Vector3(1, 0.05, 0)
	p.spread = 8.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 7.0
	var g := Gradient.new()
	g.set_color(0, Color(0.75, 0.32, 0.18, 0.0))
	g.set_color(1, Color(0.7, 0.3, 0.18, 0.0))
	g.add_point(0.2, Color(0.8, 0.36, 0.2, 0.55))
	g.add_point(0.8, Color(0.75, 0.34, 0.2, 0.45))
	p.color_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6))
	c.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 600.0
	p.name = "DustWall"
	return p


func _part(n: Node3D, mi: Node3D, at: Vector3, rot: Vector3) -> void:
	mi.reparent(n, false)
	mi.position = at
	mi.rotation = rot


## Everyone: it is done (or it faded). Those near when it was won share what it gives.
func end(id: int, won: bool, by: int) -> void:
	if not active.has(id):
		return
	var e: Dictionary = active[id]
	active.erase(id)
	if is_instance_valid(e.node):
		var a = e.node.get_meta("area") if e.node.has_meta("area") else null
		if a != null and is_instance_valid(a):
			a.queue_free()
		if won and e.has("cv") and by != -2 and not Net.dedicated:
			_cv_leave(e)   # it rolls on toward where it was bound, and is gone round the bend
		else:
			e.node.queue_free()
	# (Standing is the fellowship's, kept in the host's world: every machine adds it, wherever its pilgrim stands.
	# It used to be added only where the pilgrim was near, so the host's saved standing missed a friend's rescue.)
	var here: bool = not Net.dedicated and w.player != null and w.player.global_position.distance_to(e.pos) < 120.0
	var cv: Dictionary = e.get("cv", {})
	if not cv.is_empty() and w.towns:
		# Saved, its load comes in where it was bound, and is sold cheaper there; taken (or robbed), the town goes without
		if won and by != -2:
			w.towns.cargo_in(str(cv.to), str(cv.cargo))
			if e.kind != "convoy":   # (a convoy's two towns are glad of it below)
				var rb2 := int(w.rep.get(cv.to, 0))
				w.rep[cv.to] = rb2 + 1
				if not Net.dedicated:
					w.town_roads._honour_check(str(cv.to), rb2)
		else:
			w.towns.cargo_lost(str(cv.to))
			if here and by != -2:
				w.hud.notify("They have %s's wagon, load and all. %s will go short this week." % [cv.master, WPlaces.place_name(cv.to)])
	if won and e.kind == "convoy" and by != -2:
		# Saved: both towns are glad of it
		for tn in w.convoy_towns(e.pos):
			w.town_roads._w_safety(tn, WTownRoads.SAFETY_BAND, "")
			var rb := int(w.rep.get(tn, 0))
			w.rep[tn] = rb + 1
			if not Net.dedicated:
				w.town_roads._honour_check(tn, rb)
	if won and e.kind == "crew":
		# Brought home: Rimefold thinks better of whoever walked them in
		var rb := int(w.rep.get(CREW_TOWN, 0))
		w.rep[CREW_TOWN] = rb + 1
		if not Net.dedicated:
			w.town_roads._honour_check(CREW_TOWN, rb)
		if here:
			w.hud.notify("The crew's families come out to meet them at the gate.")
	if won and e.kind == "camp":
		# A raid camp broken: the nearest town's roads are much safer, and its folk know who did it
		var tn: String = w.town_roads.town_near(e.pos, WTownRoads.SAFETY_REACH + 300.0)
		if tn != "":
			w._bounty(tn, e.pos, by)
			w.town_roads._w_safety(tn, WTownRoads.SAFETY_CAMP, Net.name_of(by) if by > 0 and Net.online else (Net.my_name() if by == Net.me() or by < 0 else ""))
	if Net.dedicated or not won:
		return
	var near: bool = w.player.global_position.distance_to(e.pos) < 90.0 or by == Net.me()
	if not near:
		return
	var out := gives_for(str(e.kind), w.tier_at(e.pos), w.far_find(e.pos))
	if not cv.is_empty():
		var whole := float(e.get("cond", 100.0)) >= 75.0
		out.append([str(cv.cargo), WTowns.cargo_share(str(cv.cargo)) + (1 if whole else 0)])
	w.give(out)
	w.award("quest", 0.5)
	w.sfx("jingle_find", -6)
	if not cv.is_empty():
		w.hud.notify("%s: \"%s\" The load goes on to %s, and will be sold cheaper there." % [cv.master, thanks_for(e), WPlaces.place_name(cv.to)])
	else:
		w.hud.notify("%s: done." % KINDS[e.kind].name)


## The nearest event to a place, for What now and the compass; empty if none.
func nearest(p: Vector3) -> Dictionary:
	var best := {}
	var bd := INF
	for id in active:
		var d: float = active[id].pos.distance_to(p)
		if d < bd:
			bd = d
			best = active[id]
	return best


# ------------------------------------------------------------------ caravans set upon

## Whose a caravan set upon is, what it carries, and where it was going: {master, cargo, from, to}. Worked out from
## its id and place alone, so every machine knows it without being told. On an old road, it is going from one of the
## road's towns to the other; off the roads, between the two towns nearest.
func caravan_of(id: int, p: Vector3) -> Dictionary:
	var a := ""
	var b := ""
	var bd := CV_ROAD
	var q := Vector2(p.x, p.z)
	for r in WPlaces.roads:
		var pts := PackedVector2Array(r[2])
		for i in pts.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1]).distance_to(q)
			if d < bd:
				bd = d
				a = str(r[0])
				b = str(r[1])
	if a == "" or not WPlaces.SETTLEMENTS.has(a) or not WPlaces.SETTLEMENTS.has(b):
		var two: Array = w.convoy_towns(p)
		a = str(two[0])
		b = str(two[1]) if two.size() > 1 else str(two[0])
	if id % 2 == 1:
		var t := a
		a = b
		b = t
	var ff: String = w.far_find(p)
	var cargo: String = ff if ff != "" else WTowns.cargo_of(w, a)
	if not Items.DB.has(cargo):
		cargo = "cloth"
	return {"master": WTowns.master_for(land_key(p), hash("cvmaster:%d" % id)), "cargo": cargo, "from": a, "to": b}


## A spot on an old road 140 to 300 m from a place, or INF where none runs near enough.
func _road_spot(from: Vector3, attempt: int) -> Vector2:
	var q := Vector2(from.x, from.z)
	var spots: Array = []
	for r in WPlaces.roads:
		var pts := PackedVector2Array(r[2])
		for i in pts.size() - 1:
			var seg := pts[i].distance_to(pts[i + 1])
			var n := maxi(1, int(seg / 20.0))
			for k in n:
				var s2 := pts[i].lerp(pts[i + 1], (float(k) + 0.5) / float(n))
				var d := s2.distance_to(q)
				if d >= 140.0 and d <= 300.0:
					spots.append(s2)
	if spots.is_empty():
		return Vector2.INF
	return spots[(randi() + attempt) % spots.size()]


## The two carters crouched by the wagon, in their town's dress. They take no shots and stop none.
func _carters(n: Node3D, id: int, p: Vector3, town: String) -> Array:
	var out: Array = []
	for c2 in 2:
		var at2 := p + Vector3(-1.7 - c2 * 0.9, 0, -0.6 + c2 * 1.5)
		at2.y = w.terrain.height_at(at2.x, at2.z)
		var dressed := Figure.new().setup(Figure.townsman(id * 11 + c2, town))
		dressed.arms_forward = false   # (held out with nothing in the hands, they looked like sleepwalkers: 0.53 playtest)
		n.add_child(dressed)
		dressed.global_position = at2
		dressed.rotation.y = randf() * TAU
		out.append(dressed)
	return out


## Everyone: the caravan's foes are down. It stays where it stood, its carters come round, and a word with them at
## the wagon (or, left long enough, the host) sends it on its way; a convoy can no longer be robbed.
func _cv_saved(id: int, e: Dictionary, near: bool) -> void:
	if e.get("saved", false):
		return
	e.saved = true
	e.left = CV_SAVED_WAIT
	if not is_instance_valid(e.node):
		return
	var old = e.node.get_meta("area") if e.node.has_meta("area") else null
	if old != null and is_instance_valid(old):
		old.queue_free()
	var eid := id
	var a: Area3D = w.interact_area(e.pos + Vector3(0, 1.0, 0), 2.6, "Speak with %s, and see the wagon on its way" % e.cv.master, func():
		w.shared("_w_event_end", [eid, true, Net.me()]), 0.0, false)
	e.node.set_meta("area", a)
	for f in e.get("carters", []):
		if is_instance_valid(f) and not Net.dedicated and w.player:
			var to: Vector3 = w.player.global_position - (f as Node3D).global_position
			(f as Node3D).rotation.y = atan2(to.x, to.z)
	_cv_label(e)
	if near:
		w.hud.notify("The last of them is down. %s waves you over to the wagon." % e.cv.master)


## The caravan goes on (won): the wagon and its carters roll away toward the town it was bound for, over
## CV_LEAVE_S, then are gone. Each machine its own.
var _leaving: Array = []

func _cv_leave(e: Dictionary) -> void:
	var n: Node3D = e.node
	var lbl = e.get("label")
	if is_instance_valid(lbl):
		lbl.queue_free()
	for ch in n.get_children():
		if ch is Node3D and (ch as Node3D).position.y > 40.0:
			ch.queue_free()   # (the smoke over it: the trouble is over)
		elif ch is Node3D and absf((ch as Node3D).rotation.z - 0.25) < 0.01:
			(ch as Node3D).rotation.z = 0.0   # (the wagon set back on its wheels)
	var to := WPlaces.spos(str(e.cv.to))
	var d := Vector2(to.x - n.global_position.x, to.y - n.global_position.z).normalized()
	if d == Vector2.ZERO:
		d = Vector2(0, 1)
	_leaving.append({"node": n, "dir": d, "t": 0.0, "carters": e.get("carters", [])})


func _leave_tick(delta: float) -> void:
	for l in _leaving.duplicate():
		var n = l.node
		l.t = float(l.t) + delta
		if not is_instance_valid(n) or float(l.t) >= CV_LEAVE_S:
			if is_instance_valid(n):
				n.queue_free()
			_leaving.erase(l)
			continue
		var d: Vector2 = l.dir
		var step := CV_LEAVE_SPEED * minf(1.0, float(l.t) / 2.0) * delta   # (it takes a moment to get going)
		var np: Vector3 = (n as Node3D).global_position + Vector3(d.x, 0, d.y) * step
		np.y = w.terrain.height_at(np.x, np.z)
		(n as Node3D).global_position = np
		(n as Node3D).rotation.y = lerp_angle((n as Node3D).rotation.y, atan2(d.x, d.y), minf(1.0, delta * 1.5))   # (the wagon's length is along its z)
		for f in l.carters:
			if is_instance_valid(f):
				var fp: Vector3 = (f as Node3D).global_position
				(f as Node3D).global_position = Vector3(fp.x, w.terrain.height_at(fp.x, fp.z), fp.z)
				(f as Node3D).global_rotation.y = atan2(d.x, d.y)
				f.stride = 1.0
				f.walk += step * Figure.WALK_PER_M


## The words over the wagon: whose it is, where it is bound, and what is left of it.
func _cv_label(e: Dictionary) -> void:
	var lbl = e.get("label")
	if not is_instance_valid(lbl) or not e.has("cv"):
		return
	var c := float(e.get("cond", 100.0))
	(lbl as Label3D).text = "%s's caravan, for %s\nWagon %d%%" % [e.cv.master, WPlaces.place_name(e.cv.to), int(ceil(c))]
	if e.get("saved", false):
		(lbl as Label3D).text = "%s's caravan, for %s\nSafe: speak with them" % [e.cv.master, WPlaces.place_name(e.cv.to)]
		(lbl as Label3D).modulate = Color(0.75, 0.95, 0.7)
		return
	(lbl as Label3D).modulate = Color(0.95, 0.85, 0.6) if c > 50.0 else (Color(1.0, 0.6, 0.3) if c > 25.0 else Color(1.0, 0.35, 0.25))


## What an event is called on the map and in What now: a caravan set upon by whose it is.
func title_of(e: Dictionary) -> String:
	if e.has("cv"):
		return "%s's caravan, set upon" % e.cv.master
	return str(KINDS[e.kind].name)


## What What now says of it: for a caravan, where it was bound and how long its wagon will hold.
func goal_text(e: Dictionary) -> String:
	if e.has("cv") and e.get("saved", false):
		return "%s's wagon is safe. Speak with them at the wagon to see it on its way to %s." % [e.cv.master, WPlaces.place_name(e.cv.to)]
	if e.has("cv"):
		return "%s for %s, set upon by %s. The wagon holds at %d%%: kill them before they take it." % [
			WTowns.carts_of(e.cv.cargo).capitalize(), WPlaces.place_name(e.cv.to), CV_BY.get(e.kind, "raiders"), int(ceil(float(e.get("cond", 100.0))))]
	return "Go now: it will not wait long."


const THANKS := ["You came. Most don't.", "I'll tell them at the gate who kept the road.", "Take your share. You earned it twice.",
	"Another wagon home. Speeb saw that.", "I had my knife out for the last of them. Thank you."]

func thanks_for(e: Dictionary) -> String:
	var c := float(e.get("cond", 100.0))
	if c < 25.0:
		return "Held together with rope and prayer, but it rolls. Thank you."
	return str(THANKS[absi(hash(str(e.cv.master)) + int(w.day)) % THANKS.size()])
