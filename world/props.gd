class_name WProps
extends RefCounted
## The prop kit: the small things of the waste drawn in code (art bible, sections 4 and 6), in place of the
## photographed scans they once were. Barrels and drums, cans, sacks, crates, a jerrycan, a tyre and a wheel rim,
## a bucket, a basket and a lantern; the land's stones; dead trunks, branches, stumps and roots. Each is drawn
## once, at the size its scan stood at (so every place that sets one down, and scales it, keeps its look), as one
## mesh with a surface for each material, and shared by every copy.
##
## The pictures are the prop kit's own (tools/make_props.py) and the vessel kit's (tools/make_vessels.py): painted,
## with their material, a break-up of value, and wear. Builder is the shared hand the trees, the furniture, the
## raft and the shrine draw with too.

const TEX := "res://assets/textures/props/%s_%s.png"
## The prop kit's own looks; any other look is the vessel kit's (WVessels.mat).
const OWN := ["bark", "deadwood", "needles", "stone", "rubber", "wicker", "paint_blue", "paint_red", "paint_olive", "rust", "oak",
	"paintwood", "linen", "paper", "cork"]
## How many metres one tile covers, for the looks laid on in a piece's own space.
const TILE := {"stone": 2.0, "wicker": 0.5, "paint_blue": 1.0, "paint_red": 1.0, "paint_olive": 1.0, "rust": 1.0, "oak": 1.0, "paintwood": 1.0, "linen": 0.5}
## Looks laid on by the drawn piece's own UVs (u round it, v along it), not in its space.
const ON_UV := ["bark", "deadwood", "needles", "rubber", "paper", "cork"]

static var _mats := {}
static var _plain := {}
static var _meshes := {}


## The material for a look, tinted (white: as painted). tile scales the tile of the looks laid on in space.
static func mat(look: String, tint := Color.WHITE, tile := 1.0) -> Material:
	if not look in OWN:
		return WVessels.mat(look, tint, tile)
	var k := "%s|%s|%.2f" % [look, tint.to_html(), tile]
	if _mats.has(k):
		return _mats[k]
	var m := ORMMaterial3D.new()
	m.albedo_texture = load(TEX % [look, "albedo"])
	m.normal_enabled = true
	m.normal_texture = load(TEX % [look, "normal"])
	m.orm_texture = load(TEX % [look, "orm"])
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if look == "needles":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP   # light through and round a crown, not black under it
		m.normal_scale = 0.4
	elif not look in ON_UV:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE / (float(TILE.get(look, 1.0)) * tile)
	_mats[k] = m
	return m


## A plain material, for what is smaller than a hand (a round, a lantern's glass).
static func plain(c: Color, rough := 0.6, metal := 0.0, glass := false) -> StandardMaterial3D:
	var k := "%s|%.2f|%.2f|%s" % [c.to_html(), rough, metal, glass]
	if _plain.has(k):
		return _plain[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if glass:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_plain[k] = m
	return m


## Lets every drawn prop, tree, piece of furniture and their materials go (on quit), so the exit reports no leaks.
static func release() -> void:
	_mats.clear()
	_plain.clear()
	_meshes.clear()
	Builder._icos.clear()
	WTrees._kinds.clear()
	WFurniture._meshes.clear()
	WFurniture._rug_m.clear()
	WBoat._raft = null
	WBoatMesh.release()
	WBuilder._shrine = null
	WSmoke._baked.clear()


# ------------------------------------------------------------------ the builder

## Fills a mesh primitive by primitive, a surface for each material. Every primitive is placed by a transform;
## its UVs are its own (round and along it) or, for a box or a stone, laid from its faces in metres.
class Builder:
	var _st := {}
	var _mat := {}
	var _order: Array = []

	func _s(m: Material) -> SurfaceTool:
		var k := m.get_instance_id()
		if not _st.has(k):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			_st[k] = s
			_mat[k] = m
			_order.append(k)
		return _st[k]

	## One triangle with its own normals, turned to face the way they point.
	func tri(m: Material, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, na: Vector3, nb: Vector3, nc: Vector3) -> void:
		var g := (b - a).cross(c - a)
		if g.length_squared() < 1e-14:
			return
		if g.dot(na + nb + nc) < 0.0:
			var t := b; b = c; c = t
			var tu := ub; ub = uc; uc = tu
			var tn := nb; nb = nc; nc = tn
		var s := _s(m)
		s.set_normal(na); s.set_uv(ua); s.add_vertex(a)
		s.set_normal(nc); s.set_uv(uc); s.add_vertex(c)
		s.set_normal(nb); s.set_uv(ub); s.add_vertex(b)

	## A flat quad (p0..p3 round its edge), facing `out`.
	func quad(m: Material, p: Array, uv: Array, out: Vector3) -> void:
		var n := out.normalized()
		tri(m, p[0], p[1], p[2], uv[0], uv[1], uv[2], n, n, n)
		tri(m, p[0], p[2], p[3], uv[0], uv[2], uv[3], n, n, n)

	## A flat triangle laid from its face in metres (the box and the stone's UVs).
	func ftri(m: Material, a: Vector3, b: Vector3, c: Vector3, out := Vector3.ZERO) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-14:
			return
		n = n.normalized()
		if out != Vector3.ZERO and n.dot(out) < 0.0:
			n = -n
		tri(m, a, b, c, _fuv(a, n), _fuv(b, n), _fuv(c, n), n, n, n)

	static func _fuv(p: Vector3, n: Vector3) -> Vector2:
		var an := n.abs()
		if an.x >= an.y and an.x >= an.z:
			return Vector2(p.z, -p.y)
		if an.y >= an.z:
			return Vector2(p.x, p.z)
		return Vector2(p.x, -p.y)

	## A box with its edges cut off (so every edge catches the light), placed by xf; bev is the cut.
	func box(m: Material, xf: Transform3D, size: Vector3, bev := 0.01) -> void:
		var h := size * 0.5
		bev = minf(bev, minf(h.x, minf(h.y, h.z)) * 0.45)
		var inset := h - Vector3(bev, bev, bev)
		for tt in WTownKit.Mesher._cb_template():
			var t: Array = []
			for cn in tt:
				var sv: Vector3 = cn[0]
				var full: Array = cn[1]
				t.append(Vector3(sv.x * (h.x if full[0] else inset.x), sv.y * (h.y if full[1] else inset.y), sv.z * (h.z if full[2] else inset.z)))
			var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
			var n: Vector3 = ((t[1] as Vector3) - t[0]).cross((t[2] as Vector3) - t[0])
			if n.dot(mid) < 0.0:
				n = -n
			var wn := (xf.basis * n).normalized()
			var a: Vector3 = xf * (t[0] as Vector3)
			var b: Vector3 = xf * (t[1] as Vector3)
			var c: Vector3 = xf * (t[2] as Vector3)
			tri(m, a, b, c, _fuv(a, wn), _fuv(b, wn), _fuv(c, wn), wn, wn, wn)

	## A box from a to b (its long axis), w wide and d deep (d along `up`, if given).
	func beam(m: Material, a: Vector3, b: Vector3, w: float, d: float, up := Vector3.UP, bev := 0.008) -> void:
		var ax := b - a
		var y := ax.normalized()
		var x := up.cross(y)
		if x.length_squared() < 1e-6:
			x = Vector3.RIGHT.cross(y)
		x = x.normalized()
		var z := x.cross(y).normalized()
		box(m, Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(w, ax.length(), d), bev)

	## A turned shape round the y axis (placed by xf): prof is [radius, height] from the bottom up. seg sides;
	## u runs round it u_wrap times, v up its profile, one per v_m metres. Caps close the ends at the axis.
	func lathe(m: Material, xf: Transform3D, prof: Array, seg := 16, u_wrap := 1.0, v_m := 1.0, cap_bot := false, cap_top := false, a0 := 0.0, a1 := TAU) -> void:
		var n := prof.size()
		if n < 2:
			return
		var sn: Array = []   # each segment's normal in the profile plane (r, y)
		var vs: Array = [0.0]
		for i in n - 1:
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[i + 1]
			var d := p1 - p0
			sn.append(Vector2(d.y, -d.x).normalized() if d.length() > 1e-6 else Vector2.ZERO)
			vs.append(float(vs[i]) + d.length() / v_m)
		var full := absf(a1 - a0 - TAU) < 1e-4
		for i in n - 1:
			var s0: Vector2 = sn[i]
			if s0 == Vector2.ZERO:
				continue
			# smooth across a gentle bend, sharp across a crease
			var na := s0
			var nb := s0
			if i > 0 and sn[i - 1] != Vector2.ZERO and (sn[i - 1] as Vector2).dot(s0) > 0.7:
				na = ((sn[i - 1] as Vector2) + s0).normalized()
			if i < n - 2 and sn[i + 1] != Vector2.ZERO and (sn[i + 1] as Vector2).dot(s0) > 0.7:
				nb = ((sn[i + 1] as Vector2) + s0).normalized()
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[i + 1]
			for j in seg:
				var t0 := float(j) / seg
				var t1 := float(j + 1) / seg
				var c0 := Vector3(cos(lerpf(a0, a1, t0)), 0, sin(lerpf(a0, a1, t0)))
				var c1 := Vector3(cos(lerpf(a0, a1, t1)), 0, sin(lerpf(a0, a1, t1)))
				var q := [c0 * p0.x + Vector3(0, p0.y, 0), c1 * p0.x + Vector3(0, p0.y, 0), c1 * p1.x + Vector3(0, p1.y, 0), c0 * p1.x + Vector3(0, p1.y, 0)]
				var nn := [c0 * na.x + Vector3(0, na.y, 0), c1 * na.x + Vector3(0, na.y, 0), c1 * nb.x + Vector3(0, nb.y, 0), c0 * nb.x + Vector3(0, nb.y, 0)]
				var uv := [Vector2(t0 * u_wrap, -vs[i]), Vector2(t1 * u_wrap, -vs[i]), Vector2(t1 * u_wrap, -vs[i + 1]), Vector2(t0 * u_wrap, -vs[i + 1])]
				var w: Array = []
				var wn: Array = []
				for k in 4:
					w.append(xf * (q[k] as Vector3))
					wn.append((xf.basis * (nn[k] as Vector3)).normalized())
				tri(m, w[0], w[1], w[2], uv[0], uv[1], uv[2], wn[0], wn[1], wn[2])
				tri(m, w[0], w[2], w[3], uv[0], uv[2], uv[3], wn[0], wn[2], wn[3])
		if not full:
			return
		for e in [[cap_bot, 0, -1.0], [cap_top, n - 1, 1.0]]:
			if not e[0]:
				continue
			var p: Vector2 = prof[int(e[1])]
			if p.x < 1e-5:
				continue
			var up := (xf.basis * Vector3(0, float(e[2]), 0)).normalized()
			var c := xf * Vector3(0, p.y, 0)
			for j in seg:
				var t0 := float(j) / seg * TAU
				var t1 := float(j + 1) / seg * TAU
				var a := xf * Vector3(cos(t0) * p.x, p.y, sin(t0) * p.x)
				var b := xf * Vector3(cos(t1) * p.x, p.y, sin(t1) * p.x)
				var ua := Vector2(cos(t0), sin(t0)) * p.x / v_m
				var ub := Vector2(cos(t1), sin(t1)) * p.x / v_m
				tri(m, c, a, b, Vector2.ZERO, ua, ub, up, up, up)

	## A tube along pts (radii at each), its rings kept square to the run (parallel frames). seg sides; u round it
	## u_wrap times, v along it one per v_m metres. bumps roughens the rings (a branch, a root); closed joins the
	## last point to the first (a hoop, a tyre). cap_end closes the last ring to a point (a broken or cut end).
	func tube(m: Material, pts: Array, radii: Array, seg := 6, u_wrap := 1.0, v_m := 1.0, rr: RandomNumberGenerator = null, bumps := 0.0, closed := false, cap_end := false, cap_start := false) -> void:
		var n := pts.size()
		if n < 2:
			return
		var tans: Array = []
		for i in n:
			var t: Vector3
			if closed:
				t = (pts[(i + 1) % n] as Vector3) - (pts[(i - 1 + n) % n] as Vector3)
			elif i == 0:
				t = (pts[1] as Vector3) - (pts[0] as Vector3)
			elif i == n - 1:
				t = (pts[n - 1] as Vector3) - (pts[n - 2] as Vector3)
			else:
				t = (pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)
			tans.append(t.normalized())
		var t0: Vector3 = tans[0]
		var nrm := t0.cross(Vector3.UP if absf(t0.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
		var rings: Array = []
		var rnorm: Array = []
		var vv: Array = []
		var acc := 0.0
		var count := n + (1 if closed else 0)
		for i in count:
			var ii := i % n
			var t: Vector3 = tans[ii]
			if i > 0:
				nrm = (nrm - t * nrm.dot(t)).normalized()
				acc += ((pts[ii] as Vector3) - (pts[(i - 1) % n] as Vector3)).length()
			var bi := t.cross(nrm).normalized()
			var ring: Array = []
			var rn: Array = []
			for j in seg + 1:
				var a := float(j % seg) / seg * TAU
				var d := nrm * cos(a) + bi * sin(a)
				var r: float = float(radii[ii])
				if rr != null and bumps > 0.0 and j < seg:
					r *= 1.0 + rr.randf_range(-bumps, bumps)
				ring.append((pts[ii] as Vector3) + d * r)
				rn.append(d)
			if rr != null and bumps > 0.0:
				ring[seg] = ring[0]
			rings.append(ring)
			rnorm.append(rn)
			vv.append(acc / v_m)
		for i in count - 1:
			for j in seg:
				var u0 := float(j) / seg * u_wrap
				var u1 := float(j + 1) / seg * u_wrap
				var a: Vector3 = rings[i][j]
				var b: Vector3 = rings[i][j + 1]
				var c: Vector3 = rings[i + 1][j + 1]
				var d: Vector3 = rings[i + 1][j]
				var na: Vector3 = rnorm[i][j]
				var nb: Vector3 = rnorm[i][j + 1]
				var nc: Vector3 = rnorm[i + 1][j + 1]
				var nd: Vector3 = rnorm[i + 1][j]
				tri(m, a, b, c, Vector2(u0, -vv[i]), Vector2(u1, -vv[i]), Vector2(u1, -vv[i + 1]), na, nb, nc)
				tri(m, a, c, d, Vector2(u0, -vv[i]), Vector2(u1, -vv[i + 1]), Vector2(u0, -vv[i + 1]), na, nc, nd)
		if closed:
			return
		for e in [[cap_start, 0, -1.0], [cap_end, count - 1, 1.0]]:
			if not e[0]:
				continue
			var i: int = e[1]
			var tip: Vector3 = (pts[i] as Vector3) + (tans[i] as Vector3) * float(e[2]) * float(radii[i]) * 0.8
			var tn: Vector3 = (tans[i] as Vector3) * float(e[2])
			for j in seg:
				var a: Vector3 = rings[i][j]
				var b: Vector3 = rings[i][j + 1]
				var na: Vector3 = ((rnorm[i][j] as Vector3) + tn).normalized()
				var nb: Vector3 = ((rnorm[i][j + 1] as Vector3) + tn).normalized()
				tri(m, a, b, tip, Vector2(float(j) / seg * u_wrap, -vv[i]), Vector2(float(j + 1) / seg * u_wrap, -vv[i]), Vector2((j + 0.5) / seg * u_wrap, -vv[i] - 0.1), na, nb, tn)

	## A stone: a ball broken by flat cuts (the planes a stone splits along), roughened, and stretched to size, its
	## foot at y = 0 (sunk by `sink` of its height), its middle over the origin. cuts: how many planes; round: how
	## much of the ball's roundness the cuts leave (0 sharp, 1 smooth).
	func stone(m: Material, xf: Transform3D, size: Vector3, rr: RandomNumberGenerator, cuts := 8, round := 0.3, sub := 2, sink := 0.0, flat := 0.3) -> void:
		var ico := _ico(sub)
		var vs: PackedVector3Array = ico[0]
		var fs: PackedInt32Array = ico[1]
		var planes: Array = []
		for i in cuts:
			var pn := Vector3(rr.randf_range(-1, 1), rr.randf_range(-0.6, 1), rr.randf_range(-1, 1)).normalized()
			planes.append([pn, rr.randf_range(0.55, 0.85)])
		for i in vs.size():
			var p := vs[i]
			var q := p
			for pl in planes:
				var over := q.dot(pl[0]) - float(pl[1])
				if over > 0.0:
					q -= (pl[0] as Vector3) * over
			q = q.lerp(p * 0.8, round * 0.5)
			q *= 1.0 + rr.randf_range(-0.03, 0.03)
			if q.y < -1.0 + flat * 2.0 * 0.5:
				q.y = lerpf(q.y, -1.0 + flat, 0.7)
			vs[i] = q
		# fitted to the size: foot on y = 0
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for p in vs:
			lo = lo.min(p)
			hi = hi.max(p)
		var span := (hi - lo).max(Vector3.ONE * 1e-4)
		for i in vs.size():
			var p := (vs[i] - lo) / span
			vs[i] = Vector3((p.x - 0.5) * size.x, (p.y - sink) * size.y, (p.z - 0.5) * size.z)
		# smooth normals, from the faces about each corner
		var nr := PackedVector3Array()
		nr.resize(vs.size())
		for f in range(0, fs.size(), 3):
			var a := vs[fs[f]]
			var b := vs[fs[f + 1]]
			var c := vs[fs[f + 2]]
			var fn := (b - a).cross(c - a)
			if fn.dot((a + b + c) / 3.0 - Vector3(0, size.y * (0.5 - sink), 0)) < 0.0:
				fn = -fn
			for k in 3:
				nr[fs[f + k]] += fn
		for f in range(0, fs.size(), 3):
			var p: Array = []
			var nn: Array = []
			var uv: Array = []
			var fn := (vs[fs[f + 1]] - vs[fs[f]]).cross(vs[fs[f + 2]] - vs[fs[f]]).normalized()
			for k in 3:
				var wp: Vector3 = xf * vs[fs[f + k]]
				var sn := nr[fs[f + k]].normalized()
				# a crease where the cut meets the ball keeps the cut's own face
				var vn := (xf.basis * (sn if sn.dot(fn) > 0.8 or sn.dot(-fn) > 0.8 else (sn + fn * signf(sn.dot(fn))).normalized())).normalized()
				p.append(wp)
				nn.append(vn)
				uv.append(_fuv(wp, vn))
			tri(m, p[0], p[1], p[2], uv[0], uv[1], uv[2], nn[0], nn[1], nn[2])

	static var _icos := {}

	static func _ico(sub: int) -> Array:
		if _icos.has(sub):
			return [(_icos[sub][0] as PackedVector3Array).duplicate(), _icos[sub][1]]
		var t := (1.0 + sqrt(5.0)) / 2.0
		var v: Array = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
		for i in v.size():
			v[i] = (v[i] as Vector3).normalized()
		var f: Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
			3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
		for s in sub:
			var mid := {}
			var nf: Array = []
			for i in range(0, f.size(), 3):
				var ids: Array = []
				for e in [[f[i], f[i + 1]], [f[i + 1], f[i + 2]], [f[i + 2], f[i]]]:
					var key := Vector2i(mini(e[0], e[1]), maxi(e[0], e[1]))
					if not mid.has(key):
						mid[key] = v.size()
						v.append(((v[e[0]] as Vector3) + (v[e[1]] as Vector3)).normalized())
					ids.append(mid[key])
				nf.append_array([f[i], ids[0], ids[2], f[i + 1], ids[1], ids[0], f[i + 2], ids[2], ids[1], ids[0], ids[1], ids[2]])
			f = nf
		var pv := PackedVector3Array(v)
		var pf := PackedInt32Array(f)
		_icos[sub] = [pv, pf]
		return [pv.duplicate(), pf]

	## A rounded block (a sack, a pillow, a mattress): a ball pushed out toward its box by `square` (0 a ball, 1
	## nearly a box), sagging a little; laid from its faces like a box.
	func pillow(m: Material, xf: Transform3D, size: Vector3, square := 0.7, rr: RandomNumberGenerator = null, sag := 0.0) -> void:
		var ico := _ico(3)
		var vs: PackedVector3Array = ico[0]
		var fs: PackedInt32Array = ico[1]
		var e := lerpf(1.0, 0.18, square)
		for i in vs.size():
			var p := vs[i]
			var q := Vector3(signf(p.x) * pow(absf(p.x), e), signf(p.y) * pow(absf(p.y), e), signf(p.z) * pow(absf(p.z), e))
			if rr != null:
				q *= 1.0 + rr.randf_range(-0.02, 0.02)
			q.y -= sag * (1.0 - q.x * q.x) * (1.0 - q.z * q.z) * signf(q.y) * 0.5
			vs[i] = Vector3(q.x * size.x * 0.5, q.y * size.y * 0.5, q.z * size.z * 0.5)
		var nr := PackedVector3Array()
		nr.resize(vs.size())
		for f in range(0, fs.size(), 3):
			var a := vs[fs[f]]
			var b := vs[fs[f + 1]]
			var c := vs[fs[f + 2]]
			var fn := (b - a).cross(c - a)
			if fn.dot(a + b + c) < 0.0:
				fn = -fn
			for k in 3:
				nr[fs[f + k]] += fn
		for f in range(0, fs.size(), 3):
			var p: Array = []
			var nn: Array = []
			var uv: Array = []
			for k in 3:
				var wp: Vector3 = xf * vs[fs[f + k]]
				var vn := (xf.basis * nr[fs[f + k]]).normalized()
				p.append(wp)
				nn.append(vn)
				uv.append(_fuv(vs[fs[f + k]], nr[fs[f + k]].normalized()))
			tri(m, p[0], p[1], p[2], uv[0], uv[1], uv[2], nn[0], nn[1], nn[2])

	## A card both sides see (needles, a leaf spray): its middle c, half-widths along right and up, its normal n.
	func card(m: Material, c: Vector3, right: Vector3, up: Vector3, n: Vector3, uv0 := Vector2.ZERO, uv1 := Vector2.ONE) -> void:
		var p := [c - right - up, c + right - up, c + right + up, c - right + up]
		var uv := [Vector2(uv0.x, uv1.y), Vector2(uv1.x, uv1.y), Vector2(uv1.x, uv0.y), Vector2(uv0.x, uv0.y)]
		var nn := n.normalized()
		tri(m, p[0], p[1], p[2], uv[0], uv[1], uv[2], nn, nn, nn)
		tri(m, p[0], p[2], p[3], uv[0], uv[2], uv[3], nn, nn, nn)

	## Bends the normals of one material's corners toward pointing out from a centre (a crown of needles lit as one
	## mass, not as hundreds of flat cards). k: how far (0 none, 1 all the way).
	func round_normals(m: Material, centre: Vector3, k: float, squash := Vector3.ONE) -> void:
		var key := m.get_instance_id()
		if not _st.has(key):
			return
		var s: SurfaceTool = _st[key]
		var arr := s.commit_to_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var ns := SurfaceTool.new()
		ns.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in v.size():
			var out := ((v[i] - centre) / squash).normalized()
			ns.set_normal(nr[i].lerp(out, k).normalized() if nr[i].dot(out) >= 0.0 else (-nr[i]).lerp(out, k).normalized())
			ns.set_uv(uv[i])
			ns.add_vertex(v[i])
		_st[key] = ns

	func commit() -> ArrayMesh:
		var am := ArrayMesh.new()
		for k in _order:
			var s: SurfaceTool = _st[k]
			s.generate_tangents()
			s.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, _mat[k])
		return am


# ------------------------------------------------------------------ the scans' places

## The props drawn here, by the names of the scans they stand for.
const NAMES := ["barrel_03", "barrel_stove", "can_rusted", "cement_bag", "dead_quiver_branch_01", "dead_quiver_trunk", "dead_tree_trunk_02",
	"dry_branches_medium_01", "metal_jerrycan", "moon_rock_02", "namaqualand_boulder_02", "namaqualand_boulder_03", "namaqualand_boulder_05",
	"old_military_crate", "old_tyre", "rock_07", "root_cluster_01", "rusted_wheel_rim_02", "tree_stump_01", "wicker_basket_01",
	"wooden_bucket_01", "wooden_crate_02", "wooden_lantern_01"]


## Whether a name is drawn here.
static func has(name: String) -> bool:
	return name in NAMES


## A prop's mesh, drawn once and shared.
static func mesh(name: String) -> ArrayMesh:
	if _meshes.has(name):
		return _meshes[name]
	var b := Builder.new()
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(name + "prop")
	match name:
		"barrel_03": _drum(b, rr)
		"barrel_stove": _stove(b, rr)
		"can_rusted": _can(b, rr)
		"cement_bag": _sack(b, rr)
		"dead_quiver_branch_01": _branch(b, rr)
		"dead_quiver_trunk": _snag(b, rr)
		"dead_tree_trunk_02": _log(b, rr)
		"dry_branches_medium_01": _sticks(b, rr)
		"metal_jerrycan": _jerrycan(b, rr)
		"moon_rock_02": b.stone(mat("stone"), Transform3D.IDENTITY, Vector3(0.2465, 0.2019, 0.2513), rr, 5, 0.85, 2, 0.03, 0.35)
		"namaqualand_boulder_02": _blocks(b, rr)
		"namaqualand_boulder_03": b.stone(mat("stone"), Transform3D.IDENTITY, Vector3(2.41, 1.47, 3.07), rr, 11, 0.1, 2, 0.01, 0.2)
		"namaqualand_boulder_05": b.stone(mat("stone"), Transform3D.IDENTITY, Vector3(1.36, 0.53, 0.75), rr, 10, 0.15, 2, 0.01, 0.4)
		"old_military_crate": _ammo_boxes(b, rr)
		"old_tyre": _tyre(b, rr)
		"rock_07": b.stone(mat("stone"), Transform3D.IDENTITY, Vector3(0.169, 0.1437, 0.3203), rr, 9, 0.2, 2, 0.01, 0.3)
		"root_cluster_01": _roots(b, rr)
		"rusted_wheel_rim_02": _rim(b, rr)
		"tree_stump_01": _stump(b, rr)
		"wicker_basket_01": _basket(b, rr)
		"wooden_bucket_01": _bucket(b, rr)
		"wooden_crate_02": _chest(b, rr)
		"wooden_lantern_01": _lantern(b, rr)
	var am := b.commit()
	_meshes[name] = am
	return am


## A prop as a node: a holder with its one mesh, as the scans were set down (WIsleLife.make).
static func node(name: String) -> Node3D:
	var h := Node3D.new()
	h.name = name
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(name)
	h.add_child(mi)
	return h


# ------------------------------------------------------------------ steel: a drum, a barrel stove, a can, a jerrycan, a rim

## A drum's side: chimes at both ends and two rolling hoops round its belly.
static func _drum_prof(r: float, h: float) -> Array:
	var p: Array = [Vector2(r * 0.97, 0.0), Vector2(r, 0.012), Vector2(r, 0.025), Vector2(r * 0.985, 0.03)]
	for f in [0.33, 0.67]:
		var y: float = h * f
		p.append_array([Vector2(r * 0.985, y - 0.02), Vector2(r * 1.012, y - 0.006), Vector2(r * 1.012, y + 0.006), Vector2(r * 0.985, y + 0.02)])
	p.append_array([Vector2(r * 0.985, h - 0.03), Vector2(r, h - 0.025), Vector2(r, h - 0.006), Vector2(r * 0.95, h)])
	return p


static func _drum(b: Builder, rr: RandomNumberGenerator) -> void:
	var r := 0.31
	var h := 0.93
	var paint := mat("paint_blue")
	b.lathe(paint, Transform3D.IDENTITY, _drum_prof(r, h), 24, 2.0, 1.0, true)
	# the head, sunk inside the chime, with its two bungs
	b.lathe(paint, Transform3D.IDENTITY, [Vector2(r * 0.95, h), Vector2(r * 0.93, h - 0.012), Vector2(r * 0.9, h - 0.014)], 24, 2.0, 1.0, false, true)
	for k in 2:
		var at := Vector3(-0.16 if k == 0 else 0.2, h - 0.014, 0.05 if k == 0 else -0.08)
		b.lathe(mat("rust"), Transform3D(Basis.IDENTITY, at), [Vector2(0.03 if k == 0 else 0.018, 0.0), Vector2(0.03 if k == 0 else 0.018, 0.012)], 10, 1.0, 1.0, false, true)


static func _stove(b: Builder, rr: RandomNumberGenerator) -> void:
	var r := 0.285
	var h := 0.856
	var rust := mat("rust")
	b.lathe(rust, Transform3D.IDENTITY, _drum_prof(r, h), 24, 2.0, 1.0, true)
	b.lathe(rust, Transform3D.IDENTITY, [Vector2(r * 0.95, h), Vector2(r * 0.9, h - 0.014)], 24, 2.0, 1.0, false, true)
	# the fire door cut in its front, hung on two hinges with a latch, and the flue's collar on its head
	var iron := mat("iron")
	var door := Transform3D(Basis.IDENTITY, Vector3(0, 0.3, r + 0.004))
	b.box(iron, door, Vector3(0.26, 0.2, 0.012), 0.004)
	b.box(mat("tar"), door.translated_local(Vector3(0, 0, -0.004)), Vector3(0.28, 0.22, 0.006), 0.002)
	for s in [-1, 1]:
		b.box(iron, door.translated_local(Vector3(-0.14, s * 0.06, 0.004)), Vector3(0.03, 0.025, 0.016), 0.004)
	b.box(iron, door.translated_local(Vector3(0.11, 0, 0.012)), Vector3(0.05, 0.016, 0.02), 0.004)
	b.lathe(iron, Transform3D(Basis.IDENTITY, Vector3(0.08, h - 0.014, -0.05)), [Vector2(0.06, 0.0), Vector2(0.06, 0.012), Vector2(0.05, 0.012)], 12, 1.0, 1.0)


static func _can(b: Builder, rr: RandomNumberGenerator) -> void:
	var r := 0.062
	var h := 0.151
	var rust := mat("rust")
	var p: Array = [Vector2(r * 0.94, 0.0), Vector2(r, 0.006)]
	for i in 6:
		var y := 0.02 + i * 0.022
		p.append_array([Vector2(r, y), Vector2(r * 0.985, y + 0.006), Vector2(r, y + 0.012)])
	p.append_array([Vector2(r, h - 0.006), Vector2(r * 1.03, h - 0.003), Vector2(r * 1.03, h), Vector2(r * 0.97, h), Vector2(r * 0.97, 0.008)])
	b.lathe(rust, Transform3D.IDENTITY, p, 18, 1.0, 0.5, true)
	b.lathe(rust, Transform3D.IDENTITY, [Vector2(r * 0.97, 0.008), Vector2(0.0, 0.008)], 18, 1.0, 0.5)
	# what is left of its label: a band of blue paint round its middle
	b.lathe(mat("paint_blue"), Transform3D.IDENTITY, [Vector2(r * 1.004, 0.06), Vector2(r * 1.004, 0.09)], 18, 1.0, 0.5, false, false, 0.4, TAU - 0.3)


static func _jerrycan(b: Builder, rr: RandomNumberGenerator) -> void:
	var red := mat("paint_red")
	var W := 0.35
	var H := 0.385
	var D := 0.165
	b.pillow(red, Transform3D(Basis.IDENTITY, Vector3(0, H * 0.5, 0)), Vector3(W, H, D), 0.9)
	# the pressed X on each face, and the seam round its edge
	for s in [-1, 1]:
		for d in [1, -1]:
			b.beam(red, Vector3(-W * 0.36, H * (0.5 - 0.36 * d), s * D * 0.5), Vector3(W * 0.36, H * (0.5 + 0.36 * d), s * D * 0.5), 0.022, 0.012, Vector3(0, 0, s))
	b.box(red, Transform3D(Basis.IDENTITY, Vector3(0, H * 0.5, 0)), Vector3(W + 0.012, H - 0.03, 0.02), 0.006)
	# three handles across its top, and the spout with its cap at a corner
	for i in 3:
		var x := -W * 0.32 + i * W * 0.2
		var hp := []
		for k in 7:
			var a := PI * float(k) / 6.0
			hp.append(Vector3(x, H + sin(a) * 0.06, cos(a) * 0.05))
		b.tube(red, hp, [0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009], 6)
	b.lathe(mat("iron"), Transform3D(Basis(Vector3.BACK, -0.35), Vector3(W * 0.36, H - 0.01, 0)), [Vector2(0.024, 0.0), Vector2(0.024, 0.055), Vector2(0.026, 0.06), Vector2(0.0, 0.065)], 10, 1.0, 1.0)


static func _rim(b: Builder, rr: RandomNumberGenerator) -> void:
	var rust := mat("rust")
	var turn := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.169, 0))
	var R := 0.168
	var w := 0.121
	# the rim's flanges and its well, turned round the axle (here, z)
	var p: Array = [Vector2(R * 0.88, -w * 0.5), Vector2(R, -w * 0.5), Vector2(R, -w * 0.43), Vector2(R * 0.93, -w * 0.38), Vector2(R * 0.93, -w * 0.1),
		Vector2(R * 0.84, -w * 0.02), Vector2(R * 0.84, w * 0.12), Vector2(R * 0.93, w * 0.2), Vector2(R * 0.93, w * 0.38), Vector2(R, w * 0.43), Vector2(R, w * 0.5), Vector2(R * 0.88, w * 0.5)]
	b.lathe(rust, turn, p, 28, 3.0, 0.5)
	b.lathe(rust, turn, [Vector2(R * 0.82, w * 0.12), Vector2(R * 0.82, -w * 0.02)], 28, 3.0, 0.5)
	# the centre disc, its ring of holes cut round it, and the hub
	var y0 := w * 0.02
	var rings := [0.035, 0.07, 0.1, R * 0.82]
	for i in 3:
		for j in 16:
			if i == 1 and j % 2 == 0:
				continue   # a hole
			var a0 := float(j) / 16.0 * TAU
			var a1 := float(j + 1) / 16.0 * TAU
			var r0: float = rings[i]
			var r1: float = rings[i + 1]
			var q := [Vector3(cos(a0) * r0, y0, sin(a0) * r0), Vector3(cos(a1) * r0, y0, sin(a1) * r0), Vector3(cos(a1) * r1, y0, sin(a1) * r1), Vector3(cos(a0) * r1, y0, sin(a0) * r1)]
			var w4: Array = []
			var uv: Array = []
			for k in 4:
				w4.append(turn * (q[k] as Vector3))
				uv.append(Vector2((q[k] as Vector3).x, (q[k] as Vector3).z) * 2.0)
			b.quad(rust, w4, uv, turn.basis * Vector3.UP)
			b.quad(rust, [w4[0], w4[3], w4[2], w4[1]], [uv[0], uv[3], uv[2], uv[1]], turn.basis * Vector3.DOWN)
	b.lathe(rust, turn, [Vector2(0.035, y0), Vector2(0.035, y0 + 0.025), Vector2(0.02, y0 + 0.03), Vector2(0.0, y0 + 0.03)], 12, 1.0, 0.5)


# ------------------------------------------------------------------ cloth, wicker and wood

static func _sack(b: Builder, rr: RandomNumberGenerator) -> void:
	var sack := mat("sack", Color(0.9, 0.88, 0.84))   # a little grey from what it holds
	b.pillow(sack, Transform3D(Basis(Vector3.UP, 0.03), Vector3(0, 0.09, 0)), Vector3(0.44, 0.18, 0.68), 0.75, rr, 0.25)
	# the sewn ends: a ridge where the mouth was stitched shut
	for s in [-1, 1]:
		b.beam(sack, Vector3(-0.19, 0.1, s * 0.335), Vector3(0.19, 0.1, s * 0.335), 0.03, 0.05, Vector3(0, 0, s), 0.012)


static func _basket(b: Builder, rr: RandomNumberGenerator) -> void:
	var wick := mat("wicker")
	var W := 0.36
	var D := 0.275
	var H := 0.11
	b.box(wick, Transform3D(Basis.IDENTITY, Vector3(0, 0.008, 0)), Vector3(W - 0.03, 0.016, D - 0.03), 0.005)
	for s in [-1, 1]:
		b.box(wick, Transform3D(Basis(Vector3.RIGHT, s * 0.12), Vector3(0, H * 0.5, s * (D * 0.5 - 0.01))), Vector3(W, H, 0.014), 0.005)
		b.box(wick, Transform3D(Basis(Vector3.BACK, -s * 0.12), Vector3(s * (W * 0.5 - 0.01), H * 0.5, 0)), Vector3(0.014, H, D), 0.005)
	# the rim: a thick rod bound round the top
	var rim: Array = []
	for c in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		rim.append(Vector3(c.x * (W * 0.5 - 0.004), H, c.z * (D * 0.5 - 0.004)))
	b.tube(wick, rim, [0.009, 0.009, 0.009, 0.009], 6, 2.0, 0.1, null, 0.0, true)


static func _bucket(b: Builder, rr: RandomNumberGenerator) -> void:
	var wood := mat("planks", Color(0.95, 0.92, 0.88))
	var h := 0.33
	var p: Array = [Vector2(0.13, 0.0), Vector2(0.135, 0.01), Vector2(0.172, h), Vector2(0.16, h), Vector2(0.125, 0.03)]
	b.lathe(wood, Transform3D.IDENTITY, p, 14, 2.0, 0.5)
	b.lathe(wood, Transform3D.IDENTITY, [Vector2(0.125, 0.03), Vector2(0.0, 0.03)], 14, 1.0, 0.5)
	# the staves' joints, dark lines down its side
	var tar := mat("tar")
	for i in 14:
		var a := float(i) / 14.0 * TAU
		var d0 := Vector3(cos(a), 0, sin(a))
		b.beam(tar, d0 * 0.1355 + Vector3(0, 0.012, 0), d0 * 0.1725 + Vector3(0, h - 0.004, 0), 0.004, 0.003, d0, 0.001)
	# two iron hoops, and the bail handle on its ears
	var iron := mat("iron")
	for f in [0.18, 0.82]:
		var r: float = lerpf(0.135, 0.172, f) + 0.004
		var y: float = h * f
		b.lathe(iron, Transform3D.IDENTITY, [Vector2(r, y - 0.014), Vector2(r + 0.003, y - 0.01), Vector2(r + 0.003, y + 0.01), Vector2(r, y + 0.014)], 14, 2.0, 0.5)
	var hp: Array = []
	var rad: Array = []
	for k in 11:
		var a := PI * float(k) / 10.0
		hp.append(Vector3(cos(a) * 0.178, h - 0.04 + sin(a) * 0.255, 0))
		rad.append(0.005)
	b.tube(iron, hp, rad, 5)
	for s in [-1, 1]:
		b.box(iron, Transform3D(Basis.IDENTITY, Vector3(s * 0.172, h - 0.04, 0)), Vector3(0.012, 0.04, 0.03), 0.003)


static func _chest(b: Builder, rr: RandomNumberGenerator) -> void:
	var wood := mat("planks")
	var dark := mat("planks", WVessels.DARKWOOD)
	var W := 0.5
	var D := 1.13
	var H := 0.44
	b.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, H * 0.42, 0)), Vector3(W, H * 0.84, D), 0.012)
	b.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, H * 0.92, 0)), Vector3(W + 0.02, H * 0.16, D + 0.02), 0.014)   # the lid
	# battens at its corners and round its foot, and a hasp on its front
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.box(dark, Transform3D(Basis.IDENTITY, Vector3(sx * (W * 0.5 - 0.01), H * 0.45, sz * (D * 0.5 - 0.01))), Vector3(0.05, H * 0.9, 0.05), 0.008)
	for sz in [-1, 1]:
		b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, 0.03, sz * (D * 0.5 - 0.004))), Vector3(W + 0.01, 0.06, 0.03), 0.006)
	b.box(mat("iron"), Transform3D(Basis.IDENTITY, Vector3(W * 0.5 + 0.012, H * 0.78, 0)), Vector3(0.012, 0.1, 0.05), 0.003)
	# rope handles at each end, through two holes
	var rope := mat("rope", Color.WHITE, 3.0)
	for sz in [-1, 1]:
		var hp: Array = []
		var rad: Array = []
		for k in 9:
			var a := PI * float(k) / 8.0
			hp.append(Vector3(cos(a) * 0.1, H * 0.6 - sin(a) * 0.09, sz * (D * 0.5 + 0.025)))
			rad.append(0.011)
		b.tube(rope, hp, rad, 6, 1.0, 0.1)


static func _ammo_boxes(b: Builder, rr: RandomNumberGenerator) -> void:
	# Two old ammunition boxes in olive paint, one shut and one open with its lid thrown down beside it
	var olive := mat("paintwood", Color(0.42, 0.46, 0.3))
	var dark := mat("paintwood", Color(0.3, 0.33, 0.22))
	var rope := mat("rope", Color.WHITE, 3.0)
	var spots := [[Vector3(-0.6, 0, -0.15), 0.2, false], [Vector3(0.15, 0, 0.12), -0.25, true]]
	for sp in spots:
		var xf := Transform3D(Basis(Vector3.UP, float(sp[1])), sp[0])
		var W := 0.62
		var D := 0.4
		var H := 0.26 if sp[2] else 0.3
		if sp[2]:
			# open: four walls and a floor, so its inside shows
			b.box(olive, xf.translated_local(Vector3(0, 0.015, 0)), Vector3(W, 0.03, D), 0.006)
			for s in [-1, 1]:
				b.box(olive, xf.translated_local(Vector3(0, H * 0.5, s * (D * 0.5 - 0.01))), Vector3(W, H, 0.02), 0.006)
				b.box(olive, xf.translated_local(Vector3(s * (W * 0.5 - 0.01), H * 0.5, 0)), Vector3(0.02, H, D), 0.006)
			# its lid, thrown down beside it
			b.box(olive, Transform3D(Basis(Vector3.UP, 1.2), Vector3(0.6, 0.02, -0.25)), Vector3(W + 0.02, 0.04, D + 0.02), 0.008)
		else:
			b.box(olive, xf.translated_local(Vector3(0, H * 0.45, 0)), Vector3(W, H * 0.9, D), 0.01)
			b.box(olive, xf.translated_local(Vector3(0, H * 0.94, 0)), Vector3(W + 0.02, H * 0.12, D + 0.02), 0.01)
		# end cleats and a band round each end
		for s in [-1, 1]:
			b.box(dark, xf.translated_local(Vector3(s * (W * 0.5 - 0.04), H * 0.45, 0)), Vector3(0.05, H * 0.9, D + 0.025), 0.006)
			var hp: Array = []
			for k in 7:
				var a := PI * float(k) / 6.0
				hp.append(xf * Vector3(s * (W * 0.5 + 0.02), H * 0.62 - sin(a) * 0.05, cos(a) * 0.07))
			b.tube(rope, hp, [0.008, 0.008, 0.008, 0.008, 0.008, 0.008, 0.008], 5, 1.0, 0.1)


static func _lantern(b: Builder, rr: RandomNumberGenerator) -> void:
	var wood := mat("oak", Color(0.95, 0.9, 0.85))
	var iron := mat("iron")
	var glass := plain(Color(0.95, 0.85, 0.6, 0.35), 0.1, 0.0, true)
	var s := 0.2
	b.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), Vector3(s, 0.04, s), 0.006)
	b.box(wood, Transform3D(Basis.IDENTITY, Vector3(0, 0.355, 0)), Vector3(s, 0.03, s), 0.006)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.box(wood, Transform3D(Basis.IDENTITY, Vector3(sx * (s * 0.5 - 0.012), 0.19, sz * (s * 0.5 - 0.012))), Vector3(0.024, 0.3, 0.024), 0.004)
	for k in 4:
		var bs := Basis(Vector3.UP, k * PI * 0.5)
		b.box(glass, Transform3D(bs, bs * Vector3(0, 0.19, s * 0.5 - 0.012)), Vector3(s - 0.04, 0.3, 0.004), 0.001)
	# the candle inside, the roof and the ring it hangs by
	b.lathe(plain(Color(0.92, 0.88, 0.76), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)), [Vector2(0.025, 0.0), Vector2(0.025, 0.09), Vector2(0.0, 0.095)], 10)
	b.lathe(iron, Transform3D(Basis.IDENTITY, Vector3(0, 0.37, 0)), [Vector2(s * 0.62, 0.0), Vector2(s * 0.6, 0.012), Vector2(0.03, 0.08), Vector2(0.03, 0.1), Vector2(0.0, 0.1)], 4, 1.0, 0.5, true, false, PI * 0.25, PI * 0.25 + TAU)
	var hp: Array = []
	for k in 13:
		var a := TAU * float(k) / 12.0
		hp.append(Vector3(cos(a) * 0.045, 0.52 + sin(a) * 0.045 - 0.045, 0))
	b.tube(iron, hp, [0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005], 5)


static func _tyre(b: Builder, rr: RandomNumberGenerator) -> void:
	var rub := mat("rubber")
	var turn := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.3, 0))
	var R := 0.3
	var w := 0.165
	# its section: bead, sidewall swelling out, the crown, and back (u round the tyre, v across it)
	var p: Array = []
	for k in 15:
		var t := float(k) / 14.0
		var a := t * PI
		p.append(Vector2(R * 0.62 + (R - R * 0.62) * sin(a) * (0.82 + 0.18 * sin(a)), -cos(a) * w * 0.5 * (0.92 + 0.08 * sin(a))))
	b.lathe(rub, turn, p, 32, 6.0, w)
	# the inside of the bead, round the hole
	b.lathe(rub, turn, [Vector2(R * 0.62, w * 0.46), Vector2(R * 0.6, 0.0), Vector2(R * 0.62, -w * 0.46)], 32, 6.0, w)


# ------------------------------------------------------------------ dead wood

## A crooked run of points from a, heading along dir for len, bending as it goes.
static func _crook(a: Vector3, dir: Vector3, length: float, n: int, rr: RandomNumberGenerator, bend := 0.25) -> Array:
	var pts: Array = [a]
	var d := dir.normalized()
	var p := a
	for i in n:
		d = (d + Vector3(rr.randf_range(-bend, bend), rr.randf_range(-bend, bend) * 0.5, rr.randf_range(-bend, bend))).normalized()
		p += d * length / n
		pts.append(p)
	return pts


static func _taper(n: int, r0: float, r1: float) -> Array:
	var out: Array = []
	for i in n:
		out.append(lerpf(r0, r1, float(i) / maxf(n - 1, 1)))
	return out


static func _snag(b: Builder, rr: RandomNumberGenerator) -> void:
	# A dead quiver trunk standing: crooked, its bark mostly gone, a fork near the top and stubs where limbs broke
	var dw := mat("deadwood", Color(0.8, 0.74, 0.66))
	var pts := _crook(Vector3.ZERO, Vector3.UP, 1.8, 6, rr, 0.07)
	var rad := _taper(pts.size(), 0.1, 0.05)
	rad[0] = 0.14   # the foot flares into the ground
	b.tube(dw, pts, rad, 7, 1.0, 1.0, rr, 0.08, false, true)
	var top: Vector3 = pts[pts.size() - 1]
	for k in 2:
		var d := Vector3(rr.randf_range(-0.35, 0.35), 1.0, rr.randf_range(-0.35, 0.35))
		var fk := _crook(pts[pts.size() - 2], d, rr.randf_range(0.2, 0.3), 3, rr, 0.12)
		b.tube(dw, fk, _taper(fk.size(), 0.045, 0.015), 5, 1.0, 1.0, null, 0.0, false, true)
	for k in 3:
		var i := 2 + k
		var d := Vector3(rr.randf_range(-1, 1), rr.randf_range(0.1, 0.6), rr.randf_range(-1, 1))
		var st := _crook(pts[i], d, rr.randf_range(0.05, 0.1), 2, rr, 0.1)
		b.tube(dw, st, _taper(st.size(), 0.035, 0.018), 5, 1.0, 1.0, null, 0.0, false, true)


static func _branch(b: Builder, rr: RandomNumberGenerator) -> void:
	# A broken limb stood on its end: crooked, forked once, a splintered top
	var dw := mat("deadwood", Color(0.8, 0.74, 0.66))
	var pts := _crook(Vector3(0, 0, -0.04), Vector3(0.12, 1.0, 0.22), 0.44, 5, rr, 0.18)
	b.tube(dw, pts, _taper(pts.size(), 0.034, 0.02), 6, 1.0, 0.5, rr, 0.1, false, true)
	var fk := _crook(pts[2], Vector3(-0.6, 0.5, -0.55), 0.17, 3, rr, 0.15)
	b.tube(dw, fk, _taper(fk.size(), 0.02, 0.008), 5, 1.0, 0.5, null, 0.0, false, true)


static func _log(b: Builder, rr: RandomNumberGenerator) -> void:
	# A fallen trunk lying along x, sunk a third into the ground: bark on its lower half's sides, bare silvered
	# wood above where the weather has stripped it, a broken end and the stubs of its limbs
	var dw := mat("deadwood", Color(0.78, 0.72, 0.64))
	var bk := mat("bark", Color(0.72, 0.66, 0.6))
	var pts: Array = []
	var rad: Array = []
	for i in 9:
		var t := float(i) / 8.0
		pts.append(Vector3(lerpf(-1.92, 2.1, t), 0.2 + sin(t * 3.0) * 0.04, sin(t * 2.2) * 0.08))
		rad.append(lerpf(0.5, 0.34, t))
	b.tube(bk, pts, rad, 10, 3.0, 1.0, rr, 0.05, false, true, false)
	# the root end: a flared plate of bark and wood
	var rp: Array = [Vector3(-2.05, 0.2, 0), Vector3(-1.85, 0.2, 0)]
	b.tube(bk, rp, [0.52, 0.5], 10, 3.0, 1.0, rr, 0.12, false, false, true)
	for k in 4:
		var i := 2 + k
		var d := Vector3(rr.randf_range(-0.2, 0.4), rr.randf_range(0.3, 1.0), rr.randf_range(-1, 1))
		var st := _crook(pts[i], d, rr.randf_range(0.35, 0.6), 3, rr, 0.2)
		b.tube(dw, st, _taper(st.size(), 0.09, 0.03), 6, 1.0, 1.0, null, 0.0, false, true)


static func _sticks(b: Builder, rr: RandomNumberGenerator) -> void:
	# Three dry branches fallen across each other, twigs off them
	var dw := mat("deadwood", Color(0.85, 0.8, 0.74))
	var spots := [[Vector3(-0.45, 0.03, -0.5), Vector3(0.9, 0.05, 0.75)], [Vector3(-0.5, 0.06, 0.4), Vector3(1.0, 0.1, -0.5)], [Vector3(0.1, 0.12, -0.65), Vector3(0.2, 0.04, 1.2)]]
	for sp in spots:
		var pts := _crook(sp[0], sp[1], (sp[1] as Vector3).length(), 6, rr, 0.18)
		for i in pts.size():
			pts[i] = Vector3((pts[i] as Vector3).x, clampf((pts[i] as Vector3).y, 0.02, 0.16), (pts[i] as Vector3).z)
		b.tube(dw, pts, _taper(pts.size(), 0.025, 0.008), 5, 1.0, 0.5, rr, 0.1, false, true)
		for k in 3:
			var at: Vector3 = pts[1 + k * 2 % (pts.size() - 1)]
			var tw := _crook(at, Vector3(rr.randf_range(-1, 1), rr.randf_range(0.2, 0.9), rr.randf_range(-1, 1)), rr.randf_range(0.12, 0.25), 2, rr, 0.3)
			for i in tw.size():
				tw[i] = Vector3((tw[i] as Vector3).x, clampf((tw[i] as Vector3).y, 0.01, 0.32), (tw[i] as Vector3).z)
			b.tube(dw, tw, _taper(tw.size(), 0.01, 0.004), 4, 1.0, 0.5, null, 0.0, false, true)


static func _stump(b: Builder, rr: RandomNumberGenerator) -> void:
	# A felled tree's stump: bark round its sides, the saw cut across its top showing its rings, roots flaring out
	var bk := mat("bark")
	var top_y := 0.37
	var p: Array = [Vector2(0.4, -0.19), Vector2(0.38, 0.0), Vector2(0.33, 0.12), Vector2(0.31, top_y - 0.02), Vector2(0.29, top_y)]
	b.lathe(bk, Transform3D.IDENTITY, p, 12, 2.0, 1.0)
	b.lathe(mat("oak", Color(1.25, 1.12, 0.95)), Transform3D.IDENTITY, [Vector2(0.29, top_y), Vector2(0.0, top_y + 0.01)], 12, 1.0, 0.6)
	for k in 6:
		var a := float(k) / 6.0 * TAU + rr.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var pts: Array = [d * 0.2 + Vector3(0, 0.2, 0), d * 0.38 + Vector3(0, 0.08, 0), d * rr.randf_range(0.55, 0.66) + Vector3(0, -0.04, 0), d * rr.randf_range(0.68, 0.76) + Vector3(0, -0.19, 0)]
		b.tube(bk, pts, [0.17, 0.13, 0.09, 0.06], 7, 1.0, 1.0, rr, 0.06, false, true)


static func _roots(b: Builder, rr: RandomNumberGenerator) -> void:
	# A tree's roots where the trunk has rotted away: a mound of earth and stones held in a cage of thick roots
	# that arch out of it and dive back into the ground, the rotten butt of the trunk on top
	var bk := mat("bark", Color(0.8, 0.74, 0.68))
	var dw := mat("deadwood", Color(0.8, 0.72, 0.62))
	b.stone(mat("stone", Color(0.62, 0.5, 0.4)), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), Vector3(3.0, 0.95, 2.1), rr, 4, 0.9, 2, 0.12, 0.6)
	b.tube(dw, [Vector3(0.05, 0.5, 0.0), Vector3(0.0, 1.05, 0.05), Vector3(0.1, 1.5, 0.0)], [0.55, 0.5, 0.36], 10, 3.0, 1.0, rr, 0.12, false, true, false)
	for k in 9:
		var a := float(k) / 9.0 * TAU + rr.randf_range(-0.25, 0.25)
		var d := Vector3(cos(a), 0, sin(a) * 0.7)
		var r0 := rr.randf_range(0.14, 0.22)
		var out := rr.randf_range(1.3, 1.95)
		var lift := rr.randf_range(0.65, 0.95)
		var pts: Array = [Vector3(0, 0.95, 0) + d * 0.35, d * out * 0.45 + Vector3(0, lift, 0), d * out * 0.8 + Vector3(0, lift * 0.55, 0), d * out + Vector3(0, -0.12, 0)]
		b.tube(bk if k % 3 else dw, pts, [r0, r0 * 0.8, r0 * 0.55, r0 * 0.4], 7, 1.0, 1.0, rr, 0.1, false, true)


static func _blocks(b: Builder, rr: RandomNumberGenerator) -> void:
	# A cluster of split blocks: one big, two smaller leaning on it
	var st := mat("stone")
	b.stone(st, Transform3D(Basis(Vector3.UP, 0.2), Vector3(-0.3, 0, 0)), Vector3(1.4, 0.88, 1.1), rr, 10, 0.08, 2, 0.02, 0.3)
	b.stone(st, Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.75, 0, 0.1)), Vector3(0.9, 0.55, 0.75), rr, 9, 0.1, 1, 0.02, 0.3)
	b.stone(st, Transform3D(Basis(Vector3.UP, 1.1), Vector3(-0.9, 0, 0.3)), Vector3(0.6, 0.35, 0.5), rr, 8, 0.1, 1, 0.02, 0.3)
