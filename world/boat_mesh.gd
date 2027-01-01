class_name WBoatMesh
## The sloop and the longboat, drawn in code. The hull is lofted from its lines and planked clinker-fashion, each
## strake lapped over the one below, so the light catches every plank's edge. Around it: the keel with its stem and
## stern post, the ribs and deck beams, the laid deck, the rudder (the sloop) or the steering oar (the longboat), the
## mast with its shrouds, deadeyes and stays, the oars, the fittings on deck, and the sail (the sloop's gaff sail, the
## longboat's striped square sail). Each building stage (WBoat.STAGES) is one mesh, drawn once for its kind and
## shared by every boat of that kind.
##
## Boat space: z runs forward, y up; the boat's origin rides 0.35 m under the water's face (WBoat._physics_process),
## so the waterline is at y = 0.35. The deck's top is at DECK, just under the riders' feet (WBoat.SEATS + 0.1).

const DECK := 0.98
const LAP := 0.028        ## how far each strake's lower edge stands out over the one below
const SKIN := 0.05        ## the planking's thickness
const WATERLINE := 0.35

## The lines of each kind. aft / fore: the ends of the keel line (z). beam: the half-breadth at the sheer amidships.
## bot: the keel line amidships; rise_fore / rise_aft: how far it sweeps up at the ends. sheer: the gunwale amidships,
## rising to sheer_fore and sheer_aft. rake_fore / rake_aft: how far the stem and stern lean out at the sheer.
## transom: the stern's width at the sheer, as a share of the beam (0: pointed at both ends).
const LINES := {
	"sloop": {"aft": -2.7, "fore": 2.85, "beam": 1.22, "bot": -0.42, "rise_fore": 1.0, "rise_aft": 0.5,
		"sheer": 1.36, "sheer_fore": 1.8, "sheer_aft": 1.52, "rake_fore": 0.75, "rake_aft": 0.3, "transom": 0.62,
		"strakes": 6, "stations": 30, "ribs": 7, "mast_z": 0.6, "mast_top": 8.0,
		"accent": Color(0.3, 0.4, 0.62), "band": Color(1.0, 0.82, 0.38), "cloth": Color(0.84, 0.82, 0.78)},
	"longboat": {"aft": -4.45, "fore": 4.5, "beam": 1.3, "bot": -0.42, "rise_fore": 1.1, "rise_aft": 1.0,
		"sheer": 1.3, "sheer_fore": 1.95, "sheer_aft": 1.85, "rake_fore": 0.6, "rake_aft": 0.55, "transom": 0.0,
		"strakes": 7, "stations": 44, "ribs": 11, "mast_z": 0.5, "mast_top": 8.4,
		"accent": Color(0.78, 0.3, 0.22), "band": Color(1.0, 0.82, 0.38), "cloth": Color(0.9, 0.87, 0.8)},
}
## Where the sail's node sits (on the mast, at the boom or the yard): WBoat swings it about y and draws its cloth up.
const SAIL_AT := {"sloop": Vector3(0, DECK + 1.85, 0.6), "longboat": Vector3(0, DECK + 5.45, 0.68)}
## The stern lantern's light, where it hangs.
const LAMP_AT := {"sloop": Vector3(-0.72, DECK + 1.72, -2.35), "longboat": Vector3(0.72, DECK + 1.72, -3.55)}

static var _cache := {}
static var _sail_m := {}


## One stage of a kind, as a mesh: "keel", "ribs", "planks", "mast", "spar" (the boom or the yard, which swings with
## the sail), "sail" (the cloth, and the sloop's gaff, drawn up as it is furled) or "cradle".
static func mesh(kind: String, part: String) -> ArrayMesh:
	var key := kind + "|" + part
	if _cache.has(key):
		return _cache[key]
	var L: Dictionary = LINES[kind]
	var b := WProps.Builder.new()
	match part:
		"keel": _keel(b, L, kind)
		"ribs": _ribs(b, L)
		"planks": _planks(b, L, kind)
		"mast": _mast(b, L, kind)
		"spar": _spar(b, kind)
		"sail": _sail(b, L, kind)
		"cradle": _cradle(b, L)
	var am := b.commit()
	_cache[key] = am
	return am


static func release() -> void:
	_cache.clear()
	_sail_m.clear()


# ------------------------------------------------------------------ the lines

## A point on the hull's outer face (the starboard side, x >= 0): u runs -1 (stern) to 1 (stem), t from the keel (0)
## round the bilge to the sheer (1).
static func hull_p(L: Dictionary, u: float, t: float) -> Vector3:
	var au := absf(u)
	var fore := u >= 0.0
	var tr: float = L.transom
	var z := u * (float(L.fore) if fore else -float(L.aft))
	var br: float
	if fore or tr <= 0.0:
		br = float(L.beam) * pow(maxf(0.0, 1.0 - pow(au, 2.2)), 0.6)
	else:
		br = float(L.beam) * (1.0 - (1.0 - tr) * au * au)
	var sh: float = float(L.sheer) + (float(L.sheer_fore if fore else L.sheer_aft) - float(L.sheer)) * au * au * (0.55 + 0.45 * au)
	var bot: float = float(L.bot) + float(L.rise_fore if fore else L.rise_aft) * pow(maxf(0.0, (au - 0.45) / 0.55), 2.0)
	var f := 1.0 - pow(au, 3.0) * (0.55 if (not fore and tr > 0.0) else 1.0)   # full amidships, a V at the ends
	var th := t * PI * 0.5
	var sx := lerpf(t, sin(th), f) * (0.93 + 0.07 * t)   # a little flare toward the sheer
	var sy := lerpf(t, 1.0 - cos(th), f * 0.9)
	z += signf(u) * float(L.rake_fore if fore else L.rake_aft) * pow(au, 6.0) * pow(t, 1.15)
	return Vector3(br * sx, bot + (float(sh) - bot) * sy, z)


## The outward normal of the hull's face at (u, t), starboard side.
static func hull_n(L: Dictionary, u: float, t: float) -> Vector3:
	var e := 0.004
	var u0 := clampf(u - e, -1.0, 1.0)
	var u1 := clampf(u + e, -1.0, 1.0)
	var t0 := clampf(t - e, 0.0, 1.0)
	var t1 := clampf(t + e, 0.0, 1.0)
	var du := hull_p(L, u1, t) - hull_p(L, u0, t)
	var dt := hull_p(L, u, t1) - hull_p(L, u, t0)
	var n := du.cross(dt)
	if n.length_squared() < 1e-12:
		n = Vector3(0.2, -1.0, signf(u) * 0.5) if t < 0.5 else Vector3(1, 0, signf(u))
	n = n.normalized()
	var p := hull_p(L, u, t)
	var mid := (float(L.sheer) + float(L.bot)) * 0.5
	if n.dot(Vector3(p.x + 0.05, (p.y - mid) * 0.3, p.z * 0.1)) < 0.0:
		n = -n
	return n


## The stations along the hull, closer together toward the ends where it bends most.
static func _stations(L: Dictionary, a := -1.0, c := 1.0) -> Array:
	var n: int = L.stations
	var out: Array = []
	for i in n + 1:
		var s := float(i) / n
		var u := sin((s - 0.5) * PI)
		if u >= a - 1e-5 and u <= c + 1e-5:
			out.append(u)
	return out


## Where the deck meets the hull's inner face at station u: the girth t, found by halving.
static func deck_t(L: Dictionary, u: float) -> float:
	var lo := 0.0
	var hi := 1.0
	for i in 22:
		var m := (lo + hi) * 0.5
		if hull_p(L, u, m).y < DECK:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


static func _mirror(p: Vector3, side: float) -> Vector3:
	return Vector3(p.x * side, p.y, p.z)


# ------------------------------------------------------------------ small tools

## A squared timber swept along pts: w across `fixed` (or across the run, level), h the other way.
static func _sweep(b: WProps.Builder, m: Material, pts: Array, w: float, h: float, fixed := Vector3.ZERO, caps := true) -> void:
	var n := pts.size()
	if n < 2:
		return
	var rings: Array = []
	var fn: Array = []
	var dist := 0.0
	var vs: Array = []
	for i in n:
		var tn: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var s: Vector3 = fixed
		if s == Vector3.ZERO:
			s = tn.cross(Vector3.UP)
			if s.length_squared() < 1e-4:
				s = Vector3.RIGHT
		s = (s - tn * s.dot(tn)).normalized()
		var up := s.cross(tn).normalized()
		var p: Vector3 = pts[i]
		rings.append([p + s * w * 0.5 + up * h * 0.5, p - s * w * 0.5 + up * h * 0.5, p - s * w * 0.5 - up * h * 0.5, p + s * w * 0.5 - up * h * 0.5])
		fn.append([up, -s, -up, s])
		if i > 0:
			dist += ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).length()
		vs.append(dist)
	for i in n - 1:
		for f in 4:
			var a: Vector3 = rings[i][f]
			var bb: Vector3 = rings[i][(f + 1) % 4]
			var c: Vector3 = rings[i + 1][(f + 1) % 4]
			var d: Vector3 = rings[i + 1][f]
			var na: Vector3 = fn[i][f]
			var nd: Vector3 = fn[i + 1][f]
			var v0: float = vs[i]
			var v1: float = vs[i + 1]
			b.tri(m, a, bb, c, Vector2(v0, 0), Vector2(v0, 0.1), Vector2(v1, 0.1), na, na, nd)
			b.tri(m, a, c, d, Vector2(v0, 0), Vector2(v1, 0.1), Vector2(v1, 0), na, nd, nd)
	if caps:
		for e in [[0, 1], [n - 1, -1]]:
			var r: Array = rings[e[0]]
			var tn: Vector3 = ((pts[mini(int(e[0]) + 1, n - 1)] as Vector3) - (pts[maxi(int(e[0]) - 1, 0)] as Vector3)).normalized() * -float(e[1])
			b.quad(m, r, [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)], tn)


## A flat piece cut to an outline (in the z-y plane, as (z, y)), t thick across x, its middle at x.
static func _slab(b: WProps.Builder, m: Material, outline: Array, x: float, t: float) -> void:
	var n := outline.size()
	for s in [-1.0, 1.0]:
		var xx: float = x + s * t * 0.5
		for i in range(1, n - 1):
			var p0: Vector2 = outline[0]
			var p1: Vector2 = outline[i]
			var p2: Vector2 = outline[i + 1]
			b.ftri(m, Vector3(xx, p0.y, p0.x), Vector3(xx, p1.y, p1.x), Vector3(xx, p2.y, p2.x), Vector3(s, 0, 0))
	for i in n:
		var p0: Vector2 = outline[i]
		var p1: Vector2 = outline[(i + 1) % n]
		var d := p1 - p0
		var out := Vector3(0, -d.x, d.y).normalized()
		var c := Vector2.ZERO
		for q in outline:
			c += q
		c /= n
		if out.dot(Vector3(0, p0.y - c.y, p0.x - c.x)) < 0.0:
			out = -out
		var a := Vector3(x - t * 0.5, p0.y, p0.x)
		var bb := Vector3(x + t * 0.5, p0.y, p0.x)
		var cc := Vector3(x + t * 0.5, p1.y, p1.x)
		var dd := Vector3(x - t * 0.5, p1.y, p1.x)
		b.quad(m, [a, bb, cc, dd], [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 1), Vector2(0, 1)], out)


static func _rope(b: WProps.Builder, pts: Array, r := 0.018) -> void:
	var rad: Array = []
	for p in pts:
		rad.append(r)
	b.tube(WVessels.mat("rope"), pts, rad, 5, 1.0, 0.9)


## A rope hanging between a and c with a little sag.
static func _line(b: WProps.Builder, a: Vector3, c: Vector3, r := 0.016, sag := 0.0) -> void:
	var pts: Array = []
	for i in 7:
		var f := float(i) / 6.0
		pts.append(a.lerp(c, f) + Vector3(0, -sag * 4.0 * f * (1.0 - f), 0))
	_rope(b, pts, r)


## A deadeye: a round wooden block with its rim, its face turned to `axis` (outboard).
static func _deadeye(b: WProps.Builder, p: Vector3, axis: Vector3) -> void:
	var y := axis.normalized()
	var x := y.cross(Vector3.UP if absf(y.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
	var xf := Transform3D(Basis(x, y, x.cross(y)).orthonormalized(), p - y * 0.03)
	b.lathe(WVessels.mat("planks", WVessels.DARKWOOD * 0.7), xf,
		[Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.085, 0.015), Vector2(0.085, 0.045), Vector2(0.07, 0.06), Vector2(0.0, 0.06)], 10)


## A wooden cleat lying along `along` at p.
static func _cleat(b: WProps.Builder, p: Vector3, along: Vector3, up := Vector3.UP) -> void:
	var m := WVessels.mat("planks", WVessels.DARKWOOD * 0.8)
	var a := along.normalized()
	b.beam(m, p - a * 0.14 + up * 0.055, p + a * 0.14 + up * 0.055, 0.05, 0.035, up, 0.01)
	b.beam(m, p - a * 0.04, p - a * 0.04 + up * 0.05, 0.045, 0.045, a, 0.006)
	b.beam(m, p + a * 0.04, p + a * 0.04 + up * 0.05, 0.045, 0.045, a, 0.006)


## A small cask lying on its side along x, its middle at p.
static func _cask(b: WProps.Builder, p: Vector3, r := 0.2, l := 0.5) -> void:
	var wood := WVessels.mat("planks", Color(0.78, 0.66, 0.52), 0.4)
	var iron := WVessels.mat("iron")
	var xf := Transform3D(Basis(Vector3.BACK, PI * 0.5), p + Vector3(l * 0.5, 0, 0))
	var prof: Array = []
	for i in 9:
		var f := float(i) / 8.0
		prof.append(Vector2(r * (0.86 + 0.14 * sin(f * PI)), f * l))
	b.lathe(wood, xf, prof, 14, 2.0, 0.5, true, true)
	for f in [0.1, 0.9, 0.35, 0.65]:
		var rr: float = r * (0.86 + 0.14 * sin(f * PI)) + 0.006
		b.lathe(iron, xf, [Vector2(rr, f * l - 0.018), Vector2(rr, f * l + 0.018)], 14)


## A small anchor lying on deck: a shank, its ring, a stock across, two arms.
static func _anchor(b: WProps.Builder, p: Vector3, yaw: float) -> void:
	var iron := WVessels.mat("iron")
	var bs := Basis(Vector3.UP, yaw)
	var q := func(v: Vector3) -> Vector3: return p + bs * v
	b.tube(iron, [q.call(Vector3(0, 0.05, -0.45)), q.call(Vector3(0, 0.05, 0.42))], [0.03, 0.03], 6)
	var ring: Array = []
	var rad: Array = []
	for k in 11:
		var a := TAU * float(k) / 10.0
		ring.append(q.call(Vector3(0, 0.05 + sin(a) * 0.08, 0.5 + cos(a) * 0.08)))
		rad.append(0.012)
	b.tube(iron, ring, rad, 5)
	b.tube(WVessels.mat("planks", WVessels.DARKWOOD), [q.call(Vector3(-0.35, 0.07, 0.36)), q.call(Vector3(0.35, 0.07, 0.36))], [0.035, 0.035], 6, 1.0, 1.0, null, 0.0, false, true, true)
	for s in [-1.0, 1.0]:
		var arm: Array = []
		var ar: Array = []
		for k in 6:
			var a := float(k) / 5.0 * 1.2
			arm.append(q.call(Vector3(s * sin(a) * 0.34, 0.05, -0.45 + (1.0 - cos(a)) * 0.34)))
			ar.append(lerpf(0.03, 0.02, float(k) / 5.0))
		b.tube(iron, arm, ar, 6, 1.0, 1.0, null, 0.0, false, true)
		var tip: Vector3 = arm[5]
		b.box(iron, Transform3D(bs * Basis(Vector3.UP, s * 0.6), tip), Vector3(0.1, 0.02, 0.14), 0.005)


## A swivel gun on its post: an iron barrel in a yoke, pointing along `aim`, its muzzle out.
static func _swivel(b: WProps.Builder, foot: Vector3, top_y: float, aim: Vector3) -> void:
	var iron := WVessels.mat("iron")
	var wood := WVessels.mat("planks", WVessels.DARKWOOD)
	b.beam(wood, foot, Vector3(foot.x, top_y - 0.08, foot.z), 0.14, 0.14, Vector3.FORWARD, 0.015)
	var a := aim.normalized()
	var side := a.cross(Vector3.UP).normalized()
	var piv := Vector3(foot.x, top_y, foot.z)
	# the yoke
	b.tube(iron, [piv + Vector3(0, -0.08, 0), piv + Vector3(0, 0.0, 0)], [0.03, 0.03], 6)
	for s in [-1.0, 1.0]:
		b.beam(iron, piv + side * s * 0.075, piv + side * s * 0.075 + Vector3(0, 0.1, 0), 0.02, 0.04, a, 0.004)
	b.beam(iron, piv - side * 0.085, piv + side * 0.085, 0.03, 0.02, Vector3.UP, 0.004)
	# the barrel: a breech, a tapering chase, a swelled muzzle, and the tiller to lay it by
	var c := piv + Vector3(0, 0.08, 0)
	var xf := Transform3D(Basis(side, a, -side.cross(a)).orthonormalized(), c - a * 0.3)
	b.lathe(iron, xf, [Vector2(0.0, -0.03), Vector2(0.05, -0.02), Vector2(0.065, 0.02), Vector2(0.062, 0.3), Vector2(0.05, 0.34),
		Vector2(0.046, 0.78), Vector2(0.058, 0.8), Vector2(0.058, 0.86), Vector2(0.03, 0.87), Vector2(0.025, 0.6)], 12, 1.0, 0.5, true)
	b.tube(iron, [c - a * 0.32, c - a * 0.6 + Vector3(0, -0.04, 0)], [0.018, 0.015], 6, 1.0, 1.0, null, 0.0, false, true)


## A lantern on an iron crane standing from the deck at foot, hung at lamp.
static func _lantern_post(b: WProps.Builder, foot: Vector3, lamp: Vector3) -> void:
	var iron := WVessels.mat("iron")
	var top := Vector3(foot.x, lamp.y + 0.55, foot.z)
	b.tube(iron, [foot, top], [0.03, 0.025], 6)
	var arm := Vector3(lamp.x, top.y - 0.02, lamp.z)
	b.tube(iron, [top + Vector3(0, -0.02, 0), arm], [0.018, 0.018], 5)
	b.tube(iron, [top + Vector3(0, -0.28, 0), top + (arm - top) * 0.6 + Vector3(0, -0.02, 0)], [0.012, 0.012], 5)
	b.tube(iron, [arm, lamp + Vector3(0, 0.3, 0)], [0.008, 0.008], 4)
	# the lantern itself, hung by its ring
	_copy(b, WProps.mesh("wooden_lantern_01"), Transform3D(Basis().scaled(Vector3.ONE * 1.15), lamp + Vector3(0, -0.28, 0)))


## Another drawn mesh (a prop's), laid into this one where xf puts it.
static func _copy(b: WProps.Builder, src: ArrayMesh, xf: Transform3D) -> void:
	var nb := xf.basis.orthonormalized()
	for si in src.get_surface_count():
		var arr := src.surface_get_arrays(si)
		var mat := src.surface_get_material(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx = arr[Mesh.ARRAY_INDEX]
		var has_idx: bool = idx != null and (idx as PackedInt32Array).size() > 0
		var count: int = (idx as PackedInt32Array).size() if has_idx else v.size()
		for i in range(0, count - 2, 3):
			var i0: int = idx[i] if has_idx else i
			var i1: int = idx[i + 1] if has_idx else i + 1
			var i2: int = idx[i + 2] if has_idx else i + 2
			b.tri(mat, xf * v[i0], xf * v[i1], xf * v[i2], uv[i0], uv[i1], uv[i2], nb * nr[i0], nb * nr[i1], nb * nr[i2])


# ------------------------------------------------------------------ the keel: keel, stem and stern post

## The centreline's run: up the stern (post or transom), along the keel, up the stem; each point with its outward
## direction in the z-y plane.
static func _spine(L: Dictionary) -> Array:
	var pts: Array = []
	for i in range(8, -1, -1):
		pts.append(hull_p(L, -1.0, float(i) / 8.0))
	for u in _stations(L):
		if absf(u) < 0.9999:
			pts.append(hull_p(L, u, 0.0))
	for i in 9:
		pts.append(hull_p(L, 1.0, float(i) / 8.0))
	return pts


static func _keel(b: WProps.Builder, L: Dictionary, kind: String) -> void:
	var dark := WVessels.mat("planks", WVessels.DARKWOOD * 0.85)
	var sp := _spine(L)
	var n := sp.size()
	var cl: Array = []
	var outs: Array = []
	for i in n:
		var tn: Vector3 = ((sp[mini(i + 1, n - 1)] as Vector3) - (sp[maxi(i - 1, 0)] as Vector3)).normalized()
		var out := Vector3(0, -tn.z, tn.y)
		outs.append(out)
		cl.append((sp[i] as Vector3) + out * 0.05)
	# the heads stand above the sheer: the sloop's stem a little, the longboat's stem and stern post in a scroll
	var head_f: Vector3 = cl[n - 1]
	var dir_f: Vector3 = ((cl[n - 1] as Vector3) - (cl[n - 3] as Vector3)).normalized()
	var head_a: Vector3 = cl[0]
	var dir_a: Vector3 = ((cl[0] as Vector3) - (cl[2] as Vector3)).normalized()
	if kind == "longboat":
		for e in [[head_f, dir_f, true], [head_a, dir_a, false]]:
			var more := _scroll(e[0], e[1])
			if e[2]:
				cl.append_array(more)
			else:
				more.reverse()
				cl = more + cl
	else:
		cl.append(head_f + dir_f * 0.22)
		cl.insert(0, head_a + dir_a * 0.12)
	_sweep(b, dark, cl, 0.15, 0.13, Vector3.RIGHT)
	# a worn iron band along the forefoot and up the stem, where the boat takes the shore
	var iron := WVessels.mat("iron")
	var band: Array = []
	for i in n:
		var q: Vector3 = sp[i]
		if q.z > float(L.fore) * 0.5 and q.y < hull_p(L, 1.0, 0.55).y:
			band.append(q + (outs[i] as Vector3) * 0.118)
	_sweep(b, iron, band, 0.16, 0.02, Vector3.RIGHT, false)
	if kind == "sloop":
		var top: Vector3 = cl[cl.size() - 1]
		b.box(WProps.mat("paintwood", L.band), Transform3D(Basis(Vector3.RIGHT, -0.5), top + Vector3(0, 0.03, 0)), Vector3(0.19, 0.08, 0.2), 0.02)


## A post's head curled over in a scroll: on from p along d, then round inboard, tightening.
static func _scroll(p: Vector3, d: Vector3) -> Array:
	var out: Array = []
	var s := signf(d.z) if absf(d.z) > 1e-3 else 1.0
	var d2 := Vector2(d.z * s, d.y).normalized()    # (outward, up)
	var perp := Vector2(-d2.y, d2.x)                # toward inboard and up
	var base := Vector2(p.z * s, p.y) + d2 * 0.22
	out.append(Vector3(0, p.y + d.y * 0.11, p.z + d.z * 0.11))
	var r0 := 0.24
	for k in 13:
		var th := float(k) / 12.0 * 4.4
		var r := r0 * (1.0 - 0.13 * th)
		var c := base + perp * r0
		var q := c + (-perp * cos(th) + d2 * sin(th)) * r
		out.append(Vector3(0, q.y, q.x * s))
	return out


# ------------------------------------------------------------------ the ribs (shown only while they stand bare)

static func _ribs(b: WProps.Builder, L: Dictionary) -> void:
	var dark := WVessels.mat("planks", WVessels.DARKWOOD)
	var nr: int = L.ribs
	for i in nr:
		var u := lerpf(-0.84, 0.86, float(i) / (nr - 1))
		for side in [-1.0, 1.0]:
			var pts: Array = []
			for k in 11:
				var t := float(k) / 10.0
				var p := hull_p(L, u, t) - hull_n(L, u, t) * (SKIN + 0.045)
				pts.append(_mirror(p, side))
			_sweep(b, dark, pts, 0.1, 0.08, Vector3.BACK)
		# the floor across the keel, and the deck beam across the top
		var fl := hull_p(L, u, 0.22) - hull_n(L, u, 0.22) * 0.1
		b.beam(dark, Vector3(-fl.x, fl.y + 0.02, fl.z), Vector3(fl.x, fl.y + 0.02, fl.z), 0.12, 0.13, Vector3.UP, 0.01)
		var dt := deck_t(L, u)
		var dp := hull_p(L, u, dt) - hull_n(L, u, dt) * (SKIN + 0.02)
		b.beam(dark, Vector3(-dp.x, DECK - 0.1, dp.z), Vector3(dp.x, DECK - 0.1, dp.z), 0.1, 0.12, Vector3.UP, 0.01)
	# the ribbands: long battens along the ribs that hold their shape until the planks go on
	for t in [0.45, 0.85]:
		for side in [-1.0, 1.0]:
			var pts: Array = []
			for u in _stations(L, -0.84, 0.86):
				pts.append(_mirror(hull_p(L, u, t) - hull_n(L, u, t) * 0.02, side))
			_sweep(b, WVessels.mat("planks", WVessels.PALEWOOD), pts, 0.05, 0.06, Vector3.ZERO)


# ------------------------------------------------------------------ the planking: hull, gunwales, deck, fittings

static func _planks(b: WProps.Builder, L: Dictionary, kind: String) -> void:
	var ns: int = L.strakes
	var us := _stations(L)
	var wood := WVessels.mat("planks", Color(0.74, 0.66, 0.58))
	var low := WVessels.mat("planks", Color(0.34, 0.31, 0.3))
	var paint := WProps.mat("paintwood", L.accent)
	var inner_m := WVessels.mat("planks", Color(0.86, 0.79, 0.7))
	var dark := WVessels.mat("planks", WVessels.DARKWOOD * 0.85)
	var tar := WVessels.mat("tar")
	for side in [-1.0, 1.0]:
		# The strakes, each lapped over the one below
		for s in ns:
			var t0 := float(s) / ns
			var t1 := float(s + 1) / ns
			var mid_y := hull_p(L, 0.0, (t0 + t1) * 0.5).y
			var m: Material = paint if s == ns - 1 else (low if mid_y < WATERLINE - 0.05 else wood)
			var sub := 3
			for i in us.size() - 1:
				var ua: float = us[i]
				var ub: float = us[i + 1]
				for j in sub:
					var ta := lerpf(t0, t1, float(j) / sub)
					var tb := lerpf(t0, t1, float(j + 1) / sub)
					var q: Array = []
					var nn: Array = []
					for c in [[ua, ta], [ub, ta], [ub, tb], [ua, tb]]:
						var n := hull_n(L, c[0], c[1])
						var lap := LAP * (1.0 - (float(c[1]) - t0) / (t1 - t0))
						q.append(_mirror(hull_p(L, c[0], c[1]) + n * lap, side))
						nn.append(_mirror(n, side))
					var uv := [Vector2(ua, ta), Vector2(ub, ta), Vector2(ub, tb), Vector2(ua, tb)]
					b.tri(m, q[0], q[1], q[2], uv[0], uv[1], uv[2], nn[0], nn[1], nn[2])
					b.tri(m, q[0], q[2], q[3], uv[0], uv[2], uv[3], nn[0], nn[2], nn[3])
				# the lap's edge: a narrow step down to the strake below
				if s > 0:
					var pa := hull_p(L, ua, t0)
					var pb := hull_p(L, ub, t0)
					var na := hull_n(L, ua, t0)
					var nb := hull_n(L, ub, t0)
					var down := (hull_p(L, ua, t0) - hull_p(L, ua, t0 + 0.02)).normalized()
					var lip := [_mirror(pa, side), _mirror(pb, side), _mirror(pb + nb * LAP, side), _mirror(pa + na * LAP, side)]
					b.quad(tar if m == paint else m, lip, [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.02), Vector2(0, 0.02)], _mirror(down, side))
		# The inner face above the deck, and the gunwale capping the two
		for i in us.size() - 1:
			var ua: float = us[i]
			var ub: float = us[i + 1]
			var da := deck_t(L, ua) - 0.04
			var db := deck_t(L, ub) - 0.04
			for j in 4:
				var fa := float(j) / 4.0
				var fb := float(j + 1) / 4.0
				var c := [[ua, lerpf(da, 1.0, fa)], [ub, lerpf(db, 1.0, fa)], [ub, lerpf(db, 1.0, fb)], [ua, lerpf(da, 1.0, fb)]]
				var q: Array = []
				var nn: Array = []
				for cc in c:
					var n := hull_n(L, cc[0], cc[1])
					q.append(_mirror(hull_p(L, cc[0], cc[1]) - n * SKIN, side))
					nn.append(_mirror(-n, side))
				b.tri(inner_m, q[0], q[1], q[2], Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), nn[0], nn[1], nn[2])
				b.tri(inner_m, q[0], q[2], q[3], Vector2.ZERO, Vector2(1, 1), Vector2(0, 1), nn[0], nn[2], nn[3])
		var gun: Array = []
		var band: Array = []
		var rb: Array = []
		for u in us:
			var n := hull_n(L, u, 1.0)
			var nh := Vector3(n.x, 0, n.z).normalized() if Vector2(n.x, n.z).length() > 0.05 else Vector3.RIGHT
			gun.append(_mirror(hull_p(L, u, 1.0) - nh * (SKIN * 0.5 - 0.012) + Vector3(0, 0.035, 0), side))
			if absf(u) < 0.965 or (u < 0.0 and float(L.transom) > 0.0):
				var tb := float(ns - 1) / ns
				band.append(_mirror(hull_p(L, u, tb) + hull_n(L, u, tb) * (LAP + 0.02), side))
				rb.append(0.036)
		_sweep(b, dark, gun, SKIN + 0.09, 0.075)
		b.tube(WProps.mat("paintwood", L.band), band, rb, 6, 1.0, 1.0, null, 0.0, false, true, true)
	# The sloop's transom: planked across, its inner face, and the cap along its top
	if float(L.transom) > 0.0:
		var prev_r := Vector3.ZERO
		for k in 13:
			var t := float(k) / 12.0
			var r := hull_p(L, -1.0, t) + Vector3(0, 0, -0.005)
			if k > 0:
				var l := _mirror(r, -1.0)
				var pl := _mirror(prev_r, -1.0)
				b.quad(paint if r.y > WATERLINE + 0.25 else low, [pl, prev_r, r, l], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector3(0, 0.25, -1))
				if r.y > DECK - 0.05:
					var f := Vector3(0, 0, SKIN + 0.01)
					b.quad(inner_m, [pl + f, prev_r + f, r + f, l + f], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector3(0, -0.2, 1))
			prev_r = r
		# the transom's framing round its edge, where the strakes' ends are fastened, and a painted band across
		for side in [-1.0, 1.0]:
			var fr: Array = []
			for k in 9:
				var t := float(k) / 8.0
				fr.append(_mirror(hull_p(L, -1.0, t) + hull_n(L, -1.0, t) * 0.012 + Vector3(0, 0, -0.03), side))
			_sweep(b, dark, fr, 0.07, 0.075, Vector3.BACK)
		var by := WATERLINE + 0.3
		var bt := 0.0
		for k in 40:
			if hull_p(L, -1.0, float(k) / 40.0).y < by:
				bt = float(k) / 40.0
		var bp := hull_p(L, -1.0, bt)
		b.beam(WProps.mat("paintwood", L.band), Vector3(-bp.x, by, bp.z - 0.03), Vector3(bp.x, by, bp.z - 0.03), 0.06, 0.05, Vector3(0, 0.25, -1).normalized(), 0.01)
		var tr := hull_p(L, -1.0, 1.0)
		b.beam(dark, Vector3(-tr.x - 0.04, tr.y + 0.035, tr.z + 0.03), Vector3(tr.x + 0.04, tr.y + 0.035, tr.z + 0.03), 0.08, 0.14, Vector3.UP, 0.012)
	_deck(b, L, us)
	_fittings(b, L, kind)


## The laid deck: planks fore and aft, tarred seams between them, a covering board along each side.
static func _deck(b: WProps.Builder, L: Dictionary, us: Array) -> void:
	var deck_m := WVessels.mat("planks", Color(0.98, 0.93, 0.85))
	var tar := WVessels.mat("tar")
	var edge: Array = []
	for u in us:
		var dt := deck_t(L, u)
		var p := hull_p(L, u, dt) - hull_n(L, u, dt) * (SKIN - 0.005)
		edge.append(Vector3(maxf(0.0, p.x), DECK, p.z))
	for i in edge.size() - 1:
		var a: Vector3 = edge[i]
		var c: Vector3 = edge[i + 1]
		b.quad(deck_m, [Vector3(-a.x, DECK, a.z), Vector3(a.x, DECK, a.z), Vector3(c.x, DECK, c.z), Vector3(-c.x, DECK, c.z)],
			[Vector2(-a.x, a.z), Vector2(a.x, a.z), Vector2(c.x, c.z), Vector2(-c.x, c.z)], Vector3.UP)
	# the seams: a line of pitch between each plank, as far as the deck is wide enough for it
	var pw := 0.19
	for k in range(-6, 7):
		var x := (float(k) + 0.5) * pw
		var run: Array = []
		for e in edge:
			var ee: Vector3 = e
			if ee.x > absf(x) + 0.03:
				run.append(Vector3(x, DECK + 0.003, ee.z))
			elif run.size() > 0 and ee.z > 0.0:
				break
		if run.size() >= 2:
			_sweep(b, tar, run, 0.012, 0.004, Vector3.ZERO, false)
	# the covering boards along the sides
	for side in [-1.0, 1.0]:
		var cb: Array = []
		for e in edge:
			var ee: Vector3 = e
			cb.append(Vector3(side * maxf(0.0, ee.x - 0.06), DECK + 0.012, ee.z))
		_sweep(b, WVessels.mat("planks", WVessels.DARKWOOD), cb, 0.13, 0.025, Vector3.ZERO, false)


static func _fittings(b: WProps.Builder, L: Dictionary, kind: String) -> void:
	var dark := WVessels.mat("planks", WVessels.DARKWOOD)
	var iron := WVessels.mat("iron")
	var ns: int = L.strakes
	if kind == "sloop":
		# The rudder on the transom, its tiller forward to the helm's hand, hung on iron pintles
		var rz: Array = []
		var line: Array = []
		for k in 9:
			var t := float(k) / 8.0
			line.append(hull_p(L, -1.0, t))
		var t_top: Vector3 = line[8]
		var t_bot: Vector3 = line[0]
		var lead := func(y: float) -> float:
			var f := clampf((y - t_bot.y) / (t_top.y - t_bot.y), 0.0, 1.0)
			return lerpf(t_bot.z, t_top.z, f) - 0.09
		var y0 := -0.38
		var y1 := t_top.y + 0.22
		rz = [Vector2(lead.call(y0) + 0.04, y0), Vector2(lead.call(y0) - 0.58, y0 + 0.08), Vector2(lead.call(0.5) - 0.5, 0.5),
			Vector2(lead.call(1.1) - 0.2, 1.1), Vector2(lead.call(y1) - 0.12, y1), Vector2(lead.call(y1), y1)]
		_slab(b, dark, rz, 0.0, 0.07)
		for y in [0.0, 0.62, 1.2]:
			var z: float = lead.call(y)
			b.box(iron, Transform3D(Basis.IDENTITY, Vector3(0, y, z + 0.06)), Vector3(0.1, 0.05, 0.22), 0.008)
		var head := Vector3(0, y1 - 0.06, lead.call(y1) - 0.05)
		b.tube(dark, [head, head + Vector3(0, 0.02, 0.35), Vector3(0, DECK + 0.86, -2.2)], [0.045, 0.04, 0.032], 6, 1.0, 1.0, null, 0.0, false, true, true)
		# a hatch abaft the mast
		var hz := -1.15
		b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, DECK + 0.09, hz)), Vector3(0.8, 0.18, 0.66), 0.02)
		b.box(WVessels.mat("planks", Color(0.9, 0.84, 0.76)), Transform3D(Basis.IDENTITY, Vector3(0, DECK + 0.2, hz)), Vector3(0.74, 0.05, 0.6), 0.015)
		for x in [-0.2, 0.2]:
			b.box(iron, Transform3D(Basis.IDENTITY, Vector3(x, DECK + 0.23, hz - 0.29)), Vector3(0.06, 0.012, 0.1), 0.003)
	else:
		# The steering oar on the right-hand quarter (boat space -x; +z is forward), pivoting on a boss, with its
		# tiller across to the helm
		var sd := -1.0
		var u := -0.86
		var pv := _mirror(hull_p(L, u, 0.92), sd)
		var nrm := _mirror(hull_n(L, u, 0.92), sd)
		var boss := pv + nrm * 0.12
		b.box(dark, Transform3D(Basis(Vector3.UP, atan2(nrm.x, nrm.z)), boss - nrm * 0.04), Vector3(0.22, 0.26, 0.16), 0.03)
		var top := boss + Vector3(sd * 0.02, 0.75, 0.15)
		var blade_top := boss + Vector3(sd * 0.1, -0.7, -0.45)
		var blade_bot := boss + Vector3(sd * 0.14, -1.35, -0.85)
		b.tube(dark, [top, boss + Vector3(sd * 0.03, 0, 0), blade_top], [0.055, 0.06, 0.055], 7, 1.0, 1.0, null, 0.0, false, true)
		var ax := (blade_bot - blade_top).normalized()
		b.beam(dark, blade_top - ax * 0.05, blade_bot, 0.34, 0.06, Vector3.RIGHT, 0.02)
		b.tube(dark, [top + Vector3(0, -0.06, 0), top + Vector3(-sd * 0.75, -0.12, 0.05)], [0.035, 0.03], 6, 1.0, 1.0, null, 0.0, false, true, true)
		var rope_a := boss + Vector3(sd * 0.05, 0.02, 0)
		_rope(b, [rope_a + Vector3(0, 0.05, 0.03), rope_a + Vector3(-sd * 0.08, 0.1, 0.1), pv + Vector3(-sd * 0.06, 0.2, 0.08)], 0.02)
	# cleats along the rails, and the chain plates the shrouds are set up to
	for side in [-1.0, 1.0]:
		for z in ([-1.6, 1.9] if kind == "sloop" else [-3.4, 3.6]):
			var uu := _u_at(L, z)
			var g := hull_p(L, uu, 1.0) - hull_n(L, uu, 1.0) * (SKIN + 0.1)
			_cleat(b, Vector3(side * g.x, g.y - 0.2, g.z), Vector3.BACK, Vector3(-side, 0, 0))
		for z in _shroud_z(L, kind):
			var uu := _u_at(L, z)
			var n := _mirror(hull_n(L, uu, 1.0), side)
			var top := _mirror(hull_p(L, uu, 1.0), side) + n * 0.03
			var tb := float(ns - 1) / ns * 0.98
			var bot := _mirror(hull_p(L, uu, tb), side) + n * (LAP + 0.03)
			b.beam(iron, bot, top + Vector3(0, 0.22, 0) + n * 0.03, 0.05, 0.015, n, 0.003)
			_deadeye(b, top + Vector3(0, 0.24, 0) + n * 0.04, n)


## What goes aboard with the mast: the oars (the longboat), the swivel gun, the stern lantern, and the gear on deck.
static func _outfit(b: WProps.Builder, L: Dictionary, kind: String) -> void:
	var dark := WVessels.mat("planks", WVessels.DARKWOOD)
	if kind == "sloop":
		_coil_on(b, Vector3(0.62, DECK, 1.55), 0.26)
		_coil_on(b, Vector3(-0.55, DECK, -2.05), 0.2)
		_bucket_on(b, Vector3(0.6, DECK, -1.75))
		_anchor(b, Vector3(-0.42, DECK + 0.02, 2.35), 0.35)
		_cask(b, Vector3(-0.55, DECK + 0.2, -0.45), 0.2, 0.5)
		_swivel(b, Vector3(0, DECK, 2.62), DECK + 0.95, Vector3.BACK)
		_lantern_post(b, Vector3(-0.72, DECK, -2.55), LAMP_AT.sloop)
	else:
		# The oars, five a side, resting out over the tholes with their blades feathered above the water
		for side in [-1.0, 1.0]:
			for i in 5:
				var z := lerpf(-2.95, 2.75, float(i) / 4.0)
				var uu := _u_at(L, z)
				var g := hull_p(L, uu, 1.0)
				var th := Vector3(side * (g.x - 0.03), g.y + 0.1, g.z)
				var hand := Vector3(side * 0.3, DECK + 0.62, z + 0.12)
				var tip := Vector3(side * (g.x + 2.75), WATERLINE + 0.22, z - 0.35)
				var d := (tip - th).normalized()
				b.tube(dark, [hand, th, tip - d * 0.6], [0.04, 0.036, 0.03], 6, 1.0, 1.0, null, 0.0, false, true, true)
				b.beam(WVessels.mat("planks", Color(0.86, 0.8, 0.72)), tip - d * 0.72, tip, 0.15, 0.025, Vector3.UP, 0.008)
				for dz in [-0.07, 0.07]:
					b.tube(dark, [Vector3(side * (g.x - 0.03), g.y + 0.05, g.z + dz), Vector3(side * (g.x - 0.03), g.y + 0.2, g.z + dz)], [0.02, 0.016], 5, 1.0, 1.0, null, 0.0, false, true)
		# cargo lashed amidships, coils, a bucket, the anchor in the bow, and the swivel on the right-hand rail
		_cask(b, Vector3(-0.27, DECK + 0.2, -1.4), 0.2, 0.5)
		_cask(b, Vector3(0.27, DECK + 0.2, -1.4), 0.2, 0.5)
		b.box(WVessels.mat("planks", Color(0.8, 0.7, 0.58)), Transform3D(Basis(Vector3.UP, 0.08), Vector3(0, DECK + 0.24, 2.35)), Vector3(0.62, 0.48, 0.5), 0.02)
		_line(b, Vector3(-0.33, DECK + 0.49, 2.2), Vector3(0.33, DECK + 0.49, 2.25), 0.014)
		_coil_on(b, Vector3(0.0, DECK, 3.75), 0.24)
		_coil_on(b, Vector3(0.55, DECK, -3.2), 0.2)
		_bucket_on(b, Vector3(-0.55, DECK, -3.05))
		_anchor(b, Vector3(0.0, DECK + 0.02, 3.2), 0.0)
		var gz := -0.6
		var gg := hull_p(L, _u_at(L, gz), 1.0)
		_swivel(b, Vector3(-(gg.x - 0.05), gg.y + 0.07, gz), gg.y + 0.55, Vector3(-1, 0, 0.15))
		_lantern_post(b, Vector3(0.72, DECK, -3.75), LAMP_AT.longboat)


## The station u whose keel-line z is nearest z (z at the sheer, near enough for fittings).
static func _u_at(L: Dictionary, z: float) -> float:
	return clampf(z / float(L.fore), 0.0, 1.0) if z >= 0.0 else clampf(z / -float(L.aft), -1.0, 0.0)


static func _shroud_z(L: Dictionary, kind: String) -> Array:
	var mz: float = L.mast_z
	return [mz - 0.35, mz - 0.95] if kind == "sloop" else [mz - 0.3, mz - 0.9, mz - 1.5]


static func _coil_on(b: WProps.Builder, p: Vector3, r: float) -> void:
	var rope := WVessels.mat("rope", Color.WHITE, 1.0)
	for i in 3:
		var rr := r - i * 0.035
		var ring: Array = []
		var rad: Array = []
		for k in 17:
			var a := TAU * float(k) / 16.0
			ring.append(p + Vector3(cos(a) * rr, 0.025 + i * 0.045, sin(a) * rr))
			rad.append(0.025)
		b.tube(rope, ring, rad, 5, 1.0, 0.9)


static func _bucket_on(b: WProps.Builder, p: Vector3) -> void:
	_copy(b, WProps.mesh("wooden_bucket_01"), Transform3D(Basis(Vector3.UP, 0.6), p))


# ------------------------------------------------------------------ the mast and rigging (and the oars, above)

static func _mast(b: WProps.Builder, L: Dictionary, kind: String) -> void:
	var dark := WVessels.mat("planks", WVessels.DARKWOOD)
	var iron := WVessels.mat("iron")
	var mz: float = L.mast_z
	var top: float = L.mast_top
	var h := top - DECK
	# the mast, tapering, with its partners on the deck and a cap and truck at its head
	b.lathe(dark, Transform3D(Basis.IDENTITY, Vector3(0, DECK, mz)), [Vector2(0.135, 0.0), Vector2(0.125, 0.4), Vector2(0.11, h * 0.6),
		Vector2(0.085, h - 0.05), Vector2(0.0, h)], 10, 1.0, 1.0)
	b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, DECK + 0.06, mz)), Vector3(0.42, 0.12, 0.42), 0.03)
	for f in [0.18, 0.5]:
		b.lathe(iron, Transform3D(Basis.IDENTITY, Vector3(0, DECK + h * f, mz)), [Vector2(0.13 - f * 0.03, 0.0), Vector2(0.13 - f * 0.03, 0.05)], 10)
	var head := Vector3(0, top - 0.55, mz)
	b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, top - 0.42, mz)), Vector3(0.24, 0.1, 0.28), 0.02)
	b.lathe(dark, Transform3D(Basis.IDENTITY, Vector3(0, top - 0.02, mz)), [Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.11, 0.05), Vector2(0.09, 0.1), Vector2(0.0, 0.1)], 10)
	# the shrouds, set up with deadeyes and lanyards to the chain plates; the stays to the stem (and stern post)
	for side in [-1.0, 1.0]:
		for z in _shroud_z(L, kind):
			var uu := _u_at(L, z)
			var n := _mirror(hull_n(L, uu, 1.0), side)
			var low := _mirror(hull_p(L, uu, 1.0), side) + Vector3(0, 0.24, 0) + n * 0.04
			var up_eye := low + Vector3(0, 0.26, 0) + (head - low).normalized() * 0.02
			_deadeye(b, up_eye, n)
			for dx in [-0.035, 0.035]:
				_line(b, low + Vector3(0, 0.0, dx), up_eye + Vector3(0, 0, dx), 0.008)
			_line(b, up_eye + Vector3(0, 0.05, 0), head + Vector3(side * 0.08, 0, 0), 0.02)
	var stem_head := hull_p(L, 1.0, 1.0) + Vector3(0, 0.12, 0.02)
	_line(b, stem_head, head + Vector3(0, 0.1, 0.1), 0.022)
	if kind == "longboat":
		var stern_head := hull_p(L, -1.0, 1.0) + Vector3(0, 0.12, -0.02)
		_line(b, stern_head, head + Vector3(0, 0.1, -0.1), 0.02)
		# the halyard down the mast to its cleat
		_line(b, Vector3(0.14, top - 0.5, mz), Vector3(0.14, DECK + 0.6, mz), 0.014)
		_cleat(b, Vector3(0.14, DECK + 0.5, mz + 0.14), Vector3.UP, Vector3(0, 0, 1))
	else:
		# the throat and peak halyards, down the mast to their cleats
		for s in [-1.0, 1.0]:
			_line(b, Vector3(s * 0.13, top - 0.5, mz - 0.05), Vector3(s * 0.13, DECK + 0.65, mz), 0.013)
			_cleat(b, Vector3(s * 0.135, DECK + 0.55, mz), Vector3.UP, Vector3(s, 0, 0))
	# a block at the masthead the halyards run through
	b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, top - 0.6, mz - 0.14)), Vector3(0.09, 0.16, 0.07), 0.02)
	_outfit(b, L, kind)


# ------------------------------------------------------------------ the sail, in the sail's own node (SAIL_AT)

## The boom (the sloop) or the yard (the longboat): it swings with the sail but is not drawn up with it.
static func _spar(b: WProps.Builder, kind: String) -> void:
	var dark := WVessels.mat("planks", WVessels.DARKWOOD)
	if kind == "sloop":
		b.tube(dark, [Vector3(0, 0, -0.14), Vector3(0, 0, -1.4), Vector3(0, 0, -2.72)], [0.065, 0.07, 0.05], 8, 1.0, 1.0, null, 0.0, false, true, true)
		for s in [-1.0, 1.0]:
			b.beam(dark, Vector3(s * 0.08, 0, -0.18), Vector3(s * 0.08, 0, 0.06), 0.03, 0.09, Vector3.UP, 0.008)
	else:
		b.tube(dark, [Vector3(-2.65, 0.05, 0), Vector3(-1.2, 0.0, 0), Vector3(0, -0.01, 0), Vector3(1.2, 0.0, 0), Vector3(2.65, 0.05, 0)],
			[0.045, 0.07, 0.08, 0.07, 0.045], 8, 1.0, 1.0, null, 0.0, false, true, true)
		_line(b, Vector3(-0.1, 0.05, -0.09), Vector3(0.1, 0.05, -0.09), 0.02)


static func _sail_mat(kind: String, tint: Color) -> Material:
	var k := kind + tint.to_html()
	if _sail_m.has(k):
		return _sail_m[k]
	var m: ORMMaterial3D = WVessels.mat("sailcloth", tint, 0.8).duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sail_m[k] = m
	return m


## The cloth: a patch of quads between four corners, bellied by the wind. For the longboat the cloth runs in
## vertical cloths, every other one dyed; the sloop's is plain and grey, with one patch.
static func _sail(b: WProps.Builder, L: Dictionary, kind: String) -> void:
	var c0: Vector3
	var c1: Vector3
	var c2: Vector3
	var c3: Vector3
	var belly: Vector3
	if kind == "sloop":
		c0 = Vector3(0, 0.08, -0.22)     # tack
		c1 = Vector3(0, 0.08, -2.62)     # clew
		c2 = Vector3(0, 5.0, -2.45)      # peak
		c3 = Vector3(0, 3.55, -0.22)     # throat
		belly = Vector3(0.32, 0, 0)
	else:
		c0 = Vector3(-2.35, -3.45, 0.06)
		c1 = Vector3(2.35, -3.45, 0.06)
		c2 = Vector3(2.5, -0.08, 0.1)
		c3 = Vector3(-2.5, -0.08, 0.1)
		belly = Vector3(0, 0, 0.42)
	var plain := _sail_mat(kind, L.cloth)
	var dyed := _sail_mat(kind, Color(0.72, 0.28, 0.2))
	var na := 12
	var nb := 10
	var grid: Array = []
	for i in na + 1:
		var row: Array = []
		var a := float(i) / na
		for j in nb + 1:
			var c := float(j) / nb
			var p := c0.lerp(c1, a).lerp(c3.lerp(c2, a), c)
			row.append(p + belly * sin(a * PI) * sin(c * PI * 0.9 + 0.15))
		grid.append(row)
	var nrm: Vector3 = (c1 - c0).cross(c3 - c0).normalized()
	for i in na:
		var m: Material = plain
		if kind == "longboat" and (i / 2) % 2 == 1:
			m = dyed
		for j in nb:
			var p: Array = [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
			var n: Vector3 = ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[3] as Vector3) - (p[0] as Vector3)).normalized()
			if n.dot(nrm) < 0.0:
				n = -n
			b.quad(m, p, [Vector2(float(i) / na, float(j) / nb), Vector2(float(i + 1) / na, float(j) / nb), Vector2(float(i + 1) / na, float(j + 1) / nb), Vector2(float(i) / na, float(j + 1) / nb)], n)
	# the bolt rope round its edges, and a row of reef points across it
	var edge: Array = []
	for i in na + 1:
		edge.append(grid[i][0])
	for j in range(1, nb + 1):
		edge.append(grid[na][j])
	for i in range(na - 1, -1, -1):
		edge.append(grid[i][nb])
	for j in range(nb - 1, -1, -1):
		edge.append(grid[0][j])
	_rope(b, edge, 0.022)
	var rj := 2
	for i in range(1, na):
		var p: Vector3 = grid[i][rj]
		var n := (grid[i][rj + 1] as Vector3 - p).cross(grid[i + 1][rj] as Vector3 - p).normalized()
		for s in [-1.0, 1.0]:
			_rope(b, [p + n * s * 0.01, p + n * s * 0.06 + Vector3(0, -0.14, 0)], 0.007)
	if kind == "sloop":
		# a patch sewn on, and the gaff along its head with its jaws on the mast
		var pc: Vector3 = grid[7][6]
		b.box(_sail_mat(kind, Color(0.7, 0.66, 0.58)), Transform3D(Basis.IDENTITY, pc + belly.normalized() * 0.012), Vector3(0.01, 0.55, 0.5), 0.0)
		var dark := WVessels.mat("planks", WVessels.DARKWOOD)
		b.tube(dark, [c3 + Vector3(0, 0.05, 0.08), c3.lerp(c2, 0.5) + Vector3(0, 0.07, 0), c2 + (c2 - c3).normalized() * 0.15 + Vector3(0, 0.05, 0)], [0.055, 0.055, 0.04], 8, 1.0, 1.0, null, 0.0, false, true, true)
		for s in [-1.0, 1.0]:
			b.beam(dark, c3 + Vector3(s * 0.08, 0.05, 0.04), c3 + Vector3(s * 0.08, 0.02, 0.28), 0.03, 0.08, Vector3.UP, 0.008)


# ------------------------------------------------------------------ the cradle it is built on

static func _cradle(b: WProps.Builder, L: Dictionary) -> void:
	var dark := WVessels.mat("planks", WVessels.DARKWOOD * 0.9)
	var pale := WVessels.mat("planks", Color(0.8, 0.72, 0.62))
	var ground := -WBoat.STOCKS_LIFT
	for u in [-0.5, 0.0, 0.5]:
		var kp := hull_p(L, u, 0.0)
		var z := kp.z
		# a sleeper on the ground, the keel blocks stacked to the keel, and a shore to each bilge
		b.box(dark, Transform3D(Basis(Vector3.UP, 0.03), Vector3(0, ground + 0.08, z)), Vector3(2.6, 0.16, 0.3), 0.02)
		var kb := kp.y - 0.14
		var hgt := kb - (ground + 0.16)
		if hgt > 0.02:
			var nb := maxi(1, int(round(hgt / 0.14)))
			for i in nb:
				var y0 := ground + 0.16 + hgt * float(i) / nb
				b.box(pale if i % 2 == 0 else dark, Transform3D(Basis(Vector3.UP, 0.05 * (i % 2)), Vector3(0, y0 + hgt / nb * 0.5, z)),
					Vector3(0.5, hgt / nb - 0.005, 0.3), 0.015)
		for side in [-1.0, 1.0]:
			var hp := _mirror(hull_p(L, u, 0.38) + hull_n(L, u, 0.38) * (LAP + 0.02), side)
			var foot := Vector3(side * 1.55, ground + 0.16, hp.z)
			b.beam(pale, foot, hp, 0.12, 0.12, Vector3.BACK, 0.015)
			b.box(dark, Transform3D(Basis.IDENTITY, Vector3(side * 1.55, ground + 0.2, hp.z)), Vector3(0.24, 0.09, 0.32), 0.015)
