class_name WTownKit
extends RefCounted
## A town's own building kit (art bible, sections 2 and 4): every house of the town is made from one set of
## pieces and one set of painted textures (tools/make_town_kit.py), so the town looks made by one hand, and
## each house is one mesh of three surfaces (wall, roof, trim) with box collisions, not dozens of nodes.
##
## Cinderwick is the first: low salt-block houses with white-crusted roofs and red doors, and the tall
## smoking chimney of the boiling house over them (day books, Cinderwick). The house's plan, floor, door
## spot, furniture and yard are the town's as before; only its shell comes from here.

const KITS := ["cinderwick"]
const TEX := "res://assets/textures/towns/%s/%s_%s.png"
const PX := 256.0         ## texels per metre, as painted
const TRIM_PX := 2048.0   ## the trim sheet's size
## The trim sheet's strips: [first row, rows]. Each tiles along u (see make_town_kit.py)
const TRIM := {
	"beam": [0, 64], "beam2": [64, 64], "beam3": [128, 64], "beam4": [192, 64],
	"boards": [256, 512], "quoin": [768, 128], "quoin2": [896, 128],
	"door": [1024, 576], "iron": [1600, 192], "eave": [1792, 256],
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


## Whether a town's houses are built from its own kit (and the setting lets them be).
static func use(k: String) -> bool:
	return k in KITS and Game.town_art


## The kit's three shared materials, loaded once.
static func mats(k: String) -> Dictionary:
	if _mats.has(k):
		return _mats[k]
	var out := {}
	for part in ["wall", "roof", "trim"]:
		var m := ORMMaterial3D.new()
		m.albedo_texture = load(TEX % [k, part, "albedo"])
		m.normal_enabled = true
		m.normal_texture = load(TEX % [k, part, "normal"])
		m.normal_scale = 1.0
		m.orm_texture = load(TEX % [k, part, "orm"])
		m.vertex_color_use_as_albedo = true
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		out[part] = m
	_mats[k] = out
	return out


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

## The three surfaces of one building, filled triangle by triangle.
class Mesher:
	var st := {}
	var used := {}   ## the surfaces given any triangle (an empty one is left out of the mesh)
	var col := Color.WHITE   ## the colour every vertex is given, unless one is passed (soot, a house's own tint)

	func _init() -> void:
		for p in ["wall", "roof", "trim"]:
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
		for v in [[a, ua, ca], [c, uc, cc], [b, ub, cb]]:
			s.set_normal(nrm)
			s.set_uv(v[1])
			s.set_color(v[2])
			s.add_vertex(v[0])

	func quad(part: String, p: Array, uv: Array, out: Vector3, cols := []) -> void:
		var c: Array = cols if cols.size() == 4 else [col, col, col, col]
		tri(part, p[0], p[1], p[2], uv[0], uv[1], uv[2], out, c[0], c[1], c[2])
		tri(part, p[0], p[2], p[3], uv[0], uv[2], uv[3], out, c[0], c[2], c[3])

	## A box with its edges cut off (so every edge catches the light), placed by xf, painted from a trim strip:
	## u runs along the box's longest side on each face, v spans the strip.
	func cbox(xf: Transform3D, size: Vector3, c: float, strip: String, uoff := 0.0, part := "trim") -> void:
		var h := size * 0.5
		c = minf(c, minf(h.x, minf(h.y, h.z)) * 0.45)
		var r: Array = TRIM[strip]
		var tris: Array = []
		var inset := h - Vector3(c, c, c)
		# the six faces
		for a in 3:
			for sg in [-1.0, 1.0]:
				var ua := (a + 1) % 3
				var va := (a + 2) % 3
				var pts := []
				for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var p := Vector3.ZERO
					p[a] = sg * h[a]
					p[ua] = d.x * inset[ua]
					p[va] = d.y * inset[va]
					pts.append(p)
				tris.append([pts[0], pts[1], pts[2]])
				tris.append([pts[0], pts[2], pts[3]])
		# the twelve cut edges
		for a in 3:
			var ua := (a + 1) % 3
			var va := (a + 2) % 3
			for su in [-1.0, 1.0]:
				for sv in [-1.0, 1.0]:
					var q := []
					for sa in [-1.0, 1.0]:
						var p1 := Vector3.ZERO
						p1[a] = sa * inset[a]
						p1[ua] = su * h[ua]
						p1[va] = sv * inset[va]
						var p2 := Vector3.ZERO
						p2[a] = sa * inset[a]
						p2[ua] = su * inset[ua]
						p2[va] = sv * h[va]
						q.append([p1, p2])
					tris.append([q[0][0], q[1][0], q[1][1]])
					tris.append([q[0][0], q[1][1], q[0][1]])
		# the eight cut corners
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					tris.append([Vector3(sx * h.x, sy * inset.y, sz * inset.z), Vector3(sx * inset.x, sy * h.y, sz * inset.z), Vector3(sx * inset.x, sy * inset.y, sz * h.z)])
		for t in tris:
			var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
			var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
			if n.dot(mid) < 0.0:
				n = -n
			# project on the face's plane: drop the axis the normal leans on most
			var an := n.abs()
			var drop := 0 if an.x >= an.y and an.x >= an.z else (1 if an.y >= an.z else 2)
			var ax := [(drop + 1) % 3, (drop + 2) % 3]
			# u along the longer of the other two sides
			var u_ax: int = ax[0] if size[ax[0]] >= size[ax[1]] else ax[1]
			var v_ax: int = ax[1] if u_ax == ax[0] else ax[0]
			var uvs := []
			for p in t:
				var u: float = (p[u_ax] + h[u_ax]) * PX / TRIM_PX + uoff
				var v: float = (float(r[0]) + clampf((p[v_ax] + h[v_ax]) / size[v_ax], 0.0, 1.0) * (float(r[1]) - 1.0)) / TRIM_PX
				uvs.append(Vector2(u, v))
			tri(part, xf * t[0], xf * t[1], xf * t[2], uvs[0], uvs[1], uvs[2], xf.basis * n)

	func commit(mats: Dictionary) -> ArrayMesh:
		var am := ArrayMesh.new()
		for p in ["wall", "roof", "trim"]:
			if not used.has(p):
				continue
			var s: SurfaceTool = st[p]
			s.generate_tangents()
			s.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, mats[p])
		return am


# ------------------------------------------------------------------ Cinderwick's house

## A salt-block house over the plan's W by D (the door in the middle of the front, at door_x), on its floor
## at the node's origin. Adds the mesh to n and the walls' boxes to fb. Returns the roof's height over
## (x, z) above the walls' top, as WTownBuild._town_roof does, for what must clear it.
static func cinder_house(w, k: String, n: Node3D, fb: StaticBody3D, W: float, D: float, door_x: float, rr: RandomNumberGenerator, boil: bool) -> Callable:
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
		if i != door_i and rr.randf() < 0.75:
			front.append([T * 0.5 + (i + 0.5) * 3.0 - WIN_W * 0.5, WIN_LO, WIN_W, WIN_HI - WIN_LO, "window"])
	var back: Array = []
	for i in cells:
		if rr.randf() < 0.35 and not boil:   # (the boiling house's firebox stands along its back wall)
			back.append([T * 0.5 + (i + 0.5) * 3.0 - WIN_W * 0.5, WIN_LO, WIN_W, WIN_HI - WIN_LO, "window"])
	var dcells := int(round(D / 3.0))
	var sides := [[], []]
	for s in 2:
		for j in dcells:
			if rr.randf() < 0.4:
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
	var hinge := Vector3(dx - DOOR_W * 0.5 + 0.02, 0, fz - T * 0.5 - 0.03)
	var leaf := Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.15), hinge) * Transform3D(Basis(), Vector3(0.5, 1.0, 0))
	m.cbox(leaf, Vector3(1.0, 2.0, 0.06), 0.01, "door", rr.randf() * 0.3)
	# its latch, a ring of iron at hand height
	m.cbox(leaf * Transform3D(Basis(), Vector3(0.38, 0.05, 0.05)), Vector3(0.06, 0.12, 0.04), 0.01, "iron")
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
	elif rr.randf() < 0.45:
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
	built.append(mi)
	return roof_h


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
static func _wall(m: Mesher, fb: StaticBody3D, start: Vector3, along: Vector3, out: Vector3, L: float, peak: float, opens: Array, uoff: float) -> void:
	var xs := [0.0, L]
	var ys := [-0.04, H]   # (down to the plinth's top, a hand below the floor's)
	var x := 0.75
	while x < L - 0.2:
		xs.append(x)
		x += 0.75
	var y := 0.5
	while y < H - 0.1:
		ys.append(y)
		y += 0.5
	for o in opens:
		xs.append_array([o[0], o[0] + o[2]])
		ys.append_array([o[1], o[1] + o[3]])
	xs.sort()
	ys.sort()
	var at := func(px: float, py: float, side: float) -> Vector3: return start + along * px + Vector3(0, py, 0) + out * (side * T * 0.5)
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
	var uv := func(px: float, py: float) -> Vector2: return Vector2((px + uoff) / 4.0, 1.0 - py / 5.0)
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
			m.quad("wall", [at.call(x0, y0, 1.0), at.call(x1, y0, 1.0), at.call(x1, y1, 1.0), at.call(x0, y1, 1.0)],
				[uv.call(x0, y0), uv.call(x1, y0), uv.call(x1, y1), uv.call(x0, y1)], out, cs)
			# within: the same blocks, plain, without the weather's marks
			m.quad("wall", [at.call(x0, y0, -1.0), at.call(x1, y0, -1.0), at.call(x1, y1, -1.0), at.call(x0, y1, -1.0)],
				[uv.call(x0, y0), uv.call(x1, y0), uv.call(x1, y1), uv.call(x0, y1)], -out)
	# the gable, both faces
	if peak > 0.0:
		for side in [1.0, -1.0]:
			var a: Vector3 = at.call(0.0, H, side)
			var b: Vector3 = at.call(L, H, side)
			var c: Vector3 = at.call(L * 0.5, H + peak, side)
			m.tri("wall", a, b, c, uv.call(0.0, H), uv.call(L, H), uv.call(L * 0.5, H + peak), out * side)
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
			m.quad("wall", [at.call(p.x, p.y, 1.0), at.call(q.x, q.y, 1.0), at.call(q.x, q.y, -1.0), at.call(p.x, p.y, -1.0)],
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
		var spans := [[-1.0, H]]   # from below the floor (the slope's footing is the plinth's), to the top
		for o in opens:
			if mid > o[0] and mid < o[0] + o[2]:
				spans = [[-1.0, o[1]], [o[1] + o[3], H]]
		for sp in spans:
			if sp[1] - sp[0] < 0.02:
				continue
			var c: Vector3 = start + along * mid + Vector3(0, (sp[0] + sp[1]) * 0.5, 0)
			var sz := along.abs() * (x1 - x0) + Vector3(0, sp[1] - sp[0], 0) + out.abs() * T
			fb_box(fb, sz, c)
