class_name WGunIcons
extends SubViewport
## Small pictures of the guns as they are fitted now, for the belt: each is the gun's own model, with
## every part on it (barrel, stock, receiver, sight, muzzle, grip, magazine), seen from the side. A
## picture is made once for each gun and set of parts, one at a time and only when one is wanted that
## has not been made, and kept; a part fitted or taken off makes a new one.

const SIZE := Vector2i(176, 88)   ## twice and more the size it is drawn at on the belt, for clean edges
const KEEP := 48                  ## pictures kept before the oldest are let go

signal made(key: String)

static var cache := {}   ## key -> Texture2D
static var _order: Array = []

var arms   ## the weapon whose _build makes the models
var made_n := 0   ## pictures made so far (the check counts them)
var _queue: Array = []   ## [key, gun, parts]
var _busy := ""
var _wait := 0
var _cam: Camera3D
var _turn: Node3D
var _model: Node3D


func _init() -> void:
	size = SIZE
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.7, 0.6, 0)
	key.light_energy = 3.0
	add_child(key)
	var rim := DirectionalLight3D.new()   # from behind and above, so a dark gun's edges catch the light
	rim.rotation = Vector3(-0.9, PI, 0)
	rim.light_energy = 1.6
	add_child(rim)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.2, -2.4, 0)
	fill.light_energy = 0.6
	fill.light_color = Color(0.85, 0.8, 1.0)
	add_child(fill)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.53, 0.5)
	e.ambient_light_energy = 2.6
	env.environment = e
	add_child(env)
	_turn = Node3D.new()
	add_child(_turn)


## What a gun's picture shows: the gun and every part on it, in a set order.
static func key_of(g: String, parts: Array) -> String:
	var p: Array = parts.map(func(x): return str(x))
	p.sort()
	return "%s|%s" % [g, ",".join(p)]


## The picture of this gun as it is fitted now; null until it is made (asked for here, made in a frame
## or two, and `made` says when).
func texture(g: String, parts: Array) -> Texture2D:
	var k := key_of(g, parts)
	if cache.has(k):
		return cache[k]
	if k != _busy and _queue.all(func(q): return q[0] != k):
		_queue.append([k, g, parts.duplicate()])
	return null


func _process(_delta: float) -> void:
	if _busy != "":
		_wait -= 1
		if _wait > 0:
			return
		_finish()
	if _queue.is_empty() or not is_instance_valid(arms):
		return
	var q: Array = _queue.pop_front()
	_busy = q[0]
	_model = arms._build(q[1], q[2])
	_turn.add_child(_model)
	_frame(_model)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_wait = 2   # drawn at the end of this frame; read back the next


## Looks at the gun from its right side, filling the picture: it lies along z, the muzzle to the right.
func _frame(model: Node3D) -> void:
	var aabb := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).is_visible_in_tree():
			continue
		var bb: AABB = (mi as MeshInstance3D).get_aabb()
		var n: Node = mi
		while n != model and n is Node3D:
			bb = (n as Node3D).transform * bb
			n = n.get_parent()
		aabb = bb if first else aabb.merge(bb)
		first = false
	model.position = -aabb.get_center()
	_turn.rotation = Vector3(0, -0.12, 0)   # a touch of its far side, so it reads as a solid thing
	var aspect := float(SIZE.x) / float(SIZE.y)
	_cam.size = maxf(aabb.size.y, aabb.size.z / aspect) * 1.08   # the height it shows
	_cam.position = Vector3(2.0, 0.0, 0)
	_cam.basis = Basis.looking_at(Vector3(-1, 0, 0), Vector3.UP)
	_cam.near = 0.01
	_cam.far = 5.0


func _finish() -> void:
	# (headless runs draw nothing: asking the dummy renderer for the picture only prints an engine error)
	var img: Image = get_texture().get_image() if get_texture() and DisplayServer.get_name() != "headless" else null
	if img == null or img.is_empty():
		img = Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)   # nothing drawn (no screen): a blank, kept all the same
	else:
		img = _outlined(img)
	var tex := ImageTexture.create_from_image(img)
	cache[_busy] = tex
	_order.append(_busy)
	while _order.size() > KEEP:
		cache.erase(_order.pop_front())
	made_n += 1
	if is_instance_valid(_model):
		_turn.remove_child(_model)   # gone before the next is drawn
		_model.queue_free()
	_model = null
	var k := _busy
	_busy = ""
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	made.emit(k)


## The gun lifted a little and ringed with a pale edge, so blued steel reads on the belt's dark cells.
static func _outlined(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	img.adjust_bcs(1.35, 1.1, 1.0)
	var pale := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	pale.fill(Color(0.9, 0.88, 0.82, 0.6))
	var out := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	var r := Rect2i(Vector2i.ZERO, img.get_size())
	for d in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]:
		out.blit_rect_mask(pale, img, r, d)
	out.blend_rect(img, r, Vector2i.ZERO)
	return out
