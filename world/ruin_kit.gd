class_name WRuinKit
extends RefCounted
## The shells of the waste's ruins, tombs, keeps and camps, drawn in code from the towns' own kits (WTownKit: the
## same painted stone, slate, trim sheet and awning cloth the houses are built of), as the farmsteads and lone houses
## are (WShells). Nothing bought is left in them: the fallen concrete heaps (a CC-BY scan) and the old castle kit's
## towers, walls and crypts are gone.
##
## Each shell is one mesh of a few surfaces (stone, slate, trim, cloth) and a body of boxes, so a whole tower is one
## draw for each surface. Ruins show what they were (art bible, section 6): a fallen tower keeps its window shapes,
## its floor beams' stubs and its quoins; a heap of a later building keeps a wall with its window in it.
##
## A ruin's stone is its land's: the ash's grey ashlar is Saint Hesk's, the dunes' mud brick Shadewell's, the salt's
## blocks Cinderwick's, the forest's pale stone Last Light's, the basalt's coal-stone Ember Hollow's, the marsh's dark
## rubble Gallowmere's. Roofs that still stand are Saint Hesk's grey slate.
##
## The kits' pictures are the towns' own files, but these materials are the ruins' own: each kit's pictures are held
## while the player is near a shell built of it, and let go (wearing the pictures' mean colour) when not, as the
## towns' are (WTownKit.stream), so a ruin far from any town still shows its stone up close.

const LAND_KIT := {"ash": "hesk", "dunes": "shadewell", "salt": "cinderwick", "forest": "lastlight", "basalt": "emberhollow", "marsh": "gallowmere"}
const SLATE := "hesk"     ## the roofs' kit
const CLOTH := "shop"     ## the tents' (the shops' awning cloth)
const FAR := 650.0        ## a shell is drawn to this far (a tower is a landmark)
const U := 4.0            ## metres of stone across a wall picture (as WTownKit._wall)
const NEAR_ON := 320.0    ## a kit's pictures are taken up when the player comes this near a shell of it...
const NEAR_OFF := 420.0   ## ...and let go past this

static var _mats := {}    ## "kit/part" -> ORMMaterial3D
static var _users := {}   ## kit -> the places (x, z) of the shells built of it
static var _on := {}      ## kit -> whether its pictures are on
static var _wait := {}    ## kit -> the paths asked of the loader's threads
static var _dropped: Array = []   ## paths asked for and then not wanted: taken once in, and let go (as WTownKit's)
static var built := {}    ## (for the checks) how many shells of each kind were drawn
static var bodies: Array = []   ## (for the checks) [kind, body] of each shell drawn
static var meshes: Array = []   ## (for the checks and pictures) [kind, mesh instance] of each
static var _floors := {}        ## a 16 m square of the world -> the roofed floors over it: [world to floor's own, half size]
const FLOOR_CELL := 16.0


# ------------------------------------------------------------------ the materials

## A kit's wall picture: Saint Hesk's is its dressed stone (its "wall" is limewash), the rest their own.
static func wall_part(kit: String) -> String:
	return "stone" if kit == "hesk" else "wall"


static func kit_of(land: String) -> String:
	return str(LAND_KIT.get(land, "hesk"))


static func _mat(kit: String, part: String) -> ORMMaterial3D:
	var key := kit + "/" + part
	if _mats.has(key):
		return _mats[key]
	var m := ORMMaterial3D.new()
	m.normal_enabled = true
	m.vertex_color_use_as_albedo = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_color = WTownKit.MEAN.get(kit, {}).get(part, Color(0.55, 0.53, 0.5))
	_mats[key] = m
	return m


## The surfaces of a shell: its walls and trim of `kit`, its roof of the slate kit, its cloth of the awnings'.
static func mats(kit: String) -> Dictionary:
	return {"wall": _mat(kit, wall_part(kit)), "trim": _mat(kit, "trim"), "roof": _mat(SLATE, "roof"), "cloth": _mat(CLOTH, "cloth")}


static func _parts_of(kit: String) -> Array:
	var out: Array = []
	for key in _mats:
		if str(key).begins_with(kit + "/"):
			out.append(str(key).get_slice("/", 1))
	return out


static func _note(kit: String, at: Vector2) -> void:
	if not _users.has(kit):
		_users[kit] = []
	_users[kit].append(at)


## Once a second, from the waste (at: the player's x and z): each kit's pictures held while a shell of it is near.
static func stream(at: Vector2) -> void:
	if not _dropped.is_empty():
		var still: Array = []
		for p in _dropped:
			if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				still.append(p)
			else:
				ResourceLoader.load_threaded_get(p)
		_dropped = still
	var kits: Array = _users.keys()
	for kit in _on:
		if not kit in kits:
			kits.append(kit)
	for kit in kits:
		var near := INF
		for p in _users.get(kit, []):
			near = minf(near, at.distance_squared_to(p))
		near = sqrt(near)
		var on: bool = _on.get(kit, false) or _wait.has(kit)
		var want := near < (NEAR_OFF if on else NEAR_ON)
		if want and not _on.get(kit, false):
			_take_up(kit)
		elif not want and on:
			if _wait.has(kit):
				_dropped.append_array(_wait[kit])
			_wait.erase(kit)
			for part in _parts_of(kit):
				var m: ORMMaterial3D = _mats[kit + "/" + part]
				m.albedo_texture = null
				m.normal_texture = null
				m.orm_texture = null
				m.albedo_color = WTownKit.MEAN.get(kit, {}).get(part, Color(0.55, 0.53, 0.5))
			_on[kit] = false


static func _take_up(kit: String, now := false) -> void:
	if not _wait.has(kit):
		var paths: Array = []
		for part in _parts_of(kit):
			for kind in ["albedo", "normal", "orm"]:
				var p: String = WTownKit.TEX % [kit, part, kind]
				if not now:
					ResourceLoader.load_threaded_request(p)
				paths.append(p)
		_wait[kit] = paths
		if not now:
			return
	if not now:
		for p in _wait[kit]:
			if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
	for part in _parts_of(kit):
		var m: ORMMaterial3D = _mats[kit + "/" + part]
		var tex: Array = []
		for kind in ["albedo", "normal", "orm"]:
			var p: String = WTownKit.TEX % [kit, part, kind]
			tex.append(load(p) if now else ResourceLoader.load_threaded_get(p))
		m.albedo_texture = tex[0]
		m.normal_texture = tex[1]
		m.orm_texture = tex[2]
		m.albedo_color = Color.WHITE
	_wait.erase(kit)
	_on[kit] = true


## Every kit's pictures on at once (for pictures and the checks).
static func hold_all() -> void:
	for kit in _users:
		_wait.erase(kit)
		_take_up(kit, true)


## A new world: no shells yet (the materials are kept, their pictures let go until a shell is near again).
static func reset() -> void:
	_users.clear()
	built.clear()
	bodies.clear()
	meshes.clear()
	_floors.clear()


# ------------------------------------------------------------------ a shell

## A shell begun: its mesh's surfaces and its body, in `kit`'s stone (its colour, a little of its own).
static func begin(kit: String, rr: RandomNumberGenerator, kind := "shell") -> Dictionary:
	var m := WTownKit.Mesher.new(["wall", "roof", "trim", "cloth"], float(WTownKit.STYLE.get(kit, {"vh": 5.0}).vh))
	var tint := Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.12))
	m.col = tint
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	return {"m": m, "body": body, "kit": kit, "rr": rr, "col": tint, "kind": kind, "ph": rr.randf() * TAU}


## The shell put down under parent at a local spot (turned by yaw): its mesh and its body.
static func finish(s: Dictionary, parent: Node3D, local := Vector3.ZERO, yaw := 0.0, name := "Shell") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = (s.m as WTownKit.Mesher).commit(mats(s.kit), true)
	mi.name = name
	mi.position = local
	mi.rotation.y = yaw
	mi.visibility_range_end = FAR
	mi.set_meta("keep_apart", true)   # (its own few surfaces already; its pictures stream with the ruins' kits)
	parent.add_child(mi)
	var body: StaticBody3D = s.body
	if body.get_child_count() > 0:
		body.position = local
		body.rotation.y = yaw
		Calibres.mark_as(body, "stone", true)   # dressed stone: rounds come only through its gaps and windows
		parent.add_child(body)
		bodies.append([str(s.kind), body])
	else:
		body.free()
	var at := (parent.global_transform if parent.is_inside_tree() else parent.transform) * Transform3D(Basis(Vector3.UP, yaw), local)
	for f in s.get("floors", []):
		_floor_add(at * (f[0] as Transform3D), f[1])
	var g: Vector3 = at.origin
	for kit in [s.kit, SLATE, CLOTH]:
		_note(kit, Vector2(g.x, g.z))
	built[s.kind] = int(built.get(s.kind, 0)) + 1
	meshes.append([str(s.kind), mi])
	return mi


## A roofed floor (a tomb's): nothing grows on it. xf: the floor's middle in the world; half: its half size.
static func _floor_add(xf: Transform3D, half: Vector2) -> void:
	var inv := xf.affine_inverse()
	var r := half.length()
	var c := xf.origin
	for gx in range(int(floor((c.x - r) / FLOOR_CELL)), int(floor((c.x + r) / FLOOR_CELL)) + 1):
		for gz in range(int(floor((c.z - r) / FLOOR_CELL)), int(floor((c.z + r) / FLOOR_CELL)) + 1):
			var k := Vector2i(gx, gz)
			if not _floors.has(k):
				_floors[k] = []
			_floors[k].append([inv, half])


## Whether a spot of the world (x, z) is under a roofed floor of a shell, where nothing grows (WGrowth).
static func covers(x: float, z: float) -> bool:
	if _floors.is_empty():
		return false
	var k := Vector2i(int(floor(x / FLOOR_CELL)), int(floor(z / FLOOR_CELL)))
	for f in _floors.get(k, []):
		var p: Vector3 = (f[0] as Transform3D) * Vector3(x, 0, z)
		if absf(p.x) <= f[1].x and absf(p.z) <= f[1].y:
			return true
	return false


## A box of the body, placed by xf in the shell's space.
static func box(s: Dictionary, xf: Transform3D, size: Vector3) -> void:
	if size.x < 0.02 or size.y < 0.02 or size.z < 0.02:
		return
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.transform = xf
	(s.body as StaticBody3D).add_child(cs)


## The stone's colour at a spot on a wall: the shell's tint, worn in broad patches, darker at its damp foot.
static func _shade(s: Dictionary, x: float, y: float, foot_dark := 0.22) -> Color:
	var ph: float = s.ph
	var k := 0.5 + 0.5 * sin(x * 0.83 + ph) * sin(y * 0.61 + ph * 1.7)
	return (s.col as Color).darkened(0.1 * k + foot_dark * clampf(1.0 - (y + 0.2) / 1.3, 0.0, 1.0))


## A ragged top: from base, falling and rising in broken steps (knots every 1.2 m, a little jitter between), never
## below lo. The same function goes on round a tower's sides, so its corners meet.
static func ragged(rr: RandomNumberGenerator, length: float, base: float, drop: float, lo := 0.4, jag := 0.18) -> Callable:
	var knots: Array = []
	var n := int(ceil(length / 1.2)) + 2
	var fall := rr.randf() * length   # where the worst of the fall is
	for i in n:
		var x := i * 1.2
		var d := absf(wrapf(x - fall, -length * 0.5, length * 0.5)) / maxf(length * 0.5, 0.01)
		knots.append(maxf(lo, base - drop * (1.0 - d) * rr.randf_range(0.6, 1.1) - rr.randf_range(0.0, drop * 0.25)))
	var seed_j := rr.randi()
	return func(x: float) -> float:
		var xx := wrapf(x, 0.0, length) / 1.2
		var i := int(xx)
		var f := xx - i
		var h: float = lerpf(float(knots[i % n]), float(knots[(i + 1) % n]), f)
		var j := float(absi(hash(int(x * 7.0) + seed_j)) % 1000) / 1000.0
		return maxf(lo, h + (j - 0.5) * jag * 2.0)


## A level top at h.
static func level(h: float) -> Callable:
	return func(_x: float) -> float: return h


# ------------------------------------------------------------------ walls

## A wall of stone from a to b (its outer face; the inside lies toward inn), t thick, its top at tops(x) over its
## foot (x metres along from a), with openings [x, y, w, h] cut in it. The inner face's ends are drawn in by e0
## and e1, so walls meeting at a corner close. All placed by xf. inner_dark darkens the inside (a tomb's dark).
## The faces are cut into columns about half a metre wide, each with its own top, so a broken wall steps down;
## each column's sides are drawn only where its neighbour does not cover them, so the windows' reveals, the
## broken steps and the wall's ends are all the same faces. Its boxes are the columns, joined where alike.
static func wall(s: Dictionary, xf: Transform3D, a: Vector3, b: Vector3, inn: Vector3, t: float, tops: Callable, opens := [],
		e0 := 0.0, e1 := 0.0, foot := -0.6, uoff := 0.0, inner_dark := 0.0, solid := true, quoins := false, one_end := false) -> void:
	var m: WTownKit.Mesher = s.m
	var L := a.distance_to(b)
	if L < 0.05:
		return
	var al := (b - a) / L
	inn = (inn - al * inn.dot(al)).normalized()
	var cuts: Array = [0.0, L]
	for o in opens:
		cuts.append(clampf(float(o[0]), 0.0, L))
		cuts.append(clampf(float(o[0]) + float(o[2]), 0.0, L))
	var nf := maxi(1, int(round(L / 0.7)))
	for i in range(1, nf):
		var f := L * i / nf
		var near := false
		for c in cuts:
			if absf(float(c) - f) < 0.16:
				near = true
		if not near:
			cuts.append(f)
	cuts.sort()
	var xs: Array = []
	for c in cuts:
		if xs.is_empty() or float(c) - float(xs[-1]) > 0.01:
			xs.append(float(c))
	var P := func(x: float, y: float, side: int) -> Vector3:
		if side == 0:
			return xf * (a + al * x + Vector3(0, y, 0))
		return xf * (a + inn * t + al * (e0 + x * (L - e0 - e1) / L) + Vector3(0, y, 0))
	var nout: Vector3 = xf.basis * -inn
	var nin: Vector3 = xf.basis * inn
	var nal: Vector3 = xf.basis * al
	var vh := m.vh
	# each column's solid spans
	var cols: Array = []
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		var mid := (x0 + x1) * 0.5
		var h := maxf(foot + 0.05, float(tops.call(mid)))
		var segs: Array = [[foot, h]]
		for o in opens:
			if mid > float(o[0]) and mid < float(o[0]) + float(o[2]):
				var y0 := float(o[1])
				var y1 := float(o[1]) + float(o[3])
				var out: Array = []
				for sg in segs:
					if y0 > sg[0] + 0.02:
						out.append([sg[0], minf(sg[1], y0)])
					if y1 < sg[1] - 0.02:
						out.append([maxf(sg[0], y1), sg[1]])
				segs = out
		# a column just like the one before it (a level wall's) is the same column, made wider
		if not cols.is_empty() and _same_segs(cols[-1][2], segs):
			cols[-1][1] = x1
		else:
			cols.append([x0, x1, segs])
	var uv_face := func(x: float, y: float) -> Vector2: return Vector2((x + uoff) / U, 1.0 - y / vh)
	for i in cols.size():
		var x0: float = cols[i][0]
		var x1: float = cols[i][1]
		for sg in cols[i][2]:
			var lo: float = sg[0]
			var hi: float = sg[1]
			if hi - lo < 0.02:
				continue
			var c00 := _shade(s, x0, lo)
			var c10 := _shade(s, x1, lo)
			var c11 := _shade(s, x1, hi)
			var c01 := _shade(s, x0, hi)
			m.quad("wall", [P.call(x0, lo, 0), P.call(x1, lo, 0), P.call(x1, hi, 0), P.call(x0, hi, 0)],
				[uv_face.call(x0, lo), uv_face.call(x1, lo), uv_face.call(x1, hi), uv_face.call(x0, hi)], nout, [c00, c10, c11, c01])
			var ci := [c00.darkened(inner_dark), c10.darkened(inner_dark), c11.darkened(inner_dark), c01.darkened(inner_dark)]
			m.quad("wall", [P.call(x0, lo, 1), P.call(x1, lo, 1), P.call(x1, hi, 1), P.call(x0, hi, 1)],
				[uv_face.call(x0 + 0.37, lo), uv_face.call(x1 + 0.37, lo), uv_face.call(x1 + 0.37, hi), uv_face.call(x0 + 0.37, hi)], nin, ci)
			# its top (a broken course, a little lighter where it broke) and, over an opening, its underside
			var ct := c01.lightened(0.06)
			m.quad("wall", [P.call(x0, hi, 0), P.call(x1, hi, 0), P.call(x1, hi, 1), P.call(x0, hi, 1)],
				[Vector2((x0 + uoff) / U, 0.5), Vector2((x1 + uoff) / U, 0.5), Vector2((x1 + uoff) / U, 0.5 - t / vh), Vector2((x0 + uoff) / U, 0.5 - t / vh)],
				xf.basis * Vector3.UP, [ct, ct, ct, ct])
			if lo > foot + 0.01:
				m.quad("wall", [P.call(x0, lo, 0), P.call(x1, lo, 0), P.call(x1, lo, 1), P.call(x0, lo, 1)],
					[Vector2((x0 + uoff) / U, 0.3), Vector2((x1 + uoff) / U, 0.3), Vector2((x1 + uoff) / U, 0.3 - t / vh), Vector2((x0 + uoff) / U, 0.3 - t / vh)],
					xf.basis * Vector3.DOWN, [c00, c00, c00, c00])
			# its sides, where its neighbour leaves them bare
			for side: int in [0, 1]:
				var j: int = i - 1 if side == 0 else i + 1
				var x: float = x0 if side == 0 else x1
				var bare: Array = [[lo, hi]]
				if j >= 0 and j < cols.size():
					for nsg in cols[j][2]:
						var out: Array = []
						for bb in bare:
							if nsg[1] <= bb[0] or nsg[0] >= bb[1]:
								out.append(bb)
								continue
							if nsg[0] > bb[0] + 0.01:
								out.append([bb[0], nsg[0]])
							if nsg[1] < bb[1] - 0.01:
								out.append([nsg[1], bb[1]])
						bare = out
				for bb in bare:
					var y0: float = bb[0]
					var y1: float = bb[1]
					if y1 - y0 < 0.01:
						continue
					var cs := [_shade(s, x, y0), _shade(s, x, y0), _shade(s, x, y1), _shade(s, x, y1)]
					m.quad("wall", [P.call(x, y0, 0), P.call(x, y0, 1), P.call(x, y1, 1), P.call(x, y1, 0)],
						[Vector2((x + uoff) / U, 1.0 - y0 / vh), Vector2((x + uoff + t) / U, 1.0 - y0 / vh), Vector2((x + uoff + t) / U, 1.0 - y1 / vh), Vector2((x + uoff) / U, 1.0 - y1 / vh)],
						-nal if side == 0 else nal, cs)
	if quoins:
		# (round a closed shell each corner takes its stones from one of its two walls)
		for side: int in ([1] if one_end else [0, 1]):
			var x: float = 0.0 if side == 0 else L
			var top := INF
			for c in cols:
				if absf(float(c[0 if side == 0 else 1]) - x) < 0.01 and not (c[2] as Array).is_empty():
					top = float(c[2][-1][1])
			if top == INF:
				continue
			_quoins(s, xf, a + al * x, al * (1.0 if side == 0 else -1.0), -inn, maxf(0.0, foot), top)
	if not solid:
		return
	# the boxes: a run of columns alike is one box for each span
	var basis := Basis(al, Vector3.UP, al.cross(Vector3.UP))
	var run_from := 0
	for i in range(1, cols.size() + 1):
		var same := i < cols.size() and (cols[i][2] as Array).size() == (cols[run_from][2] as Array).size()
		if same:
			for k in (cols[i][2] as Array).size():
				if absf(float(cols[i][2][k][0]) - float(cols[run_from][2][k][0])) > 0.3 or absf(float(cols[i][2][k][1]) - float(cols[run_from][2][k][1])) > 0.6:
					same = false
		if same:
			continue
		var xa: float = cols[run_from][0]
		var xb: float = cols[i - 1][1]
		for k in (cols[run_from][2] as Array).size():
			var lo := INF
			var hi := 0.0
			var nn := 0
			for c in range(run_from, i):
				lo = minf(lo, float(cols[c][2][k][0]))
				hi += float(cols[c][2][k][1])
				nn += 1
			hi /= nn
			if hi - lo < 0.05:
				continue
			var mid := (xa + xb) * 0.5
			var centre := a + al * mid + inn * (t * 0.5) + Vector3(0, (lo + hi) * 0.5, 0)
			box(s, xf * Transform3D(basis, centre), Vector3(xb - xa, hi - lo, t))
		run_from = i


static func _same_segs(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for k in a.size():
		if absf(float(a[k][0]) - float(b[k][0])) > 0.005 or absf(float(a[k][1]) - float(b[k][1])) > 0.005:
			return false
	return true


## A plain box painted from a trim strip (12 triangles, where the bevelled box has 44): u along each face's longer
## side, v across the strip. For the many small pieces (quoins, beam stubs, bars, gate bars).
static func tbox(m: WTownKit.Mesher, xf: Transform3D, size: Vector3, strip: String, uoff := 0.0, part := "trim") -> void:
	var h := size * 0.5
	var r: Array = WTownKit.TRIM[strip]
	var v0 := float(r[0]) / WTownKit.TRIM_PX
	var v1 := (float(r[0]) + float(r[1]) - 1.0) / WTownKit.TRIM_PX
	for a in 3:
		for sg in [-1.0, 1.0]:
			var ua := (a + 1) % 3
			var va := (a + 2) % 3
			if size[ua] < size[va]:
				var t := ua
				ua = va
				va = t
			var n := Vector3.ZERO
			n[a] = sg
			var pts: Array = []
			var uvs: Array = []
			for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[a] = sg * h[a]
				p[ua] = d.x * h[ua]
				p[va] = d.y * h[va]
				pts.append(xf * p)
				uvs.append(Vector2((p[ua] + h[ua]) * WTownKit.PX / WTownKit.TRIM_PX + uoff, v0 if d.y < 0 else v1))
			m.quad(part, pts, uvs, xf.basis * n)


## Dressed corner stones up a wall's end, long and short by turns, standing a little proud.
static func _quoins(s: Dictionary, xf: Transform3D, at: Vector3, along: Vector3, out: Vector3, y0: float, y1: float) -> void:
	var m: WTownKit.Mesher = s.m
	var rr: RandomNumberGenerator = s.rr
	var c0 := m.col
	var y := y0
	var k := 0
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	while y < y1 - 0.15:
		var hh := minf(0.32, y1 - y)
		var ln := 0.62 if k % 2 == 0 else 0.38
		m.col = (s.col as Color).lightened(0.08).darkened(rr.randf_range(0.0, 0.1))
		tbox(m, xf * Transform3D(basis, at + along * (ln * 0.5 - 0.02) + out * 0.03 + Vector3(0, y + hh * 0.5, 0)), Vector3(ln, hh - 0.02, 0.1), "quoin", rr.randf())
		y += hh
		k += 1
	m.col = c0


# ------------------------------------------------------------------ towers

## A square tower `half` metres from its middle to each wall's face, t thick, its top round its four sides
## tops(p) (p metres round from the back left corner), its openings by side (0 back, 1 right, 2 front, 3 left).
## Beam stubs where its floors were, at each of floors' heights, on its left and right walls.
static func tower_square(s: Dictionary, xf: Transform3D, half: float, t: float, tops: Callable, opens: Array, foot := -0.6, floors := [], dark := 0.25) -> void:
	var c := [Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half)]
	var L := half * 2.0
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var inn := Vector3(-(a.x + b.x), 0, -(a.z + b.z)).normalized()
		var off := i * L
		wall(s, xf, a, b, inn, t, func(x: float) -> float: return tops.call(off + x), opens[i] if i < opens.size() else [], t, t, foot, off, dark, true, true, true)
	_beams(s, xf, half, t, tops, floors)


## A round tower (sides facets, r from its middle to each corner), t thick, its top tops(p) round it.
static func tower_round(s: Dictionary, xf: Transform3D, r: float, sides: int, t: float, tops: Callable, opens := {}, foot := -0.6, dark := 0.25) -> void:
	var L := 2.0 * r * sin(PI / sides)
	var e := t * tan(PI / sides)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var a := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var b := Vector3(cos(a1) * r, 0, sin(a1) * r)
		var inn := -Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		var off := i * L
		wall(s, xf, a, b, inn, t, func(x: float) -> float: return tops.call(off + x), opens.get(i, []), e, e, foot, off, dark)


## The stubs of a tower's floor beams, left in its side walls where the floors burnt out, and one fallen in.
static func _beams(s: Dictionary, xf: Transform3D, half: float, t: float, tops: Callable, floors: Array) -> void:
	var m: WTownKit.Mesher = s.m
	var rr: RandomNumberGenerator = s.rr
	var c0 := m.col
	var L := half * 2.0
	for fy in floors:
		for side: int in [1, 3]:
			var z := -half + 0.7
			while z < half - 0.5:
				# the wall's top over this spot (side 1 runs back to front at x = half; side 3 front to back at -half)
				var p: float = side * L + ((z + half) if side == 1 else (half - z))
				if float(tops.call(p)) > float(fy) + 0.45:
					var x: float = (half - t) if side == 1 else (-half + t)
					var stub := rr.randf_range(0.25, 0.7)
					m.col = Color(0.36, 0.3, 0.26).darkened(rr.randf_range(0.2, 0.5))   # charred
					tbox(m, xf * Transform3D(Basis(), Vector3(x + (-stub * 0.5 if side == 1 else stub * 0.5), float(fy), z)), Vector3(stub + 0.2, 0.22, 0.2), "beam", rr.randf())
				z += 0.9
	if not floors.is_empty():
		# one beam fallen in, leaning from the floor to the wall
		m.col = Color(0.3, 0.25, 0.22).darkened(0.35)
		var ln := half * 2.0 - t * 2.0
		var lean := Basis(Vector3(0, 0, 1), 0.5) * Basis(Vector3.UP, rr.randf_range(-0.4, 0.4))
		m.cbox(xf * Transform3D(lean, Vector3(0, ln * 0.24, rr.randf_range(-half * 0.4, half * 0.4))), Vector3(ln, 0.22, 0.2), 0.03, "beam", rr.randf())
	m.col = c0


## A tower's drum lying on its side where it fell: the same walls, laid along its fall, its broken end ragged.
## xf puts its foot (y = 0, its axis up) where it lies.
static func drum(s: Dictionary, xf: Transform3D, r: float, sides: int, t: float, length: float) -> void:
	var rr: RandomNumberGenerator = s.rr
	tower_round(s, xf, r, sides, t, ragged(rr, 2.0 * r * sin(PI / sides) * sides, length, length * 0.45, length * 0.4, 0.25), {}, 0.0, 0.3)


## Loose stones about a shell's foot, in its stone (drawn into its mesh; the bigger ones solid).
static func rubble(s: Dictionary, xf: Transform3D, around: Vector3, r0: float, r1: float, n: int, big := 0.9, ground := Callable()) -> void:
	var rr: RandomNumberGenerator = s.rr
	var m: WTownKit.Mesher = s.m
	var c0 := m.col
	for k in n:
		var a := rr.randf() * TAU
		var d := rr.randf_range(r0, r1)
		var p := around + Vector3(cos(a) * d, 0, sin(a) * d)
		if ground.is_valid():
			p.y = float(ground.call(p))
		var sz := Vector3(rr.randf_range(0.35, 1.0), rr.randf_range(0.2, 0.5), rr.randf_range(0.3, 0.8)) * rr.randf_range(0.6, big * 1.3)
		var rot := Basis(Vector3.UP, rr.randf() * TAU) * Basis(Vector3(1, 0, 0), rr.randf_range(-0.5, 0.5)) * Basis(Vector3(0, 0, 1), rr.randf_range(-0.35, 0.35))
		m.col = (s.col as Color).darkened(rr.randf_range(0.12, 0.35))   # weathered, and dusty where it lies
		var at := xf * Transform3D(rot, p + Vector3(0, sz.y * 0.12, 0))
		WTownKit._rock(m, at, sz, rr, "wall")
		if sz.x > big and sz.y > 0.4:
			box(s, at, sz * 0.85)
	m.col = c0


# ------------------------------------------------------------------ the heap

## A heap of a fallen building: a mound of broken stone you can climb, a wall of it still standing with its
## window, its floor beams snapped and pointing up, an iron bar or two bent out of it. r across, h high.
static func heap(s: Dictionary, xf: Transform3D, r: float, h: float) -> void:
	var rr: RandomNumberGenerator = s.rr
	var m: WTownKit.Mesher = s.m
	var c0 := m.col
	var rings := 7
	var secs := 18
	var seed_v := Vector2i(rr.randi() % 997, rr.randi() % 991)
	var bumps: Array = []
	for i in secs:
		bumps.append(rr.randf_range(0.75, 1.25))
	var lean := rr.randf_range(-0.3, 0.3)
	var pt := func(ri: int, si: int) -> Vector3:
		var f := float(ri) / rings
		var a := TAU * si / secs
		var rr2 := r * f * (float(bumps[si % secs]) * 0.25 + 0.85)
		var y := h * pow(maxf(0.0, 1.0 - f * f), 0.85) * lerpf(1.0, 0.8 + 0.2 * float(bumps[(si + 3) % secs]), f) - 0.6 * f
		# broken and lumpy: each corner of the mound a little out of true (the same corner the same, so it closes)
		var j := 0.0 if ri == 0 or ri == rings else (float(absi(hash(Vector2i(ri, si % secs) + seed_v)) % 1000) / 1000.0 - 0.5)
		return Vector3(cos(a) * (rr2 + j * 0.5) + lean * (1.0 - f), y + j * 0.55, sin(a) * (rr2 + j * 0.5))
	var faces := PackedVector3Array()
	for ri in rings:
		for si in secs:
			var p00: Vector3 = pt.call(ri, si)
			var p01: Vector3 = pt.call(ri, si + 1)
			var p10: Vector3 = pt.call(ri + 1, si)
			var p11: Vector3 = pt.call(ri + 1, si + 1)
			# broken stone and the dust blown into it: the stone's colour toward the dust's, darker low down
			var cs := func(p: Vector3) -> Color: return (s.col as Color).lerp(Color(0.62, 0.56, 0.47), 0.45).darkened(0.12 + 0.2 * (1.0 - clampf(p.y / h, 0.0, 1.0)))
			var uv := func(p: Vector3) -> Vector2: return Vector2(p.x + p.y * 0.7, p.z - p.y * 0.4) / 1.6
			var up := Vector3.UP
			m.tri("wall", xf * p00, xf * p10, xf * p11, uv.call(p00), uv.call(p10), uv.call(p11), xf.basis * up, cs.call(p00), cs.call(p10), cs.call(p11))
			m.tri("wall", xf * p00, xf * p11, xf * p01, uv.call(p00), uv.call(p11), uv.call(p01), xf.basis * up, cs.call(p00), cs.call(p11), cs.call(p01))
			for q in [p00, p10, p11, p00, p11, p01]:
				faces.append(q)
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(faces)
	var cs3 := CollisionShape3D.new()
	cs3.shape = sh
	cs3.transform = xf
	(s.body as StaticBody3D).add_child(cs3)
	# Blocks over it, set on its slope
	for k in 30:
		var p: Vector3 = pt.call(rr.randi_range(0, rings - 1), rr.randi() % secs)
		var sz := Vector3(rr.randf_range(0.4, 1.3), rr.randf_range(0.25, 0.7), rr.randf_range(0.35, 1.0))
		var rot := Basis(Vector3.UP, rr.randf() * TAU) * Basis(Vector3(1, 0, 0), rr.randf_range(-0.4, 0.4)) * Basis(Vector3(0, 0, 1), rr.randf_range(-0.3, 0.3))
		m.col = (s.col as Color).darkened(rr.randf_range(0.05, 0.3))
		var at := xf * Transform3D(rot, p + Vector3(0, sz.y * 0.1, 0))
		WTownKit._rock(m, at, sz, rr, "wall")
		if sz.x > 1.0:
			box(s, at, sz * 0.8)
	m.col = c0
	# The wall still standing at its back, its window still in it
	var wl := r * rr.randf_range(0.9, 1.2)
	var wh := h + rr.randf_range(2.0, 3.2)
	var wz := -r * 0.45
	var wxf := xf * Transform3D(Basis(Vector3.UP, rr.randf_range(-0.25, 0.25)), Vector3(0, 0, wz))
	wall(s, wxf, Vector3(-wl * 0.5, 0, 0), Vector3(wl * 0.5, 0, 0), Vector3(0, 0, 1), 0.42, ragged(rr, wl, wh, wh * 0.3, h * 0.8, 0.22),
		[[wl * 0.5 - 0.45 + rr.randf_range(-0.6, 0.6), h * 0.75 + 0.4, 0.9, 1.2]], 0.0, 0.0, -0.5, rr.randf() * 4.0, 0.1, true, true)
	# Snapped beams pointing out of it, and a bent bar
	for k in 3:
		var a := rr.randf() * TAU
		var p: Vector3 = pt.call(2, int(a / TAU * secs))
		var ln := rr.randf_range(1.6, 3.2)
		var bb := Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), rr.randf_range(0.35, 0.9))
		m.col = Color(0.34, 0.28, 0.24).darkened(rr.randf_range(0.25, 0.5))
		m.cbox(xf * Transform3D(bb, p + bb * Vector3(ln * 0.3, 0, 0)), Vector3(ln, 0.22, 0.2), 0.03, "beam", rr.randf())
	for k in 2:
		var a := rr.randf() * TAU
		var p: Vector3 = pt.call(1, int(a / TAU * secs))
		var bb := Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), rr.randf_range(0.9, 1.3))
		m.col = Color(0.2, 0.13, 0.1)
		tbox(m, xf * Transform3D(bb, p + bb * Vector3(0.7, 0, 0)), Vector3(1.6, 0.05, 0.05), "iron")
		tbox(m, xf * Transform3D(bb * Basis(Vector3(0, 0, 1), 0.6), p + bb * Vector3(1.5, 0, 0) + bb * Basis(Vector3(0, 0, 1), 0.6) * Vector3(0.3, 0, 0)), Vector3(0.6, 0.05, 0.05), "iron")
	m.col = c0


# ------------------------------------------------------------------ tombs

## A tomb: walls of its stone hx by hz (half-widths) and hy high on a plinth, a cornice, a slate roof with its
## gables to front and back, a door hw wide and hh high in its front (toward +z), its iron gate swung open,
## two steps up to it, its inside dark. A sealed vault's, a grave-garden's, a drowned fen's and the Lake Stair's.
static func tomb(s: Dictionary, xf: Transform3D, hx: float, hz: float, hy: float, dw := 2.2, dh := 3.1, foot := -0.6, rh := -1.0) -> void:
	var m: WTownKit.Mesher = s.m
	var rr: RandomNumberGenerator = s.rr
	var c0 := m.col
	var t := clampf(hx * 0.11, 0.3, 0.42)
	var plinth := 0.28
	if rh < 0.0:
		rh = hx * 0.5
	# the plinth, proud of the walls all round
	m.col = (s.col as Color).darkened(0.12)
	WCityWall.sbox(m, xf * Transform3D(Basis(), Vector3(0, (foot + plinth) * 0.5, 0)), Vector3(hx * 2.0 + 0.3, plinth - foot, hz * 2.0 + 0.3), rr.randf(), 0.25, "wall")
	m.col = c0
	box(s, xf * Transform3D(Basis(), Vector3(0, (foot + plinth) * 0.5, 0)), Vector3(hx * 2.0 + 0.3, plinth - foot, hz * 2.0 + 0.3))
	var c := [Vector3(-hx, plinth, -hz), Vector3(hx, plinth, -hz), Vector3(hx, plinth, hz), Vector3(-hx, plinth, hz)]
	var wh := hy - plinth
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var inn := Vector3(-(a.x + b.x), 0, -(a.z + b.z)).normalized()
		var opens: Array = []
		if i == 2:   # the front, from right to left
			opens = [[hx - dw * 0.5, 0.0, dw, dh - plinth]]
		wall(s, xf * Transform3D(Basis(), Vector3(0, plinth, 0)), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z), inn, t, level(wh), opens, t, t, -0.02, i * hx * 2.0, 0.55, true, true, true)
	# the floor inside, dark (and nothing grows on it, nor on the steps)
	if not s.has("floors"):
		s["floors"] = []
	s.floors.append([xf, Vector2(hx + 0.2, hz + 1.2)])
	m.col = (s.col as Color).darkened(0.6)
	WCityWall.sbox(m, xf * Transform3D(Basis(), Vector3(0, plinth + 0.02, 0)), Vector3(hx * 2.0 - t * 2.0, 0.04, hz * 2.0 - t * 2.0), rr.randf(), 0.0, "wall")
	# the cornice
	m.col = (s.col as Color).lightened(0.05)
	for side: float in [-1.0, 1.0]:
		m.cbox(xf * Transform3D(Basis(), Vector3(side * (hx + 0.06), hy + 0.1, 0)), Vector3(0.36, 0.22, hz * 2.0 + 0.5), 0.03, "quoin2", rr.randf())
		m.cbox(xf * Transform3D(Basis(), Vector3(0, hy + 0.1, side * (hz + 0.06))), Vector3(hx * 2.0 + 0.5, 0.22, 0.36), 0.03, "quoin2", rr.randf())
	# the gables, front and back, of the walls' stone
	m.col = c0
	var y0 := hy   # (the gables stand on the walls, so no slit of sky shows inside between them)
	for side: float in [-1.0, 1.0]:
		for face: int in [0, 1]:
			var z: float = side * (hz - (0.0 if face == 0 else t))
			var n := Vector3(0, 0, side) * (1.0 if face == 0 else -1.0)
			m.tri("wall", xf * Vector3(-hx, y0, z), xf * Vector3(hx, y0, z), xf * Vector3(0, y0 + rh, z),
				Vector2(0, 1.0 - y0 / m.vh), Vector2(hx * 2.0 / U, 1.0 - y0 / m.vh), Vector2(hx / U, 1.0 - (y0 + rh) / m.vh), xf.basis * n,
				_shade(s, 0, y0).darkened(0.55 * face), _shade(s, hx * 2.0, y0).darkened(0.55 * face), _shade(s, hx, y0 + rh).darkened(0.55 * face))
	# the slate roof, its ridge front to back, reaching past the gables and the walls
	var ov := 0.35
	var sl := Vector2(hx + ov, rh * (hx + ov) / hx).length()
	m.col = Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.15))
	for side: float in [-1.0, 1.0]:
		var eave := Vector3(side * (hx + ov), y0 - rh * ov / hx, 0)
		var ridge := Vector3(0, y0 + rh + 0.05, 0)
		var up := Vector3(side * rh / hx, 1.0, 0).normalized()
		var zf := hz + ov
		var pts := [eave + Vector3(0, 0, -zf), eave + Vector3(0, 0, zf), ridge + Vector3(0, 0, zf), ridge + Vector3(0, 0, -zf)]
		var uvs := [Vector2(-zf / 3.0, sl / 3.0), Vector2(zf / 3.0, sl / 3.0), Vector2(zf / 3.0, 0), Vector2(-zf / 3.0, 0)]
		var top: Array = []
		var under: Array = []
		for p in pts:
			top.append(xf * (p + up * 0.18))
			under.append(xf * p)
		m.quad("roof", top, uvs, xf.basis * up)
		m.quad("roof", under, uvs, xf.basis * -up)
		# its edges
		m.quad("roof", [under[0], under[1], top[1], top[0]], [Vector2(0, 0), Vector2(zf / 1.5, 0), Vector2(zf / 1.5, 0.06), Vector2(0, 0.06)], xf.basis * Vector3(side, -0.3, 0))
		for e in [[0, 3, -1.0], [1, 2, 1.0]]:
			m.quad("roof", [under[e[0]], under[e[1]], top[e[1]], top[e[0]]], [Vector2(0, 0), Vector2(sl / 3.0, 0), Vector2(sl / 3.0, 0.06), Vector2(0, 0.06)], xf.basis * Vector3(0, 0, e[2]))
		var mid: Vector3 = (pts[0] + pts[2]) * 0.5
		var ang := atan2(rh, hx) * -side
		box(s, xf * Transform3D(Basis(Vector3(0, 0, 1), ang), mid + up * 0.09), Vector3(sl, 0.2, zf * 2.0))
	# the ridge's capping
	m.col = Color(0.75, 0.75, 0.75)
	m.cbox(xf * Transform3D(Basis(), Vector3(0, y0 + rh + 0.2, 0)), Vector3(0.28, 0.16, (hz + ov) * 2.0 + 0.05), 0.04, "quoin2", rr.randf())
	# a flat lid under the roof, so nothing walks into its eaves
	box(s, xf * Transform3D(Basis(), Vector3(0, hy + 0.1, 0)), Vector3(hx * 2.0 + 0.3, 0.2, hz * 2.0 + 0.3))
	# the door's lintel and its steps
	m.col = (s.col as Color).lightened(0.08)
	m.cbox(xf * Transform3D(Basis(), Vector3(0, dh + 0.17, hz + 0.04)), Vector3(dw + 0.6, 0.34, t + 0.14), 0.03, "quoin", rr.randf())
	for k in 2:
		m.col = (s.col as Color).darkened(0.1 + k * 0.05)
		var sw := dw + 0.9 - k * 0.35
		var sy := plinth * (1.0 - k * 0.5)
		var sz := hz + 0.15 + (2 - k) * 0.34
		WCityWall.sbox(m, xf * Transform3D(Basis(), Vector3(0, (foot + sy) * 0.5, sz - 0.17)), Vector3(sw, sy - foot, 0.34), rr.randf(), 0.2, "wall")
	# ...and under them a smooth slope to walk, from the ground before them to the floor in the door (a pilgrim does
	# not climb steps, only slopes), on into the doorway, so there is no lip to stub a toe on
	var z_lo := hz + 0.15 + 0.68 + 0.4
	var z_hi := hz - 0.3
	var run := z_lo - z_hi
	var ang := atan2(plinth, run)
	var ln := Vector2(run, plinth).length()
	box(s, xf * Transform3D(Basis(Vector3(1, 0, 0), ang), Vector3(0, plinth * 0.5 - 0.1 * cos(ang), (z_lo + z_hi) * 0.5)), Vector3(dw + 0.9, 0.2, ln))
	# the iron gate, swung out against the wall
	var leaf_w := dw * 0.5 - 0.04
	for side: float in [-1.0, 1.0]:
		var hinge := Vector3(side * dw * 0.5, plinth, hz + 0.08)
		var swing := Basis(Vector3.UP, side * -1.9 + rr.randf_range(-0.15, 0.15))
		var gx := xf * Transform3D(swing, hinge)
		m.col = Color(0.16, 0.12, 0.1)
		var gh := dh - plinth - 0.1
		var nb := maxi(3, int(leaf_w / 0.16))
		for b in nb + 1:
			var bx := -side * (0.04 + b * (leaf_w - 0.08) / nb)
			tbox(m, gx * Transform3D(Basis(), Vector3(bx, gh * 0.5, 0)), Vector3(0.04, gh, 0.04), "iron")
		for y in [0.12, gh * 0.5, gh - 0.1]:
			tbox(m, gx * Transform3D(Basis(), Vector3(-side * leaf_w * 0.5, y, 0)), Vector3(leaf_w, 0.06, 0.05), "iron")
	m.col = c0


# ------------------------------------------------------------------ battlements

## Merlons along a wall's top from a to b (its outer face, the inside toward inn), with a slit in every other.
static func merlons(s: Dictionary, xf: Transform3D, a: Vector3, b: Vector3, inn: Vector3, t: float, y: float, h := 0.9) -> void:
	var m: WTownKit.Mesher = s.m
	var rr: RandomNumberGenerator = s.rr
	var L := a.distance_to(b)
	var al := (b - a) / L
	var n := maxi(1, int(L / 1.2))
	var basis := Basis(al, Vector3.UP, al.cross(Vector3.UP))
	var c0 := m.col
	for i in n:
		var x := (i + 0.5) * L / n
		m.col = (s.col as Color).darkened(rr.randf_range(0.0, 0.08))
		var at := xf * Transform3D(basis, a + al * x + inn * (t * 0.5) + Vector3(0, y + h * 0.5, 0))
		tbox(m, at, Vector3(L / n * 0.55, h, t), "quoin2", rr.randf())
		box(s, at, Vector3(L / n * 0.55, h, t))
	m.col = c0


## A pyramid of slate over a square tower, from its eaves (half wide, at y) to its point, h above.
static func spire(s: Dictionary, xf: Transform3D, half: float, y: float, h: float) -> void:
	var m: WTownKit.Mesher = s.m
	var tip := Vector3(0, y + h, 0)
	var c := [Vector3(-half, y, -half), Vector3(half, y, -half), Vector3(half, y, half), Vector3(-half, y, half)]
	var sl := Vector2(half, h).length()
	m.col = Color(0.95, 0.95, 0.95)
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var mid := (a + b) * 0.5
		var out := Vector3(mid.x, 0, mid.z).normalized() * h + Vector3(0, half, 0)
		m.tri("roof", xf * a, xf * b, xf * tip, Vector2(0, sl / 3.0), Vector2(half * 2.0 / 3.0, sl / 3.0), Vector2(half / 3.0, 0), xf.basis * out.normalized())
		m.tri("roof", xf * a, xf * b, xf * Vector3(0, y, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 0.5), xf.basis * Vector3.DOWN)
	m.col = s.col


# ------------------------------------------------------------------ tents

## A ridge tent of awning cloth (tinted the camp's dusty colour) on two poles and a ridge, w wide, h high, d deep,
## its back closed, its front flaps tied back, a ground sheet inside, pegs and guy lines out to the ground.
static func tent(s: Dictionary, xf: Transform3D, w: float, h: float, d: float, tint: Color) -> void:
	var m: WTownKit.Mesher = s.m
	var rr: RandomNumberGenerator = s.rr
	var c0 := m.col
	var hw := w * 0.5
	var hd := d * 0.5
	var sag := 0.06
	m.col = tint
	for side: float in [-1.0, 1.0]:
		var eave := Vector3(side * hw, 0.08, 0)
		var ridge := Vector3(0, h, 0)
		var n := Vector3(side * h, hw, 0).normalized()
		# each slope in three strips, the middle a little sagging between the poles
		var zs := [-hd, -hd * 0.33, hd * 0.33, hd]
		for k in 3:
			var za: float = zs[k]
			var zb: float = zs[k + 1]
			var sa := sag if k == 1 else 0.0
			var p := [eave + Vector3(0, 0, za), eave + Vector3(0, 0, zb), ridge + Vector3(0, -sa, zb), ridge + Vector3(0, -sa, za)]
			var sl := Vector2(hw, h).length()
			var uv := [Vector2(za / 1.6, 1.0), Vector2(zb / 1.6, 1.0), Vector2(zb / 1.6, 1.0 - sl / 4.0), Vector2(za / 1.6, 1.0 - sl / 4.0)]
			var shade := tint.darkened(0.1 if side < 0 else 0.0)
			m.quad("cloth", [xf * p[0], xf * p[1], xf * p[2], xf * p[3]], uv, xf.basis * n, [shade, shade, shade, shade])
			m.quad("cloth", [xf * p[0], xf * p[1], xf * p[2], xf * p[3]], uv, xf.basis * -n, [shade.darkened(0.35), shade.darkened(0.35), shade.darkened(0.35), shade.darkened(0.35)])
	# the back, closed; the front's two flaps tied back
	for face: int in [0, 1]:
		var cl := tint.darkened(0.05)
		m.tri("cloth", xf * Vector3(-hw, 0.08, -hd), xf * Vector3(hw, 0.08, -hd), xf * Vector3(0, h, -hd), Vector2(0, 1), Vector2(w / 1.6, 1), Vector2(hw / 1.6, 1.0 - h / 4.0),
			xf.basis * (Vector3(0, 0, -1) if face == 0 else Vector3(0, 0, 1)), cl if face == 0 else cl.darkened(0.35), cl if face == 0 else cl.darkened(0.35), cl if face == 0 else cl.darkened(0.35))
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * hw, 0.08, hd)
		var top := Vector3(0, h, hd)
		var tied := Vector3(side * (hw + 0.25), h * 0.45, hd + 0.2)
		for face: float in [1.0, -1.0]:
			m.tri("cloth", xf * foot, xf * top, xf * tied, Vector2(0, 1), Vector2(0.3, 1.0 - h / 4.0), Vector2(0.4, 0.6), xf.basis * Vector3(0, 0, face), tint, tint, tint.darkened(0.1))
	# poles and ridge, pegs and lines
	m.col = Color(0.42, 0.33, 0.25)
	for z in [-hd + 0.04, hd - 0.04]:
		m.cbox(xf * Transform3D(Basis(), Vector3(0, h * 0.5, z)), Vector3(0.06, h, 0.06), 0.01, "beam", rr.randf())
	m.cbox(xf * Transform3D(Basis(), Vector3(0, h + 0.02, 0)), Vector3(0.06, 0.06, d + 0.12), 0.01, "beam", rr.randf())
	m.col = Color(0.55, 0.5, 0.42)
	for z in [-hd - 0.02, hd + 0.02]:
		var peg := Vector3(0, 0.05, z + signf(z) * 1.1)
		var from := Vector3(0, h, z)
		var mid := (peg + from) * 0.5
		var ln := peg.distance_to(from)
		var dirv := (peg - from) / ln
		var bb := Basis(dirv.cross(Vector3(1, 0, 0)).normalized(), dirv, Vector3(1, 0, 0))
		tbox(m, xf * Transform3D(bb.orthonormalized(), mid), Vector3(0.015, ln, 0.015), "beam")
	m.col = tint.darkened(0.45)
	WCityWall.sbox(m, xf * Transform3D(Basis(), Vector3(0, 0.03, 0)), Vector3(w - 0.3, 0.04, d - 0.1), rr.randf(), 0.0, "cloth")
	m.col = c0
