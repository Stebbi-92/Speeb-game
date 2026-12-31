class_name FormCrowd
extends MultiMeshInstance3D
## The far forms of one kind, all drawn at once: each frame every SculptForm too far to pose hands in where it
## stands and how far through its stride it is, and this draws them all with one MultiMesh, the skin bending
## by moves baked into a texture (tools/make_forms.gd). One draw for the whole kind, however many there are.

static var _crowds := {}
static var _skin_mats := {}
static var drawn := {}         ## (testing aid) how many each kind's crowd drew last frame, by kind
static var drawn_own := {}     ## (testing aid) and how many of them in a look of their own

var kind := ""
var _xf: Array[Transform3D] = []
var _cd: PackedColorArray = []


## The painted material for a kind's near skin.
static func skin_material(k: String) -> ShaderMaterial:
	if not _skin_mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/form_skin_ghost.gdshader") if SculptForm.data(k).get("ghost", false) else preload("res://scripts/form_skin.gdshader")
		m.set_shader_parameter("warn", SculptForm.data(k).warn)
		m.set_shader_parameter("hide", SculptForm.data(k).get("hide", Color(1, 1, 1)))
		m.set_shader_parameter("grain", float(SculptForm.data(k).get("grain", 1.0)))
		m.set_shader_parameter("heat", float(SculptForm.data(k).get("heat", 0.0)))
		m.set_shader_parameter("cloth", SculptForm.data(k).get("cloth", Color(1, 1, 1)))
		m.set_shader_parameter("dye_from", float(SculptForm.data(k).get("dye_from", 0.0)))
		m.set_shader_parameter("pupil", _slit(SculptForm.data(k)))
		m.set_shader_parameter("flesh", SculptForm.data(k).get("flesh", Color(1, 1, 1)))
		m.set_shader_parameter("dust_k", float(SculptForm.data(k).get("dust_k", 1.0)))
		_own(m, SculptForm.data(k))
		_fur(m, SculptForm.data(k))
		_skin_mats[k] = m
	return _skin_mats[k]


## Whether its eyes have a form's slit of a pupil: every form's do, but not a living person's (an Unlit's smoked
## goggles), nor a beast's, nor a thing made of fire (its data's "pupil" says otherwise).
static func _slit(d: Dictionary) -> float:
	var living: bool = (d.get("folk", false) and not d.get("dead", false)) or d.has("fur")
	return float(d.get("pupil", 0.0 if living else 1.0))


## How far one person of the kind may look unlike the next, and the pieces it wears where no one has said.
static func _own(m: ShaderMaterial, d: Dictionary) -> void:
	m.set_shader_parameter("vary", float(d.get("vary", 0.0)))
	m.set_shader_parameter("pieces", int((d.get("pieces", {}) as Dictionary).get("default", 0)))


## A beast's coat (its fur's dark and pale, its spots and its tail's rings), where it has one.
static func _fur(m: ShaderMaterial, d: Dictionary) -> void:
	if not d.has("fur"):
		return
	var f: Dictionary = d.fur
	m.set_shader_parameter("fur_dark", f.get("dark", Color(.3, .27, .24)))
	m.set_shader_parameter("fur_pale", f.get("pale", Color(.85, .82, .76)))
	m.set_shader_parameter("fur_spots", float(f.get("spots", 0.0)))
	m.set_shader_parameter("fur_rings", float(f.get("rings", 0.0)))
	m.set_shader_parameter("fur_tail", float(f.get("tail_z", -99.0)))


## A far form of kind k stands at xf, phase ph (0..1) through gait g (an index into SculptForm.GAITS), in its
## own look (a person's: SculptForm.own).
static func add(k: String, xf: Transform3D, ph: float, g: int, own := Vector4.ZERO) -> void:
	var c = _crowds.get(k)   # untyped: after a scene change it may hold a freed crowd, which a typed var refuses
	if c == null or not is_instance_valid(c):
		var d := SculptForm.data(k)
		if not d.has("moves") or not d.has("mesh_low"):
			return
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.current_scene == null:
			return
		c = FormCrowd.new()
		c.kind = k
		c.name = "FormCrowd_" + k
		tree.current_scene.add_child(c)
		_crowds[k] = c
	c._add(xf, ph, g, own)


func _ready() -> void:
	var d := SculptForm.data(kind)
	var mv: FormMoves = d.moves
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = d.mesh_low
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/form_crowd_ghost.gdshader") if d.get("ghost", false) else preload("res://scripts/form_crowd.gdshader")
	m.set_shader_parameter("warn", d.warn)
	m.set_shader_parameter("hide", d.get("hide", Color(1, 1, 1)))
	m.set_shader_parameter("grain", float(d.get("grain", 1.0)))
	m.set_shader_parameter("heat", float(d.get("heat", 0.0)))
	m.set_shader_parameter("cloth", d.get("cloth", Color(1, 1, 1)))
	m.set_shader_parameter("dye_from", float(d.get("dye_from", 0.0)))
	m.set_shader_parameter("pupil", _slit(d))
	m.set_shader_parameter("flesh", d.get("flesh", Color(1, 1, 1)))
	m.set_shader_parameter("dust_k", float(d.get("dust_k", 1.0)))
	_own(m, d)
	_fur(m, d)
	m.set_shader_parameter("moves", ImageTexture.create_from_image(mv.image))
	m.set_shader_parameter("vw", int(mv.w))
	m.set_shader_parameter("rows", int(mv.rows))
	m.set_shader_parameter("frames", int(mv.frames))
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if d.get("ghost", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# its bounds: anywhere a form may be, so it is never culled whole
	custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1000, 8000))
	process_priority = 1000   # after every form has handed itself in


func _add(xf: Transform3D, ph: float, g: int, own: Vector4) -> void:
	_xf.append(xf)
	# its seed, and its pieces' mask + 1 with its girth in the fraction (form_crowd.gdshaderinc)
	_cd.append(Color(ph, float(g), own.x, own.y + (clampf(own.z, -1.0, 1.0) * .5 + .5) * .99 if own.y > 0.5 else 0.0))


## Every form hands itself in during its own _process; this runs after them all, draws them, and starts over.
func _exit_tree() -> void:
	if _crowds.get(kind) == self:
		_crowds.erase(kind)


func _process(_delta: float) -> void:
	var n := _xf.size()
	if multimesh.instance_count < n or multimesh.instance_count > n * 2 + 16:
		multimesh.instance_count = n + 8
	multimesh.visible_instance_count = n
	var own := 0
	for i in n:
		multimesh.set_instance_transform(i, _xf[i])
		multimesh.set_instance_custom_data(i, _cd[i])
		own += int(_cd[i].b > 0.0)
	drawn[kind] = n
	drawn_own[kind] = own
	_xf.clear()
	_cd.clear()
