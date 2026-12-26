class_name WGrowth
extends MultiMeshInstance3D
## What grows low on each land (Stefan, 26 December: "increasing the thickness of the forest and its vegetation"):
## ferns, dead bracken and grey grass under the Dead Forest's trees, dry ash-grass on the Ash Plains, and a few
## clumps of dune grass in the Rust Dunes' hollows. Drawn in code and laid only about the pilgrim, out to REACH.
## The ground is cut in CELL squares; each square's tufts come from the world seed and the square alone, so
## they are the same each time and on every machine, and a square is worked out only when it first comes near.
## The whole carpet is one batch: one draw call, no shadows, no bodies. Walking on only re-packs the batch.

const REACH := 46.0
const CELL := 8.0
const MOST := 4200        ## the batch's size; never more tufts than this at once
## Per land: tufts in each square at full sway, and what they are: [kind (0 fern, 1 grass, 2 bracken), weight,
## colour, smallest, largest]. The colours are the bible's: grey-green bark, moss green, ochre; warm ash; sand.
const LANDS := {
	"forest": [30, [[0, 5, Color(0.25, 0.34, 0.14), 0.7, 1.3], [2, 3, Color(0.4, 0.27, 0.14), 0.6, 1.1], [1, 3, Color(0.32, 0.33, 0.19), 0.5, 0.9]]],
	"ash": [3, [[1, 5, Color(0.58, 0.54, 0.45), 0.4, 0.8], [2, 1, Color(0.5, 0.42, 0.32), 0.4, 0.7]]],
	"dunes": [1, [[1, 1, Color(0.66, 0.58, 0.34), 0.6, 1.1]]],
	"marsh": [6, [[1, 1, Color(0.36, 0.4, 0.22), 0.8, 1.4]]],
}
const KINDS := 3

var w
var _cells := {}          ## Vector2i -> PackedFloat32Array (20 floats a tuft: transform, colour, its kind)
var _at := Vector2i(1 << 30, 0)
var _t := 0.0


func setup(world) -> WGrowth:
	w = world
	return self


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _tuft_mesh()
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://world/growth.gdshader")
	m.set_shader_parameter("atlas", atlas())
	m.set_shader_parameter("reach", REACH)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Laid about the pilgrim: never culled by a box drawn before they walked
	custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1500, 10000))


## Two quads crossed, standing on their foot, a metre each way.
static func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var a := k * PI * 0.5 + 0.3
		var d := Vector3(cos(a), 0, sin(a)) * 0.5
		var n := Vector3(-d.z, 0.0, d.x).normalized()
		var q := [-d, d, d + Vector3.UP, -d + Vector3.UP]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(uv[i])
			st.add_vertex(q[i])
	return st.commit()


static var _atlas: ImageTexture

## The three tufts painted in code, side by side: a fern's fronds, a clump of grass, a curl of dead bracken.
## White on clear: the colour is each tuft's own.
static func atlas() -> ImageTexture:
	if _atlas:
		return _atlas
	var s := 128
	var img := Image.create(s * KINDS, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	# A fern: fronds from the foot, each a stem with leaflets that shorten toward its tip
	for f in 7:
		var ang := lerpf(-1.15, 1.15, f / 6.0) + r.randf_range(-0.1, 0.1)
		var length := r.randf_range(0.7, 0.95) * s
		var bend := r.randf_range(0.25, 0.45) * signf(ang + 0.001)
		var prev := Vector2(s * 0.5, s - 1)
		for i in 40:
			var t := i / 39.0
			var a := ang + bend * t * t
			var p := Vector2(s * 0.5, s - 1) + Vector2(sin(a), -cos(a)) * length * t
			_line(img, 0, prev, p, 1.2, 0.85 + 0.15 * t)
			if i % 3 == 0 and t > 0.12:
				var leaf := (1.0 - t) * 0.16 * s + 2.0
				for side: float in [-1.0, 1.0]:
					var la := a + side * 1.1
					_line(img, 0, p, p + Vector2(sin(la), -cos(la)) * leaf, 1.6 * (1.0 - t) + 0.8, 0.75 + 0.25 * t)
			prev = p
	# Grass: thin blades, a few tall, most short, leaning
	for b in 46:
		var x := s * 0.5 + r.randf_range(-0.28, 0.28) * s
		var hgt := r.randf_range(0.35, 0.98) * s
		var lean := r.randf_range(-0.35, 0.35) * s
		var prev := Vector2(x, s - 1)
		for i in 16:
			var t := (i + 1) / 16.0
			var p := Vector2(x + lean * t * t, s - 1 - hgt * t)
			_line(img, s, prev, p, 1.6 * (1.0 - t) + 0.5, 0.7 + 0.3 * t)
			prev = p
	# Bracken: a few stiff stems that fork and curl over at the top, broken leaflets along them
	for b in 5:
		var x := s * 0.5 + r.randf_range(-0.22, 0.22) * s
		var hgt := r.randf_range(0.6, 0.92) * s
		var side := -1.0 if b % 2 == 0 else 1.0
		var prev := Vector2(x, s - 1)
		for i in 24:
			var t := (i + 1) / 24.0
			var p := Vector2(x + side * pow(t, 3.0) * 0.32 * s, s - 1 - hgt * sin(t * 1.35) / sin(1.35))
			_line(img, s * 2, prev, p, 1.4, 0.8 + 0.2 * t)
			if i % 2 == 0 and t > 0.25:
				for sd in [-1.0, 1.0]:
					var q := p + Vector2(sd * r.randf_range(0.04, 0.1) * s, r.randf_range(0.0, 0.05) * s)
					_line(img, s * 2, p, q, 1.2, 0.6 + 0.4 * r.randf())
			prev = p
	img.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(img)
	return _atlas


## A soft line of value v (the tuft's light and shade) into one column of the atlas.
static func _line(img: Image, x0: int, a: Vector2, b: Vector2, wide: float, v: float) -> void:
	var s := img.get_height()
	var n := maxi(1, int(a.distance_to(b) * 1.5))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var rr := int(ceil(wide))
		for dy in range(-rr, rr + 1):
			for dx in range(-rr, rr + 1):
				var x := int(p.x) + dx
				var y := int(p.y) + dy
				if x < 0 or y < 0 or x >= s or y >= s:
					continue
				var d := Vector2(dx, dy).length()
				if d > wide:
					continue
				var c := img.get_pixel(x0 + x, y)
				if c.a < 1.0 or c.r < v:
					img.set_pixel(x0 + x, y, Color(maxf(c.r, v), maxf(c.g, v), maxf(c.b, v), 1.0))


func _process(delta: float) -> void:
	if w == null or w.player == null or w.terrain == null:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	var p: Vector3 = w.player.global_position
	var under: bool = w.hall != null and w.hall.inside(p)
	visible = not under
	if under:
		return
	var c := Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))
	if c == _at:
		return
	_at = c
	relay(p)


## Re-packs the batch for the squares within REACH of p, working out any that are new.
func relay(p: Vector3) -> void:
	var c := Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))
	var r := int(ceil(REACH / CELL))
	var want := {}
	for j in range(c.y - r, c.y + r + 1):
		for i in range(c.x - r, c.x + r + 1):
			var mid := Vector2((i + 0.5) * CELL, (j + 0.5) * CELL)
			if mid.distance_to(Vector2(p.x, p.z)) > REACH + CELL * 0.7:
				continue
			var k := Vector2i(i, j)
			want[k] = _cells[k] if _cells.has(k) else cell(k)
	_cells = want
	var buf := PackedFloat32Array()
	for k in want:
		buf.append_array(want[k])
	var n := mini(buf.size() / 20, MOST)
	buf.resize(MOST * 20)
	multimesh.buffer = buf
	multimesh.visible_instance_count = n


## One square's tufts: from the seed and the square alone. None on roads, in towns and camps, or under water.
func cell(k: Vector2i) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var mid := Vector2((k.x + 0.5) * CELL, (k.y + 0.5) * CELL)
	var t = w.terrain
	if t.is_water(mid.x, mid.y, 0.3) or t.road_at(mid.x, mid.y) > 0.3:
		return out
	var g := Vector3(mid.x, 0, mid.y)
	if w.settlement_at(g, 6.0) != "" or w.base_at(g, 4.0) >= 0 or w.gentle_at(g) and t.biome_name(mid.x, mid.y) != "ash":
		return out
	var wts: PackedFloat32Array = t.weights(mid.x, mid.y)
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(w.world_seed), k.x, k.y, "growth"])
	for land in LANDS:
		var li: int = WTerrain.BIOMES.find(land)
		var sway: float = wts[li] if li >= 0 else 0.0
		if sway < 0.25:
			continue
		var spec: Array = LANDS[land]
		var n := int(round(float(spec[0]) * smoothstep(0.25, 0.75, sway) * r.randf_range(0.6, 1.4)))
		var kinds: Array = spec[1]
		var all_w := 0.0
		for kd in kinds:
			all_w += float(kd[1])
		for i in n:
			var x := (k.x + r.randf()) * CELL
			var z := (k.y + r.randf()) * CELL
			var pick: Array = kinds[0]
			var roll := r.randf() * all_w
			for kd in kinds:
				roll -= float(kd[1])
				if roll <= 0.0:
					pick = kd
					break
			# The dune grass keeps to the hollows, out of the wind
			if land == "dunes" and t.normal_at(x, z).y > 0.985 and r.randf() < 0.5:
				continue
			var y: float = t.height_at(x, z)
			var s := r.randf_range(float(pick[3]), float(pick[4]))
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.85, 1.2), s))
			var col: Color = (pick[2] as Color).lerp(Color(0.5, 0.45, 0.35), r.randf_range(0.0, 0.25))
			col = col * r.randf_range(0.85, 1.1)
			out.append_array([b.x.x, b.y.x, b.z.x, x, b.x.y, b.y.y, b.z.y, y - 0.05, b.x.z, b.y.z, b.z.z, z,
				col.r, col.g, col.b, 1.0, float(pick[0]), r.randf(), 0.0, 0.0])
	return out
