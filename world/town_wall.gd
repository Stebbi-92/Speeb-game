class_name WTownWall
## A town's palisade and its two gates, drawn from the town's own kit (WTownKit: its trim sheet's beams and
## boards), so each town's wall is cut from the same timber as its houses. Only the look: the solid shapes stay
## the plain stakes, posts and leaf WTownBuild._build_settlement lays (their meshes hidden), so nothing walks or
## shuts differently.
##
## The stakes are split logs with their heads cut to a point (the cut wood paler), close set, a thinner stake
## driven into each gap, two rails pegged along the inside to hold them. Each gate is a frame of squared posts
## under a lintel with knee braces and a plank hood; its leaves are boards on a ledged and braced back, iron
## strapped, barred from inside at night and swung back against the passage by day.

## The strips a town's wall and gates are cut from: stakes, frame, leaves (and the leaves' tint, where the
## town's paint is not on its boards). Hornring's beams are painted felt-red: its stakes are plain boards.
const LOOK := {
	"cinderwick": {"leaf_tint": Color(0.95, 0.42, 0.32)},   # madder-red doors (art bible: town kits)
	"hesk": {"leaf": "boards_a"},
	"lanternwell": {"leaf": "boards_a"},
	"hearthholm": {"leaf": "boards_a"},
	"rimefold": {"leaf": "boards_a"},
	"saltreach": {"leaf": "boards_a"},
	"lenscamp": {"leaf": "boards_a"},
	"hanging": {"leaf": "boards_a"},
	"hornring": {"stake": "boards_b", "leaf": "boards_a"},
}
const IRON := Color(0.16, 0.15, 0.145)   ## iron fittings: the darkest beam, near black (some kits' iron strip is brass or glaze)
const SECTORS := 8
const POST_W := 0.48
const LINTEL_Y := 4.05   ## the lintel's underside over the gate's foot: a laden cart passes under it
const LEAF_H := 3.5


static func use(k: String) -> bool:
	return WTownKit.use(k)


static func mesher(k: String) -> WTownKit.Mesher:
	return WTownKit.Mesher.new(["trim"], float(WTownKit.STYLE[k].vh))


static func _strip(k: String, what: String, dflt: String) -> String:
	return str(LOOK.get(k, {}).get(what, dflt))


## A split log driven into the ground: six faces from foot y0 up to y1 about q (the mesh's space), its top moved by
## tilt (the lean), its head cut to a point ph above. Darker for the first 1.4 m (the ground's damp and dust).
static func stake(m: WTownKit.Mesher, q: Vector3, rad: float, y0: float, y1: float, tilt: Vector3, ph: float, strip: String, rr: RandomNumberGenerator) -> void:
	var sides := 6
	var r: Array = WTownKit.TRIM[strip]
	var v0 := float(r[0])
	var vr := float(r[1]) - 1.0
	var c0 := m.col
	var lo := c0.darkened(0.35)
	var cut := c0.lightened(0.22)
	var uo := rr.randf()
	var spin := rr.randf() * TAU
	var mid := minf(y0 + 1.4, y1 - 0.2)
	var rings := [[y0, lo, 0.0], [mid, c0, (mid - y0) / (y1 - y0)], [y1, c0, 1.0]]
	var tip := q + tilt * (1.0 + ph / (y1 - y0)) + Vector3(rr.randf_range(-0.04, 0.04), y1 + ph, rr.randf_range(-0.04, 0.04))
	for i in sides:
		var a0 := spin + TAU * i / sides
		var a1 := spin + TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var out := (d0 + d1).normalized()
		var va := (v0 + vr * float(i) / sides) / WTownKit.TRIM_PX
		var vb := (v0 + vr * float(i + 1) / sides) / WTownKit.TRIM_PX
		for j in 2:
			var ya: float = rings[j][0]
			var yb: float = rings[j + 1][0]
			var pa := q + tilt * float(rings[j][2]) + Vector3(0, ya, 0)
			var pb := q + tilt * float(rings[j + 1][2]) + Vector3(0, yb, 0)
			var ua := uo + (ya - y0) * WTownKit.PX / WTownKit.TRIM_PX
			var ub := uo + (yb - y0) * WTownKit.PX / WTownKit.TRIM_PX
			m.quad("trim", [pa + d0 * rad, pa + d1 * rad, pb + d1 * rad, pb + d0 * rad],
				[Vector2(ua, va), Vector2(ua, vb), Vector2(ub, vb), Vector2(ub, va)], out, [rings[j][1], rings[j][1], rings[j + 1][1], rings[j + 1][1]])
		# The head, cut to a point: fresh wood, paler
		var top := q + tilt + Vector3(0, y1, 0)
		var ut := uo + (y1 - y0) * WTownKit.PX / WTownKit.TRIM_PX
		var up := uo + (y1 + ph - y0) * WTownKit.PX / WTownKit.TRIM_PX
		m.tri("trim", top + d0 * rad, top + d1 * rad, tip, Vector2(ut, va), Vector2(ut, vb), Vector2(up, (va + vb) * 0.5), (out * ph + Vector3.UP * rad).normalized(), c0, c0, cut)


## A beam laid from a to b (the mesh's space), its section w across and h up, painted from a trim strip.
static func beam(m: WTownKit.Mesher, a: Vector3, b: Vector3, w: float, h: float, strip: String, rr: RandomNumberGenerator, bevel := 0.03) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.01:
		return
	var x := d / L
	var y := Vector3.UP - x * x.dot(Vector3.UP)
	if y.length_squared() < 1e-6:
		y = Vector3.FORWARD
	y = y.normalized()
	var z := x.cross(y)
	m.cbox(Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(L, h, w), bevel, strip, rr.randf())


## The palisade about a town: the stakes as WTownBuild lays them (at, height, foot), drawn into SECTORS meshes about
## the town's middle c, and the rails along their inside. stakes: [{p (world), h, a (bearing)}], in bearing order.
static func palisade(w, k: String, c: Vector3, r: float, stakes: Array, rr: RandomNumberGenerator) -> void:
	var meshers: Array = []
	for i in SECTORS:
		meshers.append(mesher(k))
	var strip := _strip(k, "stake", "beam")
	var n := stakes.size()
	for i in n:
		var s: Dictionary = stakes[i]
		var m: WTownKit.Mesher = meshers[int(wrapf(float(s.a), 0.0, TAU) / (TAU / SECTORS)) % SECTORS]
		var p: Vector3 = s.p - c
		var outw := Vector3(cos(s.a), 0, sin(s.a))
		var along := Vector3(-sin(s.a), 0, cos(s.a))
		var lean := outw * rr.randf_range(0.0, 0.09) + along * rr.randf_range(-0.07, 0.07)
		# Now and then a stake put in since, paler and straighter
		var fresh := rr.randf() < 0.06
		m.col = Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.25)) if not fresh else Color(1.0, 0.96, 0.9).lightened(0.12)
		var top: float = s.h - 0.4
		stake(m, p, 0.25, -0.4, top - 0.35, lean * (0.3 if fresh else 1.0), 0.5, strip, rr)
		# A thinner stake in the gap to the next, a little lower (unless the gate's gap is there)
		var nx: Dictionary = stakes[(i + 1) % n]
		var pv: Dictionary = stakes[(i - 1 + n) % n]
		if absf(wrapf(float(nx.a) - float(s.a), -PI, PI)) >= 0.06 or absf(wrapf(float(s.a) - float(pv.a), -PI, PI)) >= 0.06:
			_by_post(m, c, r, s, lean, strip, rr)
		if absf(wrapf(float(nx.a) - float(s.a), -PI, PI)) < 0.06:
			var q: Vector3 = (s.p + nx.p) * 0.5 - c
			q.y = minf(s.p.y, nx.p.y) - c.y
			m.col = Color(1, 1, 1).darkened(rr.randf_range(0.08, 0.3))
			var hh := minf(float(s.h), float(nx.h)) - 0.4 - rr.randf_range(0.2, 0.5)
			stake(m, q, 0.19, -0.4, hh - 0.3, lean * 0.6, 0.4, strip, rr)
	# The rails along the inside, a run of three stakes each (short: the ring curves), pegged at their ends
	var i0 := 0
	while i0 < n - 1:
		var i1 := mini(i0 + 3, n - 1)
		var a: Dictionary = stakes[i0]
		var b: Dictionary = stakes[i1]
		if absf(wrapf(float(b.a) - float(a.a), -PI, PI)) > 0.06 * (i1 - i0):
			# the gate's gap lies between: start again past it
			var j := i0 + 1
			while j < i1 and absf(wrapf(float(stakes[j].a) - float(stakes[j - 1].a), -PI, PI)) < 0.06:
				j += 1
			i0 = j
			continue
		var m: WTownKit.Mesher = meshers[int(wrapf(float(a.a), 0.0, TAU) / (TAU / SECTORS)) % SECTORS]
		var ia := Vector3(cos(a.a), 0, sin(a.a)) * 0.31
		var ib := Vector3(cos(b.a), 0, sin(b.a)) * 0.31
		for ry in [0.85, 2.35]:
			var pa: Vector3 = a.p - c - ia + Vector3(0, ry, 0)
			var pb: Vector3 = b.p - c - ib + Vector3(0, ry, 0)
			m.col = Color(1, 1, 1).darkened(rr.randf_range(0.1, 0.25))
			beam(m, pa, pb, 0.16, 0.2, "beam2", rr)
			m.col = IRON
			for pe in [pa, pb]:
				m.cbox(Transform3D(Basis(Vector3.UP, -float(a.a)), pe - Vector3(cos(a.a), 0, sin(a.a)) * 0.09), Vector3(0.05, 0.07, 0.07), 0.01, "beam4")
		i0 = i1
	for i in SECTORS:
		place(w, meshers[i], k, c, "Palisade%d" % i)


## Thinner stakes filling the gap between the stake s, last before a gate, and the gate's post (at ±0.14 from the
## gate's bearing, radius r, as WTownBuild sets it).
static func _by_post(m: WTownKit.Mesher, c: Vector3, r: float, s: Dictionary, lean: Vector3, strip: String, rr: RandomNumberGenerator) -> void:
	var best := Vector3.ZERO
	var bd := INF
	for ga in [PI * 0.5, -PI * 0.5]:
		for sd in [-0.14, 0.14]:
			var pa: float = ga + sd
			var pp := Vector3(cos(pa) * r, 0, sin(pa) * r)
			var d := Vector2(pp.x, pp.z).distance_to(Vector2(s.p.x - c.x, s.p.z - c.z))
			if d < bd:
				bd = d
				best = pp
	var gap := bd - 0.25 - POST_W * 0.5
	var nf := int(gap / 0.36)
	if nf < 1 or bd > 1.8:   # (not beside a post at all: the end of a stretch drawn on its own)
		return
	var q0: Vector3 = s.p - c
	var dir := Vector3(best.x - q0.x, 0, best.z - q0.z).normalized()
	for f in nf:
		var q := q0 + dir * (0.25 + gap * (f + 0.5) / nf)
		m.col = Color(1, 1, 1).darkened(rr.randf_range(0.05, 0.25))
		stake(m, q, 0.19, -0.4, float(s.h) - 0.4 - rr.randf_range(0.3, 0.6), lean * 0.5, 0.4, strip, rr)


## One gate leaf in its own frame: from its hinge (x = 0) to its meeting edge (x = L), LEAF_H high about y = 0, its
## outer face +z. Boards outside, ledges and braces inside, iron straps over the boards.
static func leaf(m: WTownKit.Mesher, k: String, xf: Transform3D, L: float, rr: RandomNumberGenerator, bar_side := 0) -> void:
	var HH := LEAF_H
	var n := maxi(5, int(L / 0.3))
	var pw := L / n
	var strip := _strip(k, "leaf", "boards_b")
	var tint: Color = LOOK.get(k, {}).get("leaf_tint", Color.WHITE)
	for i in n:
		m.col = tint.darkened(rr.randf_range(0.0, 0.2))
		var dh := rr.randf_range(-0.05, 0.03)
		m.cbox(xf * Transform3D(Basis(), Vector3(pw * (i + 0.5), dh * 0.5, 0)), Vector3(pw - 0.003, HH + dh, 0.12), 0.015, strip, rr.randf())
	# Inside: three ledges and the braces rising from the hinge side between them
	m.col = Color(1, 1, 1).darkened(0.12)
	for ry in [-1.35, 0.05, 1.4]:
		m.cbox(xf * Transform3D(Basis(), Vector3(L * 0.5, ry, -0.11)), Vector3(L - 0.04, 0.26, 0.1), 0.02, "beam", rr.randf())
	for seg in [[-1.35, 0.05], [0.05, 1.4]]:
		var a := Vector3(0.18, seg[0] + 0.1, -0.11)
		var b := Vector3(L - 0.18, seg[1] - 0.1, -0.11)
		beam(m, xf * a, xf * b, 0.08, 0.2, "beam3", rr)
	# Outside: iron straps along the ledges, the hinges' knuckles, a nail head in every board between
	m.col = IRON
	for by in [-1.35, 1.4]:
		m.cbox(xf * Transform3D(Basis(), Vector3(L * 0.42, by, 0.075)), Vector3(L * 0.84, 0.11, 0.025), 0.008, "beam4")
		m.cbox(xf * Transform3D(Basis(), Vector3(0.0, by, 0.0)), Vector3(0.12, 0.3, 0.2), 0.03, "beam4")
		var sx := 0.15
		while sx < L * 0.84:
			m.cbox(xf * Transform3D(Basis(), Vector3(sx, by, 0.092)), Vector3(0.045, 0.045, 0.02), 0.01, "beam4")
			sx += 0.36
	for sy in [-0.65, 0.75]:
		for i in n:
			m.cbox(xf * Transform3D(Basis(), Vector3(pw * (i + 0.5), sy, 0.065)), Vector3(0.04, 0.04, 0.02), 0.01, "beam4")
	# The ring to pull it by
	var kc := Vector3(L - 0.35, -0.2, 0.08)
	m.cbox(xf * Transform3D(Basis(), kc + Vector3(0, 0.1, 0)), Vector3(0.14, 0.14, 0.025), 0.01, "beam4")
	for q in 4:
		var ang := PI * 0.25 + q * PI * 0.5
		var md := kc + Vector3(cos(ang + PI * 0.25) * 0.07, sin(ang + PI * 0.25) * 0.07 - 0.03, 0.025)
		m.cbox(xf * Transform3D(Basis(Vector3(0, 0, 1), ang - PI * 0.25), md), Vector3(0.11, 0.025, 0.025), 0.006, "beam4")
	# The bar's bracket on the inside (bar_side: which way it opens, 0 for none)
	if bar_side != 0:
		m.cbox(xf * Transform3D(Basis(), Vector3(L - 0.3, 0.5, -0.2)), Vector3(0.1, 0.36, 0.14), 0.015, "beam4")
	m.col = Color.WHITE


## A gate, drawn in its own frame (x along the wall, z outward, y up from the gate's foot at gp): the posts at
## (±px, pz) with their feet at the heights foot[0], foot[1], the lintel and its braces, the hood over it.
## Returns the frame's mesher; the leaves are drawn by shut_pair and open_pair.
static func frame(m: WTownKit.Mesher, k: String, px: float, pz: float, foot: Array, rr: RandomNumberGenerator) -> void:
	var strip := _strip(k, "frame", "beam")
	var top := 5.0
	for si in 2:
		var s := -1.0 if si == 0 else 1.0
		var f: float = foot[si]
		m.col = Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.1))
		m.cbox(Transform3D(Basis(), Vector3(s * px, (f - 0.4 + top) * 0.5, pz)), Vector3(POST_W, top - f + 0.4, POST_W), 0.05, strip, rr.randf())
		# A cap on the post's head (the lantern stands on it), and a dark collar of damp at its foot
		m.col = Color(1, 1, 1).darkened(0.25)
		m.cbox(Transform3D(Basis(), Vector3(s * px, top - 0.04, pz)), Vector3(POST_W + 0.12, 0.1, POST_W + 0.12), 0.02, "beam2", rr.randf())
		m.col = Color(1, 1, 1).darkened(0.5)
		m.cbox(Transform3D(Basis(), Vector3(s * px, f + 0.25, pz)), Vector3(POST_W + 0.04, 0.6, POST_W + 0.04), 0.03, strip, rr.randf())
		# The knee brace from the post up to the lintel
		m.col = Color(1, 1, 1).darkened(0.08)
		beam(m, Vector3(s * (px - POST_W * 0.4), LINTEL_Y - 1.0, pz), Vector3(s * (px - 1.05), LINTEL_Y + 0.05, pz), 0.2, 0.2, "beam3", rr)
		m.col = IRON
		m.cbox(Transform3D(Basis(), Vector3(s * (px - POST_W * 0.5 - 0.01), LINTEL_Y - 0.95, pz)), Vector3(0.03, 0.08, 0.08), 0.01, "beam4")
	# The lintel, through the posts
	m.col = Color(1, 1, 1).darkened(0.05)
	m.cbox(Transform3D(Basis(), Vector3(0, LINTEL_Y + 0.2, pz)), Vector3(2.0 * px + POST_W + 0.3, 0.4, 0.4), 0.04, strip, rr.randf())
	# The hood: boards pitched over the lintel between the posts, under the lanterns
	var hl := 2.0 * px - POST_W - 0.06
	var ridge := Vector3(0, LINTEL_Y + 0.85, pz)
	for sz in [-1.0, 1.0]:
		var e := Vector3(0, LINTEL_Y + 0.3, pz + sz * 0.8)
		var d := e - ridge
		var ang := atan2(d.y, absf(d.z))
		m.col = Color(1, 1, 1).darkened(rr.randf_range(0.15, 0.3))
		m.cbox(Transform3D(Basis(Vector3(1, 0, 0), -ang * sz), (ridge + e) * 0.5), Vector3(hl, 0.07, d.length() + 0.06), 0.015, "boards_b", rr.randf())
	m.col = Color(1, 1, 1).darkened(0.3)
	m.cbox(Transform3D(Basis(), ridge + Vector3(0, 0.03, 0)), Vector3(hl + 0.04, 0.09, 0.14), 0.02, "beam2", rr.randf())
	m.col = Color.WHITE


## The leaves shut across the gate (the leaf's own frame: x along the wall, z outward, y about the leaves' middle),
## W between the posts' faces, and the bar dropped across them inside.
static func shut_pair(m: WTownKit.Mesher, k: String, W: float, rr: RandomNumberGenerator) -> void:
	var L := W * 0.5
	leaf(m, k, Transform3D(Basis(), Vector3(-L, 0, 0)), L, rr, 1)
	leaf(m, k, Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3(L, 0, 0)), L, rr, -1)
	m.col = Color(1, 1, 1).darkened(0.3)
	m.cbox(Transform3D(Basis(), Vector3(0, 0.5, -0.3)), Vector3(W * 0.6, 0.26, 0.2), 0.04, "beam", rr.randf())
	m.col = Color.WHITE


## The leaves as they stand by day: swung in against the passage's sides, hinged at x = ±hx, z = 0.
static func open_pair(m: WTownKit.Mesher, k: String, L: float, hx: float, rr: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		# The leaf's x runs inward (-z) and a little out toward the palisade; its outer face to the passage
		var sw := 0.1
		var xa := Vector3(s * sin(sw), 0, -cos(sw))
		var b := Basis(xa, Vector3.UP, xa.cross(Vector3.UP) * -s)
		leaf(m, k, Transform3D(b, Vector3(s * hx, 0, -0.05)), L, rr, 0)


## A mesh of the town's kit from m, placed at `at`, kept out of the towns' joining (it streams its pictures with
## the kit, and the gates' meshes are shown and hidden).
static func place(parent: Node, m: WTownKit.Mesher, k: String, at: Vector3, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(WTownKit.mats(k))
	mi.name = name
	mi.position = at
	mi.set_meta("keep_apart", true)
	parent.add_child(mi)
	return mi
