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

const MARKS := {
	"lanternwell": 8.5,
	"kiln": 7.5,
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
	return Vector3.INF


## Builds the town's signature building on n (its origin on the ground at the plan's spot, its front, +z,
## toward the hearth). w: WTownBuild (or a stand-in with _ground_under, _furnish and _smoke).
static func build(w, k: String, n: Node3D, fb: StaticBody3D, rr: RandomNumberGenerator) -> void:
	var m := WTownKit.Mesher.new(WTownKit.STYLE[k].parts, float(WTownKit.STYLE[k].vh))
	match k:
		"lanternwell":
			_well_house(w, k, n, fb, m, rr)
		"kiln":
			_bottle_kiln(w, k, n, fb, m, rr)
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(WTownKit.mats(k))
	mi.name = "Mark"
	n.add_child(mi)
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
static func cone(m: WTownKit.Mesher, N: int, r0: float, y0: float, r1: float, y1: float, part := "roof") -> void:
	var a0 := ring_pts(N, r0)
	var a1 := ring_pts(N, maxf(r1, 0.001))
	var slant := Vector2(r0 - r1, y1 - y0).length()
	for i in N:
		var p := [(a0[i] as Vector3) + Vector3(0, y0, 0), (a0[i + 1] as Vector3) + Vector3(0, y0, 0), (a1[i + 1] as Vector3) + Vector3(0, y1, 0), (a1[i] as Vector3) + Vector3(0, y1, 0)]
		var w0: float = (p[0] as Vector3).distance_to(p[1])
		var w1: float = (p[3] as Vector3).distance_to(p[2])
		var uv := [Vector2(-w0 * 0.125, slant / 4.0), Vector2(w0 * 0.125, slant / 4.0), Vector2(w1 * 0.125, 0.0), Vector2(-w1 * 0.125, 0.0)]
		var mid: Vector3 = ((p[0] as Vector3) + (p[1] as Vector3)) * 0.5
		var out := Vector3(mid.x, 0, mid.z).normalized() * (y1 - y0) + Vector3(0, r0 - r1, 0)
		if r1 < 0.01:
			m.tri(part, p[0], p[1], p[2], uv[0], uv[1], uv[2], out)
			m.tri(part, p[0], p[1], p[2], uv[0], uv[1], uv[2], -out)
		else:
			m.quad(part, p, uv, out)
			m.quad(part, p, uv, -out)


## A door in a wall: frame, threshold and the leaf standing open inward, in the wall's own frame (bs: along,
## up, out; c: the foot of the opening's middle on the wall's line). sty: the town's PLAIN style.
static func door(m: WTownKit.Mesher, sty: Dictionary, bs: Basis, c: Vector3, rr: RandomNumberGenerator) -> void:
	var xf := Transform3D(bs, c)
	m.cbox(xf * Transform3D(Basis(), Vector3(0, DOOR_H + 0.095, 0)), Vector3(DOOR_W + 0.5, 0.22, T + 0.06), 0.03, sty.door_lintel, rr.randf())
	for sx in [-1.0, 1.0]:
		m.cbox(xf * Transform3D(Basis(), Vector3(sx * (DOOR_W * 0.5 + 0.045), DOOR_H * 0.5, 0)), Vector3(0.12, DOOR_H, T + 0.04), 0.02, sty.door_post, rr.randf())
	m.cbox(xf * Transform3D(Basis(), Vector3(0, 0.03, 0.06)), Vector3(DOOR_W + 0.3, 0.08, T + 0.2), 0.02, sty.threshold, rr.randf())
	var hinge := Vector3(-DOOR_W * 0.5 + 0.02, 0, -T * 0.5 - 0.03)
	var leaf := xf * Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.15), hinge) * Transform3D(Basis(), Vector3(0.5, 1.0, 0))
	m.cbox(leaf, Vector3(1.0, 2.0, 0.06), 0.01, "door", rr.randf() * 0.3)
	m.cbox(leaf * Transform3D(Basis(), Vector3(0.38, 0.05, 0.05)), Vector3(0.06, 0.12, 0.04), 0.01, "iron")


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
	# the drying yard, to one hand: two racks of jars
	var side := 1.0 if rr.randf() < 0.5 else -1.0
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
				m.cbox(Transform3D(Basis(Vector3.UP, rr.randf()), Vector3(rx + rr.randf_range(-0.12, 0.12), sy + 0.02 + jh * 0.5, jz)), Vector3(jw, jh, jw), jw * 0.3, "iron", rr.randf())
				m.col = Color.WHITE
