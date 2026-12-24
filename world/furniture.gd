class_name WFurniture
extends RefCounted
## The furniture of the towns' homes and inns (with the new town buildings on, Game.town_art): photographed
## pieces (Poly Haven, CC0, in assets/models/home/), painted over in the art bible's painted style by
## tools/paint_furniture.py (their glTFs point at the <name>_paint_*_1k.jpg maps it writes), and rugs woven in the bible's dyes (painted by
## tools/make_town_kit.py rugs), in place of the flat-coloured pieces of the build kit. Each kind has a few
## pieces, and each house takes its own, so no two homes are furnished quite alike.
##
## A piece stands as the build kit's did: on the floor, its middle at the spot given, its front toward +z and
## its back toward -z (what stands against a wall has its back a hand off the wall's line, 0.42 m behind the
## spot), with a box to bump into.

const DIR := "res://assets/models/home/%s/%s.gltf"
const SCAN := "res://assets/models/nature/%s/%s.gltf"
const RUGS := "res://assets/textures/towns/rugs/rug_%d.png"
const NEAR := 60.0   ## drawn no further than this: inside a house there is nothing to see from far off

## kind -> its pieces: [model, height to scale it to (0: as made), "scan" if from the nature scans]
const SETS := {
	"bed": [["GothicBed_01", 0.0]],
	"table": [["wooden_table_02", 0.77], ["round_wooden_table_01", 0.77], ["wooden_table_02", 0.77]],
	"chair": [["gallinera_chair", 0.0], ["painted_wooden_chair_01", 0.0], ["wooden_stool_01", 0.0]],
	"shelf": [["wooden_bookshelf_worn", 0.0], ["painted_wooden_cabinet_02", 0.0], ["chinese_cabinet", 0.0]],
	"dresser": [["GothicCommode_01", 0.0], ["painted_wooden_cabinet", 0.0], ["vintage_cabinet_01", 0.0]],
	"nightstand": [["ClassicNightstand_01", 0.0], ["painted_wooden_nightstand", 0.0]],
	"bench": [["painted_wooden_bench", 0.0], ["WoodenTable_01", 0.0]],
	"sidetable": [["small_wooden_table_01", 0.0], ["WoodenTable_03", 0.0]],
	"stove": [["barrel_stove", 0.98, "scan"]],
	"floorlamp": [["ClassicNightstand_01", 0.0], ["painted_wooden_nightstand", 0.0]],
}
## What stands against a wall, its back to it
const BACKED := ["shelf", "dresser", "nightstand", "bench", "stove", "sidetable"]
## The rugs' sizes, across by along
const RUG_SIZES := [Vector2(1.4, 2.1), Vector2(1.2, 1.8), Vector2(1.7, 2.4), Vector2(1.3, 2.0)]

static var _scenes := {}
static var _rug_m := {}


## Whether a kind is furnished from here.
static func has(kind: String) -> bool:
	return SETS.has(kind) or kind == "rug"


## One piece of a kind, the pick'th of its pieces (any whole number: it wraps). Its body is its "body" meta,
## as WBuilder._make gives one.
static func make(kind: String, pick: int) -> Node3D:
	var n := Node3D.new()
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 16
	body.collision_mask = 0
	n.add_child(body)
	n.set_meta("body", body)
	if kind == "rug":
		_rug(n, body, pick)
		return n
	var set: Array = SETS[kind]
	var spec: Array = set[absi(pick) % set.size()]
	var path: String = (SCAN if spec.size() > 2 else DIR) % [spec[0], spec[0]]
	if not _scenes.has(path):
		_scenes[path] = load(path)
	var inst: Node3D = (_scenes[path] as PackedScene).instantiate()
	n.add_child(inst)
	var ab := _aabb(inst)
	var s: float = float(spec[1]) / ab.size.y if float(spec[1]) > 0.0 else 1.0
	inst.scale = Vector3.ONE * s
	var size := ab.size * s
	var back := 0.0
	if kind in BACKED:
		back = -0.42 + size.z * 0.5   # its back a hand off the wall
	inst.position = Vector3(-ab.get_center().x * s, -ab.position.y * s, -ab.get_center().z * s + back)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as GeometryInstance3D).visibility_range_end = NEAR
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(maxf(size.x, 0.3), maxf(size.y, 0.12), maxf(size.z, 0.3))
	cs.shape = bs
	cs.position = Vector3(0, bs.size.y * 0.5, back)
	body.add_child(cs)
	if kind == "stove":
		# its fire, glowing
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.3)
		l.light_energy = 1.3
		l.omni_range = 8.0
		l.position = Vector3(0, size.y * 0.75 + 0.3, back)
		n.add_child(l)
	elif kind == "floorlamp":
		# a lantern lit on a stand by the bed or the wall
		var lan := WIsleLife.make("scan", "wooden_lantern_01")
		n.add_child(lan)
		lan.position = Vector3(0, size.y, back)
		lan.scale = Vector3.ONE * 1.1
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.5)
		l.light_energy = 1.4
		l.omni_range = 9.0
		l.position = Vector3(0, size.y + 0.4, back)
		n.add_child(l)
	return n


## A rug on the floor: one of the woven pictures at one of the sizes, its fringe let through; flat to walk over.
static func _rug(n: Node3D, body: StaticBody3D, pick: int) -> void:
	var tex_i := absi(pick) % 6
	var sz: Vector2 = RUG_SIZES[absi(pick / 6) % RUG_SIZES.size()]
	if not _rug_m.has(tex_i):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(RUGS % tex_i)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.roughness = 1.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_rug_m[tex_i] = m
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sz.x, 0.012, sz.y)
	mi.mesh = bm
	mi.material_override = _rug_m[tex_i]
	mi.position.y = 0.006
	mi.visibility_range_end = NEAR
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	# (a rug's box stays flat: a ledge a hand high in the middle of a floor stops a pilgrim dead)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(sz.x, 0.02, sz.y)
	cs.shape = bs
	cs.position.y = 0.01
	body.add_child(cs)


static func _aabb(inst: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var nd: Node = mi
		while nd != inst and nd is Node3D:
			t = (nd as Node3D).transform * t
			nd = nd.get_parent()
		t = inst.transform * t
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out
