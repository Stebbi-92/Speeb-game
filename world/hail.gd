class_name WHail
extends PanelContainer
## A road band's hail, waiting for the pilgrim's answer (WBands): not a menu that stops the world, only a box low on the
## screen with the leader's words and four answers, for about eight seconds. Keys 1 to 4 answer at once; or the
## d-pad (or the arrow keys) picks one and interact says it. Saying nothing is taken as no.

var bands: WBands
var id := ""
var choices: Array = []     ## [key, words, why not]
var t := 0.0
var sel := 0
var _rows: Array = []
var _timer: ProgressBar
var _done := false
var on_pick: Callable       ## (a townsperson's few words, WTownsfolk.ask: the answer goes here, not to the bands)


func setup(b: WBands, band_id: String, line: String, who: String, ch: Array, secs := WBands.ANSWER_SECS) -> void:
	bands = b
	id = band_id
	choices = ch
	t = secs
	for i in choices.size():
		if str(choices[i][2]) == "":
			sel = i
			break
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -330
	offset_right = 330
	offset_top = -330
	offset_bottom = -150
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.06, 0.88)
	sb.border_color = Color(0.6, 0.45, 0.3, 0.9)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(12)
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	add_child(v)
	var head := Label.new()
	head.text = "%s:  \"%s\"" % [who, line]
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_font_size_override("font_size", 19)
	head.add_theme_color_override("font_color", Color(0.95, 0.86, 0.7))
	v.add_child(head)
	for i in choices.size():
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 17)
		v.add_child(l)
		_rows.append(l)
	_timer = ProgressBar.new()
	_timer.show_percentage = false
	_timer.custom_minimum_size = Vector2(0, 5)
	_timer.max_value = secs
	v.add_child(_timer)
	_paint()


func _paint() -> void:
	for i in _rows.size():
		var c: Array = choices[i]
		var l: Label = _rows[i]
		var why := str(c[2])
		l.text = "%s [%d]  %s%s" % ["›" if i == sel else " ", i + 1, str(c[1]), ("   (%s)" % why) if why != "" else ""]
		l.add_theme_color_override("font_color", Color(0.5, 0.48, 0.44) if why != "" else (Color(1, 0.95, 0.8) if i == sel else Color(0.82, 0.8, 0.74)))


func _process(delta: float) -> void:
	if _done:
		return
	t -= delta
	_timer.value = maxf(t, 0.0)
	if t <= 0.0:
		pick(-1)


func _input(e: InputEvent) -> void:
	if _done or not e.is_pressed() or e.is_echo():
		return
	for i in choices.size():
		if e.is_action_pressed("slot_%d" % (i + 1)):
			pick(i)
			get_viewport().set_input_as_handled()
			return
	var step := 0
	if e.is_action_pressed("ui_up") or e.is_action_pressed("ui_left") or (e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT]):
		step = -1
	elif e.is_action_pressed("ui_down") or e.is_action_pressed("ui_right") or (e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT]):
		step = 1
	if step != 0:
		for n in choices.size():
			sel = posmod(sel + step, choices.size())
			if str(choices[sel][2]) == "":
				break
		_paint()
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interact"):
		pick(sel)
		get_viewport().set_input_as_handled()


## An answer: i, or -1 for none. One that cannot be given (no salt, no food) is not taken.
func pick(i: int) -> void:
	if _done:
		return
	if i >= 0 and str(choices[i][2]) != "":
		return
	_done = true
	if on_pick.is_valid():
		on_pick.call(str(choices[i][0]) if i >= 0 else "silent")
	elif bands != null:
		bands.say(id, str(choices[i][0]) if i >= 0 else "silent")
	queue_free()
