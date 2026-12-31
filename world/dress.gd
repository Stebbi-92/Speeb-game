class_name WDress
## What gives each place its own look, from the free Kenney kits: the ruins built of real pieces,
## each land's own leavings on the ground and about its ruins, and each town's own things in its
## square and along its wall (sacks at the salt camp, lamps at the oil well, graves at the mourners').
## Everything is placed from the world's seed, so it stands the same on every machine.

const NEAR := 220.0   ## small things are not drawn past this


static func kp(parent: Node3D, kit: String, model: String, local: Vector3, yaw := 0.0, s := 1.0, solid := false, tilt := Vector3.ZERO, far := NEAR) -> Node3D:
	var n := WIsleLife.put(parent, kit, model, local, yaw, s, solid, tilt, null, far)
	if model == "fire-basket" and tilt == Vector3.ZERO:
		# A basket of coals still burning, as if someone left a moment ago
		var bb := WIsleLife.bounds(kit + "/" + model, n)
		var f := WFire.make(0.35, true, false)
		f.position = Vector3(bb.get_center().x, bb.end.y * 0.85, bb.get_center().z)
		n.add_child(f)
	elif model == "fountain-round":
		WFountain.on_kit(n)   # (a fountain that runs)
	return n


## A heap of a later fallen building, drawn of its land's stone (WRuinKit.heap): a mound you can climb, a wall of it
## still standing with its window, snapped beams and bent bars. Solid where it is drawn. (Until 0.6x it was a bought
## scan of fallen concrete.) s scales it: 0.65 is about 7 m across and 3 m high.
static func heap(w, parent: Node3D, land: String, rr: RandomNumberGenerator, local: Vector3, yaw: float, s: float) -> Node3D:
	var sh := WRuinKit.begin(WRuinKit.kit_of(land), rr, "heap")
	WRuinKit.heap(sh, Transform3D(Basis(), Vector3.ZERO), 3.6 * s / 0.65, 2.8 * s / 0.65)
	return WRuinKit.finish(sh, parent, local, yaw, "Heap")


## Where the ground lies under a spot of a shell put down at base (n-local) turned by yaw: a function of the shell's
## own spot, giving its height in the shell's space (for the stones about its foot).
static func ground_fn(w, n: Node3D, base: Vector3, yaw: float) -> Callable:
	return func(p: Vector3) -> float:
		var off := base + Vector3(p.x, 0, p.z).rotated(Vector3.UP, yaw)
		return ground(w, n, off).y - base.y


## The lowest the ground falls within r of a spot (n-local), relative to that spot: a shell's foot goes below it.
static func low_under(w, n: Node3D, at: Vector3, r: float) -> float:
	var lo := 0.0
	var g0 := ground(w, n, at).y
	for k in 8:
		var a := TAU * k / 8.0
		lo = minf(lo, ground(w, n, at + Vector3(cos(a), 0, sin(a)) * r).y - g0)
	return lo


## A broken wall of the shell s from a to b (n-local spots, on the ground), t thick, about hgt high where it stands,
## following the ground along its foot; its inside toward inn. Openings as WRuinKit.wall's.
static func ground_wall(w, n: Node3D, s: Dictionary, a: Vector3, b: Vector3, inn: Vector3, t: float, hgt: float, drop: float, opens := [], quoins := true) -> void:
	var L := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
	var steps := maxi(2, int(L / 0.5) + 1)
	var gs: Array = []
	var lo := INF
	for i in steps + 1:
		var q := a.lerp(b, float(i) / steps)
		var g := ground(w, n, q).y
		gs.append(g)
		lo = minf(lo, g)
	var y0 := lo - 0.5
	var prof := WRuinKit.ragged(s.rr, L, hgt, drop, minf(0.6, hgt * 0.5), 0.15)
	var tops := func(x: float) -> float:
		var f := clampf(x / L, 0.0, 1.0) * steps
		var i := mini(int(f), steps - 1)
		return lerpf(float(gs[i]), float(gs[i + 1]), f - i) - y0 + float(prof.call(x))
	var A := Vector3(a.x, 0, a.z)
	var B := Vector3(b.x, 0, b.z)
	var o2: Array = []
	for o in opens:
		var gx := lerpf(float(gs[0]), float(gs[-1]), float(o[0]) / L) - y0
		o2.append([o[0], float(o[1]) + gx, o[2], o[3]])
	WRuinKit.wall(s, Transform3D(Basis(), Vector3(0, y0, 0)), A, B, inn, t, tops, o2, 0.0, 0.0, 0.0, A.x * 0.37, 0.15, true, quoins)


## A stone gargoyle on its plinth ("Gargoyle" by adamvfc, CC BY 4.0), solid as plinth and beast: a column you can
## stand behind and the crouched watcher on top, wings and all.
static func gargoyle(parent: Node3D, local: Vector3, yaw: float, s: float) -> Node3D:
	var n := kp(parent, "ruin", "gargoyle", local, yaw, s, false)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	for part in [[Vector3(0.62, 0.22, 0.62), Vector3(0, 0.11, 0)], [Vector3(0.42, 0.8, 0.42), Vector3(0, 0.62, 0)],
			[Vector3(1.05, 0.9, 0.8), Vector3(0, 1.46, 0.04)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = part[0]
		cs.shape = bs
		cs.position = part[1]
		body.add_child(cs)
	n.add_child(body)
	return n


## A local spot under n, set down on the ground (n turns only about its upright).
static func ground(w, n: Node3D, off: Vector3) -> Vector3:
	var g := n.position + off.rotated(Vector3.UP, n.rotation.y)
	return Vector3(off.x, w.terrain.height_at(g.x, g.z) - n.position.y, off.z)


# ------------------------------------------------------------------ the lands

## What each land leaves lying about its ruins and camps: [kit, model, smallest, largest, solid].
## The "scan" kit is the land's trees, stones and leavings drawn in code (WProps), named for the scans they stood in for; the rest are Kenney's kits.
const LAND_PROPS := {
	"ash": [["scan", "dead_tree_trunk_02", 0.6, 0.9, true], ["scan", "dead_quiver_branch_01", 2.5, 3.5, false], ["scan", "old_tyre", 1.0, 1.3, false],
		["scan", "rock_07", 5.0, 8.0, true], ["scan", "barrel_stove", 1.0, 1.1, true], ["scan", "rusted_wheel_rim_02", 1.4, 1.8, false], ["scan", "namaqualand_boulder_05", 1.2, 2.0, true], ["grave", "fire-basket", 2.2, 2.6, false], ["scan", "dead_quiver_trunk", 1.2, 1.8, true]],
	"dunes": [["scan", "moon_rock_02", 3.0, 5.0, true], ["town", "cart", 2.0, 2.4, true], ["scan", "cement_bag", 1.1, 1.4, false],
		["scan", "metal_jerrycan", 1.0, 1.2, false], ["scan", "can_rusted", 1.0, 1.3, false], ["scan", "old_tyre", 1.0, 1.2, false], ["town", "wheel", 2.0, 2.4, false], ["castle", "siege-ram-demolished", 1.6, 2.0, true]],
	"salt": [["scan", "rock_07", 6.0, 10.0, true], ["scan", "old_military_crate", 1.1, 1.3, true], ["scan", "cement_bag", 1.1, 1.4, false],
		["scan", "barrel_03", 0.95, 1.1, true], ["pirate", "cannon-ball", 0.5, 0.7, false]],
	"forest": [["scan", "dead_tree_trunk_02", 0.7, 1.0, true], ["scan", "dead_quiver_trunk", 2.0, 3.2, true], ["scan", "tree_stump_01", 1.0, 1.4, true],
		["scan", "dry_branches_medium_01", 1.4, 2.0, false], ["scan", "root_cluster_01", 0.8, 1.2, true], ["scan", "dead_quiver_branch_01", 2.5, 3.5, false], ["scan", "dead_quiver_trunk", 1.6, 2.6, true]],
	"basalt": [["scan", "namaqualand_boulder_03", 0.5, 0.9, true], ["castle", "wall-half", 2.4, 3.0, true], ["grave", "column-large", 2.4, 3.0, true],
		["castle", "siege-catapult-demolished", 2.0, 2.4, true], ["castle", "siege-ballista-demolished", 1.8, 2.2, true],
		["scan", "namaqualand_boulder_02", 1.5, 3.0, true]],
	"marsh": [["grave", "gravestone-broken", 2.2, 2.8, false], ["grave", "coffin-old", 2.0, 2.4, false], ["grave", "cross-wood", 2.0, 2.6, false],
		["grave", "iron-fence-damaged", 2.2, 2.6, false], ["grave", "lantern-candle", 1.8, 2.2, false], ["scan", "dead_tree_trunk_02", 0.6, 0.9, false],
		["scan", "root_cluster_01", 0.7, 1.0, true], ["scan", "wicker_basket_01", 1.6, 2.0, false]],
}

## What grows or lies across each land, far and wide, drawn in batches: [kit, model, count, smallest, largest].
const LAND_COVER := {
	"ash": [["scan", "dead_quiver_trunk", 220, 1.8, 3.2], ["scan", "dead_quiver_branch_01", 200, 2.2, 3.6], ["scan", "rock_07", 160, 3.0, 7.0], ["scan", "namaqualand_boulder_05", 80, 1.5, 3.5]],
	"dunes": [["scan", "moon_rock_02", 140, 3.0, 8.0], ["scan", "rock_07", 100, 2.5, 6.0], ["pirate", "patch-sand", 0, 1.0, 1.0], ["scan", "namaqualand_boulder_05", 60, 1.5, 4.0]],
	"salt": [["scan", "rock_07", 240, 4.0, 12.0], ["scan", "moon_rock_02", 200, 5.0, 11.0]],
	"forest": [["scan", "dead_quiver_trunk", 1100, 2.2, 3.8], ["scan", "dead_quiver_branch_01", 520, 2.5, 4.0], ["scan", "dead_tree_trunk_02", 260, 0.7, 1.1], ["scan", "tree_stump_01", 220, 0.9, 1.4], ["scan", "root_cluster_01", 120, 0.7, 1.2], ["scan", "dry_branches_medium_01", 300, 1.2, 2.0],
		["scan", "namaqualand_boulder_02", 130, 1.2, 3.0], ["scan", "rock_07", 50, 1.4, 2.8]],
	"basalt": [["scan", "moon_rock_02", 280, 8.0, 16.0], ["scan", "rock_07", 240, 6.0, 12.0], ["scan", "namaqualand_boulder_02", 120, 2.0, 5.0]],
	"marsh": [["grave", "pine-fall-crooked", 0, 1.0, 1.0], ["scan", "dead_quiver_trunk", 220, 1.4, 2.6], ["scan", "dead_tree_trunk_02", 120, 0.6, 1.0], ["grave", "gravestone-broken", 60, 2.0, 2.6], ["scan", "root_cluster_01", 50, 0.7, 1.1]],
}


## A few of the land's leavings about a place, between rmin and rmax from its middle.
static func scatter(w, n: Node3D, land: String, rr: RandomNumberGenerator, count: int, rmin: float, rmax: float) -> void:
	var list: Array = LAND_PROPS.get(land, LAND_PROPS.ash)
	for i in count:
		var it: Array = list[rr.randi() % list.size()]
		var a := rr.randf() * TAU
		var off := Vector3(cos(a), 0, sin(a)) * rr.randf_range(rmin, rmax)
		var sc := rr.randf_range(it[2], it[3])
		var yaw := rr.randf() * TAU
		var p := kp(n, it[0], it[1], ground(w, n, off), yaw, sc, it[4])
		# Leant with the slope it lies on, set on the lowest ground under its foot, its lowest point on that
		# ground (a lying branch's middle is not its bottom)
		var bb := WIsleLife.bounds(str(it[0]) + "/" + str(it[1]), p)
		var gp := n.position + off.rotated(Vector3.UP, n.rotation.y)
		var up: Vector3 = w.terrain.normal_at(gp.x, gp.z).rotated(Vector3.UP, -n.rotation.y).normalized()
		if up.y > 0.7:
			p.basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
		p.position = footing(w, n, off, minf(2.0, 0.25 * sc * maxf(bb.size.x, bb.size.z))) - Vector3(0, bb.position.y * sc, 0)


## Where a thing with a flat foot of about this reach stands on a slope: on the lowest ground under its
## foot, a little sunk, so no edge of it hangs in the air.
static func footing(w, n: Node3D, off: Vector3, reach: float) -> Vector3:
	var g := ground(w, n, off)
	for k in 6:
		var a := TAU * k / 6.0
		g.y = minf(g.y, ground(w, n, off + Vector3(cos(a), 0, sin(a)) * reach).y)
	return g - Vector3(0, 0.08, 0)


static func _mesh_of(kit: String, model: String) -> Array:
	var inst := WIsleLife.make(kit, model)
	var mis := inst.find_children("*", "MeshInstance3D", true, false)
	if inst is MeshInstance3D:
		mis.append(inst)
	var out: Array = []
	if not mis.is_empty():
		var mi: MeshInstance3D = mis[0]
		var tr: Transform3D = Transform3D.IDENTITY if mi == inst else mi.transform
		var p: Node = mi.get_parent() if mi != inst else null
		while p and p != inst:
			tr = (p as Node3D).transform * tr
			p = p.get_parent()
		out = [mi.mesh, tr]
	inst.free()
	return out


## Each land's own cover, over the near waste: tiles of batched models, drawn only near.
static func cover(w) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = w.world_seed + 9191
	var tile := 128.0   # small tiles, so the far ones are drawn plainer (each tile picks its own detail)
	var half := 950.0 * WPlaces.K
	for land in LAND_COVER:
		for spec in LAND_COVER[land]:
			if int(spec[2]) <= 0:
				continue
			var mt := _mesh_of(spec[0], spec[1])
			if mt.is_empty():
				continue
			var tiles := {}
			var placed := 0
			var tries := 0
			while placed < int(spec[2]) and tries < int(spec[2]) * 40:
				tries += 1
				var x := r.randf_range(-half, half)
				var z := r.randf_range(-half, half)
				if w.terrain.biome_name(x, z) != land or w.terrain.is_water(x, z, 0.5):
					continue
				if w.in_city(Vector2(x, z), 12.0) or not w._clear_of_places(Vector2(x, z), 40.0, 14.0):
					continue
				var key := Vector2i(int(floor(x / tile)), int(floor(z / tile)))
				var s := r.randf_range(spec[3], spec[4])
				var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s)
				var t := Transform3D(b, Vector3(x, w.terrain.height_at(x, z) - 0.05, z)) * (mt[1] as Transform3D)
				if not tiles.has(key):
					tiles[key] = []
				tiles[key].append(t)
				placed += 1
			for key in tiles:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = mt[0]
				var ts: Array = tiles[key]
				mm.instance_count = ts.size()
				# Each tile sits at its own middle, so it is drawn by how near that is
				var mid := Vector3((key.x + 0.5) * tile, 0.0, (key.y + 0.5) * tile)
				for i in ts.size():
					mm.set_instance_transform(i, (ts[i] as Transform3D).translated(-mid))
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				mmi.position = mid
				mmi.visibility_range_end = 420.0
				mmi.visibility_range_end_margin = 30.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				if spec[1] in ROCKS:
					mmi.material_override = land_stone(land, spec[1], mt[0])
				w.add_child(mmi)
				if not spec[1] in SOFT_COVER:
					var cuts = [] if spec[1] in FELLED and w.get("woodcut") is WFell else null
					var body := _cover_body(w, mid, ts, (mt[0] as Mesh).get_aabb(), spec[1], cuts)
					if cuts != null and body != null:
						for c in cuts:
							c[0] = mmi
						w.woodcut.add_stand("d", body, cuts, true)


## The photographed stones, which each land paints its own way (land_rock.gdshader).
const ROCKS := ["rock_07", "moon_rock_02", "namaqualand_boulder_02", "namaqualand_boulder_03", "namaqualand_boulder_05"]
## Each land's stone: [tint, how much of the stone's own hue is kept, what lies on its tops, how much, its beds' colour,
## how plain the beds show]. Grey-brown ash on the plains' stones; red banded sandstone under red sand in the dunes;
## grey-green stone, mossed on every top, in the forest; salt-crusted on the flats, slimed in the marsh, lichened
## on the basalt (the art bible's ruling hues).
const STONE := {
	"ash": [Color(1.02, 0.98, 0.93), 0.6, Color(0.62, 0.58, 0.52), 0.5, Color(0.5, 0.5, 0.5), 0.0],
	"dunes": [Color(1.3, 0.8, 0.56), 0.3, Color(0.78, 0.45, 0.26), 0.5, Color(0.64, 0.34, 0.2), 0.4],
	"forest": [Color(0.84, 0.94, 0.84), 0.45, Color(0.25, 0.36, 0.14), 0.85, Color(0.5, 0.5, 0.5), 0.0],
	# The hard lands' (each land its own world, the audit of 31 December): white salt crusted on the flats' stones,
	# the crust thickest on their tops; black-brown marsh stone, a sick green slime on its tops; blue-black basalt
	# with grey-green lichen. The tints are the ones the walls built in each already had (WLeavings.stone_mat).
	"salt": [Color(1.235, 1.2, 1.13), 0.25, Color(0.92, 0.9, 0.86), 0.7, Color(0.5, 0.5, 0.5), 0.0],
	"marsh": [Color(0.59, 0.54, 0.47), 0.4, Color(0.24, 0.29, 0.13), 0.55, Color(0.5, 0.5, 0.5), 0.0],
	"basalt": [Color(0.5, 0.52, 0.59), 0.15, Color(0.4, 0.44, 0.36), 0.3, Color(0.5, 0.5, 0.5), 0.0],
}
static var _stones := {}


## The land's own paint over one of the land's stones (or the stone as it is, in a land with no paint of its own).
static func land_stone(land: String, model: String, mesh: Mesh) -> Material:
	var key := land + "/" + model
	if _stones.has(key):
		return _stones[key]
	var src: BaseMaterial3D = mesh.surface_get_material(0) as BaseMaterial3D if mesh and mesh.get_surface_count() == 1 else null
	if src == null or not STONE.has(land) or src.albedo_texture == null:
		_stones[key] = null
		return null
	var st: Array = STONE[land]
	var m := ShaderMaterial.new()
	m.shader = load("res://world/land_rock.gdshader")
	m.set_shader_parameter("albedo_tex", src.albedo_texture)
	m.set_shader_parameter("albedo_mul", src.albedo_color)
	if src.normal_enabled and src.normal_texture:
		m.set_shader_parameter("normal_tex", src.normal_texture)
		m.set_shader_parameter("has_normal", true)
	if src.roughness_texture:
		m.set_shader_parameter("rough_tex", src.roughness_texture)
	m.set_shader_parameter("tint", st[0])
	m.set_shader_parameter("keep", st[1])
	m.set_shader_parameter("top_col", st[2])
	m.set_shader_parameter("top_k", st[3])
	m.set_shader_parameter("band_col", st[4])
	m.set_shader_parameter("band_k", st[5])
	if src.uv1_triplanar:
		# a stone drawn in code (WProps) has no UVs of its own: its grain is laid by the world, at its tile's size
		m.set_shader_parameter("tri", true)
		m.set_shader_parameter("tri_scale", src.uv1_scale.x)
	_stones[key] = m
	return m


## Cover you walk around, not through: fallen branches and sand patches are soft.
const SOFT_COVER := ["dead_quiver_branch_01", "patch-sand"]

## The dead trees of the cover, which can be cut down as the deadwood is (see WFell).
const FELLED := ["dead_quiver_trunk", "dead_tree_trunk_02"]

## One still body per tile, with an upright cylinder for each trunk or rock: its foot, its girth.
## With cuts, each trunk is listed there to be cut down: [batch, index in it, trunk, foot, height, girth, its place there].
static func _cover_body(w, mid: Vector3, ts: Array, bb: AABB, model: String, cuts = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = mid
	var trunk := "trunk" in model or "pine" in model
	for ti in ts.size():
		var tr: Transform3D = ts[ti]
		var sx := tr.basis.get_scale()
		var r := minf(bb.size.x * sx.x, bb.size.z * sx.z) * (0.18 if trunk else 0.36)
		var h := bb.size.y * sx.y * (1.0 if trunk else 0.85)
		if r < 0.08 or h < 0.3:
			continue
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = h
		cs.shape = cyl
		var foot: Vector3 = tr * Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
		cs.position = foot - mid + Vector3(0, h * 0.5, 0)
		body.add_child(cs)
		if cuts != null:
			cuts.append([null, ti, cs, foot, h, r, tr.translated(-mid)])
	if body.get_child_count() > 0:
		Calibres.mark(body, model)   # the land's stones stop rounds; its dead trunks are timber
		w.add_child(body)
		return body
	body.free()
	return null


# ------------------------------------------------------------------ ruins

## A ruin of the kits, in the ruin's own node n (at its middle, turned). Its crates are set apart.
static func ruin(w, kind: String, n: Node3D, rr: RandomNumberGenerator, land: String, look := 0) -> void:
	if look > 0 and ruin_look(w, kind, look, n, rr, land):
		scatter(w, n, land, rr, 4, 7.0, 12.0)
		return
	match kind:
		"wreck":
			# A caravan overturned: its wagons on their sides, a wheel off, what it carried spilled
			for k in 2:
				var at := ground(w, n, Vector3(k * 5.5 - 2.75, 0, rr.randf_range(-2, 2)))
				kp(n, "town", "cart-high" if k == 0 else "cart", at, rr.randf() * TAU, 2.4, true, Vector3(0, 0, rr.randf_range(0.5, 1.4)))
			kp(n, "town", "wheel", ground(w, n, Vector3(1.0, 0.0, 3.2)), rr.randf() * TAU, 2.2, false, Vector3(PI * 0.5, 0, 0))
			for k in 3:
				var off := Vector3(rr.randf_range(-4, 4), 0, rr.randf_range(2.5, 5.0) * (1.0 if k % 2 == 0 else -1.0))
				var pick: Array = [["scan", "barrel_03", 1.0], ["scan", "old_military_crate", 1.2], ["scan", "cement_bag", 1.3]][k]
				kp(n, pick[0], pick[1], ground(w, n, off), rr.randf() * TAU, pick[2], false, Vector3(0, 0, rr.randf_range(0.0, 1.5)))
			kp(n, "grave", "character-skeleton", ground(w, n, Vector3(1.5, 0.05, -3.5)), rr.randf() * TAU, 2.0)
		"shrine":
			# An altar under the sky, in a ring of broken pillars, its candles long out, two stone watchers before it
			kp(n, "grave", "altar-stone", ground(w, n, Vector3.ZERO), 0.0, 3.0, true)
			for x in [-2.2, 2.2]:
				gargoyle(n, ground(w, n, Vector3(x, 0, 2.6)), 0.0, 1.1)
			kp(n, "grave", "candle-multiple", Vector3(-0.8, ground(w, n, Vector3.ZERO).y + 1.45, 0.1), 0.0, 2.0)
			kp(n, "grave", "detail-chalice", Vector3(0.7, ground(w, n, Vector3.ZERO).y + 1.45, 0.0), 0.0, 2.2)
			for k in 6:
				var a := TAU * k / 6
				var off := Vector3(cos(a) * 5.0, 0, sin(a) * 5.0)
				var pick: Array = [["grave", "pillar-obelisk", rr.randf_range(3.0, 4.5)], ["grave", "column-large", rr.randf_range(2.6, 3.6)], ["grave", "gravestone-debris", 2.6]][k % 3]
				kp(n, pick[0], pick[1], ground(w, n, off), rr.randf() * TAU, pick[2], true, Vector3(rr.randf_range(-0.08, 0.08), 0, rr.randf_range(-0.08, 0.08)))
		"tower":
			# A keep's tower, its top fallen, its stones about its foot; a heap of a later fallen building beside it,
			# a length of its curtain wall still standing, and a stone watcher left on its plinth
			var sh := WRuinKit.begin(WRuinKit.kit_of(land), rr, "tower")
			var base := ground(w, n, Vector3.ZERO)
			var yaw := rr.randf() * TAU
			var r := 2.55
			var side_l := 2.0 * r * sin(PI / 8.0)
			var hgt := 9.2 if rr.randf() < 0.6 else 6.6
			var foot := low_under(w, n, Vector3.ZERO, r) - 0.4
			var xf := Transform3D(Basis(Vector3.UP, yaw), base)
			# a door at its foot, slits up it, a window where its upper room was
			var opens := {2: [[side_l * 0.5 - 0.55, 0.0, 1.1, 2.2]], 0: [[side_l * 0.5 - 0.18, 2.6, 0.36, 1.1]], 5: [[side_l * 0.5 - 0.18, 3.4, 0.36, 1.1]],
				3: [[side_l * 0.5 - 0.4, 5.6, 0.8, 1.4]], 7: [[side_l * 0.5 - 0.4, 5.8, 0.8, 1.4]]}
			WRuinKit.tower_round(sh, xf, r, 8, 0.6, WRuinKit.ragged(rr, side_l * 8.0, hgt, hgt * 0.45, 1.6, 0.22), opens, foot)
			WRuinKit.rubble(sh, Transform3D(Basis(Vector3.UP, yaw), base), Vector3.ZERO, r + 0.3, 6.5, 12, 1.0, ground_fn(w, n, base, yaw))
			heap(w, n, land, rr, ground(w, n, Vector3(-10.5, 0, rr.randf_range(-3, 3))), rr.randf() * TAU, rr.randf_range(0.55, 0.75))
			gargoyle(n, ground(w, n, Vector3(4.5, 0, 4.5)), rr.randf_range(-0.5, 0.5) + PI * 0.25, rr.randf_range(1.2, 1.4))
			for k in 7:
				var a := rr.randf() * TAU
				var off := Vector3(cos(a), 0, sin(a)) * rr.randf_range(4.5, 8.5)
				kp(n, "scan", "namaqualand_boulder_05" if k % 2 == 0 else "namaqualand_boulder_02", ground(w, n, off), rr.randf() * TAU, rr.randf_range(0.8, 1.5), k % 3 == 0)
			# what is left of the curtain wall that ran from it
			var wa := rr.randf_range(-0.4, 0.4)
			ground_wall(w, n, sh, Vector3(6.6, 0, -3.0).rotated(Vector3.UP, wa), Vector3(6.6, 0, 0.6).rotated(Vector3.UP, wa), Vector3(-1, 0, 0).rotated(Vector3.UP, wa), 0.7, 2.6, 1.6)
			WRuinKit.finish(sh, n, Vector3.ZERO, 0.0, "Tower")
		"barrow":
			# A turf mound over a stone passage: the door to the front, the burial room at the back,
			# a little torchlight left burning by whoever still keeps it
			barrow(w, n, rr)
		"hotspring":
			# Green water steaming in a ring of smooth stones, a bench and a cup on a nail
			hot_spring(w, n, rr)
		"longhouse":
			# A long hall sunk into the ground, its turf roof fallen in at one end, the long hearth down its middle
			longhouse(w, n, rr)
		"raventree":
			# A dead tree black with ravens, gifts hung from every branch
			raven_tree(w, n, rr)
		"vent":
			# Cracks in black stone, steam out of them, ice on every edge
			vents(w, n, rr)
		"archive":
			# A glass tower's broken foot over a stair down: the archive below, its stored light still lit
			archive(w, n, rr)
		"sign":
			# A great sign on two posts, lit with no fire behind it, flickering
			lit_sign(w, n, rr)
		"lenswork":
			# A lens-grinder's works: three walls, a great wheel, a lens on its stand
			lens_works(w, n, rr)
		"sleepers":
			# A glass tower with its door ajar, the sleepers' cots inside, a lamp over the door still waiting
			sleepers(w, n, rr)
		"bunker":
			# A steel door in a dune, a concrete passage down to the bunker room, a dome with a gun slit on top
			bunker(w, n, rr)
		"opendome":
			# A concrete dome cracked open, sandbags at its door
			open_dome(w, n, rr)
		"trench":
			# A gun trench along the dune: sandbags, rusted guns pointing out to sea, shells in heaps
			gun_trench(w, n, rr)
		"pillbox":
			# A low grey pillbox with a gun slit to the sea, sandbags at its door
			WRares.pillbox(w, n, rr)
		"longship", "lawrock", "mirrortower", "barge", "kingcairn", "stoneherd", "glassgarden", "commanddome", \
				"lampgrave", "caravanserai", "hollowoak", "saltchoir", "causeway", "glassforge", "wendelshed":
			# The rare places, one of each in the far lands and the home lands (see WRares)
			WRares.dress(w, kind, n, rr)
		"kurgan":
			# A round grass mound over a timber room: a timber door, its stone slab rolled aside, horse skulls
			# on stakes about it, and the riders' horse-gear laid in the room with them
			kurgan(w, n, rr)
		"singring":
			# Tall grey stones in a ring, leaning a little; they hum at night
			sing_ring(w, n, rr)
		"lonetree":
			# One tree alone on the grass, hung with rags and offerings, bowls and a cairn at its foot
			lone_tree(w, n, rr)
		"ford":
			# Stepping stones across a slow river, a post on the bank with a skull on it
			ford(w, n, rr)
		"bellpost":
			# A tall post with bronze bells on a crossbar, horse-hair tassels, a cairn at its foot
			bell_post(w, n, rr)
		"cistern":
			# A stone tank for water, long dry: steps up its side and down inside, a sealed store at the back
			cistern(w, n, rr)
		"lookout":
			# A block of red rock with steps cut up it, a shade, a cairn and a signal mirror on top
			lookout(w, n, rr)
		"sundial":
			# A leaning stone and a ring of hour stones about it
			sundial(w, n, rr)
		"bonearch":
			# The ribs of something huge standing in the sand like a gate, charms hung from them
			bone_arch(w, n, rr)
		"drywell":
			# A ring of stones, a crank and a rope, a cracked trough, and bones
			dry_well(w, n, rr)
		"keep":
			# An Order keep on a hard land's edge: a broken curtain wall about a yard, a gap where the gate was,
			# a square tower cut down to its stump, a stair up onto the wall, the keepers' bench by the chest
			order_keep(w, n, rr, land)
		"camp":
			# Tents about a cold fire, the camp's things left as they were
			var tents: Array = []
			for k in 3:
				var a := TAU * k / 3 + 0.4
				tents.append([Vector3(cos(a) * 4, 0, sin(a) * 4), -a, Vector3(2.6, 1.8, 3.0)])
			_tents(w, n, land, rr, tents)
			kp(n, "grave", "fire-basket", ground(w, n, Vector3.ZERO), 0.0, 2.6)
			kp(n, "food", "pot", ground(w, n, Vector3(0.9, 0, 0.3)), rr.randf() * TAU, 1.5)
			kp(n, "grave", "bench-damaged", ground(w, n, Vector3(0, 0, -2.0)), 0.0, 2.2, true)
			kp(n, "scan", "wooden_crate_02", ground(w, n, Vector3(2.2, 0, 1.6)), rr.randf() * TAU, 1.0, true)
			kp(n, "scan", "barrel_03", ground(w, n, Vector3(-2.4, 0, 1.4)), rr.randf() * TAU, 1.0, true)
			kp(n, "scan", "cement_bag", ground(w, n, Vector3(-1.4, 0, 2.4)), rr.randf() * TAU, 1.2)
			kp(n, "scan", "wooden_bucket_01", ground(w, n, Vector3(1.3, 0, -0.9)), rr.randf() * TAU, 1.0)
		"vault":
			# A tomb of the Order sunk in the ground, its door to the front
			vault_crypt(w, n, land, rr)
			for side in [-1.0, 1.0]:
				kp(n, "grave", "pillar-obelisk", ground(w, n, Vector3(side * 2.6, 0, 1.6)), 0.0, 4.0, true)
				kp(n, "grave", "lantern-candle", ground(w, n, Vector3(side * 1.4, 0, 2.4)), 0.0, 1.8)
		"stones":
			# A ring of standing stones, some leaning, some fallen
			for k in 9:
				var a := TAU * k / 9
				var off := Vector3(cos(a) * 7, 0, sin(a) * 7)
				if rr.randf() < 0.75:
					kp(n, "grave", "pillar-obelisk", ground(w, n, off) + Vector3(0, -0.3, 0), -a, rr.randf_range(3.0, 5.2), true, Vector3(rr.randf_range(-0.12, 0.12), 0, rr.randf_range(-0.12, 0.12)))
				else:
					kp(n, "grave", "pillar-obelisk", ground(w, n, off) + Vector3(0, 0.5, 0), -a, 3.6, true, Vector3(PI * 0.5, 0, 0))
			kp(n, "grave", "altar-stone", ground(w, n, Vector3.ZERO), rr.randf() * TAU, 2.4, true)
	scatter(w, n, land, rr, 4, 7.0, 12.0)


## A camp's tents, drawn of the awnings' cloth in one shell (WRuinKit.tent): [spot (n-local), yaw, size], each
## sitting on the ground at its middle, the cloth sun-bleached and dusty, each tent a little its own.
static func _tents(w, n: Node3D, land: String, rr: RandomNumberGenerator, tents: Array) -> void:
	var sh := WRuinKit.begin(WRuinKit.kit_of(land), rr, "camp")
	var dust: Color = {"ash": Color(0.62, 0.58, 0.52), "dunes": Color(0.78, 0.68, 0.52), "salt": Color(0.8, 0.78, 0.72), "forest": Color(0.5, 0.52, 0.42),
		"basalt": Color(0.5, 0.46, 0.42), "marsh": Color(0.46, 0.47, 0.4)}.get(land, Color(0.62, 0.58, 0.52))
	for t in tents:
		var at := ground(w, n, t[0])
		var sz: Vector3 = t[2]
		var tint := dust.darkened(rr.randf_range(0.0, 0.2)).lerp(Color(0.55, 0.42, 0.32), rr.randf_range(0.0, 0.3))
		WRuinKit.tent(sh, Transform3D(Basis(Vector3.UP, float(t[1])), at), sz.x, sz.y, sz.z, tint)
	WRuinKit.finish(sh, n, Vector3.ZERO, 0.0, "Tents")


## The waste's six old kinds of ruin each have more than one look (WWaste.ruin_look, by the place's own id, and
## never the same as a near neighbour of its kind): look 0 is the first, built above; 1 and 2 are these. Nothing
## solid stands where a chest may (4 to 6 m out), and a vault keeps its tomb, so its chests are where they were.
static func ruin_look(w, kind: String, look: int, n: Node3D, rr: RandomNumberGenerator, land := "ash") -> bool:
	match [kind, look]:
		["wreck", 1]:
			# The laager: the wagons drawn into a ring, upright, the oxen's bones inside it, a cold fire in the middle
			for k in 4:
				var a := TAU * k / 4.0 + rr.randf_range(-0.2, 0.2)
				kp(n, "town", "cart-high" if k % 2 == 0 else "cart", ground(w, n, Vector3(cos(a), 0, sin(a)) * 7.6), -a + PI * 0.5, 2.4, true)
			kp(n, "grave", "fire-basket", ground(w, n, Vector3.ZERO), 0.0, 2.4, false, Vector3(0.06, 0, 0))
			for k in 2:
				w._bones(n, ground(w, n, Vector3(rr.randf_range(-2.5, 2.5), 0, rr.randf_range(-2.5, 2.5))), rr)
			kp(n, "grave", "character-skeleton", ground(w, n, Vector3(-1.6, 0.05, 1.2)), rr.randf() * TAU, 2.0)
			kp(n, "scan", "cement_bag", ground(w, n, Vector3(2.0, 0, -1.0)), rr.randf() * TAU, 1.3)
			kp(n, "food", "pot", ground(w, n, Vector3(0.8, 0, 0.5)), rr.randf() * TAU, 1.5)
			return true
		["wreck", 2]:
			# Strung out along the road: four wagons in a line, the last ones turned over, the load spilled behind them
			for k in 4:
				var x := -10.5 + k * 7.0
				var over := k >= 2
				kp(n, "town", "cart" if k % 2 == 0 else "cart-high", ground(w, n, Vector3(x, 0, -7.4)), rr.randf_range(-0.3, 0.3) + PI * 0.5, 2.4, true,
					Vector3(0, 0, rr.randf_range(1.2, 1.5)) if over else Vector3.ZERO)
			kp(n, "town", "wheel", ground(w, n, Vector3(6.0, 0, -3.0)), rr.randf() * TAU, 2.2, false, Vector3(PI * 0.5, 0, 0))
			w._bones(n, ground(w, n, Vector3(-13.5, 0, -7.0)), rr)
			for k in 5:
				var pick: Array = [["scan", "barrel_03", 1.0], ["scan", "old_military_crate", 1.2], ["scan", "cement_bag", 1.3], ["food", "bag", 2.0], ["scan", "metal_jerrycan", 1.0]][k]
				kp(n, pick[0], pick[1], ground(w, n, Vector3(rr.randf_range(-9, 9), 0, rr.randf_range(-11.5, -9.5))), rr.randf() * TAU, pick[2], false, Vector3(0, 0, rr.randf_range(0.0, 1.5)))
			kp(n, "grave", "character-skeleton", ground(w, n, Vector3(2.0, 0.05, -1.5)), rr.randf() * TAU, 2.0)
			return true
		["shrine", 1]:
			# A wayside chapel with no roof: four pillars at its corners, a wooden altar, pews, candles on the floor
			kp(n, "grave", "altar-wood", ground(w, n, Vector3(0, 0, -2.4)), 0.0, 2.6, true)
			for c in [Vector3(-2.4, 0, -2.6), Vector3(2.4, 0, -2.6), Vector3(-2.4, 0, 2.4), Vector3(2.4, 0, 2.4)]:
				kp(n, "grave", "pillar-large", ground(w, n, c), rr.randf_range(-0.1, 0.1), 2.6, true, Vector3(rr.randf_range(-0.06, 0.06), 0, rr.randf_range(-0.06, 0.06)))
			for z in [0.0, 1.6]:
				for x in [-1.4, 1.4]:
					kp(n, "grave", "bench-damaged", ground(w, n, Vector3(x, 0, z)), PI + rr.randf_range(-0.15, 0.15), 1.8, false)
			for k in 5:
				kp(n, "grave", "candle", ground(w, n, Vector3(rr.randf_range(-1.6, 1.6), 0, rr.randf_range(-3.4, -1.6))), rr.randf() * TAU, 1.6)
			kp(n, "grave", "crypt-door", ground(w, n, Vector3(0, 0, 3.4)), rr.randf_range(-0.2, 0.2), 2.2, false, Vector3(PI * 0.5, 0, 0))
			return true
		["shrine", 2]:
			# A grave-garden about a little tomb: rows of stones, a broken iron fence, urns, the altar small and low
			var sh := WRuinKit.begin(WRuinKit.kit_of(land), rr, "tomb")
			WRuinKit.tomb(sh, Transform3D(), 1.62, 1.68, 2.4, 0.9, 1.75, low_under(w, n, Vector3(0, 0, -2.0), 2.4) - 0.3)
			WRuinKit.finish(sh, n, ground(w, n, Vector3(0, 0, -2.0)), 0.0, "Tomb")
			kp(n, "grave", "altar-stone", ground(w, n, Vector3(0, 0, 1.4)), 0.0, 1.8, true)
			kp(n, "grave", "candle-multiple", ground(w, n, Vector3(0, 0, 1.4)) + Vector3(0, 0.85, 0), 0.0, 1.4)
			for row in 3:
				for k in 5:
					var a := -PI * 0.5 + (k - 2) * 0.32 + PI
					var r := 7.0 + row * 1.6
					var pick: String = ["gravestone-round", "gravestone-cross", "gravestone-broken", "gravestone-wide"][rr.randi() % 4]
					kp(n, "grave", pick, ground(w, n, Vector3(cos(a), 0, sin(a)) * r), -a - PI * 0.5 + rr.randf_range(-0.2, 0.2), 2.0, false, Vector3(rr.randf_range(-0.12, 0.12), 0, 0))
			for k in 6:
				var a := TAU * k / 6.0 + 0.3
				if rr.randf() < 0.7:
					kp(n, "grave", "iron-fence-damaged", ground(w, n, Vector3(cos(a), 0, sin(a)) * 3.4), -a + PI * 0.5, 2.0, false)
			for x in [-1.6, 1.6]:
				kp(n, "grave", "urn-round", ground(w, n, Vector3(x, 0, 1.2)), 0.0, 1.6)
			return true
		["tower", 1]:
			# A square watch-tower, its upper floor's walls still standing with their windows, the beams' stubs where
			# its floor burnt out, a stone stair fallen from its side
			var sh := WRuinKit.begin(WRuinKit.kit_of(land), rr, "tower")
			var base := ground(w, n, Vector3.ZERO)
			var yaw := rr.randi() % 4 * PI * 0.5
			var half := 2.2
			var L := half * 2.0
			var hgt := 8.6 if rr.randf() < 0.7 else 4.8
			var foot := low_under(w, n, Vector3.ZERO, half * 1.4) - 0.4
			var win := func(y: float) -> Array: return [L * 0.5 - 0.4, y, 0.8, 1.3]
			var opens := [[win.call(5.4)], [[L * 0.5 - 0.17, 1.6, 0.34, 1.0], win.call(5.4)], [[L * 0.5 - 0.55, 0.0, 1.1, 2.2], win.call(5.4)], [win.call(5.4), [L * 0.5 - 0.17, 2.2, 0.34, 1.0]]]
			var xf := Transform3D(Basis(Vector3.UP, yaw), base)
			WRuinKit.tower_square(sh, xf, half, 0.55, WRuinKit.ragged(rr, L * 4.0, hgt, hgt * 0.35, 1.8, 0.2), opens, foot, [4.3])
			WRuinKit.rubble(sh, Transform3D(Basis(Vector3.UP, yaw), base), Vector3.ZERO, half + 0.6, 6.8, 10, 1.0, ground_fn(w, n, base, yaw))
			WRuinKit.finish(sh, n, Vector3.ZERO, 0.0, "Tower")
			kp(n, "castle", "stairs-stone", ground(w, n, Vector3(-7.0, 0, 2.0)), rr.randf() * TAU, 2.4, true, Vector3(0, 0, 0.3))
			kp(n, "castle", "flag-banner-long", ground(w, n, Vector3(3.0, 0, 3.4)), rr.randf() * TAU, 2.0, false, Vector3(0.3, 0, 0))
			for k in 6:
				var a := rr.randf() * TAU
				kp(n, "castle", "rocks-large" if k % 2 == 0 else "rocks-small", ground(w, n, Vector3(cos(a), 0, sin(a)) * rr.randf_range(7.4, 9.6)), rr.randf() * TAU, rr.randf_range(1.6, 2.6), k % 2 == 0)
			return true
		["tower", 2]:
			# The fallen tower: its stump, and its upper drum lying full length in the ash where it came down, its
			# broken end toward the stump, its stones strewn along the fall
			var sh := WRuinKit.begin(WRuinKit.kit_of(land), rr, "tower")
			var base := ground(w, n, Vector3.ZERO)
			var r := 2.5
			var side_l := 2.0 * r * sin(PI / 8.0)
			var foot := low_under(w, n, Vector3.ZERO, r) - 0.4
			var yaw := rr.randf() * TAU
			WRuinKit.tower_round(sh, Transform3D(Basis(Vector3.UP, yaw), base), r, 8, 0.6, WRuinKit.ragged(rr, side_l * 8.0, 4.6, 2.2, 1.4, 0.25),
				{2: [[side_l * 0.5 - 0.55, 0.0, 1.1, 2.2]]}, foot)
			# (laid along +x from 7 m out, clear of the chests; its foot end out, its broken end in)
			var ln := 6.0
			var x0 := 7.0
			var gy := ground(w, n, Vector3(x0 + ln * 0.5, 0, 0)).y
			var ap := r * cos(PI / 8.0)
			var lie := Basis(Vector3(0, 0, 1), PI * 0.5) * Basis(Vector3.UP, rr.randf_range(0.0, PI / 4.0))
			WRuinKit.drum(sh, Transform3D(lie, Vector3(x0 + ln, gy + ap - 0.35, rr.randf_range(-0.6, 0.6))), r, 8, 0.6, ln)
			WRuinKit.rubble(sh, Transform3D(), Vector3(x0 - 1.5, 0, 0), 0.0, 3.0, 8, 1.0, func(p: Vector3) -> float: return ground(w, n, p).y)
			WRuinKit.rubble(sh, Transform3D(Basis(Vector3.UP, yaw), base), Vector3.ZERO, r + 0.3, 3.8, 6, 0.8, ground_fn(w, n, base, yaw))
			WRuinKit.finish(sh, n, Vector3.ZERO, 0.0, "Tower")
			kp(n, "castle", "siege-ballista-demolished", ground(w, n, Vector3(-7.4, 0, rr.randf_range(-3.0, 3.0))), rr.randf() * TAU, 2.0, true)
			for k in 8:
				var off := Vector3(rr.randf_range(6.5, 15.0), 0, rr.randf_range(-3.0, 3.0))
				kp(n, "scan", "namaqualand_boulder_05" if k % 2 == 0 else "namaqualand_boulder_02", ground(w, n, off), rr.randf() * TAU, rr.randf_range(0.7, 1.3), false)
			return true
		["camp", 1]:
			# A family's camp by a cart: two tents, washing on a line, bedrolls round a cold fire
			var tents: Array = []
			for k in 2:
				var a := PI * 0.35 + k * PI * 0.6
				tents.append([Vector3(cos(a) * 3.4, 0, sin(a) * 3.4), -a, Vector3(2.2, 1.6, 2.6)])
			_tents(w, n, land, rr, tents)
			kp(n, "town", "cart", ground(w, n, Vector3(-7.2, 0, -1.0)), PI * 0.5 + rr.randf_range(-0.3, 0.3), 2.4, true)
			kp(n, "grave", "fire-basket", ground(w, n, Vector3.ZERO), 0.0, 2.2, false, Vector3(0.05, 0, 0))
			for k in 4:
				var a := TAU * k / 4.0 + 0.6
				_slab(w, n, ground(w, n, Vector3(cos(a), 0, sin(a)) * 1.7) + Vector3(0, 0.06, 0), Vector3(0.7, 0.12, 1.8), w._m.cloth, false, -a + PI * 0.5)
			for x in [-1.8, 1.8]:
				_slab(w, n, ground(w, n, Vector3(x, 0, -3.2)) + Vector3(0, 1.0, 0), Vector3(0.08, 2.0, 0.08), w._m.darkwood, false)
			_slab(w, n, ground(w, n, Vector3(0, 0, -3.2)) + Vector3(0, 1.9, 0), Vector3(3.6, 0.03, 0.03), w._m.darkwood, false)
			for k in 3:
				_slab(w, n, ground(w, n, Vector3(-1.0 + k * 1.0, 0, -3.2)) + Vector3(0, 1.55, 0), Vector3(0.6, 0.7, 0.03), w._m.cloth, false, rr.randf_range(-0.1, 0.1))
			kp(n, "food", "pot", ground(w, n, Vector3(0.7, 0, 0.4)), rr.randf() * TAU, 1.5)
			kp(n, "scan", "wooden_bucket_01", ground(w, n, Vector3(-1.2, 0, 1.0)), rr.randf() * TAU, 1.0)
			return true
		["camp", 2]:
			# A camp that dug in: its tents in a row behind a low bank of sand-bags, oil barrels set out, a spade left
			var tents: Array = []
			for k in 3:
				tents.append([Vector3(-3.2 + k * 3.2, 0, -2.6), 0.0, Vector3(2.4, 1.7, 2.8)])
			_tents(w, n, land, rr, tents)
			_sandbags(w, n, Vector3.ZERO, 7.2, 0.2, PI - 0.2, rr)
			for k in 4:
				var a := -0.4 - k * 0.7
				kp(n, "scan", "barrel_03", ground(w, n, Vector3(cos(a), 0, sin(a)) * 7.0), rr.randf() * TAU, 1.0, true)
			kp(n, "grave", "shovel-dirt", ground(w, n, Vector3(2.0, 0, 1.4)), rr.randf() * TAU, 2.0)
			kp(n, "grave", "fire-basket", ground(w, n, Vector3(0, 0, 0.6)), 0.0, 2.2, false, Vector3(0.05, 0, 0))
			kp(n, "town", "stall-bench", ground(w, n, Vector3(-1.6, 0, 1.2)), rr.randf() * TAU, 1.8, false)
			return true
		["vault", 1]:
			# The vault let go: its coffins dragged out before the door, dead trees about it, the fence down
			vault_crypt(w, n, land, rr)
			for x in [-3.4, 3.4]:
				kp(n, "grave", "coffin-old", ground(w, n, Vector3(x, 0, 6.6)), rr.randf_range(-0.6, 0.6), 2.0, false, Vector3(0, 0, rr.randf_range(-0.2, 0.2)))
			kp(n, "grave", "crypt-door", ground(w, n, Vector3(1.6, 0, 7.2)), rr.randf() * TAU, 2.4, false, Vector3(PI * 0.5, 0, 0))
			for k in 3:
				var a := PI * 0.5 + (k - 1) * 1.1
				kp(n, "grave", "pine-crooked", ground(w, n, Vector3(cos(a), 0, sin(a)) * 9.5 + Vector3(0, 0, -4.0)), rr.randf() * TAU, 2.6, true)
			for k in 5:
				kp(n, "grave", "fence-damaged", ground(w, n, Vector3(-6.0 + k * 3.0, 0, 9.6)), rr.randf_range(-0.3, 0.3), 2.0, false, Vector3(rr.randf_range(-0.3, 0.3), 0, 0))
			return true
		["vault", 2]:
			# The vault still kept: an iron fence whole about its yard, lamp-posts at the door, urns, the graves in rows
			vault_crypt(w, n, land, rr)
			for side in [-1.0, 1.0]:
				kp(n, "grave", "lightpost-single", ground(w, n, Vector3(side * 2.2, 0, 1.4)), 0.0, 2.2, true)
				kp(n, "grave", "urn-round", ground(w, n, Vector3(side * 1.2, 0, 1.2)), 0.0, 1.6)
				for k in 4:
					kp(n, "grave", "iron-fence", ground(w, n, Vector3(side * 6.8, 0, -7.0 + k * 3.6)), PI * 0.5, 2.0, false)
				kp(n, "grave", "gravestone-round", ground(w, n, Vector3(side * 8.6, 0, -3.0)), PI * 0.5 * side, 2.0)
				kp(n, "grave", "gravestone-wide", ground(w, n, Vector3(side * 8.6, 0, 0.6)), PI * 0.5 * side, 2.0)
			return true
		["stones", 1]:
			# An avenue: two rows of stones leading to a stone table, a hearth between them gone cold
			for side in [-1.0, 1.0]:
				for k in 5:
					var off := Vector3(side * 6.8, 0, -8.0 + k * 4.0)
					var down := rr.randf() < 0.2
					kp(n, "grave", "pillar-obelisk", ground(w, n, off) + Vector3(0, 0.5 if down else -0.3, 0), rr.randf_range(-0.2, 0.2), rr.randf_range(3.0, 4.6) if not down else 3.4, true,
						Vector3(PI * 0.5, 0, 0) if down else Vector3(rr.randf_range(-0.1, 0.1), 0, rr.randf_range(-0.1, 0.1)))
			kp(n, "grave", "altar-stone", ground(w, n, Vector3(0, 0, -10.5)), 0.0, 2.6, true)
			kp(n, "grave", "fire-basket", ground(w, n, Vector3.ZERO), 0.0, 2.0, false, Vector3(0.08, 0, 0))
			kp(n, "grave", "detail-bowl", ground(w, n, Vector3(0, 0, -10.5)) + Vector3(0, 1.2, 0), 0.0, 1.8)
			return true
		["stones", 2]:
			# A ring of rough boulders, older than the cut stones, about one great stone that leans
			for k in 7:
				var a := TAU * k / 7.0 + rr.randf_range(-0.1, 0.1)
				kp(n, "grave", "rocks-tall", ground(w, n, Vector3(cos(a), 0, sin(a)) * 7.4), rr.randf() * TAU, rr.randf_range(2.4, 3.4), true)
			kp(n, "grave", "pillar-large", ground(w, n, Vector3.ZERO) + Vector3(0, -0.4, 0), rr.randf() * TAU, 3.4, true, Vector3(0.22, 0, 0.1))
			for k in 4:
				var a := rr.randf() * TAU
				kp(n, "grave", "candle", ground(w, n, Vector3(cos(a), 0, sin(a)) * 1.6), rr.randf() * TAU, 1.6)
			return true
	return false

## The Order's tomb of a sealed vault (every look of it has the same, so its chests stand where they always did):
## its walls of the land's stone, its door open and its iron gate swung back, a roof of dark slate, dark inside.
static func vault_crypt(w, n: Node3D, land := "ash", rr: RandomNumberGenerator = null) -> void:
	if rr == null:
		rr = RandomNumberGenerator.new()
		rr.seed = hash(n.position)
	var at := ground(w, n, Vector3(0, 0, -4.0))
	var sh := WRuinKit.begin(WRuinKit.kit_of(land), rr, "tomb")
	WRuinKit.tomb(sh, Transform3D(Basis(), Vector3.ZERO), 3.7, 4.8, 4.0, 2.2, 3.1, low_under(w, n, Vector3(0, 0, -4.0), 5.5) - 0.4, 1.8)
	WRuinKit.finish(sh, n, at, 0.0, "Tomb")


## An Order keep (see WWaste._plan_keeps): broken curtain walls of the land's own stone about a 16 m yard, following
## the ground, their quoins at the gaps; a square tower cut down to its stump in the back corner, its floor beams'
## stubs left in it; a stair of the same stone up onto the back wall; the gate's two posts. One shell, and the
## keepers' bench and lantern. The yard's middle is clear for the chest.
static func order_keep(w, n: Node3D, rr: RandomNumberGenerator, land: String) -> void:
	var sh := WRuinKit.begin(WRuinKit.kit_of(land), rr, "keep")
	var h0 := 8.0   # the wall's half-width: the yard is 16 m across
	# [from, to along the wall, which wall (0 back, 1 front, 2 left, 3 right), height]
	for seg in [[-8.0, -1.0, 0, 2.6], [1.5, 8.0, 0, 1.4], [-8.0, -2.0, 1, 1.8], [2.0, 8.0, 1, 2.4],
			[-8.0, 3.0, 2, 2.2], [5.0, 8.0, 2, 0.9], [-8.0, -2.0, 3, 3.0], [2.5, 8.0, 3, 1.1]]:
		var a: float = seg[0]
		var b: float = seg[1]
		var hgt: float = float(seg[3]) * rr.randf_range(0.85, 1.15)
		var pa: Vector3
		var pb: Vector3
		var inn: Vector3
		# (each wall's outer face on the yard's edge, half its thickness out)
		match int(seg[2]):
			0:
				pa = Vector3(a, 0, -h0 - 0.45)
				pb = Vector3(b, 0, -h0 - 0.45)
				inn = Vector3(0, 0, 1)
			1:
				pa = Vector3(a, 0, h0 + 0.45)
				pb = Vector3(b, 0, h0 + 0.45)
				inn = Vector3(0, 0, -1)
			2:
				pa = Vector3(-h0 - 0.45, 0, a)
				pb = Vector3(-h0 - 0.45, 0, b)
				inn = Vector3(1, 0, 0)
			_:
				pa = Vector3(h0 + 0.45, 0, a)
				pb = Vector3(h0 + 0.45, 0, b)
				inn = Vector3(-1, 0, 0)
		ground_wall(w, n, sh, pa, pb, inn, 0.9, hgt, hgt * 0.4)
	# Fallen stones from the walls, about their feet
	WRuinKit.rubble(sh, Transform3D(), Vector3.ZERO, 9.0, 10.8, 9, 1.1, func(p: Vector3) -> float: return ground(w, n, p).y)
	# The tower, cut down to its stump in the back corner, its door to the yard, and a stair up onto the back wall beside it
	var tp := Vector3(-5.0, 0, -5.0)
	var tb := ground(w, n, tp)
	var half := 2.2
	WRuinKit.tower_square(sh, Transform3D(Basis(), tb), half, 0.55, WRuinKit.ragged(rr, half * 8.0, 4.2, 1.8, 1.4, 0.2),
		[[], [[half - 0.55, 0.0, 1.1, 2.1]], [[half - 0.17, 1.4, 0.34, 0.9]], []], low_under(w, n, tp, half * 1.4) - 0.4, [3.1])
	var top := ground(w, n, Vector3(4.6, 0, -h0)).y + 1.4 * 0.85 - 0.1
	var foot := ground(w, n, Vector3(4.6, 0, -3.0)).y
	_stair(w, n, 4.6, 1.6, -3.0, foot, -h0 + 0.5, maxf(top, foot + 0.6), foot - 0.6, null, sh)
	# Where the keepers sat: a bench, a cold lantern, and the gate's two posts
	kp(n, "grave", "bench-damaged", ground(w, n, Vector3(-1.2, 0, -1.6)), PI * 0.5, 2.2, true)
	kp(n, "grave", "lantern-candle", ground(w, n, Vector3(2.4, 0, 0.6)), rr.randf() * TAU, 1.8)
	for side in [-1.0, 1.0]:
		var gp := ground(w, n, Vector3(side * 2.4, 0, h0 + 0.2))
		var post := Transform3D(Basis(), Vector3(side * 2.4, gp.y - 0.6, h0 + 0.2))
		WRuinKit.wall(sh, post, Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, 0.5), Vector3(0, 0, -1), 1.0, WRuinKit.level(3.2 + rr.randf_range(-0.3, 0.2)), [], 0.0, 0.0, 0.0, side, 0.0, true, true)
	WRuinKit.finish(sh, n, Vector3.ZERO, 0.0, "Keep")


## Crate or iron chest: the kit's own, with a loose board for a lid that is pushed off when searched.
static func crate(n: Node3D, sealed: bool) -> void:
	if sealed:
		kp(n, "pirate", "chest", Vector3.ZERO, 0.0, 0.62, false, Vector3.ZERO, 160.0)
	else:
		kp(n, "pirate", "crate", Vector3.ZERO, 0.0, 0.78, false, Vector3.ZERO, 160.0)


# ------------------------------------------------------------------ towns

## Each town's own things: [kit, model, scale, solid], first for its square, then along its wall.
const TOWN_LOOK := {
	"cinderwick": {"square": [["scan", "cement_bag", 1.3, false], ["scan", "cement_bag", 1.3, false], ["grave", "shovel-dirt", 2.2, false], ["town", "cart", 2.2, true], ["food", "bag", 1.8, false]],
		"wall": [["scan", "cement_bag", 1.3, false], ["scan", "old_military_crate", 1.3, true], ["scan", "barrel_03", 1.05, true], ["scan", "wooden_crate_02", 1.2, true]]},
	"lanternwell": {"square": [["town", "lantern", 2.0, true], ["town", "lantern", 2.0, true], ["food", "barrel", 1.4, true], ["food", "bottle-oil", 2.4, false], ["scan", "metal_jerrycan", 1.5, false]],
		"wall": [["scan", "barrel_03", 1.05, true], ["food", "barrel", 1.4, true], ["town", "lantern", 2.0, true], ["grave", "lightpost-single", 2.6, true]]},
	"hesk": {"square": [["town", "stall-red", 2.4, true], ["town", "stall-green", 2.4, true], ["town", "cart-high", 2.2, true], ["town", "banner-red", 2.6, false], ["town", "stall-bench", 2.4, false]],
		"wall": [["scan", "old_military_crate", 1.3, true], ["town", "cart", 2.2, true], ["pirate", "crate-bottles", 0.8, true], ["food", "barrel", 1.4, true]]},
	"kiln": {"square": [["food", "pot", 2.2, false], ["food", "bowl", 2.0, false], ["food", "plate", 1.6, false], ["grave", "fire-basket", 3.0, false], ["pirate", "cannon-ball", 0.6, false]],
		"wall": [["scan", "namaqualand_boulder_05", 1.6, true], ["scan", "tree_stump_01", 1.2, true], ["food", "pot", 2.2, false], ["scan", "old_military_crate", 1.3, true]]},
	"mourners": {"square": [["grave", "candle-multiple", 2.4, false], ["grave", "altar-wood", 2.4, true], ["grave", "urn-round", 2.6, false], ["grave", "lantern-candle", 2.0, false]],
		"wall": [["grave", "gravestone-round", 2.4, false], ["grave", "gravestone-cross", 2.4, false], ["grave", "cross-wood", 2.4, false], ["grave", "coffin-old", 2.2, false], ["grave", "gravestone-wide", 2.2, false]]},
	"gallowmere": {"square": [["pirate", "boat-row-small", 0.9, true], ["food", "fish", 2.4, false], ["pirate", "tool-paddle", 0.8, false], ["food", "barrel", 1.4, true]],
		"wall": [["scan", "old_military_crate", 1.3, true], ["scan", "barrel_03", 1.05, true], ["scan", "wicker_basket_01", 2.0, false], ["scan", "wooden_lantern_01", 1.6, false]]},
	"saltreach": {"square": [["food", "bag", 2.0, false], ["scan", "cement_bag", 1.3, false], ["pirate", "crate-bottles", 0.8, true], ["pirate", "flag-pirate-high", 0.9, false]],
		"wall": [["scan", "cement_bag", 1.3, false], ["scan", "barrel_03", 1.05, true], ["scan", "old_military_crate", 1.3, true], ["scan", "namaqualand_boulder_02", 1.0, true]]},
	"emberhollow": {"square": [["grave", "fire-basket", 3.0, false], ["grave", "fire-basket", 3.0, false], ["town", "cart", 2.2, true], ["grave", "shovel-dirt", 2.2, false]],
		"wall": [["scan", "namaqualand_boulder_02", 1.2, true], ["scan", "tree_stump_01", 1.2, true], ["scan", "barrel_stove", 1.1, true], ["scan", "barrel_03", 1.05, true]]},
	"hornring": {"square": [["grave", "hay-bale", 2.2, true], ["food", "pot-stew", 2.0, false], ["town", "cart", 2.2, true], ["food", "bag", 1.8, false], ["grave", "hay-bale-bundled", 2.2, true]],
		"wall": [["grave", "hay-bale", 2.2, true], ["food", "barrel", 1.4, true], ["town", "wheel", 2.0, false], ["scan", "wicker_basket_01", 2.0, false], ["food", "bag", 1.8, false]]},
	"lenscamp": {"square": [["urban", "detail-light-single", 1.6, false], ["food", "mortar-pestle", 2.0, false], ["urban", "pallet", 1.2, false], ["scan", "wooden_crate_02", 1.2, true]],
		"wall": [["scan", "wooden_crate_02", 1.2, true], ["urban", "detail-cables-type-a", 1.2, false], ["food", "barrel", 1.4, true], ["urban", "pallet", 1.2, false]]},
	"hatchpost": {"square": [["scan", "old_military_crate", 1.3, true], ["scan", "metal_jerrycan", 1.5, false], ["pirate", "barrel", 1.2, true], ["urban", "pallet", 1.2, false]],
		"wall": [["scan", "old_military_crate", 1.3, true], ["urban", "detail-barrier-strong-damaged", 1.2, true], ["scan", "cement_bag", 1.3, false], ["scan", "barrel_03", 1.05, true]]},
	"shadewell": {"square": [["town", "fountain-round", 1.6, true], ["scan", "wooden_bucket_01", 1.4, false], ["food", "barrel", 1.4, true], ["scan", "wooden_bucket_01", 1.4, false]],
		"wall": [["scan", "barrel_03", 1.05, true], ["food", "barrel", 1.4, true], ["scan", "wicker_basket_01", 2.0, false], ["scan", "metal_jerrycan", 1.4, false]]},
	"lastlight": {"square": [["grave", "lightpost-single", 2.8, true], ["grave", "lightpost-single", 2.8, true], ["castle", "flag-banner-long", 2.0, false], ["town", "fountain-round", 1.6, true]],
		"wall": [["castle", "wall-half", 2.2, true], ["scan", "namaqualand_boulder_05", 1.4, true], ["castle", "stairs-stone", 2.4, true], ["scan", "barrel_03", 1.05, true]]},
}


## A town's own things about its square and along the inside of its wall, clear of its roads,
## buildings and people. Lamps and fire-baskets give light; banners hang from the gate posts.
static func town(w, k: String, c: Vector3, r: float, plan: Array, folk: Array) -> void:
	var look: Dictionary = TOWN_LOOK.get(k, TOWN_LOOK.cinderwick)
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k + "dress")
	var n := Node3D.new()
	n.position = c
	w.add_child(n)
	var taken: Array = []
	var clear := func(off: Vector2, fr: float) -> bool:
		if absf(off.x) < 2.8 + fr:
			return false   # the road from gate to gate
		for f in folk:
			if (f as Vector2).distance_to(off) < fr + 1.6:
				return false
		for b in plan:
			if (b.off as Vector2).distance_to(off) < float(b.fr) + fr + 0.8:
				return false
		for t in taken:
			if (t as Vector2).distance_to(off) < fr + 1.2:
				return false
		return true
	if k in ["hornring", "lenscamp"]:
		# The herders' felt tents (and the lens-seekers'), in a ring about the fire between the halls
		var tents := 0
		for t in 90:
			if tents >= 6:
				break
			var a := rr.randf() * TAU
			var off := Vector2(cos(a), sin(a)) * rr.randf_range(r * 0.32, r * 0.6)
			if not clear.call(off, 2.6):
				continue
			taken.append(off)
			tents += 1
			var kids0 := n.get_child_count()
			tent(w, n, Vector3(off.x, w.terrain.height_at(c.x + off.x, c.z + off.y) - c.y, off.y), atan2(-off.x, -off.y), rr)
			_set_down(w, n, kids0)
	if k == "cinderwick":
		# What the town makes, out where it is made (art bible, Places): salt pans drying in the sun, heaps of
		# salt raked out of them, the sacks it goes away in
		var pans := 0
		for t in 120:
			if pans >= 3:
				break
			var a := rr.randf() * TAU
			var off := Vector2(cos(a), sin(a)) * rr.randf_range(r * 0.35, r * 0.7)
			if not clear.call(off, 2.4):
				continue
			taken.append(off)
			pans += 1
			var kids0 := n.get_child_count()
			brine_pan(w, n, Vector3(off.x, w.terrain.height_at(c.x + off.x, c.z + off.y) - c.y, off.y), atan2(-off.x, -off.y), rr)
			_set_down(w, n, kids0)
	# Washing hung out between two posts: a town without it looks like a set (art bible, Places)
	var lines := 0
	for t in 80:
		if lines >= (3 if k == "cinderwick" else 2):
			break
		var a := rr.randf() * TAU
		var off := Vector2(cos(a), sin(a)) * rr.randf_range(r * 0.3, r * 0.75)
		if not clear.call(off, 2.0):
			continue
		taken.append(off)
		lines += 1
		washing(w, n, Vector3(off.x, w.terrain.height_at(c.x + off.x, c.z + off.y) - c.y, off.y), atan2(-off.x, -off.y) + PI * 0.5, k, rr)
	for ring in [["square", 3.4, 5.4, 7], ["wall", r - 2.4, r - 1.5, 16]]:
		var list: Array = look[ring[0]]
		var want: int = ring[3]
		var put := 0
		for t in want * 8:
			if put >= want:
				break
			var a := rr.randf() * TAU
			var off := Vector2(cos(a), sin(a)) * rr.randf_range(ring[1], ring[2])
			if ring[0] == "wall":
				# Along the wall wherever it runs, in or out
				var wr: float = w.town_build.town_wall_r(k, a)
				off = Vector2(cos(a), sin(a)) * rr.randf_range(wr - 2.4, wr - 1.5)
			var it: Array = list[put % list.size()]
			var fr := 1.2 if it[3] else 0.7
			if not clear.call(off, fr):
				continue
			taken.append(off)
			put += 1
			var at := Vector3(off.x, w.terrain.height_at(c.x + off.x, c.z + off.y) - c.y, off.y)
			var face := atan2(-off.x, -off.y)
			var put_it := kp(n, it[0], it[1], at, face + rr.randf_range(-0.4, 0.4), it[2], it[3])
			if it[3]:
				# as it is drawn (a cart is longer than the round reach it was given), clear of what is set down
				var ft: Array = w.town_build.prop_feet(put_it)
				if not w.town_build.ground_free(ft):
					n.remove_child(put_it)
					put_it.queue_free()
					taken.pop_back()
					put -= 1
					continue
				if not ft.is_empty():
					w.town_build.ground_taken.append(ft)
			if it[1] in ["lantern", "lightpost-single", "fire-basket"]:
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.66, 0.36)
				l.light_energy = 0.9
				l.omni_range = 7.0
				l.position = at + Vector3(0, 3.2 if it[1] != "fire-basket" else 1.0, 0)
				l.distance_fade_enabled = true
				l.distance_fade_begin = 80.0
				n.add_child(l)
	# Benches about the fire, for sitting at the end of the day
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var off := Vector2(cos(a), sin(a)) * 3.0
		if absf(off.x) < 1.6:
			continue
		kp(n, "town", "stall-bench", Vector3(off.x, w.terrain.height_at(c.x + off.x, c.z + off.y) - c.y, off.y), atan2(off.x, off.y) + PI * 0.5, 2.4)
	# Banners on the gate posts
	var banner: String = "banner-red" if absi(hash(k)) % 2 == 0 else "banner-green"
	for g in [-1.0, 1.0]:
		for side in [-1.0, 1.0]:
			var a: float = PI * 0.5 * g + side * 0.14
			var p := Vector3(cos(a) * r, 0, sin(a) * r)
			p.y = w.terrain.height_at(c.x + p.x, c.z + p.z) - c.y + 1.6
			kp(n, "town", banner, p + Vector3(0, 0, -g * 0.35), PI * 0.5, 2.6)


## What was just put up about a town (the children of n from i0 on) taken as ground no later thing is set into.
static func _set_down(w, n: Node3D, i0: int) -> void:
	for i in range(i0, n.get_child_count()):
		var ch := n.get_child(i)
		if ch is Node3D:
			var ft: Array = w.town_build.prop_feet(ch)
			if not ft.is_empty():
				w.town_build.ground_taken.append(ft)


## What a house keeps in its yard, from its town's own things.
static func yard(n: Node3D, k: String, at: Vector3, rr: RandomNumberGenerator) -> Node3D:
	var look: Dictionary = TOWN_LOOK.get(k, TOWN_LOOK.cinderwick)
	var list: Array = look.wall + [["scan", "barrel_03", 1.05, true], ["scan", "old_military_crate", 1.3, true]]
	var it: Array = list[rr.randi() % list.size()]
	if it[1] in ["cart", "cart-high", "boat-row-small", "wall-half", "stairs-stone", "lightpost-single", "rocks-large"]:
		it = ["scan", "barrel_03", 1.05, true]
	return kp(n, it[0], it[1], at, rr.randf() * TAU, it[2], it[3])


## A meal or a day's work on a table top (y is the top), different on each.
const TABLE_SETS := [
	[["food", "plate", 1.2, Vector2(-0.3, 0)], ["food", "loaf", 1.0, Vector2(0.3, 0.1)], ["food", "mug", 1.0, Vector2(0.1, -0.25)]],
	[["food", "pot-stew", 1.0, Vector2(0, 0)], ["food", "bowl", 0.9, Vector2(0.5, 0.15)], ["food", "bowl", 0.9, Vector2(-0.5, 0.15)]],
	[["food", "cheese", 0.8, Vector2(-0.25, 0)], ["food", "wine-red", 1.0, Vector2(0.35, 0.1)], ["food", "glass-wine", 1.0, Vector2(0.15, -0.2)]],
	[["furn", "books", 0.5, Vector2(0, 0)], ["grave", "candle", 2.0, Vector2(0.45, 0.1)]],
	[["food", "cutting-board", 1.1, Vector2(0, 0)], ["food", "fish", 1.2, Vector2(0, 0.05)], ["food", "cooking-knife", 0.8, Vector2(0.2, -0.2)]],
	[["food", "frying-pan", 0.8, Vector2(0, 0)], ["food", "onion", 1.2, Vector2(0.4, 0.2)], ["food", "carrot", 0.8, Vector2(-0.4, 0.2)]],
	[["food", "loaf-round", 0.8, Vector2(0, 0)], ["food", "apple", 1.2, Vector2(0.4, 0.15)], ["food", "apple", 1.2, Vector2(0.3, -0.2)]],
]


static func table_top(n: Node3D, top: Vector3, yaw: float, rr: RandomNumberGenerator, set_i := -1) -> void:
	var set: Array = TABLE_SETS[set_i if set_i >= 0 else rr.randi() % TABLE_SETS.size()]
	for it in set:
		var o: Vector2 = (it[3] as Vector2).rotated(-yaw)
		kp(n, it[0], it[1], top + Vector3(o.x, 0, o.y), yaw + rr.randf_range(-0.5, 0.5), it[2], false, Vector3.ZERO, 60.0)


## A market stall's wares on its counter: what the town trades in.
const WARES := {
	"hesk": [["food", "cheese", 0.8], ["food", "fish", 1.4], ["food", "loaf", 1.0], ["food", "cabbage", 1.4], ["food", "apple", 1.6], ["food", "wine-red", 1.2]],
	"lanternwell": [["food", "bottle-oil", 1.4], ["food", "bottle-oil", 1.4], ["grave", "lantern-glass", 1.4], ["grave", "candle-multiple", 1.6]],
	"kiln": [["food", "pot", 1.0], ["food", "bowl", 1.2], ["food", "plate", 0.9], ["food", "mug", 1.2]],
	"mourners": [["grave", "candle", 2.0], ["grave", "urn-round", 1.6], ["grave", "detail-chalice", 2.0], ["grave", "lantern-candle", 1.4]],
	"gallowmere": [["food", "fish", 1.4], ["food", "fish", 1.4], ["food", "barrel", 0.5], ["food", "loaf", 1.0]],
	"_": [["food", "meat-ribs", 1.2], ["food", "beet", 2.0], ["food", "bag", 1.0], ["food", "loaf", 1.0], ["food", "mushroom", 3.0], ["food", "onion", 1.6]],
}


static func wares(n: Node3D, k: String, top: Vector3, rr: RandomNumberGenerator) -> void:
	var list: Array = WARES.get(k, WARES["_"])
	for i in 4:
		var it: Array = list[rr.randi() % list.size()]
		kp(n, it[0], it[1], top + Vector3(-0.9 + i * 0.6, 0, rr.randf_range(-0.12, 0.12)), rr.randf() * TAU, it[2], false, Vector3.ZERO, 80.0)


# ------------------------------------------------------------------ the Frostmark's own places

## Takes a mesh the level made (its box and cyl come already placed under the level) as a child of n.
static func _own(n: Node3D, mi: Node3D) -> void:
	if mi.get_parent():
		mi.reparent(n, false)
	else:
		n.add_child(mi)

static var _turf: StandardMaterial3D
static var _water: StandardMaterial3D
static var _rime: StandardMaterial3D
static var _steam_m: ShaderMaterial

static func turf(w) -> StandardMaterial3D:
	if _turf == null:
		_turf = w.mat(Color(0.27, 0.35, 0.22), 1.0, 0.45, 0.4)
	return _turf


static func rime(w) -> StandardMaterial3D:
	if _rime == null:
		_rime = w.mat(Color(0.78, 0.86, 0.92), 0.25, 0.15, 1.0)
		_rime.emission_enabled = true
		_rime.emission = Color(0.35, 0.5, 0.6)
		_rime.emission_energy_multiplier = 0.25
	return _rime


## A plume of white steam, rising and leaning with the wind.
static func steam(n: Node3D, at: Vector3, size := 1.0, amount := 10) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 3.5
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2) * size
	p.mesh = q
	if _steam_m == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = LesserSpeeb.smoke_tex()
		_steam_m = LesserSpeeb.soften(m)
	p.material_override = _steam_m
	p.position = at
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.6 * size
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0.2, 0.5, 0.05)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.2
	var g := Gradient.new()
	g.set_color(0, Color(0.95, 0.96, 0.97, 0.0))
	g.set_color(1, Color(0.9, 0.92, 0.94, 0.0))
	g.add_point(0.15, Color(0.97, 0.98, 1.0, 0.6))
	p.color_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 0.5))
	c.add_point(Vector2(1, 2.2))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 220.0
	n.add_child(p)
	return p


static func barrow(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	var stone: Material = w._m.darkstone
	# The mound, long and low over the passage
	var mound := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 9.5
	sm.height = 10.0
	sm.radial_segments = 20
	sm.rings = 10
	mound.mesh = sm
	mound.material_override = turf(w)
	n.add_child(mound)
	mound.position = ground(w, n, Vector3(0, 0, -7.0)) + Vector3(0, -0.2, 0)
	mound.scale = Vector3(0.85, 0.85, 1.12)
	_passage(w, n, stone, w._m.darkstone)
	# The door stone, rolled aside and leant on the mound
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(2.4, 2.8, 0.4)
	door.mesh = dm
	door.material_override = w._m.stone
	n.add_child(door)
	door.position = ground(w, n, Vector3(-3.2, 0, 2.4)) + Vector3(0, 1.2, 0)
	door.rotation = Vector3(0.15, 0.5, 0.1)
	# A standing stone on top, and rime about the door
	kp(n, "grave", "pillar-obelisk", ground(w, n, Vector3(0, 0, -7.0)) + Vector3(0, 3.9, 0), rr.randf() * TAU, 3.2)
	for k in 5:
		var ice := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.2, rr.randf_range(0.3, 0.7), 0.2)
		ice.mesh = pm
		ice.material_override = rime(w)
		n.add_child(ice)
		var iz := rr.randf_range(-2.0, 1.5)
		ice.position = ground(w, n, Vector3(0, 0, iz)) + Vector3(rr.randf_range(-1.1, 1.1), 2.35, 0)
		ice.rotation.z = PI   # hanging from the roof
	# Torchlight in the room, and grave goods about the chest
	for z in [-4.0, -11.0]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.25)
		l.light_energy = 0.9 if z < -5.0 else 0.5
		l.omni_range = 6.0
		n.add_child(l)
		l.position = ground(w, n, Vector3(0, 0, z)) + Vector3(0, 2.0, 0)
		kp(n, "grave", "lantern-candle", ground(w, n, Vector3(1.0 if z > -5.0 else -2.6, 0, z)), 0.0, 2.0)
	kp(n, "grave", "coffin-old", ground(w, n, Vector3(-2.2, 0, -11.6)), PI * 0.5, 2.2)
	kp(n, "grave", "detail-chalice", ground(w, n, Vector3(2.2, 0, -12.6)), 0.0, 2.2)
	_bones_at(w, n, ground(w, n, Vector3(2.0, 0, -10.0)), rr)


## A delve's bones: a passage 2.4 wide and high from the door (z 2) back to a room at z -11, each stone
## set on the ground under it, with a floor of flags. Its keepers rise at z -4 and -11; its chest stands at -11.2.
static func _passage(w, n: Node3D, wall: Material, floor_m: Material) -> void:
	# The passage: stone walls and a slab roof, 2.4 wide and 2.4 high, from the door (z 2) back to the room
	var body := StaticBody3D.new()
	body.collision_layer = 1
	n.add_child(body)
	var parts: Array = [
		# [centre, size]: passage walls, its roof, the room's walls and roof, the door's posts and lintel
		[Vector3(-1.55, 1.2, -3.5), Vector3(0.7, 2.6, 11.0)], [Vector3(1.55, 1.2, -3.5), Vector3(0.7, 2.6, 11.0)],
		[Vector3(0, 2.75, -3.5), Vector3(3.8, 0.5, 11.0)],
		[Vector3(-3.4, 1.4, -11.0), Vector3(0.8, 3.0, 5.0)], [Vector3(3.4, 1.4, -11.0), Vector3(0.8, 3.0, 5.0)],
		[Vector3(0, 1.4, -13.6), Vector3(7.6, 3.0, 0.8)], [Vector3(0, 3.15, -11.0), Vector3(7.6, 0.5, 6.0)],
		[Vector3(-2.15, 1.4, -8.85), Vector3(1.9, 3.0, 0.7)], [Vector3(2.15, 1.4, -8.85), Vector3(1.9, 3.0, 0.7)],
		[Vector3(-1.6, 1.5, 2.2), Vector3(0.9, 3.2, 0.9)], [Vector3(1.6, 1.5, 2.2), Vector3(0.9, 3.2, 0.9)],
		[Vector3(0, 3.2, 2.2), Vector3(4.4, 0.7, 1.0)],
	]
	for part in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[1]
		mi.mesh = bm
		mi.material_override = wall
		n.add_child(mi)
		# Each stone sits on the ground under it, so the passage follows the hill down into it
		var c: Vector3 = part[0]
		var at := ground(w, n, Vector3(c.x, 0, c.z)) + Vector3(0, c.y, 0)
		mi.position = at
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = part[1]
		cs.shape = bs
		cs.position = at
		body.add_child(cs)
	# A floor of flags down the passage and in the room, so the turf stays outside
	for z in range(2, -14, -2):
		var flag := MeshInstance3D.new()
		var fbm := BoxMesh.new()
		fbm.size = Vector3(6.8 if z < -8 else 2.6, 0.25, 2.1)
		flag.mesh = fbm
		flag.material_override = floor_m
		n.add_child(flag)
		flag.position = ground(w, n, Vector3(0, 0, float(z))) + Vector3(0, 0.02, 0)
	# The dark of the way in: seen from outside it hides the mound's skin in the doorway; seen from inside
	# (it faces only out) it is not there, and the daylight shows through
	var dark := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.4, 2.4)
	dark.mesh = qm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(0.025, 0.025, 0.03)
	dark.material_override = dm
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(dark)
	dark.position = ground(w, n, Vector3(0, 0, 1.6)) + Vector3(0, 1.2, 0)


static func _bones_at(w, n: Node3D, at: Vector3, rr: RandomNumberGenerator) -> void:
	for k in 4:
		var b: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.08, 0.08, rr.randf_range(0.3, 0.6)), w._m.bone, false)
		_own(n, b)
		b.position = at + Vector3(rr.randf_range(-0.5, 0.5), 0.05, rr.randf_range(-0.5, 0.5))
		b.rotation.y = rr.randf() * TAU


static func hot_spring(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	if _water == null:
		_water = StandardMaterial3D.new()
		_water.albedo_color = Color(0.32, 0.58, 0.52, 0.82)
		_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_water.roughness = 0.08
		_water.metallic = 0.2
		_water.emission_enabled = true
		_water.emission = Color(0.12, 0.3, 0.26)
		_water.emission_energy_multiplier = 0.5
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.3
	cm.bottom_radius = 3.0
	cm.height = 0.5
	cm.radial_segments = 28
	pool.mesh = cm
	pool.material_override = _water
	n.add_child(pool)
	var low := base.y
	for k in 8:
		low = minf(low, ground(w, n, Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * 3.2).y)
	var top := (base.y + low) * 0.5 + 0.1
	cm.height = 1.2 + (top - low)
	pool.position = Vector3(0, top - cm.height * 0.5, 0)
	# A ring of worn stones about it
	for k in 14:
		var a := TAU * k / 14 + rr.randf_range(-0.1, 0.1)
		var off := Vector3(cos(a), 0, sin(a)) * rr.randf_range(3.5, 3.9)
		kp(n, "scan", "namaqualand_boulder_05" if k % 2 == 0 else "namaqualand_boulder_02", ground(w, n, off), rr.randf() * TAU, rr.randf_range(0.35, 0.6), false)
	steam(n, base + Vector3(0, 0.4, 0), 1.6, 14)
	kp(n, "scan", "namaqualand_boulder_02", ground(w, n, Vector3(0, 0, -5.0)), 0.3, 0.7, true)
	kp(n, "food", "cup-tea", ground(w, n, Vector3(0.2, 0, -5.0)) + Vector3(0, 0.75, 0), 0.0, 1.4)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.9, 0.85)
	l.light_energy = 0.35
	l.omni_range = 7.0
	n.add_child(l)
	l.position = base + Vector3(0, 1.0, 0)


static func longhouse(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	var stone: Material = w._m.stone
	var body := StaticBody3D.new()
	body.collision_layer = 1
	n.add_child(body)
	# Long low walls of stone and turf, broken at the far end; the door to the south
	var walls: Array = [
		[Vector3(-3.2, 0.7, 0), Vector3(0.9, 1.4, 16.0)], [Vector3(3.2, 0.7, -2.0), Vector3(0.9, 1.4, 12.0)],
		[Vector3(0, 0.7, -8.0), Vector3(7.3, 1.4, 0.9)], [Vector3(-2.0, 0.7, 8.0), Vector3(3.3, 1.4, 0.9)], [Vector3(2.2, 0.5, 8.0), Vector3(2.9, 1.0, 0.9)],
	]
	for wl in walls:
		# Each wall in lengths of about three metres, each set on the ground under it and sunk a little into
		# it, so the walls follow a slope instead of burying one end and floating the other
		var c: Vector3 = wl[0]
		var sz: Vector3 = wl[1]
		var along_z := sz.z > sz.x
		var length := sz.z if along_z else sz.x
		var parts := maxi(1, int(round(length / 3.0)))
		var m: Material = stone if rr.randf() < 0.5 else turf(w)
		for i in parts:
			var t := (i + 0.5) / parts - 0.5
			var at := c + (Vector3(0, 0, t * length) if along_z else Vector3(t * length, 0, 0))
			var psz := Vector3(sz.x, sz.y + 0.8, length / parts + 0.05) if along_z else Vector3(length / parts + 0.05, sz.y + 0.8, sz.z)
			var g := ground(w, n, Vector3(at.x, 0, at.z))
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = psz
			mi.mesh = bm
			mi.material_override = m
			n.add_child(mi)
			mi.position = g + Vector3(0, c.y - 0.4, 0)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = psz
			cs.shape = bs
			cs.position = mi.position
			body.add_child(cs)
	# The roof still stands over the north half; the rest lies fallen in
	for side in [-1.0, 1.0]:
		var roof := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(4.2, 0.35, 9.0)
		roof.mesh = rm
		roof.material_override = turf(w)
		n.add_child(roof)
		roof.position = ground(w, n, Vector3(0, 0, -3.4)) + Vector3(side * 1.75, 2.15, 0)
		roof.rotation.z = -side * 0.55
	var fallen := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(4.0, 0.35, 5.0)
	fallen.mesh = fm
	fallen.material_override = turf(w)
	n.add_child(fallen)
	# One edge on the floor, the other caught on the top of the east wall
	var low := ground(w, n, Vector3(-0.5, 0, 4.6))
	var high := ground(w, n, Vector3(2.9, 0, 4.6)) + Vector3(0, 1.4, 0)
	fallen.position = (low + high) * 0.5 + Vector3(0, 0.18, 0)
	fallen.rotation = Vector3(0, 0.08, atan2(high.y - low.y, high.x - low.x))
	fm.size = Vector3(Vector2(high.x - low.x, high.y - low.y).length() + 0.6, 0.35, 5.0)
	# Beams under the roof, the long hearth down the middle, and benches along the walls
	for z in [-7.0, -4.5, -2.0, 0.5]:
		var beam: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.22, 2.4, 0.22), w._m.darkwood, false)
		_own(n, beam)
		beam.position = ground(w, n, Vector3(-2.3, 0, z)) + Vector3(0, 1.2, 0)
		var beam2: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.22, 2.4, 0.22), w._m.darkwood, false)
		_own(n, beam2)
		beam2.position = ground(w, n, Vector3(2.3, 0, z)) + Vector3(0, 1.2, 0)
	for k in 6:
		var hs: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.45, 0.25, 0.45), w._m.darkstone, false)
		_own(n, hs)
		hs.position = ground(w, n, Vector3(-0.5 if k % 2 == 0 else 0.5, 0, -6.0 + k * 1.6)) + Vector3(0, 0.12, 0)
	kp(n, "grave", "fire-basket", ground(w, n, Vector3(0, 0, -3.5)), 0.0, 2.4)
	kp(n, "grave", "bench-damaged", ground(w, n, Vector3(-2.2, 0, -5.0)), PI * 0.5, 2.2)
	kp(n, "grave", "bench-damaged", ground(w, n, Vector3(2.2, 0, -3.0)), -PI * 0.5, 2.2)
	scatter(w, n, "basalt", rr, 3, 9.0, 13.0)


static func raven_tree(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	var bark: Material = w._m.darkwood
	var trunk: MeshInstance3D = w.cyl(Vector3.ZERO, 0.45, 7.0, bark, true, 0.22, 8)
	_own(n, trunk)
	trunk.position = base + Vector3(0, 3.5, 0)
	trunk.rotation.z = rr.randf_range(-0.06, 0.06)
	var perches: Array = []
	for k in 7:
		var a := TAU * k / 7 + rr.randf_range(-0.3, 0.3)
		var h := rr.randf_range(3.2, 6.4)
		var ln := rr.randf_range(1.6, 3.0)
		var br: MeshInstance3D = w.cyl(Vector3.ZERO, 0.11, ln, bark, false, 0.04, 6)
		var holder := Node3D.new()
		n.add_child(holder)
		holder.position = base + Vector3(0, h, 0)
		holder.rotation = Vector3(0, -a, 0)
		_own(holder, br)
		br.position = Vector3(ln * 0.45, ln * 0.2, 0)
		br.rotation.z = -1.1
		perches.append(holder.position + Vector3(cos(a), 0, sin(a)) * ln * 0.85 + Vector3(0, ln * 0.42, 0))
		# A rag or a small bone hung from it
		var rag: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.12, 0.45, 0.04), w._m.cloth if k % 2 == 0 else w._m.bone, false)
		_own(n, rag)
		rag.position = holder.position + Vector3(cos(a), 0, sin(a)) * ln * 0.6 + Vector3(0, ln * 0.2 - 0.3, 0)
	# The ravens: black birds on the branches, more on the ground beneath
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.05, 0.05, 0.06)
	black.roughness = 0.4
	black.metallic = 0.3
	var spots: Array = perches.slice(0, 5)
	for k in 3:
		spots.append(ground(w, n, Vector3(rr.randf_range(-3, 3), 0, rr.randf_range(-3, 3))))
	for i in spots.size():
		n.add_child(raven(black, spots[i], rr.randf() * TAU))
	_bones_at(w, n, base + Vector3(1.2, 0, 1.4), rr)
	kp(n, "grave", "candle-multiple", base + Vector3(-0.9, 0, 0.9), 0.0, 2.0)


## A raven, code-drawn: a black body, a head, a beak, a tail, folded wings.
static func raven(m: Material, at: Vector3, yaw: float) -> Node3D:
	var r := Node3D.new()
	r.position = at
	r.rotation.y = yaw
	var add := func(mesh: Mesh, pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = pos
		mi.scale = size
		mi.rotation = rot
		r.add_child(mi)
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 10
	sph.rings = 6
	var bx := BoxMesh.new()
	var pr := PrismMesh.new()
	add.call(sph, Vector3(0, 0.16, 0), Vector3(0.32, 0.26, 0.52))       # body
	add.call(sph, Vector3(0, 0.3, -0.18), Vector3(0.2, 0.2, 0.2))       # head
	add.call(pr, Vector3(0, 0.3, -0.31), Vector3(0.06, 0.14, 0.06), Vector3(-PI * 0.5, 0, 0))   # beak
	add.call(bx, Vector3(0, 0.14, 0.3), Vector3(0.16, 0.03, 0.26))      # tail
	add.call(bx, Vector3(0.15, 0.19, 0.04), Vector3(0.04, 0.16, 0.44))  # wings, folded
	add.call(bx, Vector3(-0.15, 0.19, 0.04), Vector3(0.04, 0.16, 0.44))
	return r


static func vents(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	for k in 4:
		var a := TAU * k / 4 + rr.randf_range(-0.5, 0.5)
		var off := Vector3(cos(a), 0, sin(a)) * rr.randf_range(1.5, 6.0)
		var at := ground(w, n, off)
		var crack: MeshInstance3D = w.box(Vector3.ZERO, Vector3(rr.randf_range(2.2, 3.6), 0.14, 0.7), w._m.cold, false)
		_own(n, crack)
		crack.position = at + Vector3(0, 0.03, 0)
		crack.rotation.y = rr.randf() * TAU
		steam(n, at + Vector3(0, 0.2, 0), rr.randf_range(0.8, 1.4), 8)
		for j in 3:
			var ice := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.3, rr.randf_range(0.5, 1.2), 0.3)
			ice.mesh = pm
			ice.material_override = rime(w)
			n.add_child(ice)
			ice.position = at + Vector3(rr.randf_range(-1.2, 1.2), pm.size.y * 0.5, rr.randf_range(-0.6, 0.6))
			ice.rotation = Vector3(rr.randf_range(-0.3, 0.3), rr.randf() * TAU, rr.randf_range(-0.3, 0.3))
	# A ring of cooking stones about the biggest one, and an old pot
	for k in 6:
		var a := TAU * k / 6
		kp(n, "scan", "namaqualand_boulder_05", ground(w, n, Vector3(cos(a), 0, sin(a)) * 1.6), rr.randf() * TAU, 0.3)
	kp(n, "food", "pot", ground(w, n, Vector3(0.4, 0, 0.2)), rr.randf() * TAU, 1.5)
	scatter(w, n, "basalt", rr, 3, 7.0, 11.0)


# ------------------------------------------------------------------ the far isles' own places (0.31)

static var _glass: StandardMaterial3D
static var _concrete: StandardMaterial3D
static var _dune: StandardMaterial3D

static func glass(w) -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.62, 0.72, 0.78, 0.45)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.05
		_glass.metallic = 0.4
		_glass.emission_enabled = true
		_glass.emission = Color(0.2, 0.26, 0.3)
		_glass.emission_energy_multiplier = 0.3
	return _glass


static func concrete(w) -> StandardMaterial3D:
	if _concrete == null:
		_concrete = w.mat(Color(0.52, 0.51, 0.47), 0.95, 0.35, 0.35)
	return _concrete


static func dune_sand(w) -> StandardMaterial3D:
	if _dune == null:
		_dune = w.mat(Color(0.68, 0.63, 0.5), 1.0, 0.2, 0.6)
	return _dune


## A panel of stored light: its own glow, flickering on and off as the city's do. Returns the panel.
static func light_panel(w, n: Node3D, at: Vector3, size: Vector3, col: Color, rr: RandomNumberGenerator, reach := 9.0) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col.darkened(0.5)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.2
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	n.add_child(mi)
	mi.position = at
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.2
	l.omni_range = reach
	n.add_child(l)
	l.position = at + Vector3(0, 0, 0.8)
	if DisplayServer.get_name() != "headless":
		var t := n.create_tween().set_loops()
		var on := rr.randf_range(1.5, 5.0)
		t.tween_interval(on)
		for k in rr.randi_range(1, 3):
			t.tween_callback(func(): m.emission_energy_multiplier = 0.1; l.light_energy = 0.0)
			t.tween_interval(rr.randf_range(0.05, 0.25))
			t.tween_callback(func(): m.emission_energy_multiplier = 2.2; l.light_energy = 1.2)
			t.tween_interval(rr.randf_range(0.05, 0.3))
		t.tween_callback(func(): m.emission_energy_multiplier = 0.1; l.light_energy = 0.0)
		t.tween_interval(rr.randf_range(0.6, 2.5))
		t.tween_callback(func(): m.emission_energy_multiplier = 2.2; l.light_energy = 1.2)
	return mi


static func _slab(w, n: Node3D, at: Vector3, size: Vector3, m: Material, solid := true, yaw := 0.0) -> MeshInstance3D:
	var mi: MeshInstance3D = w.box(Vector3.ZERO, size, m, solid)
	_own(n, mi)
	mi.position = at
	mi.rotation.y = yaw
	return mi


static func archive(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var pale: Material = w._m.stone
	_passage(w, n, pale, w._m.darkstone)
	# A low mound of rubble and glass over the passage, the tower's broken foot over the room
	var mound := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 9.0
	sm.height = 9.0
	mound.mesh = sm
	mound.material_override = w.mat(Color(0.66, 0.67, 0.66), 0.95, 0.35, 0.4)
	n.add_child(mound)
	mound.position = ground(w, n, Vector3(0, 0, -7.0)) + Vector3(0, -0.6, 0)
	mound.scale = Vector3(0.85, 0.8, 1.12)
	var top := ground(w, n, Vector3(0, 0, -10.0)).y + 3.4
	for k in 4:
		var x := -3.0 + k * 2.0
		var h := rr.randf_range(4.0, 11.0)
		_slab(w, n, Vector3(x, top + h * 0.5, -10.0 + rr.randf_range(-1.5, 1.5)), Vector3(1.8, h, 1.8), glass(w), false)
		_slab(w, n, Vector3(x, top + h, -10.0), Vector3(2.0, 0.2, 2.0), w._m.iron, false)
	# The door: an iron frame, and a sign over it still lit
	_slab(w, n, ground(w, n, Vector3(0, 0, 2.6)) + Vector3(0, 3.0, 0), Vector3(4.6, 0.3, 0.4), w._m.iron, false)
	light_panel(w, n, ground(w, n, Vector3(0, 0, 2.75)) + Vector3(0, 3.7, 0), Vector3(3.2, 0.8, 0.1), Color(0.55, 0.85, 1.0), rr, 7.0)
	# Inside: shelves of clear stones, faintly lit, and one crystal on its stand
	for z in [-4.0, -1.0]:
		for x in [-1.05, 1.05]:
			_slab(w, n, ground(w, n, Vector3(x, 0, z)) + Vector3(0, 1.0, 0), Vector3(0.25, 2.0, 2.0), w._m.darkwood, false)
	for k in 6:
		var stone := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.25, 0.4, 0.25)
		stone.mesh = pm
		stone.material_override = glass(w)
		n.add_child(stone)
		stone.position = ground(w, n, Vector3(-2.6 + k * 1.0, 0, -13.0)) + Vector3(0, 1.1, 0)
	light_panel(w, n, ground(w, n, Vector3(0, 0, -13.1)) + Vector3(0, 1.9, 0), Vector3(2.6, 1.2, 0.08), Color(0.8, 0.9, 1.0), rr, 7.0)
	light_panel(w, n, ground(w, n, Vector3(-1.2, 0, -4.0)) + Vector3(0, 2.0, 0), Vector3(0.1, 0.5, 1.4), Color(0.6, 0.8, 1.0), rr, 5.0)
	kp(n, "urban", "detail-cables-type-a", ground(w, n, Vector3(2.6, 0, -10.0)), rr.randf() * TAU, 1.2)
	_bones_at(w, n, ground(w, n, Vector3(-2.0, 0, -10.0)), rr)


static func lit_sign(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	var h := rr.randf_range(5.0, 7.0)
	for x in [-3.2, 3.2]:
		var g := ground(w, n, Vector3(x, 0, 0))
		_slab(w, n, g + Vector3(0, h * 0.5, 0), Vector3(0.35, h, 0.35), w._m.iron, true)
	var cols := [Color(0.5, 0.85, 1.0), Color(1.0, 0.75, 0.4), Color(0.85, 0.5, 1.0), Color(0.6, 1.0, 0.8)]
	var col: Color = cols[rr.randi() % cols.size()]
	_slab(w, n, base + Vector3(0, h - 1.2, -0.06), Vector3(6.8, 2.6, 0.1), w._m.iron, false)
	light_panel(w, n, base + Vector3(0, h - 1.2, 0.02), Vector3(6.2, 2.1, 0.06), col, rr, 14.0)
	# Glass fallen out of the frame, still faintly lit
	for k in 4:
		var shard: MeshInstance3D = _slab(w, n, ground(w, n, Vector3(rr.randf_range(-4, 4), 0, rr.randf_range(1.0, 3.5))) + Vector3(0, 0.05, 0), Vector3(rr.randf_range(0.5, 1.2), 0.05, rr.randf_range(0.4, 0.9)), glass(w), false, rr.randf() * TAU)
		shard.rotation.x = rr.randf_range(-0.2, 0.2)
	kp(n, "urban", "detail-cables-type-a", ground(w, n, Vector3(-3.0, 0, 1.0)), rr.randf() * TAU, 1.2)
	kp(n, "urban", "detail-light-single", ground(w, n, Vector3(4.6, 0, 1.6)), rr.randf() * TAU, 1.6)
	scatter(w, n, "salt", rr, 3, 6.0, 10.0)


static func lens_works(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var stone: Material = w._m.stone
	var walls: Array = [[Vector3(0, 1.6, -4.0), Vector3(8.0, 3.2, 0.5)], [Vector3(-4.0, 1.4, -0.5), Vector3(0.5, 2.8, 7.0)], [Vector3(4.0, 1.0, -1.5), Vector3(0.5, 2.0, 5.0)]]
	for wl in walls:
		var c: Vector3 = wl[0]
		_slab(w, n, ground(w, n, Vector3(c.x, 0, c.z)) + Vector3(0, c.y, 0), wl[1], stone, true)
	# The great wheel on its side, on its axle, and the lens on its stand
	var wheel: MeshInstance3D = w.cyl(Vector3.ZERO, 1.4, 0.35, w._m.stone, false, -1.0, 20)
	_own(n, wheel)
	wheel.position = ground(w, n, Vector3(-1.5, 0, -2.0)) + Vector3(0, 1.6, 0)
	wheel.rotation.z = PI * 0.5
	_slab(w, n, ground(w, n, Vector3(-1.5, 0, -2.0)) + Vector3(0, 0.8, 0), Vector3(0.3, 1.6, 0.3), w._m.wood, true)
	var lens: MeshInstance3D = w.sphere(Vector3.ZERO, 1.1, glass(w), false, 0.18)
	_own(n, lens)
	lens.position = ground(w, n, Vector3(1.8, 0, -2.4)) + Vector3(0, 1.9, 0)
	lens.rotation.x = PI * 0.5
	_slab(w, n, ground(w, n, Vector3(1.8, 0, -2.4)) + Vector3(0, 0.6, 0), Vector3(0.25, 1.2, 0.25), w._m.iron, false)
	_slab(w, n, ground(w, n, Vector3(1.0, 0, 0.6)) + Vector3(0, 0.45, 0), Vector3(2.4, 0.9, 1.0), w._m.wood, true)
	kp(n, "food", "mortar-pestle", ground(w, n, Vector3(0.6, 0, 0.6)) + Vector3(0, 0.9, 0), 0.0, 1.6)
	kp(n, "food", "bottle-oil", ground(w, n, Vector3(1.6, 0, 0.5)) + Vector3(0, 0.9, 0), 0.0, 1.6)
	kp(n, "urban", "pallet", ground(w, n, Vector3(3.0, 0, 2.6)), rr.randf() * TAU, 1.2)
	# A white spot thrown by a lens in the wall
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.98, 0.9)
	l.light_energy = 2.0
	l.spot_range = 10.0
	l.spot_angle = 8.0
	n.add_child(l)
	l.position = ground(w, n, Vector3(0, 0, -3.6)) + Vector3(0, 2.6, 0)
	l.rotation.x = -0.6
	scatter(w, n, "salt", rr, 2, 6.0, 9.0)


static func sleepers(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	var h := rr.randf_range(12.0, 18.0)
	# The tower: dark glass on an iron frame, its door ajar
	_slab(w, n, base + Vector3(0, h * 0.5 - 0.5, -2.0), Vector3(7.0, h, 6.0), glass(w), true)
	for x in [-3.6, 3.6]:
		_slab(w, n, base + Vector3(x, h * 0.5 - 0.5, 1.05), Vector3(0.3, h, 0.3), w._m.iron, false)
	_slab(w, n, base + Vector3(-0.7, 1.3, 1.1), Vector3(1.4, 2.6, 0.1), w._m.iron, false, 0.6)
	light_panel(w, n, base + Vector3(0, 3.1, 1.12), Vector3(2.0, 0.5, 0.06), Color(1.0, 0.85, 0.6), rr, 7.0)
	# The sleepers set out on cots before the door, under their blankets
	for k in 4:
		var x := -3.0 + k * 2.0
		var at := ground(w, n, Vector3(x, 0, 4.0))
		_slab(w, n, at + Vector3(0, 0.3, 0), Vector3(0.9, 0.12, 2.0), w._m.wood, false)
		_slab(w, n, at + Vector3(0, 0.48, 0.1), Vector3(0.8, 0.26, 1.6), w._m.cloth, false)
		_slab(w, n, at + Vector3(0, 0.45, -0.75), Vector3(0.34, 0.2, 0.26), w._m.cloth, false)
	scatter(w, n, "salt", rr, 2, 7.0, 10.0)


static func bunker(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var con := concrete(w)
	_passage(w, n, con, con)
	# A dune over the passage, a concrete dome with its gun slit over the room
	var mound := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 9.5
	sm.height = 9.0
	mound.mesh = sm
	mound.material_override = dune_sand(w)
	n.add_child(mound)
	mound.position = ground(w, n, Vector3(0, 0, -6.5)) + Vector3(0, -0.6, 0)
	mound.scale = Vector3(0.85, 0.8, 1.12)
	var dome: MeshInstance3D = w.sphere(Vector3.ZERO, 4.6, con, false, 0.62)
	_own(n, dome)
	dome.position = ground(w, n, Vector3(0, 0, -11.0)) + Vector3(0, 3.0, 0)
	_slab(w, n, dome.position + Vector3(0, 1.4, 4.3), Vector3(2.6, 0.35, 0.6), w._m.cold, false)
	# The door: a steel frame and a door swung open on its hinge
	_slab(w, n, ground(w, n, Vector3(0, 0, 2.4)) + Vector3(0, 3.0, 0), Vector3(4.6, 0.6, 1.0), con, false)
	_slab(w, n, ground(w, n, Vector3(-2.6, 0, 2.9)) + Vector3(0, 1.2, 0), Vector3(2.2, 2.4, 0.15), w._m.rust, true, 1.3)
	# Inside: bunks along the passage, a map on the room's wall, a bulb or two still lit
	for z in [-2.0, -5.0]:
		_slab(w, n, ground(w, n, Vector3(-0.85, 0, z)) + Vector3(0, 0.55, 0), Vector3(0.6, 0.1, 1.9), w._m.rust, false)
		_slab(w, n, ground(w, n, Vector3(-0.85, 0, z)) + Vector3(0, 1.45, 0), Vector3(0.6, 0.1, 1.9), w._m.rust, false)
	_slab(w, n, ground(w, n, Vector3(0, 0, -13.1)) + Vector3(0, 1.6, 0), Vector3(2.4, 1.4, 0.05), w._m.cloth, false)
	for z in [-4.0, -11.0]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.82, 0.5)
		l.light_energy = 0.7
		l.omni_range = 6.0
		n.add_child(l)
		l.position = ground(w, n, Vector3(0, 0, z)) + Vector3(0, 2.2, 0)
	kp(n, "pirate", "barrel", ground(w, n, Vector3(2.4, 0, -12.4)), rr.randf() * TAU, 1.2)
	kp(n, "pirate", "crate", ground(w, n, Vector3(-2.4, 0, -12.2)), rr.randf() * TAU, 1.2, true)


## A ring of sandbags, each a low cloth box, about a point.
static func _sandbags(w, n: Node3D, at: Vector3, r: float, from: float, to: float, rr: RandomNumberGenerator) -> void:
	var steps := int(ceil((to - from) * r / 0.9))
	for k in steps:
		var a := lerpf(from, to, (k + 0.5) / steps)
		var off := Vector3(cos(a), 0, sin(a)) * r
		var g := ground(w, n, at + off)
		for j in 2:
			_slab(w, n, g + Vector3(0, 0.2 + j * 0.36, 0), Vector3(0.85, 0.36, 0.5), dune_sand(w), j == 0, -a + rr.randf_range(-0.1, 0.1))


static func open_dome(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var con := concrete(w)
	var base := ground(w, n, Vector3.ZERO)
	# The shell: two halves of a dome, cracked apart, one fallen back
	for side in [-1, 1]:
		var half: MeshInstance3D = w.sphere(Vector3.ZERO, 4.2, con, false, 0.6)
		_own(n, half)
		half.scale = Vector3(0.52, 1.0, 1.0)
		half.position = base + Vector3(side * 1.6, 0.6 if side < 0 else 0.2, 0)
		half.rotation.z = side * (0.12 if side < 0 else 0.4)
		# Solid where it stands (a sphere will not take a squashed scale), unseen
		var hold := _slab(w, n, base + Vector3(side * 2.0, 1.2, 0), Vector3(2.4, 2.4, 6.4), con, true)
		hold.visible = false
	_slab(w, n, base + Vector3(-1.2, 1.3, 3.6), Vector3(2.0, 0.3, 0.4), w._m.cold, false)
	_sandbags(w, n, Vector3(0, 0, 5.0), 2.6, 0.2, PI - 0.2, rr)
	kp(n, "town", "stall-stool", ground(w, n, Vector3(2.4, 0, 5.4)), rr.randf() * TAU, 1.4)
	kp(n, "pirate", "barrel", ground(w, n, Vector3(-3.6, 0, 3.2)), rr.randf() * TAU, 1.1)
	scatter(w, n, "dunes", rr, 3, 7.0, 11.0)


## A shore gun, rusted where it stands: a long barrel on a low turning mount, its shield before it.
static func gun(w, n: Node3D, at: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	n.add_child(g)
	g.position = at
	g.rotation.y = yaw
	var mount: MeshInstance3D = w.cyl(Vector3.ZERO, 0.9, 0.5, w._m.iron, true, 0.75, 12)
	_own(g, mount)
	mount.position = Vector3(0, 0.25, 0)
	_slab(w, g, Vector3(0, 0.95, 0.1), Vector3(1.0, 0.8, 1.4), w._m.rust, false)
	var barrel: MeshInstance3D = w.cyl(Vector3.ZERO, 0.13, 3.6, w._m.iron, false, 0.1, 10)
	_own(g, barrel)
	barrel.position = Vector3(0, 1.15, -1.9)
	barrel.rotation.x = PI * 0.5 - 0.12
	_slab(w, g, Vector3(0, 1.1, -0.7), Vector3(1.8, 1.0, 0.1), w._m.rust, false)


static func gun_trench(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	# The trench: a dark cut in the dune, a wall of sandbags along its sea side, guns behind it
	for k in 3:
		var x := -6.0 + k * 6.0
		var g := ground(w, n, Vector3(x, 0, 0))
		_slab(w, n, g + Vector3(0, 0.02, 0), Vector3(6.2, 0.06, 2.2), w._m.soil, false)
	_sandbags(w, n, Vector3(0, 0, 12.0), 13.0, -PI * 0.5 - 0.65, -PI * 0.5 + 0.65, rr)
	for x in [-5.0, 5.0]:
		var g := ground(w, n, Vector3(x, 0, -0.4))
		gun(w, n, g, PI + rr.randf_range(-0.2, 0.2))
		for j in 4:
			var shell: MeshInstance3D = w.cyl(Vector3.ZERO, 0.08, 0.5, w._m.rust, false, -1.0, 8)
			_own(n, shell)
			shell.position = ground(w, n, Vector3(x + 1.6 + rr.randf_range(-0.4, 0.4), 0, 1.4 + rr.randf_range(-0.4, 0.4))) + Vector3(0, 0.08, 0)
			shell.rotation = Vector3(PI * 0.5, rr.randf() * TAU, 0)
	kp(n, "pirate", "crate", ground(w, n, Vector3(0, 0, 1.6)), rr.randf() * TAU, 1.2, true)
	_slab(w, n, ground(w, n, Vector3(1.2, 0, 1.4)) + Vector3(0, 1.1, 0), Vector3(0.15, 2.2, 0.15), w._m.wood, false)
	scatter(w, n, "dunes", rr, 3, 8.0, 12.0)
# ------------------------------------------------------------------ the Pale Steppe's own places

static var _grass: StandardMaterial3D
static var _felt: StandardMaterial3D
static var _bronze: StandardMaterial3D
static var _leafy: StandardMaterial3D
static var _ribbons: Array = []

static func steppe_turf(w) -> StandardMaterial3D:
	if _grass == null:
		_grass = w.mat(Color(0.47, 0.47, 0.36), 1.0, 0.45, 0.4)
	return _grass


static func felt(w) -> StandardMaterial3D:
	if _felt == null:
		_felt = w.mat(Color(0.76, 0.72, 0.62), 1.0, 0.3, 0.8)
	return _felt


static func bronze(w) -> StandardMaterial3D:
	if _bronze == null:
		_bronze = w.mat(Color(0.55, 0.4, 0.2), 0.45, 0.2, 0.5, 0.75)
	return _bronze


static func ribbon(w, i: int) -> StandardMaterial3D:
	if _ribbons.is_empty():
		for col in [Color(0.25, 0.4, 0.72), Color(0.9, 0.88, 0.82), Color(0.66, 0.2, 0.16), Color(0.85, 0.7, 0.3)]:
			_ribbons.append(w.mat(col, 1.0, 0.2, 1.0))
	return _ribbons[i % _ribbons.size()]


## A horse's skull, code-drawn: the long face, the brain-pan, the eye holes.
static func horse_skull(w, at: Vector3, yaw: float, pitch := 0.0) -> Node3D:
	var sk := Node3D.new()
	sk.position = at
	sk.rotation = Vector3(pitch, yaw, 0)
	var bone: Material = w._m.bone
	var pan := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 10
	sph.rings = 6
	pan.mesh = sph
	pan.material_override = bone
	pan.scale = Vector3(0.24, 0.2, 0.28)
	pan.position = Vector3(0, 0.1, 0.12)
	sk.add_child(pan)
	var face := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.055
	cm.bottom_radius = 0.1
	cm.height = 0.48
	cm.radial_segments = 8
	face.mesh = cm
	face.material_override = bone
	face.rotation.x = -PI * 0.5   # the narrow end forward (-z)
	face.position = Vector3(0, 0.06, -0.26)
	sk.add_child(face)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.045
		em.height = 0.09
		eye.mesh = em
		eye.material_override = w._m.cold
		eye.position = Vector3(side * 0.1, 0.14, 0.0)
		sk.add_child(eye)
	return sk


## A stake with a horse's skull on it.
static func skull_stake(w, n: Node3D, at: Vector3, yaw: float, h := 2.0) -> void:
	var st: MeshInstance3D = w.cyl(Vector3.ZERO, 0.08, h, w._m.darkwood, false, 0.06, 6)
	_own(n, st)
	st.position = at + Vector3(0, h * 0.5 - 0.2, 0)
	n.add_child(horse_skull(w, at + Vector3(0, h - 0.18, 0), yaw, 0.35))


static func kurgan(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var wood: Material = w._m.darkwood
	# The mound: round and low, grassed over, the timber room under its middle
	var mound := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 10.5
	sm.height = 15.0
	sm.radial_segments = 24
	sm.rings = 12
	mound.mesh = sm
	mound.material_override = steppe_turf(w)
	n.add_child(mound)
	mound.position = ground(w, n, Vector3(0, 0, -7.5)) + Vector3(0, -2.2, 0)
	# The passage (3.2 wide, from the door at z 2.6 to the room) and the room (6 by 7.5), all of timber
	var body := StaticBody3D.new()
	body.collision_layer = 1
	n.add_child(body)
	var parts: Array = [
		# [centre, size]: the passage's walls and roof, the room's walls and roof, the door's posts and lintel
		[Vector3(-1.85, 1.5, -1.1), Vector3(0.45, 3.0, 7.4)], [Vector3(1.85, 1.5, -1.1), Vector3(0.45, 3.0, 7.4)],
		[Vector3(0, 3.15, -1.1), Vector3(4.4, 0.4, 7.4)],
		[Vector3(-3.25, 1.7, -8.55), Vector3(0.45, 3.4, 7.5)], [Vector3(3.25, 1.7, -8.55), Vector3(0.45, 3.4, 7.5)],
		[Vector3(0, 1.7, -12.5), Vector3(6.95, 3.4, 0.45)], [Vector3(0, 3.55, -8.55), Vector3(7.4, 0.4, 8.4)],
		[Vector3(-2.55, 1.7, -4.8), Vector3(1.4, 3.4, 0.45)], [Vector3(2.55, 1.7, -4.8), Vector3(1.4, 3.4, 0.45)],
		[Vector3(-1.95, 1.7, 2.6), Vector3(0.45, 3.4, 0.45)], [Vector3(1.95, 1.7, 2.6), Vector3(0.45, 3.4, 0.45)],
		[Vector3(0, 3.5, 2.6), Vector3(4.6, 0.45, 0.55)],
	]
	for part in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[1]
		mi.mesh = bm
		mi.material_override = wood
		n.add_child(mi)
		var c: Vector3 = part[0]
		var at := ground(w, n, Vector3(c.x, 0, c.z)) + Vector3(0, c.y, 0)
		mi.position = at
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = part[1]
		cs.shape = bs
		cs.position = at
		body.add_child(cs)
	# Log ends showing along the walls, so they read as timber laid flat
	for side in [-1.0, 1.0]:
		for k in 4:
			var lg: MeshInstance3D = w.cyl(Vector3.ZERO, 0.17, 7.3, w._m.wood, false, -1.0, 6)
			_own(n, lg)
			lg.rotation.x = PI * 0.5
			lg.position = ground(w, n, Vector3(side * 1.6, 0, -1.1)) + Vector3(0, 0.35 + k * 0.7, 0)
	# A floor of boards down the passage and in the room
	for z in range(2, -13, -2):
		var fl := MeshInstance3D.new()
		var fbm := BoxMesh.new()
		fbm.size = Vector3(6.2 if z < -4 else 3.3, 0.2, 2.05)
		fl.mesh = fbm
		fl.material_override = w._m.wood
		n.add_child(fl)
		fl.position = ground(w, n, Vector3(0, 0, float(z))) + Vector3(0, 0.02, 0)
	# The door's stone slab, rolled aside and leant on the mound
	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(2.3, 2.9, 0.35)
	door.mesh = dm
	door.material_override = w._m.stone
	n.add_child(door)
	door.position = ground(w, n, Vector3(-3.6, 0, 3.0)) + Vector3(0, 1.2, 0)
	door.rotation = Vector3(0.18, 0.4, 0.08)
	# Horse skulls on the lintel and on stakes round the mound, a stone rider on top
	for x in [-1.0, 0.0, 1.0]:
		n.add_child(horse_skull(w, ground(w, n, Vector3(x, 0, 2.95)) + Vector3(0, 3.6, 0), PI, -0.5))
	for k in 9:
		var a := PI * 0.5 + TAU * (k + 0.5) / 10.0   # round the mound, the gap at the door
		var off := Vector3(cos(a) * 13.0, 0, -7.5 + sin(a) * 13.0)
		skull_stake(w, n, ground(w, n, off), atan2(-off.x, -(off.z + 7.5)) + rr.randf_range(-0.3, 0.3), rr.randf_range(1.8, 2.3))
	var rider := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.7, 1.8, 0.45)
	rider.mesh = rm
	rider.material_override = w._m.stone
	n.add_child(rider)
	rider.position = ground(w, n, Vector3(0, 0, -7.5)) + Vector3(0, 5.9, 0)
	rider.rotation = Vector3(0.05, rr.randf() * TAU, 0.04)
	# The room: horse skulls along the walls, the riders' gear, a bier with the bones on it, lamplight
	for side in [-1.0, 1.0]:
		for k in 3:
			n.add_child(horse_skull(w, ground(w, n, Vector3(side * 2.75, 0, -6.4 - k * 2.2)) + Vector3(0, 0.05, 0), side * PI * 0.5 + rr.randf_range(-0.3, 0.3)))
	var bier: MeshInstance3D = w.box(Vector3.ZERO, Vector3(1.1, 0.5, 2.3), wood, false)
	_own(n, bier)
	bier.position = ground(w, n, Vector3(2.0, 0, -9.6)) + Vector3(0, 0.25, 0)
	_bones_at(w, n, ground(w, n, Vector3(2.0, 0, -9.6)) + Vector3(0, 0.45, 0), rr)
	var saddle: Node3D = (load("res://assets/models/mounts/saddle.glb") as PackedScene).instantiate()
	n.add_child(saddle)
	saddle.position = ground(w, n, Vector3(-2.1, 0, -9.4)) + Vector3(0, 0.55, 0)
	saddle.rotation.y = PI * 0.5
	saddle.scale = Vector3.ONE * 0.8
	var stand: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.5, 0.55, 1.0), wood, false)
	_own(n, stand)
	stand.position = ground(w, n, Vector3(-2.1, 0, -9.4)) + Vector3(0, 0.27, 0)
	# A bridle's bronze bits and rings on the floor, and a horn laid by the chest
	for k in 4:
		var ring: MeshInstance3D = w.cyl(Vector3.ZERO, 0.09, 0.03, bronze(w), false, -1.0, 10)
		_own(n, ring)
		ring.position = ground(w, n, Vector3(-1.6 + k * 0.22, 0, -11.6)) + Vector3(0, 0.14, 0)
	var horn: MeshInstance3D = w.cyl(Vector3.ZERO, 0.09, 0.9, w._m.bone, false, 0.02, 8)
	_own(n, horn)
	horn.position = ground(w, n, Vector3(1.2, 0, -11.4)) + Vector3(0, 0.2, 0)
	horn.rotation = Vector3(0, 0.6, PI * 0.42)
	kp(n, "food", "bag", ground(w, n, Vector3(-2.4, 0, -11.6)), rr.randf() * TAU, 1.6)
	for z in [-1.5, -9.0]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.58, 0.28)
		l.light_energy = 0.9 if z < -5.0 else 0.45
		l.omni_range = 6.5
		n.add_child(l)
		l.position = ground(w, n, Vector3(0, 0, z)) + Vector3(0, 2.2, 0)
	kp(n, "grave", "lantern-candle", ground(w, n, Vector3(-2.6, 0, -6.0)), 0.0, 2.0)
	kp(n, "grave", "lantern-candle", ground(w, n, Vector3(1.2, 0, -1.5)), 0.0, 1.8)


static func sing_ring(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	n.add_child(body)
	for k in 9:
		var a := TAU * k / 9.0 + rr.randf_range(-0.08, 0.08)
		var size := Vector3(rr.randf_range(0.8, 1.1), rr.randf_range(2.6, 3.8), rr.randf_range(0.5, 0.7))
		var at := ground(w, n, Vector3(cos(a), 0, sin(a)) * 6.4)
		var st := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		st.mesh = bm
		st.material_override = w._m.stone
		n.add_child(st)
		st.position = at + Vector3(0, size.y * 0.5 - 0.4, 0)
		st.rotation = Vector3(0, -a + PI * 0.5, rr.randf_range(-0.07, 0.07))
		st.rotate_object_local(Vector3.RIGHT, -0.06)   # each leaning out a little
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.transform = st.transform
		body.add_child(cs)
		# The hole the wind sings through
		var hole: MeshInstance3D = w.cyl(Vector3.ZERO, 0.13, size.z + 0.04, w._m.cold, false, -1.0, 8)
		_own(st, hole)
		hole.position = Vector3(0, size.y * 0.25, 0)
		hole.rotation.x = PI * 0.5
	# A flat stone in the middle, with what was left on it
	var mid: MeshInstance3D = w.cyl(Vector3.ZERO, 1.2, 0.5, w._m.darkstone, true, 1.0, 10)
	_own(n, mid)
	mid.position = ground(w, n, Vector3.ZERO) + Vector3(0, 0.1, 0)
	var top := ground(w, n, Vector3.ZERO) + Vector3(0, 0.35, 0)
	kp(n, "grave", "candle", top + Vector3(-0.4, 0, 0.2), 0.0, 1.8)
	kp(n, "grave", "detail-bowl", top + Vector3(0.4, 0, -0.1), 0.0, 2.0)
	n.add_child(horse_skull(w, top + Vector3(0, 0.05, -0.5), rr.randf() * TAU))


static func lone_tree(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	var bark: Material = w._m.darkwood
	if _leafy == null:
		_leafy = w.mat(Color(0.4, 0.45, 0.3), 1.0, 0.4, 0.6)
	var trunk: MeshInstance3D = w.cyl(Vector3.ZERO, 0.6, 5.5, bark, true, 0.38, 9)
	_own(n, trunk)
	trunk.position = base + Vector3(0, 2.6, 0)
	var tips: Array = []
	for k in 6:
		var a := TAU * k / 6 + rr.randf_range(-0.3, 0.3)
		var ln := rr.randf_range(2.6, 3.8)
		var holder := Node3D.new()
		n.add_child(holder)
		holder.position = base + Vector3(0, rr.randf_range(3.6, 4.8), 0)
		holder.rotation = Vector3(0, -a, 0)
		var br: MeshInstance3D = w.cyl(Vector3.ZERO, 0.2, ln, bark, false, 0.08, 6)
		_own(holder, br)
		br.position = Vector3(ln * 0.4, ln * 0.3, 0)
		br.rotation.z = -0.95
		var tip: Vector3 = holder.position + Vector3(cos(a), 0, sin(a)) * ln * 0.8 + Vector3(0, ln * 0.6, 0)
		tips.append(tip)
		# Rags tied on, hanging from the branch
		for j in 2:
			var t := 0.4 + j * 0.25
			var rag: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.1, rr.randf_range(0.5, 0.9), 0.03), ribbon(w, k * 2 + j), false)
			_own(n, rag)
			rag.position = holder.position + Vector3(cos(a), 0, sin(a)) * ln * t + Vector3(0, ln * 0.6 * t - 0.4, 0)
			rag.rotation.y = rr.randf() * TAU
	# The crown: broad and low, as the wind has it
	for tip in tips:
		var leaf: MeshInstance3D = w.sphere(Vector3.ZERO, rr.randf_range(1.8, 2.5), _leafy, false, 0.55)
		_own(n, leaf)
		leaf.position = tip + Vector3(0, 0.3, 0)
	var crown: MeshInstance3D = w.sphere(Vector3.ZERO, 3.0, _leafy, false, 0.5)
	_own(n, crown)
	crown.position = base + Vector3(0, 6.6, 0)
	# At its foot: a cairn, bowls of milk long dried, a horse's skull, coins pressed into the bark
	for k in 7:
		var a := TAU * k / 7
		kp(n, "scan", "namaqualand_boulder_05", ground(w, n, Vector3(1.6 + cos(a) * 0.5, 0, 1.4 + sin(a) * 0.5)), rr.randf() * TAU, rr.randf_range(0.25, 0.4))
	kp(n, "scan", "namaqualand_boulder_02", ground(w, n, Vector3(1.6, 0, 1.4)) + Vector3(0, 0.15, 0), rr.randf() * TAU, 0.35)
	kp(n, "grave", "detail-bowl", ground(w, n, Vector3(-1.0, 0, 0.9)), 0.0, 2.2)
	kp(n, "grave", "detail-bowl", ground(w, n, Vector3(-0.6, 0, 1.3)), 0.0, 2.0)
	kp(n, "grave", "candle", ground(w, n, Vector3(-1.3, 0, 0.4)), 0.0, 1.8)
	n.add_child(horse_skull(w, ground(w, n, Vector3(0.9, 0, -1.0)) + Vector3(0, 0.08, 0), rr.randf() * TAU))
	for k in 5:
		var coin: MeshInstance3D = w.cyl(Vector3.ZERO, 0.05, 0.02, bronze(w), false, -1.0, 8)
		_own(n, coin)
		var a := rr.randf_range(-0.8, 0.8)
		coin.position = base + Vector3(sin(a) * 0.56, rr.randf_range(1.0, 1.8), cos(a) * 0.56)
		coin.rotation = Vector3(PI * 0.5, a, 0)


## Stepping stones across the river: they run out along -z (the level turns the ford to face the water),
## each set so its top stands just above the water, until the far bank.
static func ford(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var water: float = WIsles.SEA_Y - n.position.y
	# The stones begin a step before the water's edge
	var z := -1.2
	while z > -20.0 and ground(w, n, Vector3(0, 0, z - 1.4)).y > water + 0.25:
		z -= 1.0
	var dry_after := 0
	for k in 34:
		var off := Vector3(rr.randf_range(-0.35, 0.35), 0, z)
		var g := ground(w, n, off)
		if g.y > water + 0.5 and k > 2:
			dry_after += 1
			if dry_after > 1:
				break
		var top := maxf(g.y + 0.22, water + 0.2)
		var hgt := top - g.y + 0.3
		var st: MeshInstance3D = w.cyl(Vector3.ZERO, rr.randf_range(0.5, 0.62), hgt, w._m.stone, true, rr.randf_range(0.4, 0.5), 8)
		_own(n, st)
		st.position = Vector3(off.x, g.y - 0.3 + hgt * 0.5, off.z)
		st.rotation.y = rr.randf() * TAU
		z -= rr.randf_range(1.25, 1.45)
	# A post on the near bank with a skull on it, a rope to a second, and a cairn to find it by
	skull_stake(w, n, ground(w, n, Vector3(-1.4, 0, 0.2)), 0.0, 2.4)
	var post: MeshInstance3D = w.cyl(Vector3.ZERO, 0.1, 2.0, w._m.darkwood, true, 0.08, 6)
	_own(n, post)
	post.position = ground(w, n, Vector3(1.4, 0, 0.2)) + Vector3(0, 0.8, 0)
	var rope: MeshInstance3D = w.box(Vector3.ZERO, Vector3(2.8, 0.04, 0.04), w._m.thatch, false)
	_own(n, rope)
	rope.position = ground(w, n, Vector3(0, 0, 0.2)) + Vector3(0, 1.55, 0)
	for k in 6:
		var a := TAU * k / 6
		kp(n, "scan", "namaqualand_boulder_05", ground(w, n, Vector3(-2.6 + cos(a) * 0.45, 0, 2.2 + sin(a) * 0.45)), rr.randf() * TAU, rr.randf_range(0.22, 0.35))
	kp(n, "food", "bag", ground(w, n, Vector3(1.8, 0, 2.0)), rr.randf() * TAU, 1.6)


static func bell_post(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	var post: MeshInstance3D = w.cyl(Vector3.ZERO, 0.17, 5.2, w._m.darkwood, true, 0.13, 8)
	_own(n, post)
	post.position = base + Vector3(0, 2.4, 0)
	var bar: MeshInstance3D = w.box(Vector3.ZERO, Vector3(2.6, 0.16, 0.16), w._m.darkwood, false)
	_own(n, bar)
	bar.position = base + Vector3(0, 4.55, 0)
	for x in [-1.0, 1.0]:
		var big: bool = x > 0.0
		var cord: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.03, 0.3, 0.03), w._m.thatch, false)
		_own(n, cord)
		cord.position = base + Vector3(x, 4.35, 0)
		var bell: MeshInstance3D = w.cyl(Vector3.ZERO, 0.3 if big else 0.22, 0.45 if big else 0.34, bronze(w), false, 0.12 if big else 0.09, 12)
		_own(n, bell)
		bell.position = base + Vector3(x, 4.0 if big else 4.05, 0)
		var clap: MeshInstance3D = w.sphere(Vector3.ZERO, 0.06, w._m.iron)
		_own(n, clap)
		clap.position = bell.position + Vector3(0, -0.26, 0)
		# Horse-hair tassels beside it
		for j in 3:
			var hair: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.05, 0.7, 0.05), w._m.cold if j % 2 == 0 else ribbon(w, 1), false)
			_own(n, hair)
			hair.position = base + Vector3(x * (0.55 + j * 0.15), 4.15, 0.02)
	# Ribbons wound round the post, and a cairn at its foot
	for k in 4:
		var rb: MeshInstance3D = w.cyl(Vector3.ZERO, 0.19, 0.12, ribbon(w, k), false, -1.0, 8)
		_own(n, rb)
		rb.position = base + Vector3(0, 1.4 + k * 0.35, 0)
	for k in 7:
		var a := TAU * k / 7
		kp(n, "scan", "namaqualand_boulder_05", ground(w, n, Vector3(cos(a) * 0.7, 0, sin(a) * 0.7)), rr.randf() * TAU, rr.randf_range(0.25, 0.4))
	n.add_child(horse_skull(w, ground(w, n, Vector3(0.6, 0, 0.9)) + Vector3(0, 0.08, 0), rr.randf() * TAU))
	scatter(w, n, "ash", rr, 2, 8.0, 12.0)


## A herder's round felt tent, its door toward the fire.
static func tent(w, n: Node3D, at: Vector3, yaw: float, rr: RandomNumberGenerator) -> void:
	var t := Node3D.new()
	n.add_child(t)
	t.position = at
	t.rotation.y = yaw
	var wall: MeshInstance3D = w.cyl(Vector3.ZERO, 2.3, 1.8, felt(w), true, -1.0, 16)
	_own(t, wall)
	wall.position = Vector3(0, 0.8, 0)
	var roof: MeshInstance3D = w.cyl(Vector3.ZERO, 2.5, 1.2, felt(w), false, 0.35, 16)
	_own(t, roof)
	roof.position = Vector3(0, 2.3, 0)
	var crown: MeshInstance3D = w.cyl(Vector3.ZERO, 0.4, 0.18, w._m.darkwood, false, -1.0, 10)
	_own(t, crown)
	crown.position = Vector3(0, 2.95, 0)
	var band: MeshInstance3D = w.cyl(Vector3.ZERO, 2.33, 0.2, ribbon(w, rr.randi() % 4), false, -1.0, 16)
	_own(t, band)
	band.position = Vector3(0, 1.4, 0)
	var door: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.95, 1.45, 0.12), ribbon(w, 2), false)
	_own(t, door)
	door.position = Vector3(0, 0.72, 2.3)   # +z: toward the fire


# ------------------------------------------------------------------ the Sunward Reach's own places

static var _sandstone: StandardMaterial3D
static var _sandstone_dark: StandardMaterial3D
static var _sand: StandardMaterial3D
static var _sunglass: StandardMaterial3D

static func sandstone(w) -> StandardMaterial3D:
	if _sandstone == null:
		_sandstone = w.mat(Color(0.66, 0.42, 0.29), 0.95, 0.4, 0.3)
	return _sandstone


static func sandstone_dark(w) -> StandardMaterial3D:
	if _sandstone_dark == null:
		_sandstone_dark = w.mat(Color(0.42, 0.26, 0.18), 0.95, 0.4, 0.3)
	return _sandstone_dark


static func sand(w) -> StandardMaterial3D:
	if _sand == null:
		_sand = w.mat(Color(0.74, 0.47, 0.3), 1.0, 0.25, 0.5)
	return _sand


static func sunglass() -> StandardMaterial3D:
	if _sunglass == null:
		_sunglass = StandardMaterial3D.new()
		_sunglass.albedo_color = Color(1.0, 0.74, 0.32, 0.85)
		_sunglass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sunglass.roughness = 0.05
		_sunglass.metallic = 0.3
		_sunglass.emission_enabled = true
		_sunglass.emission = Color(1.0, 0.62, 0.2)
		_sunglass.emission_energy_multiplier = 1.4
	return _sunglass


## A box of the level's, made a child of n at a local spot (solid if asked).
static func _block(w, n: Node3D, at: Vector3, size: Vector3, m: Material, solid := true, rot := Vector3.ZERO) -> MeshInstance3D:
	var b: MeshInstance3D = w.box(Vector3.ZERO, size, m, solid)
	_own(n, b)
	b.position = at
	b.rotation = rot
	return b


## A low drift of sand, heaped where the wind left it.
static func _drift(w, n: Node3D, at: Vector3, r: float, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 14
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = sand(w)
	n.add_child(mi)
	mi.position = at
	mi.scale = Vector3(r, r * 0.32, r * 0.7)
	mi.rotation.y = yaw
	mi.visibility_range_end = NEAR


## A flight of steps from a low end to a high one along z, at x xc and wd wide: stone blocks to look at, and a
## smooth slope under them to walk (a pilgrim does not climb steps, only slopes).
static func _stair(w, n: Node3D, xc: float, wd: float, z_lo: float, y_lo: float, z_hi: float, y_hi: float, foot: float, m: Material, sh := {}) -> void:
	var rise := y_hi - y_lo
	var run := absf(z_hi - z_lo)
	var sgn := signf(z_hi - z_lo)
	var steps := maxi(2, ceili(rise / 0.26))
	for i in steps:
		var top := y_lo + rise * (i + 1) / steps
		var z0 := z_lo + sgn * run * i / steps
		var z1 := z_lo + sgn * run * (i + 1) / steps
		var hgt := top - foot
		if sh.is_empty():
			_block(w, n, Vector3(xc, foot + hgt * 0.5, (z0 + z1) * 0.5), Vector3(wd, hgt, run / steps + 0.02), m, false)
		else:
			# (drawn into a shell: the steps in its own stone)
			sh.m.col = (sh.col as Color).darkened(0.04 * (i % 2))
			WCityWall.sbox(sh.m, Transform3D(Basis(), Vector3(xc, foot + hgt * 0.5, (z0 + z1) * 0.5)), Vector3(wd, hgt, run / steps + 0.02), float(i) * 0.37, 0.15, "wall")
			sh.m.col = sh.col
	var body := StaticBody3D.new()
	body.collision_layer = 1
	n.add_child(body)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	var th := atan2(rise, run)
	# Run on a little past the low end, into the ground, so there is no lip to stub a toe on
	var z_lo2 := z_lo - sgn * 0.5
	var y_lo2 := y_lo - 0.5 * rise / run
	var run2 := run + 0.5
	var rise2 := y_hi - y_lo2
	bs.size = Vector3(wd, 0.2, sqrt(run2 * run2 + rise2 * rise2))
	cs.shape = bs
	var tilt := th if sgn < 0.0 else -th   # its high end toward z_hi
	cs.rotation.x = tilt
	var normal := Vector3(0, cos(tilt), sin(tilt))
	cs.position = Vector3(xc, (y_lo2 + y_hi) * 0.5, (z_lo2 + z_hi) * 0.5) - normal * 0.1
	body.add_child(cs)


## A dry cistern: a stone tank for water, built up out of the sand. Steps climb its front and go down inside to
## the dry floor; a wall with a doorway closes off the store at the back, roofed, where the chest is.
## Inside: x -4.5..4.5, z -7..5; the store z -7..-3.5. Its floor and top are set on n for the level.
static func cistern(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var stone := sandstone(w)
	var bot := INF
	var gmax := -INF
	for x in [-4.5, 0.0, 4.5]:
		for z in [-7.0, -3.0, 1.0, 5.0]:
			bot = minf(bot, ground(w, n, Vector3(x, 0, z)).y)
	for x in [-5.3, 0.0, 5.3]:
		for z in [-7.8, -1.0, 5.8]:
			gmax = maxf(gmax, ground(w, n, Vector3(x, 0, z)).y)
	var top := maxf(bot + 4.0, gmax + 1.6)
	var low := bot - 1.5
	var hh := top - low
	var mid := (top + low) * 0.5
	n.set_meta("floor_y", n.position.y + bot)
	n.set_meta("top_y", n.position.y + top)
	# The tank's walls, the store's wall with its doorway, and the store's roof
	_block(w, n, Vector3(-4.9, mid, -1.0), Vector3(0.8, hh, 13.6), stone)
	_block(w, n, Vector3(4.9, mid, -1.0), Vector3(0.8, hh, 13.6), stone)
	_block(w, n, Vector3(0, mid, -7.4), Vector3(10.6, hh, 0.8), stone)
	_block(w, n, Vector3(0, mid, 5.4), Vector3(10.6, hh, 0.8), stone)
	_block(w, n, Vector3(-2.8, mid, -3.5), Vector3(3.4, hh, 0.6), stone)
	_block(w, n, Vector3(2.8, mid, -3.5), Vector3(3.4, hh, 0.6), stone)
	_block(w, n, Vector3(0, (bot + 2.6 + top) * 0.5, -3.5), Vector3(2.2, top - bot - 2.6, 0.6), stone)
	_block(w, n, Vector3(0, top + 0.25, -5.5), Vector3(10.6, 0.5, 4.6), sandstone_dark(w))
	# A coping along the rim, and the line where the water stood
	for side in [-1.0, 1.0]:
		_block(w, n, Vector3(side * 4.9, top + 0.1, 1.0), Vector3(1.0, 0.2, 9.6), sandstone_dark(w), false)
		_block(w, n, Vector3(side * 4.47, bot + (top - bot) * 0.62, -1.0), Vector3(0.08, 0.35, 12.0), sandstone_dark(w), false)
	_block(w, n, Vector3(0, bot + (top - bot) * 0.62, -6.97), Vector3(9.0, 0.35, 0.08), sandstone_dark(w), false)
	# The dry floor, flagged
	_block(w, n, Vector3(0, bot - 0.08, -1.0), Vector3(9.0, 0.2, 12.0), sandstone_dark(w), false)
	# Steps up the front from the sand, and down inside along the left wall to the bot
	var inner := minf((top - bot) * 1.6, 8.0)
	_stair(w, n, -3.5, 2.0, 5.0 - inner, bot, 5.0, top, bot - 0.3, stone)
	var g_foot := ground(w, n, Vector3(-3.5, 0, 5.8 + (top - bot) * 1.6)).y
	var outer := clampf((top - g_foot) * 1.6, 3.0, 12.0)
	g_foot = ground(w, n, Vector3(-3.5, 0, 5.8 + outer)).y
	_stair(w, n, -3.5, 2.0, 5.8 + outer, g_foot, 5.8, top, minf(g_foot, bot) - 0.6, stone)
	# A beam across the top with a rope and a bucket, still hanging over nothing
	var beam: MeshInstance3D = w.cyl(Vector3.ZERO, 0.14, 10.6, w._m.darkwood, false, -1.0, 8)
	_own(n, beam)
	beam.position = Vector3(0, top + 0.35, 2.0)
	beam.rotation.z = PI * 0.5
	_block(w, n, Vector3(1.0, top - 0.9, 2.0), Vector3(0.04, 2.5, 0.04), w._m.cloth, false)
	kp(n, "scan", "wooden_bucket_01", Vector3(1.0, top - 2.45, 2.0), rr.randf() * TAU, 1.3)
	# The store's door stone, pulled aside and leant on the wall
	_block(w, n, Vector3(2.0, bot + 1.2, -3.0), Vector3(1.9, 2.5, 0.3), sandstone_dark(w), false, Vector3(-0.18, 0.1, 0))
	# Sand blown in, and drifted against the walls outside
	_drift(w, n, Vector3(3.0, bot, 4.0), 1.6, 0.2)
	_drift(w, n, Vector3(3.6, bot, -1.5), 1.2, 1.4)
	for k in 5:
		var a := TAU * k / 5.0 + rr.randf_range(-0.3, 0.3)
		var off := Vector3(cos(a) * 6.2, 0, sin(a) * 8.2 - 1.0)
		if off.z > 5.0 and off.x < -1.5:
			continue   # not over the steps
		_drift(w, n, ground(w, n, off), rr.randf_range(1.8, 2.8), a + PI * 0.5)
	# In the store: sunglass shards glowing about the chest, a jar, bones
	for k in 6:
		var sh := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.18, rr.randf_range(0.3, 0.6), 0.18)
		sh.mesh = pm
		sh.material_override = sunglass()
		n.add_child(sh)
		sh.position = Vector3(rr.randf_range(-3.6, 3.6), bot + pm.size.y * 0.4, rr.randf_range(-6.6, -4.4))
		sh.rotation = Vector3(rr.randf_range(-0.4, 0.4), rr.randf() * TAU, rr.randf_range(-0.4, 0.4))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.3)
	l.light_energy = 0.9
	l.omni_range = 6.5
	n.add_child(l)
	l.position = Vector3(0, bot + 2.0, -5.4)
	kp(n, "grave", "urn-round", Vector3(-3.4, bot, -6.2), rr.randf() * TAU, 2.2)
	_bones_at(w, n, Vector3(-1.8, bot, -5.0), rr)
	_bones_at(w, n, Vector3(1.5, bot, 2.5), rr)


## A lookout rock: a block of red rock with steps cut up its front, and on top a shade, a cairn and a mirror
## of sunglass for signals. The top is set on n for the level.
static func lookout(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var gmin := INF
	var gmax := -INF
	for x in [-3.5, 0.0, 3.5]:
		for z in [-3.5, 0.0, 3.5]:
			var g := ground(w, n, Vector3(x, 0, z)).y
			gmin = minf(gmin, g)
			gmax = maxf(gmax, g)
	var top := gmax + 5.0
	n.set_meta("top_y", n.position.y + top)
	var rock := sandstone(w)
	_block(w, n, Vector3(0, (top - 0.5 + gmin - 1.5) * 0.5, 0), Vector3(7.0, top - 0.5 - gmin + 1.5, 7.0), rock)
	_block(w, n, Vector3(0, top - 0.25, 0), Vector3(7.6, 0.5, 7.6), sandstone_dark(w), true, Vector3(0, 0.03, 0))
	_block(w, n, Vector3(0.3, gmin + (top - gmin) * 0.45, -0.2), Vector3(7.5, 0.6, 7.3), sandstone_dark(w), false, Vector3(0, 0.12, 0))
	# Fallen rock about its foot
	for k in 7:
		var a := TAU * k / 7.0 + rr.randf_range(-0.2, 0.2)
		var off := Vector3(cos(a), 0, sin(a)) * rr.randf_range(4.6, 6.0)
		if off.z > 3.0 and absf(off.x + 1.8) < 2.0:
			continue   # not on the steps
		kp(n, "scan", "namaqualand_boulder_05" if k % 2 == 0 else "namaqualand_boulder_02", ground(w, n, off), rr.randf() * TAU, rr.randf_range(0.9, 1.6), k % 2 == 0)
	# Steps up the front
	var g_foot := ground(w, n, Vector3(-1.8, 0, 3.8 + 8.0)).y
	var run := clampf((top - g_foot) * 1.6, 3.0, 14.0)
	g_foot = ground(w, n, Vector3(-1.8, 0, 3.8 + run)).y
	_stair(w, n, -1.8, 1.8, 3.8 + run, g_foot, 3.8, top, minf(g_foot, gmin) - 0.6, rock)
	# On top: a shade of cloth on four poles over the watcher's bedroll, a cairn, and the signal mirror
	for c in [Vector2(-0.3, -2.9), Vector2(2.7, -2.9), Vector2(-0.3, 0.1), Vector2(2.7, 0.1)]:
		var post: MeshInstance3D = w.cyl(Vector3.ZERO, 0.07, 2.3, w._m.darkwood, false, -1.0, 6)
		_own(n, post)
		post.position = Vector3(c.x, top + 1.15, c.y)
	_block(w, n, Vector3(1.2, top + 2.3, -1.4), Vector3(3.4, 0.06, 3.4), w._m.cloth, false, Vector3(0.08, 0, 0.05))
	_block(w, n, Vector3(2.0, top + 0.06, 0.2), Vector3(0.8, 0.12, 2.0), w._m.cloth, false)
	for k in 4:
		kp(n, "scan", "namaqualand_boulder_05", Vector3(-2.4 + rr.randf_range(-0.2, 0.2), top + k * 0.28, 2.2 + rr.randf_range(-0.2, 0.2)), rr.randf() * TAU, 0.35 - k * 0.06)
	var mp: MeshInstance3D = w.cyl(Vector3.ZERO, 0.08, 2.6, w._m.darkwood, false, -1.0, 6)
	_own(n, mp)
	mp.position = Vector3(-2.6, top + 1.3, -2.6)
	var mirror: MeshInstance3D = w.cyl(Vector3.ZERO, 0.55, 0.06, sunglass(), false, -1.0, 16)
	_own(n, mirror)
	mirror.position = Vector3(-2.6, top + 2.55, -2.6)
	mirror.rotation = Vector3(PI * 0.5 - 0.3, rr.randf() * TAU, 0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.35)
	l.light_energy = 0.8
	l.omni_range = 4.0
	n.add_child(l)
	l.position = Vector3(-2.6, top + 2.6, -2.6)
	scatter(w, n, "dunes", rr, 2, 7.5, 11.0)


## Sun-dial stones: a tall stone leaning north, its shadow walking round a ring of twelve hour stones.
static func sundial(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	kp(n, "grave", "pillar-obelisk", base + Vector3(0, -0.3, 0), 0.0, 5.0, true, Vector3(-0.22, 0, 0))
	for k in 12:
		var a := TAU * k / 12.0
		var off := Vector3(cos(a), 0, sin(a)) * 6.0
		if k % 3 == 0:
			kp(n, "grave", "pillar-obelisk", ground(w, n, off) + Vector3(0, -0.15, 0), a, 1.7, true)
		elif k != 7:   # the dusk stone is broken
			kp(n, "scan", "namaqualand_boulder_05", ground(w, n, off), rr.randf() * TAU, rr.randf_range(0.45, 0.6), false)
		else:
			kp(n, "grave", "gravestone-debris", ground(w, n, off), rr.randf() * TAU, 2.0)
	# The noon line cut into the ground: dark stones laid from its foot to the noon stone
	for k in 5:
		var off := Vector3(0, 0, -1.2 - k * 1.0)
		_block(w, n, ground(w, n, off) + Vector3(0, 0.02, 0), Vector3(0.35, 0.1, 0.9), sandstone_dark(w), false)
	# A path of flat stones round the ring
	for k in 24:
		var a := TAU * (k + 0.5) / 24.0
		var off := Vector3(cos(a), 0, sin(a)) * 4.6
		_block(w, n, ground(w, n, off) + Vector3(0, 0.03, 0), Vector3(0.9, 0.1, 0.7), sandstone(w), false, Vector3(0, -a, 0))
	kp(n, "grave", "candle-multiple", base + Vector3(0.9, 0, 1.2), 0.0, 1.8)
	scatter(w, n, "dunes", rr, 3, 8.5, 12.0)


## A bone arch: the ribs of something huge, four pairs standing in the sand over the old road, charms hung
## from them, and its skull half buried at the front.
static func bone_arch(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var bone: Material = w._m.bone
	for i in 4:
		var z := -6.0 + i * 4.0
		var h := rr.randf_range(6.0, 7.4) * (1.0 - absf(i - 1.5) * 0.08)
		for side in [-1.0, 1.0]:
			var foot := ground(w, n, Vector3(side * 4.6, 0, z))
			var prev := foot + Vector3(0, -0.4, 0)
			for s in 6:
				var ph := 1.38 * (s + 1) / 6.0
				var p := Vector3(side * 4.6 * cos(ph), foot.y + h * sin(ph), z)
				var d := p - prev
				var thick := 0.36 - s * 0.04
				var seg: MeshInstance3D = w.cyl(Vector3.ZERO, thick, d.length() + 0.12, bone, s == 0, thick - 0.04, 8)
				_own(n, seg)
				seg.position = (p + prev) * 0.5
				seg.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
				prev = p
				if s == 2 and rr.randf() < 0.7:
					_block(w, n, p + Vector3(-side * 0.25, -0.5, 0), Vector3(0.1, 0.6, 0.05), w._m.cloth, false)
	# The spine along the ground behind, and the skull at the front, half under the sand
	for k in 6:
		var at := ground(w, n, Vector3(0, 0, -8.0 - k * 1.1))
		_block(w, n, at + Vector3(0, 0.15, 0), Vector3(0.9 - k * 0.08, 0.5, 0.7), bone, k == 0, Vector3(0, rr.randf_range(-0.2, 0.2), 0))
	var skull := ground(w, n, Vector3(0.5, 0, 9.0))
	var sk: MeshInstance3D = w.sphere(Vector3.ZERO, 2.0, bone, true, 0.6)
	_own(n, sk)
	sk.position = skull + Vector3(0, 0.3, 0)
	sk.scale = Vector3(1.0, 1.0, 1.5)
	for b in sk.get_children():
		if b is StaticBody3D:
			b.scale = Vector3(1.0, 1.0, 1.0 / 1.5)   # a ball can only be scaled evenly: the skull blocks as a round one
	for side in [-1.0, 1.0]:
		var eye: MeshInstance3D = w.sphere(Vector3.ZERO, 0.4, w._m.cold, false)
		_own(n, eye)
		eye.position = skull + Vector3(side * 0.9, 0.75, -1.8)
	_drift(w, n, skull + Vector3(1.4, 0, 0.6), 2.2, 0.4)
	for k in 4:
		var a := rr.randf() * TAU
		_drift(w, n, ground(w, n, Vector3(cos(a) * 5.5, 0, sin(a) * 7.0)), rr.randf_range(1.2, 2.0), a)
	kp(n, "grave", "lantern-candle", ground(w, n, Vector3(-3.6, 0, 1.0)), 0.0, 2.0)


## A dry well: a ring of stones about a black hole, a crank and rope over it, a trough cracked in three, and
## the bones of what drank there.
static func dry_well(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := ground(w, n, Vector3.ZERO)
	for k in 12:
		var a := TAU * k / 12.0
		var off := Vector3(cos(a), 0, sin(a)) * 1.45
		_block(w, n, ground(w, n, off) + Vector3(0, 0.3, 0), Vector3(0.75, 1.2, 0.4), sandstone(w), true, Vector3(0, -a + PI * 0.5, 0))
	var hole: MeshInstance3D = w.cyl(Vector3.ZERO, 1.2, 0.1, w._m.cold, false, -1.0, 16)
	_own(n, hole)
	hole.position = base + Vector3(0, 0.62, 0)
	for side in [-1.0, 1.0]:
		var post: MeshInstance3D = w.cyl(Vector3.ZERO, 0.1, 2.8, w._m.darkwood, true, -1.0, 6)
		_own(n, post)
		post.position = ground(w, n, Vector3(side * 1.95, 0, 0)) + Vector3(0, 1.3, 0)
	var axle: MeshInstance3D = w.cyl(Vector3.ZERO, 0.12, 4.4, w._m.wood, false, -1.0, 8)
	_own(n, axle)
	axle.position = base + Vector3(0, 2.55, 0)
	axle.rotation.z = PI * 0.5
	_block(w, n, base + Vector3(2.25, 2.3, 0.0), Vector3(0.08, 0.5, 0.08), w._m.darkwood, false)
	_block(w, n, base + Vector3(0.2, 1.9, 0), Vector3(0.04, 1.3, 0.04), w._m.cloth, false)
	kp(n, "scan", "wooden_bucket_01", ground(w, n, Vector3(0.6, 0, 2.2)), rr.randf() * TAU, 1.3, false, Vector3(0, 0, 1.4))
	# The trough, cracked in three
	for k in 3:
		var at := ground(w, n, Vector3(3.6, 0, -1.6 + k * 1.05))
		_block(w, n, at + Vector3(0, 0.22, 0), Vector3(0.8, 0.5, 0.98), sandstone_dark(w), k == 1, Vector3(rr.randf_range(-0.08, 0.08), rr.randf_range(-0.12, 0.12), rr.randf_range(-0.1, 0.1)))
	_bones_at(w, n, ground(w, n, Vector3(-3.0, 0, 2.6)), rr)
	_bones_at(w, n, ground(w, n, Vector3(4.6, 0, 2.4)), rr)
	kp(n, "scan", "dead_quiver_trunk", ground(w, n, Vector3(-4.0, 0, -2.6)), rr.randf() * TAU, 2.2, true)
	for k in 3:
		var a := rr.randf() * TAU
		_drift(w, n, ground(w, n, Vector3(cos(a), 0, sin(a)) * rr.randf_range(3.0, 5.0)), rr.randf_range(1.0, 1.6), a)
	scatter(w, n, "dunes", rr, 3, 6.5, 10.0)


static var _brine: StandardMaterial3D
static var _salt: StandardMaterial3D
static var _iron: StandardMaterial3D


## A salt pan of Cinderwick: a shallow iron pan on stone footings, its brine gone white at the edges where
## the salt comes, a heap of salt raked out beside it and a rake laid across.
static func brine_pan(w, n: Node3D, at: Vector3, yaw: float, rr: RandomNumberGenerator) -> void:
	if _brine == null:
		_brine = w.mat(Color(0.72, 0.76, 0.76), 0.12, 0.25, 0.6)
		_salt = w.mat(Color(0.93, 0.92, 0.88), 1.0, 0.35, 0.5)
		_iron = w.mat(Color(0.2, 0.17, 0.15), 0.6, 0.4, 0.3, 0.5)
	var t := Node3D.new()
	n.add_child(t)
	t.position = at
	t.rotation.y = yaw + rr.randf_range(-0.3, 0.3)
	var pw := rr.randf_range(2.2, 2.8)
	var pd := rr.randf_range(1.4, 1.8)
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_own(t, w.box(Vector3(q.x * (pw * 0.5 - 0.2), 0.12, q.y * (pd * 0.5 - 0.2)), Vector3(0.35, 0.3, 0.35), w._m.stone, false))
	_own(t, w.box(Vector3(0, 0.3, 0), Vector3(pw, 0.06, pd), _iron, true))
	for side in [-1.0, 1.0]:
		_own(t, w.box(Vector3(0, 0.39, side * pd * 0.5), Vector3(pw, 0.14, 0.05), _iron, false))
		_own(t, w.box(Vector3(side * pw * 0.5, 0.39, 0), Vector3(0.05, 0.14, pd), _iron, false))
	_own(t, w.box(Vector3(0, 0.38, 0), Vector3(pw - 0.1, 0.02, pd - 0.1), _brine, false))
	# the crust creeping in from the rim
	for side in [-1.0, 1.0]:
		_own(t, w.box(Vector3(0, 0.395, side * (pd * 0.5 - 0.16)), Vector3(pw - 0.14, 0.012, 0.22), _salt, false))
	var heap: MeshInstance3D = w.cyl(Vector3.ZERO, 0.02, 0.55, _salt, false, -1.0, 10)
	(heap.mesh as CylinderMesh).bottom_radius = 0.6
	_own(t, heap)
	heap.position = Vector3(pw * 0.5 + 0.8, 0.27, rr.randf_range(-0.3, 0.3))
	var rake: MeshInstance3D = w.box(Vector3(0, 0.48, 0), Vector3(0.04, 0.04, 1.8), w._m.darkwood, false)
	_own(t, rake)
	rake.rotation.y = rr.randf_range(0.6, 1.0)


static var _line_mats: Dictionary = {}


## A washing line: two posts, a cord between them, and the day's washing pegged out, in the town's colours.
static func washing(w, n: Node3D, at: Vector3, yaw: float, k: String, rr: RandomNumberGenerator) -> void:
	var t := Node3D.new()
	n.add_child(t)
	t.position = at
	t.rotation.y = yaw
	var span := rr.randf_range(3.0, 4.2)
	for side in [-1.0, 1.0]:
		_own(t, w.box(Vector3(side * span * 0.5, 0.95, 0), Vector3(0.09, 1.9, 0.09), w._m.darkwood, false))
	_own(t, w.box(Vector3(0, 1.82, 0), Vector3(span, 0.015, 0.015), w._m.darkwood, false))
	var cols: Array = [Color(0.8, 0.76, 0.66), Color(0.72, 0.26, 0.18), Color(0.55, 0.5, 0.44), Color(0.85, 0.82, 0.75)] if k == "cinderwick" \
			else [Color(0.8, 0.76, 0.66), Color(0.5, 0.46, 0.4), Color(0.62, 0.58, 0.5)]
	var x := -span * 0.5 + 0.35
	while x < span * 0.5 - 0.4:
		var cw := rr.randf_range(0.3, 0.7)
		var ch := rr.randf_range(0.35, 0.75)
		var c: Color = cols[rr.randi() % cols.size()]
		var key := str(c)
		if not _line_mats.has(key):
			var m: StandardMaterial3D = w.mat(c, 1.0, 0.3, 0.4)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_line_mats[key] = m
		var cloth: MeshInstance3D = w.box(Vector3(x + cw * 0.5, 1.8 - ch * 0.5, 0), Vector3(cw, ch, 0.01), _line_mats[key], false)
		_own(t, cloth)
		cloth.rotation.x = rr.randf_range(-0.12, 0.12)   # the wind in it
		x += cw + rr.randf_range(0.08, 0.3)

