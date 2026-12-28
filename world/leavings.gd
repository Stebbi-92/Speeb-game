class_name WLeavings
extends RefCounted
## The leavings of the people who lived in the waste before the Long Night, along its roads: oil carts
## stopped where Master Imre's word found them, crofts emptied in the first winter, the salt road's rests, the
## Round's way stations, the Salt Riflemen's pits, caravans the dunes took, woodcutters' camps, the drowned
## walkways of the Tar Marsh and the Order's gilded markers (the plan "Cover and ruins for the open waste").
## Each is a small site of a few pieces round one middle, so it reads as a place that was used, and each is
## cover: walls of 1.4 m and up for a gunman who stands, and of 0.9 to 1.1 m for one who kneels to treat a
## wound or drag a friend (WCoverSpots finds their sides). Every solid piece is marked with what it is made
## of (Calibres): stone and sandbags stop every round, a cart's boards and a tin drum do not.
## Everything is laid from the world's seed, so it stands the same on every machine and nothing is saved.

const EVERY := Vector2(30.0, 45.0)    ## how far apart along a road (m): a fight met there has cover near
const OFF := Vector2(7.0, 10.0)       ## how far off the road's middle a site's middle stands
const LONE := 0.55                    ## the share of the places along a road that hold one piece, not a site
const NEAR_WASTE := 950.0             ## the open land is dressed this far out (times WPlaces.K), as the land's cover is
const OPEN_CELL := 250.0              ## the open land between the roads: one chance of a site in each square this wide
const OPEN_SHARE := 0.7               ## the chance
const FAR := 420.0                    ## big pieces are drawn this far, as the land's cover is
const NEAR := 220.0                   ## small things, this far
const TILE := 128.0                   ## built stone is gathered into one mesh a tile

## Which leavings each land's roads hold, and how often: [kind, weight].
const BY_LAND := {
	"ash": [["oil_cart", 4], ["croft", 3], ["salt_rest", 2], ["way_station", 2]],
	"basalt": [["order_marker", 4], ["croft", 2], ["way_station", 2]],
	"dunes": [["caravan", 6], ["way_station", 2]],
	"salt": [["rifle_pit", 5], ["salt_rest", 3]],
	"forest": [["woodcut", 6], ["way_station", 2]],
	"marsh": [["walkway", 6], ["way_station", 2]],
}
## A lone piece, by land.
const LONE_BY_LAND := {
	"ash": ["cart", "wall", "wall_corner", "cairn", "barrels", "tyres", "stove", "milestone", "well", "crates"],
	"basalt": ["wall", "wall_corner", "cairn", "plinth", "milestone", "well", "crates"],
	"dunes": ["cart", "wall_sunk", "wall_corner", "cairn", "tyres", "stove", "crates"],
	"salt": ["sandbags", "crate", "cairn", "milestone", "stove", "barrels", "tyres"],
	"forest": ["barricade", "logs", "cairn", "trunk", "stumps", "wall_corner", "stove"],
	"marsh": ["boat", "dock", "cairn", "trunk", "crates", "wall_corner"],
}

var w
var rr := RandomNumberGenerator.new()
var holder: Node3D
var sites: Array = []      ## {kind, pos (Vector3), land}
var _stone := {}           ## land -> [tile key -> SurfaceTool]: the built stone of each tile, one mesh
static var _stone_mat := {}


static func lay(world) -> WLeavings:
	var l := WLeavings.new()
	l.w = world
	l._lay()
	return l


var took_ms := 0


func _lay() -> void:
	var t0 := Time.get_ticks_msec()
	rr.seed = int(w.world_seed) * 31 + 4242
	holder = Node3D.new()
	holder.name = "Leavings"
	w.add_child(holder)
	for rd in WPlaces.roads:
		_along(rd[2] as PackedVector2Array)
	_open_land()
	_about_ruins()
	_build_stone()
	# The kit pieces of each tile drawn in a few calls (WBatch): they never move
	WBatch.merge(holder, holder.get_children())
	took_ms = Time.get_ticks_msec() - t0


## Walks a road, setting a site or a lone piece every so often, on one side and then the other.
func _along(pts: PackedVector2Array) -> void:
	if pts.size() < 2:
		return
	var side := 1.0 if rr.randf() < 0.5 else -1.0
	var next := rr.randf_range(EVERY.x * 0.5, EVERY.y)
	var gone := 0.0
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var seg := a.distance_to(b)
		if seg < 0.01:
			continue
		while gone + seg >= next:
			var t := (next - gone) / seg
			var p := a.lerp(b, t)
			var dir := (b - a) / seg
			var nrm := Vector2(-dir.y, dir.x) * side
			var q := p + nrm * rr.randf_range(OFF.x, OFF.y)
			if _fits(q):
				_site_at(q, nrm)
			side = -side
			next += rr.randf_range(EVERY.x, EVERY.y)
		gone += seg


## The open land between the roads, more thinly: about one site in every OPEN_CELL square of the near waste.
## The salt flats between their old oil roads stay open and bright; the dunes keep theirs off the crests.
func _open_land() -> void:
	var half := NEAR_WASTE * WPlaces.K
	var x := -half
	while x < half:
		var z := -half
		while z < half:
			var q := Vector2(x + rr.randf_range(0.15, 0.85) * OPEN_CELL, z + rr.randf_range(0.15, 0.85) * OPEN_CELL)
			z += OPEN_CELL
			if rr.randf() > OPEN_SHARE:
				continue
			var land: String = w.terrain.biome_name(q.x, q.y)
			if land == "salt" or not BY_LAND.has(land) or not _fits(q) or _near_site(q, 50.0):
				continue
			if land == "dunes" and w.terrain.height_at(q.x, q.y) > _ring_mean(q, 12.0) + 0.6:
				continue   # on a crest
			_site_at(q, Vector2(cos(rr.randf() * TAU), sin(rr.randf() * TAU)))
		x += OPEN_CELL


## About each old ruin, a ring of its own fields and walls: two or three pieces of what stood by it.
func _about_ruins() -> void:
	for ru in w.ruins:
		if not str(ru.kind) in Wasteland.OLD_RUIN_KINDS or ru.has("far") or ru.has("isle"):
			continue
		var c := Vector2(ru.pos.x, ru.pos.z)
		if maxf(absf(c.x), absf(c.y)) > NEAR_WASTE * WPlaces.K:
			continue
		for k in rr.randi_range(2, 3):
			var a := rr.randf() * TAU
			var q := c + Vector2(cos(a), sin(a)) * rr.randf_range(20.0, 32.0)
			if not _fits_near_ruin(q) or _near_site(q, 14.0):
				continue
			_site_at(q, (q - c).normalized(), true, ["wall", "wall", "wall_corner", "wall_sunk"][rr.randi() % 4] if rr.randf() < 0.65 else "")


## As _fits, but a ruin's own ring may stand by its ruin.
func _fits_near_ruin(q: Vector2) -> bool:
	var tr = w.terrain
	if tr.is_water(q.x, q.y, 4.0) or tr.normal_at(q.x, q.y).y < 0.88 or tr.road_at(q.x, q.y) > 0.05 or w.in_city(q, 30.0):
		return false
	for k in WPlaces.SETTLEMENTS:
		if q.distance_to(WPlaces.spos(k)) < float(WPlaces.SETTLEMENTS[k].radius) + 70.0:
			return false
	for ru in w.ruins:
		if q.distance_to(Vector2(ru.pos.x, ru.pos.z)) < 16.0:
			return false
	for b in w._built_at:
		if (b as Vector2).distance_to(q) < 45.0:
			return false
	for wd in w.waysides:
		if q.distance_to(Vector2(wd.pos.x, wd.pos.z)) < 14.0:
			return false
	return true


func _near_site(q: Vector2, reach: float) -> bool:
	for st in sites:
		if Vector2(st.pos.x, st.pos.z).distance_to(q) < reach:
			return true
	return false


func _ring_mean(q: Vector2, r: float) -> float:
	var sum := 0.0
	for k in 6:
		var a := TAU * k / 6.0
		sum += w.terrain.height_at(q.x + cos(a) * r, q.y + sin(a) * r)
	return sum / 6.0


## Whether a leaving may stand here: on dry, near-level open ground, out of towns and places, off the road
## itself, and out of anyone's camp.
func _fits(q: Vector2) -> bool:
	var tr = w.terrain
	if tr.is_water(q.x, q.y, 4.0) or tr.height_at(q.x, q.y) < WIsles.SEA_Y + 1.5:
		return false
	if tr.normal_at(q.x, q.y).y < 0.88 or tr.road_at(q.x, q.y) > 0.05:
		return false
	if w.in_city(q, 30.0):
		return false
	for k in WPlaces.SETTLEMENTS:
		if q.distance_to(WPlaces.spos(k)) < float(WPlaces.SETTLEMENTS[k].radius) + 70.0:
			return false
	if not w._clear_of_places(q, 0.0, 35.0):
		return false
	for l in w.lairs:
		if q.distance_to(Vector2(l.pos.x, l.pos.z)) < 60.0:
			return false
	for wd in w.waysides:
		if q.distance_to(Vector2(wd.pos.x, wd.pos.z)) < 14.0:
			return false
	for b in w._built_at:
		if (b as Vector2).distance_to(q) < 45.0:
			return false
	if maxf(absf(q.x), absf(q.y)) > 1900.0 * WPlaces.K:
		return false
	return true


## A site or a lone piece at q, its back to the road (`away` points away from it). lone: always one piece.
func _site_at(q: Vector2, away: Vector2, lone := false, piece := "") -> void:
	var land: String = w.terrain.biome_name(q.x, q.y)
	if not BY_LAND.has(land):
		return
	var n := Node3D.new()
	holder.add_child(n)
	n.position = Vector3(q.x, w.terrain.height_at(q.x, q.y), q.y)
	# Its local +z runs away from the road; turned a little, so no two stand square alike
	n.rotation.y = atan2(away.x, away.y) + rr.randf_range(-0.35, 0.35)
	var kind := ""
	if lone or rr.randf() < LONE:
		var pick: Array = LONE_BY_LAND[land]
		kind = "lone_" + (piece if piece != "" else str(pick[rr.randi() % pick.size()]))
		_lone(n, kind.substr(5), land)
	else:
		kind = _pick(BY_LAND[land])
		call("_" + kind, n, land)
	n.name = kind
	sites.append({"kind": kind, "pos": n.position, "land": land})


## Where a band met on the road makes its stand: at the site nearest `at` within `reach`, on its far side from
## the one who comes (`from`), so they fight from its cover; or `at` itself when none is near.
func fight_spot(at: Vector3, from: Vector3, reach := 45.0) -> Vector3:
	var best := at
	var bd := reach
	for st in sites:
		var d := Vector2(st.pos.x - at.x, st.pos.z - at.z).length()
		if d < bd and str(st.kind).begins_with("lone_") == false:
			bd = d
			best = st.pos
	if best == at:
		return at
	var away := Vector3(best.x - from.x, 0, best.z - from.z)
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	var p: Vector3 = best + away * 3.5
	return Vector3(p.x, w.terrain.height_at(p.x, p.z), p.z)


func _pick(list: Array) -> String:
	var total := 0
	for it in list:
		total += int(it[1])
	var roll := rr.randi() % total
	for it in list:
		roll -= int(it[1])
		if roll < 0:
			return str(it[0])
	return str(list[0][0])


# ------------------------------------------------------------------ pieces

## The ground under a site's local point, in the site's own frame.
func _g(n: Node3D, off: Vector3) -> Vector3:
	return WDress.ground(w, n, off)


## A piece of the kits, drawn as far as it matters.
func _kp(n: Node3D, kit: String, model: String, off: Vector3, yaw: float, s: float, tilt := Vector3.ZERO, far := FAR) -> Node3D:
	return WDress.kp(n, kit, model, _g(n, off) + Vector3(0, off.y, 0), yaw, s, false, tilt, far)


## The same, its paint long gone: every face of it drawn in sun-greyed wood (the kits' carts and wheels are
## painted bright for the towns; out here they have stood in the sun and the ash for years).
func _kp_grey(n: Node3D, kit: String, model: String, off: Vector3, yaw: float, s: float, tilt := Vector3.ZERO, far := FAR) -> Node3D:
	var p := _kp(n, kit, model, off, yaw, s, tilt, far)
	if p:
		_paint_all(p, _grey_wood())
	return p


## The same, in the land's own stone.
func _kp_stone(n: Node3D, land: String, kit: String, model: String, off: Vector3, yaw: float, s: float) -> Node3D:
	var p := _kp(n, kit, model, off, yaw, s)
	if p:
		_paint_all(p, stone_mat(land))
	return p


func _paint_all(x: Node, m: Material) -> void:
	if x is MeshInstance3D:
		(x as MeshInstance3D).material_override = m
	for c in x.get_children():
		_paint_all(c, m)


## A still box of cover in the site's frame: its foot at `off` (on the ground there), turned `yaw`, of this
## size, made of this stuff (Calibres.mark_as).
func _body(n: Node3D, off: Vector3, yaw: float, size: Vector3, mat: String, hard: bool, crossed := -1.0, sink := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.position = _g(n, off) + Vector3(0, size.y * 0.5 - sink, 0)
	body.rotation.y = yaw
	Calibres.mark_as(body, mat, hard, crossed)
	n.add_child(body)
	return body


## A still cylinder of cover (a cairn, a well-head, a mound).
func _round_body(n: Node3D, off: Vector3, r: float, h: float, mat: String, hard: bool) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h
	cs.shape = cyl
	body.add_child(cs)
	body.position = _g(n, off) + Vector3(0, h * 0.5 - 0.05, 0)
	Calibres.mark_as(body, mat, hard)
	n.add_child(body)


# ------------------------------------------------------------------ built stone

## Stones laid dry, as the old crofters laid them: blocks of uneven size in courses, each a little out of line,
## the top course rounder. Gathered into one mesh a tile, painted with the land's photographed stone.
func _stones(n: Node3D, land: String, blocks: Array) -> void:
	var gp := Vector2(n.position.x, n.position.z)
	var key := Vector2i(int(floor(gp.x / TILE)), int(floor(gp.y / TILE)))
	if not _stone.has(land):
		_stone[land] = {}
	if not _stone[land].has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_stone[land][key] = st
	var st: SurfaceTool = _stone[land][key]
	var mid := Vector3((key.x + 0.5) * TILE, 0.0, (key.y + 0.5) * TILE)
	for b in blocks:
		# [centre in the site's frame, size, yaw]
		var tr := Transform3D(Basis(Vector3.UP, n.rotation.y), n.position - mid) * Transform3D(Basis(Vector3.UP, float(b[2])), b[0])
		_block(st, tr, b[1])


## One rough block: a box whose corners are pulled in and out a little, its top corners rounded off.
func _block(st: SurfaceTool, tr: Transform3D, size: Vector3) -> void:
	var h := size * 0.5
	var c: Array = []
	for i in 8:
		var v := Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)
		v += Vector3(rr.randf_range(-0.22, 0.22) * h.x, rr.randf_range(-0.18, 0.18) * h.y, rr.randf_range(-0.18, 0.18) * h.z)
		if i & 2:
			v.x *= 0.8
			v.z *= 0.85
		c.append(tr * v)
	# The six faces, each two triangles, wound outward
	for f in [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]:
		var a: Vector3 = c[f[0]]
		var b: Vector3 = c[f[1]]
		var cc: Vector3 = c[f[2]]
		var d: Vector3 = c[f[3]]
		var nrm := (b - a).cross(cc - a).normalized()
		for v in [a, cc, b, a, d, cc]:   # (clockwise, as seen from outside: Godot's front)
			st.set_normal(nrm)
			st.add_vertex(v)


func _build_stone() -> void:
	for land in _stone:
		for key in _stone[land]:
			var st: SurfaceTool = _stone[land][key]
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = stone_mat(land)
			mi.position = Vector3((key.x + 0.5) * TILE, 0.0, (key.y + 0.5) * TILE)
			mi.visibility_range_end = FAR
			mi.visibility_range_end_margin = 30.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			holder.add_child(mi)
	_stone.clear()


## The land's own stone for built walls: the photographed boulder's surface, laid over every face from the
## world (no block shows a seam or a stretch), tinted as the land paints its stones (WDress.STONE).
static func stone_mat(land: String) -> Material:
	if _stone_mat.has(land):
		return _stone_mat[land]
	var m := StandardMaterial3D.new()
	var mt := WDress._mesh_of("scan", "namaqualand_boulder_05")
	var src: BaseMaterial3D = (mt[0] as Mesh).surface_get_material(0) as BaseMaterial3D if not mt.is_empty() else null
	if src:
		m.albedo_texture = src.albedo_texture
		if src.normal_enabled and src.normal_texture:
			m.normal_enabled = true
			m.normal_texture = src.normal_texture
		if src.roughness_texture:
			m.roughness_texture = src.roughness_texture
	var tint := Color(0.92, 0.9, 0.86)
	if WDress.STONE.has(land):
		tint = (WDress.STONE[land][0] as Color) * 0.85
	elif land == "basalt":
		tint = Color(0.42, 0.44, 0.5)
	elif land == "salt":
		tint = Color(1.05, 1.02, 0.96)
	elif land == "marsh":
		tint = Color(0.5, 0.46, 0.4)
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.9
	m.roughness = 0.95
	_stone_mat[land] = m
	return m


## A drystone wall from a to b (the site's frame, on the ground), this high: courses of blocks, then a solid
## body of stone the length of it.
func _wall(n: Node3D, land: String, a: Vector3, b: Vector3, high: float, sink := 0.0) -> void:
	var run := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := run.length()
	if length < 0.5:
		return
	var yaw := atan2(run.x, run.z)
	var side := Vector3(cos(yaw), 0, -sin(yaw))   # across the wall
	var blocks: Array = []
	var courses := maxi(2, int(round(high / 0.36)))
	var ch := high / courses
	var y := 0.0
	for c in courses:
		# Each course its own height, the stones narrowing as they go up, the joints broken from the course below
		var hc := ch * rr.randf_range(0.85, 1.15) if c < courses - 1 else maxf(high - y, ch * 0.6)
		var at := rr.randf_range(-0.3, 0.0)
		var thick := 0.72 - 0.1 * float(c) / courses
		while at < length:
			var bl := rr.randf_range(0.35, 0.75)
			var mid_t := clampf((at + bl * 0.5) / length, 0.0, 1.0)
			var p := a.lerp(b, mid_t) + side * rr.randf_range(-0.05, 0.05)
			var gy := _g(n, p).y - sink
			var bh := hc * rr.randf_range(0.78, 0.98)
			# Stones of both faces, a little apart, so the joints show dark between them
			for face in [-1.0, 1.0]:
				var fp: Vector3 = p + side * float(face) * thick * 0.25
				blocks.append([Vector3(fp.x, gy + y + bh * 0.5, fp.z), Vector3(thick * 0.5 * rr.randf_range(0.85, 1.0), bh, minf(bl * 0.92, length)),
					yaw + rr.randf_range(-0.12, 0.12)])
			at += bl
		y += hc
	# The top: a row of rounder stones set on edge
	var at2 := 0.0
	while at2 < length:
		var bl := rr.randf_range(0.25, 0.4)
		var p := a.lerp(b, clampf((at2 + bl * 0.5) / length, 0.0, 1.0))
		var gy := _g(n, p).y - sink
		blocks.append([Vector3(p.x, gy + y + 0.1, p.z), Vector3(0.5, 0.24, bl * 0.85), yaw + rr.randf_range(-0.2, 0.2)])
		at2 += bl
	_stones(n, land, blocks)
	var mid := a.lerp(b, 0.5)
	_body(n, Vector3(mid.x, 0, mid.z), yaw, Vector3(0.7, high + 0.1, length), "stone", true, -1.0, sink)


## A cairn: rings of stones narrowing to a top stone, about this high.
func _cairn_at(n: Node3D, land: String, off: Vector3, high := 1.6) -> void:
	var blocks: Array = []
	var g := _g(n, off)
	var rings := int(round(high / 0.32))
	for k in rings:
		var r := lerpf(0.85, 0.15, float(k) / rings)
		var count := maxi(1, int(TAU * r / 0.42))
		for j in count:
			var a := TAU * j / count + k * 0.4
			var s := rr.randf_range(0.34, 0.48)
			blocks.append([g + Vector3(cos(a) * r, 0.16 + k * 0.3, sin(a) * r), Vector3(s, 0.32, s * 1.2), a])
	blocks.append([g + Vector3(0, high - 0.1, 0), Vector3(0.36, 0.3, 0.3), rr.randf() * TAU])
	_stones(n, land, blocks)
	_round_body(n, off, 0.85, high, "stone", true)


# ------------------------------------------------------------------ the sites

## An oil cart stopped on the road to the beacons. Some went over on their side, some lost a wheel and sat
## down where they stood, and some were already unloaded, their drums stood about in the road.
func _oil_cart(n: Node3D, land: String) -> void:
	match rr.randi_range(0, 2):
		0:   # over on its side, its drums lifted down beside it
			_cart_tipped(n, Vector3.ZERO, rr.randf_range(-0.3, 0.3))
			_barrels(n, Vector3(rr.randf_range(-3.0, -2.2), 0, rr.randf_range(1.2, 2.2)), rr.randf() * TAU)
		1:   # a wheel gone: the cart down on one corner, the wheel lying off in the ash
			var yaw := rr.randf_range(-0.4, 0.4)
			_kp_grey(n, "town", "cart-high", Vector3(0, -0.3, 0), yaw, 2.4, Vector3(rr.randf_range(0.12, 0.2), 0, rr.randf_range(-0.22, -0.14)))
			_body(n, Vector3.ZERO, yaw, Vector3(2.0, 1.45, 3.2), "wood", false, 0.08)
			_kp_grey(n, "town", "wheel", Vector3(rr.randf_range(2.0, 3.0), 0.12, rr.randf_range(-2.5, 1.0)), rr.randf() * TAU, 2.2, Vector3(0, 0, PI * 0.5))
			if rr.randf() < 0.6:
				_barrels(n, Vector3(-2.4, 0, rr.randf_range(-1.0, 1.0)), rr.randf() * TAU)
		_:   # unloaded: drums stood in a knot, some fallen and rolled, no cart left
			_barrels(n, Vector3(0, 0, 0), rr.randf() * TAU)
			_barrels(n, Vector3(rr.randf_range(1.0, 1.6), 0, rr.randf_range(1.0, 1.6)), rr.randf() * TAU)
			for k in rr.randi_range(1, 3):
				_drum_down(n, Vector3(rr.randf_range(-3.5, 3.5), 0, rr.randf_range(-3.0, 3.0)))
	_stain(n, Vector3(rr.randf_range(-1.0, 1.5), 0, rr.randf_range(0.5, 2.0)), rr.randf_range(1.0, 1.9))
	_clutter(n, ["metal_jerrycan", "metal_jerrycan", "can_rusted", "old_tyre", "rusted_wheel_rim_02", "barrel_stove", "wooden_crate_02"], rr.randi_range(2, 5), 4.5)


## A croft emptied in the first winter of the Long Night. What is left of each differs: a house of three walls
## or of two at a corner, or only a gable end; a well-head before some, a field wall from some, a dead tree
## at the door of others; and on what is left of a sill the clay face of the last face Speeb saw.
func _croft(n: Node3D, land: String) -> void:
	var wx := rr.randf_range(2.0, 3.2)
	var wz := rr.randf_range(1.8, 2.8)
	var high := rr.randf_range(1.5, 2.3)
	var form := rr.randi_range(0, 3)
	_wall(n, land, Vector3(-wx, 0, wz), Vector3(wx, 0, wz), high)   # the back wall, always
	match form:
		0:   # three walls, the front gone but for its door's footing
			_wall(n, land, Vector3(-wx, 0, -wz + 0.6), Vector3(-wx, 0, wz - 0.35), high * rr.randf_range(0.8, 1.0))
			_wall(n, land, Vector3(wx, 0, -wz + 0.8), Vector3(wx, 0, wz - 0.35), rr.randf_range(0.9, 1.1))
			_wall(n, land, Vector3(-wx + 0.35, 0, -wz), Vector3(-0.6, 0, -wz), rr.randf_range(0.9, 1.05))
		1:   # two walls at a corner, the rest a low line of footings
			var s := 1.0 if rr.randf() < 0.5 else -1.0
			_wall(n, land, Vector3(s * wx, 0, -wz + 0.4), Vector3(s * wx, 0, wz - 0.35), high * rr.randf_range(0.85, 1.0))
			_wall(n, land, Vector3(-s * wx, 0, -wz), Vector3(-s * wx, 0, wz - 0.35), rr.randf_range(0.5, 0.7))
		2:   # a gable end alone, its fellow walls fallen to knee height
			_wall(n, land, Vector3(-wx, 0, wz - 0.35), Vector3(-wx, 0, -wz), rr.randf_range(0.9, 1.1))
			_wall(n, land, Vector3(wx, 0, wz - 0.35), Vector3(wx, 0, rr.randf_range(-wz, 0.0)), rr.randf_range(0.5, 0.9))
		_:   # a long house and its byre, end to end
			_wall(n, land, Vector3(-wx, 0, -wz), Vector3(-wx, 0, wz - 0.35), high * rr.randf_range(0.8, 1.0))
			_wall(n, land, Vector3(wx, 0, wz), Vector3(wx + rr.randf_range(3.5, 5.0), 0, wz), rr.randf_range(1.0, 1.3))
			_wall(n, land, Vector3(-wx, 0, -wz), Vector3(rr.randf_range(-0.5, 1.5), 0, -wz), rr.randf_range(0.9, 1.1))
	if rr.randf() < 0.75:   # the roof beam, fallen across the floor
		_timber(n, Vector3(rr.randf_range(-1.2, 0.2), 0.2, rr.randf_range(-0.5, 0.8)), Vector3(rr.randf_range(0.6, 1.4), 0.25, rr.randf_range(-0.5, 0.8)) + Vector3(2.8, 0, 0).rotated(Vector3.UP, rr.randf_range(-0.4, 0.4)), 0.13, true)
	_clay_face(n, Vector3(rr.randf_range(-1.0, 1.0), high + 0.06, wz))
	if rr.randf() < 0.6:
		_well_head(n, land, Vector3(rr.randf_range(-2.5, 2.5), 0, -wz - rr.randf_range(3.0, 5.5)))
	if rr.randf() < 0.65:
		var from := Vector3(wx * (1.0 if rr.randf() < 0.5 else -1.0), 0, wz)
		var to := from + Vector3(signf(from.x) * rr.randf_range(6.0, 12.0), 0, rr.randf_range(-3.0, 4.0))
		_wall(n, land, from + Vector3(signf(from.x) * 0.4, 0, 0), to, rr.randf_range(0.8, 1.15))
	if rr.randf() < 0.35:
		_kp(n, "scan", "dead_tree_trunk_02", Vector3(rr.randf_range(-wx - 3.0, wx + 3.0), 0, -wz - rr.randf_range(1.5, 3.0)), rr.randf() * TAU, rr.randf_range(0.8, 1.2))
	_clutter(n, ["wooden_bucket_01", "wicker_basket_01", "wooden_lantern_01", "barrel_stove", "wooden_crate_02", "can_rusted"], rr.randi_range(1, 4), 3.0)


## A rest on the salt road: the sacks left there (stacked, or spilled in a line, or both), the frame of a
## drying rack standing or down, drums or none, and the milestone that told the carters how far to Cinderwick.
func _salt_rest(n: Node3D, land: String) -> void:
	match rr.randi_range(0, 2):
		0:
			_sacks(n, Vector3(rr.randf_range(-1.5, 1.5), 0, 0), rr.randf_range(-0.3, 0.3), 3 if rr.randf() < 0.6 else 2)
		1:
			_sacks(n, Vector3(-1.2, 0, 0), rr.randf_range(-0.3, 0.3), 2)
			_sacks(n, Vector3(1.4, 0, rr.randf_range(0.6, 1.4)), rr.randf_range(0.8, 1.6), 1)
		_:
			for k in rr.randi_range(4, 8):
				_kp(n, "scan", "cement_bag", Vector3(rr.randf_range(-2.5, 2.5), 0, rr.randf_range(-1.0, 1.5)), rr.randf() * TAU, 1.3, Vector3.ZERO, NEAR)
			_body(n, Vector3.ZERO, 0.0, Vector3(3.0, 0.9, 0.8), "earth", true)
	if rr.randf() < 0.55:
		_barrels(n, Vector3(rr.randf_range(2.4, 3.2), 0, rr.randf_range(0.8, 2.0)), rr.randf() * TAU)
	if rr.randf() < 0.5:   # the rack, still standing
		for x in [-1.4, 1.4]:
			_timber(n, Vector3(x + 3.0, 0.0, -1.5), Vector3(x + 3.0 + rr.randf_range(-0.15, 0.15), 1.7, -1.5), 0.07)
		_timber(n, Vector3(1.6, 1.6, -1.5), Vector3(4.4, 0.35, -1.3), 0.06)
	else:   # the rack, down
		for k in rr.randi_range(2, 3):
			var a := Vector3(rr.randf_range(1.5, 3.5), 0.07, rr.randf_range(-2.4, -1.0))
			_timber(n, a, a + Vector3(1.8, 0, 0).rotated(Vector3.UP, rr.randf() * TAU) + Vector3(0, 0.0, 0), 0.07, true)
	if rr.randf() < 0.7:
		_milestone(n, land, Vector3(rr.randf_range(-4.0, -2.8), 0, rr.randf_range(-2.5, -1.0)))
	_clutter(n, ["cement_bag", "wicker_basket_01", "wooden_bucket_01", "can_rusted", "wooden_crate_02"], rr.randi_range(1, 3), 3.5)


## A way station of the Round. Each was raised by the pilgrims who used it, so no two are alike: one cairn or
## a pair or three, a stone bench or a ring of sitting stones, the bead post, and sometimes a lantern left.
func _way_station(n: Node3D, land: String) -> void:
	var cairns := rr.randi_range(1, 3)
	for k in cairns:
		_cairn_at(n, land, Vector3(k * 1.9 - (cairns - 1) * 0.95, 0, rr.randf_range(-0.3, 0.3)), rr.randf_range(1.0, 1.9) if k > 0 else rr.randf_range(1.5, 1.9))
	if rr.randf() < 0.55:
		_kp_stone(n, land, "grave", "bench-damaged", Vector3(-2.4 - cairns * 0.6, 0, -0.6), rr.randf_range(-0.3, 0.3), 2.2)
		_body(n, Vector3(-2.4 - cairns * 0.6, 0, -0.6), 0.0, Vector3(2.0, 1.0, 0.9), "stone", true)
	else:   # sitting stones in a half ring before the cairns
		var blocks: Array = []
		for k in rr.randi_range(3, 5):
			var a := PI + k * 0.55 + rr.randf_range(-0.1, 0.1)
			var p := _g(n, Vector3(cos(a) * 3.4, 0, sin(a) * 3.0 - 1.0))
			blocks.append([p + Vector3(0, 0.22, 0), Vector3(0.6, 0.45, 0.5), a])
		_stones(n, land, blocks)
	_bead_post(n, Vector3(rr.randf_range(1.2, 2.6) + cairns * 0.6, 0, rr.randf_range(-1.6, -0.6)))
	_clutter(n, ["wooden_lantern_01", "wicker_basket_01", "wooden_bucket_01"], rr.randi_range(0, 2), 3.0)


## A pit of the Salt Riflemen, Kalaja's garrison sent to hold the oil roads in the first winter and never
## ordered home. Each crew dug its own: a full ring, a horseshoe open to the rear, or two pits side by side;
## sandbags three high toward the road, their rag on a bent post, whatever they left inside.
func _rifle_pit(n: Node3D, land: String) -> void:
	var pits := 2 if rr.randf() < 0.3 else 1
	for p in pits:
		var c := Vector3(p * 5.5 - (pits - 1) * 2.75, 0, rr.randf_range(-0.5, 0.5))
		var r := rr.randf_range(1.7, 2.6)
		var gap := rr.randf_range(0.5, 1.4) if rr.randf() < 0.6 else 0.15
		_sandbag_arc(n, c, r, -PI * 0.85, -PI * 0.15, 3)   # toward the road (local -z)
		_sandbag_arc(n, c, r, -PI * 0.15, PI * 0.5 - gap * 0.5, rr.randi_range(1, 2))
		_sandbag_arc(n, c, r, PI * 0.5 + gap * 0.5, PI * 1.15, rr.randi_range(1, 2))
		if p == 0 and rr.randf() < 0.8:
			_timber(n, c + Vector3(r + 0.6, 0.0, 0.8), c + Vector3(r + 0.9, 2.5, 0.4), 0.06)
			_rag(n, c + Vector3(r + 0.6, 2.4, 0.4))
		_clutter_at(n, c, ["old_military_crate", "old_military_crate", "wooden_crate_02", "can_rusted", "metal_jerrycan", "wooden_lantern_01"], rr.randi_range(1, 3), r * 0.55)


## A caravan the dunes took: one wagon to three, sunk deep or shallow, the tops of an old wall showing
## through the sand at some, thorn scrub that hides you and stops nothing at others, and their load half under.
func _caravan(n: Node3D, land: String) -> void:
	var count := rr.randi_range(1, 3)
	var bend := rr.randf_range(-0.5, 0.5)
	for k in count:
		var at := Vector3(k * 4.4 - (count - 1) * 2.2, 0, k * k * bend)
		var yaw := rr.randf_range(-0.6, 0.6)
		var sink := rr.randf_range(0.3, 0.8)
		_kp_grey(n, "town", "cart-high", at + Vector3(0, -sink, 0), yaw, 2.4, Vector3(rr.randf_range(-0.14, 0.14), 0, rr.randf_range(-0.18, 0.18)))
		_body(n, at, yaw, Vector3(2.0, 1.95 - sink, 3.2), "wood", false, 0.08)
		_drift(n, at + Vector3(1.2, 0, 0).rotated(Vector3.UP, rr.randf() * TAU), yaw)
	if rr.randf() < 0.55:
		_wall(n, land, Vector3(-3.5, 0, 3.2), Vector3(rr.randf_range(1.5, 3.5), 0, 3.6), rr.randf_range(1.4, 1.6), rr.randf_range(0.35, 0.6))
	if rr.randf() < 0.6:
		var thorn := _kp(n, "town", "hedge", Vector3(rr.randf_range(-5.0, -3.5), 0, rr.randf_range(-2.5, -0.5)), rr.randf() * TAU, rr.randf_range(1.6, 2.4), Vector3.ZERO, NEAR)
		if thorn:
			_paint_all(thorn, _thorn_mat())
	_clutter(n, ["wooden_crate_02", "wicker_basket_01", "old_tyre", "wooden_bucket_01", "barrel_stove"], rr.randi_range(1, 4), 4.5, 0.25)


## A woodcutters' camp at the edge of the dead forest, each left at a different stage of the work: a stack of
## logs cut and never carted, a deadfall laid across the path, the charcoal mound they never opened, the
## stumps of what they felled and the trunks they had not cut up yet. Two to four of those.
func _woodcut(n: Node3D, land: String) -> void:
	var parts := ["stack", "barricade", "mound", "stumps", "trunk"]
	for i in parts.size():   # shuffle by our own dice, so the world stays the same for a seed
		var j := rr.randi_range(i, parts.size() - 1)
		var t: String = parts[i]
		parts[i] = parts[j]
		parts[j] = t
	var spots := [Vector3(-2.5, 0, 0.5), Vector3(2.0, 0, -1.2), Vector3(1.0, 0, 3.8), Vector3(-1.0, 0, -3.0)]
	for k in rr.randi_range(2, 4):
		var at: Vector3 = spots[k] + Vector3(rr.randf_range(-0.6, 0.6), 0, rr.randf_range(-0.6, 0.6))
		match parts[k]:
			"stack":
				_log_stack(n, at, rr.randf_range(-0.4, 0.4))
			"barricade":
				_barricade(n, at, rr.randf_range(-0.5, 0.5))
			"mound":
				_charcoal_mound(n, at)
			"stumps":
				for s in rr.randi_range(2, 4):
					_kp(n, "scan", "tree_stump_01", at + Vector3(rr.randf_range(-2.0, 2.0), 0, rr.randf_range(-2.0, 2.0)), rr.randf() * TAU, rr.randf_range(0.9, 1.4), Vector3.ZERO, NEAR)
			"trunk":
				_kp(n, "scan", "dead_tree_trunk_02", at, rr.randf() * TAU, rr.randf_range(0.8, 1.2))
	_clutter(n, ["wooden_bucket_01", "wooden_lantern_01", "wicker_basket_01", "dry_branches_medium_01", "root_cluster_01"], rr.randi_range(1, 3), 4.0)


## The drowned walkways of the Tar Marsh: a length of stilt walk on its side, a rowing boat turned over on
## the mud, a fence line going down into the water. One, two or all three, and the fence broken in places.
func _walkway(n: Node3D, land: String) -> void:
	var has := rr.randi_range(1, 7)   # bits: walk, boat, fence
	if has & 1:
		var yaw := rr.randf_range(-0.5, 0.5)
		_kp_grey(n, "pirate", "structure-platform-dock-small", Vector3(-1.5, -0.2, 0), yaw, rr.randf_range(1.2, 1.6), Vector3(0, 0, rr.randf_range(0.3, 0.55)))
		_body(n, Vector3(-1.5, 0, 0), yaw, Vector3(2.4, 1.5, 3.2), "wood", false, 0.08)
	if has & 2:
		var by := rr.randf() * TAU
		var bo := Vector3(rr.randf_range(1.8, 3.2), 0, rr.randf_range(0.5, 2.5))
		_kp_grey(n, "pirate", "boat-row-small", bo + Vector3(0, 0.35, 0), by, 1.0, Vector3(0, 0, PI * 0.55 if rr.randf() < 0.6 else PI * 0.08))
		_body(n, bo, by, Vector3(0.9, 1.6, 2.6), "wood", false, 0.05)
	if has & 4:
		var lean := rr.randf_range(-0.4, 0.4)
		for k in rr.randi_range(3, 6):
			if rr.randf() < 0.25:
				continue   # a length gone under
			_kp_grey(n, "grave", "fence-damaged", Vector3(-4.0 + k * 2.0, 0.0, -2.8 - k * lean), rr.randf_range(-0.25, 0.25) - lean * 0.5, 2.0, Vector3(rr.randf_range(-0.2, 0.2), 0, rr.randf_range(-0.08, 0.08)), NEAR)
	_clutter(n, ["wicker_basket_01", "wooden_bucket_01", "root_cluster_01", "wooden_lantern_01", "old_tyre"], rr.randi_range(1, 3), 4.0)


## A marker of the Order on the heights: a pillar on its plinth (standing, or thrown down beside it), steps
## cut toward it, and a lamp post or two fallen at its foot.
func _order_marker(n: Node3D, land: String) -> void:
	var thrown := rr.randf() < 0.35
	_plinth(n, land, Vector3.ZERO, not thrown)
	if thrown:
		var ob := _kp(n, "grave", "pillar-obelisk", Vector3(rr.randf_range(1.4, 2.0), 0.3, rr.randf_range(-0.5, 0.5)), rr.randf() * TAU, 2.6, Vector3(PI * 0.5, 0, rr.randf_range(-0.1, 0.1)), NEAR)
		if ob:
			_paint_all(ob, _marble_mat())
	var steps := rr.randi_range(1, 4)
	for k in steps:
		_stones(n, land, [[_g(n, Vector3(0, 0, -1.6 - k * 0.5)) + Vector3(0, 0.12, 0), Vector3(1.6 - k * 0.15, 0.24, 0.5), rr.randf_range(-0.05, 0.05)]])
	for k in (2 if rr.randf() < 0.3 else 1):
		var lamp := _kp(n, "grave", "lightpost-single", Vector3(1.6 * (1 - 2 * k), 0.12, -0.8 + rr.randf_range(-0.5, 0.5)), rr.randf() * TAU, 2.0, Vector3(PI * 0.5, 0, 0), NEAR)
		if lamp:
			_paint_all(lamp, _iron_mat())
	if rr.randf() < 0.4:
		_wall(n, land, Vector3(-3.0, 0, 2.6), Vector3(rr.randf_range(0.0, 3.0), 0, 2.8), rr.randf_range(0.6, 1.1))


## One piece alone by the road.
func _lone(n: Node3D, what: String, land: String) -> void:
	match what:
		"cart":
			_cart_tipped(n, Vector3.ZERO, 0.0)
		"wall":
			_wall(n, land, Vector3(-rr.randf_range(2.5, 4.0), 0, 0), Vector3(rr.randf_range(2.5, 4.0), 0, 0), rr.randf_range(0.95, 1.5))
		"wall_sunk":
			_wall(n, land, Vector3(-3.0, 0, 0), Vector3(3.0, 0, 0.4), rr.randf_range(1.6, 1.9), 0.45)
		"cairn":
			_cairn_at(n, land, Vector3.ZERO, rr.randf_range(1.5, 1.8))
		"barrels":
			_barrels(n, Vector3.ZERO, 0.0)
			_stain(n, Vector3(0.4, 0, 0.8), 1.2)
		"plinth":
			_plinth(n, land, Vector3.ZERO)
		"sandbags":
			_sandbag_ring(n, 2.2, -PI * 0.8, -PI * 0.2, 3)
		"crate":
			_kp(n, "scan", "old_military_crate", Vector3.ZERO, 0.0, 1.0, Vector3.ZERO, NEAR)
			_sacks(n, Vector3(0, 0, 1.0), 0.0, 2)
		"barricade":
			_barricade(n, Vector3.ZERO, 0.0)
		"logs":
			_log_stack(n, Vector3.ZERO, 0.0)
		"boat":
			_kp_grey(n, "pirate", "boat-row-small", Vector3(0, 0.35, 0), 0.0, 1.0, Vector3(0, 0, PI * 0.55))
			_body(n, Vector3.ZERO, 0.0, Vector3(0.9, 1.6, 2.6), "wood", false, 0.05)
		"dock":
			_kp_grey(n, "pirate", "structure-platform-dock-small", Vector3(0, -0.2, 0), 0.0, 1.4, Vector3(0, 0, 0.42))
			_body(n, Vector3.ZERO, 0.0, Vector3(2.4, 1.5, 3.2), "wood", false, 0.08)
		"wall_corner":
			var hh := rr.randf_range(1.1, 1.7)
			_wall(n, land, Vector3(-rr.randf_range(2.0, 3.5), 0, 0), Vector3(0, 0, 0), hh)
			_wall(n, land, Vector3(0.35, 0, 0), Vector3(0.35, 0, rr.randf_range(2.0, 3.5)), hh * rr.randf_range(0.6, 1.0))
		"milestone":
			_milestone(n, land, Vector3.ZERO)
		"well":
			_well_head(n, land, Vector3.ZERO)
		"trunk":
			_kp(n, "scan", "dead_tree_trunk_02", Vector3.ZERO, rr.randf() * TAU, rr.randf_range(0.8, 1.2))
		"tyres":
			_barrels(n, Vector3.ZERO, 0.0)
			_clutter(n, ["old_tyre"], rr.randi_range(2, 3), 2.5)
			_clutter(n, ["rusted_wheel_rim_02", "metal_jerrycan", "can_rusted"], rr.randi_range(1, 2), 2.5)
		"stove":
			_kp(n, "scan", "barrel_stove", Vector3.ZERO, rr.randf() * TAU, 1.0, Vector3.ZERO, NEAR)
			_sacks(n, Vector3(0, 0, 1.2), rr.randf_range(-0.4, 0.4), rr.randi_range(1, 2))
			_clutter(n, ["can_rusted", "wooden_bucket_01", "wooden_crate_02"], rr.randi_range(1, 2), 2.0)
		"crates":
			for k in rr.randi_range(2, 4):
				_kp(n, "scan", "old_military_crate" if rr.randf() < 0.5 else "wooden_crate_02", Vector3(rr.randf_range(-1.2, 1.2), 0, rr.randf_range(-0.8, 0.8)), rr.randf() * TAU, 1.0, Vector3.ZERO, NEAR)
			_body(n, Vector3.ZERO, 0.0, Vector3(2.0, 0.6, 1.4), "wood", false, 0.04)
		"stumps":
			for k in rr.randi_range(2, 4):
				_kp(n, "scan", "tree_stump_01", Vector3(rr.randf_range(-2.5, 2.5), 0, rr.randf_range(-2.0, 2.0)), rr.randf() * TAU, rr.randf_range(0.9, 1.4), Vector3.ZERO, NEAR)
			_log_stack(n, Vector3(0, 0, 2.5), rr.randf_range(-0.5, 0.5))


# ------------------------------------------------------------------ parts of sites

## A cart on its side, its bed standing up as a wall of boards: cover, but a rifle round goes through it.
func _cart_tipped(n: Node3D, at: Vector3, yaw: float) -> void:
	_kp_grey(n, "town", "cart-high", at + Vector3(0, 0.15, 0), yaw, 2.4, Vector3(0, 0, PI * 0.5 * rr.randf_range(0.9, 1.0)))
	_body(n, at, yaw, Vector3(0.9, 1.7, 3.2), "wood", false, 0.08)


## Oil drums stood on end, two or three in a row: cover for one kneeling, tin to a round.
func _barrels(n: Node3D, at: Vector3, yaw: float) -> void:
	var k := rr.randi_range(2, 3)
	for i in k:
		var off := Vector3(i * 0.66 - (k - 1) * 0.33, 0, rr.randf_range(-0.05, 0.05)).rotated(Vector3.UP, yaw)
		_kp(n, "scan", "barrel_03", at + off, rr.randf() * TAU, 1.0)
	_body(n, at, yaw + PI * 0.5, Vector3(0.64, 0.93, 0.66 * k), "iron", false, 0.0024)


## Salt sacks stacked in rows, two or three high: salt is as good as sand against a round.
func _sacks(n: Node3D, at: Vector3, yaw: float, high: int) -> void:
	var cols := 4
	var m: Material = WDress.dune_sand(w)
	for row in high:
		for c in cols - (1 if row == high - 1 else 0):
			var off := Vector3((c - (cols - 1) * 0.5) * 0.46 + (0.23 if row % 2 else 0.0), 0, rr.randf_range(-0.04, 0.04)).rotated(Vector3.UP, yaw)
			var sack: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.44, 0.36, 0.62), m, false)
			WDress._own(n, sack)
			sack.position = _g(n, off) + Vector3(0, 0.18 + row * 0.35, 0)
			sack.rotation.y = yaw + rr.randf_range(-0.12, 0.12)
			sack.visibility_range_end = NEAR
	_body(n, at, yaw + PI * 0.5, Vector3(0.7, high * 0.36 + 0.05, cols * 0.46), "earth", true)


## A ring of sandbags from one bearing to another (the site's frame), this many high.
func _sandbag_ring(n: Node3D, r: float, from: float, to: float, high: int) -> void:
	_sandbag_arc(n, Vector3.ZERO, r, from, to, high)


## The same about a centre other than the site's own.
func _sandbag_arc(n: Node3D, c: Vector3, r: float, from: float, to: float, high: int) -> void:
	if to <= from:
		return
	var steps := int(ceil((to - from) * r / 0.85))
	var m: Material = WDress.dune_sand(w)
	for k in steps:
		var a := lerpf(from, to, (k + 0.5) / steps)
		var off := c + Vector3(cos(a), 0, sin(a)) * r
		var g := _g(n, off)
		var hk := high if rr.randf() > 0.15 else maxi(1, high - 1)   # a bag fallen from the top here and there
		for j in hk:
			var bag: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.85, 0.34, 0.5), m, false)
			WDress._own(n, bag)
			bag.position = g + Vector3(0, 0.17 + j * 0.33, 0)
			bag.rotation.y = -a + PI * 0.5 + rr.randf_range(-0.12, 0.12)
			bag.visibility_range_end = FAR
		_body(n, off, -a + PI * 0.5, Vector3(0.88, hk * 0.33 + 0.02, 0.55), "earth", true)


## Small things people left, from this list, about the site's middle: a can, a basket, a tyre. Round things
## lie on their side as often as not. `sink` buries them that far (a caravan's load, half under the sand).
func _clutter(n: Node3D, pool: Array, count: int, reach: float, sink := 0.0) -> void:
	_clutter_at(n, Vector3.ZERO, pool, count, reach, sink)


func _clutter_at(n: Node3D, c: Vector3, pool: Array, count: int, reach: float, sink := 0.0) -> void:
	for k in count:
		var what: String = pool[rr.randi() % pool.size()]
		var a := rr.randf() * TAU
		var at := c + Vector3(cos(a), 0, sin(a)) * rr.randf_range(reach * 0.3, reach)
		var tilt := Vector3.ZERO
		var lift := 0.0
		if what in ROLLS and rr.randf() < 0.45:
			tilt = Vector3(0, 0, PI * 0.5)
			lift = ROLLS[what]
		_kp(n, "scan", what, at + Vector3(0, lift - sink, 0), rr.randf() * TAU, rr.randf_range(0.9, 1.1), tilt, NEAR)


## Things that lie on their side, and how high their middle then sits.
const ROLLS := {"can_rusted": 0.06, "metal_jerrycan": 0.08, "wooden_bucket_01": 0.14, "wicker_basket_01": 0.16, "wooden_lantern_01": 0.1}


## An oil drum down on its side and rolled off. Tin: no cover worth the name, so no body.
func _drum_down(n: Node3D, at: Vector3) -> void:
	_kp(n, "scan", "barrel_03", at + Vector3(0, 0.3, 0), rr.randf() * TAU, 1.0, Vector3(0, 0, PI * 0.5), NEAR)


static var _thorn: StandardMaterial3D
static var _marble: StandardMaterial3D
static var _iron: StandardMaterial3D

func _thorn_mat() -> Material:
	if _thorn == null:
		_thorn = w.mat(Color(0.36, 0.35, 0.24), 0.95, 0.5, 1.2)   # dusty thorn, not a town hedge
	return _thorn


func _marble_mat() -> Material:
	if _marble == null:
		_marble = w.mat(Color(0.74, 0.72, 0.68), 0.6, 0.35, 1.5)   # pale stone, weathered and streaked
	return _marble


func _iron_mat() -> Material:
	if _iron == null:
		_iron = w.mat(Color(0.13, 0.12, 0.11), 0.6, 0.7, 1.0)   # paint gone to rust and soot
	return _iron


## A stack of logs, cut and never carted: three, then two, then one. It stops every round.
func _log_stack(n: Node3D, at: Vector3, yaw: float) -> void:
	for row in 3:
		for c in 3 - row:
			var off := Vector3(0, row * 0.62 + 0.32, (c - (2 - row) * 0.5) * 0.7).rotated(Vector3.UP, yaw)
			_timber(n, at + off - Vector3(1.5, 0, 0).rotated(Vector3.UP, yaw), at + off + Vector3(1.5, 0, 0).rotated(Vector3.UP, yaw), 0.33, true, true)
	_body(n, at, yaw, Vector3(3.0, 1.75, 1.9), "wood", false)


## A deadfall laid across a path: two logs one on another, no thicker than one log. It stops a pistol round;
## a rifle round comes through it weaker.
func _barricade(n: Node3D, at: Vector3, yaw: float) -> void:
	for row in 2:
		_timber(n, at + Vector3(-1.3, row * 0.55 + 0.28, 0).rotated(Vector3.UP, yaw), at + Vector3(1.3, row * 0.55 + 0.28, 0).rotated(Vector3.UP, yaw), 0.28, true, true)
	_kp(n, "scan", "dry_branches_medium_01", at + Vector3(0.4, 0.9, 0.2), rr.randf() * TAU, 1.6, Vector3.ZERO, NEAR)
	_body(n, at, yaw, Vector3(2.6, 1.15, 0.55), "wood", false)


## The charcoal mound: a low dome of turf over the stacked wood, sticks showing where the turf fell in.
## Earth: it stops every round.
func _charcoal_mound(n: Node3D, at: Vector3) -> void:
	var g := _g(n, at)
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.1
	sm.height = 3.0
	sm.radial_segments = 14
	sm.rings = 7
	dome.mesh = sm
	dome.material_override = _soot_mat()
	dome.position = g + Vector3(0, -0.15, 0)
	dome.scale = Vector3(1.0, 0.6, 1.0)
	dome.visibility_range_end = FAR
	n.add_child(dome)
	for k in 4:
		var a := rr.randf() * TAU
		_kp(n, "scan", "dry_branches_medium_01", at + Vector3(cos(a) * 1.3, 0.5, sin(a) * 1.3), a, 1.2, Vector3(0.4, 0, 0), NEAR)
	_round_body(n, at, 1.8, 1.4, "earth", true)


static var _soot: StandardMaterial3D

## Sooted turf for the mound: black-brown earth with ash on it.
func _soot_mat() -> Material:
	if _soot == null:
		_soot = w.mat(Color(0.16, 0.13, 0.11), 1.0, 0.55, 0.6)
	return _soot


## A round well-head of laid stone with its two posts and beam, the bucket still on its hook. Kneeling cover.
func _well_head(n: Node3D, land: String, at: Vector3) -> void:
	var g := _g(n, at)
	var blocks: Array = []
	for c in 2:
		for j in 9:
			var a := TAU * j / 9.0 + c * 0.35
			blocks.append([g + Vector3(cos(a) * 0.85, 0.24 + c * 0.46, sin(a) * 0.85), Vector3(0.36, 0.46, 0.62), -a])
	_stones(n, land, blocks)
	for x in [-1.0, 1.0]:
		_timber(n, at + Vector3(x, 0.0, 0), at + Vector3(x, 2.0, 0), 0.08)
	_timber(n, at + Vector3(-1.15, 1.95, 0), at + Vector3(1.15, 1.95, 0), 0.07)
	_kp(n, "scan", "wooden_bucket_01", at + Vector3(0.1, 1.2, 0), 0.0, 1.0, Vector3.ZERO, NEAR)
	_round_body(n, at, 1.05, 0.95, "stone", true)


## A milestone: an upright stone with a carved face toward the road. Kneeling cover for one.
func _milestone(n: Node3D, land: String, at: Vector3) -> void:
	var g := _g(n, at)
	_stones(n, land, [[g + Vector3(0, 0.6, 0), Vector3(0.55, 1.25, 1.0), 0.0], [g + Vector3(0, 1.28, 0), Vector3(0.5, 0.16, 0.85), 0.0]])
	_body(n, at, 0.0, Vector3(0.55, 1.3, 1.6), "stone", true)


## The Order's gilded pillar on a stone plinth: the plinth is cover for one kneeling.
func _plinth(n: Node3D, land: String, at: Vector3, standing := true) -> void:
	var g := _g(n, at)
	_stones(n, land, [[g + Vector3(0, 0.5, 0), Vector3(1.8, 1.0, 1.8), 0.0], [g + Vector3(0, 1.08, 0), Vector3(1.4, 0.18, 1.4), 0.0]])
	_body(n, at, 0.0, Vector3(1.8, 1.0, 1.8), "stone", true)
	if not standing:
		return
	var ob := _kp(n, "grave", "pillar-obelisk", at + Vector3(0, 1.15, 0), 0.0, 2.6)
	if ob:
		_paint_all(ob, _marble_mat())
	var gold: Material = w.mat(Color(0.85, 0.66, 0.24), 0.35, 0.2, 0.5, 0.9)
	var band: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.5, 0.08, 0.5), gold, false)
	WDress._own(n, band)
	band.position = g + Vector3(0, 2.0, 0)


## The bead post of a way station: a stake with a cord of pilgrims' beads, most of them gone.
func _bead_post(n: Node3D, at: Vector3) -> void:
	_timber(n, at, at + Vector3(rr.randf_range(-0.08, 0.08), 1.5, 0), 0.06)
	var g := _g(n, at)
	var bead: Material = w.mat(Color(0.72, 0.34, 0.22), 0.5, 0.1, 0.5)
	for k in rr.randi_range(3, 6):
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.035
		sp.height = 0.07
		sp.radial_segments = 6
		sp.rings = 3
		mi.mesh = sp
		mi.material_override = bead
		mi.position = g + Vector3(0.16 * cos(k * 0.9), 1.1 - k * 0.07, 0.16 * sin(k * 0.9))
		mi.visibility_range_end = 60.0
		n.add_child(mi)


## A length of timber from a to b (the site's frame, heights above the ground there): a post, a beam, a log.
## Weathered grey-brown wood, its grain run along it; a log has its bark darker and its cut ends pale.
func _timber(n: Node3D, a: Vector3, b: Vector3, r: float, lying := false, log := false) -> void:
	var ga := _g(n, a) + Vector3(0, a.y, 0)
	var gb := _g(n, b) + Vector3(0, b.y, 0)
	if lying:
		gb.y = ga.y + (b.y - a.y)   # laid level, at its own height above where it starts
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * rr.randf_range(0.85, 0.95)
	cm.bottom_radius = r
	cm.height = ga.distance_to(gb)
	cm.radial_segments = 9 if log else 6
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = _bark_mat() if log else _grey_wood()
	mi.position = (ga + gb) * 0.5
	var up := (gb - ga).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(side, up, side.cross(up)).orthonormalized()
	mi.visibility_range_end = FAR if log else NEAR
	n.add_child(mi)


static var _bark: StandardMaterial3D
static var _grey: StandardMaterial3D

func _bark_mat() -> Material:
	if _bark == null:
		_bark = w.mat(Color(0.3, 0.25, 0.2), 0.95, 0.6, 1.4)
	return _bark


func _grey_wood() -> Material:
	if _grey == null:
		_grey = w.mat(Color(0.42, 0.38, 0.33), 0.9, 0.5, 2.0)
	return _grey


## A rag on a post: madder red once, faded.
func _rag(n: Node3D, at: Vector3) -> void:
	var g := _g(n, Vector3(at.x, 0, at.z))
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.7, 0.4)
	q.mesh = qm
	var m: StandardMaterial3D = w.mat(Color(0.62, 0.3, 0.24), 1.0, 0.4, 0.8)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material_override = m
	q.position = g + Vector3(0, at.y, 0)
	q.visibility_range_end = NEAR
	n.add_child(q)


## The black stain of what leaked from the drums, soaked into the ground.
func _stain(n: Node3D, at: Vector3, r: float) -> void:
	var g := _g(n, at)
	var d := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	cm.radial_segments = 12
	d.mesh = cm
	d.material_override = w.mat(Color(0.07, 0.06, 0.05), 0.8, 0.5, 0.7)
	d.position = g + Vector3(0, 0.03, 0)
	d.scale = Vector3(1.0, 1.0, rr.randf_range(0.55, 0.85))
	d.visibility_range_end = NEAR
	n.add_child(d)


## A sand drift heaped against a sunk wagon.
func _drift(n: Node3D, at: Vector3, yaw: float) -> void:
	var g := _g(n, at)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.6
	sm.height = 1.6
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = WDress.dune_sand(w)
	mi.position = g + Vector3(0, -0.2, 0)
	mi.rotation.y = yaw
	mi.scale = Vector3(0.8, 0.5, 2.0)
	mi.visibility_range_end = FAR
	n.add_child(mi)


## The clay face set on a sill: a fired tile with the last face Speeb saw scratched in it.
func _clay_face(n: Node3D, at: Vector3) -> void:
	var g := _g(n, Vector3(at.x, 0, at.z))
	var tile: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.26, 0.26, 0.04), w.mat(Color(0.66, 0.4, 0.28), 0.9, 0.3, 2.0), false)
	WDress._own(n, tile)
	tile.position = Vector3(at.x, g.y + at.y + 0.13, at.z)
	tile.rotation = Vector3(-0.15, rr.randf_range(-0.2, 0.2), 0)
	tile.visibility_range_end = 60.0
