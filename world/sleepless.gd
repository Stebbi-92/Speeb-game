class_name WSleepless
extends Node
## What going without sleep does to the pilgrim in the waste (0.40). Rest runs down an hour awake (wasteland.gd,
## _needs_tick); past the weary mark the body starts to fail in ways one sees and hears:
##   - the eyes will not hold focus: the view swims and blurs in waves, worse the less rest is left;
##   - micro-sleeps: the eyes close on their own for a second or two, the world goes dark, and the hands and feet
##     stop answering until they open again;
##   - visions: a figure stands at the edge of sight and is gone when looked at, steps come up behind, a voice,
##     a far shot that nobody fired.
## All of it is the pilgrim's own: nothing is sent, nothing is real, nothing can hurt. Sleep ends it.

const BLUR_AT := 25.0        ## rest below this: the eyes start to swim
const BLUR_MAX := 1.8        ## the overlay's blur at no rest left, at the height of a wave
const LAPSE_AT := 12.0       ## rest below this: micro-sleeps
const VISION_AT := 15.0      ## rest below this: visions
const LOOK_GONE := 0.97      ## a vision looked at this squarely (cosine) is gone

var w: Node                  ## the wasteland
var blur := 0.0              ## the blur shown now
var _blur_to := 0.0
var _wave_t := 0.0
var _lapse_t := 0.0          ## seconds to the next micro-sleep
var _lapse := 0.0            ## seconds left of the micro-sleep under way
var _lapse_len := 0.0
var _locked := false         ## this put the input lock on, and must take it off
var _vision_t := 0.0         ## seconds to the next vision
var _figure: Node3D
var _figure_t := 0.0
var _shown := false          ## the fx are on, and must be cleared when rest comes back
var _said := 0
var lapses := 0              ## (for the tests)
var visions := 0             ## (for the tests)

const SOUNDS := [
	["step", -4.0, 2.5, true],         # footsteps just behind
	["step_gravel", -4.0, 3.0, true],
	["whispers", -14.0, 4.0, true],
	["voice", -12.0, 7.0, true],
	["growl_1", -10.0, 12.0, false],
	["pistol_far", -8.0, 80.0, false],  # a shot far off that nobody fired
	["chitter", -10.0, 6.0, true],
]


static func of(lvl: Node) -> WSleepless:
	var s := lvl.get_node_or_null("Sleepless") as WSleepless
	if s == null:
		s = WSleepless.new()
		s.name = "Sleepless"
		s.w = lvl
		lvl.add_child(s)
		s._lapse_t = randf_range(20.0, 40.0)
		s._vision_t = randf_range(25.0, 45.0)
	return s


## Called each frame with the rest that is left (0..100).
func tick(delta: float, rest: float) -> void:
	var p: Node3D = w.player
	if p == null or not is_instance_valid(p) or w.downed:
		_clear(false)   # the fall has its own darkness: leave it be
		return
	if w._pfail:
		_clear()   # dead alone: the screen fades by itself, and one wakes with open eyes
		return
	# A cracked skull from a fall (0.42, WFalls) swims the sight in the same waves as weariness does
	var skull: float = w.scars.blur_k() if w.get("scars") != null else 0.0
	if rest >= BLUR_AT and _lapse <= 0.0 and skull <= 0.0:
		_clear()
		_said = 0
		return
	_shown = true
	var k := maxf(clampf((BLUR_AT - rest) / BLUR_AT, 0.0, 1.0), skull)
	_blur_tick(delta, k)
	_lapse_tick(delta, rest)
	_vision_tick(delta, rest)


## The eyes swim in waves: a while clear, then the world slides out of focus and back.
func _blur_tick(delta: float, k: float) -> void:
	_wave_t -= delta
	if _wave_t <= 0.0:
		_wave_t = randf_range(3.0, 8.0) * (1.3 - k * 0.6)
		_blur_to = 0.0 if randf() < 0.45 - k * 0.3 else randf_range(0.35, 1.0) * k * BLUR_MAX
		if _blur_to > 0.6 and _said < 1 and w.rest < BLUR_AT:
			_said = 1
			w.hud.notify("Your eyes will not hold focus. You need sleep.")
	blur = move_toward(blur, _blur_to, delta * 0.6)
	w.hud.set_fx("blur", blur)


func _lapse_tick(delta: float, rest: float) -> void:
	var p = w.player
	if _lapse > 0.0:
		_lapse -= delta
		var gone := _lapse_len - _lapse   # time since the eyes began to close
		var dark := 1.0
		if gone < 0.35:
			dark = gone / 0.35
		elif _lapse < 0.4:
			dark = _lapse / 0.4
		w.hud.set_fx("dark", clampf(dark, 0.0, 1.0) * 0.96)
		if _lapse <= 0.0:
			_wake()
		return
	if rest >= LAPSE_AT:
		return
	_lapse_t -= delta
	if _lapse_t > 0.0:
		return
	# The less rest left, the more often and the longer
	var f := clampf(rest / LAPSE_AT, 0.0, 1.0)
	_lapse_t = randf_range(30.0, 70.0) * (0.4 + f * 0.6)
	if p.input_locked or (p.has_method("_menu_up") and p._menu_up()):
		_lapse_t = 5.0   # not over a menu or a cut-away: a little later
		return
	begin_lapse(randf_range(0.8, 1.6) * (1.3 - f * 0.3))


## The eyes close on their own: the world goes dark, and the hands and feet stop answering until they open.
func begin_lapse(secs: float) -> void:
	_lapse_len = secs + 0.75
	_lapse = _lapse_len
	lapses += 1
	if not w.player.input_locked:
		w.player.input_locked = true
		_locked = true


func _wake() -> void:
	_lapse = 0.0
	w.hud.set_fx("dark", 0.0)
	_unlock()
	w.sfx("heartbeat", -6.0)
	if _said < 2:
		_said = 2
		w.hud.notify("You slept on your feet for a moment.")


func _vision_tick(delta: float, rest: float) -> void:
	if _figure:
		_figure_tick(delta)
	if rest >= VISION_AT:
		return
	_vision_t -= delta
	if _vision_t > 0.0 or _lapse > 0.0:
		return
	var f := clampf(rest / VISION_AT, 0.0, 1.0)
	_vision_t = randf_range(35.0, 80.0) * (0.5 + f * 0.5)
	if randf() < 0.4 and _figure == null:
		show_figure()
	else:
		phantom_sound()


## A sound with nothing behind it: steps up close, a whisper, a voice, a far shot.
func phantom_sound() -> void:
	var p: Node3D = w.player
	var s: Array = SOUNDS[randi() % SOUNDS.size()]
	var back := -_fwd()
	var a := randf_range(-0.9, 0.9)
	var dir := back.rotated(Vector3.UP, a) if bool(s[3]) else _fwd().rotated(Vector3.UP, randf() * TAU)
	w.sfx(str(s[0]), float(s[1]), p.global_position + dir * float(s[2]), randf_range(0.92, 1.05))
	visions += 1


## A dark figure stands off at the edge of sight. Looked at squarely, or come near, or after a few seconds, it is gone.
func show_figure() -> void:
	var p: Node3D = w.player
	var side := -1.0 if randf() < 0.5 else 1.0
	var dir := _fwd().rotated(Vector3.UP, side * deg_to_rad(randf_range(28.0, 45.0)))
	var at := p.global_position + dir * randf_range(14.0, 24.0)
	if w.terrain:
		at.y = w.terrain.height_at(at.x, at.z)
	_figure = _make_figure()
	w.add_child(_figure)
	_figure.global_position = at
	_figure.rotation.y = atan2(p.global_position.x - at.x, p.global_position.z - at.z)
	_figure_t = randf_range(3.0, 5.0)
	visions += 1
	if _said < 3:
		_said = 3
		w.hud.notify("Something stood there. Didn't it?")


func _figure_tick(delta: float) -> void:
	if not is_instance_valid(_figure):
		_figure = null
		return
	_figure_t -= delta
	var cam := get_viewport().get_camera_3d()
	var to: Vector3 = _figure.global_position + Vector3(0, 1.4, 0) - (cam.global_position if cam else w.player.global_position)
	var looked := cam != null and (-cam.global_transform.basis.z).dot(to.normalized()) > LOOK_GONE
	if _figure_t <= 0.0 or looked or to.length() < 8.0:
		_figure.queue_free()
		_figure = null


static var _fig_mat: StandardMaterial3D

func _make_figure() -> Node3D:
	if _fig_mat == null:
		_fig_mat = StandardMaterial3D.new()
		_fig_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fig_mat.albedo_color = Color(0.02, 0.02, 0.025, 0.88)
		_fig_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var root := Node3D.new()
	root.name = "Vision"
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.26
	cm.height = 1.5
	body.mesh = cm
	body.position.y = 0.9
	body.scale = Vector3(1.0, 1.0, 0.6)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.32
	head.mesh = sm
	head.position.y = 1.78
	for m in [body, head]:
		m.material_override = _fig_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
	return root


func _fwd() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var f: Vector3 = -(cam.global_transform.basis.z if cam else w.player.global_transform.basis.z)
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func _clear(undark := true) -> void:
	if _lapse > 0.0:
		_lapse = 0.0
		if undark:
			w.hud.set_fx("dark", 0.0)
	_unlock()
	if _figure and is_instance_valid(_figure):
		_figure.queue_free()
	_figure = null
	if _shown:
		_shown = false
		blur = 0.0
		_blur_to = 0.0
		w.hud.set_fx("blur", 0.0)


## Gives the hands back, unless something else took them while the eyes were shut: a fall (level.gd _go_down), a
## death alone (wasteland.gd _perish) or an open menu. Those hold the same lock now, and each lets it go itself.
func _unlock() -> void:
	if not _locked:
		return
	_locked = false
	if w == null or not is_instance_valid(w.player) or w.downed or w._pfail or (w.ui and w.ui.is_open()):
		return
	w.player.input_locked = false


func _exit_tree() -> void:
	_unlock()
