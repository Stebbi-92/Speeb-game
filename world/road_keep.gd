class_name WRoadKeep
extends RefCounted
## What stands on or by the old roads, that those who walk them go round (0.53 playtest: Orla's Long Line drove
## through a tomb, and the Sweetwater Mariachi walked through a pilgrim's base built across the road): the ruins, and
## every base, taken as a ring about its pieces. round() pushes a place on the road out to the edge of any of them,
## so a line of walkers or wagons bows round it and back onto the road. Each machine its own, from the world alone.

const RUIN_KEEP := 10.0   ## paces kept from a ruin's middle
const BASE_PAD := 4.0     ## paces kept from a base's outermost piece
const JOIN := 14.0        ## pieces within this of one another are one base

static var _rings: Array = []   ## [Vector2 centre, radius]
static var _key := ""


## p (a place on the road, flat) moved out of whatever stands there.
static func round(w, p: Vector2) -> Vector2:
	_refresh(w)
	# (0.53 bench: every walker of every road band asked this every frame, of every ruin in the land, ~0.4 ms a
	# frame in a raid. Now only the rings near enough to matter are looked at, in the same order, so the answer is
	# the same; past the margin, which no push reaches in practice, the whole list as before)
	var near: Array = _cells.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), [])
	var p0 := p
	for i in 2:   # (twice: out of one ring may be into another beside it)
		for rg in near:
			var c: Vector2 = rg[0]
			var r: float = rg[1]
			var off := p - c
			var d := off.length()
			if d < r:
				p = c + (off / d if d > 0.01 else Vector2(1, 0)) * r
				if p.distance_to(p0) > _margin * 0.5:
					return _round_all(p0)
	return p


static func _round_all(p: Vector2) -> Vector2:
	for i in 2:
		for rg in _rings:
			var c: Vector2 = rg[0]
			var r: float = rg[1]
			var off := p - c
			var d := off.length()
			if d < r:
				p = c + (off / d if d > 0.01 else Vector2(1, 0)) * r
	return p


const CELL := 96.0
static var _cells := {}      ## cell -> the rings (in _rings' order) that reach within _margin of it
static var _margin := 0.0


static func _index() -> void:
	_cells = {}
	var rmax := 0.0
	for rg in _rings:
		rmax = maxf(rmax, float(rg[1]))
	_margin = rmax * 4.0
	for rg in _rings:
		var c: Vector2 = rg[0]
		var reach := float(rg[1]) + _margin
		for cx in range(floori((c.x - reach) / CELL), floori((c.x + reach) / CELL) + 1):
			for cy in range(floori((c.y - reach) / CELL), floori((c.y + reach) / CELL) + 1):
				if not _cells.has(Vector2i(cx, cy)):
					_cells[Vector2i(cx, cy)] = []
				_cells[Vector2i(cx, cy)].append(rg)


static func _refresh(w) -> void:
	var pcs: Dictionary = w.get("pieces") if w.get("pieces") != null else {}
	var key := "%d:%d:%d" % [w.get_instance_id(), (w.ruins as Array).size(), pcs.size()]
	if key == _key:
		return
	_key = key
	_rings = []
	for r in w.ruins:
		if r.has("isle") or r.has("far"):
			continue
		_rings.append([Vector2((r.pos as Vector3).x, (r.pos as Vector3).z), RUIN_KEEP])
	# The bases: the pieces joined where they stand within JOIN of one another, each group a ring about them
	var pts: Array = []
	for pid in pcs:
		var q = pcs[pid].pos
		pts.append(Vector2(q.x, q.z) if q is Vector3 else Vector2(q.x, q.y))
	var group := []
	group.resize(pts.size())
	group.fill(-1)
	var n_groups := 0
	for i in pts.size():
		if group[i] >= 0:
			continue
		group[i] = n_groups
		var todo := [i]
		while not todo.is_empty():
			var a: int = todo.pop_back()
			for j in pts.size():
				if group[j] < 0 and (pts[a] as Vector2).distance_to(pts[j]) < JOIN:
					group[j] = n_groups
					todo.append(j)
		n_groups += 1
	for g in n_groups:
		var sum := Vector2.ZERO
		var n := 0
		for i in pts.size():
			if group[i] == g:
				sum += pts[i]
				n += 1
		var c := sum / float(n)
		var far := 0.0
		for i in pts.size():
			if group[i] == g:
				far = maxf(far, c.distance_to(pts[i]))
		_rings.append([c, far + BASE_PAD])
	_index()
