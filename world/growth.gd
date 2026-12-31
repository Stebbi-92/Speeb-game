class_name WGrowth
extends MultiMeshInstance3D
## What grows low on each land (Stefan, 26 December: "increasing the thickness of the forest and its vegetation"):
## ferns, dead bracken and grey grass under the Dead Forest's trees, dry ash-grass on the Ash Plains, and a few
## clumps of dune grass in the Rust Dunes' hollows. Each of the three lands also grows one thing found nowhere
## else, in its accent colour from the art bible's table: spore-caps in the Dead Forest, their gills a faint
## glowing spore violet; thorn scrub in the Rust Dunes, flecked with hot yellow blossom; and on the Ash Plains,
## cinderwort, a low grey rosette whose heart holds an ember-orange glow. Drawn in code and laid only about the pilgrim, out to REACH.
## The ground is cut in CELL squares; each square's tufts come from the world seed and the square alone, so
## they are the same each time and on every machine, and a square is worked out only when it first comes near.
## The whole carpet is one batch: one draw call, no shadows, no bodies. Walking on only re-packs the batch.

const REACH := 46.0
const CELL := 8.0
const MOST := 4200        ## the batch's size; never more tufts than this at once
## Per land: tufts in each square at full sway, and what they are: [kind (0 fern, 1 grass, 2 bracken, 3 spore-cap,
## 4 thorn scrub, 5 cinderwort, 6 a low cushion of moss or lichen), weight, colour, smallest, largest, and for the land's own the accent's glow]. The colours are the bible's: grey-green bark, moss green, ochre; warm ash; sand.
const LANDS := {
	"forest": [32, [[0, 5, Color(0.25, 0.34, 0.14), 0.7, 1.3], [2, 3, Color(0.4, 0.27, 0.14), 0.6, 1.1], [1, 3, Color(0.32, 0.33, 0.19), 0.5, 0.9],
		[3, 1.2, Color(0.52, 0.47, 0.4), 0.55, 1.0, 2.2]]],
	"ash": [4, [[1, 5, Color(0.58, 0.54, 0.45), 0.4, 0.8], [2, 1, Color(0.5, 0.42, 0.32), 0.4, 0.7], [5, 1.0, Color(0.5, 0.48, 0.44), 0.7, 1.1, 1.6]]],
	"dunes": [2, [[1, 1, Color(0.66, 0.58, 0.34), 0.6, 1.1], [4, 0.8, Color(0.42, 0.3, 0.2), 0.7, 1.3, 0.0]]],
	# The marsh: sedge, and reeds standing tall at the water, a little dead bracken
	"marsh": [8, [[1, 3, Color(0.36, 0.4, 0.22), 0.8, 1.4], [1, 2, Color(0.3, 0.33, 0.18), 1.3, 2.1], [2, 0.6, Color(0.36, 0.26, 0.15), 0.6, 1.0]]],
	# The salt: hardly anything, a few dead white stalks bleached by it
	"salt": [1, [[2, 1, Color(0.72, 0.7, 0.64), 0.3, 0.6]]],
	# The basalt: grey-green lichen in cushions on the black stone, and wiry dark grass in its cracks
	"basalt": [3, [[6, 2, Color(0.42, 0.46, 0.38), 0.35, 0.7], [1, 1, Color(0.32, 0.32, 0.26), 0.4, 0.8]]],
	# The Far Shores (the art bible's ruling hues): the Frostmark's green moss over black lava, in cushions, with
	# short pale grass and a few ferns by the warm ground; the Reach's dry tufts and thorn, few and far between; the
	# Pale Steppe's silver-grey grass taller than a pilgrim, a sea of it, shorter at its edges
	"frost": [14, [[6, 6, Color(0.3, 0.44, 0.22), 0.4, 0.9], [1, 2, Color(0.5, 0.52, 0.36), 0.35, 0.7], [0, 0.6, Color(0.26, 0.36, 0.18), 0.5, 0.9]]],
	"sun": [2, [[1, 2, Color(0.72, 0.52, 0.32), 0.4, 0.8], [4, 1, Color(0.46, 0.3, 0.2), 0.6, 1.1, 0.0]]],
	"steppe": [22, [[1, 6, Color(0.66, 0.64, 0.54), 1.3, 2.3], [1, 2, Color(0.6, 0.58, 0.47), 0.6, 1.1], [2, 0.3, Color(0.55, 0.44, 0.3), 0.6, 1.0]]],
}
## Past the waste's rim the lands' noise means nothing: each isle and Far Shore grows its own (an isle its base land's)
const SHORE_GROWTH := ["frost", "sun", "steppe"]
const KINDS := 7
## Each kind's accent, where the atlas marks it (the art bible's accents: spore violet, hot yellow, ember orange)
const ACCENT := [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0), Color(0.6, 0.36, 0.78), Color(0.95, 0.76, 0.19), Color(0.88, 0.46, 0.18), Color(0, 0, 0)]

var w
var _cells := {}          ## Vector2i -> PackedFloat32Array (20 floats a tuft: transform, colour, its kind)
var _at := Vector2i(1 << 30, 0)
var _t := 0.0
var wave := 0.3           ## how strongly the wind runs over the grass in waves just now (the shader's)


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
	m.set_shader_parameter("kinds", float(KINDS))
	m.set_shader_parameter("accents", PackedColorArray(ACCENT))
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
	# A spore-cap clump: short pale stems, round caps over them, the gills under each cap marked for the glow
	for c in 6:
		var x := s * 0.5 + r.randf_range(-0.3, 0.3) * s
		var hgt := r.randf_range(0.25, 0.7) * s
		var cap := r.randf_range(0.09, 0.17) * s
		_line(img, s * 3, Vector2(x, s - 1), Vector2(x + r.randf_range(-3, 3), s - 1 - hgt), 1.6, 0.85)
		var top := Vector2(x, s - 1 - hgt)
		for yy in int(cap * 0.7):
			var half := cap * sqrt(maxf(0.0, 1.0 - pow(float(yy) / (cap * 0.7), 2.0)))
			_line(img, s * 3, top + Vector2(-half, -yy), top + Vector2(half, -yy), 1.0, 0.75 + 0.25 * float(yy) / (cap * 0.7))
		_line(img, s * 3, top + Vector2(-cap * 0.85, 1), top + Vector2(cap * 0.85, 1), 1.4, 0.6, 1.0)
	# Thorn scrub: a dry woody bush of forking twigs, hot yellow blossom at many tips
	for b in 9:
		var a0 := r.randf_range(-1.0, 1.0)
		_twig(img, s * 4, Vector2(s * 0.5 + r.randf_range(-6, 6), s - 1), a0, r.randf_range(0.3, 0.45) * s, 3, r)
	# Cinderwort: a low rosette of grey, ribbed leaves, its heart marked for an ember glow
	for l in 11:
		var a := lerpf(-1.4, 1.4, l / 10.0) + r.randf_range(-0.08, 0.08)
		var length := r.randf_range(0.25, 0.42) * s * (1.0 - absf(a) * 0.25)
		var foot := Vector2(s * 0.5, s - 1)
		var tip := foot + Vector2(sin(a), -cos(a)) * length
		_line(img, s * 5, foot, tip, 3.2 - absf(a), 0.7 + 0.25 * r.randf())
		_line(img, s * 5, foot, foot.lerp(tip, 0.8), 0.7, 0.95)
	for yy in 10:
		_line(img, s * 5, Vector2(s * 0.5 - 6 + yy * 0.3, s - 1 - yy), Vector2(s * 0.5 + 6 - yy * 0.3, s - 1 - yy), 1.0, 0.9, 1.0)
	# A cushion of moss or lichen: a low dome of short dense strokes, lit on its crown
	for b in 70:
		var u := r.randf_range(-1.0, 1.0)
		var x := s * 0.5 + u * 0.42 * s
		var top := (1.0 - u * u) * 0.34 * s + 3.0
		var foot := Vector2(x, s - 1)
		var tip := Vector2(x + r.randf_range(-3, 3), s - 1 - top * r.randf_range(0.7, 1.0))
		_line(img, s * 6, foot, tip, r.randf_range(1.6, 2.6), 0.55 + 0.4 * (1.0 - absf(u)) * r.randf_range(0.8, 1.0))
	img.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(img)
	return _atlas


## A twig of the thorn scrub: it forks as it goes, and a few of its tips blossom.
static func _twig(img: Image, x0: int, a: Vector2, ang: float, length: float, depth: int, r: RandomNumberGenerator) -> void:
	var b := a + Vector2(sin(ang), -cos(ang)) * length
	_line(img, x0, a, b, 0.6 + depth * 0.45, 0.7 + 0.1 * depth)
	if depth == 0:
		if r.randf() < 0.6:
			for q in 3:
				_line(img, x0, b + Vector2(r.randf_range(-2, 2), r.randf_range(-2, 2)), b, 1.8, 0.95, 1.0)
		return
	for f in 2:
		_twig(img, x0, b, ang + r.randf_range(0.25, 0.7) * (-1.0 if f == 0 else 1.0), length * r.randf_range(0.55, 0.75), depth - 1, r)


## A soft line of value v (the tuft's light and shade) into one column of the atlas; accent 1 marks it as the
## kind's accent colour (green channel) instead of its own.
static func _line(img: Image, x0: int, a: Vector2, b: Vector2, wide: float, v: float, accent := 0.0) -> void:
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
				if c.a < 1.0 or c.r < v or accent > c.g:
					img.set_pixel(x0 + x, y, Color(maxf(c.r, v), maxf(c.g, accent), c.b, 1.0))


func _process(delta: float) -> void:
	if w == null or w.player == null or w.terrain == null:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	var p: Vector3 = w.player.global_position
	# The wind runs over the grass in waves: on the Pale Steppe every blade moves with it, elsewhere less
	var ls = w.get("lands")
	var wind: float = clampf(float(w.sea.wind), 0.0, 1.0) if w.get("sea") and w.sea else 0.5
	var steppe := 1.0 if ls != null and str(ls.land) == "steppe" else 0.0
	wave = lerpf(wave, (0.3 + 0.7 * steppe) * (0.35 + 0.65 * wind), 0.3)
	var wa: float = w.sea.wind_ang if w.get("sea") and w.sea else 0.6
	var m := material_override as ShaderMaterial
	if m:
		m.set_shader_parameter("wave", wave)
		m.set_shader_parameter("wind_dir", Vector2(cos(wa), sin(wa)))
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


## Past the waste's rim, what a square grows is its isle's or Far Shore's own ("" in the waste, where the lands' sway
## decides): a Far Shore its own land, another isle its base land. None out on the open sea.
func own_land(q: Vector2) -> String:
	if maxf(absf(q.x), absf(q.y)) <= WTerrain.N * WTerrain.CELL * 0.5:
		return ""
	var il: Dictionary = w.terrain.isle_at(q.x, q.y, 1.2) if w.terrain.has_method("isle_at") else {}
	if il.is_empty():
		return "none"
	return str(il.key) if str(il.key) in SHORE_GROWTH else str(il.get("base", "none"))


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
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(w.world_seed), k.x, k.y, "growth"])
	var own := own_land(mid)
	var wts: PackedFloat32Array = t.weights(mid.x, mid.y) if own == "" else PackedFloat32Array()
	for land in LANDS:
		var li: int = WTerrain.BIOMES.find(land)
		var sway: float = (1.0 if land == own else 0.0) if own != "" else (wts[li] if li >= 0 else 0.0)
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
				col.r, col.g, col.b, 1.0, float(pick[0]), r.randf(), float(pick[5]) if pick.size() > 5 else 0.0, 0.0])
	return out
