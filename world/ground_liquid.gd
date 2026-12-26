class_name WLiquid
## Standing liquid on the open ground (the Tar Marsh's pools, the isles' hot springs): laid on the ground's own
## triangles, so it lies exactly along the land however it bends, and drawn by world/ground_liquid.gdshader,
## which gives it an uneven shore. Pools near each other share one mesh.

const SPREAD := 1.35      ## the ground laid under a pool, against its radius: room for its shore to wander
const PATCH := 192.0      ## pools within a square this wide are one mesh, metres
const SEEN := 430.0       ## how far off they are drawn (the ground is drawn coarse past WTerrain.NEAR_R)


## One pool: middle, radius, turn, how narrow it is one way (1 round), and a number of its own.
static func spot(at: Vector2, r: float, turn := 0.0, thin := 1.0) -> Dictionary:
	return {"at": at, "r": r, "turn": turn, "thin": thin}


## Lays the pools under `parent`, all of one liquid. Gives back every point of the ground they were laid on (for
## the tests: with no screen a mesh keeps none), four to a cell.
static func lay(parent: Node, terrain: WTerrain, pools: Array, mat: Material, seen := SEEN) -> PackedVector3Array:
	var all := PackedVector3Array()
	var by := {}
	for p in pools:
		var k := Vector2i((p.at as Vector2 / PATCH).floor())
		(by.get_or_add(k, []) as Array).append(p)
	for k in by:
		var mid := (Vector2(k) + Vector2(0.5, 0.5)) * PATCH
		var o := Vector3(mid.x, terrain.height_at(mid.x, mid.y), mid.y)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		for p in by[k]:
			_ground_under(terrain, p, o, v, n, c, uv, idx)
		if v.is_empty():
			continue
		for q in v:
			all.append(q + o)
		if Net.dedicated:
			continue
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = seen + PATCH * 0.75
		parent.add_child(mi)
		mi.global_position = o
	return all


## The cells of the ground a pool covers, as they are drawn: the same corners, cut across the same way.
static func _ground_under(terrain: WTerrain, p: Dictionary, o: Vector3, v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, idx: PackedInt32Array) -> void:
	var at: Vector2 = p.at
	var r := float(p.r) * SPREAD
	var ce := WTerrain.CELL
	var corner := Vector2.ONE * (-WTerrain.N * WTerrain.CELL * 0.5)
	if maxf(absf(at.x), absf(at.y)) > -corner.x:   # on an isle, which has a grid of its own
		var il := terrain.isle_at(at.x, at.y, 1.2)
		if il.is_empty() or not il.has("o"):
			return
		ce = il.get("cell", WIsles.CELL)
		corner = il.o
	# What the shader is told of it: its radius, its narrowness, its turn, and a number of its own
	var tell := Color(float(p.r) / 8.0, p.thin, fposmod(p.turn, TAU) / TAU, fposmod(at.x * 0.137 + at.y * 0.073, 1.0))
	var a := Vector2i(((at - Vector2.ONE * r - corner) / ce).floor())
	var b := Vector2i(((at + Vector2.ONE * r - corner) / ce).floor())
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			var lo := corner + Vector2(i, j) * ce
			if at.clamp(lo, lo + Vector2.ONE * ce).distance_to(at) >= r:
				continue
			var base := v.size()
			for q in [lo, lo + Vector2(ce, 0), lo + Vector2(0, ce), lo + Vector2(ce, ce)]:
				v.append(Vector3(q.x, terrain.height_at(q.x, q.y), q.y) - o)
				n.append(terrain.normal_at(q.x, q.y))
				c.append(tell)
				uv.append(q - at)
			idx.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])


static func shader_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/ground_liquid.gdshader")
	m.set_shader_parameter("noise", load("res://assets/textures/blood/liquid_noise.png"))
	m.set_shader_parameter("seen", SEEN)
	return m


## Tar: thick, black and still, a slow bubble now and then, the marsh's dust caught on it.
static func tar_mat() -> ShaderMaterial:
	return shader_mat()


## A hot spring: clear green-blue water, lit a little from within, always stirring.
static func spring_mat() -> ShaderMaterial:
	var m := shader_mat()
	m.set_shader_parameter("deep", Color(0.16, 0.42, 0.44))
	m.set_shader_parameter("thin", Color(0.42, 0.6, 0.55))
	m.set_shader_parameter("body", 0.88)
	m.set_shader_parameter("skin", 0.0)
	m.set_shader_parameter("glow", Color(0.05, 0.12, 0.125))
	m.set_shader_parameter("stir", 0.12)
	m.set_shader_parameter("haste", 5.0)
	m.set_shader_parameter("shine", 0.5)
	m.set_shader_parameter("seen", 900.0)
	return m
