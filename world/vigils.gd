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
## How many of a vigil's forms may be up at once, for one keeper (more for more keepers): the first, the next
## seven, the ninth. A wave never takes the bowl past it (0.42: one used to land on top of a full field).
const AT_ONCE := [6, 8, 9]
## A wave's size: a few, and one more for each four nights gone, up to four more (0.42: it grew without end,
## so a late vigil sent a dozen at a time).
const WAVE_BASE := [2, 3, 3]
const WAVE_PER_NIGHT := 0.25
const WAVE_GROW_MAX := 4
const HEAVY_CHANCE := 0.35  ## in the harder ground, the chance a heavy leads a wave
const LIONS_MAX := 2        ## Ash Lions to one vigil at most (the ninth aside)
const MEND_AT := 10.0       ## a keeper this close to a burning bowl mends faster than in the open
const MEND_RATE := 1.5      ## health a second there (a fire's is 3, the open's 0.6)


static func _band(i: int) -> int:
	return 0 if i == 0 else (2 if i == 8 else 1)


## How many forms a wave of this vigil sends, for one keeper, after so many nights.
static func wave_size(i: int, nights: int) -> int:
	return WAVE_BASE[_band(i)] + mini(int(nights * WAVE_PER_NIGHT), WAVE_GROW_MAX)


## How many of this vigil's forms may be up at once, for one keeper.
static func at_once(i: int) -> int:
	return AT_ONCE[_band(i)]


## Whether a pilgrim here is keeping a burning vigil: the night's own rounds pass them by (0.42), for the
## vigil's waves are the night's whole weight there. Out of the bowl's reach the night is as it was.
static func keeping(w, p: Vector3) -> bool:
	for i in w.vigils:
		if int(i) < w.beacon_nodes.size() and (w.beacon_nodes[int(i)].pos as Vector3).distance_to(p) < w.VIGIL_NEAR:
			return true
	return false


## Whether a pilgrim here stands at a burning bowl, close enough to mend by its flame (MEND_RATE).
static func at_bowl(w, p: Vector3) -> bool:
	for i in w.vigils:
		if int(i) < w.beacon_nodes.size() and (w.beacon_nodes[int(i)].pos as Vector3).distance_to(p) < MEND_AT:
			return true
	return false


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
	if not heavy.is_empty() and n >= 2 and w.tier_at(w.beacon_nodes[i].pos) >= 3 and randf() < HEAVY_CHANCE:
		out.append(heavy[randi() % heavy.size()])
	while out.size() < n:
		out.append(light[randi() % light.size()])
	return out


## The chance a wave brings an Ash Lion behind it: the ninth's as it always was, and the worst ground a little.
static func elite_chance(w, i: int) -> float:
	if i == 8:
		return 0.35
	return 0.12 if w.tier_at(w.beacon_nodes[i].pos) >= 4 else 0.0


static var _lion := {}   ## host: vigil (beacon) -> Ash Lions come to it so far

## Whether wave k of this vigil brings an Ash Lion. Outside the ninth, LIONS_MAX at most to a vigil (0.42).
static func lion(w, i: int, k: int) -> bool:
	if k == 0:
		_lion.erase(i)
	if i != 8 and int(_lion.get(i, 0)) >= LIONS_MAX:
		return false
	if randf() >= elite_chance(w, i):
		return false
	_lion[i] = int(_lion.get(i, 0)) + 1
	return true


## Testing aid (call=debug_vigilload): the load a keeper meets at a few beacons, by day and by night, after a
## dozen nights, alone and as a pair (a pretend fellowship). The keeper stands at the bowl and deals DEBUG_DPS a
## second for each keeper to the nearest form, healed as it goes: what came, how many at once, and the harm taken
## for each keeper. A measure, not a pass or fail.
const DEBUG_DPS := 90.0   ## (debug_load) what the keeper deals a second: a fair rifle, mostly on target

static func debug_load(w) -> void:
	while not w.ready_world:
		await w.get_tree().create_timer(1.0).timeout
	w.player.max_health = 1000000.0
	w.player.health = w.player.max_health
	Engine.time_scale = 4.0
	for sc in [[0, false, 1], [0, true, 1], [2, false, 1], [2, true, 1], [6, true, 1], [0, false, 2], [0, true, 2], [2, true, 2]]:
		var i: int = sc[0]
		var at_night: bool = sc[1]
		var keepers: int = sc[2]
		WCrowd.fake = keepers if keepers > 1 else 0
		for e in w.enemies:
			if is_instance_valid(e):
				e.die(false)
		await w.get_tree().create_timer(0.5).timeout
		var b: Vector3 = w.beacon_nodes[i].pos
		w.nights = 12
		w.clock = 22.0 if at_night else 12.0
		w._round_n = 0
		w._round_live = false
		w._wave_t = 0.0
		w.player.place(b + Vector3(0, 2.5, 6), 0.0)
		await w.get_tree().create_timer(1.0).timeout
		w.vigils[i] = 1000.0
		w._vigil_waves[i] = 0
		w._vigil_t = 0.0
		var t0 := Time.get_ticks_msec()
		var seen := {}
		var hp := 0.0
		var most := 0
		var harm := 0.0
		var heavy := 0
		var lions := 0
		while (Time.get_ticks_msec() - t0) / 1000.0 * Engine.time_scale < 90.0:
			var now := 0
			for e in w.enemies:
				if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(b) < 130.0:
					now += 1
					if not seen.has(e.get_instance_id()):
						seen[e.get_instance_id()] = e.kind
						hp += e.max_hp
						if float(w._form_spec(e.kind).get("hp", 0.0)) >= HEAVY_HP:
							heavy += 1
						if e.kind == "elite":
							lions += 1
			most = maxi(most, now)
			# The keeper fights back: so much harm a second to the nearest form within 45 paces
			var near_e = null
			var nd := 45.0
			for e in w.enemies:
				if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(w.player.global_position) < nd:
					nd = e.global_position.distance_to(w.player.global_position)
					near_e = e
			if near_e:
				near_e.hurt(DEBUG_DPS * keepers * 0.25, Vector3.ZERO)
			harm += w.player.max_health - w.player.health
			w.player.health = w.player.max_health
			await w.get_tree().create_timer(0.25).timeout
		w.vigils.erase(i)
		print("VIGILFIGHT keepers=%d beacon=%d tier=%d reach=%d night=%s came=%d most_at_once=%d hp=%.0f heavy=%d lions=%d harm=%.0f" % [keepers, i + 1, w.tier_at(b), w.reach_band(b), w.night, seen.size(), most, hp, heavy, lions, harm / keepers])
	WCrowd.fake = 0
	Engine.time_scale = 1.0
	w.get_tree().quit()
