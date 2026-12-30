class_name WShells
## The buildings that stand outside the towns' walls and alone in the open waste, drawn in code from the towns' own
## kits (WTownKit; building step 4: nothing bought is left). Farmsteads about each town are its own houses, facing it;
## the lone houses in the open waste are empty ones in the style of the town nearest, a landmark seen from afar.
## (Until 0.5x they were bought shells, CC-BY packs: a barn, an izba, a hamlet, log houses, a roadhouse.)

const FAR := 650.0
const MAX_FALL := 1.0


## Farmsteads about each town, outside its wall: a few buildings of its land's kinds, off the gate roads.
static func outskirts(w) -> int:
	var placed := 0
	for k in WPlaces.SETTLEMENTS:
		if not WTownKit.use(k):
			continue   # (a town with no kit of its own, or the plain towns chosen in the settings: no farmsteads)
		var c: Vector3 = w.gpos(WPlaces.spos(k))
		var rr := RandomNumberGenerator.new()
		rr.seed = hash(k + "outskirts")
		var holder := Node3D.new()
		holder.name = "Outskirts"
		holder.position = c
		w.add_child(holder)
		var taken: Array = []
		var want := rr.randi_range(3, 5)
		for t in 80:
			if taken.size() >= want:
				break
			var a := rr.randf() * TAU
			# Not across a gate road
			if minf(absf(wrapf(a - PI * 0.5, -PI, PI)), absf(wrapf(a + PI * 0.5, -PI, PI))) < 0.55:
				continue
			# Raised from the town's kit, as its houses are (WTownKit): the same walls, roofs and windows as the town
			var fw := 2 + rr.randi() % 2
			var fr := Vector2(fw, 2).length() * WBuilder.GRID * 0.5 + 0.6
			var off: Vector2 = Vector2(cos(a), sin(a)) * (w.town_build.town_wall_r(k, a) + fr + rr.randf_range(4.0, 12.0))
			var g: Vector2 = Vector2(c.x, c.z) + off
			if w.terrain.is_water(g.x, g.y, 1.0) or w.terrain.normal_at(g.x, g.y).y < 0.88:
				continue
			var clash := false
			for o in taken:
				if (o[0] as Vector2).distance_to(off) < fr + float(o[1]) + 3.0:
					clash = true
			for bp in WPlaces.beacon_points():
				if bp.distance_to(g) < 20.0:
					clash = true
			if clash:
				continue
			var face := atan2(-off.x, -off.y) + rr.randf_range(-0.4, 0.4)
			# Set on the lowest ground under its walls, so no corner hangs in the air; where the land falls
			# too far across it, its high side (and its door) would be sunk deep, so it is put elsewhere
			if not _flat_enough(w, g, fr):
				continue
			taken.append([off, fr])
			farmstead(w, k, c, off, face, fw)
			# What a farm leaves about its door
			for j in 2:
				var po: Vector2 = off + Vector2(cos(a + 0.6 * (j * 2 - 1)), sin(a + 0.6 * (j * 2 - 1))) * -(fr + 1.5)
				var pick: Array = [["barrel_03", 1.0, true], ["cement_bag", 1.2, false], ["old_military_crate", 1.2, true], ["wooden_bucket_01", 1.0, false]][rr.randi() % 4]
				WDress.kp(holder, "scan", pick[0], Vector3(po.x, w.terrain.height_at(c.x + po.x, c.z + po.y) - c.y, po.y), rr.randf() * TAU, pick[1], pick[2])
			placed += 1
	w.set_meta("shells_out", placed)
	return placed


static var farmsteads := {}   ## (for the checks) farmsteads raised from a town's kit, by town
static var farm_at: Array = []  ## ...and each one's [town, middle, facing yaw], for pictures


## A farmstead outside a kit town's wall: one of the town's own houses (WTownBuild._town_house), facing the
## town. It is no home of the town's, so the town's count of its homes is put back.
static func farmstead(w, k: String, c: Vector3, off: Vector2, face: float, fw: int) -> void:
	var was := int(WTownKit.count.get(k, 0))
	w.town_build._town_house(k, c, {"kind": "house", "w": fw, "d": 2, "off": off, "yaw": face})
	WTownKit.count[k] = was
	farmsteads[k] = int(farmsteads.get(k, 0)) + 1
	farm_at.append([k, c + Vector3(off.x, 0, off.y), face])


## Whether the land under a farmstead's footing falls no more than a shell's would.
static func _flat_enough(w, g: Vector2, r: float) -> bool:
	var lo := INF
	var hi := -INF
	for a in 8:
		var q: Vector2 = g + Vector2(cos(a * TAU / 8.0), sin(a * TAU / 8.0)) * r
		var h: float = w.terrain.height_at(q.x, q.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return hi - lo <= MAX_FALL


## Houses left standing alone in the open waste, empty, a landmark seen from afar, with what was left about them:
## each in the style of the town nearest it (WTownKit), its door unlatched and nobody home.
static var lone_at: Array = []   ## (for the checks and pictures) each one's [town whose style, middle]

static func lone_barns(w, count := 7) -> int:
	var rr := RandomNumberGenerator.new()
	rr.seed = w.world_seed + 4417
	var placed := 0
	var spots: Array = []
	lone_at = []
	for t in 600:
		if placed >= count:
			break
		var p := Vector2(rr.randf_range(-900, 900), rr.randf_range(-900, 900)) * WPlaces.K
		if w.terrain.is_water(p.x, p.y, 2.0) or w.terrain.normal_at(p.x, p.y).y < 0.92:
			continue
		if w.in_city(p, 12.0) or not w._clear_of_places(p, 90.0, 40.0):
			continue
		var far_enough := true
		for s in spots:
			if (s as Vector2).distance_to(p) < 220.0:
				far_enough = false
		if not far_enough:
			continue
		var k := _nearest_kit(p)
		if k == "":
			break
		var fw := 2 + rr.randi() % 2
		var fr := Vector2(fw, 2).length() * WBuilder.GRID * 0.5 + 0.6
		if not _flat_enough(w, p, fr):
			continue
		spots.append(p)
		var c: Vector3 = w.gpos(WPlaces.spos(k))
		var yaw := rr.randf() * TAU
		var was := int(WTownKit.count.get(k, 0))
		w.town_build._town_house(k, c, {"kind": "house", "w": fw, "d": 2, "off": p - Vector2(c.x, c.z), "yaw": yaw, "empty": true})
		WTownKit.count[k] = was   # (no home of the town's)
		lone_at.append([k, Vector3(p.x, w.terrain.height_at(p.x, p.y), p.y)])
		var holder := Node3D.new()
		holder.name = "LoneHouse"
		holder.position = Vector3(p.x, w.terrain.height_at(p.x, p.y), p.y)
		w.add_child(holder)
		for j in 4:
			var a := rr.randf() * TAU
			var po := Vector2(cos(a), sin(a)) * (fr + rr.randf_range(1.5, 5.0))
			var pick: Array = [["old_tyre", 1.1, false], ["barrel_stove", 1.0, true], ["rusted_wheel_rim_02", 1.6, false], ["cement_bag", 1.2, false], ["tree_stump_01", 1.0, true]][rr.randi() % 5]
			WDress.kp(holder, "scan", pick[0], Vector3(po.x, w.terrain.height_at(p.x + po.x, p.y + po.y) - holder.position.y, po.y), rr.randf() * TAU, pick[1], pick[2])
		placed += 1
	w.set_meta("shells_barns", placed)
	w.set_meta("barn_spots", spots)
	return placed


## The kit town nearest p on the map, or "".
static func _nearest_kit(p: Vector2) -> String:
	var best := ""
	var bd := INF
	for k in WPlaces.SETTLEMENTS:
		if not WTownKit.use(k):
			continue
		var d := WPlaces.spos(k).distance_to(p)
		if d < bd:
			bd = d
			best = k
	return best
