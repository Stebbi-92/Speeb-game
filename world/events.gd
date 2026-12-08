class_name WEvents
extends Node
## Roaming events: every few minutes something happens somewhere near the fellowship, a short goal
## between the long ones. A caravan cries for help, a star falls, a cache is found, a swarm gathers.
## The host decides where and when; everyone sees it on the compass and shares what it gives.

const EVERY := Vector2(300.0, 540.0)   ## seconds between events (host)
const LAST := 420.0                    ## an event left alone fades after this long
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
}
## Each far land's own event, only where it starts on that land.
const OWN := {"frost": "geysers", "sun": "dustwall", "steppe": "herd", "quiet": "lightsout", "domes": "hatches"}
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
			w.shared("_w_event_end", [id, false, -1])
			if e.kind in ["caravan", "swarm", "convoy", "dustwall"] and _alive(e) > 0:
				var tn: String = w.town_near(e.pos, w.SAFETY_REACH + 200.0)
				if tn != "":
					w.shared("_w_safety", [tn, -w.SAFETY_FLED, ""])
				_dig_in(e.pos)
			continue
		if e.kind in ["caravan", "swarm", "camp", "convoy", "geysers", "lightsout", "hatches", "herd", "dustwall"] and e.has("foes") and e.foes.size() > 0:
			if _alive(e) == 0:
				w.shared("_w_event_end", [id, true, -1])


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
	# Each far land has its own (see OWN): on the Frostmark, the vents wake
	for own in OWN.values():
		kinds.erase(own)
	var at_land: String = w.land_at(from)
	if not OWN.has(at_land):
		at_land = str(w.terrain.isle_at(from.x, from.z, 1.2).get("key", ""))   # the far isles have no land of their own
	if OWN.has(at_land) and randf() < 0.5:
		kinds = [OWN[at_land]]
	var kind: String = kinds[randi() % kinds.size()]
	for attempt in 30:
		var a := randf() * TAU
		var d := randf_range(140.0, 300.0)
		var x: float = from.x + cos(a) * d
		var z: float = from.z + sin(a) * d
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
			"swarm":
				for k in WCrowd.scale(w, randi_range(4, 6)):
					var f = w._spawn_one("box_cat", p, 3.0, 12.0, true)
					if f:
						e.foes.append(f)
			"geysers":
				for k in WCrowd.scale(w, randi_range(4, 6)):
					var f = w._spawn_one("geyser_wight" if k % 3 != 2 else "rime_walker", p, 3.0, 12.0, true)
					if f:
						e.foes.append(f)
			"lightsout":
				var dark: Array = ["flicker", "flicker", "archivist_hand", "glass_crawler"]
				for k in WCrowd.scale(w, randi_range(4, 6)):
					var f = w._spawn_one(dark[k % dark.size()], p, 3.0, 12.0, true)
					if f:
						e.foes.append(f)
			"hatches":
				for k in WCrowd.scale(w, randi_range(5, 7)):
					var f = w._spawn_one("tunnel_unlit" if k % 3 != 2 else "unlit_gun", p, 2.0, 12.0, true)
					if f:
						e.foes.append(f)
			"herd":
				# The herd itself (each ghost brings its own few), and the stalkers that run in the grass beside it
				for k in randi_range(1, 2):
					var f = w._spawn_one("herd_ghost", p, 6.0, 14.0, true)
					if f:
						e.foes.append(f)
				for k in WCrowd.scale(w, randi_range(2, 4)):
					var f = w._spawn_one("grass_stalker" if k % 3 != 2 else "howler", p, 4.0, 14.0, true)
					if f:
						e.foes.append(f)
			"dustwall":
				# They come out of the dust, from all round the caravan
				var dust := ["canyon_strider", "dust_choir", "gaunt", "canyon_strider", "saltrifle"]
				for k in WCrowd.scale(w, randi_range(4, 6)):
					var f = w._spawn_one(dust[k % dust.size()], p, 12.0, 22.0, true)
					if f:
						e.foes.append(f)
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
			_part(n, w.cyl(Vector3.ZERO, 4.0, 0.3, w._m.darkstone, false, 3.2, 14), Vector3(0, 0.0, 0), Vector3.ZERO)
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(0.7, 0.9, 1.0)
			glow.emission_enabled = true
			glow.emission = Color(0.6, 0.85, 1.0)
			glow.emission_energy_multiplier = 3.0
			_part(n, w.sphere(Vector3.ZERO, 0.9, glow, true, 0.8), Vector3(0, 0.5, 0), Vector3.ZERO)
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
	if kind == "convoy":
		# One may rob it instead: rich pickings, but both towns hear of it
		var cid := id
		var ra: Area3D = w.interact_area(p + Vector3(0, 1.0, 0), 2.6, "Rob the caravan (both towns will hear of it)", func():
			w.shared("_rq_rob", [Net.me(), cid]), 0.0, false)
		n.set_meta("area", ra)
	if kind in ["star", "cache"]:
		var eid := id
		var a: Area3D = w.interact_area(p + Vector3(0, 1.0, 0), 2.4, "Take it" if kind == "star" else "Open the cache", func():
			w.shared("_w_event_end", [eid, true, Net.me()]), 0.6, false)
		n.set_meta("area", a)
	active[id] = {"kind": kind, "pos": p, "left": CAMP_LAST if kind == "camp" else LAST, "node": n, "done": false}
	var me: Vector3 = w.player.global_position
	if not Net.dedicated:
		w.hud.notify("%s, %d m %s." % [k.say, int(Vector2(p.x - me.x, p.z - me.z).length()), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(p.x, p.z))])
		w.sfx("bell", -10, null, 1.3)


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
	LesserSpeeb.soften(m)
	p.material_override = m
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
		e.node.queue_free()
	if won and e.kind == "convoy" and by != -2:
		# Saved: both towns are glad of it
		for tn in w.convoy_towns(e.pos):
			w._w_safety(tn, w.SAFETY_BAND, "")
			if w.player and w.player.global_position.distance_to(e.pos) < 120.0 and not Net.dedicated:
				var rb := int(w.rep.get(tn, 0))
				w.rep[tn] = rb + 1
				w._honour_check(tn, rb)
	if won and e.kind == "camp":
		# A raid camp broken: the nearest town's roads are much safer, and its folk know who did it
		var tn: String = w.town_near(e.pos, w.SAFETY_REACH + 300.0)
		if tn != "":
			w._bounty(tn, e.pos, by)
			w._w_safety(tn, w.SAFETY_CAMP, Net.name_of(by) if by > 0 and Net.online else (Net.my_name() if by == Net.me() or by < 0 else ""))
	if Net.dedicated or not won:
		return
	var near: bool = w.player.global_position.distance_to(e.pos) < 90.0 or by == Net.me()
	if not near:
		return
	var out := gives_for(str(e.kind), w.tier_at(e.pos), w.far_find(e.pos))
	w.give(out)
	w.award("quest", 0.5)
	w.sfx("jingle_find", -6)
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
