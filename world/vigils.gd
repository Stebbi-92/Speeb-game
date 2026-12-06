class_name WVigils
extends RefCounted
## What comes for a beacon's flame while its vigil is kept. Each fire draws its waves from the land it stands
## in and the danger there (the land's own forms, as forms_at gives them), so each vigil feels like its land.
## The first stays gentle: it is most pilgrims' first fight. A bowl the Mouth has fouled (fires six to eight,
## and the ninth) sends a wave of the drowned up out of the dark now and then, wet from the deep. The ninth's
## great one is WMouth's.

const GENTLE := ["rusher", "rusher", "spitter", "swarm", "swarm", "spider"]
## Forms that do not run at a bowl: the watched-or-not ones and the hovering discs
const SKIP := ["harrow", "unseen", "saucer", "box_cat", "stranger"]
const HEAVY_HP := 200.0   ## a form this strong leads a wave (one at most), never fills it
## What climbs up to a fouled bowl: the drowned and the kelp-wound, and in the worst ground the grey horses too
const FOULED := ["drowned", "drowned", "kelp_drowner"]
const FOULED_DEEP := ["kelp_drowner", "kelp_drowner", "drowned", "nykur"]
const FOULED_EVERY := 3   ## every third wave at a fouled bowl comes up out of the dark


## Every kind this beacon's vigil may send (the fouled ones aside).
static func roster(w, i: int) -> Array:
	if i == 0:
		return GENTLE
	var all: Array = w.forms_at(w.beacon_nodes[i].pos)
	var out: Array = all.filter(func(k): return not k in SKIP)
	return out if not out.is_empty() else GENTLE


static func is_fouled(w, i: int) -> bool:
	return i == 8 or w.fouled(i)


static func fouled_kinds(w, i: int) -> Array:
	return FOULED_DEEP if w.tier_at(w.beacon_nodes[i].pos) >= 4 else FOULED


## Whether wave number k of this vigil is one of the fouled.
static func fouled_wave(w, i: int, k: int) -> bool:
	return is_fouled(w, i) and k % FOULED_EVERY == FOULED_EVERY - 1


## The kinds of one wave of n: at most one heavy to lead it (in the harder ground), the rest the land's lighter
## forms; or, at a fouled bowl now and then, all of them drowned.
static func wave(w, i: int, n: int, k: int) -> Array:
	if fouled_wave(w, i, k):
		var fk := fouled_kinds(w, i)
		var out: Array = []
		for j in n:
			out.append(fk[randi() % fk.size()])
		return out
	var r := roster(w, i)
	var heavy: Array = r.filter(func(x): return float(w._form_spec(x).get("hp", 0.0)) >= HEAVY_HP)
	var light: Array = r.filter(func(x): return not x in heavy)
	if light.is_empty():
		light = r
	var out: Array = []
	if not heavy.is_empty() and n >= 2 and w.tier_at(w.beacon_nodes[i].pos) >= 3 and randf() < 0.5:
		out.append(heavy[randi() % heavy.size()])
	while out.size() < n:
		out.append(light[randi() % light.size()])
	return out


## The chance a wave brings an Ash Lion behind it: the ninth's as it always was, and the worst ground a little.
static func elite_chance(w, i: int) -> float:
	if i == 8:
		return 0.35
	return 0.12 if w.tier_at(w.beacon_nodes[i].pos) >= 4 else 0.0
