class_name WCityBlock
extends RefCounted
## Many plain shapes gathered into one mesh, coloured per vertex, with their solid parts gathered into one body:
## how the city's terraces of shells stand by the hundred without a node for every wall (0.41).

var _st := SurfaceTool.new()     ## the coloured shapes
var _glow := SurfaceTool.new()   ## lit windows and lamps: drawn with the glowing material
var _any := false
var _any_glow := false
var shapes: Array = []           ## [Transform3D, size] for each solid box


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_glow.begin(Mesh.PRIMITIVE_TRIANGLES)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_normal(n)
	# Godot's front faces wind clockwise seen from outside
	for v in [a, c, b, a, d, c]:
		st.add_vertex(v)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	st.set_color(col)
	st.set_normal(n)
	for v in [a, b, c]:
		st.add_vertex(v)


## A box of the given size about xf's origin. solid: it also stands in the way.
func box(xf: Transform3D, size: Vector3, col: Color, solid := false, glow := false, skip_bottom := true) -> void:
	var st := _glow if glow else _st
	if glow:
		_any_glow = true
	else:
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
		_quad(st, vs[0], vs[1], vs[2], vs[3], (b * n).normalized(), c2)
	if solid:
		shapes.append([xf, size])


## A pitched roof over a footprint w (across, along x) by d (along z), rising h from xf's origin, its ridge along x
## (turn xf to run it the other way). Overhang is already in w and d. Its gable ends are walled in wall_col.
func gable(xf: Transform3D, w: float, d: float, h: float, col: Color, wall_col: Color) -> void:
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
	_quad(_st, f1, r1, r0, f0, nf, lit)
	_quad(_st, b0, r0, r1, b1, nb, Color(col.r * 0.82, col.g * 0.82, col.b * 0.82))
	# Both sides of the slopes, so a roof seen from beneath (from an upper window, or a low jetty) is not missing
	_quad(_st, f0, r0, r1, f1, -nf, Color(col.r * 0.5, col.g * 0.5, col.b * 0.5))
	_quad(_st, b1, r1, r0, b0, -nb, Color(col.r * 0.5, col.g * 0.5, col.b * 0.5))
	# The gables, inset a hand so the roof's edge shows past them
	var gi := 0.25
	var g0a: Vector3 = p.call(-hw + gi, 0.0, hd - gi * 1.2)
	var g0b: Vector3 = p.call(-hw + gi, 0.0, -hd + gi * 1.2)
	var g0t: Vector3 = p.call(-hw + gi, h - gi, 0.0)
	var g1a: Vector3 = p.call(hw - gi, 0.0, hd - gi * 1.2)
	var g1b: Vector3 = p.call(hw - gi, 0.0, -hd + gi * 1.2)
	var g1t: Vector3 = p.call(hw - gi, h - gi, 0.0)
	_tri(_st, g0b, g0t, g0a, Color(wall_col.r * 0.9, wall_col.g * 0.9, wall_col.b * 0.9))
	_tri(_st, g1a, g1t, g1b, Color(wall_col.r * 0.9, wall_col.g * 0.9, wall_col.b * 0.9))


## Whether anything was added.
func is_empty() -> bool:
	return not _any and not _any_glow and shapes.is_empty()


## Puts it all into the world: one mesh (and one glowing mesh), one body holding every solid box.
func commit(parent: Node3D, m: Material, glow_m: Material, far := 0.0) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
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
