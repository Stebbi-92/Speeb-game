class_name WAlphaTests
extends Node
## Headless tests for the risky open-world systems (alpha hardening, docs/alpha-audit.md). Each is started with
## `call=alpha_<name>` (see main.gd) on a fresh world and prints lines "ALPHA <name> <check> ok=<bool> ...", then
## "ALPHA <name> done failed=<n>". tools/alpha_tests.sh runs them all. They drive the real game: the real ground
## streaming, the real save files, the real physics. Nothing here runs in normal play.

var w: Wasteland
var _failed := 0
var _name := ""


static func run(level: Node, method: String) -> void:
	var t := WAlphaTests.new()
	t.name = "AlphaTests"
	t.w = level
	level.add_child(t)
	t.call(method)


func _check(what: String, ok: bool, detail := "") -> void:
	if not ok:
		_failed += 1
	print("ALPHA %s %s ok=%s %s" % [_name, what, ok, detail])


func _done() -> void:
	print("ALPHA %s done failed=%d" % [_name, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _ready_world() -> void:
	while not w.ready_world or not is_instance_valid(w.player) or not w.player.is_inside_tree():
		await get_tree().process_frame
	# The opening settles: title card, the first ground all laid
	for i in 30:
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Rides from a to b at speed (m/s), set down on the ground each physics frame as the bench does, calling
## each_frame(progress 0..1) after every step.
func _ride(a: Vector2, b: Vector2, speed: float, each_frame := Callable()) -> void:
	var d := a.distance_to(b)
	var t := 0.0
	var yaw := atan2(-(b.x - a.x), -(b.y - a.y))
	while t < d:
		await get_tree().physics_frame
		t = minf(d, t + speed * get_physics_process_delta_time())
		var at := a.lerp(b, t / d)
		w.player.global_position = Vector3(at.x, _ground(at) + 1.0, at.y)
		w.player.velocity = Vector3.ZERO
		w.player.yaw = yaw
		w.player.rotation.y = yaw
		w.player.health = w.player.max_health
		if each_frame.is_valid():
			each_frame.call(t / d)


func _ground(p: Vector2) -> float:
	var y := w.terrain.height_at(p.x, p.y)
	if w.sea and w.terrain.is_water(p.x, p.y, 0.5):
		y = maxf(y, w.sea.surface(p.x, p.y))
	return y


## The ground tile key (as WTerrain keeps them) holding a point.
func _tile_of(p: Vector3) -> Vector2i:
	var size := WTerrain.TILE_CELLS * WTerrain.CELL
	var half := WTerrain.N * WTerrain.CELL * 0.5
	return Vector2i(int((p.x + half) / size), int((p.z + half) / size))


## Ground tiles: [tiles kept, live mesh nodes under the terrain that are tiles, positions seen twice].
func _tile_census() -> Array:
	var live := 0
	var seen := {}
	var twice := 0
	for k in w.terrain._tiles:
		var n = w.terrain._tiles[k].node
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			twice += 1000   # a kept tile whose node is gone: counts as broken
			continue
	for c in w.terrain.get_children():
		if c is MeshInstance3D and not c.is_queued_for_deletion() and c.mesh is ArrayMesh and c.material_override == w.terrain._ground_m:
			# A ground tile is one tile square on the waste's own grid (the isles share its material, not its shape)
			var aabb: AABB = c.get_aabb()
			var tile := WTerrain.TILE_CELLS * WTerrain.CELL
			var grid := WTerrain.N * WTerrain.CELL * 0.5
			if absf(aabb.size.x - tile) > 1.0 or absf(aabb.size.z - tile) > 1.0 or aabb.position.x < -grid - 1.0 or aabb.end.x > grid + 1.0 or aabb.position.z < -grid - 1.0 or aabb.end.z > grid + 1.0:
				continue
			live += 1
			var key := Vector2i(roundi(aabb.position.x), roundi(aabb.position.z))
			if seen.has(key):
				twice += 1
			seen[key] = true
	return [w.terrain._tiles.size(), live, twice]


# ================================================================== world streaming

func alpha_streaming() -> void:
	_name = "streaming"
	await _ready_world()
	var orphans0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	# 1. The ground ahead is laid before the player gets there: riding at a gallop (11 m/s) for 1.5 km, the tile
	# 100 m ahead and the one underfoot are always in full detail.
	var a := WPlaces.start
	var b := a + (Vector2.ZERO - a).normalized().rotated(0.7) * 1500.0
	if b.length() > WPlaces.HALF - 100.0:
		b = b.normalized() * (WPlaces.HALF - 100.0)
	var misses := [0, 0]
	var dupes := [0]
	var frames := [0]
	var fwd := (b - a).normalized()
	await _ride(a, b, 11.0, func(_f: float):
		frames[0] += 1
		var p: Vector3 = w.player.global_position
		var under: Vector2i = _tile_of(p)
		var ahead: Vector2i = _tile_of(p + Vector3(fwd.x, 0, fwd.y) * 100.0)
		if int(w.terrain._tiles.get(under, {"lod": -1}).lod) != 0:
			misses[0] += 1
		if int(w.terrain._tiles.get(ahead, {"lod": -1}).lod) != 0:
			misses[1] += 1
		if frames[0] % 15 == 0:
			var cs := _tile_census()
			if cs[2] > 0 or cs[0] != cs[1]:
				dupes[0] += 1)
	_check("ground_ready_underfoot", misses[0] == 0, "frames=%d missing=%d" % [frames[0], misses[0]])
	_check("ground_ready_100m_ahead", misses[1] == 0, "missing=%d" % misses[1])
	_check("no_duplicate_tiles", dupes[0] == 0, "bad_samples=%d" % dupes[0])
	# 2. What is far away is let go: once settled, every kept tile is within reach of the eye, none behind at the start
	await _frames(90)
	var cam := get_viewport().get_camera_3d()
	var eye: Vector3 = cam.global_position if cam else w.player.global_position
	var size := WTerrain.TILE_CELLS * WTerrain.CELL
	var too_far := 0
	var wrong_lod := 0
	for k in w.terrain._tiles:
		var half := WTerrain.N * WTerrain.CELL * 0.5
		var x0: float = -half + k.x * size
		var z0: float = -half + k.y * size
		var d := Vector2(eye.x - clampf(eye.x, x0, x0 + size), eye.z - clampf(eye.z, z0, z0 + size)).length()
		if d >= WTerrain.FAR_R:
			too_far += 1
		elif (d < WTerrain.NEAR_R) != (int(w.terrain._tiles[k].lod) == 0):
			wrong_lod += 1
	_check("far_tiles_let_go", too_far == 0, "kept=%d too_far=%d" % [w.terrain._tiles.size(), too_far])
	_check("tile_detail_matches_distance", wrong_lod == 0, "wrong=%d" % wrong_lod)
	var cs := _tile_census()
	_check("tiles_match_nodes", cs[0] == cs[1] and cs[2] == 0, "kept=%d nodes=%d dupes=%d jobs=%d" % [cs[0], cs[1], cs[2], w.terrain._jobs.size()])
	# 3. Foes left behind are unmade and leave nothing behind them
	var made: Array = []
	for kind in ["rusher", "spitter", "brute"]:
		var e: LesserSpeeb = w.spawn_at(kind, w.player.global_position + Vector3(randf_range(-12, 12), 2, randf_range(10, 20)))
		if e:
			made.append(e)
	await _frames(30)
	var p0: Vector3 = w.player.global_position
	var away := Vector2(p0.x, p0.z) + Vector2(fwd.x, fwd.y) * 250.0
	await _ride(Vector2(p0.x, p0.z), away, 30.0)
	await _frames(60)
	var alive := made.filter(func(e): return is_instance_valid(e) and e.is_alive())
	var stale_list := w.enemies.filter(func(e): return not is_instance_valid(e)).size()
	var stale_ids := 0
	for id in w.foes:
		if not is_instance_valid(w.foes[id]):
			stale_ids += 1
	_check("far_foes_unmade", alive.is_empty(), "made=%d still_alive=%d" % [made.size(), alive.size()])
	_check("no_dangling_foe_refs", stale_list == 0 and stale_ids == 0, "enemies_list=%d foes_dict=%d" % [stale_list, stale_ids])
	await _frames(30)
	var orphans1 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check("no_new_orphan_nodes", orphans1 <= orphans0, "before=%d after=%d" % [orphans0, orphans1])
	_done()


# ================================================================== save and load

const EXPECT := "user://alpha_expect.txt"
var _disk_world = null
var _disk_char = null


## Changes the world and the pilgrim, moves far away (the ground still streaming), and saves at once.
func alpha_save_write() -> void:
	_name = "save_write"
	await _ready_world()
	w.inv.add("scrap", 37)
	w.inv.add("wood", 5)
	w.flags["alpha_test"] = 123
	w.rep["alpha_town"] = 4
	var r0: Dictionary = w.ruins[3]
	w.known_ruins[r0.id] = true
	w.visited["alpha_place"] = true
	# Mid-stream: far off, with tiles still being made on the workers as the save is written
	var to := WPlaces.start + Vector2(700, -500)
	w.player.place(Vector3(to.x, w.terrain.height_at(to.x, to.y) + 0.3, to.y), 1.0)
	await get_tree().process_frame
	w._visit_check()   # the land underfoot noted, as the half-second check would (a load notes it again)
	_check("saving_mid_stream", w.terrain._jobs.size() > 0, "tile_jobs=%d" % w.terrain._jobs.size())
	var wd := w.world_data().duplicate(true)
	var cd := w.char_data().duplicate(true)
	w.save_all()
	# What is on disk is exactly what was kept (checked here: leaving the world saves once more, later)
	var file_diffs: Array = []
	_diff("world", wd, Game.read_var_safe(Wasteland.world_path(w.slot)), file_diffs)
	_diff("char", cd, Game.read_var_safe(w._char_path()), file_diffs)
	_check("files_hold_what_was_saved", file_diffs.is_empty(), "diffs=%d %s" % [file_diffs.size(), str(file_diffs.slice(0, 12))])
	var f := FileAccess.open(EXPECT, FileAccess.WRITE)
	f.store_string(var_to_str({"world": wd, "char": cd, "scrap": w.inv.count("scrap")}))
	f.close()
	_check("written", FileAccess.file_exists(Wasteland.world_path(w.slot)), "slot=%s" % w.slot)
	_done()


## Loads what alpha_save_write kept and compares it, field by field, with what it saved.
func alpha_save_check() -> void:
	_name = "save_check"
	_disk_world = Game.read_var_safe(Wasteland.world_path(Game.world_slot))
	while not w.ready_world:
		await get_tree().process_frame
	# At once, before the world has ticked on: the same moment it was kept
	var exp = str_to_var(FileAccess.get_file_as_string(EXPECT))
	if not exp is Dictionary:
		_check("expectation_found", false)
		_done()
		return
	while w.world_uid == "" or not w.player.is_inside_tree():
		await get_tree().process_frame
	_disk_char = Game.read_var_safe(w._char_path())
	await get_tree().process_frame
	# The world and the pilgrim as loaded and running are what the files held (as the world was left: leaving
	# saves once more after the snapshot above). A few things run on by themselves in
	# the seconds since (the hour, the weather's countdown, hunger and weariness, the map's fog lifting around
	# the pilgrim, the first-steps guide moving on, the land's hardship): those are left out, and nothing else.
	# (So are a stage's card, shown when the pilgrim first stands in a harsh land, and where it stands: it was kept a
	# little above the ground and settles in the first tick. position_kept below holds it to its place.)
	const RUN_ON := ["world.clock", "world.weather", "world.flags.stage_", "char.food", "char.rest", "char.revealed", "char.guide", "char.hp", "char.pos"]
	var live := {"world": w.world_data(), "char": w.char_data()}
	var held := {"world": _disk_world, "char": _disk_char}
	held.char.warms = WArms.clean(held.char.warms)   # (as loading tidies a pilgrim's arms: fields added since, filled in)
	var diffs: Array = []
	_diff("world", held.world, live.world, diffs)
	_diff("char", held.char, live.char, diffs)
	diffs = diffs.filter(func(d): return not RUN_ON.any(func(r): return str(d).begins_with(r)))
	_check("world_and_pilgrim_unchanged", diffs.is_empty(), "diffs=%d %s" % [diffs.size(), str(diffs.slice(0, 12))])
	_check("health_kept", absf(float(live.char.hp) - float(held.char.hp)) < 5.0 and float(live.char.hp) > 0.0, "saved=%.1f now=%.1f" % [float(held.char.hp), float(live.char.hp)])
	_check("inventory_kept", w.inv.count("scrap") == int(exp.scrap), "scrap=%d saved=%d" % [w.inv.count("scrap"), int(exp.scrap)])
	_check("flags_kept", int(w.flags.get("alpha_test", 0)) == 123 and int(w.rep.get("alpha_town", 0)) == 4)
	var p: Vector3 = w.player.global_position
	var want: Vector3 = _disk_char.pos
	_check("position_kept", Vector2(p.x, p.z).distance_to(Vector2(want.x, want.z)) < 1.0 and p.y > w.terrain.height_at(p.x, p.z) - 0.5, "at=%s saved=%s" % [p, want])
	_done()


## Differences between two saved values, as "path: was -> now". Numbers within a hair of each other are the same
## (the clock and the weather tick on between keeping and the moment it is read back).
static func _diff(path: String, a, b, out: Array) -> void:
	if out.size() > 200:
		return
	if (a is float or a is int) and (b is float or b is int):
		# The clock and the weather's countdown run on in the seconds between keeping and reading back
		var tol := 0.05 if path.ends_with("clock") else (10.0 if path.begins_with("world.weather") else 0.001)
		if absf(float(a) - float(b)) > tol:
			out.append("%s: %s -> %s" % [path, a, b])
		return
	if a is Vector3 and b is Vector3:
		if (a as Vector3).distance_to(b) > 0.01:
			out.append("%s: %s -> %s" % [path, a, b])
		return
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				out.append("%s.%s: missing after load" % [path, k])
			else:
				_diff("%s.%s" % [path, k], a[k], b[k], out)
		for k in b:
			if not a.has(k):
				out.append("%s.%s: new after load (%s)" % [path, k, str(b[k]).left(40)])
		return
	if a is Array and b is Array:
		if a.size() != b.size():
			out.append("%s: %d items -> %d" % [path, a.size(), b.size()])
			return
		for i in a.size():
			_diff("%s[%d]" % [path, i], a[i], b[i], out)
		return
	if typeof(a) != typeof(b) or a != b:
		out.append("%s: %s -> %s" % [path, str(a).left(40), str(b).left(40)])


# ================================================================== seams and precision

func alpha_seams() -> void:
	_name = "seams"
	await _ready_world()
	var t: WTerrain = w.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tn := WTerrain.N / WTerrain.TILE_CELLS
	# 1. Two fine tiles side by side share their edge exactly (no crack, no overlap to fight over)
	var worst_fine := 0.0
	var worst_cover := 0.0
	for s in 12:
		var k := Vector2i(rng.randi_range(0, tn - 2), rng.randi_range(0, tn - 2))
		var a := _tile_verts(k, 0)
		var right := _tile_verts(k + Vector2i(1, 0), 0)
		var down := _tile_verts(k + Vector2i(0, 1), 0)
		var cw := WTerrain.TILE_CELLS + 1
		for j in cw:
			worst_fine = maxf(worst_fine, (a[j * cw + cw - 1] as Vector3).distance_to(right[j * cw]))
		for i in cw:
			worst_fine = maxf(worst_fine, (a[(cw - 1) * cw + i] as Vector3).distance_to(down[i]))
		# 2. A fine tile beside a coarse one: the coarse edge cuts straight between its points, the fine edge follows
		# every point. Whatever gap opens between them must lie within the skirt hung below the edges.
		var coarse := _tile_verts(k + Vector2i(1, 0), 1)
		var ccw := WTerrain.TILE_CELLS / WTerrain.COARSE + 1
		for j in cw:
			var fine_y: float = (a[j * cw + cw - 1] as Vector3).y
			var cj := float(j) / WTerrain.COARSE
			var j0 := mini(int(cj), ccw - 2)
			var y0: float = (coarse[j0 * ccw] as Vector3).y
			var y1: float = (coarse[(j0 + 1) * ccw] as Vector3).y
			var coarse_y := lerpf(y0, y1, cj - j0)
			worst_cover = maxf(worst_cover, absf(fine_y - coarse_y))
	_check("fine_tile_edges_meet", worst_fine < 0.0001, "worst=%.5f m" % worst_fine)
	var skirt := 3.0 * WTerrain.COARSE
	_check("lod_gap_within_skirt", worst_cover < skirt, "worst_gap=%.2f m skirt=%.1f m" % [worst_cover, skirt])
	# 3. What is stood on is where the ground is drawn and where the game thinks it is: rays straight down
	# (the collision) against height_at (what places things), near the middle, at tile borders, far out and on the isles
	var space := w.get_world_3d().direct_space_state
	var spots: Array = []
	var size := WTerrain.TILE_CELLS * WTerrain.CELL
	var half := WTerrain.N * WTerrain.CELL * 0.5
	for s in 40:
		spots.append(Vector2(rng.randf_range(-half + 20, half - 20), rng.randf_range(-half + 20, half - 20)))
	for s in 20:   # on tile borders
		var bx := -half + rng.randi_range(1, tn - 1) * size
		spots.append(Vector2(bx + rng.randf_range(-0.3, 0.3), rng.randf_range(-half + 20, half - 20)))
	for s in 20:   # far from the origin
		spots.append(Vector2(rng.randf_range(1700, 2030) * (1 if s % 2 else -1), rng.randf_range(1700, 2030) * (1 if s % 3 else -1)))
	for il in t.isles:
		var c: Vector2 = t.isle_heart(il)
		spots.append(c)
		spots.append(c + Vector2(float(il.r) * 0.4, 0))
	var worst_ray := 0.0
	var worst_at := Vector2.ZERO
	var no_hit := 0
	var far_out := 0.0
	for p in spots:
		far_out = maxf(far_out, (p as Vector2).length())
		var y := t.height_at(p.x, p.y)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 60.0, p.y), Vector3(p.x, y - 60.0, p.y), 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			no_hit += 1
			continue
		if not (hit.collider as Node).has_meta("ground") and not (hit.collider as Node).get_parent() == t:
			continue   # something built stands there: not the ground's question
		var dy := absf(float(hit.position.y) - y)
		if dy > worst_ray:
			worst_ray = dy
			worst_at = p
	_check("ground_under_every_spot", no_hit == 0, "spots=%d no_hit=%d farthest=%.0f m" % [spots.size(), no_hit, far_out])
	_check("collision_matches_height", worst_ray < 0.25, "worst=%.3f m at %s" % [worst_ray, worst_at])
	# 4. Far from the origin a body standing still stays still (no creep from rounding)
	# (on level ground, so a slide down a slope is not taken for drift; and the same near the middle, to compare)
	var drift := {}
	for c in [Vector2(1900, -1900), Vector2(60, 60)]:
		var spot := _level_spot(c)
		w.player.place(Vector3(spot.x, t.height_at(spot.x, spot.y) + 0.5, spot.y), 0.0)
		await _frames(120)
		var p1: Vector3 = w.player.global_position
		await _frames(240)
		drift[spot] = p1.distance_to(w.player.global_position)
	var far_spot: Vector2 = drift.keys()[0]
	_check("still_far_from_origin", float(drift.values()[0]) < 0.01, "moved=%.4f m at %s (near the middle: %.4f m)" % [drift.values()[0], far_spot, drift.values()[1]])
	var p1: Vector3
	var p2: Vector3
	var isle: Dictionary = t.isles[0]
	var ih: Vector2 = t.isle_heart(isle)
	w.player.place(Vector3(ih.x, t.height_at(ih.x, ih.y) + 0.5, ih.y), 0.0)
	await _frames(120)
	p1 = w.player.global_position
	await _frames(240)
	p2 = w.player.global_position
	_check("still_on_far_isle", p1.distance_to(p2) < 0.01, "moved=%.4f m at %.0f m out" % [p1.distance_to(p2), ih.length()])
	_done()


## The nearest level, dry spot to c (searched outward), so standing still means still.
func _level_spot(c: Vector2) -> Vector2:
	var t: WTerrain = w.terrain
	for r in range(0, 400, 8):
		for k in 16:
			var p := c + Vector2(r, 0).rotated(k * TAU / 16.0)
			if absf(p.x) > WPlaces.HALF - 8.0 or absf(p.y) > WPlaces.HALF - 8.0 or t.is_water(p.x, p.y, -1.0):
				continue
			if t.normal_at(p.x, p.y).y > 0.995 and t.normal_at(p.x + 3, p.y).y > 0.995 and t.normal_at(p.x, p.y + 3).y > 0.995:
				return p
	return c


func _tile_verts(k: Vector2i, lod: int) -> PackedVector3Array:
	var out: Array = []
	w.terrain._tile_arrays(k, lod, out)
	return out[0][Mesh.ARRAY_VERTEX]


# ================================================================== the same seed, the same world

## Prints a fingerprint of everything the seed decides: the ground, the places, what lies about. tools/alpha_tests.sh
## raises the same seed twice (and another once) and compares.
func alpha_seed() -> void:
	_name = "seed"
	await _ready_world()
	var parts := {}
	parts["ground"] = w.terrain.h.to_byte_array()
	parts["roads"] = w.terrain.road.to_byte_array()
	var towns: Array = []
	for k in WPlaces.SETTLEMENTS:
		towns.append([k, WPlaces.spos(k)])
	parts["towns"] = var_to_str(towns).to_utf8_buffer()
	parts["beacons"] = var_to_str(WPlaces.beacon_points()).to_utf8_buffer()
	parts["ruins"] = var_to_str(w.ruins.map(func(r): return [r.id, r.kind, r.pos.snapped(Vector3.ONE * 0.01)])).to_utf8_buffer()
	parts["lairs"] = var_to_str(w.lairs.map(func(l): return [l.id, l.get("boss", ""), l.pos.snapped(Vector3.ONE * 0.01)])).to_utf8_buffer()
	parts["nodes"] = var_to_str(w.nodes.map(func(n): return [n.id, n.kind, n.pos.snapped(Vector3.ONE * 0.01)])).to_utf8_buffer()
	parts["crates"] = var_to_str(w.crates.keys()).to_utf8_buffer()
	parts["isles"] = var_to_str(w.terrain.isles.map(func(il): return [il.key, il.c])).to_utf8_buffer()
	parts["waysides"] = var_to_str(w.waysides.map(func(x): return x.pos.snapped(Vector3.ONE * 0.01))).to_utf8_buffer()
	var line := ""
	for k in parts:
		var hc := HashingContext.new()
		hc.start(HashingContext.HASH_MD5)
		hc.update(parts[k])
		line += " %s=%s" % [k, hc.finish().hex_encode().left(12)]
	print("ALPHA seed fingerprint seed=%d%s" % [w.world_seed, line])
	_done()


# ================================================================== edge cases

func alpha_edges() -> void:
	_name = "edges"
	await _ready_world()
	var t: WTerrain = w.terrain
	var start: Vector3 = w.player.global_position
	# 1. A long stall (a frame of 1.5 s, as a slow disk or an alt-tab can give) while running: the pilgrim neither
	# falls through the ground nor is flung across the land
	Input.action_press("move_forward")
	await _frames(30)
	var before: Vector3 = w.player.global_position
	OS.delay_msec(1500)
	await _frames(3)
	var after: Vector3 = w.player.global_position
	Input.action_release("move_forward")
	await _frames(10)
	var ground := t.height_at(after.x, after.z)
	_check("stall_no_fall_through", after.y > ground - 0.5, "y=%.2f ground=%.2f" % [after.y, ground])
	_check("stall_no_fling", Vector2(after.x, after.z).distance_to(Vector2(before.x, before.z)) < 8.0, "moved=%.2f m in the stalled frame" % Vector2(after.x, after.z).distance_to(Vector2(before.x, before.z)))
	# 2. Low frame rate: 10 frames a second for 3 s while running; still on the ground, still moving forward
	Engine.max_fps = 10
	Input.action_press("move_forward")
	var lf0: Vector3 = w.player.global_position
	await get_tree().create_timer(3.0).timeout
	Input.action_release("move_forward")
	Engine.max_fps = 0
	await _frames(10)
	var lf1: Vector3 = w.player.global_position
	_check("low_fps_moves_and_stands", lf0.distance_to(lf1) > 3.0 and lf1.y > t.height_at(lf1.x, lf1.z) - 0.5, "moved=%.1f m y_over_ground=%.2f" % [lf0.distance_to(lf1), lf1.y - t.height_at(lf1.x, lf1.z)])
	# 3. Tabbing out and back: kept on the way out (as Wasteland does), nothing breaks, play goes on
	w._last_save = 0
	var saves_before := FileAccess.get_modified_time(ProjectSettings.globalize_path(Wasteland.world_path(w.slot)))
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await get_tree().create_timer(1.5).timeout
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	w._save_wait()
	await _frames(10)
	var saved_now := FileAccess.file_exists(Wasteland.world_path(w.slot))
	_check("tab_out_keeps_world", saved_now, "file=%s was=%d" % [saved_now, saves_before])
	_check("tab_back_plays_on", w.ready_world and is_instance_valid(w.player) and not get_tree().paused)
	# An Alt+Tab's Alt, read after the window has gone, does not stay down and hold Lean on the way back
	Input.action_press("lean")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(2)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(2)
	_check("tab_lets_go_of_lean", not Input.is_action_pressed("lean"))
	# 4. The window resized through several sizes: the HUD's root follows each one
	var win := get_window()
	var was_size := win.size
	var was_base := win.content_scale_size
	var fits := 0
	var sizes := [Vector2i(1280, 720), Vector2i(2560, 1440), Vector2i(1024, 768), Vector2i(3440, 1440), Vector2i(1920, 1080)]
	for sz in sizes:
		win.size = sz
		win.content_scale_size = sz
		await get_tree().process_frame
		await get_tree().process_frame
		var vr: Rect2 = w.hud.root.get_viewport_rect() if w.hud and w.hud.root else Rect2()
		var rr: Rect2 = w.hud.root.get_global_rect() if w.hud and w.hud.root is Control else vr
		if vr.size.distance_to(Vector2(sz)) < 2.0 and rr.size.distance_to(vr.size) < 2.0:
			fits += 1
	win.size = was_size
	win.content_scale_size = was_base
	await get_tree().process_frame
	_check("resize_hud_follows", fits == sizes.size(), "fit=%d of %d" % [fits, sizes.size()])
	# 5. Rapid fast travel: 20 jumps across the waste and the isles, one a frame (as stepping through waystone after
	# waystone does), then the ground settles around the last one only, with nothing left over
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var last := Vector3.ZERO
	for i in 20:
		var p := Vector2(rng.randf_range(-1900, 1900), rng.randf_range(-1900, 1900))
		if i % 5 == 4 and not t.isles.is_empty():
			p = t.isle_heart(t.isles[i % t.isles.size()])
		last = Vector3(p.x, t.height_at(p.x, p.y) + 0.5, p.y)
		w.player.place(last, 0.0)
		await get_tree().process_frame
	var settle := 0
	var on_grid := maxf(absf(last.x), absf(last.z)) < WTerrain.N * WTerrain.CELL * 0.5
	while (w.terrain._jobs.size() > 0 or (on_grid and int(w.terrain._tiles.get(_tile_of(last), {"lod": -1}).lod) != 0)) and settle < 600:
		settle += 1
		await get_tree().process_frame
	await _frames(30)
	var cs := _tile_census()
	var size := WTerrain.TILE_CELLS * WTerrain.CELL
	var half := WTerrain.N * WTerrain.CELL * 0.5
	var stray := 0
	var eye: Vector3 = get_viewport().get_camera_3d().global_position
	for k in w.terrain._tiles:
		var x0: float = -half + k.x * size
		var z0: float = -half + k.y * size
		if Vector2(eye.x - clampf(eye.x, x0, x0 + size), eye.z - clampf(eye.z, z0, z0 + size)).length() >= WTerrain.FAR_R:
			stray += 1
	var lp: Vector3 = w.player.global_position
	_check("fast_travel_settles", settle < 600 and cs[0] == cs[1] and cs[2] == 0 and stray == 0, "frames=%d kept=%d nodes=%d dupes=%d stray=%d" % [settle, cs[0], cs[1], cs[2], stray])
	_check("fast_travel_lands_on_ground", lp.y > t.height_at(lp.x, lp.z) - 0.5 and lp.distance_to(last) < 5.0, "at=%s" % lp)
	# 6. At the very edge of the world (the waste's rim, and out past the far shores): no error, ground or sea bed
	# underfoot, never under it
	var edge_ok := 0
	var edges := [Vector2(WPlaces.HALF - 2, 0), Vector2(-(WPlaces.HALF - 2), WPlaces.HALF - 2), Vector2(0, -(WPlaces.HALF - 2)),
		Vector2(WIsles.MAP_HALF - 10, 0), Vector2(-(WIsles.MAP_HALF - 10), -(WIsles.MAP_HALF - 10))]
	var at_edges: Array = []
	for e in edges:
		var gy := t.height_at(e.x, e.y)
		w.player.place(Vector3(e.x, gy + 1.0, e.y), 0.0)
		await _frames(90)
		var ep: Vector3 = w.player.global_position
		var floor_y := maxf(t.height_at(ep.x, ep.z), WIsles.FLOOR_Y)
		at_edges.append("%.0f,%.0f:%.1f" % [e.x, e.y, ep.y - floor_y])
		if ep.y > floor_y - 0.5 and ep.y < floor_y + 60.0 and is_instance_valid(w.player) and w.player.is_inside_tree():
			edge_ok += 1
	_check("world_edge_safe", edge_ok == edges.size(), "ok=%d of %d %s" % [edge_ok, edges.size(), at_edges])
	_done()


# ================================================================== smoke

## Boots into the world, walks, and leaves. tools/alpha_tests.sh checks the exit was quick and clean.
func alpha_smoke() -> void:
	_name = "smoke"
	await _ready_world()
	var p0: Vector3 = w.player.global_position
	Input.action_press("move_forward")
	await get_tree().create_timer(3.0).timeout
	Input.action_release("move_forward")
	await _frames(10)
	var p1: Vector3 = w.player.global_position
	_check("walked", Vector2(p0.x, p0.z).distance_to(Vector2(p1.x, p1.z)) > 5.0, "moved=%.1f m" % Vector2(p0.x, p0.z).distance_to(Vector2(p1.x, p1.z)))
	_check("on_ground", p1.y > w.terrain.height_at(p1.x, p1.z) - 0.5)
	print("ALPHA smoke quitting t=%d" % Time.get_ticks_msec())
	_done()


## The holster key: what is in hand is put away (empty hands, nothing fires), then taken up again by the
## holster key, by a slot's key (the blade) and by change gun.
func alpha_holster() -> void:
	_name = "holster"
	await _ready_world()
	var r = w.player.relics
	var arms = w.player.weapon
	var tap := func(action: String) -> void:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = true
		Input.parse_input_event(e)
		var u := InputEventAction.new()
		u.action = action
		Input.parse_input_event(u)
	_check("starts_in_hand", not r.holstered and arms.enabled)
	tap.call("holster")
	await _frames(5)
	_check("put_away", r.holstered and not arms.enabled and not arms.visible, "holstered=%s enabled=%s visible=%s" % [r.holstered, arms.enabled, arms.visible])
	var shells: int = arms.shells
	Input.action_press("fire")
	await _frames(10)
	Input.action_release("fire")
	_check("no_fire_empty_handed", arms.shells == shells)
	tap.call("holster")
	await _frames(30)
	_check("taken_up", not r.holstered and arms.enabled and arms.visible)
	tap.call("holster")
	await _frames(5)
	tap.call("slot_4")
	await _frames(30)
	_check("slot_takes_up_blade", not r.holstered and arms.enabled and arms.blade_out, "blade_out=%s" % arms.blade_out)
	tap.call("holster")
	await _frames(5)
	tap.call("swap_gun")
	await _frames(30)
	_check("change_gun_takes_up", not r.holstered and arms.enabled)
	_done()


## The ears: a run of carbine shots rings bare ears and dulls the guns' line; earplugs stop it; pistols and
## suppressed shots never ring; another's shot far off does not count.
func alpha_ears() -> void:
	_name = "ears"
	await _ready_world()
	var ears := WEars.of(w)
	var a: Dictionary = Game.arms_now()
	a.wear.erase("ears")
	# One pull a second: the ears' own clock is set on, so a test need not wait
	var pulls := func(n: int, quiet: bool, from = null):
		for i in n:
			ears.clock += 1.0
			WEars.shot(w, "carbine", quiet, from)
	var was_mode := Game.hearing
	Game.hearing = 0
	Game.ear_tone = true
	for i in 12:
		ears.clock += 1.0
		WEars.shot(w, "pistol", false, null)
	_check("a_pistol_magazine_does_not_ring", ears.ring <= 0.0 and ears.dulling() > 2.0, "dose=%.2f" % ears.dose)
	ears.clear()
	pulls.call(30, true)
	_check("suppressed_never_rings", ears.ring <= 0.0 and ears.dose < 1.0, "dose=%.2f" % ears.dose)
	ears.clear()
	pulls.call(6, false, w.player.global_position + Vector3(40, 0, 0))
	_check("far_shot_does_not_count", ears.dose == 0.0, "dose=%.2f" % ears.dose)
	for i in 3:
		WEars.shot(w, "carbine", false, null)
	_check("a_burst_counts_as_one", ears.dose > 1.0 and ears.dose < 1.5, "dose=%.2f" % ears.dose)
	pulls.call(8, false)
	_check("a_few_do_not_ring", ears.ring <= 0.0, "dose=%.2f" % ears.dose)
	pulls.call(12, false)
	await _frames(2)
	_check("waits_for_a_lull", ears.ring > 0.0 and (ears._tone == null or not ears._tone.playing))
	ears.clock += WEars.LULL
	await _frames(5)
	var gi := AudioServer.get_bus_index("Guns")
	var lp_on := false
	for j in AudioServer.get_bus_effect_count(gi):
		var fx := AudioServer.get_bus_effect(gi, j)
		if fx is AudioEffectEQ10 and fx.get_band_gain_db(8) < -8.0 and fx.get_band_gain_db(2) > -1.0 and fx.resource_name == "ears" and AudioServer.is_bus_effect_enabled(gi, j):
			lp_on = true
	_check("carbine_rings_bare_ears", ears.ring > 5.0 and ears.ringing() > 0.8, "ring=%.1f s" % ears.ring)
	_check("ringing_dulls_the_guns", lp_on)
	_check("tone_plays", ears._tone != null and ears._tone.playing)
	ears.clear()
	a.wear["ears"] = "earplugs"
	pulls.call(60, false)
	await _frames(5)
	_check("earplugs_stop_it", ears.ring <= 0.0, "dose=%.2f" % ears.dose)
	_check("earplugs_shown", WArms.worn(a).ears.get("protect", 0.0) == 0.9)
	# A foe's firearm close by counts as another's shot; its spit and magic do not
	a.wear.erase("ears")
	ears.dose = 0.0
	ears.ring = 0.0
	var gm: LesserSpeeb = w._spawn_one("saltrifle", w.player.global_position, 3.0, 3.5, true)
	if gm:
		gm.spec = gm.spec.duplicate()
		gm.spec["pellets"] = 6
		gm._shoot_at(w.player, 3.0)
	# (with the code-made shots the dose is the level at the ear: one 12-gauge shot 3 m off, about 150 dB, is a
	# small part of what rings them)
	_check("foe_firearm_counts", gm != null and ears.dose > 0.05, "dose=%.2f" % ears.dose)
	if gm:
		gm.die(false)
	# With ringing turned off in Settings the same shots never ring, and a ringing already begun stops
	ears.dose = 0.0
	ears.ring = 0.0
	pulls.call(25, false)
	ears.clock += WEars.LULL
	await _frames(3)
	var rang: bool = ears.ring > 0.0
	Game.ear_ringing = false
	# (WEars lets the ringing go in its _process: wait for drawn frames, not physics steps, which can run
	# several to a frame when the machine is slow)
	for i in 3:
		await w.get_tree().process_frame
	var stopped: bool = ears.ring <= 0.0 and not ears._tone.playing
	pulls.call(25, false)
	for i in 3:
		await w.get_tree().process_frame
	_check("ringing_off_stops_it", rang and stopped, "rang=%s stopped=%s paused=%s proc=%s" % [rang, stopped, w.get_tree().paused, ears.can_process()])
	_check("ringing_off_never_rings", ears.ring <= 0.0 and not ears._tone.playing, "ring=%.1f" % ears.ring)
	Game.ear_ringing = true
	# With the tone off the ears only go dull
	Game.ear_tone = false
	pulls.call(25, false)
	ears.clock += WEars.LULL
	await _frames(3)
	_check("dull_without_a_tone", ears.ring > 0.0 and ears.dulling() > 8.0 and not ears._tone.playing)
	Game.ear_tone = true
	# Gentle: a carbine in the open never rings, a braked one does; full realism takes minutes to clear
	ears.clear()
	Game.hearing = 1
	pulls.call(60, false)
	var gentle_open: bool = ears.ring <= 0.0 and ears.dulling() > 2.0
	for i in 8:
		ears.clock += 1.0
		WEars.shot(w, "carbine", false, null, float(GunSim.GUNS.carbine.brake))
	_check("gentle", gentle_open and ears.ring > 0.0, "open=%s ring=%.0f" % [gentle_open, ears.ring])
	ears.clear()
	Game.hearing = 2
	pulls.call(20, false)
	_check("full_realism_takes_minutes", ears.ring >= 170.0 and ears.ring < 360.0, "ring=%.0f" % ears.ring)
	var at_first: float = ears.dulling()
	ears.clock += 90.0
	_check("full_realism_deepens", ears.dulling() > at_first + 1.0)
	# Balanced clears: its ringing runs out, and next to nothing of the dulling is left
	ears.clear()
	Game.hearing = 0
	pulls.call(20, false)
	ears.clock += WEars.LULL
	var span: float = ears.ring
	for i in int(span * 10.0) + 5:
		ears._process(0.1)
	_check("balanced_clears", span >= 20.0 and span < 40.0 and ears.ring <= 0.0 and ears.dulling() < 1.5, "span=%.0f left=%.1f" % [span, ears.dulling()])
	Game.hearing = was_mode
	# What is worn shapes the lines as the real thing does: muffs take the highs off far more than the lows; the
	# electronic pair hears the world through its microphones, open and a little raised, until a sound over its limit
	# squeezes them (a far shot under it leaves them be); then each band is what leaks through the cups, and the
	# microphones come back within a moment
	ears.ring = 0.0
	ears.dose = 0.0
	var fx := func(bus: String, cls: String):
		var bi := AudioServer.get_bus_index(bus)
		for j in AudioServer.get_bus_effect_count(bi):
			var e := AudioServer.get_bus_effect(bi, j)
			if e.resource_name == "ears" and e.get_class() == cls:
				return [e, AudioServer.is_bus_effect_enabled(bi, j)]
		return [null, false]
	a.wear["ears"] = "earmuffs"
	await _frames(3)
	var q: Array = fx.call("World", "AudioEffectEQ10")
	var lo_cut: float = q[0].get_band_gain_db(2) if q[0] else 0.0
	var hi_cut: float = q[0].get_band_gain_db(8) if q[0] else 0.0
	_check("muffs_cut_highs_more", q[1] and hi_cut < -15.0 and lo_cut > -12.0 and hi_cut < lo_cut - 8.0, "125 Hz %.1f, 8 kHz %.1f" % [lo_cut, hi_cut])
	_check("muffs_no_mic", not fx.call("World", "AudioEffectHighPassFilter")[1])
	a.wear["ears"] = "electronic_earmuffs"
	await _frames(3)
	var hp: Array = fx.call("World", "AudioEffectHighPassFilter")
	var lp: Array = fx.call("World", "AudioEffectLowPassFilter")
	var am: Array = fx.call("Voices", "AudioEffectAmplify")
	_check("mic_open", hp[1] and hp[0].cutoff_hz <= 60.0 and lp[1] and lp[0].cutoff_hz >= 10000.0 and not fx.call("World", "AudioEffectEQ10")[1] and not fx.call("Guns", "AudioEffectEQ10")[1])
	_check("mic_gain", am[1] and am[0].volume_db > 1.0)
	# a pistol a kilometre and a half off is under the limit: nothing changes (real muffs do not dull what is quiet)
	var far := w.player.global_position + Vector3(1500, 0, 0)
	var l_far: float = ears._level_of("pistol", false, far)
	WEars.shot(w, "pistol", false, far)
	_check("far_left_be", l_far + 3.0 < WEars.LIMIT and ears.comp == 0.0 and not fx.call("Guns", "AudioEffectEQ10")[1], "far %.0f dB comp=%.1f" % [l_far, ears.comp])
	# one at 200 m is over it: held down, and still clean (the microphones' copy is over the leak)
	WEars.shot(w, "carbine", false, w.player.global_position + Vector3(200, 0, 0))
	var g1: Array = fx.call("Guns", "AudioEffectEQ10")
	var mid_hi: float = g1[0].get_band_gain_db(8) if g1[0] else 0.0
	var mid_lo: float = g1[0].get_band_gain_db(2) if g1[0] else 0.0
	_check("mid_squeezed_clean", ears.comp > 10.0 and g1[1] and mid_hi < -5.0 and mid_hi > mid_lo - 8.0, "comp=%.1f 125 Hz %.1f 8 kHz %.1f" % [ears.comp, mid_lo, mid_hi])
	# one's own pistol: squeezed hard, and what is heard is mostly the cups' leak (the highs well down)
	WEars.shot(w, "pistol", false, null)
	var g2: Array = fx.call("Guns", "AudioEffectEQ10")
	var own_hi: float = g2[0].get_band_gain_db(8) if g2[0] else 0.0
	var own_lo: float = g2[0].get_band_gain_db(2) if g2[0] else 0.0
	_check("own_through_cups", ears.comp > 40.0 and own_hi < own_lo - 9.0, "comp=%.1f 125 Hz %.1f 8 kHz %.1f" % [ears.comp, own_lo, own_hi])
	await w.get_tree().create_timer(0.8).timeout
	_check("mic_comes_back", ears.comp == 0.0 and am[0].volume_db > 1.0 and not fx.call("World", "AudioEffectEQ10")[1], "comp=%.2f amp=%.1f dB" % [ears.comp, am[0].volume_db])
	_check("mic_hiss", ears._hiss_p != null and ears._hiss_p.playing)
	a.wear.erase("ears")
	await _frames(3)
	var clear := true
	for bus in WEars.BUSES:
		for cls in ["AudioEffectEQ10", "AudioEffectHighPassFilter", "AudioEffectLowPassFilter", "AudioEffectAmplify"]:
			clear = clear and not fx.call(bus, cls)[1]
	_check("bare_ears_clear", clear and not ears._hiss_p.playing)
	_check("trader_sells_cotton_plugs", Items.STOCK.trader.has("cotton_plugs") and not Items.STOCK.trader.has("earplugs"))
	_done()


## The hearing protection key: no other control shares its key; with nothing in the pack it says so; it puts on
## the best in the pack, takes it off into the pack, and puts back the one worn last over a better one; the line
## over the bars names what is worn and is empty while the ears are bare; the one worn last is kept in a save.
func alpha_earkey() -> void:
	_name = "earkey"
	await _ready_world()
	var mine: Array = Game.keys_of("ears")
	var shared := false
	for c in Game.CONTROLS:
		if c[0] != "ears" and Game.keys_of(c[0]).any(func(k): return k in mine):
			shared = true
	_check("own_key", not mine.is_empty() and not shared, str(mine))
	var a: Dictionary = w.arms
	a.wear.erase("ears")
	a.ears_last = ""
	for id in ["cotton_plugs", "earplugs", "earmuffs", "electronic_earmuffs"]:
		w.inv.take(id, w.inv.count(id))
	w.toggle_ears()
	_check("none_in_pack", not a.wear.has("ears"))
	w.give([["cotton_plugs", 1], ["earplugs", 1]])
	w.toggle_ears()
	_check("puts_on_best", str(a.wear.get("ears", "")) == "earplugs" and w.inv.count("earplugs") == 0, str(a.wear))
	await _frames(2)
	_check("indicator_quiet", not "Earplugs" in w.ui._boons.text, w.ui._boons.text)   # worn, but not spelled out on the HUD (0.51)
	w.toggle_ears()
	_check("takes_off_to_pack", not a.wear.has("ears") and w.inv.count("earplugs") == 1)
	await _frames(2)
	_check("indicator_empty_when_bare", not "hearing" in w.ui._boons.text, w.ui._boons.text)
	# Worn last by hand on the clothing screen: the key puts that one back, not the better plugs
	w.ui._wear("cotton_plugs")
	w.ui._unwear("ears")
	w.toggle_ears()
	_check("puts_back_last_worn", str(a.wear.get("ears", "")) == "cotton_plugs", str(a.wear))
	_check("last_kept_in_save", WArms.clean(JSON.parse_string(JSON.stringify(a))).ears_last == "cotton_plugs")
	# From the controller's quick wheel, which presses the action as the key does
	var wheel: PadWheel = w.hud.root.find_children("*", "PadWheel", true, false)[0]
	wheel.use(PadWheel.ENTRIES.map(func(e): return e[0]).find("ears"))
	await _frames(5)
	_check("wheel_takes_off", not a.wear.has("ears"), "%s locked=%s" % [a.wear, w.player.input_locked])
	_done()


## A supply cache can be opened standing right at it, and from a step back.
func alpha_cache() -> void:
	_name = "cache"
	await _ready_world()
	var p: Vector3 = w.player.global_position + Vector3(6, 0, 0)
	p.y = w.terrain.height_at(p.x, p.z)
	w.events.start(9901, "cache", p)
	for back in [1.1, 2.0]:
		var at := p + Vector3(0, 0, back)
		at.y = w.terrain.height_at(at.x, at.z) + 0.1
		w.player.place(at, 0.0)   # facing -z, toward the cache
		var eye: Vector3 = w.player.cam.global_position
		var to := p + Vector3(0, 0.5, 0)
		w.player.pitch = -atan2(eye.y - to.y, Vector2(eye.x - to.x, eye.z - to.z).length())
		await _frames(10)
		var t = w.player.target
		_check("opens_from_%.1f_m" % back, t != null and str(t.get_meta("prompt", "")) == "Open the cache", "target=%s" % (str(t.get_meta("prompt", "")) if t else "none"))
	_done()


## A vault's stair keeps its prompt all the way up to it (0.53 playtest: it vanished once you were near), and
## even looking away while standing on it.
func alpha_vaultstair() -> void:
	_name = "vaultstair"
	await _ready_world()
	var a: Area3D = null
	for c in w.get_children():
		if c is Area3D and str(c.get_meta("prompt", "")) == "Go down into the vault":
			a = c
			break
	_check("stair_found", a != null, "")
	if a == null:
		_done()
		return
	var p := a.global_position
	for back in [5.0, 3.0, 1.5, 0.5]:
		w.player.place(Vector3(p.x, p.y - 1.4, p.z + back), 0.0)   # facing -z, toward the stair
		w.player.velocity = Vector3.ZERO
		w.player.pitch = 0.0
		await _frames(6)
		var t = w.player.target
		_check("prompt_at_%.1f_m" % back, t == a, "target=%s" % (str(t.get_meta("prompt", "")) if t else "none"))
	w.player.place(Vector3(p.x, p.y - 1.4, p.z + 1.0), PI)   # on it, looking away
	await _frames(6)
	_check("prompt_looking_away", w.player.target == a, "")
	_done()


## The save format: written with this Brelm's format and version; a newer format or one older than the oldest
## still read is refused with a reason, and everything from 0.17 on is still read.
func alpha_saveformat() -> void:
	_name = "saveformat"
	await _ready_world()
	var wd: Dictionary = w.world_data()
	var cd: Dictionary = w.char_data()
	_check("world_written_as_current", int(wd.v) == Wasteland.SAVE_FORMAT and str(wd.made_by) != "", "v=%s by=%s" % [wd.v, wd.made_by])
	_check("char_written_as_current", int(cd.v) == Wasteland.SAVE_FORMAT)
	_check("old_formats_read", Wasteland.save_unfit({}) == "" and Wasteland.save_unfit({"v": 2}) == "" and Wasteland.save_unfit({"v": 3, "gen": 4}) == "")
	_check("newer_refused", Wasteland.save_unfit({"v": Wasteland.SAVE_FORMAT + 1, "made_by": "9.9"}).contains("newer"))
	_done()


## The starting lands' forms (0.40): the stalker circles while watched and springs once you look away; the
## crawler's tar holds your feet; the choir's bile burns where it lands; a mote's embers burn one close; a
## badly hurt howler runs and calls.
func alpha_foes() -> void:
	_name = "foes"
	await _ready_world()
	await w._debug_open()
	await _frames(10)
	var pl: Player = w.player
	var face := func(at: Vector3, away := false) -> void:
		var d := (at - pl.global_position) * (-1.0 if away else 1.0)
		pl.yaw = atan2(-d.x, -d.z)
		pl.rotation.y = pl.yaw
	var clear := func() -> void:
		for e in w.enemies.duplicate():
			if is_instance_valid(e) and e.is_alive():
				e.die(false)
	clear.call()
	# Stalker: watched, it circles without springing; turned from, it comes
	var st: LesserSpeeb = w._spawn_one("rusher", pl.global_position, 11.0, 12.0, true)
	_check("stalker_spawned", st != null)
	if st:
		var leaps0 := int(LesserSpeeb.pounces.get("leap", 0))
		for i in 150:
			face.call(st.global_position)
			pl.health = pl.max_health
			await get_tree().physics_frame
		_check("stalker_circles_while_watched", int(LesserSpeeb.pounces.get("leap", 0)) == leaps0 and not st._stalk_go,
			"leaps=%d dist=%.1f" % [int(LesserSpeeb.pounces.get("leap", 0)) - leaps0, st.global_position.distance_to(pl.global_position)])
		for i in 240:
			face.call(st.global_position, true)
			pl.health = pl.max_health
			await get_tree().physics_frame
			if int(LesserSpeeb.pounces.get("leap", 0)) > leaps0:
				break
		_check("stalker_springs_when_back_turned", int(LesserSpeeb.pounces.get("leap", 0)) > leaps0)
	clear.call()
	# Crawler: its tar holds the feet
	pl.tar_t = 0.0
	var cr: LesserSpeeb = w._spawn_one("spider", pl.global_position, 10.0, 11.0, true)
	_check("crawler_spawns", cr != null)
	var held := false
	for i in 600:
		if cr and is_instance_valid(cr):
			face.call(cr.global_position)
		pl.health = pl.max_health
		await get_tree().physics_frame
		if pl.tar_t > 0.0:
			held = true
			break
	_check("crawler_tar_holds", held)
	clear.call()
	# Choir: its bile leaves a burning pool
	var ch: LesserSpeeb = w._spawn_one("spitter", pl.global_position, 12.0, 13.0, true)
	var pooled := false
	for i in 900:
		pl.health = pl.max_health
		await get_tree().physics_frame
		if w.get_children().any(func(n): return n is LesserSpeeb.BilePool):
			pooled = true
			break
	_check("choir_bile_pools", pooled, "choir=%s" % (ch != null))
	clear.call()
	# Mote: slain close, its embers burn
	var mo: LesserSpeeb = w._spawn_one("swarm", pl.global_position, 1.2, 1.6, true)
	await _frames(2)
	pl.health = pl.max_health
	if mo:
		mo.global_position = pl.global_position + Vector3(1.2, 0.3, 0)
		mo.die(true)
	await _frames(2)
	_check("mote_embers_burn", pl.health < pl.max_health, "hp=%.1f" % pl.health)
	pl.health = pl.max_health
	clear.call()
	# Howler: badly hurt, it runs and calls
	var hw: LesserSpeeb = w._spawn_one("howler", pl.global_position, 12.0, 13.0, true)
	if hw:
		await _frames(5)
		hw.hurt(hw.max_hp * 0.6, Vector3(1, 0, 0))
	_check("howler_flees_and_calls", hw != null and hw._howl_fled and hw._howl_flee_t > 0.0)
	clear.call()
	# Box cats scream as they come at you
	var sc0 := LesserSpeeb.box_screams
	var bc: LesserSpeeb = w._spawn_one("box_cat", pl.global_position, 6.0, 7.0, true)
	for i in 300:
		pl.health = pl.max_health
		await get_tree().physics_frame
		if LesserSpeeb.box_screams > sc0:
			break
	_check("box_cat_screams", bc != null and LesserSpeeb.box_screams > sc0, "screams=%d" % (LesserSpeeb.box_screams - sc0))
	clear.call()
	# Struck, it shows no health bar: its body tells how it is
	var bf: LesserSpeeb = w._spawn_one("howler", pl.global_position, 14.0, 15.0, true)
	if bf:
		bf.hurt(bf.max_hp * 0.3, Vector3(1, 0, 0))
		await _frames(3)
	_check("no_foe_bar", bf != null and bf._bar == null)
	clear.call()
	_check("tougher", float(LesserSpeeb.KINDS.rusher.hp) >= 90.0 and not LesserSpeeb.KINDS.rusher.weak.has("shot"))
	_done()


## Going without sleep: the eyes swim, micro-sleeps take the hands and the light, visions come and go; sleep ends it.
func alpha_sleepless() -> void:
	_name = "sleepless"
	await _ready_world()
	await w._debug_open()
	await _frames(10)
	var pl: Player = w.player
	for e in w.enemies.duplicate():
		if is_instance_valid(e) and e.is_alive():
			e.die(false)
	var sl := WSleepless.of(w)
	w.rest = 100.0
	await _frames(30)
	_check("rested_clear", sl.blur == 0.0 and sl.lapses == 0 and sl.visions == 0)
	# Worn out: the view swims
	sl._lapse_t = 999.0
	sl._vision_t = 999.0
	var most := 0.0
	for i in 1500:
		w.rest = 3.0
		await get_tree().physics_frame
		most = maxf(most, sl.blur)
		if most > 0.3:
			break
	_check("eyes_swim", most > 0.3, "blur=%.2f" % most)
	# A micro-sleep: dark, and the body does not answer, then it wakes
	sl._lapse_t = 0.0
	await _frames(3)
	_check("lapse_takes_hold", sl.lapses == 1 and pl.input_locked and sl._lapse > 0.0)
	for i in 240:
		w.rest = 3.0
		sl._lapse_t = 999.0
		await get_tree().physics_frame
		if sl._lapse <= 0.0:
			break
	await _frames(2)
	_check("lapse_wakes", sl._lapse <= 0.0 and not pl.input_locked)
	# Not over a cut-away: one already holding the input is left be
	pl.input_locked = true
	sl._lapse_t = 0.0
	await _frames(3)
	_check("no_lapse_when_locked", sl.lapses == 1)
	pl.input_locked = false
	sl._lapse_t = 999.0
	# Visions: sounds with nothing behind them, a figure gone when looked at
	var v0 := sl.visions
	sl.phantom_sound()
	sl.show_figure()
	var fig := sl._figure
	_check("figure_stands", fig != null and is_instance_valid(fig) and fig.global_position.distance_to(pl.global_position) > 10.0)
	_check("visions_counted", sl.visions == v0 + 2)
	if fig:
		sl._figure_t = 99.0
		var d := fig.global_position - pl.global_position
		pl.yaw = atan2(-d.x, -d.z)
		pl.rotation.y = pl.yaw
		await _frames(5)
		_check("figure_gone_when_looked_at", sl._figure == null and not is_instance_valid(fig))
	sl._vision_t = 0.0
	await _frames(3)
	_check("visions_come_on_their_own", sl.visions > v0 + 2)
	# Sleep ends it all
	w.rest = 100.0
	await _frames(5)
	_check("sleep_ends_it", sl.blur == 0.0 and sl._figure == null and not pl.input_locked)
	# Felled with the eyes shut: the fall keeps the hands, and rising gives them back
	w.rest = 3.0
	sl._lapse_t = 0.0
	await _frames(3)
	var in_lapse := sl._lapse > 0.0 and pl.input_locked
	sl._lapse_t = 999.0
	w._go_down()
	await _frames(3)
	_check("fallen_in_lapse_stays_held", in_lapse and w.downed and pl.input_locked)
	w._rise(1.0)
	w.rest = 100.0
	await _frames(3)
	_check("rising_frees", not w.downed and not pl.input_locked)
	# Dead alone with the eyes shut: held until one wakes, and the dark is gone by then
	w.rest = 3.0
	sl._lapse_t = 0.0
	await _frames(3)
	in_lapse = sl._lapse > 0.0 and pl.input_locked
	sl._lapse_t = 999.0
	w._perish("A test.")
	await _frames(3)
	_check("dead_in_lapse_stays_held", in_lapse and w._pfail and pl.input_locked and sl._lapse <= 0.0)
	_done()


## Every chest stands clear: nothing of its ruin is built through it, so each can be seen, reached and searched.
func alpha_crates_clear() -> void:
	_name = "crates_clear"
	await _ready_world()
	await get_tree().create_timer(6.0).timeout
	var space := w.get_world_3d().direct_space_state
	var bad: Array = []
	var n := 0
	for id in w.crates:
		var c: Dictionary = w.crates[id]
		if not is_instance_valid(c.body):
			continue
		n += 1
		var q := PhysicsShapeQueryParameters3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.9, 0.5, 0.6)
		q.shape = bs
		q.transform = Transform3D(Basis(Vector3.UP, (c.body as Node3D).global_rotation.y), (c.pos as Vector3) + Vector3(0, 0.45, 0))
		q.collision_mask = 1
		q.exclude = [(c.body as CollisionObject3D).get_rid()]
		var hits := space.intersect_shape(q, 4)
		var by: Array = []
		for h in hits:
			var o = h.collider
			if o is StaticBody3D and (o.get_parent() == w.terrain or o.has_meta("ground")):
				continue
			by.append(str(o.get_parent().name if o.get_parent() else o.name))
		if not by.is_empty() and id != "sea4_chapel_0":   # (the tide chapel's chest stands at its back wall, inside, by design)
			bad.append("%s<%s>" % [id, ",".join(by)])
	print("CRATES_BAD moved=%d " % Wasteland.crates_moved, bad)
	_check("order_tower_chest_clear", w.crates.has("order_tower_0") and not bad.any(func(b): return str(b).begins_with("order_tower_0<")))
	_check("all_clear", bad.is_empty(), "%d of %d: %s" % [bad.size(), n, ", ".join(bad.slice(0, 12))])
	_done()


## Calling out a great one: the ground rumbles a few seconds first, and it comes up across the ring, not on the caller.
func alpha_lair_call() -> void:
	_name = "lair_call"
	await _ready_world()
	var l: Dictionary = w.lairs[0]
	w.flags.erase("lair_" + str(l.id))
	w.player.place(l.pos + Vector3(1.0, 0.5, 0), 0.0)
	w.player.max_health = 100000.0
	w.player.health = 100000.0
	await _frames(10)
	w._rq_lair_call(l.id)
	await get_tree().create_timer(1.0).timeout
	_check("waits_first", w._lair_boss.get(l.id) == null)
	var b = null
	for i in 400:
		await get_tree().physics_frame
		b = w._lair_boss.get(l.id)
		if b != null:
			break
	_check("comes_up", b != null and is_instance_valid(b))
	if b:
		var d: float = Vector2(b.global_position.x - w.player.global_position.x, b.global_position.z - w.player.global_position.z).length()
		_check("not_on_the_caller", d > 8.0, "d=%.1f" % d)
	_done()


## Heavy guns kick hard (0.40): a belt gun held down climbs and wanders far more than the machine gun, and its
## parts (a heavy stock, a brake, a slim grip) bring it back toward manageable.
func alpha_recoil() -> void:
	_name = "recoil"
	await _ready_world()
	var wpn: Arms = w.player.weapon
	w.player.max_health = 100000.0
	w.player.health = 100000.0
	for g in ["lmg", "machine_gun"]:
		if not g in w.arms.owned:
			w.arms.owned.append(g)
	for g in ["lmg", "machine_gun"]:
		w.skills.use[g] = WSkills.use_need(5)   # Hardened: mastery neutral, so only the heft is measured
	var burst := func(g: String, parts: Array) -> Vector2:
		w.arms.primary = g
		if not w.arms.has("mounts") or not w.arms.mounts is Dictionary:
			w.arms["mounts"] = {}
		w.arms.mounts[g] = parts
		w.rearm()
		wpn._spec_cache.clear()
		wpn.draw_gun(0)
		await get_tree().create_timer(1.0).timeout
		w.player.pitch = 0.0
		w.player.yaw = 0.0
		var p0: float = w.player.pitch
		var y0: float = w.player.yaw
		var wander := 0.0
		for k in 20:
			wpn.shells = maxi(wpn.shells, 5)
			wpn._cool = 0.0
			wpn._try_fire()
			wander = maxf(wander, absf(w.player.yaw - y0))
			await get_tree().physics_frame
			await get_tree().physics_frame
		return Vector2(w.player.pitch - p0, wander)
	var mg: Vector2 = await burst.call("machine_gun", [])
	var bare: Vector2 = await burst.call("lmg", [])
	var tamed: Vector2 = await burst.call("lmg", ["heavy_stock", "muzzle_brake", "slim_grip"])
	print("RECOIL mg=%s lmg=%s lmg_fitted=%s" % [mg, bare, tamed])
	_check("belt_gun_kicks_hard", bare.x > mg.x * 2.0, "lmg climb %.3f vs mg %.3f" % [bare.x, mg.x])
	_check("parts_tame_it", tamed.x < bare.x * 0.6, "fitted %.3f vs bare %.3f" % [tamed.x, bare.x])
	_done()


## The belt gun's reload plays its own motion through: the cover up, the belt laid in, the cover shut.
func alpha_beltreload() -> void:
	_name = "beltreload"
	await _ready_world()
	var wpn: Arms = w.player.weapon
	if not "lmg" in w.arms.owned:
		w.arms.owned.append("lmg")
	w.arms.primary = "lmg"
	w.rearm()
	wpn.draw_gun(0)
	await get_tree().create_timer(1.5).timeout
	var m: Node3D = wpn._model
	var animated: bool = m != null and m.has_meta("anim")
	print("BELT model=%s anim=%s" % [m, animated])
	_check("animated_model", animated)
	if animated:
		var ap: AnimationPlayer = m.get_meta("anim")
		w.inv.add("rifle", 300) if w.inv.has_method("add") else w.give([["rifle", 300]])
		wpn.shells = 3
		wpn._start_reload()
		print("BELT reserve=%d reloading=%s" % [wpn.reserve, wpn._reloading])
		var seen: Array = []
		for i in 30:   # (a green hand's reload is slow)
			await get_tree().create_timer(0.4).timeout
			seen.append(snappedf(ap.current_animation_position * 30.0, 1.0))
			if not wpn._reloading:
				break
		print("BELT frames ", seen, " reloading=", wpn._reloading)
		_check("reload_runs_through", seen.max() > 120.0 and seen.min() < 40.0, str(seen))
	_done()


## While a beacon burns nothing rises close to a keeper: each comes out of the dark, far enough to be seen.
func alpha_vigil_clear() -> void:
	_name = "vigil_clear"
	await _ready_world()
	var pl: Node3D = w.player
	w.vigils[0] = 999.0
	# The keeper stands at the bowl (the beacon's own spot is kept as it was)
	var home: Vector3 = pl.global_position
	var bowl: Vector3 = w.beacon_nodes[0].pos
	pl.global_position = bowl + Vector3(14, 0, 0)
	pl.global_position.y = w.terrain.height_at(pl.global_position.x, pl.global_position.z) + 0.2
	await _frames(20)
	var near = w._spawn_one("rusher", pl.global_position, 6.0, 12.0, true)
	_check("none_close", near == null)
	var closest := 999.0
	for k in 12:
		var e = w._spawn_one("rusher", pl.global_position, 20.0, 60.0, true)
		if e:
			closest = minf(closest, Vector2(e.global_position.x - pl.global_position.x, e.global_position.z - pl.global_position.z).length())
	_check("all_far", closest >= Wasteland.VIGIL_CLEAR, "closest=%.1f" % closest)
	pl.global_position = home
	await _frames(20)
	# A pilgrim far from the burning beacon is no keeper: a quest's or a ruin's foes still rise about them
	var bpos: Vector3 = w.beacon_nodes[0].pos
	var far_bowl := pl.global_position.distance_to(bpos) >= Wasteland.VIGIL_NEAR
	var elsewhere = w._spawn_one("rusher", pl.global_position, 6.0, 12.0, true)
	_check("far_from_beacon_normal", not far_bowl or elsewhere != null, "beacon %.0f m off" % pl.global_position.distance_to(bpos))
	w.vigils.erase(0)
	var after = w._spawn_one("rusher", pl.global_position, 6.0, 12.0, true)
	_check("normal_after", after != null)
	_done()


## Weapon mastery: a green hand feels more kick, cannot fire a semi-auto as fast, flinches and loads slowly;
## a legend is the reverse. The two guns a pilgrim starts with are known a little.
func alpha_mastery() -> void:
	_name = "mastery"
	await _ready_world()
	var wpn: Arms = w.player.weapon
	var sk = wpn._skills()
	_check("starters_known", sk.use_level("shotgun") >= 1 and sk.use_level("pistol") >= 1 and sk.use_level("carbine") == 0)
	var g := "carbine"
	if not g in w.arms.owned:
		w.arms.owned.append(g)
	w.arms.primary = g
	w.rearm()
	wpn.draw_gun(0)
	await _frames(5)
	sk.use[g] = 0
	wpn._spec_cache.clear()
	var green: Dictionary = wpn.spec().duplicate()
	sk.use[g] = WSkills.use_need(WSkills.USE_MAX)
	wpn._spec_cache.clear()
	var legend: Dictionary = wpn.spec().duplicate()
	var base: Dictionary = ArmsDB.GUNS[g]
	print("MASTERY green kick=%.2f rate=%.2f reload=%.2f  legend kick=%.2f rate=%.2f reload=%.2f" % [green.kick, green.rate, green.reload_t, legend.kick, legend.rate, legend.reload_t])
	_check("green_kicks_harder", float(green.kick) > float(base.kick) * 1.5 and float(legend.kick) < float(base.kick) * 0.8)
	_check("green_fires_slower", float(green.rate) > float(base.rate) * 1.7 and float(legend.rate) <= float(base.rate))
	_check("green_loads_slower", float(green.reload_t) > float(legend.reload_t) * 1.8)
	_check("green_flinches", float(green.flinch) > 1.5 and float(legend.flinch) < 0.9)
	# Steady Hand learnt: the gun in hand kicks less at once, not from the next rank or loadout
	var k0 := float(wpn.spec().kick)
	sk.points += 1
	var learnt: bool = sk.learn("steady_hand")
	_check("steady_hand_at_once", learnt and float(wpn.spec().kick) < k0 * 0.95, "%.3f -> %.3f" % [k0, float(wpn.spec().kick)])
	_done()


## Darker nights (0.40): at night the moon and the sky give little; a lit lamp or a fire is what shows the way.
func alpha_nights() -> void:
	_name = "nights"
	await _ready_world()
	w.clock = 22.0
	w.night = true
	w._apply_time(true)
	await _frames(3)
	_check("moon_dim", w.sun.light_energy <= 0.03, "moon=%.3f" % w.sun.light_energy)
	_check("ambient_dim", w.env.ambient_light_energy <= 0.025, "ambient=%.3f" % w.env.ambient_light_energy)
	var lit := []
	for l in w.find_children("*", "Light3D", true, false):
		var li := l as Light3D
		if li.visible and li.light_energy > 0.05 and li.is_inside_tree() and not li is DirectionalLight3D \
				and li.global_position.distance_to(w.player.global_position) < 40.0:
			lit.append("%s e=%.2f at %.0f m" % [li.name, li.light_energy, li.global_position.distance_to(w.player.global_position)])
	print("ALPHA nights lights_near ", lit)
	for l in w.find_children("*", "DirectionalLight3D", true, false):
		print("ALPHA nights directional %s e=%.3f vis=%s" % [l.name, (l as Light3D).light_energy, (l as Light3D).visible])
	w.clock = 12.0
	w.night = false
	w._apply_time(true)
	_check("day_bright", w.env.ambient_light_energy > 0.5)
	_done()


## Fire modes (0.40): an automatic's selector goes round full auto, burst and single; a burst is three.
func alpha_firemode() -> void:
	_name = "firemode"
	await _ready_world()
	var wpn: Arms = w.player.weapon
	var g := "smg"
	if not g in w.arms.owned:
		w.arms.owned.append(g)
	w.arms.primary = g
	w.rearm()
	wpn.draw_gun(0)
	await _frames(5)
	_check("starts_auto", wpn.fire_mode() == "auto")
	var turned := func() -> float:   # the MP5's selector lever, worked a moment as the hands would
		for k in 20:
			wpn._rig_sync()
			await get_tree().process_frame
		return float(wpn._model.get_meta("rig_selector", -1.0)) if wpn._model else -1.0
	var t: float = await turned.call()
	_check("lever_auto", is_equal_approx(t, Arms.RIG_SELECTOR.smg.auto), str(t))
	# The line naming the setting shows at once, ahead of lines waiting, which are still said after it
	var hud = w.hud
	hud.notify("A line already up")
	hud.notify("A line waiting")
	wpn.switch_fire_mode()
	_check("to_burst", wpn.fire_mode() == "burst")
	_check("says_at_once", hud.toast.text.ends_with(": Burst") and hud.toast.modulate.a == 1.0, hud.toast.text)
	_check("others_kept", hud._toast_queue.has("A line already up") and hud._toast_queue.has("A line waiting"), str(hud._toast_queue))
	t = await turned.call()
	_check("lever_burst", is_equal_approx(t, Arms.RIG_SELECTOR.smg.burst), str(t))
	wpn.shells = wpn.capacity()
	wpn._switch = 0.0
	var before := wpn.shells
	wpn._burst_left = Arms.BURST
	for k in 60:
		await get_tree().physics_frame
	var after_burst := wpn.shells
	wpn._cool = 0.5
	wpn._burst_left = Arms.BURST
	w.player.relics.holster(true)
	for k in 20:
		await get_tree().physics_frame
	w.player.relics.holster(false)
	for k in 40:
		await get_tree().physics_frame
	_check("holster_ends_burst", wpn.shells == after_burst and wpn._burst_left == 0)
	wpn.shells = after_burst
	_check("burst_three", before - wpn.shells == 3, "fired=%d" % (before - wpn.shells))
	wpn.switch_fire_mode()
	_check("to_single", wpn.fire_mode() == "semi")
	_check("says_single", hud.toast.text.ends_with(": Single") and not hud._toast_queue.has(hud.toast.text.replace("Single", "Burst")), hud.toast.text)
	t = await turned.call()
	_check("lever_single", is_equal_approx(t, Arms.RIG_SELECTOR.smg.semi), str(t))
	wpn.switch_fire_mode()
	_check("round_again", wpn.fire_mode() == "auto")
	w.arms.primary = "shotgun"
	w.rearm()
	wpn.draw_gun(0)
	await _frames(3)
	_check("pump_none", wpn.fire_mode() == "")
	_done()


## A round in the chamber (0.40): reloaded before it runs dry, a closed-bolt gun holds a magazine and one, and
## the reload is quicker; run dry, slower. A pump is fed shell by shell and gets no extra.
func alpha_chamber() -> void:
	_name = "chamber"
	await _ready_world()
	var wpn: Arms = w.player.weapon
	var g := "pistol"
	wpn.draw_named(g)
	await _frames(5)
	wpn.reserve = 60
	var cap := wpn.capacity()
	wpn.shells = 3
	wpn._start_reload()
	var tac_t := wpn._reload_t
	while wpn._reloading:
		await get_tree().process_frame
	_check("plus_one", wpn.shells == cap + 1, "shells=%d cap=%d" % [wpn.shells, cap])
	wpn.shells = 0
	wpn._start_reload()
	var dry_t := wpn._reload_t
	while wpn._reloading:
		await get_tree().process_frame
	_check("dry_full", wpn.shells == cap, "shells=%d" % wpn.shells)
	_check("dry_slower", dry_t > tac_t * 1.2, "tac=%.2f dry=%.2f" % [tac_t, dry_t])
	_done()


## Wear and jams (0.40): firing wears a gun; a worn one jams; reload clears it; a workbench cleaning restores it.
func alpha_jams() -> void:
	_name = "jams"
	await _ready_world()
	var wpn: Arms = w.player.weapon
	wpn.draw_named("pistol")
	await _frames(5)
	var c0 := Arms.cond_of("pistol")
	wpn.reserve = 200
	wpn.shells = wpn.capacity()
	wpn._cool = 0.0
	wpn._try_fire()
	_check("wears", Arms.cond_of("pistol") < c0, "%.3f -> %.3f" % [c0, Arms.cond_of("pistol")])
	_check("new_never", Arms.jam_chance(90.0) == 0.0 and Arms.jam_chance(0.0) > 0.04)
	w.arms.cond["pistol"] = 0.0
	var j0 := Arms.jams
	for k in 400:
		if wpn.jammed():
			break
		wpn.shells = wpn.capacity()
		wpn._cool = 0.0
		wpn._try_fire()
	_check("jams_when_worn", Arms.jams > j0 and wpn.jammed())
	var n := wpn.shells
	wpn._cool = 0.0
	wpn._try_fire()
	_check("stuck_no_shot", wpn.shells == n)
	wpn.reload_tap()
	_check("clearing", wpn._clearing)
	await get_tree().create_timer(Arms.CLEAR_T + 1.0).timeout
	_check("cleared", not wpn.jammed() and not wpn._clearing)
	# The blade drawn halfway through: the gun is still jammed when it is taken up again, and no round is lost
	wpn.shells = 5
	wpn.set_jammed(true)
	wpn._switch = 0.0
	wpn.reload_tap()
	wpn.draw_blade()
	await get_tree().create_timer(Arms.CLEAR_T + 1.0).timeout
	_check("blade_stops_clearing", wpn.blade_out and wpn.jammed() and wpn.shells == 5, "shells=%d" % wpn.shells)
	wpn.draw_named("pistol")
	wpn.set_jammed(false)
	w.arms.cond["pistol"] = 100.0
	_check("cleaned", Arms.cond_of("pistol") == 100.0)
	var d: Dictionary = WArms.clean(w.arms)
	_check("cond_saved", d.has("cond") and float(d.cond.get("pistol", -1.0)) == 100.0)
	_done()


## Through cover (0.40): a rifle round goes through a thin plank and harms what stands behind; a pistol's
## does not go through a thick block.
func alpha_pierce() -> void:
	_name = "pierce"
	await _ready_world()
	var space := w.get_world_3d().direct_space_state
	var at := w.player.global_position + Vector3(0, 30, 0)
	var mk := func(thick: float) -> StaticBody3D:
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(2, 2, thick)
		cs.shape = sh
		b.add_child(cs)
		w.add_child(b)
		b.global_position = at + Vector3(0, 0, -3)
		return b
	var plank: StaticBody3D = mk.call(0.04)
	for k in 3:
		await get_tree().physics_frame
	var face := at + Vector3(0, 0, -3 + 0.02)
	var thr := Arms.through(space, face, Vector3.FORWARD, 0.4)
	_check("rifle_through_plank", not thr.is_empty() and float(thr.k) > 0.8, str(thr))
	plank.queue_free()
	var block: StaticBody3D = mk.call(0.8)
	for k in 3:
		await get_tree().physics_frame
	var thr2 := Arms.through(space, at + Vector3(0, 0, -3 + 0.4), Vector3.FORWARD, 0.1)
	_check("pistol_stopped", thr2.is_empty())
	var thr3 := Arms.through(space, at + Vector3(0, 0, -3 + 0.4), Vector3.FORWARD, 0.6)
	_check("thick_stops_rifle", thr3.is_empty())
	block.queue_free()
	# A timber wall of a camp lets a rifle round through; one of stone, or raised to stone, does not
	var passed := []
	for b in [["wall", 0], ["stonewall", 0], ["wall", 1]]:
		var pc: Node3D = w.builder._make(b[0], false, b[1])
		w.add_child(pc)
		pc.global_position = at + Vector3(0, -1, -3)
		for k in 3:
			await get_tree().physics_frame
		var rq := PhysicsRayQueryParameters3D.create(at, at + Vector3(0, 0, -6), 1)
		var rh := space.intersect_ray(rq)
		passed.append("missed" if rh.is_empty() else not Arms.through(space, rh.position, Vector3.FORWARD, 0.6).is_empty())
		pc.queue_free()
		await get_tree().physics_frame
	_check("timber_yes_stone_no", passed == [true, false, false], str(passed))
	# The ground itself is never gone through
	var gy: float = w.terrain.height_at(w.player.global_position.x, w.player.global_position.z)
	var thr4 := Arms.through(space, Vector3(w.player.global_position.x, gy, w.player.global_position.z), Vector3.DOWN, 0.6)
	_check("not_ground", thr4.is_empty())
	_done()


## Feel, unload, brace and butt (0.40).
func alpha_handling() -> void:
	_name = "handling"
	await _ready_world()
	var wpn: Arms = w.player.weapon
	wpn.draw_named("pistol")
	await _frames(5)
	wpn.shells = 5
	var says := wpn.check_ammo()
	_check("feels", says != "", says)
	var r0 := wpn.reserve
	wpn.unload()
	_check("unloaded", wpn.shells == 0 and wpn.reserve == r0 + 5, "res %d -> %d" % [r0, wpn.reserve])
	# Butt strike: a foe close in front is struck
	var pl: Node3D = w.player
	var fwd: Vector3 = -pl.cam.global_transform.basis.z
	fwd.y = 0.0
	var e = w._spawn_one("rusher", pl.global_position + fwd.normalized() * 1.6, 0.0, 0.5, true)
	if e:
		e.global_position = pl.global_position + fwd.normalized() * 1.5
		var hp: float = e.hp
		wpn._melee_cool = 0.0
		wpn.butt_strike()
		await get_tree().create_timer(0.4).timeout
		_check("butt_lands", not is_instance_valid(e) or e.hp < hp, "hp %.1f of %.1f" % [e.hp if is_instance_valid(e) else -1.0, hp])
		if is_instance_valid(e):
			e.queue_free()
	else:
		_check("butt_lands", false, "no foe")
	# Leaning: the eye goes out to the side and the feet stay put
	var stood: Vector3 = pl.global_position
	Input.action_press("lean")
	Input.action_press("move_right")
	for k in 40:
		await get_tree().physics_frame
	_check("leans", pl.lean > 0.95 and pl.cam.position.x > 0.2, "lean=%.2f x=%.2f room=%.2f" % [pl.lean, pl.cam.position.x, pl._lean_room])
	_check("feet_stay", Vector2(pl.global_position.x - stood.x, pl.global_position.z - stood.z).length() < 0.3)
	Input.action_release("lean")
	Input.action_release("move_right")
	for k in 40:
		await get_tree().physics_frame
	_check("upright_again", absf(pl.lean) < 0.02)
	# Bracing: a ledge just under the gun
	var block := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.3, 0.2, 0.3)
	cs.shape = sh
	block.add_child(cs)
	w.add_child(block)
	var cam: Camera3D = pl.cam
	fwd = -cam.global_transform.basis.z
	fwd.y = 0.0
	block.global_position = cam.global_position + fwd.normalized() * 0.6 + Vector3.DOWN * 0.45
	for k in 3:
		await get_tree().physics_frame
	wpn._aim = 1.0
	_check("braces", wpn._brace_check() == 1.0)
	block.global_position += Vector3.DOWN * 5.0
	for k in 3:
		await get_tree().physics_frame
	wpn._aim = 1.0
	_check("no_ledge_no_brace", wpn._brace_check() == 0.0)
	block.queue_free()
	# A real rifle shot at a foe behind a plank: it is hurt, less than in the open; a thick wall keeps it whole
	if not "carbine" in w.arms.owned:
		w.arms.owned.append("carbine")
	w.arms.primary = "carbine"
	w.rearm()
	wpn.draw_gun(0)
	await _frames(5)
	var harm := []
	for thick in [0.0, 0.05, 1.5]:
		pl.pitch = 0.0
		await get_tree().physics_frame
		await get_tree().physics_frame
		fwd = -cam.global_transform.basis.z
		var foe = w._spawn_one("rusher", pl.global_position + fwd * 8.0, 0.0, 0.5, true)
		if foe == null:
			harm.append(-1.0)
			continue
		for k in 240:   # up out of the ground first: till then nothing strikes it
			# (and grown to its size: it comes up tiny, and a shot at it then can pass it by)
			if foe.collision_layer != 0 and foe.is_alive() and not foe.hidden and foe.scale.x > 0.98:
				break
			await get_tree().physics_frame
		foe.set_physics_process(false)
		foe.set_process(false)
		fwd = -cam.global_transform.basis.z   # aimed anew: the wait above is long enough to have moved
		foe.global_position = cam.global_position + fwd * 8.0
		var wall: StaticBody3D = null
		if thick > 0.0:
			wall = StaticBody3D.new()
			var wcs := CollisionShape3D.new()
			var wsh := BoxShape3D.new()
			wsh.size = Vector3(4, 4, thick)
			wcs.shape = wsh
			wall.add_child(wcs)
			w.add_child(wall)
			wall.global_transform = Transform3D(cam.global_transform.basis, cam.global_position + fwd * 4.0)
		for k in 3:
			await get_tree().physics_frame
		var was: float = foe.hp
		wpn.shells = 5
		wpn._cool = 0.0
		wpn._reloading = false
		wpn._aim = 1.0
		wpn._rec = Vector2.ZERO
		wpn._try_fire()
		harm.append(was - float(foe.hp))
		foe.queue_free()
		if wall:
			wall.queue_free()
		await _frames(30)
	_check("plank_weakens", harm[0] > 0.0 and harm[1] > 0.0 and harm[1] < harm[0], str(harm))
	_check("wall_stops", harm[2] == 0.0, str(harm))
	_check("pod_part", "bipod" in WArms.mounts_for("lmg") and "bipod" in WArms.mounts_for("sniper"))
	_done()


## The controller's wheel turns the selector and holsters, by the same way in as the keys.
func alpha_padwheel() -> void:
	_name = "padwheel"
	await _ready_world()
	var wheel: PadWheel = w.hud.root.find_children("*", "PadWheel", true, false)[0]
	var at := func(a: String) -> int:
		for i in PadWheel.ENTRIES.size():
			if PadWheel.ENTRIES[i][0] == a:
				return i
		return -1
	var each := true
	for i in PadWheel.ENTRIES.size():
		each = each and InputMap.has_action(PadWheel.ENTRIES[i][0]) and PadWheel.pick(Vector2.UP.rotated(TAU * i / PadWheel.ENTRIES.size())) == i
	_check("every_entry_reached", each)
	if not "smg" in w.arms.owned:
		w.arms.owned.append("smg")
	w.arms.primary = "smg"
	w.rearm()
	var wpn: Arms = w.player.weapon
	wpn.draw_gun(0)
	await _frames(40)
	wheel.use(at.call("fire_mode"))
	await _frames(5)
	_check("turns_selector_once", wpn.fire_mode() == "burst", wpn.fire_mode())
	wheel.use(at.call("holster"))
	await _frames(5)
	_check("holsters", w.player.relics.holstered)
	wheel.use(at.call("holster"))
	await _frames(5)
	_check("takes_up_again", not w.player.relics.holstered)
	_done()


## Folk on a base (0.42): a settler or townsman walking onto built floors stands on them, not waist-deep in them.
func alpha_folkfloor() -> void:
	_name = "folkfloor"
	await _ready_world()
	var o: Vector3 = w.player.global_position + Vector3(30, 0, 30)
	var ci0 := floori(o.x / WBuilder.GRID)
	var cj0 := floori(o.z / WBuilder.GRID)
	for i in 3:
		for j in 3:
			var b: float = w.builder._cell_base(ci0 + i, cj0 + j)
			w.builder._rq_build(1, "floor", Vector3((ci0 + i + 0.5) * WBuilder.GRID, b, (cj0 + j + 0.5) * WBuilder.GRID), 0.0)
	await _frames(10)
	var mid := Vector3((ci0 + 1.5) * WBuilder.GRID, 0, (cj0 + 1.5) * WBuilder.GRID)
	var top: float = w.ground_below(Vector3(mid.x, w.terrain.height_at(mid.x, mid.z) + 3.0, mid.z)).y
	_check("floor_built", top > w.terrain.height_at(mid.x, mid.z) + 0.05, "top=%.2f land=%.2f" % [top, w.terrain.height_at(mid.x, mid.z)])
	# One starts off the floor, on the land, and walks to its middle
	var start := mid + Vector3(-2.5 * WBuilder.GRID, 0, 0)
	start.y = w.terrain.height_at(start.x, start.z)
	var f := WTownsfolk.new().setup(w, start, 1.0, 4242)
	w.add_child(f)
	f.global_position = start
	f._to = mid
	f._wait = 0.0
	var t := 0.0
	while t < 20.0 and Vector2(f.global_position.x - mid.x, f.global_position.z - mid.z).length() > 0.6:
		await get_tree().process_frame
		t += get_process_delta_time()
		f._to = mid
		f._wait = 0.0
	_check("walks_there", Vector2(f.global_position.x - mid.x, f.global_position.z - mid.z).length() < 1.0, "t=%.1f" % t)
	_check("stands_on_floor", absf(f.global_position.y - top) < 0.08, "y=%.2f top=%.2f land=%.2f" % [f.global_position.y, top, w.terrain.height_at(mid.x, mid.z)])
	f.queue_free()
	_done()


## The mastery techniques (0.41): each gun's three, at ranks 3, 6 and 9, each against the same hand without it.
func alpha_techniques() -> void:
	_name = "techniques"
	await _ready_world()
	var wpn: Arms = w.player.weapon
	var sk = wpn._skills()
	w.player.max_health = 100000.0
	w.player.health = 100000.0
	_check("every_gun_teaches", ArmsDB.GUNS.keys().all(func(k): return WSkills.TECHNIQUES.has(k) and WSkills.TECHNIQUES[k].size() == 3))
	# A gun in hand, at a rank
	var take := func(g: String, lv: int) -> void:
		if not g in w.arms.owned:
			w.arms.owned.append(g)
		w.arms[ArmsDB.GUNS[g].slot] = g
		w.rearm()
		for id in WSkills.TECHNIQUES:
			sk.use[id] = WSkills.use_need(lv)
		wpn._spec_cache.clear()
		wpn.draw_named(g)
		wpn._switch = 0.0
		wpn._string = 0
		wpn._climb = 0.0
		wpn._rec = Vector2.ZERO
		wpn._kick = 0.0
		wpn._cool = 0.0
		wpn._quiet = 1.0
		wpn._aim = 0.0
		wpn.shells = wpn.capacity()
		wpn.reserve = 500
		w.player.cur_speed = 0.0
		w.player.crouch_k = 0.0
	# A gun's own figure at a rank, over what the rank alone would make it
	var fig := func(g: String, lv: int, key: String) -> float:
		take.call(g, lv)
		var plain := float(wpn.spec_of(g)[key])
		var b: Dictionary = sk.use_bonus(g)
		var kg: Dictionary = sk.kind_gifts(g)   # the kind's own small gifts, every fifth of its twenty ranks
		if key == "kick":
			plain *= float(b.kick) * float(sk.kick_mult()) * float(kg.kick)
		elif key == "reload_t":
			plain *= float(b.reload) * float(kg.reload)
		elif key == "aim":
			plain *= float(b.aim) * float(kg.aim)
		return float(wpn.spec()[key]) / plain
	# The same question asked of the hand with and without technique n: the share it makes
	var share := func(g: String, n: int, ask: Callable) -> float:
		take.call(g, n * 3)
		var with := float(ask.call())
		wpn.spec().tech = n - 1
		var without := float(ask.call())
		wpn.spec().tech = n
		return with / without
	var near := func(what: String, got: float, want: float) -> void:
		_check(what, absf(got - want) < 0.02, "%.3f, meant %.3f" % [got, want])
	for q in [["lmg", 6, "reload_t", 0.7], ["minigun", 3, "spin", 0.7], ["minigun", 6, "slow", 0.8 / 0.6], ["shotgun", 6, "reload_t", 0.7],
			["shotgun", 3, "rate", 0.9 * 1.3], ["shotgun", 9, "rate", 0.75], ["autoshotgun", 3, "reload_t", 0.75], ["hand_cannon", 3, "kick", 0.8],
			["hand_cannon", 6, "reload_t", 0.65], ["carbine", 6, "aim", 1.25], ["carbine", 9, "rate", 0.85], ["sniper", 9, "rate", 0.95 * 0.75],
			["pistol", 6, "reload_t", 0.7], ["revolver", 3, "reload_t", 0.7], ["rocket", 3, "reload_t", 0.75], ["rocket", 9, "reload_t", 0.5],
			["flamer", 9, "range", 1.3]]:
		near.call("%s_%d_%s" % [q[0], q[1], q[2]], fig.call(q[0], q[1], q[2]), q[3])
		if q[1] in [3, 6] and not (q[0] == "shotgun" and q[2] == "rate"):
			near.call("%s_%d_not_before" % [q[0], q[1]], fig.call(q[0], q[1] - 1, q[2]), 0.75 if q[0] == "rocket" and q[1] > 3 else 1.0)
	take.call("flamer", 3)
	near.call("flamer_wider", acos(float(wpn.spec().cone)) / acos(0.88), 1.15)
	near.call("smg_hip", share.call("smg", 1, func(): return wpn.shot_spread()), 0.8)
	# Run and gun (0.45): moving spoils the SMG's aim no more than a walk would (Marksman: a run is up to six times)
	var run_k: float = share.call("smg", 2, func():
		w.player.cur_speed = 5.0
		return wpn.shot_spread())
	_check("smg_run", run_k < 0.7, "%.3f" % run_k)
	near.call("smg_mag_dump", share.call("smg", 3, func(): return wpn._held_climb()), 0.3)
	take.call("smg", 9)
	wpn._string = 10
	near.call("smg_mag_dump_ends", wpn._held_climb(), 1.0)
	near.call("mg_steady", share.call("machine_gun", 3, func():
		wpn._aim = 1.0
		return wpn._held_climb()), 0.7)
	near.call("mg_tactical", share.call("machine_gun", 2, func():
		wpn._reloading = false
		wpn.shells = 5
		wpn._start_reload()
		var t := wpn._reload_t
		wpn._reloading = false
		return t), 0.75)
	near.call("lmg_brace", share.call("lmg", 1, func():
		w.player.crouch_k = 1.0
		return wpn.heft_now() - 1.0), 0.6)
	near.call("lmg_walking", share.call("lmg", 3, func():
		w.player.crouch_k = 0.0
		w.player.cur_speed = 3.0
		return wpn.heft_now() - 1.0), 0.7)
	near.call("minigun_sweep", share.call("minigun", 3, func(): return wpn.heft_now() - 1.0), 0.65)
	var second := func():
		wpn._string = 1
		return wpn._string_kick(0.2)
	near.call("auto_hold", share.call("autoshotgun", 2, second), 0.7)
	near.call("carbine_double", share.call("carbine", 1, second), 0.7)
	near.call("pistol_pair", share.call("pistol", 1, second), 0.6)
	near.call("pistol_draw", share.call("pistol", 3, func(): return wpn._draw_time(0.35)), 1.0 / 1.5)
	near.call("pistol9_short", share.call("pistol9", 1, func(): return wpn._held_climb()), 0.75)
	near.call("pistol9_grip", share.call("pistol9", 2, func(): return wpn._held_climb()), 0.75)
	near.call("pistol9_wander", share.call("pistol9", 3, func():
		wpn._cool = 0.0
		wpn._string = 0
		wpn.shells = 10
		var y0: float = w.player.yaw
		Arms.no_flinch = true   # the gun's fixed pattern, not the buck in green hands (0.45)
		wpn._try_fire()
		Arms.no_flinch = false
		return w.player.yaw - y0), 0.5)
	near.call("rocket_steady", share.call("rocket", 2, func(): return wpn.sway_amp(false)), 0.6)
	near.call("sniper_breath", share.call("sniper", 2, func():
		wpn._breath = 1.0
		wpn._gasp = 0.0
		Input.action_press("run")
		wpn._scope_drift(0.4, true)
		Input.action_release("run")
		return 1.0 - wpn._breath), 4.0 / 6.0)
	near.call("revolver_fan", share.call("revolver", 3, func():
		wpn._cool = 0.0
		wpn.shells = 5
		wpn._try_fire()
		return wpn._cool), 0.7 / 0.95)
	# The hand's own settling, over one step
	var settles := func():
		wpn._quiet = 0.2
		wpn._climb = 1.0
		wpn._kick = 0.0
		wpn._process(0.02)
		return 1.0 - wpn._climb
	near.call("mg_settles", share.call("machine_gun", 1, settles), 2.0)
	near.call("revolver_rolls", share.call("revolver", 2, func():
		wpn._kick = 1.0
		wpn._process(0.02)
		return 1.0 - wpn._kick), 2.0)
	# Two shells to a step, and one when only one will go in
	take.call("autoshotgun", 9)
	wpn.shells = wpn.capacity() - 3
	var r0: int = wpn.reserve
	wpn._reload_step()
	var one: int = wpn.shells
	wpn._reload_step()
	_check("auto_double_feed", one == wpn.capacity() - 1 and wpn.shells == wpn.capacity() and wpn.reserve == r0 - 3, "%d, %d of %d, reserve %d of %d" % [one, wpn.shells, wpn.capacity(), wpn.reserve, r0])
	take.call("flamer", 6)
	var f0: int = wpn.shells
	for k in 20:
		wpn._cool = 0.0
		wpn._try_fire()
	_check("flamer_fuel", f0 - wpn.shells == 16, "20 licks used %d" % (f0 - wpn.shells))
	# Both barrels: let go quickly it is one, held it is both
	take.call("hand_cannon", 9)
	wpn._both_t = 0.05
	wpn._both_tick(0.02, false)
	var left: int = wpn.shells
	take.call("hand_cannon", 9)
	wpn._both_t = 0.0
	wpn._both_tick(0.2, true)
	_check("both_barrels", left == 1 and wpn.shells == 0, "tapped leaves %d, held leaves %d" % [left, wpn.shells])
	# The bolt: a green hand's eye leaves the glass to work it (on the pull after the shot), a practised one's stays
	var seen: Array = []
	for lv in [0, 3]:
		take.call("sniper", lv)
		wpn.in_town = false
		wpn.debug_aim = true
		await _frames(40)
		var up: float = wpn._aim
		wpn._cool = 0.0
		wpn._try_fire()
		wpn._cool = 0.0
		wpn._try_fire()   # works the bolt
		var least := 1.0
		for k in 40:
			await get_tree().process_frame
			least = minf(least, wpn._aim)
		seen.append(Vector2(up, least))
	wpn.debug_aim = false
	_check("sniper_glass", seen[0].x > 0.9 and seen[0].y < 0.6 and seen[1].x > 0.9 and seen[1].y > 0.9, str(seen))
	# A rocket that strikes teaches the launcher, which it never did before
	take.call("rocket", 0)
	var foe = w.spawn_at("rusher", w.player.global_position + Vector3(0, 0.5, -14))
	foe.hp = 100000.0
	foe.set_meta("raid", true)
	await _frames(20)
	var u0 := float(sk.use.get("rocket", 0))
	var rk := Arms.Rocket.new()
	rk.owner_player = w.player
	rk.dmg = 10.0
	rk.vel = Vector3(0, -30, 0)
	w.add_child(rk)
	rk.global_position = foe.global_position + Vector3(0, 3, 0)
	await get_tree().create_timer(1.0).timeout
	_check("rocket_practises", float(sk.use.get("rocket", 0)) > u0, "%s -> %s" % [u0, sk.use.get("rocket", 0)])
	# Learnt aloud, and only once
	take.call("smg", 2)
	sk.use["smg"] = WSkills.use_need(3) - 1
	Game.main.hud._toast_queue.clear()
	wpn._practise("smg", {foe: 1})
	wpn._practise("smg", {foe: 1})
	var said: Array = (Game.main.hud._toast_queue + [Game.main.hud.toast.text]).filter(func(x): return "Hip control" in x)
	_check("announced", said.size() == 1, str(said))
	print("ALPHA techniques text: ", WSkills.use_text(3, "smg"), " / ", WSkills.use_text(9, "smg"), " / ", WSkills.use_text(4, "blade"))
	_done()


## The town's reach (0.41): night danger grows with distance from a town's wall; a bare campfire wards only a few
## paces and the night's walkers still come to it; a snug camp (roof and walls) keeps the night off; a night slept
## in the open is light, and may be broken; two hours before dusk the nearest town is named.
func alpha_reach() -> void:
	_name = "reach"
	await _ready_world()
	var k := "cinderwick"
	var tc: Vector3 = w.gpos(WPlaces.spos(k))
	var r: float = WPlaces.SETTLEMENTS[k].radius
	_check("band_town", w.reach_band(tc) == 0)
	# Out along the bearing that stays longest on dry land, to the dark country
	var far := Vector3.INF
	for a in 24:
		var dir := Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0))
		var q: Vector3 = tc + dir * (r + 600.0)
		if not w.terrain.is_water(q.x, q.z, 0.0) and w.reach_band(q) == 2 and not w.safe_at(q) and w.terrain.normal_at(q.x, q.z).y > 0.93:
			far = w.gpos(Vector2(q.x, q.z))
			break
	_check("found_dark_country", far != Vector3.INF)
	if far == Vector3.INF:
		_done()
		return
	_check("band_roads", w.reach_band(tc + (far - tc).normalized() * (r + 300.0)) == 1)
	w.player.place(far + Vector3(0, 1.0, 0), 0.0)
	await _frames(30)
	for e in w.enemies:
		if is_instance_valid(e):
			e.die(false)
	w.builder._rq_build(1, "campfire", far, 0.0)
	await _frames(5)
	var fire := -1
	for pid in w.pieces:
		if w.pieces[pid].kind == "campfire" and w.pieces[pid].pos.distance_to(far) < 2.0:
			fire = pid
	_check("fire_built", fire >= 0 and w.burning(fire))
	_check("bare_ward_close", w.base_at(far + Vector3(10, 0, 0)) == fire)
	_check("bare_ward_small", w.base_at(far + Vector3(25, 0, 0)) < 0)
	_check("bare_not_sheltered", not w.sheltered_at(far))
	_check("bare_chests_whole", w.base_at(far + Vector3(30, 0, 0), 0.0, true) == fire)
	# (What the night sends hunts the pilgrim through what follows: they must not fall, or the dusk check finds
	# them failed, and no town is marked for one who has fallen)
	w.player.max_health = 100000.0
	w.player.health = 100000.0
	# The night comes to a bare fire
	w.nights = 3
	w.clock = 22.0
	w.night = true
	var made: Array = w._night_wave()
	_check("wave_at_bare_fire", made.size() > 0, "n=%d" % made.size())
	await _frames(20)
	var alive_in := 0
	for e in made:
		if is_instance_valid(e) and e.is_alive():
			alive_in += 1
	w._keep_safe()
	var kept := 0
	for e in made:
		if is_instance_valid(e) and e.is_alive():
			kept += 1
	_check("bare_fire_keeps_none_out", kept == alive_in, "%d of %d" % [kept, alive_in])
	for e in w.enemies:
		if is_instance_valid(e):
			e.die(false)
	# A night slept here is light
	w.rest = 10.0
	await w._w_sleep_through()
	_check("open_sleep_light", absf(w.rest - w.OPEN_REST) < 1.0, "rest=%.0f" % w.rest)
	# A broken night: hours pass, the night goes on, something comes
	w.clock = 22.0
	w.night = true
	w.rest = 10.0
	var before: int = w.alive_count()
	await w._w_sleep_broken(2.0)
	await _frames(5)
	_check("broken_hours", absf(w.clock - 24.0) < 0.05 or absf(w.clock) < 0.05, "clock=%.2f" % w.clock)
	_check("broken_rest_partial", w.rest > 10.0 and w.rest <= w.OPEN_REST, "rest=%.0f" % w.rest)
	_check("broken_wakes_foes", w.alive_count() > before, "%d -> %d" % [before, w.alive_count()])
	# The foes that sleep just woke are real, and the pilgrim lies down again by the snug fire below: kept from
	# falling to them there, or the pilgrim is down (and given no dusk mark) for the rest of the test
	w.dev.god = true
	for e in w.enemies:
		if is_instance_valid(e):
			e.die(false)
	# Roof and walls make it snug: the whole ground, and the night stays off
	var fwd := Vector3(0, 0, 1)
	for spot in [Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
		var p: Vector3 = far + spot
		w.builder._rq_build(1, "wall", Vector3(p.x, w.terrain.height_at(p.x, p.z), p.z), atan2(spot.x, spot.z))
	w.builder._rq_build(1, "roof", far + Vector3(0, 3.0, 0), 0.0)
	await _frames(5)
	w._snug.clear()
	var roofs := w.pieces.values().filter(func(pc): return pc.kind == "roof").size()
	var walls := w.pieces.values().filter(func(pc): return pc.kind == "wall").size()
	_check("snug", w.snug_fire(fire), "roofs=%d walls=%d" % [roofs, walls])
	_check("snug_whole_ground", w.base_at(far + Vector3(30, 0, 0)) == fire)
	_check("snug_sheltered", w.sheltered_at(far))
	var made2: Array = w._night_wave()
	_check("no_wave_at_snug", made2.is_empty(), "n=%d" % made2.size())
	w.rest = 10.0
	await w._w_sleep_through()
	_check("snug_sleep_full", w.rest > 99.0, "rest=%.0f" % w.rest)
	# Dread grows faster out here than on the roads, and not at all by a snug fire
	w.clock = 22.0
	w.night = true
	var dr = w.dread
	_check("dread_off_snug", dr.rate(far) < 0.0)
	var road: Vector3 = tc + (far - tc).normalized() * (r + 300.0)
	var out: Vector3 = far + (far - tc).normalized() * 60.0
	_check("dread_faster_far", w.reach_band(out) >= 2 and dr.rate(out) > dr.rate(road), "band %d: %.3f vs %.3f" % [w.reach_band(out), dr.rate(out), dr.rate(road)])
	# In the town, no wave comes
	w.player.place(tc + Vector3(3, 1.0, 3), 0.0)
	await _frames(30)
	var made3: Array = w._night_wave()
	_check("no_wave_in_town", made3.is_empty())
	# Two hours before dusk, out on the roads: the nearest town is named and marked
	w.player.place(w.gpos(Vector2(road.x, road.z)) + Vector3(0, 1.0, 0), 0.0)
	await _frames(30)
	w.night = false
	w.clock = w.weather.dusk() - 1.5
	w._dusk_warned = -1
	w.dusk_mark = []
	w._dusk_tick()
	_check("dusk_mark", not w.dusk_mark.is_empty() and str(w.dusk_mark[1]) == WPlaces.SETTLEMENTS[k].name, str(w.dusk_mark))
	# A lit beacon's night ground is the smaller one
	_check("beacon_night_smaller", WPlaces.BEACON_NIGHT < WPlaces.BEACON_SAFE)
	_done()


## What a town is for (0.41, WTowns): the smith, the healer, the coffer, the week's needs, the caravan, the night at
## the wall, and a town grown with its standing.
func alpha_towns() -> void:
	_name = "towns"
	await _ready_world()
	var t: WTowns = w.towns
	var k := "cinderwick"
	var tc: Vector3 = w.gpos(WPlaces.spos(k))
	w.player.place(tc + Vector3(3, 1.0, 3), 0.0)
	await _frames(30)
	w.inv.add("salt", 200)
	# The smith
	var guns: Array = t._guns()
	_check("has_guns", not guns.is_empty(), str(guns))
	var a: Dictionary = Game.arms_now()
	if not a.get("cond") is Dictionary:
		a["cond"] = {}
	for g in guns:
		a.cond[g] = 30.0
	var cost := t.care_cost()
	var salt0: int = w.inv.count("salt")
	t.care(k)
	_check("care_new", guns.all(func(g): return Arms.cond_of(g) >= 99.9), "cost=%d" % cost)
	_check("care_paid", w.inv.count("salt") == salt0 - cost)
	_check("care_nothing_left", t.care_cost() == 0)
	# The healer
	w.player.health = 10.0
	w.rest = 20.0
	t.tend()
	_check("tend_health", w.player.health >= w.player.max_health - 0.1)
	_check("tend_rest", w.rest >= 54.0, "rest=%.0f" % w.rest)
	# The coffer
	_check("no_coffer_yet", not t.has_coffer(k))
	t.coffer(k)
	await _frames(5)
	_check("coffer_made", t.has_coffer(k) and (w.containers[t.coffer_id(k)] as Array).size() == WTowns.COFFER_SLOTS)
	w.ui.close_all()
	# Asked for from the talk window, as a player does: the coffer stays open over the talk, and takes things
	w.ui.open_dialogue("maud")
	var ask := ""
	var said: Callable
	for o in w.ui.talk_menu().services:
		if str(o[0]).contains("coffer"):
			ask = str(o[0])
			said = o[1]
	_check("coffer_asked", ask != "", ask)
	if ask != "":
		said.call()
	await _frames(5)
	_check("coffer_open", w.ui._panel_name == "container" and w.ui._cont_id == t.coffer_id(k), "%s %s" % [w.ui._panel_name, w.ui._cont_id])
	var shown := _shown_text(w.ui._body)
	_check("coffer_shown", shown.contains("Your pack") and shown.contains("Kept for the whole fellowship"), shown.left(120))
	w.inv.add("scrap", 3)
	var slot := -1
	for i in w.inv.slots.size():
		if w.inv.slots[i] != null and w.inv.slots[i].id == "scrap":
			slot = i
	w.ui._put(slot)
	await _frames(5)
	var kept := 0
	for it in w.containers[t.coffer_id(k)]:
		if it != null and str(it[0]) == "scrap":
			kept += int(it[1])
	_check("coffer_keeps", kept >= 3, "kept=%d" % kept)
	w.ui.close_all()
	# The week's needs
	var nd: Array = t.needs(k)
	_check("needs_three", nd.size() == 3, str(nd))
	_check("needs_same_twice", str(t.needs(k)) == str(nd))
	var own := str(w.HOME_STEP_STUFF.get(w.land_at(tc), ""))
	_check("needs_not_own", not nd.any(func(n): return n[0] == own))
	w.inv.add(nd[0][0], int(nd[0][1]))
	var coin0: int = w.inv.count("coin")
	var rep0 := int(w.rep.get(k, 0))
	t.needs_talk(k)
	await _frames(3)
	_check("need_paid", w.inv.count("coin") == coin0 + int(nd[0][1]) * int(nd[0][2]))
	_check("need_flagged", w.flags.has(t.need_flag(k, 0)))
	_check("need_standing", int(w.rep.get(k, 0)) == rep0 + WTowns.NEED_REP, "%d -> %d" % [rep0, int(w.rep.get(k, 0))])
	# The caravan: every road safe, out an hour after dawn
	for tk in WPlaces.SETTLEMENTS:
		w.town_roads.safety[tk] = 100
	w.night = false
	var c := t.caravan_today()
	_check("caravan_today", not c.is_empty())
	if not c.is_empty():
		w.clock = float(c.out) - 0.2
		_check("caravan_not_yet", t.caravan_along(c) < 0.0)
		# After midnight, before it leaves: still in its yard, and not counted as arrived
		w.clock = 2.0
		w.night = true
		t.host_caravan(1.0)
		_check("caravan_small_hours", t.caravan_along(c) < 0.0 and t._arrived != w.day, "arrived=%d day=%d" % [t._arrived, w.day])
		w.night = false
		var half_h: float = float(c.len) * 0.55 / WTowns.CARAVAN_SPEED / w.DAY_SECONDS * 24.0
		w.clock = float(c.out) + half_h
		var along := t.caravan_along(c)
		_check("caravan_halfway", along > float(c.len) * 0.5 and along < float(c.len), "%.0f of %.0f" % [along, float(c.len)])
		var at := t.caravan_pos(c, along)
		w.player.place(at + Vector3(4, 1.0, 0), 0.0)
		await _frames(40)
		t.local_tick(0.1)
		_check("caravan_seen", is_instance_valid(t._node) and t._node.global_position.distance_to(t.caravan_pos(c, t.caravan_along(c))) < 1.0)   # (it has walked on meanwhile)
		_check("caravan_marked", not t.caravan_mark().is_empty())
		t.host_caravan(1.0)
		_check("caravan_set_upon", not t._ambush.is_empty(), "foes=%d" % t._ambush.size())
		t.host_caravan(1.0)
		var held := t.held
		_check("caravan_held", held > 0.0 and t.caravan_along(c) < along + 0.1)
		for e in t._ambush:
			if is_instance_valid(e):
				e.die(false)
		await _frames(3)
		# To the end of its road, the pilgrim walking with it
		var end_at := t.caravan_pos(c, float(c.len))
		w.player.place(end_at + Vector3(4, 1.0, 0), 0.0)
		await _frames(40)
		var coin1: int = w.inv.count("coin")
		w.clock = float(c.out) + (float(c.len) / WTowns.CARAVAN_SPEED + t.held + 5.0) / w.DAY_SECONDS * 24.0
		t.host_caravan(1.0)
		await _frames(3)
		_check("caravan_paid", w.inv.count("coin") == coin1 + t.caravan_pay(c), "%d -> %d" % [coin1, w.inv.count("coin")])
		# The same day loaded again: the cart is already in, and does not pay twice
		t._arrived = -1
		t._on_road = -1
		t.host_caravan(1.0)
		await _frames(3)
		_check("caravan_paid_once", t._arrived == w.day and w.inv.count("coin") == coin1 + t.caravan_pay(c))
	# The night at the wall: its roads gone dangerous, one of the fellowship inside
	w.player.place(tc + Vector3(3, 1.0, 3), 0.0)
	await _frames(30)
	for e in w.enemies:
		if is_instance_valid(e):
			e.die(false)
	w.town_roads.safety[k] = 5
	w.night = true
	w.clock = 22.0
	w.nights = 4
	# Dangerous roads make it likely, not certain (0.44.1): some night soon it comes, and then it rests
	w.flags.erase("wall_last")
	var comes := 0
	for n in range(4, 34):
		w.nights = n
		if not Wasteland.great_night(n + 1) and t.wall_night(k):
			comes += 1
	_check("wall_dangerous_some", comes >= 3 and comes <= 22, "%d of 30" % comes)
	w.nights = 4
	while not t.wall_night(k) or Wasteland.great_night(w.nights + 1):
		w.nights += 1
	_check("wall_night", t.wall_night(k))
	w.flags["wall_last"] = w.nights - 1
	_check("wall_rests", not t.wall_night(k))
	w.flags.erase("wall_last")
	# The night come to the wall: out of doors one can be hunted there and can shoot back; a town at peace keeps its watch
	var by_wall: Vector3 = tc + Vector3(3, 1.0, 3)
	_check("town_at_peace", w.sheltered(by_wall) and w.on_safe(by_wall))
	t.on_shared("wall", [k, "The bell."])
	_check("wall_hunted", not w.sheltered(by_wall) and w.on_safe(by_wall))
	var by := w.spawn_at("rusher", by_wall + Vector3(12, 1, 0))
	_check("wall_guns_live", not w.on_safe(by_wall))
	by.die(false)
	t.wall_at.clear()
	t.host_wall(1.0)
	await _frames(3)
	_check("wall_told_first", t.wall_here(by_wall) and int((t._wall.get(k, {}) as Dictionary).get("n", -1)) == 0 and w.music.want() == "wall")
	for i in int(WTowns.WALL_WARN) + 5:
		t.host_wall(1.0)
	var s: Dictionary = t._wall.get(k, {})
	_check("wall_came", int(s.get("n", 0)) >= 1 and not (s.get("foes", []) as Array).is_empty(), str(s.get("n", 0)))
	await _frames(20)
	var still := (s.get("foes", []) as Array).filter(func(e): return is_instance_valid(e) and e.is_alive()).size()
	w._keep_safe()
	var after := (s.get("foes", []) as Array).filter(func(e): return is_instance_valid(e) and e.is_alive()).size()
	_check("wall_foes_not_taken", after == still, "%d -> %d" % [still, after])
	for e in s.get("foes", []):
		if is_instance_valid(e):
			e.die(false)
	t.host_wall(1.0)
	var rep1 := int(w.rep.get(k, 0))
	t.dawn_wall()
	await _frames(3)
	_check("wall_held_standing", int(w.rep.get(k, 0)) > rep1, "%d -> %d" % [rep1, int(w.rep.get(k, 0))])
	# A town grows: the stable at FRIEND, the warden's lamps at WARDEN, and the watch reaches further
	var edge: Vector3 = tc + Vector3(0, 0, float(WPlaces.SETTLEMENTS[k].radius) + w.TOWN_SAFE + 10.0)
	_check("watch_short_before", not w.town_watch_at(edge))
	w.rep[k] = WTowns.WARDEN
	t.grow_tick()
	_check("stable_up", (t._built.get(k, {}) as Dictionary).has("stable"))
	_check("lamps_up", (t._built.get(k, {}) as Dictionary).has("lamps"))
	_check("watch_further", w.town_watch_at(edge))
	# The talk is better after dark: two rumours at the inn
	var known0: int = w.town_people._rumoured.size()
	w.night = true
	w.town_people.inn_talk(k)
	_check("inn_two_at_night", w.town_people._rumoured.size() == known0 + 2, "%d -> %d" % [known0, w.town_people._rumoured.size()])
	_done()


## Foes shut out of a town (0.42): one that chased a pilgrim in to a town's watch does not stand frozen at its edge.
## It runs about the edge, outside the watch and harming no one; one within the watch runs out of it; and after a
## while each gives the town up and goes back into the waste, where it is lost.
func alpha_prowl() -> void:
	_name = "prowl"
	await _ready_world()
	var k := "cinderwick"
	var c2 := WPlaces.spos(k)
	var tc: Vector3 = w.gpos(c2)
	w.night = false
	w.clock = 12.0
	w.player.place(tc + Vector3(3, 1.0, 3), 0.0)
	await _frames(30)
	for e in w.enemies:
		if is_instance_valid(e):
			e.die(false)
	var ring: Vector3 = w.shelter_ring(w.player.global_position)
	_check("ring", ring != Vector3.INF and is_equal_approx(ring.y, float(WPlaces.SETTLEMENTS[k].radius) + w.TOWN_SAFE), str(ring))
	var R := ring.y
	var flat_r := func(e: Node3D) -> float: return Vector2(e.global_position.x, e.global_position.z).distance_to(c2)
	# Outside the edge: a box cat, a crawling one, and one in a body of its own, each come running to the town
	var foes := {}
	var dirs := {"box_cat": Vector2(1, 0), "rusher": Vector2(0, 1), "unlit_blade": Vector2(-1, 0)}
	for kind in dirs:
		var at: Vector2 = c2 + (dirs[kind] as Vector2) * (R + 4.0)
		var f: LesserSpeeb = w._spawn_one(kind, w.gpos(at) + Vector3(0, 1.0, 0), 0.5, 1.5, true)
		if f:
			foes[kind] = {"f": f, "from": f.global_position, "went": 0.0, "least": INF}
	_check("spawned", foes.size() == 3, str(foes.keys()))
	var hp0: float = w.player.health
	for i in 360:
		await get_tree().physics_frame
		for kind in foes:
			var d: Dictionary = foes[kind]
			var f = d.f
			if is_instance_valid(f) and f.is_alive():
				d.went += Vector2(f.velocity.x, f.velocity.z).length() * get_physics_process_delta_time()
				if i > 120:
					d.least = minf(d.least, flat_r.call(f))
	for kind in foes:
		var d: Dictionary = foes[kind]
		var f = d.f
		var alive: bool = is_instance_valid(f) and f.is_alive()
		_check("prowls_" + kind, alive and f._prowl and float(d.went) > 8.0, "went=%.1f" % float(d.went))
		_check("keeps_out_" + kind, float(d.least) > R - 3.0, "least=%.1f R=%.1f" % [float(d.least), R])
	_check("harms_none", w.player.health >= hp0, "%.1f -> %.1f" % [hp0, w.player.health])
	# One within the watch runs out of it. (Deeper in than TOWN_SAFE - 6 the night's sweep takes it at once, as it
	# takes any foe that rises in a town: Wasteland, "none of the night's raiders may stand within a town's watch".)
	var inside: LesserSpeeb = w._spawn_one("howler", w.gpos(c2 + Vector2(0, -1) * (R - 4.0)) + Vector3(0, 1.0, 0), 0.5, 1.5, true)
	var got_out := false
	for i in 600:
		await get_tree().physics_frame
		if inside == null or not is_instance_valid(inside) or not inside.is_alive():
			break
		if flat_r.call(inside) > R:
			got_out = true
			break
	_check("runs_out", got_out, "r=%.1f" % (flat_r.call(inside) if is_instance_valid(inside) else -1.0))
	# Walking out to them, they hunt again
	var bc = foes.get("box_cat", {}).get("f")
	if bc and is_instance_valid(bc) and bc.is_alive():
		var was: Vector3 = w.player.global_position
		w.player.place(bc.global_position + Vector3(0, 1.0, 0) + (bc.global_position - tc).normalized() * 6.0, 0.0)
		await _frames(3)
		_check("hunts_outside", not bc._prowl)
		w.player.place(was, 0.0)
		await _frames(3)
	# Given the town up, each goes back into the waste and is lost there
	for kind in foes:
		var f = foes[kind].f
		if is_instance_valid(f) and f.is_alive():
			f._prowl_t = LesserSpeeb.PROWL_FOR + 1.0
	for i in 2400:
		await get_tree().physics_frame
		if foes.values().all(func(d): return not is_instance_valid(d.f) or not d.f.is_alive()):
			break
	for kind in foes:
		var f = foes[kind].f
		_check("gone_" + kind, not is_instance_valid(f) or not f.is_alive(), "r=%.1f" % (flat_r.call(f) if is_instance_valid(f) else -1.0))
	_done()


## The city (0.41): Saint Hesk's Crossing within a stone wall; the ground within it clear of ruins and resource
## spots; its great gates shut at the dusk bell and open at a knock only to those it knows or will take a toll from;
## the quarters turn the cast-out away until the little towns speak for them; the pit's three rounds pay.
func alpha_city() -> void:
	_name = "city"
	await _ready_world()
	var k: String = w.town_build.city_key()
	_check("city_is_hesk", k == "hesk")
	var c: Vector3 = w.gpos(WPlaces.spos(k))
	var R: float = WPlaces.SETTLEMENTS[k].radius
	_check("watch_covers_quarters", w.settlement_at(c + Vector3(0, 0, R - 5.0)) == k and w.settlement_at(c + Vector3(R + 40.0, 0, 0)) == "")
	var ruins_in := w.ruins.filter(func(r): return Vector2(r.pos.x, r.pos.z).distance_to(Vector2(c.x, c.z)) < R + 10.0).size()
	_check("no_ruins_inside", ruins_in == 0, "n=%d" % ruins_in)
	var nodes_in := w.nodes.filter(func(nd): return Vector2(nd.pos.x, nd.pos.z).distance_to(Vector2(c.x, c.z)) < R and is_instance_valid(nd.node) and nd.node.position.y > nd.pos.y - 100.0).size()
	_check("no_spots_inside", nodes_in == 0, "n=%d" % nodes_in)
	var plan: Array = w.town_build._city_plan(k)
	var houses: int = w.city.plots.size()
	_check("houses", houses >= 180, "n=%d" % houses)
	# No terrace house stands on a street or in a square
	var on_st := 0
	for b in w.city.plots:
		for q in WCity.corners(b, -0.15):
			if WCity.on_street(q):
				on_st += 1
	_check("houses_off_streets", on_st == 0, "corners=%d" % on_st)
	# Every street, square and door can be walked to from the south gate
	var walk: Dictionary = await _city_walk(c, R)
	_check("streets_walkable", int(walk.street_cut) <= int(walk.street) / 200, "street cells=%d cut off=%d at %s" % [walk.street, walk.street_cut, str(walk.cut_at)])
	_check("folk_reachable", (walk.folk_cut as Array).is_empty(), str(walk.folk_cut))
	_check("doors_reachable", int(walk.doors_cut) == 0, "doors=%d cut=%d" % [walk.doors, walk.doors_cut])
	_check("chapel_reachable", bool(walk.chapel))
	print("ALPHA city walk free=%d reached=%d" % [walk.free, walk.reached])
	var outer: Array = (w.town_roads.gates.get(k, []) as Array).filter(func(g): return g.get("outer", false))
	_check("great_gates", outer.size() == 2)
	_check("city_inn_bed", w.town_build.inn_beds.any(func(b): return (b as Vector3).distance_to(c) > 50.0 and (b as Vector3).distance_to(c) < R))
	_check("pit_placed", w.town_build.city_pit != Vector3.INF)
	# The quarters turn the cast-out away
	for tk in w.rep.keys():
		w.rep[tk] = 0
	w.lit.clear()
	_check("refused_at_first", w.towns.refuses("odile") and not w.towns.refuses("hesk_marro" if WPlaces.PEOPLE.has("hesk_marro") else "orla"))
	w.rep["cinderwick"] = 10
	_check("served_once_spoken_for", not w.towns.refuses("odile"))
	w.rep["cinderwick"] = 0
	# The great gates at night
	var gi := (w.town_roads.gates[k] as Array).find(outer[0])
	w.night = true
	w.clock = 22.0
	w._gates_tick(1.0)
	_check("shut_at_night", outer[0].leaf.visible)
	w.inv.add("salt", 40)
	w._knock(k, gi)
	w._gates_tick(0.1)
	_check("cast_out_refused", outer[0].leaf.visible)
	var was_at: Vector3 = w.player.global_position
	w.player.global_position = c + Vector3(0, 1.0, R - 3.0)
	w._knock(k, gi)
	w._gates_tick(0.1)
	_check("let_out_at_night", not outer[0].leaf.visible)
	w.player.global_position = was_at
	w.town_roads._gate_open_t.clear()
	w._gates_tick(0.1)
	w.rep["cinderwick"] = 10
	var salt0: int = w.inv.count("salt")
	w._knock(k, gi)
	w._gates_tick(0.1)
	_check("toll_opens", not outer[0].leaf.visible and w.inv.count("salt") == salt0 - WTownBuild.CITY_TOLL)
	w.town_roads._gate_open_t.clear()
	w.rep[k] = WTownBuild.CITY_KNOWN
	salt0 = w.inv.count("salt")
	w._gates_tick(0.1)
	w._knock(k, gi)
	w._gates_tick(0.1)
	_check("known_opens_free", not outer[0].leaf.visible and w.inv.count("salt") == salt0)
	w.night = false
	w.clock = 12.0
	w._gates_tick(0.1)
	_check("open_by_day", not outer[0].leaf.visible)
	# The pit: three rounds, and paid
	w.player.place(w.town_build.city_pit + Vector3(0, 1.0, 0), 0.0)
	await _frames(40)
	for e in w.enemies:
		if is_instance_valid(e):
			e.die(false)
	var coin0: int = w.inv.count("coin")
	w.towns.pit_ask()
	var rounds := 0
	for s in 120:
		w.towns.host_pit(1.0)
		if w.towns._pit.is_empty():
			break
		rounds = int(w.towns._pit.round)
		for e in w.towns._pit.foes:
			if is_instance_valid(e):
				e.die(false)
		await _frames(1)
	await _frames(3)
	_check("pit_rounds", rounds == WTowns.PIT_ROUNDS, "rounds=%d" % rounds)
	_check("pit_paid", w.inv.count("coin") == coin0 + WTowns.PIT_COIN, "%d -> %d" % [coin0, w.inv.count("coin")])
	# While the pit is on a gun is live in it and a foe may strike; not before it, nor elsewhere in the city
	var in_pit: Vector3 = w.town_build.city_pit + Vector3(0, 1.0, 0)
	_check("pit_quiet_after", w.on_safe(in_pit) and w.sheltered(in_pit))
	w.towns.on_shared("pit_start", [0])
	_check("pit_live", not w.on_safe(in_pit) and not w.sheltered(in_pit) and w.on_safe(c) and w.sheltered(c))
	w.towns.pit_on = false
	w.towns._pit = {}
	# A camp from before the city: no house over it, and set down once on the levelled ground, all by one height
	var home: Vector2 = w.city.plots[7].c
	var at := Vector3(c.x + home.x, 0, c.z + home.y)
	var built: Array = w._built_at
	w._built_at = [Vector2(at.x, at.z)]
	var again := WCity.new().setup(w, k, c)
	w.add_child(again)
	again.build()
	_check("no_house_on_a_camp", again.plots.size() < w.city.plots.size() and not again.plots.any(func(b): return WCity.dist_to(b, home) < 3.0), "%d of %d" % [again.plots.size(), w.city.plots.size()])
	again.queue_free()
	w._built_at = built
	var gy: float = w.terrain.height_at(at.x, at.z)
	var far := Vector3(c.x + 900.0, 5.0, c.z)
	var old := {"gen": 4, "flags": {}, "pieces": {1: ["campfire", Vector3(at.x, gy + 3.0, at.z), 0.0, 1.0], 2: ["roof", Vector3(at.x + 2.0, gy + 6.0, at.z), 0.0, 1.0], 3: ["campfire", far, 0.0, 1.0]},
		"satchels": {"a": [Vector3(at.x, gy, at.z), true], "b": [far, true]}}
	w._resettle_camps(old)
	_check("grave_not_in_a_house", Vector2(old.satchels.a[0].x - c.x, old.satchels.a[0].z - c.z).length() < 12.0 and old.satchels.b[0] == far)
	_check("camp_set_down", absf(old.pieces[1][1].y - gy) < 0.01 and absf(old.pieces[2][1].y - gy - 3.0) < 0.01 and old.pieces[3][1] == far, str(old.pieces))
	old.pieces[1][1].y = gy + 1.0
	w._resettle_camps(old)
	_check("camp_set_down_once", absf(old.pieces[1][1].y - gy - 1.0) < 0.01)
	var stood: Vector3 = w._clear_of_city(Vector3(at.x, gy, at.z))
	_check("not_left_in_a_house", Vector2(stood.x, stood.z).distance_to(Vector2(c.x, c.z)) < 12.0 and w._clear_of_city(far) == far and w._clear_of_city(Vector3(c.x + 3.0, gy - 5.0, c.z + 75.0)).y > gy - 3.0)
	print("ALPHA city plan=%d houses=%d nodes_in_scene=%d" % [plan.size(), houses, w.get_child_count()])
	_done()


## The city walked over on a grid a pace wide: which cells a pilgrim fits in (a body of 0.36 paces' reach, from
## knee height up, so steps and doorsills are walked over), and which of those can be reached from the south gate.
func _city_walk(c: Vector3, R: float) -> Dictionary:
	await _frames(5)
	# (its doors opened, as a pilgrim opens them: WTownDoors)
	WTownDoors._place_pending()
	for d in WTownDoors.all:
		if is_instance_valid(d.parent) and d.locked == "" and not d.knock and (d.at as Vector3).distance_to(c) < R + 20.0:
			w.doors.set_open(str(d.id), true)
	await w.get_tree().create_timer(1.5).timeout
	var space := w.get_world_3d().direct_space_state
	var shape := CylinderShape3D.new()
	shape.radius = 0.36
	shape.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.collide_with_areas = false
	q.exclude = [w.player.get_rid()] if w.player is CollisionObject3D else []
	var n := int(R) * 2
	var free := {}
	for j in n:
		for i in n:
			var p := Vector2(i - R + 0.5, j - R + 0.5)
			if p.length() > R - 1.5:
				continue
			var y: float = w.terrain.height_at(c.x + p.x, c.z + p.y)
			q.transform = Transform3D(Basis(), Vector3(c.x + p.x, y + 1.05, c.z + p.y))
			if space.intersect_shape(q, 1).is_empty():
				free[Vector2i(i, j)] = true
	var start := Vector2i(int(R), int(R + R - 4.0))
	var reached := {start: true}
	var todo := [start]
	while not todo.is_empty():
		var cur: Vector2i = todo.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: Vector2i = cur + d
			if free.has(nx) and not reached.has(nx):
				reached[nx] = true
				todo.append(nx)
	var cell := func(p: Vector2) -> Vector2i: return Vector2i(floori(p.x + R), floori(p.y + R))
	var near_reached := func(p: Vector2, r: float) -> bool:
		var cc: Vector2i = cell.call(p)
		for dj in range(-ceili(r), ceili(r) + 1):
			for di in range(-ceili(r), ceili(r) + 1):
				if reached.has(cc + Vector2i(di, dj)):
					return true
		return false
	var street := 0
	var street_cut := 0
	var cut_at: Array = []
	var rooms: Array = []   # the buildings entered: their insides are not streets
	for b in w.town_build._city_plan(w.town_build.city_key()):
		rooms.append(w.town_build._plan_rect(b))
	for key in free:
		var p := Vector2(key.x - R + 0.5, key.y - R + 0.5)
		if WCity.on_street(p) and not rooms.any(func(rc): return Geometry2D.is_point_in_polygon(p, rc)):
			street += 1
			if not reached.has(key):
				street_cut += 1
				if cut_at.size() < 6:
					cut_at.append(Vector2i(int(p.x), int(p.y)))
	var folk_cut: Array = []
	for pid in WPlaces.PEOPLE:
		var pd: Dictionary = WPlaces.PEOPLE[pid]
		if pd.at == w.town_build.city_key() and not near_reached.call(pd.off as Vector2, 1.5):
			folk_cut.append(pid)
	var doors := 0
	var doors_cut := 0
	for dr in w.town_build.town_doors:
		var o: Vector3 = dr[0]
		var p := Vector2(o.x - c.x, o.z - c.z)
		if p.length() < R - 2.0 and p.length() > 40.0:
			doors += 1
			if not near_reached.call(p, 1.0):
				doors_cut += 1
	if OS.get_environment("CITY_WALK_PNG") != "":
		var img := Image.create(n, n, false, Image.FORMAT_RGB8)
		img.fill(Color(0.15, 0.1, 0.1))
		for key in free:
			var p := Vector2(key.x - R + 0.5, key.y - R + 0.5)
			img.set_pixel(key.x, key.y, Color(0.3, 0.8, 0.3) if reached.has(key) else (Color(1, 0, 0) if WCity.on_street(p) else Color(0.9, 0.7, 0.2)))
		img.save_png(OS.get_environment("CITY_WALK_PNG"))
	var ch: Vector2 = WCity.CHAPEL_AT * (1.0 - 3.0 / WCity.CHAPEL_AT.length())
	return {"free": free.size(), "reached": reached.size(), "street": street, "street_cut": street_cut, "cut_at": cut_at,
		"folk_cut": folk_cut, "doors": doors, "doors_cut": doors_cut, "chapel": near_reached.call(ch, 1.0)}


## Death matters (0.42, WFalls): a fall wakes one hurt and keeps the rounds and hunger one fell with; it leaves a
## wound, knocks the gun in hand and the plate, rusts the hand with that gun, and the dark remembers a night fall.
## Wounds stack, act (health, kick, sight), knit with the hours and are treated by the healer; graves draw a sitter by
## night and lose a share to the scavengers at dusk; a second fall in one night in a fellowship bleeds out sooner.
func alpha_falls() -> void:
	_name = "falls"
	await _ready_world()
	var f: WFalls = w.scars
	var wpn: Arms = w.player.weapon
	wpn.draw_named("shotgun")
	await _frames(5)
	var g := wpn.gun()
	var mh0: float = w.player.max_health
	var c0 := Arms.cond_of(g)
	var lv0: int = w.skills.use_level(g)
	var spot: Vector3 = w.player.global_position
	w.inv.add("wood", 5)
	wpn.shells = 2
	w.food = 22.0
	w.rest = 30.0
	w.night = true
	w.nights = 2
	# Walking loot up as one goes is on (it is off in most headless checks): the fallen must not take their own pack
	# back while they lie there, and nobody takes up a grave by walking past it. Air support earned is lost.
	Game.auto_loot = true
	w.auto_take_on = true
	w._auto_take_t = 0.5
	w.streaks_ready = ["airstrike"]
	await w._perish("A test fall.")
	_check("pack_left_where_fell", w.inv.count("wood") == 0, "wood=%d" % w.inv.count("wood"))
	_check("air_support_lost", w.streaks_ready.is_empty() and w.life_kills == 0)
	_check("one_wound", f.wound_count() == 1, str(f.wounds))
	var k: String = f.wounds.keys()[0] if not f.wounds.is_empty() else ""
	_check("wakes_hurt", absf(w.player.health - w.player.max_health * WFalls.WAKE_HP) < 0.5, "%.1f of %.1f" % [w.player.health, w.player.max_health])
	_check("ribs_cost_health", k != "ribs" or w.player.max_health <= mh0 - 14.0, "%s %.0f -> %.0f" % [k, mh0, w.player.max_health])
	_check("no_free_rounds", wpn.shells == 2, "shells=%d" % wpn.shells)
	_check("needs_kept", absf(w.food - 22.0) < 1.0 and absf(w.rest - 30.0) < 1.0, "food=%.1f rest=%.1f" % [w.food, w.rest])
	_check("gun_knocked", Arms.cond_of(g) <= c0 - WFalls.GEAR_WEAR + 0.01, "%.1f -> %.1f" % [c0, Arms.cond_of(g)])
	_check("hand_rusty", f.rust.has(g) and w.skills.hand_level(g) == lv0 - 1 and w.skills.use_level(g) == lv0, "lv %d hand %d" % [lv0, w.skills.hand_level(g)])
	_check("dark_remembers", f.dark_night == 4)
	w.nights = 3
	w.night = true
	_check("dread_faster", f.dread_mult() == WFalls.DARK_MULT)
	var graves: Dictionary = w.flags.get("graves", {})
	_check("grave_kept", graves.size() == 1, str(graves))
	if graves.size() == 1:
		var gsid: String = graves.keys()[0]
		w.player.place(w.satchels[gsid].pos + Vector3(0.5, 1, 0), 0.0)
		await get_tree().create_timer(1.5).timeout
		_check("grave_not_walked_up", w.inv.count("wood") == 0 and w.containers.get(gsid, []).any(func(x): return x != null and str(x[0]) == "wood"))
		w.auto_take_on = false
	# Wounds stack: every kind first, then worse
	f.wounds.clear()
	for i in 4:
		f.add_wound()
	_check("wounds_stack", f.wounds.size() == 3 and f.wound_count() == 4, str(f.wounds))
	f.wounds = {"ribs": [10.0, 2], "hands": [10.0, 1], "skull": [10.0, 1]}
	f._apply()
	_check("ribs_hp", f.hp_loss() == 30.0 and w.player.max_health <= mh0 - 29.0, "%.0f" % w.player.max_health)
	_check("skull_blur", f.blur_k() > 0.3)
	wpn._spec_cache.clear()
	var kick_shaking := float(wpn.spec().kick)
	f.wounds.erase("hands")
	f._apply()
	var kick_steady := float(wpn.spec().kick)
	_check("hands_kick", kick_shaking > kick_steady * 1.2, "%.3f vs %.3f" % [kick_shaking, kick_steady])
	# The healer
	w.inv.add("salt", 100)
	var salt0: int = w.inv.count("salt")
	var cost := f.treat_cost()
	f.treat()
	_check("healer_treats", f.wounds.is_empty() and w.inv.count("salt") == salt0 - cost and absf(w.player.max_health - mh0) < 0.5,
		"cost=%d max=%.0f" % [cost, w.player.max_health])
	# The hours knit a wound, and the rust
	f.wounds = {"ribs": [1.0, 1]}
	f.rust = {g: 1.0}
	f._apply()
	f._last_clock = w.clock
	w.clock = fmod(w.clock + 2.0, 24.0)
	f.tick(0.1)
	_check("knits", f.wounds.is_empty() and f.rust.is_empty() and w.skills.hand_level(g) == lv0)
	# Kept with the character
	f.wounds = {"skull": [12.0, 2]}
	f.rust = {g: 5.0}
	var back := WFalls.new(w)
	back.from_data(f.to_data())
	_check("saved", back.wounds.has("skull") and int(back.wounds.skull[1]) == 2 and back.rust.has(g) and back.dark_night == f.dark_night)
	f.wounds.clear()
	f.rust.clear()
	f._apply()
	# The grave: a sitter by night when someone draws near
	var sid: String = graves.keys()[0] if not graves.is_empty() else ""
	if sid != "":
		var gp: Vector3 = w.satchels[sid].pos
		w.player.place(gp + Vector3(12, 1, 0), 0.0)
		await _frames(10)
		w.night = true
		var guard := false
		for i in 5:
			f._guard_t = 0.0
			f.guard_tick(0.1)
			if int(graves[sid].guard) == w.nights + 1:
				guard = true
				break
			await _frames(5)
		var sat := false
		for e in w.enemies:
			if is_instance_valid(e) and e.has_meta("grave_guard"):
				sat = true
		_check("grave_sitter", guard and sat, "tier %d at %s" % [w.tier_at(gp), gp])
		f._guard_t = 0.0
		var n0 := w.enemies.size()
		f.guard_tick(0.1)
		_check("one_sitter_a_night", w.enemies.size() == n0)
		# Scavengers at dusk, once it has lain out long enough
		var full := func(): return w.containers.get(sid, []).filter(func(x): return x != null).size()
		var have0: int = full.call()
		graves[sid].t = f._now_h() - 1.0
		f.dusk_graves()
		_check("grace", full.call() == have0)
		graves[sid].t = f._now_h() - WFalls.GRAVE_GRACE - 1.0
		f.dusk_graves()
		_check("scavenged", have0 == 0 or full.call() < have0, "%d -> %d" % [have0, full.call()])
	# A fellowship: the second fall in one night bleeds out sooner
	w.night = true
	f.downs_night = -1
	_check("bleed_first", f.on_down() == WFalls.BLEED_FIRST)
	_check("bleed_again", f.on_down() == WFalls.BLEED_AGAIN)
	w.rest = 50.0
	w.raise_strength(true)
	_check("raising_costs_rest", absf(w.rest - (50.0 - WFalls.RAISE_REST)) < 0.01)
	_done()


## Foes in a deep vault (0.42): they stand on the vault's floor as they fight, and do not climb its walls into the roof.
func alpha_vaultfoes() -> void:
	_name = "vaultfoes"
	await _ready_world()
	w.player.max_health = 100000.0
	w.player.health = 100000.0
	var b8: Vector2 = WPlaces.bpos(8)
	var id := ""
	for r in w.ruins:
		if r.kind == "vault" and not r.has("isle") and Vector2(r.pos.x, r.pos.z).distance_to(b8) >= 200.0:
			id = r.id
			break
	_check("vault_found", id != "")
	if id == "":
		_done()
		return
	w.vaults.go_down(id)
	await _frames(30)
	var rooms: Array = w.vaults.built[id].rooms
	var floor_y: float = WVaults.DEPTH
	# Into the first room: it wakes
	var rm: Array = rooms[1]
	w.player.place(w.vaults.at(id, 0, 0.8, rm[0] - rm[2] + 2.0), PI)
	var foes: Array = []
	var t := 0.0
	while t < 5.0 and foes.is_empty():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if w.vaults.state.has(id):
			foes = w.vaults.state[id].foes
	_check("room_woke", not foes.is_empty(), "n=%d" % foes.size())
	# And those that climb what stands in their way, each set down by a wall of the room
	foes = foes.duplicate()
	var k := 0
	for kind in ["howler", "rusher", "spider", "hollow", "warden", "saltbone", "saltbone", "spitter"]:
		var sx := -1.0 if k % 2 == 0 else 1.0
		var sp: Vector3 = w.vaults.at(id, sx * (float(rm[1]) - 2.0), 1.4, float(rm[0]) - 3.0 + k * 1.5)
		var e = w.spawn_at(kind, sp if WVaults.clear_at(w, sp, 1.0) else w.vaults._clear_spot(id, rm))
		if e:
			foes.append(e)
		k += 1
	var hi := {}
	var out := {}
	t = 0.0
	while t < 20.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		# Kept where they are hunted from, but out of reach of their bites
		w.player.health = 100000.0
		for e in foes:
			if is_instance_valid(e) and e.is_alive():
				var up: float = e.global_position.y - float(e.spec.radius) - floor_y
				hi[e] = maxf(float(hi.get(e, -99.0)), up)
				var o: Vector3 = w.vaults.origin(id)
				if w.vaults.room_at(id, e.global_position) < 0 and absf(e.global_position.x - o.x) > 4.0:
					out[e] = true   # through a room's side wall (the corridors are four paces wide)
	var worst := -99.0
	for e in hi:
		var nm: String = (e.kind + "/" + e.variant) if is_instance_valid(e) else "?"
		print("ALPHA vaultfoes foe %s highest %.2f over the floor" % [nm, hi[e]])
		worst = maxf(worst, hi[e])
	_check("foes_stay_down", worst < 4.0, "highest=%.2f (roof at 7)" % worst)
	_check("foes_stay_inside", out.is_empty(), "%d outside the rooms" % out.size())
	_done()


## Floors raised over the ground (0.42): stairs aimed at one from below meet its edge, and a rug laid on timber
## lies on the planks, not under them.
func alpha_basefloor() -> void:
	_name = "basefloor"
	await _ready_world()
	var b: WBuilder = w.builder
	var o: Vector3 = w.player.global_position + Vector3(30, 0, 30)
	var ci := floori(o.x / WBuilder.GRID)
	var cj := floori(o.z / WBuilder.GRID)
	var c := Vector3((ci + 0.5) * WBuilder.GRID, 0, (cj + 0.5) * WBuilder.GRID)
	var land: float = w.terrain.height_at(c.x, c.z)
	# A floor a metre and a half up, as one on posts over falling ground stands
	b._rq_build(1, "floor", Vector3(c.x, b._cell_base(ci, cj) + 1.5, c.z), 0.0)
	await _frames(10)
	var top: float = b._floor_top(ci, cj)
	_check("floor_raised", top != INF and top > land + 1.2, "top=%.2f land=%.2f" % [top, land])
	# From the ground beside it, looking at it
	var me := c + Vector3(0, 0, WBuilder.GRID * 0.5 + 5.0)
	me.y = w.terrain.height_at(me.x, me.z)
	w.player.place(me, 0.0)
	await _frames(5)
	var out := {}
	var snapped: bool = b._stair_to_floor({}, c, out)
	_check("stairs_snap", snapped, str(out))
	if snapped:
		var t: Vector3 = out.pos
		# Their top end (their own -Z, 1.8 m from the middle) at the floor's edge, at its walking height
		var tip: Vector3 = t + Basis(Vector3.UP, float(out.yaw)) * Vector3(0, WBuilder.STAIR_RISE, -WBuilder.STAIR_RUN * 0.5)
		_check("stairs_top_at_edge", absf(tip.z - (c.z + WBuilder.GRID * 0.5)) < 0.05 and absf(tip.x - c.x) < 0.05, "tip=%s edge_z=%.2f" % [tip, c.z + WBuilder.GRID * 0.5])
		_check("stairs_top_level", absf(tip.y - (top + WBuilder.FLOOR_WALK)) < 0.05, "tip_y=%.2f walk=%.2f" % [tip.y, top + WBuilder.FLOOR_WALK])
		_check("stairs_foot_in_ground", t.y <= w.terrain.height_at(t.x, t.z) + 0.05 + WBuilder.STAIR_RISE * 0.5, "y=%.2f" % t.y)
	# Standing on the floor, stairs go up from it as they always did
	w.player.place(Vector3(c.x, top + 0.2, c.z), 0.0)
	await _frames(5)
	_check("stairs_up_from_floor", not b._stair_to_floor({}, c, {}))
	# A rug aimed down at the floor's middle
	w.player.place(Vector3(c.x, top + 0.2, c.z + 1.0), 0.0)
	w.player.pitch = -1.2
	await _frames(5)
	var rug: Dictionary = b._placement("rug")
	_check("rug_on_planks", not rug.is_empty() and float(rug.pos.y) >= top + WBuilder.PLANK_TOP - 0.01, "rug_y=%s top=%.2f" % [str(rug.get("pos", "?")), top])
	_done()


## Sat for a smoke (0.42): a friend's figure sits down on the ground, knees up, feet flat on it, and says so in
## the pose it sends.
func alpha_smokesit() -> void:
	_name = "smokesit"
	await _ready_world()
	var f := Figure.new()
	f.bends = true
	f.setup(Figure.seeded(3))
	w.add_child(f)
	var at: Vector3 = w.player.global_position + Vector3(4, 0, 0)
	f.global_position = at + Vector3(0, -Figure.SIT_DROP, 0)
	f.sit = 1.0
	await _frames(3)
	var lows := []
	for a in f._ankles:
		lows.append((a as Node3D).global_position.y - at.y)
	var knee_up: bool = (f._knees[0] as Node3D).global_position.y > (f._legs[0] as Node3D).global_position.y
	_check("feet_on_ground", lows.size() == 2 and absf(float(lows[0]) - 0.1) < 0.12 and absf(float(lows[1]) - 0.1) < 0.12, "ankles over the ground %s" % str(lows))
	_check("knees_up", knee_up)
	f.queue_free()
	# A friend who says they sit: their figure comes down and folds its legs
	var c := Companion.new().setup(1)
	w.add_child(c)
	var p: Vector3 = w.player.global_position + Vector3(-4, 0, 0)
	c.pose([p, 0.0, 0.0, false, 1.0, "", false, false, "shotgun", [], "", true, false, "", 0.5, true])
	var t := 0.0
	while t < 1.5:
		await get_tree().process_frame
		t += get_process_delta_time()
		c.pose([p, 0.0, 0.0, false, 1.0, "", false, false, "shotgun", [], "", true, false, "", 0.5, true])
	_check("friend_sits", c.sitting and c._fig.sit > 0.99 and c._body.position.y < -Figure.SIT_DROP + 0.05, "sit=%.2f body_y=%.2f" % [c._fig.sit, c._body.position.y])
	c.queue_free()
	_done()


## Every word on the labels and buttons under a node, for a check of what a screen shows.
func _shown_text(n: Node) -> String:
	var out := ""
	for c in n.get_children():
		if not c.is_queued_for_deletion():
			if c is Label or c is Button:
				out += str(c.text) + " | "
			out += _shown_text(c)
	return out
