class_name WTrees
## Living trees for the woods and the isles, drawn in code (art bible, sections 3 and 4): four kinds of pine
## and fir, each in a few shapes, their trunks in painted bark and their crowns in sprays of needles. Each tree is
## one mesh standing on its own foot at its true height, drawn in batches. Their trunks are solid.
##
## - scots: the Scots pine, tall and straight, bare to well up its trunk, its bark grey below and warm red-brown
##   above, a flat, broken crown.
## - conifer: the spruce, a dark cone from near the ground, its boughs hanging.
## - mountain: the mountain pine, crooked and broad, its boughs in layers.
## - coniferous: firs young and old, narrow spires.

## kind -> [how many shapes, shortest and tallest (m), its needles' tint, its bark's tint]
const PACKS := {
	"mountain": [4, 6.0, 17.0, Color(0.9, 1.0, 0.82), Color(0.82, 0.78, 0.74)],
	"conifer": [3, 11.0, 14.0, Color(0.72, 0.84, 0.74), Color(0.7, 0.66, 0.64)],
	"scots": [5, 13.0, 19.0, Color(0.86, 0.96, 0.92), Color(0.86, 0.84, 0.8)],
	"coniferous": [5, 3.5, 18.0, Color(0.8, 0.94, 0.8), Color(0.76, 0.72, 0.7)],
}

static var _kinds := {}   ## pack -> [[mesh, trunk radius, height], ...]


## The trees of a pack, each [ArrayMesh with its foot at the origin, trunk radius, height].
static func kinds(pack: String) -> Array:
	if _kinds.has(pack):
		return _kinds[pack]
	var spec: Array = PACKS[pack]
	var out: Array = []
	for i in int(spec[0]):
		var rr := RandomNumberGenerator.new()
		rr.seed = hash(pack + str(i) + "tree")
		var h := lerpf(float(spec[1]), float(spec[2]), float(i) / maxf(float(spec[0]) - 1.0, 1.0)) * rr.randf_range(0.94, 1.04)
		out.append(_grow(pack, h, rr, spec[3], spec[4]))
	_kinds[pack] = out
	return out


## One tree of a kind, h tall: [mesh, trunk radius, height].
static func _grow(pack: String, h: float, rr: RandomNumberGenerator, leaf: Color, bark_c: Color) -> Array:
	var b := WProps.Builder.new()
	var bark := WProps.mat("bark", bark_c)
	var needles := WProps.mat("needles", leaf)
	var r0 := clampf(h * 0.018, 0.12, 0.34)   # the trunk's radius at breast height
	# the trunk: a run of points up, leaning and kinking a little (the mountain pine more)
	var crook := 0.05 if pack != "mountain" else 0.16
	var n := 9
	var pts: Array = []
	var rad: Array = []
	var p := Vector3.ZERO
	var d := Vector3.UP
	for i in n + 1:
		var t := float(i) / n
		pts.append(p)
		rad.append(r0 * (1.0 - t * 0.85) * (1.35 if i == 0 else 1.0))
		d = (d + Vector3(rr.randf_range(-crook, crook), 0, rr.randf_range(-crook, crook))).normalized()
		d = (d + Vector3.UP * 0.4).normalized()
		p += d * h / n * (0.97 if pack != "scots" else 0.99)
	var wrap := maxf(1.0, roundf(TAU * r0))
	if pack == "scots":
		# grey, deep-plated bark below; thin warm red-brown bark above, where it flakes
		var cut := 5
		b.tube(bark, pts.slice(0, cut + 1), rad.slice(0, cut + 1), 8, wrap, 1.0, rr, 0.04)
		b.tube(WProps.mat("bark", Color(1.18, 0.86, 0.66)), pts.slice(cut), rad.slice(cut), 7, wrap, 0.7, rr, 0.03, false, true)
	else:
		b.tube(bark, pts, rad, 8, wrap, 1.0, rr, 0.05, false, true)
	# the boughs: tiers up the trunk, each bough a tapering limb with its sprays of needles along and at its end
	var lo: float = {"scots": 0.58, "conifer": 0.08, "mountain": 0.3, "coniferous": 0.14}[pack]
	var tiers := int(clampf(h * float({"scots": 0.7, "conifer": 1.2, "mountain": 0.8, "coniferous": 1.1}[pack]), 4, 18))
	var crown_mid := Vector3(pts[n].x, h * (lo + 1.0) * 0.5, pts[n].z)
	var spread_lo := 0.0
	for ti in tiers:
		var t := lerpf(lo, 0.96, float(ti) / maxf(tiers - 1, 1))
		var at := _on(pts, t)
		# how far a bough reaches at this height: a cone for the spruce and the firs, a flat crown for the pines
		var reach: float
		match pack:
			"scots": reach = h * 0.2 * (0.7 + 0.5 * sin(PI * (t - lo) / (1.0 - lo)))
			"mountain": reach = h * 0.26 * (1.05 - (t - lo) / (1.0 - lo) * 0.6)
			"conifer": reach = h * 0.24 * (1.0 - t) + 0.6
			_: reach = h * 0.2 * (1.0 - t) + 0.65
		if ti == 0:
			spread_lo = reach
		var boughs := rr.randi_range(5, 7) if pack in ["conifer", "coniferous"] else rr.randi_range(4, 6)
		var a0 := rr.randf() * TAU
		for k in boughs:
			var a := a0 + float(k) / boughs * TAU + rr.randf_range(-0.3, 0.3)
			var out := Vector3(cos(a), 0, sin(a))
			var droop: float = {"scots": 0.25, "conifer": -0.25, "mountain": 0.12, "coniferous": 0.05}[pack]
			var len_ := reach * rr.randf_range(0.8, 1.1)
			var tip := at + out * len_ + Vector3(0, len_ * droop, 0)
			var mid := at.lerp(tip, 0.5) + Vector3(0, len_ * (0.12 if droop < 0.0 else 0.06), 0)
			var br := clampf(r0 * 0.28 * len_ / maxf(h * 0.2, 1.0), 0.025, 0.12)
			b.tube(bark, [at, mid, tip], [br, br * 0.6, br * 0.25], 4, 1.0, 1.0, null, 0.0, false, true)
			# needles: sprays along the bough's outer half, and a tuft at its end
			var sprays := int(clampf(len_ * 1.4, 2, 6))
			for sj in sprays:
				var f := lerpf(0.3, 1.0, float(sj) / maxf(sprays - 1, 1))
				var c: Vector3 = _bez(at, mid, tip, f)
				var size := clampf(len_ * 0.55, 0.8, 2.2) * rr.randf_range(0.85, 1.15) * lerpf(1.0, 0.75, f)
				c.y = maxf(c.y, size * 0.5 + 0.1)   # (the lowest sprays clear the ground they would droop into)
				# each spray leans off the bough a little, as its twigs fork out to the sides
				var dv := ((tip - at).normalized() + out.cross(Vector3.UP) * rr.randf_range(-0.6, 0.6) + Vector3(0, rr.randf_range(-0.15, 0.25), 0)).normalized()
				_spray(b, needles, c, dv, size, rr)
	# the leader: a tuft at the very top
	_spray(b, needles, pts[n] + Vector3(0, 0.1, 0), Vector3.UP, clampf(h * 0.04, 0.4, 0.8), rr)
	var squash := Vector3(maxf(spread_lo, 1.0), maxf(h * (1.0 - lo) * 0.5, 1.0), maxf(spread_lo, 1.0))
	b.round_normals(needles, crown_mid, 0.75, squash)
	return [b.commit(), clampf(r0 * 1.1, 0.18, 0.7), h]


## A spray of needles at c, reaching along dir: two cards crossed along the spray, one lying flat and one on edge.
static func _spray(b: WProps.Builder, m: Material, c: Vector3, dir: Vector3, size: float, rr: RandomNumberGenerator) -> void:
	var along := dir.normalized()
	var side := along.cross(Vector3.UP)
	if side.length_squared() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(along).normalized()
	var turn := rr.randf_range(-0.4, 0.4)
	side = side.rotated(along, turn)
	up = up.rotated(along, turn)
	# the card's v runs along the spray (its twigs down it, three side by side)
	var flip := rr.randf() < 0.5
	var u0 := Vector2(1.0 if flip else 0.0, 0.0)
	var u1 := Vector2(0.0 if flip else 1.0, 1.0)
	b.card(m, c, side * size * 0.5, along * size * 0.5, up, u0, u1)
	b.card(m, c, up.rotated(along, 0.5) * size * 0.4, along * size * 0.5, side.rotated(along, 0.5), u0, u1)


## The point t (0 foot, 1 top) of the way up a run of points.
static func _on(pts: Array, t: float) -> Vector3:
	var f := t * (pts.size() - 1)
	var i := clampi(int(f), 0, pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)


static func _bez(a: Vector3, m: Vector3, c: Vector3, t: float) -> Vector3:
	return a.lerp(m, t).lerp(m.lerp(c, t), t)


static func _chain(mi: Node, top: Node) -> Transform3D:
	var tr: Transform3D = (mi as Node3D).transform
	var p: Node = mi.get_parent()
	while p and p != top:
		tr = (p as Node3D).transform * tr
		p = p.get_parent()
	return tr


## Every tree of every pack, for scattering: [pack, index, mesh, trunk radius, height].
static func all() -> Array:
	var out: Array = []
	for pack in PACKS:
		var ks := kinds(pack)
		for i in ks.size():
			out.append([pack, i, ks[i][0], ks[i][1], ks[i][2]])
	return out


## How often each pack is picked: the light pines most, the heavy mountain trees least.
const MIX := {"scots": 0.45, "coniferous": 0.25, "conifer": 0.12, "mountain": 0.18}
const FAR := 520.0   ## past this a tree is not drawn


static func _pick(rr: RandomNumberGenerator, mix: Dictionary) -> Array:
	var all_w := 0.0
	for k in mix:
		if not kinds(k).is_empty():
			all_w += float(mix[k])
	var x := rr.randf() * all_w
	for k in mix:
		var ks := kinds(k)
		if ks.is_empty():
			continue
		x -= float(mix[k])
		if x <= 0.0:
			var i := rr.randi() % ks.size()
			return [k, i]
	return []


## Trees at the given feet (world places), under one holder: drawn in a batch for each kind, each
## trunk an upright cylinder you cannot walk through. Each gets its own turn, size and lean.
## With cap, the batch keeps to that many kinds of tree: each kind is a batch of its own (two or three draw
## calls, shadows twice more), so a tile of a few kinds draws far cheaper than one of every kind.
static func plant(w, feet: Array, rr: RandomNumberGenerator, mix := MIX, size_lo := 0.75, size_hi := 1.15, cap := 0) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Trees"
	w.add_child(holder)
	if feet.is_empty():
		return holder
	var mid := Vector3.ZERO
	for f in feet:
		mid += f
	mid /= feet.size()
	holder.global_position = mid
	var by_kind := {}
	var cuts: Array = []   # each tree, to be cut down: [kind, place in its batch, trunk, foot, height, girth, its place there]
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	holder.add_child(body)
	var only: Array = []
	for i in cap:
		var pk := _pick(rr, mix)
		if not pk.is_empty() and not only.has(pk):
			only.append(pk)
	for f in feet:
		var pick: Array = only[rr.randi() % only.size()] if not only.is_empty() else _pick(rr, mix)
		if pick.is_empty():
			continue
		var k: Array = kinds(pick[0])[pick[1]]
		var s := rr.randf_range(size_lo, size_hi)
		var b := Basis(Vector3.UP, rr.randf() * TAU).scaled(Vector3.ONE * s)
		b = Basis(Vector3(1, 0, 0), rr.randf_range(-0.03, 0.03)) * b
		var t := Transform3D(b, (f as Vector3) - mid - Vector3(0, 0.15, 0))
		var key := "%s/%d" % pick
		if not by_kind.has(key):
			by_kind[key] = [k[0], []]
		by_kind[key][1].append(t)
		var cs := CollisionShape3D.new()
		cuts.append([key, by_kind[key][1].size() - 1, cs, f, float(k[2]) * s, float(k[1]) * s, t])
		var cyl := CylinderShape3D.new()
		cyl.radius = float(k[1]) * s
		cyl.height = minf(float(k[2]) * s, 6.0)
		cs.shape = cyl
		cs.position = (f as Vector3) - mid + Vector3(0, cyl.height * 0.5, 0)
		body.add_child(cs)
	for key in by_kind:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = by_kind[key][0]
		var ts: Array = by_kind[key][1]
		mm.instance_count = ts.size()
		for i in ts.size():
			mm.set_instance_transform(i, ts[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_end = FAR
		mmi.visibility_range_end_margin = 40.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		holder.add_child(mmi)
		by_kind[key].append(mmi)
	# Every tree can be cut down (see WFell): nothing more is made for it until it is struck
	if w.get("woodcut") is WFell:
		for c in cuts:
			c[0] = by_kind[c[0]][2]
		w.woodcut.add_stand("t", body, cuts)
	return holder


## The living woods: stands of trees across the forest land, in clumps with glades between, in tiles
## small enough that the far ones are left out. Kept off places, roads and water.
const STANDS := 150      ## stands of trees across the Dead Forest (at K 1; 70 before Phase 2's thicker woods)
const STAND_MIN := 14
const STAND_MAX := 26
const TILE_KINDS := 4    ## kinds of tree in each 160 m tile of woods (each kind a batch of its own)

static func woods(w) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = w.world_seed + 7731
	var half := 950.0 * WPlaces.K
	var tile := 160.0
	var tiles := {}
	var stands := 0
	var tries := 0
	while stands < int(STANDS * WPlaces.K * WPlaces.K) and tries < 8000:
		tries += 1
		var c := Vector2(rr.randf_range(-half, half), rr.randf_range(-half, half))
		if w.terrain.biome_name(c.x, c.y) != "forest" or w.terrain.is_water(c.x, c.y, 0.5):
			continue
		stands += 1
		# A stand: a score or so of trees within some thirty-five metres, thickest at its heart
		for i in rr.randi_range(STAND_MIN, STAND_MAX):
			var q := c + Vector2(rr.randf_range(-1, 1), rr.randf_range(-1, 1)).limit_length(1.0) * 36.0 * sqrt(rr.randf())
			if w.terrain.biome_name(q.x, q.y) != "forest" or w.terrain.is_water(q.x, q.y, 0.5):
				continue
			if w.in_city(q, 12.0) or not w._clear_of_places(q, 40.0, 14.0):
				continue
			if w.terrain.normal_at(q.x, q.y).y < 0.8:
				continue
			var key := Vector2i(int(floor(q.x / tile)), int(floor(q.y / tile)))
			if not tiles.has(key):
				tiles[key] = []
			tiles[key].append(Vector3(q.x, w.terrain.height_at(q.x, q.y), q.y))
	for key in tiles:
		plant(w, tiles[key], rr, MIX, 0.75, 1.15, TILE_KINDS)
