class_name WBatch
extends RefCounted
## Gathers the still pieces of a place into a few meshes, one for each material, so the whole of a town
## is sent to be drawn in a few dozen calls instead of over a thousand. Only what never moves or changes
## is gathered: anything with a script of its own, anything that works (a door on its hinge, a fire, a
## chest, a bed, a crop) and anything named in `keep` stays as it was.

const CELL := 24.0   ## things drawn only near are gathered in squares this wide
const KEEP_META := ["hinge", "fire", "crop", "light", "veil", "label", "keep_apart"]


## While the world is raised (0.53): a mesh joined more than once is read back once and kept here, as arrays. A mesh's
## arrays live on the graphics card, and reading them back (as SurfaceTool.append_from does) makes the card finish
## all it was given first; the world's pieces were read back some 68,000 times, most of them the same few thousand
## meshes over and over. A made shape (a BoxMesh, a CylinderMesh) is known by what it is made of: two boxes of one
## size give the same arrays. What is joined is the same, to the byte: only where the arrays are read from changes.
static var reading := false
static var _read := {}    ## a mesh (or a made shape's makings) -> its Read, once seen twice
static var _seen := {}    ## what was seen once (a mesh by its id, so a mesh used once is let go)


## From now until forget(): shared meshes are read back once.
static func begin_reading() -> void:
	reading = true


## The world is raised: let go of the kept arrays.
static func forget() -> void:
	reading = false
	_read.clear()
	_seen.clear()


## What to join from in place of `m`: its kept arrays once it has been seen before, while the world is raised.
static func src(m: Mesh) -> Mesh:
	if not reading or m == null:
		return m
	var key = makings(m) if m is PrimitiveMesh else m
	if key == null:
		key = m
	var r = _read.get(key)
	if r != null and (r as Read).arrs.size() == m.get_surface_count():
		return r
	var seen = m.get_instance_id() if key is Mesh else key
	if r == null and not _seen.has(seen):
		_seen[seen] = true
		return m
	r = Read.new(m)
	_read[key] = r
	return r


## (0.53, 4 GB cards) A made round shape (sphere, cylinder, capsule, ring) cut with no more sides than its size
## needs: Godot's own are 64 sides round whatever their size, so an 18 cm berry or nail head was 4,224 triangles, and
## the world held some 40 million of them (about 2 GB on the card, all drawn again for the shadows). The sides are
## the fewest that keep the round within 1.5 mm of true at its size in the world, so nothing changes to the eye
## (64 sides still from about 1.2 m across). A shape under a shader of its own (which may move its points) is left.
const TRUE_TO := 0.0015
static var _lean := {}

static func lean(m: Mesh, scale: float, mat: Material = null) -> Mesh:
	if not (m is PrimitiveMesh) or mat is ShaderMaterial or (m as PrimitiveMesh).material is ShaderMaterial:
		return m
	var key = makings(m as PrimitiveMesh)
	if m is CapsuleMesh:
		var c := m as CapsuleMesh
		key = [7, c.radius, c.height, c.radial_segments, c.rings]
	if key == null:
		return m
	key = [key, snappedf(scale, 0.05), (m as PrimitiveMesh).material]
	if _lean.has(key):
		return _lean[key]
	var out: PrimitiveMesh = null
	if m is SphereMesh:
		var sm := m as SphereMesh
		var n := _sides(maxf(sm.radius, sm.height * 0.5) * scale, sm.radial_segments)
		if n < sm.radial_segments:
			out = sm.duplicate()
			(out as SphereMesh).radial_segments = n
			(out as SphereMesh).rings = mini(sm.rings, maxi(4, n / 2))
	elif m is CylinderMesh:
		var cm := m as CylinderMesh
		var n := _sides(maxf(cm.top_radius, cm.bottom_radius) * scale, cm.radial_segments)
		if n < cm.radial_segments or cm.rings > 0:
			out = cm.duplicate()
			(out as CylinderMesh).radial_segments = n
			(out as CylinderMesh).rings = 0   # (rings along the height change nothing lit by the sun)
	elif m is CapsuleMesh:
		var cp := m as CapsuleMesh
		var n := _sides(cp.radius * scale, cp.radial_segments)
		if n < cp.radial_segments:
			out = cp.duplicate()
			(out as CapsuleMesh).radial_segments = n
			(out as CapsuleMesh).rings = mini(cp.rings, maxi(2, n / 4))
	elif m is TorusMesh:
		var t := m as TorusMesh
		var tube := _sides((t.outer_radius - t.inner_radius) * 0.5 * scale, t.ring_segments)
		var around := _sides(t.outer_radius * scale, t.rings)
		if tube < t.ring_segments or around < t.rings:
			out = t.duplicate()
			(out as TorusMesh).ring_segments = tube
			(out as TorusMesh).rings = around
	_lean[key] = out if out != null else m
	return _lean[key]


## (0.53) How far a thing joined on its own (flatten) of this size (metres across, in the world) is drawn, and whether
## it casts a shadow: [reach, shadow]. A thing under 25 cm is drawn to 60 m at most and casts none; under 60 cm, to 150 m. Past those it
## is three or four pixels on a 1080p screen, but each was still sent to be drawn, and drawn again for the shadows,
## every frame: most of a raid's or a town's frame on a PC is that sending, not the card's drawing. A larger piece
## keeps what it had. reach 0 means no range of its own (drawn as far as the eye sees). (A town's pieces joined by
## merge() are left as they were: there many small pieces are one call already, and cutting them apart would add calls.)
static func small(size: float, reach: float, shadow: bool) -> Array:
	var cap := 0.0
	if size < 0.25:
		cap = 60.0
		shadow = false
	elif size < 0.6:
		cap = 150.0
	if cap > 0.0 and (reach <= 0.0 or reach > cap):
		reach = cap
	return [reach, shadow]


## (0.53) A joined mesh without its repeated points: pieces are joined point for point, three to a triangle for the
## shapes drawn in code, so the same corner was held on the card up to six times. Joining equal points (same place,
## normal, colour and UV to the bit) leaves the shape exactly as it was, in about 40% fewer points.
static func _commit(st: SurfaceTool) -> ArrayMesh:
	st.deindex()
	st.index()
	return st.commit()


## The sides a round of this radius (in metres, in the world) needs to stay within TRUE_TO of true; never more than it had.
static func _sides(r: float, had: int) -> int:
	var n := int(ceil(PI * sqrt(maxf(r, 0.0) / (2.0 * TRUE_TO))))
	n = int(ceil(n / 4.0)) * 4   # (a multiple of four: flat faces stay facing the four ways)
	return clampi(n, 8, maxi(8, had))


## How large a piece is drawn in the world: the largest of its transform's scales.
static func _reach(b: Basis) -> float:
	var sc := b.get_scale().abs()
	return maxf(sc.x, maxf(sc.y, sc.z))


## What a made shape's arrays are made from (each kind's own sizes, see PrimitiveMesh._create_mesh_array), or null for
## a kind not known here (it is then known only as itself).
static func makings(m: PrimitiveMesh) -> Variant:
	var common := [m.flip_faces, m.add_uv2, m.uv2_padding]
	if m is BoxMesh:
		var b := m as BoxMesh
		return [0, common, b.size, b.subdivide_width, b.subdivide_height, b.subdivide_depth]
	if m is CylinderMesh:
		var c := m as CylinderMesh
		return [1, common, c.top_radius, c.bottom_radius, c.height, c.radial_segments, c.rings, c.cap_top, c.cap_bottom]
	if m is SphereMesh:
		var s := m as SphereMesh
		return [2, common, s.radius, s.height, s.radial_segments, s.rings, s.is_hemisphere]
	if m is PrismMesh:
		var p := m as PrismMesh
		return [3, common, p.left_to_right, p.size, p.subdivide_width, p.subdivide_height, p.subdivide_depth]
	if m is TorusMesh:
		var t := m as TorusMesh
		return [4, common, t.inner_radius, t.outer_radius, t.rings, t.ring_segments]
	if m is PlaneMesh:   # (a QuadMesh too)
		var q := m as PlaneMesh
		return [5 if m is QuadMesh else 6, common, q.size, q.subdivide_width, q.subdivide_depth, q.center_offset, q.orientation]
	return null


## A mesh's arrays as they were read back once, held on the CPU: SurfaceTool joins from these exactly as from the mesh.
class Read extends Mesh:
	var arrs: Array = []
	var prims: Array = []
	var fmts: Array = []
	var mats: Array = []
	var box := AABB()

	func _init(m: Mesh = null) -> void:
		if m == null:
			return
		box = m.get_aabb()
		for s in m.get_surface_count():
			arrs.append(m.surface_get_arrays(s))
			prims.append((m as ArrayMesh).surface_get_primitive_type(s) if m is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES)
			fmts.append((m as ArrayMesh).surface_get_format(s) if m is ArrayMesh else 0)
			mats.append(m.surface_get_material(s))

	func _get_surface_count() -> int:
		return arrs.size()
	func _surface_get_array_len(i: int) -> int:
		return (arrs[i][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	func _surface_get_array_index_len(i: int) -> int:
		return 0 if arrs[i][Mesh.ARRAY_INDEX] == null else (arrs[i][Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	func _surface_get_arrays(i: int) -> Array:
		return arrs[i]
	func _surface_get_blend_shape_arrays(_i: int) -> Array[Array]:
		return []
	func _surface_get_lods(_i: int) -> Dictionary:
		return {}
	func _surface_get_format(i: int) -> int:
		return fmts[i]
	func _surface_get_primitive_type(i: int) -> int:
		return prims[i]
	func _surface_set_material(i: int, mt: Material) -> void:
		mats[i] = mt
	func _surface_get_material(i: int) -> Material:
		return mats[i]
	func _get_blend_shape_count() -> int:
		return 0
	func _get_blend_shape_name(_i: int) -> StringName:
		return &""
	func _set_blend_shape_name(_i: int, _n: StringName) -> void:
		pass
	func _get_aabb() -> AABB:
		return box


## Gathers the pieces under `roots` (all children of `holder`) into new meshes under `holder`.
## Gives back how many pieces were gathered.
static func merge(holder: Node3D, roots: Array, keep := {}) -> int:
	var found: Array = []
	for r in roots:
		if is_instance_valid(r):
			_collect(r, found, keep)
	if found.size() < 2:
		return 0
	# Small things drawn only near (a range of their own) are kept in cells, so each cell fades on its own
	var groups := {}
	for mi in found:
		var m: MeshInstance3D = mi
		var reach := m.visibility_range_end
		var cell := Vector2i.ZERO
		if reach > 0.0:
			cell = Vector2i(int(floor(m.global_position.x / CELL)), int(floor(m.global_position.z / CELL)))
		for s in m.mesh.get_surface_count():
			var mat: Material = m.material_override
			if mat == null:
				mat = m.get_surface_override_material(s)
			if mat == null:
				mat = m.mesh.surface_get_material(s)
			var key := [mat, reach, cell]
			if not groups.has(key):
				groups[key] = {"mat": mat, "reach": reach, "parts": [], "mid": Vector3.ZERO}
			groups[key].parts.append([m, s])
			groups[key].mid += m.global_position
	var inv := holder.global_transform.affine_inverse()
	for key in groups:
		var gr: Dictionary = groups[key]
		var mid: Vector3 = gr.mid / gr.parts.size()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in gr.parts:
			var m: MeshInstance3D = part[0]
			var xf := Transform3D(Basis.IDENTITY, -mid) * m.global_transform
			st.append_from(src(lean(m.mesh, _reach(xf.basis), gr.mat)), part[1], xf)
		var am: ArrayMesh = _commit(st)
		if am == null or am.get_surface_count() == 0:
			continue
		var out := MeshInstance3D.new()
		out.mesh = am
		out.material_override = gr.mat
		if gr.reach > 0.0:
			out.visibility_range_end = gr.reach + CELL * 0.5
		holder.add_child(out)
		out.transform = inv * Transform3D(Basis.IDENTITY, mid)
	for mi in found:
		# A plain body that only gives the piece its solidity stays where it was
		for b in (mi as Node).get_children():
			var at: Transform3D = (b as Node3D).global_transform
			mi.remove_child(b)
			holder.add_child(b)
			b.global_transform = at
		mi.free()
	return found.size()


## A piece with nothing under it but a plain solid body (no script, no marks, only its shapes).
static func _bare(m: MeshInstance3D) -> bool:
	for b in m.get_children():
		if not (b is StaticBody3D) or b.get_script() != null or not b.get_meta_list().is_empty():
			return false
		for cs in b.get_children():
			if not (cs is CollisionShape3D):
				return false
	return true


static func _collect(n: Node, found: Array, keep: Dictionary) -> void:
	if n.get_script() != null or keep.has(n):
		return
	for k in KEEP_META:
		if n.has_meta(k):
			return
	# A piece that can be used (a bed, a bench, a chest) is left whole
	if n.has_meta("body"):
		var b = n.get_meta("body")
		if b is Object and is_instance_valid(b) and (b as Object).has_meta("on_interact"):
			return
	if n is CollisionObject3D and n.has_meta("on_interact"):
		return
	if n is MeshInstance3D:
		var m := n as MeshInstance3D
		if m.mesh != null and m.visible and _bare(m) and not (m.mesh is ImmediateMesh) \
				and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY \
				and m.transparency == 0.0:
			found.append(m)
			return
	if n is Node3D and not (n as Node3D).visible:
		return
	for c in n.get_children():
		_collect(c, found, keep)


## Joins the still meshes within one thing (a node of wood or stone, a pile of rounds) into one mesh
## for each look, kept under it, so the thing still moves, shrinks and hides as one. Gives back how
## many pieces were joined.
static func flatten(n: Node3D) -> int:
	var found: Array = []
	_collect_within(n, n, found)
	if found.size() < 2:
		return 0
	var groups := {}
	for m in found:
		var mi := m as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override
			if mat == null:
				mat = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			var key := [mat, mi.material_overlay]
			if not groups.has(key):
				groups[key] = {"mat": mat, "over": mi.material_overlay, "parts": [], "shadow": false, "reach": 0.0}
			var g: Dictionary = groups[key]
			g.parts.append([mi, s])
			g.shadow = g.shadow or mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.reach = maxf(g.reach, mi.visibility_range_end) if mi.visibility_range_end > 0.0 and g.reach >= 0.0 else -1.0
	for key in groups:
		var g: Dictionary = groups[key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var up := (n.global_basis if n.is_inside_tree() else n.basis)
		for part in g.parts:
			var xf := WTrees._chain(part[0], n)
			st.append_from(src(lean((part[0] as MeshInstance3D).mesh, _reach(up * xf.basis), g.mat)), part[1], xf)
		var am: ArrayMesh = _commit(st)
		if am == null or am.get_surface_count() == 0:
			continue
		var out := MeshInstance3D.new()
		out.mesh = am
		out.material_override = g.mat
		out.material_overlay = g.over
		var fit := small(am.get_aabb().get_longest_axis_size() * _reach(up), float(g.reach) if float(g.reach) > 0.0 else 0.0, g.shadow)
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if fit[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if float(fit[0]) > 0.0:
			out.visibility_range_end = fit[0]
		n.add_child(out)
	# Deepest first: a piece's own pieces are gone before it is
	for i in range(found.size() - 1, -1, -1):
		if is_instance_valid(found[i]):
			(found[i] as Node).free()
	return found.size()


static func _collect_within(n: Node, top: Node, found: Array) -> void:
	if n != top and n.get_script() != null:
		return
	if n is MeshInstance3D:
		var m := n as MeshInstance3D
		if not m.visible:
			return
		# A piece may hold more pieces (a round with its bullet set in it): all are joined, so long as
		# nothing else hangs beneath
		for c in m.get_children():
			if not c is MeshInstance3D:
				return
		if m.mesh != null and not (m.mesh is ImmediateMesh) and m.skin == null \
				and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and m.transparency == 0.0:
			found.append(m)
		for c in m.get_children():
			_collect_within(c, top, found)
		return
	if n != top and n is Node3D and not (n as Node3D).visible:
		return
	for c in n.get_children():
		_collect_within(c, top, found)
