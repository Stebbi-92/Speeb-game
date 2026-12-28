class_name WCoverSpots
extends RefCounted
## Ready-made places to hide behind the solid things of the waste: for each piece of cover (a wall, a tipped
## cart, a stone, a stack of sacks), a spot on each of its sides that is wide enough to hide behind, facing in
## to it, with the piece's height. A foe that wants cover, one treating a wound or one dragging a friend asks
## near(): it finds cover that a ring of rays would miss, without casting any. The spots are gathered once,
## from every body marked with what it is made of (Calibres.mark), and a spot whose piece is gone (cut down,
## burnt, taken away) drops out.

const GROUP := "cover_stuff"
const CELL := 16.0        ## the grid the spots are kept in (m)
const OFF := 0.6          ## how far out from a side its spot stands (a man's half-width and a little)
const WIDE := 1.5         ## a side narrower than this hides no one (and the foes' seven tries miss it)
const LOW := 0.9          ## below this it hides no one, even kneeling
const MOST_SIZE := 14.0   ## bigger than this across (a building, a skyline stone) and the rays do it better
const HIDES := 0.55       ## how square a spot must face the danger: cos of about 57 degrees

## cell -> [[at, face (toward the piece, flat), h, shape], ...]
static var _cells := {}
static var _built := false
static var count := 0


## Forget every spot (a new world): they are gathered again when next asked for.
static func clear() -> void:
	_cells.clear()
	_built = false
	count = 0


## The nearest spot within `most` metres of `pos` that hides from `from`: {"at": its place on the ground,
## "h": how tall the cover is there (1.4 m and up hides a man standing, 0.9 to 1.4 m one kneeling)}, or
## Vector3.INF when there is none. min_h: leave out what is lower than this (1.4 for a gunman who stands).
static func near(pos: Vector3, from: Vector3, most: float, min_h := LOW):
	if not _built:
		gather()
	var best = Vector3.INF
	var bd := most * most
	var c0 := _cell(pos - Vector3(most, 0, most))
	var c1 := _cell(pos + Vector3(most, 0, most))
	for cx in range(c0.x, c1.x + 1):
		for cz in range(c0.y, c1.y + 1):
			var list = _cells.get(Vector2i(cx, cz))
			if list == null:
				continue
			for s in list:
				var at: Vector3 = s[0]
				var d := Vector2(at.x - pos.x, at.z - pos.z).length_squared()
				if d >= bd or float(s[2]) < min_h:
					continue
				var to := Vector3(from.x - at.x, 0, from.z - at.z)
				if to.length() < 2.0 or (s[1] as Vector3).dot(to.normalized()) < HIDES:
					continue
				var cs = s[3]
				if not is_instance_valid(cs) or (cs as CollisionShape3D).disabled or not (cs as Node).is_inside_tree():
					continue
				bd = d
				best = {"at": at, "h": float(s[2])}
	return best


static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))


## Gathers the spots about every marked body in the world (once, when first asked; again after clear()).
static func gather() -> void:
	_built = true
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for body in tree.get_nodes_in_group(GROUP):
		if not body is CollisionObject3D or not (body as Node).is_inside_tree():
			continue
		for cs in (body as Node).get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape != null:
				add_shape(cs)


## The spots on the four sides of one shape, in its own frame (a turned box keeps its spots square to it).
static func add_shape(cs: CollisionShape3D) -> void:
	var sh: Shape3D = cs.shape
	var bb: AABB
	if sh is BoxShape3D:
		bb = AABB(-(sh as BoxShape3D).size * 0.5, (sh as BoxShape3D).size)
	elif sh is CylinderShape3D:
		var r := (sh as CylinderShape3D).radius
		var h := (sh as CylinderShape3D).height
		bb = AABB(Vector3(-r, -h * 0.5, -r), Vector3(r * 2.0, h, r * 2.0))
	else:
		var dm := sh.get_debug_mesh()
		if dm == null:
			return
		bb = dm.get_aabb()
	var tr := cs.global_transform
	var sc := tr.basis.get_scale()
	var up := absf(tr.basis.y.normalized().y)
	if up < 0.8:
		return   # lying on its side as drawn: its frame's up is not the world's (a cart tipped over still has a box)
	var size := Vector3(bb.size.x * sc.x, bb.size.y * sc.y, bb.size.z * sc.z)
	if maxf(size.x, size.z) > MOST_SIZE:
		return
	var h := size.y
	if h < LOW:
		return
	var mid := tr * bb.get_center()
	var foot_y := mid.y - h * 0.5
	var ax := tr.basis.x.normalized()
	var az := tr.basis.z.normalized()
	ax.y = 0.0
	az.y = 0.0
	ax = ax.normalized()
	az = az.normalized()
	# A side of the box: its outward normal, half the box's depth that way, and how wide it is along
	for side in [[ax, size.x * 0.5, size.z], [-ax, size.x * 0.5, size.z], [az, size.z * 0.5, size.x], [-az, size.z * 0.5, size.x]]:
		if float(side[2]) < WIDE:
			continue
		var n: Vector3 = side[0]
		var at := Vector3(mid.x, foot_y, mid.z) + n * (float(side[1]) + OFF)
		_add(at, -n, h, cs)


static func _add(at: Vector3, face: Vector3, h: float, cs: Object) -> void:
	var key := _cell(at)
	if not _cells.has(key):
		_cells[key] = []
	(_cells[key] as Array).append([at, face, h, cs])
	count += 1
