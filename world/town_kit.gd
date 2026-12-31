class_name WTownKit
extends RefCounted
## A town's own building kit (art bible, sections 2 and 4): every house of the town is made from one set of
## pieces and one set of painted textures (tools/make_town_kit.py), so the town looks made by one hand, and
## each house is one mesh of three surfaces (wall, roof, trim) with box collisions, not dozens of nodes.
##
## Cinderwick is the first: low salt-block houses with white-crusted roofs and red doors, and the tall
## smoking chimney of the boiling house over them (day books, Cinderwick). The house's plan, floor, door
## spot, furniture and yard are the town's as before; only its shell comes from here.

## Each kit's surfaces (one material each, textures painted by make_town_kit.py) and how many metres its wall
## pictures stand (a wall's v runs up the building by that).
const STYLE := {
	"cinderwick": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"hesk": {"parts": ["stone", "lime", "roof", "trim"], "vh": 4.0},
	"lanternwell": {"parts": ["wall", "roof", "trim"], "vh": 8.0},
	"kiln": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"mourners": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"gallowmere": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"emberhollow": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"lastlight": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"hearthholm": {"parts": ["wall", "roof", "trim"], "vh": 8.0},
	"rimefold": {"parts": ["wall", "roof", "trim"], "vh": 8.0},
	"shadewell": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"saltreach": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"lenscamp": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"hornring": {"parts": ["wall", "roof", "trim"], "vh": 4.0},
	"hanging": {"parts": ["wall", "roof", "trim", "front"], "vh": 5.0},
	"stillwater": {"parts": ["wall", "roof", "trim"], "vh": 5.0},
	"shop": {"parts": ["cloth", "goods"], "vh": 4.0},   # (no town: the shops' awnings and goods, for every kit town)
}
const TEX := "res://assets/textures/towns/%s/%s_%s.png"
const PX := 256.0         ## texels per metre, as painted
const TRIM_PX := 2048.0   ## the trim sheet's size
## The trim sheet's strips: [first row, rows]. Each tiles along u (see make_town_kit.py)
const TRIM := {
	"beam": [0, 64], "beam2": [64, 64], "beam3": [128, 64], "beam4": [192, 64],
	"boards": [256, 512], "boards_a": [256, 256], "boards_b": [512, 256], "quoin": [768, 128], "quoin2": [896, 128],
	"door": [1024, 576], "iron": [1600, 192], "eave": [1792, 256], "cloth": [1904, 144],   # (cloth: Mourner's Rest's drapes)
}
const T := 0.36           ## the walls' thickness, centred on the plan's edge
const H := 3.1            ## the walls' height, to the ceiling's top
const PITCH := 0.42       ## the roof's slope (about 24 degrees): low houses, low roofs
const EAVE := 0.45        ## how far the roof reaches past the walls at the eaves
const VERGE := 0.3        ## ...and past the gables
const SLAB := 0.2         ## the roof's thickness
const DOOR_W := 1.05
const DOOR_H := 2.05
const WIN_W := 0.8
const WIN_LO := 1.0
const WIN_HI := 1.85

static var _mats := {}
static var _boil := {}
static var built: Array = []   ## the houses built from a kit, for the checks
static var count := {}         ## ...and how many of each town's
static var homes: Array = []   ## each kit house as built: {k, at (its floor's middle), yaw, W, D, door_x, stair (Hesk's: 1 or -1, else 0), inn, boil}
static var wins: Array = []    ## the windows the walls drawn since it was last emptied cut: [centre on the outer face, size, facing yaw]


## Whether a town's houses are built from its own kit (and the setting lets them be).
static func use(k: String) -> bool:
	return STYLE.has(k) and Game.town_art


## The kit's three shared materials, loaded once.
static func mats(k: String) -> Dictionary:
	if _mats.has(k):
		return _mats[k]
	var out := {}
	for part in STYLE[k].parts:
		var m := ORMMaterial3D.new()
		m.normal_enabled = true
		m.normal_scale = 1.0
		m.vertex_color_use_as_albedo = true
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_dress(m, k, part, [load(TEX % [k, part, "albedo"]), load(TEX % [k, part, "normal"]), load(TEX % [k, part, "orm"])])
		out[part] = m
	_mats[k] = out
	_tex_on[k] = true
	return out


## Each kit picture's mean colour (from its albedo PNG), worn while the pictures are let go (see stream)
const MEAN := {
	"cinderwick": {"roof": Color(0.78, 0.76, 0.71), "trim": Color(0.48, 0.35, 0.29), "wall": Color(0.62, 0.60, 0.54)},
	"emberhollow": {"roof": Color(0.33, 0.27, 0.23), "trim": Color(0.29, 0.23, 0.18), "wall": Color(0.14, 0.13, 0.13)},
	"gallowmere": {"roof": Color(0.16, 0.16, 0.17), "trim": Color(0.19, 0.18, 0.16), "wall": Color(0.22, 0.21, 0.20)},
	"hanging": {"front": Color(0.71, 0.73, 0.69), "roof": Color(0.56, 0.29, 0.18), "trim": Color(0.42, 0.54, 0.49), "wall": Color(0.60, 0.33, 0.21)},
	"hearthholm": {"roof": Color(0.33, 0.35, 0.21), "trim": Color(0.47, 0.37, 0.20), "wall": Color(0.31, 0.26, 0.20)},
	"hesk": {"lime": Color(0.81, 0.76, 0.67), "roof": Color(0.24, 0.26, 0.28), "stone": Color(0.45, 0.44, 0.40), "trim": Color(0.29, 0.27, 0.29)},
	"hornring": {"roof": Color(0.56, 0.53, 0.47), "trim": Color(0.50, 0.27, 0.20), "wall": Color(0.60, 0.53, 0.44)},
	"kiln": {"roof": Color(0.50, 0.25, 0.16), "trim": Color(0.38, 0.31, 0.24), "wall": Color(0.42, 0.28, 0.23)},
	"lanternwell": {"roof": Color(0.22, 0.17, 0.14), "trim": Color(0.38, 0.31, 0.20), "wall": Color(0.18, 0.16, 0.14)},
	"lastlight": {"roof": Color(0.41, 0.43, 0.45), "trim": Color(0.53, 0.50, 0.43), "wall": Color(0.48, 0.45, 0.40)},
	"lenscamp": {"roof": Color(0.48, 0.45, 0.39), "trim": Color(0.38, 0.35, 0.36), "wall": Color(0.55, 0.52, 0.45)},
	"mourners": {"roof": Color(0.39, 0.35, 0.29), "trim": Color(0.33, 0.31, 0.29), "wall": Color(0.77, 0.76, 0.73)},
	"rimefold": {"roof": Color(0.38, 0.38, 0.25), "trim": Color(0.19, 0.22, 0.30), "wall": Color(0.22, 0.18, 0.15)},
	"saltreach": {"roof": Color(0.67, 0.64, 0.57), "trim": Color(0.45, 0.49, 0.44), "wall": Color(0.58, 0.53, 0.47)},
	"shadewell": {"roof": Color(0.65, 0.56, 0.44), "trim": Color(0.46, 0.42, 0.35), "wall": Color(0.64, 0.54, 0.42)},
	"shop": {"cloth": Color(0.76, 0.74, 0.69), "goods": Color(0.49, 0.41, 0.31)},
	"stillwater": {"roof": Color(0.27, 0.23, 0.20), "trim": Color(0.47, 0.39, 0.30), "wall": Color(0.42, 0.37, 0.30)},
}
const TEX_NEAR := 450.0   ## a kit's pictures are held while the player is this near its town (m)...
const TEX_FAR := 600.0    ## ...and let go past this, the material wearing the pictures' mean colour
static var _tex_on := {}       ## kit -> whether its pictures are on its materials
static var _tex_wait := {}     ## kit -> its pictures' paths, asked of the loader's threads, not yet all in
static var _tex_dropped: Array = []   ## paths asked for and then not wanted (the player turned away): taken once in, and let go


## A kit material's pictures put on ([albedo, normal, orm]), or taken off (empty) for the mean colour.
static func _dress(m: ORMMaterial3D, k: String, part: String, tex: Array) -> void:
	if tex.is_empty():
		m.albedo_texture = null
		m.normal_texture = null
		m.orm_texture = null
		m.albedo_color = MEAN.get(k, {}).get(part, Color(0.6, 0.6, 0.6))
	else:
		m.albedo_texture = tex[0]
		m.normal_texture = tex[1]
		m.orm_texture = tex[2]
		m.albedo_color = Color.WHITE


## Once a second, from the waste: the kits of towns far from the player (at,  the player's x and z) let go of
## their pictures, so only the near towns' sit in video memory (each kit is about 60 MB of it), and a kit
## whose town comes near takes them up again, read on the loader's threads so nothing stalls. The shops'
## kit is held while any kit town is near.
static func stream(at: Vector2) -> void:
	# A picture asked of the loader is held by it until it is taken: one turned away from before it came in was
	# held for the rest of the session (and asked again on the next visit, the old ask still standing)
	if not _tex_dropped.is_empty():
		var still: Array = []
		for p in _tex_dropped:
			if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				still.append(p)
			else:
				ResourceLoader.load_threaded_get(p)
		_tex_dropped = still
	var any_near := false
	var want := {}
	for k in _mats:
		if k == "shop":
			continue
		var d := at.distance_to(WPlaces.spos(k))
		var on: bool = _tex_on.get(k, false) or _tex_wait.has(k)
		want[k] = d < (TEX_FAR if on else TEX_NEAR)
		any_near = any_near or d < TEX_FAR
	if _mats.has("shop"):
		want["shop"] = any_near
	for k in want:
		var on: bool = _tex_on.get(k, false)
		if want[k] and not on:
			_take_up(k)
		elif not want[k] and (on or _tex_wait.has(k)):
			if _tex_wait.has(k):
				_tex_dropped.append_array(_tex_wait[k])
			_tex_wait.erase(k)
			for part in _mats[k]:
				_dress(_mats[k][part], k, part, [])
			_tex_on[k] = false


## Asks for a kit's pictures on the loader's threads, and puts them on once all are in.
static func _take_up(k: String) -> void:
	if not _tex_wait.has(k):
		var paths: Array = []
		for part in _mats[k]:
			for kind in ["albedo", "normal", "orm"]:
				var p: String = TEX % [k, part, kind]
				ResourceLoader.load_threaded_request(p)
				paths.append(p)
		_tex_wait[k] = paths
		return
	for p in _tex_wait[k]:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	for part in _mats[k]:
		var tex: Array = []
		for kind in ["albedo", "normal", "orm"]:
			tex.append(ResourceLoader.load_threaded_get(TEX % [k, part, kind]))
		_dress(_mats[k][part], k, part, tex)
	_tex_wait.erase(k)
	_tex_on[k] = true


## Which of a town's houses is the boiling house, under the chimney: the biggest house (the first of them).
static func is_boil(w, k: String, b: Dictionary) -> bool:
	if k != "cinderwick":
		return false
	if not _boil.has(k):
		var best = null
		for p in w._town_plan(k):
			if p.kind == "house" and (best == null or int(p.w) * int(p.d) > int(best.w) * int(best.d)):
				best = p
		_boil[k] = best.off if best != null else Vector2.INF
	return b.off == _boil[k]


# ------------------------------------------------------------------ the mesh

## The surfaces of one building (a kit's parts), filled triangle by triangle.
class Mesher:
	var st := {}
	var used := {}   ## the surfaces given any triangle (an empty one is left out of the mesh)
	var col := Color.WHITE   ## the colour every vertex is given, unless one is passed (soot, a house's own tint)
	var vh := 5.0            ## metres of wall in its picture, up the wall
	var leaves: Array = []   ## the doors' leaves, hung on their hinges where the mesh is put (WTownDoors.hang_kit)

	func _init(parts: Array = ["wall", "roof", "trim"], wall_m := 5.0) -> void:
		vh = wall_m
		for p in parts:
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			st[p] = s

	## One triangle, facing `out` (Godot's front faces wind clockwise as seen).
	func tri(part: String, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, out: Vector3, ca := col, cb := col, cc := col) -> void:
		var nrm := (b - a).cross(c - a)
		if nrm.length_squared() < 1e-12:
			return
		if nrm.dot(out) < 0.0:
			var t := b; b = c; c = t
			var tu := ub; ub = uc; uc = tu
			var tc := cb; cb = cc; cc = tc
			nrm = -nrm
		nrm = nrm.normalized()
		var s: SurfaceTool = st[part]
		used[part] = true
		# a, then c, then b (written out: the small arrays made for each of hundreds of thousands of corners were
		# a good part of what raising the towns cost)
		s.set_normal(nrm)
		s.set_uv(ua)
		s.set_color(ca)
		s.add_vertex(a)
		s.set_normal(nrm)
		s.set_uv(uc)
		s.set_color(cc)
		s.add_vertex(c)
		s.set_normal(nrm)
		s.set_uv(ub)
		s.set_color(cb)
		s.add_vertex(b)

	## A door's leaf: not drawn into the mesh but hung on its own hinge, so it opens (WTownDoors). hinge: where it
	## hangs, the leaf running along +x from it, its outer face +z, shut; open_a: how far it swings in.
	func leaf(hinge: Transform3D, size: Vector3, uoff := 0.0, latch := true, open_a := PI * 0.5 - 0.15) -> void:
		leaves.append({"xf": hinge, "size": size, "uoff": uoff, "latch": latch, "open_a": open_a, "col": col})

	func quad(part: String, p: Array, uv: Array, out: Vector3, cols := []) -> void:
		var c: Array = cols if cols.size() == 4 else [col, col, col, col]
		tri(part, p[0], p[1], p[2], uv[0], uv[1], uv[2], out, c[0], c[1], c[2])
		tri(part, p[0], p[2], p[3], uv[0], uv[2], uv[3], out, c[0], c[2], c[3])

	## A box with its edges cut off (so every edge catches the light), placed by xf, painted from a trim strip:
	## u runs along the box's longest side on each face, v spans the strip.
	## The bevelled box's 44 triangles, worked out once: each corner as [signs, which axes reach the full half-size].
	static var _cb_tris: Array = []

	static func _cb_template() -> Array:
		if not _cb_tris.is_empty():
			return _cb_tris
		var out: Array = []
		# the six faces: on axis a the full half-size, the other two inset
		for a in 3:
			for sg in [-1.0, 1.0]:
				var ua := (a + 1) % 3
				var va := (a + 2) % 3
				var pts := []
				for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var sv := Vector3.ZERO
					var full := [false, false, false]
					sv[a] = sg
					full[a] = true
					sv[ua] = d.x
					sv[va] = d.y
					pts.append([sv, full])
				out.append([pts[0], pts[1], pts[2]])
				out.append([pts[0], pts[2], pts[3]])
		# the twelve cut edges
		for a in 3:
			var ua := (a + 1) % 3
			var va := (a + 2) % 3
			for su in [-1.0, 1.0]:
				for sv in [-1.0, 1.0]:
					var q := []
					for sa in [-1.0, 1.0]:
						var s1 := Vector3.ZERO
						s1[a] = sa
						s1[ua] = su
						s1[va] = sv
						var f1 := [false, false, false]
						f1[ua] = true
						var f2 := [false, false, false]
						f2[va] = true
						q.append([[s1, f1], [s1, f2]])
					out.append([q[0][0], q[1][0], q[1][1]])
					out.append([q[0][0], q[1][1], q[0][1]])
		# the eight cut corners
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var sv := Vector3(sx, sy, sz)
					out.append([[sv, [true, false, false]], [sv, [false, true, false]], [sv, [false, false, true]]])
		_cb_tris = out
		return out

	## A box with its edges cut off (so every edge catches the light), placed by xf, painted from a trim strip:
	## u runs along the box's longest side on each face, v spans the strip. Its corners come from the template above
	## (the same 44 triangles the box was once worked out into each time, at under two thirds the cost).
	func cbox(xf: Transform3D, size: Vector3, c: float, strip: String, uoff := 0.0, part := "trim") -> void:
		var h := size * 0.5
		c = minf(c, minf(h.x, minf(h.y, h.z)) * 0.45)
		var r: Array = TRIM[strip]
		var r0 := float(r[0])
		var r1 := float(r[1]) - 1.0
		var inset := h - Vector3(c, c, c)
		for tt in _cb_template():
			var t: Array = []
			for cn in tt:
				var sv: Vector3 = cn[0]
				var full: Array = cn[1]
				t.append(Vector3(sv.x * (h.x if full[0] else inset.x), sv.y * (h.y if full[1] else inset.y), sv.z * (h.z if full[2] else inset.z)))
			var t0: Vector3 = t[0]
			var t1: Vector3 = t[1]
			var t2: Vector3 = t[2]
			var n: Vector3 = (t1 - t0).cross(t2 - t0)
			var mid: Vector3 = (t0 + t1 + t2) / 3.0
			if n.dot(mid) < 0.0:
				n = -n
			var an := n.abs()
			var drop := 0 if an.x >= an.y and an.x >= an.z else (1 if an.y >= an.z else 2)
			var ax0 := (drop + 1) % 3
			var ax1 := (drop + 2) % 3
			var u_ax: int = ax0 if size[ax0] >= size[ax1] else ax1
			var v_ax: int = ax1 if u_ax == ax0 else ax0
			var hu: float = h[u_ax]
			var hv: float = h[v_ax]
			var sz_v: float = size[v_ax]
			var uv0 := Vector2((t0[u_ax] + hu) * PX / TRIM_PX + uoff, (r0 + clampf((t0[v_ax] + hv) / sz_v, 0.0, 1.0) * r1) / TRIM_PX)
			var uv1 := Vector2((t1[u_ax] + hu) * PX / TRIM_PX + uoff, (r0 + clampf((t1[v_ax] + hv) / sz_v, 0.0, 1.0) * r1) / TRIM_PX)
			var uv2 := Vector2((t2[u_ax] + hu) * PX / TRIM_PX + uoff, (r0 + clampf((t2[v_ax] + hv) / sz_v, 0.0, 1.0) * r1) / TRIM_PX)
			tri(part, xf * t0, xf * t1, xf * t2, uv0, uv1, uv2, xf.basis * n)

	## index: corners shared by the triangles of a face are kept once (a third less to hold, for the ruins' shells)
	func commit(mats: Dictionary, index := false) -> ArrayMesh:
		var am := ArrayMesh.new()
		for p in st:
			if not used.has(p):
				continue
			var s: SurfaceTool = st[p]
			if index:
				s.index()
			s.generate_tangents()
			s.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, mats[p])
		return am


# ------------------------------------------------------------------ Cinderwick's house

## A salt-block house over the plan's W by D (the door in the middle of the front, at door_x), on its floor
## at the node's origin. Adds the mesh to n and the walls' boxes to fb. Returns the roof's height over
## (x, z) above the walls' top, as WTownBuild._town_roof does, for what must clear it.
static func cinder_house(w, k: String, n: Node3D, fb: StaticBody3D, W: float, D: float, door_x: float, rr: RandomNumberGenerator, boil: bool, store := false) -> Callable:
	var m := Mesher.new()
	# Each house a little its own: a shade of the salt, and a little more or less sun on it
	var tint := Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.08)).lerp(Color(1.0, 0.97, 0.92), rr.randf_range(0.0, 0.6))
	m.col = tint
	var xo := W * 0.5 + T * 0.5     # the outer corner, along x and z
	var zo := D * 0.5 + T * 0.5
	var rise := zo * PITCH
	# The openings: [x along the wall from its start, y bottom, width, height, kind]
	var front: Array = [[door_x + xo - DOOR_W * 0.5, 0.0, DOOR_W, DOOR_H, "door"]]
	var cells := int(round(W / 3.0))
	var door_i := int((door_x + W * 0.5) / 3.0)
	for i in cells:
		if i != door_i and rr.randf() < 0.75 and not store:   # (the salt store: no window, one door)
			front.append([T * 0.5 + (i + 0.5) * 3.0 - WIN_W * 0.5, WIN_LO, WIN_W, WIN_HI - WIN_LO, "window"])
	var back: Array = []
	for i in cells:
		if rr.randf() < 0.35 and not boil and not store:   # (the boiling house's firebox stands along its back wall)
			back.append([T * 0.5 + (i + 0.5) * 3.0 - WIN_W * 0.5, WIN_LO, WIN_W, WIN_HI - WIN_LO, "window"])
	var dcells := int(round(D / 3.0))
	var sides := [[], []]
	for s in 2:
		for j in dcells:
			if rr.randf() < 0.4 and not store:
				sides[s].append([(j + 0.5) * 3.0 - WIN_W * 0.5, WIN_LO, WIN_W, WIN_HI - WIN_LO, "window"])
	# The walls: front and back run the whole width over the corners; the sides between them, with gables
	_wall(m, fb, Vector3(-xo, 0, D * 0.5), Vector3.RIGHT, Vector3.BACK, 2.0 * xo, 0.0, front, 0.0)
	_wall(m, fb, Vector3(xo, 0, -D * 0.5), Vector3.LEFT, Vector3.FORWARD, 2.0 * xo, 0.0, back, 1.3)
	_wall(m, fb, Vector3(W * 0.5, 0, D * 0.5 - T * 0.5), Vector3.FORWARD, Vector3.RIGHT, D - T, rise, sides[0], 2.1)
	_wall(m, fb, Vector3(-W * 0.5, 0, -D * 0.5 + T * 0.5), Vector3.BACK, Vector3.LEFT, D - T, rise, sides[1], 3.7)
	# A plate of black timber along the top of the long walls, under the eaves
	for s in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(0, H + 0.05, s * D * 0.5)), Vector3(2.0 * xo - 0.1, 0.12, T + 0.04), 0.03, "beam4", rr.randf())
	# Quoins at the four corners, laid long one way and then the other, course by course
	var courses := 6
	var ch := H / courses
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			for i in courses:
				var long_x: bool = (i % 2 == 0) == (cx * cz > 0.0)
				var L := 0.72 + rr.randf_range(-0.06, 0.06)
				var S := T + 0.05
				var size := Vector3(L, ch - 0.015, S) if long_x else Vector3(S, ch - 0.015, L)
				var at := Vector3(cx * (xo + 0.025 - size.x * 0.5), (i + 0.5) * ch, cz * (zo + 0.025 - size.z * 0.5))
				m.cbox(Transform3D(Basis(), at), size, 0.035, "quoin" if i % 2 == 0 else "quoin2", rr.randf())
	# The door: its frame of black timber, a salt threshold, and the red door open into the room
	var dx := door_x
	var fz := D * 0.5
	# (each piece of a frame stands a little into its opening, so no face of it lies in the plane of the reveal)
	m.cbox(Transform3D(Basis(), Vector3(dx, DOOR_H + 0.095, fz)), Vector3(DOOR_W + 0.5, 0.22, T + 0.06), 0.03, "beam", rr.randf())
	for s in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(dx + s * (DOOR_W * 0.5 + 0.045), DOOR_H * 0.5, fz)), Vector3(0.12, DOOR_H, T + 0.04), 0.02, "beam2", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(dx, 0.03, fz + 0.06)), Vector3(DOOR_W + 0.3, 0.08, T + 0.2), 0.02, "quoin", rr.randf())
	if store:
		_iron_door(m, fb, Vector3(dx, 0, fz), rr)
	else:
		# (the leaf hangs on its own hinge, shut, and opens: WTownDoors)
		m.leaf(Transform3D(Basis(), Vector3(dx - DOOR_W * 0.5 + 0.02, 0, fz - T * 0.5 - 0.03)), Vector3(1.0, 2.0, 0.06), rr.randf() * 0.3)
	# Windows: a timber lintel, a salt sill, a frame, and two weathered shutters folded back against the wall
	for spec in [[front, Vector3(-xo, 0, fz), Vector3.RIGHT, Vector3.BACK], [back, Vector3(xo, 0, -fz), Vector3.LEFT, Vector3.FORWARD],
			[sides[0], Vector3(W * 0.5, 0, fz - T * 0.5), Vector3.FORWARD, Vector3.RIGHT], [sides[1], Vector3(-W * 0.5, 0, -fz + T * 0.5), Vector3.BACK, Vector3.LEFT]]:
		var along: Vector3 = spec[2]
		var out: Vector3 = spec[3]
		var bs := Basis(along, Vector3.UP, out)
		for o in spec[0]:
			if o[4] != "window":
				continue
			var cx2: float = o[0] + o[2] * 0.5
			var c: Vector3 = spec[1] + along * cx2
			m.cbox(Transform3D(bs, c + Vector3(0, WIN_HI + 0.085, 0)), Vector3(WIN_W + 0.45, 0.2, T + 0.05), 0.03, "beam3", rr.randf())
			m.cbox(Transform3D(bs, c + Vector3(0, WIN_LO - 0.025, 0) + out * 0.05), Vector3(WIN_W + 0.25, 0.08, T + 0.12), 0.02, "quoin2", rr.randf())
			for s in [-1.0, 1.0]:
				m.cbox(Transform3D(bs, c + along * s * (WIN_W * 0.5 - 0.05) + Vector3(0, (WIN_LO + WIN_HI) * 0.5, 0)), Vector3(0.08, WIN_HI - WIN_LO, T * 0.5), 0.015, "beam4", rr.randf())
				# the shutter, hung on the outside at the opening's edge and swung back flat to the wall
				var sh_c: Vector3 = c + along * s * (WIN_W * 0.5 + 0.06 + WIN_W * 0.25) + out * (T * 0.5 + 0.03) + Vector3(0, (WIN_LO + WIN_HI) * 0.5, 0)
				m.cbox(Transform3D(bs, sh_c), Vector3(WIN_W * 0.5, WIN_HI - WIN_LO + 0.04, 0.04), 0.01, "boards", rr.randf())
			m.cbox(Transform3D(bs, c + Vector3(0, WIN_LO + 0.02, 0)), Vector3(WIN_W - 0.08, 0.06, T * 0.5), 0.015, "beam4", rr.randf())
	# The roof: two slopes from a ridge along x, out past the walls, its crust white; the eaves' boards
	# underneath, a crusted fascia at its foot, a ridge beam along the top
	var run := zo + EAVE
	var top := H + rise + SLAB / cos(atan(PITCH))      # the slope's top surface over the ridge line
	var rx := xo + VERGE
	for s in [-1.0, 1.0]:
		var ridge_y := top
		var eave_y := top - run * PITCH
		var ridge := [Vector3(-rx, ridge_y, 0), Vector3(rx, ridge_y, 0)]
		var eave := [Vector3(-rx, eave_y, s * run), Vector3(rx, eave_y, s * run)]
		var slope := sqrt(run * run + (run * PITCH) * (run * PITCH))
		var up := Vector3(0, 1, s * PITCH).normalized()
		var u0 := rr.randf() * 4.0
		m.quad("roof", [ridge[0], ridge[1], eave[1], eave[0]], [Vector2(u0 - rx / 4.0, 0), Vector2(u0 + rx / 4.0, 0), Vector2(u0 + rx / 4.0, slope / 4.0), Vector2(u0 - rx / 4.0, slope / 4.0)], up)
		# its underside, boards, a slab's depth below
		var dn := -up * SLAB
		var ub: Array = TRIM["boards"]
		var bv0: float = float(ub[0]) / TRIM_PX
		var bv1: float = float(ub[0] + ub[1] - 1) / TRIM_PX
		m.quad("trim", [ridge[0] + dn, ridge[1] + dn, eave[1] + dn, eave[0] + dn], [Vector2(0, bv0), Vector2(2 * rx * PX / TRIM_PX, bv0), Vector2(2 * rx * PX / TRIM_PX, bv1), Vector2(0, bv1)], -up)
		# the fascia at the eave, salt hanging from it
		var ev: Array = TRIM["eave"]
		var e0: float = float(ev[0]) / TRIM_PX
		var e1: float = float(ev[0] + 90) / TRIM_PX
		m.quad("trim", [eave[0], eave[1], eave[1] + dn - Vector3(0, 0.05, 0), eave[0] + dn - Vector3(0, 0.05, 0)], [Vector2(0, e0), Vector2(2 * rx * PX / TRIM_PX, e0), Vector2(2 * rx * PX / TRIM_PX, e1), Vector2(0, e1)], Vector3(0, -PITCH, s).normalized())
		# the verges at the gable ends
		for gx in [-1.0, 1.0]:
			var a := Vector3(gx * rx, ridge_y, 0)
			var b := Vector3(gx * rx, eave_y, s * run)
			m.quad("trim", [a, b, b + dn, a + dn], [Vector2(0, e0), Vector2(slope * PX / TRIM_PX, e0), Vector2(slope * PX / TRIM_PX, e1), Vector2(0, e1)], Vector3(gx, 0, 0))
	m.cbox(Transform3D(Basis(), Vector3(0, top + 0.04, 0)), Vector3(2 * rx + 0.1, 0.16, 0.3), 0.05, "eave", rr.randf())
	var roof_h := func(_x: float, z: float) -> float: return maxf(top - H - absf(z) * PITCH, 0.0)
	# A chimney of salt blocks for some, through the roof behind the ridge, sooted at its mouth
	if boil:
		_boil_chimney(w, m, n, fb, zo, rr)
	elif rr.randf() < 0.45 and not store:
		var cx := rr.randf_range(-W * 0.3, W * 0.3)
		var cz := -D * 0.25
		var foot := H - 0.1
		var head := H + float(roof_h.call(cx, cz + 0.36)) + 0.9
		var nc := int(ceil((head - foot) / 0.42))
		for i in nc:
			var y := foot + (i + 0.5) * (head - foot) / nc
			var soot := clampf(float(i - nc + 3) / 3.0, 0.0, 1.0)
			m.col = tint.darkened(0.55 * soot)
			m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.03, 0.03)), Vector3(cx, y, cz)), Vector3(0.72, (head - foot) / nc - 0.012, 0.72), 0.03, "quoin" if i % 2 else "quoin2", rr.randf())
		m.col = tint
		m.cbox(Transform3D(Basis(), Vector3(cx, head + 0.04, cz)), Vector3(0.84, 0.08, 0.84), 0.02, "iron")
		fb_box(fb, Vector3(0.72, head - foot, 0.72), Vector3(cx, (head + foot) * 0.5, cz))
		if w._town_smokes < 3:
			w._town_smokes += 1
			w._smoke(n.position + Vector3(cx, head + 0.25, cz).rotated(Vector3.UP, n.rotation.y))
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(mats(k))
	mi.name = "Kit"
	n.add_child(mi)
	WTownDoors.hang_kit(n, m, k)
	built.append(mi)
	count[k] = int(count.get(k, 0)) + 1
	return roof_h


## The salt store's one iron door (art bible, Town kits; Maud holds its key): shut in its frame, black iron
## plates riveted over oak, three straps across, a great lock and a hasp. It is not opened but at the Blink.
static func _iron_door(m: Mesher, fb: StaticBody3D, c: Vector3, rr: RandomNumberGenerator) -> void:
	var col := m.col
	m.col = Color(0.42, 0.4, 0.4)
	m.cbox(Transform3D(Basis(), c + Vector3(0, DOOR_H * 0.5, 0.02)), Vector3(DOOR_W, DOOR_H, 0.1), 0.01, "iron", rr.randf())
	m.col = Color(0.3, 0.29, 0.29)
	for y in [0.35, 1.0, 1.65]:
		m.cbox(Transform3D(Basis(), c + Vector3(0, y, 0.085)), Vector3(DOOR_W - 0.06, 0.1, 0.03), 0.01, "iron", rr.randf())
		for x in [-0.4, -0.2, 0.0, 0.2, 0.4]:
			m.cbox(Transform3D(Basis(), c + Vector3(x, y, 0.105)), Vector3(0.035, 0.035, 0.02), 0.01, "iron")
	m.cbox(Transform3D(Basis(), c + Vector3(0.36, 1.12, 0.12)), Vector3(0.2, 0.26, 0.08), 0.02, "iron", rr.randf())   # the lock
	m.cbox(Transform3D(Basis(), c + Vector3(0.36, 1.03, 0.165)), Vector3(0.03, 0.07, 0.01), 0.0, "beam")             # its keyhole
	m.col = col
	fb_box(fb, Vector3(DOOR_W, DOOR_H, 0.2), c + Vector3(0, DOOR_H * 0.5, 0))
	# (shut, but a real door: tried, it rattles on its lock)
	if fb.get_parent() is Node3D:
		WTownDoors.hang(fb.get_parent(), Transform3D(Basis(), c + Vector3(-DOOR_W * 0.5, 0, 0.13)), DOOR_W, DOOR_H, null,
			{"kind": "iron", "word": "iron door", "locked": "Locked, and the lock is heavy. Maud keeps the key."})


## The boiling house's chimney: Cinderwick's skyline. A tapering stack of salt blocks thirteen metres high
## against the back wall, bound with iron, black at its mouth, smoking from dawn (day books).
static func _boil_chimney(w, m: Mesher, n: Node3D, fb: StaticBody3D, zo: float, rr: RandomNumberGenerator) -> void:
	var tall := 13.0
	var cz := -zo - 0.75
	var base := 1.7
	var top_w := 1.15
	var nc := int(tall / 0.5)
	var tint := m.col
	# its foot sits on the land, which may be lower than the floor
	var foot := minf(w._ground_under(n, Vector3(0, 0, cz)), 0.0) - 0.2
	for i in nc:
		var t := float(i) / nc
		var wd := lerpf(base, top_w, t)
		var y0 := foot + (tall - foot) * float(i) / nc
		var y1 := foot + (tall - foot) * float(i + 1) / nc
		var soot := clampf((t - 0.7) / 0.3, 0.0, 1.0)
		m.col = tint.darkened(0.15 + 0.6 * soot * soot) if t > 0.55 else tint.darkened(0.06 * rr.randf())
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.02, 0.02)), Vector3(0, (y0 + y1) * 0.5, cz)), Vector3(wd, y1 - y0 - 0.015, wd), 0.04, "quoin" if i % 2 else "quoin2", rr.randf())
	m.col = tint
	# iron bands, every three metres, and an iron crown
	for y in [3.0, 6.0, 9.0, 12.0]:
		var wd := lerpf(base, top_w, (y - foot) / (tall - foot)) + 0.06
		m.cbox(Transform3D(Basis(), Vector3(0, y, cz)), Vector3(wd, 0.1, wd), 0.02, "iron", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, tall + 0.08, cz)), Vector3(top_w + 0.16, 0.16, top_w + 0.16), 0.03, "iron")
	fb_box(fb, Vector3(base, tall - foot, base), Vector3(0, (tall + foot) * 0.5, cz))
	w._smoke(n.position + Vector3(0, tall + 0.4, cz).rotated(Vector3.UP, n.rotation.y))
	w._smoke(n.position + Vector3(0.2, tall + 1.4, cz - 0.1).rotated(Vector3.UP, n.rotation.y))


## Inside the boiling house: what it is for, not a home. The firebox of salt blocks along the back wall
## (its flue out to the chimney), two iron pans of brine crusting white on it and the fire under them; salt
## sacks, rakes and water barrels along the walls; and the drying racks out behind it (day books: "the pans
## boil from dawn", "salt raked out in the afternoon"). No bed: the boilers sleep in their own houses.
static func boil_inside(w, k: String, n: Node3D, fb: StaticBody3D, W: float, D: float, rr: RandomNumberGenerator) -> void:
	var m := Mesher.new()
	var hw := minf(W - 1.2, 4.4)
	var hd := 1.2
	var hh := 0.8
	var hz := -D * 0.5 + T * 0.5 + hd * 0.5 + 0.02
	# the firebox: its sides and back of blocks, open at the front to the fire, a slab over it
	for s in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(s * (hw * 0.5 - 0.2), hh * 0.5, hz)), Vector3(0.4, hh, hd), 0.03, "quoin", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, hh * 0.5, hz - hd * 0.5 + 0.15)), Vector3(hw - 0.8, hh, 0.3), 0.03, "quoin2", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, hh + 0.06, hz)), Vector3(hw, 0.12, hd), 0.03, "quoin2", rr.randf())
	# sooted where the fire licks out of it
	m.col = Color(0.55, 0.5, 0.46)
	m.cbox(Transform3D(Basis(), Vector3(0, 0.04, hz + 0.05)), Vector3(hw - 0.8, 0.08, hd - 0.4), 0.02, "quoin")
	m.col = Color.WHITE
	# the two pans on it, iron, their brine dried white at the rim
	var pw := hw * 0.5 - 0.12
	for s in [-1.0, 1.0]:
		var px: float = s * (pw * 0.5 + 0.06)
		var y0 := hh + 0.12
		m.cbox(Transform3D(Basis(), Vector3(px, y0 + 0.02, hz)), Vector3(pw, 0.04, hd - 0.12), 0.01, "iron", rr.randf())
		for e in [[Vector3(0, 0.1, (hd - 0.12) * 0.5), Vector3(pw, 0.2, 0.04)], [Vector3(0, 0.1, -(hd - 0.12) * 0.5), Vector3(pw, 0.2, 0.04)],
				[Vector3(pw * 0.5, 0.1, 0), Vector3(0.04, 0.2, hd - 0.12)], [Vector3(-pw * 0.5, 0.1, 0), Vector3(0.04, 0.2, hd - 0.12)]]:
			m.cbox(Transform3D(Basis(), Vector3(px, y0, hz) + e[0]), e[1], 0.01, "iron", rr.randf())
		# the brine, and the salt crusting on it
		m.quad("roof", [Vector3(px - pw * 0.5 + 0.03, y0 + 0.14, hz - (hd - 0.12) * 0.5 + 0.03), Vector3(px + pw * 0.5 - 0.03, y0 + 0.14, hz - (hd - 0.12) * 0.5 + 0.03),
				Vector3(px + pw * 0.5 - 0.03, y0 + 0.14, hz + (hd - 0.12) * 0.5 - 0.03), Vector3(px - pw * 0.5 + 0.03, y0 + 0.14, hz + (hd - 0.12) * 0.5 - 0.03)],
				[Vector2(0, 0), Vector2(pw / 4.0, 0), Vector2(pw / 4.0, hd / 4.0), Vector2(0, hd / 4.0)], Vector3.UP)
	fb_box(fb, Vector3(hw, hh + 0.35, hd), Vector3(0, (hh + 0.35) * 0.5, hz))
	# a rack of rakes and paddles on the side wall, and a bench by the other
	var sx := W * 0.5 - T * 0.5 - 0.12
	m.cbox(Transform3D(Basis(), Vector3(sx, 1.7, -0.6)), Vector3(0.1, 0.1, 2.2), 0.02, "beam", rr.randf())
	for i in 4:
		var z := -1.5 + i * 0.6
		var lean := Basis(Vector3.FORWARD, 0.12)
		m.cbox(Transform3D(lean, Vector3(sx - 0.12, 0.95, z)), Vector3(0.05, 1.9, 0.05), 0.01, "beam2", rr.randf())
		m.cbox(Transform3D(lean, Vector3(sx - 0.06, 0.12, z)), Vector3(0.06, 0.22, 0.42), 0.01, "boards", rr.randf())
	var bx := -(W * 0.5 - T * 0.5 - 0.35)
	m.cbox(Transform3D(Basis(), Vector3(bx, 0.45, 0.6)), Vector3(0.6, 0.08, 2.0), 0.02, "boards", rr.randf())
	for z in [-0.3, 1.5]:
		m.cbox(Transform3D(Basis(), Vector3(bx, 0.21, z)), Vector3(0.5, 0.42, 0.08), 0.01, "beam3", rr.randf())
	fb_box(fb, Vector3(0.6, 0.5, 2.0), Vector3(bx, 0.25, 0.6))
	# the racks out behind: three tiers of boards on black posts, salt raked out on them to dry
	var rz := -D * 0.5 - T * 0.5 - 1.4
	var rx := minf(W * 0.5 - 0.6, 2.2)
	var rl := minf(W * 0.5 - 1.2, 1.8)
	if rl > 0.6:
		var rcx := rx - rl * 0.5 + 0.6
		for sxp in [-1.0, 1.0]:
			for szp in [-1.0, 1.0]:
				var px: float = rcx + sxp * rl * 0.5
				var pz: float = rz + szp * 0.4
				var g: float = minf(w._ground_under(n, Vector3(px, 0, pz)), 0.0) - 0.1
				m.cbox(Transform3D(Basis(), Vector3(px, (1.6 + g) * 0.5, pz)), Vector3(0.09, 1.6 - g, 0.09), 0.015, "beam2", rr.randf())
		for t in 3:
			var y := 0.45 + t * 0.48
			m.cbox(Transform3D(Basis(), Vector3(rcx, y, rz)), Vector3(rl + 0.1, 0.04, 0.85), 0.01, "boards", rr.randf())
			var salt := Vector3(rl - 0.1, 0.05, 0.7)
			m.cbox(Transform3D(Basis(), Vector3(rcx, y + 0.045, rz)), salt, 0.02, "quoin", rr.randf())
		fb_box(fb, Vector3(rl + 0.2, 1.7, 0.9), Vector3(rcx, 0.85, rz))
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(mats(k))
	n.add_child(mi)
	# the fire in the box, glowing out at the room
	var f := WFire.make(0.55, true, false)
	f.position = Vector3(0, 0.12, hz + 0.1)
	n.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.25)
	l.light_energy = 1.4
	l.omni_range = 7.0
	l.position = Vector3(0, 0.7, hz + 0.9)
	n.add_child(l)
	# what is kept: sacks of salt by the door, water in barrels, a bucket
	for i in 4:
		WDress.kp(n, "scan", "cement_bag", Vector3(-W * 0.5 + 0.75 + (i % 3) * 0.55, 0.0 if i < 3 else 0.2, D * 0.5 - 1.0), rr.randf_range(-0.3, 0.3), 1.3)
	WDress.kp(n, "scan", "barrel_03", Vector3(sx - 0.35, 0, 1.6), rr.randf(), 1.0, true)
	WDress.kp(n, "scan", "barrel_03", Vector3(sx - 0.35, 0, 2.4), rr.randf(), 1.0, true)
	WDress.kp(n, "scan", "wooden_bucket_01", Vector3(bx + 0.1, 0.49, 1.1), rr.randf(), 1.0)


static func fb_box(fb: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = at
	fb.add_child(cs)


## One wall: from `start` along `along` for L metres, its outer face toward `out`, H high (and a gable rising
## to `peak` over its middle), with openings cut in it. The faces are cut on a grid through the openings'
## edges, so soot can be painted in the vertex colours above each one. Adds its boxes to fb.
static func _wall(m: Mesher, fb: StaticBody3D, start: Vector3, along: Vector3, out: Vector3, L: float, peak: float, opens: Array, uoff: float,
		part := "wall", hgt := H, foot := -0.04, low := -1.0) -> void:
	var xs := [0.0, L]
	var ys := [foot, hgt]   # (on the ground: down to the plinth's top, a hand below the floor's)
	var x := 0.75
	while x < L - 0.2:
		xs.append(x)
		x += 0.75
	var y := 0.5
	while y < hgt - 0.1:
		ys.append(y)
		y += 0.5
	for o in opens:
		xs.append_array([o[0], o[0] + o[2]])
		ys.append_array([o[1], o[1] + o[3]])
	xs.sort()
	ys.sort()
	var at := func(px: float, py: float, side: float) -> Vector3: return start + along * px + Vector3(0, py, 0) + out * (side * T * 0.5)
	for o in opens:
		if o[4] == "window":
			wins.append([at.call(float(o[0]) + float(o[2]) * 0.5, float(o[1]) + float(o[3]) * 0.5, 1.0), Vector2(float(o[2]), float(o[3])), atan2(out.x, out.z)])
	var soot := func(px: float, py: float) -> Color:
		var c := m.col
		for o in opens:
			var top: float = o[1] + o[3]
			if py < top - 0.01:
				continue
			var dx: float = (px - (o[0] + o[2] * 0.5)) / (o[2] * (0.75 + (py - top) * 0.5))
			var k: float = exp(-dx * dx) * clampf(1.0 - (py - top) / 1.2, 0.0, 1.0)
			c = c.darkened(k * (0.45 if o[4] == "door" else 0.3))
		return c
	var vh := m.vh
	var y0w := start.y
	var uv := func(px: float, py: float) -> Vector2: return Vector2((px + uoff) / 4.0, 1.0 - (py + y0w) / vh)
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		if x1 - x0 < 0.001:
			continue
		for j in ys.size() - 1:
			var y0: float = ys[j]
			var y1: float = ys[j + 1]
			if y1 - y0 < 0.001:
				continue
			var hole := false
			for o in opens:
				if x0 >= o[0] - 0.001 and x1 <= o[0] + o[2] + 0.001 and y0 >= o[1] - 0.001 and y1 <= o[1] + o[3] + 0.001:
					hole = true
			if hole:
				continue
			var cs := [soot.call(x0, y0), soot.call(x1, y0), soot.call(x1, y1), soot.call(x0, y1)]
			m.quad(part, [at.call(x0, y0, 1.0), at.call(x1, y0, 1.0), at.call(x1, y1, 1.0), at.call(x0, y1, 1.0)],
				[uv.call(x0, y0), uv.call(x1, y0), uv.call(x1, y1), uv.call(x0, y1)], out, cs)
			# within: the same blocks, plain, without the weather's marks
			m.quad(part, [at.call(x0, y0, -1.0), at.call(x1, y0, -1.0), at.call(x1, y1, -1.0), at.call(x0, y1, -1.0)],
				[uv.call(x0, y0), uv.call(x1, y0), uv.call(x1, y1), uv.call(x0, y1)], -out)
	# the gable, both faces
	if peak > 0.0:
		for side in [1.0, -1.0]:
			var a: Vector3 = at.call(0.0, hgt, side)
			var b: Vector3 = at.call(L, hgt, side)
			var c: Vector3 = at.call(L * 0.5, hgt + peak, side)
			m.tri(part, a, b, c, uv.call(0.0, hgt), uv.call(L, hgt), uv.call(L * 0.5, hgt + peak), out * side)
	# the reveals round each opening, salt block cut back to the frame
	for o in opens:
		var x0: float = o[0]
		var x1: float = o[0] + o[2]
		var y0: float = o[1]
		var y1: float = o[1] + o[3]
		var pr := [[Vector2(x0, y0), Vector2(x0, y1), along], [Vector2(x1, y1), Vector2(x1, y0), -along], [Vector2(x0, y1), Vector2(x1, y1), Vector3.DOWN]]
		if y0 > 0.01:
			pr.append([Vector2(x1, y0), Vector2(x0, y0), Vector3.UP])
		for e in pr:
			var p: Vector2 = e[0]
			var q: Vector2 = e[1]
			m.quad(part, [at.call(p.x, p.y, 1.0), at.call(q.x, q.y, 1.0), at.call(q.x, q.y, -1.0), at.call(p.x, p.y, -1.0)],
				[uv.call(p.x, p.y), uv.call(q.x, q.y), uv.call(q.x, q.y) + Vector2(T / 4.0, 0), uv.call(p.x, p.y) + Vector2(T / 4.0, 0)], e[2])
	# its boxes: whole where nothing is cut, around the openings where something is
	var cuts := [0.0, L]
	for o in opens:
		cuts.append_array([o[0], o[0] + o[2]])
	cuts.sort()
	for i in cuts.size() - 1:
		var x0: float = cuts[i]
		var x1: float = cuts[i + 1]
		if x1 - x0 < 0.01:
			continue
		var mid := (x0 + x1) * 0.5
		var spans := [[low, hgt]]   # from below the floor (the slope's footing is the plinth's), to the top
		for o in opens:
			if mid > o[0] and mid < o[0] + o[2]:
				spans = [[low, o[1]], [o[1] + o[3], hgt]]
		for sp in spans:
			if sp[1] - sp[0] < 0.02:
				continue
			var c: Vector3 = start + along * mid + Vector3(0, (sp[0] + sp[1]) * 0.5, 0)
			var sz := along.abs() * (x1 - x0) + Vector3(0, sp[1] - sp[0], 0) + out.abs() * T
			fb_box(fb, sz, c)


# ------------------------------------------------------------------ the town's hooks

## Whether a town's kit houses lay their own upper floor (and the town leaves out its ceiling).
static func two_storey(k: String) -> bool:
	return k == "hesk"


## Builds a kit house's shell (and, for two storeys, the upper floor) for the town's _town_house (w: WTownBuild).
## Returns the roof's height over (x, z) above the walls' top, for what must clear it.
static func house(w, k: String, n: Node3D, fb: StaticBody3D, W: float, D: float, door_x: float, rr: RandomNumberGenerator, b: Dictionary) -> Callable:
	var rh: Callable
	wins = []
	if k == "hesk":
		rh = hesk_house(w, k, n, fb, W, D, door_x, rr, b.kind == "inn")
	elif PLAIN.has(k):
		rh = plain_house(w, k, n, fb, W, D, door_x, rr)
	elif ROUND.has(k):
		rh = felt_house(w, k, n, fb, W, D, door_x, rr)
	else:
		rh = cinder_house(w, k, n, fb, W, D, door_x, rr, is_boil(w, k, b))
	# its windows, for the town to glaze and light (WTownBuild): [centre on the wall's outer face, size, facing yaw]
	n.set_meta("windows", wins.duplicate())
	homes.append({"k": k, "at": n.position, "yaw": n.rotation.y, "W": W, "D": D, "door_x": door_x,
		"stair": float(n.get_meta("hesk_stair", 0.0)), "inn": b.kind == "inn", "boil": k == "cinderwick" and is_boil(w, k, b)})
	return rh


## Whether a town's inn is built from its kit: the one-storey towns', the tents' and Cinderwick's (Saint Hesk's
## has its own).
static func inn_kit(k: String) -> bool:
	return PLAIN.has(k) or ROUND.has(k) or k == "cinderwick"


static var _sign_ms := {}       ## the painted boards' materials, by picture
static var _sign_edge: StandardMaterial3D
static var _sign_font: Font

## The hanging signs' pictures (art bible: "Every shop, inn and hall has a hanging sign with a painted picture"),
## painted by tools/make_town_kit.py signs, and which trades hang which.
const SIGN_PICS := ["inn", "smith", "healer", "goods", "oil", "arms", "bread"]
const SIGN_OF_ROLE := {"smith": "smith", "healer": "healer", "trader": "goods", "oilwright": "oil", "quartermaster": "arms"}

## A painted sign's board (as The Dry Cup's), its middle at c in n's space and its faces turned by yaw (at 0 they
## face +z and -z): a plank edge, the picture painted on both faces, and the name on the band at its foot on both
## faces. s scales it (1: 1.3 m by 0.9 m, an inn's).
static func sign_board(n: Node3D, c: Vector3, yaw: float, pic: String, name: String, s := 1.0) -> void:
	if not _sign_ms.has(pic):
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = load("res://assets/textures/towns/signs/%s_albedo.png" % pic)
		sm.normal_enabled = true
		sm.normal_texture = load("res://assets/textures/towns/signs/%s_normal.png" % pic)
		sm.roughness = 0.75
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_sign_ms[pic] = sm
	if _sign_edge == null:
		_sign_edge = StandardMaterial3D.new()
		_sign_edge.albedo_color = Color(0.2, 0.15, 0.11)
		_sign_edge.roughness = 0.85
		_sign_font = load("res://assets/fonts/Marcellus-Regular.ttf")
	var b := Node3D.new()
	b.name = "Sign"
	b.position = c
	b.rotation.y = yaw
	n.add_child(b)
	var edge := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.3, 0.9, 0.06) * s
	edge.mesh = bm
	edge.material_override = _sign_edge
	b.add_child(edge)
	for f in [1.0, -1.0]:
		var face := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.3, 0.9) * s
		face.mesh = qm
		face.material_override = _sign_ms[pic]
		face.position = Vector3(0, 0, f * 0.032 * s)
		face.rotation.y = 0.0 if f > 0.0 else PI
		face.visibility_range_end = 160.0
		b.add_child(face)
		if name == "":
			continue
		var l := Label3D.new()
		l.text = name
		l.font = _sign_font
		l.font_size = 96
		l.pixel_size = 0.105 / 96.0 * s
		l.width = 1100.0
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.modulate = Color(0.95, 0.82, 0.55)
		l.outline_size = 0
		l.shaded = false
		l.double_sided = false
		l.position = Vector3(0, (-0.45 + 0.9 * (95.0 / 576.0)) * s, f * 0.036 * s)
		l.rotation.y = 0.0 if f > 0.0 else PI
		l.visibility_range_end = 60.0
		b.add_child(l)


## A sign hung on a bracket of its own: a post (from foot to top, in n's space at post), an arm reaching
## `toward` (flat) with a brace under it, and the board hung from the arm's end on two chains. For a business
## with no wall of its own to hang it from (a smithy's shed, a stall). s scales it all.
static func hang_sign(n: Node3D, fb: StaticBody3D, post: Vector3, foot: float, toward: Vector3, pic: String, name: String, s := 1.0, top := 3.0) -> void:
	if _sign_edge == null:
		sign_board(Node3D.new(), Vector3.ZERO, 0.0, pic, "")   # (makes the shared materials)
	var dir := Vector3(toward.x, 0, toward.z).normalized()
	var yaw := atan2(-dir.z, dir.x)   # turns +x to dir: the board's faces to either side of the arm
	var wood := _sign_edge
	var box := func(c: Vector3, size: Vector3, rot := 0.0) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = wood
		mi.position = post + Basis(Vector3.UP, yaw) * c
		mi.rotation = Vector3(0, yaw, rot)
		n.add_child(mi)
	var arm := 1.3 * s + 0.35
	box.call(Vector3(0, (top + foot) * 0.5 - post.y, 0), Vector3(0.16, top - foot, 0.16))
	box.call(Vector3(arm * 0.5, top - 0.15 - post.y, 0), Vector3(arm, 0.1, 0.1))
	box.call(Vector3(0.22, top - 0.42 - post.y, 0), Vector3(0.07, 0.6, 0.07), -PI * 0.25)
	var bx := 0.25 + 0.65 * s
	for cx in [-0.5, 0.5]:
		box.call(Vector3(bx + cx * s, top - 0.2 - 0.15 * s - post.y, 0), Vector3(0.02, 0.3 * s, 0.02))
	sign_board(n, post + Basis(Vector3.UP, yaw) * Vector3(bx, top - 0.2 - 0.3 * s - 0.45 * s - post.y, 0), yaw, pic, name, s)
	if fb != null:
		fb_box(fb, Vector3(0.16, top - foot, 0.16), Vector3(post.x, (top + foot) * 0.5, post.z))


## A sign hung out from a wall over a shop (as a city street's are): an iron bracket from the wall at `at` (in n's
## space), reaching `out`, a brace under it, and the board hung from it on two chains, edge-on to the wall so
## that it is read from along the street both ways.
static func wall_sign(n: Node3D, at: Vector3, out: Vector3, pic: String, name: String, s := 0.6) -> void:
	if _sign_edge == null:
		sign_board(Node3D.new(), Vector3.ZERO, 0.0, pic, "")
	var dir := Vector3(out.x, 0, out.z).normalized()
	var yaw := atan2(-dir.z, dir.x)
	var reach := 1.3 * s + 0.3
	for e in [[Vector3(reach * 0.5, 0, 0), Vector3(reach, 0.06, 0.06), 0.0], [Vector3(0.2, -0.22, 0), Vector3(0.05, 0.5, 0.05), -PI * 0.25]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = e[1]
		mi.mesh = bm
		mi.material_override = _sign_edge
		mi.position = at + Basis(Vector3.UP, yaw) * (e[0] as Vector3)
		mi.rotation = Vector3(0, yaw, float(e[2]))
		mi.visibility_range_end = 160.0
		n.add_child(mi)
	var bx := 0.2 + 0.65 * s
	for cx in [-0.5, 0.5]:
		var ch := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.02, 0.2, 0.02)
		ch.mesh = cm
		ch.material_override = _sign_edge
		ch.position = at + Basis(Vector3.UP, yaw) * Vector3(bx + cx * s, -0.1, 0)
		ch.visibility_range_end = 100.0
		n.add_child(ch)
	sign_board(n, at + Basis(Vector3.UP, yaw) * Vector3(bx, -0.2 - 0.45 * s, 0), yaw, pic, name, s)


## The businesses' names where no one's name is over the door (invented for the signs: Stefan to see them). By
## the picture their sign carries; a town or the city takes them in turn, so no two near ones match.
const SIGN_NAMES := {
	"smith": ["The Red Anvil", "Hammer and Tongs", "The Bellows", "The Iron Hand", "The Hot Coal", "The Ringing Anvil", "The Quench Tub", "The Spark and Tongs"],
	"goods": ["The Full Sack", "Fair Weights", "Odds and Ends", "The Open Hand", "Salt and Sundries", "The Honest Scale", "Wick and Twine", "The Last Coin"],
	"bread": ["The Warm Loaf", "Ash and Oven", "The Early Fire", "Crust and Crumb", "Morning Loaves", "The Bread Oven"],
	"oil": ["The Clay Jar", "The Full Jar", "Glaze and Wick", "The Oil Cellar", "Pots and Lamps"],
	"healer": ["The Green Sprig", "Bitterroot", "The Steaming Bowl", "Willow and Salve"],
	"arms": ["Powder and Shot", "The Crossed Guns"],
}

## The i'th business with sign pic in town or city k: its name.
static func sign_name(k: String, pic: String, i: int) -> String:
	var list: Array = SIGN_NAMES.get(pic, SIGN_NAMES["goods"])
	return list[(absi(hash(k + pic)) + i) % list.size()]


## The inn's hanging sign (art bible: every inn has a painted sign, "a lamp for the inn"): a post in the
## town's timber beside the door, a step out from the wall, an arm over toward the door and a painted board
## hung from it on two chains, facing the street, with the inn's name on it.
static func inn_sign(w, k: String, n: Node3D, fb: StaticBody3D, W: float, D: float, door_x: float, rr: RandomNumberGenerator, name := "") -> Vector3:
	var m := Mesher.new(STYLE[k].parts, float(STYLE[k].vh))
	var side := 1.0 if door_x <= 0.0 else -1.0
	var px := door_x + side * 2.3
	var pz := D * 0.5 + (1.9 if ROUND.has(k) else 1.1)
	var foot := minf(0.0, float(w._ground_under(n, Vector3(px, 0, pz)))) - 0.15
	var top := 3.2
	var post := "beam"
	m.cbox(Transform3D(Basis(), Vector3(px, (top + foot) * 0.5, pz)), Vector3(0.18, top - foot, 0.18), 0.03, post, rr.randf())
	var ax := px - side * 0.75
	m.cbox(Transform3D(Basis(), Vector3(ax, top - 0.18, pz)), Vector3(1.6, 0.12, 0.12), 0.02, post, rr.randf())
	# a brace under the arm
	var bl := 0.6
	m.cbox(Transform3D(Basis(Vector3.BACK, side * PI * 0.25), Vector3(px - side * 0.21, top - 0.42, pz)), Vector3(0.08, bl, 0.08), 0.01, post, rr.randf())
	var bx := ax - side * 0.05
	m.col = Color(0.3, 0.3, 0.3)   # (the chains dark, whatever the town's iron strip holds)
	for cx in [-0.5, 0.5]:
		m.cbox(Transform3D(Basis(), Vector3(bx + cx, top - 0.42, pz)), Vector3(0.025, 0.36, 0.025), 0.0, "iron")
	m.col = Color.WHITE
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(mats(k))
	n.add_child(mi)
	fb_box(fb, Vector3(0.18, top - foot, 0.18), Vector3(px, (top + foot) * 0.5, pz))
	# the board: a plank edge, the lamp painted on both faces, and the inn's name
	var cy := top - 0.6 - 0.45
	sign_board(n, Vector3(bx, cy, pz), 0.0, "inn", name)
	return Vector3(bx, cy - 0.45 + 0.9 * (95.0 / 576.0), pz + 0.035)


## Furnishes a kit house that is not an ordinary home (the boiling house), or one whose rooms the kit lays
## out itself (Hesk's two storeys). False: the town furnishes it as any house.
static func inside(w, k: String, n: Node3D, fb: StaticBody3D, W: float, D: float, rr: RandomNumberGenerator, b: Dictionary) -> bool:
	if k == "cinderwick" and is_boil(w, k, b):
		boil_inside(w, k, n, fb, W, D, rr)
		return true
	if k == "hesk":
		hesk_inside(w, n, W, D, rr)
		return true
	if ROUND.has(k):
		felt_inside(w, n, W, D, rr)
		return true
	return false


# ------------------------------------------------------------------ Saint Hesk's Crossing

## Hesk's townhouse (art bible, Town kits): two storeys, the ground one of dressed grey stone, the upper one
## limewashed; a steep slate roof; pale stone quoins up the corners and a string course between the storeys;
## indigo shutters and an indigo door with brass. Inside, a stair of oak along the back wall up to a boarded
## upper floor, open under the rafters.
const HK_UP := 2.7        ## the upper storey's walls, from the floor to the eaves
const HK_PITCH := 1.0     ## 45 degrees: a steep roof to shed the rain
const HK_FLOOR := 3.12    ## the upper floor's top, where the town's ceilings are
const HK_STAIR_W := 1.05
const HK_STEPS := 16      ## risers from the ground floor to the upper one
const HK_TREAD := 0.25
const HK_LIME := [Color(1, 1, 1), Color(1.0, 0.97, 0.9), Color(0.98, 0.95, 0.88), Color(1.0, 0.94, 0.88), Color(0.95, 0.96, 0.98)]


## inn: the city's inn, its stair climbing toward its counter's end (away from the tables and the beds over them).
static func hesk_house(w, k: String, n: Node3D, fb: StaticBody3D, W: float, D: float, door_x: float, rr: RandomNumberGenerator, inn := false) -> Callable:
	var m := Mesher.new(STYLE[k].parts, float(STYLE[k].vh))
	var stone := Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.1))
	var lime: Color = HK_LIME[rr.randi() % HK_LIME.size()]
	var xo := W * 0.5 + T * 0.5
	var zo := D * 0.5 + T * 0.5
	var H1 := H
	var top := H1 + HK_UP
	var rise := zo * HK_PITCH
	# Which way the stair climbs along the back wall: toward +x (s = 1) or -x
	var s := 1.0 if rr.randf() < 0.5 or inn else -1.0
	n.set_meta("hesk_stair", s)
	n.set_meta("hesk_door", door_x)
	var win := func(at_x: float, lo: float, hi: float) -> Array: return [at_x - WIN_W * 0.5, lo, WIN_W, hi - lo, "window"]
	# The openings. Ground: the door, windows either side; none at the back, where the stair runs.
	var cells := int(round(W / 3.0))
	var dcells := int(round(D / 3.0))
	var door_i := int((door_x + W * 0.5) / 3.0)
	var g_front: Array = [[door_x + xo - DOOR_W * 0.5, 0.0, DOOR_W, DOOR_H, "door"]]
	var u_front: Array = []
	var u_back: Array = []
	for i in cells:
		var cx := T * 0.5 + (i + 0.5) * 3.0
		if i != door_i and rr.randf() < 0.85:
			g_front.append(win.call(cx, WIN_LO, WIN_HI))
		if rr.randf() < 0.9:
			u_front.append(win.call(cx, 0.75, 1.85))
		if rr.randf() < 0.5:
			u_back.append(win.call(cx, 0.75, 1.85))
	var g_sides := [[], []]
	for si in 2:
		for j in dcells:
			if rr.randf() < 0.45:
				g_sides[si].append(win.call((j + 0.5) * 3.0, WIN_LO, WIN_HI))
	# Ground storey, stone, its top a little into the string course
	m.col = stone
	_wall(m, fb, Vector3(-xo, 0, D * 0.5), Vector3.RIGHT, Vector3.BACK, 2.0 * xo, 0.0, g_front, 0.0, "stone", H1)
	_wall(m, fb, Vector3(xo, 0, -D * 0.5), Vector3.LEFT, Vector3.FORWARD, 2.0 * xo, 0.0, [], 1.3, "stone", H1)
	_wall(m, fb, Vector3(W * 0.5, 0, D * 0.5 - T * 0.5), Vector3.FORWARD, Vector3.RIGHT, D - T, 0.0, g_sides[0], 2.1, "stone", H1)
	_wall(m, fb, Vector3(-W * 0.5, 0, -D * 0.5 + T * 0.5), Vector3.BACK, Vector3.LEFT, D - T, 0.0, g_sides[1], 3.7, "stone", H1)
	# Upper storey, limewashed, the gables on the sides
	m.col = lime
	_wall(m, fb, Vector3(-xo, H1, D * 0.5), Vector3.RIGHT, Vector3.BACK, 2.0 * xo, 0.0, u_front, 0.4, "lime", HK_UP, 0.0, 0.0)
	_wall(m, fb, Vector3(xo, H1, -D * 0.5), Vector3.LEFT, Vector3.FORWARD, 2.0 * xo, 0.0, u_back, 2.2, "lime", HK_UP, 0.0, 0.0)
	_wall(m, fb, Vector3(W * 0.5, H1, D * 0.5 - T * 0.5), Vector3.FORWARD, Vector3.RIGHT, D - T, rise, [], 1.1, "lime", HK_UP, 0.0, 0.0)
	_wall(m, fb, Vector3(-W * 0.5, H1, -D * 0.5 + T * 0.5), Vector3.BACK, Vector3.LEFT, D - T, rise, [], 3.1, "lime", HK_UP, 0.0, 0.0)
	m.col = stone
	# The string course between the storeys, and an oak plate under the eaves
	for sz in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(0, H1 + 0.02, sz * D * 0.5)), Vector3(2.0 * xo + 0.1, 0.22, T + 0.1), 0.03, "quoin2", rr.randf())
		m.cbox(Transform3D(Basis(), Vector3(0, top + 0.05, sz * D * 0.5)), Vector3(2.0 * xo - 0.1, 0.12, T + 0.04), 0.03, "beam4", rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(sx * W * 0.5, H1 + 0.02, 0)), Vector3(T + 0.1, 0.22, D - T - 0.02), 0.03, "quoin2", rr.randf())
	# Quoins up both storeys, long one way and then the other
	var courses := 12
	var ch := top / courses
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			for i in courses:
				var long_x: bool = (i % 2 == 0) == (cx * cz > 0.0)
				var L := 0.62 + rr.randf_range(-0.05, 0.05)
				var S := T + 0.05
				var size := Vector3(L, ch - 0.012, S) if long_x else Vector3(S, ch - 0.012, L)
				var at := Vector3(cx * (xo + 0.025 - size.x * 0.5), (i + 0.5) * ch, cz * (zo + 0.025 - size.z * 0.5))
				m.cbox(Transform3D(Basis(), at), size, 0.03, "quoin" if i % 2 == 0 else "quoin2", rr.randf())
	# The door: a dressed stone surround, a step, the indigo door open into the room
	var fz := D * 0.5
	m.cbox(Transform3D(Basis(), Vector3(door_x, DOOR_H + 0.13, fz + 0.02)), Vector3(DOOR_W + 0.6, 0.3, T + 0.1), 0.03, "quoin", rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(door_x + sx * (DOOR_W * 0.5 + 0.1), DOOR_H * 0.5, fz + 0.02)), Vector3(0.2, DOOR_H, T + 0.08), 0.02, "quoin2", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(door_x, 0.03, fz + 0.08)), Vector3(DOOR_W + 0.5, 0.08, T + 0.25), 0.02, "quoin", rr.randf())
	m.col = Color.WHITE
	# (the leaf hangs on its own hinge, shut, and opens: WTownDoors)
	m.leaf(Transform3D(Basis(), Vector3(door_x - DOOR_W * 0.5 + 0.02, 0, fz - T * 0.5 - 0.03)), Vector3(1.0, 2.0, 0.06), rr.randf() * 0.3)
	# The windows, stone below, limewash above: a stone lintel and sill, an oak frame, indigo shutters
	var walls := [
		[g_front, Vector3(-xo, 0, fz), Vector3.RIGHT, Vector3.BACK],
		[g_sides[0], Vector3(W * 0.5, 0, fz - T * 0.5), Vector3.FORWARD, Vector3.RIGHT],
		[g_sides[1], Vector3(-W * 0.5, 0, -fz + T * 0.5), Vector3.BACK, Vector3.LEFT],
		[u_front, Vector3(-xo, H1, fz), Vector3.RIGHT, Vector3.BACK],
		[u_back, Vector3(xo, H1, -fz), Vector3.LEFT, Vector3.FORWARD]]
	for spec in walls:
		var along: Vector3 = spec[2]
		var out: Vector3 = spec[3]
		var bs := Basis(along, Vector3.UP, out)
		for o in spec[0]:
			if o[4] != "window":
				continue
			var lo: float = o[1]
			var hi: float = o[1] + o[3]
			var c: Vector3 = spec[1] + along * (float(o[0]) + float(o[2]) * 0.5)
			m.col = stone
			m.cbox(Transform3D(bs, c + Vector3(0, hi + 0.1, 0) + out * 0.02), Vector3(WIN_W + 0.4, 0.2, T + 0.08), 0.03, "quoin", rr.randf())
			m.cbox(Transform3D(bs, c + Vector3(0, lo - 0.03, 0) + out * 0.05), Vector3(WIN_W + 0.3, 0.09, T + 0.14), 0.02, "quoin2", rr.randf())
			m.col = Color.WHITE
			for sx in [-1.0, 1.0]:
				m.cbox(Transform3D(bs, c + along * sx * (WIN_W * 0.5 - 0.05) + Vector3(0, (lo + hi) * 0.5, 0)), Vector3(0.08, hi - lo, T * 0.5), 0.015, "beam4", rr.randf())
				var sh_c: Vector3 = c + along * sx * (WIN_W * 0.5 + 0.12 + WIN_W * 0.25) + out * (T * 0.5 + 0.03) + Vector3(0, (lo + hi) * 0.5, 0)
				m.cbox(Transform3D(bs, sh_c), Vector3(WIN_W * 0.5, hi - lo + 0.04, 0.04), 0.01, "boards_a", rr.randf())
			m.cbox(Transform3D(bs, c + Vector3(0, lo + 0.02, 0)), Vector3(WIN_W - 0.08, 0.06, T * 0.5), 0.015, "beam4", rr.randf())
	# The upper floor, and the stair up to it
	m.col = Color.WHITE
	_hesk_floor(m, fb, W, D, s, rr)
	# The roof: slate, steep, an oak soffit under the eaves, lead along the ridge
	m.col = Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.08))
	var roof_top := _roof(m, xo, zo, top, HK_PITCH, 0.35, 0.25, "boards_b", "iron", rr)
	var roof_h := func(_x: float, z: float) -> float: return maxf(roof_top - top - absf(z) * HK_PITCH, 0.0)
	# Chimneys of dressed stone, soot-streaked: a stack up the inside of a gable wall from the upper floor (away
	# from the stair's head) and out through the ridge; a pot of iron on each
	m.col = stone
	var nch := 2 if W > 7.0 and rr.randf() < 0.4 else 1
	for ci in nch:
		var cx := (-s if ci == 0 else s) * (W * 0.5 - T * 0.5 - 0.3)
		var cz := 0.0
		var foot := HK_FLOOR
		var head := roof_top + 0.9
		var nc := int(ceil((head - foot) / 0.45))
		for i in nc:
			var y := foot + (i + 0.5) * (head - foot) / nc
			var soot := clampf(float(i - nc + 4) / 4.0, 0.0, 1.0)
			m.col = stone.darkened(0.5 * soot)
			m.cbox(Transform3D(Basis(), Vector3(cx, y, cz)), Vector3(0.6, (head - foot) / nc - 0.01, 0.8), 0.02, "quoin" if i % 2 else "quoin2", rr.randf())
		m.col = stone.darkened(0.45)
		m.cbox(Transform3D(Basis(), Vector3(cx, head + 0.05, cz)), Vector3(0.72, 0.1, 0.92), 0.02, "quoin")
		m.col = Color.WHITE
		m.cbox(Transform3D(Basis(), Vector3(cx, head + 0.25, cz)), Vector3(0.22, 0.3, 0.22), 0.03, "iron", rr.randf())
		fb_box(fb, Vector3(0.6, head - foot, 0.8), Vector3(cx, (head + foot) * 0.5, cz))
		if w._town_smokes < 3:
			w._town_smokes += 1
			w._smoke(n.position + Vector3(cx, head + 0.5, cz).rotated(Vector3.UP, n.rotation.y))
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(mats(k))
	mi.name = "Kit"
	n.add_child(mi)
	WTownDoors.hang_kit(n, m, k)
	built.append(mi)
	count[k] = int(count.get(k, 0)) + 1
	# The upper room's own light
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.52)
	l.light_energy = 0.7
	l.omni_range = 5.5
	l.position = Vector3(0, HK_FLOOR + 1.9, D * 0.15)
	n.add_child(l)
	return roof_h


## Where the stair stands, as [low x, high x (where it meets the floor), its back z, its front z].
static func _hesk_stair(W: float, D: float, s: float) -> Array:
	var run := (HK_STEPS - 1) * HK_TREAD
	var x1 := s * (W * 0.5 - T * 0.5 - 1.0)
	var x0 := x1 - s * run
	var zb := -D * 0.5 + T * 0.5
	return [x0, x1, zb, zb + HK_STAIR_W]


## The boarded upper floor (its top at HK_FLOOR, joists beneath), with the stairwell left open along the back
## wall and a rail round it; and the oak stair up, its steps solid to the ground, a ramp under the feet.
static func _hesk_floor(m: Mesher, fb: StaticBody3D, W: float, D: float, s: float, rr: RandomNumberGenerator) -> void:
	var st := _hesk_stair(W, D, s)
	var hx0 := minf(st[0], st[1])
	var hx1 := maxf(st[0], st[1])
	var zb: float = st[2]
	var zf: float = st[3]
	var hw := W * 0.5
	var hd := D * 0.5
	var y1 := HK_FLOOR
	var y0 := HK_FLOOR - 0.06
	var strips := ["beam", "beam2", "beam3", "beam4"]
	# Boards along x, a quarter metre each, across the floor from the back wall to the front: each row whole,
	# but those over the stairwell cut round it
	var z := -hd
	var row := 0
	while z < hd - 0.001:
		var z2 := minf(z + 0.25, hd)
		var spans := [[-hw, hw]]
		if z2 > zb + 0.001 and z < zf - 0.001:
			spans = [[-hw, hx0], [hx1, hw]]
		for sp in spans:
			if sp[1] - sp[0] < 0.01:
				continue
			var a := Vector3(sp[0], y1, z)
			var b := Vector3(sp[1], y1, z2)
			var r: Array = TRIM[strips[row % 4]]
			var v0 := (float(r[0]) + 1.0) / TRIM_PX
			var v1 := (float(r[0]) + float(r[1]) - 2.0) / TRIM_PX
			var u0 := rr.randf() * 2.0
			var u1 := u0 + (b.x - a.x) * PX / TRIM_PX
			m.quad("trim", [Vector3(a.x, y1, a.z), Vector3(b.x, y1, a.z), Vector3(b.x, y1, b.z), Vector3(a.x, y1, b.z)],
				[Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], Vector3.UP)
			m.quad("trim", [Vector3(a.x, y0, a.z), Vector3(b.x, y0, a.z), Vector3(b.x, y0, b.z), Vector3(a.x, y0, b.z)],
				[Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], Vector3.DOWN)
		z = z2
		row += 1
	# the boards' edge round the stairwell, and the joists under the floor, front to back, cut at the well
	for e in [[Vector3((hx0 + hx1) * 0.5, (y0 + y1) * 0.5, zf), Vector3(hx1 - hx0, y1 - y0, 0.02)],
			[Vector3(st[0], (y0 + y1) * 0.5, (zb + zf) * 0.5), Vector3(0.02, y1 - y0, zf - zb)]]:
		m.cbox(Transform3D(Basis(), e[0]), e[1], 0.0, "beam2")
	m.cbox(Transform3D(Basis(), Vector3((hx0 + hx1) * 0.5, y0 - 0.09, zf + 0.08)), Vector3(hx1 - hx0 + 0.16, 0.18, 0.16), 0.02, "beam", rr.randf())
	var jx := -hw + T * 0.5 + 0.5
	while jx < hw - T * 0.5 - 0.3:
		var back := -hd + T * 0.5
		if jx > hx0 - 0.1 and jx < hx1 + 0.1:
			back = zf + 0.16
		m.cbox(Transform3D(Basis(), Vector3(jx, y0 - 0.09, (back + hd - T * 0.5) * 0.5)), Vector3(0.12, 0.18, hd - T * 0.5 - back), 0.02, "beam3", rr.randf())
		jx += 1.0
	# its boxes: the floor before the well, and beside it at either end
	fb_box(fb, Vector3(W, 0.12, hd - zf), Vector3(0, y1 - 0.06, (zf + hd) * 0.5))
	for sp in [[-hw, hx0], [hx1, hw]]:
		if sp[1] - sp[0] > 0.02:
			fb_box(fb, Vector3(sp[1] - sp[0], 0.12, zf + hd), Vector3((sp[0] + sp[1]) * 0.5, y1 - 0.06, (zf - hd) * 0.5))
	# The rail round the well, on the floor: along its open side, and across its low end
	var ry := y1 + 0.95
	var rz := zf + 0.05
	m.cbox(Transform3D(Basis(), Vector3((hx0 + hx1) * 0.5, ry, rz)), Vector3(hx1 - hx0 + 0.08, 0.08, 0.08), 0.015, "beam", rr.randf())
	var nposts := int(ceil((hx1 - hx0) / 0.9))
	for i in nposts + 1:
		var px := hx0 + (hx1 - hx0) * float(i) / nposts
		m.cbox(Transform3D(Basis(), Vector3(px, (y1 + ry) * 0.5, rz)), Vector3(0.08, ry - y1, 0.08), 0.015, "beam2", rr.randf())
	var ex: float = st[0] - s * 0.05
	m.cbox(Transform3D(Basis(), Vector3(ex, ry, (zb + rz) * 0.5)), Vector3(0.08, 0.08, rz - zb), 0.015, "beam", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(ex, (y1 + ry) * 0.5, (zb + rz) * 0.5)), Vector3(0.06, ry - y1, 0.06), 0.015, "beam2", rr.randf())
	fb_box(fb, Vector3(hx1 - hx0, 1.0, 0.1), Vector3((hx0 + hx1) * 0.5, y1 + 0.5, rz))
	fb_box(fb, Vector3(0.1, 1.0, rz - zb), Vector3(ex, y1 + 0.5, (zb + rz) * 0.5))
	# The stair: oak steps, each solid down to the floor, climbing toward s
	var r := HK_FLOOR / HK_STEPS
	var sw := HK_STAIR_W
	var zc := zb + sw * 0.5
	for i in HK_STEPS - 1:
		var x_a: float = st[0] + s * i * HK_TREAD
		var tp := (i + 1) * r
		m.cbox(Transform3D(Basis(), Vector3(x_a + s * HK_TREAD * 0.5, tp * 0.5, zc)), Vector3(HK_TREAD - 0.004, tp, sw), 0.012, strips[i % 4], rr.randf())
	# the feet's ramp along the nosings, from the floor before the first step to the upper floor's edge
	var p0 := Vector2(st[0] - s * HK_TREAD, 0.0)
	var p1 := Vector2(st[1], HK_FLOOR)
	var len := p0.distance_to(p1)
	var ang := atan2(HK_FLOOR, absf(p1.x - p0.x))
	var nrm := Vector2(-s * sin(ang), cos(ang))
	var mid := (p0 + p1) * 0.5 - nrm * 0.1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(len, 0.2, sw)
	cs.shape = bx
	cs.position = Vector3(mid.x, mid.y, zc)
	cs.rotation.z = s * ang
	fb.add_child(cs)
	# ...and the steps' bulk under it, so nothing walks into the stair's side
	for g in 5:
		var i0 := g * 3
		var xa: float = st[0] + s * i0 * HK_TREAD
		var xb: float = st[0] + s * minf(i0 + 3, HK_STEPS - 1) * HK_TREAD
		var tp := (i0 + 1) * r - 0.02
		fb_box(fb, Vector3(absf(xb - xa), tp, sw), Vector3((xa + xb) * 0.5, tp * 0.5, zc))


## A pitched roof over walls whose outer corners are at ±xo, ±zo, its eaves at `base`, its ridge along x:
## two slopes of the roof surface, a soffit of `under` boards beneath them, a fascia at each eave, verges at
## the gables, a `cap` along the ridge. Returns the slopes' top over the ridge line.
static func _roof(m: Mesher, xo: float, zo: float, base: float, pitch: float, eave: float, verge: float, under: String, cap: String, rr: RandomNumberGenerator) -> float:
	var rise := zo * pitch
	var run := zo + eave
	var top := base + rise + SLAB / cos(atan(pitch))
	var rx := xo + verge
	var slope := sqrt(run * run + (run * pitch) * (run * pitch))
	for s in [-1.0, 1.0]:
		var eave_y := top - run * pitch
		var ridge := [Vector3(-rx, top, 0), Vector3(rx, top, 0)]
		var ev := [Vector3(-rx, eave_y, s * run), Vector3(rx, eave_y, s * run)]
		var up := Vector3(0, 1, s * pitch).normalized()
		var u0 := rr.randf() * 4.0
		m.quad("roof", [ridge[0], ridge[1], ev[1], ev[0]], [Vector2(u0 - rx / 4.0, 0), Vector2(u0 + rx / 4.0, 0), Vector2(u0 + rx / 4.0, slope / 4.0), Vector2(u0 - rx / 4.0, slope / 4.0)], up)
		var dn := -up * SLAB
		var ub: Array = TRIM[under]
		var bv0: float = float(ub[0]) / TRIM_PX
		var bv1: float = float(ub[0] + ub[1] - 1) / TRIM_PX
		var uu := 2 * rx * PX / TRIM_PX
		m.quad("trim", [ridge[0] + dn, ridge[1] + dn, ev[1] + dn, ev[0] + dn], [Vector2(0, bv0), Vector2(uu, bv0), Vector2(uu, bv1), Vector2(0, bv1)], -up)
		var et: Array = TRIM["eave"]
		var e0: float = float(et[0]) / TRIM_PX
		var e1: float = float(et[0] + 90) / TRIM_PX
		m.quad("trim", [ev[0], ev[1], ev[1] + dn - Vector3(0, 0.05, 0), ev[0] + dn - Vector3(0, 0.05, 0)], [Vector2(0, e0), Vector2(uu, e0), Vector2(uu, e1), Vector2(0, e1)], Vector3(0, -pitch, s).normalized())
		for gx in [-1.0, 1.0]:
			var a := Vector3(gx * rx, top, 0)
			var b := Vector3(gx * rx, eave_y, s * run)
			m.quad("trim", [a, b, b + dn, a + dn], [Vector2(0, e0), Vector2(slope * PX / TRIM_PX, e0), Vector2(slope * PX / TRIM_PX, e1), Vector2(0, e1)], Vector3(gx, 0, 0))
	m.cbox(Transform3D(Basis(), Vector3(0, top + 0.03, 0)), Vector3(2 * rx + 0.06, 0.14, 0.3), 0.04, cap, rr.randf())
	return top


## Hesk's two rooms: below, where the household eats and cooks (table and chairs, the stove, a cupboard, a
## rug, a bench); above, where it sleeps (a bed, a stand by it, a chest of drawers, a rug), under the rafters. The stair along the back wall
## is kept clear.
static func hesk_inside(w, n: Node3D, W: float, D: float, rr: RandomNumberGenerator) -> void:
	var s: float = n.get_meta("hesk_stair", 1.0)
	var st := _hesk_stair(W, D, s)
	var zf: float = st[3]
	# Below: the table toward the low end of the stair, the stove by the side wall under its head
	var tx := -s * (W * 0.5 - 1.5)
	var tz := (zf + D * 0.5) * 0.5 - 0.2
	w._furnish(n, "table", Vector3(tx, 0, tz), PI * 0.5)
	WDress.table_top(n, Vector3(tx, 0.76, tz), PI * 0.5, rr)
	w._furnish(n, "chair", Vector3(tx, 0, tz + 1.1), PI)
	if rr.randf() < 0.6:
		w._furnish(n, "chair", Vector3(tx + s * 0.9, 0, tz), -PI * 0.5 * s)
	var sv := Vector3(s * (W * 0.5 - 0.6), 0, zf + 0.5)   # under the stair's head, out of the door's way
	var stove: StaticBody3D = w._furnish(n, "stove", sv, -PI * 0.5 * s)
	var pot := "pot-stew" if rr.randf() < 0.6 else "frying-pan"
	if stove != null:   # (on it, wherever there was room for it)
		WDress.kp(n, "food", pot, (stove.get_parent() as Node3D).position + Vector3(0, 0.99, 0), rr.randf() * TAU, 0.8, false, Vector3.ZERO, 60.0)
	if D > 7.0:
		w._furnish(n, "shelf", Vector3(-s * (W * 0.5 - 0.6), 0, zf + 0.9), PI * 0.5 * -s)
	if rr.randf() < 0.7:
		w._furnish(n, "rug", Vector3(0.2 * s, 0.02, (zf + D * 0.5) * 0.5), rr.randf() * 0.3)
	# Above: the bed in the front corner away from the stair's head, a rug, a shelf by the gable
	var up := HK_FLOOR
	w._furnish(n, "bed", Vector3(-s * (W * 0.5 - 1.1), up, D * 0.5 - 1.3), PI)
	if rr.randf() < 0.8:
		w._furnish(n, "rug", Vector3(0.0, up + 0.02, (zf + D * 0.5) * 0.5 + 0.3), rr.randf() * 0.3)
	w._furnish(n, "dresser" if Game.town_art else "shelf", Vector3(s * (W * 0.5 - 0.6), up, D * 0.5 - 1.2), -PI * 0.5 * s)
	if Game.town_art and rr.randf() < 0.7:
		w._furnish(n, "nightstand", Vector3(-s * (W * 0.5 - 2.25), up, D * 0.5 - 0.6), PI)
	var door_x: float = n.get_meta("hesk_door", 0.0)
	if Game.town_art and rr.randf() < 0.5 and (absf(door_x) < 0.5 or signf(door_x) != s):
		# a bench under a front window below, on the stair's side, where the door is not
		w._furnish(n, "bench", Vector3(s * (W * 0.5 - 1.2), 0, D * 0.5 - 0.6), PI)
	if rr.randf() < 0.4:
		w._furnish(n, "floorlamp", Vector3(-s * (W * 0.5 - 0.5), up, zf + 0.6), 0.0)


# ------------------------------------------------------------------ one-storey towns

## How each one-storey town's houses are put together from its kit (see plain_house): the roof's pitch and
## reach, what stands at the corners (quoins of stone, or timber posts), and which strips of its trim sheet
## make each part.
const PLAIN := {
	"lanternwell": {
		"pitch": 0.85, "eave": 0.4, "verge": 0.3,                  # steep shingle
		"corner": "posts", "corner_strip": "beam", "plate": "beam4",
		"lintel": "beam3", "sill": "beam2", "frame": "beam4", "shutter": "boards_a",
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "beam", "chimney": 0.55, "pot": "iron",
	},
	"kiln": {
		"pitch": 0.5, "eave": 0.35, "verge": 0.25,                  # low, under pantiles
		"corner": "none", "corner_strip": "quoin", "plate": "beam4",   # (brick bonds round its own corners)
		"lintel": "quoin2", "sill": "quoin", "frame": "beam4", "shutter": "boards_a",
		"door_lintel": "quoin2", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "quoin2", "chimney": 0.8, "pot": "iron",
		"jars": true,                                               # green-glazed jars on the sills ("iron" is the glaze)
	},
	"mourners": {
		"pitch": 1.0, "eave": 0.55, "verge": 0.35,                  # steep thatch, deep at the eaves
		"corner": "none", "corner_strip": "quoin", "plate": "beam4",
		"lintel": "quoin", "sill": "quoin2", "frame": "beam4", "shutter": "boards_a",
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "beam2", "chimney": 0.5, "pot": "quoin2",
		"weights": true,                                            # the thatch held down by stones on ropes
		"mourning": true,                                           # grey and black cloth over the door, grave-tags by it
	},	"gallowmere": {
		"pitch": 0.75, "eave": 0.35, "verge": 0.25,                 # dark slate
		"corner": "posts", "corner_strip": "beam", "plate": "beam4", # tar-sealed timber at the corners
		"lintel": "beam3", "sill": "quoin2", "frame": "beam4", "shutter": "boards_a",
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "beam", "chimney": 0.5, "pot": "iron",
	},	"emberhollow": {
		"pitch": 0.45, "eave": 0.3, "verge": 0.2,                   # low, under corrugated iron
		"corner": "quoins", "corner_strip": "quoin", "plate": "beam4",
		"lintel": "quoin2", "sill": "quoin", "frame": "beam4", "shutter": "boards_a",   # (shutters of riveted sheet)
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "boards_a", "chimney": 0.75, "pot": "boards_a",
		"lamp": true,                                               # an ember-glass lamp by the door ("iron" is the glass)
	},	"lastlight": {
		"pitch": 0.4, "eave": 0.15, "verge": 0.1,                   # low and tight against the wind, lead sheet
		"corner": "none", "corner_strip": "quoin", "plate": "beam4",
		"lintel": "quoin2", "sill": "quoin", "frame": "beam4", "shutter": "boards_a",
		"door_lintel": "quoin2", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "eave", "chimney": 0.6, "pot": "iron",   # (a brass-capped flue)
	},	"hearthholm": {
		"pitch": 0.9, "eave": 0.3, "verge": 0.3,                    # turf, steep enough to shed the rain, timber gables
		"corner": "none", "corner_strip": "quoin", "plate": "beam4",
		"lintel": "beam3", "sill": "beam2", "frame": "beam4", "shutter": "boards_a",
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "beam", "chimney": 0.6, "pot": "iron",
	},
	"rimefold": {
		"pitch": 0.9, "eave": 0.3, "verge": 0.3,                    # turf, steep enough to shed the rain, timber gables
		"corner": "none", "corner_strip": "quoin", "plate": "beam4",
		"lintel": "beam3", "sill": "beam2", "frame": "beam4", "shutter": "boards_a",
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "beam", "chimney": 0.6, "pot": "iron",
	},
	"shadewell": {
		"pitch": 0.06, "eave": 0.12, "verge": 0.12,                 # flat, packed mud over poles
		"corner": "none", "corner_strip": "quoin", "plate": "beam4",
		"lintel": "beam3", "sill": "quoin2", "frame": "beam4", "shutter": "boards_a",
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "eave", "chimney": 0.0, "pot": "iron",
		"awnings": true,                                            # turquoise canvas over the door and front windows ("cloth")
		"spouts": true,                                             # wooden spouts through the parapet to throw the rain off

	},
	"saltreach": {
		"pitch": 0.55, "eave": 0.5, "verge": 0.3,                   # canvas over a timber frame, overhanging deep for shade
		"corner": "posts", "corner_strip": "beam", "plate": "beam4", # salt-crusted posts
		"lintel": "beam3", "sill": "beam2", "frame": "beam4", "shutter": "boards_a",   # (cloth hung in place of shutters)
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "beam", "chimney": 0.0, "pot": "iron",
	},
	"lenscamp": {
		"pitch": 1.1, "eave": 0.25, "verge": 0.15,                  # a steep canvas ridge over salvaged frames
		"corner": "posts", "corner_strip": "beam", "plate": "beam4", # (the frames: salvaged grey metal)
		"lintel": "beam3", "sill": "beam2", "frame": "beam4", "shutter": "boards_a",   # (violet flaps)
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "beam", "chimney": 0.0, "pot": "iron",
		"guys": true,                                               # guy ropes from the eaves to stakes in the ground
	},
	"hanging": {
		"pitch": 0.1, "eave": 0.5, "verge": 0.5,                    # the cliff overhead: barely a fall to it
		"corner": "none", "corner_strip": "quoin", "plate": "beam4",
		"lintel": "quoin2", "sill": "quoin", "frame": "beam4", "shutter": "boards_a",
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "eave", "chimney": 0.0, "pot": "iron",
		"front_part": "front",                                      # only the front rendered: the rest is the rock
		"blind": true,                                              # no windows into the rock behind and beside
		"rock": true,                                               # the mass of cliff over the room
	},
	"stillwater": {
		"pitch": 0.45, "eave": 0.35, "verge": 0.35,                 # an upturned riverboat for a roof
		"corner": "posts", "corner_strip": "beam", "plate": "beam4",
		"lintel": "beam3", "sill": "beam2", "frame": "beam4", "shutter": "boards_a",   # (painted like the prows)
		"door_lintel": "beam", "door_post": "beam2", "threshold": "quoin",
		"under": "boards_b", "cap": "beam", "chimney": 0.0, "pot": "iron",
		"hull": true, "lamp": true,                                 # a lamp on every one
	},
}


## A one-storey house of a town's kit over the plan's W by D (the door at door_x in the front), its floor at
## the node's origin, under a ceiling the town lays: walls of the kit's wall picture with soot over the
## openings, the corners, the door and its frame (the door open into the room), windows with shutters, a
## pitched roof, a chimney for some. Returns the roof's height over (x, z) above the walls' top.
static func plain_house(w, k: String, n: Node3D, fb: StaticBody3D, W: float, D: float, door_x: float, rr: RandomNumberGenerator, hall := false) -> Callable:
	var sty: Dictionary = PLAIN[k]
	var m := Mesher.new(STYLE[k].parts, float(STYLE[k].vh))
	var tint := Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.1))
	m.col = tint
	var xo := W * 0.5 + T * 0.5
	var zo := D * 0.5 + T * 0.5
	var pitch: float = sty.pitch
	var rise := zo * pitch
	var win := func(at_x: float) -> Array: return [at_x - WIN_W * 0.5, WIN_LO, WIN_W, WIN_HI - WIN_LO, "window"]
	var cells := int(round(W / 3.0))
	var dcells := int(round(D / 3.0))
	var door_i := int((door_x + W * 0.5) / 3.0)
	var front: Array = [[door_x + xo - DOOR_W * 0.5, 0.0, DOOR_W, DOOR_H, "door"]]
	var back: Array = []
	for i in cells:
		var cx := T * 0.5 + (i + 0.5) * 3.0
		if i != door_i and rr.randf() < 0.75:
			front.append(win.call(cx))
		if rr.randf() < 0.35:
			back.append(win.call(cx))
	var sides := [[], []]
	for si in 2:
		for j in dcells:
			if rr.randf() < 0.4:
				sides[si].append(win.call((j + 0.5) * 3.0))
	if sty.get("blind", false):
		back = []
		sides = [[], []]
	_wall(m, fb, Vector3(-xo, 0, D * 0.5), Vector3.RIGHT, Vector3.BACK, 2.0 * xo, 0.0, front, 0.0, sty.get("front_part", "wall"))
	_wall(m, fb, Vector3(xo, 0, -D * 0.5), Vector3.LEFT, Vector3.FORWARD, 2.0 * xo, 0.0, back, 1.3)
	_wall(m, fb, Vector3(W * 0.5, 0, D * 0.5 - T * 0.5), Vector3.FORWARD, Vector3.RIGHT, D - T, rise, sides[0], 2.1)
	_wall(m, fb, Vector3(-W * 0.5, 0, -D * 0.5 + T * 0.5), Vector3.BACK, Vector3.LEFT, D - T, rise, sides[1], 3.7)
	m.col = Color.WHITE
	for sz in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(0, H + 0.05, sz * D * 0.5)), Vector3(2.0 * xo - 0.1, 0.12, T + 0.04), 0.03, sty.plate, rr.randf())
	# The corners: posts of timber up each one (the boards butt against them), quoins of stone, or nothing
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			if sty.corner == "posts":
				m.cbox(Transform3D(Basis(), Vector3(cx * (xo - 0.06), H * 0.5 + 0.02, cz * (zo - 0.06))), Vector3(T * 0.5 + 0.14, H + 0.04, T * 0.5 + 0.14), 0.02, sty.corner_strip, rr.randf())
			if sty.corner in ["none", "posts"]:
				# the front and back walls' ends, closed in the wall's own picture, bonded round the corner (behind a
				# post too: the post is thinner than the walls, and the open end left a slit of the room beside it)
				var zi: float = cz * (D * 0.5 - T * 0.5)
				var ze: float = cz * (D * 0.5 + T * 0.5)
				var x: float = cx * xo
				var uv := func(z: float, y: float) -> Vector2: return Vector2((absf(z) + 0.37) / 4.0, 1.0 - y / m.vh)
				var p := [Vector3(x, -0.04, zi), Vector3(x, -0.04, ze), Vector3(x, H, ze), Vector3(x, H, zi)]
				var u := [uv.call(zi, -0.04), uv.call(ze, -0.04), uv.call(ze, H), uv.call(zi, H)]
				var o := Vector3(float(cx), 0, 0)
				m.col = tint
				m.tri("wall", p[0], p[1], p[2], u[0], u[1], u[2], o)
				m.tri("wall", p[0], p[2], p[3], u[0], u[2], u[3], o)
				m.col = Color.WHITE
			elif sty.corner == "quoins":
				var courses := 6
				var ch := H / courses
				for i in courses:
					var long_x: bool = (i % 2 == 0) == (cx * cz > 0.0)
					var L := 0.7 + rr.randf_range(-0.06, 0.06)
					var S := T + 0.05
					var size := Vector3(L, ch - 0.015, S) if long_x else Vector3(S, ch - 0.015, L)
					m.cbox(Transform3D(Basis(), Vector3(cx * (xo + 0.025 - size.x * 0.5), (i + 0.5) * ch, cz * (zo + 0.025 - size.z * 0.5))), size, 0.035, sty.corner_strip if i % 2 == 0 else "quoin2", rr.randf())
	# The door: its frame, a threshold, the door open into the room, a latch
	var fz := D * 0.5
	m.cbox(Transform3D(Basis(), Vector3(door_x, DOOR_H + 0.095, fz)), Vector3(DOOR_W + 0.5, 0.22, T + 0.06), 0.03, sty.door_lintel, rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(door_x + sx * (DOOR_W * 0.5 + 0.045), DOOR_H * 0.5, fz)), Vector3(0.12, DOOR_H, T + 0.04), 0.02, sty.door_post, rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(door_x, 0.03, fz + 0.06)), Vector3(DOOR_W + 0.3, 0.08, T + 0.2), 0.02, sty.threshold, rr.randf())
	# (the leaf hangs on its own hinge, shut, and opens: WTownDoors)
	m.leaf(Transform3D(Basis(), Vector3(door_x - DOOR_W * 0.5 + 0.02, 0, fz - T * 0.5 - 0.03)), Vector3(1.0, 2.0, 0.06), rr.randf() * 0.3)
	# Windows: lintel, sill, frame, and the shutters folded back flat to the wall
	for spec in [[front, Vector3(-xo, 0, fz), Vector3.RIGHT, Vector3.BACK], [back, Vector3(xo, 0, -fz), Vector3.LEFT, Vector3.FORWARD],
			[sides[0], Vector3(W * 0.5, 0, fz - T * 0.5), Vector3.FORWARD, Vector3.RIGHT], [sides[1], Vector3(-W * 0.5, 0, -fz + T * 0.5), Vector3.BACK, Vector3.LEFT]]:
		var along: Vector3 = spec[2]
		var out: Vector3 = spec[3]
		var bs := Basis(along, Vector3.UP, out)
		for o in spec[0]:
			if o[4] != "window":
				continue
			var c: Vector3 = spec[1] + along * (float(o[0]) + float(o[2]) * 0.5)
			m.cbox(Transform3D(bs, c + Vector3(0, WIN_HI + 0.085, 0)), Vector3(WIN_W + 0.45, 0.2, T + 0.05), 0.03, sty.lintel, rr.randf())
			m.cbox(Transform3D(bs, c + Vector3(0, WIN_LO - 0.025, 0) + out * 0.05), Vector3(WIN_W + 0.25, 0.08, T + 0.12), 0.02, sty.sill, rr.randf())
			for sx in [-1.0, 1.0]:
				m.cbox(Transform3D(bs, c + along * sx * (WIN_W * 0.5 - 0.05) + Vector3(0, (WIN_LO + WIN_HI) * 0.5, 0)), Vector3(0.08, WIN_HI - WIN_LO, T * 0.5), 0.015, sty.frame, rr.randf())
				var sh_c: Vector3 = c + along * sx * (WIN_W * 0.5 + 0.06 + WIN_W * 0.25) + out * (T * 0.5 + 0.03) + Vector3(0, (WIN_LO + WIN_HI) * 0.5, 0)
				m.cbox(Transform3D(bs, sh_c), Vector3(WIN_W * 0.5, WIN_HI - WIN_LO + 0.04, 0.04), 0.01, sty.shutter, rr.randf())
			m.cbox(Transform3D(bs, c + Vector3(0, WIN_LO + 0.02, 0)), Vector3(WIN_W - 0.08, 0.06, T * 0.5), 0.015, sty.frame, rr.randf())
			# a town of potters puts its glaze on show: a jar or three on the sill, each its own size and green
			if sty.get("jars", false):
				var nj := rr.randi_range(1, 3)
				for j in nj:
					var jh := rr.randf_range(0.16, 0.26)
					var jw := jh * rr.randf_range(0.55, 0.8)
					var jx := (float(j) - (nj - 1) * 0.5) * (WIN_W / 3.2) + rr.randf_range(-0.05, 0.05)
					m.col = Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.35)).lerp(Color(0.75, 0.9, 0.7), rr.randf() * 0.4)
					var jc: Vector3 = c + along * jx + out * (T * 0.5 + 0.1 - jw * 0.5) + Vector3(0, WIN_LO + 0.015 + jh * 0.5, 0)
					m.cbox(Transform3D(bs, jc), Vector3(jw, jh, jw), jw * 0.3, "iron", rr.randf())
					m.cbox(Transform3D(bs, jc + Vector3(0, jh * 0.5 + 0.02, 0)), Vector3(jw * 0.55, 0.05, jw * 0.55), 0.01, "iron", rr.randf())
				m.col = Color.WHITE
	# The roof
	m.col = Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.1))
	var roof_top := _hull_roof(m, xo, zo, H, pitch, float(sty.eave), float(sty.verge), sty, rr) if sty.get("hull", false) else _roof(m, xo, zo, H, pitch, float(sty.eave), float(sty.verge), sty.under, sty.cap, rr)
	var roof_h := func(_x: float, z: float) -> float: return maxf(roof_top - H - absf(z) * pitch, 0.0)
	if sty.get("rock", false):
		# the cliff the room is cut under: rough masses of the rock over the roof, jutting past the front
		var big := rr.randf_range(1.6, 2.8)
		_rock(m, Transform3D(Basis(), Vector3(0, roof_top + big * 0.5 - 0.15, -0.1)), Vector3(2.0 * xo + 1.0, big, 2.0 * zo + 1.1), rr)
		for i in rr.randi_range(2, 3):
			var bw := rr.randf_range(0.4, 0.75) * 2.0 * xo
			var bd := rr.randf_range(0.4, 0.8) * 2.0 * zo
			var bh := rr.randf_range(0.8, 2.0)
			var at := Vector3(rr.randf_range(-0.4, 0.4) * xo, roof_top + big + bh * 0.5 - 0.4, rr.randf_range(-0.4, 0.1) * zo)
			_rock(m, Transform3D(Basis(Vector3.UP, rr.randf_range(-0.3, 0.3)), at), Vector3(bw, bh, bd), rr)
	if sty.get("weights", false):
		# ropes over the ridge every metre or so, a stone hung from each end below the eave, to hold the thatch
		var run := zo + float(sty.eave)
		var slope := sqrt(run * run * (1.0 + pitch * pitch))
		var eave_y := roof_top - run * pitch
		var nr := maxi(2, int(2.0 * xo / 1.3))
		for i in nr:
			var rx := -xo + (i + 0.5) * 2.0 * xo / nr + rr.randf_range(-0.1, 0.1)
			for s in [-1.0, 1.0]:
				var mid := Vector3(rx, (roof_top + eave_y) * 0.5 + 0.03, s * run * 0.5)
				m.cbox(Transform3D(Basis(Vector3.RIGHT, s * atan(pitch)), mid), Vector3(0.035, 0.035, slope), 0.01, "beam2", rr.randf())
				var drop := rr.randf_range(0.15, 0.3)
				m.cbox(Transform3D(Basis(), Vector3(rx, eave_y - drop * 0.5, s * (run + 0.02))), Vector3(0.025, drop, 0.025), 0.005, "beam2", rr.randf())
				var sz := rr.randf_range(0.18, 0.26)
				m.col = Color(0.55, 0.53, 0.5).darkened(rr.randf_range(0.0, 0.25))   # fieldstone, unwashed
				m.cbox(Transform3D(Basis(Vector3.UP, rr.randf() * PI), Vector3(rx, eave_y - drop - sz * 0.4, s * (run + 0.02))), Vector3(sz, sz * 0.8, sz * 0.9), sz * 0.3, "quoin", rr.randf())
				m.col = Color.WHITE
	if sty.get("awnings", false):
		# turquoise canvas on two poles over the door, and over some front windows on a frame from the wall
		for o in front:
			if o[4] == "window" and rr.randf() > 0.6:
				continue
			var ax: float = float(o[0]) - xo + float(o[2]) * 0.5
			var aw: float = float(o[2]) + 0.6
			var top: float = float(o[1]) + float(o[3]) + 0.35
			var reach := 1.4 if o[4] == "door" else 0.8
			var drop := 0.35
			var az := fz + T * 0.5
			var ln := sqrt(reach * reach + drop * drop)
			m.cbox(Transform3D(Basis(Vector3.RIGHT, atan2(drop, reach)), Vector3(ax, top - drop * 0.5, az + reach * 0.5)), Vector3(aw, 0.02, ln), 0.005, "cloth", rr.randf())
			m.cbox(Transform3D(Basis(), Vector3(ax, top - drop - 0.1, az + reach)), Vector3(aw, 0.2, 0.015), 0.004, "cloth", rr.randf())
			if o[4] == "door":
				for sx in [-1.0, 1.0]:
					m.cbox(Transform3D(Basis(), Vector3(ax + sx * (aw * 0.5 - 0.04), (top - drop) * 0.5, az + reach - 0.04)), Vector3(0.06, top - drop, 0.06), 0.01, "beam2", rr.randf())
			else:
				for sx in [-1.0, 1.0]:
					m.cbox(Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(ax + sx * (aw * 0.5 - 0.04), top - drop - 0.3, az + reach * 0.5)), Vector3(0.04, 0.04, reach * 1.1), 0.008, "beam2", rr.randf())
	if sty.get("spouts", false):
		for sx in [-1.0, 1.0]:
			if rr.randf() < 0.7:
				m.cbox(Transform3D(Basis(), Vector3(sx * (xo - 0.8), H + 0.12, fz + T * 0.5 + 0.3)), Vector3(0.12, 0.1, 0.7), 0.01, "beam2", rr.randf())
	if sty.get("guys", false):
		# guy ropes from the eaves' ends and middles down to stakes, along the side walls (clear of the door)
		var run := zo + float(sty.eave)
		var eave_y := roof_top - run * pitch
		for gx in [-1.0, 0.0, 1.0]:
			for s in [-1.0, 1.0]:
				if s > 0.0 and absf(gx * (xo - 0.3) - door_x) < 1.4:
					continue
				var top := Vector3(gx * (xo - 0.3), eave_y - 0.05, s * run)
				var foot := Vector3(gx * (xo - 0.3), 0.0, s * (run + 1.0))
				var mid := (top + foot) * 0.5
				var dir := (top - foot)
				var yd := dir.normalized()
				m.cbox(Transform3D(Basis(Vector3.RIGHT, yd, Vector3.RIGHT.cross(yd)), mid), Vector3(0.02, dir.length(), 0.02), 0.004, "beam2")
				m.cbox(Transform3D(Basis(), foot + Vector3(0, 0.12, 0)), Vector3(0.05, 0.3, 0.05), 0.01, "beam", rr.randf())
	if sty.get("lamp", false):
		# a lamp on an iron bracket beside the door, its glass the town's ember orange
		var ls := 1.0 if rr.randf() < 0.5 else -1.0
		var lx := door_x + ls * (DOOR_W * 0.5 + 0.45)
		var lz := fz + T * 0.5
		m.cbox(Transform3D(Basis(), Vector3(lx, 2.25, lz + 0.14)), Vector3(0.04, 0.04, 0.28), 0.01, "beam2")
		m.cbox(Transform3D(Basis(), Vector3(lx, 2.08, lz + 0.26)), Vector3(0.16, 0.24, 0.16), 0.02, "iron", rr.randf())
		m.cbox(Transform3D(Basis(), Vector3(lx, 2.23, lz + 0.26)), Vector3(0.2, 0.05, 0.2), 0.01, "boards_a")
		m.cbox(Transform3D(Basis(), Vector3(lx, 1.95, lz + 0.26)), Vector3(0.18, 0.03, 0.18), 0.01, "boards_a")
	if sty.get("mourning", false):
		# a swag of grey cloth bordered black over the door, and the tags of the house's dead on a cord by it
		var oz := fz + T * 0.5 + 0.05
		m.cbox(Transform3D(Basis(), Vector3(door_x, DOOR_H + 0.02, oz)), Vector3(DOOR_W + 0.4, 0.34, 0.025), 0.005, "cloth", rr.randf())
		for sx in [-1.0, 1.0]:
			m.cbox(Transform3D(Basis(Vector3.BACK, sx * 0.08), Vector3(door_x + sx * (DOOR_W * 0.5 + 0.12), DOOR_H - 0.45, oz)), Vector3(0.16, 0.7, 0.02), 0.005, "cloth", rr.randf())
		var side := 1.0 if rr.randf() < 0.5 else -1.0
		var tx := door_x + side * (DOOR_W * 0.5 + 0.38)
		var nt := rr.randi_range(1, 4)
		m.cbox(Transform3D(Basis(), Vector3(tx, 1.95 - nt * 0.09, oz - 0.02)), Vector3(0.012, nt * 0.18, 0.012), 0.003, "beam2")
		for i in nt:
			m.cbox(Transform3D(Basis(Vector3.BACK, rr.randf_range(-0.15, 0.15)), Vector3(tx, 1.88 - i * 0.18, oz - 0.01)), Vector3(0.07, 0.11, 0.012), 0.004, "boards_a", rr.randf())
	# A chimney of the kit's stone for some, through the roof behind the ridge, sooted at its mouth
	if rr.randf() < float(sty.chimney) and not hall:   # (a hall open to its rafters has no ceiling to stand one on)
		m.col = tint
		var cx := rr.randf_range(-W * 0.3, W * 0.3)
		var cz := -D * 0.25
		var foot := H - 0.1
		var head := H + float(roof_h.call(cx, cz + 0.36)) + 0.9
		var nc := int(ceil((head - foot) / 0.42))
		for i in nc:
			var y := foot + (i + 0.5) * (head - foot) / nc
			var soot := clampf(float(i - nc + 3) / 3.0, 0.0, 1.0)
			m.col = tint.darkened(0.55 * soot)
			m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.03, 0.03)), Vector3(cx, y, cz)), Vector3(0.72, (head - foot) / nc - 0.012, 0.72), 0.03, "quoin" if i % 2 else "quoin2", rr.randf())
		m.col = Color.WHITE
		m.cbox(Transform3D(Basis(), Vector3(cx, head + 0.04, cz)), Vector3(0.84, 0.08, 0.84), 0.02, sty.pot)
		fb_box(fb, Vector3(0.72, head - foot, 0.72), Vector3(cx, (head + foot) * 0.5, cz))
		if w._town_smokes < 3:
			w._town_smokes += 1
			w._smoke(n.position + Vector3(cx, head + 0.25, cz).rotated(Vector3.UP, n.rotation.y))
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(mats(k))
	mi.name = "Kit"
	n.add_child(mi)
	WTownDoors.hang_kit(n, m, k)
	built.append(mi)
	count[k] = int(count.get(k, 0)) + 1
	return roof_h


## An upturned boat for a roof (Stillwater): a hull of planks curved over the house from eave to keel, its
## ends closed down to the gables, a painted prow post standing up at each end. The hull rises over the
## walls' gable triangles (pitch), so it stands clear of them everywhere. Returns the keel's height.
static func _hull_roof(m: Mesher, xo: float, zo: float, base: float, pitch: float, eave: float, verge: float, sty: Dictionary, rr: RandomNumberGenerator) -> float:
	var run := zo + eave
	var rise := zo * pitch + 0.35
	var rx := xo + verge
	var N := 6
	var prof: Array = []      # (z, y) from the front eave over the keel to the back eave
	for i in 2 * N + 1:
		var t := float(i) / (2 * N) * 2.0 - 1.0
		var z := t * run
		var y := base - 0.15 + rise * (1.0 - pow(absf(t), 1.6)) + 0.15
		prof.append(Vector2(z, y))
	var top: float = prof[N].y
	var arc := 0.0
	for i in 2 * N:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		var seg := a.distance_to(b)
		var nrm := Vector3(0, b.x - a.x, -(b.y - a.y)).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		var p := [Vector3(-rx, a.y, a.x), Vector3(rx, a.y, a.x), Vector3(rx, b.y, b.x), Vector3(-rx, b.y, b.x)]
		m.quad("roof", p, [Vector2(-rx / 4.0, arc / 4.0), Vector2(rx / 4.0, arc / 4.0), Vector2(rx / 4.0, (arc + seg) / 4.0), Vector2(-rx / 4.0, (arc + seg) / 4.0)], nrm)
		var dn := -nrm * 0.12
		var ub: Array = TRIM[sty.under]
		var bv0: float = float(ub[0]) / TRIM_PX
		var bv1: float = float(ub[0] + ub[1] - 1) / TRIM_PX
		var uu := 2 * rx * PX / TRIM_PX
		m.quad("trim", [p[0] + dn, p[1] + dn, p[2] + dn, p[3] + dn], [Vector2(0, bv0), Vector2(uu, bv0), Vector2(uu, bv1), Vector2(0, bv1)], -nrm)
		# the ends: closed from the hull down to the gable (its triangle) in the hull's own planks, both faces
		for gx in [-1.0, 1.0]:
			var x: float = gx * xo
			var za := clampf(a.x, -zo, zo)
			var zb := clampf(b.x, -zo, zo)
			var ga := base + (zo - absf(za)) * pitch
			var gb := base + (zo - absf(zb)) * pitch
			if a.x < -zo and b.x < -zo or a.x > zo and b.x > zo:
				ga = base
				gb = base
			var q := [Vector3(x, ga, za), Vector3(x, gb, zb), Vector3(x, b.y - 0.06, b.x), Vector3(x, a.y - 0.06, a.x)]
			var uv := [Vector2(za / 4.0, 0.0), Vector2(zb / 4.0, 0.0), Vector2(b.x / 4.0, (b.y - gb) / 4.0), Vector2(a.x / 4.0, (a.y - ga) / 4.0)]
			m.quad("roof", q, uv, Vector3(gx, 0, 0))
			m.quad("roof", q, uv, Vector3(-gx, 0, 0))
		# the gunwale along each eave
		arc += seg
	for s in [-1.0, 1.0]:
		var e: Vector2 = prof[0] if s < 0.0 else prof[2 * N]
		m.cbox(Transform3D(Basis(), Vector3(0, e.y - 0.02, e.x)), Vector3(2 * rx + 0.1, 0.14, 0.12), 0.03, "beam", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, top + 0.06, 0)), Vector3(2 * rx + 0.3, 0.12, 0.2), 0.03, "beam", rr.randf())
	# the prow posts, painted, curling up past the keel at each end
	for gx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(gx * (rx + 0.13), top - 0.05, 0)), Vector3(0.2, 1.7, 0.36), 0.03, "boards_a", rr.randf())
		m.cbox(Transform3D(Basis(Vector3.BACK, gx * 0.6), Vector3(gx * (rx + 0.4), top + 0.9, 0)), Vector3(0.18, 0.75, 0.32), 0.03, "boards_a", rr.randf())
	return top


## A rough mass of the kit's roof rock: a box whose corners are pushed about, so no face is flat, its picture
## laid on in the world's metres (beds level across every face).
static func _rock(m: Mesher, xf: Transform3D, size: Vector3, rr: RandomNumberGenerator, part := "roof") -> void:
	var h := size * 0.5
	var c := {}
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				var j := Vector3(rr.randf_range(-0.18, 0.18) * h.x, rr.randf_range(-0.15, 0.1) * h.y, rr.randf_range(-0.18, 0.18) * h.z)
				c[Vector3i(sx, sy, sz)] = xf * (Vector3(sx * h.x, sy * h.y, sz * h.z) + j)
	var faces := [[Vector3i(1, -1, -1), Vector3i(1, 1, -1), Vector3i(1, 1, 1), Vector3i(1, -1, 1), Vector3(1, 0, 0)],
		[Vector3i(-1, -1, 1), Vector3i(-1, 1, 1), Vector3i(-1, 1, -1), Vector3i(-1, -1, -1), Vector3(-1, 0, 0)],
		[Vector3i(-1, 1, -1), Vector3i(-1, 1, 1), Vector3i(1, 1, 1), Vector3i(1, 1, -1), Vector3(0, 1, 0)],
		[Vector3i(-1, -1, 1), Vector3i(-1, -1, -1), Vector3i(1, -1, -1), Vector3i(1, -1, 1), Vector3(0, -1, 0)],
		[Vector3i(1, -1, 1), Vector3i(1, 1, 1), Vector3i(-1, 1, 1), Vector3i(-1, -1, 1), Vector3(0, 0, 1)],
		[Vector3i(-1, -1, -1), Vector3i(-1, 1, -1), Vector3i(1, 1, -1), Vector3i(1, -1, -1), Vector3(0, 0, -1)]]
	for f in faces:
		var n: Vector3 = xf.basis * (f[4] as Vector3)
		var ps: Array = []
		var uvs: Array = []
		for q in 4:
			var p: Vector3 = c[f[q]]
			ps.append(p)
			var t := Vector3(-n.z, 0, n.x)
			uvs.append(Vector2(p.x, p.z) / 4.0 if t.length_squared() < 0.01 else Vector2(p.dot(t.normalized()), -p.y) / 4.0)
		m.quad(part, ps, uvs, n)


# ------------------------------------------------------------------ round felt tents (Hornring)

const ROUND := {"hornring": true}   ## towns whose homes are round felt tents on a lattice (felt_house), not houses
const FELT_WALL := 2.3              ## the lattice wall's height, the door's head under it


## The tent's outline: an ellipse just inside the floor's plinth, its point at angle t (0 at +x, toward +z).
static func _felt_at(W: float, D: float, t: float) -> Vector3:
	return Vector3(cos(t) * (W * 0.5 + 0.08), 0, sin(t) * (D * 0.5 + 0.08))


## A round tent of felt over a lattice wall (art bible: Hornring, felt red and saffron), over the plan's W by D:
## the wall a ring of panels round an ellipse, the door through it at door_x in the front with a painted frame
## and its leaf open inward, the domed roof of felt on poles up to a crown ring, a stove pipe out through the
## crown, ropes bound round the wall. No ceiling: the poles and felt are the roof seen from within.
static func felt_house(w, k: String, n: Node3D, fb: StaticBody3D, W: float, D: float, door_x: float, rr: RandomNumberGenerator) -> Callable:
	var m := Mesher.new(STYLE[k].parts, float(STYLE[k].vh))
	var tint := Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.12))
	var a := W * 0.5 + 0.08
	var b := D * 0.5 + 0.08
	var crown := minf(a, b) * 0.62 + FELT_WALL                 # the crown's height: a low dome
	var cr := 0.45                                              # the crown ring's radius
	# The outline, with the door's two jambs put in exactly
	var dz := b * sqrt(maxf(1.0 - (door_x / a) * (door_x / a), 0.0))
	var jl := door_x - DOOR_W * 0.5 - 0.06
	var jr := door_x + DOOR_W * 0.5 + 0.06
	var tl := atan2(sqrt(maxf(1.0 - (jl / a) * (jl / a), 0.0)), jl / a)
	var tr := atan2(sqrt(maxf(1.0 - (jr / a) * (jr / a), 0.0)), jr / a)
	var N := 40
	var ts: Array = []
	for i in N:
		var t := TAU * float(i) / N
		if t > tr + 0.02 and t < tl - 0.02:
			continue
		ts.append(t)
	ts.append_array([tr, tl])
	ts.sort()
	var pts: Array = []
	for t in ts:
		pts.append(_felt_at(W, D, t))
	var arc := 0.0
	m.col = tint
	for i in pts.size():
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[(i + 1) % pts.size()]
		var tm := (float(ts[i]) + float(ts[(i + 1) % ts.size()]) + (TAU if i == ts.size() - 1 else 0.0)) * 0.5
		var seg := p0.distance_to(p1)
		var is_door: bool = absf(float(ts[i]) - tr) < 1e-5
		var out := Vector3(p1.z - p0.z, 0, p0.x - p1.x).normalized()
		if out.dot(p0 + p1) < 0.0:
			out = -out
		var lo := DOOR_H if is_door else -0.04
		var u0 := arc / 4.0
		var u1 := (arc + seg) / 4.0
		var y0v := 1.0 - lo / m.vh
		var y1v := 1.0 - FELT_WALL / m.vh
		var th := out * 0.07
		m.quad("wall", [p0 + th + Vector3(0, lo, 0), p1 + th + Vector3(0, lo, 0), p1 + th + Vector3(0, FELT_WALL, 0), p0 + th + Vector3(0, FELT_WALL, 0)],
				[Vector2(u0, y0v), Vector2(u1, y0v), Vector2(u1, y1v), Vector2(u0, y1v)], out)
		m.quad("wall", [p0 - th + Vector3(0, lo, 0), p1 - th + Vector3(0, lo, 0), p1 - th + Vector3(0, FELT_WALL, 0), p0 - th + Vector3(0, FELT_WALL, 0)],
				[Vector2(u0, y0v), Vector2(u1, y0v), Vector2(u1, y1v), Vector2(u0, y1v)], -out)
		if not is_door:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(seg + 0.02, FELT_WALL, 0.16)
			cs.shape = bs
			cs.transform = Transform3D(Basis(Vector3.UP, atan2(p1.x - p0.x, p1.z - p0.z) - PI * 0.5), (p0 + p1) * 0.5 + Vector3(0, FELT_WALL * 0.5, 0))
			fb.add_child(cs)
		arc += seg
		# the roof: felt from the wall's head up to the crown ring, poles seen beneath
		var c0 := Vector3(p0.x / a * cr, crown, p0.z / b * cr)
		var c1 := Vector3(p1.x / a * cr, crown, p1.z / b * cr)
		var e0 := p0 * 1.04 + Vector3(0, FELT_WALL + 0.02, 0)
		var e1 := p1 * 1.04 + Vector3(0, FELT_WALL + 0.02, 0)
		var sl := e0.distance_to(c0)
		var rup := (e1 - e0).cross(c0 - e0).normalized()
		if rup.y < 0.0:
			rup = -rup
		m.quad("roof", [e0, e1, c1, c0], [Vector2(u0, sl / 4.0), Vector2(u1, sl / 4.0), Vector2(u1, 0), Vector2(u0, 0)], rup)
		var ub: Array = TRIM["boards_b"]
		var bv0: float = float(ub[0]) / TRIM_PX
		var bv1: float = float(ub[0] + ub[1] - 1) / TRIM_PX
		var dn := -rup * 0.08
		m.quad("trim", [e0 + dn, e1 + dn, c1 + dn, c0 + dn], [Vector2(u0 * 2.0, bv0), Vector2(u1 * 2.0, bv0), Vector2(u1 * 2.0, bv1), Vector2(u0 * 2.0, bv1)], -rup)
		# a roof pole under every other panel's edge
		if i % 2 == 0:
			var pm := (e0 + c0) * 0.5 + dn * 1.6
			var pd := (c0 - e0)
			var yd := pd.normalized()
			var xd := yd.cross(Vector3.UP).normalized()
			m.cbox(Transform3D(Basis(xd, yd, xd.cross(yd)), pm), Vector3(0.05, pd.length(), 0.05), 0.01, "beam2", rr.randf())
		# the band bound round the wall's head and its middle
		for by in [FELT_WALL - 0.15, 1.1]:
			if is_door and by < DOOR_H:
				continue
			var bm := (p0 + p1) * 0.5 + out * 0.085 + Vector3(0, by, 0)
			m.cbox(Transform3D(Basis(Vector3.UP, atan2(p1.x - p0.x, p1.z - p0.z) - PI * 0.5), bm), Vector3(seg + 0.03, 0.07, 0.02), 0.004, "cloth", float(i) * 0.37)
	m.col = Color.WHITE
	# The crown: a ring of timber, felt over it, the stove's pipe out through it
	for s in 8:
		var t0 := TAU * s / 8.0
		var t1 := TAU * (s + 1) / 8.0
		var q0 := Vector3(cos(t0) * cr, crown + 0.02, sin(t0) * cr)
		var q1 := Vector3(cos(t1) * cr, crown + 0.02, sin(t1) * cr)
		m.cbox(Transform3D(Basis(Vector3.UP, atan2(q1.x - q0.x, q1.z - q0.z) - PI * 0.5), (q0 + q1) * 0.5), Vector3(q0.distance_to(q1) + 0.04, 0.12, 0.1), 0.02, "beam", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, crown + 0.05, 0)), Vector3(cr * 1.6, 0.06, cr * 1.6), 0.02, "boards_a", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0.0, crown * 0.5 + 0.6, -0.2)), Vector3(0.14, crown + 0.2, 0.14), 0.02, "iron")
	fb_box(fb, Vector3(0.14, crown, 0.14), Vector3(0.0, crown * 0.5, -0.2))
	if w._town_smokes < 3:
		w._town_smokes += 1
		w._smoke(n.position + Vector3(0.0, crown + 1.1, -0.2).rotated(Vector3.UP, n.rotation.y))
	# The door: a painted frame, a lintel, its leaf open inward, a felt flap rolled up over it
	var dc := Vector3(door_x, 0, dz)
	m.cbox(Transform3D(Basis(), dc + Vector3(0, DOOR_H + 0.08, 0)), Vector3(DOOR_W + 0.3, 0.16, 0.2), 0.02, "boards_a", rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), dc + Vector3(sx * (DOOR_W * 0.5 + 0.06), DOOR_H * 0.5, 0)), Vector3(0.12, DOOR_H, 0.2), 0.02, "boards_a", rr.randf())
		fb_box(fb, Vector3(0.12, DOOR_H, 0.2), dc + Vector3(sx * (DOOR_W * 0.5 + 0.06), DOOR_H * 0.5, 0))
	m.cbox(Transform3D(Basis(), dc + Vector3(0, DOOR_H + 0.26, 0.12)), Vector3(DOOR_W + 0.2, 0.2, 0.2), 0.08, "cloth", rr.randf())
	m.leaf(Transform3D(Basis(), dc + Vector3(-DOOR_W * 0.5 + 0.02, 0, -0.12)), Vector3(1.0, 2.0, 0.05), rr.randf() * 0.3)
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(mats(k))
	mi.name = "Kit"
	n.add_child(mi)
	WTownDoors.hang_kit(n, m, k)
	built.append(mi)
	count[k] = int(count.get(k, 0)) + 1
	return func(_x: float, _z: float) -> float: return 0.0


## The inside of a round tent: the stove in the middle under the crown, the bed at the back, chests and a shelf
## round the wall, a table and seats to one side of the door, a rug before the stove.
static func felt_inside(w, n: Node3D, W: float, D: float, rr: RandomNumberGenerator) -> void:
	var a := W * 0.5
	var b := D * 0.5
	var flip := -1.0 if rr.randf() < 0.5 else 1.0
	w._furnish(n, "stove", Vector3(0.0, 0, -0.2), 0.0)
	w._furnish(n, "bed", Vector3(0.0, 0, -b + 1.5), 0.0)
	w._furnish(n, "shelf", Vector3(flip * (a - 0.9), 0, -b * 0.45), PI * 0.5 * flip)
	var tx := -flip * (a - 1.5)
	w._furnish(n, "table", Vector3(tx, 0, 0.6), PI * 0.5)
	WDress.table_top(n, Vector3(tx, 0.76, 0.6), PI * 0.5, rr)
	w._furnish(n, "chair", Vector3(tx + flip * 0.85, 0, 0.6), -PI * 0.5 * flip)
	if rr.randf() < 0.7:
		w._furnish(n, "rug", Vector3(0.0, 0.02, 1.2), rr.randf() * 0.3)
	if rr.randf() < 0.6:
		w._furnish(n, "dresser" if Game.town_art else "shelf", Vector3(flip * (a - 1.0), 0, b * 0.3), PI * 0.5 * flip)
