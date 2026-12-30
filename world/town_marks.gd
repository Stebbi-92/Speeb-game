class_name WTownMarks
extends RefCounted
## Each town's signature building (art bible, "Buildings by town": the one shape no other town uses, so a
## player knows where they are from the skyline alone), built from the town's own kit textures (WTownKit).
## The town plan (WTownBuild._town_plan) sets one down, kind "mark", across the hearth from the inn, and
## WTownBuild._town_extra calls build(). Each passes the bible's building rules: built for what it is, walked
## round and into, with what it is for inside.
##
## The Lantern Well: the round well-house under its lantern cupola, and two oil derricks of black timber.
## The Quiet Kiln: the bottle kiln, always smoking, and its drying yard of jars on racks.
## Mourner's Rest: the graveyard behind its lych-gate, the bell on its frame, rows of white markers.
## Gallowmere: the Wardens' dark chapel, its squat tower beside it where the Fen's bell hangs.
## Ember Hollow: the pit-head: its frame and wheel over the railed shaft lit orange from below, the winding house.
## Last Light: the one very tall, thin tower, its small steady lamp at the top.
## Hearthholm: the great turf hall built round the hot spring.
## Rimefold: the ice-iron forge, open to the town under its turf roof.
## The Hanging Town: the mirror-fire on its crag of red rock, a stair cut up to it, a rope bridge to the lookout.
## Shadewell: the dark stone cistern under its mesa of rock, turquoise awnings over the rim.
## Hornring: the herd-mother's great felt tent in its ring of stakes, a bell frame before its door.
## Cinderwick: the salt store, salt-block walls with no window and one iron door, shut.
## Lens Camp: the lens workshop at the foot of a dead glass tower, its grinding wheel under a canvas lean-to.
## Stillwater: two riverboats lashed together on a deck of stilts, a lamp on every prow and lamp posts round it.

const MARKS := {
	"lanternwell": 8.5,
	"kiln": 7.5,
	"mourners": 7.5,
	"gallowmere": 7.5,
	"emberhollow": 7.5,
	"lastlight": 4.5,
	"hearthholm": 8.0,
	"rimefold": 6.0,
	"hanging": 8.5,
	"shadewell": 7.0,
	"stillwater": 8.0,
	"hornring": 7.2,
	"lenscamp": 6.5,
	"cinderwick": 4.4,
}

const T := WTownKit.T
const DOOR_W := WTownKit.DOOR_W
const DOOR_H := WTownKit.DOOR_H


## Whether a town has a signature building, and the radius of ground it needs.
static func has(k: String) -> bool:
	return MARKS.has(k)


static func reach(k: String) -> float:
	return float(MARKS.get(k, 0.0))


## Where its door is (the middle of its foot, in its own space), for the walk test; INF if it has none.
static func door_in(k: String) -> Vector3:
	match k:
		"lanternwell":
			return Vector3(0, 0, 3.1 * cos(PI / 8.0))
		"kiln":
			return Vector3(0, 0, 3.3)
		"mourners":
			return Vector3(0, 0, 4.6)
		"gallowmere":
			return Vector3(0.8, 0, 4.2)
		"emberhollow":
			return Vector3(1.9, 0, 4.3)
		"lastlight":
			return Vector3(0, 0, 2.3)
		"stillwater":
			return Vector3(-3.6, 0, 6.6)
		"hornring":
			return Vector3(0, 0, 4.2)
		"lenscamp":
			return Vector3(0, 0, -0.4)
		"hearthholm":
			return Vector3(1.5, 0, 3.9)
		"rimefold":
			return Vector3(-1.6, 0, 2.6)
	return Vector3.INF


## Builds the town's signature building on n (its origin on the ground at the plan's spot, its front, +z,
## toward the hearth). w: WTownBuild (or a stand-in with _ground_under, _furnish and _smoke).
static func build(w, k: String, n: Node3D, fb: StaticBody3D, rr: RandomNumberGenerator) -> void:
	var m := WTownKit.Mesher.new(WTownKit.STYLE[k].parts, float(WTownKit.STYLE[k].vh))
	WTownKit.wins = []
	match k:
		"lanternwell":
			_well_house(w, k, n, fb, m, rr)
		"kiln":
			_bottle_kiln(w, k, n, fb, m, rr)
		"mourners":
			_graveyard(w, k, n, fb, m, rr)
		"gallowmere":
			_dark_chapel(w, k, n, fb, m, rr)
		"emberhollow":
			_pit_head(w, k, n, fb, m, rr)
		"lastlight":
			_lamp_tower(w, k, n, fb, m, rr)
		"hearthholm":
			_spring_hall(w, k, n, fb, m, rr)
		"rimefold":
			_ice_forge(w, k, n, fb, m, rr)
		"hanging":
			_mirror_fire(w, k, n, fb, m, rr)
		"shadewell":
			_cistern(w, k, n, fb, m, rr)
		"stillwater":
			_lashed_boats(w, k, n, fb, m, rr)
		"hornring":
			_great_tent(w, k, n, fb, m, rr)
		"lenscamp":
			_glass_tower(w, k, n, fb, m, rr)
		"cinderwick":
			_salt_store(w, k, n, fb, m, rr)
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(WTownKit.mats(k))
	mi.name = "Mark"
	n.add_child(mi)
	WTownDoors.hang_kit(n, m, k)
	n.set_meta("windows", WTownKit.wins.duplicate())   # (as a kit house's: for the town to glaze and light)
	WTownKit.built.append(mi)


# ------------------------------------------------------------------ shapes shared by the marks

## The corners of a ring of N walls of circumradius R, its first wall facing +z (from -x to +x).
static func ring_pts(N: int, R: float) -> Array:
	var out: Array = []
	for i in N + 1:
		var th := -PI / N + i * TAU / N
		out.append(Vector3(R * sin(th), 0, R * cos(th)))
	return out


## A ring of N walls (the kit's _wall each, its picture running on round the ring), posts at the corners
## where the walls meet. opens: {wall index: [openings as _wall takes them]}. Returns the corners.
static func ring_walls(m: WTownKit.Mesher, fb: StaticBody3D, N: int, R: float, hgt: float, opens: Dictionary, part: String, post: String, rr: RandomNumberGenerator) -> Array:
	var pts := ring_pts(N, R)
	var L: float = (pts[1] as Vector3).distance_to(pts[0])
	for i in N:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var along := (b - a).normalized()
		var out := along.cross(Vector3.UP)
		WTownKit._wall(m, fb, a, along, out, L, 0.0, opens.get(i, []), i * L, part, hgt)
	for i in N:
		var p: Vector3 = pts[i]
		var th := -PI / N + i * TAU / N
		m.cbox(Transform3D(Basis(Vector3.UP, th), p + Vector3(0, hgt * 0.5 - 0.02, 0)), Vector3(T + 0.12, hgt + 0.04, T + 0.12), 0.02, post, rr.randf())
	return pts


## A floor over a ring of N corners at radius R: its top at y=0 in boards of the wall picture's middle rows
## (u, v in metres over the picture), its sides down to below the lowest ground about it in the footing rows.
## Adds a cylinder to fb to stand on.
static func ring_floor(w, n: Node3D, m: WTownKit.Mesher, fb: StaticBody3D, N: int, R: float, part: String, top_v: Vector2, side_part: String) -> void:
	var pts := ring_pts(N, R)
	var lo := 0.0
	for p in pts:
		lo = minf(lo, float(w._ground_under(n, p)))
	lo -= 0.3
	var c := Vector3(0, 0.0, 0)
	var vh := m.vh
	for i in N:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var uv := func(p: Vector3) -> Vector2: return Vector2(p.x / 4.0, (top_v.x + (p.z + R) * (top_v.y - top_v.x) / (2.0 * R)) / vh)
		m.tri(part, c, a, b, uv.call(c), uv.call(a), uv.call(b), Vector3.UP)
		var L := a.distance_to(b)
		var out := (b - a).normalized().cross(Vector3.UP)
		m.quad(side_part, [a, b, b + Vector3(0, lo, 0), a + Vector3(0, lo, 0)],
			[Vector2(i * L / 4.0, 1.0 - 0.0 / vh), Vector2((i + 1) * L / 4.0, 1.0), Vector2((i + 1) * L / 4.0, 1.0 + lo / vh), Vector2(i * L / 4.0, 1.0 + lo / vh)], out)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = R
	cy.height = -lo + 0.02
	cs.shape = cy
	cs.position = Vector3(0, lo * 0.5 - 0.01, 0)
	fb.add_child(cs)


## A cone of N faces from an eave ring (radius r0 at height y0) up to a ring of radius r1 at y1 (0: a point),
## in the roof picture, both faces (the underside seen from within).
static func cone(m: WTownKit.Mesher, N: int, r0: float, y0: float, r1: float, y1: float, part := "roof", at := Vector3.ZERO) -> void:
	var a0: Array = ring_pts(N, r0).map(func(p): return p + at)
	var a1: Array = ring_pts(N, maxf(r1, 0.001)).map(func(p): return p + at)
	var slant := Vector2(r0 - r1, y1 - y0).length()
	for i in N:
		var p := [(a0[i] as Vector3) + Vector3(0, y0, 0), (a0[i + 1] as Vector3) + Vector3(0, y0, 0), (a1[i + 1] as Vector3) + Vector3(0, y1, 0), (a1[i] as Vector3) + Vector3(0, y1, 0)]
		var w0: float = (p[0] as Vector3).distance_to(p[1])
		var w1: float = (p[3] as Vector3).distance_to(p[2])
		var uv := [Vector2(-w0 * 0.125, slant / 4.0), Vector2(w0 * 0.125, slant / 4.0), Vector2(w1 * 0.125, 0.0), Vector2(-w1 * 0.125, 0.0)]
		var mid: Vector3 = ((p[0] as Vector3) + (p[1] as Vector3)) * 0.5 - at
		var out := Vector3(mid.x, 0, mid.z).normalized() * (y1 - y0) + Vector3(0, r0 - r1, 0)
		if r1 < 0.01:
			m.tri(part, p[0], p[1], p[2], uv[0], uv[1], uv[2], out)
			m.tri(part, p[0], p[1], p[2], uv[0], uv[1], uv[2], -out)
		else:
			m.quad(part, p, uv, out)
			m.quad(part, p, uv, -out)


## A door in a wall: frame, threshold and the leaf on its hinge (WTownDoors), in the wall's own frame (bs: along,
## up, out; c: the foot of the opening's middle on the wall's line). sty: the town's PLAIN style.
static func door(m: WTownKit.Mesher, sty: Dictionary, bs: Basis, c: Vector3, rr: RandomNumberGenerator) -> void:
	var xf := Transform3D(bs, c)
	m.cbox(xf * Transform3D(Basis(), Vector3(0, DOOR_H + 0.095, 0)), Vector3(DOOR_W + 0.5, 0.22, T + 0.06), 0.03, sty.door_lintel, rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(xf * Transform3D(Basis(), Vector3(sx * (DOOR_W * 0.5 + 0.045), DOOR_H * 0.5, 0)), Vector3(0.12, DOOR_H, T + 0.04), 0.02, sty.door_post, rr.randf())
	m.cbox(xf * Transform3D(Basis(), Vector3(0, 0.03, 0.06)), Vector3(DOOR_W + 0.3, 0.08, T + 0.2), 0.02, sty.threshold, rr.randf())
	# (the leaf hangs on its own hinge, shut, and opens: WTownDoors)
	m.leaf(xf * Transform3D(Basis(), Vector3(-DOOR_W * 0.5 + 0.02, 0, -T * 0.5 - 0.03)), Vector3(1.0, 2.0, 0.06), rr.randf() * 0.3)


## A window's lintel, sill, frame and shutters folded back, as the town's houses have them.
static func window(m: WTownKit.Mesher, sty: Dictionary, bs: Basis, c: Vector3, rr: RandomNumberGenerator) -> void:
	var WW := WTownKit.WIN_W
	var LO := WTownKit.WIN_LO
	var HI := WTownKit.WIN_HI
	var xf := Transform3D(bs, c)
	m.cbox(xf * Transform3D(Basis(), Vector3(0, HI + 0.085, 0)), Vector3(WW + 0.45, 0.2, T + 0.05), 0.03, sty.lintel, rr.randf())
	m.cbox(xf * Transform3D(Basis(), Vector3(0, LO - 0.025, 0.05)), Vector3(WW + 0.25, 0.08, T + 0.12), 0.02, sty.sill, rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(xf * Transform3D(Basis(), Vector3(sx * (WW * 0.5 - 0.05), (LO + HI) * 0.5, 0)), Vector3(0.08, HI - LO, T * 0.5), 0.015, sty.frame, rr.randf())
		m.cbox(xf * Transform3D(Basis(), Vector3(sx * (WW * 0.5 + 0.06 + WW * 0.25), (LO + HI) * 0.5, T * 0.5 + 0.03)), Vector3(WW * 0.5, HI - LO + 0.04, 0.04), 0.01, sty.shutter, rr.randf())


## A round shell turned about the up axis (a bottle kiln, a tower): N faces round, its outline prof (each a
## Vector2(radius, height), from the ground up) in a part's picture, both faces, with a gap cut in the face
## toward +z below gap_h (its door: one face's width). Its foot (below gap_h... and up to wall_h) is boxed in fb.
static func revolve(m: WTownKit.Mesher, fb: StaticBody3D, N: int, prof: Array, part: String, gap_h: float, wall_h: float, thick := 0.4, wrap := 0.0, soot_from := 0.0) -> void:
	var vh := m.vh
	for i in N:
		var t0 := -PI / N + i * TAU / N
		var t1 := t0 + TAU / N
		for j in prof.size() - 1:
			var a: Vector2 = prof[j]
			var b: Vector2 = prof[j + 1]
			if i == 0 and b.y <= gap_h + 0.001:
				continue
			var p := [Vector3(a.x * sin(t0), a.y, a.x * cos(t0)), Vector3(a.x * sin(t1), a.y, a.x * cos(t1)), Vector3(b.x * sin(t1), b.y, b.x * cos(t1)), Vector3(b.x * sin(t0), b.y, b.x * cos(t0))]
			var ua := a.x * TAU / N / 4.0
			var ub := b.x * TAU / N / 4.0
			# (wrap: above it the picture's band below it is laid again, a row at a time, so a tall shell keeps
			# the picture's courses without running off its top)
			var ya := a.y
			if wrap > 0.0 and a.y > wrap:
				ya = wrap - 2.0 + fposmod(a.y - wrap, 2.0)
			var yb := ya + (b.y - a.y)
			var uv := [Vector2(i * ua, 1.0 - ya / vh), Vector2((i + 1) * ua, 1.0 - ya / vh), Vector2((i + 1) * ub, 1.0 - yb / vh), Vector2(i * ub, 1.0 - yb / vh)]
			var tm := (t0 + t1) * 0.5
			var out := Vector3(sin(tm), 0, cos(tm)) * (b.y - a.y) + Vector3(0, a.x - b.x, 0)
			if soot_from > 0.0:
				var ca := m.col.darkened(clampf((a.y - soot_from) / 4.0, 0.0, 0.6))
				var cb := m.col.darkened(clampf((b.y - soot_from) / 4.0, 0.0, 0.6))
				m.quad(part, p, uv, out, [ca, ca, cb, cb])
			else:
				m.quad(part, p, uv, out)
			m.quad(part, p, uv, -out)
		# its foot, boxed
		var r0: float = (prof[0] as Vector2).x
		var tm2 := (t0 + t1) * 0.5
		var chord := 2.0 * r0 * sin(PI / N) + 0.05
		var lo := gap_h if i == 0 else -0.5
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(chord, wall_h - lo, thick)
		cs.shape = bs
		cs.position = Vector3(sin(tm2), 0, cos(tm2)) * (r0 * cos(PI / N)) + Vector3(0, (wall_h + lo) * 0.5, 0)
		cs.rotation.y = tm2
		fb.add_child(cs)


## A gable roof of its own over a small thing (a lych-gate, a bell frame): ridge along x at height top over
## (cx, cz), its slopes falling to eaves `run` metres out each way at height eave_y, `half` metres long each way
## along the ridge, in the roof picture, both faces, a ridge cap of a trim strip.
static func gable(m: WTownKit.Mesher, c: Vector3, half: float, run: float, eave_y: float, top: float, cap: String, rr: RandomNumberGenerator) -> void:
	var slant := Vector2(run, top - eave_y).length()
	for sz in [-1.0, 1.0]:
		var p := [c + Vector3(-half, eave_y, sz * run), c + Vector3(half, eave_y, sz * run), c + Vector3(half, top, 0), c + Vector3(-half, top, 0)]
		var uv := [Vector2(-half / 4.0, slant / 4.0), Vector2(half / 4.0, slant / 4.0), Vector2(half / 4.0, 0), Vector2(-half / 4.0, 0)]
		var out := Vector3(0, run, sz * (top - eave_y))
		m.quad("roof", p, uv, out)
		m.quad("roof", p, uv, -out)
	m.cbox(Transform3D(Basis(), c + Vector3(0, top + 0.04, 0)), Vector3(2.0 * half + 0.1, 0.14, 0.2), 0.03, cap, rr.randf())


## A flat disc of N sides at height y (a ceiling, a gallery's floor), in a trim strip's picture, facing up and
## down; from radius r_in (0: whole) out to r.
static func disc(m: WTownKit.Mesher, N: int, r: float, y: float, strip: String, r_in := 0.0, at := Vector3.ZERO) -> void:
	var a: Array = ring_pts(N, r)
	var b: Array = ring_pts(N, maxf(r_in, 0.001))
	var sv: Array = WTownKit.TRIM[strip]
	var v0 := float(sv[0]) / 2048.0
	var vs := float(sv[1] - 1) / 2048.0
	var uv := func(p: Vector3) -> Vector2: return Vector2(p.x / 4.0, v0 + vs * clampf((p.z + r) / (2.0 * r), 0.0, 1.0))
	for i in N:
		var p := [(a[i] as Vector3) + Vector3(0, y, 0) + at, (a[i + 1] as Vector3) + Vector3(0, y, 0) + at, (b[i + 1] as Vector3) + Vector3(0, y, 0) + at, (b[i] as Vector3) + Vector3(0, y, 0) + at]
		var u := [uv.call(a[i]), uv.call(a[i + 1]), uv.call(b[i + 1]), uv.call(b[i])]
		m.quad("trim", p, u, Vector3.UP)
		m.quad("trim", p, u, Vector3.DOWN)


## A box of collision turned about x (a ramp), its middle at c.
static func tilted_box(fb: StaticBody3D, size: Vector3, c: Vector3, tilt: float) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = c
	cs.rotation.x = tilt
	fb.add_child(cs)


## A lantern on a post or a prow: a little iron box of amber glass with its light.
static func lantern(n: Node3D, m: WTownKit.Mesher, at: Vector3, light := true) -> void:
	m.cbox(Transform3D(Basis(), at), Vector3(0.2, 0.28, 0.2), 0.02, "iron")
	m.cbox(Transform3D(Basis(), at + Vector3(0, 0.17, 0)), Vector3(0.26, 0.05, 0.26), 0.01, "beam2")
	var g := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.18, 0.12)
	g.mesh = bm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(1.0, 0.72, 0.35)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.68, 0.3)
	em.emission_energy_multiplier = 2.5
	g.material_override = em
	g.position = at
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(g)
	if light:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 0.8
		l.omni_range = 6.0
		l.position = at
		n.add_child(l)


## A tapering lattice tower of four legs (a derrick, a pit-head frame): legs from a square of base side b0 at
## the ground to b1 at height h, cross-braced in each face every `step` metres. Adds the legs to fb.
static func lattice(w, n: Node3D, m: WTownKit.Mesher, fb: StaticBody3D, at: Vector3, b0: float, b1: float, h: float, step: float, strip: String, thick: float, rr: RandomNumberGenerator) -> void:
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var leg_at := func(c: Vector2, y: float) -> Vector3:
		var s := lerpf(b0, b1, y / h) * 0.5
		return at + Vector3(c.x * s, y, c.y * s)
	var foot := 0.0
	for c in corners:
		foot = minf(foot, float(w._ground_under(n, leg_at.call(c, 0.0))) - at.y)
	foot -= 0.2
	for c in corners:
		_beam(m, leg_at.call(c, foot), leg_at.call(c, h), thick, strip, rr)
		var g: Vector3 = leg_at.call(c, 0.0)
		WTownKit.fb_box(fb, Vector3(thick + 0.04, h - foot, thick + 0.04), Vector3(g.x, at.y + (h + foot) * 0.5, g.z))
	var y := step
	var k := 0
	while y < h - 0.3:
		for i in 4:
			var c0: Vector2 = corners[i]
			var c1: Vector2 = corners[(i + 1) % 4]
			_beam(m, leg_at.call(c0, y), leg_at.call(c1, y), thick * 0.7, strip, rr)
			# a brace across each bay, the way changing from bay to bay
			var yn := minf(y + step, h)
			if k % 2 == 0:
				_beam(m, leg_at.call(c0, y), leg_at.call(c1, yn), thick * 0.55, strip, rr)
			else:
				_beam(m, leg_at.call(c1, y), leg_at.call(c0, yn), thick * 0.55, strip, rr)
		y += step
		k += 1


## A barrel of staves in the town's boards, two iron hoops, its lid; darkened by col (oil, tar, age).
static func barrel(m: WTownKit.Mesher, fb: StaticBody3D, at: Vector3, col: Color, rr: RandomNumberGenerator) -> void:
	var hb := 0.86
	var keep := m.col
	m.col = col
	var N := 10
	for i in N:
		var th := i * TAU / N
		var bulge := 0.29
		m.cbox(Transform3D(Basis(Vector3.UP, th), at + Vector3(sin(th), 0, cos(th)) * bulge + Vector3(0, hb * 0.5, 0)), Vector3(0.19, hb, 0.04), 0.008, "boards_b", rr.randf())
	m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()), at + Vector3(0, hb - 0.05, 0)), Vector3(0.44, 0.03, 0.44), 0.01, "boards_b", rr.randf())
	m.col = keep
	for hy in [0.16, hb - 0.16]:
		for i in N:
			var th := (i + 0.5) * TAU / N
			m.cbox(Transform3D(Basis(Vector3.UP, th), at + Vector3(sin(th), 0, cos(th)) * 0.315 + Vector3(0, hy, 0)), Vector3(0.2, 0.05, 0.015), 0.0, "iron")
	WTownKit.fb_box(fb, Vector3(0.6, hb, 0.6), at + Vector3(0, hb * 0.5, 0))


## A squared timber from a to b, thick across, in a trim strip.
static func _beam(m: WTownKit.Mesher, a: Vector3, b: Vector3, thick: float, strip: String, rr: RandomNumberGenerator) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.01:
		return
	var y := d / L
	var x := Vector3.UP.cross(y)
	if x.length() < 0.1:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	m.cbox(Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(thick, L, thick), thick * 0.15, strip, rr.randf())


# ------------------------------------------------------------------ the Lantern Well

## The well-house: eight walls of tarred boards round the town's well, a door toward the hearth and a shuttered
## window to each hand, a steep shingle cone up to the lantern cupola that burns all night. Within, the well's
## stone ring under its windlass, oil barrels about the walls, the lamp's light. Beside it, two derricks of
## black timber, each over a pump.
static func _well_house(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var sty: Dictionary = WTownKit.PLAIN[k]
	var N := 8
	var R := 3.1
	var hgt := 3.3
	var Lw := 2.0 * R * sin(PI / N)
	var wi := func(x: float) -> Array: return [x - WTownKit.WIN_W * 0.5, WTownKit.WIN_LO, WTownKit.WIN_W, WTownKit.WIN_HI - WTownKit.WIN_LO, "window"]
	var opens := {0: [[Lw * 0.5 - DOOR_W * 0.5, 0.0, DOOR_W, DOOR_H, "door"]], 2: [wi.call(Lw * 0.5)], 6: [wi.call(Lw * 0.5)]}
	ring_floor(w, n, m, fb, N, R + T * 0.5, "wall", Vector2(2.5, 7.5), "wall")
	var pts := ring_walls(m, fb, N, R, hgt, opens, "wall", sty.corner_strip, rr)
	# the plate round the top, and the door and windows
	for i in N:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var along := (b - a).normalized()
		var bs := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		var mid := (a + b) * 0.5
		m.cbox(Transform3D(bs, mid + Vector3(0, hgt + 0.06, 0)), Vector3(Lw + 0.2, 0.14, T + 0.06), 0.03, sty.plate, rr.randf())
		if i == 0:
			door(m, sty, bs, mid, rr)
		elif i == 2 or i == 6:
			window(m, sty, bs, mid, rr)
	# the roof: a steep cone to the cupola's ring, the cupola's posts, its lamp, its little cap and finial
	var eave := 0.45
	var top := hgt + 2.9
	cone(m, N, R + eave + 0.3, hgt - eave * 0.6, 0.85, top)
	var lamp_y := top + 0.55
	for p in ring_pts(N, 0.78).slice(0, N):
		m.cbox(Transform3D(Basis(), (p as Vector3) + Vector3(0, top + 0.5, 0)), Vector3(0.1, 1.0, 0.1), 0.02, "beam", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, top + 0.04, 0)), Vector3(1.7, 0.08, 1.7), 0.02, "beam4", rr.randf())
	cone(m, N, 1.15, top + 1.0, 0.0, top + 1.9)
	m.cbox(Transform3D(Basis(), Vector3(0, top + 2.15, 0)), Vector3(0.08, 0.5, 0.08), 0.02, "iron")
	var glow := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.22
	gm.height = 0.5
	glow.mesh = gm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(1.0, 0.78, 0.4)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.7, 0.35)
	em.emission_energy_multiplier = 3.0
	glow.material_override = em
	glow.position = Vector3(0, lamp_y, 0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(glow)
	m.cbox(Transform3D(Basis(), Vector3(0, top + 0.2, 0)), Vector3(0.3, 0.3, 0.3), 0.03, "iron")
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.72, 0.4)
	ll.light_energy = 1.6
	ll.omni_range = 14.0
	ll.position = Vector3(0, lamp_y, 0)
	n.add_child(ll)
	# within: the well, its windlass and bucket, barrels about the wall, a lamp
	var wr := 0.95
	for p in ring_pts(12, wr).slice(0, 12):
		var th := atan2(p.x, p.z)
		m.cbox(Transform3D(Basis(Vector3.UP, th), (p as Vector3) + Vector3(0, 0.4, 0)), Vector3(0.55, 0.8, 0.32), 0.04, "quoin" if rr.randf() < 0.5 else "quoin2", rr.randf())
	var water := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = wr - 0.1
	wm.bottom_radius = wr - 0.1
	wm.height = 0.04
	water.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.03, 0.03, 0.025)
	wmat.roughness = 0.08
	water.material_override = wmat
	water.position = Vector3(0, 0.25, 0)
	n.add_child(water)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = wr + 0.15
	cy.height = 0.8
	cs.shape = cy
	cs.position = Vector3(0, 0.4, 0)
	fb.add_child(cs)
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(sx * (wr + 0.05), 1.1, 0)), Vector3(0.14, 1.5, 0.14), 0.02, "beam", rr.randf())
	m.cbox(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 1.62, 0)), Vector3(0.18, 2.3, 0.18), 0.03, "beam2", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0.35, 1.3, 0)), Vector3(0.02, 0.62, 0.02), 0.0, "iron")
	m.cbox(Transform3D(Basis(), Vector3(0.35, 0.92, 0)), Vector3(0.28, 0.3, 0.28), 0.03, "beam2", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(wr + 0.25, 1.62, 0)), Vector3(0.06, 0.06, 0.4), 0.0, "iron")
	for i in 5:
		var th := PI * 0.6 + i * 0.42 + rr.randf_range(-0.08, 0.08)
		var p := Vector3(sin(th), 0, cos(th)) * (R - 0.65)
		barrel(m, fb, p, Color(0.45, 0.42, 0.4), rr)
	var il := OmniLight3D.new()
	il.light_color = Color(1.0, 0.72, 0.42)
	il.light_energy = 0.9
	il.omni_range = 5.5
	il.position = Vector3(0, 2.6, 0)
	n.add_child(il)
	# the derricks, one to each hand and a little behind, each over a nodding pump
	for sx in [-1.0, 1.0]:
		var at := Vector3(sx * 6.2, 0, -1.6)
		lattice(w, n, m, fb, at, 2.4, 0.55, 9.5, 1.6, "beam", 0.2, rr)
		m.cbox(Transform3D(Basis(), at + Vector3(0, 9.6, 0)), Vector3(0.9, 0.24, 0.9), 0.03, "beam2", rr.randf())
		m.cbox(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, 9.85, 0)), Vector3(0.5, 0.12, 0.5), 0.02, "iron")
		# the pump at its foot: a beam on a post, a rod down into the bore, a stained boarding about it
		var pa := at + Vector3(0, 0, 0)
		m.cbox(Transform3D(Basis(), pa + Vector3(0.9 * sx, 0.9, 0)), Vector3(0.22, 1.8, 0.22), 0.03, "beam2", rr.randf())
		m.cbox(Transform3D(Basis(Vector3.BACK, sx * 0.18), pa + Vector3(0.6 * sx, 1.85, 0)), Vector3(2.3, 0.2, 0.2), 0.03, "beam", rr.randf())
		m.cbox(Transform3D(Basis(), pa + Vector3(-0.35 * sx, 1.1, 0)), Vector3(0.05, 1.5, 0.05), 0.0, "iron")
		m.cbox(Transform3D(Basis(), pa + Vector3(-0.35 * sx, 0.25, 0)), Vector3(0.4, 0.5, 0.4), 0.04, "iron")
		WTownKit.fb_box(fb, Vector3(0.6, 1.8, 0.5), pa + Vector3(0.5 * sx, 0.9, 0))
		barrel(m, fb, pa + Vector3(1.6 * sx, float(w._ground_under(n, pa + Vector3(1.6 * sx, 0, 0.8))), 0.8), Color(0.4, 0.38, 0.36), rr)


# ------------------------------------------------------------------ the Quiet Kiln

## Lantern Night at the Kiln (bible: the Calendar, section 5): a small flame at every jar's mouth in the drying
## yard, and a soft light over each rack. Hidden until the night (WTownBuild.lights_tick).
static func _jar_lamps(w, k: String, n: Node3D, tops: Array, side: float) -> void:
	if tops.is_empty() or w.get("jar_lamps") == null:
		return   # (w is the WTownBuild, or a stand-in without the lamps)
	var g := Node3D.new()
	g.name = "JarLamps"
	g.visible = false
	n.add_child(g)
	var sm := SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.07
	sm.radial_segments = 6
	sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.72, 0.35)
	sm.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sm
	mm.instance_count = tops.size()
	for i in tops.size():
		mm.set_instance_transform(i, Transform3D(Basis(), tops[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	for ri in 2:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.4)
		l.light_energy = 0.6
		l.omni_range = 4.0
		l.position = Vector3(side * (5.0 + ri * 1.5), 1.1, 0.6 - ri * 0.3)
		g.add_child(l)
	w.jar_lamps[k] = g


## The bottle kiln: the brick hovel curving in from a wide foot to a narrow neck ten metres up, smoke always
## rising from it, a door toward the hearth. Within, the walk round the oven: the round firing chamber under
## its dome, its mouth glowing, saggars and finished jars stacked against the hovel wall. Beside it the drying
## yard: open racks of green-glazed jars in rows.
static func _bottle_kiln(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var sty: Dictionary = WTownKit.PLAIN[k]
	var N := 18
	var R := 3.3
	var prof := [Vector2(R, -0.3), Vector2(R, 1.0), Vector2(R - 0.05, DOOR_H), Vector2(3.15, 2.6), Vector2(3.0, 3.5), Vector2(2.8, 4.4), Vector2(2.5, 5.4),
		Vector2(2.15, 6.3), Vector2(1.75, 7.2), Vector2(1.35, 8.1), Vector2(1.05, 8.9), Vector2(0.95, 9.7), Vector2(0.95, 10.4)]
	ring_floor(w, n, m, fb, N, R, "wall", Vector2(1.0, 4.0), "wall")
	revolve(m, fb, N, prof, "wall", DOOR_H, 3.0, 0.4, 2.6, 6.0)
	# the lip at the neck, the bands of iron that hold the hovel, the door
	m.cbox(Transform3D(Basis(), Vector3(0, 10.45, 0)), Vector3(2.3, 0.12, 2.3), 0.03, "quoin2", rr.randf())
	for hy in [3.5, 5.4, 7.2]:
		var rb: float = 0.0
		for j in prof.size() - 1:
			var a: Vector2 = prof[j]
			var b: Vector2 = prof[j + 1]
			if hy >= a.y and hy <= b.y:
				rb = lerpf(a.x, b.x, (hy - a.y) / (b.y - a.y))
		for i in N:
			var th := i * TAU / N
			m.cbox(Transform3D(Basis(Vector3.UP, th), Vector3(sin(th), 0, cos(th)) * (rb + 0.03) + Vector3(0, hy, 0)), Vector3(2.0 * rb * sin(PI / N) + 0.04, 0.08, 0.03), 0.0, "beam2", rr.randf())
	door(m, sty, Basis(), Vector3(0, 0, R - 0.02), rr)
	var smoke_at := n.position + Vector3(0, 10.8, 0)
	if w._town_smokes < 3:
		w._town_smokes += 1
		w._smoke(smoke_at)
	# within: the firing chamber and its glowing mouth
	var ov := [Vector2(1.6, -0.05), Vector2(1.6, 1.9), Vector2(1.35, 2.5), Vector2(0.85, 2.9), Vector2(0.01, 3.05)]
	revolve(m, fb, 14, ov, "wall", 0.9, 1.9, 0.35)
	var mouth := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.7, 0.85)
	mouth.mesh = qm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(1.0, 0.45, 0.15)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.42, 0.12)
	em.emission_energy_multiplier = 2.5
	mouth.material_override = em
	mouth.position = Vector3(0, 0.43, 1.25)
	n.add_child(mouth)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.5, 0.2)
	fl.light_energy = 1.4
	fl.omni_range = 5.0
	fl.position = Vector3(0, 0.6, 1.9)
	n.add_child(fl)
	var il := OmniLight3D.new()
	il.light_color = Color(1.0, 0.72, 0.45)
	il.light_energy = 0.7
	il.omni_range = 6.0
	il.position = Vector3(0, 3.4, 0)
	n.add_child(il)
	# a heap of fuel by the mouth, saggars stacked round the walk, jars waiting
	for i in 3:
		_beam(m, Vector3(0.9 + i * 0.12, 0.08 + i * 0.1, 1.9), Vector3(1.7 + i * 0.1, 0.08 + i * 0.1, 2.3), 0.14, "beam2", rr)
	for i in 7:
		var th := PI * 0.45 + i * 0.5 + rr.randf_range(-0.06, 0.06)
		var at := Vector3(sin(th), 0, cos(th)) * 2.75
		var nh := rr.randi_range(2, 5)
		for j in nh:
			m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()), at + Vector3(0, 0.13 + j * 0.25, 0)), Vector3(0.42, 0.24, 0.42), 0.04, "quoin" if j % 2 else "quoin2", rr.randf())
		WTownKit.fb_box(fb, Vector3(0.45, nh * 0.25, 0.45), at + Vector3(0, nh * 0.125, 0))
	# the drying yard, to one hand: two racks of jars (a small lamp in each, lit on Lantern Night)
	var side := 1.0 if rr.randf() < 0.5 else -1.0
	var jar_tops: Array = []
	for ri in 2:
		var rx := side * (5.0 + ri * 1.5)
		var rz := 0.6 - ri * 0.3
		for px in [-1.2, 1.2]:
			for pz in [-0.3, 0.3]:
				var g := Vector3(rx + pz, 0, rz + px)
				var gy := minf(0.0, float(w._ground_under(n, g))) - 0.1
				m.cbox(Transform3D(Basis(), Vector3(g.x, (1.7 + gy) * 0.5, g.z)), Vector3(0.09, 1.7 - gy, 0.09), 0.015, "beam2", rr.randf())
		WTownKit.fb_box(fb, Vector3(0.7, 1.7, 2.5), Vector3(rx, 0.85, rz))
		for sy in [0.45, 1.05, 1.62]:
			m.cbox(Transform3D(Basis(), Vector3(rx, sy, rz)), Vector3(0.66, 0.04, 2.6), 0.01, "boards_b", rr.randf())
			if sy > 1.6:
				continue
			var nj := rr.randi_range(4, 7)
			for j in nj:
				var jh := rr.randf_range(0.2, 0.36)
				var jw := jh * rr.randf_range(0.55, 0.8)
				var jz := rz - 1.1 + (j + 0.5) * 2.2 / nj
				m.col = Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.35)).lerp(Color(0.75, 0.9, 0.7), rr.randf() * 0.4)
				var jx := rx + rr.randf_range(-0.12, 0.12)
				m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()), Vector3(jx, sy + 0.02 + jh * 0.5, jz)), Vector3(jw, jh, jw), jw * 0.3, "iron", rr.randf())
				m.col = Color.WHITE
				jar_tops.append(Vector3(jx, sy + 0.04 + jh, jz))
	_jar_lamps(w, k, n, jar_tops, side)


# ------------------------------------------------------------------ Mourner's Rest

## The graveyard: a low limewashed wall about it, the lych-gate in the middle of its front (posts, a steep
## thatched gable, mourning cloth and grave-tags, a bench each side to rest the coffin), within it rows of white
## markers, and the bell hung on its timber frame at the back, its rope down to a hand's reach.
static func _graveyard(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var sty: Dictionary = WTownKit.PLAIN[k]
	var hx := 5.2
	var hz := 4.6
	var gate := 1.9
	var gy := func(x: float, z: float) -> float: return minf(float(w._ground_under(n, Vector3(x, 0, z))), 0.4)
	# the wall, in runs of about two metres, each on its own ground: [start, along, out, length]
	var runs: Array = []
	for sgn in [-1.0, 1.0]:
		runs.append([Vector3(sgn * hx, 0, hz), Vector3(-sgn, 0, 0), Vector3(0, 0, 1), hx - gate * 0.5])   # the front, each side of the gate
	runs.append([Vector3(hx, 0, -hz), Vector3(-1, 0, 0), Vector3(0, 0, -1), 2.0 * hx])
	runs.append([Vector3(-hx, 0, -hz), Vector3(0, 0, 1), Vector3(-1, 0, 0), 2.0 * hz])
	runs.append([Vector3(hx, 0, hz), Vector3(0, 0, -1), Vector3(1, 0, 0), 2.0 * hz])
	m.col = Color(1, 1, 1).darkened(rr.randf_range(0.0, 0.08))
	for r in runs:
		var st: Vector3 = r[0]
		var al: Vector3 = r[1]
		var ou: Vector3 = r[2]
		var L: float = r[3]
		var ns := maxi(1, int(round(L / 2.0)))
		var sl := L / ns
		for i in ns:
			var a: Vector3 = st + al * (i * sl)
			var g := minf(float(gy.call(a.x, a.z)), float(gy.call(a.x + al.x * sl, a.z + al.z * sl)))
			WTownKit._wall(m, fb, a + Vector3(0, g, 0), al, ou, sl + (0.18 if i < ns - 1 else 0.0), 0.0, [], i * sl, "wall", 0.95, -0.5, -0.5)
			var mid: Vector3 = a + al * (sl * 0.5)
			m.cbox(Transform3D(Basis(al, Vector3.UP, ou), mid + Vector3(0, g + 1.0, 0)), Vector3(sl + 0.05, 0.1, WTownKit.T + 0.1), 0.03, "quoin2", rr.randf())
	# the wall's ends at the gate and its corners: a capped pier each
	m.col = Color.WHITE
	for p in [Vector3(-gate * 0.5, 0, hz), Vector3(gate * 0.5, 0, hz), Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(-hx, 0, hz), Vector3(hx, 0, hz)]:
		var g: float = gy.call(p.x, p.z)
		m.cbox(Transform3D(Basis(), p + Vector3(0, (g - 0.5 + g + 1.15) * 0.5, 0)), Vector3(0.5, 1.65, 0.5), 0.04, "boards_b", rr.randf(), "wall")
		m.cbox(Transform3D(Basis(), p + Vector3(0, g + 1.2, 0)), Vector3(0.6, 0.12, 0.6), 0.03, "quoin2", rr.randf())
	# the lych-gate
	var g0: float = gy.call(0.0, hz)
	var lh := 2.45
	for px in [-gate * 0.5 - 0.05, gate * 0.5 + 0.05]:
		for pz in [-0.75, 0.75]:
			var gp := Vector3(px, 0, hz + pz)
			var gg: float = gy.call(gp.x, gp.z) - 0.3
			m.cbox(Transform3D(Basis(), Vector3(gp.x, (gg + g0 + lh) * 0.5, gp.z)), Vector3(0.18, g0 + lh - gg, 0.18), 0.03, "beam", rr.randf())
			WTownKit.fb_box(fb, Vector3(0.2, 2.6, 0.2), Vector3(gp.x, g0 + 1.3, gp.z))
		m.cbox(Transform3D(Basis(), Vector3(px, g0 + lh + 0.06, hz)), Vector3(0.16, 0.14, 1.9), 0.03, "beam4", rr.randf())
		# the coffin bench along each side
		m.cbox(Transform3D(Basis(), Vector3(px * 0.78, g0 + 0.45, hz)), Vector3(0.36, 0.07, 1.4), 0.02, "boards_b", rr.randf())
		for bz in [-0.55, 0.55]:
			m.cbox(Transform3D(Basis(), Vector3(px * 0.78, g0 + 0.2, hz + bz)), Vector3(0.3, 0.45, 0.08), 0.02, "beam2", rr.randf())
	for pz in [-0.75, 0.75]:
		m.cbox(Transform3D(Basis(), Vector3(0, g0 + lh + 0.06, hz + pz)), Vector3(gate + 0.5, 0.14, 0.16), 0.03, "beam4", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, g0 + lh + 0.06, hz)), Vector3(gate + 0.5, 0.12, 0.12), 0.03, "beam", rr.randf())
	# its thatch runs front to back (the ridge across the way in), the gable over the path
	var gb := Basis(Vector3.UP, PI * 0.5)
	var c := Vector3(0, g0, hz)
	var top := lh + 1.35
	var run := gate * 0.5 + 0.55
	var half := 1.25
	var slant := Vector2(run, top - lh + 0.15).length()
	for sx in [-1.0, 1.0]:
		var p := [c + Vector3(sx * run, lh - 0.15, -half), c + Vector3(sx * run, lh - 0.15, half), c + Vector3(0, top, half), c + Vector3(0, top, -half)]
		var uv := [Vector2(-half / 4.0, slant / 4.0), Vector2(half / 4.0, slant / 4.0), Vector2(half / 4.0, 0), Vector2(-half / 4.0, 0)]
		var out := Vector3(sx * (top - lh + 0.15), run, 0)
		m.quad("roof", p, uv, out)
		m.quad("roof", p, uv, -out)
	m.cbox(Transform3D(gb, c + Vector3(0, top + 0.04, 0)), Vector3(2.0 * half + 0.1, 0.14, 0.22), 0.03, sty.cap, rr.randf())
	# its gables closed in boards over the beam, both ends
	for sz in [-1.0, 1.0]:
		var z: float = hz + sz * 0.8
		m.tri("trim", Vector3(-run + 0.25, g0 + lh + 0.13, z), Vector3(run - 0.25, g0 + lh + 0.13, z), Vector3(0, g0 + top - 0.12, z),
			Vector2(0, float(WTownKit.TRIM.boards_b[0]) / 2048.0), Vector2(2.0 * run / 4.0, float(WTownKit.TRIM.boards_b[0]) / 2048.0), Vector2(run / 4.0, float(WTownKit.TRIM.boards_b[0] + WTownKit.TRIM.boards_b[1]) / 2048.0), Vector3(0, 0, sz))
		m.tri("trim", Vector3(-run + 0.25, g0 + lh + 0.13, z), Vector3(run - 0.25, g0 + lh + 0.13, z), Vector3(0, g0 + top - 0.12, z),
			Vector2(0, float(WTownKit.TRIM.boards_b[0]) / 2048.0), Vector2(2.0 * run / 4.0, float(WTownKit.TRIM.boards_b[0]) / 2048.0), Vector2(run / 4.0, float(WTownKit.TRIM.boards_b[0] + WTownKit.TRIM.boards_b[1]) / 2048.0), Vector3(0, 0, -sz))
	# mourning cloth along the outer beam, and the tags of the town's dead hung from it
	var oz := hz + 0.86
	m.cbox(Transform3D(Basis(), Vector3(0, g0 + lh - 0.1, oz)), Vector3(gate + 0.3, 0.3, 0.025), 0.005, "cloth", rr.randf())
	for i in 9:
		var tx := -gate * 0.5 + 0.1 + i * (gate - 0.2) / 8.0
		var drop := rr.randf_range(0.1, 0.4)
		m.cbox(Transform3D(Basis(), Vector3(tx, g0 + lh - 0.25 - drop * 0.5, hz - 0.86)), Vector3(0.01, drop, 0.01), 0.0, "beam2")
		m.cbox(Transform3D(Basis(Vector3.BACK, rr.randf_range(-0.2, 0.2)), Vector3(tx, g0 + lh - 0.3 - drop, hz - 0.86)), Vector3(0.07, 0.11, 0.012), 0.004, "boards_a", rr.randf())
	# the markers, in rows, white, each a little askew, each on its own ground, a mound before some
	for row in 3:
		for col in 6:
			if col in [2, 3] and row < 2:
				continue   # (the path from the gate to the bell)
			var mx := -3.9 + col * 1.56 + rr.randf_range(-0.1, 0.1)
			var mz := 2.3 - row * 1.9 + rr.randf_range(-0.1, 0.1)
			var g: float = gy.call(mx, mz)
			var mh := rr.randf_range(0.6, 0.85)
			m.col = Color(1.12, 1.1, 1.05).darkened(rr.randf_range(0.0, 0.15))
			var tilt := Basis(Vector3.UP, rr.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, rr.randf_range(-0.07, 0.07)) * Basis(Vector3.BACK, rr.randf_range(-0.06, 0.06))
			# (limewashed stone: a patch of the wall's own picture, without its joints)
			m.cbox(Transform3D(tilt, Vector3(mx, g + mh * 0.5 - 0.15, mz)), Vector3(0.46, mh, 0.1), 0.06, "quoin", rr.randf(), "wall")
			m.cbox(Transform3D(tilt, Vector3(mx, g + mh - 0.12, mz)), Vector3(0.34, 0.12, 0.11), 0.05, "quoin", rr.randf(), "wall")
			m.col = Color.WHITE
			WTownKit.fb_box(fb, Vector3(0.48, mh, 0.14), Vector3(mx, g + mh * 0.5 - 0.15, mz))
	# the bell frame at the back, on the path: two raking legs each side, a headstock, the bell, its rope
	var bz := -3.2
	var bg: float = gy.call(0.0, bz)
	var bt := 3.3
	for sx in [-1.0, 1.0]:
		for lz in [-0.55, 0.55]:
			_beam(m, Vector3(sx * 0.95, bg - 0.3, bz + lz), Vector3(sx * 0.75, bg + bt, bz + lz * 0.35), 0.18, "beam", rr)
		WTownKit.fb_box(fb, Vector3(0.3, bt, 1.3), Vector3(sx * 0.85, bg + bt * 0.5, bz))
		_beam(m, Vector3(sx * 0.9, bg + 0.9, bz - 0.5), Vector3(sx * 0.9, bg + 0.9, bz + 0.5), 0.1, "beam2", rr)
	m.cbox(Transform3D(Basis(), Vector3(0, bg + bt + 0.1, bz)), Vector3(1.9, 0.22, 0.26), 0.04, "beam", rr.randf())
	gable(m, Vector3(0, bg, bz), 1.25, 0.75, bt + 0.1, bt + 0.75, sty.cap, rr)
	# the bell: rings of the iron strip, widening to its lip
	var bell := [[0.18, 0.12], [0.24, 0.12], [0.28, 0.14], [0.32, 0.14], [0.38, 0.12], [0.46, 0.08]]
	var by := bg + bt - 0.12
	for b in bell:
		by -= float(b[1])
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()), Vector3(0, by + float(b[1]) * 0.5, bz)), Vector3(float(b[0]) * 2.0, float(b[1]) + 0.01, float(b[0]) * 2.0), float(b[0]) * 0.5, "iron", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, bg + bt - 0.06, bz)), Vector3(0.12, 0.14, 0.12), 0.02, "iron")
	m.cbox(Transform3D(Basis(), Vector3(0.3, (by + bg + 1.0) * 0.5, bz + 0.05)), Vector3(0.03, by - bg - 1.0, 0.03), 0.0, "beam2")
	m.cbox(Transform3D(Basis(), Vector3(0.3, bg + 0.95, bz + 0.05)), Vector3(0.06, 0.15, 0.06), 0.01, "cloth", rr.randf())


# ------------------------------------------------------------------ Gallowmere

## A box of floor: its top at y=0 over [x0, x1] by [z0, z1], down to below the lowest ground at its corners,
## its top in a trim strip, its sides in the wall picture's footing. Boxed in fb.
static func slab(w, n: Node3D, m: WTownKit.Mesher, fb: StaticBody3D, x0: float, x1: float, z0: float, z1: float, top: String, rr: RandomNumberGenerator) -> void:
	var lo := 0.0
	for p in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x0, 0, z1), Vector3(x1, 0, z1)]:
		lo = minf(lo, float(w._ground_under(n, p)))
	lo -= 0.3
	var c := Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	m.cbox(Transform3D(Basis(), c + Vector3(0, -0.06, 0)), Vector3(x1 - x0, 0.12, z1 - z0), 0.02, top, rr.randf())
	var vh := m.vh
	for e in [[Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(0, 0, 1)], [Vector3(x1, 0, z0), Vector3(x0, 0, z0), Vector3(0, 0, -1)],
			[Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3(-1, 0, 0)], [Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(1, 0, 0)]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var L := a.distance_to(b)
		m.quad("wall", [a + Vector3(0, -0.11, 0), b + Vector3(0, -0.11, 0), b + Vector3(0, lo, 0), a + Vector3(0, lo, 0)],
			[Vector2(0, 1.0), Vector2(L / 4.0, 1.0), Vector2(L / 4.0, 1.0 + lo / vh), Vector2(0, 1.0 + lo / vh)], e[2])
	WTownKit.fb_box(fb, Vector3(x1 - x0, -lo, z1 - z0), c + Vector3(0, lo * 0.5, 0))


## The Wardens' chapel: a long nave of dark basalt under steep slate, its door in the gable toward the hearth,
## tall narrow windows down each side, tar-black timber at every frame. Within, benches each side of the
## aisle, a stone altar at the far end with its candles, the Wardens' lamp. Beside its door the squat tower,
## open at the top, where the bell Lena brought from the Fen hangs, its rope down to the floor.
static func _dark_chapel(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var sty: Dictionary = WTownKit.PLAIN[k]
	var T := WTownKit.T
	var cx := 0.8           # the nave's middle, a little to one side of the plan's spot (the tower takes the other)
	var hw := 2.6
	var hd := 4.2
	var H := 3.6
	var rise := 2.7
	var xo := hw + T * 0.5
	slab(w, n, m, fb, cx - xo - 0.1, cx + xo + 0.1, -hd - T * 0.5 - 0.1, hd + T * 0.5 + 0.1, "quoin2", rr)
	var lancet := func(x: float) -> Array: return [x - 0.3, 1.2, 0.6, 2.0, "window"]
	var sides: Array = [lancet.call(1.6), lancet.call(4.2), lancet.call(6.8)]
	# the front gable (the door), the back gable (a lancet over the altar), the long sides
	WTownKit._wall(m, fb, Vector3(cx - xo, 0, hd), Vector3.RIGHT, Vector3.BACK, 2.0 * xo, rise + T * 0.5, [[xo - DOOR_W * 0.5 - 0.15, 0.0, DOOR_W + 0.3, DOOR_H + 0.25, "door"]], 0.0, "wall", H)
	WTownKit._wall(m, fb, Vector3(cx + xo, 0, -hd), Vector3.LEFT, Vector3.FORWARD, 2.0 * xo, rise + T * 0.5, [[xo - 0.3, 1.6, 0.6, 2.2, "window"]], 1.3, "wall", H)
	WTownKit._wall(m, fb, Vector3(cx + hw, 0, hd - T * 0.5), Vector3.FORWARD, Vector3.RIGHT, 2.0 * hd - T, 0.0, sides, 2.1, "wall", H)
	WTownKit._wall(m, fb, Vector3(cx - hw, 0, -hd + T * 0.5), Vector3.BACK, Vector3.LEFT, 2.0 * hd - T, 0.0, sides, 3.7, "wall", H)
	# the frames: tarred timber round the door and every lancet
	var fz := hd
	m.cbox(Transform3D(Basis(), Vector3(cx, DOOR_H + 0.35, fz)), Vector3(DOOR_W + 0.7, 0.24, T + 0.08), 0.03, "beam", rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(cx + sx * (DOOR_W * 0.5 + 0.2), (DOOR_H + 0.25) * 0.5, fz)), Vector3(0.14, DOOR_H + 0.25, T + 0.06), 0.02, "beam2", rr.randf())
	m.leaf(Transform3D(Basis(), Vector3(cx - DOOR_W * 0.5 - 0.13, 0, fz - T * 0.5 - 0.03)), Vector3(1.2, 2.2, 0.07), rr.randf() * 0.3, true, PI * 0.5 - 0.2)
	m.cbox(Transform3D(Basis(), Vector3(cx, 0.03, fz + 0.08)), Vector3(DOOR_W + 0.6, 0.1, T + 0.3), 0.02, "quoin", rr.randf())
	for spec in [[Vector3(cx + hw, 0, hd - T * 0.5), Vector3.FORWARD, Vector3.RIGHT], [Vector3(cx - hw, 0, -hd + T * 0.5), Vector3.BACK, Vector3.LEFT]]:
		var al: Vector3 = spec[1]
		var ou: Vector3 = spec[2]
		var bs := Basis(al, Vector3.UP, ou)
		for o in sides:
			var c: Vector3 = (spec[0] as Vector3) + al * (float(o[0]) + 0.3)
			m.cbox(Transform3D(bs, c + Vector3(0, 3.3, 0)), Vector3(0.95, 0.2, T + 0.05), 0.03, "beam", rr.randf())
			m.cbox(Transform3D(bs, c + Vector3(0, 1.17, 0.05)), Vector3(0.8, 0.08, T + 0.12), 0.02, "beam2", rr.randf())
			for sx in [-1.0, 1.0]:
				m.cbox(Transform3D(bs, c + al * sx * 0.27 + Vector3(0, 2.2, 0)), Vector3(0.07, 2.0, T * 0.5), 0.015, "beam2", rr.randf())
			m.cbox(Transform3D(bs, c + Vector3(0, 2.2, 0)), Vector3(0.04, 2.0, 0.05), 0.0, "iron")
	m.cbox(Transform3D(Basis(Vector3.UP, PI), Vector3(cx, 3.9, -hd)), Vector3(0.95, 0.2, T + 0.05), 0.03, "beam", rr.randf())
	for sz in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(cx + sz * hw, H + 0.06, 0)), Vector3(2.0 * hd + 0.3, 0.14, T + 0.06), 0.03, sty.plate, rr.randf())
	# the roof: steep slate, its ridge along the nave, over the gables
	var eave := 0.4
	var run := xo + eave
	var top := H + rise + 0.1
	var ey := H - eave * rise / xo + 0.05
	var slant := Vector2(run, top - ey).length()
	var half := hd + T * 0.5 + 0.3
	for sx in [-1.0, 1.0]:
		var p := [Vector3(cx + sx * run, ey, -half), Vector3(cx + sx * run, ey, half), Vector3(cx, top, half), Vector3(cx, top, -half)]
		var uv := [Vector2(-half / 4.0, slant / 4.0), Vector2(half / 4.0, slant / 4.0), Vector2(half / 4.0, 0), Vector2(-half / 4.0, 0)]
		var out := Vector3(sx * (top - ey), run, 0)
		m.quad("roof", p, uv, out)
		m.quad("roof", p, uv, -out)
	m.cbox(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(cx, top + 0.05, 0)), Vector3(2.0 * half + 0.1, 0.16, 0.24), 0.03, sty.cap, rr.randf())
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			var a := Vector3(cx + sx * run, ey, sz * half)
			var b := Vector3(cx, top, sz * half)
			_beam(m, a + Vector3(0, -0.06, 0), b + Vector3(0, -0.06, 0), 0.16, "beam", rr)
	# within: benches each side of the aisle, the altar and its candles, the lamp
	for row in 5:
		var bz := 2.6 - row * 1.15
		for sx in [-1.0, 1.0]:
			var bx: float = cx + sx * 1.35
			m.cbox(Transform3D(Basis(), Vector3(bx, 0.45, bz)), Vector3(1.7, 0.06, 0.36), 0.015, "boards_b", rr.randf())
			m.cbox(Transform3D(Basis(), Vector3(bx, 0.8, bz - 0.2)), Vector3(1.7, 0.32, 0.05), 0.01, "boards_b", rr.randf())
			for lx in [-0.75, 0.75]:
				m.cbox(Transform3D(Basis(), Vector3(bx + lx, 0.5, bz - 0.05)), Vector3(0.06, 1.0, 0.45), 0.01, "beam2", rr.randf())
			WTownKit.fb_box(fb, Vector3(1.7, 0.5, 0.4), Vector3(bx, 0.25, bz))
	var az := -hd + 0.9
	m.cbox(Transform3D(Basis(), Vector3(cx, 0.5, az)), Vector3(1.8, 1.0, 0.8), 0.05, "quoin", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(cx, 1.04, az)), Vector3(1.95, 0.08, 0.92), 0.02, "quoin2", rr.randf())
	WTownKit.fb_box(fb, Vector3(1.9, 1.05, 0.9), Vector3(cx, 0.52, az))
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.92, 0.88, 0.78)
	cm.emission_enabled = true
	cm.emission = Color(1.0, 0.75, 0.4)
	cm.emission_energy_multiplier = 1.2
	for i in 5:
		var cxx := cx - 0.7 + i * 0.35
		var ch := rr.randf_range(0.15, 0.32)
		m.cbox(Transform3D(Basis(), Vector3(cxx, 1.08 + ch * 0.5, az - 0.15)), Vector3(0.05, ch, 0.05), 0.0, "boards_a", rr.randf())
		var fl := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.02
		sm.height = 0.05
		fl.mesh = sm
		fl.material_override = cm
		fl.position = Vector3(cxx, 1.1 + ch, az - 0.15)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(fl)
	var al := OmniLight3D.new()
	al.light_color = Color(1.0, 0.72, 0.45)
	al.light_energy = 0.8
	al.omni_range = 7.0
	al.position = Vector3(cx, 2.2, az + 0.8)
	n.add_child(al)
	# the tower beside the door: four walls of basalt, a door of its own, open at the top on every side
	var tx := cx - xo - 1.75
	var tz := hd - 1.55
	var th := 7.4
	var tw := 1.4
	var bel := 5.6
	var bh := 1.3
	slab(w, n, m, fb, tx - tw - T * 0.5 - 0.1, tx + tw + T * 0.5 + 0.1, tz - tw - T * 0.5 - 0.1, tz + tw + T * 0.5 + 0.1, "quoin2", rr)
	var belfry := func(L: float) -> Array: return [[L * 0.5 - 0.5, bel, 1.0, bh, "window"]]
	var tL := 2.0 * tw + T
	WTownKit._wall(m, fb, Vector3(tx - tw - T * 0.5, 0, tz + tw), Vector3.RIGHT, Vector3.BACK, tL, 0.0, [[tL * 0.5 - DOOR_W * 0.5, 0.0, DOOR_W, DOOR_H, "door"]] + belfry.call(tL), 0.0, "wall", th)
	WTownKit._wall(m, fb, Vector3(tx + tw + T * 0.5, 0, tz - tw), Vector3.LEFT, Vector3.FORWARD, tL, 0.0, belfry.call(tL), 1.3, "wall", th)
	WTownKit._wall(m, fb, Vector3(tx + tw, 0, tz + tw - T * 0.5), Vector3.FORWARD, Vector3.RIGHT, tL - 2.0 * T, 0.0, belfry.call(tL - 2.0 * T), 2.1, "wall", th)
	WTownKit._wall(m, fb, Vector3(tx - tw, 0, tz - tw + T * 0.5), Vector3.BACK, Vector3.LEFT, tL - 2.0 * T, 0.0, belfry.call(tL - 2.0 * T), 3.7, "wall", th)
	door(m, sty, Basis(), Vector3(tx, 0, tz + tw), rr)
	for i in 4:
		var bs := Basis(Vector3.UP, i * PI * 0.5)
		var c := Vector3(tx, 0, tz) + bs * Vector3(0, 0, tw)
		m.cbox(Transform3D(bs, c + Vector3(0, bel + bh + 0.1, 0)), Vector3(1.4, 0.2, T + 0.05), 0.03, "beam", rr.randf())
		m.cbox(Transform3D(bs, c + Vector3(0, bel - 0.04, 0.05)), Vector3(1.2, 0.08, T + 0.12), 0.02, "beam2", rr.randf())
		m.cbox(Transform3D(bs, c + Vector3(0, th + 0.07, 0)), Vector3(tL + 0.2, 0.14, T + 0.06), 0.03, sty.plate, rr.randf())
	# its cap: a squat slate pyramid
	cone(m, 4, (tw + T * 0.5 + 0.3) * sqrt(2.0), th - 0.15, 0.0, th + 1.9, "roof", Vector3(tx, 0, tz))
	m.cbox(Transform3D(Basis(), Vector3(tx, th + 2.1, tz)), Vector3(0.1, 0.5, 0.1), 0.02, "iron")
	# the bell, on its beam within the open top; its rope down to the floor; a ladder up the wall
	m.cbox(Transform3D(Basis(), Vector3(tx, th - 0.2, tz)), Vector3(2.0 * tw, 0.22, 0.24), 0.03, "beam", rr.randf())
	var bell := [[0.2, 0.12], [0.26, 0.12], [0.3, 0.14], [0.34, 0.14], [0.4, 0.12], [0.48, 0.08]]
	var by := th - 0.32
	for b in bell:
		by -= float(b[1])
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()), Vector3(tx, by + float(b[1]) * 0.5, tz)), Vector3(float(b[0]) * 2.0, float(b[1]) + 0.01, float(b[0]) * 2.0), float(b[0]) * 0.5, "iron", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(tx + 0.25, (by + 1.0) * 0.5, tz)), Vector3(0.03, by - 1.0, 0.03), 0.0, "beam2")
	m.cbox(Transform3D(Basis(), Vector3(tx + 0.25, 0.95, tz)), Vector3(0.07, 0.16, 0.07), 0.01, "beam2", rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(tx + sx * 0.25, bel * 0.5, tz - tw + 0.12)), Vector3(0.07, bel, 0.07), 0.01, "beam2", rr.randf())
	for i in int(bel / 0.3):
		m.cbox(Transform3D(Basis(), Vector3(tx, 0.3 + i * 0.3, tz - tw + 0.12)), Vector3(0.5, 0.04, 0.05), 0.0, "beam2", rr.randf())
	var tl := OmniLight3D.new()
	tl.light_color = Color(0.9, 0.8, 0.7)
	tl.light_energy = 0.4
	tl.omni_range = 3.5
	tl.position = Vector3(tx, 2.2, tz)
	n.add_child(tl)


# ------------------------------------------------------------------ Ember Hollow

## The pit-head: a lattice frame of sooted timber nine metres over the shaft, the great wheel at its head, its
## rope running down to the drum in the winding house. The shaft is railed all round and grated over, the glow
## of the deep coming up orange through the bars. The winding house is a shed of coal-black stone under rusted
## iron, its door toward the hearth. Inside are the drum, its brake lever, the stove and the tally board.
static func _pit_head(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var sty: Dictionary = WTownKit.PLAIN[k]
	var T := WTownKit.T
	# the shaft
	var sc := Vector3(-2.6, 0, -2.6)
	var sh := 1.1
	var sg := minf(float(w._ground_under(n, sc)), 0.0)
	slab(w, n, m, fb, sc.x - sh - 0.5, sc.x + sh + 0.5, sc.z - sh - 0.5, sc.z + sh + 0.5, "beam4", rr)
	for i in 4:
		var bs := Basis(Vector3.UP, i * PI * 0.5)
		var e: Vector3 = sc + bs * Vector3(0, 0, sh + 0.2)
		m.cbox(Transform3D(bs, e + Vector3(0, 0.15, 0)), Vector3(2.0 * sh + 0.8, 0.3, 0.4), 0.03, "beam", rr.randf())
		m.cbox(Transform3D(bs, e + Vector3(0, 1.05, 0)), Vector3(2.0 * sh + 0.6, 0.08, 0.08), 0.01, "beam2", rr.randf())
		m.cbox(Transform3D(bs, e + Vector3(0, 0.65, 0)), Vector3(2.0 * sh + 0.6, 0.06, 0.06), 0.01, "beam2", rr.randf())
		WTownKit.fb_box(fb, Vector3(2.0 * sh + 0.8, 1.1, 0.4) if i % 2 == 0 else Vector3(2.0 * sh + 0.8, 1.1, 0.4), e + Vector3(0, 0.55, 0))
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			m.cbox(Transform3D(Basis(), sc + Vector3(cx * (sh + 0.2), 0.6, cz * (sh + 0.2))), Vector3(0.12, 1.2, 0.12), 0.02, "beam", rr.randf())
	for i in 9:
		m.cbox(Transform3D(Basis(), sc + Vector3(-sh + 0.1 + i * (2.0 * sh - 0.2) / 8.0, 0.02, 0)), Vector3(0.05, 0.05, 2.0 * sh), 0.0, "boards_a")
	m.cbox(Transform3D(Basis(), sc + Vector3(0, 0.0, 0)), Vector3(2.0 * sh, 0.05, 0.06), 0.0, "boards_a")
	var glow := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.0 * sh, 2.0 * sh)
	glow.mesh = qm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(0.9, 0.35, 0.1)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.4, 0.12)
	em.emission_energy_multiplier = 2.2
	glow.material_override = em
	glow.rotation.x = -PI * 0.5
	glow.position = sc + Vector3(0, -0.5, 0)
	n.add_child(glow)
	var gl := OmniLight3D.new()
	gl.light_color = Color(1.0, 0.45, 0.15)
	gl.light_energy = 1.8
	gl.omni_range = 8.0
	gl.position = sc + Vector3(0, 0.3, 0)
	n.add_child(gl)
	# the frame over it, its wheel, its back-stays raking toward the winding house
	lattice(w, n, m, fb, sc, 3.4, 1.3, 9.0, 1.5, "beam", 0.22, rr)
	var top := sc + Vector3(0, 9.0, 0)
	m.cbox(Transform3D(Basis(), top + Vector3(0, 0.1, 0)), Vector3(1.6, 0.24, 1.6), 0.03, "beam4", rr.randf())
	var wr := 1.25
	var wc := top + Vector3(0, 0.25 + wr, 0)
	var wb := Basis(Vector3.UP, atan2(4.6, 4.3))   # the wheel turned toward the drum
	for i in 16:
		var a := i * TAU / 16.0
		var p := wc + wb * Vector3(cos(a) * wr, sin(a) * wr, 0)
		m.cbox(Transform3D(wb * Basis(Vector3.BACK, a + PI * 0.5), p), Vector3(2.0 * wr * sin(PI / 16.0) + 0.04, 0.14, 0.16), 0.02, "boards_a", rr.randf())
	for i in 4:
		var a := i * PI / 4.0
		_beam(m, wc + wb * Vector3(cos(a) * wr, sin(a) * wr, 0), wc - wb * Vector3(cos(a) * wr, sin(a) * wr, 0), 0.07, "boards_a", rr)
	m.cbox(Transform3D(wb, wc), Vector3(0.24, 0.24, 0.5), 0.03, "boards_a", rr.randf())
	for sx in [-1.0, 1.0]:
		_beam(m, top + wb * Vector3(0, 0.1, sx * 0.3), wc + wb * Vector3(0, 0, sx * 0.3), 0.16, "beam", rr)
	var drum := Vector3(2.8, 1.1, 2.2)
	for sx in [-0.7, 0.7]:
		var foot := sc + Vector3(2.4, 0, 2.4) + Vector3(sx, 0, -sx) * 0.9
		var fg := float(w._ground_under(n, foot)) - 0.2
		_beam(m, foot + Vector3(0, fg, 0), top + Vector3(sx * 0.5, -0.4, -sx * 0.5), 0.2, "beam", rr)
	# the rope, from the wheel's rim down to the drum through the shed's front wall
	m.cbox(Transform3D(Basis(), wc + Vector3(0, -wr - 0.2, 0)), Vector3(0.04, 2.0 * wr, 0.04), 0.0, "beam2")
	_beam(m, wc + wb * Vector3(0, wr, 0), drum + Vector3(0, 0.45, 0), 0.04, "beam2", rr)
	m.cbox(Transform3D(Basis(), sc + Vector3(0, 4.5, 0)), Vector3(0.04, 8.5, 0.04), 0.0, "beam2")
	# the winding house: four walls, a door toward the hearth, a window, a lean-to roof of rusted iron
	var hx := 2.8
	var hz := 2.6
	var hw := 1.9
	var hd := 1.7
	slab(w, n, m, fb, hx - hw - T * 0.5 - 0.1, hx + hw + T * 0.5 + 0.1, hz - hd - T * 0.5 - 0.1, hz + hd + T * 0.5 + 0.1, "beam4", rr)
	var xo := hw + T * 0.5
	var hf := 3.1
	var hb := 2.6
	var wi := [hw - WTownKit.WIN_W * 0.5 + 1.0, WTownKit.WIN_LO, WTownKit.WIN_W, WTownKit.WIN_HI - WTownKit.WIN_LO, "window"]
	WTownKit._wall(m, fb, Vector3(hx - xo, 0, hz + hd), Vector3.RIGHT, Vector3.BACK, 2.0 * xo, 0.0, [[xo - 0.9 - DOOR_W * 0.5, 0.0, DOOR_W, DOOR_H, "door"]], 0.0, "wall", hf)
	WTownKit._wall(m, fb, Vector3(hx + xo, 0, hz - hd), Vector3.LEFT, Vector3.FORWARD, 2.0 * xo, 0.0, [], 1.3, "wall", hb)
	for sd in [-1.0, 1.0]:
		var st := Vector3(hx + sd * hw, 0, hz + sd * (hd - T * 0.5))
		var al := Vector3(0, 0, -sd)
		var L := 2.0 * hd - T
		WTownKit._wall(m, fb, st, al, Vector3(sd, 0, 0), L, 0.0, [wi] if sd > 0.0 else [], 2.1 + sd, "wall", hb)
		# the wedge between the back's height and the front's, under the lean-to
		var zf := hz + hd - T * 0.5
		var zb := hz - hd + T * 0.5
		var x: float = hx + sd * (hw + T * 0.5)
		var yb := hb + (hf - hb) * (zb - (hz - hd)) / (2.0 * hd)
		var yf := hb + (hf - hb) * (zf - (hz - hd)) / (2.0 * hd)
		for f in [1.0, -1.0]:
			var xx: float = x if f > 0.0 else x - sd * T
			var q := [Vector3(xx, hb, zb), Vector3(xx, hb, zf), Vector3(xx, yf, zf), Vector3(xx, yb, zb)]
			var uv := [Vector2(zb / 4.0, 1.0 - hb / m.vh), Vector2(zf / 4.0, 1.0 - hb / m.vh), Vector2(zf / 4.0, 1.0 - yf / m.vh), Vector2(zb / 4.0, 1.0 - yb / m.vh)]
			m.quad("wall", q, uv, Vector3(sd * f, 0, 0))
	door(m, sty, Basis(), Vector3(hx - 0.9, 0, hz + hd), rr)
	window(m, sty, Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(hx + hw, 0, hz + hd - T * 0.5 - float(wi[0]) - WTownKit.WIN_W * 0.5), rr)
	var run := 2.0 * hd + T + 0.7
	var ry0 := hb - 0.12
	var ry1 := hf + 0.12
	var rp := [Vector3(hx - xo - 0.3, ry0, hz - hd - T * 0.5 - 0.35), Vector3(hx + xo + 0.3, ry0, hz - hd - T * 0.5 - 0.35), Vector3(hx + xo + 0.3, ry1 + 0.08, hz + hd + T * 0.5 + 0.35), Vector3(hx - xo - 0.3, ry1 + 0.08, hz + hd + T * 0.5 + 0.35)]
	var rw := 2.0 * xo + 0.6
	var ruv := [Vector2(0, run / 4.0), Vector2(rw / 4.0, run / 4.0), Vector2(rw / 4.0, 0), Vector2(0, 0)]
	var rn := Vector3(0, run, -(ry1 - ry0))
	m.quad("roof", rp, ruv, rn)
	m.quad("roof", rp, ruv, -rn)
	# within: the drum on its frame, the brake lever, the stove, the tally board
	for i in 12:
		var a := i * TAU / 12.0
		var p := drum + Vector3(0, cos(a) * 0.45, sin(a) * 0.45)
		m.cbox(Transform3D(Basis(Vector3.RIGHT, a), p), Vector3(1.4, 0.04, 0.25), 0.01, "boards_a", rr.randf())
	for sx in [-0.8, 0.8]:
		m.cbox(Transform3D(Basis(), drum + Vector3(sx, -0.1, 0)), Vector3(0.1, 1.15, 1.1), 0.02, "beam", rr.randf())
	m.cbox(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), drum), Vector3(1.9, 0.1, 0.1), 0.01, "boards_a")
	WTownKit.fb_box(fb, Vector3(1.8, 1.6, 1.2), drum + Vector3(0, -0.3, 0))
	m.cbox(Transform3D(Basis(Vector3.RIGHT, -0.4), drum + Vector3(-1.05, 0.0, 0.6)), Vector3(0.07, 1.3, 0.07), 0.01, "boards_a")
	barrel(m, fb, Vector3(hx - hw + 0.55, 0, hz - hd + 0.55), Color(0.35, 0.33, 0.3), rr)
	m.cbox(Transform3D(Basis(), Vector3(hx + hw - 0.5, 0.45, hz - hd + 0.5)), Vector3(0.6, 0.9, 0.6), 0.04, "boards_a", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(hx + hw - 0.5, (0.9 + hb + 0.6) * 0.5, hz - hd + 0.5)), Vector3(0.16, hb - 0.3, 0.16), 0.01, "boards_a")
	WTownKit.fb_box(fb, Vector3(0.6, 0.9, 0.6), Vector3(hx + hw - 0.5, 0.45, hz - hd + 0.5))
	m.cbox(Transform3D(Basis(), Vector3(hx - 0.6, 1.6, hz - hd + T * 0.5 + 0.03)), Vector3(0.9, 0.6, 0.03), 0.005, "boards_b", rr.randf())
	var hl := OmniLight3D.new()
	hl.light_color = Color(1.0, 0.6, 0.3)
	hl.light_energy = 0.8
	hl.omni_range = 5.0
	hl.position = Vector3(hx + hw - 0.5, 1.2, hz - hd + 0.9)
	n.add_child(hl)


# ------------------------------------------------------------------ Last Light

## The tower: twelve faces of pale wind-rounded stone rising sixteen metres, narrowing as they go, slit windows
## up its height, a stone gallery round the top with a brass rail, and the lantern room of brass and glass under a
## lead cap where the small steady lamp burns. Within, the keeper's room at its foot: a ceiling of boards with a
## hatch and the ladder up to it, oil in barrels, a table and chair, coiled rope.
static func _lamp_tower(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var sty: Dictionary = WTownKit.PLAIN[k]
	var N := 12
	var R := 2.3
	var top := 16.0
	var prof := [Vector2(R, -0.3), Vector2(R, 1.0), Vector2(R - 0.02, DOOR_H), Vector2(2.22, 3.4), Vector2(2.12, 5.4), Vector2(2.02, 7.4), Vector2(1.92, 9.4),
		Vector2(1.82, 11.4), Vector2(1.72, 13.4), Vector2(1.62, 15.0), Vector2(1.58, top)]
	ring_floor(w, n, m, fb, N, R, "wall", Vector2(1.0, 3.5), "wall")
	revolve(m, fb, N, prof, "wall", DOOR_H, 3.2, 0.4, 2.6)
	door(m, sty, Basis(), Vector3(0, 0, R * cos(PI / N) - 0.02), rr)
	# slit windows, up the faces in turn
	for i in 6:
		var y := 4.6 + i * 1.9
		var face := (i * 5 + 3) % N
		var th := face * TAU / N
		var rr0 := lerpf(2.2, 1.6, (y - 3.4) / (top - 3.4)) * cos(PI / N)
		var bs := Basis(Vector3.UP, th)
		var c := Vector3(sin(th), 0, cos(th)) * (rr0 + 0.01)
		m.cbox(Transform3D(bs, c + Vector3(0, y, 0)), Vector3(0.22, 0.85, 0.04), 0.0, "beam2")
		m.cbox(Transform3D(bs, c + Vector3(0, y + 0.5, 0.02)), Vector3(0.45, 0.14, 0.08), 0.02, "quoin2", rr.randf())
		m.cbox(Transform3D(bs, c + Vector3(0, y - 0.48, 0.03)), Vector3(0.4, 0.08, 0.1), 0.02, "quoin", rr.randf())
	# the gallery round the top: a ring of stone on corbels, a brass rail on posts
	disc(m, N, 2.45, top + 0.15, "quoin", 0.0)
	disc(m, N, 2.45, top - 0.05, "quoin", 0.0)
	for i in N:
		var th := (i + 0.5) * TAU / N
		var p := Vector3(sin(th), 0, cos(th))
		m.cbox(Transform3D(Basis(Vector3.UP, th), p * 1.7 + Vector3(0, top - 0.35, 0)), Vector3(0.3, 0.4, 0.5), 0.04, "quoin2", rr.randf())
		m.cbox(Transform3D(Basis(), p * 2.35 + Vector3(0, top + 0.65, 0)), Vector3(0.05, 1.0, 0.05), 0.01, "iron")
		var q := Vector3(sin(th + TAU / N), 0, cos(th + TAU / N))
		_beam(m, p * 2.35 + Vector3(0, top + 1.12, 0), q * 2.35 + Vector3(0, top + 1.12, 0), 0.05, "iron", rr)
	# the lantern room: brass posts and glass, the lamp, a lead cap and a finial
	var lr := 0.95
	for p in ring_pts(8, lr).slice(0, 8):
		m.cbox(Transform3D(Basis(), (p as Vector3) + Vector3(0, top + 0.95, 0)), Vector3(0.08, 1.6, 0.08), 0.01, "iron")
	disc(m, 8, lr + 0.12, top + 1.78, "iron")
	m.cbox(Transform3D(Basis(), Vector3(0, top + 0.45, 0)), Vector3(0.5, 0.6, 0.5), 0.04, "iron")
	cone(m, 8, lr + 0.35, top + 1.78, 0.0, top + 2.9)
	m.cbox(Transform3D(Basis(), Vector3(0, top + 3.1, 0)), Vector3(0.08, 0.5, 0.08), 0.01, "iron")
	m.cbox(Transform3D(Basis(), Vector3(0, top + 3.32, 0)), Vector3(0.16, 0.16, 0.16), 0.03, "iron")
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.75, 0.85, 0.85, 0.18)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.05
	var glass := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = lr - 0.02
	cyl.bottom_radius = lr - 0.02
	cyl.height = 1.5
	cyl.radial_segments = 8
	cyl.cap_top = false
	cyl.cap_bottom = false
	glass.mesh = cyl
	glass.material_override = gm
	glass.position = Vector3(0, top + 0.95, 0)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(glass)
	var flame := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.36
	flame.mesh = sm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(1.0, 0.92, 0.7)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.85, 0.55)
	em.emission_energy_multiplier = 4.0
	flame.material_override = em
	flame.position = Vector3(0, top + 0.95, 0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(flame)
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.86, 0.6)
	ll.light_energy = 1.3
	ll.omni_range = 18.0
	ll.position = Vector3(0, top + 1.0, 0)
	n.add_child(ll)
	# within: the keeper's room, its ceiling and hatch, the ladder, oil, a table and chair, rope
	disc(m, N, 2.2, 3.3, "boards_b", 0.0)
	m.cbox(Transform3D(Basis(), Vector3(-1.0, 3.27, -0.9)), Vector3(0.7, 0.05, 0.7), 0.01, "beam2", rr.randf())
	for sx in [-0.22, 0.22]:
		_beam(m, Vector3(-1.0 + sx, 0.0, -1.55), Vector3(-1.0 + sx, 3.25, -1.2), 0.07, "beam2", rr)
	for i in 10:
		var y := 0.3 + i * 0.3
		var z := lerpf(-1.55, -1.2, y / 3.25)
		m.cbox(Transform3D(Basis(), Vector3(-1.0, y, z)), Vector3(0.44, 0.04, 0.05), 0.0, "beam2", rr.randf())
	for i in 3:
		var th := PI * 0.6 + i * 0.55
		barrel(m, fb, Vector3(sin(th), 0, cos(th)) * 1.55, Color(0.7, 0.66, 0.6), rr)
	w._furnish(n, "table", Vector3(-0.9, 0, 0.6), PI * 0.5)
	w._furnish(n, "chair", Vector3(-0.2, 0, 0.6), -PI * 0.5)
	for i in 4:
		m.cbox(Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(0.9, 0.05 + i * 0.06, -1.3)), Vector3(0.5 - i * 0.05, 0.05, 0.5 - i * 0.05), 0.05, "beam2", rr.randf())
	var il := OmniLight3D.new()
	il.light_color = Color(1.0, 0.75, 0.48)
	il.light_energy = 0.7
	il.omni_range = 4.5
	il.position = Vector3(0, 2.6, 0)
	n.add_child(il)


# ------------------------------------------------------------------ Hearthholm

## The great hall: a turf longhouse twice a home's length, built from the town's own kit (turf on a stone
## footing, saffron gables), its door in the long side toward the hearth. Within, open to the rafters, the hot
## spring in a kerb of stone in the middle of the floor, its steam going up through the roof, the warm light of
## it on the walls. Benches line the long walls, and a long table stands at the far end.
static func _spring_hall(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var W := 12.0
	var D := 7.5
	slab(w, n, m, fb, -W * 0.5 - 0.3, W * 0.5 + 0.3, -D * 0.5 - 0.3, D * 0.5 + 0.3, "quoin", rr)
	var roof_h: Callable = WTownKit.plain_house(w, k, n, fb, W, D, 1.5, rr, true)
	WTownKit.count[k] = int(WTownKit.count.get(k, 1)) - 1   # (the hall is no house: the town's count is of its homes and inn)
	WTownKit.built.pop_back()
	# open to the rafters: a ridge beam the length of it, tie beams across on posts
	var ridge: float = WTownKit.H + float(roof_h.call(0.0, 0.0))
	m.cbox(Transform3D(Basis(), Vector3(0, ridge - 0.3, 0)), Vector3(W + 0.2, 0.36, 0.3), 0.04, "beam", rr.randf())
	for gx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			# a rafter along each gable's rake, inside, closing it to the roof
			_beam(m, Vector3(gx * (W * 0.5 - 0.12), WTownKit.H - 0.05, sz * (D * 0.5 + 0.1)), Vector3(gx * (W * 0.5 - 0.12), ridge - 0.4, 0), 0.26, "beam", rr)
	for tx2 in [-3.6, 0.0, 3.6]:
		m.cbox(Transform3D(Basis(), Vector3(tx2, WTownKit.H - 0.15, 0)), Vector3(0.26, 0.26, D + 0.2), 0.03, "beam", rr.randf())
		m.cbox(Transform3D(Basis(), Vector3(tx2, (WTownKit.H + ridge) * 0.5 - 0.3, 0)), Vector3(0.2, ridge - WTownKit.H - 0.3, 0.2), 0.03, "beam2", rr.randf())
	# the spring: a kerb of stone round warm water, its steam, its light
	var px := -1.2
	var pw := 1.8
	var pd := 1.15
	for i in 4:
		var horiz := i % 2 == 0
		var L := 2.0 * pw + 0.5 if horiz else 2.0 * pd - 0.1
		var c := Vector3(px, 0.2, 0) + (Vector3(0, 0, (pd + 0.2) * (1.0 if i == 0 else -1.0)) if horiz else Vector3((pw + 0.2) * (1.0 if i == 1 else -1.0), 0, 0))
		var bs := Basis() if horiz else Basis(Vector3.UP, PI * 0.5)
		var nst := int(L / 0.55)
		for j in nst:
			m.cbox(Transform3D(bs, c + bs * Vector3(-L * 0.5 + (j + 0.5) * L / nst, rr.randf_range(-0.03, 0.03), 0)), Vector3(L / nst - 0.03, 0.4, 0.4), 0.06, "quoin" if (j + i) % 2 else "quoin2", rr.randf())
		WTownKit.fb_box(fb, (Vector3(L, 0.4, 0.4) if horiz else Vector3(0.4, 0.4, L)), c)
	var water := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.0 * pw, 2.0 * pd)
	water.mesh = qm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.25, 0.55, 0.55)
	wm.roughness = 0.05
	wm.emission_enabled = true
	wm.emission = Color(0.2, 0.45, 0.42)
	wm.emission_energy_multiplier = 0.4
	water.material_override = wm
	water.rotation.x = -PI * 0.5
	water.position = Vector3(px, 0.28, 0)
	n.add_child(water)
	WTownKit.fb_box(fb, Vector3(2.0 * pw, 0.3, 2.0 * pd), Vector3(px, 0.15, 0))
	if w._town_smokes < 3:
		w._town_smokes += 1
		w._smoke(n.position + Vector3(px, 0.5, 0).rotated(Vector3.UP, n.rotation.y), true)   # (a spring steams all day)
	var sl := OmniLight3D.new()
	sl.light_color = Color(1.0, 0.8, 0.55)
	sl.light_energy = 1.0
	sl.omni_range = 7.0
	sl.position = Vector3(px, 1.2, 0)
	n.add_child(sl)
	# benches down the long walls, the long table at the far end
	for sz in [-1.0, 1.0]:
		for bx in [-4.2, 2.6]:
			var bz: float = sz * (D * 0.5 - 0.55)
			m.cbox(Transform3D(Basis(), Vector3(bx, 0.45, bz)), Vector3(2.4, 0.07, 0.42), 0.015, "boards_b", rr.randf())
			for lx in [-1.0, 1.0]:
				m.cbox(Transform3D(Basis(), Vector3(bx + lx, 0.21, bz)), Vector3(0.08, 0.42, 0.36), 0.01, "beam2", rr.randf())
			WTownKit.fb_box(fb, Vector3(2.4, 0.5, 0.45), Vector3(bx, 0.25, bz))
	var tx := W * 0.5 - 1.4
	m.cbox(Transform3D(Basis(), Vector3(tx, 0.76, 0)), Vector3(0.95, 0.07, 3.6), 0.015, "boards_b", rr.randf())
	for lz in [-1.5, 1.5]:
		m.cbox(Transform3D(Basis(), Vector3(tx, 0.37, lz)), Vector3(0.7, 0.74, 0.1), 0.01, "beam2", rr.randf())
	WTownKit.fb_box(fb, Vector3(0.95, 0.8, 3.6), Vector3(tx, 0.4, 0))
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(tx + sx * 0.75, 0.45, 0)), Vector3(0.36, 0.07, 3.2), 0.015, "boards_b", rr.randf())
		for lz in [-1.3, 1.3]:
			m.cbox(Transform3D(Basis(), Vector3(tx + sx * 0.75, 0.21, lz)), Vector3(0.3, 0.42, 0.08), 0.01, "beam2", rr.randf())
	var hl := OmniLight3D.new()
	hl.light_color = Color(1.0, 0.72, 0.45)
	hl.light_energy = 0.8
	hl.omni_range = 7.0
	hl.position = Vector3(tx - 1.0, 2.5, 0)
	n.add_child(hl)


# ------------------------------------------------------------------ Rimefold

## The ice-iron forge: three walls of black lava stone and turf, its front open to the town between two posts of
## woad-blue timber, a steep turf roof over it. At the back is the forge itself, a hearth of lava blocks with its
## coals glowing and a hood and stack up through the roof, smoke and forge steam. Before it stand the anvil on
## its stump, the bellows, the quench trough with rime-ice floating in it, bars of pale ice-iron stacked by the
## wall, and the smith's tools hung on the side wall.
static func _ice_forge(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var sty: Dictionary = WTownKit.PLAIN[k]
	var T := WTownKit.T
	var H := WTownKit.H
	var W := 7.0
	var D := 5.2
	var xo := W * 0.5 + T * 0.5
	var zo := D * 0.5 + T * 0.5
	var pitch: float = sty.pitch
	slab(w, n, m, fb, -xo - 0.15, xo + 0.15, -zo - 0.15, zo + 0.6, "quoin", rr)
	WTownKit._wall(m, fb, Vector3(xo, 0, -D * 0.5), Vector3.LEFT, Vector3.FORWARD, 2.0 * xo, 0.0, [], 1.3)
	WTownKit._wall(m, fb, Vector3(W * 0.5, 0, D * 0.5 + T * 0.5), Vector3.FORWARD, Vector3.RIGHT, D, zo * pitch, [], 2.1)
	WTownKit._wall(m, fb, Vector3(-W * 0.5, 0, -D * 0.5 + T * 0.5 - T), Vector3.BACK, Vector3.LEFT, D, zo * pitch, [], 3.7)
	# the open front: two posts and the beam over it, the side walls' ends capped
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(sx * (W * 0.5 - 0.05), H * 0.5, D * 0.5 + 0.1)), Vector3(0.3, H, 0.3), 0.03, "boards_a", rr.randf())
		WTownKit.fb_box(fb, Vector3(0.3, H, 0.3), Vector3(sx * (W * 0.5 - 0.05), H * 0.5, D * 0.5 + 0.1))
	m.cbox(Transform3D(Basis(), Vector3(0, H + 0.05, D * 0.5 + 0.1)), Vector3(2.0 * xo, 0.3, 0.3), 0.03, "boards_a", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, H + 0.05, -D * 0.5)), Vector3(2.0 * xo, 0.14, T + 0.06), 0.03, sty.plate, rr.randf())
	var roof_top := WTownKit._roof(m, xo, zo, H, pitch, float(sty.eave), float(sty.verge), sty.under, sty.cap, rr)
	# the forge: a hearth of lava blocks, its coals, the hood and the stack through the roof
	var fz := -D * 0.5 + 0.75
	for i in 3:
		for j in 2:
			m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.03, 0.03)), Vector3(-0.55 + i * 0.55, 0.2 + j * 0.4, fz)), Vector3(0.53, 0.38, 1.0), 0.05, "quoin" if (i + j) % 2 else "quoin2", rr.randf())
	WTownKit.fb_box(fb, Vector3(1.65, 0.8, 1.0), Vector3(0, 0.4, fz))
	var coals := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 0.08, 0.6)
	coals.mesh = bm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(1.0, 0.4, 0.12)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.38, 0.1)
	em.emission_energy_multiplier = 2.5
	coals.material_override = em
	coals.position = Vector3(0, 0.83, fz)
	coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(coals)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.5, 0.22)
	fl.light_energy = 1.6
	fl.omni_range = 6.5
	fl.position = Vector3(0, 1.4, fz + 0.6)
	n.add_child(fl)
	var hood_y := 2.0
	m.cbox(Transform3D(Basis(), Vector3(0, hood_y, fz - 0.05)), Vector3(1.5, 0.5, 0.95), 0.06, "quoin2", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, hood_y + 0.45, fz - 0.15)), Vector3(1.0, 0.4, 0.7), 0.05, "quoin", rr.randf())
	var stack_top := roof_top + 0.9
	var ns := int(ceil((stack_top - hood_y - 0.65) / 0.42))
	for i in ns:
		var y := hood_y + 0.65 + (i + 0.5) * (stack_top - hood_y - 0.65) / ns
		m.col = Color(1, 1, 1).darkened(clampf(float(i - ns + 3) / 3.0, 0.0, 1.0) * 0.5)
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.03, 0.03)), Vector3(0, y, fz - 0.2)), Vector3(0.62, (stack_top - hood_y - 0.65) / ns - 0.012, 0.62), 0.03, "quoin" if i % 2 else "quoin2", rr.randf())
	m.col = Color.WHITE
	if w._town_smokes < 3:
		w._town_smokes += 1
		w._smoke(n.position + Vector3(0, stack_top + 0.25, fz - 0.2).rotated(Vector3.UP, n.rotation.y))
	# the bellows by the hearth, the anvil on its stump, the quench trough with its ice, the bars, the tools
	m.cbox(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(1.35, 0.75, fz)), Vector3(0.6, 0.22, 0.9), 0.05, "boards_b", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(1.35, 0.35, fz)), Vector3(0.12, 0.7, 0.12), 0.02, "beam2", rr.randf())
	m.cbox(Transform3D(Basis(Vector3.BACK, 0.25), Vector3(1.6, 1.15, fz)), Vector3(0.05, 0.8, 0.05), 0.0, "beam2")
	WTownKit.fb_box(fb, Vector3(0.6, 0.9, 0.9), Vector3(1.35, 0.45, fz))
	var ac := Vector3(-0.3, 0, 0.35)
	m.cbox(Transform3D(Basis(Vector3.UP, 0.3), ac + Vector3(0, 0.3, 0)), Vector3(0.5, 0.6, 0.5), 0.06, "beam", rr.randf())
	m.cbox(Transform3D(Basis(Vector3.UP, 0.3), ac + Vector3(0, 0.7, 0)), Vector3(0.62, 0.2, 0.24), 0.03, "iron")
	m.cbox(Transform3D(Basis(Vector3.UP, 0.3), ac + Vector3(0.38, 0.75, 0.11)), Vector3(0.22, 0.1, 0.14), 0.03, "iron")
	WTownKit.fb_box(fb, Vector3(0.65, 0.8, 0.5), ac + Vector3(0, 0.4, 0))
	var tc := Vector3(-2.3, 0, -0.6)
	for e in [[Vector3(0, 0.3, 0.4), Vector3(1.4, 0.6, 0.08)], [Vector3(0, 0.3, -0.4), Vector3(1.4, 0.6, 0.08)], [Vector3(0.68, 0.3, 0), Vector3(0.08, 0.6, 0.8)], [Vector3(-0.68, 0.3, 0), Vector3(0.08, 0.6, 0.8)], [Vector3(0, 0.04, 0), Vector3(1.4, 0.08, 0.8)]]:
		m.cbox(Transform3D(Basis(), tc + (e[0] as Vector3)), e[1], 0.01, "boards_b", rr.randf())
	WTownKit.fb_box(fb, Vector3(1.45, 0.6, 0.85), tc + Vector3(0, 0.3, 0))
	var water := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.3, 0.72)
	water.mesh = qm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.16, 0.24, 0.3)
	wm.roughness = 0.05
	water.material_override = wm
	water.rotation.x = -PI * 0.5
	water.position = tc + Vector3(0, 0.5, 0)
	n.add_child(water)
	m.col = Color(1.3, 1.45, 1.6)
	for i in 4:
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf() * TAU) * Basis(Vector3.RIGHT, rr.randf_range(-0.3, 0.3)), tc + Vector3(rr.randf_range(-0.45, 0.45), 0.52, rr.randf_range(-0.2, 0.2))), Vector3(rr.randf_range(0.12, 0.25), 0.07, rr.randf_range(0.1, 0.2)), 0.03, "quoin", rr.randf())
	# ice-iron, pale and blue, stacked in bars against the side wall
	m.col = Color(0.95, 1.1, 1.3)
	for i in 9:
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.04, 0.04)), Vector3(W * 0.5 - 0.35, 0.05 + (i / 3) * 0.08, 0.5 + (i % 3) * 0.14)), Vector3(0.1, 0.07, 1.2), 0.01, "iron", rr.randf())
	m.col = Color.WHITE
	for i in 5:
		var tx := -1.6 + i * 0.4
		m.cbox(Transform3D(Basis(), Vector3(-W * 0.5 + 0.08, 2.0, tx)), Vector3(0.04, 0.04, 0.3), 0.0, "beam2")
		m.cbox(Transform3D(Basis(Vector3.RIGHT, rr.randf_range(-0.1, 0.1)), Vector3(-W * 0.5 + 0.12, 1.65, tx + 0.12)), Vector3(0.04, 0.6, 0.04), 0.0, "iron")
	m.cbox(Transform3D(Basis(), Vector3(-W * 0.5 + 0.1, 2.05, -0.8)), Vector3(0.05, 0.08, 2.4), 0.01, "beam", rr.randf())


# ------------------------------------------------------------------ the Hanging Town

## The mirror-fire: a crag of red canyon rock with a stair cut up its face to a flat top, where the fire burns
## in an iron basket behind the great bronze mirror on its swinging frame, the tender's turquoise shade cloth
## rolled above it. From the top a rope bridge of planks sags across to a lone pillar of rock with a lookout
## post and a flag. (The town has no canyon wall yet, so its rim is this crag.)
static func _mirror_fire(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var top := 4.6
	var gy := func(x: float, z: float) -> float: return minf(float(w._ground_under(n, Vector3(x, 0, z))), 0.0)
	# the crag: a great block and a few masses about it, boxed as one
	var cc := Vector3(0, 0, -0.8)
	var lo: float = minf(minf(gy.call(-2.2, -2.8), gy.call(2.2, -2.8)), minf(gy.call(-2.2, 1.2), gy.call(2.2, 1.2))) - 0.3
	WTownKit._rock(m, Transform3D(Basis(), cc + Vector3(0, (top + lo) * 0.5 - 0.05, 0)), Vector3(4.6, top - lo + 0.1, 4.2), rr)
	WTownKit.fb_box(fb, Vector3(4.4, top - lo, 4.0), cc + Vector3(0, (top + lo) * 0.5, 0))
	for i in 4:
		var a := PI * 0.6 + i * 1.1
		var rs := Vector3(rr.randf_range(1.4, 2.2), rr.randf_range(1.5, 3.2), rr.randf_range(1.4, 2.0))
		var at := cc + Vector3(sin(a) * 2.4, rs.y * 0.5 + lo, cos(a) * 2.1 - 0.4)
		if at.z > 0.8:
			continue   # (the stair's face kept clear)
		WTownKit._rock(m, Transform3D(Basis(Vector3.UP, rr.randf()), at), rs, rr)
	# the platform: a flat dressed top with a low rendered parapet at the back and sides
	m.cbox(Transform3D(Basis(), cc + Vector3(0, top - 0.1, 0)), Vector3(4.5, 0.22, 4.1), 0.03, "quoin", rr.randf(), "roof")
	for e in [[Vector3(0, 0, -2.0), Vector3(4.5, 0.6, 0.25)], [Vector3(2.2, 0, -0.3), Vector3(0.25, 0.6, 3.4)]]:
		m.cbox(Transform3D(Basis(), cc + (e[0] as Vector3) + Vector3(0, top + 0.3, 0)), e[1], 0.04, "quoin2", rr.randf(), "front")
		WTownKit.fb_box(fb, (e[1] as Vector3) + Vector3(0, 0.5, 0), cc + (e[0] as Vector3) + Vector3(0, top + 0.55, 0))
	# the stair up the front face, each step a block down to the ground, a rope on posts at its edge
	var steps := 16
	var x0 := 2.5
	var x1 := -1.9
	var sz := 1.75
	for i in steps:
		var t := float(i + 1) / steps
		var y := t * top
		var x := lerpf(x0, x1, t)
		var g: float = gy.call(x, sz) - 0.2
		var sw := absf(x1 - x0) / steps + 0.02
		m.cbox(Transform3D(Basis(), Vector3(x, (y + g) * 0.5, sz)), Vector3(sw, y - g, 1.1), 0.02, "quoin" if i % 2 else "quoin2", rr.randf(), "roof")
		WTownKit.fb_box(fb, Vector3(sw, y - g, 1.1), Vector3(x, (y + g) * 0.5, sz))
		if i % 4 == 1:
			m.cbox(Transform3D(Basis(), Vector3(x, y + 0.5, sz + 0.5)), Vector3(0.08, 1.0, 0.08), 0.01, "beam2", rr.randf())
	_beam(m, Vector3(x0, 1.2, sz + 0.5), Vector3(x1, top + 0.95, sz + 0.5), 0.04, "beam2", rr)
	# the landing at the stair's head, onto the platform's front edge
	m.cbox(Transform3D(Basis(), Vector3(x1 - 0.2, top - 0.1, sz - 0.2)), Vector3(1.2, 0.22, 1.5), 0.03, "quoin", rr.randf(), "roof")
	WTownKit.fb_box(fb, Vector3(1.2, 0.3, 1.5), Vector3(x1 - 0.2, top - 0.15, sz - 0.2))
	# the fire in its iron basket, the bronze mirror on its swinging frame before it, the shade rolled above
	var fc := cc + Vector3(0.4, top, -1.1)
	for i in 3:
		var a := i * TAU / 3.0
		_beam(m, fc + Vector3(sin(a) * 0.45, 0, cos(a) * 0.45), fc + Vector3(0, 1.0, 0), 0.05, "iron", rr)
	m.cbox(Transform3D(Basis(), fc + Vector3(0, 1.05, 0)), Vector3(0.55, 0.25, 0.55), 0.06, "iron")
	var fire := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.4
	fire.mesh = sm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(1.0, 0.55, 0.2)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.5, 0.15)
	em.emission_energy_multiplier = 3.0
	fire.material_override = em
	fire.position = fc + Vector3(0, 1.25, 0)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(fire)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.6, 0.3)
	fl.light_energy = 1.5
	fl.omni_range = 9.0
	fl.position = fc + Vector3(0, 1.5, 0)
	n.add_child(fl)
	if w._town_smokes < 3:
		w._town_smokes += 1
		w._smoke(n.position + (fc + Vector3(0, 1.5, 0)).rotated(Vector3.UP, n.rotation.y))
	var mc := cc + Vector3(-0.8, top, 0.3)
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), mc + Vector3(sx * 1.05, 1.1, 0)), Vector3(0.14, 2.2, 0.14), 0.02, "beam", rr.randf())
	m.cbox(Transform3D(Basis(), mc + Vector3(0, 2.25, 0)), Vector3(2.4, 0.16, 0.16), 0.02, "beam", rr.randf())
	WTownKit.fb_box(fb, Vector3(2.3, 2.2, 0.3), mc + Vector3(0, 1.1, 0))
	var tilt := Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI * 0.5 - 0.25)
	var mirror := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.85
	cy.bottom_radius = 0.85
	cy.height = 0.05
	cy.radial_segments = 24
	mirror.mesh = cy
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.85, 0.66, 0.38)
	mm.metallic = 0.7
	mm.roughness = 0.25
	mm.emission_enabled = true
	mm.emission = Color(0.55, 0.42, 0.22)
	mm.emission_energy_multiplier = 0.6   # (polished: it throws the sun back, so it reads bright from afar)
	mirror.material_override = mm
	mirror.transform = Transform3D(tilt, mc + Vector3(0, 1.25, 0))
	n.add_child(mirror)
	m.cbox(Transform3D(tilt, mc + Vector3(0, 1.25, 0) + tilt * Vector3(0, -0.05, 0)), Vector3(1.8, 0.06, 1.8), 0.05, "beam2", rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(Vector3.BACK, PI * 0.5), mc + Vector3(sx * 0.93, 1.25, 0)), Vector3(0.1, 0.2, 0.1), 0.01, "iron")
	m.cbox(Transform3D(Basis(Vector3.BACK, PI * 0.5), mc + Vector3(0, 2.05, 0.1)), Vector3(0.22, 2.0, 0.22), 0.04, "boards_a", rr.randf())
	# the rope bridge from the platform's side to the lookout pillar, its planks sagging, ropes at hand height
	var b0 := cc + Vector3(-2.25, top, -0.6)
	var px := -7.2
	var ptop := 4.2
	var b1 := Vector3(px + 0.95, ptop, b0.z)
	var np := 14
	for i in np:
		var t := (i + 0.5) / np
		var p := b0.lerp(b1, t) + Vector3(0, -sin(t * PI) * 0.45, 0)
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.04, 0.04)), p + Vector3(0, -0.04, 0)), Vector3((b0.x - b1.x) / np - 0.05, 0.06, 1.0), 0.01, "boards_b", rr.randf())
		WTownKit.fb_box(fb, Vector3((b0.x - b1.x) / np + 0.02, 0.12, 1.0), p + Vector3(0, -0.06, 0))
		# side ropes kept at a hand's height above the deck, and walls to keep the walker on it
		for sd in [-0.55, 0.55]:
			WTownKit.fb_box(fb, Vector3((b0.x - b1.x) / np + 0.02, 1.0, 0.06), p + Vector3(0, 0.5, sd))
	for sd in [-0.55, 0.55]:
		var prev := b0 + Vector3(0, 1.0, sd)
		for i in np + 1:
			var t := float(i) / np
			var p := b0.lerp(b1, t) + Vector3(0, -sin(t * PI) * 0.3 + 1.0, sd)
			if i > 0:
				_beam(m, prev, p, 0.035, "beam2", rr)
			prev = p
			if i % 2 == 0:
				var dk := b0.lerp(b1, t) + Vector3(0, -sin(t * PI) * 0.45, sd)
				_beam(m, dk, p, 0.02, "beam2", rr)
		for e in [b0, b1]:
			m.cbox(Transform3D(Basis(), (e as Vector3) + Vector3(0, 0.55, sd)), Vector3(0.12, 1.2, 0.12), 0.02, "beam", rr.randf())
	# the lookout pillar: rock, a flat top, a post with the town's flag
	var pc := Vector3(px, 0, b0.z)
	var plo: float = gy.call(px, b0.z) - 0.3
	WTownKit._rock(m, Transform3D(Basis(Vector3.UP, 0.3), pc + Vector3(0, (ptop + plo) * 0.5 - 0.05, 0)), Vector3(2.1, ptop - plo + 0.1, 2.1), rr)
	WTownKit.fb_box(fb, Vector3(2.0, ptop - plo, 2.0), pc + Vector3(0, (ptop + plo) * 0.5, 0))
	m.cbox(Transform3D(Basis(), pc + Vector3(0, ptop - 0.08, 0)), Vector3(2.0, 0.18, 2.0), 0.03, "quoin", rr.randf(), "roof")
	for e in [[Vector3(-0.95, 0, 0), Vector3(0.2, 0.9, 2.0)], [Vector3(0, 0, -0.95), Vector3(2.0, 0.9, 0.2)], [Vector3(0, 0, 0.95), Vector3(2.0, 0.9, 0.2)]]:
		WTownKit.fb_box(fb, e[1], pc + (e[0] as Vector3) + Vector3(0, ptop + 0.45, 0))
		m.cbox(Transform3D(Basis(), pc + (e[0] as Vector3) + Vector3(0, ptop + 0.25, 0)), Vector3((e[1] as Vector3).x, 0.5, (e[1] as Vector3).z), 0.03, "quoin2", rr.randf(), "front")
	m.cbox(Transform3D(Basis(), pc + Vector3(-0.5, ptop + 1.6, -0.5)), Vector3(0.1, 3.2, 0.1), 0.02, "beam", rr.randf())
	m.cbox(Transform3D(Basis(), pc + Vector3(-0.5, ptop + 2.85, -0.05)), Vector3(0.03, 0.6, 0.9), 0.005, "boards_a", rr.randf())


# ------------------------------------------------------------------ Shadewell

## The cistern: a great round drum of dark stone, its rim two metres up, a stair to it from the town. Inside,
## dark water stands a little below the rim, and a stair goes down the inner face to a ledge where the town
## draws water, with a bucket and rope there. Behind it the mesa rises as a mass of rock, and turquoise striped
## awnings on poles shade the rim. Water stains run down the stone.
static func _cistern(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var N := 20
	var R := 3.4
	var Ri := 2.75
	var rim := 2.0
	var lo := 0.0
	for p in ring_pts(N, R):
		lo = minf(lo, float(w._ground_under(n, p)))
	lo -= 0.3
	# the drum: its outer face, its inner face, the rim's top, all of the wall picture (dark stone)
	m.col = Color(0.5, 0.5, 0.54)   # (the town's mud-brick picture, darkened to the cistern's old dark stone)
	revolve(m, fb, N, [Vector2(R, lo), Vector2(R, 0.8), Vector2(R - 0.02, rim)], "wall", -10.0, rim, 0.65)
	revolve(m, fb, N, [Vector2(Ri, 0.9), Vector2(Ri, rim)], "wall", -10.0, 0.0, 0.1)
	m.col = Color(0.58, 0.57, 0.6)
	var a0 := ring_pts(N, R + 0.08)
	var a1 := ring_pts(N, Ri - 0.08)
	for i in N:
		var p := [(a0[i] as Vector3) + Vector3(0, rim, 0), (a0[i + 1] as Vector3) + Vector3(0, rim, 0), (a1[i + 1] as Vector3) + Vector3(0, rim, 0), (a1[i] as Vector3) + Vector3(0, rim, 0)]
		m.cbox(Transform3D(Basis(Vector3.UP, (i + 0.5) * TAU / N - PI / N + PI / N), ((p[0] as Vector3) + (p[1] as Vector3) + (p[2] as Vector3) + (p[3] as Vector3)) * 0.25 + Vector3(0, 0.06, 0)),
			Vector3(2.0 * (R + Ri) * 0.5 * sin(PI / N) + 0.06, 0.14, R - Ri + 0.16), 0.03, "quoin" if i % 2 else "quoin2", rr.randf())
		# the rim, walked on: a box over each face's width
		var th := i * TAU / N
		var mid := Vector3(sin(th), 0, cos(th)) * (R + Ri) * 0.5
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.0 * R * sin(PI / N) + 0.05, rim - lo, R - Ri + 0.1)
		cs.shape = bs
		cs.position = mid + Vector3(0, (rim + lo) * 0.5, 0)
		cs.rotation.y = th
		fb.add_child(cs)
	m.col = Color.WHITE
	# the water, and a floor under it (a wader stands in it to the knee)
	var water := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = Ri
	cm.bottom_radius = Ri
	cm.height = 0.04
	cm.radial_segments = N
	water.mesh = cm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.06, 0.12, 0.13)
	wm.roughness = 0.04
	wm.metallic = 0.3
	water.material_override = wm
	water.position = Vector3(0, 1.2, 0)
	n.add_child(water)
	var fcs := CollisionShape3D.new()
	var fcy := CylinderShape3D.new()
	fcy.radius = Ri
	fcy.height = 1.0
	fcs.shape = fcy
	fcs.position = Vector3(0, 0.4, 0)
	fb.add_child(fcs)
	# the stair up the front, from the town to the rim
	m.col = Color(0.58, 0.57, 0.6)
	var steps := 7
	for i in steps:
		var y := (i + 1) * rim / steps
		var z := R + 0.25 + (steps - 1 - i) * 0.32
		var g := minf(float(w._ground_under(n, Vector3(0, 0, z))), 0.0) - 0.2
		m.cbox(Transform3D(Basis(), Vector3(0, (y + g) * 0.5, z)), Vector3(1.4, y - g, 0.34), 0.02, "quoin" if i % 2 else "quoin2", rr.randf())
		WTownKit.fb_box(fb, Vector3(1.4, y - g, 0.34), Vector3(0, (y + g) * 0.5, z))
	# the inner stair down to the drawing ledge, at the back
	for i in 4:
		var y := rim - (i + 1) * 0.17
		var x := -0.9 + i * 0.45
		m.cbox(Transform3D(Basis(), Vector3(x, (y + 0.9) * 0.5, -Ri + 0.4)), Vector3(0.46, y - 0.9, 0.8), 0.02, "quoin2", rr.randf())
		WTownKit.fb_box(fb, Vector3(0.46, y - 0.9, 0.8), Vector3(x, (y + 0.9) * 0.5, -Ri + 0.4))
	m.cbox(Transform3D(Basis(), Vector3(1.25, 0.9 + 0.15, -Ri + 0.45)), Vector3(1.1, 0.3, 0.9), 0.03, "quoin", rr.randf())
	WTownKit.fb_box(fb, Vector3(1.1, 0.3, 0.9), Vector3(1.25, 1.05, -Ri + 0.45))
	m.col = Color.WHITE
	barrel(m, fb, Vector3(1.5, 1.2, -Ri + 0.4), Color(0.8, 0.75, 0.68), rr)
	m.cbox(Transform3D(Basis(), Vector3(1.0, 1.3, -Ri + 0.55)), Vector3(0.3, 0.3, 0.3), 0.04, "beam2", rr.randf())
	# water stains down the outside from the rim
	m.col = Color(0.55, 0.6, 0.62)
	for i in 8:
		var th := rr.randf() * TAU
		var ln := rr.randf_range(0.6, 1.5)
		m.cbox(Transform3D(Basis(Vector3.UP, th), Vector3(sin(th), 0, cos(th)) * (R + 0.01) + Vector3(0, rim - ln * 0.5, 0)), Vector3(rr.randf_range(0.15, 0.4), ln, 0.01), 0.0, "quoin2", rr.randf(), "wall")
	m.col = Color.WHITE
	# the mesa behind: a mass of dark rock rising over the back of the drum
	for i in 3:
		var a := PI + (i - 1) * 0.55
		var rs := Vector3(rr.randf_range(3.0, 4.2), rr.randf_range(4.5, 6.5), rr.randf_range(2.2, 3.0))
		var at := Vector3(sin(a), 0, cos(a)) * (R + 1.6) + Vector3(0, rs.y * 0.5 + lo, 0)
		m.col = Color(0.42, 0.4, 0.42)
		WTownKit._rock(m, Transform3D(Basis(Vector3.UP, a), at), rs, rr, "wall")
		m.col = Color.WHITE
		WTownKit.fb_box(fb, rs * 0.85, at)
	# awnings on poles over the rim's front half, turquoise and striped
	for i in 3:
		var a := -0.9 + i * 0.9
		var c := Vector3(sin(a), 0, cos(a)) * (R + 0.35)
		var cb := Vector3(sin(a), 0, cos(a)) * (R - 0.4)
		var bs := Basis(Vector3.UP, a)
		for sx in [-1.0, 1.0]:
			var pc: Vector3 = c + bs * Vector3(sx * 1.2, 0, 0)
			var g := minf(float(w._ground_under(n, pc)), 0.0) - 0.15
			m.cbox(Transform3D(Basis(), pc + Vector3(0, (g + rim + 2.1) * 0.5, 0)), Vector3(0.08, rim + 2.1 - g, 0.08), 0.01, "beam2", rr.randf())
			WTownKit.fb_box(fb, Vector3(0.1, rim + 2.1 - g, 0.1), pc + Vector3(0, (g + rim + 2.1) * 0.5, 0))
		var hi := rim + 2.6
		var lo2 := rim + 2.1
		var mid: Vector3 = (c + cb) * 0.5
		var ln := Vector2((c - cb).length() + 0.6, hi - lo2).length()
		m.cbox(Transform3D(bs * Basis(Vector3.RIGHT, -atan2(hi - lo2, (c - cb).length() + 0.6)), mid + Vector3(0, (hi + lo2) * 0.5, 0)), Vector3(2.6, 0.02, ln), 0.005, "cloth", rr.randf())
		m.cbox(Transform3D(bs, c + bs * Vector3(0, 0, 0.3) + Vector3(0, lo2 - 0.1, 0)), Vector3(2.6, 0.22, 0.015), 0.004, "cloth", rr.randf())


# ------------------------------------------------------------------ Stillwater

## A boat's hull along x, its keel at c, L long and B across at the beam, `depth` from keel to gunwale, the
## gunwale sweeping up `sheer` at the ends. Planked in the wall picture (its waterline and weed low down),
## both faces; a painted stem post at each end with a lamp on the fore one.
static func hull(n: Node3D, m: WTownKit.Mesher, c: Vector3, L: float, B: float, depth: float, sheer: float, rr: RandomNumberGenerator) -> void:
	var S := 12
	var secs: Array = []
	for i in S + 1:
		var t := -1.0 + 2.0 * i / S
		var hb := B * 0.5 * (1.0 - pow(absf(t), 2.4))
		var gun := depth + sheer * pow(absf(t), 2.5)
		var x := t * L * 0.5
		secs.append([Vector3(x, gun, -hb), Vector3(x, depth * 0.38, -hb * 0.72), Vector3(x, 0.0, 0.0), Vector3(x, depth * 0.38, hb * 0.72), Vector3(x, gun, hb)])
	var vh := m.vh
	for i in S:
		var a: Array = secs[i]
		var b: Array = secs[i + 1]
		for j in 4:
			var p := [c + (a[j] as Vector3), c + (b[j] as Vector3), c + (b[j + 1] as Vector3), c + (a[j + 1] as Vector3)]
			var uv := [Vector2((a[j] as Vector3).x / 4.0, 1.0 - (a[j] as Vector3).y / vh), Vector2((b[j] as Vector3).x / 4.0, 1.0 - (b[j] as Vector3).y / vh),
				Vector2((b[j + 1] as Vector3).x / 4.0, 1.0 - (b[j + 1] as Vector3).y / vh), Vector2((a[j + 1] as Vector3).x / 4.0, 1.0 - (a[j + 1] as Vector3).y / vh)]
			var mid: Vector3 = ((a[j] as Vector3) + (a[j + 1] as Vector3)) * 0.5
			var out := Vector3(0, mid.y - depth * 0.6, mid.z).normalized()
			m.quad("wall", p, uv, out)
			m.quad("wall", p, uv, -out)
	for sx in [-1.0, 1.0]:
		var e := c + Vector3(sx * L * 0.5, 0, 0)
		m.cbox(Transform3D(Basis(Vector3.BACK, -sx * 0.25), e + Vector3(sx * 0.15, (depth + sheer) * 0.55, 0)), Vector3(0.14, depth + sheer + 0.5, 0.18), 0.03, "boards_a", rr.randf())
		m.cbox(Transform3D(Basis(Vector3.BACK, -sx * 0.9), e + Vector3(sx * 0.45, depth + sheer + 0.35, 0)), Vector3(0.12, 0.45, 0.16), 0.03, "boards_a", rr.randf())
	lantern(n, m, c + Vector3(L * 0.5 + 0.55, depth + sheer + 0.75, 0))
	# the gunwale rail
	for i in S:
		var a: Array = secs[i]
		var b: Array = secs[i + 1]
		for j in [0, 4]:
			_beam(m, c + (a[j] as Vector3) + Vector3(0, 0.03, 0), c + (b[j] as Vector3) + Vector3(0, 0.03, 0), 0.08, "beam", rr)


## A boat's deck laid inside the hull (see hull()): planks across from side to side, each section as wide as
## the hull is there at `y` over the keel, scaled in by `inset`, from bow to stern.
static func hull_deck(m: WTownKit.Mesher, c: Vector3, L: float, B: float, y: float, inset: float, rr: RandomNumberGenerator) -> void:
	var S := 16
	for i in S:
		var t0 := -1.0 + 2.0 * i / S
		var t1 := -1.0 + 2.0 * (i + 1) / S
		var h0 := B * 0.5 * (1.0 - pow(absf(t0), 2.4)) * inset
		var h1 := B * 0.5 * (1.0 - pow(absf(t1), 2.4)) * inset
		var x0 := t0 * L * 0.5
		var x1 := t1 * L * 0.5
		var p := [c + Vector3(x0, y, h0), c + Vector3(x1, y, h1), c + Vector3(x1, y, -h1), c + Vector3(x0, y, -h0)]
		var ub: Array = WTownKit.TRIM["boards_b"]
		var v0: float = float(ub[0]) / WTownKit.TRIM_PX
		var v1: float = float(ub[0] + ub[1] - 1) / WTownKit.TRIM_PX
		m.quad("trim", p, [Vector2(x0 / 2.0, v0), Vector2(x1 / 2.0, v0), Vector2(x1 / 2.0, v1), Vector2(x0 / 2.0, v1)], Vector3.UP)


## The lashed boats: a deck of planks on stilts a man's height over the ground, a ramp up to it from the town,
## lamp posts at its corners. On it two riverboats are lashed side by side: the near one a home, a cabin of
## planks on its deck under an upturned hull of its own, a door onto the walk and a bunk, table and lamp within;
## the far one a working boat with its nets, creels and barrels. A lamp burns on every prow.
static func _lashed_boats(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var sty: Dictionary = WTownKit.PLAIN[k]
	var dy := 1.5
	var x0 := -5.2
	var x1 := 5.2
	var z0 := -3.8
	var z1 := 3.6
	# the stilts, braced, and the deck on them
	var xs := [-5.0, -2.5, 0.0, 2.5, 5.0]
	var zs := [-3.6, -1.2, 1.2, 3.4]
	for px in xs:
		for pz in zs:
			var g := minf(float(w._ground_under(n, Vector3(px, 0, pz))), 0.0) - 0.3
			m.cbox(Transform3D(Basis(), Vector3(px, (dy + g) * 0.5, pz)), Vector3(0.22, dy - g, 0.22), 0.03, "beam", rr.randf())
			WTownKit.fb_box(fb, Vector3(0.24, dy - g, 0.24), Vector3(px, (dy + g) * 0.5, pz))
	for pz in zs:
		_beam(m, Vector3(x0 + 0.2, 0.3, pz), Vector3(x1 - 0.2, dy - 0.3, pz), 0.1, "beam2", rr)
		m.cbox(Transform3D(Basis(), Vector3(0, dy - 0.2, pz)), Vector3(x1 - x0, 0.2, 0.2), 0.03, "beam", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(0, dy - 0.05, (z0 + z1) * 0.5)), Vector3(x1 - x0, 0.1, z1 - z0), 0.02, "boards_b", rr.randf())
	WTownKit.fb_box(fb, Vector3(x1 - x0, 0.2, z1 - z0), Vector3(0, dy - 0.1, (z0 + z1) * 0.5))
	# a rail along the open edges (the front's walk and the ends), a gap at the ramp
	for e in [[Vector3(x0, 0, z1), Vector3(-4.3, 0, z1)], [Vector3(-2.9, 0, z1), Vector3(x1, 0, z1)], [Vector3(x0, 0, z0), Vector3(x0, 0, z1)], [Vector3(x1, 0, z0), Vector3(x1, 0, z1)]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		_beam(m, a + Vector3(0, dy + 0.95, 0), b + Vector3(0, dy + 0.95, 0), 0.07, "beam", rr)
		var L := a.distance_to(b)
		var np := maxi(1, int(L / 1.3))
		for i in np + 1:
			var p := a.lerp(b, float(i) / np)
			m.cbox(Transform3D(Basis(), p + Vector3(0, dy + 0.48, 0)), Vector3(0.08, 0.96, 0.08), 0.01, "beam2", rr.randf())
		var c := (a + b) * 0.5
		WTownKit.fb_box(fb, (b - a).abs() + Vector3(0.1, 1.0, 0.1), c + Vector3(0, dy + 0.5, 0))
	# the ramp up from the town
	var rl := 3.4
	var rz := z1 + rl * 0.5
	var g0 := minf(float(w._ground_under(n, Vector3(-3.6, 0, z1 + rl))), 0.0)
	var tilt := atan2(dy - g0, rl)
	var rlen := Vector2(rl, dy - g0).length()
	m.cbox(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(-3.6, (dy + g0) * 0.5 - 0.06, rz)), Vector3(1.3, 0.08, rlen), 0.01, "boards_b", rr.randf())
	tilted_box(fb, Vector3(1.3, 0.2, rlen), Vector3(-3.6, (dy + g0) * 0.5 - 0.12, rz), tilt)
	for i in 6:
		var t := (i + 0.5) / 6.0
		m.cbox(Transform3D(Basis(), Vector3(-3.6, lerpf(dy, g0, t) + 0.0, z1 + t * rl)), Vector3(1.3, 0.04, 0.06), 0.0, "beam2")
	# lamp posts at the deck's front corners and at the ramp's foot
	for lp in [Vector3(x0 + 0.15, dy, z1 - 0.15), Vector3(x1 - 0.15, dy, z1 - 0.15), Vector3(-4.4, g0, z1 + rl + 0.2), Vector3(-2.8, g0, z1 + rl + 0.2)]:
		var base: Vector3 = lp
		m.cbox(Transform3D(Basis(), base + Vector3(0, 1.3, 0)), Vector3(0.12, 2.6, 0.12), 0.02, "beam", rr.randf())
		m.cbox(Transform3D(Basis(), base + Vector3(0.25, 2.55, 0)), Vector3(0.55, 0.07, 0.07), 0.01, "beam", rr.randf())
		lantern(n, m, base + Vector3(0.45, 2.3, 0), lp.y > 0.5)
		WTownKit.fb_box(fb, Vector3(0.14, 2.6, 0.14), base + Vector3(0, 1.3, 0))
	# the home boat, near the walk
	var hz := 0.7
	var bd := 1.1
	var keel := dy + 0.02
	hull(n, m, Vector3(0, keel, hz), 9.0, 2.9, bd, 0.6, rr)
	var deck := keel + bd - 0.18
	hull_deck(m, Vector3(0, keel, hz), 9.0, 2.9, deck - keel, 0.93, rr)
	WTownKit.fb_box(fb, Vector3(6.4, deck - dy, 2.2), Vector3(0, (deck + dy) * 0.5, hz))
	# a step up from the walk onto it
	m.cbox(Transform3D(Basis(), Vector3(1.6, (deck + dy) * 0.5 - 0.15, hz + 1.85)), Vector3(1.2, deck - dy - 0.3, 0.45), 0.02, "boards_b", rr.randf())
	WTownKit.fb_box(fb, Vector3(1.2, deck - dy - 0.3, 0.45), Vector3(1.6, (deck + dy) * 0.5 - 0.15, hz + 1.85))
	# its cabin: plank walls, a door toward the walk, a window aft, a hull roof
	var cx0 := -2.0
	var cx1 := 1.5
	var cw := 0.95
	var ch := 2.15
	var T := WTownKit.T
	var LW := cx1 - cx0
	WTownKit._wall(m, fb, Vector3(cx0, deck, hz + cw), Vector3.RIGHT, Vector3.BACK, LW, 0.0, [[LW - 1.35, 0.0, 0.85, 1.95, "door"]], 0.0, "wall", ch, -0.02, -0.02)
	WTownKit._wall(m, fb, Vector3(cx1, deck, hz - cw), Vector3.LEFT, Vector3.FORWARD, LW, 0.0, [[1.0, 0.95, 0.6, 0.6, "window"]], 1.3, "wall", ch, -0.02, -0.02)
	WTownKit._wall(m, fb, Vector3(cx1 - T * 0.5, deck, hz + cw - T * 0.5), Vector3.FORWARD, Vector3.RIGHT, 2.0 * cw - T, 0.0, [], 2.1, "wall", ch, -0.02, -0.02)
	WTownKit._wall(m, fb, Vector3(cx0 + T * 0.5, deck, hz - cw + T * 0.5), Vector3.BACK, Vector3.LEFT, 2.0 * cw - T, 0.0, [[0.4, 0.9, 0.5, 0.5, "window"]], 3.7, "wall", ch, -0.02, -0.02)
	var dc := Vector3(cx0 + LW - 0.925, deck, hz + cw)
	m.cbox(Transform3D(Basis(), dc + Vector3(0, 2.02, 0)), Vector3(1.2, 0.16, T + 0.06), 0.02, sty.door_lintel, rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), dc + Vector3(sx * 0.475, 0.975, 0)), Vector3(0.1, 1.95, T + 0.04), 0.02, "beam", rr.randf())
	m.leaf(Transform3D(Basis(), dc + Vector3(-0.42, 0, -T * 0.5 - 0.03)), Vector3(0.8, 1.9, 0.05), rr.randf() * 0.3, false, PI * 0.5 - 0.2)
	# the cabin's roof: an upturned hull of its own, and its gables closed in planks
	var rtop := deck + ch + 0.9
	gable(m, Vector3((cx0 + cx1) * 0.5, 0, hz), LW * 0.5 + 0.35, cw + 0.35, deck + ch - 0.1, rtop, "beam", rr)
	for sx in [cx0 - 0.01, cx1 + 0.01]:
		var x: float = sx
		var face := Vector3(-1, 0, 0) if x < 0.0 else Vector3(1, 0, 0)
		var a := Vector3(x, deck + ch, hz - cw)
		var b := Vector3(x, deck + ch, hz + cw)
		var t := Vector3(x, rtop - 0.12, hz)
		var uvf := func(p: Vector3) -> Vector2: return Vector2(p.z / 4.0, 1.0 - (p.y - deck) / m.vh)
		m.tri("wall", a, b, t, uvf.call(a), uvf.call(b), uvf.call(t), face)
		m.tri("wall", a, b, t, uvf.call(a), uvf.call(b), uvf.call(t), -face)
	# within: a bunk, a table, a lamp
	w._furnish(n, "bed", Vector3(cx0 + 1.2, deck, hz - 0.05), PI * 0.5)
	m.cbox(Transform3D(Basis(), Vector3(cx1 - 0.55, deck + 0.72, hz - 0.45)), Vector3(0.7, 0.05, 0.6), 0.01, "boards_b", rr.randf())
	m.cbox(Transform3D(Basis(), Vector3(cx1 - 0.55, deck + 0.36, hz - 0.45)), Vector3(0.08, 0.72, 0.08), 0.01, "beam2", rr.randf())
	WTownKit.fb_box(fb, Vector3(0.7, 0.75, 0.6), Vector3(cx1 - 0.55, deck + 0.37, hz - 0.45))
	lantern(n, m, Vector3(cx1 - 0.4, deck + 1.9, hz - 0.6))
	# the working boat, lashed on the far side: nets, creels, barrels, oars
	var wz := -2.4
	hull(n, m, Vector3(0.4, keel, wz), 7.4, 2.2, 0.9, 0.55, rr)
	hull_deck(m, Vector3(0.4, keel, wz), 7.4, 2.2, 0.7, 0.88, rr)
	WTownKit.fb_box(fb, Vector3(5.6, 0.8, 2.0), Vector3(0.4, keel + 0.35, wz))
	for i in 3:
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()), Vector3(-1.4 + i * 0.9, keel + 0.92, wz + rr.randf_range(-0.4, 0.4))), Vector3(0.45, 0.4, 0.45), 0.08, "boards_b", rr.randf())
	barrel(m, fb, Vector3(1.7, keel + 0.73, wz + 0.35), Color(0.7, 0.66, 0.6), rr)
	m.col = Color(0.75, 0.8, 0.7)
	for i in 5:
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()) * Basis(Vector3.RIGHT, rr.randf_range(-0.2, 0.2)), Vector3(2.6 + rr.randf_range(-0.3, 0.3), keel + 0.76 + i * 0.04, wz + rr.randf_range(-0.4, 0.4))), Vector3(1.1, 0.05, 0.9), 0.04, "beam2", rr.randf())
	m.col = Color.WHITE
	for sz in [-0.5, 0.5]:
		_beam(m, Vector3(-2.0, keel + 0.95, wz + sz), Vector3(2.6, keel + 0.9, wz + sz * 0.8), 0.05, "beam2", rr)
	# the lashings: ropes between the two gunwales, and to the stilts
	for lx in [-2.5, 0.0, 2.5]:
		_beam(m, Vector3(lx, keel + bd + 0.05, hz - 1.3), Vector3(lx + 0.3, keel + 0.95, wz + 1.0), 0.035, "beam2", rr)
		_beam(m, Vector3(lx, keel + 0.95, wz - 1.0), Vector3(lx, dy - 0.15, z0 + 0.15), 0.03, "beam2", rr)


# ------------------------------------------------------------------ Hornring

## A bell hung at `at` (its crown): iron, flaring to its lip, a clapper below.
static func bell(m: WTownKit.Mesher, at: Vector3, sz: float, rr: RandomNumberGenerator) -> void:
	m.cbox(Transform3D(Basis(), at + Vector3(0, -0.12, 0) * sz), Vector3(0.22, 0.24, 0.22) * sz, 0.05 * sz, "iron", rr.randf())
	m.cbox(Transform3D(Basis(Vector3.UP, PI * 0.25), at + Vector3(0, -0.32, 0) * sz), Vector3(0.3, 0.2, 0.3) * sz, 0.05 * sz, "iron", rr.randf())
	m.cbox(Transform3D(Basis(), at + Vector3(0, -0.46, 0) * sz), Vector3(0.4, 0.08, 0.4) * sz, 0.03 * sz, "iron", rr.randf())
	m.cbox(Transform3D(Basis(), at + Vector3(0, -0.55, 0) * sz), Vector3(0.06, 0.14, 0.06) * sz, 0.02 * sz, "beam4", rr.randf())


## The great tent: the herd-mother's tent, twice a home's size, where Yeva trades horn and keeps the Horn Bowl's
## oil. Felt over a lattice as every tent of the town, under a higher crown. Inside, the hearth stove under the
## crown, horn racked on the walls, the oil in jars and barrels at the back, rugs and low benches round the
## fire. Outside, a ring of stakes with felt pennants round it, open to the town at the front, and a bell frame
## before the door with three bells, the bell posts' sound in little.
static func _great_tent(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var W := 9.0
	var D := 8.0
	WTownKit.felt_house(w, k, n, fb, W, D, 0.0, rr)
	WTownKit.count[k] = int(WTownKit.count.get(k, 1)) - 1   # (the great tent is no home: the town's count is of its homes and inn)
	var a := W * 0.5
	var b := D * 0.5
	# within: the hearth, rugs and benches round it
	w._furnish(n, "stove", Vector3(0, 0, -0.2), 0.0)
	w._furnish(n, "rug", Vector3(0, 0.02, 1.3), 0.0)
	w._furnish(n, "rug", Vector3(-1.6, 0.02, -0.4), PI * 0.5)
	w._furnish(n, "rug", Vector3(1.6, 0.02, -0.4), PI * 0.5)
	for sx in [-1.0, 1.0]:
		var x: float = sx * 2.4
		m.cbox(Transform3D(Basis(Vector3.UP, sx * 0.2), Vector3(x, 0.38, 0.4)), Vector3(0.45, 0.06, 2.0), 0.01, "boards_b", rr.randf())
		for z in [-0.4, 1.2]:
			m.cbox(Transform3D(Basis(Vector3.UP, sx * 0.2), Vector3(x + sx * (z - 0.4) * -0.2, 0.18, z)), Vector3(0.4, 0.36, 0.08), 0.01, "beam2", rr.randf())
		WTownKit.fb_box(fb, Vector3(0.5, 0.42, 2.0), Vector3(x, 0.21, 0.4))
	# the oil at the back: barrels and jars, a trade table with horn on it
	for i in 3:
		barrel(m, fb, Vector3(-1.4 + i * 0.75, 0, -b + 0.85), Color(0.75, 0.68, 0.6), rr)
	for i in 5:
		var jx := 1.2 + i * 0.36
		var jz := -b + 1.1 + (i % 2) * 0.3
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()), Vector3(jx, 0.25, jz)), Vector3(0.28, 0.5, 0.28), 0.1, "quoin", rr.randf())
		m.cbox(Transform3D(Basis(), Vector3(jx, 0.53, jz)), Vector3(0.12, 0.08, 0.12), 0.03, "quoin2", rr.randf())
	w._furnish(n, "table", Vector3(-a + 1.6, 0, -0.6), PI * 0.5)
	m.col = Color(0.95, 0.9, 0.78)
	for i in 4:
		var hz := -1.2 + i * 0.35
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.4, 0.4)) * Basis(Vector3.BACK, 0.35), Vector3(-a + 1.6, 0.82, hz)), Vector3(0.5, 0.06, 0.06), 0.02, "quoin2", rr.randf())
	# horn racked on the walls: a rail and pairs of horns curving up from it
	for t in [PI * 0.72, PI * 0.28, PI * 1.25, PI * 1.75]:
		var th: float = t
		var p := WTownKit._felt_at(W, D, th) * 0.93
		var yaw := atan2(-p.x, -p.z)
		var bs := Basis(Vector3.UP, yaw)
		m.col = Color.WHITE
		m.cbox(Transform3D(bs, p + Vector3(0, 1.75, 0)), Vector3(1.4, 0.08, 0.08), 0.02, "beam", rr.randf())
		m.col = Color(0.95, 0.9, 0.78)
		for j in 3:
			var hp := p + bs * Vector3(-0.45 + j * 0.45, 1.9, 0.05)
			for sx in [-1.0, 1.0]:
				m.cbox(Transform3D(bs * Basis(Vector3.BACK, -sx * 0.5), hp + bs * Vector3(sx * 0.1, 0.0, 0)), Vector3(0.05, 0.3, 0.05), 0.02, "quoin2", rr.randf())
				m.cbox(Transform3D(bs * Basis(Vector3.BACK, sx * 0.3), hp + bs * Vector3(sx * 0.2, 0.22, 0)), Vector3(0.04, 0.2, 0.04), 0.015, "quoin2", rr.randf())
	m.col = Color.WHITE
	# the ring of stakes, a felt pennant on every third, open at the front to the town
	var R := 6.4
	var S := 30
	for i in S:
		var th := TAU * (i + 0.5) / S
		if absf(wrapf(th - PI * 0.5, -PI, PI)) < 0.42:
			continue
		var p := Vector3(cos(th) * R, 0, sin(th) * R)
		var g := minf(float(w._ground_under(n, p)), 0.0) - 0.2
		var hh := 1.5 + rr.randf_range(-0.15, 0.2)
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()) * Basis(Vector3.RIGHT, rr.randf_range(-0.06, 0.06)), p + Vector3(0, (g + hh) * 0.5, 0)), Vector3(0.12, hh - g, 0.12), 0.03, "beam2", rr.randf())
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()), p + Vector3(0, hh + 0.05, 0)), Vector3(0.08, 0.12, 0.08), 0.03, "beam2", rr.randf())
		WTownKit.fb_box(fb, Vector3(0.14, hh - g, 0.14), p + Vector3(0, (g + hh) * 0.5, 0))
		if i % 3 == 0:
			var tg := Vector3(-sin(th), 0, cos(th))
			m.cbox(Transform3D(Basis(Vector3.UP, atan2(tg.x, tg.z) + PI * 0.5) * Basis(Vector3.BACK, 0.1), p + tg * 0.3 + Vector3(0, hh - 0.25, 0)), Vector3(0.55, 0.32, 0.015), 0.004, "cloth", rr.randf())
	# the bell frame before the door, off to one side of the way in: two posts, a beam, three bells
	var fx := 2.6
	var fz := b + 1.6
	for sx in [-1.0, 1.0]:
		var pc := Vector3(fx + sx * 1.1, 0, fz)
		var g := minf(float(w._ground_under(n, pc)), 0.0) - 0.25
		m.cbox(Transform3D(Basis(), pc + Vector3(0, (g + 2.6) * 0.5, 0)), Vector3(0.18, 2.6 - g, 0.18), 0.03, "beam", rr.randf())
		WTownKit.fb_box(fb, Vector3(0.2, 2.6 - g, 0.2), pc + Vector3(0, (g + 2.6) * 0.5, 0))
		_beam(m, pc + Vector3(0, 1.6, 0), pc + Vector3(-sx * 0.6, 2.45, 0), 0.08, "beam2", rr)
	m.cbox(Transform3D(Basis(), Vector3(fx, 2.6, fz)), Vector3(2.8, 0.18, 0.18), 0.03, "beam", rr.randf())
	for j in 3:
		var bx := fx - 0.6 + j * 0.6
		m.cbox(Transform3D(Basis(), Vector3(bx, 2.47, fz)), Vector3(0.03, 0.1, 0.03), 0.0, "iron")
		bell(m, Vector3(bx, 2.42, fz), 1.1 - j * 0.15, rr)
	m.cbox(Transform3D(Basis(Vector3.BACK, 0.2), Vector3(fx + 1.0, 1.2, fz + 0.15)), Vector3(0.05, 1.4, 0.05), 0.01, "beam2", rr.randf())


# ------------------------------------------------------------------ Lens Camp

static var _glass_m: StandardMaterial3D

## A pane of old lens glass: pale, faintly violet, half clear.
static func glass(n: Node3D, xf: Transform3D, size: Vector3) -> void:
	if _glass_m == null:
		_glass_m = StandardMaterial3D.new()
		_glass_m.albedo_color = Color(0.78, 0.8, 0.9, 0.32)
		_glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass_m.roughness = 0.08
		_glass_m.metallic = 0.2
		_glass_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	g.mesh = bm
	g.material_override = _glass_m
	g.transform = xf
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(g)


## The glass tower and the lens workshop: one of the dead towers of the old city, a square frame of grey metal
## four storeys up and broken off above, most of its panes still in. The camp has made its ground storey the
## lens store: a doorway knocked through the front, shelves of sorted lenses round the walls, a sorting table
## with a lamp. Before it a canvas lean-to on salvaged poles shades the grinding wheel, its treadle and trough,
## a bench of half-ground blanks, and crates of glass picked from the towers.
static func _glass_tower(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var cz := -2.6
	var hw := 2.2
	var fl := 2.6
	var floors := 4
	var lo := 0.0
	for c in [Vector3(-hw, 0, cz - hw), Vector3(hw, 0, cz - hw), Vector3(-hw, 0, cz + hw), Vector3(hw, 0, cz + hw)]:
		lo = minf(lo, float(w._ground_under(n, c)))
	lo -= 0.3
	slab(w, n, m, fb, -hw - 0.3, hw + 0.3, cz - hw - 0.3, cz + hw + 0.3, "quoin", rr)
	# the corner columns, broken off at different heights
	var tops := [fl * floors + 1.4, fl * floors - 0.6, fl * floors + 0.3, fl * (floors - 1) + 0.8]
	var ci := 0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := Vector3(sx * hw, 0, cz + sz * hw)
			var tp: float = tops[ci]
			ci += 1
			m.cbox(Transform3D(Basis(), c + Vector3(0, (tp + lo) * 0.5, 0)), Vector3(0.3, tp - lo, 0.3), 0.04, "beam4", rr.randf())
			WTownKit.fb_box(fb, Vector3(0.3, tp - lo, 0.3), c + Vector3(0, (tp + lo) * 0.5, 0))
			m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()) * Basis(Vector3.RIGHT, 0.4), c + Vector3(0, tp + 0.15, 0)), Vector3(0.18, 0.4, 0.18), 0.03, "beam4", rr.randf())
	# each face: floor bands, a mullion in the middle, panes in the bays (some gone, the upper ones broken)
	var faces := [[Vector3(0, 0, cz + hw), Vector3.RIGHT], [Vector3(0, 0, cz - hw), Vector3.LEFT], [Vector3(hw, 0, cz), Vector3.FORWARD], [Vector3(-hw, 0, cz), Vector3.BACK]]
	for fi in faces.size():
		var fc: Vector3 = faces[fi][0]
		var al: Vector3 = faces[fi][1]
		var bs := Basis(Vector3.UP, atan2(al.x, al.z) - PI * 0.5)
		var top := fl * floors - (0.0 if fi < 2 else fl * 0.6)
		for f in floors + 1:
			var y := f * fl
			if y > top + 0.1:
				break
			m.cbox(Transform3D(bs, fc + Vector3(0, y, 0)), Vector3(2.0 * hw, 0.22, 0.26), 0.03, "beam4", rr.randf())
		m.cbox(Transform3D(bs, fc + Vector3(0, (top + 0.0) * 0.5 + fl * 0.5 if fi == 0 else top * 0.5, 0)), Vector3(0.14, top - fl if fi == 0 else top, 0.2), 0.02, "beam4", rr.randf())
		for f in floors:
			var y0 := f * fl + 0.11
			var y1 := minf((f + 1) * fl - 0.11, top)
			if y1 <= y0 + 0.3:
				continue
			for side in [-1.0, 1.0]:
				var sd: float = side
				if fi == 0 and f == 0:
					continue                     # the doorway knocked through
				var gone := rr.randf() < (0.12 if f == 0 else 0.25 + 0.1 * f)
				if gone:
					continue
				var hh := y1 - y0
				if f == floors - 1 and rr.randf() < 0.6:
					hh *= rr.randf_range(0.35, 0.8)  # broken across
				glass(n, Transform3D(bs, fc + bs * Vector3(sd * hw * 0.5, 0, 0) + Vector3(0, y0 + hh * 0.5, 0)), Vector3(hw - 0.2, hh, 0.04))
		if not (fi == 0):
			WTownKit.fb_box(fb, (bs * Vector3(2.0 * hw, 0, 0)).abs() + (bs * Vector3(0, 0, 0.2)).abs() + Vector3(0, fl, 0), fc + Vector3(0, fl * 0.5, 0))
	# the doorway's sides at the front, to the ground floor's head
	for sx in [-1.0, 1.0]:
		WTownKit.fb_box(fb, Vector3(hw - 0.75, fl, 0.2), Vector3(sx * (hw + 0.75) * 0.5, fl * 0.5, cz + hw))
		glass(n, Transform3D(Basis(), Vector3(sx * (hw + 0.75) * 0.5, fl * 0.5, cz + hw)), Vector3(hw - 0.85, fl - 0.25, 0.04))
	m.cbox(Transform3D(Basis(), Vector3(0, 2.2, cz + hw)), Vector3(1.5, 0.14, 0.24), 0.02, "beam", rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), Vector3(sx * 0.72, 1.1, cz + hw)), Vector3(0.12, 2.2, 0.24), 0.02, "beam", rr.randf())
	# floors: the first storey's floor as a ceiling over the store, the rest fallen in
	m.cbox(Transform3D(Basis(), Vector3(0, fl - 0.04, cz)), Vector3(2.0 * hw, 0.1, 2.0 * hw), 0.01, "boards_b", rr.randf())
	m.cbox(Transform3D(Basis(Vector3.BACK, 0.2), Vector3(0.6, fl * 2.0 - 0.1, cz - 0.6)), Vector3(hw * 1.2, 0.1, hw * 1.4), 0.01, "boards_b", rr.randf())
	# the store within: shelves of lenses round the walls, a sorting table with a lamp
	var lenses: Array = []
	for side in [[Vector3(-hw + 0.4, 0, cz), PI * 0.5], [Vector3(hw - 0.4, 0, cz), -PI * 0.5], [Vector3(0, 0, cz - hw + 0.4), 0.0]]:
		var sp: Vector3 = side[0]
		var yaw: float = side[1]
		var bs := Basis(Vector3.UP, yaw)
		for sh in 4:
			var y := 0.35 + sh * 0.5
			m.cbox(Transform3D(bs, sp + Vector3(0, y, 0)), Vector3(2.8, 0.05, 0.4), 0.01, "boards_b", rr.randf())
			for j in 7:
				if rr.randf() < 0.3:
					continue
				var lx := -1.2 + j * 0.4
				var r := rr.randf_range(0.08, 0.16)
				lenses.append(Transform3D(bs * Basis(Vector3.RIGHT, PI * 0.5 - 0.35) * Basis.from_scale(Vector3(r, 1.0, r)), sp + bs * Vector3(lx, 0, 0.02) + Vector3(0, y + r * 0.95, 0)))
		for sx in [-1.0, 1.0]:
			m.cbox(Transform3D(bs, sp + bs * Vector3(sx * 1.4, 1.05, 0)), Vector3(0.06, 2.1, 0.4), 0.01, "beam4", rr.randf())
		WTownKit.fb_box(fb, (bs * Vector3(2.8, 0, 0)).abs() + (bs * Vector3(0, 0, 0.42)).abs() + Vector3(0, 2.1, 0), sp + Vector3(0, 1.05, 0))
	w._furnish(n, "table", Vector3(0.3, 0, cz + 0.2), 0.0)
	lantern(n, m, Vector3(0.6, 0.92, cz + 0.2))
	for i in 6:
		var r := rr.randf_range(0.06, 0.13)
		lenses.append(Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), Vector3(-0.2 + i * 0.14, 0.79, cz + 0.1 + rr.randf_range(-0.15, 0.15))))
	# the lean-to before it: canvas on salvaged poles, sloping down from the tower's first floor band
	var lz0 := cz + hw + 0.2
	var lz1 := lz0 + 3.4
	var lx := 1.8
	for sx in [-1.0, 1.0]:
		var pc := Vector3(sx * lx, 0, lz1)
		var g := minf(float(w._ground_under(n, pc)), 0.0) - 0.2
		m.cbox(Transform3D(Basis(), pc + Vector3(0, (2.1 + g) * 0.5, 0)), Vector3(0.12, 2.1 - g, 0.12), 0.02, "beam4", rr.randf())
		WTownKit.fb_box(fb, Vector3(0.14, 2.1 - g, 0.14), pc + Vector3(0, (2.1 + g) * 0.5, 0))
	var hi := fl - 0.1
	var cl := Vector2(lz1 - lz0, hi - 2.1).length()
	var tilt := atan2(hi - 2.1, lz1 - lz0)
	m.cbox(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, (hi + 2.1) * 0.5 + 0.05, (lz0 + lz1) * 0.5)), Vector3(2.0 * lx + 0.5, 0.03, cl + 0.3), 0.005, "boards_a", rr.randf(), "roof")
	m.cbox(Transform3D(Basis(), Vector3(0, 2.1, lz1)), Vector3(2.0 * lx + 0.2, 0.1, 0.1), 0.01, "beam4", rr.randf())
	for sx in [-1.0, 1.0]:
		_beam(m, Vector3(sx * lx, 2.1, lz1), Vector3(sx * (lx + 0.9), 0.0, lz1 + 1.3), 0.025, "beam2", rr)   # guys
	# the grinding wheel: a stone disc on an axle in a frame, a treadle, a trough of water and grit under it
	var wc := Vector3(-0.9, 0, lz0 + 1.6)
	var wheel := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.5
	cm.height = 0.14
	cm.radial_segments = 20
	wheel.mesh = cm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.55, 0.53, 0.5)
	sm.roughness = 0.9
	wheel.material_override = sm
	wheel.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5), wc + Vector3(0, 0.95, 0))
	n.add_child(wheel)
	for sx in [-1.0, 1.0]:
		m.cbox(Transform3D(Basis(), wc + Vector3(sx * 0.2, 0.55, 0)), Vector3(0.07, 1.1, 0.5), 0.01, "beam", rr.randf())
	m.cbox(Transform3D(Basis(Vector3.BACK, PI * 0.5), wc + Vector3(0, 0.95, 0)), Vector3(0.05, 0.6, 0.05), 0.01, "iron")
	m.cbox(Transform3D(Basis(), wc + Vector3(0, 0.25, 0)), Vector3(0.36, 0.3, 0.8), 0.02, "boards_b", rr.randf())
	m.cbox(Transform3D(Basis(Vector3.RIGHT, 0.2), wc + Vector3(0, 0.08, 0.6)), Vector3(0.3, 0.04, 0.6), 0.01, "beam", rr.randf())
	m.cbox(Transform3D(Basis(), wc + Vector3(0, 0.25, 0.85)), Vector3(0.5, 0.5, 0.06), 0.01, "beam", rr.randf())
	WTownKit.fb_box(fb, Vector3(0.6, 1.4, 1.0), wc + Vector3(0, 0.7, 0))
	m.cbox(Transform3D(Basis(), wc + Vector3(0.7, 0.24, 0.4)), Vector3(0.5, 0.48, 0.4), 0.06, "boards_b", rr.randf())   # (the grinder's stool)
	# the bench of blanks, and crates of picked glass
	var bc := Vector3(1.0, 0, lz0 + 1.2)
	m.cbox(Transform3D(Basis(), bc + Vector3(0, 0.8, 0)), Vector3(0.7, 0.06, 1.8), 0.01, "boards_b", rr.randf())
	for sz in [-0.75, 0.75]:
		m.cbox(Transform3D(Basis(), bc + Vector3(0, 0.39, sz)), Vector3(0.6, 0.78, 0.07), 0.01, "beam4", rr.randf())
	WTownKit.fb_box(fb, Vector3(0.7, 0.85, 1.8), bc + Vector3(0, 0.42, 0))
	for i in 7:
		var r := rr.randf_range(0.07, 0.15)
		lenses.append(Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), bc + Vector3(rr.randf_range(-0.2, 0.2), 0.845, -0.75 + i * 0.25)))
	for i in 3:
		var cp := Vector3(lx + 0.8, 0, lz0 + 0.6 + i * 0.75)
		m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.2, 0.2)), cp + Vector3(0, 0.25, 0)), Vector3(0.6, 0.5, 0.6), 0.02, "boards_b", rr.randf())
		WTownKit.fb_box(fb, Vector3(0.6, 0.5, 0.6), cp + Vector3(0, 0.25, 0))
		for j in 3:
			glass(n, Transform3D(Basis(Vector3.UP, rr.randf()) * Basis(Vector3.RIGHT, rr.randf_range(-0.5, 0.5)), cp + Vector3(rr.randf_range(-0.15, 0.15), 0.55, rr.randf_range(-0.15, 0.15))), Vector3(0.35, 0.3, 0.02))
	# the lenses, all in one: thick discs of pale glass catching the light
	var lm := CylinderMesh.new()
	lm.top_radius = 0.85
	lm.bottom_radius = 1.0
	lm.height = 0.035
	lm.radial_segments = 14
	lm.rings = 1
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.82, 0.8, 0.96, 0.75)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.roughness = 0.05
	lmat.metallic = 0.4
	lmat.rim_enabled = true
	lm.material = lmat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lm
	mm.instance_count = lenses.size()
	for i in lenses.size():
		mm.set_instance_transform(i, lenses[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mmi)


# ------------------------------------------------------------------ Cinderwick

## The salt store (art bible: "the salt store with one iron door"; the first elder ruled by holding its only key,
## and Maud holds it now). A house of the town's salt blocks under its crusted roof, but blind: no window, no
## chimney, and its one door iron and shut, opened only at the Blink to count the salt aloud. A step of salt
## before the door, and the year's sacks waiting along the wall for the store to open.
static func _salt_store(w, k: String, n: Node3D, fb: StaticBody3D, m: WTownKit.Mesher, rr: RandomNumberGenerator) -> void:
	var W := 6.6
	var D := 4.8
	WTownKit.cinder_house(w, k, n, fb, W, D, 0.0, rr, false, true)
	WTownKit.count[k] = int(WTownKit.count.get(k, 1)) - 1   # (the store is no home: the town's count is of its homes and inn)
	var zo := D * 0.5 + WTownKit.T * 0.5
	var g := minf(float(w._ground_under(n, Vector3(0, 0, zo + 0.5))), 0.0) - 0.15
	m.cbox(Transform3D(Basis(), Vector3(0, (0.02 + g) * 0.5, zo + 0.45)), Vector3(1.8, 0.02 - g, 0.7), 0.03, "quoin", rr.randf())
	WTownKit.fb_box(fb, Vector3(1.8, 0.02 - g, 0.7), Vector3(0, (0.02 + g) * 0.5, zo + 0.45))
	# sacks of salt along the wall to the right of the door, stacked two high
	m.col = Color(0.92, 0.88, 0.8)
	for i in 5:
		var x := 1.2 + i * 0.5
		var lay := 2 if i < 3 else 1
		for j in lay:
			m.cbox(Transform3D(Basis(Vector3.UP, rr.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, rr.randf_range(-0.08, 0.08)),
				Vector3(x + j * 0.15, 0.17 + j * 0.3, zo + 0.32)), Vector3(0.48, 0.34, 0.4), 0.14, "cloth", rr.randf())
	m.col = Color.WHITE
	WTownKit.fb_box(fb, Vector3(2.6, 0.6, 0.45), Vector3(2.2, 0.3, zo + 0.32))
