extends CanvasLayer
## Everything drawn over the world: fades, title cards, scripture, prompts, meters, the pause menu and the Book of Emojis.

const GOLD := Color(0.86, 0.80, 0.66)
const PALE := Color(0.93, 0.92, 0.88)
const DIM := Color(0.62, 0.60, 0.56)

var serif: FontFile
var title_font: FontFile
var root: Control
var overlay: ColorRect
var fade: ColorRect
var card_num: Label
var card_place: Label
var card_box: VBoxContainer
var narration: Label
var prompt: Label
var prompt_bar: ProgressBar
var objective: Label
var _quest: PanelContainer
var _quest_title: Label
var _quest_step: Label
var _quest_more: Label
var _corner_shades: Array = []
var meter_box: VBoxContainer
var meter_label: Label
var meter: ProgressBar
var toast: Label
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var crosshair: ColorRect
var ads := false            ## aiming down the sights: the screen's dot and spread marks are hidden
var _ticks: Array = []   ## four short marks around the dot that open as shots wander
var _gap := 0.0
var reveal_box: VBoxContainer
var reveal_num: Label
var reveal_epithet: Label
var reveal_decree: Label
var reveal_text: Label
var reveal_hint: Label
var name_label: Label
var pause_panel: Control
var options_panel: Control
var _options_list: VBoxContainer
var codex_panel: Control
var codex_list: VBoxContainer
var codex_count: Label
var menu_box: Control
var ammo_label: Label
var kit_label: Label
var scope_view: Control
var health_bar: ProgressBar
var armour_bar: ProgressBar    ## the waste: how whole the worn plate is
var stamina_bar: ProgressBar   ## the waste: breath for running, dodging and heavy blows
var hotbar: Hotbar
var streak_label: Label
var _deed_box: PanelContainer
var _deed_title: Label
var _deed_text: Label
var _deed_queue: Array = []
var _deed_busy := false
var results_panel: ColorRect
var relic_hint: Label
var _hurt := 0.0

var _narr_id := 0
var _toast_id := 0
var overlay_mat: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	serif = load("res://assets/fonts/SourceSerif4.ttf")
	title_font = load("res://assets/fonts/Marcellus-Regular.ttf")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = load("res://scripts/ui_theme.gd").make(serif)   # one look for every control
	add_child(root)
	root.add_child(PadWheel.new())   # the controller's quick wheel

	overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_mat = ShaderMaterial.new()
	overlay_mat.shader = load("res://scripts/overlay.gdshader")
	overlay.material = overlay_mat
	root.add_child(overlay)

	crosshair = ColorRect.new()
	crosshair.color = Color(1, 1, 1, 0.45)
	crosshair.size = Vector2(4, 4)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-2, -2)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)
	for i in 4:
		var t := ColorRect.new()
		t.color = Color(1, 1, 1, 0.5)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.set_anchors_preset(Control.PRESET_CENTER)
		t.size = Vector2(2, 7) if i < 2 else Vector2(7, 2)
		root.add_child(t)
		_ticks.append(t)

	prompt = _label("", 22, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	prompt.set_anchors_preset(Control.PRESET_CENTER)
	prompt.position = Vector2(-400, 60)
	prompt.size = Vector2(800, 40)
	prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	prompt.add_theme_constant_override("shadow_offset_x", 1)
	prompt.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(prompt)
	prompt_bar = ProgressBar.new()
	prompt_bar.show_percentage = false
	prompt_bar.set_anchors_preset(Control.PRESET_CENTER)
	prompt_bar.position = Vector2(-120, 104)
	prompt_bar.size = Vector2(240, 6)
	prompt_bar.max_value = 1.0
	prompt_bar.add_theme_stylebox_override("background", _flat(Color(1, 1, 1, 0.15)))
	prompt_bar.add_theme_stylebox_override("fill", _flat(GOLD))
	prompt_bar.visible = false
	root.add_child(prompt_bar)

	narration = _label("", 26, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	narration.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	narration.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	narration.position = Vector2(-560, -340)   # above the hotbar and the stamina bar
	narration.size = Vector2(1120, 150)
	narration.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	narration.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	narration.add_theme_constant_override("shadow_offset_x", 2)
	narration.add_theme_constant_override("shadow_offset_y", 2)
	narration.modulate.a = 0
	root.add_child(narration)

	# Subtitles for spoken lines, small, just above the narration
	subtitle_l = _label("", 22, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	subtitle_l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle_l.position = Vector2(-560, -390)
	subtitle_l.size = Vector2(1120, 40)
	subtitle_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	subtitle_l.add_theme_constant_override("shadow_offset_x", 2)
	subtitle_l.add_theme_constant_override("shadow_offset_y", 2)
	subtitle_l.modulate.a = 0
	root.add_child(subtitle_l)

	# Soft shade in the corners, so the words there read against a bright sky or sand
	for corner in [[0.0, 0.0], [0.0, 1.0], [1.0, 1.0]]:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.42))
		g.set_color(1, Color(0, 0, 0, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(corner[0], corner[1])
		gt.fill_to = Vector2(absf(corner[0] - 0.95), corner[1])
		gt.width = 256
		gt.height = 256
		var tr := TextureRect.new()
		tr.texture = gt
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.anchor_left = corner[0]
		tr.anchor_right = corner[0]
		tr.anchor_top = corner[1]
		tr.anchor_bottom = corner[1]
		tr.offset_left = 0.0 if corner[0] == 0.0 else -620.0
		tr.offset_right = 620.0 if corner[0] == 0.0 else 0.0
		tr.offset_top = 0.0 if corner[1] == 0.0 else -300.0
		tr.offset_bottom = 300.0 if corner[1] == 0.0 else 0.0
		root.add_child(tr)
		_corner_shades.append(tr)
	objective = _label("", 20, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	objective.visible = false     # kept for its text; the quest card below is what shows
	root.add_child(objective)
	_quest = PanelContainer.new()
	var qs := StyleBoxFlat.new()
	qs.bg_color = Color(0.05, 0.045, 0.04, 0.0)
	qs.border_color = Color(GOLD, 0.85)
	qs.border_width_left = 3
	qs.content_margin_left = 14
	qs.content_margin_top = 2
	qs.content_margin_bottom = 2
	_quest.add_theme_stylebox_override("panel", qs)
	_quest.position = Vector2(30, 26)
	_quest.custom_minimum_size = Vector2(420, 0)
	_quest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest.visible = false
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 1)
	qv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest.add_child(qv)
	_quest_title = _label("", 19, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_quest_title.add_theme_font_override("font", title_font)
	_quest_step = _label("", 17, PALE, HORIZONTAL_ALIGNMENT_LEFT)
	_quest_more = _label("", 15, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	for l in [_quest_title, _quest_step, _quest_more]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # long steps wrap, never reaching the compass
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 1)
		qv.add_child(l)
	root.add_child(_quest)

	# The land underfoot: gold with a shadow, as the quest's name is (grey without one was lost against a pale sky)
	name_label = _label("", 18, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	name_label.add_theme_font_override("font", title_font)
	name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	name_label.add_theme_constant_override("shadow_offset_x", 1)
	name_label.add_theme_constant_override("shadow_offset_y", 1)
	name_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	name_label.position = Vector2(-436, 30)
	name_label.size = Vector2(400, 30)
	root.add_child(name_label)

	meter_box = VBoxContainer.new()
	meter_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	meter_box.position = Vector2(-160, 34)
	meter_box.size = Vector2(320, 40)
	meter_box.visible = false
	root.add_child(meter_box)
	meter_label = _label("", 18, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	meter_label.add_theme_font_override("font", title_font)
	meter_box.add_child(meter_label)
	meter = ProgressBar.new()
	meter.show_percentage = false
	meter.custom_minimum_size = Vector2(320, 5)
	meter.max_value = 1.0
	meter.add_theme_stylebox_override("background", _flat(Color(1, 1, 1, 0.12)))
	meter.add_theme_stylebox_override("fill", _flat(PALE))
	meter_box.add_child(meter)

	toast = _label("", 20, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toast.position = Vector2(-536, 96)
	toast.size = Vector2(500, 120)
	toast.modulate.a = 0
	root.add_child(toast)
	_build_boss_bar()

	card_box = VBoxContainer.new()
	card_box.set_anchors_preset(Control.PRESET_CENTER)
	card_box.position = Vector2(-600, -120)
	card_box.size = Vector2(1200, 200)
	card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	card_box.modulate.a = 0
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card_box)
	card_num = _label("", 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	card_num.add_theme_font_override("font", title_font)
	card_box.add_child(card_num)
	card_place = _label("", 56, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	card_place.add_theme_font_override("font", title_font)
	card_box.add_child(card_place)

	reveal_box = VBoxContainer.new()
	reveal_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	reveal_box.position = Vector2(-620, -480)
	reveal_box.size = Vector2(1240, 310)
	reveal_box.alignment = BoxContainer.ALIGNMENT_END
	reveal_box.add_theme_constant_override("separation", 6)
	reveal_box.modulate.a = 0
	reveal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(reveal_box)
	reveal_num = _label("", 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	reveal_num.add_theme_font_override("font", title_font)
	reveal_box.add_child(reveal_num)
	reveal_epithet = _label("", 42, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	reveal_epithet.add_theme_font_override("font", title_font)
	reveal_box.add_child(reveal_epithet)
	reveal_decree = _label("", 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	reveal_decree.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reveal_box.add_child(reveal_decree)
	reveal_text = _label("", 20, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	reveal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reveal_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	reveal_text.add_theme_constant_override("shadow_offset_x", 2)
	reveal_text.add_theme_constant_override("shadow_offset_y", 2)
	reveal_box.add_child(reveal_text)
	reveal_hint = _label("", 18, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	reveal_box.add_child(reveal_hint)
	for l in [reveal_decree, reveal_text, reveal_epithet, reveal_num]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 2)

	ammo_label = _label("", 30, PALE, HORIZONTAL_ALIGNMENT_RIGHT)
	ammo_label.add_theme_font_override("font", title_font)
	ammo_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ammo_label.position = Vector2(-336, -76)
	ammo_label.size = Vector2(300, 44)
	ammo_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	ammo_label.add_theme_constant_override("shadow_offset_x", 2)
	ammo_label.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(ammo_label)
	kit_label = _label("", 15, Color(PALE, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
	kit_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	kit_label.position = Vector2(-636, -30)
	kit_label.size = Vector2(600, 24)
	root.add_child(kit_label)
	scope_view = ScopeView.new()
	scope_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scope_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_view.visible = false
	root.add_child(scope_view)
	root.move_child(scope_view, 0)
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	health_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	health_bar.position = Vector2(36, -50)
	health_bar.size = Vector2(260, 7)
	health_bar.max_value = 1.0
	health_bar.value = 1.0
	health_bar.size = Vector2(260, 9)
	var hbg := _flat(Color(0, 0, 0, 0.55))
	hbg.set_corner_radius_all(3)
	hbg.border_color = Color(1, 1, 1, 0.12)
	hbg.set_border_width_all(1)
	health_bar.add_theme_stylebox_override("background", hbg)
	var hfg := _flat(Color(0.78, 0.22, 0.17))
	hfg.set_corner_radius_all(3)
	health_bar.add_theme_stylebox_override("fill", hfg)
	health_bar.visible = false
	root.add_child(health_bar)
	armour_bar = ProgressBar.new()
	armour_bar.show_percentage = false
	armour_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	armour_bar.position = Vector2(36, -57)
	armour_bar.size = Vector2(260, 4)
	armour_bar.max_value = 1.0
	armour_bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.45)))
	armour_bar.add_theme_stylebox_override("fill", _flat(Color(0.7, 0.74, 0.78)))
	armour_bar.visible = false
	root.add_child(armour_bar)
	stamina_bar = ProgressBar.new()
	stamina_bar.show_percentage = false
	# Low in the middle, where the eye already is in a fight
	stamina_bar.anchor_left = 0.5
	stamina_bar.anchor_right = 0.5
	stamina_bar.anchor_top = 1.0
	stamina_bar.anchor_bottom = 1.0
	stamina_bar.offset_left = -120
	stamina_bar.offset_right = 120
	stamina_bar.offset_top = -124
	stamina_bar.offset_bottom = -119
	stamina_bar.max_value = 1.0
	stamina_bar.value = 1.0
	stamina_bar.add_theme_stylebox_override("background", _flat(Color(1, 1, 1, 0.12)))
	stamina_bar.add_theme_stylebox_override("fill", _flat(Color(0.86, 0.80, 0.55)))
	stamina_bar.visible = false
	root.add_child(stamina_bar)
	hotbar = Hotbar.new()
	hotbar.font = title_font
	hotbar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hotbar.position = Vector2(-36 - Hotbar.W * 6, -182)
	hotbar.size = Vector2(Hotbar.W * 6, Hotbar.W + 24)
	hotbar.visible = false
	root.add_child(hotbar)
	relic_hint = _label("", 18, PALE, HORIZONTAL_ALIGNMENT_RIGHT)
	relic_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	relic_hint.position = Vector2(-736, -146)   # over the ammunition and its save note, clear of the litany
	relic_hint.size = Vector2(700, 30)
	relic_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	relic_hint.add_theme_constant_override("shadow_offset_x", 1)
	relic_hint.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(relic_hint)
	streak_label = _label("", 34, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	streak_label.add_theme_font_override("font", title_font)
	streak_label.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	streak_label.position = Vector2(-460, -150)
	streak_label.size = Vector2(420, 90)
	streak_label.pivot_offset = Vector2(420, 45)
	streak_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	streak_label.add_theme_constant_override("shadow_offset_x", 2)
	streak_label.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(streak_label)
	_build_deed()

	menu_box = Control.new()
	menu_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(menu_box)

	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	_build_loading()

	_build_pause()
	_build_codex()
	_build_options()
	_build_results()
	root.resized.connect(_layout_top, CONNECT_DEFERRED)
	_layout_top()


func _label(text: String, size: int, color: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


const COMPASS_HALF := 320.0   ## half the width of the compass at the top middle (in the waste's screens)
const EDGE := 30.0            ## from the screen's edge to the words at its corners
const CLEAR := 24.0           ## kept free between the compass and the words beside it


const TOAST_LINES := 3   ## the room kept for the notices in the top right; a longer one pushes the list down


## Sizes the top of the screen to its width: the quest card on the left and the notices on the right
## each take the room beside the compass and wrap within it; a great one's bar sits between them.
func _layout_top() -> void:
	var half := root.size.x * 0.5
	var side := clampf(half - COMPASS_HALF - EDGE - CLEAR, 260.0, 420.0)
	_quest.custom_minimum_size.x = side
	_quest.size.x = side
	# Offsets from each one's anchor, so they hold whatever the order things are sized in
	toast.offset_left = -EDGE - side
	toast.offset_right = -EDGE
	var bw := clampf((half - EDGE - side - CLEAR) * 2.0, 320.0, 720.0)
	_boss_box.offset_left = -bw * 0.5
	_boss_box.offset_right = bw * 0.5
	_boss_bar.custom_minimum_size.x = bw
	_boss_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _feed != null:
		_feed.offset_left = -bw * 0.5
		_feed.offset_right = bw * 0.5
	_place_right()


## Down the top right: the day and the weather (drawn by the waste), the notices, the fellowship, then
## the litany of kills, each below the last. The notices keep their room, so the list does not jump.
func _place_right() -> void:
	toast.offset_top = 120.0
	var lines := maxi(TOAST_LINES, toast.get_line_count() if toast.text != "" else 0)
	toast.offset_bottom = 120.0 + lines * (toast.get_line_height() + 1.0)
	var y := toast.offset_bottom + 10.0
	if _fellowship != null:
		_fellowship.offset_top = y
		_fellowship.offset_bottom = y
		var fh := _fellowship.get_combined_minimum_size().y
		if fh > 1.0 and _fellowship.get_children().any(func(c): return c.visible):
			y += fh + 10.0
	# The litany: right of the middle, under the fellowship; when the list is long, beside it instead,
	# so it stays clear of the hint over the belt
	var top := root.size.y * 0.5 - 150.0
	var lowest := root.size.y - 146.0 - streak_label.size.y - 4.0
	var beside := y > top and y > lowest
	streak_label.offset_left = (-366.0 - 16.0 - 420.0) if beside else -460.0
	streak_label.offset_right = streak_label.offset_left + 420.0
	streak_label.offset_top = (top if beside else maxf(top, y)) - root.size.y * 0.5
	streak_label.offset_bottom = streak_label.offset_top + 90.0
	# The line of who came and went goes under the great one's bar while one is near
	if _feed != null:
		_feed.position.y = (_boss_box.position.y + _boss_box.get_combined_minimum_size().y + 10.0) if _boss_box.visible else 84.0


func _flat(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	return s


func button(text: String, cb: Callable, size := 28) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.add_theme_font_override("font", title_font)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", DIM)
	b.add_theme_color_override("font_hover_color", PALE)
	b.add_theme_color_override("font_focus_color", PALE)
	b.add_theme_color_override("font_pressed_color", GOLD)
	# One look for every menu button: a quiet line of words that, under the pointer, gains a gold
	# mark at its left and a faint ground. The same margins in every state, so nothing jumps.
	var plain := StyleBoxEmpty.new()
	plain.content_margin_left = 14
	plain.content_margin_right = 14
	plain.content_margin_top = 2
	plain.content_margin_bottom = 2
	var lit := StyleBoxFlat.new()
	lit.bg_color = Color(GOLD, 0.07)
	lit.border_color = GOLD
	lit.border_width_left = 3
	lit.content_margin_left = 14
	lit.content_margin_right = 14
	lit.content_margin_top = 2
	lit.content_margin_bottom = 2
	var down := lit.duplicate()
	down.bg_color = Color(GOLD, 0.14)
	b.flat = false
	b.add_theme_stylebox_override("normal", plain)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("focus", lit)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("disabled", plain)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.45))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	return b


# ---------------------------------------------------------------- fades and text

func fade_to(alpha: float, dur := 1.0, color := Color.BLACK) -> void:
	fade.color = Color(color.r, color.g, color.b, fade.color.a)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", alpha, dur)
	await tw.finished


func title_card(num: String, place: String) -> void:
	card_num.text = num
	card_place.text = place
	_toast_held = true   # lines under the compass wait for the card: none is spent while it covers the screen
	var tw := create_tween()
	tw.tween_property(card_box, "modulate:a", 1.0, 2.0)
	tw.tween_interval(3.0)
	tw.tween_property(card_box, "modulate:a", 0.0, 2.0)
	await tw.finished
	_toast_held = false
	if not _toast_busy:
		_toast_next()


## A banner across the middle of the screen, for what must not be missed: a camp under attack. Calm, it is a lesson
## (a system shown for the first time): gold, not red, and a little above the crosshair.
func alert_banner(title: String, sub := "", calm := false) -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(900, 0)
	box.position = Vector2(-450, -150)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.045, 0.04, 0.78) if calm else Color(0.12, 0.02, 0.02, 0.72)
	sb.border_color = Color(GOLD, 0.6) if calm else Color(0.85, 0.3, 0.22, 0.8)
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.set_content_margin_all(14)
	band.add_theme_stylebox_override("panel", sb)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if calm:
		box.position.y = -290
	var v := VBoxContainer.new()
	band.add_child(v)
	var t := _label(title, 40, GOLD if calm else Color(1.0, 0.82, 0.72), HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_font_override("font", title_font)
	v.add_child(t)
	if sub != "":
		var sl := _label(sub, 18, PALE if calm else Color(0.9, 0.82, 0.76), HORIZONTAL_ALIGNMENT_CENTER)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.custom_minimum_size.x = 860
		v.add_child(sl)
	box.add_child(band)
	root.add_child(box)
	box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.4)
	tw.tween_interval(4.0)
	tw.tween_property(box, "modulate:a", 0.0, 1.2)
	tw.tween_callback(box.queue_free)


var subtitle_l: Label
var _sub_tw: Tween


## A spoken line written out, when subtitles are on: who speaks, then what is said.
func subtitle(who: String, text: String, dur := 2.5) -> void:
	if not Game.subtitles or subtitle_l == null:
		return
	subtitle_l.text = ("%s: %s" % [who, text]) if who != "" else text
	if _sub_tw:
		_sub_tw.kill()
	subtitle_l.modulate.a = 1.0
	_sub_tw = create_tween()
	_sub_tw.tween_interval(dur)
	_sub_tw.tween_property(subtitle_l, "modulate:a", 0.0, 0.4)


## The last words put on screen, [msec, "say"/"note", text], for the tests (the first hour's timeline)
var text_log: Array = []

func _logged(kind: String, text: String) -> void:
	text_log.append([Time.get_ticks_msec(), kind, text])
	if text_log.size() > 300:
		text_log.pop_front()


func say(text: String, dur := 6.0) -> void:
	if reveal_box.modulate.a > 0.05:
		return
	_logged("say", text)
	_narr_id += 1
	var id := _narr_id
	narration.text = text
	_narr_even()
	var tw := create_tween()
	tw.tween_property(narration, "modulate:a", 1.0, 0.8)
	await get_tree().create_timer(dur, false).timeout
	if id != _narr_id:
		return
	tw = create_tween()
	tw.tween_property(narration, "modulate:a", 0.0, 1.2)
	await tw.finished


## The narration's words shared evenly between its lines ("...to the / south." left one word alone): the label
## is narrowed about its middle to the width that does it, never wider than its room.
func _narr_even() -> void:
	if not narration.has_meta("room"):
		narration.set_meta("room", Vector2(narration.offset_left, narration.offset_right))
	var room: Vector2 = narration.get_meta("room")
	var want := even_width(narration, room.y - room.x)
	var mid := (room.x + room.y) * 0.5
	narration.offset_left = mid - want * 0.5
	narration.offset_right = mid + want * 0.5


## The width, no more than `most`, at which a wrapped label's words fall evenly over its lines.
func even_width(l: Label, most: float) -> float:
	if most <= 0.0 or "\n" in l.text:
		return most
	var key := "%s|%d" % [l.text, int(most)]
	if l.get_meta("even_key", "") == key:   # (asked each frame by the waste's layout: measured once per line)
		return l.get_meta("even_w")
	var f: Font = l.get_theme_font("font")
	var w := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	var lines := ceili(w / most)
	var out := most if lines <= 1 else minf(most, w / lines + 60.0)
	l.set_meta("even_key", key)
	l.set_meta("even_w", out)
	return out


func clear_say() -> void:
	_narr_id += 1
	narration.modulate.a = 0


## A line under the compass. Lines that come close together wait their turn, so none is replaced before
## it can be read; things picked up together are said on one line.
func notify(text: String) -> void:
	_logged("note", text)
	var now := Time.get_ticks_msec()
	# "+2 Cloth" just after "+3 Scrap Iron": one line for the lot
	if text.begins_with("+") and _toast_queue.is_empty() and toast.text.begins_with("+") and now - _toast_at < 1500 \
			and toast.text.length() + text.length() < 90 and _toast_busy:
		toast.text = _merge_got(toast.text, text)
		_place_right.call_deferred()
		_toast_at = now
		_logged("shown", toast.text)
		_toast_hold()
		return
	if text.begins_with("+") and not _toast_queue.is_empty() and _toast_queue[-1].begins_with("+") and _toast_queue[-1].length() + text.length() < 90:
		_toast_queue[-1] = _merge_got(_toast_queue[-1], text)
		return
	if _toast_queue.size() >= 6:
		_toast_queue.pop_front()   # a flood: the oldest waiting goes unsaid
	_toast_queue.append(text)
	if _toast_held:
		return
	if not _toast_busy or now - _toast_at >= int(TOAST_MIN * 1000.0):
		_toast_next()


## "+3 Deadwood,  +2 Stone" and "+4 Deadwood" make "+7 Deadwood,  +2 Stone".
static func _merge_got(line: String, more: String) -> String:
	var parts := line.split(",  ")
	var m := more.substr(1).split(" ", true, 1)
	if m.size() == 2 and m[0].is_valid_int():
		for i in parts.size():
			var p := parts[i].substr(1).split(" ", true, 1)
			if p.size() == 2 and p[0].is_valid_int() and p[1] == m[1]:
				parts[i] = "+%d %s" % [int(p[0]) + int(m[0]), m[1]]
				return ",  ".join(parts)
	return line + ",  " + more


const TOAST_MIN := 2.6   ## seconds a line stays at least, when another waits
const TOAST_FULL := 5.0  ## and when none does
var _toast_queue: Array[String] = []
var _toast_busy := false
var _toast_held := false   ## while the title card is up
var _toast_at := 0
var _toast_now := false   ## the line up was put there at once (notify_now)
var _toast_fade: Tween


func _toast_next() -> void:
	if _toast_queue.is_empty():
		_toast_busy = false
		return
	_toast_show(_toast_queue.pop_front(), false)


## Puts a line up under the compass now and holds it while it is read.
func _toast_show(text: String, now: bool) -> void:
	_toast_busy = true
	_toast_now = now
	toast.text = text
	_place_right.call_deferred()
	_toast_at = Time.get_ticks_msec()
	_logged("shown", toast.text)
	if _toast_fade:
		_toast_fade.kill()
	if now:
		toast.modulate.a = 1.0
	else:
		_toast_fade = create_tween()
		_toast_fade.tween_property(toast, "modulate:a", 1.0, 0.25)
	_toast_hold()


## A line that answers something just done (a gun's fire mode turned): shown at once, not after the lines
## waiting. A line it cuts short goes back to the head of the queue, unless it was such a line itself.
func notify_now(text: String) -> void:
	_logged("note", text)
	if _toast_busy and not _toast_now and toast.text != "" and toast.modulate.a > 0.0:
		_toast_queue.push_front(toast.text)
	_toast_show(text, true)


## Waits while the line shown is read, then shows the next, or fades when there is none.
func _toast_hold() -> void:
	_toast_id += 1
	var id := _toast_id
	await get_tree().create_timer(TOAST_MIN, false).timeout
	if id != _toast_id:
		return
	if not _toast_queue.is_empty():
		_toast_next()
		return
	await get_tree().create_timer(TOAST_FULL - TOAST_MIN, false).timeout
	if id != _toast_id:
		return
	if not _toast_queue.is_empty():
		_toast_next()
		return
	_toast_busy = false
	_toast_now = false
	if _toast_fade:
		_toast_fade.kill()
	_toast_fade = create_tween()
	_toast_fade.tween_property(toast, "modulate:a", 0.0, 1.5)


func set_prompt(text: String, progress: float) -> void:
	prompt.text = text
	prompt_bar.visible = text != "" and progress > 0.0
	prompt_bar.value = progress


## The quest card at the top left: the first line is its name, the second what to do, the rest how far.
func set_objective(text: String) -> void:
	objective.text = text
	var lines := text.split("\n")
	_quest.visible = text.strip_edges() != ""
	_quest_title.text = lines[0] if lines.size() > 1 else ""
	_quest_title.visible = lines.size() > 1
	_quest_step.text = lines[1] if lines.size() > 1 else lines[0]
	_quest_more.text = "\n".join(lines.slice(2)) if lines.size() > 2 else ""
	_quest_more.visible = lines.size() > 2


func set_meter(label: String, value: float) -> void:
	meter_box.visible = label != ""
	meter_label.text = label
	meter.value = value


func set_ammo(n: int, cap: int, reserve := 0) -> void:
	if n < 0:
		ammo_label.text = ""
		kit_label.text = ""
		return
	var s := ""
	if cap <= 12:
		for i in cap:
			s += "|" if i < n else "·"
		s += "   "
	ammo_label.text = s + "%d  /  %s" % [n, "∞" if reserve == -2 else str(reserve)]
	ammo_label.add_theme_color_override("font_color", PALE if reserve > 0 or n > 0 else Color(0.8, 0.3, 0.25))


var _marks: Marks


func _ensure_marks() -> void:
	if _marks == null:
		_marks = Marks.new()
		_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
		_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(_marks)
		root.move_child(_marks, fade.get_index())


## Opens the choosing of arms over everything else.
func show_loadout() -> LoadoutUI:
	var ui := LoadoutUI.new()
	ui.hud = self
	root.add_child(ui)
	return ui


## The line beneath the ammunition: what the hotbar does not show (the fire mode, a jam, a streak ready).
func set_kit(text: String) -> void:
	kit_label.text = text


func set_scope(on: bool, breath := 1.0) -> void:
	if scope_view.visible != on:
		scope_view.visible = on
		if on:
			scope_view.fade = 1.0
			scope_view.shift = Vector2.ZERO
	scope_view.breath = breath


## The scope lags a little behind the turn of the head, so the glass seems to sit in front of the eye.
func scope_nudge(rel: Vector2) -> void:
	if scope_view.visible:
		scope_view.shift = (scope_view.shift - rel * 0.35).limit_length(40.0)


## The spread of the gun in hand (an angle), shown as the gap of the marks around the dot.
func set_spread(angle: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or angle <= 0.0:
		_gap = 0.0
		return
	var h := get_viewport().get_visible_rect().size.y
	_gap = tan(angle) / tan(deg_to_rad(cam.fov) * 0.5) * h * 0.5


func _place_ticks(d: float) -> void:
	var on := crosshair.visible and _gap > 0.0
	for i in 4:
		var t: ColorRect = _ticks[i]
		t.visible = on
	if not on:
		return
	var g := clampf(_gap, 5.0, 160.0) + 3.0
	var at := [Vector2(-1, -g - 7), Vector2(-1, g), Vector2(-g - 7, -1), Vector2(g, -1)]
	# Offsets are from the middle of the screen (the anchors); `position` and `size` are not, and feeding
	# them back made the marks grow into great pale sheets over the gun.
	for i in 4:
		var t: ColorRect = _ticks[i]
		var wh := Vector2(2, 7) if i < 2 else Vector2(7, 2)
		var now := Vector2(t.offset_left, t.offset_top)
		var p: Vector2 = now.lerp(at[i], minf(1.0, d * 18.0)) if now.length() <= 200.0 else at[i]
		t.offset_left = p.x
		t.offset_top = p.y
		t.offset_right = p.x + wh.x
		t.offset_bottom = p.y + wh.y


## Looking through glass: a dark ring around a clear circle, and fine crosshairs.
class ScopeView extends Control:
	var shift := Vector2.ZERO   ## where the glass has been pushed by a turn; it settles back
	var fade := 0.0             ## black as the eye comes to the glass, clearing quickly
	var breath := 1.0           ## the held breath left (1 = full); shown as a thin arc below

	func _process(d: float) -> void:
		if not visible:
			return
		shift = shift.lerp(Vector2.ZERO, minf(1.0, d * 9.0))
		fade = maxf(0.0, fade - d * 5.0)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5 + shift
		var r := minf(size.x, size.y) * 0.44
		var dark := Color(0.01, 0.01, 0.012, 1.0)
		# Outside the glass: dark, as one broad ring reaching past the corners
		var reach := size.length() + shift.length() + 60.0
		draw_arc(c, r + reach * 0.5 - 1.0, 0, TAU, 128, dark, reach)
		# The glass: a faint cool tint, and the rim shading into the tube
		draw_circle(c, r, Color(0.35, 0.5, 0.55, 0.05))
		for k in 14:
			var t := k / 13.0
			draw_arc(c, r - t * r * 0.16, 0, TAU, 96, Color(0, 0, 0, 0.55 * pow(1.0 - t, 1.6)), r * 0.016, true)
		draw_arc(c, r, 0, TAU, 96, Color(0.08, 0.07, 0.06, 1), 5.0, true)
		# A glint on the glass, high on the left
		draw_arc(c, r * 0.86, PI * 1.08, PI * 1.32, 24, Color(1, 1, 1, 0.06), r * 0.03, true)
		# The reticle: heavy posts from the rim, fine lines to the middle, and dots to judge the drop
		var ink := Color(0.02, 0.02, 0.02, 0.95)
		var post := r * 0.42
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
			draw_line(c + dir * r, c + dir * post, ink, maxf(4.0, r * 0.018))
		draw_line(c + Vector2.UP * r, c + Vector2.UP * post, ink, maxf(2.0, r * 0.008))
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + dir * post, c + dir * 3.0, ink, 1.4, true)
			for i in range(1, 5):
				draw_circle(c + dir * (post * i / 5.0), maxf(1.6, r * 0.007), ink)
		# Holdover marks below the middle: wider for each step of drop
		for i in range(1, 4):
			var y := post * (i / 5.0)
			var w := r * 0.025 * (i + 1)
			draw_line(c + Vector2(-w, y), c + Vector2(-w * 0.4, y), Color(ink, 0.7), 1.2, true)
			draw_line(c + Vector2(w * 0.4, y), c + Vector2(w, y), Color(ink, 0.7), 1.2, true)
		draw_circle(c, 2.0, Color(0.9, 0.15, 0.1, 0.95))
		# The held breath: a thin arc under the glass while it is being held or drawn back
		if breath < 0.999:
			var col := Color(0.86, 0.8, 0.55, 0.8) if breath > 0.25 else Color(0.9, 0.3, 0.2, 0.85)
			draw_arc(c, r + 12.0, PI * 0.5 - 0.35 * breath, PI * 0.5 + 0.35 * breath, 32, col, 3.0, true)
		if fade > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, fade))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()


func hitmarker(kill: bool, turned := false, crit := false) -> void:
	_ensure_marks()
	_marks.hit = 1.0
	_marks.kill = kill
	_marks.turned = turned
	_marks.crit = crit


func damage_from(angle: float) -> void:
	_ensure_marks()
	_marks.arcs.append([angle, 1.0])


## Hit markers at the centre and red arcs showing where harm came from.
class Marks extends Control:
	var hit := 0.0
	var kill := false
	var turned := false
	var crit := false
	var arcs: Array = []

	var _drawn := false   ## something was drawn last frame (so one more, empty, clears it)

	func _process(d: float) -> void:
		if hit <= 0.0 and arcs.is_empty():
			if _drawn:
				_drawn = false
				queue_redraw()
			return   # nothing to show: no new array and no redraw every frame
		hit = maxf(0.0, hit - d * 4.0)
		for a in arcs:
			a[1] -= d * 0.9
		arcs = arcs.filter(func(a): return a[1] > 0.0)
		_drawn = true
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		if hit > 0.0:
			var col := Color(1.0, 0.25, 0.15, hit) if kill else (Color(1.0, 0.8, 0.3, hit) if crit else Color(1, 1, 1, hit))
			var r := 14.0 if kill else (13.0 if crit else 10.0)
			if turned:
				# A shot turned aside: a small grey ring, not the cross of a true hit
				draw_arc(c, 9.0, 0.0, TAU, 20, Color(0.6, 0.6, 0.62, hit), 2.0)
			else:
				for s in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
					draw_line(c + s * 5.0, c + s * r, col, 2.5)
		for a in arcs:
			var ang: float = a[0] - PI / 2
			draw_arc(c, 130.0, ang - 0.35, ang + 0.35, 24, Color(0.85, 0.12, 0.08, a[1] * 0.85), 7.0)


var _fellowship: VBoxContainer
var fellowship_open := false   ## the full list, shown with its key; otherwise only the fallen are shown


## The fellowship in the top right: each pilgrim's name in their colour, how much life is left, and how far.
## Closed, it shows only those who have fallen, so the screen stays clear until someone needs help.
## rows: [name, health 0..1, fallen, colour, distance text]
func set_fellowship(rows: Array) -> void:
	if _fellowship == null:
		_fellowship = VBoxContainer.new()
		_fellowship.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_fellowship.position = Vector2(-366, 92)
		_fellowship.size = Vector2(330, 10)
		_fellowship.add_theme_constant_override("separation", 4)
		_fellowship.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(_fellowship)
		root.move_child(_fellowship, menu_box.get_index())
		var head := _label("", 15, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		head.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		head.add_theme_constant_override("shadow_offset_x", 1)
		head.add_theme_constant_override("shadow_offset_y", 1)
		_fellowship.add_child(head)
	var shown: Array = []
	for r in rows:
		if fellowship_open or r[2]:
			shown.append(r)
	var head: Label = _fellowship.get_child(0)
	head.visible = fellowship_open and not rows.is_empty()
	head.text = "Players, %d   [%s] to hide" % [rows.size(), Game.key_text("fellowship")]
	while _fellowship.get_child_count() - 1 > shown.size():
		var c := _fellowship.get_child(_fellowship.get_child_count() - 1)
		_fellowship.remove_child(c)
		c.queue_free()
	while _fellowship.get_child_count() - 1 < shown.size():
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.alignment = BoxContainer.ALIGNMENT_END
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var d := _label("", 14, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		d.custom_minimum_size.x = 60
		h.add_child(d)
		var l := _label("", 17, PALE, HORIZONTAL_ALIGNMENT_RIGHT)
		l.add_theme_font_override("font", title_font)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		l.add_theme_constant_override("outline_size", 4)
		l.custom_minimum_size.x = 150
		h.add_child(l)
		var b := ProgressBar.new()
		b.show_percentage = false
		b.max_value = 1.0
		b.custom_minimum_size = Vector2(90, 5)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_theme_stylebox_override("background", _flat(Color(1, 1, 1, 0.12)))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(b)
		_fellowship.add_child(h)
	for i in shown.size():
		var r: Array = shown[i]
		var h := _fellowship.get_child(i + 1)
		var d: Label = h.get_child(0)
		var l: Label = h.get_child(1)
		var b: ProgressBar = h.get_child(2)
		d.text = str(r[4]) if r.size() > 4 else ""
		l.text = r[0] + ("  (fallen)" if r[2] else "")
		l.add_theme_color_override("font_color", (r[3] as Color).lightened(0.25) if not r[2] else Color(0.95, 0.4, 0.3))
		b.value = r[1]
		if b.get_meta("fill", Color.TRANSPARENT) != r[3]:   # four times a second: a new box only when the colour changes
			b.set_meta("fill", r[3])
			b.add_theme_stylebox_override("fill", _flat(r[3]))
	_place_right()


var _feed: VBoxContainer


## A short line under the compass that fades: who joined, who left.
func feed(text: String, c := Color(0.86, 0.80, 0.66)) -> void:
	if _feed == null:
		_feed = VBoxContainer.new()
		_feed.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_feed.position = Vector2(-300, 84)
		_feed.size = Vector2(600, 10)
		_feed.add_theme_constant_override("separation", 2)
		_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(_feed)
		root.move_child(_feed, menu_box.get_index())   # under the screens, not over an open pack
		_layout_top()
	_place_right()
	var l := _label(text, 18, c, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 5)
	_feed.add_child(l)
	while _feed.get_child_count() > 4:
		_feed.get_child(0).queue_free()
		_feed.remove_child(_feed.get_child(0))
	var tw := l.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.5)
	tw.tween_callback(l.queue_free)


func set_health(v: float, show: bool) -> void:
	health_bar.visible = show
	health_bar.value = v
	armour_bar.visible = show and armour_bar.value >= 0.0 and armour_bar.has_meta("worn")


## The plate bar: v is 0..1, or below 0 when no plate is worn.
func set_armour(v: float) -> void:
	if v < 0.0:
		armour_bar.remove_meta("worn")
		armour_bar.visible = false
		return
	armour_bar.set_meta("worn", true)
	armour_bar.value = v
	armour_bar.visible = health_bar.visible


## Shown only while it is not full. Red while winded, until the breath comes back.
## The gun finish: the guns in hand are made again at once in the new finish.
func _set_finish(i: int) -> void:
	Game.gilded = i == 1
	Game.save()
	var lvl = Game.main.level if Game.main else null
	if lvl and "player" in lvl and lvl.player and lvl.player.weapon:
		lvl.player.weapon.refinish()


## Called every physics tick: the fill is changed only when winded turns, from two kept boxes (a new box and a new
## theme override each tick made the bar lay itself out again every frame).
var _stam_fill: Array = []
var _stam_winded := -1

func set_stamina(v: float, show: bool, winded := false) -> void:
	stamina_bar.visible = show and v < 0.999
	stamina_bar.value = v
	if _stam_fill.is_empty():
		_stam_fill = [_flat(Color(0.86, 0.80, 0.55)), _flat(Color(0.8, 0.35, 0.25))]
	var wi := 1 if winded else 0
	if wi != _stam_winded:
		_stam_winded = wi
		stamina_bar.add_theme_stylebox_override("fill", _stam_fill[wi])


var blessing_label: Label


func set_blessings(p) -> void:
	if blessing_label == null:
		blessing_label = _label("", 16, DIM, HORIZONTAL_ALIGNMENT_LEFT)
		blessing_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		blessing_label.position = Vector2(36, -84)
		blessing_label.size = Vector2(700, 30)
		blessing_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		blessing_label.add_theme_constant_override("shadow_offset_x", 1)
		blessing_label.add_theme_constant_override("shadow_offset_y", 1)
		root.add_child(blessing_label)
		root.move_child(blessing_label, fade.get_index())
	var parts := []
	if Game.blessed("speebyeet"):
		parts.append("Cast [%s] " % Game.key_text("dash") + ("ready" if p.dash_cd <= 0.0 else "%.0f" % ceil(p.dash_cd)))
	if Game.blessed("glitchspeeb"):
		parts.append("Riftwalk [%s] " % Game.key_text("riftwalk") + ("ready" if p.rift_cd <= 0.0 else "%.0f" % ceil(p.rift_cd)))
	if Game.blessed("runespeeb"):
		parts.append("Ward " + ("held" if p.ward_ready else "returning"))
	var bt := "    ·    ".join(parts)
	if blessing_label.text != bt:
		blessing_label.text = bt


func hurt_flash() -> void:
	_hurt = 1.0


func set_fx(param: String, value: float) -> void:
	overlay_mat.set_shader_parameter(param, value)


func reset_fx() -> void:
	for p in ["vignette", "glitch", "desat", "dark", "flash", "blur", "hurt", "drunk"]:
		set_fx(p, 0.0)
	set_fx("vignette", 0.0)


func show_reveal(code: String) -> void:
	var d: Dictionary = Game.nine[code]
	reveal_num.text = "The %s Meowifestation" % ["First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth"][Game.NINE.find(code)]
	reveal_epithet.text = "%s  ·  %s" % [Game.NAMES[code], d.epithet]
	reveal_decree.text = d.decree
	reveal_text.text = Game.scripture(d.text)
	reveal_hint.text = ""
	create_tween().tween_property(reveal_box, "modulate:a", 1.0, 2.5)


func hide_reveal() -> void:
	create_tween().tween_property(reveal_box, "modulate:a", 0.0, 1.0)


## Lifts scripture above the black veil, for the prologue and the closing words.
func raise_text(up: bool) -> void:
	if up:
		root.move_child(card_box, root.get_child_count() - 1)
		root.move_child(narration, root.get_child_count() - 1)
		narration.position.y = -560
		narration.size.y = 300
		narration.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	else:
		root.move_child(narration, fade.get_index())
		root.move_child(card_box, fade.get_index())
		narration.position.y = -340
		narration.size.y = 150
		narration.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


# ------------------------------------------------------------------ banner

var _banner: VBoxContainer
var _banner_big: Label
var _banner_small: Label


## A large line and a small one, low in the middle of the screen: a count while fallen, or before waking.
func set_banner(big: String, small: String) -> void:
	if _banner == null:
		_banner = VBoxContainer.new()
		_banner.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_banner.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_banner.position.y -= 150
		_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_banner.add_theme_constant_override("separation", 6)
		_banner_big = _label("", 44, PALE, HORIZONTAL_ALIGNMENT_CENTER)
		_banner_big.add_theme_font_override("font", title_font)
		_banner_small = _label("", 20, DIM, HORIZONTAL_ALIGNMENT_CENTER)
		_banner_small.add_theme_font_override("font", serif)
		for l in [_banner_big, _banner_small]:
			l.add_theme_constant_override("outline_size", 8)
			l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		_banner_small.add_theme_color_override("font_color", PALE)
		_banner.add_child(_banner_big)
		_banner.add_child(_banner_small)
		var top := CanvasLayer.new()
		top.layer = 90
		add_child(top)
		top.add_child(_banner)
	_banner_big.text = big
	_banner_small.text = small
	_banner_big.visible = big != ""
	_banner_small.visible = small != ""


# ------------------------------------------------------------------ loading

var loading: Control
var _load_title: Label
var _load_tip: Label
var _load_dots: Label
var _load_t := 0.0
var _load_bar: ColorRect     ## the filled part of the loading bar
var _load_frame: Control
var _load_goal := 0.0
var _load_shown := 0.0
var _load_since := 0.0
var _load_tips: Array = []
var _load_pic: TextureRect   ## a view of the waste behind the loading screen, a new one each time
var _load_verse: Label       ## one verse of scripture for each time the screen is up
var _load_source: Label      ## the verse's place ("Salt 1:1")
var _load_music: AudioStreamPlayer   ## the loading piece (made in code by tools/make_music.py), looping
var _load_music_tw: Tween
static var _load_pic_last := -1

## Things worth knowing, shown while a land is raised. Short and plain.
const TIPS := [
	# Camp and fire
	"A lit campfire makes a base. No enemies spawn near it.",
	"Fires burn wood. One piece lasts a day.",
	"A bare campfire keeps the night off only a few paces. Roof it and wall it to keep the whole camp safe.",
	"Nights grow worse the further you are from a town.",
	"Eat and sleep at camp, or hunger and weariness wear you down.",
	"Sleep in the open is light and broken. An inn's bed rests you best.",
	"Too little rest blurs your eyes, and you may see things that are not there.",
	"Lie down by a fire together to skip the night.",
	"A bell rings before a camp is raided at night.",
	"Name your chests to tell your stores apart.",
	"A hanging lantern gives a warm light and never wants wood.",
	# The dark and the land
	"In the open dark your fear rises. A fire, a town or a lit lantern eases it.",
	"Some lands bite. Gear made from a land's own stuff wards it off. Towns and roofs are safe.",
	"Light a beacon to see the land around it on your map.",
	"The map shows only what you have seen.",
	"Roads join the towns. Follow the signposts.",
	"Two waystones with the same name are joined.",
	"Waystones carry people, not cargo. Oil, embers and ore go by road or by sea.",
	"Smoke, a flag or a light on the horizon is worth walking toward.",
	# Towns and people
	"Talk to the people of the towns. They have work, and news of the road.",
	"Every town knows how safe its roads are. Kill enemies near it and break nearby camps to make them safer.",
	"Saint Hesk's Crossing shuts its gates at the dusk bell. Be inside, or stay out.",
	"Caravans leave the towns. Walk with one and keep it safe.",
	"Each player keeps one trade and makes something no one else can. Choose yours in the pack.",
	"Feed a squatter and they may tell you of salvage in a nearby ruin.",
	"Lost something a task needs? Tell the person who gave it: \"I've lost it.\"",
	"Errands can be dropped from the journal. The main road and told tales cannot.",
	# Fighting
	"Listen. Many enemies make a sound before they attack.",
	"Every charge, leap and spit is wound up first. Watch for it.",
	"A charge marks its lane on the ground. Step out of it.",
	"Stagger an enemy and its wind-up is broken.",
	"A dodge lets bites and blows pass by. It costs stamina.",
	"At empty stamina you are winded, and cannot run or dodge for a while.",
	"Aim down the sights. Firing from the hip is less sure.",
	"Aim for the head. Head shots hit harder.",
	"Hold lean and step left or right to look round a corner.",
	"Flares show what moves. The Censer's smoke shows and slows enemies.",
	"The Claw of Ascent grips any wall or rock.",
	"Lay a great one's trophy on a shrine to take up its power.",
	# Guns
	"Make, fit and improve guns at a workbench.",
	"You start new to guns. Each kind of gun grows steadier the more you use it.",
	"Every gun has its own moves to learn: Seasoned, then Veteran, then Legend.",
	"A worn gun jams. Reload to clear it, and clean it at a workbench.",
	"Heavy guns kick hard until they are fitted or braced.",
	"Change fire mode for full auto, a burst or a single shot.",
	"Heavy bullets drop less over a long shot.",
	"A shotgun is loaded one shell at a time.",
	"Loud guns tire your ears, blasts most. Earplugs or muffs keep them clear.",
	"A suppressed gun draws enemies only from close by.",
	# Falling
	"A fall costs. You wake hurt, with a wound that takes a day and more to knit.",
	"A healer treats a wound for twelve salt.",
	"The gun in your hand goes rusty when you fall, and works a rank lower for a day.",
	"Go back to your grave soon. By night something may sit on it, and scavengers come.",
	"In a fellowship, raise a fallen friend before they bleed out. A second fall in one night bleeds out faster.",
]

## One verse for each loading screen, with its place (the bible's Scripture tab: one verse at a time,
## found, not preached). Brelm's last page is never shown here: it is to be found last, on the road.
const VERSES := [
	["A fire on a hill is a word said to the dark. Say it every night, or the dark will think you have nothing to say.", "Lanterns 1:1"],
	["The keeper does not own the fire. The keeper is owed nothing by it. The keeper only stays.", "Lanterns 1:4"],
	["Speeb does not lead. Speeb lights the hill, and waits to see who walks.", "Lanterns 2:9"],
	["Nine fires for nine faces. And the ninth fire belongs to no one, so that it belongs to all.", "Lanterns 3:2"],
	["Turn your back to the dark, never to the fire.", "Lanterns 4:6"],
	["When the oil is thin, trim the wick. When the wick is short, sit closer.", "Lanterns 5:1"],
	["A lamp seen from far off is a promise. A lamp seen up close is a chore. Keep both.", "Lanterns 6:3"],
	["The last keeper and the first are the same keeper, for the fire does not know the difference.", "Lanterns 9:9"],
	["What is salted is kept. What is kept is seen. What is seen is not lost.", "Salt 1:1"],
	["Salt your bread three times: once for the field, once for the hand, once for the mouth.", "Salt 2:5"],
	["A debt written down is a kind of keeping. A debt forgiven is a kinder one.", "Salt 3:3"],
	["Do not swear on the book. Swear on salt. The book can be wrong. Salt cannot.", "Salt 4:7"],
	["The sea is salt and does not rot. Think on that when you are afraid of it.", "Salt 6:2"],
	["Leave salt at the door for the walker. Leave none for the one who would not knock.", "Salt 7:1"],
	["The road was walked before it was a road.", "The Road 1:1"],
	["Walk the road as though someone walks it behind you. Someone does.", "The Road 2:4"],
	["At every crossroads a choice, and at every choice the same question: will you be seen choosing it?", "The Road 3:8"],
	["The pilgrim's string has six beads. The seventh bead is the walk home.", "The Road 5:2"],
	["Brelm counted his steps on the road and found the number did not matter. What mattered was what he saw between them.", "The Road 7:3"],
	["Do not envy the one who arrives. Envy the one still walking. They have more road.", "The Road 8:1"],
	["Every road ends at a door, and every door at a road.", "The Road 9:9"],
	["A house is four walls and a fire. Without the fire it is a place to be cold in.", "Hearths 1:1"],
	["Name your fire, as you name your child. A thing with a name is called home at dusk.", "Hearths 2:3"],
	["Speeb does not count the houses. Speeb counts the lamps that are lit in them.", "Hearths 3:4"],
	["Feed the stranger first. You do not know whose child they are.", "Hearths 4:2"],
	["When the last fire in a town goes out, the town is not dead. It is waiting to be called.", "Hearths 5:5"],
	["The fires went out and we said nothing, for we had been taught to say nothing.", "Ash 1:1"],
	["Silence was our gift. It became our sin.", "Ash 1:6"],
	["Ash is what a fire leaves to prove it was there.", "Ash 2:2"],
	["Light one. It is enough to begin.", "Ash 4:9"],
	["Keep a coal in a clay cat. Keep it warm in your hands.", "The Blink 1:4"],
	["If it catches, he is looking.", "The Blink 1:7"],
	["He is always looking. It is we who blink.", "The Blink 1:9"],
	["First night out. No roof. I lay on my back and felt nothing looking at me. I was disappointed. Then I slept better than I had in twenty years.", "Brelm's journal, the Plateau, III"],
	["I ate half of what I carried, and gave the rest to the gulls. Not from virtue. I wanted to know what I would do with less.", "Brelm's journal, the Cliffs, III"],
	["A woman fed me and would not take my thanks. She said: thank the next one. I have been trying to find the next one ever since.", "Brelm's journal, the Verdant Wastes, II"],
	["The field came up green in rows. Mine was the crooked row. Nobody minded. Bread does not care who planted it.", "Brelm's journal, the Verdant Wastes, III"],
	["I climbed back up to see where I had fallen from. It was not very high. It had felt like the top of the world.", "Brelm's journal, the Heights, III"],
	["If you find a place where nothing is asked of you, count your days there carefully.", "Brelm's journal, the Hollow, I"],
	["A promise is a heavy thing to carry and a heavier thing to put down. I chose to carry it. My back is better for it, oddly.", "Brelm's journal, the Sealed Stone, III"],
]

## A trial's own lands carry a page Brelm wrote there (the order of the levels; the waste draws from VERSES).
const LAND_VERSES := [
	["I have seen Speeb in pieces all my life, as everyone does. A whisker in the incense. An eye in the mirror. I am leaving because I want to be seen whole, even if it ends me.", "Brelm's journal, the Plateau, I"],
	["The cliffs answered every cry I made with my own voice. I learned to be quiet. It was the first thing Speeb taught me, and the hardest.", "Brelm's journal, the Cliffs, II"],
	["I found a crown in the dust and put it on, because no one was there. It was heavy and it pinched. I took it off and felt foolish, and then free.", "Brelm's journal, the Ruins, II"],
	["I begged for seed and was given it by people who had none to spare. I planted it beside strangers. The Giver watched our hands, not our faces.", "Brelm's journal, the Verdant Wastes, I"],
	["I had been holding on to something I should have let go, and it was taken from me the fast way.", "Brelm's journal, the Heights, I"],
	["I got out by stopping. I sat down and said: I do not know the way. The field let me go at once. It had only ever wanted me to say it.", "Brelm's journal, the Fields, III"],
	["In every mirror I was a better man. Kinder, braver, less tired. I wanted to be him very much. He never once looked back at me.", "Brelm's journal, the Mirror Caves, II"],
	["I left in the night, cold on purpose. The cold asked something of me. I was grateful to be asked.", "Brelm's journal, the Hollow, III"],
	["The stone had other oaths on it, scratched by other hands. Some were broken. You could tell which.", "Brelm's journal, the Sealed Stone, II"],
	["The water was so still I could not tell where it ended. I threw nothing in. I did not want to be the one who made a ripple.", "Brelm's journal, the Silent Lake, II"],
]


func _build_loading() -> void:
	loading = ColorRect.new()
	(loading as ColorRect).color = Color(0.03, 0.028, 0.025)
	loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading.mouse_filter = Control.MOUSE_FILTER_STOP
	loading.visible = false
	# Its own layer, above everything a land may add to the screen while it is raised
	var top := CanvasLayer.new()
	top.layer = 100
	add_child(top)
	top.add_child(loading)
	_load_pic = TextureRect.new()
	_load_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_load_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_load_pic.modulate = Color(0.5, 0.47, 0.44)
	_load_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading.add_child(_load_pic)
	# Darker toward the middle and the foot, so the words stand clear of the picture
	var shade := TextureRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0, 0.15), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.85)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 4
	gt.height = 256
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	loading.add_child(shade)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	loading.add_child(v)
	_load_title = _label("", 64, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	_load_title.add_theme_font_override("font", title_font)
	v.add_child(_load_title)
	var rule := ColorRect.new()
	rule.color = Color(GOLD, 0.35)
	rule.custom_minimum_size = Vector2(220, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(rule)
	# The verse: the serif leaned a little, as a hand writes it
	var lean := FontVariation.new()
	lean.base_font = serif
	lean.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.18, 1), Vector2.ZERO)
	_load_verse = _label("", 25, Color(PALE, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	_load_verse.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_load_verse.custom_minimum_size = Vector2(820, 0)
	_load_verse.add_theme_font_override("font", lean)
	_load_verse.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_load_verse)
	_load_source = _label("", 16, Color(GOLD, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	_load_source.add_theme_font_override("font", serif)
	v.add_child(_load_source)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	v.add_child(gap)
	# The hint, under a small heading of its own, so it reads apart from the verse
	var head := _label("A WORD FOR THE ROAD", 13, Color(GOLD, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	head.add_theme_font_override("font", title_font)
	v.add_child(head)
	_load_tip = _label("", 21, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_load_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_load_tip.custom_minimum_size = Vector2(760, 56)
	_load_tip.add_theme_font_override("font", serif)
	_load_tip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_load_tip)
	_load_dots = _label("", 18, Color(GOLD, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_load_dots.add_theme_font_override("font", serif)
	_load_dots.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_load_dots.position.y -= 70
	_load_dots.grow_horizontal = Control.GROW_DIRECTION_BOTH
	loading.add_child(_load_dots)
	# The bar: a thin gold line that fills as the land is raised
	_load_frame = ColorRect.new()
	(_load_frame as ColorRect).color = Color(GOLD, 0.12)
	_load_frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_load_frame.size = Vector2(420, 3)
	_load_frame.position = Vector2(-210, -40)
	_load_frame.visible = false
	loading.add_child(_load_frame)
	_load_bar = ColorRect.new()
	_load_bar.color = Color(GOLD, 0.8)
	_load_bar.size = Vector2(0, 3)
	_load_frame.add_child(_load_bar)
	_load_music = AudioStreamPlayer.new()
	_load_music.bus = "Music"
	_load_music.process_mode = Node.PROCESS_MODE_ALWAYS
	loading.add_child(_load_music)


## Shows the loading screen and waits until it is really on the screen, so the work that follows
## (which may hold the game still for a while) happens behind it rather than behind a black window.
func show_loading(title: String, what := "The land is raised") -> void:
	_load_title.text = title
	_load_tips = TIPS.duplicate()
	_load_tips.shuffle()
	_load_tip.text = _load_tips.pop_back()
	_load_tip.modulate.a = 1.0
	var verse: Array = _verse_for(title)
	_load_verse.text = "\u201c%s\u201d" % verse[0]
	_balance_lines(_load_verse, 820.0)
	_load_source.text = verse[1]
	_load_t = 0.0
	_load_goal = 0.0
	_load_shown = 0.0
	_load_since = 0.0
	_load_bar.size.x = 0.0
	_load_frame.visible = false
	_load_dots.text = what + "..."
	_load_dots.set_meta("what", what)
	_load_pic.texture = _next_load_pic()
	_load_pic.scale = Vector2.ONE
	loading.visible = true
	_start_load_music()
	loading.modulate.a = 1.0
	loading.mouse_filter = Control.MOUSE_FILTER_STOP
	_load_hiding = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw


## A wrapped line set to the width that shares its words evenly between its lines, so a verse never ends on
## one word alone beneath a full line.
func _balance_lines(l: Label, most: float) -> void:
	var f: Font = l.get_theme_font("font")
	var px := l.get_theme_font_size("font_size")
	var w := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var lines := ceili(w / most)
	l.custom_minimum_size.x = most if lines <= 1 else minf(most, w / lines + px * 2.0)
	l.size.x = 0.0


## The pictures of the waste shown behind the loading screen (taken in the game), one each time it is up.
const LOAD_PICS := ["res://assets/textures/loading/vista_0.jpg", "res://assets/textures/loading/vista_1.jpg",
	"res://assets/textures/loading/vista_2.jpg", "res://assets/textures/loading/vista_3.jpg",
	"res://assets/textures/loading/vista_4.jpg", "res://assets/textures/loading/vista_5.jpg",
	"res://assets/textures/loading/vista_6.jpg", "res://assets/textures/loading/vista_7.jpg",
	"res://assets/textures/loading/vista_8.jpg", "res://assets/textures/loading/vista_9.jpg",
	"res://assets/textures/loading/vista_10.jpg", "res://assets/textures/loading/vista_11.jpg"]


func _next_load_pic() -> Texture2D:
	var have: Array = LOAD_PICS.filter(func(p): return ResourceLoader.exists(p))
	if have.is_empty():
		return null
	if _load_pic_last < 0:
		_load_pic_last = randi() % have.size()
	else:
		_load_pic_last = (_load_pic_last + 1) % have.size()
	return load(have[_load_pic_last])


## The verse for this screen: a trial's own page in its land, otherwise one of the verses, never the last one twice.
static var _verse_last := -1


func _verse_for(title: String) -> Array:
	var i := Game.LEVEL_NAMES.find(title)
	if i >= 0 and i < LAND_VERSES.size():
		return LAND_VERSES[i]
	var k := randi() % VERSES.size()
	if k == _verse_last:
		k = (k + 1) % VERSES.size()
	_verse_last = k
	return VERSES[k]


const LOAD_MUSIC := "res://assets/music/loading.ogg"
const LOAD_MUSIC_DB := -14.0


## The loading piece starts at once at its own soft level (the work behind the screen can hold the game still,
## but the sound goes on), and only the lift out of the screen fades it.
func _start_load_music() -> void:
	if _load_music_tw and _load_music_tw.is_valid():
		_load_music_tw.kill()
	if _load_music.stream == null:
		if not ResourceLoader.exists(LOAD_MUSIC):
			return
		var st = load(LOAD_MUSIC)
		if st is AudioStreamOggVorbis:
			st.loop = true
		_load_music.stream = st
	_load_music.volume_db = LOAD_MUSIC_DB
	if not _load_music.playing:
		_load_music.play()


func _stop_load_music(t: float) -> void:
	if not _load_music.playing:
		return
	if _load_music_tw and _load_music_tw.is_valid():
		_load_music_tw.kill()
	_load_music_tw = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_load_music_tw.tween_property(_load_music, "volume_db", -60.0, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_load_music_tw.tween_callback(_load_music.stop)


func set_loading(what: String) -> void:
	if loading.visible:
		_load_dots.text = what + "..."
		_load_dots.set_meta("what", what)


## How far the loading has got, 0 to 1. The bar shows only for work that reports it.
func set_loading_progress(f: float) -> void:
	_load_frame.visible = true
	var g := clampf(f, 0.0, 1.0)
	if g > _load_goal:
		_load_goal = g
		_load_since = 0.0


## While the loading screen is up: the bar eases toward where the work has got, and a new hint
## comes every few seconds, so it is plain the game is still at work.
func _tick_loading(d: float) -> void:
	# A long stage gives no word for a while: the bar creeps on a little meanwhile, so it never sits dead still
	_load_since += d
	var aim := maxf(_load_shown, minf(1.0, _load_goal + minf(0.06, _load_since * 0.012)))
	_load_shown = move_toward(_load_shown, aim, d * maxf(0.012, (aim - _load_shown) * 4.0))
	_load_bar.size.x = _load_frame.size.x * _load_shown
	# The picture draws in slowly, so the screen is never quite still
	_load_pic.pivot_offset = _load_pic.size * 0.5
	_load_pic.scale = Vector2.ONE * (1.0 + minf(_load_t, 40.0) * 0.0015)
	_load_t += d
	const EVERY := 6.0
	var into := fmod(_load_t, EVERY)
	if into > EVERY - 0.4:
		_load_tip.modulate.a = (EVERY - into) / 0.4
	elif into < 0.4:
		_load_tip.modulate.a = into / 0.4
	else:
		_load_tip.modulate.a = 1.0
	if _load_t >= EVERY and int(_load_t / EVERY) != int((_load_t - d) / EVERY):
		if _load_tips.is_empty():
			_load_tips = TIPS.duplicate()
			_load_tips.shuffle()
		_load_tip.text = _load_tips.pop_back()


func hide_loading() -> void:
	if not loading.visible:
		return
	# It lets clicks through at once, and is gone for good even if its fade is cut short
	loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_load_hiding = true
	_stop_load_music(2.5)
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(loading, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): loading.visible = false)


func clear_all() -> void:
	clear_say()
	set_prompt("", 0)
	set_objective("")
	set_meter("", 0)
	reveal_box.modulate.a = 0
	card_box.modulate.a = 0
	results_panel.visible = false
	pause_panel.visible = false
	set_fellowship([])
	name_label.text = ""
	ammo_label.text = ""
	health_bar.visible = false
	stamina_bar.visible = false
	hotbar.visible = false
	relic_hint.text = ""
	streak_label.text = ""
	if blessing_label:
		blessing_label.text = ""
	reset_fx()
	for c in menu_box.get_children():
		c.queue_free()


# ---------------------------------------------------------------- pause and codex

var _save_btn: Button
var _restart_btn: Button
var _people_btn: Button   ## the host's list of who is here, with a way to send someone away
var _rules_btn: Button
var _stuck_btn: Button


## Writes everything down at once: the pilgrim's own record, and in the waste the world and what is carried.
func _save_now() -> void:
	Game.save()
	var lvl = Game.main.level
	if lvl and lvl.has_method("save_all"):
		lvl.save_all()
	_save_btn.text = "Saved"
	get_tree().create_timer(1.5, true, false, true).timeout.connect(func(): _save_btn.text = "Save")


var _pause_t: Label
var _pause_sub: Label


func _build_pause() -> void:
	pause_panel = ColorRect.new()
	pause_panel.color = Color(0, 0, 0, 0.9)   # dark enough that words on the screen beneath do not read through
	pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.visible = false
	root.add_child(pause_panel)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-260, -260)
	v.size = Vector2(520, 520)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	pause_panel.add_child(v)
	var t := _label("Paused", 48, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_font_override("font", title_font)
	v.add_child(t)
	_pause_t = t
	_pause_sub = _label("\"Speeb sees. Speeb is.\"", 20, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_pause_sub)
	v.add_child(Control.new())
	v.add_child(button("Resume", toggle_pause))
	v.add_child(button("The Book of Emojis", func(): toggle_codex()))
	_save_btn = button("Save", _save_now)
	v.add_child(_save_btn)
	v.add_child(button("Settings", func(): show_options()))
	_rules_btn = button("World settings", func():
		var lvl = Game.main.level
		if lvl and lvl.has_method("set_rules"):
			show_rules(lvl.rules, Net.authority(), func(r): lvl.set_rules(r)))
	v.add_child(_rules_btn)
	_people_btn = button("Players", show_fellowship)
	v.add_child(_people_btn)
	_stuck_btn = button("I'm stuck", func():
		var lvl = Game.main.level
		if lvl and lvl.has_method("ask_unstick"):
			toggle_pause()
			lvl.ask_unstick()
		elif lvl and lvl.has_method("unstick"):
			toggle_pause()
			lvl.unstick(false))
	v.add_child(_stuck_btn)
	_restart_btn = button("Restart this trial", func(): toggle_pause(); Game.main.restart_level())
	v.add_child(_restart_btn)
	v.add_child(button("Main menu", func(): toggle_pause(); Game.main.show_title()))
	v.add_child(button("Leave the game", func():
		ask("Leave the game?\nYour world is saved." if Game.wasteland else "Leave the game?", "Leave", func(): get_tree().quit())))


## A question over everything else, answered yes or no. Escape or "Stay" closes it.
func ask(question: String, yes: String, on_yes: Callable, no := "Stay") -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.add_to_group("hud_dialog")   # Escape closes the topmost of these first
	root.add_child(shade)
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.05, 0.96)
	sb.border_color = Color(GOLD, 0.5)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 28
	sb.content_margin_bottom = 24
	box.add_theme_stylebox_override("panel", sb)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	shade.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	box.add_child(v)
	var q := _label(question, 30, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	q.add_theme_font_override("font", title_font)
	v.add_child(q)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	v.add_child(row)
	var stay := button(no, func(): shade.queue_free(), 24)
	row.add_child(stay)
	var go := button(yes, func(): shade.queue_free(); on_yes.call(), 24)
	go.add_theme_color_override("font_color", GOLD)
	row.add_child(go)
	shade.gui_input.connect(func(e): if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: shade.queue_free())
	stay.grab_focus.call_deferred()


## The host's list of who walks with them, each with a way to send them away (for strangers in a game
## listed on the internet). Someone sent away cannot come back under that name until the host's game closes.
func show_fellowship() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.add_to_group("hud_dialog")
	root.add_child(shade)
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.05, 0.96)
	sb.border_color = Color(GOLD, 0.5)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(32)
	box.add_theme_stylebox_override("panel", sb)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	shade.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	var t := _label("Players", 32, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_font_override("font", title_font)
	v.add_child(t)
	for id in Net.players:
		if int(id) == 1:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		var nm := str(Net.players[id].name)
		var l := _label(nm, 24, PALE, HORIZONTAL_ALIGNMENT_LEFT)
		l.custom_minimum_size.x = 260
		row.add_child(l)
		var pid := int(id)
		row.add_child(button("Send away", func():
			ask("Send %s away?\nThey cannot come back\nuntil you close the game." % nm, "Send away", func():
				Net.kick(pid)
				shade.queue_free()), 20))
		v.add_child(row)
	var close := button("Close", func(): shade.queue_free(), 22)
	v.add_child(close)
	shade.gui_input.connect(func(e): if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: shade.queue_free())
	_focus_first(v)


## A world's settings in a dialog: one row of choices for each, with a line on what the chosen
## one does. Read-only for someone who is not the host.
func show_rules(current: Dictionary, editable: bool, on_done: Callable, vows_open := false) -> void:
	var r: Dictionary = WRules.clean(current)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.65)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.add_to_group("hud_dialog")   # Escape closes the topmost of these first
	root.add_child(shade)
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.05, 0.97)
	sb.border_color = Color(GOLD, 0.5)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(30)
	box.add_theme_stylebox_override("panel", sb)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	shade.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	box.add_child(v)
	var t := _label("World settings", 30, PALE, HORIZONTAL_ALIGNMENT_LEFT)
	t.add_theme_font_override("font", title_font)
	v.add_child(t)
	if not editable:
		v.add_child(_label("Only the host can change these.", 16, DIM, HORIZONTAL_ALIGNMENT_LEFT))
	var note := _label("", 16, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(760, 44)
	for row in WRules.ALL:
		var key: String = row[0]
		if WRules.is_vow(key) and key == "vow_glass":
			var vt := _label("Vows" if vows_open else "Vows (sworn when the world began)", 21, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
			v.add_child(vt)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var l := _label(row[1], 19, PALE, HORIZONTAL_ALIGNMENT_LEFT)
		l.custom_minimum_size.x = 230
		h.add_child(l)
		var group := ButtonGroup.new()
		for i in row[2].size():
			var b := Button.new()
			b.text = row[2][i]
			b.toggle_mode = true
			b.button_group = group
			b.disabled = not editable or (WRules.is_vow(key) and not vows_open)
			b.button_pressed = int(r[key]) == i
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.add_theme_font_size_override("font_size", 16)
			b.add_theme_color_override("font_color", DIM)
			b.add_theme_color_override("font_pressed_color", GOLD)
			b.add_theme_color_override("font_hover_pressed_color", GOLD)
			b.add_theme_color_override("font_disabled_color", Color(DIM, 0.5))
			b.add_theme_color_override("font_hover_color", PALE)
			b.add_theme_color_override("font_focus_color", PALE)
			for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
				var cb := StyleBoxFlat.new()
				var on: bool = st in ["pressed", "hover_pressed"] or (st == "disabled" and int(r[key]) == i)
				cb.bg_color = Color(GOLD, 0.16) if on else Color(1, 1, 1, 0.08 if st in ["hover", "focus"] else 0.03)
				cb.border_color = Color(GOLD, 0.7) if on else Color(1, 1, 1, 0.3 if st == "focus" else 0.12)
				cb.set_border_width_all(1)
				cb.set_corner_radius_all(12)
				cb.content_margin_left = 12
				cb.content_margin_right = 12
				cb.content_margin_top = 3
				cb.content_margin_bottom = 3
				b.add_theme_stylebox_override(st, cb)
			var idx: int = i
			b.toggled.connect(func(on): if on: r[key] = idx; note.text = "%s: %s" % [row[1], row[4]])
			b.mouse_entered.connect(func(): note.text = "%s: %s" % [row[1], row[4]])
			h.add_child(b)
		v.add_child(h)
	v.add_child(note)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 30)
	v.add_child(btns)
	if editable:
		btns.add_child(button("Back", func(): shade.queue_free(), 22))
		var keep := button("Keep these", func(): shade.queue_free(); on_done.call(r), 22)
		keep.add_theme_color_override("font_color", GOLD)
		btns.add_child(keep)
		btns.add_child(button("Defaults", func(): shade.queue_free(); show_rules({}, true, on_done, vows_open), 18))
	else:
		btns.add_child(button("Close", func(): shade.queue_free(), 22))
	shade.gui_input.connect(func(e): if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: shade.queue_free())


## One step back in whatever menu is open: a question, the settings, the book, a title page, the pause menu.
## Returns false when there was nothing to go back from.
func back_one() -> bool:
	var open := get_tree().get_nodes_in_group("hud_dialog").filter(func(d): return is_instance_valid(d) and not d.is_queued_for_deletion())
	if not open.is_empty():
		open[-1].queue_free()
		return true
	if options_panel.visible:
		hide_options()
		return true
	if codex_panel.visible:
		toggle_codex()
		return true
	if not Game.main.in_game():
		for c in Game.main.get_children():
			if c.has_method("back"):
				return c.back()
		return false
	if pause_panel.visible:
		toggle_pause()
		return true
	var ui = Game.main.level.get("ui") if Game.main.level else null
	if ui is Control and ui.has_method("is_open") and ui.is_open():
		ui.close_all()
		return true
	return false


func toggle_pause() -> void:
	if _rules_btn:
		_rules_btn.visible = Game.wasteland
	if _stuck_btn:
		_stuck_btn.visible = Game.wasteland
	if _people_btn:
		_people_btn.visible = Net.is_host() and Net.online and Net.players.size() > (1 if not Net.dedicated else 0)
	if _restart_btn:
		_restart_btn.visible = not Game.wasteland   # the waste is one long life: there is no trial to restart
	if options_panel.visible:
		hide_options()
		return
	if codex_panel.visible:
		toggle_codex()
		return
	if not Game.main.in_game():
		back_one()   # on the title, Escape goes back one page
		return
	# The world does not stop for one pilgrim of a fellowship
	_focus_first.call_deferred(pause_panel)
	root.move_child(pause_panel, root.get_child_count() - 1)   # over the waste's guide and panels
	_pause_t.text = "Menu" if Net.online else "Paused"
	_pause_sub.text = "The world goes on while you rest here." if Net.online else "\"Speeb sees. Speeb is.\""
	if Net.online:
		var show := not pause_panel.visible
		pause_panel.visible = show
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if show else Input.MOUSE_MODE_CAPTURED
		return
	var p := not get_tree().paused
	get_tree().paused = p
	pause_panel.visible = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED


func _build_codex() -> void:
	codex_panel = ColorRect.new()
	codex_panel.color = Color(0.02, 0.02, 0.025, 0.95)
	codex_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	codex_panel.visible = false
	root.add_child(codex_panel)
	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.offset_left = 120
	outer.offset_right = -120
	outer.offset_top = 50
	outer.offset_bottom = -40
	codex_panel.add_child(outer)
	var t := _label("The Book of Emojis", 46, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_font_override("font", title_font)
	outer.add_child(t)
	codex_count = _label("", 18, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	outer.add_child(codex_count)
	outer.add_child(_label("Interpret not in haste. Interpret through silence. Interpret as mirror, not as lens.", 18, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	codex_list = VBoxContainer.new()
	codex_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_list.add_theme_constant_override("separation", 10)
	sc.add_child(codex_list)
	_codex_close = button("Close  [Tab]", func(): toggle_codex(), 22)
	outer.add_child(_codex_close)


func _codex_row(code: String, title: String, text: String, known: bool) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(72, 72)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if known:
		var tex: Texture2D = load("res://assets/emoji/%s.png" % code)
		var at := AtlasTexture.new()
		at.atlas = tex
		var n := int(Game.meta.get(code, {"frames": 1}).frames)
		at.region = Rect2(0, 0, tex.get_width() / n, tex.get_height())
		icon.texture = at
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var a := _label(title if known else "Unseen", 24, PALE if known else DIM, HORIZONTAL_ALIGNMENT_LEFT)
	a.add_theme_font_override("font", title_font)
	v.add_child(a)
	var b := _label(text if known else "This form has not yet revealed itself to you.", 18, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(b)
	h.add_child(v)
	return h


var _codex_close: Button

func toggle_codex() -> void:
	var show := not codex_panel.visible
	if show:
		_codex_close.text = "Close  [%s]" % Game.key_text("codex")   # as bound now, not always Tab
		for c in codex_list.get_children():
			c.queue_free()
		var sec := _label("The Nine Meowifestations", 28, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		sec.add_theme_font_override("font", title_font)
		codex_list.add_child(sec)
		for code in Game.NINE:
			var d: Dictionary = Game.nine[code]
			var txt: String = d.decree
			if Game.BLESSINGS.has(code):
				txt += "\nBlessing: %s. %s" % Game.BLESSINGS[code]
			codex_list.add_child(_codex_row(code, "%s. %s, %s" % [d.num, Game.NAMES[code], d.epithet], txt, Game.found.has(code)))
		var sec2 := _label("The Lesser Forms", 28, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		sec2.add_theme_font_override("font", title_font)
		codex_list.add_child(sec2)
		var shown := 0
		for code in Game.lesser:
			if Game.found.has(code):
				var e: Dictionary = Game.lesser[code]
				codex_list.add_child(_codex_row(code, ":%s:  %s" % [code, e.name], e.decree, true))
				shown += 1
		if shown == 0:
			codex_list.add_child(_label("No lesser form has yet been witnessed. They hide in every land Brelm walks.", 18, DIM, HORIZONTAL_ALIGNMENT_LEFT))
		var sec3 := _label("Leaves of the Hermit", 28, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		sec3.add_theme_font_override("font", title_font)
		codex_list.add_child(sec3)
		var Story = load("res://scripts/story.gd")
		for k in Story.LEAVES:
			var lf: Array = Story.LEAVES[k]
			if Game.leaves.has(k):
				codex_list.add_child(_text_row(lf[0], lf[1], true))
			else:
				codex_list.add_child(_text_row(lf[0], "Not yet found. It lies somewhere in %s." % Game.LEVEL_NAMES[Game.LEVELS.find(k)], false))
		var sec4 := _label("Revelations  (%d of %d)" % [Game.revealed.size(), Game.REVELATIONS.size()], 28, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		sec4.add_theme_font_override("font", title_font)
		codex_list.add_child(sec4)
		for id in Game.REVELATIONS:
			var rv: Array = Game.REVELATIONS[id]
			codex_list.add_child(_text_row(rv[0], rv[1], Game.revealed.has(id)))
		codex_list.add_child(_label("Kills: %d    ·    Best streak: %d    ·    Saucers downed: %d" % [Game.stats.kills, Game.stats.best_streak, Game.stats.saucers], 18, DIM, HORIZONTAL_ALIGNMENT_LEFT))
		var nine_found := 0
		for c in Game.NINE:
			if Game.found.has(c):
				nine_found += 1
		codex_count.text = "Meowifestations witnessed: %d of 9    ·    Lesser forms recorded: %d of %d    ·    %s" % [nine_found, shown, Game.lesser.size(),
			"The Tenth Trial is open" if Game.tenth_unlocked() else "The Tenth Trial opens at %d" % Game.TENTH_NEEDS]
	codex_panel.visible = show
	if show:
		root.move_child(codex_panel, root.get_child_count() - 1)
		_focus_first.call_deferred(codex_panel)
	if Game.main.in_game():
		if show:
			if not get_tree().paused and not Net.online:
				get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not pause_panel.visible:
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


var _load_hiding := false

func _process(d: float) -> void:
	if loading and loading.visible:
		_tick_loading(d)
		if _load_hiding and loading.modulate.a <= 0.02:
			loading.visible = false
	crosshair.visible = Game.main != null and Game.main.in_game() and not get_tree().paused and not ads
	_place_ticks(d)
	if _hurt > 0.0:
		_hurt = maxf(0.0, _hurt - d * 2.0)
		set_fx("hurt", _hurt)


var _rebinding: Array = []
var _rebinding_pad := ""   ## the action waiting for a controller button
var _from_pause := false


## While a control waits for its new key, the next key or mouse button pressed becomes it.
func _input(e: InputEvent) -> void:
	if _streak_keys(e):
		get_viewport().set_input_as_handled()
		return
	if _rebinding_pad != "":
		var p = null
		if e is InputEventJoypadButton and e.pressed and e.button_index != Game.PAD_WHEEL and (e.button_index != JOY_BUTTON_START or _rebinding_pad == "pause"):
			p = e.button_index   # Start stays the menu's own: it is never taken for something else
		elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and e.axis_value > 0.6:
			p = [e.axis, 1.0]
		elif e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
			p = false
		if p == null:
			return
		get_viewport().set_input_as_handled()
		var act := _rebinding_pad
		_rebinding_pad = ""
		if not (p is bool):
			Game.rebind_pad(act, p)
		show_options.call_deferred()
		return
	if _rebinding.is_empty():
		return
	var code := 0
	if e is InputEventKey and e.pressed and not e.echo:
		code = e.physical_keycode
	elif e is InputEventMouseButton and e.pressed and not e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		code = -e.button_index
	else:
		return
	get_viewport().set_input_as_handled()
	var rb := _rebinding
	_rebinding = []
	if code != KEY_ESCAPE:
		Game.rebind(rb[0], rb[1], code)
	show_options.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if options_panel.visible and _rebinding.is_empty() and _rebinding_pad == "":
		var step := 0
		if e is InputEventJoypadButton and e.pressed:
			step = -1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0)
		elif e is InputEventKey and e.pressed and not e.echo and not get_viewport().gui_get_focus_owner() is LineEdit:
			step = -1 if e.physical_keycode == KEY_Q else (1 if e.physical_keycode == KEY_E else 0)
		if step != 0:
			show_options(wrapi(_opt_page + step, 0, OPT_PAGES.size()))
			get_viewport().set_input_as_handled()
			return
	# B on a controller goes back one step in any menu, as Escape does
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if back_one():
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("pause"):
		# A question or the world's settings over the menu: Escape closes that, not the menu under it
		var open := get_tree().get_nodes_in_group("hud_dialog").filter(func(d): return is_instance_valid(d) and not d.is_queued_for_deletion())
		if not open.is_empty():
			open[-1].queue_free()
		else:
			toggle_pause()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("fellowship") and Net.online and Game.main.in_game():
		fellowship_open = not fellowship_open
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("auto_loot") and Game.main.in_game():
		Game.auto_loot = not Game.auto_loot
		Game.save()
		notify("Auto pickup %s." % ("on: walk over satchels to take them" if Game.auto_loot else "off: press %s to take satchels" % Game.key_text("interact")))
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("codex"):
		if Game.main.in_game() or codex_panel.visible:
			toggle_codex()
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- air support

signal _streak_chosen(k)
var _streak_menu: PanelContainer


func streak_menu_open() -> bool:
	return is_instance_valid(_streak_menu)


func close_streak_menu() -> void:
	if is_instance_valid(_streak_menu):
		_streak_menu.queue_free()
		_streak_menu = null
		_streak_chosen.emit(null)


## The kill streaks that are ready, to pick one from. Returns the chosen kind, or null.
func open_streak_menu(kinds: Array, counts: Dictionary):
	close_streak_menu()
	var p := PanelContainer.new()
	_streak_menu = p
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.035, 0.9)
	sb.border_color = Color(GOLD, 0.45)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", sb)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(520, 0)
	p.position = Vector2(-260, -140)
	root.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var t := _label("Air support", 30, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	t.add_theme_font_override("font", title_font)
	v.add_child(t)
	v.add_child(_label("Choose what comes. It strikes where you are looking.", 16, DIM, HORIZONTAL_ALIGNMENT_LEFT))
	for i in kinds.size():
		var k: String = kinds[i]
		var b := Button.new()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%d   %s%s" % [i + 1, Streaks.KINDS[k].name, "  ×%d" % counts[k] if counts.get(k, 1) > 1 else ""]
		b.tooltip_text = Streaks.KINDS[k].text
		b.add_theme_font_size_override("font_size", 22)
		b.add_theme_color_override("font_color", PALE)
		b.add_theme_color_override("font_hover_color", GOLD)
		b.pressed.connect(func(): _pick_streak(k))
		v.add_child(b)
		v.add_child(_label("     " + Streaks.KINDS[k].text, 15, DIM, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(_label("%s or Esc to close" % Game.key_text("streak"), 14, Color(DIM, 0.7), HORIZONTAL_ALIGNMENT_LEFT))
	p.set_meta("kinds", kinds)
	return await _streak_chosen


func _pick_streak(k) -> void:
	if is_instance_valid(_streak_menu):
		_streak_menu.queue_free()
		_streak_menu = null
	_streak_chosen.emit(k)


func _streak_keys(e: InputEvent) -> bool:
	if not is_instance_valid(_streak_menu) or not (e is InputEventKey and e.pressed and not e.echo):
		return false
	var kinds: Array = _streak_menu.get_meta("kinds")
	if e.physical_keycode == KEY_ESCAPE or e.is_action("streak"):
		close_streak_menu()
		return true
	var n: int = e.physical_keycode - KEY_1
	if n >= 0 and n < kinds.size():
		_pick_streak(kinds[n])
		return true
	return false


## empty: the hands are empty (all put away), so no slot is lit and "Empty hands" is named under the bar.
func set_hotbar(slot: int, faith: float, milk: int, empty := false) -> void:
	hotbar.visible = slot >= 0
	var cells := 11 if Game.waste_bar() else 6   # the waste's belt: nine slots, the thrown and the kit
	# Low in the middle of the screen. Offsets, not position: position would put it off the screen.
	hotbar.anchor_left = 0.5
	hotbar.anchor_right = 0.5
	hotbar.anchor_top = 1.0
	hotbar.anchor_bottom = 1.0
	hotbar.offset_left = -Hotbar.W * cells * 0.5 - (4.0 if Game.waste_bar() else 0.0)
	hotbar.offset_right = Hotbar.W * cells * 0.5 + 4.0
	hotbar.offset_top = -108
	hotbar.offset_bottom = -108 + Hotbar.W + 24
	hotbar.slot = slot
	hotbar.empty_hands = empty
	hotbar.faith = faith
	hotbar.milk = milk
	hotbar.queue_redraw()


func set_relic_hint(text: String) -> void:
	if relic_hint.text != text:
		relic_hint.text = text


## Six slots, numbered, each with a small drawn sign of its relic.
class Hotbar extends Control:
	const W := 58.0
	var slot := 0
	var empty_hands := false   ## all put away: nothing in hand
	var faith := 1.0
	var milk := 0
	var font: Font

	var arms   ## the weapon in the pilgrim's hands; the waste draws its bar from it
	var name_rect := Rect2()   ## where the name under the bar was drawn last (for the HUD check)

	## The waste's bar: two long guns, the side arm, the blade, prayer, lantern and milk, then what is
	## thrown and the kit.
	func _draw_waste() -> void:
		var gold := Color(0.86, 0.80, 0.66)
		var held: String = arms.gun()
		var lg: Array = WArms.carried(Game.arms_now())
		var gun_cell := func(key: String, icon: String, g: String) -> Array:
			if not ArmsDB.GUNS.has(g):
				return [key, icon, "No second long gun", false, "-"]
			return [key, icon, ArmsDB.GUNS[g].name, slot == 0 and held == g and not arms.blade_out, "", g]
		var cells := [
			gun_cell.call("1", "shotgun", lg[0] if lg[0] != "" else arms.guns[0]),
			gun_cell.call("2", "shotgun", lg[1]),
			gun_cell.call("3", "pistol", lg[2] if lg[2] != "" else arms.guns[arms.guns.size() - 1]),
			["4", "blade", ArmsDB.MELEE[arms.melee].name, slot == 0 and arms.blade_out, ""],
			["5", "hands", "Prayer", slot == 1, ""],
			["6", "lantern", "Lantern", slot == 2, ""],
			["7", "milk", "Milk", slot == 5, str(milk)],
			["8", "claw", "Claw of Ascent", slot == 3, "" if Game.has_relic("claw") else "-"],
			["9", "censer", "Censer", slot == 4, "" if Game.has_relic("censer") else "-"],
			[Game.key_text("grenade"), "thrown", ArmsDB.GRENADES[arms.grenade].name, false, str(arms.grenades)],
			[Game.key_text("gadget"), "kit", ArmsDB.GADGETS[arms.gadget].name, false, str(arms.charges)],
		]
		# The quickslots (7, 8, 9 and G): a stack put there from the pack shows in place of what the key does when
		# it is empty
		if arms.pack != null:
			for q in Inventory.QUICK:
				var s = arms.pack.quick[q]
				if s != null:
					var ci: int = [6, 7, 8, 9][q]
					cells[ci] = [cells[ci][0], "item:" + str(s.id), Items.iname(s.id), false, str(int(s.n))]
		var name := ""
		for i in cells.size():
			var c: Array = cells[i]
			var x := i * W + (8.0 if i >= 9 else 0.0)
			var r := Rect2(x + 3, 0, W - 6, W - 6)
			var on: bool = c[3] and not empty_hands
			var empty: bool = c[4] == "0" or c[4] == "-"
			draw_rect(r, Color(0.03, 0.03, 0.035, 0.6))
			draw_rect(r, gold if on else Color(1, 1, 1, 0.16), false, 2.0 if on else 1.0)
			if on:
				draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), gold)
				name = c[2]
			draw_string(font, r.position + Vector2(4, 13), Game.key_text("slot_%d" % (i + 1)) if i < 9 else c[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.55))
			if str(c[1]).begins_with("item:"):
				var it := WGlyph.icon(str(c[1]).substr(5))
				if it != null:
					var isz := Vector2(r.size.x - 14, r.size.y - 14)
					draw_texture_rect(it, Rect2(r.get_center() + Vector2(0, 2) - isz * 0.5, isz), false)
				else:   # (no picture made for it: its colour and its first letter)
					var col: Color = Items.info(str(c[1]).substr(5)).get("color", Color(0.7, 0.7, 0.7))
					draw_circle(r.get_center() + Vector2(0, 3), 13.0, col)
					draw_string(font, r.get_center() + Vector2(-5, 9), str(c[2]).substr(0, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.08, 0.07, 0.06))
			elif c.size() < 6 or not _gun_icon(c[5], r):
				_icon(c[1], r.get_center() + Vector2(0, 3), Color(0.93, 0.92, 0.88, 0.25 if empty else 0.95))
			if c[1] == "hands":
				draw_rect(Rect2(r.position.x + 4, r.end.y - 6, (r.size.x - 8) * faith, 3), Color(1.0, 0.85, 0.45) if faith >= 1.0 else Color(0.7, 0.62, 0.45))
			if c[4] != "" and c[4] != "-":
				draw_string(font, r.end - Vector2(15, 5), c[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.93, 0.92, 0.88, 0.4 if empty else 1.0))
		if empty_hands:
			name = "Empty hands"
		draw_string(font, Vector2(0, W + 16), name, HORIZONTAL_ALIGNMENT_CENTER, W * 11 + 8, 16, gold)
		var nw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		name_rect = Rect2((W * 11 + 8 - nw) * 0.5, W + 16 - font.get_ascent(16), nw, font.get_height(16))

	var gun_icons: WGunIcons   ## pictures of the guns carried, as they are fitted
	var icon_keys := {}        ## what each long-gun cell last showed (gun and parts), for the check

	## The gun in this cell as it is now, parts and all, its work (tier) as pips and its best part's grade
	## as a mark at the top; false while its picture is still being made (the drawn sign stands in).
	func _gun_icon(g: String, r: Rect2) -> bool:
		if gun_icons == null:
			gun_icons = WGunIcons.new()
			add_child(gun_icons)
			gun_icons.made.connect(func(_k): queue_redraw())
		gun_icons.arms = arms
		var parts: Array = Game.mounts_of(g)
		var tex := gun_icons.texture(g, parts)
		icon_keys[g] = WGunIcons.key_of(g, parts)
		if tex == null:
			return false
		var wd := r.size.x - 4.0
		var sz := Vector2(wd, wd * float(tex.get_height()) / float(maxi(1, tex.get_width())))
		draw_texture_rect(tex, Rect2(r.get_center() + Vector2(0, 4) - sz * 0.5, sz), false)
		var t := Game.tier_of(g)
		for i in t:
			draw_circle(Vector2(r.end.x - 6 - i * 6, r.position.y + 7), 2.0, Color(0.86, 0.80, 0.66, 0.9))
		var best := 0
		var a: Dictionary = Game.arms_now()
		for m in parts:
			best = maxi(best, int(WArms.grade_of(a, g, str(m)).get("r", 0)))
		if best > 0:
			var gc: Color = WArms.GRADES[clampi(best, 0, 3)].color
			var p := Vector2(r.end.x - 6, r.position.y + 15)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3.5), p + Vector2(3.5, 0), p + Vector2(0, 3.5), p + Vector2(-3.5, 0)]), gc)
		return true

	func _draw() -> void:
		if Game.waste_bar() and is_instance_valid(arms):
			_draw_waste()
			return
		var gold := Color(0.86, 0.80, 0.66)
		for i in Game.RELICS.size():
			var id: String = Game.RELICS[i]
			var owned := Game.has_relic(id) or id == "milk"
			var r := Rect2(i * W + 3, 0, W - 6, W - 6)
			draw_rect(r, Color(0, 0, 0, 0.45 if owned else 0.2))
			var lit := i == slot and not empty_hands
			draw_rect(r, gold if lit else Color(1, 1, 1, 0.18), false, 2.0 if lit else 1.0)
			draw_string(font, r.position + Vector2(4, 14), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.5))
			var c := r.get_center() + Vector2(0, 3)
			var col := Color(0.93, 0.92, 0.88, 0.95 if owned else 0.15)
			if id == "milk" and milk <= 0:
				col.a = 0.2
			_icon(id, c, col)
			if id == "hands":
				var fr := Rect2(r.position.x + 4, r.end.y - 6, (r.size.x - 8) * faith, 3)
				draw_rect(fr, Color(1.0, 0.85, 0.45) if faith >= 1.0 else Color(0.7, 0.62, 0.45))
			if id == "milk":
				draw_string(font, r.end - Vector2(14, 4), str(milk), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
		if slot >= 0:
			var name: String = "Empty hands" if empty_hands else Game.RELIC_NAMES[Game.RELICS[slot]]
			draw_string(font, Vector2(0, W + 14), name, HORIZONTAL_ALIGNMENT_RIGHT, W * 6 - 4, 16, gold)

	func _icon(id: String, c: Vector2, col: Color) -> void:
		match id:
			"shotgun":
				draw_line(c + Vector2(-18, -2), c + Vector2(16, -8), col, 4)
				draw_line(c + Vector2(-18, -2), c + Vector2(-20, 8), col, 5)
				draw_line(c + Vector2(-4, -2), c + Vector2(6, -4), col, 6)
			"pistol":
				draw_line(c + Vector2(-12, -6), c + Vector2(14, -6), col, 6)
				draw_line(c + Vector2(-9, -6), c + Vector2(-12, 10), col, 6)
				draw_arc(c + Vector2(-2, 0), 4, 0, PI, 8, col, 1.5)
			"blade":
				draw_line(c + Vector2(-12, 13), c + Vector2(6, -10), col, 3)
				draw_colored_polygon(PackedVector2Array([c + Vector2(2, -14), c + Vector2(16, -8), c + Vector2(10, 2), c + Vector2(4, -6)]), col)
			"thrown":
				draw_circle(c + Vector2(0, 3), 9, col)
				draw_rect(Rect2(c + Vector2(-3, -12), Vector2(6, 6)), col)
				draw_arc(c + Vector2(6, -11), 4, 0, TAU, 10, col, 1.5)
			"kit":
				draw_rect(Rect2(c + Vector2(-12, -8), Vector2(24, 18)), col, false, 2)
				draw_rect(Rect2(c + Vector2(-2, -4), Vector2(4, 10)), col)
				draw_rect(Rect2(c + Vector2(-5, -1), Vector2(10, 4)), col)
			"hands":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14), c + Vector2(-7, 2), c + Vector2(-5, 12), c + Vector2(5, 12), c + Vector2(7, 2)]), col)
				draw_arc(c + Vector2(0, -18), 7, 0, TAU, 20, Color(1.0, 0.85, 0.45, col.a), 2)
			"lantern":
				draw_rect(Rect2(c + Vector2(-7, -8), Vector2(14, 18)), col, false, 2)
				draw_circle(c + Vector2(0, 1), 3.5, Color(1.0, 0.75, 0.35, col.a))
				draw_arc(c + Vector2(0, -12), 4, PI, TAU, 10, col, 2)
			"claw":
				draw_line(c + Vector2(0, 14), c + Vector2(0, -4), col, 3)
				for a in [-0.9, 0.0, 0.9]:
					var d := Vector2(sin(a), -cos(a))
					draw_line(c + Vector2(0, -4), c + Vector2(0, -4) + d * 10, col, 2.5)
			"censer":
				draw_line(c + Vector2(0, -16), c + Vector2(0, 2), col, 1.5)
				draw_circle(c + Vector2(0, 7), 7, col)
				draw_arc(c + Vector2(6, -6), 5, -PI / 2, PI / 2, 8, Color(col, col.a * 0.5), 2)
			"milk":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -2), c + Vector2(12, -2), c + Vector2(7, 9), c + Vector2(-7, 9)]), Color(0.6, 0.42, 0.3, col.a))
				draw_line(c + Vector2(-11, -2), c + Vector2(11, -2), col, 3)


# ---------------------------------------------------------------- options

func _build_options() -> void:
	options_panel = ColorRect.new()
	options_panel.color = Color(0.01, 0.01, 0.012, 0.94)
	options_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_panel.visible = false
	root.add_child(options_panel)
	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.offset_left = 0
	outer.offset_right = 0
	outer.offset_top = 50
	outer.offset_bottom = -40
	outer.add_theme_constant_override("separation", 12)
	options_panel.add_child(outer)
	var t := _label("Settings", 46, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_font_override("font", title_font)
	outer.add_child(t)
	_opt_tabs = HBoxContainer.new()
	_opt_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_opt_tabs.add_theme_constant_override("separation", 6)
	outer.add_child(_opt_tabs)
	outer.add_child(_label("LB and RB (or Q and E) change the page", 14, Color(DIM, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	var sc := ScrollContainer.new()
	_opt_scroll = sc
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(center)
	_options_list = VBoxContainer.new()
	_options_list.custom_minimum_size.x = 760
	_options_list.add_theme_constant_override("separation", 8)
	center.add_child(_options_list)
	var back := button("Back  [Esc]", func(): hide_options(), 24)
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	outer.add_child(back)


## The settings, a page at a time, so each is short enough to read at a glance.
const OPT_PAGES := ["Display", "Controls", "Sound", "Accessibility", "Game", "Playing together"]
var _opt_page := 0
var _opt_tabs: HBoxContainer
var _opt_scroll: ScrollContainer


func show_options(page := -1) -> void:
	if page >= 0:
		_opt_page = clampi(page, 0, OPT_PAGES.size() - 1)
	for c in _options_list.get_children():
		c.queue_free()
	for c in _opt_tabs.get_children():
		c.queue_free()
	for i in OPT_PAGES.size():
		var idx := i
		var tb := button(OPT_PAGES[i], func(): show_options(idx), 21)
		tb.focus_mode = Control.FOCUS_NONE   # pages change with LB and RB; the stick stays in the list
		if i == _opt_page:
			tb.add_theme_color_override("font_color", GOLD)
			tb.add_theme_stylebox_override("normal", tb.get_theme_stylebox("hover"))
		_opt_tabs.add_child(tb)
	match OPT_PAGES[_opt_page]:
		"Display": _page_display()
		"Controls": _page_controls()
		"Sound": _page_sound()
		"Accessibility": _page_access()
		"Game": _page_game()
		"Playing together": _page_together()
	_opt_scroll.scroll_vertical = 0
	if pause_panel.visible:
		_from_pause = true
	options_panel.visible = true
	pause_panel.visible = false
	root.move_child(options_panel, root.get_child_count() - 1)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_focus_first.call_deferred(_options_list)


## With a controller, the first thing on a new screen is chosen at once
func _focus_first(n: Node) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f and not f.is_visible_in_tree():
		f.release_focus()
	if Game.using_pad and is_instance_valid(n):
		var b := _first_focusable(n)
		if b:
			b.grab_focus()


func _first_focusable(n: Node) -> Control:
	if (n is CanvasItem and not n.visible) or n.is_queued_for_deletion():
		return null
	if n is Control and n.focus_mode == Control.FOCUS_ALL and not (n is BaseButton and n.disabled):
		return n
	for c in n.get_children():
		var f := _first_focusable(c)
		if f:
			return f
	return null


func _note_line(text: String) -> void:
	var l := _label(text, 15, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_options_list.add_child(l)


func _page_display() -> void:
	_section("Screen")
	_choice("Display mode", Game.DISPLAY_MODES, Game.display_mode, func(i): _display_change(func(): Game.display_mode = i))
	var res_names := []
	for r in Game.RESOLUTIONS:
		res_names.append("%d x %d" % [r.x, r.y])
	_choice("Resolution", res_names, Game.resolution, func(i): _display_change(func(): Game.resolution = i))
	_note_line("In fullscreen, the resolution sets how sharply the world is drawn; the screen is always filled. F11 or Alt+Enter switches fullscreen at any time.")
	_toggle("Vertical sync", Game.vsync, func(on): Game.vsync = on; _apply_display())
	var caps := []
	for f in Game.FPS_CAPS:
		caps.append("Unlimited" if f == 0 else "%d" % f)
	_choice("Frame rate limit", caps, Game.fps_cap, func(i): Game.fps_cap = i; _apply_display())
	_section("Picture")
	_choice("Graphics quality", ["Low (for slower machines)", "Standard", "High (occlusion, bounce light, bloom)"], Game.quality, func(i):
		Game.quality = i
		Game.save()
		_requality())
	_toggle("New town buildings", Game.town_art, func(on): Game.town_art = on; Game.save())
	_note_line("Towns built from their own kits, a preview: Cinderwick, Saint Hesk's, the Lantern Well, the Quiet Kiln, Mourner's Rest, Gallowmere, Ember Hollow, Last Light, Hearthholm, Rimefold, Shadewell, Saltreach, Lens Camp, Hornring, the Hanging Town and Stillwater. Takes effect the next time a world is loaded.")
	_toggle("Road bands who hail you (early)", Game.road_bands, func(on): Game.road_bands = on; Game.save())
	_choice("Anti-aliasing", Game.AA_MODES, Game.aa, func(i): Game.aa = i; _apply_display())
	_choice("Render scale", ["100%", "85%", "70%", "50%"], Game.render_scale, func(i): Game.render_scale = i; _apply_display())
	_note_line("Below 100% the world is drawn smaller and sharpened back up: faster, a little softer.")
	_slider("Brightness", 0.7, 1.4, 0.05, Game.brightness, func(x): Game.brightness = x; _save_soon(); _requality(), "%d%%", 100.0)
	_slider("Colour", 0.5, 1.5, 0.05, Game.colour, func(x): Game.colour = x; _save_soon(); _requality(), "%d%%", 100.0)
	_slider("Field of view", 60.0, 100.0, 1.0, Game.fov, _set_fov, "%d")


func _requality() -> void:
	if Game.main.level and Game.main.level.has_method("apply_quality"):
		Game.main.level.apply_quality()


func _page_controls() -> void:
	_section("Mouse")
	_slider("Mouse sensitivity", 0.0005, 0.006, 0.0001, Game.sensitivity, func(x): Game.sensitivity = x; _save_soon(), "", 1.0,
		func(x): return "%d" % roundi(1.0 + (x - 0.0005) / 0.0055 * 19.0))   # shown 1 to 20 (Stefan, 26 December), kept as before
	_slider("Aiming and scope sensitivity", 0.2, 2.0, 0.05, Game.aim_sens, func(x): Game.aim_sens = x; _save_soon(), "%d%%", 100.0)
	_toggle("Invert mouse up and down", Game.invert_y, func(on): Game.invert_y = on; Game.save())
	_section("Controller")
	_slider("Look speed", 1.0, 6.0, 0.1, Game.pad_look, func(x): Game.pad_look = x; _save_soon(), "%.1f")
	_toggle("Invert stick up and down", Game.pad_invert, func(on): Game.pad_invert = on; Game.save())
	_section("Keys")
	_note_line("Choose a key to change it, then press the new key or mouse button. Esc leaves it as it was.")
	for c in Game.CONTROLS:
		var action: String = c[0]
		var h := _row(c[1])
		var ks: Array = Game.keys_of(action)
		for slot in 2:
			var b := Button.new()
			b.text = Game.key_name(int(ks[slot])) if slot < ks.size() else "—"
			b.custom_minimum_size.x = 170
			b.add_theme_font_size_override("font_size", 18)
			b.pressed.connect(func():
				_rebinding = [action, slot]
				b.text = "Press a key...")
			h.add_child(b)
	_note_line("While building: the wheel chooses a piece.")
	_section("Controller buttons")
	_note_line("Choose one, then press the new button or trigger. Esc leaves it as it was. The sticks always walk and look, and Back holds the quick wheel.")
	for c in Game.CONTROLS:
		var action: String = c[0]
		if action.begins_with("move_"):
			continue
		var h := _row(c[1])
		var ps: Array = Game.pad_of(action)
		var b := Button.new()
		b.text = " or ".join(ps.map(func(p): return Game.pad_name(p))) if not ps.is_empty() else "—"
		b.custom_minimum_size.x = 200
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func():
			_rebinding_pad = action
			b.text = "Press a button...")
		h.add_child(b)
	var rb := button("Restore the default controls", func(): Game.reset_binds(); show_options(), 18)
	rb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_options_list.add_child(rb)


func _page_sound() -> void:
	_section("Volume")
	_slider("Everything", 0.0, 1.0, 0.01, Game.volume, func(x): Game.volume = x; Game.apply_volume(); _save_soon(), "%d%%", 100.0)
	for k in [["Guns", "Guns and blows"], ["Creatures", "Creatures"], ["World", "The world (wind, towns, footsteps)"], ["Voices", "People's voices"], ["Interface", "Menus and bells"], ["Music", "Music"]]:
		var bus: String = k[0]
		_slider(k[1], 0.0, 1.0, 0.01, float(Game.bus_vol[bus]), func(x): Game.bus_vol[bus] = x; Game.apply_volume(); _save_soon(), "%d%%", 100.0)
	_section("What you hear it through")
	_choice("Audio profile", AudioProfiles.LIST.map(func(p): return p.name), Game.audio_profile, func(i): Game.audio_profile = i; Game.apply_volume(); Game.save())
	for p in AudioProfiles.LIST:
		_note_line("%s: %s" % [str(p.name).replace(" (default)", ""), p.text])
	_section("Voice")
	_toggle("Brelm speaks over the fallen", Game.voice_lines, func(on): Game.voice_lines = on; Game.save())
	_toggle("People speak aloud (off: the old murmur)", Game.spoken_voices, func(on): Game.spoken_voices = on; Game.save())
	_section("Hearing")
	_choice("Loud guns and blasts", ["Ringing and dull hearing", "Dull hearing only, no tone", "Neither"], (0 if Game.ear_tone else 1) if Game.ear_ringing else 2,
		func(i): Game.ear_ringing = i < 2; Game.ear_tone = i != 1; Game.save())
	_choice("How your hearing tires", WEars.MODES.map(func(m): return m.name), Game.hearing, func(i): Game.hearing = i; Game.save())
	for m in WEars.MODES:
		_note_line("%s: %s" % [str(m.name).replace(" (default)", ""), m.text])
	_toggle("Code-made gunshots (playtest)", Game.sim_shots, func(on): Game.sim_shots = on; Game.apply_volume(); Game.set_room_ring(false); Game.save())


func _page_access() -> void:
	_section("Reading")
	_toggle("Subtitles for spoken lines", Game.subtitles, func(on): Game.subtitles = on; Game.save())
	_toggle("Words over people's heads, even when spoken aloud", Game.speech_text, func(on): Game.speech_text = on; Game.save())
	_choice("Menu and text size", ["90%", "100%", "110%", "120%"], Game.ui_scale, func(i): Game.ui_scale = i; _apply_display())
	_toggle("Colour-blind friendly map colours", Game.colorblind, func(on): Game.colorblind = on; Game.save())
	_section("Holding keys")
	for tg in [["run", "Sprint"], ["soft", "Crouch"], ["aim", "Aim and guard"]]:
		var act: String = tg[0]
		_choice(tg[1], ["Hold", "Press to switch"], 1 if Game.toggles[act] else 0, func(i): Game.toggles[act] = i == 1; Game.untoggle(act); Game.save())
	_section("Motion")
	_toggle("Head bob", Game.head_bob, func(on): Game.head_bob = on; Game.save())
	_toggle("Ammo counter (off: hold reload to feel the rounds left)", Game.ammo_counter, func(on): Game.ammo_counter = on; Game.save())
	_toggle("Guiding embers", Game.embers_on, func(on): Game.embers_on = on; Game.save())


func _page_game() -> void:
	_section("The Ashen Waste")
	_toggle("Show the first-steps guide", Game.guide, func(on): Game.guide = on; Game.save())
	_toggle("Take satchels by walking over them", Game.auto_loot, func(on): Game.auto_loot = on; Game.save())
	var every := [0, 1, 2, 5, 10]
	_choice("Autosave", ["Only at key moments", "Every minute", "Every 2 minutes", "Every 5 minutes", "Every 10 minutes"],
		maxi(every.find(Game.autosave_min), 0), func(i): Game.autosave_min = every[i]; Game.save())
	_toggle("Simple wounds: all of them bleeds, closed by a bandage", Game.simple_wounds, func(on): Game.simple_wounds = on; Game.save())
	_section("The Trials")
	if Net.online and not Net.is_host():
		_note_line("Playing together, the host's difficulty holds for everyone.")
	else:
		_choice("Difficulty", Game.DIFFICULTIES, Game.difficulty, func(i): Game.difficulty = i; Game.save())
	_section("Look")
	_choice("Enemy look", ["Flesh: cat heads", "Masks: their emojis"], Game.forms_style, func(i): Game.forms_style = i; Game.save())
	_toggle("Blood", Game.blood, func(on): Game.blood = on; Game.save())
	if Game.revealed.has("hundred"):
		_choice("Gun finish", ["Iron", "Gilded"], 1 if Game.gilded else 0, _set_finish)
	else:
		_note_line("Kill one hundred enemies to earn the gilded gun finish.")
	_section("Error reports")
	_choice("Send error reports", ["Ask me", "Always send", "Never send"], Game.reports, func(i): Game.reports = i; Game.save())
	_note_line("After an error or a sudden close, a short report helps fix it. It holds only the error and the game version.")
	_section("Game files")
	var note := _label("Reads the game's files and fetches again any that are damaged.", 15, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var cb := button("Check game files", func(): pass, 18)
	cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	cb.pressed.connect(func():
		cb.disabled = true
		note.text = "Checking the game's files..."
		Updater.check_files())
	var shown := func(ok: bool, message: String):
		if is_instance_valid(note):
			note.text = message
		if is_instance_valid(cb):
			cb.disabled = not ok and Updater.busy
	var fetched := func(_ok: bool, message: String):
		if is_instance_valid(note) and is_instance_valid(cb) and cb.disabled:
			note.text = message
			cb.disabled = false
	Updater.files_checked.connect(shown)
	Updater.finished.connect(fetched)
	cb.tree_exiting.connect(func():
		Updater.files_checked.disconnect(shown)
		Updater.finished.disconnect(fetched))
	_options_list.add_child(cb)
	_options_list.add_child(note)


func _page_together() -> void:
	_section("You")
	_line("Your name when playing together", Game.player_name, "Pilgrim", func(t): Game.player_name = t.strip_edges().left(20); _save_soon())
	_section("Advanced")
	_line("Internet list address", Game.lobby_url, Net.DEFAULT_LOBBY if Net.DEFAULT_LOBBY != "" else "https://... (optional)", func(t): Game.lobby_url = t.strip_edges(); _save_soon())
	_note_line("Leave this empty to use the game's own list.")


## After the screen mode or size changes: keep it, or it goes back by itself
func _display_change(change: Callable) -> void:
	var before := [Game.display_mode, Game.resolution]
	change.call()
	_apply_display()
	if before == [Game.display_mode, Game.resolution]:
		return
	var left := [15]
	var kept := [false]
	ask("Keep this display?\nIt goes back in 15 seconds.", "Keep", func(): kept[0] = true, "Go back")
	var dlg: Node = get_tree().get_nodes_in_group("hud_dialog")[-1]
	var q: Label = dlg.find_children("*", "Label", true, false)[0]
	# Anything but Keep (Go back, Escape, B, or the time running out) puts the old display back
	dlg.tree_exiting.connect(func():
		if not kept[0]:
			Game.display_mode = before[0]
			Game.resolution = before[1]
			_apply_display()
			show_options.call_deferred())
	var tick := Timer.new()
	tick.wait_time = 1.0
	tick.process_mode = Node.PROCESS_MODE_ALWAYS
	dlg.add_child(tick)
	tick.timeout.connect(func():
		left[0] -= 1
		q.text = "Keep this display?\nIt goes back in %d seconds." % left[0]
		if left[0] <= 0:
			dlg.queue_free())
	tick.start()


func _set_fov(x: float) -> void:
	Game.fov = x
	_save_soon()
	if Game.main.level and Game.main.level.get("player"):
		Game.main.level.player.cam.fov = x


func hide_options() -> void:
	options_panel.visible = false
	if _save_due:
		_save_due = false
		Game.save()   # what a slider or a name field left waiting is written now
	_rebinding = []
	_rebinding_pad = ""
	if Game.main.in_game() and (get_tree().paused or _from_pause):
		pause_panel.visible = true
	_from_pause = false


## A slider dragged or a name typed: the settings are written once it rests, not at every step of the drag or every
## letter (each write is a file written, read back and renamed twice). Closing the settings writes at once.
var _save_due := false
var _save_waiting := false

func _save_soon() -> void:
	_save_due = true
	if _save_waiting:
		return
	_save_waiting = true
	await get_tree().create_timer(0.5, true, false, true).timeout
	_save_waiting = false
	if _save_due:
		_save_due = false
		Game.save()


func _apply_display() -> void:
	Game.apply_display()
	Game.save()


func _section(text: String) -> void:
	var l := _label(text, 26, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	l.add_theme_font_override("font", title_font)
	_options_list.add_child(l)


func _row(text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	var l := _label(text, 20, PALE, HORIZONTAL_ALIGNMENT_LEFT)
	l.custom_minimum_size.x = 340
	h.add_child(l)
	_options_list.add_child(h)
	return h


func _choice(text: String, items: Array, sel: int, cb: Callable) -> void:
	var o := OptionButton.new()
	for it in items:
		o.add_item(it)
	o.selected = sel
	o.custom_minimum_size.x = 360
	o.add_theme_font_size_override("font_size", 20)
	o.item_selected.connect(cb)
	_row(text).add_child(o)


func _line(text: String, value: String, hint: String, cb: Callable) -> void:
	var e := LineEdit.new()
	e.text = value
	e.placeholder_text = hint
	e.custom_minimum_size.x = 360
	e.add_theme_font_size_override("font_size", 20)
	e.text_changed.connect(cb)
	_row(text).add_child(e)


func _toggle(text: String, on: bool, cb: Callable) -> void:
	var c := CheckButton.new()
	c.button_pressed = on
	c.toggled.connect(cb)
	_row(text).add_child(c)


func _slider(text: String, lo: float, hi: float, step: float, value: float, cb: Callable, fmt := "", mul := 1.0, shown_as := Callable()) -> void:
	var h := _row(text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	# One press of the d-pad or an arrow key moves a twentieth of the way, not one fine step
	s.gui_input.connect(func(e: InputEvent):
		var d := 0
		if e.is_action_pressed("ui_left", true):
			d = -1
		elif e.is_action_pressed("ui_right", true):
			d = 1
		if d != 0:
			s.value = clampf(s.value + d * (hi - lo) / 20.0, lo, hi)
			s.accept_event())
	s.value = value
	s.custom_minimum_size.x = 300
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var v := _label("", 18, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	h.add_child(v)
	var show := func(x):
		v.text = str(shown_as.call(x)) if shown_as.is_valid() else (fmt % (x * mul) if fmt != "" else "")
	show.call(value)
	s.value_changed.connect(func(x):
		show.call(x)
		cb.call(x))


func _text_row(title: String, text: String, known: bool) -> Control:
	var v := VBoxContainer.new()
	var t := _label(title, 22, PALE if known else DIM, HORIZONTAL_ALIGNMENT_LEFT)
	t.add_theme_font_override("font", title_font)
	v.add_child(t)
	var b := _label(text, 17, Color(0.8, 0.78, 0.72) if known else Color(0.45, 0.44, 0.42), HORIZONTAL_ALIGNMENT_LEFT)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(b)
	return v


# ---------------------------------------------------------------- litany and revelations

const LITANY := ["", "", "Twofold", "Threefold", "Fourfold", "Fivefold", "Sixfold", "Sevenfold", "Eightfold", "Ninefold"]


func set_streak(n: int) -> void:
	if n < 2:
		if streak_label.text != "":
			var tw := create_tween()
			tw.tween_property(streak_label, "modulate:a", 0.0, 0.6)
			tw.tween_callback(func(): streak_label.text = "")
		return
	var word: String = LITANY[n] if n < LITANY.size() else "Unbroken"
	streak_label.text = "Litany  %d\n%s" % [n, word]
	streak_label.modulate = Color(1.0, 1.0, 1.0, 1.0) if n < 5 else Color(1.25, 1.1, 0.8, 1.0)
	streak_label.scale = Vector2.ONE * (1.35 + minf(n, 20) * 0.01)
	create_tween().tween_property(streak_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_deed() -> void:
	_deed_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.035, 0.03, 0.92)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_content_margin_all(16)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.shadow_color = Color(1.0, 0.8, 0.4, 0.25)
	sb.shadow_size = 18
	_deed_box.add_theme_stylebox_override("panel", sb)
	_deed_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_deed_box.position = Vector2(-300, 70)
	_deed_box.custom_minimum_size = Vector2(600, 0)
	_deed_box.modulate.a = 0.0
	_deed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_deed_box)
	var v := VBoxContainer.new()
	# Clicks pass through: once a revelation has been shown this box stays on top of the screens
	# (faded out), and over the pack's tabs it had taken every click meant for them
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deed_box.add_child(v)
	v.add_child(_label("A Revelation", 15, DIM, HORIZONTAL_ALIGNMENT_CENTER))
	_deed_title = _label("", 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_deed_title.add_theme_font_override("font", title_font)
	v.add_child(_deed_title)
	_deed_text = _label("", 17, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	_deed_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_deed_text)


func revelation(title: String, text: String) -> void:
	_deed_queue.append([title, text])
	if _deed_busy:
		return
	_deed_busy = true
	while not _deed_queue.is_empty():
		var d: Array = _deed_queue.pop_front()
		_deed_title.text = d[0]
		_deed_text.text = d[1]
		root.move_child(_deed_box, root.get_child_count() - 1)
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/relic.wav")
		p.volume_db = -4
		p.bus = "Interface"   # on the Menus and bells slider, not straight to the master
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
		_deed_box.scale = Vector2(0.9, 0.9)
		_deed_box.pivot_offset = Vector2(300, 40)
		var tw := create_tween().set_parallel()
		tw.tween_property(_deed_box, "modulate:a", 1.0, 0.4)
		tw.tween_property(_deed_box, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(4.0, true, false, true).timeout
		var tw2 := create_tween()
		tw2.tween_property(_deed_box, "modulate:a", 0.0, 0.6)
		await tw2.finished
	_deed_busy = false


# ---------------------------------------------------------------- results

var _results_rows: VBoxContainer
var _results_title: Label
var _results_grade: Label


func _build_results() -> void:
	results_panel = ColorRect.new()
	results_panel.color = Color(0.0, 0.0, 0.0, 0.86)
	results_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	results_panel.visible = false
	root.add_child(results_panel)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	results_panel.add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 640
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	_results_title = _label("", 44, PALE, HORIZONTAL_ALIGNMENT_CENTER)
	_results_title.add_theme_font_override("font", title_font)
	v.add_child(_results_title)
	v.add_child(_label("Speeb sees. Speeb is.", 18, DIM, HORIZONTAL_ALIGNMENT_CENTER))
	_results_rows = VBoxContainer.new()
	_results_rows.add_theme_constant_override("separation", 6)
	v.add_child(_results_rows)
	_results_grade = _label("", 52, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_results_grade.add_theme_font_override("font", title_font)
	v.add_child(_results_grade)
	v.add_child(_label("[%s]  Continue" % Game.key_text("interact"), 20, DIM, HORIZONTAL_ALIGNMENT_CENTER))


## Shows the account of a trial, row by row, then the grade; returns when the player continues.
func show_results(title: String, rows: Array, grade: String) -> void:
	for ch in _results_rows.get_children():
		ch.queue_free()
	_results_title.text = title
	_results_grade.text = ""
	results_panel.modulate.a = 0.0
	results_panel.visible = true
	root.move_child(results_panel, fade.get_index())
	create_tween().tween_property(results_panel, "modulate:a", 1.0, 0.8)
	await get_tree().create_timer(0.8, false).timeout
	for r in rows:
		var h := HBoxContainer.new()
		var a := _label(r[0], 22, DIM, HORIZONTAL_ALIGNMENT_LEFT)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(_label(r[1], 22, PALE, HORIZONTAL_ALIGNMENT_RIGHT))
		h.modulate.a = 0.0
		_results_rows.add_child(h)
		create_tween().tween_property(h, "modulate:a", 1.0, 0.3)
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/shell.wav")
		p.volume_db = -12
		p.bus = "Interface"
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
		await get_tree().create_timer(0.35, false).timeout
	await get_tree().create_timer(0.4, false).timeout
	_results_grade.text = "Weighed: %s" % grade
	_results_grade.scale = Vector2(1.3, 1.3)
	_results_grade.pivot_offset = _results_grade.size * 0.5
	create_tween().tween_property(_results_grade, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var bell := AudioStreamPlayer.new()
	bell.stream = load("res://assets/audio/bell.ogg")
	bell.volume_db = -6
	bell.bus = "Interface"
	add_child(bell)
	bell.play()
	var waited := 0.0
	while waited < 20.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if waited > 1.0 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("fire")):
			break
	var tw := create_tween()
	tw.tween_property(results_panel, "modulate:a", 0.0, 0.6)
	await tw.finished
	results_panel.visible = false
	bell.queue_free()


## The name and the waning life of a great one, across the top of the sight while it is near.
func _build_boss_bar() -> void:
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.position = Vector2(-360, 92)
	_boss_box.size = Vector2(720, 40)
	_boss_box.add_theme_constant_override("separation", 4)
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_boss_box)
	_boss_name = _label("", 24, Color(0.92, 0.82, 0.74), HORIZONTAL_ALIGNMENT_CENTER)
	_boss_name.add_theme_font_override("font", title_font)
	_boss_box.add_child(_boss_name)
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.custom_minimum_size = Vector2(720, 8)
	_boss_bar.max_value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.1)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.62, 0.1, 0.07, 0.95)
	_boss_bar.add_theme_stylebox_override("background", bg)
	_boss_bar.add_theme_stylebox_override("fill", fg)
	_boss_box.add_child(_boss_bar)


func boss_bar(title: String, frac: float) -> void:
	if title == "":
		if _boss_box.visible:
			_boss_box.visible = false
			_place_right()
		return
	if not _boss_box.visible:
		_boss_box.visible = true
		_place_right()
	_boss_name.text = title
	_boss_bar.value = clampf(frac, 0.0, 1.0)
