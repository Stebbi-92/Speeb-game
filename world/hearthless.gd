class_name WHearthless
## Where the Hearthless are met (bible, Peoples and factions: "One waits alone at a ford, a pass or a broken bridge.
## A few lie in wait at a road bend. A group camps at an unsafe landmark, such as a wreck or a dead caravanserai,
## and holds it until it is cleared. A band of four to eight roams across a land."):
##   - on the open road (Wasteland._road_event), some of what would have been forms crossing or a caravan's last
##     stand is the Hearthless instead (ROAD_SHARE): one alone, waiting where the road crosses water if a ford is
##     near; a few lying in wait off the road; or a roaming band crossing the land;
##   - some of the old wrecks and cold camps (CAMP_KINDS, one in CAMP_ONE_IN, the same in every world of a seed) are
##     held by a group; it is there whenever one comes near until it is cleared, and once cleared it stays clear
##     (saved in the world's flags);
##   - one that lies in wait stands still until it sees someone or is hit (LesserSpeeb._think, meta "ambush"); a
##     roaming band walks one way across the land together (meta "roam"); every group shares a band (meta "band"),
##     and its knifemen and spearmen hang back until the band's guns are down (FoeTactics.hold_back).
## The host decides all of it; everyone else sees the foes as any others.

## Who keeps back and shoots: mostly guns from before the fall, and now and then one whose gun failed, with a bow
const GUNS := ["hl_rifle", "hl_rifle", "hl_rifle", "hl_pistol", "hl_pistol", "hl_pistol", "hl_shot", "hl_shot", "hl_bow"]
## (0.52, the systems review F1) Before the first fire the Hearthless carry no rifles: a pilgrim with a green hand, a
## pump gun and a pistol meets them at pistol and shotgun range, never from a hundred metres off. Rifles come with the
## first fire, when the armoury opens the long guns and their sights.
const GUNS_EARLY := ["hl_pistol", "hl_pistol", "hl_pistol", "hl_shot", "hl_shot", "hl_bow"]
const CLOSE := ["hl_knife", "hl_spear"]
const ROAD_SHARE := 0.4        ## of the road's forms crossing and caravans set upon, the share that are the Hearthless
const FORD_NEAR := 260.0       ## a lone one waits at a ford this near the road's spot instead
const CAMP_KINDS := ["wreck", "camp"]
const CAMP_ONE_IN := 3         ## of those landmarks, one in this many is held
const CAMP_WAKE := 120.0       ## the camp's people are there when someone comes this near...
const CAMP_SLEEP := 260.0      ## ...and go back to being only a camp when everyone is this far again
const CAMP_N := [3, 5]

static var _bands := 0
static var camps := {}         ## (host) ruin id -> {foes, slain} while its people are about
static var _camp_t := 0.0


## Who is in a group of n: guns, and in a group of three or more one or two who carry a knife or a spear.
static func roster(rr: RandomNumberGenerator, n: int, early := false) -> Array:
	var close := 0
	if n >= 4:
		close = 1 + (1 if rr.randf() < 0.4 else 0)
	elif n == 3 and rr.randf() < 0.5:
		close = 1
	var out := []
	var guns: Array = GUNS_EARLY if early else GUNS
	for i in n - close:
		out.append(guns[rr.randi() % guns.size()])
	for i in close:
		out.append(CLOSE[rr.randi() % CLOSE.size()])
	return out


## No fire lit yet anywhere (the waste's first stretch): see GUNS_EARLY.
static func early(w) -> bool:
	return w != null and w.has_method("most_lit") and int(w.most_lit()) < 1


static func _new_band() -> int:
	_bands += 1
	return _bands


## Sets a group going as one band: which band, and how it waits or goes.
static func _bind(foes: Array, band: int, how: String, roam := Vector3.ZERO) -> Array:
	var out := []
	for f in foes:
		if f == null or not is_instance_valid(f):
			continue
		f.set_meta("band", band)
		f.set_meta("hearthless", true)
		match how:
			"wait":
				f.set_meta("ambush", true)
			"roam":
				f.set_meta("roam", roam)
		out.append(f)
	for f in out:
		f.set_meta("band_n", out.size())   # (how many they were: FoeCare.loss)
	return out


## Met on the road at `at` (seen from `seen_from`): one alone at a ford or on the road, a few lying in wait, or a
## band crossing. Returns the road sign's kind ("hl_lone", "hl_wait", "hl_band"); the band is tracked as the road's
## other bands are (Wasteland._track_band: it fades if left, and counts toward the town's roads when put down).
static func meet(w, at: Vector3, seen_from: Vector3, rr: RandomNumberGenerator) -> String:
	var roll := rr.randf()
	var made := []
	var how := ""
	if roll < 0.3:
		how = "hl_lone"
		var spot := at
		for ru in w.ruins:
			if str(ru.kind) == "ford" and (ru.pos as Vector3).distance_to(seen_from) < FORD_NEAR and (ru.pos as Vector3).distance_to(seen_from) > 50.0:
				spot = ru.pos
				break
		made = _bind([w._spawn_near((["hl_pistol", "hl_shot", "hl_shot"] if early(w) else ["hl_rifle", "hl_rifle", "hl_shot"])[rr.randi() % 3], spot, 1.0, 4.0, true)], _new_band(), "wait")
		at = spot
	elif roll < 0.65:
		how = "hl_wait"
		var n := 2 + rr.randi() % 3
		var group := []
		# Off the road to either side, a little apart, waiting
		var across := (at - seen_from).cross(Vector3.UP).normalized()
		var ks := roster(rr, n, early(w))
		for i in ks.size():
			group.append(w._spawn_near(ks[i], at + across * (8.0 if i % 2 == 0 else -8.0), 1.0, 5.0, true))
		made = _bind(group, _new_band(), "wait")
	else:
		how = "hl_band"
		var n := int(WCrowd.scale_near(w, seen_from, 4 + rr.randi() % 5))
		var way := (at - seen_from).cross(Vector3.UP).normalized() * (1.0 if rr.randf() < 0.5 else -1.0)
		var group := []
		for k in roster(rr, maxi(int(n), 4), early(w)):
			group.append(w._spawn_near(k, at, 2.0, 9.0, true))
		made = _bind(group, _new_band(), "roam", way)
	if w.has_method("_track_band"):
		w._track_band(at, made)
	return how


# ---------------------------------------------------------------- camps at unsafe landmarks

## Whether a landmark is held by the Hearthless (the same in every world of a seed), and not yet cleared.
static func held(w, ru: Dictionary) -> bool:
	if not str(ru.get("kind", "")) in CAMP_KINDS or ru.has("far"):
		return false
	if w.flags.has("hl_clear_" + str(ru.id)):
		return false
	return absi(hash(str(ru.id) + ":hearthless:" + str(w.world_seed))) % CAMP_ONE_IN == 0


## (host) Every few seconds: the people of a held camp are there when someone comes near it, and leave when all have
## gone far; once all of them are put down, the camp is cleared for good and what they kept is left to share.
static func tick(w, step: float) -> void:
	if not Net.authority():
		return
	_camp_t -= step
	if _camp_t > 0.0:
		return
	_camp_t = 3.0
	var tg: Array = w.targets()
	for ru in w.ruins:
		var id := str(ru.id)
		var pos: Vector3 = ru.pos
		var near := INF
		for t in tg:
			near = minf(near, (t.global_position as Vector3).distance_to(pos))
		if camps.has(id):
			var c: Dictionary = camps[id]
			var alive: Array = (c.foes as Array).filter(func(f): return is_instance_valid(f) and f.is_alive())
			if alive.is_empty():
				camps.erase(id)
				var down := (c.foes as Array).filter(func(f): return is_instance_valid(f) and (f.hp <= 0.0 or f.has_meta("beaten"))).size()
				if int(c.slain) + down > 0:
					_cleared(w, ru)
				continue
			if near > CAMP_SLEEP:
				for f in alive:
					f.die(false)
				camps.erase(id)
			continue
		if near < CAMP_WAKE and near > 25.0 and held(w, ru):
			var rr := RandomNumberGenerator.new()
			rr.randomize()
			var group := []
			for k in roster(rr, rr.randi_range(CAMP_N[0], CAMP_N[1]), early(w)):
				group.append(w._spawn_one(k, pos, 4.0, 13.0, true))
			var made := _bind(group, _new_band(), "wait")
			if not made.is_empty():
				var c := {"foes": made, "slain": 0}
				camps[id] = c
				for f in made:
					f.tree_exiting.connect(func():
						if f.hp <= 0.0 or f.has_meta("beaten"):
							c.slain = int(c.slain) + 1)


static func _cleared(w, ru: Dictionary) -> void:
	w.flags["hl_clear_" + str(ru.id)] = true
	var rr := RandomNumberGenerator.new()
	rr.randomize()
	w.drop_for_each(ru.pos + Vector3(1.5, 0.5, 0), func(): return Items.roll("camp", 2, rr) + Items.roll("caravan", 2, rr))
	w.shared("_w_note", ["The Hearthless at %s are gone. The camp is clear." % str(ru.get("name", "the camp"))])
