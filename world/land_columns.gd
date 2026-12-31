class_name WLandColumns
extends RefCounted
## The Basalt Heights' own shape on the skyline (each land its own world, the audit of 31 December): stands of
## six-sided basalt columns where the old flows cooled and cracked, packed side by side like organ pipes, some
## stepped up in a stair, some broken short. Blue-black, a little lichen on their tops (WDress.STONE.basalt). A
## walker finds cover among them and a high place to look out from. Drawn in code and laid from
## the world's seed alone (the same on every machine), a batch for each stand; each column solid. A stand that would stand where a pilgrim
## has built is left out once the world is loaded (clear_for_pieces), as the dunes' stones are.

const STANDS := 26
const VIEW := 1000.0
const SIDES := 6

static var _mesh: Mesh

var w
var columns: Array = []       ## each: {at: Vector3 (its foot), r, h, tilt: Vector2, yaw, stand, i}
var stands: Array = []        ## each stand's middle (flat)
var cleared := 0              ## how many columns were left out for a pilgrim's building (a testing aid too)
var _batches: Array = []      ## MultiMeshInstance3D, one for each stand
var _bodies: Array = []       ## StaticBody3D, one for each column


static func lay(world) -> WLandColumns:
	var lc := WLandColumns.new()
	lc.w = world
	lc._lay()
	return lc


func _lay() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(w.world_seed) + 6262
	var half := 950.0 * WPlaces.K
	var bi := WTerrain.BIOMES.find("basalt")
	var tries := 0
	while stands.size() < STANDS and tries < STANDS * 200:
		tries += 1
		var c := Vector2(r.randf_range(-half, half), r.randf_range(-half, half))
		if not _open(c, bi, 0.82, -1):
			continue
		var si := stands.size()
		stands.append(c)
		# Packed on a six-sided grid: each column's middle a column's width from its neighbours
		var rad := r.randf_range(0.9, 1.35)
		var step := rad * 1.74
		var rings := r.randi_range(1, 3)
		var tall := r.randf_range(5.0, 12.0)
		var way := Vector2.from_angle(r.randf() * TAU)   # a stair climbs this way
		var stair := r.randf() < 0.45
		var yaw := r.randf() * TAU
		for q in range(-rings, rings + 1):
			for s in range(maxi(-rings, -q - rings), mini(rings, -q + rings) + 1):
				var off := (Vector2(step, 0).rotated(yaw) * (q + s * 0.5) + Vector2(0, step * 0.866).rotated(yaw) * s)
				if off.length() > rings * step * 0.95 and r.randf() < 0.5:
					continue   # a ragged edge, not a neat hexagon
				var p := c + off
				if off != Vector2.ZERO and not _open(p, bi, 0.7, si):
					continue
				var k := 1.0 - off.length() / (rings * step + 0.01) * 0.55
				if stair:
					k = 0.35 + 0.65 * clampf(0.5 + off.dot(way) / (rings * step * 2.0 + 0.01), 0.0, 1.0)
				var h := tall * k * r.randf_range(0.8, 1.1)
				if r.randf() < 0.12:
					h *= r.randf_range(0.25, 0.5)   # broken short
				h = maxf(h, 1.2)
				# Set into the ground on its lowest side, so no foot hangs over a slope
				var y := minf(minf(w.terrain.height_at(p.x - rad, p.y), w.terrain.height_at(p.x + rad, p.y)), minf(w.terrain.height_at(p.x, p.y - rad), w.terrain.height_at(p.x, p.y + rad)))
				columns.append({"at": Vector3(p.x, y - 0.5, p.y), "r": rad * r.randf_range(0.95, 1.05), "h": h + 0.5, "yaw": yaw,
					"tilt": Vector2(r.randf_range(-0.03, 0.03), r.randf_range(-0.03, 0.03)), "stand": si})
	if not Net.dedicated:
		_draw()
	_solid()


## Open ground well inside the Basalt Heights: off the roads, out of the water, clear of the places, the start and
## the other stands (own: the stand this column is of, or -1).
func _open(p: Vector2, bi: int, most: float, own: int) -> bool:
	if w.terrain.biome_name(p.x, p.y) != "basalt" or w.terrain.is_water(p.x, p.y, 2.0):
		return false
	if w.terrain.weights(p.x, p.y)[bi] < most or w.terrain.road_at(p.x, p.y) > 0.0:
		return false
	if w.terrain.normal_at(p.x, p.y).y < 0.86:
		return false
	if w.in_city(p, 40.0) or not w._clear_of_places(p, 90.0, 40.0):
		return false
	for l in w.lairs:
		if p.distance_to(Vector2(l.pos.x, l.pos.z)) < 50.0:
			return false
	for wd in w.waysides:
		if p.distance_to(Vector2(wd.pos.x, wd.pos.z)) < 30.0:
			return false
	for q in w._landmark_spots:
		if p.distance_to(Vector2(q.x, q.y) if q is Vector2 else Vector2(q.x, q.z)) < 40.0:
			return false
	for k in stands.size():
		if k != own and p.distance_to(stands[k]) < 80.0:
			return false   # each stand on its own
	if w.get("land_marks") != null:
		for st in w.land_marks.stones:
			if p.distance_to(Vector2(st.at.x, st.at.z)) < 30.0:
				return false
	return w.terrain.road_at(p.x + 14.0, p.y) <= 0.0 and w.terrain.road_at(p.x - 14.0, p.y) <= 0.0 and w.terrain.road_at(p.x, p.y + 14.0) <= 0.0 and w.terrain.road_at(p.x, p.y - 14.0) <= 0.0


func _basis(c: Dictionary) -> Basis:
	var b := Basis(Vector3.UP, float(c.yaw)) * Basis(Vector3.RIGHT, (c.tilt as Vector2).x) * Basis(Vector3.FORWARD, (c.tilt as Vector2).y)
	return b.scaled(Vector3(float(c.r), float(c.h), float(c.r)))


## One batch for each stand, standing at its middle, so each is shown by how far it is (see WLandMarks._draw).
func _draw() -> void:
	var mat := paint()
	for si in stands.size():
		var mine: Array = []
		for i in columns.size():
			if int(columns[i].stand) == si:
				mine.append(i)
		if mine.is_empty():
			continue
		var mid := Vector3(stands[si].x, 0.0, stands[si].y)
		mid.y = columns[mine[0]].at.y
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh()
		mm.instance_count = mine.size()
		for j in mine.size():
			var c: Dictionary = columns[mine[j]]
			c.batch = _batches.size()
			c.i = j
			mm.set_instance_transform(j, Transform3D(_basis(c), c.at - mid))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "BasaltColumns%d" % si
		mmi.position = mid
		mmi.multimesh = mm
		if mat:
			mmi.material_override = mat
		mmi.visibility_range_end = VIEW
		mmi.visibility_range_end_margin = 60.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		w.add_child(mmi)
		_batches.append(mmi)


## The columns' paint: the basalt's own blue-black, its grain laid by the world (the columns are stretched to their
## heights), lichen on the tops.
static func paint() -> Material:
	var base: Material = WDress.land_stone("basalt", "rock_07", WDress._mesh_of("scan", "rock_07")[0] as Mesh)
	if not base is ShaderMaterial:
		var m0 := StandardMaterial3D.new()
		m0.albedo_color = Color(0.18, 0.19, 0.22)
		m0.roughness = 0.85
		return m0
	var m := (base as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("tri", true)
	m.set_shader_parameter("top_k", 0.45)
	return m


## A body for each column: a cylinder its full height.
func _solid() -> void:
	for c in columns:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = c.at
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = float(c.r) * 0.92
		cyl.height = float(c.h)
		cs.shape = cyl
		cs.position = Vector3(0, float(c.h) * 0.5, 0)
		body.add_child(cs)
		Calibres.mark_as(body, "stone", true)
		w.add_child(body)
		_bodies.append(body)


## Once the world is loaded: a column that would stand in a pilgrim's camp is taken away.
func clear_for_pieces(pieces: Dictionary) -> void:
	for i in columns.size():
		var c: Dictionary = columns[i]
		if c.get("gone", false):
			continue
		for pid in pieces:
			var pp: Vector3 = pieces[pid].pos
			if Vector2(pp.x, pp.z).distance_to(Vector2(c.at.x, c.at.z)) < float(c.r) * 1.2 + 6.0:
				c.gone = true
				cleared += 1
				if is_instance_valid(_bodies[i]):
					_bodies[i].queue_free()
				if c.has("batch") and _batches.size() > int(c.batch):
					(_batches[int(c.batch)] as MultiMeshInstance3D).multimesh.set_instance_transform(int(c.i), Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
				break


## Whether a point is inside one of the columns (a testing aid).
func inside(p: Vector3) -> bool:
	for c in columns:
		if c.get("gone", false):
			continue
		if Vector2(p.x, p.z).distance_to(Vector2(c.at.x, c.at.z)) < float(c.r) * 0.8 and p.y > c.at.y and p.y < c.at.y + float(c.h):
			return true
	return false


## The unit column: six sides, height 1, its corners radius 1, its top a flat cap a little cracked off true.
static func mesh() -> Mesh:
	if _mesh:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array = []
	for i in SIDES:
		var a := TAU * i / SIDES
		ring.append(Vector2(cos(a), sin(a)))
	# The sides: each face its own flat normal, wound clockwise seen from outside so its front looks out (see
	# WLandMarks._make)
	for i in SIDES:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i + 1) % SIDES]
		var n := Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5).normalized()
		var v0 := Vector3(a.x, 0, a.y)
		var v1 := Vector3(b.x, 0, b.y)
		var v2 := Vector3(b.x, 1, b.y)
		var v3 := Vector3(a.x, 1, a.y)
		var u0 := float(i) / SIDES * 3.0
		var u1 := float(i + 1) / SIDES * 3.0
		for v in [[v0, Vector2(u0, 2)], [v1, Vector2(u1, 2)], [v2, Vector2(u1, 0)], [v0, Vector2(u0, 2)], [v2, Vector2(u1, 0)], [v3, Vector2(u0, 0)]]:
			st.set_normal(n)
			st.set_uv(v[1])
			st.add_vertex(v[0])
	# The top: a fan from its middle, a little lower at one corner as the cooling cracked it
	var mid := Vector3(0, 0.99, 0)
	for i in SIDES:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i + 1) % SIDES]
		var ya := 1.0 - (0.04 if i == 2 else 0.0)
		var yb := 1.0 - (0.04 if (i + 1) % SIDES == 2 else 0.0)
		for v in [mid, Vector3(a.x, ya, a.y), Vector3(b.x, yb, b.y)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x, v.z) * 0.5 + Vector2(0.5, 0.5))
			st.add_vertex(v)
	st.generate_tangents()
	_mesh = st.commit()
	return _mesh
