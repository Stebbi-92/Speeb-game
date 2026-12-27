extends SceneTree
## Makes the skins and the crowd's baked moves for the forms drawn in code (SculptForm), from their parts:
##   godot --headless --path . -s tools/make_forms.gd        (KIND=stalker by default)
## Writes into assets/models/foes/sculpt/:
##   <kind>.res        the near skin: the parts melted into one surface (surface nets over their smooth union),
##                     each vertex weighted to the bones whose parts are nearest, with the rigid bits (eyes,
##                     claws, teeth) merged in whole on their own bones
##   <kind>_low.res    the far skin, the same at a coarser cell, for the crowd
##   <kind>_moves.res  {image, w, rows, frames}: every far-skin vertex's place and normal on each frame of each
##                     baked gait (SculptForm.GAITS), skinned here on the processor once
## Every vertex keeps where it sits at rest and what it is made of (CUSTOM0: rest place, material) and how open
## it is to the sky (CUSTOM1: rest normal, occlusion, marched out through the parts' field), for the paint.

var _caps := []        ## [bone index, a, b, r1, r2, material, rigid, prepared numbers]
var _k := 0.0
## (people of SculptFolk.unlit) the bones of the forearms and hands: never melted into the rest. A hand hangs a finger
## from the coat's skirts at rest, and melted to them it drew a web of coat after it whenever the arm was raised
var _lone := {}
var _arm_of := {}      ## bone -> the bones of its arm, for the lone ones
var _upper := {}       ## the upper arms: melted with the body and with their own forearms both


func _init() -> void:
	var kind := OS.get_environment("KIND")
	if kind == "":
		kind = "stalker"
	var d := SculptForm.data(kind)
	_k = d.k
	if SculptFolk.LOOK.has(kind):
		for a in d.arms:
			var chain: Array = a.chain.map(func(n): return d.names.find(n))
			_upper[chain[0]] = true
			for b in chain.slice(1):
				_lone[b] = true
				_arm_of[b] = chain
	for c in d.caps:
		_caps.append(_prep(d.names.find(c[0]), c[1], c[2], c[3], c[4], c[5], c[6]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SculptForm.DIR))
	var t0 := Time.get_ticks_msec()
	var hi := _skin(d, float(d.cell))
	print("FORMS %s near skin %d ms" % [kind, Time.get_ticks_msec() - t0])
	ResourceSaver.save(hi, SculptForm.DIR + kind + ".res", ResourceSaver.FLAG_COMPRESS)
	var lo := _skin(d, float(d.cell) * 1.9)
	ResourceSaver.save(lo, SculptForm.DIR + kind + "_low.res", ResourceSaver.FLAG_COMPRESS)
	var mv := _bake(d, lo)
	ResourceSaver.save(mv, SculptForm.DIR + kind + "_moves.res", ResourceSaver.FLAG_COMPRESS)
	print("FORMS %s done near=%d far=%d moves=%dx%d %d ms" % [kind, (hi.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),
		(lo.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), mv.image.get_width(), mv.image.get_height(), Time.get_ticks_msec() - t0])
	quit()


func _prep(bi: int, a: Vector3, e: Vector3, r1: float, r2: float, m: int, rigid: bool) -> Array:
	var ba := e - a
	var l2 := ba.length_squared()
	var rr := r1 - r2
	var r := maxf(r1, r2)
	return [bi, a, e, r1, r2, m, rigid, ba, l2, rr, l2 - rr * rr, 1.0 / l2 if l2 > 1e-9 else 0.0,
		AABB(a.min(e) - Vector3.ONE * r, (e - a).abs() + Vector3.ONE * r * 2.0)]


## Distance to a rounded cone between two points (Inigo Quilez's).
static func _sd(c: Array, p: Vector3) -> float:
	var pa: Vector3 = p - c[1]
	var l2: float = c[8]
	if l2 < 1e-9:
		return pa.length() - c[3]
	var ba: Vector3 = c[7]
	var rr: float = c[9]
	var a2: float = c[10]
	var il2: float = c[11]
	var y := pa.dot(ba)
	var z := y - l2
	var x2 := (pa * l2 - ba * y).length_squared()
	var y2 := y * y * l2
	var z2 := z * z * l2
	var k := signf(rr) * rr * rr * x2
	if signf(z) * a2 * z2 > k:
		return sqrt(x2 + z2) * il2 - c[4]
	if signf(y) * a2 * y2 < k:
		return sqrt(x2 + y2) * il2 - c[3]
	return (sqrt(x2 * a2 * il2) + y * rr) * il2 - c[3]


## The faces that would join a lone part to what it is not melted with (where a hand hangs nearer the coat than a
## cell, the surface still crosses between them) are left out, so nothing of the coat is drawn after the hand.
## A forearm stays joined to its own upper arm.
func _part_lone(idx: PackedInt32Array, pos: PackedVector3Array, soft: Array) -> PackedInt32Array:
	var nb := PackedInt32Array()
	for p in pos:
		var dmin := 1e9
		var b := -1
		for c in soft:
			var dd := _sd(c, p)
			if dd < dmin:
				dmin = dd
				b = c[0]
		nb.append(b)
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var arm: Array = []
		var ok := true
		for k in 3:
			var b := nb[idx[t + k]]
			if _lone.has(b):
				if not arm.is_empty() and arm != _arm_of[b]:
					ok = false
				arm = _arm_of[b]
		if ok and not arm.is_empty():
			for k in 3:
				var b := nb[idx[t + k]]
				if not _lone.has(b) and b != int(arm[0]):
					ok = false
		if ok:
			out.append_array([idx[t], idx[t + 1], idx[t + 2]])
	return out


func _field(p: Vector3, list: Array, far := 1e9) -> float:
	var d := far
	if _lone.is_empty():
		for c in list:
			d = _smin(d, _sd(c, p))
		return d
	# The body kept a cell and a half off the forearms and hands (carved round them), the upper arms melted with both
	var dl := far
	var du := far
	for c in list:
		var e := _sd(c, p)
		if _lone.has(c[0]):
			dl = _smin(dl, e)
		elif _upper.has(c[0]):
			du = _smin(du, e)
		else:
			d = _smin(d, e)
	return minf(_smin(maxf(d, _cell * 1.5 - dl), du), _smin(du, dl))


func _smin(d: float, e: float) -> float:
	var h := maxf(_k - absf(d - e), 0.0) / _k
	return minf(d, e) - h * h * _k * 0.25


func _soft() -> Array:
	return _caps.filter(func(c): return not c[6])


## The parts melted into one skin, with the rigid bits merged in.
var _cell := 0.0

func _skin(d: Dictionary, s: float) -> ArrayMesh:
	_cell = s
	var soft := _soft()
	var mn := Vector3.ONE * 1e9
	var mx := -Vector3.ONE * 1e9
	for c in soft:
		var ab: AABB = c[12]
		mn = mn.min(ab.position - Vector3.ONE * (_k + s * 2.0))
		mx = mx.max(ab.end + Vector3.ONE * (_k + s * 2.0))
	var nx := int(ceil((mx.x - mn.x) / s)) + 1
	var ny := int(ceil((mx.y - mn.y) / s)) + 1
	var nz := int(ceil((mx.z - mn.z) / s)) + 1
	var F := PackedFloat32Array()
	F.resize(nx * ny * nz)
	var reach := _k + s * 2.0
	for kz in nz:
		var z := mn.z + kz * s
		var zc := soft.filter(func(c): return z >= c[12].position.z - reach and z <= c[12].end.z + reach)
		for j in ny:
			var y := mn.y + j * s
			var yc := zc.filter(func(c): return y >= c[12].position.y - reach and y <= c[12].end.y + reach)
			for i in nx:
				var x := mn.x + i * s
				var p := Vector3(x, y, z)
				F[i + nx * (j + ny * kz)] = _field(p, yc.filter(func(c): return x >= c[12].position.x - reach and x <= c[12].end.x + reach), s * 3.0)
	# a vertex in each cell the surface crosses, at the mean of where it crosses the cell's edges
	var cx := nx - 1
	var cy := ny - 1
	var vidx := PackedInt32Array()
	vidx.resize(cx * cy * (nz - 1))
	vidx.fill(-1)
	var pos := PackedVector3Array()
	var E := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	var cv := PackedFloat32Array()
	cv.resize(8)
	for kk in nz - 1:
		for j in ny - 1:
			for i in nx - 1:
				var neg := 0
				for c in 8:
					cv[c] = F[(i + (c & 1)) + nx * ((j + ((c >> 1) & 1)) + ny * (kk + ((c >> 2) & 1)))]
					if cv[c] < 0.0:
						neg += 1
				if neg == 0 or neg == 8:
					continue
				var acc := Vector3.ZERO
				var cnt := 0
				for e in E:
					var p0: int = e[0]
					var p1: int = e[1]
					if (cv[p0] < 0.0) == (cv[p1] < 0.0):
						continue
					var t := cv[p0] / (cv[p0] - cv[p1])
					var c0 := Vector3(p0 & 1, (p0 >> 1) & 1, (p0 >> 2) & 1)
					var c1 := Vector3(p1 & 1, (p1 >> 1) & 1, (p1 >> 2) & 1)
					acc += c0.lerp(c1, t)
					cnt += 1
				vidx[i + cx * (j + cy * kk)] = pos.size()
				pos.append(mn + (Vector3(i, j, kk) + acc / cnt) * s)
	var idx := PackedInt32Array()
	var cid := func(i: int, j: int, kk: int) -> int: return vidx[i + cx * (j + cy * kk)]
	for kk in range(1, nz - 1):
		for j in range(1, ny - 1):
			for i in range(1, nx - 1):
				var v0 := F[i + nx * (j + ny * kk)] < 0.0
				if v0 != (F[i + 1 + nx * (j + ny * kk)] < 0.0):
					_quad(idx, cid.call(i, j - 1, kk - 1), cid.call(i, j, kk - 1), cid.call(i, j, kk), cid.call(i, j - 1, kk))
				if v0 != (F[i + nx * (j + 1 + ny * kk)] < 0.0):
					_quad(idx, cid.call(i - 1, j, kk - 1), cid.call(i - 1, j, kk), cid.call(i, j, kk), cid.call(i, j, kk - 1))
				if v0 != (F[i + nx * (j + ny * (kk + 1))] < 0.0):
					_quad(idx, cid.call(i - 1, j - 1, kk), cid.call(i, j - 1, kk), cid.call(i, j, kk), cid.call(i - 1, j, kk))
	var nv := pos.size()
	if not _lone.is_empty():
		idx = _part_lone(idx, pos, _soft())
	var nrm := PackedVector3Array()
	nrm.resize(nv)
	var e2 := s * 0.5
	for v in nv:
		var p := pos[v]
		var near := soft.filter(func(c): return (c[12] as AABB).grow(_k + s * 3.0).has_point(p))
		var g := Vector3(_field(p + Vector3(e2, 0, 0), near) - _field(p - Vector3(e2, 0, 0), near),
			_field(p + Vector3(0, e2, 0), near) - _field(p - Vector3(0, e2, 0), near),
			_field(p + Vector3(0, 0, e2), near) - _field(p - Vector3(0, 0, e2), near))
		nrm[v] = g.normalized() if g.length() > 0.0 else Vector3.UP
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var mats := PackedFloat32Array()
	for v in nv:
		var p := pos[v]
		var dmin := 1e9
		var mm := 0
		var ds := []
		var nb := -1
		for c in soft:
			var dd := _sd(c, p)
			ds.append(dd)
			if dd < dmin:
				dmin = dd
				mm = c[5]
				nb = c[0]
		mats.append(mm)
		var wb := {}
		for ci in soft.size():
			# (a lone part's skin goes with its own arm alone, and the rest never with a lone part)
			var cb: int = soft[ci][0]
			if not _lone.is_empty() and (int(cb) not in _arm_of[nb] if _lone.has(nb) else (_lone.has(cb) and nb not in _arm_of[cb])):
				continue
			var w := exp(-(float(ds[ci]) - dmin) / float(d.sigma))
			if w > 1e-3:
				wb[soft[ci][0]] = float(wb.get(soft[ci][0], 0.0)) + w
		_weights(wb, bones, weights)
	# the rigid bits, whole on their bones: the small ones (teeth, nails, fingers) in fewer facets, and left off
	# the far skin, where they would be less than a pixel
	var far := s > float(d.cell) * 1.5
	for c in _caps:
		if not c[6]:
			continue
		var small := maxf(c[3], c[4]) < .016
		if far and maxf(c[3], c[4]) < .011:
			continue
		var base := pos.size()
		var g := _part(c, 5 if far and small else (6 if small or far else 8), 3 if small or far else 6)
		for i in g[0].size():
			pos.append(g[0][i])
			nrm.append(g[1][i])
			mats.append(c[5])
			_weights({c[0]: 1.0}, bones, weights)
		for i in g[2]:
			idx.append(base + i)
	# the slabs (a stock, a blade, a plate), whole and flat-sided on their bones
	for sl in d.get("slabs", []):
		var base := pos.size()
		var g := _slab(sl)
		for i in g[0].size():
			pos.append(g[0][i])
			nrm.append(g[1][i])
			mats.append(sl[7])
			_weights({d.names.find(sl[0]): 1.0}, bones, weights)
		for i in g[2]:
			idx.append(base + i)
	return _mesh(pos, nrm, idx, mats, bones, weights, soft, s)


## A slab: a box from a to b, so wide along side and so thick across, its far end narrowed by taper.
func _slab(sl: Array) -> Array:
	var a: Vector3 = sl[1]
	var b: Vector3 = sl[2]
	var ax := (b - a).normalized()
	var sd: Vector3 = (sl[3] as Vector3)
	sd = (sd - ax * sd.dot(ax)).normalized()
	var th := ax.cross(sd).normalized()
	var w: float = float(sl[4]) * .5
	var t: float = float(sl[5]) * .5
	var tp: float = sl[6]
	var c := []
	for e in [0, 1]:
		var o: Vector3 = a if e == 0 else b
		var k := 1.0 if e == 0 else tp
		var kt := 1.0 if e == 0 else maxf(tp, .6)
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			c.append(o + sd * (w * k * q[0]) + th * (t * kt * q[1]))
	var faces := [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var I := PackedInt32Array()
	var mid := (a + b) * .5
	for f in faces:
		var v0: Vector3 = c[f[0]]
		var n: Vector3 = (c[f[1]] - v0).cross(c[f[2]] - v0)
		if n.length() < 1e-9:
			n = (c[f[2]] - v0).cross(c[f[3]] - v0)
		n = n.normalized()
		if n.dot(v0 - mid) < 0.0:
			n = -n
		var b0 := P.size()
		for vi in f:
			P.append(c[vi])
			N.append(n)
		I.append_array([b0, b0 + 1, b0 + 2, b0, b0 + 2, b0 + 3])
	return [P, N, I]


func _quad(idx: PackedInt32Array, a: int, b: int, c: int, d: int) -> void:
	if a < 0 or b < 0 or c < 0 or d < 0:
		return
	idx.append_array([a, b, c, a, c, d])


func _weights(wb: Dictionary, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
	var top := wb.keys()
	top.sort_custom(func(x, y): return wb[x] > wb[y])
	top = top.slice(0, 4)
	var tot := 0.0
	for b in top:
		tot += wb[b]
	for i in 4:
		bones.append(top[i] if i < top.size() else 0)
		weights.append(wb[top[i]] / tot if i < top.size() else 0.0)


## A rounded cone as a small closed mesh: [points, normals, indices].
func _part(c: Array, seg := 8, rings := 6) -> Array:
	var a: Vector3 = c[1]
	var e: Vector3 = c[2]
	var r1: float = c[3]
	var r2: float = c[4]
	var L := a.distance_to(e)
	var up := (e - a).normalized() if L > 1e-6 else Vector3.UP
	var basis := Basis(Quaternion(Vector3.UP, up))
	var prof := []   # [radius, height, normal angle]
	for i in rings:
		var t := -PI / 2 + i / float(rings - 1) * PI / 2
		prof.append([maxf(1e-4, r1 * cos(t)), r1 * sin(t), t])
	for i in rings:
		var t := i / float(rings - 1) * PI / 2
		prof.append([maxf(1e-4, r2 * cos(t)), L + r2 * sin(t), t])
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var I := PackedInt32Array()
	for pi_ in prof.size():
		for sgi in seg + 1:
			var an := TAU * sgi / seg
			var pr: Array = prof[pi_]
			P.append(a + basis * Vector3(cos(an) * pr[0], pr[1], sin(an) * pr[0]))
			N.append(basis * Vector3(cos(an) * cos(pr[2]), sin(pr[2]), sin(an) * cos(pr[2])))
	for pi_ in prof.size() - 1:
		for sgi in seg:
			var i0 := pi_ * (seg + 1) + sgi
			var i1 := i0 + seg + 1
			I.append_array([i0, i0 + 1, i1, i1, i0 + 1, i1 + 1])
	return [P, N, I]


func _mesh(pos: PackedVector3Array, nrm: PackedVector3Array, idx: PackedInt32Array, mats: PackedFloat32Array,
		bones: PackedInt32Array, weights: PackedFloat32Array, soft: Array, s: float) -> ArrayMesh:
	# every face looks outward (Godot's front faces wind clockwise)
	for t in range(0, idx.size(), 3):
		var a := pos[idx[t]]
		var fn := (pos[idx[t + 1]] - a).cross(pos[idx[t + 2]] - a)
		if fn.dot(nrm[idx[t]] + nrm[idx[t + 1]] + nrm[idx[t + 2]]) > 0.0:
			var sw := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = sw
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var step := s * 2.2
	for v in pos.size():
		var p := pos[v]
		var n := nrm[v]
		# how open it is: march out along the normal; wherever the parts are nearer than the march, it is hidden
		var near := soft.filter(func(c): return (c[12] as AABB).grow(_k + step * 6.0).has_point(p))
		var occ := 0.0
		var w := 1.0
		for j in range(1, 6):
			var t := j * step
			occ += maxf(0.0, t - _field(p + n * t, near)) * w / t
			w *= 0.6
		c0.append_array([p.x, p.y, p.z, mats[v]])
		c1.append_array([n.x, n.y, n.z, clampf(1.0 - occ * 0.55, 0.0, 1.0)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var fl := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fl)
	return m


## Each far-skin vertex's place and normal on every frame of each gait, skinned here once.
func _bake(d: Dictionary, lo: ArrayMesh) -> Resource:
	var a := lo.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n := pos.size()
	var vw := 1024
	var rows := int(ceil(n / float(vw)))
	var frames := SculptForm.FRAMES
	var G: Array = SculptForm.GAITS
	var H := rows * frames * G.size()
	var img := Image.create_empty(vw * 2, H, false, Image.FORMAT_RGBAH)
	var loc := []
	var glob := []
	var nb: int = d.names.size()
	var skin := []
	skin.resize(nb)
	for gi in G.size():
		for f in frames:
			SculptForm.pose_into(d, f / float(frames), G[gi], loc, glob, null, Callable(), Vector2(0, 1), d.get("stow_far", false) and G[gi] != "aim")
			for b in nb:
				skin[b] = (glob[b] as Transform3D) * Transform3D(Basis.IDENTITY, -(d.rest_g[b] as Vector3))
			for v in n:
				var p := Vector3.ZERO
				var q := Vector3.ZERO
				for k in 4:
					var w := weights[v * 4 + k]
					if w <= 0.0:
						continue
					var t: Transform3D = skin[bones[v * 4 + k]]
					p += (t * pos[v]) * w
					q += (t.basis * nrm[v]) * w
				var y := (v / vw) + (gi * frames + f) * rows
				img.set_pixel(v % vw, y, Color(p.x, p.y, p.z, 1.0))
				var qn := q.normalized()
				img.set_pixel(vw + v % vw, y, Color(qn.x, qn.y, qn.z, 0.0))
	var r := FormMoves.new()
	r.image = img
	r.w = vw
	r.rows = rows
	r.frames = frames
	return r
