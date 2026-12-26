class_name WCityWall
## Saint Hesk's Crossing's stone wall, its towers and its two great gates, drawn from the city's own kit (WTownKit
## "hesk": its dressed stone and slate, and the trim sheet's quoins, boards and iron). Only the look: the solid
## shapes stay the plain ones WTownBuild._build_city lays (their meshes hidden), so nothing walks differently.
## The wall was raised in the last two years (the bible's chronicle): clean, hard stone, a plinth against the
## sand, a walk behind crenels, arrow slits for the Wall's riflemen.

const U := 4.0   ## metres of stone across the kit's picture (as WTownKit._wall)


## A box of the kit's stone (or slate), placed by xf in the mesh's space: each face pictured by the metre, u along
## it and v up it (as the houses' walls are), its foot darkened by `damp` (the sand's wet and dust) for 1.5 m.
static func sbox(m: WTownKit.Mesher, xf: Transform3D, size: Vector3, uoff: float, damp := 0.0, part := "stone", bottom := false) -> void:
	var h := size * 0.5
	var cn: Array = []
	for i in 8:
		cn.append(xf * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	var foot: float = (xf * Vector3(0, -h.y, 0)).y
	var col := func(p: Vector3) -> Color: return m.col.darkened(damp * clampf(1.0 - (p.y - foot) / 1.5, 0.0, 1.0))
	var ax: Vector3 = xf.basis.x.normalized()
	var az: Vector3 = xf.basis.z.normalized()
	# [corners, outward, the face's along]
	var faces := [[[1, 5, 7, 3], ax, az], [[0, 2, 6, 4], -ax, az], [[4, 5, 7, 6], az, ax], [[0, 1, 3, 2], -az, ax], [[2, 3, 7, 6], xf.basis.y.normalized(), Vector3.ZERO]]
	if bottom:
		faces.append([[0, 1, 5, 4], -xf.basis.y.normalized(), Vector3.ZERO])
	for f in faces:
		var pts: Array = []
		var uvs: Array = []
		var cols: Array = []
		for i in f[0]:
			var p: Vector3 = cn[i]
			pts.append(p)
			cols.append(col.call(p))
			if f[2] == Vector3.ZERO:
				uvs.append(Vector2(p.x / U + uoff, p.z / U))
			else:
				uvs.append(Vector2(p.dot(f[2]) / U + uoff, 1.0 - p.y / m.vh))
		m.quad(part, pts, uvs, f[1], cols)


## A round tower's shaft (sides facets from r0 at y0 to r1 at y1, about q), pictured like the wall; top: its lid.
static func prism(m: WTownKit.Mesher, q: Vector3, r0: float, r1: float, y0: float, y1: float, sides: int, uoff: float, damp := 0.0, top := false, part := "stone") -> void:
	var c0 := m.col
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var arc0 := a0 * r0
		var arc1 := a1 * r0
		var lo := c0.darkened(damp)
		m.quad(part, [q + d0 * r0 + Vector3(0, y0, 0), q + d1 * r0 + Vector3(0, y0, 0), q + d1 * r1 + Vector3(0, y1, 0), q + d0 * r1 + Vector3(0, y1, 0)],
			[Vector2(arc0 / U + uoff, 1.0 - y0 / m.vh), Vector2(arc1 / U + uoff, 1.0 - y0 / m.vh), Vector2(arc1 / U + uoff, 1.0 - y1 / m.vh), Vector2(arc0 / U + uoff, 1.0 - y1 / m.vh)],
			(d0 + d1).normalized(), [lo, lo, c0, c0])
		if top:
			m.tri(part, q + Vector3(0, y1, 0), q + d0 * r1 + Vector3(0, y1, 0), q + d1 * r1 + Vector3(0, y1, 0),
				Vector2(q.x / U, q.z / U), Vector2((q.x + d0.x * r1) / U, (q.z + d0.z * r1) / U), Vector2((q.x + d1.x * r1) / U, (q.z + d1.z * r1) / U), Vector3.UP)


## A slate cone over a tower: from radius r at y to its point, h above.
static func cone(m: WTownKit.Mesher, q: Vector3, r: float, y: float, h: float, sides: int) -> void:
	var tip := q + Vector3(0, y + h, 0)
	var sl := Vector2(r, h).length()
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var p0 := q + Vector3(cos(a0) * r, y, sin(a0) * r)
		var p1 := q + Vector3(cos(a1) * r, y, sin(a1) * r)
		var mid := Vector3(cos((a0 + a1) * 0.5), r / sl, sin((a0 + a1) * 0.5))
		m.tri("roof", p0, p1, tip, Vector2(a0 * r / 3.0, sl / 3.0), Vector2(a1 * r / 3.0, sl / 3.0), Vector2((a0 + a1) * 0.5 * r / 3.0, 0.0), mid)


## Merlons around a ring: n of them, each half a facet wide, h high from y, with an arrow slit in every other.
static func ring_merlons(m: WTownKit.Mesher, q: Vector3, r: float, y: float, h: float, n: int, rr: RandomNumberGenerator) -> void:
	var c0 := m.col
	for i in n:
		var a := TAU * (i + 0.5) / n
		var w := TAU * r / n * 0.55
		var xf := Transform3D(Basis(Vector3.UP, -a), q + Vector3(cos(a) * r, y + h * 0.5, sin(a) * r))
		m.col = c0.darkened(rr.randf_range(0.0, 0.08))
		m.cbox(xf, Vector3(0.45, h, w), 0.03, "quoin" if i % 2 else "quoin2", rr.randf())
		m.col = c0.darkened(0.2)
		m.cbox(xf * Transform3D(Basis(), Vector3(0, h * 0.5 + 0.05, 0)), Vector3(0.55, 0.1, w + 0.08), 0.02, "quoin2", rr.randf())
		if i % 2 == 0:
			m.col = Color(0.06, 0.055, 0.05)
			m.cbox(xf * Transform3D(Basis(), Vector3(0.235, -0.02, 0)), Vector3(0.03, h * 0.6, 0.07), 0.005, "iron")
	m.col = c0


## A tower in the wall: plinth, shaft, a ring of corbels under a crenellated parapet, and (roof) a slate cone.
## foot: its footing's height, y_top: the shaft's top (both in the mesh's space).
static func tower(m: WTownKit.Mesher, q: Vector3, r0: float, r1: float, foot: float, y_top: float, sides: int, rr: RandomNumberGenerator, roof := true) -> void:
	var c0 := m.col
	var uo := rr.randf()
	m.col = c0.darkened(0.12)
	prism(m, q, r0 + 0.3, r0 + 0.22, foot, foot + 1.3, sides, uo, 0.25, true)        # the plinth, battered
	m.col = c0
	prism(m, q, r0, r1, foot + 1.3, y_top, sides, uo, 0.0, true)   # (its lid: the tower's walk)
	# Arrow slits up the shaft, a pair of facets apart
	m.col = Color(0.06, 0.055, 0.05)
	for i in range(0, sides, 3):
		var a := TAU * (i + 0.5) / sides
		for hy in [0.45, 0.75]:
			var yy := lerpf(foot, y_top, hy)
			var rad := lerpf(r0, r1, hy) * cos(PI / sides) + 0.01
			m.cbox(Transform3D(Basis(Vector3.UP, -a), q + Vector3(cos(a) * rad, yy, sin(a) * rad)), Vector3(0.04, 0.9, 0.09), 0.005, "iron")
	# The corbels, and the parapet they carry
	var rp := r1 + 0.25
	m.col = c0.darkened(0.15)
	for i in sides * 2:
		var a := TAU * (i + 0.5) / (sides * 2)
		m.cbox(Transform3D(Basis(Vector3.UP, -a), q + Vector3(cos(a) * (r1 + 0.1), y_top - 0.25, sin(a) * (r1 + 0.1))), Vector3(0.35, 0.45, 0.28), 0.04, "quoin2", rr.randf())
	m.col = c0.darkened(0.05)
	prism(m, q, rp, rp, y_top, y_top + 0.6, sides, uo + 0.3, 0.0, false)
	prism(m, q, rp - 0.35, rp - 0.35, y_top, y_top + 0.6, sides, uo + 0.6, 0.0)   # (its inner face, from the walk)
	m.col = c0
	ring_merlons(m, q, rp - 0.17, y_top + 0.6, 0.65, sides, rr)
	if roof:
		m.col = Color.WHITE
		cone(m, q, rp - 0.4, y_top + 0.75, 3.0, sides)
	m.col = c0


## One stretch of the wall, in its own frame xf (x outward, z along the wall, y up from the city's middle): its
## body, from below the ground (foot) to the walk (walk), length L, wall thickness th.
static func stretch(m: WTownKit.Mesher, xf: Transform3D, L: float, foot: float, walk: float, th: float, i: int, rr: RandomNumberGenerator) -> void:
	var c0 := Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.09))
	var uo := rr.randf() * 4.0
	m.col = c0
	sbox(m, xf * Transform3D(Basis(), Vector3(0, (foot + walk) * 0.5, 0)), Vector3(th, walk - foot, L), uo, 0.0)
	# The plinth, a step proud of the wall at its foot, dark with the sand's damp
	m.col = c0.darkened(0.1)
	sbox(m, xf * Transform3D(Basis(), Vector3(0, foot + 0.65, 0)), Vector3(th + 0.5, 1.3, L + 0.05), uo + 0.5, 0.3)
	m.col = c0.darkened(0.18)
	m.cbox(xf * Transform3D(Basis(), Vector3(0, foot + 1.36, 0)), Vector3(th + 0.56, 0.14, L + 0.06), 0.03, "quoin2", rr.randf())
	# The string course under the parapet, on both faces
	for sx in [-1.0, 1.0]:
		m.cbox(xf * Transform3D(Basis(), Vector3(sx * (th * 0.5 + 0.06), walk - 0.12, 0)), Vector3(0.16, 0.2, L + 0.04), 0.03, "quoin2", rr.randf())
	# A buttress every third stretch, on the outer face
	if i % 3 == 1:
		var bh := (walk - foot) * 0.55
		m.col = c0.darkened(0.06)
		m.cbox(xf * Transform3D(Basis(), Vector3(th * 0.5 + 0.3, foot + bh * 0.5, 0)), Vector3(0.6, bh, 0.95), 0.04, "quoin", rr.randf())
		m.col = c0.darkened(0.2)
		m.cbox(xf * Transform3D(Basis(Vector3(0, 0, 1), 0.5), Vector3(th * 0.5 + 0.3, foot + bh + 0.08, 0)), Vector3(0.72, 0.14, 1.02), 0.02, "quoin2", rr.randf())
	# The outer parapet: a breast wall, then two merlons with an arrow slit in each, capped
	m.col = c0
	sbox(m, xf * Transform3D(Basis(), Vector3(th * 0.5 - 0.25, walk + 0.25, 0)), Vector3(0.5, 0.5, L), uo + 0.2)
	for s2 in [-1.0, 1.0]:
		var mx := xf * Transform3D(Basis(), Vector3(th * 0.5 - 0.25, walk + 0.5 + 0.4, s2 * L * 0.25))
		m.col = c0.darkened(rr.randf_range(0.0, 0.07))
		m.cbox(mx, Vector3(0.5, 0.8, L * 0.36), 0.03, "quoin" if (i + int(s2)) % 2 else "quoin2", rr.randf())
		m.col = c0.darkened(0.2)
		m.cbox(mx * Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(0.58, 0.1, L * 0.36 + 0.06), 0.02, "quoin2", rr.randf())
		m.col = Color(0.06, 0.055, 0.05)
		m.cbox(mx * Transform3D(Basis(), Vector3(0.255, -0.05, 0)), Vector3(0.03, 0.5, 0.07), 0.005, "iron")
	m.col = c0.darkened(0.2)
	m.cbox(xf * Transform3D(Basis(), Vector3(th * 0.5 - 0.25, walk + 0.52, 0)), Vector3(0.56, 0.06, L + 0.02), 0.02, "quoin2", rr.randf())
	# The low wall on the walk's inner side
	m.col = c0.darkened(0.04)
	sbox(m, xf * Transform3D(Basis(), Vector3(-th * 0.5 + 0.17, walk + 0.27, 0)), Vector3(0.34, 0.54, L), uo + 0.7)
	m.col = c0.darkened(0.2)
	m.cbox(xf * Transform3D(Basis(), Vector3(-th * 0.5 + 0.17, walk + 0.58, 0)), Vector3(0.42, 0.08, L + 0.02), 0.02, "quoin2", rr.randf())
	m.col = Color.WHITE


## One gate leaf, in its own frame: from its hinge (x = 0) to its meeting edge (x = L), 5.2 m high about y = 0, its
## outer face +z. Oak planks behind iron bands and studs outside, a frame and braces inside; wicket: the small
## door cut in it, with the grille the watch speaks through; knocker: the ring.
static func leaf(m: WTownKit.Mesher, xf: Transform3D, L: float, rr: RandomNumberGenerator, wicket := false, knocker := true) -> void:
	var HH := 5.2
	var n := maxi(4, int(L / 0.32))
	var pw := L / n
	for i in n:
		m.col = Color(1, 1, 1).darkened(rr.randf_range(0.05, 0.25))
		m.cbox(xf * Transform3D(Basis(), Vector3(pw * (i + 0.5), 0, 0)), Vector3(pw - 0.008, HH - 0.02, 0.22), 0.012, "boards_b", rr.randf())
	# Inside: the frame, three rails and the braces between them
	m.col = Color(1, 1, 1).darkened(0.15)
	for ry in [-2.35, 0.0, 2.35]:
		m.cbox(xf * Transform3D(Basis(), Vector3(L * 0.5, ry, -0.15)), Vector3(L, 0.3, 0.08), 0.02, "beam", rr.randf())
	for st in [0.15, L - 0.12]:
		m.cbox(xf * Transform3D(Basis(), Vector3(st, 0, -0.15)), Vector3(0.26, HH, 0.07), 0.02, "beam2", rr.randf())
	for half in [-1.0, 1.0]:
		var a := Vector2(0.3, half * 1.175 - 0.95)
		var b := Vector2(L - 0.25, half * 1.175 + 0.95)
		var d := b - a
		m.cbox(xf * Transform3D(Basis(Vector3(0, 0, 1), d.angle()), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, -0.15)), Vector3(d.length(), 0.22, 0.06), 0.02, "beam3", rr.randf())
	# Outside: three iron bands with their studs, and the hinges' pins
	m.col = Color(1, 1, 1).darkened(0.1)
	for by in [-1.8, -0.15, 1.7]:
		m.cbox(xf * Transform3D(Basis(), Vector3(L * 0.5, by, 0.135)), Vector3(L - 0.06, 0.15, 0.045), 0.01, "iron", rr.randf())
		var sx := 0.22
		while sx < L - 0.1:
			m.cbox(xf * Transform3D(Basis(), Vector3(sx, by, 0.17)), Vector3(0.06, 0.06, 0.04), 0.015, "iron")
			sx += 0.42
		m.cbox(xf * Transform3D(Basis(), Vector3(0.0, by, 0.0)), Vector3(0.16, 0.34, 0.34), 0.03, "iron")
	# A stud in every plank between the bands
	for sy in [-2.4, -1.0, 0.75, 2.4]:
		for i in n:
			if i % 2 == 0:
				m.cbox(xf * Transform3D(Basis(), Vector3(pw * (i + 0.5), sy, 0.125)), Vector3(0.05, 0.05, 0.03), 0.012, "iron")
	if wicket:
		# The wicket, framed in beams, and its grille at a face's height
		var wx0 := L * 0.3
		var wx1 := wx0 + 1.05
		var top := -HH * 0.5 + 2.0
		m.col = Color(1, 1, 1).darkened(0.3)
		for wx in [wx0, wx1]:
			m.cbox(xf * Transform3D(Basis(), Vector3(wx, -HH * 0.5 + 1.0, 0.13)), Vector3(0.12, 2.0, 0.06), 0.015, "beam4", rr.randf())
		m.cbox(xf * Transform3D(Basis(), Vector3((wx0 + wx1) * 0.5, top, 0.13)), Vector3(wx1 - wx0 + 0.12, 0.12, 0.06), 0.015, "beam4", rr.randf())
		var gy := top - 0.55
		m.col = Color(0.05, 0.045, 0.04)
		m.cbox(xf * Transform3D(Basis(), Vector3((wx0 + wx1) * 0.5, gy, 0.14)), Vector3(0.34, 0.26, 0.03), 0.005, "iron")
		m.col = Color(1, 1, 1).darkened(0.05)
		for gx in [-0.09, 0.0, 0.09]:
			m.cbox(xf * Transform3D(Basis(), Vector3((wx0 + wx1) * 0.5 + gx, gy, 0.165)), Vector3(0.025, 0.3, 0.025), 0.006, "iron")
		m.cbox(xf * Transform3D(Basis(), Vector3(wx1 - 0.15, -HH * 0.5 + 1.0, 0.17)), Vector3(0.05, 0.12, 0.04), 0.01, "iron")
	if knocker:
		m.col = Color(1, 1, 1).darkened(0.05)
		var kc := Vector3(L - 0.45, -0.65, 0.16)
		m.cbox(xf * Transform3D(Basis(), kc + Vector3(0, 0.12, 0)), Vector3(0.2, 0.2, 0.03), 0.01, "iron")
		for k in 4:
			var ang := PI * 0.25 + k * PI * 0.5
			var mid := kc + Vector3(cos(ang + PI * 0.25) * 0.085, sin(ang + PI * 0.25) * 0.085 - 0.04, 0.03)
			m.cbox(xf * Transform3D(Basis(Vector3(0, 0, 1), ang - PI * 0.25), mid), Vector3(0.14, 0.03, 0.03), 0.008, "iron")
	m.col = Color.WHITE


## The pair of leaves shut across a gate (the gate's frame: x along the wall, z outward, y up the leaves' middle),
## width W in all. Built into the shut leaf's own mesh (it is shown and hidden with the gate).
static func shut_pair(m: WTownKit.Mesher, W: float, rr: RandomNumberGenerator) -> void:
	var L := W * 0.5
	leaf(m, Transform3D(Basis(), Vector3(-L, 0, 0)), L, rr, true, true)
	leaf(m, Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3(L, 0, 0)), L, rr, false, true)


## The pair as they stand by day: swung in against the passage's sides, hinged at x = ±hx, z = hz.
static func open_pair(m: WTownKit.Mesher, L: float, hx: float, hz: float, rr: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		# leaf x runs inward (-z), its outer face toward the passage's middle
		var b := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(-s, 0, 0))
		leaf(m, Transform3D(b, Vector3(s * hx, 0, hz)), L, rr, s < 0.0, true)


## The arch over a gate and what stands on it, in the gate's frame (x along the wall, z outward, y from the
## gate's foot): the voussoirs of a shallow arch (rise 0.8 m) under the lintel on both faces, the keystone, a row of corbels
## and a crenellated parapet over the outer face. W: the passage between the towers' faces; y0: the lintel's
## underside; deep: the arch's depth.
static func arch(m: WTownKit.Mesher, xf: Transform3D, W: float, span: float, y0: float, deep: float, rr: RandomNumberGenerator) -> void:
	var c0 := Color(1, 1, 1).darkened(0.03)
	m.col = c0
	sbox(m, xf * Transform3D(Basis(), Vector3(0, y0 + 1.0, 0)), Vector3(span, 2.0, deep), rr.randf(), 0.0, "stone", true)
	# The voussoirs: a shallow arch from the jambs up to the lintel
	var half := W * 0.5
	var rise := 0.8
	var rad := (half * half + rise * rise) / (2.0 * rise)
	var cy := y0 - rad
	var a0 := asin(half / rad)
	var nv := 13
	for i in nv:
		var a := lerpf(-a0, a0, (i + 0.5) / nv)
		var key := i == nv / 2
		var p := Vector3(sin(a) * (rad + 0.45), cy + cos(a) * (rad + 0.45), 0)
		var wv := 2.0 * a0 / nv * (rad + 0.45) - 0.04
		m.col = c0.darkened(0.12 if key else rr.randf_range(0.0, 0.1))
		m.cbox(xf * Transform3D(Basis(Vector3(0, 0, 1), -a), p + Vector3(0, 0.08 if key else 0.0, 0)), Vector3(wv + (0.12 if key else 0.0), 0.9 + (0.25 if key else 0.0), deep + (0.24 if key else 0.1)), 0.04, "quoin" if i % 2 else "quoin2", rr.randf())
	# The jambs: dressed stones up each side of the passage, every other one deeper
	for s in [-1.0, 1.0]:
		var yy := 0.0
		var j := 0
		while yy < y0 - 0.9:
			var hgt := minf(0.62, y0 - 0.9 - yy)
			m.col = c0.darkened(rr.randf_range(0.04, 0.14))
			m.cbox(xf * Transform3D(Basis(), Vector3(s * (half + 0.3), yy + hgt * 0.5, 0)), Vector3(0.6 + (0.25 if j % 2 else 0.0), hgt - 0.02, deep + 0.12), 0.03, "quoin" if j % 2 else "quoin2", rr.randf())
			yy += hgt
			j += 1
	# Over the outer face: corbels, and the parapet on them (the Wall's riflemen keep the gate from it)
	var top := y0 + 2.0
	var zo := deep * 0.5
	m.col = c0.darkened(0.15)
	var x := -span * 0.5 + 0.4
	while x < span * 0.5 - 0.3:
		m.cbox(xf * Transform3D(Basis(), Vector3(x, top - 0.3, zo + 0.15)), Vector3(0.32, 0.55, 0.3), 0.04, "quoin2", rr.randf())
		x += 0.75
	m.col = c0
	sbox(m, xf * Transform3D(Basis(), Vector3(0, top + 0.3, zo + 0.05)), Vector3(span + 0.2, 0.6, 0.5), rr.randf(), 0.0, "stone", true)
	var nm := int(span / 1.4)
	for i in nm:
		var mx := xf * Transform3D(Basis(), Vector3(-span * 0.5 + (i + 0.5) * span / nm, top + 0.6 + 0.4, zo + 0.05))
		m.col = c0.darkened(rr.randf_range(0.0, 0.08))
		m.cbox(mx, Vector3(span / nm * 0.55, 0.8, 0.5), 0.03, "quoin" if i % 2 else "quoin2", rr.randf())
		m.col = c0.darkened(0.2)
		m.cbox(mx * Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(span / nm * 0.55 + 0.06, 0.1, 0.58), 0.02, "quoin2", rr.randf())
		m.col = Color(0.06, 0.055, 0.05)
		m.cbox(mx * Transform3D(Basis(), Vector3(0, -0.05, 0.255)), Vector3(0.07, 0.5, 0.03), 0.005, "iron")
	# and a low wall on the inner side
	m.col = c0.darkened(0.04)
	sbox(m, xf * Transform3D(Basis(), Vector3(0, top + 0.27, -zo + 0.17)), Vector3(span, 0.54, 0.34), rr.randf())
	m.col = Color.WHITE


## A mesh of the city's kit from m, placed at `at`, kept apart from the towns' joining (it streams its pictures
## with the kit, and the gates' meshes are shown and hidden).
static func place(parent: Node, m: WTownKit.Mesher, at: Vector3, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(WTownKit.mats("hesk"))
	mi.name = name
	mi.position = at
	mi.set_meta("keep_apart", true)
	parent.add_child(mi)
	return mi


static func mesher() -> WTownKit.Mesher:
	return WTownKit.Mesher.new(["stone", "roof", "trim"], float(WTownKit.STYLE["hesk"].vh))
