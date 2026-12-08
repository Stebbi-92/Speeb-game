class_name WSmokeMenu
extends Control
## The smoke key. Tap it to light one (or, with one lit, give a friend at your side a smoke); hold it and
## a small wheel opens with everything a cigarette can do here: light, put out, share, offer one to the
## man in the coat or to a townsman, roll one by hand. Move the mouse (or a stick) toward one, let go.
## Let go without choosing and the wheel stays open: click one (or press the key again), Escape closes it.

const HOLD := 0.22
const STAY := 8.0      ## seconds an open wheel waits for a choice once the key is let go
var w
var held := false
var stay := false      ## let go with nothing chosen: the wheel waits for a click
var _t := 0.0
var _stay_t := 0.0
var _spent := false    ## the key was pressed to choose from a waiting wheel: its release does nothing
var _aim := Vector2.ZERO
var choice := -1
var entries: Array = []   ## [what, label], made fresh when the wheel opens
var _font: Font


func setup(lvl) -> WSmokeMenu:
	w = lvl
	return self


func _ready() -> void:
	# Fill the screen, offsets and all: set_anchors_preset alone keeps the size it has now (none, in the
	# top-left corner, since it is already under a sized parent), which left the wheel drawn about (0, 0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 50   # over the hotbar, the compass and the rest of the HUD
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_font = load("res://assets/fonts/SourceSerif4.ttf")


func _usable() -> bool:
	return w != null and is_instance_valid(w.player) and not w.player.input_locked and not get_tree().paused \
		and not (w.ui and w.ui.is_open()) and Game.main != null and Game.main.in_game()


func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventMouseMotion:
		_aim += e.relative
		if _aim.length() > 160.0:
			_aim = _aim.normalized() * 160.0
		if _aim.length() > 12.0:
			choice = pick(_aim, entries.size())
		queue_redraw()
		get_viewport().set_input_as_handled()   # the view holds still while you choose
	elif stay and e is InputEventMouseButton and e.pressed:
		get_viewport().set_input_as_handled()
		_hold_fire()
		if e.button_index == MOUSE_BUTTON_LEFT:
			_choose()
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			_close()
	elif stay and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()


## The click that chose is not also a shot.
func _hold_fire() -> void:
	if w and is_instance_valid(w.player) and w.player.weapon:
		w.player.weapon.set("hold_fire", true)


func _close() -> void:
	visible = false
	stay = false
	choice = -1


func _choose() -> void:
	var c := choice
	_close()
	if c >= 0 and c < entries.size() and _usable():
		w.smoke_do(str(entries[c][0]))


func _process(delta: float) -> void:
	if stay:
		_stay_t += delta
		if not _usable() or _stay_t > STAY:
			_close()
		elif Input.is_action_just_pressed("smoke"):
			if choice >= 0:
				_choose()
			else:
				_close()
			_spent = true   # this press is spent: letting it go does nothing more
			return
		else:
			_pad_aim()
			queue_redraw()
			return
	if _spent:
		_spent = Input.is_action_pressed("smoke")
		return
	var down := Input.is_action_pressed("smoke") and _usable()
	if down:
		if not held:
			held = true
			_t = 0.0
		_t += delta
		if _t >= HOLD and not visible:
			entries = w.smoke_options()
			_aim = Vector2.ZERO
			choice = -1
			visible = true
		if visible:
			_pad_aim()
			queue_redraw()
	elif held:
		held = false
		if visible:
			if choice >= 0 and choice < entries.size():
				_choose()
			elif entries.size() == 1 and str(entries[0][0]) != "none":
				choice = 0
				_choose()
			else:
				# Nothing chosen yet: the wheel waits for a click
				stay = true
				_stay_t = 0.0
				queue_redraw()
				return
		elif _usable() and _t < HOLD:
			w.smoke(w.cig_pick())   # a tap
		choice = -1


func _pad_aim() -> void:
	for pad in Input.get_connected_joypads():
		var s := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		if s.length() >= 0.5:
			choice = pick(s, entries.size())


## Which of n entries a pointer this way chooses: the first at the top, then round clockwise.
static func pick(v: Vector2, n: int) -> int:
	if n <= 0:
		return -1
	var a := fposmod(atan2(v.x, -v.y), TAU)
	return int(round(a / (TAU / n))) % n


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.16
	draw_circle(c, r * 1.6, Color(0, 0, 0, 0.45))
	var n := entries.size()
	for i in n:
		var a := TAU * i / n
		var p := c + Vector2(sin(a), -cos(a)) * r
		var on := i == choice
		var t: String = entries[i][1]
		var tw := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, 16).x
		var box := Rect2(p - Vector2(tw * 0.5 + 12, 17), Vector2(tw + 24, 32))
		draw_rect(box, Color(0.86, 0.80, 0.66, 0.9) if on else Color(0.1, 0.1, 0.1, 0.8))
		draw_string(_font, p + Vector2(-tw * 0.5, 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.1, 0.08, 0.05) if on else Color(0.93, 0.92, 0.88))
	var held := 0
	if w and w.inv:
		for k in w.cigs_held():
			held += w.inv.count(k)
	var hint := ("%d cigarettes" % held) if w and w.inv else ""
	var hw := _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_CENTER, -1, 15).x
	draw_string(_font, c + Vector2(-hw * 0.5, 6), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.93, 0.92, 0.88, 0.8))
	var how := "Click one. Escape closes." if stay else "Move the mouse to one and let go"
	var ow := _font.get_string_size(how, HORIZONTAL_ALIGNMENT_CENTER, -1, 14).x
	draw_string(_font, c + Vector2(-ow * 0.5, r * 1.6 + 22), how, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.93, 0.92, 0.88, 0.75))
