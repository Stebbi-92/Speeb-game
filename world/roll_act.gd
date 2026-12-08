class_name WRollAct
extends Control
## Rolling one by hand: three beats, three seconds. Tuck, roll, seal: press the smoke key (or use) as each
## closing ring meets the line. Two or three good beats and it is a fair smoke; fewer and it is loose and
## burns fast. The bench rolls four at a time and needs none of this.

const BEAT := 1.0      ## seconds a ring takes to close
const SLACK := 0.14    ## how far off the line a press still counts
const WORDS := ["Tuck", "Roll", "Seal"]

var w
var kind := ""
var beat := 0
var hits := 0
var _t := 0.0
var _pressed := false
var _font: Font
var _flash := 0.0
var _last_good := false


func setup(world, k: String) -> WRollAct:
	w = world
	kind = k
	return self


func _ready() -> void:
	# Fill the screen, offsets and all: set_anchors_preset alone keeps the size it has now (none, in the
	# top-left corner, since it is already under a sized parent), which left the wheel drawn about (0, 0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://assets/fonts/SourceSerif4.ttf")


## Where this beat's ring stands, 0 (wide) to 1 (on the line).
func closing() -> float:
	return clampf(_t / BEAT, 0.0, 1.3)


func press() -> void:
	if _pressed or beat >= WORDS.size():
		return
	_pressed = true
	_last_good = absf(_t - BEAT) <= SLACK
	if _last_good:
		hits += 1
	_flash = 0.35
	w.sfx("cloth" if _last_good else "carve", -18, null, 1.2 + beat * 0.1)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("smoke") or Input.is_action_just_pressed("interact"):
		press()
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	if _t >= BEAT + 0.35:
		beat += 1
		_t = 0.0
		_pressed = false
		if beat >= WORDS.size():
			w.rolled(kind, hits)
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5 + Vector2(0, size.y * 0.12)
	var line_r := 34.0
	draw_arc(c, line_r, 0, TAU, 48, Color(0.93, 0.9, 0.82, 0.85), 3.0)
	if not _pressed:
		var r := lerpf(line_r * 3.0, line_r, minf(1.0, closing()))
		draw_arc(c, r, 0, TAU, 48, Color(0.86, 0.8, 0.66, 0.6), 2.0)
	if _flash > 0.0:
		draw_circle(c, line_r * 0.8, Color(0.7, 0.9, 0.6, _flash) if _last_good else Color(0.9, 0.5, 0.4, _flash))
	if beat < WORDS.size():
		var t: String = WORDS[beat]
		var tw := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, 20).x
		draw_string(_font, c + Vector2(-tw * 0.5, 7), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.95, 0.93, 0.88))
	var hint := "Press %s as the ring meets the line" % Game.key_text("smoke")
	var hw := _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_CENTER, -1, 15).x
	draw_string(_font, c + Vector2(-hw * 0.5, line_r * 3.0 + 26), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.93, 0.92, 0.88, 0.7))
