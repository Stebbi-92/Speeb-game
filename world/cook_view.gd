class_name WCookView
extends VBoxContainer
## The cooking screen (0.51): one dish on the fire, cooked by hand (WKitchen.Run). Hold [W] to feed the
## fire and [S] to ease it, [E] to put it on, stir it or turn it, and [Space] to take it off; then season it.
## The picture shows what is cooking as it colours; the gauges beside it show the heat in its band and
## how far the inside and the outsides have come.

const MADDER := Color(0.78, 0.28, 0.22)
const TURQ := Color(0.30, 0.72, 0.68)
const GOLD := Color(0.86, 0.80, 0.66)
const PALE := Color(0.93, 0.92, 0.88)
const DIM := Color(0.62, 0.60, 0.56)

var ui              ## the WUI that opened it
var run: WKitchen.Run
var on_put: Callable     ## asked when the dish goes on: pays for it; false if it cannot be paid
var on_done: Callable    ## told once it is judged
var on_again: Callable
var on_back: Callable

var _stage: Control
var _hint: Label
var _row: HBoxContainer
var _act_b: Button
var _off_b: Button
var _up_b: Button
var _down_b: Button
var _held_up := false
var _held_down := false
var _act_now := false
var _drawn_phase := ""
var _t := 0.0
var _reported := false


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(1060, 400)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_stage)
	add_child(_stage)
	_hint = ui._label("", UiKit.BODY, PALE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 12)
	add_child(_row)
	_buttons()


## The buttons for where the cooking is: the fire, the act, taking it off; then seasoning; then again or back.
func _buttons() -> void:
	_drawn_phase = run.phase
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_act_b = null
	_off_b = null
	_up_b = null
	_down_b = null
	match run.phase:
		"warm", "cook":
			_up_b = _hold_button("Feed the fire   [W]", true)
			_down_b = _hold_button("Ease it   [S]", false)
			var act: String = WKitchen.WAYS[run.way].put if run.phase == "warm" else str(WKitchen.WAYS[run.way].act)
			if act != "":
				_act_b = ui._secondary(act + "   [E]", func(): _act_now = true)
				_row.add_child(_act_b)
			if run.phase == "cook":
				_off_b = ui._primary(("Take it out" if run.way == "bake" else "Take it off") + "   [Space]", func(): _take_off())
				_row.add_child(_off_b)
		"season":
			_off_b = ui._primary("Season it   [Space]", func(): _take_off())
			_row.add_child(_off_b)
		"done":
			if on_again.is_valid():
				var again: bool = on_again.call(true)
				_row.add_child(ui._primary("Cook another   [Enter]", func(): on_again.call(false), again))
			_row.add_child(ui._secondary("Back to the list", func(): on_back.call()))


func _hold_button(t: String, up: bool) -> Button:
	var b: Button = ui._secondary(t, func(): pass)
	b.button_down.connect(func():
		if up:
			_held_up = true
		else:
			_held_down = true)
	b.button_up.connect(func():
		if up:
			_held_up = false
		else:
			_held_down = false)
	_row.add_child(b)
	return b


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventKey or not e.pressed or e.echo:
		return
	match e.physical_keycode:
		KEY_E:
			if run.phase in ["warm", "cook"]:
				_act_now = true
				get_viewport().set_input_as_handled()
		KEY_SPACE:
			_take_off()
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			if run.phase == "done" and on_again.is_valid() and on_again.call(true):
				on_again.call(false)
				get_viewport().set_input_as_handled()


func _take_off() -> void:
	if run.phase in ["cook", "season"]:
		run.take_off()
		if run.phase == "season":
			ui.w.sfx("carve", -12, null, 1.3)


func _process(dt: float) -> void:
	if run == null:
		return
	_t += dt
	var up := _held_up or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var down := _held_down or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var act := _act_now
	_act_now = false
	if act and run.phase == "warm":
		# The dish goes on: its makings are paid now
		if not on_put.call():
			act = false
		else:
			ui.w.sfx("carve", -8)
	var turns := run.turns
	run.step(dt, up, down, act)
	if run.turns != turns:
		ui.w.sfx("cloth", -14, null, 1.2)
	if run.phase == "done" and not _reported:
		_reported = true
		on_done.call()
	if run.phase != _drawn_phase:
		_buttons()
	var h := run.hint()
	if _hint.text != h:
		_hint.text = h
	_stage.queue_redraw()


## Finished as it stands (the screen closed mid-cooking): taken off now, seasoned as luck has it.
func leave() -> void:
	if run.phase == "cook":
		run.take_off()
	if run.phase == "season":
		run.needle = 0.0
		run.take_off()
	if run.phase == "done" and not _reported:
		_reported = true
		on_done.call()


# ------------------------------------------------------------------ drawing

func _font() -> Font:
	return ThemeDB.fallback_font


func _text(at: Vector2, t: String, sz: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, wd := -1.0) -> void:
	_stage.draw_string(_font(), at + Vector2(1, 1), t, align, wd, sz, Color(0, 0, 0, 0.8))
	_stage.draw_string(_font(), at, t, align, wd, sz, c)


## How a thing cooking looks at doneness d: its raw colour, golden at 1, then dark, then black.
static func cooked_colour(raw: Color, done: Color, d: float) -> Color:
	if d < 1.0:
		return raw.lerp(done, clampf(d, 0.0, 1.0))
	if d < 1.45:
		return done.lerp(done.darkened(0.55), (d - 1.0) / 0.45)
	return done.darkened(0.55).lerp(Color(0.08, 0.07, 0.06), clampf((d - 1.45) / 0.35, 0.0, 1.0))


func _dish_colour() -> Color:
	return Items.info(run.dish).get("color", Color(0.6, 0.4, 0.25))


func _draw_stage() -> void:
	var sz := _stage.size
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.25)
	bg.set_corner_radius_all(8)
	_stage.draw_style_box(bg, Rect2(Vector2.ZERO, sz))
	var pic := Rect2(Vector2(20, 20), Vector2(sz.x * 0.5 - 30, sz.y - 40))
	_draw_fire(pic)
	match run.way:
		"simmer":
			_draw_pot(pic)
		"roast", "fry":
			_draw_slab(pic)
		"bake":
			_draw_oven(pic)
	var gx := sz.x * 0.5 + 10
	if run.phase == "season":
		_draw_season(Rect2(Vector2(gx, 40), Vector2(sz.x * 0.5 - 40, sz.y - 80)))
	elif run.phase == "done":
		_draw_result(Rect2(Vector2(gx, 30), Vector2(sz.x * 0.5 - 40, sz.y - 60)))
	else:
		_draw_gauges(Rect2(Vector2(gx, 24), Vector2(sz.x * 0.5 - 40, sz.y - 48)))


## Flames under the food, as high as the heat
func _draw_fire(r: Rect2) -> void:
	var base := Vector2(r.position.x + r.size.x * 0.5, r.end.y - 18)
	var hgt := 20.0 + run.heat * 120.0
	for i in 7:
		var x := base.x + (i - 3) * r.size.x * 0.08
		var f := 0.75 + 0.25 * sin(_t * (7.0 + i) + i * 1.7)
		var hh := hgt * f * (1.0 - absf(i - 3) * 0.12)
		var pts := PackedVector2Array([Vector2(x - 18, base.y), Vector2(x, base.y - hh), Vector2(x + 18, base.y)])
		_stage.draw_colored_polygon(pts, Color(1.0, 0.45 + 0.2 * run.heat, 0.12, 0.75))
		var inner := PackedVector2Array([Vector2(x - 8, base.y), Vector2(x, base.y - hh * 0.55), Vector2(x + 8, base.y)])
		_stage.draw_colored_polygon(inner, Color(1.0, 0.85, 0.4, 0.8))
	_stage.draw_rect(Rect2(Vector2(r.position.x + 30, base.y), Vector2(r.size.x - 60, 12)), Color(0.25, 0.12, 0.08))


func _draw_pot(r: Rect2) -> void:
	var c := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.42)
	var wd := r.size.x * 0.62
	var pot := PackedVector2Array([c + Vector2(-wd * 0.5, -40), c + Vector2(wd * 0.5, -40), c + Vector2(wd * 0.4, 110), c + Vector2(-wd * 0.4, 110)])
	_stage.draw_colored_polygon(pot, Color(0.2, 0.2, 0.22))
	# What is in it: pale water going to the dish's colour, dark at the rim where it catches
	var liquid := cooked_colour(Color(0.7, 0.68, 0.6), _dish_colour(), minf(run.core, 1.0)).lerp(Color(0.15, 0.1, 0.06), run.scorch * 0.8)
	_stage.draw_rect(Rect2(c + Vector2(-wd * 0.48, -44), Vector2(wd * 0.96, 16)), liquid)
	if run.stick > 0.4:
		_stage.draw_rect(Rect2(c + Vector2(-wd * 0.4, 96), Vector2(wd * 0.8, 14)), Color(0.12, 0.08, 0.05, run.stick))
	# Bubbles with the heat
	if run.phase == "cook":
		var n := int(run.heat * 10.0)
		for i in n:
			var x := c.x + sin(i * 2.3 + _t * 1.3) * wd * 0.4
			var y := c.y - 40 - fmod(_t * 30.0 + i * 13.0, 22.0)
			_stage.draw_circle(Vector2(x, y), 3.0 + (i % 3), Color(1, 1, 1, 0.25))
		_steam(c + Vector2(0, -50), run.heat, run.scorch > 0.05)


func _draw_slab(r: Rect2) -> void:
	var c := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5)
	var wd := r.size.x * 0.56
	var raw := Color(0.78, 0.4, 0.38) if run.dish in ["roast", "skewers"] else Color(0.95, 0.9, 0.75)
	var done := _dish_colour()
	# The grate or the pan
	if run.way == "fry":
		_stage.draw_rect(Rect2(c + Vector2(-wd * 0.6, 22), Vector2(wd * 1.2, 12)), Color(0.18, 0.18, 0.2))
		_stage.draw_line(c + Vector2(wd * 0.6, 28), c + Vector2(wd * 0.95, 8), Color(0.18, 0.18, 0.2), 8.0)
	else:
		for i in 9:
			var x := c.x - wd * 0.6 + i * wd * 0.15
			_stage.draw_line(Vector2(x, c.y + 30), Vector2(x, c.y + 36), Color(0.3, 0.3, 0.32), 4.0)
		_stage.draw_line(c + Vector2(-wd * 0.65, 30), c + Vector2(wd * 0.65, 30), Color(0.3, 0.3, 0.32), 5.0)
	# The slab: its top is the side up, its lower edge the side down, seen edge-on as it cooks
	var top := Rect2(c + Vector2(-wd * 0.5, -40), Vector2(wd, 44))
	var under := Rect2(c + Vector2(-wd * 0.5, 4), Vector2(wd, 18))
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(16)
	sb.bg_color = cooked_colour(raw, done, float(run.sides[1]))
	_stage.draw_style_box(sb, top)
	var sb2 := StyleBoxFlat.new()
	sb2.set_corner_radius_all(8)
	sb2.bg_color = cooked_colour(raw, done, float(run.sides[0]))
	_stage.draw_style_box(sb2, under)
	# Grill marks once a side has been down and turned up
	if run.way == "roast" and float(run.sides[1]) > 0.6:
		for i in 4:
			var x := top.position.x + wd * (0.2 + i * 0.2)
			_stage.draw_line(Vector2(x - 10, top.position.y + 8), Vector2(x + 10, top.end.y - 8), Color(0.15, 0.08, 0.05, minf(1.0, float(run.sides[1]) - 0.4)), 4.0)
	if run.phase == "cook":
		_steam(c + Vector2(0, -50), run.heat, maxf(float(run.sides[0]), float(run.sides[1])) > 1.3)


func _draw_oven(r: Rect2) -> void:
	var rad := minf(r.size.x * 0.34, r.size.y * 0.36)
	var c := Vector2(r.position.x + r.size.x * 0.5, r.end.y - 30 - rad * 0.7)
	var dome := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		dome.append(c + Vector2(cos(a), sin(a)) * rad)
	_stage.draw_colored_polygon(dome, Color(0.5, 0.46, 0.42))
	_stage.draw_rect(Rect2(c + Vector2(-rad, 0), Vector2(rad * 2, rad * 0.7)), Color(0.5, 0.46, 0.42))
	# The mouth, glowing with the heat inside
	var mouth := Rect2(c + Vector2(-rad * 0.55, -rad * 0.35), Vector2(rad * 1.1, rad * 0.95))
	_stage.draw_rect(mouth, Color(0.08, 0.05, 0.04).lerp(Color(0.55, 0.22, 0.08), run.heat))
	if run.phase != "warm":
		var loaf := Rect2(c + Vector2(-rad * 0.4, rad * 0.05), Vector2(rad * 0.8, rad * 0.4))
		var sb := StyleBoxFlat.new()
		sb.corner_radius_top_left = 30
		sb.corner_radius_top_right = 30
		sb.bg_color = cooked_colour(Color(0.92, 0.86, 0.7), _dish_colour(), float(run.sides[0]))
		_stage.draw_style_box(sb, loaf)
	# Where the heat stands, painted on the stone
	_text(r.position + Vector2(0, 14), "The oven holds its heat: change it early.", UiKit.SMALL, DIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func _steam(at: Vector2, heat: float, smoke: bool) -> void:
	for i in 3:
		var y := fmod(_t * 25.0 + i * 20.0, 60.0)
		var col := Color(0.15, 0.12, 0.1, 0.5) if smoke else Color(1, 1, 1, 0.18 * heat)
		_stage.draw_circle(at + Vector2(sin(_t + i) * 20.0 + (i - 1) * 30.0, -y), 10.0 + y * 0.2, col)


## The heat in its band, and how far each part has come
func _draw_gauges(r: Rect2) -> void:
	var b := run.band()
	# The heat: a bar along the top, the band marked, the fire's setting and the heat now
	_text(r.position + Vector2(0, 18), "Heat", UiKit.LABEL, GOLD)
	var bar := Rect2(r.position + Vector2(0, 30), Vector2(r.size.x, 26))
	_stage.draw_rect(bar, Color(1, 1, 1, 0.06))
	_stage.draw_rect(Rect2(bar.position + Vector2(bar.size.x * float(b[0]), 0), Vector2(bar.size.x * (float(b[1]) - float(b[0])), bar.size.y)), Color(TURQ, 0.35))
	var hx := bar.position.x + bar.size.x * run.heat
	var hot := run.heat > float(b[1]) + 0.01 or run.heat < float(b[0]) - 0.01
	_stage.draw_rect(Rect2(Vector2(bar.position.x, bar.position.y + 8), Vector2(hx - bar.position.x, 10)), MADDER if hot else Color(1.0, 0.6, 0.25))
	_stage.draw_line(Vector2(hx, bar.position.y - 4), Vector2(hx, bar.end.y + 4), PALE, 3.0)
	var ax := bar.position.x + bar.size.x * run.aim
	_stage.draw_colored_polygon(PackedVector2Array([Vector2(ax - 7, bar.end.y + 12), Vector2(ax + 7, bar.end.y + 12), Vector2(ax, bar.end.y + 3)]), GOLD)
	_text(Vector2(ax - 20, bar.end.y + 28), "The fire", UiKit.SMALL, DIM)
	var y := bar.end.y + 68
	match run.way:
		"simmer":
			y = _gauge(r, y, "Cooked through", run.core, [0.85, 1.3], 1.6)
			y = _gauge(r, y, "Catching on the bottom", run.stick, [0.0, 0.6], 1.0, true)
			y = _gauge(r, y, "Scorched", run.scorch, [0.0, 0.1], 1.0, true)
		"roast", "fry":
			y = _gauge(r, y, "Inside", run.core, [0.85, 1.3], 1.6)
			y = _gauge(r, y, "Side down", float(run.sides[0]), [0.75, 1.2], 1.8)
			y = _gauge(r, y, "Side up", float(run.sides[1]), [0.75, 1.2], 1.8)
		"bake":
			y = _gauge(r, y, "Inside", run.core, [0.85, 1.3], 1.6)
			y = _gauge(r, y, "Crust", float(run.sides[0]), [0.75, 1.2], 1.8)
	var best: int = WKitchen.cap(run.station, run.way)
	_text(Vector2(r.position.x, r.end.y - 4), "%s, %s. The best it can be here: %s." % [WKitchen.station_name(run.station), str(WKitchen.WAYS[run.way].name).to_lower(), WKitchen.GRADE_NAMES[best]], UiKit.SMALL, DIM)


## One bar: how far a part has come against its right zone (or, for a bad thing, how much of it there is)
func _gauge(r: Rect2, y: float, label: String, v: float, zone: Array, most: float, bad := false) -> float:
	_text(Vector2(r.position.x, y), label, UiKit.LABEL, PALE)
	var bar := Rect2(Vector2(r.position.x, y + 10), Vector2(r.size.x, 16))
	_stage.draw_rect(bar, Color(1, 1, 1, 0.06))
	if not bad:
		_stage.draw_rect(Rect2(bar.position + Vector2(bar.size.x * float(zone[0]) / most, 0), Vector2(bar.size.x * (float(zone[1]) - float(zone[0])) / most, bar.size.y)), Color(TURQ, 0.3))
	var f := clampf(v / most, 0.0, 1.0)
	var col := GOLD
	if bad:
		col = MADDER if v > float(zone[1]) else Color(DIM, 0.8)
	elif v > float(zone[1]):
		col = MADDER
	elif v >= float(zone[0]):
		col = TURQ
	_stage.draw_rect(Rect2(bar.position + Vector2(0, 3), Vector2(bar.size.x * f, bar.size.y - 6)), col)
	return y + 50


func _draw_season(r: Rect2) -> void:
	_text(r.position + Vector2(0, 20), "Season it", UiKit.HEAD, GOLD)
	_text(r.position + Vector2(0, 50), "Salt and bloom, a pinch at a time. Stop the hand in the mark.", UiKit.LABEL, DIM)
	var bar := Rect2(r.position + Vector2(0, 110), Vector2(r.size.x, 34))
	_stage.draw_rect(bar, Color(1, 1, 1, 0.06))
	_stage.draw_rect(Rect2(bar.position + Vector2(bar.size.x * float(run.window[0]), 0), Vector2(bar.size.x * (float(run.window[1]) - float(run.window[0])), bar.size.y)), Color(TURQ, 0.45))
	var x := bar.position.x + bar.size.x * run.needle
	_stage.draw_line(Vector2(x, bar.position.y - 8), Vector2(x, bar.end.y + 8), PALE, 4.0)
	_text(Vector2(bar.position.x, bar.end.y + 30), "Too little", UiKit.SMALL, DIM)
	_text(Vector2(bar.position.x, bar.end.y + 30), "Too much", UiKit.SMALL, DIM, HORIZONTAL_ALIGNMENT_RIGHT, bar.size.x)


func _draw_result(r: Rect2) -> void:
	var g := run.grade
	var col: Color = WKitchen.GRADE_COLORS[g] if g != WKitchen.PLAIN else PALE
	var id := WKitchen.qid(run.dish, g)
	var info: Dictionary = Items.info(id)
	_text(r.position + Vector2(0, 30), str(info.name), UiKit.HEAD, col)
	var y := r.position.y + 70
	for line in _verdict():
		_text(Vector2(r.position.x, y), line, UiKit.LABEL, PALE)
		y += 28
	y += 10
	var bits := []
	if float(info.get("heal", 0.0)) > 0.0:
		bits.append("heals %d" % int(info.heal))
	var ml: Dictionary = info.get("meal", {})
	if not ml.is_empty():
		bits.append("%s for %d minutes" % [Wasteland.meal_text(ml), int(ml.get("mins", 15))])
	if not bits.is_empty():
		_text(Vector2(r.position.x, y), "Each: " + ", ".join(bits) + ".", UiKit.LABEL, GOLD, HORIZONTAL_ALIGNMENT_LEFT, r.size.x)
	if g < WKitchen.FINE and WKitchen.cap(run.station, run.way) < WKitchen.FINE and run.score >= 0.86:
		_text(Vector2(r.position.x, y + 34), "Cooked as well as it can be here. %s would do it better." % _better_place(), UiKit.SMALL, DIM, HORIZONTAL_ALIGNMENT_LEFT, r.size.x)


## A word or two on what went right and wrong, from the run itself
func _verdict() -> Array:
	var out := []
	match run.way:
		"simmer":
			if run.scorch >= 0.3:
				out.append("It caught on the bottom: it tastes of the pot.")
			if run.core < 0.85:
				out.append("Taken off before it was cooked through.")
			elif run.core > 1.3:
				out.append("Cooked down too long.")
			if run.in_band / maxf(1.0, run.t) > 0.8:
				out.append("A steady simmer.")
		"roast", "fry", "bake":
			if run.core < 0.85:
				out.append("Still raw inside.")
			elif run.core > 1.3:
				out.append("Dried out inside.")
			var names := ["The crust"] if run.way == "bake" else ["One side", "The other side"]
			var n := 1 if run.way == "bake" else 2
			for i in n:
				var s := float(run.sides[i])
				if s >= 1.75:
					out.append("%s is black." % names[i])
				elif s > 1.25:
					out.append("%s is dark." % names[i])
				elif s < 0.7:
					out.append("%s is pale." % names[i])
	if run.seasons:
		out.append("Seasoned just right." if run.season_score >= 0.99 else ("Seasoned near enough." if run.season_score > 0.6 else "Badly seasoned."))
	if out.is_empty():
		out.append("Done just right.")
	return out


func _better_place() -> String:
	for k in WKitchen.KINDS:
		if WKitchen.cap(k, run.way) == WKitchen.FINE and k != "far_hearth":
			return "A %s" % WKitchen.station_name(k).to_lower()
	return "Another kitchen"
