class_name WWalkGrid
extends RefCounted
## Where a town's folk can walk: a grid of half-metre cells over each settlement, each open or shut by what
## stands on it (a house, a cart, a stall's post, a bench), and the way between two points found on it
## (AStarGrid2D, in the engine), so the folk walk round what stands in a town instead of into it and out again.
##
## Cheap by design (the frame budget, and the physics time that rose in the raid benchmark):
##   - a cell is asked about once, by one shape query, when the grid about it is first needed: a tile of 8 m at a
##     time, at most one tile a frame, only the tiles within reach of a pilgrim in that settlement;
##   - after that, finding a way and looking along one are lookups in the grid alone: no rays, no physics;
##   - a tile not yet asked about counts as open, so a walker there goes on as before (WSteer's look ahead).
## What moves (the folk, the named, a pilgrim) is not in the grid; the folk step apart from one another as they
## walk (WSteer.apart). Nothing here is saved: every grid is built again from what stands in the town.

const CELL := 0.5           ## metres a cell
const TILE := 16            ## cells a tile (8 m: under a millisecond a frame to ask about)
const LOW := 0.3            ## a cell is shut by anything solid from this high above the land...
const HIGH := 1.6           ## ...to this (a walker's knee to above their head: steps, rugs and the land are not)
const ROOM := 0.45          ## and that near the cell's middle (a walker's half width, and half a cell, as a walker
                            ## may be anywhere in one): ways keep this clear
const REACH := 40.0         ## tiles within this of a pilgrim are asked about
const MARGIN := 8.0         ## the grid reaches this far beyond the settlement's wall

static var _grids := {}     ## settlement key -> {astar, origin (world xz of cell 0,0), size, done: {tile: true}, w}
static var _frame := -1
static var built_tiles := 0  ## (testing aid) tiles asked about so far
static var last_tile_us := 0 ## (testing aid) what the last tile took


## The grid over settlement k, made the first time it is asked for (no cell asked about yet).
static func of(w, k: String) -> Dictionary:
	if _grids.has(k):
		var g0: Dictionary = _grids[k]
		if is_instance_valid(g0.w) and g0.w == w:
			return g0
	var c: Vector3 = w.gpos(WPlaces.spos(k))
	var r: float = float(WPlaces.SETTLEMENTS[k].radius) + MARGIN
	var n := int(ceil(r * 2.0 / CELL / TILE)) * TILE
	var a := AStarGrid2D.new()
	a.region = Rect2i(0, 0, n, n)
	a.cell_size = Vector2.ONE * CELL
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	a.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	a.update()
	var g := {"astar": a, "origin": Vector2(c.x - n * CELL * 0.5, c.z - n * CELL * 0.5), "size": n, "done": {}, "w": w, "k": k}
	_grids[k] = g
	return g


## The settlement a point is in (within its wall and the margin), or "".
static func town_at(w, p: Vector3) -> String:
	for k in WPlaces.SETTLEMENTS:
		var c: Vector2 = WPlaces.spos(k)
		var gp: Vector3 = w.gpos(c)
		if Vector2(p.x - gp.x, p.z - gp.z).length() < float(WPlaces.SETTLEMENTS[k].radius) + MARGIN:
			return k
	return ""


## Once a frame (whoever of the folk asks first): ask about the next tile near a pilgrim that is not yet known.
static func pump(w) -> void:
	var f := Engine.get_process_frames()
	if f == _frame or w == null or not w.is_inside_tree():
		return
	_frame = f
	var eyes: Array = []
	if w.has_method("targets"):
		for t in w.targets():
			eyes.append((t as Node3D).global_position)
	elif w.get("player") != null:
		eyes.append(w.player.global_position)
	for e in eyes:
		var k := town_at(w, e)
		if k == "":
			continue
		var g := of(w, k)
		var best := Vector2i(-1, -1)
		var bd := INF
		var et := _cell(g, e) / TILE
		var span := int(ceil(REACH / (CELL * TILE)))
		var tiles: int = int(g.size) / TILE
		for tx in range(maxi(0, et.x - span), mini(tiles, et.x + span + 1)):
			for tz in range(maxi(0, et.y - span), mini(tiles, et.y + span + 1)):
				var t := Vector2i(tx, tz)
				if (g.done as Dictionary).has(t):
					continue
				var d := Vector2(t - et).length()
				if d < bd:
					bd = d
					best = t
		if best.x >= 0:
			_ask_tile(w, g, best)
			return   # (one tile a frame, for all the pilgrims)


## Every cell of a tile asked about: shut where something solid stands in it (one shape query a cell).
static func _ask_tile(w, g: Dictionary, t: Vector2i) -> void:
	var t0 := Time.get_ticks_usec()
	g.done[t] = true
	var a: AStarGrid2D = g.astar
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(ROOM * 2.0, HIGH - LOW, ROOM * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	for ix in TILE:
		for iz in TILE:
			var cell := Vector2i(t.x * TILE + ix, t.y * TILE + iz)
			var p := centre(g, cell)
			var gy: float = w.terrain.height_at(p.x, p.y)
			q.transform = Transform3D(Basis(), Vector3(p.x, gy + (LOW + HIGH) * 0.5, p.y))
			var shut := false
			for hit in space.intersect_shape(q, 6):
				if not _passable(hit.collider):
					shut = true
					break
			a.set_point_solid(cell, shut)
	built_tiles += 1
	last_tile_us = Time.get_ticks_usec() - t0


## Whether a body a cell meets is no bar to walking: one of the folk or the named (they move), a pilgrim, a
## built floor (walked up onto), a door that opens.
static func _passable(o) -> bool:
	if not (o is Node) or not is_instance_valid(o):
		return true
	var n := o as Node
	if n.has_meta("floor") or n.has_meta("door") or n.has_meta("person"):
		return true
	var p := n.get_parent()
	return p is WTownsfolk or p is CharacterBody3D or n is CharacterBody3D or (p != null and p.has_meta("person"))


static func _cell(g: Dictionary, p: Vector3) -> Vector2i:
	var o: Vector2 = g.origin
	return Vector2i(floori((p.x - o.x) / CELL), floori((p.z - o.y) / CELL))


## A cell's middle, in the world (x, z).
static func centre(g: Dictionary, cell: Vector2i) -> Vector2:
	var o: Vector2 = g.origin
	return o + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


static func _inside(g: Dictionary, cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < int(g.size) and cell.y < int(g.size)


## Whether the grid has been asked about where p is.
static func known(g: Dictionary, p: Vector3) -> bool:
	var cell := _cell(g, p)
	return _inside(g, cell) and (g.done as Dictionary).has(cell / TILE)


## Whether a point is open ground (true where the grid is not known there).
static func open_at(g: Dictionary, p: Vector3) -> bool:
	var cell := _cell(g, p)
	if not _inside(g, cell):
		return true
	return not (g.astar as AStarGrid2D).is_point_solid(cell)


## The open cell nearest p, within `reach` metres, or (-1, -1).
static func _near_open(g: Dictionary, p: Vector3, reach := 2.0) -> Vector2i:
	var c0 := _cell(g, p)
	var a: AStarGrid2D = g.astar
	if _inside(g, c0) and not a.is_point_solid(c0):
		return c0
	var rr := int(ceil(reach / CELL))
	for r in range(1, rr + 1):
		var best := Vector2i(-1, -1)
		var bd := INF
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var cc := c0 + Vector2i(dx, dz)
				if _inside(g, cc) and not a.is_point_solid(cc):
					var d := Vector2(dx, dz).length()
					if d < bd:
						bd = d
						best = cc
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


## The middle of the open cell nearest p (within reach metres), in the world, or Vector3.INF.
static func nearest_open(g: Dictionary, p: Vector3, reach := 2.0) -> Vector3:
	var cell := _near_open(g, p, reach)
	if cell.x < 0:
		return Vector3.INF
	var cxz := centre(g, cell)
	return Vector3(cxz.x, p.y, cxz.y)


## Whether the straight way from a to b keeps to open cells (lookups only; unknown cells count as open).
static func line_open(g: Dictionary, a: Vector3, b: Vector3) -> bool:
	var ca := _cell(g, a)
	var cb := _cell(g, b)
	var n := maxi(absi(cb.x - ca.x), absi(cb.y - ca.y))
	if n == 0:
		return open_at(g, a)
	var ast: AStarGrid2D = g.astar
	for i in n + 1:
		var f := float(i) / n
		var cell := Vector2i(roundi(lerpf(ca.x, cb.x, f)), roundi(lerpf(ca.y, cb.y, f)))
		if _inside(g, cell) and ast.is_point_solid(cell):
			return false
	return true


## The way from a to b round what stands between, as points to walk (not a, but b last), straightened where the
## grid allows; [] when the grid is not known along it, or there is no way (the walker goes on as before), and
## [b] when the straight way is open.
static func way(g: Dictionary, a: Vector3, b: Vector3) -> Array:
	if not known(g, a) or not known(g, b):
		return []
	if line_open(g, a, b):
		return [b]
	var ca := _near_open(g, a)
	var cb := _near_open(g, b)
	if ca.x < 0 or cb.x < 0:
		return []
	var ast: AStarGrid2D = g.astar
	var ids: Array[Vector2i] = ast.get_id_path(ca, cb)
	if ids.size() < 2:
		return []
	# Straightened: from each point on, the furthest one still in plain sight on the grid
	var pts: Array = []
	for id in ids:
		var cxz := centre(g, id)
		pts.append(Vector3(cxz.x, 0.0, cxz.y))
	var out: Array = []
	var i := 0
	var from := Vector3(a.x, 0.0, a.z)
	while i < pts.size() - 1:
		var j := pts.size() - 1
		while j > i + 1 and not line_open(g, from, pts[j]):
			j -= 1
		out.append(pts[j])
		from = pts[j]
		i = j
	# (the last cell's middle is replaced by the point itself: a door's step, a stall's front)
	if not out.is_empty():
		out.pop_back()
	var w = g.w
	for k in out.size():
		var p: Vector3 = out[k]
		p.y = w.terrain.height_at(p.x, p.z)
		out[k] = p
	out.append(b)
	return out


## Forget every grid (a new world, or the town changed under it: something built or torn down there).
static func clear() -> void:
	_grids.clear()


## Forget the tiles of a grid about a point, so they are asked about again (a camp's wall put up in a town).
static func dirty(p: Vector3, reach := 4.0) -> void:
	for k in _grids:
		var g: Dictionary = _grids[k]
		if not is_instance_valid(g.w):
			continue
		for dx in [-reach, 0.0, reach]:
			for dz in [-reach, 0.0, reach]:
				var cell := _cell(g, p + Vector3(dx, 0, dz))
				if _inside(g, cell):
					(g.done as Dictionary).erase(cell / TILE)
