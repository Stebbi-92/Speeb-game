class_name WCityBlock
extends RefCounted
## Many plain shapes gathered into one mesh, coloured per vertex, with their solid parts gathered into one body:
## how the city's terraces of shells stand by the hundred without a node for every wall (0.41).

var _st := SurfaceTool.new()     ## the coloured shapes
var _glow := SurfaceTool.new()   ## lit windows and lamps: drawn with the glowing material
var _any := false
var _any_glow := false
var shapes: Array = []           ## [Transform3D, size] for each solid box
var tex := {}                    ## a town kit's textured surfaces (stone, lime, roof...), by name: see `part`
const TEX_M := 4.0               ## metres of the world in one repeat of a kit's wall and roof pictures


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_glow.begin(Mesh.PRIMITIVE_TRIANGLES)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, uv := []) -> void:
	st.set_color(col)
	st.set_normal(n)
	# Godot's front faces wind clockwise seen from outside
	var ix := [0, 2, 1, 0, 3, 2]
	var vs := [a, b, c, d]
	for i in ix:
		if not uv.is_empty():
			st.set_uv(uv[i])
		st.add_vertex(vs[i])


## The SurfaceTool of a kit's textured surface, begun on first use.
func _part(name: String) -> SurfaceTool:
	if not tex.has(name):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tex[name] = st
	return tex[name]


## A wall's picture laid on a face in the world's own metres: across it level, up it by height, so the courses
## of one house run on into the next.
static func _wall_uv(p: Vector3, n: Vector3) -> Vector2:
	var t := Vector3(-n.z, 0, n.x)
	if t.length_squared() < 0.01:
		return Vector2(p.x, p.z) / TEX_M
	t = t.normalized()
	return Vector2(p.dot(t), -p.y) / TEX_M


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	st.set_color(col)
	st.set_normal(n)
	for v in [a, b, c]:
		st.add_vertex(v)


## A box of the given size about xf's origin. solid: it also stands in the way. part: one of a town kit's
## textured surfaces ("stone", "lime"), its picture laid on in the world's metres and tinted by col.
func box(xf: Transform3D, size: Vector3, col: Color, solid := false, glow := false, skip_bottom := true, part := "") -> void:
	var st := _glow if glow else (_part(part) if part != "" else _st)
	if glow:
		_any_glow = true
	elif part == "":
		_any = true
	var h := size * 0.5
	var b := xf.basis
	var corner := func(sx: float, sy: float, sz: float) -> Vector3: return xf * Vector3(sx * h.x, sy * h.y, sz * h.z)
	var faces := [
		[Vector3(1, 0, 0), [[1, -1, -1], [1, 1, -1], [1, 1, 1], [1, -1, 1]]],
		[Vector3(-1, 0, 0), [[-1, -1, 1], [-1, 1, 1], [-1, 1, -1], [-1, -1, -1]]],
		[Vector3(0, 1, 0), [[-1, 1, -1], [-1, 1, 1], [1, 1, 1], [1, 1, -1]]],
		[Vector3(0, -1, 0), [[-1, -1, 1], [-1, -1, -1], [1, -1, -1], [1, -1, 1]]],
		[Vector3(0, 0, 1), [[1, -1, 1], [1, 1, 1], [-1, 1, 1], [-1, -1, 1]]],
		[Vector3(0, 0, -1), [[-1, -1, -1], [-1, 1, -1], [1, 1, -1], [1, -1, -1]]],
	]
	for f in faces:
		var n: Vector3 = f[0]
		if skip_bottom and n.y < -0.5:
			continue
		var q: Array = f[1]
		var shade := 1.0 if n.y > 0.5 else (0.93 if absf(n.x) > 0.5 else 0.86)
		var c2 := Color(col.r * shade, col.g * shade, col.b * shade, col.a)
		var vs: Array = []
		for s in q:
			vs.append(corner.call(float(s[0]), float(s[1]), float(s[2])))
		var wn := (b * n).normalized()
		var uv := []
		if part != "":
			c2 = col   # (the kit's surfaces are lit by the sun as they are, not shaded by hand)
			for v in vs:
				uv.append(_wall_uv(v, wn))
		_quad(st, vs[0], vs[1], vs[2], vs[3], wn, c2, uv)
	if solid:
		shapes.append([xf, size])


## A box of a town kit's textured surface (part) with its picture laid on in the box's own frame, so it turns
## with the box: u along the box's x (along z on its x faces) at um per metre from uoff; v down the face at um per
## metre, or, given a strip (v0 < v1, fractions of the picture's height), stretched across that strip as the kit's
## trim pieces are. col tints it.
func sbox(xf: Transform3D, size: Vector3, col: Color, part: String, um := 1.0 / TEX_M, v0 := -1.0, v1 := -1.0, uoff := 0.0, solid := false) -> void:
	var st := _part(part)
	var h := size * 0.5
	for a in 3:
		var ua := 2 if a == 0 else 0
		var va := 3 - a - ua
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[a] = sg
			var pts: Array = []
			var uv: Array = []
			for d in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var p := Vector3.ZERO
				p[a] = sg * h[a]
				p[ua] = d.x * h[ua]
				p[va] = d.y * h[va]
				pts.append(p)
				var u := (p[ua] + h[ua]) * um + uoff
				var t := (h[va] - p[va]) / size[va] if va == 1 else (p[va] + h[va]) / size[va]
				uv.append(Vector2(u, v0 + t * (v1 - v0)) if v1 > v0 else Vector2(u, t * size[va] * um))
			# order the corners as box() does ((b - a) x (c - a) along the face's normal); _quad winds them
			var wn := (xf.basis * n).normalized()
			var vs: Array = []
			for p in pts:
				vs.append(xf * p)
			if (vs[1] - vs[0]).cross(vs[2] - vs[0]).dot(wn) < 0.0:
				vs.reverse()
				uv.reverse()
			_quad(st, vs[0], vs[1], vs[2], vs[3], wn, col, uv)
	if solid:
		shapes.append([xf, size])


## A flat quad of a kit's surface, its corners a, b, c, d (clockwise seen from n's side), uvs given.
func squad(part: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, uv: Array) -> void:
	_quad(_part(part), a, b, c, d, n, col, uv)


## A pitched roof over a footprint w (across, along x) by d (along z), rising h from xf's origin, its ridge along x
## (turn xf to run it the other way). Overhang is already in w and d. Its gable ends are walled in wall_col.
## roof_part, wall_part: a town kit's surfaces for the slopes (slate laid down them) and the gables.
func gable(xf: Transform3D, w: float, d: float, h: float, col: Color, wall_col: Color, roof_part := "", wall_part := "") -> void:
	if roof_part == "" or wall_part == "":
		_any = true
	var hw := w * 0.5
	var hd := d * 0.5
	var p := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3(x, y, z)
	var r0: Vector3 = p.call(-hw, h, 0.0)
	var r1: Vector3 = p.call(hw, h, 0.0)
	var f0: Vector3 = p.call(-hw, 0.0, hd)
	var f1: Vector3 = p.call(hw, 0.0, hd)
	var b0: Vector3 = p.call(-hw, 0.0, -hd)
	var b1: Vector3 = p.call(hw, 0.0, -hd)
	var nf := (r1 - r0).cross(f0 - r0).normalized()
	if nf.y < 0.0:
		nf = -nf
	var nb := (b0 - r0).cross(r1 - r0).normalized()
	if nb.y < 0.0:
		nb = -nb
	var lit := Color(col.r * 1.0, col.g * 1.0, col.b * 1.0)
	if roof_part != "":
		# slate: courses along the ridge, laid down the slope from it
		var rs := _part(roof_part)
		var ax := (r1 - r0).normalized()
		var sl := f0.distance_to(r0) / TEX_M
		var u := func(p: Vector3) -> float: return p.dot(ax) / TEX_M
		_quad(rs, f1, r1, r0, f0, nf, col, [Vector2(u.call(f1), sl), Vector2(u.call(r1), 0), Vector2(u.call(r0), 0), Vector2(u.call(f0), sl)])
		_quad(rs, b0, r0, r1, b1, nb, col, [Vector2(u.call(b0), sl), Vector2(u.call(r0), 0), Vector2(u.call(r1), 0), Vector2(u.call(b1), sl)])
		var dk := Color(col.r * 0.45, col.g * 0.45, col.b * 0.45)
		_quad(rs, f0, r0, r1, f1, -nf, dk, [Vector2(u.call(f0), sl), Vector2(u.call(r0), 0), Vector2(u.call(r1), 0), Vector2(u.call(f1), sl)])
		_quad(rs, b1, r1, r0, b0, -nb, dk, [Vector2(u.call(b1), sl), Vector2(u.call(r1), 0), Vector2(u.call(r0), 0), Vector2(u.call(b0), sl)])
	else:
		_quad(_st, f1, r1, r0, f0, nf, lit)
		_quad(_st, b0, r0, r1, b1, nb, Color(col.r * 0.82, col.g * 0.82, col.b * 0.82))
		# Both sides of the slopes, so a roof seen from beneath (from an upper window, or a low jetty) is not missing
		_quad(_st, f0, r0, r1, f1, -nf, Color(col.r * 0.5, col.g * 0.5, col.b * 0.5))
		_quad(_st, b1, r1, r0, b0, -nb, Color(col.r * 0.5, col.g * 0.5, col.b * 0.5))
	# The roof's edges given a depth: a board down from the eaves and the verges, so from the street the slope
	# reads as a roof with thickness and not a sheet whose underside one looks into
	var T := 0.16
	var dn := -xf.basis.y.normalized() * T
	var edge_c := Color(col.r * 0.4, col.g * 0.4, col.b * 0.4)
	var es := _part(roof_part) if roof_part != "" else _st
	var nx := xf.basis.x.normalized()
	var nz := xf.basis.z.normalized()
	for e in [[f0, f1, nz], [b1, b0, -nz], [r0, f0, -nx], [b0, r0, -nx], [f1, r1, nx], [r1, b1, nx]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var en: Vector3 = e[2]
		var L := a.distance_to(b) / TEX_M
		var u1 := [Vector2(0, 0.06), Vector2(0, 0), Vector2(L, 0), Vector2(L, 0.06)] if roof_part != "" else []
		var u2 := [Vector2(L, 0.06), Vector2(L, 0), Vector2(0, 0), Vector2(0, 0.06)] if roof_part != "" else []
		_quad(es, a + dn, a, b, b + dn, en, edge_c, u1)
		_quad(es, b + dn, b, a, a + dn, -en, edge_c, u2)
	# The gables, inset a hand so the roof's edge shows past them, and reaching up under the slopes all along
	# (a five-sided end: the wall's width at the foot, then up the roof's underside to the ridge), so no slit
	# is left between the gable and the roof
	var gi := 0.25
	var gz := hd - gi * 1.2
	var gy := h * (1.0 - gz / hd) - T * 0.6
	var ends: Array = []
	for gx in [-hw + gi, hw - gi]:
		var a: Vector3 = p.call(gx, 0.0, gz)
		var at: Vector3 = p.call(gx, gy, gz)
		var tp: Vector3 = p.call(gx, h - T * 0.6, 0.0)
		var bt: Vector3 = p.call(gx, gy, -gz)
		var b: Vector3 = p.call(gx, 0.0, -gz)
		if gx < 0.0:
			ends.append_array([[b, tp, a], [b, bt, tp], [a, tp, at]])
		else:
			ends.append_array([[a, tp, b], [a, at, tp], [b, tp, bt]])
	if wall_part != "":
		var ws := _part(wall_part)
		for t in ends:
			var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
			ws.set_color(wall_col)
			ws.set_normal(n)
			for v in t:
				ws.set_uv(_wall_uv(v, n))
				ws.add_vertex(v)
	else:
		for t in ends:
			_tri(_st, t[0], t[1], t[2], Color(wall_col.r * 0.9, wall_col.g * 0.9, wall_col.b * 0.9))


## Whether anything was added.
func is_empty() -> bool:
	return not _any and not _any_glow and shapes.is_empty() and tex.is_empty()


## Puts it all into the world: one mesh (and one glowing mesh), one body holding every solid box.
## kit: the town kit's materials by surface (WTownKit.mats), for the textured surfaces.
func commit(parent: Node3D, m: Material, glow_m: Material, far := 0.0, kit := {}) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	if not tex.is_empty():
		var am := ArrayMesh.new()
		for name in tex:
			var st: SurfaceTool = tex[name]
			st.generate_tangents()
			st.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, kit.get(name, m))
		var ki := MeshInstance3D.new()
		ki.mesh = am
		if far > 0.0:
			ki.visibility_range_end = far
		root.add_child(ki)
	if _any:
		var mi := MeshInstance3D.new()
		mi.mesh = _st.commit()
		mi.material_override = m
		if far > 0.0:
			mi.visibility_range_end = far
		root.add_child(mi)
	if _any_glow:
		var gi := MeshInstance3D.new()
		gi.mesh = _glow.commit()
		gi.material_override = glow_m
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0:
			gi.visibility_range_end = far * 0.7
		root.add_child(gi)
	if not shapes.is_empty():
		var body := StaticBody3D.new()
		body.collision_layer = 1
		root.add_child(body)
		for s in shapes:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = s[1]
			cs.shape = bs
			cs.transform = s[0]
			body.add_child(cs)
	return root
