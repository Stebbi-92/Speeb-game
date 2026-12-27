class_name WVessels
## The vessel kit: painted materials the boats, the Lamp-Horse and the Rag-Bag share (art bible, section 4).
## The pictures come from tools/make_vessels.py. Each tile is laid on in the piece's own space, not the world's,
## so the grain and the weave move with a craft instead of swimming over it as it goes.

const TEX := "res://assets/textures/vessels/%s_%s.png"
## How many metres one tile covers, by look.
const TILE := {"planks": 2.0, "sailcloth": 2.0, "iron": 1.0, "painted": 1.0, "hide": 0.5, "sack": 0.5, "brass": 0.5, "tar": 1.0}
## Looks laid on by the mesh's own UVs: rope (round a cylinder, along its length) and the Rag-Bag's bag (round
## a sphere, crown to mouth).
const ON_UV := ["rope", "ragbag_bag"]

## Kin of darkwood and the like, as tints on the one plank picture.
const DARKWOOD := Color(0.62, 0.56, 0.52)
const PALEWOOD := Color(1.08, 1.04, 1.0)

static var _mats := {}


## The material for a look, tinted (white: as painted). For rope, `tile` is how many times the picture repeats
## along the cylinder (about 0.75 a metre for a rope of a thumb's width); for the tiled looks it scales the tile.
static func mat(look: String, tint := Color.WHITE, tile := 1.0) -> ORMMaterial3D:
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
	if look == "rope":
		m.uv1_scale = Vector3(1.0, maxf(1.0, roundf(tile)), 1.0)
	elif not look in ON_UV:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE / (float(TILE.get(look, 1.0)) * tile)
	_mats[k] = m
	return m


## A rope from a to b under n: a cylinder with the laid-strand picture along it.
static func rope(w, n: Node3D, a: Vector3, b: Vector3, r := 0.03) -> MeshInstance3D:
	var len := a.distance_to(b)
	var c: MeshInstance3D = w.cyl(Vector3.ZERO, r, len, mat("rope", Color.WHITE, len * 0.03 / r * 0.75), false, r, 6)
	WDress._own(n, c)
	c.position = (a + b) * 0.5
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD).normalized()
	c.basis = Basis(side, up, side.cross(up)).orthonormalized()
	return c


## A coil of rope lying flat at p: two or three turns stacked.
static func coil(w, n: Node3D, p: Vector3, r := 0.28) -> void:
	for i in 3:
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.06 - i * 0.03
		tm.outer_radius = r - i * 0.03
		tm.rings = 16
		tm.ring_segments = 6
		t.mesh = tm
		t.material_override = mat("rope", Color.WHITE, 6.0)
		WDress._own(n, t)
		t.position = p + Vector3(0, 0.03 + i * 0.05, 0)


## A small wooden bucket bound with iron, at p.
static func bucket(w, n: Node3D, p: Vector3) -> void:
	var b: MeshInstance3D = w.cyl(Vector3.ZERO, 0.17, 0.3, mat("planks", DARKWOOD, 0.4), false, 0.2, 10)
	WDress._own(n, b)
	b.position = p + Vector3(0, 0.15, 0)
	for y in [0.06, 0.24]:
		var band := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.17 + y * 0.1
		tm.outer_radius = 0.2 + y * 0.1
		tm.rings = 14
		tm.ring_segments = 4
		band.mesh = tm
		band.material_override = mat("iron")
		WDress._own(n, band)
		band.position = p + Vector3(0, y, 0)


## A pennant on a pole at p: a long tapering strip of cloth, tinted.
static func pennant(w, n: Node3D, p: Vector3, tall: float, tint: Color) -> Node3D:
	var pole: MeshInstance3D = w.cyl(Vector3.ZERO, 0.03, tall, mat("planks", DARKWOOD, 0.3), false, 0.025, 6)
	WDress._own(n, pole)
	pole.position = p + Vector3(0, tall * 0.5, 0)
	var flag := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.5, 1.4, 0.01)
	flag.mesh = pm
	var fm: ORMMaterial3D = mat("sailcloth", tint, 0.5).duplicate()
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	flag.material_override = fm
	var hang := Node3D.new()
	WDress._own(n, hang)
	hang.position = p + Vector3(0, tall - 0.28, 0)
	WDress._own(hang, flag)
	# Its point streams aft (-z), its flat side to the beam
	flag.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(0, 0, -0.7))
	return hang
