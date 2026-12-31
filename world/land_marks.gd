class_name WLandMarks
extends RefCounted
## The Rust Dunes' wind-cut stones (each land its own world, Phase 2): red sandstone that the wind has worked for
## a thousand years into toadstools, spires and stepped buttes, standing in clusters over the sand. They are the
## dunes' shape on the skyline, seen from far off, and a walker in the open finds shade and cover by them.
## Drawn in code (one mesh for each of three shapes, made once) and laid from the world's seed alone, so every
## machine has them where the host has; drawn in batches, each stone solid. A stone that would stand where a
## pilgrim has built is left out once the world is loaded (clear_for_pieces), so no old camp is walled in.

const CLUSTERS := 34
const VIEW := 1100.0          ## how far a stone is drawn: they are the skyline
const SEGS := 16
const RINGS := 40
## Each shape's profile up its height, 0 to 1: [height share, radius share]. A toadstool on its neck, a spire, a butte.
const SHAPES := [
	[[0.0, 1.0], [0.08, 0.82], [0.25, 0.6], [0.45, 0.44], [0.6, 0.36], [0.7, 0.4], [0.76, 0.9], [0.84, 1.05], [0.92, 0.92], [0.98, 0.5], [1.0, 0.0]],
	[[0.0, 1.0], [0.1, 0.78], [0.3, 0.6], [0.42, 0.62], [0.44, 0.5], [0.62, 0.42], [0.66, 0.46], [0.68, 0.34], [0.86, 0.22], [0.97, 0.1], [1.0, 0.0]],
	[[0.0, 1.0], [0.2, 0.96], [0.42, 0.9], [0.45, 0.72], [0.66, 0.7], [0.7, 0.55], [0.9, 0.52], [0.96, 0.42], [1.0, 0.0]],
]
## Each shape's size: [height smallest, largest, its base's radius against its height].
const SIZES := [[7.0, 13.0, 0.32], [10.0, 19.0, 0.2], [6.0, 10.0, 0.7]]

static var _meshes: Array = []

var w
var stones: Array = []        ## each: {at: Vector3, shape, h, r, batch, i}
var cleared := 0              ## how many were left out for a pilgrim's building (a testing aid too)
var _batches: Array = []      ## MultiMeshInstance3D, one for each shape
var _bodies: Array = []       ## StaticBody3D, one for each stone


## The stones of a world, laid and drawn (and solid) under w.
static func lay(world) -> WLandMarks:
	var lm := WLandMarks.new()
	lm.w = world
	lm._lay()
	return lm


func _lay() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(w.world_seed) + 5150
	var half := 950.0 * WPlaces.K
	var bi := WTerrain.BIOMES.find("dunes")
	var made := 0
	var tries := 0
	while made < CLUSTERS and tries < CLUSTERS * 200:
		tries += 1
		var c := Vector2(r.randf_range(-half, half), r.randf_range(-half, half))
		if not _open(c, bi, 0.8):
			continue
		made += 1
		var n := r.randi_range(2, 5)
		var main := r.randi() % SHAPES.size()
		for k in n:
			var a := r.randf() * TAU
			var d := 0.0 if k == 0 else r.randf_range(9.0, 26.0)
			var p := c + Vector2(cos(a), sin(a)) * d
			if k > 0 and not _open(p, bi, 0.7):
				continue
			var sh := main if r.randf() < 0.6 else r.randi() % SHAPES.size()
			var sz: Array = SIZES[sh]
			var h := r.randf_range(sz[0], sz[1]) * (1.0 if k == 0 else r.randf_range(0.55, 0.9))
			var rad := h * float(sz[2]) * r.randf_range(0.85, 1.2)
			# Set into the sand on its lowest side, so no foot hangs over a slope
			var y := minf(w.terrain.height_at(p.x - rad, p.y), minf(w.terrain.height_at(p.x + rad, p.y), minf(w.terrain.height_at(p.x, p.y - rad), w.terrain.height_at(p.x, p.y + rad))))
			stones.append({"at": Vector3(p.x, y - 0.6, p.y), "shape": sh, "h": h, "r": rad, "yaw": r.randf() * TAU, "lean": r.randf_range(-0.04, 0.04), "cl": made})
	if Net.dedicated:
		_solid()
		return
	_draw()
	_solid()


## Open sand well inside the dunes: off the roads, out of the water, clear of the places and the start.
func _open(p: Vector2, bi: int, most: float) -> bool:
	if w.terrain.biome_name(p.x, p.y) != "dunes" or w.terrain.is_water(p.x, p.y, 2.0):
		return false
	if w.terrain.weights(p.x, p.y)[bi] < most or w.terrain.road_at(p.x, p.y) > 0.0:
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
	return w.terrain.road_at(p.x + 12.0, p.y) <= 0.0 and w.terrain.road_at(p.x - 12.0, p.y) <= 0.0 and w.terrain.road_at(p.x, p.y + 12.0) <= 0.0 and w.terrain.road_at(p.x, p.y - 12.0) <= 0.0


func _basis(s: Dictionary) -> Basis:
	var b := Basis(Vector3.UP, float(s.yaw)) * Basis(Vector3.RIGHT, float(s.lean))
	return b.scaled(Vector3(float(s.r), float(s.h), float(s.r)))


## One batch for each shape in each cluster, standing at the cluster's middle: a batch is shown by how far its middle
## is (visibility range), so one batch of a shape across the whole of the dunes was hidden from anyone more than
## VIEW from the dunes' middle, however near its stones were.
func _draw() -> void:
	var mat := stone_paint()
	var groups := {}   # Vector2i(cluster, shape) -> indices of its stones
	for i in stones.size():
		var key := Vector2i(int(stones[i].get("cl", 0)), int(stones[i].shape))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(i)
	for key in groups:
		var mine: Array = groups[key]
		var mid := Vector3.ZERO
		for i in mine:
			mid += stones[i].at
		mid /= float(mine.size())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(key.y)
		mm.instance_count = mine.size()
		for j in mine.size():
			var s: Dictionary = stones[mine[j]]
			s.batch = _batches.size()
			s.i = j
			mm.set_instance_transform(j, Transform3D(_basis(s), s.at - mid))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "WindStones%d_%d" % [key.x, key.y]
		mmi.position = mid
		mmi.multimesh = mm
		if mat:
			mmi.material_override = mat
		mmi.visibility_range_end = VIEW
		mmi.visibility_range_end_margin = 60.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		w.add_child(mmi)
		_batches.append(mmi)


## The wind-cut stones' paint: the dunes' sandstone, its grain laid by the world (the shapes are stretched to
## their heights) and its beds plainer than a boulder's.
static func stone_paint() -> Material:
	var base: Material = WDress.land_stone("dunes", "moon_rock_02", WDress._mesh_of("scan", "moon_rock_02")[0] as Mesh)
	if not base is ShaderMaterial:
		return base
	var m := (base as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("tri", true)
	m.set_shader_parameter("band_k", 0.6)
	m.set_shader_parameter("top_k", 0.35)
	return m


## A body for each stone: a cylinder up its waist, and for a toadstool or a butte a wider one about its cap.
func _solid() -> void:
	for s in stones:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = s.at
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = float(s.r) * (0.55 if int(s.shape) != 2 else 0.8)
		cyl.height = float(s.h)
		cs.shape = cyl
		cs.position = Vector3(0, float(s.h) * 0.5, 0)
		body.add_child(cs)
		Calibres.mark_as(body, "stone", true)
		w.add_child(body)
		_bodies.append(body)


## Once the world is loaded: a stone that would stand in a pilgrim's camp is taken away (drawn far off, out of reach).
func clear_for_pieces(pieces: Dictionary) -> void:
	for i in stones.size():
		var s: Dictionary = stones[i]
		if s.get("gone", false):
			continue
		for pid in pieces:
			var pp: Vector3 = pieces[pid].pos
			if Vector2(pp.x, pp.z).distance_to(Vector2(s.at.x, s.at.z)) < float(s.r) * 1.2 + 6.0:
				s.gone = true
				cleared += 1
				if is_instance_valid(_bodies[i]):
					_bodies[i].queue_free()
				if s.has("batch") and _batches.size() > int(s.batch):
					(_batches[int(s.batch)] as MultiMeshInstance3D).multimesh.set_instance_transform(int(s.i), Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
				break


## Whether a point is inside one of the stones (a testing aid).
func inside(p: Vector3) -> bool:
	for s in stones:
		if s.get("gone", false):
			continue
		var d := Vector2(p.x, p.z).distance_to(Vector2(s.at.x, s.at.z))
		if d < float(s.r) * 0.5 and p.y > s.at.y and p.y < s.at.y + float(s.h):
			return true
	return false


## The unit mesh of a shape: height 1, base radius 1, its rings worn unevenly by the wind (the same on every machine).
static func mesh(sh: int) -> Mesh:
	if _meshes.is_empty():
		for k in SHAPES.size():
			_meshes.append(_make(k))
	return _meshes[sh]


static func _make(sh: int) -> Mesh:
	var prof: Array = SHAPES[sh]
	var noise := FastNoiseLite.new()
	noise.seed = 77 + sh
	noise.frequency = 1.3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	for j in RINGS + 1:
		var t := float(j) / RINGS
		# The profile's radius at this height
		var rr := 0.0
		for q in prof.size() - 1:
			var a: Array = prof[q]
			var b: Array = prof[q + 1]
			if t >= float(a[0]) and t <= float(b[0]):
				rr = lerpf(float(a[1]), float(b[1]), (t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001))
				break
		var row: Array = []
		for i in SEGS + 1:
			var ang := float(i % SEGS) / SEGS * TAU
			# Worn by the wind: lumps round the ring, and ledges where the softer beds were cut back
			var wear := 1.0 + noise.get_noise_3d(cos(ang) * 1.2, t * 3.0, sin(ang) * 1.2) * 0.28 + absf(sin(t * 37.0 + float(sh))) * 0.06
			var x := cos(ang) * rr * wear
			var z := sin(ang) * rr * wear
			row.append([Vector3(x, t, z), Vector2(float(i) / SEGS * 3.0, t * 2.5)])
		rows.append(row)
	for j in RINGS:
		for i in SEGS:
			var a: Array = rows[j][i]
			var b: Array = rows[j][i + 1]
			var c: Array = rows[j + 1][i + 1]
			var d: Array = rows[j + 1][i]
			# Clockwise from outside, which Godot draws as the front: wound the other way the stones were drawn
			# inside out, their near side missing and their light on the wrong faces (see-through, like ghosts)
			for v in [a, b, c, a, c, d]:
				st.set_uv(v[1])
				st.add_vertex(v[0])
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
