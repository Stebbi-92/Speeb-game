class_name WUI
extends Control
## The survivor's screens: the pack and what can be made, chests and satchels, trade, talk, the journal, the map.
## [I] or [Tab] the pack, [M] the map, [J] the journal, [B] building. [Esc] closes whatever is open.

const GOLD := Color(0.86, 0.80, 0.66)
const PALE := Color(0.93, 0.92, 0.88)
const DIM := Color(0.62, 0.60, 0.56)
const BG := Color(0.05, 0.045, 0.04, 0.94)

var w
var map_dirty := true
var journal_dirty := true
var _panel: Control = null
var _frame: PanelContainer
var _body: VBoxContainer
var _clock: Label
var _build_title: Label
var _keys: HFlowContainer   ## the keys to the screens; wraps to two rows on a narrow screen
var _build_hint: RichTextLabel
var _up_tip: RichTextLabel   ## while building, aimed at a wall or floor: what building it up gives and costs
var _keys_sig := ""
var _sel := -1
var debug_bench := false
var _arms_scroll := 0
var _compass: Compass
var _cont_id := ""
var _tab := "pack"
var _desc: Label
var _map_tex: ImageTexture
var _map_task := -1           ## pixels of the map's picture drawn so far, row by row (-1: not begun)
const MAP_PX := 1024
const MAP_US := 1500          ## time a frame may spend drawing it
const MAP_US_OPEN := 12000    ## and while the map is open on it, still drawing (the last of it shows as it comes)
const MAP_SPAN := 32          ## pixels drawn between two looks at the clock
var _map_img: Image           ## the picture, whole or still being drawn (_map_task says how far)


## Draws the map's picture in the background, so the first look at the map does not stall the game.
func prepare_map() -> void:
	if _map_task >= 0 or _map_tex != null or w.terrain == null:
		return
	# Drawn a few pixels a frame on the main thread: no freeze when the map first opens, and no
	# worker left reading a world that has gone (a thread here crashed hosted games). By time, not count:
	# 16 rows a frame took 100-170 ms a frame for the first seconds after load on a slow CPU. (0.53) Not
	# whole rows either: one row is 1024 pixels, 7 to 11 ms, and at least a row a frame went on for the
	# first 13 to 18 s of every world (the towns bench's slowest stretch); a part of a row is 1.5 ms.
	_map_task = 0
	_map_img = Image.create(MAP_PX, MAP_PX, false, Image.FORMAT_RGB8)
	var img := _map_img
	var shown_at := 0
	while _map_task < MAP_PX * MAP_PX:
		if not is_instance_valid(w) or not is_inside_tree() or w.terrain == null or _map_img != img:
			return
		var t0 := Time.get_ticks_usec()
		var open := _map_tex != null and _panel_name == "map" and is_open()
		var budget := MAP_US_OPEN if open else MAP_US
		while _map_task < MAP_PX * MAP_PX and Time.get_ticks_usec() - t0 < budget:
			_map_task = _map_more(img, MAP_SPAN)
		if _map_tex != null and (open or _map_task >= MAP_PX * MAP_PX) and (Time.get_ticks_msec() - shown_at > 250 or _map_task >= MAP_PX * MAP_PX):
			shown_at = Time.get_ticks_msec()
			_map_tex.update(img)   # (opened before it was done: the picture as far as it has got)
		await get_tree().process_frame


## Whether the map's picture is wholly drawn.
func map_ready() -> bool:
	return _map_task >= MAP_PX * MAP_PX


## Draws up to n more pixels of the map's picture, along the row it is on; returns how far it has got.
func _map_more(img: Image, n: int) -> int:
	var j := _map_task / MAP_PX
	var i := _map_task % MAP_PX
	var i1 := mini(i + n, MAP_PX)
	w.terrain.map_rows(img, j, j + 1, i, i1)
	return j * MAP_PX + i1


var _fog_img: Image
var _fog_tex: ImageTexture
var _map_draw: MapDraw
var _talking := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock = _label("", 20, DIM)
	_pin(_clock, 1.0, 0.0, Rect2(-330, 58, 300, 30))
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_clock)
	_compass = Compass.new()
	_compass.w = w
	_pin(_compass, 0.5, 0.0, Rect2(-320, 14, 640, 72))   # the band, and two rows of names under it
	_compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_compass)
	_build_title = _label("", 24, GOLD)
	_pin(_build_title, 0.5, 1.0, Rect2(-500, -236, 1000, 34))
	_build_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_build_title)
	_build_hint = RichTextLabel.new()
	_build_hint.bbcode_enabled = true
	_build_hint.scroll_active = false
	_build_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hint.add_theme_font_size_override("normal_font_size", 17)
	_build_hint.add_theme_color_override("default_color", DIM)
	_pin(_build_hint, 0.5, 1.0, Rect2(-560, -202, 1120, 92))   # three lines, kept clear of the belt below
	add_child(_build_hint)
	_up_tip = RichTextLabel.new()
	_up_tip.bbcode_enabled = true
	_up_tip.scroll_active = false
	_up_tip.fit_content = true
	_up_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_up_tip.add_theme_font_size_override("normal_font_size", 17)
	_up_tip.add_theme_color_override("default_color", PALE)
	_up_tip.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_up_tip.add_theme_constant_override("shadow_offset_x", 1)
	_up_tip.add_theme_constant_override("shadow_offset_y", 1)
	_pin(_up_tip, 0.5, 0.5, Rect2(-300, 36, 600, 100))   # under the crosshair and the use prompt (_stack_middle)
	add_child(_up_tip)
	_keys = HFlowContainer.new()
	_keys.add_theme_constant_override("h_separation", 14)
	_keys.add_theme_constant_override("v_separation", 4)
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(_keys, 0.0, 1.0, Rect2(36, -98, 700, 26))
	add_child(_keys)
	# Behind an open screen the world dims, so the eye stays on the screen
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.0, 0.0, 0.5)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.visible = false
	add_child(_shade)
	_frame = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.065, 0.06, 1.0)   # (whole: a banner behind showed through at 0.97)
	sb.set_corner_radius_all(10)   # the edge is the kit's ornament, drawn over it (UiKit.ornament)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 28
	sb.set_content_margin_all(26)
	sb.content_margin_top = 20
	_frame.add_theme_stylebox_override("panel", sb)
	UiKit.ornament(_frame)   # the kit's painted edge (overhaul Phase 1)
	_frame.custom_minimum_size = Vector2(1120, 700)
	_pin(_frame, 0.5, 0.5, Rect2(-560, -350, 1120, 700))
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	_frame.visible = false
	add_child(_frame)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	_frame.add_child(_body)
	w.inv.changed.connect(_on_inv)
	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(GOLD, 0.75)
	_xp_bar.add_theme_stylebox_override("background", bg)
	_xp_bar.add_theme_stylebox_override("fill", fg)
	_pin(_xp_bar, 0.0, 1.0, Rect2(36, -108, 300, 4))
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_xp_bar)
	_xp_text = _label("", 15, Color(DIM, 0.8))
	_xp_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pin(_xp_text, 0.0, 1.0, Rect2(36, -132, 420, 22))
	add_child(_xp_text)
	_xp_pop = _label("", 17, GOLD)
	_pin(_xp_pop, 0.0, 1.0, Rect2(344, -117, 120, 22))
	_xp_pop.modulate.a = 0.0
	add_child(_xp_pop)
	skills_changed()
	for k in [["food", Color(0.85, 0.62, 0.3), 0], ["rest", Color(0.55, 0.65, 0.8), 1]]:
		var b := ProgressBar.new()
		b.show_percentage = false
		b.max_value = 100.0
		var bb := StyleBoxFlat.new()
		bb.bg_color = Color(0, 0, 0, 0.45)
		var bf := StyleBoxFlat.new()
		bf.bg_color = Color(k[1], 0.85)
		b.add_theme_stylebox_override("background", bb)
		b.add_theme_stylebox_override("fill", bf)
		_pin(b, 0.0, 1.0, Rect2(36 + k[2] * 134, -36, 126, 4))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		var l := _label("Food" if k[0] == "food" else "Rest", 13, Color(DIM, 0.85))
		_pin(l, 0.0, 1.0, Rect2(36 + k[2] * 134, -30, 126, 18))
		add_child(l)
		_needs[k[0]] = [b, l, bf, k[1]]
	# (0.52) Whether hearing protection is in: a pair of cups right of the Rest bar, bright when worn, dim and
	# struck through when not (the key toggles it, so it is easy to have taken off without knowing)
	_ears_mark = EarsMark.new()
	_pin(_ears_mark, 0.0, 1.0, Rect2(304, -46, 22, 22))
	_ears_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ears_mark)
	# The rows over the bars are stacked in stack_left(), each on its own row above the health bar
	_boons = _label("", 14, Color(0.92, 0.82, 0.55, 0.9))
	_boons.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pin(_boons, 0.0, 1.0, Rect2(36, -80, 420, 18))
	add_child(_boons)
	_hazard = _label("", 15, Color(0.95, 0.45, 0.35, 0.95))
	_hazard.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pin(_hazard, 0.0, 1.0, Rect2(36, -100, 420, 20))
	_hazard.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_hazard.add_theme_constant_override("shadow_offset_x", 1)
	_hazard.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_hazard)
	_wound = _label("", 16, Color(0.98, 0.5, 0.4))
	_wound.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pin(_wound, 0.0, 1.0, Rect2(36, -100, 420, 20))
	_wound.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_wound.add_theme_constant_override("shadow_offset_x", 1)
	_wound.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_wound)
	_saved = _label("", 16, DIM)
	_pin(_saved, 1.0, 1.0, Rect2(-330, -108, 300, 26))   # over the ammunition
	_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_saved.modulate.a = 0.0
	add_child(_saved)


var _saved: Label
var _needs := {}
var _ears_mark: EarsMark
var _boons: Label
var _boon_bits: Array = []


## The meals you have eaten and your rest, as a short line over the food and rest bars.
var _hazard: Label


## The land's hardship while it is on you, in red above the bars: what it does and what wards it.
func set_hazard(t: String) -> void:
	if _hazard == null:
		return
	_hazard.text = t
	_hazard.modulate.a = 0.65 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.003)) if t != "" else 1.0


## The worst open wound and the key that treats it, over the bars (WWounds.line). A deep bleed pulses.
var _wound: Label


func set_wound(t: String, deep: bool) -> void:
	if _wound == null:
		return
	_wound.text = t
	_wound.modulate.a = 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() * 0.004)) if deep else 1.0


## (0.52) What is in the Ears slot now ("" for bare ears), for the mark beside the bars.
func set_ears(id: String) -> void:
	if _ears_mark and _ears_mark.worn != id:
		_ears_mark.worn = id
		_ears_mark.queue_redraw()


## The ears mark: two cups on a band, in the colour of what is worn; bare ears, dim and struck through.
class EarsMark extends Control:
	var worn := "-"
	func _draw() -> void:
		var on := worn != "" and worn != "-"
		var c := Color(0.62, 0.86, 0.6, 0.95) if on else Color(0.6, 0.58, 0.55, 0.55)
		if worn in ["cotton_plugs", "earplugs"]:
			# plugs: two small rounds, no band
			draw_circle(Vector2(6, 13), 4.0, c)
			draw_circle(Vector2(16, 13), 4.0, c)
		else:
			draw_arc(Vector2(11, 12), 8.0, PI * 1.05, PI * 1.95, 12, c, 2.0)
			draw_rect(Rect2(1, 10, 5, 9), c)
			draw_rect(Rect2(16, 10, 5, 9), c)
			if worn == "electronic_earmuffs":
				draw_circle(Vector2(18.5, 9), 1.5, c)   # its listening piece
		if not on:
			draw_line(Vector2(2, 20), Vector2(20, 2), Color(0.9, 0.35, 0.3, 0.9), 2.0)


func set_boons(meals: Dictionary, rested: float, wounds: Array = []) -> void:
	if _boons == null:
		return
	var bits := wounds.duplicate()   # what a fall left (0.42) comes first
	for k in meals:
		var m: Array = meals[k]
		var thin: bool = float(m[0]) <= float(m[1]) * 0.3
		bits.append("%s %dm%s" % [Items.info(k).get("name", k), ceili(float(m[0]) / 60.0), " (thin)" if thin else ""])
	if rested > 0.0:
		bits.append("Rested %dm" % ceili(rested / 60.0))
	_boon_bits = bits
	_show_boons()


func _show_boons() -> void:
	var t := "   ".join(_boon_bits)
	if t != _boons.text:
		_boons.text = t
		stack_left()


func set_needs(f: float, r: float) -> void:
	for k in [["food", f], ["rest", r]]:
		var n: Array = _needs.get(k[0], [])
		if n.is_empty():
			continue
		n[0].value = k[1]
		var low: bool = k[1] < 20.0
		var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006) if low else 1.0
		n[2].bg_color = Color(Color(0.85, 0.3, 0.25) if low else n[3], 0.85 * pulse)
		n[1].text = ("Hungry" if k[0] == "food" else "Weary") if low else ("Food" if k[0] == "food" else "Rest")
var _saved_tw: Tween
var _xp_bar: ProgressBar
var _xp_text: Label
var _xp_pop: Label
var _xp_tw: Tween
var _xp_sum := 0


## The thin bar of experience at the lower left, and the level beside it.
func skills_changed() -> void:
	if _xp_bar == null:
		return
	var s: WSkills = w.skills
	var top_level: bool = s.level >= WSkills.MAX_LEVEL
	_xp_bar.max_value = WSkills.RENOWN_STEP if top_level else WSkills.need(s.level)
	_xp_bar.value = s.renown_xp if top_level else s.xp
	var extra := "    %d to spend  [%s]" % [s.points, Game.key_text("skills")] if s.points > 0 else ""
	if s.renown_picks > 0:
		extra += "    a renown reward to choose  [%s]" % Game.key_text("skills")
	_xp_text.text = ("Level %d" % s.level) + ("   Renown %d" % s.renown if top_level or s.renown > 0 else "") + ("   " + s.title() if s.title() != "" else "") + extra
	if _panel_name == "skills":
		_draw_skills()


func xp_gained(n: int) -> void:
	if _xp_pop == null or n <= 0:
		return
	if _xp_tw and _xp_tw.is_running():
		_xp_tw.kill()
		_xp_sum += n
	else:
		_xp_sum = n
	_xp_pop.text = "+%d" % _xp_sum
	_xp_pop.modulate.a = 1.0
	_xp_tw = create_tween()
	_xp_tw.tween_interval(1.4)
	_xp_tw.tween_property(_xp_pop, "modulate:a", 0.0, 0.8)


# ------------------------------------------------------------------ what has been learned

func open_skills() -> void:
	_open("skills")


func _draw_skills() -> void:
	_clear()
	var s: WSkills = w.skills
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	top.add_child(_title("Skills"))
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.custom_minimum_size.x = 280
	lv.add_theme_constant_override("separation", 4)
	lv.add_child(_flow(("Level %d    %d of %d toward the next" % [s.level, s.xp, WSkills.need(s.level)]) if s.level < WSkills.MAX_LEVEL else "Level %d    Renown %d    %d of %d toward the next" % [s.level, s.renown, s.renown_xp, WSkills.RENOWN_STEP], 17, PALE))
	if s.level < WSkills.MAX_LEVEL and (s.renown > 0 or s.renown_xp > 0):
		# Made in the far lands before the last level: half of what is earned there
		lv.add_child(_flow("Renown %d    %d of %d toward the next%s" % [s.renown, s.renown_xp, WSkills.RENOWN_STEP, "    " + s.title() if s.title() != "" else ""], 14, DIM))
	elif s.title() != "":
		lv.add_child(_flow("Called %s in the far towns" % s.title(), 14, DIM))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	bar.max_value = 1.0
	bar.value = float(s.xp) / maxf(1.0, WSkills.need(s.level)) if s.level < WSkills.MAX_LEVEL else float(s.renown_xp) / WSkills.RENOWN_STEP
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.1)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(GOLD, 0.8)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	lv.add_child(bar)
	top.add_child(lv)
	if w.staged("trades") or w.trades.trade != "":
		top.add_child(_chip("Trade: %s" % (w.trades.tname(w.trades.trade) if w.trades.trade != "" else "choose one"), w.trades.trade == "", func(): open_trade()))
	top.add_child(_chip("%d point%s to spend" % [s.points, "" if s.points == 1 else "s"], s.points > 0, func(): pass))
	_body.add_child(top)
	_close_and_rule(top)
	if s.renown_picks > 0:
		# A step of renown: choose its reward
		var rr := HFlowContainer.new()
		rr.add_theme_constant_override("h_separation", 10)
		rr.add_theme_constant_override("v_separation", 6)
		rr.add_child(_label("Renown reward:", 16, GOLD))
		for r in WSkills.RENOWN_REWARDS:
			var rw: Dictionary = WSkills.RENOWN_REWARDS[r]
			var why: String = s.reward_why(r)
			var b := _secondary(rw.name + ("" if why == "" or why == "Taken" else "  (%s)" % why.to_lower()), func():
				if s.take_reward(r):
					w.town_roads.renown_taken(r)
					w._apply_skills()
					w.char_save_soon()
				_redraw(), why == "", 14)
			b.tooltip_text = rw.text
			rr.add_child(b)
		_body.add_child(rr)
	if s.points == 0:
		_body.add_child(_label("Experience comes from kills, making, building and finding things, and from the beacons you light.", 15, DIM))
	# Five trees side by side since 0.43 (Gun-work joined): the cards share the frame's width, less room for the
	# scroll bar, and the page scrolls should a narrow card's lines wrap taller than the frame. Every line wraps
	# within its card and each card is as tall as its words, so nothing is cut short or runs over its neighbour.
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(sc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(row)
	var n := WSkills.TREES.size()
	var card_w := int(floor((1068.0 - 16.0 - 12.0 * (n - 1)) / n))
	for t in WSkills.TREES:
		var tr: Dictionary = WSkills.TREES[t]
		var card := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color(1, 1, 1, 0.03)
		cs.border_color = Color(1, 1, 1, 0.07)
		cs.set_border_width_all(1)
		cs.set_corner_radius_all(4)
		cs.set_content_margin_all(12)
		card.add_theme_stylebox_override("panel", cs)
		card.custom_minimum_size.x = card_w
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.set_meta("tree", t)
		row.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		card.add_child(col)
		var hd := HBoxContainer.new()
		var nm := _label(tr.name, UiKit.BODY, GOLD)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hd.add_child(nm)
		var sp := _label("%d" % s.spent_in(t), UiKit.LABEL, DIM)
		sp.tooltip_text = "Points spent here"
		sp.mouse_filter = Control.MOUSE_FILTER_PASS
		hd.add_child(sp)
		col.add_child(hd)
		col.add_child(_flow(tr.text, UiKit.SMALL, DIM))
		for id in tr.skills:
			col.add_child(_skill_card(id))


## A label that wraps at word ends within whatever width its container gives it.
func _flow(t: String, size: int, c: Color) -> Label:
	var l := _wrap(t, size, c, 40)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## One skill: a button the size of its words. The button sits behind and draws the frame; the words lie over it in
## a margin, so the card grows with however many lines its name, its text and what it waits on wrap onto.
func _skill_card(id: String) -> Control:
	var s: WSkills = w.skills
	var sk: Dictionary = WSkills.SKILLS[id]
	var r := s.rank(id)
	var why := s.blocked(id)
	var can := why == ""
	var holder := MarginContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size.y = 64
	holder.set_meta("skill", id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can else Control.CURSOR_ARROW
	b.tooltip_text = sk.text + ("" if can else "\n" + why)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(GOLD, 0.1) if r > 0 else Color(1, 1, 1, 0.025)
	sb.border_color = Color(GOLD, 0.8) if can else (Color(GOLD, 0.35) if r > 0 else Color(1, 1, 1, 0.06))
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	b.add_theme_stylebox_override("normal", sb)
	var hs := sb.duplicate()
	hs.bg_color = Color(GOLD, 0.2) if can else sb.bg_color
	b.add_theme_stylebox_override("hover", hs)
	b.add_theme_stylebox_override("pressed", hs)
	b.add_theme_stylebox_override("focus", hs)
	b.pressed.connect(func(): _learn(id))
	holder.add_child(b)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_bottom", 8)
	holder.add_child(pad)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(v)
	# The name wraps beside its rank pips, which keep their place at the top right
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 6)
	h.add_child(_flow(sk.name, UiKit.LABEL, PALE if (can or r > 0) else DIM))
	var pips := ""
	for i in int(sk.ranks):
		pips += "●" if i < r else "○"
	var pl := _label(pips, UiKit.SMALL, GOLD if r > 0 else DIM)
	pl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(pl)
	v.add_child(h)
	v.add_child(_flow(sk.text, UiKit.SMALL, Color(PALE, 0.8) if (can or r > 0) else Color(DIM, 0.8)))
	if not can and not why in [WSkills.MASTERED, WSkills.NO_POINTS]:
		v.add_child(_flow(why, UiKit.SMALL, Color(0.85, 0.5, 0.4, 0.85)))
	return holder


func _learn(id: String) -> void:
	if w.skills.learn(id):
		w.sfx("bell", -8)
		w.autosave_soon(1.0)


## A quiet mark in the corner that the waste has been kept.
func saved_mark(ok: bool) -> void:
	if _saved == null:
		return
	_saved.text = "Saved" if ok else "Could not save"
	_saved.add_theme_color_override("font_color", DIM if ok else Color(0.85, 0.35, 0.3))
	if _saved_tw:
		_saved_tw.kill()
	_saved_tw = create_tween()
	_saved_tw.tween_property(_saved, "modulate:a", 0.8, 0.3)
	_saved_tw.tween_interval(1.6 if ok else 5.0)
	_saved_tw.tween_property(_saved, "modulate:a", 0.0, 0.8)


## Fixes a control to a point of the screen, by anchor and offsets.
func _pin(c: Control, ax: float, ay: float, r: Rect2) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.position.x + r.size.x
	c.offset_bottom = r.position.y + r.size.y


func _on_inv() -> void:
	if _panel != null and _panel_name in ["pack", "container"]:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_redraw_on_release = true   # never pull a button out from under a press: redraw when it lets go
			return
		_redraw.call_deferred()


var _redraw_on_release := false

func _release_check(e: InputEvent) -> void:
	if _redraw_on_release and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		_redraw_on_release = false
		if _panel != null and _panel_name in ["pack", "container"]:
			_redraw.call_deferred()


## The highest steps of work on arms (Master-worked, Far-forged) are done only at an anvil.
const ANVIL_FROM := 3

func _anvil_ok(t: int) -> bool:
	return t < ANVIL_FROM or debug_bench or w.builder.at_station(w.player.global_position, ["anvil"])


## Standing at a bench: near any bench piece (measured flat, so a bench a step up or down still counts),
## or near the one this screen was opened at.
func at_bench() -> bool:
	if debug_bench:
		return true
	var p: Vector3 = w.player.global_position
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind == "bench" or w.builder.acts(pc.kind) == "bench":
			var q: Vector3 = pc.pos
			if Vector2(q.x - p.x, q.z - p.z).length() < 6.5 and absf(q.y - p.y) < 4.0:
				return true
	return false


func _label(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _title(t: String) -> Label:
	var l := _label(t, UiKit.TITLE, PALE)
	l.add_theme_font_override("font", load(UiKit.BOOK_FACE))
	return l


## The name of the thing chosen, at the head of a screen's right-hand column: the book face, section size.
func _name_label(t: String) -> Label:
	var l := _label(t, UiKit.HEAD, PALE)
	l.add_theme_font_override("font", load(UiKit.BOOK_FACE))
	return l


## A heading over a part of a screen (a column, a card, a group): the kit's book face in old gold.
func _sub(t: String) -> Label:
	return UiKit.subhead(t)


## The way out at the top right of every screen.
func _close_btn() -> Button:
	var x := _btn("✕  Close", func(): close_all(), UiKit.SMALL, DIM)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.focus_mode = Control.FOCUS_NONE
	x.tooltip_text = "Close (Esc, or B on a pad)"
	return x


## The kit's gold line under a screen's head, fading at both ends.
func _rule() -> Control:
	return UiKit.rule()


func _btn(t: String, cb: Callable, size := 20, c := DIM) -> Button:
	var b := Button.new()
	b.text = t
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", c)
	b.add_theme_color_override("font_hover_color", PALE)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.35))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(cb)
	return b


func _wrap(t: String, size := 20, c := PALE, width := 400) -> Label:
	var l := _label(t, size, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


func _scroll(min_h := 420.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, min_h)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	sc.add_child(v)
	_body.add_child(sc)
	return v


# ------------------------------------------------------------------ keys

func _input(e: InputEvent) -> void:
	_release_check(e)
	if not (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) or w.player == null:
		return
	if e is InputEventJoypadButton and _panel != null and e.pressed:
		# With a screen open the pad moves through it; B closes it; on the map, Y marks (or unmarks) its middle
		if e.button_index == JOY_BUTTON_Y and _panel_name == "map" and is_instance_valid(_map_canvas):
			var mid := Vector2(MAP_VIEW, MAP_VIEW) * 0.5
			w.toggle_mark(_map_world(mid), 12.0 / (MAP_VIEW * _map_zoom) * WIsles.MAP_HALF * 2.0)
			w.sfx("tick", -6)
			_map_draw.queue_redraw()
			accept_event()
			return
		if e.button_index == JOY_BUTTON_B:
			if not talk_back():
				close_all()
			accept_event()
		return
	if get_tree().paused or w.hud.pause_panel.visible or w.hud.options_panel.visible:
		return
	var typing = get_viewport().gui_get_focus_owner()
	if (typing is LineEdit or typing is TextEdit) and e is InputEventKey:
		# While a name is being typed, every key is a letter: only Escape and Enter leave the field
		if e.pressed and e.physical_keycode == KEY_ESCAPE and typing == _search_edit:
			# The search box: Escape empties it first, then closes the screen
			if _search_edit.text != "":
				_search[_tab] = ""
				_search_focus = true
				_redraw()
			else:
				close_all()
			accept_event()
		elif e.pressed and e.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
			typing.release_focus()
			accept_event()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if k == KEY_ESCAPE and _panel != null:
			if talk_back():
				pass   # out of a group of the talk menu, back to its top
			elif is_instance_valid(_search_edit) and _search_edit.text != "":
				_search[_tab] = ""   # a search is emptied before the screen closes
				_redraw()
			else:
				close_all()
			accept_event()
			return
		if (k == KEY_SLASH or (k == KEY_F and e.ctrl_pressed)) and is_instance_valid(_search_edit) and _search_edit.is_visible_in_tree():
			_search_edit.grab_focus()
			accept_event()
			return
		if k == KEY_ESCAPE and w.builder.active:
			w.builder.toggle()
			w.player.set_armed(true)
			accept_event()
			return
		# The hidden playtest menu
		if k == KEY_F8 and e.ctrl_pressed:
			if _panel_name == "dev":
				close_all()
			elif _panel == null:
				open_dev()
			accept_event()
			return
		if w.player.input_locked and _panel == null:
			return
	if w.player.input_locked and _panel == null:
		return
	if e.is_action_pressed("pack") or (e.is_action_pressed("codex") and not e.is_echo()):
		if _panel != null and _panel_name == "pack":
			close_all()
		else:
			# While building, the pack key opens the pieces to choose from
			open_inventory("build" if w.builder.active else "pack")
		accept_event()
	elif e.is_action_pressed("map"):
		if _panel_name == "map":
			close_all()
		else:
			open_map()
		accept_event()
	elif e.is_action_pressed("journal"):
		if _panel_name == "journal":
			close_all()
		else:
			open_journal()
		accept_event()
	elif e.is_action_pressed("skills"):
		if _panel_name == "skills":
			close_all()
		else:
			open_skills()
		accept_event()
	elif e.is_action_pressed("build"):
		if _panel == null:
			w.builder.toggle()
			w.player.set_armed(not w.builder.active)
		accept_event()
	elif e.is_action_pressed("reload") and w.builder.active and _panel == null:
		w.builder.turn()
		accept_event()
	elif e.is_action_pressed("swap_gun") and w.builder.active and _panel == null:
		w.builder.next_style()
		accept_event()
	elif e.is_action_pressed("grenade") and w.builder.active and _panel == null:
		w.builder.move_key()
		accept_event()
	elif e.is_action_pressed("melee") and w.builder.active and _panel == null:
		w.builder.tools.toggle_rows()
		accept_event()
	elif e.is_action_pressed("gadget") and w.builder.active and _panel == null:
		w.builder.tools.toggle_mirror()
		accept_event()
	elif e.is_action_pressed("streak") and w.builder.active and _panel == null:
		w.builder.tools.copy_key()
		accept_event()
	elif _panel_name in ["talk", "meet"] and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9 \
			and is_instance_valid(_talk_keys) and _talk_keys.is_inside_tree():
		# Number keys choose what to say
		var i: int = e.physical_keycode - KEY_1
		if i < _talk_keys.get_child_count() - 1:
			(_talk_keys.get_child(i) as Button).pressed.emit()
			accept_event()
	elif not get_viewport().gui_get_focus_owner() is LineEdit and _panel_name == "container" and e.is_action_pressed("reload"):
		_take_all()
		accept_event()
	elif not get_viewport().gui_get_focus_owner() is LineEdit and _panel_name == "pack" and _tab == "craft" and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and _rsel >= 0 and _rhere:
		_make_or_cook(Items.RECIPES[_rsel])
		accept_event()
	elif _panel_name == "furnace" and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_smelt(1)
		accept_event()
	if w.builder.active and _panel == null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if e.is_action_pressed("fire"):
			w.builder.place()
			accept_event()
		elif e.is_action_pressed("aim"):
			w.builder.dismantle()
			accept_event()
		elif e.is_action_pressed("interact") and w.builder.upgrade():
			accept_event()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			w.builder.choose(-1)
			accept_event()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			w.builder.choose(1)
			accept_event()


var _shade: ColorRect
var _panel_name := ""


const SMALL := ["boons", "rest", "planter", "coop", "portal", "postbox", "travel", "cat", "shrine", "brand", "child"]


## Keeps the open screen in the middle of the window, whatever size its words made it.
func _centre_frame() -> void:
	if not _frame.visible:
		return
	_frame.reset_size()
	var sz := _frame.size
	_pin(_frame, 0.5, 0.5, Rect2((-sz * 0.5).floor(), sz))


func _open(name: String) -> void:
	if name != _panel_name:
		if name == "journal":
			w.sfx("page", -10)
		elif name == "pack":
			w.sfx("cloth", -10)
	_panel_name = name
	_panel = _frame
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)   # every word on a screen keeps to the type scale
	# The small screens sit in a smaller frame
	# (as tall as their words: no empty half-frame under a short screen). The pack is as wide as its widest
	# tab, so switching tabs never moves the frame
	var sz := Vector2(640, 0) if name in SMALL else (Vector2(1240, 700) if name == "pack" else Vector2(1120, 0 if name in ["trade", "brew", "hall", "page", "ending"] else 700))
	_frame.custom_minimum_size = sz
	_pin(_frame, 0.5, 0.5, Rect2(-sz.x * 0.5, -maxf(sz.y, 300.0) * 0.5, sz.x, sz.y))
	_frame.reset_size()
	_centre_frame.call_deferred()
	_frame.visible = true
	_shade.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	w.player.input_locked = true
	w.hud.set_prompt("", 0.0)
	_redraw()


func close_all() -> void:
	if _panel == null:
		return
	if _panel_name == "child" and w.births:
		w.births.asking = -1   # put by: asked once; the town names it if no one else does
	if _panel_name == "cook" and is_instance_valid(_cook_view):
		_cook_view.leave()   # what is on the fire comes off as it stands
	_panel = null
	_panel_name = ""
	_cont_id = ""
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	if _talking != "":
		w.town_people.speaker_done(_talking)
	_talking = ""
	_shop = {}
	if is_instance_valid(_voice):
		_voice.hush()
	_frame.visible = false
	_shade.visible = false
	if not w._pfail:
		w.player.input_locked = false
	if w.player.weapon:
		w.player.weapon.hold_fire = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_open() -> bool:
	return _panel != null


func _clear() -> void:
	_trading = false
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


var _drawn_at := ""


func _redraw() -> void:
	# The lists keep where they were scrolled to: a click in one does not throw it back to the top
	var keep: Array = []
	var where := _panel_name + "/" + (_jtab if _panel_name == "journal" else _tab)
	if where != _drawn_at:
		_drawn_at = where
	elif is_instance_valid(_body):
		for sc in _body.find_children("*", "ScrollContainer", true, false):
			keep.append((sc as ScrollContainer).scroll_vertical)
	_redraw_now()
	if not keep.is_empty():
		_restore_scrolls.call_deferred(keep)
	_centre_frame.call_deferred()


## The art bible's five type sizes on every screen: a word added to the open screen is set to the
## nearest of them once it is built (UiKit.snap), whatever size the screen's code asked for.
func _on_node_added(n: Node) -> void:
	if (n is Label or n is Button or n is RichTextLabel or n is LineEdit) and _frame.is_ancestor_of(n):
		_snap_type.call_deferred(n)


func _snap_type(o: Variant) -> void:
	if not is_instance_valid(o) or not o is Control:   # (freed before the deferred call came: a screen opened and shut at once)
		return
	var n: Control = o
	var key := "normal_font_size" if n is RichTextLabel else "font_size"
	if n is RichTextLabel:
		for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
			if n.has_theme_font_size_override(k):
				n.add_theme_font_size_override(k, UiKit.snap(n.get_theme_font_size(k)))
		return
	var fs: int = n.get_theme_font_size(key)
	var to := UiKit.snap(fs)
	if to != fs:
		n.add_theme_font_size_override(key, to)


func _restore_scrolls(keep: Array) -> void:
	await get_tree().process_frame   # once the new lists have their size
	if not is_instance_valid(_body):
		return
	var all := _body.find_children("*", "ScrollContainer", true, false)
	if all.size() != keep.size():
		return
	for i in all.size():
		(all[i] as ScrollContainer).scroll_vertical = int(keep[i])


var redraws := 0   ## how many times a screen was drawn (a testing aid)

func _redraw_now() -> void:
	redraws += 1
	if is_instance_valid(_search_edit):
		_search_focus = _search_focus or _search_edit.has_focus()
	_search_edit = null
	match _panel_name:
		"pack":
			_draw_pack()
		"container":
			_draw_container()
		"journal":
			_draw_journal()
		"map":
			_draw_map()
		"travel":
			_draw_travel()
		"skills":
			_draw_skills()
		"rest":
			_draw_rest()
		"boons":
			_draw_boons()
		"dev":
			_draw_dev()
		"brew":
			_draw_brew()
		"furnace":
			_draw_furnace()
		"cook":
			_draw_cook()
		"kitchen":
			_draw_kitchen()
		"trade":
			_draw_trade()
		"planter":
			_draw_planter()
		"brand":
			_draw_brand()
		"coop":
			_draw_coop()
		"portal":
			_draw_portal()
		"postbox":
			_draw_postbox()
		"cat":
			_draw_cat()
		"child":
			_draw_child()
		"meet":
			_draw_meet()
		"shrine":
			_draw_shrine()
		"hall":
			_draw_hall()
		"shelf":
			_draw_shelf()
		"ledger":
			_draw_ledger()
		"page":
			_draw_page()
		"ending":
			_draw_ending()


# ------------------------------------------------------------------ the strip along the top

func _process(_delta: float) -> void:
	if w.player == null:
		return
	var h := int(w.clock)
	var mn := int((w.clock - h) * 60.0)
	var part := "Night" if w.night else ("Dawn" if w.clock < 7.0 else ("Dusk" if w.clock >= 18.0 else "Day"))
	# Set once a frame, not twice: set to the line without the weather and then with it, the text changed every
	# frame and the label was shaped again every frame
	var ct := "Day %d   %02d:%02d   %s" % [w.day, h, mn, part]
	if w.weather:
		var wl: String = w.weather.label(w.staged("seasons"))
		ct += "\n" + WCalendar.clock_name(w) + (", " + wl if wl != "" else "")   # "Salt-day, High Ember"
	if _clock.text != ct:
		_clock.text = ct
	_compass.w = w
	_compass.queue_redraw()
	_furnace_tick(_delta)
	_keys.visible = _panel == null and not w.builder.active
	_refresh_keys()
	stack_left()
	if _panel_name == "journal" and journal_dirty:
		journal_dirty = false
		_redraw()
	elif _panel_name == "journal" and _jtab == "character":
		# The bars follow health, food and rest while the page is open
		_char_t -= _delta
		if _char_t <= 0.0:
			_char_t = 1.0
			_redraw()
	if _panel_name == "map" and _map_draw:
		_map_draw.queue_redraw()
		if map_dirty:
			_update_fog()
		_map_keys(_delta)


const LEFT_W := 420.0   ## the widest the rows at the lower left may be, so they stay clear of the belt
const BARS_TOP := -64.0   ## the top of the plate and health bars, from the foot of the screen
var left_top := BARS_TOP  ## the top of the rows at the lower left, from the foot of the screen (stack_left)


## The rows at the lower left, from the bars up: what was eaten and rest, the land's hardship, the keys,
## the level bar and the level. Each takes as many lines as its words need, so none is drawn over another.
func stack_left() -> void:
	if _boons == null:
		return
	var y := BARS_TOP
	var lw := minf(LEFT_W, size.x * 0.5 - 330.0 - 36.0 - 16.0)   # the belt is 646 wide, low in the middle
	lw = maxf(lw, 220.0)
	# On a low screen what was eaten gives way to an open wound: both and the first-steps guide do not fit
	_boons.visible = _wound.text == "" or size.y >= 800.0
	for c in [_wound, _boons, _hazard, _keys, _xp_bar, _xp_text]:
		var ctl: Control = c
		var h := 0.0
		if c is Label:
			var l: Label = c
			if l.text == "" or not l.visible:
				continue
			l.offset_right = l.offset_left + lw
			h = float(maxi(l.get_line_count(), 1)) * (l.get_line_height() + 1.0)
		elif ctl.visible:
			if c == _keys:
				ctl.offset_right = ctl.offset_left + lw
				h = ctl.get_combined_minimum_size().y
			else:
				h = 4.0
		else:
			continue
		ctl.offset_bottom = y
		ctl.offset_top = y - h
		y -= h + (8.0 if c == _xp_bar else 4.0)
	# The level bar leaves room at its end for the "+12" it earns, so that stays inside the rows too
	_xp_bar.offset_right = _xp_bar.offset_left + minf(300.0, lw - 64.0)
	_xp_pop.offset_left = _xp_bar.offset_right + 8.0
	_xp_pop.offset_right = _xp_pop.offset_left + 56.0
	_xp_pop.offset_top = _xp_bar.offset_top - 11.0
	_xp_pop.offset_bottom = _xp_pop.offset_top + 22.0
	left_top = y
	_stack_middle(y, lw)


## The middle of the screen, low and high. Low: the building strip over the belt, then the spoken line
## and the narration over that, as wide as the room between the lower corners allows. High: the use
## prompt and the building-up tip under the crosshair. On a screen too short for all of it, the tip,
## then the narration, go above the crosshair instead.
func _stack_middle(left_top: float, lw: float) -> void:
	var hud = w.hud
	var side := 36.0 + lw + 16.0
	var mid := clampf(size.x - 2.0 * side, 560.0, 1120.0)
	var base := -128.0   # over the stamina bar and the belt
	if w.builder.active and _build_title.text != "":
		_build_hint.offset_left = -mid * 0.5
		_build_hint.offset_right = mid * 0.5
		var hh := maxf(float(_build_hint.get_content_height()), 22.0)
		_build_hint.offset_bottom = -112.0
		_build_hint.offset_top = -112.0 - hh
		_build_title.offset_bottom = _build_hint.offset_top - 2.0
		_build_title.offset_top = _build_title.offset_bottom - 34.0
		base = _build_title.offset_top - 6.0
	if size.x - 2.0 * side < mid - 1.0:
		base = minf(base, left_top - 8.0)   # no room beside the lower left: go over it
	var c := size.y * 0.5
	var low := size.y + base   # where the low stack begins, from the top
	# Under the crosshair: the use prompt, then the tip on building up
	var below := c + 30.0
	if hud.prompt.text != "":
		below = c + (112.0 if hud.prompt_bar.visible else 104.0)
	var above := c - 24.0   # the lowest a line over the crosshair may reach
	if _up_tip.visible:
		var th := float(_up_tip.get_content_height())
		if below + 6.0 + th <= low - 6.0:
			_up_tip.offset_top = below + 6.0 - c
			below += 6.0 + th
		else:
			_up_tip.offset_top = above - th - c
			above -= th + 8.0
		_up_tip.offset_bottom = _up_tip.offset_top + th
	var narr: Label = hud.narration
	var sub: Label = hud.subtitle_l
	if narr.vertical_alignment == VERTICAL_ALIGNMENT_TOP:
		return   # raised above the veil, for the opening and closing words: left where it is
	var nh := 0.0
	if narr.text != "" and narr.modulate.a > 0.01:
		nh = float(narr.get_line_count() * narr.get_line_height())
	var sh := 0.0
	if sub.text != "" and sub.modulate.a > 0.01:
		sh = sub.get_line_height() + 4.0
	var bottom := low
	if low - nh - sh - 6.0 < below + 8.0:
		bottom = above   # too short a screen: over the crosshair
	var nw: float = hud.even_width(narr, mid)   # its words evenly over its lines, never one alone beneath
	narr.offset_left = -nw * 0.5
	narr.offset_right = nw * 0.5
	narr.offset_bottom = bottom - size.y
	narr.offset_top = narr.offset_bottom - 150.0
	sub.offset_left = -mid * 0.5
	sub.offset_right = mid * 0.5
	sub.offset_bottom = narr.offset_bottom - nh - (4.0 if nh > 0.0 else 0.0)
	if bottom == above and below + 4.0 + sh <= low - 4.0:
		sub.offset_bottom = below + 4.0 + sh - size.y   # the one spoken line still fits under the prompt
	sub.offset_top = sub.offset_bottom - 40.0
	sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


## The row of keys under the level bar: each key in a small frame, and what it opens beside it.
func _refresh_keys() -> void:
	var rows := [["pack", "Pack"], ["map", "Map"], ["journal", "Journal"], ["skills", "Skills"], ["build", "Build"]]
	var sig := ""
	for r in rows:
		sig += Game.key_text(r[0]) + "|"
	if sig == _keys_sig:
		return
	if _keys_sig != "":
		skills_changed()   # the level line names the skills key too: a pad picked up (or put down) changes it
	_keys_sig = sig
	for c in _keys.get_children():
		c.queue_free()
	for r in rows:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cap := PanelContainer.new()
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.03, 0.035, 0.6)
		sb.border_color = Color(GOLD, 0.45)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 7
		sb.content_margin_right = 7
		sb.content_margin_top = 1
		sb.content_margin_bottom = 1
		cap.add_theme_stylebox_override("panel", sb)
		cap.add_child(_label(Game.key_text(r[0]), 14, PALE))
		hb.add_child(cap)
		hb.add_child(_label(r[1], 15, Color(DIM, 0.9)))
		_keys.add_child(hb)


## The strip shown while building: the piece, what it costs against what is carried, and its neighbours.
func set_build_bar(k: String, sel: int) -> void:
	if k == "":
		_build_title.text = ""
		_build_hint.text = ""
		return
	var pc: Dictionary = Items.PIECES[k]
	var tl: WBuildTools = w.builder.tools
	if tl.plan_active():
		_build_title.text = "Plan: %s" % str(tl.plan.name)
		var fit: Array = tl.plan_fit()
		var fits := "%d pieces, all can stand here" % int(fit[1]) if int(fit[0]) == int(fit[1]) else "%d of %d pieces can stand here" % [int(fit[0]), int(fit[1])]
		if int(fit[0]) * 2 < int(fit[1]):
			fits = "[color=#d0665a]only %d of %d pieces can stand here: too much is in the way[/color]" % [int(fit[0]), int(fit[1])]
		_build_hint.text = "[center]%s\n[color=#8d877b]%s    [%s] set it down here    [%s] turn it    [%s] put the plan away[/color][/center]" % [cost_bb(tl.plan_cost()), fits, Game.key_text("fire"), Game.key_text("reload"), Game.key_text("aim")]
		return
	if tl.copying:
		_build_title.text = "Copy a building"
		_build_hint.text = "[center][color=#8d877b]Aim at any piece of a building and press [%s]: it and every piece joined to it go into a plan.    [%s] never mind[/color][/center]" % [Game.key_text("fire"), Game.key_text("aim")]
		return
	if w.builder.moving >= 0:
		_build_title.text = "Moving: %s" % pc.name
		_build_hint.text = "[center][color=#8d877b][%s] set it down here    [%s] turn it    [%s] or [%s] put it back where it was[/color][/center]" % [Game.key_text("fire"), Game.key_text("reload"), Game.key_text("grenade"), Game.key_text("aim")]
		return
	if w.builder.taking:
		_build_title.text = "Taking down"
		_build_hint.text = "[center][color=#8d877b]Aim at a piece you have built: it shows red. [%s] take it down, for half its makings back.\n[%s] back to building    wheel: choose a piece and build again[/color][/center]" % [Game.key_text("fire"), Game.key_text("aim")]
		return
	if w.builder.pick_to_move:
		_build_title.text = "Move a piece"
		_build_hint.text = "[center][color=#8d877b]Aim at a piece you have built and press [%s] to take it up.    [%s] never mind[/color][/center]" % [Game.key_text("fire"), Game.key_text("aim")]
		return
	var prev: String = Items.PIECES[Items.PIECE_ORDER[w.builder.step(sel, -1)]].name
	var next: String = Items.PIECES[Items.PIECE_ORDER[w.builder.step(sel, 1)]].name
	var look := ""
	if WBuildStyles.takes(k):
		look = "    [%s] the look: %s" % [Game.key_text("swap_gun"), WBuildStyles.name_of(w.builder.style_for(k))]
	_build_title.text = "%s" % pc.name if not WBuildStyles.takes(k) or w.builder.style_for(k) == "camp" else "%s, %s" % [pc.name, WBuildStyles.name_of(w.builder.style_for(k))]
	var modes: Array = []
	if tl.rows:
		modes.append("in rows")
	if tl.mirror:
		modes.append("in balance")
	if not modes.is_empty():
		_build_title.text += "  (%s)" % " and ".join(modes)
	var tools_line := "[%s] rows: %s    [%s] balance: %s    [%s] copy a building into a plan" % [Game.key_text("melee"), "on" if tl.rows else "off", Game.key_text("gadget"), "on" if tl.mirror else "off", Game.key_text("streak")]
	if tl.anchored(k):
		var ri: Array = tl.row_info()
		var row := "A row of %d %s" % [int(ri[0]), WBuildTools._plural(pc.name) if int(ri[0]) != 1 else pc.name.to_lower()]
		if int(ri[0]) < int(ri[2]):
			row += " (%d more cannot stand where they would go)" % (int(ri[2]) - int(ri[0]))
		if int(ri[3]) < int(ri[0]):
			row += ". [color=#d0665a]Makings for %d: those nearest the start are laid[/color]" % int(ri[3])
		_build_hint.text = "[center]%s\n[color=#8d877b]%s.    [%s] lay the row    [%s] start again[/color]\n[color=#8d877b]%s[/color][/center]" % [cost_bb(ri[1]), row, Game.key_text("fire"), Game.key_text("aim"), tools_line]
		return
	_build_hint.text = "[center]%s\n[color=#8d877b]‹ %s      %s      %s ›[/color]\n[color=#8d877b][%s] choose a piece    %s on a hurt piece: mend it; on a wall or floor: build it up    [%s] move a piece    [%s] take pieces down%s[/color]\n[color=#8d877b]%s[/color][/center]" % [cost_bb(w.builder.piece_cost(k)), prev, pc.text, next, Game.key_text("pack"), Game.key_text("interact"), Game.key_text("grenade"), Game.key_text("aim"), look, tools_line]


# ------------------------------------------------------------------ the pack, and making things

func open_inventory(tab := "pack") -> void:
	_tab = tab
	if tab == "build":
		_bcat = str(Items.PIECES[w.builder.kind()].group)   # open where the piece in hand is
	_open("pack")


func _pack_header() -> void:
	var right := HBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.add_child(WGlyph.make("salt", 22, false))
	right.add_child(_label("%d" % w.inv.count("salt"), 18, PALE))
	_header("Pack", [["pack", "Carried"], ["body", "Body"], ["wear", "Wear"], ["craft", "Make"], ["arms", "Arms"], ["build", "Build"]], _tab,
		func(t): _tab = t; _redraw(), right)


## A screen's head: its name, its tabs (each underlined when chosen), something on the right,
## and a close button. A thin rule runs beneath.
func _header(title: String, tabs: Array, current: String, pick: Callable, right: Control = null) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var t := _title(title)
	t.custom_minimum_size.x = 150
	hb.add_child(t)
	for tb in tabs:
		hb.add_child(_tab_btn(tb[1], tb[0] == current, func(): pick.call(tb[0])))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(fill)
	if right:
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(right)
		hb.add_child(_gap_x(14))
	hb.add_child(_close_btn())
	_body.add_child(hb)
	_body.add_child(_rule())


## Ends a screen's top row: a close button on the right and a thin rule beneath.
func _close_and_rule(top: HBoxContainer) -> void:
	var has_fill := false
	for c in top.get_children():
		if c is Control and c.size_flags_horizontal & Control.SIZE_EXPAND:
			has_fill = true
	if not has_fill:
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(fill)
	top.add_child(_close_btn())
	_body.add_child(_rule())


func _tab_btn(t: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_font_override("font", load("res://assets/fonts/Marcellus-Regular.ttf"))
	b.add_theme_color_override("font_color", GOLD if on else DIM)
	b.add_theme_color_override("font_hover_color", PALE)
	b.add_theme_color_override("font_pressed_color", GOLD)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(GOLD, 0.08) if on else Color(1, 1, 1, 0.05 if st == "hover" else 0.0)
		sb.border_color = GOLD if on else Color(1, 1, 1, 0.25 if st == "hover" else 0.0)
		sb.border_width_bottom = 2
		sb.corner_radius_top_left = 4
		sb.corner_radius_top_right = 4
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		b.add_theme_stylebox_override(st, sb)
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	# Taken on the press itself, not the release: a screen drawn afresh between the two loses no click
	b.button_down.connect(cb)
	return b


func _gap_x(wd: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = wd
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c



func _draw_pack() -> void:
	_clear()
	_pack_header()
	if _tab == "craft":
		_draw_craft()
		return
	if _tab == "arms":
		_draw_arms()
		return
	if _tab == "build":
		_draw_build_guide()
		return
	if _tab == "wear":
		_draw_wear()
		return
	if _tab == "body":
		WBodyView.draw_page(self)
		return
	# Sort tools along the top, then the pack on the left and the chosen thing on the right
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	for f in FILTERS:
		var fid: String = f[0]
		bar.add_child(_chip(f[1], _filter == fid, func(): _filter = fid; _redraw()))
	var used := 0
	for i in w.inv.general_size():
		if w.inv.slots[i] != null:
			used += 1
	var fill := _label("%d of %d slots" % [used, w.inv.general_size()], 16, DIM)
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(fill)
	bar.add_child(_chip("Tidy", false, func(): _tidy(w.inv); _sel = -1; _redraw()))
	_body.add_child(bar)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 24)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	# A big pack scrolls rather than pushing the screen's tabs out of reach
	var left := ScrollContainer.new()
	left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.custom_minimum_size.x = 6 * 86 + 5 * 6 + 14
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	lv.add_child(_slot_grid(w.inv, func(i, right): _pack_click(i, right), 6, _sel, _kinds_of(_filter), 86))
	if w.inv.pouch > 0:
		# The pouch: two places for smokes, two for matches and lighters, one for hearing protection
		var ph := HBoxContainer.new()
		ph.add_theme_constant_override("separation", 10)
		ph.add_child(_sub("Pouch"))
		var hint := _label("smokes, matches and lighters, and earpro", UiKit.SMALL, DIM)
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hint.modulate.a = 0.7
		ph.add_child(hint)
		lv.add_child(ph)
		var gs: int = w.inv.general_size()
		lv.add_child(_slot_grid(w.inv, func(i, right): _pack_click(i, right), 6, _sel, _kinds_of(_filter), 86, gs, w.inv.slots.size()))
	if Game.wasteland:
		lv.add_child(_quick_row())
	if w.inv.has_kit():
		var inside: Array = w.inv.kit.keys().map(func(id): return "%d %s" % [w.inv.kit[id], Items.iname(id)])
		lv.add_child(_wrap("First aid kit   %s" % (", ".join(inside) if not inside.is_empty() else "empty"), 15, DIM, 540))
	left.add_child(lv)
	split.add_child(left)
	var side := _side_panel(split)
	var s = w.inv.slots[_sel] if _sel >= 0 and _sel < w.inv.slots.size() else null
	if s == null:
		side.add_child(UiKit.empty("Nothing chosen", "Click a thing to see it. Right click eats, uses or wears it at once.", 330))
		return
	var info: Dictionary = Items.info(s.id)
	var n := int(s.n)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(_icon(s.id, 44))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_name_label(info.name))
	hv.add_child(_label("%s,  %d carried" % [KIND_NAMES.get(info.kind, info.kind), n], UiKit.SMALL, DIM))
	head.add_child(hv)
	side.add_child(head)
	side.add_child(UiKit.rule(0.35))
	side.add_child(_wrap(info.text, UiKit.LABEL, PALE, 330))
	var facts: Array = []
	if info.has("heal") and float(info.heal) > 0.0:
		facts.append("Heals %d" % int(info.heal))
	if info.has("food"):
		facts.append("Feeds %d" % int(info.food))
	if int(info.value) > 0:
		facts.append("Worth %d salt each" % int(info.value))
	if not facts.is_empty():
		side.add_child(_label(",  ".join(facts), UiKit.LABEL, GOLD))
	side.add_child(_gap(6))
	if info.kind == "spirit":
		side.add_child(_wrap("Cold. Rest by a fire to kindle it." if w.spirits.is_spent(s.id) else "Ready to call.", 16, DIM))
	if info.kind in ["food", "medicine", "boat", "book", "brew", "spirit", "smoke"] or s.id in ["horse_frame", WAirship.PART_ITEM.hull]:
		side.add_child(_action("Lay down" if WBoat.KEEL_OF.has(s.id) else {"food": "Eat", "boat": "Launch", "book": "Read", "brew": "Drink", "spirit": "Call", "smoke": "Light one", "horse": "Set down", "ragbag": "Set down"}.get(info.kind, "Use"), func(): _use_item(_sel), "Right click"))
	if info.kind == "wear":
		var sid: String = s.id
		side.add_child(_action("Wear", func(): _wear(sid); _sel = -1; _redraw(), "Right click"))
	if Game.wasteland and Inventory.quick_fits(s.id):
		var qn: int = w.inv.quick.find(null)
		if qn >= 0:
			var si: int = _sel
			side.add_child(_action("Put on the bar", func(): w.inv.quick_put(qn, si); _sel = -1; _redraw(), "Key " + _quick_key(qn)))
	side.add_child(_action("Drop one", func(): _drop(_sel, 1)))
	if n > 1:
		side.add_child(_action("Drop all %d" % n, func(): _drop(_sel, n)))
	# Old gear: broken down at a workbench or a furnace for half its makings, or thrown away for good
	if not Items.makings(s.id).is_empty():
		var furnace := at_furnace()
		if furnace or at_bench():
			var back := Items.break_yield(s.id, 1, furnace)
			side.add_child(_action("%s  (%s)" % ["Melt down" if furnace else "Break down", _yield_text(back)], func(): _break_down(_sel, 1), "", GOLD))
			if n > 1:
				side.add_child(_action("%s all %d" % ["Melt down" if furnace else "Break down", n], func(): _break_down(_sel, n), "", GOLD))
		else:
			side.add_child(_wrap("At a workbench it can be broken down for half its makings, and at a furnace its iron melts back down.", 15, DIM, 330))
	if info.kind != "quest":
		var sel := _sel
		if _toss_armed == sel:
			side.add_child(_action("Throw it away for good?  Click again" if n == 1 else "Throw all %d away for good?  Click again" % n, func(): _toss(sel, n), "", Color(0.9, 0.45, 0.35)))
		else:
			side.add_child(_action("Throw away" if n == 1 else "Throw all %d away" % n, func(): _toss_armed = sel; _redraw(), "", DIM))
	for id in _near_players():
		side.add_child(_action("Give to %s" % Net.name_of(id), func(): _give_to(id, _sel, n), "", GOLD))
		if n > 1:
			side.add_child(_action("Give half to %s" % Net.name_of(id), func(): _give_to(id, _sel, maxi(1, n / 2)), "", GOLD))


const FILTERS := [["all", "All"], ["food", "Food and aid"], ["material", "Materials"], ["gear", "Gear and ammo"], ["keep", "Keepsakes"]]
const KIND_NAMES := {"material": "Material", "food": "Food", "medicine": "Medicine", "aid": "Aid", "smoke": "Smokes", "seed": "Seed", "tool": "Tool",
	"ammo": "Ammunition", "wear": "Clothing", "part": "Gun fittings", "trinket": "Trinket", "trophy": "Trophy", "quest": "Errand", "boat": "Boat", "book": "Lost book", "brew": "Draught", "spirit": "Spirit relic", "horse": "Lamp-Horse part", "ragbag": "Rag-Bag part"}
var _filter := "all"


func _kinds_of(f: String) -> Array:
	match f:
		"food":
			return ["food", "medicine", "aid", "seed", "brew", "spirit", "smoke"]
		"material":
			return ["material"]
		"gear":
			return ["tool", "ammo", "wear", "part", "horse", "ragbag"]
		"keep":
			return ["trinket", "trophy", "quest"]
	return []


## Gathers like with like, fills each stack, and orders the pack by kind and then by name.
func _tidy(bag: Inventory) -> void:
	var totals := {}
	for s in bag.slots:
		if s != null:
			totals[s.id] = int(totals.get(s.id, 0)) + int(s.n)
	var order := ["spirit", "medicine", "brew", "aid", "smoke", "food", "seed", "ammo", "tool", "wear", "material", "trinket", "trophy", "quest"]
	var ids := totals.keys()
	ids.sort_custom(func(a, b):
		var ka := order.find(Items.info(a).kind)
		var kb := order.find(Items.info(b).kind)
		return ka < kb if ka != kb else Items.iname(a) < Items.iname(b))
	if Inventory.KIT in ids:
		ids.erase(Inventory.KIT)
		ids.push_front(Inventory.KIT)   # laid first, so what goes in it can
	bag.slots.fill(null)
	for id in ids:
		bag.add(id, int(totals[id]))
	bag.changed.emit()
	w.sfx("step", -8, null, 0.7)


## The thing's own small picture on a tile.
func _icon(id: String, px := 34) -> Control:
	return WGlyph.make(id, px)


func _chip(t: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", GOLD if on else DIM)
	b.add_theme_color_override("font_hover_color", PALE)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(GOLD, 0.16) if on else Color(1, 1, 1, 0.1 if st == "hover" else 0.04)
		sb.border_color = Color(GOLD, 0.6) if on else Color(1, 1, 1, 0.1)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	return b


## The column on the right of a screen, where the chosen thing is shown.
func _side_panel(parent: Control) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.03)
	sb.border_color = Color(1, 1, 1, 0.07)
	sb.border_width_left = 1
	sb.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# A long account scrolls in its own panel, never stretching the screen past its frame
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	parent.add_child(p)
	return v


## A full-width button in the side column, with an optional key hint on its right.
func _action(t: String, cb: Callable, key := "", c := PALE) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", c)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.4))
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.1 if st == "hover" else 0.05)
		sb.border_color = Color(c, 0.9 if st == "hover" else 0.35)
		sb.border_width_left = 3
		sb.content_margin_left = 14
		sb.content_margin_right = 14   # (a short button's last letters no longer touch its edge)
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		b.add_theme_stylebox_override(st, sb)
	b.set_meta("action", key)   # for the screens' check (debug_uirule): a choice on a list, and its key
	if key != "":
		var k := _label(key, 14, DIM)
		k.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		k.offset_left = -160
		k.offset_right = -12
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# A longer word on the right ("Adds to stacks in the chest") grows leftward, not out past the button's edge
		k.ready.connect(func(): k.offset_left = -12 - maxf(148.0, k.get_combined_minimum_size().x))
		b.add_child(k)
	b.pressed.connect(cb)
	return b


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Fellow survivors close enough to hand something to.
func _near_players() -> Array:
	var out: Array = []
	for id in w.avatars:
		var a = w.avatars[id]
		if is_instance_valid(a) and a.visible and a.global_position.distance_to(w.player.global_position) < 8.0:
			out.append(id)
	return out


func _use_item(i: int) -> void:
	var s = w.inv.slots[i]
	if s == null:
		return
	var kind: String = Items.info(s.id).kind
	var done := false
	if kind == "boat":
		done = w.launch_boat(s.id)
		if done:
			close_all()
			return
	elif kind == "book":
		done = w.read_book(s.id)
	elif kind == "brew":
		done = w.alchemy.drink(s.id)
	elif kind == "spirit":
		if w.spirits.summon(s.id):
			close_all()
		return
	elif kind == "smoke":
		done = w.smoke(s.id)
	elif kind == "horse":
		if WHorse.set_down(w, s.id):
			close_all()
		return
	elif kind == "ragbag":
		if WAirship.set_down(w, s.id):
			close_all()
		return
	else:
		done = w.eat(s.id)
	if done:
		if w.inv.slots[i] == null:
			_sel = -1
		_redraw()


## Takes n of the chosen stack out of the pack; returns [id, n] or null.
func _take_from(i: int, n: int):
	var s = w.inv.slots[i]
	if s == null:
		return null
	n = clampi(n, 1, int(s.n))
	var id: String = s.id
	s.n -= n
	if s.n <= 0:
		w.inv.slots[i] = null
		_sel = -1
	w.inv.changed.emit()
	return [id, n]


func _drop(i: int, n: int) -> void:
	var it = _take_from(i, n)
	if it == null:
		return
	var fwd: Vector3 = -w.player.global_transform.basis.z
	w._drop_ms = Time.get_ticks_msec()
	w.shared("_rq_satchel", [Net.me(), w.player.global_position + fwd * 1.2, [it], false])
	w.hud.notify("Dropped %d %s." % [it[1], Items.iname(it[0])])


var _toss_armed := -1   ## the pack place whose "Throw away" was clicked once, waiting for the second click


## Breaks down n of what lies in pack place i, for half its makings (see Items.break_yield).
func _break_down(i: int, n: int) -> void:
	var s = w.inv.slots[i] if i >= 0 and i < w.inv.slots.size() else null
	if s == null or Items.makings(s.id).is_empty():
		return
	var furnace := at_furnace()
	if not furnace and not at_bench():
		w.sfx("deny", -8)
		return
	var it = _take_from(i, n)
	if it == null:
		return
	var back := Items.break_yield(it[0], it[1], furnace)
	w.sfx("carve", -6)
	w.hud.notify("%s %d %s." % ["Melted down" if furnace else "Broke down", it[1], Items.iname(it[0])])
	w.give(back)
	w.char_save_soon()
	broken_down += int(it[1])
	_redraw()


var broken_down := 0   ## (for the tests)


func _yield_text(back: Array) -> String:
	var parts: Array = []
	for b in back:
		parts.append("%d %s" % [b[1], Items.iname(b[0])])
	return ", ".join(parts)


## Throws away n of what lies in pack place i, for good.
func _toss(i: int, n: int) -> void:
	_toss_armed = -1
	var s = w.inv.slots[i] if i >= 0 and i < w.inv.slots.size() else null
	if s == null or Items.info(s.id).kind == "quest":
		return
	var it = _take_from(i, n)
	if it == null:
		return
	w.sfx("drop", -8)
	w.hud.notify("Threw away %d %s." % [it[1], Items.iname(it[0])])
	w.char_save_soon()
	_redraw()


func _give_to(id: int, i: int, n: int) -> void:
	var it = _take_from(i, n)
	if it == null:
		return
	w.shared("_rq_gift", [Net.me(), id, [it]])
	w.char_save_soon()
	w.hud.notify("Gave %d %s to %s." % [it[1], Items.iname(it[0]), Net.name_of(id)])


# ------------------------------------------------------------------ arms: what is carried, fitted and made

## What arms, parts and plate cost this pilgrim: their skills, then their trade.
func _acost(c: Dictionary) -> Dictionary:
	return w.trades.arms_cost(w.skills.cost(c))


func _arms_pay(cost: Dictionary, done: Callable) -> void:
	if not w.stock_pay(_acost(cost)):
		return
	done.call()
	w.sfx("carve", -6)
	w.rearm()
	_redraw()


func _arms_btn(text: String, cost: Dictionary, bench: bool, done: Callable) -> Button:
	var c: Dictionary = _acost(cost)
	var ok: bool = bench and w.stock_has_all(c)
	var b := _btn("%s   %s" % [text, Items.cost_text(c)], func(): _arms_pay(cost, done), 17, PALE if ok else DIM)
	b.disabled = not ok
	return b


const ARMS_GROUPS := [["guns", "Guns"], ["blades", "Blades"], ["thrown", "Thrown"], ["kits", "Kits"], ["relics", "Relics"]]
var _acat := "guns"
var _asel := ""


## A card in a grid: picture, name, a line beneath, what it costs (if anything), and one button.
func _card(pic: String, title: String, sub: String, sub_c: Color, cost: Dictionary, btn: String, cb: Callable, enabled: bool, on: bool, pick: Callable, info := "", min_w := 272.0) -> PanelContainer:
	var card := RichTip.new()
	card.tooltip_text = title + ("\n" + info if info != "" else "")
	card.custom_minimum_size = Vector2(min_w, 0)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(GOLD, 0.1) if on else Color(1, 1, 1, 0.045)
	sb.border_color = Color(GOLD, 0.85) if on else Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", sb)
	card.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			pick.call())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(WGlyph.make(pic, 46))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := _label(title, 17, PALE)
	if min_w < 272.0:
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a narrow card: a long name takes two lines
	else:
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hv.add_child(nm)
	var sl := _label(sub, 13, sub_c)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long line wraps rather than widening the card (and the screen)
	hv.add_child(sl)
	head.add_child(hv)
	v.add_child(head)
	if info != "":
		v.add_child(_wrap(info, 13, DIM, 250))
	# What it takes, by name, so it can be read without knowing every picture
	if not cost.is_empty():
		var need := HFlowContainer.new()
		need.add_theme_constant_override("h_separation", 10)
		need.add_theme_constant_override("v_separation", 2)
		need.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in cost:
			var have: int = w.stock_count(k)
			var c := HBoxContainer.new()
			c.add_theme_constant_override("separation", 3)
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(WGlyph.make(k, 18, false))
			c.add_child(_label("%d %s" % [int(cost[k]), Items.iname(k)], 13, OK_C if have >= int(cost[k]) else NO_C))
			c.tooltip_text = "%s: you have %d" % [Items.iname(k), have]
			need.add_child(c)
		v.add_child(need)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.custom_minimum_size.y = 30
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(fill)
	if btn != "":
		var b := _primary(btn, cb, enabled, 15)
		b.custom_minimum_size = Vector2(72, 0)
		foot.add_child(b)
	v.add_child(foot)
	return card


func _card_grid(min_h := 470.0) -> GridContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(560, min_h)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	return grid


## Where a survivor may change what they carry: at a workbench, by a lit fire, or in a town. Out on the
## road you fight with what you brought.
func can_rearm() -> bool:
	return at_bench() or w.near_fire(w.player.global_position, 8.0)


func _draw_arms() -> void:
	var a: Dictionary = w.arms
	var bench: bool = at_bench()
	var home: bool = can_rearm()
	var top := HFlowContainer.new()   # at a large text size the notes wrap to a second row, not past the frame
	top.add_theme_constant_override("h_separation", 8)
	top.add_theme_constant_override("v_separation", 4)
	var armoury := at_armoury()
	top.add_child(_pill("Armoury" if armoury else "Guns, blades and parts are made at an armoury", armoury))
	if not armoury:
		top.add_child(_pill("Workbench" if bench else "Ammunition, tools and wear are made at a workbench", bench))
	if not home:
		top.add_child(_pill("Change what you carry at camp, in a town or at a workbench", false))
	var wn := WArms.worn(a)
	if wn.guard > 0.0:
		top.add_child(_pill("Clothing turns aside %d%% of harm" % int(round(wn.guard * 100.0)), true))
	_body.add_child(top)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 4)
	rail.custom_minimum_size.x = 170
	split.add_child(rail)
	_search_box(rail)
	for g in ARMS_GROUPS:
		rail.add_child(_rail_btn(g[1], 0, g[0] == _acat and search_q() == "", func(): _acat = g[0]; _asel = ""; _search[_tab] = ""; _redraw()))
	var grid := _card_grid()
	split.add_child(grid.get_parent())
	if _acat == "guns":
		# A narrow list of guns, so the gunsmith's bench beside it has room
		grid.columns = 1
		grid.get_parent().custom_minimum_size.x = 226
	var side := _side_panel(split)
	side.custom_minimum_size.x = 250
	var q := search_q()
	var rows: Array = []
	if q == "":
		rows = _arms_rows(_acat, a, bench, home)
	else:
		# Searching: every group, by name, what it is and its group
		for g in ARMS_GROUPS:
			for r in _arms_rows(g[0], a, bench, home):
				if search_hit(q, [r[1], r[2], g[1], _arm_blurb(r[0])]):
					rows.append(r)
		if not rows.any(func(r): return r[0] == _asel):
			_asel = ""
		grid.columns = 2
		grid.get_parent().custom_minimum_size.x = 560
	if rows.is_empty() and q != "":
		_no_match(grid)
	if _asel == "" and not rows.is_empty():
		_asel = rows[0][0]
	for r in rows:
		var id: String = r[0]
		grid.add_child(_card(id, r[1], r[2], r[3], r[4], r[5], r[6], r[7], id == _asel, func(): _asel = id; _psel = ""; _redraw(), "", 214.0 if _acat == "guns" and q == "" else 272.0))
	_arms_side(side, a, bench)


## The rows of one group of the arms screen: [id, title, sub, sub colour, cost, button, callback, enabled].
func _arms_rows(cat: String, a: Dictionary, bench: bool, home: bool) -> Array:
	var rows: Array = []   # [id, title, sub, sub colour, cost, button, callback, enabled]
	match cat:
		"guns":
			var order: Array = ArmsDB.GUNS.keys()
			order.sort_custom(func(x, y): return int(x in a.owned) > int(y in a.owned))
			for g in order:
				var sp: Dictionary = ArmsDB.GUNS[g]
				var owned: bool = g in a.owned
				var place: int = WArms.carried(a).find(g) if owned else -1
				var t: int = int(a.tier.get(g, 0))
				if place >= 0:
					rows.append([g, sp.name, "%s  ·  %s" % [["Carried  ·  long gun 1", "Carried  ·  long gun 2", "Carried  ·  side arm"][place], WArms.TIERS[t]], GOLD, {}, "", Callable(), false])
				elif owned:
					rows.append([g, sp.name, "%s  ·  %s" % ["Long gun" if sp.slot == "primary" else "Side arm", WArms.TIERS[t]], DIM, {}, "Carry", func(): _carry(g, _free_place(g)), home])
				elif not _arm_known(g):
					rows.append([g, sp.name, "Needs %s" % Items.iname(WArms.MAKE_NEEDS[g]), Color(DIM, 0.5), {}, "", Callable(), false])
				elif not _arm_open(g):
					rows.append([g, sp.name, _arm_opens_text(g), Color(DIM, 0.5), {}, "", Callable(), false])
				else:
					var c: Dictionary = _acost(WArms.MAKE[g])
					if at_armoury() and w.stock_has_all(c):
						Arms.prefetch(g)   # one that may be made here is read ahead, so taking it up does not stall (0.44)
					rows.append([g, sp.name, "Not made" if at_armoury() else "Not made: make it at an armoury", Color(DIM, 0.7), c, "Make", func(): _arms_pay(WArms.MAKE[g], func(): a.owned.append(g); WArms.carry(a, g, _free_place(g))), at_armoury() and w.stock_has_all(c)])
		"blades", "thrown", "kits":
			var k: Array = []
			for kk in WArms.KINDS:
				if kk[0] == cat:
					k = kk
			var tb := WArms.table(k[0])
			for id in tb:
				if id in a[k[0]]:
					var on: bool = a[k[1]] == id
					var sub := "Carried" if on else "Owned"
					if cat == "thrown":
						sub = "%s  ·  %d in your pack" % ["In hand" if on else "Owned", w.inv.count(id)]
					rows.append([id, tb[id].name, sub, GOLD if on else DIM, {}, "" if on else "Carry", func(): a[k[1]] = id; w.rearm(); _redraw(), home])
				elif not _arm_known(id):
					rows.append([id, tb[id].name, "Needs %s" % Items.iname(WArms.MAKE_NEEDS[id]), Color(DIM, 0.5), {}, "", Callable(), false])
				elif not _arm_open(id):
					rows.append([id, tb[id].name, _arm_opens_text(id), Color(DIM, 0.5), {}, "", Callable(), false])
				else:
					# Blades are made at an armoury; thrown things and kits at any workbench
					var c: Dictionary = _acost(WArms.MAKE[id])
					var here: bool = at_armoury() if cat == "blades" else bench
					var sub := "Not made" if here or cat != "blades" else "Not made: make it at an armoury"
					rows.append([id, tb[id].name, sub, Color(DIM, 0.7), c, "Make", func(): _arms_pay(WArms.MAKE[id], func(): a[k[0]].append(id); a[k[1]] = id), here and w.stock_has_all(c)])
		"relics":
			for id in WArms.RELICS:
				var it: Dictionary = WArms.RELICS[id]
				var key := Game.key_text("slot_%d" % (8 if id == "claw" else 9))
				if id in a.relics:
					rows.append([id, it.name, "Carried  ·  key %s" % key, GOLD, {}, "", Callable(), false])
				else:
					var c: Dictionary = _acost(it.cost)
					rows.append([id, it.name, "Not made", Color(DIM, 0.7), c, "Make", func(): _arms_pay(it.cost, func(): a.relics.append(id); w.player.relics.refresh()), bench and w.stock_has_all(c)])
		"wear":
			for id in WArms.WEAR:
				var it: Dictionary = WArms.WEAR[id]
				var on: bool = str(a.wear.get(it.slot, "")) == id
				var slot_name: String = it.slot.capitalize()
				if on:
					rows.append([id, it.name, "Worn  ·  %s" % slot_name, GOLD, {}, "Take off", func(): _unwear(it.slot), true])
				elif w.inv.count(id) > 0:
					rows.append([id, it.name, "In your pack  ·  %s" % slot_name, DIM, {}, "Wear", func(): _wear(id), true])
				else:
					var c: Dictionary = _acost(it.cost)
					rows.append([id, it.name, "%s  ·  not made" % slot_name, Color(DIM, 0.7), c, "Make", func(): _arms_pay(it.cost, func(): w.give([[id, 1]])), bench and w.stock_has_all(c)])
	return rows


## An arm's short text, for the search.
static func _arm_blurb(id: String) -> String:
	for t in [ArmsDB.GUNS, ArmsDB.MELEE, ArmsDB.GRENADES, ArmsDB.GADGETS, WArms.RELICS, WArms.WEAR]:
		if t.has(id):
			return str(t[id].get("text", ""))
	return ""


## What is chosen in the arms screen, in full.
func _arms_side(side: VBoxContainer, a: Dictionary, bench: bool) -> void:
	var id := _asel
	if id == "":
		return
	if ArmsDB.GUNS.has(id) and id in a.owned:
		_gun_view(side, a, id, bench)
		return
	side.add_child(WGlyph.make(id, 72))
	if ArmsDB.GUNS.has(id):
		var sp: Dictionary = ArmsDB.GUNS[id]
		var t: int = int(a.tier.get(id, 0))
		side.add_child(_name_label(sp.name))
		side.add_child(_label(WArms.TIERS[t], 15, GOLD))
		var dmg := float(sp.dmg) * WArms.tier_mult(t)
		_stat(side, "Harm", "%d%s" % [int(round(dmg)), " × %d" % int(sp.pellets) if int(sp.pellets) > 1 else ""], clampf(dmg * float(sp.pellets) / 150.0, 0.05, 1.0))
		_stat(side, "Shots a second", "%.1f" % (1.0 / float(sp.rate)), clampf((1.0 / float(sp.rate)) / 12.0, 0.05, 1.0))
		_stat(side, "Reach", "%d m" % int(sp.range), clampf(float(sp.range) / 400.0, 0.05, 1.0))
		_stat(side, "Holds", str(Arms.mag_of(id)), clampf(Arms.mag_of(id) / 60.0, 0.05, 1.0))
		side.add_child(_wrap(_waste_text(sp.text), 15, Color(PALE, 0.8), 220))
		side.add_child(_cost_line(_acost(WArms.MAKE[id])))
		return
	var info := {}
	for kk in WArms.KINDS:
		if WArms.table(kk[0]).has(id):
			info = WArms.table(kk[0])[id]
	if WArms.RELICS.has(id):
		info = WArms.RELICS[id]
	if WArms.WEAR.has(id):
		info = WArms.WEAR[id]
	if info.is_empty():
		return
	side.add_child(_name_label(info.name))
	var bt: int = int(a.tier.get(id, 0))
	var works: bool = (ArmsDB.MELEE.has(id) and id in a.blades) or (id in WArms.WORKED_BURSTS and (id in a.thrown or id in a.kits))   # (R5)
	if ArmsDB.MELEE.has(id) or works:
		side.add_child(_label(WArms.TIERS[bt], 15, GOLD))
	if ArmsDB.MELEE.has(id):
		side.add_child(_practice_line("blade"))
	if info.has("dmg"):
		var hd := float(info.dmg) * (WArms.tier_mult(bt) if ArmsDB.MELEE.has(id) or works else 1.0)
		_stat(side, "Harm", str(int(round(hd))), clampf(hd / 150.0, 0.05, 1.0))
	# A blade one owns can be worked up at a bench like a gun (and a frag or salt mine: its fill and casing, R5)
	if works and bt < WArms.TIERS.size() - 1 and not _tier_known(bt + 1):
		side.add_child(_label("%s needs %s." % [WArms.TIERS[bt + 1], Items.iname(WArms.TIER_NEEDS[bt + 1])], 14, DIM))
	elif works and bt < WArms.TIERS.size() - 1:
		var tc: Dictionary = _acost(WArms.tier_cost(bt + 1, id))
		side.add_child(_secondary("Work on it: %s" % WArms.TIERS[bt + 1], func(): _arms_pay(WArms.tier_cost(bt + 1, id), func(): a.tier[id] = bt + 1), bench and _anvil_ok(bt + 1) and w.stock_has_all(tc)))
		side.add_child(_cost_line(tc))
		if not _anvil_ok(bt + 1):
			side.add_child(_label("%s work is done at an anvil." % WArms.TIERS[bt + 1], 14, DIM))
	if info.has("guard"):
		_stat(side, "Turns aside", "%d%%" % int(round(float(info.guard) * 100.0)), clampf(float(info.guard) / 0.25, 0.05, 1.0))
	if info.has("plate"):
		var slot: String = info.slot
		var on := str(a.wear.get(slot, "")) == id
		var whole := float(info.plate)
		var left := WArms.plate_left(a, slot) if on else float(a.get("plate", {}).get(id, whole))
		_stat(side, "Plate", "%d / %d" % [int(left), int(whole)] + ("  broken" if left <= 0.0 else ""), clampf(left / whole, 0.02, 1.0))
		var mc := WArms.mend_cost(a, slot) if on else {}
		if not mc.is_empty():
			var ok: bool = bench and w.stock_has_all(mc)
			var b := _btn("Mend" if bench else "Mend (at a workbench)", func(): _arms_pay(mc, func(): WArms.mend(a, slot); w._armour_hud()), 17, GOLD if ok else Color(DIM, 0.6))
			b.disabled = not ok
			side.add_child(b)
			side.add_child(_cost_line(mc))
	side.add_child(_wrap(_waste_text(str(info.get("text", ""))), 15, Color(PALE, 0.8), 220))


var _psel := ""      ## the chosen part in the gun view


## Takes up gun g into a place ("primary", "primary2" or "secondary").
func _carry(g: String, place: String) -> void:
	WArms.carry(w.arms, g, place)
	w.rearm()
	_redraw()


## Where a gun newly taken up goes: a side arm to its place; a long gun to the empty second place, or
## else in place of the long gun not in hand.
func _free_place(g: String) -> String:
	var a: Dictionary = w.arms
	if ArmsDB.GUNS[g].slot == "secondary":
		return "secondary"
	if str(a.get("primary2", "")) == "":
		return "primary2"
	var held: String = w.player.weapon.gun() if w.player and w.player.weapon else ""
	return "primary" if held == str(a.get("primary2", "")) else "primary2"


## Under the gun's name: where it is carried, and the ways to carry it or lay it down.
func _carry_line(side: VBoxContainer, a: Dictionary, g: String) -> void:
	var home := can_rearm()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	side.add_child(row)
	var lg: Array = WArms.carried(a)
	if ArmsDB.GUNS[g].slot == "secondary":
		if lg[2] != g:
			row.add_child(_secondary("Carry as side arm", func(): _carry(g, "secondary"), home, 14))
	elif g in [lg[0], lg[1]]:
		if lg[1] != "":
			row.add_child(_secondary("Lay it down", func(): WArms.put_away(a, g); w.rearm(); _redraw(), home, 14))
	else:
		for i in 2:
			var other: String = lg[i]
			var label := "Carry as long gun 2" if other == "" else "Carry instead of %s" % ArmsDB.GUNS[other].name
			row.add_child(_secondary(label, func(): _carry(g, ["primary", "primary2"][i]), home, 14))
	if not home and row.get_child_count() > 0:
		side.add_child(_label("Only at camp, in a town or at a workbench.", 13, DIM))


## The gun view, a gunsmith's bench: the gun as it would be, beside its measures now and after; a row of its
## places (sight, muzzle, barrel...) each showing what is on it; the parts that fit the chosen place, each with
## its picture; and one button that says what it will do. Choosing a part only tries it: the picture and the
## measures show the gun with it on, and nothing changes until the button is pressed. Below, the gun's care.
func _gun_view(side: VBoxContainer, a: Dictionary, g: String, bench: bool) -> void:
	var sp: Dictionary = Arms.spec_of(g)
	var t: int = int(a.tier.get(g, 0))
	var parts: Array = WArms.mounts_for(g)
	var on: Array = a.mounts.get(g, [])
	var slots: Array = []
	for sl in SLOT_ORDER:
		if parts.any(func(m): return ArmsDB.ATTACHMENTS[m].slot == sl):
			slots.append(sl)
	if not _pslot in slots:
		_pslot = slots[0] if not slots.is_empty() else ""
		_psel = ""
	if _psel != "" and _psel != BARE and not _psel in parts:
		_psel = ""
	var trial: Array = _trial_parts(g, _pslot, _psel)
	var now_m := _gun_measures(g, on)
	var then_m := _gun_measures(g, trial)
	# The picture and the measures, side by side
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	side.add_child(top)
	var pic := VBoxContainer.new()
	pic.add_theme_constant_override("separation", 2)
	pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(pic)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(_label(sp.name, UiKit.HEAD, PALE))
	var tl := _label(WArms.TIERS[t], UiKit.SMALL, GOLD)
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tl)
	pic.add_child(head)
	var was := _fitted_in(g, _pslot)
	var cap := "As it is now"
	if trial != on:
		if _psel == BARE:
			cap = "Trying it without the %s" % WArms.part_name(a, g, was)
		elif was != "":
			cap = "Trying the %s in place of the %s" % [WArms.part_name(a, g, _psel), WArms.part_name(a, g, was)]
		else:
			cap = "Trying the %s" % WArms.part_name(a, g, _psel)
	var cl := _wrap(cap, UiKit.SMALL, GOLD if trial != on else DIM, 280)
	pic.add_child(cl)
	var pv := _gun_preview(g, Vector2(280, 140), trial)
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pic.add_child(pv)
	var tags := _gun_tags(trial)
	if tags != "":
		pic.add_child(_wrap(tags, UiKit.SMALL, DIM, 280))
	top.add_child(_measures_box(now_m, then_m, trial != on))
	_carry_line(side, a, g)
	if slots.is_empty():
		side.add_child(_label("Takes no parts.", UiKit.LABEL, DIM))
	else:
		# The bench itself sits beneath the scroll, always in sight: the places, their parts and the button
		var foot := _side_footer(side)
		var strip := HFlowContainer.new()
		strip.add_theme_constant_override("h_separation", 4)
		strip.add_theme_constant_override("v_separation", 6)
		foot.add_child(strip)
		for sl in slots:
			strip.add_child(_slot_tile(a, g, sl))
		_slot_parts(foot, foot, a, g, parts, on, bench)
	# The gun's care: how well it is known, its wear, and the work that raises it
	side.add_child(UiKit.rule(0.35))
	side.add_child(_label("Your hand with it, and its care", UiKit.SMALL, DIM))
	side.add_child(_practice_line(g))
	side.add_child(_tech_lines(g))
	side.add_child(_shot_line(g))
	var care := VBoxContainer.new()
	care.add_theme_constant_override("separation", 4)
	side.add_child(care)
	if Arms.LIFE.has(g):
		# How it has worn, and at a bench, the cleaning that makes it as new
		var cond := Arms.cond_of(g)
		_stat(care, "Condition", "%d%%" % int(ceil(cond)), clampf(cond / 100.0, 0.02, 1.0))
		if cond < Arms.JAM_FROM:
			care.add_child(_label("Worn: it may jam.", UiKit.SMALL, DIM))
		# A bench in the field gets the grit out, up to WTowns.FIELD_CLEAN; a town's smith makes it as new (0.41)
		if cond < WTowns.FIELD_CLEAN - 1.0:
			var cc: Dictionary = _acost(Arms.CLEAN_COST)
			var crow := HBoxContainer.new()
			crow.add_theme_constant_override("separation", 10)
			crow.add_child(_secondary("Clean and oil it", func(): _arms_pay(Arms.CLEAN_COST, func(): a.cond[g] = maxf(Arms.cond_of(g), WTowns.FIELD_CLEAN)), bench and w.stock_has_all(cc)))
			crow.add_child(_cost_line(cc))
			care.add_child(crow)
		if cond < 99.0:
			care.add_child(_label("A town's smith can make it as new.", UiKit.SMALL, DIM))
	if t < WArms.TIERS.size() - 1 and not _tier_known(t + 1):
		care.add_child(_label("%s needs %s." % [WArms.TIERS[t + 1], Items.iname(WArms.TIER_NEEDS[t + 1])], UiKit.SMALL, DIM))
	elif t < WArms.TIERS.size() - 1:
		var c: Dictionary = _acost(WArms.tier_cost(t + 1, g))
		var wrow := HBoxContainer.new()
		wrow.add_theme_constant_override("separation", 10)
		wrow.add_child(_secondary("Work on it: %s (+15%% harm, more rounds)" % WArms.TIERS[t + 1], func(): _arms_pay(WArms.tier_cost(t + 1, g), func(): a.tier[g] = t + 1), bench and _anvil_ok(t + 1) and w.stock_has_all(c)))
		wrow.add_child(_cost_line(c))
		care.add_child(wrow)
		if not _anvil_ok(t + 1):
			care.add_child(_label("%s work is done at an anvil." % WArms.TIERS[t + 1], UiKit.SMALL, DIM))


var _pslot := ""     ## the place on the gun whose parts are shown in the gun view
const SLOT_ORDER := ["sight", "muzzle", "barrel", "grip", "light", "stock", "receiver", "mag", "ammo"]
const BARE := "-"    ## in the gun view: the place left with nothing on it


## The part on gun g at place sl ("" if none).
func _fitted_in(g: String, sl: String) -> String:
	for m in w.arms.mounts.get(g, []):
		if ArmsDB.ATTACHMENTS.has(m) and ArmsDB.ATTACHMENTS[m].slot == sl:
			return m
	return ""


## The parts gun g would carry with m tried at place sl (BARE: nothing there; "": as it is).
func _trial_parts(g: String, sl: String, m: String) -> Array:
	var on: Array = w.arms.mounts.get(g, []).duplicate()
	if m == "" or sl == "" or m in on:
		return on
	on = on.filter(func(x): return ArmsDB.ATTACHMENTS[x].slot != sl)
	if m != BARE:
		on.append(m)
	return on


## What a gun would be with these parts on: each measure as [name, value, text, bar fraction, higher is better].
func _gun_measures(g: String, parts: Array) -> Array:
	var a2: Dictionary = w.arms.duplicate()
	var mm: Dictionary = a2.get("mounts", {}).duplicate()
	mm[g] = parts
	a2.mounts = mm
	var md := WArms.mods(a2, g)
	var sp := Arms.spec_with(g, md)
	var quiet := parts.any(func(m): return m == "suppressor" or bool(ArmsDB.ATTACHMENTS.get(m, {}).get("quiet", false)))
	var sight := ""
	for m in parts:
		if ArmsDB.ATTACHMENTS[m].slot == "sight":
			sight = m
	var sg: Dictionary = ArmsDB.SIGHTS.get(sight, ArmsDB.SIGHTS[""])
	var zoom := float(sg.zoom)
	if Arms.built_glass(g, parts):
		zoom = maxf(zoom, float(sp.get("zoom", zoom)))
	elif sight == "" and sp.has("iron_zoom"):
		zoom = float(sp.iron_zoom)
	var dmg := float(sp.dmg) * WArms.tier_mult(int(w.arms.tier.get(g, 0)))   # (a can no longer costs force: Calibres.CAN_SPEED)
	var pel := int(sp.pellets)
	# The gun's own accuracy from a vice (Marksman.MECH: a bolt rifle's third of a minute to a machine pistol's
	# twenty), with its parts; the hand's share is shown on the Character page
	var base_sp := float(ArmsDB.GUNS[g].spread)
	var mech := float(Marksman.MECH.get(ArmsDB.look(g), 0.5)) * (float(sp.spread) / base_sp if base_sp > 0.0 else 1.0)
	var acc := clampf(1.0 - mech / 2.0, 0.0, 1.0) * 100.0
	var holds := Arms.mag_with(g, parts, md)
	var mv := Calibres.speed(g, parts)   # the round's real speed from this barrel (rockets and flame: none)
	if Calibres.has(g):
		dmg *= Calibres.energy_k(g, mv)   # a longer barrel's faster round hits harder, a sawn one's softer
	var out: Array = [
		["Harm", dmg * pel, "%d%s" % [int(round(dmg)), " × %d" % pel if pel > 1 else ""], dmg * pel / 150.0, true],
		["Shots a second", 1.0 / float(sp.rate), "%.1f" % (1.0 / float(sp.rate)), (1.0 / float(sp.rate)) / 12.0, true],
		["Reach", float(sp.range), "%d m" % int(sp.range), float(sp.range) / 400.0, true],
		["Accuracy", acc, "%d" % int(round(acc)), acc / 100.0, true],
		["Steadiness", 100.0 / maxf(0.2, float(sp.kick)), "%d" % int(round(100.0 / maxf(0.2, float(sp.kick)))), 0.6 / maxf(0.2, float(sp.kick)), true],
		["Aim speed", float(sp.aim) * 100.0, "%d%%" % int(round(float(sp.aim) * 100.0)), float(sp.aim) / 1.6, true],
		["Zoom", zoom, "×%.1f" % zoom, log(zoom) / log(8.0), true],
		["Loading", float(sp.reload_t), "%.1f s" % float(sp.reload_t), 1.0 - float(sp.reload_t) / 5.0, false],
		["Holds", float(holds), str(holds), holds / 60.0, true],
		["Through plate", float(sp.pierce), "×%.2f" % float(sp.pierce), float(sp.pierce) / 2.5, true],
		["Head shots", float(sp.crit), "×%.2f" % float(sp.crit), float(sp.crit) / 1.5, true],
	]
	if Calibres.has(g):
		out.insert(3, ["Muzzle speed", mv, "%d m/s" % int(round(mv)), mv / 900.0, true])
	return out


## What a set of parts does that no number shows.
func _gun_tags(parts: Array) -> String:
	var t: Array = []
	if parts.any(func(m): return m == "suppressor" or bool(ArmsDB.ATTACHMENTS.get(m, {}).get("quiet", false))):
		t.append("Quiet: foes hear it less far, and it hits a little softer")
	if parts.any(func(m): return m in ["suppressor", "flash_hider"] or bool(ArmsDB.ATTACHMENTS.get(m, {}).get("noflash", false))):
		t.append("Hides the flash")
	if parts.any(func(m): return bool(ArmsDB.ATTACHMENTS.get(m, {}).get("glint", false))):
		t.append("Glints by day when raised")
	return ".  ".join(t) + ("." if not t.is_empty() else "")


## The gun's measures, now and with what is being tried: a bar each, the change drawn on the bar (turquoise for
## better, madder for worse), and the value now beside the value with it.
func _measures_box(now_m: Array, then_m: Array, trying: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.custom_minimum_size.x = 266
	var hd := HBoxContainer.new()
	hd.add_child(_label("Measures", UiKit.SMALL, DIM))
	var f := Control.new()
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(f)
	if trying:
		var hw := _label("now  →  with it", UiKit.SMALL, DIM)
		hw.custom_minimum_size.x = 124
		hd.add_child(hw)
	box.add_child(hd)
	for i in now_m.size():
		var a: Array = now_m[i]
		var b: Array = then_m[i]
		# A rarely moved measure shows only when it is not plain, or is changing
		if a[0] in ["Through plate", "Head shots"] and is_equal_approx(a[1], 1.0) and is_equal_approx(b[1], 1.0):
			continue
		var changed: bool = absf(float(b[1]) - float(a[1])) > 0.0005 * maxf(1.0, absf(float(a[1])))
		var good: bool = (b[1] > a[1]) == bool(a[4])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		row.custom_minimum_size.y = 16
		var nm := _label(a[0], UiKit.SMALL, PALE if changed else DIM)
		nm.custom_minimum_size.x = 92
		row.add_child(nm)
		var bar := CompareBar.new()
		bar.now = clampf(a[3], 0.03, 1.0)
		bar.then = clampf(b[3], 0.03, 1.0)
		bar.better = good
		bar.custom_minimum_size = Vector2(40, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		var was := _label(str(a[2]) + "  →" if changed else "", UiKit.SMALL, DIM)
		was.custom_minimum_size.x = 60
		was.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(was)
		var v := _label(str(b[2]), UiKit.SMALL, (UiKit.GAIN if good else UiKit.LOSS) if changed else PALE)
		v.custom_minimum_size.x = 56   # with room before the panel's scroll bar
		row.add_child(v)
		if changed:
			row.tooltip_text = "%s: %s now, %s with it (%s)" % [a[0], a[2], b[2], "better" if good else "worse"]
		box.add_child(row)
	return box


## Under the side panel's scroll, a bar that always shows: the gun view's places, parts and buttons, so what
## will happen is never scrolled out of sight.
func _side_footer(side: VBoxContainer) -> VBoxContainer:
	var sc: Control = side.get_parent()
	var panel: Control = sc.get_parent()
	panel.remove_child(sc)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	panel.add_child(outer)
	outer.add_child(sc)
	var bar := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(GOLD, 0.06)
	sb.border_color = Color(GOLD, 0.45)
	sb.border_width_top = 1
	sb.set_content_margin_all(8)
	bar.add_theme_stylebox_override("panel", sb)
	outer.add_child(bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	bar.add_child(v)
	return v


## One place on the gun, as a tile: its name, the picture of what is on it (or an empty socket), and that
## part's name. Choosing it shows the parts that fit there.
func _slot_tile(a: Dictionary, g: String, sl: String) -> Button:
	var m := _fitted_in(g, sl)
	var pick := sl == _pslot
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(66, 62)   # its name and picture; what is on it is named on hover and in the list below
	b.tooltip_text = "%s: %s" % [ArmsDB.SLOT_NAMES[sl], WArms.part_name(a, g, m) if m != "" else "nothing fitted"]
	b.set_meta("action", sl)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(GOLD, 0.14) if pick else Color(1, 1, 1, 0.08 if st == "hover" else 0.035)
		sb.border_color = Color(GOLD, 0.9) if pick else Color(1, 1, 1, 0.1)
		sb.set_border_width_all(2 if pick else 1)
		sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 3
	v.offset_bottom = -3
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var sn := _label(ArmsDB.SLOT_NAMES[sl], UiKit.SMALL, GOLD if pick else DIM)
	sn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sn)
	var gc := CenterContainer.new()
	gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if m != "":
		gc.add_child(WGlyph.make(m, 32))
	else:
		gc.add_child(EmptySocket.new())
	v.add_child(gc)
	b.pressed.connect(func(): _pslot = sl; _psel = ""; _redraw())
	return b


## The parts that fit the chosen place, each a tile with its picture and where it stands (on the gun, owned,
## to be made); and in the bar beneath (foot), the chosen one in full with the one button that does it.
func _slot_parts(side: VBoxContainer, foot: VBoxContainer, a: Dictionary, g: String, parts: Array, on: Array, bench: bool) -> void:
	var have: Array = a.parts.get(g, [])
	var was := _fitted_in(g, _pslot)
	side.add_child(_label("Parts for the %s: choose one to try it on the gun" % ArmsDB.SLOT_NAMES[_pslot].to_lower(), UiKit.SMALL, DIM))
	var row := GridContainer.new()   # two columns of rows: a picture, the name in full, where it stands
	row.columns = 2
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	side.add_child(row)
	var opts: Array = [BARE]
	for m in parts:
		if ArmsDB.ATTACHMENTS[m].slot == _pslot:
			opts.append(m)
	# What is on the gun first, then what is owned, then what can be made, then what wants a far land's book
	opts.sort_custom(func(x, y): return _part_rank(x, have, on) < _part_rank(y, have, on))
	for m in opts:
		row.add_child(_part_tile(a, g, m, have, on))
	# The chosen part in full, and what can be done with it
	var m2 := _psel
	if m2 == "":
		foot.add_child(_wrap("Choose a part above to try it: the picture and the measures show the gun with it on. Nothing changes until you press the button that appears here.", UiKit.SMALL, DIM, 540))
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	foot.add_child(head)
	var gc := CenterContainer.new()
	gc.add_child(EmptySocket.new() if m2 == BARE else WGlyph.make(m2, 34))
	head.add_child(gc)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	var acts := HFlowContainer.new()
	acts.add_theme_constant_override("h_separation", 10)
	acts.add_theme_constant_override("v_separation", 6)
	if m2 == BARE:
		hv.add_child(_label("No %s" % ArmsDB.SLOT_NAMES[_pslot].to_lower(), UiKit.LABEL, PALE))
		if was == "":
			hv.add_child(_label("Nothing is fitted here.", UiKit.SMALL, DIM))
		else:
			hv.add_child(_label("Taken off, it goes back with your other parts for this gun.", UiKit.SMALL, DIM))
			foot.add_child(acts)
			acts.add_child(_primary("Take off the %s" % WArms.part_name(a, g, was), func(): _fit(g, was), true, UiKit.LABEL))
		return
	var at2: Dictionary = ArmsDB.ATTACHMENTS[m2]
	var gr2 := WArms.grade_of(a, g, m2)
	var r2 := int(gr2.get("r", 0)) if m2 in have else 0
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	line.add_child(_label(WArms.part_name(a, g, m2), UiKit.LABEL, WArms.GRADES[r2].color))
	if m2 in have:
		var gl := _label(WArms.GRADES[r2].name, UiKit.SMALL, WArms.GRADES[r2].color)
		gl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(gl)
	hv.add_child(line)
	var words := WArms.mods_text(at2.get("mods", {}))
	hv.add_child(_wrap(at2.text + ("  " + words + "." if words != "" else ""), UiKit.SMALL, Color(PALE, 0.8), 470))
	if m2 in have and not gr2.get("t", []).is_empty():
		var tn: Array = []
		for tid in gr2.t:
			tn.append("%s (%s)" % [WArms.TRAITS[tid].name, WArms.TRAITS[tid].text])
		hv.add_child(_wrap("Traits: " + ", ".join(tn), UiKit.SMALL, WArms.GRADES[r2].color, 470))
	foot.add_child(acts)
	if m2 in on:
		acts.add_child(_pill("On the gun now", true))
		acts.add_child(_secondary("Take off the %s" % WArms.part_name(a, g, m2), func(): _fit(g, m2), true, UiKit.LABEL))
	elif m2 in have:
		var fit_t := "Fit the %s" % WArms.part_name(a, g, m2)
		if was != "":
			fit_t += " in place of the %s" % WArms.part_name(a, g, was)
		acts.add_child(_primary(fit_t, func(): _fit(g, m2), true, UiKit.LABEL))
	elif WArms.part_needs(m2) != "" and not w.flags.has(WArms.part_needs(m2)):
		# A far part: its land's gun-book teaches it (found in that land's ruins, or bought in its towns)
		foot.add_child(_wrap("Needs %s, found in the ruins of its land or sold in its towns." % Items.iname(WArms.part_needs(m2)), UiKit.SMALL, DIM, 540))
		return
	elif not _arm_open(m2):
		foot.add_child(_wrap("%s. Then an armoury can make it." % _arm_opens_text(m2), UiKit.SMALL, DIM, 540))
		return
	else:
		var c: Dictionary = _acost(WArms.PARTS[m2])
		var armoury := at_armoury()
		var ok: bool = armoury and w.stock_has_all(c)
		acts.add_child(_primary("Make the %s and fit it" % at2.name, func(): _arms_pay(WArms.PARTS[m2], func():
			if not a.parts.has(g):
				a.parts[g] = []
			a.parts[g].append(m2)
			_fit(g, m2, false)), ok, UiKit.LABEL))
		var cl := _cost_line(c)
		cl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		acts.add_child(cl)
		var why := "Parts are made at an armoury." if not armoury else ("Too little of what is in red." if not w.stock_has_all(c) else "")
		if why != "":
			var wl := _label(why, UiKit.SMALL, UiKit.LOSS)
			wl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			acts.add_child(wl)
		return
	# Rework with fittings: to a higher grade, or the same grade again for new traits
	for rr in [1, 2, 3]:
		if rr < r2:
			continue
		var fid: String = WArms.FITTINGS[rr]
		var n: int = w.stock_count(fid)
		if n <= 0 and rr != r2 + 1:
			continue
		var lab := ("Rework for new %s traits" % WArms.GRADES[rr].name) if rr == r2 else ("Rework to %s" % WArms.GRADES[rr].name)
		var b := _secondary("%s  (uses 1 of your %d %s)" % [lab, n, Items.iname(fid)], func(): _rework(g, m2, rr), at_armoury() and n > 0, UiKit.SMALL)
		b.tooltip_text = "Uses one %s: a %s grade with fresh traits." % [Items.iname(fid), WArms.GRADES[rr].name]
		acts.add_child(b)
	# A great one's own fittings, where there are any
	for land in WArms.NAMED:
		var nf: int = w.stock_count("fit_" + land)
		if nf <= 0:
			continue
		var nb := _secondary("Rework to %s  (uses 1 of your %d)" % [WArms.NAMED[land][0], nf], func(): _rework(g, m2, 3, land), at_armoury(), UiKit.SMALL)
		nb.tooltip_text = "Uses one %s: Storied, with the %s trait." % [Items.iname("fit_" + land), WArms.TRAITS[WArms.NAMED[land][1]].name]
		acts.add_child(nb)
	if not at_armoury() and acts.get_child_count() > 1:
		foot.add_child(_label("Parts are reworked at an armoury.", UiKit.SMALL, DIM))


## The order of the parts in a place: none, on the gun, owned, to be made, wanting a book.
func _part_rank(m: String, have: Array, on: Array) -> int:
	if m == BARE:
		return 0
	if m in on:
		return 1
	if m in have:
		return 2
	if (WArms.part_needs(m) != "" and not w.flags.has(WArms.part_needs(m))) or not _arm_open(m):
		return 4
	return 3


## A part, as a row: its picture, its name in full in its grade's colour, and where it stands.
func _part_tile(a: Dictionary, g: String, m: String, have: Array, on: Array) -> Button:
	var pick := m == _psel
	var fitted := m in on or (m == BARE and _fitted_in(g, _pslot) == "")
	var state := ""
	var sc := DIM
	var nm := "None"
	var nc := PALE
	if m == BARE:
		state = "Nothing fitted" if fitted else "Take off"
		sc = GOLD if fitted else DIM
	else:
		var r := int(WArms.grade_of(a, g, m).get("r", 0)) if m in have else 0
		nm = WArms.part_name(a, g, m)
		nc = WArms.GRADES[r].color if m in have else Color(PALE, 0.75)
		if m in on:
			state = "On the gun"
			sc = GOLD
		elif m in have:
			state = "Owned"
			sc = PALE
		elif WArms.part_needs(m) != "" and not w.flags.has(WArms.part_needs(m)):
			state = "Needs a book"
			sc = Color(DIM, 0.7)
		elif not _arm_open(m):
			state = "After beacon %d" % WArms.opens_at(m)
			sc = Color(DIM, 0.7)
		else:
			state = "Make"
			sc = DIM
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = nm + ("\n" + str(ArmsDB.ATTACHMENTS[m].text) if m != BARE else "\nThe place left empty.")
	b.set_meta("action", m)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(GOLD, 0.14) if pick else Color(1, 1, 1, 0.08 if st == "hover" else 0.035)
		sb.border_color = Color(GOLD, 0.9) if pick else (Color(GOLD, 0.45) if fitted else Color(1, 1, 1, 0.1))
		sb.set_border_width_all(2 if pick else 1)
		sb.set_corner_radius_all(5)
		b.add_theme_stylebox_override(st, sb)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 4
	h.offset_right = -8
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var gc := CenterContainer.new()
	gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if m == BARE:
		gc.add_child(EmptySocket.new())
	else:
		var gl := WGlyph.make(m, 32)
		if state == "Needs a book" or state.begins_with("After beacon"):
			gl.modulate.a = 0.45
		gc.add_child(gl)
	h.add_child(gc)
	var nl := _label(nm, UiKit.SMALL, nc)
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long name takes two lines, never cut short
	nl.custom_minimum_size.x = 60
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.size_flags_vertical = Control.SIZE_FILL
	h.add_child(nl)
	var sl := _label(state, UiKit.SMALL, sc)
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sl.size_flags_vertical = Control.SIZE_FILL
	h.add_child(sl)
	b.pressed.connect(func(): _psel = m; _redraw())
	return b


## How well this survivor knows a weapon: the rank, a bar to the next, and what it gives.
func _practice_line(id: String) -> Control:
	var lv: int = w.skills.use_level(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var nm := _label(WSkills.USE_RANKS[lv], 14, GOLD if lv > 0 else DIM)
	nm.custom_minimum_size.x = 80
	row.add_child(nm)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(110, 6)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = 1.0
	bar.value = w.skills.use_progress(id)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = GOLD
	fg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	row.add_child(bar)
	for t in [[WSkills.use_text(lv, id), DIM], ["Rusty since your fall: works as %s" % WSkills.USE_RANKS[w.skills.hand_level(id)] if w.skills.rust.has(id) else "", Color(0.85, 0.45, 0.35)]]:
		if t[0] == "" and row.get_child_count() > 2:
			continue   # no rust: no line for it (the first line always stands, for _shot_line)
		var l := _label(t[0], 13, t[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # wraps beside the bar rather than widening the screen
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 160
		row.add_child(l)
	row.tooltip_text = "You get better with a weapon by using it."
	return row


## What a gun teaches, at ranks 3, 6 and 9: bright once learnt.
func _tech_lines(g: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var got: int = w.skills.techs(g)
	var all: Array = WSkills.TECHNIQUES.get(g, [])
	for i in all.size():
		var known := i < got
		var at: String = WSkills.USE_RANKS[(i + 1) * WSkills.TECH_EVERY]
		box.add_child(_wrap("%s: %s%s" % [all[i][0], all[i][1], "" if known else " (at %s)" % at], 13, GOLD if known else DIM, 540))
	return box


## The hand with this gun's kind (pistols, shotguns, rifles...), grown by shooting any gun of that kind: the rank,
## a bar to the next, and how far shots still wander.
func _shot_line(g: String) -> Control:
	var kind := WSkills.kind_of(g)
	var lv: int = w.skills.shot_level(kind)
	var row := _practice_line("")
	(row.get_child(0) as Label).text = "%s: %s" % [WSkills.KINDS[kind].name if kind != "" else "Hand", WSkills.SHOT_RANKS[lv]]
	(row.get_child(0) as Label).custom_minimum_size.x = 140
	(row.get_child(1) as ProgressBar).value = w.skills.shot_progress(kind)
	(row.get_child(2) as Label).text = WSkills.shot_text(lv, kind)
	var tip := "Hitting with any gun of this kind steadies your hand for all of them, and a little for every other kind."
	if kind != "":
		# Every fifth rank's gift (0.44), marked once it is had
		for gf in WSkills.KIND_GIFTS:
			tip += "\n%s %s (rank %d): %s" % ["✓" if lv >= int(gf[0]) else "·", gf[1], int(gf[0]), gf[2]]
	row.tooltip_text = tip
	return row


## Standing at an armoury, where guns, blades and gun parts are made.
## By a furnace: where ore is smelted and charcoal burned, over time, on the furnace's own screen.
func at_furnace() -> bool:
	return debug_bench or w.furnace_at(w.player.global_position) >= 0


## Whether a recipe can be made where the pilgrim stands: at a bench, a lit cooking station, a furnace, or by hand.
static func made_here(r: Dictionary, bench: bool, fire: bool, furnace: bool) -> bool:
	return (not r.bench or bench) and (not r.get("fire", false) or fire) and (not r.get("furnace", false) or furnace)


## Where a recipe is made, by name.
static func made_at(r: Dictionary) -> String:
	if r.get("furnace", false):
		return "Furnace"
	if r.has("at"):
		return WKitchen.at_text(r)
	return "Workbench" if r.bench else ("Cooking station" if r.get("fire", false) else "By hand")


func at_armoury() -> bool:
	return debug_bench or w.builder.at_station(w.player.global_position, ["armoury"])


## Whether enough beacons have burned in this world for the armoury to make this (WArms.OPENS).
func _arm_open(id: String) -> bool:
	return WBuildTiers.met(w, {"fires": WArms.opens_at(id)})


## When the armoury will make this: "Opens when the second beacon burns".
func _arm_opens_text(id: String) -> String:
	return "Opens when the %s beacon burns" % WBuildTiers.ORDINAL[clampi(WArms.opens_at(id), 0, 9)]


## Whether the fellowship has read what a far arm needs (every other arm is known).
func _arm_known(id: String) -> bool:
	return not WArms.MAKE_NEEDS.has(id) or w.flags.has(WArms.MAKE_NEEDS[id])


## Whether the fellowship has read what a step of work needs.
func _tier_known(t: int) -> bool:
	return not WArms.TIER_NEEDS.has(t) or w.flags.has(WArms.TIER_NEEDS[t])


## Reworks a part with fittings: a new grade and fresh traits. A great one's fittings
## (named: its land) make it storied, with that great one's name and trait.
func _rework(g: String, m: String, r: int, named := "") -> void:
	var fid: String = "fit_" + named if named != "" else WArms.FITTINGS[r]
	if not w.stock_pay({fid: 1}):
		return
	w.arms.grade["%s/%s" % [g, m]] = WArms.roll_grade(r, null, named)
	w.sfx("carve", -4, null, 1.2)
	if r >= 3:
		w.sfx("bell", -10)
	w.rearm()
	_redraw()


## The gun as it is fitted (or with the parts given), turning slowly in a small room of its own.
func _gun_preview(g: String, sz: Vector2, parts = null) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	# Only a picture: it takes no clicks or wheel, so the lists and tabs around it always get them
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.stretch = true
	box.custom_minimum_size = sz
	var vp := SubViewport.new()
	vp.gui_disable_input = true
	vp.size = Vector2i(sz)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 26
	vp.add_child(cam)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.7, 0.6, 0)
	key.light_energy = 2.2
	vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.2, -2.4, 0)
	fill.light_energy = 0.5
	fill.light_color = Color(0.85, 0.8, 1.0)
	vp.add_child(fill)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.48, 0.45)
	e.ambient_light_energy = 1.4
	env.environment = e
	vp.add_child(env)
	var turn := Node3D.new()
	vp.add_child(turn)
	var model: Node3D = w.player.weapon._build(g, parts if parts is Array else Game.mounts_of(g))
	turn.add_child(model)
	# Frame it: the gun lies along z, so look at it from the side
	var aabb := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = (mi as MeshInstance3D).get_aabb()
		bb = (mi as MeshInstance3D).transform * bb
		var p: Node = mi.get_parent()
		while p != model and p is Node3D:
			bb = (p as Node3D).transform * bb
			p = p.get_parent()
		aabb = bb if first else aabb.merge(bb)
		first = false
	model.position = -aabb.get_center()
	var reach := maxf(aabb.size.z, aabb.size.y * 2.5)
	cam.position = Vector3(reach * 1.2, reach * 0.3, 0)
	cam.basis = Basis.looking_at(-cam.position, Vector3.UP)
	turn.rotation.y = -0.35
	var tw := turn.create_tween().set_loops()
	tw.tween_property(turn, "rotation:y", 0.35, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(turn, "rotation:y", -0.35, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return box


## A labelled bar for one measure of a thing.
func _stat(parent: Control, name: String, value: String, frac: float) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var l := _label(name, 14, DIM)
	l.custom_minimum_size.x = 104
	hb.add_child(l)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.value = frac
	bar.custom_minimum_size = Vector2(70, 6)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(GOLD, 0.85)
	fg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	hb.add_child(bar)
	var v := _label(value, 14, PALE)
	v.custom_minimum_size.x = 50
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(v)
	parent.add_child(hb)


## A cost as small pictures with have-and-need counts.
func _cost_line(cost: Dictionary) -> HBoxContainer:
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	for k in cost:
		var have: int = w.stock_count(k)
		var c := HBoxContainer.new()
		c.add_theme_constant_override("separation", 3)
		c.add_child(WGlyph.make(k, 20, false))
		c.add_child(_label("%d/%d" % [mini(have, 999), int(cost[k])], 14, OK_C if have >= int(cost[k]) else NO_C))
		c.tooltip_text = Items.iname(k)
		foot.add_child(c)
	return foot


## Puts a thing on from the pack; what was worn there goes back into the pack.
func _wear(id: String) -> void:
	var slot: String = WArms.WEAR[id].slot
	if w.inv.take(id, 1) < 1:
		return
	var old := str(w.arms.wear.get(slot, ""))
	w.arms.wear[slot] = id
	if slot == "ears":
		w.arms.ears_last = id
	if old != "":
		w.give([[old, 1]])
	w.sfx("carve", -10)
	w.rearm()
	w._armour_hud()
	_redraw()


func _unwear(slot: String) -> void:
	var old := str(w.arms.wear.get(slot, ""))
	if old == "" or not w.inv.room_for(old, 1):
		return
	w.arms.wear.erase(slot)
	if slot == "ears":
		w.arms.ears_last = old
	w.give([[old, 1]])
	w.rearm()
	w._armour_hud()
	_redraw()


# ------------------------------------------------------------------ wear: what you have on, slot by slot

var _wslot := "head"


## The clothing screen: you as you stand, a place for each thing worn, and what can go there:
## worn, in the pack, or made here at a workbench. A land's ward goes on like any other piece.
func _draw_wear() -> void:
	var a: Dictionary = w.arms
	var bench: bool = at_bench()
	var wn := WArms.worn(a)
	var top := HFlowContainer.new()   # many wards wrap to a second row rather than pushing the screen wide
	top.add_theme_constant_override("h_separation", 8)
	top.add_theme_constant_override("v_separation", 6)
	top.add_child(_pill("Workbench" if bench else "Making clothes needs a workbench", bench))
	if wn.guard > 0.0:
		top.add_child(_pill("Turns aside %d%% of harm" % int(round(wn.guard * 100.0)), true))
	for bn in wn.wards:
		top.add_child(_pill("Warded: %s" % str(WTerrain.BIOME_NAMES.get(bn, bn)).trim_prefix("The "), true))
	_body.add_child(top)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	# You, dressed as you are
	var me := VBoxContainer.new()
	me.add_theme_constant_override("separation", 6)
	me.custom_minimum_size.x = 280
	split.add_child(me)
	me.add_child(_figure_preview(Vector2(280, 340)))
	var lines: Array = []
	if wn.speed != 1.0:
		lines.append("Pace %+d%%" % int(round((wn.speed - 1.0) * 100.0)))
	if wn.hunger != 1.0:
		lines.append("Hunger %+d%%" % int(round((wn.hunger - 1.0) * 100.0)))
	if wn.weary != 1.0:
		lines.append("Tiring %+d%%" % int(round((wn.weary - 1.0) * 100.0)))
	if wn.gather != 1.0:
		lines.append("Gathering %+d%%" % int(round((wn.gather - 1.0) * 100.0)))
	if not lines.is_empty():
		me.add_child(_wrap("   ".join(lines), 15, DIM, 280))
	# A place for each thing worn
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 4)
	rail.custom_minimum_size.x = 230
	split.add_child(rail)
	_search_box(rail)
	var q := search_q()
	for sl in WArms.WEAR_SLOTS:
		var on := str(a.wear.get(sl[0], ""))
		var t: String = "%s:  %s" % [sl[1], WArms.WEAR[on].name if on != "" else "nothing"]
		var b := _rail_btn(t, 0, sl[0] == _wslot and q == "", func(): _wslot = sl[0]; _search[_tab] = ""; _redraw())
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override("font_size", 16)
		for st in ["normal", "hover", "pressed"]:
			var sb := b.get_theme_stylebox(st) as StyleBoxFlat
			if sb:
				sb.content_margin_top = 3
				sb.content_margin_bottom = 3
		rail.add_child(b)
	# What can go there
	var grid := _card_grid(400.0)
	split.add_child(grid.get_parent())
	var found := 0
	for id in WArms.WEAR:
		var it: Dictionary = WArms.WEAR[id]
		if (q == "" and it.slot != _wslot) or (q != "" and not search_hit(q, [it.name, str(it.slot).capitalize(), it.get("text", "")])):
			continue
		if it.has("needs") and not w.flags.has(it.needs) and w.inv.count(id) <= 0 and str(a.wear.get(it.slot, "")) != id:
			continue   # taught by a lost book not yet found
		var dark: bool = it.has("lit") and w.lit.size() < int(it.lit) and w.inv.count(id) <= 0 and str(a.wear.get(it.slot, "")) != id
		found += 1
		var sub := _wear_sub(it)
		var told := made_from(str(it.get("text", "")), _acost(it.cost))
		if str(a.wear.get(it.slot, "")) == id:
			grid.add_child(_card(id, it.name, "Worn" + sub, GOLD, {}, "Take off", func(): _unwear(it.slot), true, true, func(): pass, told))
		elif w.inv.count(id) > 0:
			grid.add_child(_card(id, it.name, "In your pack" + sub, PALE, {}, "Wear", func(): _wear(id), true, false, func(): pass, told))
		elif dark:
			# (weave: made once the beacons are lit so far; until then only taken from the dead)
			grid.add_child(_card(id, it.name, "Opens with the %s beacon, or take one from the dead" % ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth"][clampi(int(it.lit) - 1, 0, 8)] + sub, Color(DIM, 0.6), {}, "Make", func(): pass, false, false, func(): pass, str(it.get("text", ""))))
		else:
			var c: Dictionary = _acost(it.cost)
			var here: bool = at_armoury() if it.get("armoury", false) else bench
			grid.add_child(_card(id, it.name, ("Not made" if here or not it.get("armoury", false) else "Not made: make it at an armoury") + sub, Color(DIM, 0.8), c, "Make", func(): _arms_pay(it.cost, func(): w.give([[id, 1]])), here and w.stock_has_all(c), false, func(): pass, str(it.get("text", ""))))
	if found == 0 and q != "":
		_no_match(grid)


## What a thing is, and what it is made from (shown on worn and carried clothes, whose card has no cost).
static func made_from(text: String, cost: Dictionary) -> String:
	var parts: Array = []
	for k in cost:
		parts.append("%d %s" % [int(cost[k]), Items.iname(k)])
	if parts.is_empty():
		return text
	return (text + " " if text != "" else "") + "Made from " + ", ".join(parts) + "."


## A worn thing's gifts in a few words.
func _wear_sub(it: Dictionary) -> String:
	var bits: Array = []
	if float(it.get("guard", 0.0)) > 0.0:
		bits.append("guard %d%%" % int(round(float(it.guard) * 100.0)))
	if it.has("ward"):
		bits.append("ward")
	match str(it.get("weave", "")):
		"vest", "helmet":
			bits.append("stops pistol rounds")
		"plated":
			bits.append("stops rifle rounds on the plates")
	if it.has("ears"):
		bits.append("hearing %d%%" % int(round(float(it.ears.protect) * 100.0)))
	if float(it.get("warm", 0.0)) >= 1.0:
		bits.append("warm")
	for k in [["speed", "pace"], ["hunger", "hunger"], ["weary", "tiring"], ["gather", "gathering"]]:
		if it.has(k[0]):
			bits.append("%s %+d%%" % [k[1], int(round((float(it[k[0]]) - 1.0) * 100.0))])
	return ("  ·  " + ", ".join(bits)) if not bits.is_empty() else ""


## You as you stand now, turning slowly, in what you wear.
func _figure_preview(sz: Vector2) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	# Only a picture: it takes no clicks or wheel, so the lists and tabs around it always get them
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.stretch = true
	box.custom_minimum_size = sz
	var vp := SubViewport.new()
	vp.gui_disable_input = true
	vp.size = Vector2i(sz)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 1.05, 4.1)
	vp.add_child(cam)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.6, 0.5, 0)
	key.light_energy = 2.0
	vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.2, -2.4, 0)
	fill.light_energy = 0.6
	vp.add_child(fill)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.48, 0.45)
	e.ambient_light_energy = 1.3
	env.environment = e
	vp.add_child(env)
	var fig := Figure.new().setup(Game.shown_look())
	fig.rotation.y = 0.5
	vp.add_child(fig)
	var tw := fig.create_tween().set_loops()
	tw.tween_property(fig, "rotation:y", 0.5 + TAU, 14.0).from(0.5)
	return box

## The trials' own words name fixed keys; in the waste the keys are whatever was set.
func _waste_text(t: String) -> String:
	return t.replace("with G", "with [%s]" % Game.key_text("grenade")).replace("with T", "with [%s]" % Game.key_text("gadget"))


## Fits a part, or takes it off. One part to each place on the gun.
func _fit(g: String, m: String, redraw := true) -> void:
	var a: Dictionary = w.arms
	var on: Array = a.mounts.get(g, []).duplicate()
	if m in on:
		on.erase(m)
	else:
		on = on.filter(func(x): return ArmsDB.ATTACHMENTS[x].slot != ArmsDB.ATTACHMENTS[m].slot)
		on.append(m)
	a.mounts[g] = on
	if redraw:
		w.rearm()
		_redraw()


func _slot_grid(bag: Inventory, cb: Callable, cols := 6, sel := -1, kinds: Array = [], tile_w := 150, from := 0, upto := -1) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	if upto < 0:
		upto = bag.general_size()   # the pouch, if any, is drawn on its own
	for i in range(from, upto):
		var s = bag.slots[i]
		var b := Button.new()
		var square := tile_w <= 96
		b.custom_minimum_size = Vector2(tile_w, tile_w if square else 54)
		b.focus_mode = Control.FOCUS_NONE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.035)
		sb.border_color = Color(1, 1, 1, 0.07)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6 if square else 3)
		if s != null and square:
			# A square slot: the thing's picture large, its count in the corner
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.tooltip_text = "%s\n%s" % [Items.iname(s.id), Items.info(s.id).text]
			var gl := WGlyph.make(s.id, int(tile_w * 0.78), false)
			gl.position = Vector2(tile_w * 0.11, tile_w * 0.07)
			gl.size = Vector2(tile_w * 0.78, tile_w * 0.78)
			b.add_child(gl)
			if int(s.n) > 1:
				var cnt := _label(str(int(s.n)), 15, PALE)
				cnt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
				cnt.offset_left = -50
				cnt.offset_top = -24
				cnt.offset_right = -6
				cnt.offset_bottom = -3
				cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				cnt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
				cnt.add_theme_constant_override("outline_size", 4)
				cnt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
				b.add_child(cnt)
			# A thin line of the thing's colour along the foot
			sb.border_color = Color(Items.info(s.id).color, 0.35)
			if not kinds.is_empty() and not Items.info(s.id).kind in kinds:
				b.modulate.a = 0.22
		elif s != null:
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.tooltip_text = "%s\n%s" % [Items.iname(s.id), Items.info(s.id).text]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			row.offset_left = 8
			row.offset_right = -6
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ic := _icon(s.id, 34)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(ic)
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", -2)
			col.alignment = BoxContainer.ALIGNMENT_CENTER
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var nm := _label(Items.iname(s.id), 15, PALE)
			nm.clip_text = true
			nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			col.add_child(nm)
			col.add_child(_label("× %d" % int(s.n), 14, DIM))
			row.add_child(col)
			b.add_child(row)
			if not kinds.is_empty() and not Items.info(s.id).kind in kinds:
				b.modulate.a = 0.22
		if i == sel and s != null:
			sb.bg_color = Color(GOLD, 0.14)
			sb.border_color = GOLD
		b.add_theme_stylebox_override("normal", sb)
		var hs := sb.duplicate()
		hs.bg_color = Color(1, 1, 1, 0.1) if i != sel else Color(GOLD, 0.2)
		b.add_theme_stylebox_override("hover", hs)
		b.add_theme_stylebox_override("pressed", hs)
		var idx := i
		# A right click acts at once; a left click acts when it lets go, so a press can become a drag
		b.gui_input.connect(func(ev):
			if not ev is InputEventMouseButton:
				return
			if ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				cb.call(idx, true)
			elif ev.button_index == MOUSE_BUTTON_LEFT:
				if ev.pressed:
					b.set_meta("down", true)
				elif b.get_meta("down", false):
					b.set_meta("down", false)
					cb.call(idx, ev.shift_pressed))
		# Drag a thing onto the other side to move it there, or onto another place in the pack to swap
		b.set_drag_forwarding(func(_at):
			if bag.slots[idx] == null:
				return null
			b.set_meta("down", false)
			var pv := WGlyph.make(bag.slots[idx].id, 56, false)
			pv.size = Vector2(56, 56)
			b.set_drag_preview(pv)
			return {"slot_drag": true, "grid": g.get_instance_id(), "bag": bag.get_instance_id(), "i": idx, "cb": cb},
			func(_at, d): return d is Dictionary and d.has("slot_drag"),
			func(_at, d): _slot_dropped(d, g, bag, idx))
		g.add_child(b)
	return g


## The quickslots' key names: 7, 8, 9 and G (as bound).
func _quick_key(q: int) -> String:
	return Game.key_text("slot_%d" % (q + 7)) if q < 3 else Game.key_text("grenade")


## What a quickslot's key does while nothing is on it.
const QUICK_EMPTY := ["Milk", "Claw", "Censer", "Grenade"]

## The quickslots under the pack (keys 7, 8, 9 and G): drag a stack from the pack onto one and it leaves the pack,
## for its key to use or throw. Right click one to put it back in the pack.
func _quick_row() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 10)
	hh.add_child(_sub("Quickslots"))
	var hint := _label("drag food, medicine, drink, smokes or grenades here; they leave the pack", UiKit.SMALL, DIM)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.modulate.a = 0.7
	hh.add_child(hint)
	v.add_child(hh)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for q in Inventory.QUICK:
		var qi := q
		var s = w.inv.quick[q]
		var b := Button.new()
		b.custom_minimum_size = Vector2(86, 86)
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = ("%s on key %s. Click to put it back in the pack." % [Items.iname(s.id), _quick_key(q)]) if s != null \
			else ("Key %s: %s while this is empty. Drag something here from the pack." % [_quick_key(q), QUICK_EMPTY[q]])
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.04)
		sb.border_color = Color(GOLD, 0.5) if s != null else Color(1, 1, 1, 0.14)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		b.add_theme_stylebox_override("normal", sb)
		var hs := sb.duplicate()
		hs.bg_color = Color(1, 1, 1, 0.1)
		b.add_theme_stylebox_override("hover", hs)
		b.add_theme_stylebox_override("pressed", hs)
		b.add_theme_stylebox_override("focus", hs)
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 0)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var key := _label(_quick_key(q), 13, DIM)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(key)
		if s != null:
			var ic := _icon(s.id, 36)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(ic)
			var nl := _label("%s × %d" % [Items.iname(s.id), int(s.n)], 13, PALE)
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nl.clip_text = true
			nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nl.custom_minimum_size.x = 80
			col.add_child(nl)
		else:
			var el := _label(QUICK_EMPTY[q], 14, Color(DIM, 0.6))
			el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(el)
		b.add_child(col)
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				_quick_back(qi))
		b.pressed.connect(func(): _quick_back(qi))
		b.set_drag_forwarding(func(_at): return null,
			func(_at, d): return d is Dictionary and d.has("slot_drag") and int(d.get("bag", 0)) == w.inv.get_instance_id(),
			func(_at, d): _quick_dropped(qi, int(d.i)))
		row.add_child(b)
	v.add_child(row)
	return v


func _quick_dropped(q: int, i: int) -> void:
	var s = w.inv.slots[i] if i >= 0 and i < w.inv.slots.size() else null
	if s == null:
		return
	if not Inventory.quick_fits(s.id):
		w.hud.notify("Only food, medicine, drink, smokes and grenades go on the quickslots.")
		return
	w.inv.quick_put(q, i)
	_sel = -1
	w.sfx("cloth", -12)
	_redraw()


func _quick_back(q: int) -> void:
	if w.inv.quick[q] == null:
		return
	if not w.inv.quick_back(q):
		w.hud.notify("No room in the pack for it.")
		return
	_redraw()


func _slot_dropped(d: Dictionary, g: GridContainer, bag: Inventory, to: int) -> void:
	if int(d.grid) == g.get_instance_id() or (bag == w.inv and int(d.get("bag", 0)) == w.inv.get_instance_id()):
		# Within the pack (its pouch too): the places swap, if each thing may lie where it goes
		if bag == w.inv and int(d.i) != to:
			var a = w.inv.slots[int(d.i)]
			var b = w.inv.slots[to]
			if (a != null and not w.inv.fits(to, a.id)) or (b != null and not w.inv.fits(int(d.i), b.id)):
				w.hud.notify("The pouch keeps only smokes, matches and lighters.")
				return
			w.inv.slots[int(d.i)] = b
			w.inv.slots[to] = a
			w.inv.changed.emit()
		return
	(d.cb as Callable).call(int(d.i), false)


func _pack_click(i: int, right: bool) -> void:
	_toss_armed = -1
	var s = w.inv.slots[i]
	if s == null:
		_sel = -1
		_redraw()
		return
	if right:
		# The quick use: eat it, use it, or put it on. Nothing is dropped by accident.
		var kind: String = Items.info(s.id).kind
		if kind in ["food", "medicine", "boat", "book", "brew", "spirit", "smoke"]:
			_use_item(i)
			return
		if kind == "wear":
			_wear(s.id)
			_sel = -1
			_redraw()
			return
	_sel = i
	_redraw()


var _rsel := -1
var _rhere := false   ## the chosen recipe can be made where you stand


const MAKE_GROUPS := [["all", "All"], ["heal", "Healing"], ["food", "Food"], ["ammo", "Ammunition"], ["tool", "Tools"], ["material", "Materials"]]
var _rcat := "all"


func _make_group(r: Dictionary) -> String:
	match str(Items.info(r.id).kind):
		"medicine", "aid":
			return "heal"
		"food", "seed":
			return "food"
		"ammo":
			return "ammo"
		"tool", "boat":
			return "tool"
	return "material"


## At a cooking station (and no workbench near), only the station's own list: what is cooked.
## A group of things to make, by name ("heal" is "Healing").
static func _group_name(g: String) -> String:
	for mg in MAKE_GROUPS:
		if mg[0] == g:
			return mg[1]
	return g


static func station_shows(r: Dictionary, bench: bool, at_pot: bool, furnace := false) -> bool:
	return bench or not at_pot or r.get("fire", false) or (furnace and r.get("furnace", false))


func _draw_craft() -> void:
	var bench: bool = at_bench()
	var pot: int = w.builder.near_pid(w.player.global_position, "cookpot", 5.0)
	var fire: bool = (pot >= 0 and w.burning(pot)) or w.settlement_at(w.player.global_position) != ""
	var furnace: bool = at_furnace()
	var chests: int = w.base_chests().size()
	_kitchen = kitchen_here()
	# Where you stand, at a glance
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(_pill("Workbench", bench))
	top.add_child(_pill(WKitchen.station_name(_kitchen) if fire and _kitchen != "cookpot" else "Cooking station", fire))
	top.add_child(_pill("Furnace", furnace))
	if furnace:
		top.add_child(_chip("Open the furnace", false, func(): open_furnace()))
	if chests > 0:
		top.add_child(_pill("%d chest%s in reach" % [chests, "" if chests == 1 else "s"], true))
	if w.trades.trade == "":
		top.add_child(_chip("No trade yet: choose one", true, func(): open_trade()))
	# The search sits on this row here: the groups below have no room to spare beside a cooking station
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	_search_box(top)
	_body.add_child(top)
	if pot >= 0:
		_body.add_child(_fuel_row(pot))
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	# The groups, down the left
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 4 if pot < 0 else 0)
	rail.custom_minimum_size.x = 170
	split.add_child(rail)
	var q := search_q()
	var shown: Array = []
	var ready_in := {}
	for i in Items.RECIPES.size():
		var r: Dictionary = Items.RECIPES[i]
		if (r.has("needs") and not w.flags.has(r.needs)) or (r.has("fires") and not w.has_verb(int(r.fires))):
			continue
		if not station_shows(r, bench, pot >= 0, furnace):
			continue
		var here: bool = made_here(r, bench, fire, false) and w.trades.can_make(r) and (not r.get("fire", false) or WKitchen.can_cook(_kitchen, r))
		var ok: bool = here and w.stock_has_all(w.trades.recipe_cost(r))
		var grp := _make_group(r)
		if ok:
			ready_in[grp] = int(ready_in.get(grp, 0)) + 1
			ready_in["all"] = int(ready_in.get("all", 0)) + 1
		if (q == "" and (_rcat == "all" or grp == _rcat)) or (q != "" and search_hit(q, [Items.iname(r.id), _group_name(grp), Items.info(r.id).get("text", "")])):
			shown.append([i, here, ok])
	for g in MAKE_GROUPS:
		rail.add_child(_rail_btn(g[1], int(ready_in.get(g[0], 0)), g[0] == _rcat and q == "", func(): _rcat = g[0]; _rsel = -1; _search[_tab] = ""; _redraw()))
	# Ready to make first, then what is here but short, then what needs another place
	shown.sort_custom(func(a, b): return (2 if a[2] else (1 if a[1] else 0)) > (2 if b[2] else (1 if b[1] else 0)))
	var sc := ScrollContainer.new()
	# The fuel row of a cooking station takes its height from the list, so the frame keeps its size
	sc.custom_minimum_size = Vector2(560, 470 if pot < 0 else 412)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	var chosen = null
	if q != "" and not shown.is_empty() and not shown.any(func(rw): return rw[0] == _rsel):
		_rsel = shown[0][0]   # what was chosen is not in the list the search left
	for row in shown:
		if _rsel == -1:
			_rsel = row[0]
		if row[0] == _rsel:
			chosen = row
		grid.add_child(_recipe_card(row[0], row[1], row[2]))
	if shown.is_empty() and q != "":
		_no_match(grid)
	var side := _side_panel(split)
	side.custom_minimum_size.x = 250
	_rhere = false
	if chosen == null:
		side.add_child(_wrap("Nothing here to make." if shown.is_empty() else "Choose something to make.", 18, DIM, 220))
		return
	_rhere = chosen[1]
	var rr: Dictionary = Items.RECIPES[chosen[0]]
	var cost2: Dictionary = w.trades.recipe_cost(rr)
	var n: int = int(rr.n) + w.skills.make_bonus(rr.id) + w.trades.bonus(rr)
	side.add_child(_icon(rr.id, 72))
	side.add_child(_label(Items.iname(rr.id) + ("" if n == 1 else "  × %d" % n), 23, PALE))
	side.add_child(_label("You have %d" % w.stock_count(rr.id), 15, DIM))
	side.add_child(_wrap(Items.info(rr.id).text, 16, Color(PALE, 0.85), 220))
	side.add_child(_gap(4))
	for k in cost2:
		var have: int = w.stock_count(k)
		var need := int(cost2[k])
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		line.add_child(_icon(k, 26))
		var nm := _label(Items.iname(k), 16, PALE)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(nm)
		line.add_child(_label("%d / %d" % [mini(have, 9999), need], 16, OK_C if have >= need else NO_C))
		side.add_child(line)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(fill)
	if not w.trades.can_make(rr):
		side.add_child(_wrap("Only a %s can make this. Ask a friend who keeps that trade." % w.trades.tname(rr.trade).to_lower(), 17, NO_C, 220))
		return
	if not chosen[1]:
		if rr.get("furnace", false):
			side.add_child(_wrap("Smelted at a furnace, and it takes time. Work the furnace to begin.", 17, NO_C, 220))
			if furnace:
				side.add_child(_secondary("Open the furnace", func(): open_furnace()))
			return
		if fire and rr.get("fire", false):
			side.add_child(_wrap("Not at a %s. Cooked at a %s." % [WKitchen.station_name(_kitchen).to_lower(), (WKitchen.at_text(rr) if rr.has("at") else _ways_at(WKitchen.way_of(rr))).to_lower()], 17, NO_C, 220))
			return
		side.add_child(_wrap("Made at a %s." % made_at(rr).to_lower(), 17, NO_C, 220))
		return
	var most := 99
	for k in cost2:
		most = mini(most, w.stock_count(k) / maxi(1, int(cost2[k])))
	var way := WKitchen.way_of(rr)
	if way != "":
		# Cooked by hand (0.51): the grade is the cook's; left to itself it comes out Rough
		var best := WKitchen.cap(_kitchen, way)
		side.add_child(_wrap("%s, %s. The best it can be here: %s." % [WKitchen.station_name(_kitchen), str(WKitchen.WAYS[way].name).to_lower(), WKitchen.GRADE_NAMES[best]], 15, GOLD if best == WKitchen.FINE else DIM, 220))
		var lots := mini(most, WKitchen.BATCH)
		side.add_child(_primary("Cook by hand   [Enter]", func(): open_cook(rr, 1), most >= 1))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var bl := _secondary("Cook %d at once" % maxi(2, lots), func(): open_cook(rr, lots), lots >= 2)
		var bq := _secondary("Leave it (Rough)", func(): _make(rr, most), most >= 1)
		bq.tooltip_text = "Leave all %d on the fire to cook themselves: they come out Rough." % most
		for b in [bl, bq]:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b)
		side.add_child(row)
		return
	var b1 := _primary("Make   [Enter]", func(): _make(rr), most >= 1)
	side.add_child(b1)
	var more := HBoxContainer.new()
	more.add_theme_constant_override("separation", 8)
	var b5 := _secondary("Make 5", func(): _make(rr, 5), most >= 5)
	var ba := _secondary("Make all (%d)" % most if most >= 2 else "Make all", func(): _make(rr, most), most >= 2)
	for b in [b5, ba]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.add_child(b)
	side.add_child(more)


const OK_C := Color(0.6, 0.85, 0.55)
const NO_C := Color(0.9, 0.48, 0.4)


## One thing that can be made: its picture, its name, what it takes, and a button to make it.
func _recipe_card(i: int, here: bool, ok: bool) -> PanelContainer:
	var r: Dictionary = Items.RECIPES[i]
	var on := i == _rsel
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(272, 0)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(GOLD, 0.1) if on else Color(1, 1, 1, 0.045)
	sb.border_color = Color(GOLD, 0.85) if on else Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", sb)
	card.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_rsel = i
			_redraw())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := WGlyph.make(r.id, 46)
	g.dim = not here
	head.add_child(g)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n: int = int(r.n) + w.skills.make_bonus(r.id) + w.trades.bonus(r)
	hv.add_child(_label(Items.iname(r.id) + ("" if n == 1 else "  × %d" % n), 17, PALE if here else DIM))
	var where := made_at(r)
	if r.has("trade"):
		where = "%s's work%s · %s" % [w.trades.tname(r.trade), " (x%d without it)" % WTrades.OPEN_MULT if w.trades.dear(r) else "", where]
	hv.add_child(_label(where, 13, Color(DIM, 0.85) if here else NO_C))
	head.add_child(hv)
	v.add_child(head)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cost: Dictionary = w.trades.recipe_cost(r)
	for k in cost:
		var have: int = w.stock_count(k)
		var c := HBoxContainer.new()
		c.add_theme_constant_override("separation", 3)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(WGlyph.make(k, 20, false))
		c.add_child(_label(str(cost[k]), 15, OK_C if have >= int(cost[k]) else NO_C))
		c.tooltip_text = Items.iname(k)
		foot.add_child(c)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(fill)
	if here:
		var mb := _primary("Cook" if WKitchen.way_of(r) != "" else "Make", func(): _rsel = i; _make_or_cook(r), ok, 15)
		mb.custom_minimum_size = Vector2(72, 0)
		foot.add_child(mb)
	v.add_child(foot)
	return card


## A small rounded mark of a place: lit when you are at it.
func _pill(t: String, on: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(OK_C, 0.12) if on else Color(1, 1, 1, 0.04)
	sb.border_color = Color(OK_C, 0.5) if on else Color(1, 1, 1, 0.1)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(_label(("●  " if on else "○  ") + t, 15, OK_C if on else DIM))
	return p


## A group in a left-hand rail, with how many are ready in it.
func _rail_btn(t: String, n: int, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", GOLD if on else PALE)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(GOLD, 0.12) if on else Color(1, 1, 1, 0.06 if st == "hover" else 0.0)
		sb.border_color = GOLD if on else Color(0, 0, 0, 0)
		sb.border_width_left = 3
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 12
		sb.content_margin_top = 7
		sb.content_margin_bottom = 7
		b.add_theme_stylebox_override(st, sb)
	if n > 0:
		var k := _label(str(n), 14, OK_C)
		k.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		k.offset_left = -40
		k.offset_right = -10
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# A longer word on the right ("Adds to stacks in the chest") grows leftward, not out past the button's edge
		k.ready.connect(func(): k.offset_left = -12 - maxf(148.0, k.get_combined_minimum_size().x))
		b.add_child(k)
	b.pressed.connect(cb)
	return b


## The main thing to do: a filled gold button. Greyed when it cannot be done.
func _primary(t: String, cb: Callable, enabled := true, size := 18) -> Button:
	var b := Button.new()
	b.text = t
	b.disabled = not enabled
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(0.1, 0.08, 0.05))
	b.add_theme_color_override("font_hover_color", Color(0.05, 0.04, 0.02))
	b.add_theme_color_override("font_pressed_color", Color(0.05, 0.04, 0.02))
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.5))
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": GOLD, "hover": GOLD.lightened(0.15), "pressed": GOLD.darkened(0.15), "disabled": Color(1, 1, 1, 0.06)}[st]
		sb.set_corner_radius_all(5)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	return b


## A lesser thing to do: outlined.
func _secondary(t: String, cb: Callable, enabled := true, size := 16) -> Button:
	var b := Button.new()
	b.text = t
	b.disabled = not enabled
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", PALE)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.4))
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.1 if st == "hover" else 0.03)
		sb.border_color = Color(GOLD, 0.6) if st != "disabled" else Color(1, 1, 1, 0.08)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(5)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 5
		sb.content_margin_bottom = 5
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	return b


func _make(r: Dictionary, times := 1) -> void:
	if not w.trades.can_make(r):
		return
	var made := 0
	for t in times:
		if not w.stock_pay(w.trades.recipe_cost(r)):
			break
		made += 1
	if made == 0:
		w.sfx("deny", -8)
		return
	w.sfx("carve", -6)
	# A dish left to cook itself comes out Rough (cooked by hand, it is graded: open_cook)
	var out: String = WKitchen.qid(str(r.id), WKitchen.UNWATCHED) if WKitchen.way_of(r) != "" else str(r.id)
	w.give([[out, (int(r.n) + w.skills.make_bonus(r.id) + w.trades.bonus(r)) * made]])
	for t in made:
		w.award("make")
	if r.get("fire", false):
		w.quests.home_deed("cook", made, str(r.id))   # (the home tales: a hot meal cooked)
	_redraw()


# ------------------------------------------------------------------ cooking by hand (0.51)

var _kitchen := "cookpot"   ## the kitchen the pilgrim stands at, as the craft list last saw it
var _cook_r: Dictionary = {}
var _cook_lots := 1
var _cook_paid := false
var _cook_view: WCookView = null
var cooked := 0   ## dishes cooked by hand (a testing aid)


## E at a kitchen (0.52): its own screen, the dishes it cooks, each a click from the fire. The whole craft
## list stays in the pack's Make tab.
func open_kitchen() -> void:
	_kitchen = kitchen_here()
	_open("kitchen")


func _draw_kitchen() -> void:
	_clear()
	_kitchen = kitchen_here()
	var pid: int = w.builder.near_pid(w.player.global_position, "cookpot", 5.0)
	var lit: bool = (pid >= 0 and w.burning(pid)) or (pid < 0 and w.settlement_at(w.player.global_position) != "")
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(_title(WKitchen.station_name(_kitchen)))
	var ways: Dictionary = WKitchen.STATIONS[_kitchen].ways
	for way in ways:
		top.add_child(_pill("%s: to %s" % [WKitchen.WAYS[way].name, WKitchen.GRADE_NAMES[int(ways[way])]], int(ways[way]) == WKitchen.FINE))
	_body.add_child(top)
	_close_and_rule(top)
	if pid >= 0 and w.pieces.has(pid) and w.pieces[pid].kind != "far_hearth":
		_body.add_child(_fuel_row(pid))
	if not lit:
		_body.add_child(_wrap("The fire is out. Add wood to cook.", 18, NO_C, 900))
	_body.add_child(_wrap("Choose a dish and cook it by hand: keep the heat in its band, turn or stir it, take it off when it is done. The better it is cooked, the more it does.", 16, DIM, 1000))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1060, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	var rows: Array = []
	for r in Items.RECIPES:
		if WKitchen.way_of(r) == "" or (r.has("needs") and not w.flags.has(r.needs)) or (r.has("fires") and not w.has_verb(int(r.fires))):
			continue
		var here: bool = WKitchen.can_cook(_kitchen, r) and w.trades.can_make(r)
		var ok: bool = here and lit and w.stock_has_all(w.trades.recipe_cost(r))
		rows.append([r, here, ok])
	rows.sort_custom(func(a, b): return (2 if a[2] else (1 if a[1] else 0)) > (2 if b[2] else (1 if b[1] else 0)))
	for row in rows:
		grid.add_child(_dish_card(row[0], row[1], row[2]))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	foot.add_child(_secondary("Everything you can make", func(): open_inventory("craft")))
	_body.add_child(foot)


## One dish at a kitchen: what it takes, the best it can be here, and Cook (or where it is cooked instead).
func _dish_card(r: Dictionary, here: bool, ok: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(340, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.045)
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var g := WGlyph.make(str(r.id), 46)
	g.dim = not here
	head.add_child(g)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n: int = int(r.n) + w.skills.make_bonus(r.id) + w.trades.bonus(r)
	hv.add_child(_label(Items.iname(r.id) + ("" if n == 1 else "  × %d" % n), 17, PALE if here else DIM))
	var way := WKitchen.way_of(r)
	if here:
		var best := WKitchen.cap(_kitchen, way)
		hv.add_child(_label("%s · best here: %s" % [WKitchen.WAYS[way].name, WKitchen.GRADE_NAMES[best]], 13, GOLD if best == WKitchen.FINE else DIM))
	elif not w.trades.can_make(r):
		hv.add_child(_label("Only a %s can cook this" % w.trades.tname(r.trade).to_lower(), 13, NO_C))
	else:
		hv.add_child(_label("Cooked at a %s" % (WKitchen.at_text(r) if r.has("at") else _ways_at(way)).to_lower(), 13, NO_C))
	head.add_child(hv)
	v.add_child(head)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	var cost: Dictionary = w.trades.recipe_cost(r)
	for k in cost:
		var c := HBoxContainer.new()
		c.add_theme_constant_override("separation", 3)
		c.add_child(WGlyph.make(k, 20, false))
		c.add_child(_label(str(cost[k]), 15, OK_C if w.stock_count(k) >= int(cost[k]) else NO_C))
		c.tooltip_text = Items.iname(k)
		foot.add_child(c)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(fill)
	if here:
		var most := _cook_most(r)
		if most >= 2:
			foot.add_child(_secondary("× %d" % mini(most, WKitchen.BATCH), func(): open_cook(r, mini(most, WKitchen.BATCH)), ok, 15))
		foot.add_child(_primary("Cook", func(): open_cook(r, 1), ok, 15))
	v.add_child(foot)
	return card


## The kitchen where the pilgrim stands: the nearest cooking piece, or a town's fire ("town").
func kitchen_here() -> String:
	var pid: int = w.builder.near_pid(w.player.global_position, "cookpot", 5.0)
	if pid >= 0 and w.pieces.has(pid):
		var k := str(w.pieces[pid].kind)
		return k if WKitchen.STATIONS.has(k) else "cookpot"
	return "town" if w.settlement_at(w.player.global_position) != "" else "cookpot"


## The kitchens that cook a way, by name: "Cooking Station, Iron Stove or Long-Hearth".
static func _ways_at(way: String) -> String:
	var at := []
	for k in WKitchen.KINDS:
		if (WKitchen.STATIONS[k].ways as Dictionary).has(way):
			at.append(WKitchen.station_name(k))
	return " or ".join(at)


func _make_or_cook(r: Dictionary) -> void:
	if WKitchen.way_of(r) != "":
		open_cook(r, 1)
	else:
		_make(r)


## A dish to cook by hand, lots of it at once (a pot or an oven takes four).
func open_cook(r: Dictionary, lots := 1) -> void:
	if not w.trades.can_make(r) or not w.stock_has_all(w.trades.recipe_cost(r)):
		w.sfx("deny", -8)
		return
	_cook_r = r
	_cook_lots = clampi(lots, 1, WKitchen.BATCH)
	_cook_paid = false
	_kitchen = kitchen_here()
	_cook_view = null
	_open("cook")


func _draw_cook() -> void:
	_clear()
	if _cook_r.is_empty():
		return
	var r := _cook_r
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var lot_n: int = (int(r.n) + w.skills.make_bonus(r.id) + w.trades.bonus(r)) * _cook_lots
	top.add_child(_title("%s%s" % [Items.iname(r.id), "" if lot_n == 1 else "  × %d" % lot_n]))
	top.add_child(_pill(WKitchen.station_name(_kitchen), true))
	if w.trades.trade == "cook":
		top.add_child(_pill("A cook's eye: more room for error", true))
	_body.add_child(top)
	var run := WKitchen.Run.new(str(r.id), WKitchen.way_of(r), _kitchen, _cook_lots, w.trades.trade == "cook")
	var v := WCookView.new()
	v.ui = self
	v.run = run
	v.on_put = func() -> bool: return _cook_pay()
	v.on_done = func(): _cook_done(run)
	v.on_again = func(ask: bool) -> bool:
		var can: bool = w.stock_has_all(w.trades.recipe_cost(r))
		if not ask and can:
			open_cook(r, mini(_cook_lots, _cook_most(r)))
		return can
	v.on_back = func(): open_kitchen()
	_cook_view = v
	_body.add_child(v)


func _cook_most(r: Dictionary) -> int:
	var cost: Dictionary = w.trades.recipe_cost(r)
	var most := 99
	for k in cost:
		most = mini(most, w.stock_count(k) / maxi(1, int(cost[k])))
	return most


## The dish goes on the fire: its makings, for every lot, are paid now.
func _cook_pay() -> bool:
	if _cook_paid:
		return true
	var cost: Dictionary = w.trades.recipe_cost(_cook_r)
	var all := {}
	for k in cost:
		all[k] = int(cost[k]) * _cook_lots
	if not w.stock_pay(all):
		w.sfx("deny", -8)
		w.hud.notify("You no longer have what it takes.")
		return false
	_cook_paid = true
	return true


## Judged: the dish, of its grade, into the pack.
func _cook_done(run: WKitchen.Run) -> void:
	if not _cook_paid:
		return
	_cook_paid = false
	var r := _cook_r
	var id := WKitchen.qid(str(r.id), run.grade)
	var n: int = (int(r.n) + w.skills.make_bonus(r.id) + w.trades.bonus(r)) * _cook_lots
	w.give([[id, n]])
	cooked += 1
	for t in _cook_lots:
		w.award("make")
	w.quests.home_deed("cook", _cook_lots, str(r.id))   # (the home tales: a hot meal cooked)
	w.sfx("deny" if run.grade == WKitchen.BURNT else "carve", -10)
	w.hud.notify("%s × %d." % [Items.iname(id), n])


# ------------------------------------------------------------------ chests, crates and satchels

func open_container(id: String) -> void:
	_cont_id = id
	_open("container")


func container_changed(id: String) -> void:
	if _panel_name == "container" and id == _cont_id:
		if not w.containers.has(id):
			close_all()
		elif get_viewport().gui_get_focus_owner() is LineEdit:
			_redraw_after_typing = true   # do not pull the name field away mid-word
		else:
			_redraw()


var _redraw_after_typing := false


func _draw_container() -> void:
	_clear()
	if not w.containers.has(_cont_id):
		_body.add_child(_label("...", 20, DIM))
		return
	var name := "Chest" if _cont_id.begins_with("p") else ("Satchel" if _cont_id.begins_with("s") else "Searched")
	var town := WTowns.coffer_town(_cont_id)
	if town != "":
		name = "Coffer"
	var cpid := int(_cont_id.substr(1)) if _cont_id.begins_with("p") else -1
	if cpid >= 0 and str(w.pieces.get(cpid, {}).get("name", "")) != "":
		name = str(w.pieces[cpid].name)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	top.add_child(_title(name))
	if cpid >= 0 and w.pieces.has(cpid) and WBuilder.acts(w.pieces[cpid].kind) == "chest":
		# A chest may be named, and the name shows above it
		var field := LineEdit.new()
		field.text = str(w.pieces[cpid].get("name", ""))
		field.placeholder_text = "Name this chest"
		field.max_length = 24
		field.custom_minimum_size = Vector2(260, 0)
		field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		field.add_theme_font_size_override("font_size", 17)
		top.add_child(field)
		var save := func(): w.shared("_rq_portal_name", [cpid, field.text])
		field.text_submitted.connect(func(_t): save.call())
		field.focus_exited.connect(func():
			save.call()
			if _redraw_after_typing:
				_redraw_after_typing = false
				_redraw.call_deferred())
	_body.add_child(top)
	_close_and_rule(top)
	if town != "":
		# What a town's coffer is, said where it is used (0.41): it is not plain to see from a strongbox's slots
		var tn: String = w.towns.town_name(town) if w.towns else town.capitalize()
		var about := _wrap("Kept for the whole fellowship behind the wall of %s. What you leave here is safe from the night, and any of you can take it out again. Ask the town's elder or trader to open it. Every town keeps its own coffer." % tn, 16, DIM, 1060)
		_body.add_child(about)
	# How much one click moves: the whole stack, half of it, ten or one. A right click always moves half.
	var how := HBoxContainer.new()
	how.add_theme_constant_override("separation", 6)
	how.add_child(_label("Click a thing to move it across. Move:", 16, DIM))
	for m in MOVE_CHOICES:
		var mm: int = m[0]
		how.add_child(_chip(m[1], _move_n == mm, func(): _move_n = mm; _redraw()))
	how.add_child(_label("(right click: half)", 15, DIM))
	_body.add_child(how)
	var bag := Inventory.new(w.containers[_cont_id].size())
	bag.from_data(w.containers[_cont_id])
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 28)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.add_child(_sub("In the " + name.to_lower() if cpid < 0 else name))
	if town != "" and bag.slots.all(func(x): return x == null):
		left.add_child(_label("Empty. Click a thing in your pack to put it in.", 15, DIM))
	# A deep pack (or a big chest) scrolls inside the window, the buttons under it always in reach
	left.add_child(_grid_scroll(_slot_grid(bag, func(i, r): _take(bag, i, r), 4, -1, [], 80), 4))
	left.add_child(_action("Take everything", func(): _take_all(), "[%s]" % Game.key_text("reload")))
	hb.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.add_child(_sub("Your pack"))
	var pack := VBoxContainer.new()
	pack.add_theme_constant_override("separation", 8)
	pack.add_child(_slot_grid(w.inv, func(i, r): _put(i, r), 6, -1, [], 80))
	if w.inv.pouch > 0:
		# The pouch under its own name, as on the pack screen, not run on as the pack's last row
		pack.add_child(_sub("Pouch"))
		pack.add_child(_slot_grid(w.inv, func(i, r): _put(i, r), 6, -1, [], 80, w.inv.general_size(), w.inv.slots.size()))
	right.add_child(_grid_scroll(pack, 6))
	if cpid >= 0 or town != "":
		right.add_child(_action("Store what's already here", func(): _store_matching(), "Adds to stacks in the " + ("coffer" if town != "" else "chest")))
	if cpid >= 0:
		right.add_child(_action("Stow all materials", func(): w.stow_materials(_cont_id), "Here, then the base's other chests"))
	hb.add_child(right)
	_body.add_child(hb)


## A column of square slots `cols` wide (80 each) that scrolls up and down when it is taller than the room left.
func _grid_scroll(inner: Control, cols: int) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(cols * 80 + (cols - 1) * 6 + 14, 2 * 80 + 6)
	sc.add_child(inner)
	return sc


const MOVE_CHOICES := [[0, "All"], [-2, "Half"], [10, "10"], [1, "1"]]
var _move_n := 0   ## 0: the whole stack; -2: half; else that many


## How many of a stack of `total` one click moves.
func move_count(total: int, right: bool) -> int:
	var m := -2 if right else _move_n
	if m == 0:
		return total
	if m == -2:
		return maxi(1, int(ceil(total / 2.0)))
	return clampi(m, 1, total)


func _take(bag: Inventory, i: int, right: bool) -> void:
	var s = bag.slots[i]
	if s == null:
		return
	var n := move_count(int(s.n), right)
	w.shared("_rq_take", [Net.me(), _cont_id, i, 0 if n >= int(s.n) else n])


func _put(i: int, right := false) -> void:
	var s = w.inv.slots[i]
	if s == null:
		return
	var n := move_count(int(s.n), right)
	if n >= int(s.n):
		w.inv.take_slot(i)
	else:
		s.n = int(s.n) - n
		w.inv.changed.emit()
	w.shared("_rq_put", [Net.me(), _cont_id, s.id, n])
	w.char_save_soon()


func _take_all() -> void:
	w.take_all(_cont_id)


## Puts away every stack of a kind the chest already holds: the usual end of a day's gathering.
func _store_matching() -> void:
	w.store_matching(_cont_id)


# ------------------------------------------------------------------ talk and trade

var _voice: WVoices   ## the voice of the one being talked to, in their head (never flat sound)


func open_dialogue(pid: String) -> void:
	_talking = pid
	if not w.flags.has("met_" + pid):
		w.shared("_w_flag", ["met_" + pid])   # met: in the journal's People from now on
	_shop = {}
	_panel_name = "talk"
	_open("talk")
	var pd: Dictionary = WPlaces.PEOPLE[pid]
	_talk(WKnown.greet(w, pid, str(pd.greet)))   # (the last thing you did for or against them, the first time after)


## A meeting out in the waste with someone who has no talk window of their own (WLost, the lost found): who
## they are, what they say, and what may be said back. m: {"name", "title", "who" (their murmur), "say",
## "replies": [[line, callable], ...], "node" (who speaks, for their voice), "voice" (a voice id, "" for the murmur)}. Each reply opens the next meeting itself, or shuts the panel.
var _meet := {}

func open_meeting(m: Dictionary) -> void:
	_meet = m
	_shop = {}
	_open("meet")


## The business one keeps, met at it (a smithy's or a stall's keeper: WTownsfolk._open_shop): the meeting m, and
## its wares to trade. shop: {"name" (the sign's), "short" (over what it sells), "at" (its town), "role" (Items.STOCK's)}.
var _shop := {}

func open_shop(m: Dictionary, shop: Dictionary) -> void:
	m = m.duplicate()
	m["replies"] = [["Let us trade.", func(): _tsel = ""; _trade()], ["Good day.", close_all]]
	open_meeting(m)
	_shop = shop


## Who is traded with: the business met at, else the named one talked to.
func _seller() -> Dictionary:
	return _shop if not _shop.is_empty() else WPlaces.PEOPLE[_talking]


func _draw_meet() -> void:
	_clear()
	var top := HBoxContainer.new()
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", -2)
	nv.add_child(_title(str(_meet.get("name", ""))))
	nv.add_child(_label(str(_meet.get("title", "")), 17, DIM))
	top.add_child(nv)
	_body.add_child(top)
	_close_and_rule(top)
	var line := str(_meet.get("say", ""))
	var quote := PanelContainer.new()
	var qs := StyleBoxFlat.new()
	qs.bg_color = Color(1, 1, 1, 0.035)
	qs.border_color = Color(GOLD, 0.45)
	qs.border_width_left = 3
	qs.set_content_margin_all(18)
	quote.add_theme_stylebox_override("panel", qs)
	var say := _wrap(line, 21, PALE, 1000)
	var secs := clampf(line.length() / 55.0, 0.4, 5.0)
	# Spoken from their own head, as the talk window's people are (a recording where there is one, else their murmur)
	var sp = _meet.get("node")
	if sp is Node3D and is_instance_valid(sp):
		_voice = WVoices.on(sp, str(_meet.get("voice", "")), str(_meet.get("who", "")))
		var ts: float = _voice.say(line, minf(secs, 2.6))
		if _voice.spoken:
			secs = maxf(secs, minf(ts, 12.0))
	say.visible_ratio = 0.0
	say.create_tween().tween_property(say, "visible_ratio", 1.0, secs)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 220)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(say)
	quote.add_child(sc)
	_body.add_child(quote)
	_body.add_child(_gap(4))
	var opts := VBoxContainer.new()
	opts.add_theme_constant_override("separation", 5)
	_body.add_child(opts)
	_talk_keys = opts
	var n := 1
	for r in _meet.get("replies", []):
		opts.add_child(_action(str(r[0]), r[1], str(n), GOLD if n == 1 else PALE))
		n += 1
	opts.add_child(_action("Not yet.", close_all, "Esc", DIM))


func _talk(text: String) -> void:
	_clear()
	var pd: Dictionary = WPlaces.PEOPLE[_talking]
	_speaker_head(pd)
	var line := WPlaces.words(text)
	if text == str(pd.get("greet", "")) and w.skills.title() != "" and w.town_roads.far_town(str(pd.get("at", ""))):
		line = "%s. %s" % [w.skills.title(), line]   # a far town knows a name it has heard often (a renown reward)
	var quote := PanelContainer.new()
	var qs := StyleBoxFlat.new()
	qs.bg_color = Color(1, 1, 1, 0.035)
	qs.border_color = Color(GOLD, 0.45)
	qs.border_width_left = 3
	qs.set_content_margin_all(18)
	quote.add_theme_stylebox_override("panel", qs)
	var say := _wrap(line, 21, PALE, 1000)
	# The words come up as they are spoken, in the speaker's own murmur
	var secs := clampf(line.length() / 55.0, 0.4, 5.0)
	# Spoken from their own head: the recording of the words where there is one (without the title a far town
	# puts before a greeting), else their murmur
	var talk_secs := secs
	_voice = w.town_people.speaker_voice(_talking) if w.get("town_people") else null
	if _voice:
		talk_secs = _voice.say(WPlaces.words(text), minf(secs, 2.6))
		secs = maxf(secs, minf(talk_secs, 12.0)) if _voice.spoken else secs
	say.visible_ratio = 0.0
	say.create_tween().tween_property(say, "visible_ratio", 1.0, secs)
	w.town_people.speaker_says(_talking, talk_secs if _voice and _voice.spoken else minf(secs, 2.8))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 220)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(say)
	quote.add_child(sc)
	_body.add_child(quote)
	_body.add_child(_gap(4))
	_talk_group = ""
	_talk_head = _label("", 15, DIM)
	_talk_head.visible = false
	_body.add_child(_talk_head)
	var opts := VBoxContainer.new()
	opts.add_theme_constant_override("separation", 5)
	_body.add_child(opts)
	_talk_keys = opts
	if w.towns and w.towns.refuses(_talking):
		# The city's quarters turn the cast-out away until the little towns speak for them (0.41)
		_talk_head.text = w.towns.refusal(_talking)
		_talk_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_talk_head.add_theme_font_size_override("font_size", 18)
		_talk_head.visible = true
		opts.add_child(_action("Farewell.", close_all, "Esc", DIM))
		return
	_talk_fill()


## The talk menu (overhaul, Phase 1). What a tale is waiting on is pinned at the top in gold; the rest is sorted
## into work, the town's services, talk and trade. A short list is shown whole; past TALK_FLAT lines, every
## group of two or more folds into one line that opens it, so no list is longer than the number keys reach.
const TALK_FLAT := 9
const TALK_GROUPS := ["work", "services", "talk", "safety", "trade"]
const TALK_GROUP_NAMES := {"work": "Work and notices", "services": "The town's services", "talk": "Talk", "safety": "The town's safety", "trade": "Trade"}
const TALK_FOLDED := ["safety"]   ## groups that fold into one line even in a short menu (the elder's three asks of WElderWord)

var _talk_group := ""      ## the group open in the talk menu; "" is the top
var _talk_head: Label      ## the group's name over its list (or a refusal)


## Everything that may be said to the one being talked to: {"pinned": [...], "work": [...], ...}, each entry
## [line, what it does, colour].
func talk_menu() -> Dictionary:
	var pd: Dictionary = WPlaces.PEOPLE[_talking]
	var at := str(pd.get("at", ""))
	var said := func(cb: Callable): return func(): _talk(cb.call())
	var m := {"pinned": [], "work": [], "services": [], "talk": [], "safety": [], "trade": []}
	for o in w.quests.talk_options(_talking) + (w.afterward.talk_options(_talking) if w.afterward else []) + (w.bands.talk_options(_talking) if w.get("bands") else []):
		m.pinned.append([o[0], said.call(o[1]), GOLD])
	var offers: int = w.quests.offers_from(_talking).size()
	m.work.append(["Have you any work for me?" + ("  (%d)" % offers if offers > 0 else ""), func(): _offers(), PALE])
	for o in w.wanted.talk_options(at):
		m.work.append([o[0], said.call(o[1]), GOLD])
	for o in w.festivals.talk_options(_talking):
		m.pinned.append([o[0], said.call(o[1]), GOLD])   # (the day's one thing: never folded away)
	for o in (w.towns.talk_options(_talking) if w.towns else []):
		var g: String = o[2] if o.size() > 2 else "services"
		m[g].append([o[0], said.call(o[1]), GOLD])
	m.talk.append(["Tell me about yourself.", func(): _talk(pd.about), PALE])
	m.talk.append(["What news on the road?", func(): _rumor(), PALE])
	if Items.STOCK.has(pd.role):
		m.trade.append(["Let us trade.", func(): _tsel = ""; _trade(), PALE])
	return m


## The lines of the talk menu as they are shown now: [line, what it does, colour]. (A menu may be given, for the tests.)
func talk_lines(m := {}) -> Array:
	if m.is_empty():
		m = talk_menu()
	if _talk_group != "":
		return m.get(_talk_group, [])
	var all: Array = m.pinned.duplicate()
	for g in TALK_GROUPS:
		all += m.get(g, [])
	var folds := TALK_GROUPS.filter(func(g): return g in TALK_FOLDED and m.get(g, []).size() > 1)
	if all.size() <= TALK_FLAT and folds.is_empty():
		return all
	var folded_away := 0
	for g in folds:
		folded_away += m[g].size() - 1
	var flat: bool = all.size() - folded_away <= TALK_FLAT
	var top: Array = m.pinned.duplicate()
	for g in TALK_GROUPS:
		var l: Array = m.get(g, [])
		if flat and not g in folds:
			top += l
		elif l.size() == 1:
			top.append(l[0])
		elif l.size() > 1:
			top.append(["%s  (%d)" % [TALK_GROUP_NAMES[g], l.size()], _talk_open.bind(g), PALE])
	return top


func _talk_open(g: String) -> void:
	_talk_group = g
	_talk_fill()


## Back from a group to the top of the talk menu. Whether it went back (else there was nothing to go back from).
func talk_back() -> bool:
	# Out of trade, back to the one you were talking with (art bible 8: Esc steps back once before it closes)
	if _trading and _panel_name in ["talk", "meet"]:
		_trade_back()
		return true
	if _panel_name != "talk" or _talk_group == "" or not is_instance_valid(_talk_keys):
		return false
	_talk_group = ""
	_talk_fill()
	return true


func _talk_fill() -> void:
	for c in _talk_keys.get_children():
		_talk_keys.remove_child(c)
		c.queue_free()
	_talk_head.visible = _talk_group != ""
	_talk_head.text = str(TALK_GROUP_NAMES.get(_talk_group, "")).to_upper()
	var n := 1
	for o in talk_lines():
		_talk_keys.add_child(_action(o[0], o[1], str(n) if n <= 9 else "", o[2]))
		n += 1
	if _talk_group != "":
		_talk_keys.add_child(_action("Back.", func(): talk_back(), "Esc", DIM))
	else:
		_talk_keys.add_child(_action("Farewell.", close_all, "Esc", DIM))


var _talk_keys: VBoxContainer


## The speaker's name, what they are, and where you stand with their people.
func _speaker_head(pd: Dictionary) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", -2)
	nv.add_child(_title(pd.name))
	nv.add_child(_label(pd.title, 17, DIM))
	top.add_child(nv)
	var st := int(w.rep.get(pd.at, 0))
	var sv: int = w.town_roads.safety_of(pd.at) if WPlaces.SETTLEMENTS.has(pd.at) and w.staged("standing") else -1
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 0)
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if st > 0:
		var c := _label("Standing in %s: %d" % [WPlaces.place_name(str(pd.at)), st], 16, GOLD)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cv.add_child(c)
	if sv >= 0:
		var r := _label("Its roads: %s (%d)" % [WTownRoads.safety_word(sv), sv], 15, DIM)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cv.add_child(r)
		var born: String = w.births.ledger(pd.at)
		if born != "":
			var bl0 := _label(born, 15, PALE)
			bl0.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cv.add_child(bl0)
		var ttl: String = w.town_roads.honour_title(pd.at)
		if ttl != "":
			var tl := _label(ttl, 15, GOLD)
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cv.add_child(tl)
		var bty: Dictionary = w.bounty_of(pd.at)
		if not bty.is_empty():
			var me3: Vector3 = w.player.global_position
			var bl := _label("Bounty: the raid camp %d m %s (%d coin)" % [int(me3.distance_to(bty.pos)), WPlaces.dir_word(Vector2(me3.x, me3.z), Vector2(bty.pos.x, bty.pos.z)), WTownRoads.BOUNTY_COIN], 15, Color(0.95, 0.5, 0.4))
			bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cv.add_child(bl)
	# The town's wanted notice, and the named ones hunted for it (WWanted); its festival, and those kept (WFestivals)
	for wl in w.wanted.panel_lines(str(pd.get("at", ""))) + (w.bands.notice_lines(str(pd.get("at", ""))) if w.get("bands") else []) + w.festivals.panel_lines(str(pd.get("at", ""))) + WCalendar.panel_lines(w, str(pd.get("at", ""))):
		var wlab := _label(wl[0], 15, Color(0.95, 0.5, 0.4) if wl[1] == "notice" else PALE)
		wlab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		wlab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wlab.custom_minimum_size.x = 420
		cv.add_child(wlab)
	top.add_child(cv)
	_body.add_child(top)
	_close_and_rule(top)


func _rumor() -> void:
	var pd: Dictionary = WPlaces.PEOPLE[_talking]
	var lines: Array = pd.rumors
	var text: String = lines[randi() % lines.size()]
	# Each telling marks some place on the map not yet seen
	var home: Vector2 = WPlaces.spos(pd.at)
	var best = null
	var bd := INF
	for r in w.ruins:
		var d := home.distance_to(Vector2(r.pos.x, r.pos.z))
		if not w.is_revealed(r.pos) and d < bd:
			bd = d
			best = r
	if best != null:
		w.reveal_place(Vector2(best.pos.x, best.pos.z), 45.0)
		w.known_ruins[best.id] = true
		text += "\n\n(%s is marked on your map.)" % best.name
	_talk(text)


func _offers() -> void:
	_clear()
	var pd: Dictionary = WPlaces.PEOPLE[_talking]
	_speaker_head(pd)
	var list: Array = w.quests.offers_from(_talking)
	var v := _scroll(450)
	v.add_theme_constant_override("separation", 10)
	if list.is_empty():
		v.add_child(_wrap("\"Nothing today. Come back after the dawn; there is always something after the dawn.\"", 21, PALE, 1000))
	for o in list:
		var card := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color(1, 1, 1, 0.04)
		cs.border_color = Color(1, 1, 1, 0.08)
		cs.set_border_width_all(1)
		cs.set_corner_radius_all(4)
		cs.set_content_margin_all(16)
		card.add_theme_stylebox_override("panel", cs)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		cv.add_child(_label(o.title, 23, GOLD))
		cv.add_child(_wrap("\"%s\"" % WPlaces.words(o.pitch), 19, PALE, 980))
		var r: Dictionary = o.reward
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(_label("Reward:", 17, DIM))
		row.add_child(_icon("salt", 22))
		row.add_child(_label("%d salt" % int(r.salt), 17, PALE))
		for it in r.get("items", []):
			row.add_child(_icon(it[0], 22))
			row.add_child(_label("%d %s" % [int(it[1]), Items.iname(it[0])], 17, PALE))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)
		var take := _action("I will do it.", func(): w.quests.accept(o); _talk("\"Go carefully. Come back.\""), "", GOLD)
		take.custom_minimum_size.x = 220
		row.add_child(take)
		cv.add_child(row)
		v.add_child(card)
	_body.add_child(_action("Back", func(): _talk(pd.greet), "", DIM))


## The most standing (and friends' good word) ever takes off a trader's price.
const DISCOUNT_MOST := 0.3


func _discount(at: String) -> float:
	# Townsfolk you gave a smoke put in a word: a little off, two friends at most counted
	var friends := 0
	for f in w.flags:
		if str(f).begins_with("smokefriend:%s:" % at):
			friends += 1
	return minf(DISCOUNT_MOST, int(w.rep.get(at, 0)) / 3 * 0.1 + 0.05 * mini(friends, 2))


## Ammunition is priced by the lot (see _lot), to match what it does: a shell, nine pellets, is worth
## several rounds. Bought, it costs about half again what making it at a bench costs; sold, it fetches
## less than making it, so making ammunition to sell is never worth it. [buy, sell] salt per lot.
const AMMO_PRICE := {"shells": [12, 3], "rounds": [6, 1], "rifle": [6, 1], "fuel": [4, 1], "belt": [12, 2]}


## The price of one (or of one lot, for ammunition).
func buy_price(id: String, at: String) -> int:
	var road: float = w.town_roads.price_mult_at(at)   # dearer where the roads are dangerous
	if w.towns:
		road *= w.towns.caravan_price(at, id)   # a caravan's load in is cheaper; a caravan lost makes all dearer
	if AMMO_PRICE.has(id):
		return maxi(1, ceili(AMMO_PRICE[id][0] * (1.0 - _discount(at)) * w.skills.buy_mult() * road))
	return maxi(1, ceili(Items.info(id).value * 2.0 * (1.0 - _discount(at)) * w.skills.buy_mult() * road))


## What one fetches (or one lot, for ammunition).
func sell_price(id: String) -> int:
	var info: Dictionary = Items.info(id)
	if info.kind == "quest" or id == "salt":
		return 0
	if AMMO_PRICE.has(id):
		return mini(maxi(1, int(AMMO_PRICE[id][1] * w.skills.sell_mult())), _made_cap(id))
	# Cigarettes are the waste's small coin: traders take them nearer their worth than most things
	var v := maxi(1, int(info.value * (1.0 if info.kind == "trinket" else (0.8 if info.kind == "smoke" else 0.6)) * w.skills.sell_mult()))
	return mini(v, _made_cap(id))


## Never as much as the least this pilgrim could ever have one (or one lot of ammunition) for (see _cheapest),
## so buying, making and selling back is never a well of salt.
func _made_cap(id: String) -> int:
	var c: float = float(_cheapest().get(id, INF)) * float(_lot(id))
	if c == INF and sold_anywhere(id):   # (a pilgrim's own brand, made in play)
		c = floor_price(id)
	if c == INF:
		return 1 << 30
	return maxi(1, ceili(c) - 1)


## The least a trader ever asks this pilgrim for one (or one lot of ammunition): full standing on a feast day,
## and a fifth less again at a far town to a friend of the far towns. Dangerous roads only ever ask more.
func floor_price(id: String) -> float:
	var k: float = (1.0 - DISCOUNT_MOST) * w.skills.buy_mult() * Wasteland.FEAST_PRICE * (WTownRoads.FAR_FRIEND if w.skills.has_reward("far_friend") else 1.0)
	return (float(AMMO_PRICE[id][0]) if AMMO_PRICE.has(id) else float(Items.info(id).value) * 2.0) * k


## Whether some trader somewhere may sell it: every role's stock, what a Safe town adds, a far town's gun-book,
## and the pilgrims' own brands of cigarettes.
static var _sold := {}
static func sold_anywhere(id: String) -> bool:
	if _sold.is_empty():
		for role in Items.STOCK:
			for k in Items.STOCK[role] + WTownRoads.SAFE_STOCK.get(role, []):
				_sold[k] = true
		for shore in WArms.FAR_PARTS:
			_sold["book_fit_" + str(shore)] = true
	return _sold.has(id) or id.begins_with("brand:")


## Every way this pilgrim makes things of other things, as [id, how many, cost]: the bench, fire and furnace
## recipes as their Thrift and trade price them and their skills and trade add to them, draughts and ales.
func makings_all() -> Array:
	var out: Array = []
	for r in Items.RECIPES:
		if w.trades.can_make(r):
			out.append([str(r.id), int(r.n) + w.skills.make_bonus(str(r.id)) + w.trades.bonus(r), w.trades.recipe_cost(r)])
	if w.alchemy:
		var ings: Array = WAlchemy.INGREDIENTS.keys()
		for i in ings.size():
			for j in range(i + 1, ings.size()):
				for e in WAlchemy.shared(ings[i], ings[j]):
					out.append(["brew_" + e, w.alchemy.brew_yield(), {ings[i]: 1, ings[j]: 1, "salt": int(WAlchemy.BASE.salt)}])
		for id in WAlchemy.ALES:
			out.append([id, w.alchemy.ale_yield(id), WAlchemy.ALES[id].cost])
	return out


var _cheap := {}
var _cheap_key := ""

## The least salt one of each thing could ever cost this pilgrim (INF if absent): bought at floor_price, or made
## from things had that cheaply, however many makings deep. Worked out again when their trade or skills change.
func _cheapest() -> Dictionary:
	var key := "%s|%s|%s" % [w.trades.trade, str(w.skills.ranks), str(w.skills.rewards)]
	if key == _cheap_key:
		return _cheap
	var best := {"salt": 1.0}
	for id in Items.DB:
		if sold_anywhere(id):
			best[id] = floor_price(id) / float(_lot(id))
	var makes := makings_all()
	for pass_i in 8:   # a making of a making settles in a few passes
		var moved := false
		for m in makes:
			var c := 0.0
			for k in m[2]:
				if not best.has(k):
					c = INF
					break
				c += float(best[k]) * float(m[2][k])
			if c == INF or int(m[1]) < 1:
				continue
			var each: float = c / float(m[1])
			if each < float(best.get(m[0], INF)) - 0.0001:
				best[m[0]] = each
				moved = true
		if not moved:
			break
	_cheap = best
	_cheap_key = key
	return best


var _tsel := ""      ## the chosen thing in trade
var _tside := ""     ## "buy" or "sell"


var _trading := false   ## trade is open over a talk, so Esc steps back to it


func _trade_back() -> void:
	if not _shop.is_empty():
		_draw_meet()
	else:
		_talk(_seller().greet)


func _trade() -> void:
	_clear()
	_trading = true
	var pd: Dictionary = _seller()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	top.add_child(_title(("Trade at %s" if not _shop.is_empty() else "Trade with %s") % pd.name))
	# Your salt at the head, as the pack shows it: its own picture and the count
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(fill)
	var salt_ic := WGlyph.make("salt", 22, false)
	salt_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(salt_ic)
	var salt := _label("%d salt" % w.inv.count("salt"), UiKit.BODY, GOLD)
	salt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(salt)
	_body.add_child(top)
	_close_and_rule(top)
	var disc := int(round(_discount(pd.at) * 100.0))
	_body.add_child(_label(("Your standing in %s takes %d%% off." % [WPlaces.place_name(str(pd.at)), disc]) if disc > 0 else "Better standing with %s brings better prices." % WPlaces.place_name(str(pd.at)), UiKit.LABEL, UiKit.GAIN if disc > 0 else DIM))
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	# What they sell
	var buy_ids: Array = []
	for id in w.town_roads.stock_at(pd.role, pd.at):
		if id == "beacon_oil" and not w.flags.has("oilcraft"):
			continue
		buy_ids.append(id)
	var lb := _list_col(split, "%s sells" % str(pd.get("short", pd.name.split(" ")[0])))
	for id in buy_ids:
		var n := _lot(id)
		var cost := buy_price(id, pd.at)   # ammunition is priced by the lot already; all else comes by one
		lb.add_child(_trade_row(id, "buy", "%d" % cost, w.inv.count("salt") >= cost, n))
	# What you can sell
	var ls := _list_col(split, "You can sell")
	var seen := {}
	for s in w.inv.slots:
		if s == null or seen.has(s.id) or sell_price(s.id) <= 0:
			continue
		seen[s.id] = true
		if w.inv.count(s.id) < _lot(s.id):
			continue
		ls.add_child(_trade_row(s.id, "sell", "%d" % sell_price(s.id), true, w.inv.count(s.id)))
	if seen.is_empty():
		ls.add_child(_label("Nothing they would take.", UiKit.LABEL, DIM))
	var side := _side_panel(split)
	side.custom_minimum_size.x = 330
	if _tsel == "" or (_tside == "sell" and w.inv.count(_tsel) <= 0) or (_tside == "buy" and not _tsel in buy_ids):
		_tsel = ""
		side.add_child(UiKit.empty("Choose something", "Click a thing on either side to buy or sell it.", 300))
		var junk := _junk_value()
		if junk > 0:
			side.add_child(_gap(10))
			side.add_child(_action("Sell all trinkets  (+%d salt)" % junk, func(): _sell_junk(), "", GOLD))
	else:
		var info: Dictionary = Items.info(_tsel)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 12)
		head.add_child(_icon(_tsel, 44))
		var hv := VBoxContainer.new()
		hv.add_theme_constant_override("separation", 0)
		hv.add_child(_name_label(info.name))
		hv.add_child(_label("You have %d" % w.inv.count(_tsel), UiKit.SMALL, DIM))
		head.add_child(hv)
		side.add_child(head)
		side.add_child(UiKit.rule(0.35))
		side.add_child(_wrap(info.text, UiKit.LABEL, PALE, 300))
		side.add_child(_gap(6))
		var id: String = _tsel
		if _tside == "buy":
			var lot := _lot(id)
			var price := buy_price(id, pd.at)
			var can: int = w.inv.count("salt") / maxi(1, price)
			side.add_child(_label("%d salt for %d" % [price, lot], UiKit.BODY, GOLD))
			for k in [1, 5]:
				if k == 1 or can >= k:
					var b := _action("Buy %d" % (k * lot) if lot > 1 or k > 1 else "Buy", func(): _buy(id, lot * k, price * k))
					b.disabled = can < k
					side.add_child(b)
			if can > 5:
				side.add_child(_action("Buy %d  (%d salt)" % [can * lot, can * price], func(): _buy(id, lot * can, price * can)))
			if can > 1:
				_amount_row(side, id, lot, can * lot, price, func(n: int): _buy(id, n, n / lot * price))
		else:
			var each := sell_price(id)
			var lot := _lot(id)
			var have: int = w.inv.count(id) / lot * lot
			side.add_child(_label(("%d salt each" % each) if lot == 1 else ("%d salt for %d" % [each, lot]), UiKit.BODY, UiKit.GAIN))
			side.add_child(_action("Sell one" if lot == 1 else "Sell %d" % lot, func(): _sell(id, lot)))
			if have > lot:
				side.add_child(_action("Sell all %d  (+%d salt)" % [have, have / lot * each], func(): _sell(id, have)))
				_amount_row(side, id, lot, have, each, func(n: int): _sell(id, n))
	var back := _action("Back", _trade_back, "Esc", DIM)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size.x = 220
	_body.add_child(back)


var _tamt := {}   ## the amount typed for each thing in trade, by "side:id", kept while the screen redraws


## Trade: type how many to buy or sell, with − and + to step by the lot, and a button that does it. The amount is
## counted in single things and comes down to whole lots and to what can be had (most). Enter does it too.
func _amount_row(side: VBoxContainer, id: String, lot: int, most: int, price: int, go: Callable) -> void:
	var key := _tside + ":" + id
	var buying := _tside == "buy"
	side.add_child(_gap(8))
	side.add_child(_label("Or choose how many:", UiKit.SMALL, DIM))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	var field := LineEdit.new()
	field.text = str(clampi(int(_tamt.get(key, lot)), lot, most))
	field.max_length = 5
	field.custom_minimum_size = Vector2(84, 0)
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size", 18)
	field.select_all_on_focus = true
	var ok := _action("", func(): field.text_submitted.emit(field.text), "", GOLD)
	var amount := func() -> int:
		var t := field.text.strip_edges()
		var n: int = int(t) if t.is_valid_int() else 0
		return clampi(n, 0, most) / lot * lot
	var show := func():
		var n: int = amount.call()
		var salt: int = n / lot * price
		ok.text = ("Buy %d  (%d salt)" if buying else "Sell %d  (+%d salt)") % [n, salt]
		ok.disabled = n < lot
	var step := func(d: int):
		var n: int = clampi(int(amount.call()) + d * lot, lot, most)
		field.text = str(n)
		_tamt[key] = n
		show.call()
	var do := func():
		var n: int = amount.call()
		if n < lot:
			w.sfx("deny", -8)
			return
		_tamt[key] = n
		field.release_focus()
		go.call(n)
	field.text_changed.connect(func(t: String):
		if t.is_valid_int():
			_tamt[key] = int(t)
		show.call())
	field.text_submitted.connect(func(_t): do.call())
	hb.add_child(_chip("−", false, func(): step.call(-1)))
	hb.add_child(field)
	hb.add_child(_chip("+", false, func(): step.call(1)))
	hb.add_child(_chip("Most", false, func(): field.text = str(most / lot * lot); _tamt[key] = most; show.call()))
	side.add_child(hb)
	show.call()
	side.add_child(ok)


## Rounds come by the ten, fuel by the twenty.
func _lot(id: String) -> int:
	return 20 if id in ["fuel", "belt"] else (10 if id in ["shells", "rounds", "rifle"] else 1)


func _list_col(parent: Control, title: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.add_child(_sub(title))
	col.add_child(UiKit.rule(0.35))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(326, 450)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	col.add_child(sc)
	parent.add_child(col)
	return v


func _trade_row(id: String, side: String, price: String, ok: bool, n: int) -> Button:
	var on := _tsel == id and _tside == side
	var b := Button.new()
	b.custom_minimum_size = Vector2(312, 42)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(GOLD, 0.14) if on else Color(1, 1, 1, 0.03)
	sb.border_color = Color(GOLD, 0.8) if on else Color(1, 1, 1, 0.0)
	sb.border_width_left = 3
	b.add_theme_stylebox_override("normal", sb)
	var hs := sb.duplicate()
	hs.bg_color = Color(1, 1, 1, 0.09) if not on else Color(GOLD, 0.2)
	b.add_theme_stylebox_override("hover", hs)
	b.add_theme_stylebox_override("pressed", hs)
	b.add_theme_stylebox_override("focus", hs)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -10
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := _icon(id, 26)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var nm := _label(Items.iname(id) + ("  × %d" % n if n > 1 else ""), UiKit.LABEL, PALE if ok else DIM)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	row.add_child(nm)
	row.add_child(_label(("+" if side == "sell" else "") + price + " salt", UiKit.LABEL, (UiKit.GAIN if side == "sell" else GOLD) if ok else Color(DIM, 0.6)))
	b.add_child(row)
	b.pressed.connect(func(): _tsel = id; _tside = side; _trade())
	return b


## A plain trinket, for "Sell all trinkets": one that stacks, and is not Order Coin (rockets, miniguns and trade want
## it) nor anything a task at hand still asks for. A one-of-a-kind keepsake or named find (stack 1) is kept.
func plain_trinket(id: String) -> bool:
	var info: Dictionary = Items.info(id)
	if info.get("kind", "") != "trinket" or int(info.get("stack", 1)) <= 1 or id == "coin":
		return false
	return not (w.quests != null and w.quests.wants_item(id))


func _junk_value() -> int:
	var v := 0
	for s in w.inv.slots:
		if s != null and plain_trinket(s.id):
			v += sell_price(s.id) * int(s.n)
	return v


func _sell_junk() -> void:
	var got := 0
	var ids := {}
	for s in w.inv.slots:
		if s != null and plain_trinket(s.id):
			ids[s.id] = true
	for id in ids:
		var n: int = w.inv.take(id, w.inv.count(id))   # every stack of it, wherever they lie
		got += sell_price(id) * n
	if got > 0:
		w.give([["salt", got]])
		w.sfx("shell", -6)
	_trade()


func _buy(id: String, n: int, cost: int) -> void:
	if w.inv.count("salt") < cost:
		w.sfx("deny", -8)
		return
	if not w.inv.room_for(id, n):
		w.hud.notify("Your pack is full.")
		w.sfx("deny", -8)
		return
	w.inv.take("salt", cost)
	w.give([[id, n]])
	w.sfx("shell", -8)
	_trade()


func _sell(id: String, n := 1) -> void:
	var lot := _lot(id)
	n = n / lot * lot
	var got: int = w.inv.take(id, n)
	if got < 1:
		return
	w.give([["salt", sell_price(id) * (got / lot)]])
	w.sfx("shell", -8)
	if w.smokeways and (_talking != "" or not _shop.is_empty()):
		w.smokeways.on_spread(id, got, str(_seller().at))   # your own brand, sold here
	_trade()


# ------------------------------------------------------------------ the journal

func open_journal() -> void:
	_open("journal")


var _jsel := ""


## What now: three goals side by side across the top of the journal.
func _what_now_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var me: Vector3 = w.player.global_position
	for g in w.what_now():
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.custom_minimum_size = Vector2(0, 120)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.28)
		sb.border_color = GOLD if g.kind == "road" else Color(0.5, 0.48, 0.42)
		sb.set_border_width_all(1)
		sb.set_content_margin_all(10)
		box.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		box.add_child(v)
		v.add_child(_label({"road": "NEXT", "near": "NEARBY", "grow": "GROW"}.get(g.kind, ""), 13, GOLD))
		v.add_child(_label(str(g.title), 18, PALE))
		v.add_child(_wrap(str(g.text), 15, DIM, 330))
		if g.at is Vector3:
			var t: Vector3 = g.at
			v.add_child(_label("%d m %s" % [int(Vector2(t.x - me.x, t.z - me.z).length()), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(t.x, t.z))], 15, GOLD))
		row.add_child(box)
	return row


var _jtab := "tasks"   ## the journal's page: "tasks", "ahead", "character" or "bestiary"


var _bsel := ""   ## the form whose page is open

## The bestiary: each form slain, or struck to some purpose, and what is known of its insides (FoeLore).
## The people met (overhaul, "complete": the journal holds every person met): by town, each with where they are
## and what they are doing at this hour, what they do for a pilgrim, and how their town stands with you.
var _person_sel := ""

## What a named person is seen doing at their post (WDayBook.NAMED_ACTS), in words.
const ACT_WORDS := {"tend": "minding the stall", "talk": "talking with whoever stops", "pray": "at prayer", "hammer": "at the anvil",
	"warm": "warming their hands at the fire", "watch": "keeping watch", "serve": "behind the counter"}
## What each role does for a pilgrim.
const ROLE_DOES := {"elder": "Speaks for the town. Tales and news.", "trader": "Buys and sells.", "smith": "Mends and makes arms.",
	"healer": "Treats wounds.", "oilwright": "Sells lamp oil.", "gravekeeper": "Keeps the dead.", "warden": "Keeps the town's law.",
	"scout": "Knows the roads.", "quartermaster": "Keeps the stores.", "archivist": "Keeps the records.", "captain": "Leads the watch.",
	"wanderer": "Goes where they please."}

func met_people() -> Array:
	var out: Array = []
	var any := false
	for pid in WPlaces.PEOPLE:
		if w.flags.has("met_" + str(pid)):
			out.append(str(pid))
			any = true
	# A world from before the People page: those of the towns the pilgrim is known in
	if not any and w.get("rep") != null:
		for pid in WPlaces.PEOPLE:
			if (w.rep as Dictionary).has(str(WPlaces.PEOPLE[pid].at)):
				out.append(str(pid))
	out.sort_custom(func(a, b):
		var ta := WPlaces.place_name(str(WPlaces.PEOPLE[a].at))
		var tb := WPlaces.place_name(str(WPlaces.PEOPLE[b].at))
		return ta < tb if ta != tb else str(WPlaces.PEOPLE[a].name) < str(WPlaces.PEOPLE[b].name))
	return out


## Where someone is and what they are doing now, in a line.
func person_now(pid: String) -> String:
	var pd: Dictionary = WPlaces.PEOPLE[pid]
	var role := str(pd.get("role", ""))
	var acts: Array = WDayBook.NAMED_ACTS.get(role, ["talk", "talk"])
	if WDayBook.INNKEEPERS.has(pid):
		acts = ["serve", "serve"]
	var h := float(w.clock)
	var evening: bool = h >= w.weather.dusk() or h < w.weather.dawn()
	# One with a day of their own (WDayBook.NAMED_DAYS): where it has them now, and where next
	var nb: Array = w.day_book.named_block(pid, h)
	if not nb.is_empty():
		var nx: Array = w.day_book.named_next(pid, h)
		var then := ("  Next, from %d:%02d: %s." % [int(nx[0]), int(fmod(float(nx[0]), 1.0) * 60.0), str(nx[1])]) if not nx.is_empty() else ""
		return "In %s, %s.%s" % [WPlaces.place_name(str(pd.at)), str(nb[2]), then]
	return "In %s, %s." % [WPlaces.place_name(str(pd.at)), ACT_WORDS.get(str(acts[1] if evening else acts[0]), "about the town")]


func _draw_people() -> void:
	var met := met_people()
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 22)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(400, 400)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	sc.add_child(list)
	split.add_child(sc)
	var side := _side_panel(split)
	if met.is_empty():
		list.add_child(_wrap("No one met yet. Speak with the people of the towns, and they are written here.", 19, DIM, 380))
		_people_at_fire(list)
		side.add_child(UiKit.empty("No one yet", ""))
		return
	if not _person_sel in met:
		_person_sel = met[0]
	var town := ""
	for pid in met:
		var pd: Dictionary = WPlaces.PEOPLE[pid]
		if str(pd.at) != town:
			town = str(pd.at)
			if list.get_child_count() > 0:
				list.add_child(_gap(6))
			list.add_child(_sub(WPlaces.place_name(town)))
		var key: String = pid
		list.add_child(_action("%s, %s" % [pd.name, str(pd.title).to_lower()], func(): _person_sel = key; _redraw(), "", GOLD if pid == _person_sel else PALE))
	_people_at_fire(list)
	var p: Dictionary = WPlaces.PEOPLE[_person_sel]
	side.add_child(_name_label(str(p.name)))
	side.add_child(_label(str(p.title), UiKit.SMALL, DIM))
	side.add_child(UiKit.rule(0.35))
	side.add_child(_gap(6))
	side.add_child(_wrap(person_now(_person_sel), 18, PALE, 520))
	var does := str(ROLE_DOES.get(str(p.get("role", "")), ""))
	if does != "":
		side.add_child(_wrap(does, 17, DIM, 520))
	side.add_child(_gap(8))
	side.add_child(_sub("What they told you"))
	side.add_child(_wrap(WPlaces.words(str(p.get("about", ""))), 17, PALE, 520))
	var deed := WKnown.page_line(w, _person_sel)
	if deed != "":
		side.add_child(_gap(8))
		side.add_child(_sub("What they remember of you"))
		side.add_child(_wrap(deed, 17, PALE, 520))
	if w.get("rep") != null:
		var k := str(p.at)
		var st := int(w.rep.get(k, 0))
		var word := "a stranger" if st <= 0 else ("known" if st < WTownRoads.HONOUR_FRIEND else ("trusted" if st < WTownRoads.HONOUR_WARDEN else "kin"))
		side.add_child(_gap(8))
		side.add_child(_wrap("In %s you are %s." % [WPlaces.place_name(k), word], 16, DIM, 520))
	var me: Vector3 = w.player.global_position
	var at: Vector3 = w.people[_person_sel].pos if w.people.has(_person_sel) else w.gpos(WPlaces.spos(str(p.at)))
	side.add_child(_label("%d m %s" % [int(Vector2(at.x - me.x, at.z - me.z).length()), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(at.x, at.z))], 16, DIM))


## Those who have settled at the fellowship's fires (WSettlers): by fire, each with their trade and what they ask for.
func fire_people() -> Array:
	if w.get("settlers") == null:
		return []
	var out: Array = (w.settlers.list as Array).duplicate()
	out.sort_custom(func(a, b): return int(a.fire) < int(b.fire) if int(a.fire) != int(b.fire) else str(a.name) < str(b.name))
	return out


func _people_at_fire(list: VBoxContainer) -> void:
	var fire = null
	for st in fire_people():
		if fire == null or int(st.fire) != int(fire):
			fire = int(st.fire)
			var tn: String = w.settlers.town_name(fire)
			list.add_child(_gap(6))
			list.add_child(_label(tn if tn != "" else "At your fire", 16, GOLD))
		var job: Dictionary = WSettlers.JOBS.get(str(st.job), {})
		list.add_child(_wrap("%s, %s" % [str(st.name), str(job.get("name", st.job))], 17, PALE, 380))
		var want := WSettlers.want_text(st)
		if want != "":
			list.add_child(_wrap(want, 14, DIM, 380))


## The road bands met (WBands): who leads them, where they camp, how they stand with the fellowship, and who in town
## might hear of them.
var _band_sel := ""

## Every written band is here once met (WBandBook): the raider bands of the ledger (WBands, while it is on) and those
## that keep their own ways (the Lamp-Walk, the Ninth's men, the Dark-Sailers...), each with how each of its written ends
## is come to, and which it came to.
func met_bands() -> Array:
	return WBandBook.met_ids(w)


## How a band stands, as far as the fellowship knows it (from the world's flags, the same on every machine).
func band_stands(id: String) -> String:
	if not WBandBook.is_row(w, id):
		return WBandBook.stands(w, id)
	for e in WBands.ENDS:
		if w.flags.has("bandend_%s_%s" % [id, str(e.end)]) and str(e.band) == id:
			return str(e.note)
	var want := str(w.bands.rows[id].get("want", ""))
	if want != "" and w.flags.has("bandend_%s_%s" % [id, want]):
		return str(w.bands.end_of(id, want).get("note", "They have left the road."))
	if w.flags.has("bandsettled_" + id):
		return "Two of them live at your fire now. The rest have gone their way."
	if w.flags.has("bandslain_" + id) and w.bands.priced(id):
		var payer: Dictionary = WPlaces.PEOPLE.get(w.bands.payer_of(id), {})
		return "Broken. The price on %s waits with %s at %s." % [str(w.bands.rows[id].leader), str(payer.get("name", "the town")), WPlaces.place_name(str(payer.get("at", "")))]
	if w.flags.has("bandgone_" + id):
		return "Broken. They are not on the road any more."
	if w.flags.has("bandfoe_" + id):
		return "They want you dead, and will not hail you again."
	if w.flags.has("bandowed_" + id):
		return "They owe you. They let you by, and greet you as a friend."
	return "Wary. They let no one by without a word."


func _draw_bands() -> void:
	var met := met_bands()
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 22)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(400, 400)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	sc.add_child(list)
	split.add_child(sc)
	var side := _side_panel(split)
	if met.is_empty():
		list.add_child(_wrap("No band met yet. The bands of the road hail before they fire, and once one has, it is written here.", 19, DIM, 380))
		side.add_child(UiKit.empty("No bands yet", ""))
		return
	if not _band_sel in met:
		_band_sel = str(met[0])
	for id in met:
		var key := str(id)
		var gone: bool = w.flags.has("bandgone_" + key) or WBandBook.ended(w, key) != ""
		list.add_child(_action(WBandBook.name_of(w, key), func(): _band_sel = key; _redraw(), "", GOLD if key == _band_sel else (DIM if gone else PALE)))
	side.add_child(_name_label(WBandBook.name_of(w, _band_sel)))
	side.add_child(_label("Led by %s" % WBandBook.leader_of(w, _band_sel), UiKit.SMALL, DIM))
	side.add_child(UiKit.rule(0.35))
	side.add_child(_gap(6))
	side.add_child(_wrap(band_stands(_band_sel), 18, PALE, 520))
	if not WBandBook.is_row(w, _band_sel):
		var o: Dictionary = WBandBook.OWN[_band_sel]
		side.add_child(_gap(6))
		side.add_child(_wrap(str(o.where), 16, DIM, 520))
		if not (o.folk as Array).is_empty():
			side.add_child(_wrap("With them: %s." % ", ".join(o.folk), 16, DIM, 520))
	elif not w.flags.has("bandgone_" + _band_sel):
		var b: Dictionary = w.bands.rows[_band_sel]
		var me: Vector3 = w.player.global_position
		var c: Vector3 = b.camp
		side.add_child(_gap(6))
		side.add_child(_wrap("Their camp: %s, %d m %s. %s" % [WTerrain.BIOME_NAMES.get(str(w.land_at(c)), "the waste"), int(Vector2(c.x - me.x, c.z - me.z).length()),
			WPlaces.dir_word(Vector2(me.x, me.z), Vector2(c.x, c.z)), {"dawn": "They are on the road at dawn.", "day": "They are on the road by day.", "never": "They never leave it."}.get(str(b.route), "")], 16, DIM, 520))
		if WBands.WANTS.has(str(b.get("want", ""))) and w.flags.has("bandheard_" + _band_sel):
			side.add_child(_gap(6))
			side.add_child(_wrap("What they want: %s." % str(WBands.WANTS[str(b.want)].text).to_lower(), 16, PALE, 520))
		if w.bands.priced(_band_sel):
			var payer: Dictionary = WPlaces.PEOPLE.get(w.bands.payer_of(_band_sel), {})
			side.add_child(_gap(6))
			side.add_child(_wrap("A price of %d coin on %s, paid by %s at %s." % [w.bands.price_of(_band_sel), str(b.leader), str(payer.get("name", "the town")), WPlaces.place_name(str(payer.get("at", "")))], 16, GOLD, 520))
		if w.flags.has("bandnote_" + _band_sel):
			side.add_child(_gap(6))
			side.add_child(_sub("What you found on one of them"))
			side.add_child(_wrap(str(WBands.LETTER_OF.get(_band_sel, "")), 17, PALE, 520))
		var told: Array = []
		for e in WBands.ENDS:
			if str(e.band) == _band_sel and str(e.who) != "" and w.bands.open_end(e):
				var pd: Dictionary = WPlaces.PEOPLE[str(e.who)]
				var line := "%s, at %s" % [pd.name, WPlaces.place_name(str(pd.at))]
				if not line in told:
					told.append(line)
		if not told.is_empty():
			side.add_child(_gap(8))
			side.add_child(_label("Who might hear of them", 16, GOLD))
			for t in told:
				side.add_child(_wrap(t, 17, PALE, 520))
	_band_ends(side, _band_sel)


## The band page's written ends: the one it came to, those still open, and those it can no longer come to.
func _band_ends(side: Control, id: String) -> void:
	var ends: Array = WBandBook.ends_of(w, id)
	if ends.is_empty():
		if WBandBook.OWN.has(id):
			side.add_child(_gap(8))
			side.add_child(_label("How it ends", 16, GOLD))
			side.add_child(_wrap(WBandBook.NO_END, 16, DIM, 520))
		return
	side.add_child(_gap(8))
	side.add_child(_label("How it ended" if WBandBook.ended(w, id) != "" else "How it can end", 16, GOLD))
	for e in ends:
		match str(e[3]):
			"done":
				side.add_child(_wrap("◆ %s %s" % [str(e[1]), str(e[2])], 16, GOLD, 520))
			"open":
				side.add_child(_wrap("◇ %s" % str(e[1]), 16, PALE, 520))
			_:
				side.add_child(_wrap("◇ %s" % str(e[1]), 15, DIM, 520))


func _draw_bestiary() -> void:
	var keys: Array = w.slain_kinds.keys()
	for k in w.lore:
		if not k in keys and not (w.lore[k] as Array).is_empty():
			keys.append(k)
	keys = keys.filter(func(k): return not FoeLore.form_of(str(k)).is_empty())
	keys.sort_custom(func(a, b): return str(FoeLore.form_of(str(a)).name) < str(FoeLore.form_of(str(b)).name))
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 22)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(400, 400)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	sc.add_child(list)
	split.add_child(sc)
	var side := _side_panel(split)
	if keys.is_empty():
		list.add_child(_wrap("Nothing written yet. The first of each form you slay opens its page.", 19, DIM, 380))
		side.add_child(UiKit.empty("No pages", ""))
		return
	if not _bsel in keys:
		_bsel = str(keys[0])
	for k in keys:
		var key := str(k)
		var kd := FoeLore.form_of(key)
		var all := FoeLore.parts_of(str(kd.kind))
		var got: Array = w.lore.get(key, [])
		var row := HBoxContainer.new()
		var b := _action(str(kd.name), func(): _bsel = key; _redraw(), "", GOLD if key == _bsel else PALE)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		if not all.is_empty():
			row.add_child(_label("%d of %d" % [got.size(), all.size()], 15, DIM))
		list.add_child(row)
	var f := FoeLore.form_of(_bsel)
	side.add_child(_name_label(str(f.name)))
	side.add_child(_gap(4))
	if w.slain_kinds.has(_bsel):
		side.add_child(_wrap(w.bestiary_text(f), 18, PALE, 520))
	else:
		side.add_child(_wrap("You have wounded one, and not yet slain one.", 18, DIM, 520))
	var parts := FoeLore.parts_of(str(f.kind))
	side.add_child(_gap(8))
	side.add_child(_sub("What is inside it"))
	if parts.is_empty():
		side.add_child(_wrap("No body to speak of. Anything that strikes it ends it.", 17, DIM, 520))
		return
	var known: Array = w.lore.get(_bsel, [])
	for p in parts:
		if p in known:
			side.add_child(_wrap(FoeLore.line(str(f.kind), p), 17, PALE, 520))
	if known.size() < parts.size():
		side.add_child(_wrap("%d more to learn. Strike a part once, and it is written here." % (parts.size() - known.size()) if not known.is_empty()
			else "Nothing known yet. Strike a part once, and it is written here.", 15, DIM, 520))


func _draw_journal() -> void:
	_clear()
	var st := _label("Day %d    %d of 9 beacons burn    %d nights lived through" % [w.day, w.lit.size(), w.nights], 17, DIM)
	var tabs := [["tasks", "Tasks"], ["ahead", "Ahead"], ["character", "Character"], ["people", "People"], ["bestiary", "Bestiary"]]
	if WBands.on() or not met_bands().is_empty():
		tabs.insert(4, ["bands", "Bands"])
	elif _jtab == "bands":
		_jtab = "tasks"
	_header("Journal", tabs, _jtab, func(t): _jtab = t; _redraw(), st)
	if _jtab == "bands":
		_draw_bands()
		return
	if _jtab == "ahead":
		_draw_ahead()
		return
	if _jtab == "character":
		_draw_character()
		return
	if _jtab == "people":
		_draw_people()
		return
	if _jtab == "bestiary":
		_draw_bestiary()
		return
	_body.add_child(_what_now_row())
	var smokes: String = w.smoke_journal()
	if smokes != "":
		_body.add_child(_wrap(smokes, 16, DIM, 1100))
	var surv: String = w.survey_journal()
	var finds: String = w.finds_journal()
	var hunts: String = w.wanted.journal()
	if surv != "" or finds != "" or hunts != "":
		_body.add_child(_wrap("    ".join([surv, finds, hunts].filter(func(x): return x != "")), 16, DIM, 1100))
	var days: String = WCalendar.journal(w)   # today's feast, and the holy days today and tomorrow (the Calendar)
	if days != "":
		_body.add_child(_wrap(days, 16, DIM, 1100))
	var fests: String = w.festivals.journal()
	if fests != "":
		_body.add_child(_wrap(fests, 16, DIM, 1100))
	var kept: String = w.afterward.journal() if w.afterward else ""
	if kept != "":
		_body.add_child(_wrap(kept, 16, DIM, 1100))
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 22)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(560, 400)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)
	split.add_child(sc)
	var side := _side_panel(split)
	var qs: Array = w.quests.active()
	if qs.is_empty():
		list.add_child(_wrap("No tasks taken up. Ask in the settlements; there is always work.", 19, DIM, 540))
		side.add_child(UiKit.empty("No tasks", ""))
		return
	if _jsel == "" or not w.quests.quests.has(_jsel) or w.quests.quests[_jsel].state != "active":
		_jsel = w.quests.tracked if w.quests.quests.has(w.quests.tracked) else qs[0].id
	for q in qs:
		list.add_child(_quest_row(q))
	if qs.size() < 3:
		list.add_child(_gap(6))
		list.add_child(_wrap("More work is asked for in the settlements: talk to the people, and look for the wanted notices in their towns.", 15, DIM, 520))
	var q: Dictionary = w.quests.quests[_jsel]
	var tracked: bool = w.quests.tracked == q.id
	side.add_child(_name_label(q.title))
	if q.get("main", false):
		side.add_child(_label("The beacon road", UiKit.SMALL, GOLD))
	side.add_child(UiKit.rule(0.35))
	side.add_child(_gap(4))
	side.add_child(_wrap(w.quests.step_text(q), 18, PALE, 380))
	var hint: String = w.quests.next_hint(q)
	if hint != "":
		side.add_child(_wrap(hint, 15, GOLD, 380))
	var t = w.quests.target_of(q)
	if t is Vector3:
		var me: Vector3 = w.player.global_position
		var d := Vector2(t.x - me.x, t.z - me.z).length()
		side.add_child(_label("%d m %s" % [int(d), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(t.x, t.z))], 16, DIM))
	var r: Dictionary = q.get("reward", {})
	if int(r.get("salt", 0)) > 0:
		side.add_child(_gap(6))
		side.add_child(_sub("Reward"))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_icon("salt", 22))
		row.add_child(_label("%d salt" % int(r.salt), 17, PALE))
		for it in r.get("items", []):
			row.add_child(_icon(it[0], 22))
			row.add_child(_label("%d %s" % [int(it[1]), Items.iname(it[0])], 17, PALE))
		side.add_child(row)
	side.add_child(_gap(10))
	if not tracked:
		side.add_child(_action("Follow on the compass", func(): w.quests.tracked = q.id; w.quests.refresh_hud(); _draw_journal(), "", GOLD))
	else:
		side.add_child(_label("◆ Followed on the compass", 17, GOLD))
	if t is Vector3:
		var tv: Vector3 = t
		side.add_child(_action("Show on the map", func(): open_map(); _map_zoom = maxf(_map_zoom, 2.5); _map_center_on(tv)))
	if WQuests.can_drop(q):
		# The people's daily work can be let go, to free its place (asked twice, so it is never let go by a slip)
		if _jdrop != q.id:
			side.add_child(_action("Let it go", func(): _jdrop = q.id; _draw_journal(), "", DIM))
		else:
			side.add_child(_action("Let it go? Press again", func(): _jdrop = ""; w.shared("_rq_qdrop", [Net.me(), q.id]), "", GOLD))


var _jdrop := ""   ## the task asked once to be let go


func _quest_row(q: Dictionary) -> Button:
	var on: bool = q.id == _jsel
	var tracked: bool = w.quests.tracked == q.id
	var b := Button.new()
	b.custom_minimum_size = Vector2(540, 58)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(GOLD, 0.14) if on else Color(1, 1, 1, 0.03)
	sb.border_color = Color(GOLD, 0.85) if tracked else (Color(GOLD, 0.4) if on else Color(1, 1, 1, 0.0))
	sb.border_width_left = 3
	b.add_theme_stylebox_override("normal", sb)
	var hs := sb.duplicate()
	hs.bg_color = Color(1, 1, 1, 0.09) if not on else Color(GOLD, 0.2)
	b.add_theme_stylebox_override("hover", hs)
	b.add_theme_stylebox_override("pressed", hs)
	b.add_theme_stylebox_override("focus", hs)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_right = -10
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_label(("◆  " if tracked else "") + q.title, 19, GOLD if tracked else PALE))
	var sub := _label(w.quests.step_text(q), 14, DIM)
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(sub)
	b.add_child(v)
	b.pressed.connect(func(): _jsel = q.id; _draw_journal())
	return b


# ------------------------------------------------------------------ the journal's character page

var _char_t := 1.0   ## seconds to the character page's next fresh look


## The character page: the body and what is on it, what has been learnt, and how far the road has come.
## Three cards side by side, each scrolling on its own.
func _draw_character() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(row)
	_char_body(_char_card(row, "Body"))
	_char_growth(_char_card(row, "Growth"))
	_char_road(_char_card(row, "The Road"))


## One of the character page's cards, in the skills screen's look, with its name at the top.
func _char_card(parent: Control, title: String) -> VBoxContainer:
	var card := PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(1, 1, 1, 0.03)
	cs.border_color = Color(1, 1, 1, 0.07)
	cs.set_border_width_all(1)
	cs.set_corner_radius_all(4)
	cs.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", cs)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(340, 520)
	parent.add_child(card)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(sc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(col)
	col.add_child(UiKit.heading(title))
	col.add_child(UiKit.rule(0.35))
	return col


## A line of the character page: its name, a thin bar (left out when value is below 0), and what it reads.
func _char_bar(col: Control, name: String, value: float, reads: String, c := GOLD) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	var h := HBoxContainer.new()
	h.add_child(_label(name, 16, PALE))
	var r := _label(reads, 15, DIM)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(r)
	v.add_child(h)
	if value >= 0.0:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.max_value = 1.0
		bar.value = clampf(value, 0.0, 1.0)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(1, 1, 1, 0.08)
		bg.set_corner_radius_all(3)
		var fg := StyleBoxFlat.new()
		fg.bg_color = Color(c, 0.85)
		fg.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		v.add_child(bar)
	col.add_child(v)


## A small heading inside a card.
func _char_head(col: Control, t: String) -> void:
	col.add_child(_gap(6))
	col.add_child(_label(t, UiKit.SMALL, GOLD))


const HURT := Color(0.85, 0.45, 0.35)


func _char_body(col: VBoxContainer) -> void:
	var p = w.player
	var low := func(f: float) -> Color: return HURT if f < 0.2 else GOLD
	var hp: float = maxf(p.health, 0.0) / maxf(1.0, p.max_health)
	_char_bar(col, "Health", hp, "%d of %d" % [ceili(maxf(p.health, 0.0)), int(p.max_health)], low.call(hp))
	_char_bar(col, "Breath", float(p.stamina) / maxf(1.0, float(p.stamina_max)), "%d of %d" % [int(p.stamina), int(p.stamina_max)])
	_char_bar(col, "Hungry" if w.food < 20.0 else "Food", w.food / 100.0, "%d%%" % int(w.food), low.call(w.food / 100.0))
	_char_bar(col, "Weary" if w.rest < 20.0 else "Rest", w.rest / 100.0, "%d%%" % int(w.rest), low.call(w.rest / 100.0))
	if w.dread and (w.night or w.dread.level > 0.5):
		var dl: float = w.dread.level
		_char_bar(col, "Dread", dl / 100.0, "%d%%" % int(dl), HURT if dl >= 50.0 else Color(0.62, 0.58, 0.72))
	if p.relics:
		var f: float = p.relics.faith
		_char_bar(col, "Faith", f, "ready to pray" if f >= 1.0 else "%d%%" % int(f * 100.0))
	# What is worn: the guard it gives, and the plate that is left
	var wn: Dictionary = WArms.worn(w.arms)
	var wear: Dictionary = w.arms.get("wear", {})
	_char_head(col, "Worn")
	if wear.is_empty():
		col.add_child(_label("Nothing worn but rags.", 15, DIM))
	else:
		col.add_child(_label("Guard %d%%    Warmth %s" % [int(round(wn.guard * 100.0)), str(snappedf(wn.warm, 0.5))], 15, PALE))
		for sl in WArms.WEAR_SLOTS:
			if not wear.has(sl[0]):
				continue
			var it: Dictionary = WArms.WEAR.get(str(wear[sl[0]]), {})
			var left := WArms.plate_left(w.arms, sl[0])
			if left >= 0.0:
				var whole := maxf(1.0, float(it.plate))
				_char_bar(col, "%s: %s" % [sl[1], it.get("name", "?")], left / whole, "%d%%" % int(100.0 * left / whole), HURT if left <= 0.0 else GOLD)
			else:
				col.add_child(_label("%s: %s" % [sl[1], it.get("name", "?")], 15, DIM))
	# What is on the body just now: meals, rest, draughts, a great one's power, and what a fall left
	var on: Array = []
	for k in w.meals:
		on.append(["%s" % Items.info(k).get("name", k), "%dm" % ceili(float(w.meals[k][0]) / 60.0), PALE])
	if w.rested > 0.0:
		on.append(["Rested", "%dm" % ceili(w.rested / 60.0), PALE])
	if w.alchemy:
		for e in w.alchemy.active:
			on.append([WAlchemy.EFFECTS[e].name, "%dm" % ceili(float(w.alchemy.active[e]) / 60.0), PALE])
		if w.alchemy.stage() != "":
			on.append([w.alchemy.stage(), "", HURT if w.alchemy.drunk >= WAlchemy.SMASHED else PALE])
		elif w.alchemy.hangover > 0.0:
			on.append(["Hungover", "%dm" % ceili(w.alchemy.hangover / 60.0), DIM])
	if w.power != "" and w.power_left > 0.0:
		on.append([str(Items.POWERS.get(w.power, {}).get("name", w.power)), "%dm" % ceili(w.power_left / 60.0), GOLD])
	# What a foe left on you, while it lasts (Wasteland.afflict)
	for a in char_afflictions():
		on.append([a[0], "%ds" % ceili(float(a[1])), HURT])
	if w.get("smokeways") != null and w.smokeways.nic != null and float(w.smokeways.nic.crave) > 0.05:
		on.append(["Craving a smoke", "", HURT if float(w.smokeways.nic.crave) >= 0.5 else DIM])
	_char_wounds(col)
	_char_falls(col)
	_char_head(col, "On you now")
	if on.is_empty():
		col.add_child(_label("Nothing eaten or drunk is working.", 15, DIM))
	for o in on:
		var h := HBoxContainer.new()
		var l := _wrap(str(o[0]), 15, o[2], 250)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		if str(o[1]) != "":
			h.add_child(_label(str(o[1]), 15, DIM))
		col.add_child(h)
	_char_cat(col)


## What a foe has left on the body just now: [what, seconds left] (Wasteland.afflict and its tick).
const AFFLICT_WORDS := [["_burn", "On fire"], ["_slow", "Tar on your legs"], ["_freeze", "Frozen to the bone"], ["_root", "Held fast"],
	["_blind", "Blinded"], ["_lure_t", "Drawn by a bog-light"]]

func char_afflictions() -> Array:
	var out: Array = []
	for a in AFFLICT_WORDS:
		var t: float = float(w.get(a[0])) if w.get(a[0]) != null else 0.0
		if t > 0.0:
			out.append([a[1], t])
	return out


## The wounds of a fight (WWounds): each, what it does, and where they are treated.
func _char_wounds(col: VBoxContainer) -> void:
	var wo: WWounds = w.wounds
	if wo == null or wo.open.is_empty():
		return
	_char_head(col, "Wounds")
	for k in wo.open:
		col.add_child(_wrap("%s: %s" % [wo.title(k), wo.does(k)], 15, HURT, 300))
	if wo.grey > 0.05:
		col.add_child(_wrap("Blood lost: the sight greys.", 15, HURT, 300))
	col.add_child(_label("Treat them on the pack's Body page.", 14, DIM))


## Your cat (WCat), and its kit: how it is, what it wears, and how long it is fed.
func _char_cat(col: VBoxContainer) -> void:
	for c in [w.cat, w.get("kit")]:
		if c == null or not is_instance_valid(c):
			continue
		var cat: WCat = c
		_char_head(col, "Your cat" if cat == w.cat else "The other cat")
		var nm := cat.cat_name if cat.cat_name != "" else "Unnamed"
		if cat.young():
			nm = cat._kit_text()
		col.add_child(_label(nm, 15, PALE))
		var hp: float = maxf(cat.hp, 0.0) / WCat.HP_MAX
		_char_bar(col, "Health", hp, "%d of %d" % [ceili(maxf(cat.hp, 0.0)), int(WCat.HP_MAX)], HURT if hp < 0.2 else GOLD)
		_char_bar(col, "Breath", cat.breath / maxf(1.0, cat.breath_top()), "%d of %d" % [int(cat.breath), int(cat.breath_top())])
		var fed: float = cat.fed_left()
		_char_bar(col, "Fed" if fed > 0.0 else "Hungry", fed / WCat.FEED_CAP, ("%dh" % ceili(fed)) if fed > 0.0 else "feed it meat", GOLD if fed > 0.0 else HURT)
		if cat.barding != "":
			col.add_child(_label("Wears %s" % str(WCat.BARDING.get(cat.barding, {}).get("name", cat.barding)), 15, DIM))


## What the last falls left (0.42, WFalls): each wound, what it does and when it knits; the guns gone
## rusty in the hand; and a dark that remembers a night's fall.
func _char_falls(col: VBoxContainer) -> void:
	var f: WFalls = w.scars
	if f == null:
		return
	var dark: bool = f.dark_night == int(w.nights) + 1
	if f.wounds.is_empty() and f.rust.is_empty() and not dark:
		return
	_char_head(col, "Since your fall")
	for k in f.wounds:
		var wd: Dictionary = WFalls.WOUNDS[k]
		var bad := int(f.wounds[k][1])
		var does := str(wd.text)
		if k == "ribs":
			does = does % int(float(wd.hp) * bad)
		elif k == "hands":
			does = does % int(round(float(wd.kick) * bad * 100.0))
		var h := HBoxContainer.new()
		var l := _wrap("%s%s: %s" % [wd.name, " (badly)" if bad > 1 else "", does], 15, HURT, 250)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(_label("%dh" % ceili(float(f.wounds[k][0])), 15, DIM))
		col.add_child(h)
	for g in f.rust:
		var h := HBoxContainer.new()
		var l := _wrap("Rusty hands: %s works one rank lower" % WFalls._gun_name(g), 15, HURT, 250)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(_label("%dh" % ceili(float(f.rust[g])), 15, DIM))
		col.add_child(h)
	if dark:
		col.add_child(_wrap("The dark remembers you: tonight dread rises half as fast again.", 15, HURT, 300))
	if not f.wounds.is_empty():
		col.add_child(_label("A town's healer treats wounds for %d salt each." % WFalls.TREAT_COST, 14, DIM))


func _char_growth(col: VBoxContainer) -> void:
	var s: WSkills = w.skills
	if s.level < WSkills.MAX_LEVEL:
		_char_bar(col, "Level %d" % s.level, float(s.xp) / maxf(1.0, WSkills.need(s.level)), "%d of %d" % [s.xp, WSkills.need(s.level)])
	else:
		_char_bar(col, "Level %d" % s.level, 1.0, "the last level")
	if s.renown > 0 or s.renown_xp > 0:
		_char_bar(col, "Renown %d" % s.renown, float(s.renown_xp) / WSkills.RENOWN_STEP, "%d of %d" % [s.renown_xp, WSkills.RENOWN_STEP])
	if s.title() != "":
		col.add_child(_label("Called %s in the far towns" % s.title(), 15, DIM))
	var lines: Array = []
	if s.points > 0:
		lines.append("%d skill point%s to spend" % [s.points, "" if s.points == 1 else "s"])
	if w.trades.trade != "":
		lines.append("Trade: %s" % w.trades.tname(w.trades.trade))
	if not lines.is_empty():
		col.add_child(_wrap("    ".join(lines), 15, PALE, 320))
	# Each skill learnt, by its tree, and how far
	var learnt := char_skills()
	if not learnt.is_empty():
		_char_head(col, "Skills")
		for t in learnt:
			col.add_child(_wrap("%s: %s" % [t[0], ", ".join(t[1])], 14, PALE, 320))
	if s.points > 0:
		col.add_child(_action("Open the skills", func(): open_skills(), Game.key_text("skills"), GOLD))
	# The hand: how steady the shots are, and each weapon used
	_char_head(col, "The hand")
	for kind in s.shot_kinds():
		var sl := s.shot_level(kind)
		_char_bar(col, "%s: %s" % [WSkills.KINDS[kind].name, WSkills.SHOT_RANKS[sl]], s.shot_progress(kind), "rank %d of %d" % [sl, WSkills.SHOT_MAX])
	var ids: Array = s.use.keys().filter(func(k): return int(s.use[k]) > 0 or k in WSkills.STARTERS)
	for g in WSkills.STARTERS:
		if not g in ids:
			ids.append(g)
	ids.sort_custom(func(a, b): return int(s.use.get(a, 0)) > int(s.use.get(b, 0)))
	for id in ids:
		var lv := s.use_level(id)
		var nm := "The blade" if id == "blade" else str(ArmsDB.GUNS.get(id, {}).get("name", id))
		var rusty: bool = s.rust.has(id)
		_char_bar(col, nm, s.use_progress(id), WSkills.USE_RANKS[lv] + (", works as %s" % WSkills.USE_RANKS[s.hand_level(id)] if rusty else ""), HURT if rusty else GOLD)
		var tn := s.techs(str(id))
		if tn > 0:
			var names: Array = (WSkills.TECHNIQUES[id] as Array).slice(0, tn).map(func(x): return str(x[0]))
			col.add_child(_wrap("Learnt: %s" % ", ".join(names), 14, DIM, 320))
	if not s.boons.is_empty():
		_char_head(col, "Beacon boons")
		for b in s.boons:
			var bd: Dictionary = WSkills.BOONS.get(b, {})
			col.add_child(_wrap("%s: %s" % [bd.get("name", b), bd.get("text", "")], 14, PALE, 320))
	if not s.rewards.is_empty():
		_char_head(col, "Renown rewards")
		for r in s.rewards:
			col.add_child(_wrap(str(WSkills.RENOWN_REWARDS.get(r, {}).get("name", r)), 14, PALE, 320))


## The skills learnt, by tree: [tree's name, ["Hardy 2 of 3", ...]], the trees with none left out.
func char_skills() -> Array:
	var out: Array = []
	var s: WSkills = w.skills
	for t in WSkills.TREES:
		var got: Array = []
		for id in WSkills.TREES[t].skills:
			var r := s.rank(str(id))
			if r <= 0:
				continue
			var sd: Dictionary = WSkills.SKILLS.get(id, {})
			var most := int(sd.get("ranks", 1))
			got.append(str(sd.get("name", id)) if most <= 1 else "%s %d of %d" % [str(sd.get("name", id)), r, most])
		if not got.is_empty():
			out.append([str(WSkills.TREES[t].name), got])
	return out


func _char_road(col: VBoxContainer) -> void:
	_char_bar(col, "Beacons", w.lit.size() / 9.0, "%d of 9 burn" % w.lit.size())
	col.add_child(_label("Day %d    %d nights lived through" % [w.day, w.nights], 15, DIM))
	if w.endings:
		var lv: int = w.endings.leaves_read()
		_char_bar(col, "Leaves of Brelm's journal", float(lv) / WEndings.LEAVES, "%d of %d read" % [lv, WEndings.LEAVES])
	if w.hall and w.hall.pages_read() > 0:
		_char_bar(col, "The Tenth Page", w.hall.pages_read() / 6.0, "%d of 6 leaves" % w.hall.pages_read())
	_char_bar(col, "Bestiary", w.bestiary_pct() / 100.0, "%d of %d forms" % [w.slain_kinds.size(), w.bestiary_total()])
	_char_bar(col, "The map", w.map_pct() / 100.0, "%d%%" % w.map_pct())
	var places := 0
	for k in WPlaces.SETTLEMENTS:
		if w.visited.has(k):
			places += 1
	_char_bar(col, "Towns and camps", float(places) / maxf(1.0, WPlaces.SETTLEMENTS.size()), "%d of %d" % [places, WPlaces.SETTLEMENTS.size()])
	var dn: int = w.quests.quests.values().filter(func(q): return q.get("state", "") == "done").size()
	col.add_child(_label("Tasks done: %d    under way: %d" % [dn, w.quests.active().size()], 15, PALE))
	if w.cat:
		col.add_child(_label("Your cat: %s" % (w.cat.cat_name if w.cat.cat_name != "" else "unnamed"), 15, PALE))
	# Standing in the towns that know you
	var st: Array = []
	for k in w.rep:
		if WPlaces.SETTLEMENTS.has(k) and int(w.rep[k]) > 0:
			st.append(k)
	if not st.is_empty():
		_char_head(col, "Standing")
		st.sort_custom(func(a, b): return int(w.rep[a]) > int(w.rep[b]))
		for k in st:
			var n := int(w.rep[k])
			var title: String = w.town_roads.honour_title(k)
			var to: int = WTownRoads.HONOUR_FRIEND if n < WTownRoads.HONOUR_FRIEND else WTownRoads.HONOUR_WARDEN
			_char_bar(col, WPlaces.SETTLEMENTS[k].name, float(n) / float(WTownRoads.HONOUR_WARDEN), title if title != "" else "%d of %d toward Friend" % [n, to])


# ------------------------------------------------------------------ the journal's Ahead page

## The road ahead (0.51): what the fellowship has opened and what waits further on, so there is always
## something seen and not yet had. The nine fires run across the top as a road; each opens a new thing to do
## (Wasteland.FIRE_VERBS), new pieces to build (WBuildTiers), a harder wall, and new arms (WArms.OPENS). Three
## more pages sit beside them: the great ones, levels and renown, and standing in the towns. What is not yet
## had is shown greyed, with what opens it, and never hidden, save what the last fire opens until eight burn.
var _ahead: Variant = 1   ## the page open: 1 to 9 a fire, or "great", "renown", "towns"

const AHEAD_NODE := 58.0


func _draw_ahead() -> void:
	var lit: int = w.most_lit()
	if typeof(_ahead) == TYPE_INT and (int(_ahead) < 1 or int(_ahead) > 9):
		_ahead = clampi(lit + 1, 1, 9)
	_body.add_child(_ahead_road(lit))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 10)
	var felled := WBuildTiers.great_felled(w)
	var friends := 0
	for k in w.rep:
		if WPlaces.SETTLEMENTS.has(k) and int(w.rep[k]) >= WTownRoads.HONOUR_FRIEND:
			friends += 1
	chips.add_child(_label("Beside the road:", 15, DIM))
	chips.add_child(_chip("Great ones  %d of %d" % [felled, maxi(felled, w.lairs.size())], str(_ahead) == "great", func(): _ahead = "great"; _redraw()))
	chips.add_child(_chip("Level %d%s" % [w.skills.level, ("  ·  Renown %d" % w.skills.renown) if w.skills.renown > 0 else ""], str(_ahead) == "renown", func(): _ahead = "renown"; _redraw()))
	chips.add_child(_chip("Towns  %d friend%s" % [friends, "" if friends == 1 else "s"], str(_ahead) == "towns", func(): _ahead = "towns"; _redraw()))
	_body.add_child(chips)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 22)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(640, 360)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	split.add_child(sc)
	var side := _side_panel(split)
	match str(_ahead):
		"great":
			_ahead_great(grid, side)
		"renown":
			_ahead_renown(grid, side)
		"towns":
			_ahead_towns(grid, side)
		_:
			_ahead_fire(int(_ahead), lit, grid, side)


## The nine fires as a road: a ring for each, gold where it burns, ringed where it is next, grey beyond,
## with the new thing it lets you do beneath.
func _ahead_road(lit: int) -> HBoxContainer:
	var road := HBoxContainer.new()
	road.add_theme_constant_override("separation", 0)
	road.alignment = BoxContainer.ALIGNMENT_CENTER
	for n in range(1, 10):
		if n > 1:
			var seg := ColorRect.new()
			seg.color = Color(GOLD, 0.8) if n <= lit else (Color(GOLD, 0.35) if n == lit + 1 else Color(1, 1, 1, 0.1))
			seg.custom_minimum_size = Vector2(34, 3)
			seg.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var pad := VBoxContainer.new()
			pad.add_child(_gap(AHEAD_NODE * 0.5 - 1.0))
			pad.add_child(seg)
			pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			road.add_child(pad)
		road.add_child(_ahead_node(n, lit))
	return road


func _ahead_node(n: int, lit: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.custom_minimum_size = Vector2(96, 0)
	var on: bool = typeof(_ahead) == TYPE_INT and int(_ahead) == n
	var burns := n <= lit
	var next := n == lit + 1
	var b := Button.new()
	b.text = str(n)
	b.custom_minimum_size = Vector2(AHEAD_NODE, AHEAD_NODE)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(0.12, 0.1, 0.08) if burns else (GOLD if next else Color(DIM, 0.6)))
	b.add_theme_color_override("font_hover_color", Color(0.12, 0.1, 0.08) if burns else PALE)
	b.add_theme_color_override("font_focus_color", Color(0.12, 0.1, 0.08) if burns else PALE)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(int(AHEAD_NODE * 0.5))
		sb.bg_color = Color(GOLD, 0.95 if st == "normal" else 1.0) if burns else Color(1, 1, 1, 0.1 if st != "normal" else 0.03)
		sb.border_color = PALE if on else (GOLD if burns or next else Color(1, 1, 1, 0.14))
		sb.set_border_width_all(3 if on else (2 if next else 1))
		if burns:
			sb.shadow_color = Color(GOLD, 0.35)
			sb.shadow_size = 6
		b.add_theme_stylebox_override(st, sb)
	b.tooltip_text = "The %s fire: %s" % [WBuildTiers.ORDINAL[n], _verb_of(n, lit)[0]]
	b.pressed.connect(func(): _ahead = n; _redraw())
	v.add_child(b)
	var nm := _label(_verb_of(n, lit)[0], 16, PALE if burns else (GOLD if next else Color(DIM, 0.7)))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var st := _label("Burns" if burns else ("Next" if next else ""), 13, GOLD if burns else DIM)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	return v


## A fire's new way, [name, what it lets you do]: the last fire's is not told until eight burn.
func _verb_of(n: int, lit: int) -> Array:
	var v: Array = Wasteland.FIRE_VERBS.get(n, ["", ""])
	if n == 9 and lit < 8:
		return ["?", "What the last fire opens is not told until eight burn."]
	return v


## Everything a fire opens: [kind, glyph, name, text], in the order a player meets it.
func ahead_unlocks(n: int) -> Array:
	var out: Array = []
	for r in WBuildTiers.RUNGS:
		if int(r.need.get("fires", 0)) == n and r.need.size() == 1:
			for k in r.pieces:
				var pc: Dictionary = Items.PIECES.get(k, {})
				out.append(["build", "pc_" + k, str(pc.get("name", k)), str(pc.get("text", ""))])
	for t in WBuildTiers.MATERIALS.size():
		var m: Dictionary = WBuildTiers.MATERIALS[t]
		if int(m.need.get("fires", 0)) == n:
			out.append(["wall", str(m.cost.keys()[0]), "%s walls" % m.name, "Walls, windows, doorways and floors built up in %s: %s times as strong as timber." % [str(m.name).to_lower(), str(snappedf(float(m.hp), 0.1))]])
	var arms: Array = WArms.OPENS.keys().filter(func(id): return int(WArms.OPENS[id]) == n)
	for id in arms:
		out.append(["arm", id, _ahead_arm_name(id), "Made at an armoury." if not ArmsDB.ATTACHMENTS.has(id) else "A part for your guns, fitted at an armoury."])
	for rc in Items.RECIPES:
		if int(rc.get("fires", 0)) == n:
			out.append(["make", str(rc.id), Items.iname(str(rc.id)), "Made at a workbench."])
	if Wasteland.VERB_BOOKS.has(n):
		out.append(["book", str(Wasteland.VERB_BOOKS[n]), Items.iname(str(Wasteland.VERB_BOOKS[n])), "Known to the whole fellowship when this fire burns."])
	return out


static func _ahead_arm_name(id: String) -> String:
	for t in [ArmsDB.GUNS, ArmsDB.ATTACHMENTS, ArmsDB.MELEE, ArmsDB.GRENADES, ArmsDB.GADGETS]:
		if (t as Dictionary).has(id):
			return str(t[id].get("name", id))
	return Items.iname(id)


## One thing on the Ahead page: its picture and name, greyed with what opens it while it is not had.
func _ahead_tile(glyph: String, title: String, sub: String, had: bool, tip := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(204, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(GOLD, 0.08) if had else Color(1, 1, 1, 0.025)
	sb.border_color = Color(GOLD, 0.45) if had else Color(1, 1, 1, 0.07)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	p.tooltip_text = title + ("\n" + tip if tip != "" else "")
	p.set_meta("ahead_had", had)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if glyph != "":
		var g := WGlyph.make(glyph, 38)
		g.dim = not had
		h.add_child(g)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := _label(title, 15, PALE if had else Color(DIM, 0.75))
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size.x = 140
	v.add_child(nm)
	if sub != "":
		var sl := _label(sub, 13, GOLD if had else Color(LOCKED_C, 0.8))
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.custom_minimum_size.x = 140
		v.add_child(sl)
	h.add_child(v)
	if not had:
		p.modulate = Color(1, 1, 1, 0.8)
	return p


func _ahead_fire(n: int, lit: int, grid: Control, side: VBoxContainer) -> void:
	var burns := n <= lit
	var next := n == lit + 1
	var v := _verb_of(n, lit)
	var need := "Light the %s fire" % WBuildTiers.ORDINAL[n]
	side.add_child(_name_label("The %s fire" % WBuildTiers.ORDINAL[n]))
	if burns and n <= w.lit.size() and int(w.lit[n - 1]) < WPlaces.BEACONS.size():
		side.add_child(_label(str(WPlaces.BEACONS[int(w.lit[n - 1])].name), 16, GOLD))
	side.add_child(_label("It burns" if burns else ("Your next fire" if next else "%d fires away" % (n - lit)), 15, GOLD if burns or next else DIM))
	side.add_child(_gap(4))
	side.add_child(_label("A new way: %s" % v[0], 18, PALE if burns else GOLD))
	side.add_child(_wrap(str(v[1]), 16, PALE if burns else DIM, 330))
	side.add_child(_gap(6))
	side.add_child(_wrap("Each fire lit also gives everyone who stood near it a boon, chosen from three.", 15, DIM, 330))
	var items := ahead_unlocks(n) if n < 9 or lit >= 8 else []
	var counts := {}
	for it in items:
		counts[it[0]] = int(counts.get(it[0], 0)) + 1
	var said: Array = []
	for k in [["build", "thing to build", "things to build"], ["wall", "harder wall", "harder walls"], ["arm", "arm or part", "arms and parts"], ["make", "thing to make", "things to make"], ["book", "book", "books"]]:
		if counts.has(k[0]):
			said.append("%d %s" % [counts[k[0]], k[1] if counts[k[0]] == 1 else k[2]])
	if not said.is_empty():
		side.add_child(_wrap("It opens %s." % ", ".join(said), 15, PALE, 330))
	if next:
		side.add_child(_gap(6))
		side.add_child(_wrap("The beacon road in the journal's Tasks shows where the next dark beacon stands and what its bowl wants.", 15, GOLD, 330))
	grid.add_child(_ahead_tile("", "A new way: %s" % v[0], "Yours" if burns else need, burns, str(v[1])))
	for it in items:
		grid.add_child(_ahead_tile(str(it[1]), str(it[2]), "Open" if burns else need, burns, str(it[3])))
	if items.is_empty() and n == 9 and lit < 8:
		grid.add_child(_wrap("The last fire's gifts are not written yet.", 16, DIM, 400))


func _ahead_great(grid: Control, side: VBoxContainer) -> void:
	var felled := WBuildTiers.great_felled(w)
	side.add_child(_name_label("The great ones"))
	side.add_child(_label("%d felled" % felled, 16, GOLD))
	side.add_child(_wrap("Each land has a great one in its lair. A great one felled leaves a trophy with a power of its own, and its own fittings for your guns.", 16, DIM, 330))
	for r in WBuildTiers.RUNGS:
		if r.need.has("great"):
			var had := felled >= int(r.need.great)
			for k in r.pieces:
				var pc: Dictionary = Items.PIECES.get(k, {})
				grid.add_child(_ahead_tile("pc_" + k, str(pc.get("name", k)), "Open" if had else WBuildTiers.need_text(r.need), had, str(pc.get("text", ""))))
	for l in w.lairs:
		var down: bool = w.flags.has("lair_" + str(l.id))
		var land := WWanted.land_name(str(l.land))
		grid.add_child(_ahead_tile("fit_" + str(l.land), str(l.name) if down else "The great one of %s" % land, "Felled" if down else "Not yet felled", down))


func _ahead_renown(grid: Control, side: VBoxContainer) -> void:
	var s: WSkills = w.skills
	side.add_child(_name_label("Levels and renown"))
	if s.level < WSkills.MAX_LEVEL:
		_char_bar(side, "Level %d" % s.level, float(s.xp) / maxf(1.0, WSkills.need(s.level)), "%d of %d" % [s.xp, WSkills.need(s.level)])
	else:
		_char_bar(side, "Level %d" % s.level, 1.0, "the last level")
	_char_bar(side, "Renown %d" % s.renown, float(s.renown_xp) / WSkills.RENOWN_STEP, "%d of %d" % [s.renown_xp, WSkills.RENOWN_STEP])
	side.add_child(_wrap("Each level gives a skill point. Past level %d, what you earn fills renown instead, and the far lands fill it at any level. Each step of renown gives a reward of your choice." % WSkills.MAX_LEVEL, 15, DIM, 330))
	if s.renown_picks > 0:
		side.add_child(_label("%d reward%s to choose" % [s.renown_picks, "" if s.renown_picks == 1 else "s"], 16, GOLD))
	var late: bool = s.level >= WSkills.LATE_LEVEL
	for id in WSkills.SKILLS:
		var sk: Dictionary = WSkills.SKILLS[id]
		if int(sk.get("level", 0)) >= WSkills.LATE_LEVEL:
			grid.add_child(_ahead_tile("", str(sk.name), "A late skill" if late else "At level %d" % int(sk.level), late, str(sk.text)))
	var steps: Array = WSkills.RENOWN_REWARDS.keys().filter(func(r): return WSkills.RENOWN_REWARDS[r].has("at"))
	steps.sort_custom(func(a, b): return int(WSkills.RENOWN_REWARDS[a].at) < int(WSkills.RENOWN_REWARDS[b].at))
	for r in steps:
		var rw: Dictionary = WSkills.RENOWN_REWARDS[r]
		var taken: bool = s.has_reward(r)
		var ready: bool = not taken and s.renown >= int(rw.at)
		grid.add_child(_ahead_tile("", str(rw.name), "Yours" if taken else ("Ready to choose" if ready else "At renown %d" % int(rw.at)), taken or ready, str(rw.text)))


func _ahead_towns(grid: Control, side: VBoxContainer) -> void:
	side.add_child(_name_label("Standing in the towns"))
	side.add_child(_wrap("What you do for a town, and on the roads near it, raises your standing there.", 16, DIM, 330))
	for st in [[WTownRoads.HONOUR_FRIEND, "Friend: its inn's beds are yours, free."], [WTownRoads.HONOUR_GIFT, "A gift from its folk, once: a rare fitting and coin."], [WTownRoads.HONOUR_WARDEN, "Warden: its roads are yours to keep."]]:
		side.add_child(_wrap("At %d standing. %s" % st, 15, PALE, 330))
	side.add_child(_wrap("Make the roads about a town safe and you learn its way of building.", 15, PALE, 330))
	var known: Array = []
	for k in WPlaces.SETTLEMENTS:
		if w.visited.has(k):
			known.append(k)
	known.sort_custom(func(a, b): return int(w.rep.get(a, 0)) > int(w.rep.get(b, 0)))
	for k in known:
		var n := int(w.rep.get(k, 0))
		var nm: String = WPlaces.SETTLEMENTS[k].name
		var title: String = w.town_roads.honour_title(k)
		var to := WTownRoads.HONOUR_FRIEND if n < WTownRoads.HONOUR_FRIEND else (WTownRoads.HONOUR_GIFT if n < WTownRoads.HONOUR_GIFT else WTownRoads.HONOUR_WARDEN)
		var sub := title if n >= WTownRoads.HONOUR_WARDEN else "%s%d of %d to %s" % [(title + "  ·  ") if title != "" else "", n, to, "Friend" if to == WTownRoads.HONOUR_FRIEND else ("the gift" if to == WTownRoads.HONOUR_GIFT else "Warden")]
		grid.add_child(_ahead_tile("", nm, sub, n >= WTownRoads.HONOUR_FRIEND))
	for r in WBuildTiers.RUNGS:
		if r.need.has("town"):
			var had := WBuildTiers.met(w, r.need)
			for k in r.pieces:
				var pc: Dictionary = Items.PIECES.get(k, {})
				grid.add_child(_ahead_tile("pc_" + k, str(pc.get("name", k)), "Open" if had else WBuildTiers.need_text(r.need), had, str(pc.get("text", ""))))
	var unseen := WPlaces.SETTLEMENTS.size() - known.size()
	if unseen > 0:
		grid.add_child(_ahead_tile("", "%d more town%s and camp%s" % [unseen, "" if unseen == 1 else "s", "" if unseen == 1 else "s"], "Not yet found", false))


# ------------------------------------------------------------------ the map

func open_map() -> void:
	_open("map")


var _map_zoom := 1.0
var _map_seen := false
var _map_frame: Control
var _map_off := Vector2.ZERO   ## where the map's top left sits inside its window
var _map_canvas: Control
var _map_fog: Control
var _map_drag := false
const MAP_VIEW := 640.0
const MAP_ZOOM_MAX := 40.0     ## close enough to read the city's quarters
const MARKS_ZOOM := 2.5        ## further out than this the map shows only the land, its towns and the fellowship
const CITY_ZOOM := 24.0        ## from here the city is drawn: walls, streets, quarters and attractions
const CITY_ZOOM2 := 32.0       ## and from here its lesser places too


func _draw_map() -> void:
	_clear()
	if _map_tex == null:
		if _map_img == null:
			# (never begun: drawn here and now)
			_map_img = Image.create(MAP_PX, MAP_PX, false, Image.FORMAT_RGB8)
			_map_task = 0
			while _map_task < MAP_PX * MAP_PX:
				_map_task = _map_more(_map_img, MAP_PX)
		# Opened before the background drawing is done: what it has so far, and the rest comes in while the map is
		# open (prepare_map, faster then), where it used to be drawn all at once here, seconds with the game held
		_map_tex = ImageTexture.create_from_image(_map_img)
		_fog_img = Image.create(Wasteland.REVEAL_N, Wasteland.REVEAL_N, false, Image.FORMAT_L8)
		_fog_tex = ImageTexture.create_from_image(_fog_img)
		map_dirty = true
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(MAP_VIEW, MAP_VIEW)
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	holder.gui_input.connect(_map_input)
	_map_canvas = Control.new()
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_map_canvas)
	var tr := TextureRect.new()
	tr.texture = _map_tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.add_child(tr)
	var fog := TextureRect.new()
	fog.texture = _fog_tex
	fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fog.stretch_mode = TextureRect.STRETCH_SCALE
	fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.material = _fog_mat()
	_map_canvas.add_child(fog)
	_map_fog = fog
	_map_draw = MapDraw.new()
	_map_draw.w = w
	_map_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.add_child(_map_draw)
	# Over the map, fixed in place: north, the scale, a thin frame
	_map_frame = MapFrame.new()
	_map_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_frame.size = Vector2(MAP_VIEW, MAP_VIEW)
	holder.add_child(_map_frame)
	hb.add_child(holder)
	if not _map_seen:
		# The first look: close enough to see the land walked so far, not a dot on a sea of dark
		_map_seen = true
		_map_zoom = 5.0
	_map_center_on(w.player.global_position)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()   # the name of the land, and the way out, as on every screen
	head.add_child(_title("The Ashen Waste"))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(fill)
	head.add_child(_close_btn())
	side.add_child(head)
	side.add_child(_rule())
	# The rest scrolls beside the map, so at the largest text the screen still fits (the map sets its height)
	var info_sc := ScrollContainer.new()
	info_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_sc.custom_minimum_size.x = 350
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_sc.add_child(info)
	side.add_child(info_sc)
	info.add_child(_label("Seed %d.  Day %d.  %d of 9 beacons burn." % [w.world_seed, w.day, w.lit.size()], UiKit.LABEL, DIM))
	info.add_child(_gap(4))
	# What the marks mean, as one group in the kit's light frame: the mark in gold, its meaning beside it
	info.add_child(_sub("The marks"))
	var key_box := UiKit.light_box()
	var keys := GridContainer.new()
	keys.columns = 2
	keys.add_theme_constant_override("h_separation", 10)
	keys.add_theme_constant_override("v_separation", 2)
	var marks := [["◆", "your task"], ["●", "settlement"], ["▲", "beacon, bright when burning"], ["■", "ruin"], ["✶", "lair of a great one"],
			["⌂", "your base, gold once named"], ["+", "your bed"], ["✕", "what you left when you fell"], ["⚑", "a marked spot"]]
	if Net.online:
		marks.append(["○", "a friend not heard from lately, where last seen"])
	for k in marks:
		var g := _label(k[0], UiKit.LABEL, GOLD)
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.custom_minimum_size.x = 18
		keys.add_child(g)
		keys.add_child(_label(k[1], UiKit.LABEL, PALE))
	key_box.add_child(keys)
	info.add_child(key_box)
	info.add_child(_gap(6))
	info.add_child(_sub("Moving about"))
	info.add_child(_wrap("Scroll to zoom, drag to move. The walking keys move it too, and + and - zoom; on a pad, the left stick and the triggers. Right click marks a spot for everyone, on the map and the compass (Y on a pad marks the middle). Right click a mark, or Y over it, takes it away. Far out the map shows only the towns and the fellowship; close in on Saint Hesk's Crossing to read its quarters.", UiKit.SMALL, DIM, 330))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_chip("Find me", false, func(): _map_center_on(w.player.global_position)))
	row.add_child(_chip("Whole map", false, func(): _map_zoom = 1.0; _map_center_on(Vector3.ZERO)))
	if not w.map_marks.is_empty():
		row.add_child(_chip("Clear marks", false, func(): w.clear_marks(); _redraw.call_deferred()))
	info.add_child(row)
	if not w.quests.tracked.is_empty() and w.quests.quests.has(w.quests.tracked):
		var q: Dictionary = w.quests.quests[w.quests.tracked]
		info.add_child(_gap(8))
		info.add_child(_sub(q.title))
		info.add_child(_wrap(w.quests.step_text(q), UiKit.LABEL, PALE, 330))
	hb.add_child(side)
	_body.add_child(hb)
	_update_fog()


func _map_layout() -> void:
	if not is_instance_valid(_map_canvas):
		return
	var full := MAP_VIEW * _map_zoom
	_map_off.x = clampf(_map_off.x, MAP_VIEW - full, 0.0)
	_map_off.y = clampf(_map_off.y, MAP_VIEW - full, 0.0)
	_map_canvas.position = _map_off
	_map_canvas.size = Vector2(full, full)
	for c in _map_canvas.get_children():
		c.position = Vector2.ZERO
		c.size = Vector2(full, full)
	# The unknown is black, the sea and its isles too, until walked or seen from a lit beacon
	_map_fog.position = Vector2.ZERO
	_map_fog.size = Vector2(full, full)
	_map_draw.zoom = _map_zoom
	_map_draw.queue_redraw()
	if is_instance_valid(_map_frame):
		_map_frame.zoom = _map_zoom
		_map_frame.queue_redraw()


func _map_center_on(p: Vector3) -> void:
	var full := MAP_VIEW * _map_zoom
	var m := Vector2((p.x + WIsles.MAP_HALF) / (WIsles.MAP_HALF * 2.0), (p.z + WIsles.MAP_HALF) / (WIsles.MAP_HALF * 2.0)) * full
	_map_off = Vector2(MAP_VIEW, MAP_VIEW) * 0.5 - m
	_map_layout()


## Map point (inside the window) to the world, and back.
func _map_world(v: Vector2) -> Vector3:
	var u := (v - _map_off) / (MAP_VIEW * _map_zoom)
	return Vector3(u.x * WIsles.MAP_HALF * 2.0 - WIsles.MAP_HALF, 0, u.y * WIsles.MAP_HALF * 2.0 - WIsles.MAP_HALF)


func _map_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var at: Vector2 = e.position
		var before := (at - _map_off) / _map_zoom
		_map_zoom = clampf(_map_zoom * (1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 1.0, MAP_ZOOM_MAX)
		_map_off = at - before * _map_zoom
		_map_layout()
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_map_drag = e.pressed
		accept_event()
	elif e is InputEventMouseMotion and _map_drag:
		_map_off += e.relative
		_map_layout()
		accept_event()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		# Taking away a mark is easy at any zoom: within about 12 pixels of it
		w.toggle_mark(_map_world(e.position), 12.0 / (MAP_VIEW * _map_zoom) * WIsles.MAP_HALF * 2.0)
		w.sfx("tick", -6)
		_map_draw.queue_redraw()
		accept_event()


## The map without a mouse: the walking keys or the left stick move it, the triggers or + and - zoom about its middle.
func _map_keys(d: float) -> void:
	if not is_instance_valid(_map_canvas) or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var mv := Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.2)
	var z := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	if Input.is_physical_key_pressed(KEY_EQUAL) or Input.is_physical_key_pressed(KEY_KP_ADD):
		z += 1.0
	if Input.is_physical_key_pressed(KEY_MINUS) or Input.is_physical_key_pressed(KEY_KP_SUBTRACT):
		z -= 1.0
	if absf(z) < 0.15:
		z = 0.0
	if mv == Vector2.ZERO and z == 0.0:
		return
	if z != 0.0:
		var mid := Vector2(MAP_VIEW, MAP_VIEW) * 0.5
		var before := (mid - _map_off) / _map_zoom
		_map_zoom = clampf(_map_zoom * exp(z * d * 1.6), 1.0, MAP_ZOOM_MAX)
		_map_off = mid - before * _map_zoom
	_map_off -= mv * d * 420.0
	_map_layout()


## Land not yet seen: a dark ash ground with a faint grid over it, so it reads as unwalked, not as a fault
const FOG := Color(0.075, 0.068, 0.06)


## The fog is the walked-map itself (one byte a cell, 1 where seen), handed to the card as it is: a shader turns it
## into the dark over the unknown. Painting it pixel by pixel was 435,600 calls (about 20 ms on the cloud CPU) each
## time the map opened and every half second while it stood open on the move.
func _update_fog() -> void:
	if _fog_img == null:
		return
	map_dirty = false
	var n: int = Wasteland.REVEAL_N
	if w.revealed.size() != n * n:
		return
	_fog_img.set_data(n, n, false, Image.FORMAT_L8, w.revealed)
	_fog_tex.update(_fog_img)


static var _fog_shader: Shader

func _fog_mat() -> ShaderMaterial:
	if _fog_shader == null:
		_fog_shader = Shader.new()
		_fog_shader.code = """shader_type canvas_item;
uniform vec3 fog_col;
void fragment() {
	// Seen cells hold 1 (of 255), too small a step for the texture filter to blend, so the four cells about the
	// point are read and blended here: the edge between seen and unseen stays soft, as it was
	ivec2 n = textureSize(TEXTURE, 0);
	vec2 p = UV * vec2(n) - 0.5;
	ivec2 i = ivec2(floor(p));
	vec2 f = p - floor(p);
	ivec2 hi = n - 1;
	float a = step(0.002, texelFetch(TEXTURE, clamp(i, ivec2(0), hi), 0).r);
	float b = step(0.002, texelFetch(TEXTURE, clamp(i + ivec2(1, 0), ivec2(0), hi), 0).r);
	float c = step(0.002, texelFetch(TEXTURE, clamp(i + ivec2(0, 1), ivec2(0), hi), 0).r);
	float d = step(0.002, texelFetch(TEXTURE, clamp(i + ivec2(1, 1), ivec2(0), hi), 0).r);
	float seen = mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
	COLOR = vec4(fog_col, 1.0 - seen);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _fog_shader
	m.set_shader_parameter("fog_col", Vector3(FOG.r, FOG.g, FOG.b))
	return m


# ------------------------------------------------------------------ the beacon road, and rest

# ------------------------------------------------------------------ trades

func open_trade() -> void:
	_open("trade")


func _draw_trade() -> void:
	_clear()
	var tr: WTrades = w.trades
	var top := HBoxContainer.new()
	top.add_child(_title("Your Trade"))
	_body.add_child(top)
	_close_and_rule(top)
	var lead := "Each player keeps one trade. Each makes something no other can, so friends lean on one another."
	if tr.trade != "":
		lead += " To change it, go to a town and pay %d coin." % WTrades.CHANGE_COST
	_body.add_child(_wrap(lead, 18, DIM, 900))
	for k in WTrades.TRADES:
		var t: Dictionary = WTrades.TRADES[k]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tn := UiKit.subhead(t.name + ("   (yours)" if tr.is_(k) else ""))
		tn.add_theme_color_override("font_color", GOLD if tr.is_(k) else PALE)
		col.add_child(tn)
		col.add_child(_wrap(t.text, UiKit.LABEL, DIM, 680))
		row.add_child(col)
		if not tr.is_(k):
			var id: String = k
			var b := _action("Take up" if tr.trade == "" else "Change (%d coin)" % WTrades.CHANGE_COST, func(): tr.choose(id); _redraw())
			b.disabled = tr.refusal(k) != ""
			b.tooltip_text = tr.refusal(k)
			row.add_child(b)
		_body.add_child(row)


# ------------------------------------------------------------------ brewing by the fire

var _brew_pick: Array = []
var brew_tab := "draughts"   ## "draughts" (the six virtues) or "ale"


func open_brew(tab := "draughts") -> void:
	_brew_pick = []
	brew_tab = tab
	_open("brew")


func _draw_brew() -> void:
	_clear()
	var al: WAlchemy = w.alchemy
	# Its two tabs as every screen's tabs are (the pack's, the journal's), under the one head
	_header("Brewing", [["draughts", "Draughts"], ["ale", "Ale"]], brew_tab, func(t): brew_tab = t; _redraw())
	if brew_tab == "ale":
		_draw_ales(al)
		return
	_body.add_child(_wrap("Each of these holds two virtues. Taste one to learn the first. Brew two that share a virtue, with %d salt, and the draught carries it." % int(WAlchemy.BASE.salt), 18, DIM, 900))
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 6)
	# A head row, so the columns say what they are; what you have none of is dimmed, whole row
	for hd in ["", "You have", "Its two virtues", "", ""]:
		g.add_child(_label(hd, UiKit.SMALL, DIM))
	for ing in WAlchemy.INGREDIENTS:
		var have: int = w.inv.count(ing)
		var picked: bool = ing in _brew_pick
		g.add_child(_label(Items.iname(ing), 19, GOLD if picked else (PALE if have > 0 else DIM)))
		g.add_child(_label(str(have) if have > 0 else "none", 17, PALE if have > 0 else DIM))
		var kt: String = al.known_text(ing)
		kt = "Unknown: taste one to learn" if kt == "?, ?" else kt.replace(", ?", ", and one still unknown").replace("?, ", "One unknown, and ")
		var vt := _label(kt, 17, PALE if have > 0 else DIM)
		vt.custom_minimum_size.x = 380
		g.add_child(vt)
		var id: String = ing
		var t := _action("Taste", func(): al.taste(id); _redraw())
		t.disabled = have < 1 or (al.knows(ing, WAlchemy.INGREDIENTS[ing][0]) and al.knows(ing, WAlchemy.INGREDIENTS[ing][1]))
		g.add_child(t)
		var p := _action("Put back" if picked else "Choose", func():
			if id in _brew_pick:
				_brew_pick.erase(id)
			elif _brew_pick.size() < 2:
				_brew_pick.append(id)
			_redraw())
		p.disabled = have < 1 and not picked
		g.add_child(p)
	_body.add_child(g)
	_body.add_child(_gap(8))
	if _brew_pick.size() == 2:
		var a: String = _brew_pick[0]
		var b: String = _brew_pick[1]
		var bt := _action("Brew %s with %s" % [Items.iname(a), Items.iname(b).to_lower()], func():
			al.brew(a, b)
			for x in _brew_pick.duplicate():
				if w.inv.count(x) < 1:
					_brew_pick.erase(x)
			_redraw(), "", GOLD)
		bt.disabled = not al.can_brew(a, b)
		_body.add_child(bt)
	else:
		_body.add_child(_label("Choose two to brew.", 17, DIM))
	var now := []
	for e in al.active:
		now.append("%s, %d min" % [WAlchemy.EFFECTS[e].name, int(ceil(float(al.active[e]) / 60.0))])
	if not now.is_empty():
		_body.add_child(_label("Working now: " + ",  ".join(now), 17, GOLD))


## Ale, at the same fire: grain malted over the coals, ash-bloom for the bitter. Each brew gives a few bottles.
func _draw_ales(al: WAlchemy) -> void:
	_body.add_child(_wrap("Grain malted over the coals and boiled with something bitter. Drink it from the pack. A little warms you and steadies the nerve; too much, and the world sways.", 17, DIM, 900))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 6)
	for hd in ["", "What goes in", "You have", ""]:
		g.add_child(_label(hd, UiKit.SMALL, DIM))
	for id in WAlchemy.ALES:
		var ok := al.can_brew_ale(id)
		var a: Dictionary = WAlchemy.ALES[id]
		g.add_child(_label("%s  (%d)" % [Items.iname(id), int(a.n)], 19, PALE if ok else DIM))
		var ct := _label(Items.cost_text(a.cost), 17, PALE if ok else DIM)
		ct.custom_minimum_size.x = 380
		g.add_child(ct)
		var have: int = w.inv.count(id)
		g.add_child(_label(str(have) if have > 0 else "none", 17, PALE if have > 0 else DIM))
		var aid: String = id
		var b := _action("Brew", func(): al.brew_ale(aid); _redraw())
		b.disabled = not ok
		g.add_child(b)
	_body.add_child(g)
	var st := al.stage()
	if st != "":
		_body.add_child(_label("You are %s." % st.to_lower(), 17, GOLD))
	elif al.hangover > 0.0:
		_body.add_child(_label("Hungover, %d min more." % ceili(al.hangover / 60.0), 17, GOLD))


# ------------------------------------------------------------------ the furnace

## The furnace's own screen: what it can smelt down the left; for the one chosen, what goes in (from the pack
## and the chests about), the furnace itself, and what comes out. Smelting takes time: the makings go in, the
## furnace burns, and the pieces come out one by one, to be taken out here (Wasteland.smelt_job).
var _fsel := ""          ## the furnace recipe chosen (its id)
var _fpid := -1          ## the furnace this screen was opened at
var _fart: WFurnaceArt   ## the drawn furnace
var furnace_smelts := 0  ## jobs begun on this screen (a testing aid)
var _furnace_flare := -10.0   ## when a piece last came out, so the drawn furnace roars through a redraw
var _fdone_seen := -1    ## pieces done when last drawn: the screen redraws as each comes out
var _ftick := 0.0

## The furnace's recipes, in the order of the work: charcoal first, then iron, then steel.
static func furnace_recipes() -> Array:
	var out: Array = []
	for r in Items.RECIPES:
		if r.get("furnace", false):
			out.append(r)
	return out


## Real time for world hours, as a pilgrim would say it: "2 min", "40 s".
static func real_time(hours: float) -> String:
	var secs := int(ceil(hours * Wasteland.DAY_SECONDS / 24.0))
	if secs >= 90:
		return "%d min" % int(round(secs / 60.0))
	return "%d s" % maxi(1, secs)


func open_furnace() -> void:
	_fpid = w.furnace_at(w.player.global_position)
	if _fsel == "":
		_fsel = "charcoal"
	var j: Dictionary = w.smelt_job(_fpid)
	if not j.is_empty():
		_fsel = str(j.id)
	_fdone_seen = -1
	_open("furnace")


func furnace_changed(pid: int) -> void:
	if _panel_name == "furnace" and pid == _fpid:
		_redraw()


## While the furnace screen is open and the furnace works, it is redrawn now and then (the time left), and
## at once when a piece comes out.
func _furnace_tick(dt: float) -> void:
	if _panel_name != "furnace" or _fpid < 0 or w.smelt_job(_fpid).is_empty():
		return
	_ftick -= dt
	var done: int = w.smelt_done(_fpid)
	if done != _fdone_seen or _ftick <= 0.0:
		if _fdone_seen >= 0 and done > _fdone_seen:
			_furnace_flare = Time.get_ticks_msec() / 1000.0
			w.sfx("hit_metal", -14, null, 0.75)
		_fdone_seen = done
		_ftick = 1.0
		_redraw()


func _furnace_recipe() -> Dictionary:
	for r in furnace_recipes():
		if str(r.id) == _fsel:
			return r
	return furnace_recipes()[0]


## How many times over the pilgrim can smelt this here, with what is carried and in the chests about.
func _smelt_most(r: Dictionary) -> int:
	if not w.trades.can_make(r):
		return 0
	var cost: Dictionary = w.trades.recipe_cost(r)
	var most := 999
	for k in cost:
		most = mini(most, w.stock_count(k) / maxi(1, int(cost[k])))
	return most


## Put the makings for this many in, and light it: they are paid now, and the pieces come out over time.
func _smelt(times: int) -> void:
	var r := _furnace_recipe()
	if _fpid < 0 or not w.pieces.has(_fpid) or not w.smelt_job(_fpid).is_empty() or _smelt_most(r) < 1:
		w.sfx("deny", -8)
		return
	times = mini(times, _smelt_most(r))
	var cost: Dictionary = w.trades.recipe_cost(r)
	var all := {}
	for k in cost:
		all[k] = int(cost[k]) * times
	if not w.stock_pay(all):
		w.sfx("deny", -8)
		return
	var per: int = int(r.n) + w.skills.make_bonus(str(r.id)) + w.trades.bonus(r)
	furnace_smelts += 1
	_fdone_seen = 0
	w.sfx("carve", -8)
	w.shared("_rq_smelt", [Net.me(), _fpid, str(r.id), times, per, cost])


func _flow_item(id: String, big: int, line: String, ok: bool) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	var g := _icon(id, big)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	var nm := _label(Items.iname(id), UiKit.LABEL, PALE)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var c := _label(line, UiKit.LABEL, OK_C if ok else NO_C)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(c)
	return v


func _flow_arrow() -> Label:
	var a := _label("→", UiKit.HEAD, Color(GOLD, 0.8))
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return a


## A bar of how far the work has come.
func _progress_bar(frac: float, wd: float) -> Control:
	var back := PanelContainer.new()
	back.custom_minimum_size = Vector2(wd, 14)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.06)
	sb.set_corner_radius_all(7)
	back.add_theme_stylebox_override("panel", sb)
	var fill := Panel.new()
	var fb := StyleBoxFlat.new()
	fb.bg_color = Color(1.0, 0.6, 0.25, 0.85)
	fb.set_corner_radius_all(7)
	fill.add_theme_stylebox_override("panel", fb)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	fill.custom_minimum_size = Vector2(maxf(0.0, wd * clampf(frac, 0.0, 1.0)), 14)
	back.add_child(fill)
	return back


func _draw_furnace() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(_title("Furnace"))
	if _fpid < 0 or not w.pieces.has(_fpid):
		_fpid = w.furnace_at(w.player.global_position)
	var here: bool = _fpid >= 0 and w.pieces.has(_fpid) and w.furnace_at(w.player.global_position) == _fpid
	var chests: int = w.base_chests().size()
	top.add_child(_pill("At the furnace" if here else "Stand at a furnace to smelt", here))
	if chests > 0:
		top.add_child(_pill("%d chest%s in reach" % [chests, "" if chests == 1 else "s"], true))
	_body.add_child(top)
	_close_and_rule(top)
	_body.add_child(_wrap("Burn deadwood down to charcoal, then smelt with it: ore into iron, scrap into bar iron for forging, bar iron and red iron into tempered steel. The makings go in from your pack and the chests about, and the work goes on while you are away. Old iron gear melts back down here: choose it in your pack.", UiKit.BODY, DIM, 1060))
	var job: Dictionary = w.smelt_job(_fpid) if here else {}
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 22)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	# Down the left: what the furnace can do, each with how many times over it can be done now
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 4)
	rail.custom_minimum_size.x = 250
	split.add_child(rail)
	rail.add_child(_label("What it smelts", UiKit.SMALL, DIM))
	for rr in furnace_recipes():
		var id := str(rr.id)
		rail.add_child(_rail_btn(Items.iname(id), _smelt_most(rr) if here and job.is_empty() else 0, id == _fsel, func(): _fsel = id; _redraw()))
	if not job.is_empty():
		_fsel = str(job.id)
	var r := _furnace_recipe()
	var cost: Dictionary = w.trades.recipe_cost(r)
	var n: int = int(r.n) + w.skills.make_bonus(str(r.id)) + w.trades.bonus(r)
	var most := _smelt_most(r)
	var hrs := float(r.get("hours", 0.5))
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 14)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(main)
	# The flow: what goes in, the furnace, what comes out
	var flow := HBoxContainer.new()
	flow.alignment = BoxContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("separation", 18)
	main.add_child(flow)
	var ins := VBoxContainer.new()
	ins.alignment = BoxContainer.ALIGNMENT_CENTER
	ins.add_theme_constant_override("separation", 12)
	for k in cost:
		var have: int = w.stock_count(k)
		ins.add_child(_flow_item(k, 56, "%d / %d" % [mini(have, 9999), int(cost[k])] if job.is_empty() else "in the fire", have >= int(cost[k]) or not job.is_empty()))
	flow.add_child(ins)
	flow.add_child(_flow_arrow())
	_fart = WFurnaceArt.new()
	_fart.custom_minimum_size = Vector2(240, 240)
	_fart.lit = not job.is_empty() and w.smelt_left(_fpid) > 0.0
	_fart.flared_at = _furnace_flare
	_fart.out_colour = Items.info(str(r.id)).color
	flow.add_child(_fart)
	flow.add_child(_flow_arrow())
	var done: int = w.smelt_done(_fpid) if not job.is_empty() else 0
	var out_line := ("%d ready" % (done * int(job.per))) if not job.is_empty() else ("× %d  (you have %d)" % [n, w.stock_count(str(r.id))])
	flow.add_child(_flow_item(str(r.id), 72, out_line, job.is_empty() or done > 0))
	main.add_child(_wrap(Items.info(str(r.id)).text, UiKit.LABEL, Color(PALE, 0.85), 760))
	if not job.is_empty():
		# At work: how far it has come, and what may be done meanwhile
		var times := int(job.times)
		var left: float = w.smelt_left(_fpid)
		var into: float = clampf((w.world_hours() - float(job.start)) / (float(job.hours) * times), 0.0, 1.0)
		main.add_child(_label(("%s: %d of %d done, about %s to go." % ["Burning" if str(job.id) == "charcoal" else "Smelting", done, times, real_time(left)]) if left > 0.0 else "Done: %d of %d. Take it out." % [done, times], UiKit.LABEL, GOLD))
		main.add_child(_progress_bar(into, 760))
		var fill := Control.new()
		fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
		main.add_child(fill)
		var go := HBoxContainer.new()
		go.add_theme_constant_override("separation", 10)
		go.alignment = BoxContainer.ALIGNMENT_END
		go.add_child(_secondary("Rake it out (the rest comes back)", func(): w.shared("_rq_smelt_stop", [Net.me(), _fpid]), here))
		go.add_child(_primary("Take out %d" % (done * int(job.per)) if done > 0 else "Nothing ready yet", func():
			_furnace_flare = Time.get_ticks_msec() / 1000.0
			w.shared("_rq_smelt_take", [Net.me(), _fpid]), here and done > 0))
		main.add_child(go)
		return
	main.add_child(_label("Each takes about %s in the fire." % real_time(hrs), UiKit.LABEL, DIM))
	if w.trades.bonus(r) > 0:
		main.add_child(_label("A smith's hands: one more each smelt.", UiKit.LABEL, OK_C))
	if r.has("trade") and not w.trades.can_make(r):
		main.add_child(_wrap("Only a %s can make this. Ask a friend who keeps that trade." % w.trades.tname(r.trade).to_lower(), UiKit.LABEL, NO_C, 760))
	elif w.trades.dear(r):
		main.add_child(_wrap("Not of your trade: it costs three times over.", UiKit.LABEL, GOLD, 760))
	if str(r.id) != "charcoal" and cost.has("charcoal") and w.stock_count("charcoal") < int(cost.charcoal):
		main.add_child(_label("Not enough charcoal. Burn deadwood for it first.", UiKit.LABEL, NO_C))
	var fill2 := Control.new()
	fill2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(fill2)
	var go2 := HBoxContainer.new()
	go2.add_theme_constant_override("separation", 10)
	go2.alignment = BoxContainer.ALIGNMENT_END
	var verb := "Burn" if str(r.id) == "charcoal" else "Smelt"
	go2.add_child(_secondary("%s 5" % verb, func(): _smelt(5), here and most >= 5))
	go2.add_child(_secondary("%s all (%d, %s)" % [verb, most, real_time(hrs * most)] if most >= 2 else "%s all" % verb, func(): _smelt(most), here and most >= 2))
	go2.add_child(_primary("%s   [Enter]" % verb, func(): _smelt(1), here and most >= 1))
	main.add_child(go2)


# ------------------------------------------------------------------ the hidden playtest menu

func open_dev() -> void:
	_open("dev")


func _dev_grid(title: String, items: Array, cols := 3) -> void:
	_body.add_child(_label(title, 17, GOLD))
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	for it in items:
		var b := _action(it[0], it[1], "", it[2] if it.size() > 2 else PALE)
		b.custom_minimum_size.x = 340
		b.add_theme_font_size_override("font_size", 16)
		g.add_child(b)
	_body.add_child(g)


func _dev_do(f: Callable, close := false) -> void:
	f.call()
	if close:
		close_all()
	else:
		_redraw()


func _draw_dev() -> void:
	_clear()
	var d: WDev = w.dev
	var top := HBoxContainer.new()
	top.add_child(_title("Playtest"))
	_body.add_child(top)
	_close_and_rule(top)
	_body.add_child(_label(d.where(), 15, DIM))
	var list := _scroll(560)
	var keep := _body
	_body = list
	var lands: Array = []
	for l in WDev.LANDS:
		var key: String = l[0]
		lands.append([l[1], func(): _dev_do(func(): d.go(d.spot_in(key)), true)])
	_dev_grid("Go to a land (the nearest of it)", lands)
	var spots: Array = []
	for pl in d.places():
		var at: Vector3 = pl[1]
		spots.append([pl[0], func(): _dev_do(func(): d.go(at), true)])
	_dev_grid("Go to a place", spots)
	var host := d.host()
	var dim := PALE if host else Color(DIM, 0.4)
	if host:
		_dev_grid("The hour and the sky", [
			["Dawn", func(): _dev_do(func(): d.set_hour(w.weather.dawn() + 0.2))],
			["Noon", func(): _dev_do(func(): d.set_hour(12.0))],
			["Dusk", func(): _dev_do(func(): d.set_hour(w.weather.dusk() - 0.1))],
			["Midnight", func(): _dev_do(func(): d.set_hour(0.0))],
			["Eve of a seventh night", func(): _dev_do(func(): d.seventh())],
			["Clear", func(): _dev_do(func(): d.set_weather("clear"))],
			["Rain", func(): _dev_do(func(): d.set_weather("rain"))],
			["Ash storm", func(): _dev_do(func(): d.set_weather("ashstorm"))],
			["Salt frost", func(): _dev_do(func(): d.set_weather("frost"))],
			["Gale", func(): _dev_do(func(): d.set_weather("gale"))],
		])
	_dev_grid("Yourself", [
		["No harm: %s" % ("on" if d.god else "off"), func(): _dev_do(func(): d.god = not d.god), GOLD if d.god else PALE],
		["Fast stride: %s" % ("on" if d.fast else "off"), func(): _dev_do(func(): d.toggle_fast()), GOLD if d.fast else PALE],
		["Frame meter: %s" % ("on" if d.meter else "off"), func(): _dev_do(func(): d.toggle_meter()), GOLD if d.meter else PALE],
		["Heal, feed and rest", func(): _dev_do(func(): d.heal())],
		["A full kit of stuff", func(): _dev_do(func(): d.give_kit())],
		["Every weapon and kit", func(): _dev_do(func(): d.give_arms())],
		["Ammunition", func(): _dev_do(func(): d.give_ammo())],
	])
	if host:
		_dev_grid("Foes", [
			["Kill all near", func(): _dev_do(func(): w.hud.notify("%d fell." % d.kill_near()))],
			["Empty-field test (5 min)", func(): _dev_do(func(): d.field_test(), true)],
			["Danger 1 foes", func(): _dev_do(func(): d.spawn_tier(1), true)],
			["Danger 2 foes", func(): _dev_do(func(): d.spawn_tier(2), true)],
			["Danger 3 foes", func(): _dev_do(func(): d.spawn_tier(3), true)],
			["Danger 4 foes", func(): _dev_do(func(): d.spawn_tier(4), true)],
			["Pretend fellowship: %s" % ("off" if WCrowd.fake == 0 else str(WCrowd.fake)), func(): _dev_do(func(): d.cycle_crowd()), GOLD if WCrowd.fake > 0 else PALE],
		])
		var forms := []
		for k in WDev.NEW_FORMS:
			forms.append([str(LesserSpeeb.VARIANTS[k].name), func(): _dev_do(func(): d.spawn_form(k), true)])
		_dev_grid("New forms (0.10)", forms)
	else:
		_body.add_child(_label("The hour, the weather and foes are for the host.", 15, dim))
	_body = keep


func open_travel() -> void:
	_open("travel")


func _draw_travel() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("The Beacon Road"))
	_body.add_child(top)
	_close_and_rule(top)
	_body.add_child(_wrap("Burning beacons see one another. Walk their light to any of them.", 19, DIM))
	if w.lit.is_empty():
		# Nothing to walk to yet: say so, and what opens it, rather than leave a bare line
		_body.add_child(_wrap("No beacon burns yet. Kindle one with beacon oil, and its light becomes a road.", 17, GOLD, 520))
	var me: Vector3 = w.player.global_position
	for i in w.lit:
		var b: Dictionary = WPlaces.BEACONS[i]
		var to: Vector3 = w.beacon_nodes[i].pos
		var far := "%d m %s" % [int(Vector2(to.x - me.x, to.z - me.z).length()), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(to.x, to.z))]
		_body.add_child(_action("%s    %s" % [b.name, far], func(): _travel(i)))
	if w.flags.has("ruth_met") and not w.flags.has("unlit_pact"):
		_body.add_child(_action("Put this fire out, as Ruth asked", func(): w.endings.put_out_near(); close_all(), "", Color(0.75, 0.7, 0.85)))


func _travel(i: int) -> void:
	close_all()
	w.player.input_locked = true
	await w.hud.fade_to(1.0, 1.0)
	var c: Vector3 = w.beacon_nodes[i].pos
	w.player.place(c + Vector3(0, 2.2, 7.0), 0.0)
	w.sfx("choir", -10)
	await w.hud.fade_to(0.0, 1.2)
	w.player.input_locked = false


var _rest_kind := ""
var _vote_label: Label


var _rest_pid := -1


## How long a fire will burn, and a button to put wood on it.
func _fuel_row(pid: int) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	var left: float = w.fuel_left(pid)
	hb.add_child(_label(("Burns for %s more." % w._days_text(left)) if left > 0.0 else "The fire is out.", 18, PALE if left > 24.0 else GOLD))
	var b := _action("Add wood  (you have %d)" % w.inv.count("wood"), func(): w.add_wood(pid); _redraw())
	b.disabled = w.inv.count("wood") <= 0 or left > Wasteland.FUEL_MAX - Wasteland.WOOD_HOURS
	b.tooltip_text = "Each piece of wood burns for a day."
	hb.add_child(b)
	return hb


var _boon_from := ""

## A kindled beacon's boons: choose one, kept for good. Put off, it waits at any lit beacon.
func open_boons(from_name: String) -> void:
	if w.skills.boon_offer.is_empty():
		return
	_boon_from = from_name
	_open("boons")


func _draw_boons() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("A Beacon Boon"))
	_body.add_child(top)
	_close_and_rule(top)
	_body.add_child(_wrap("%s burns. Its light gives you one of these, for good." % _boon_from if _boon_from != "" else "The beacons' light gives you one of these, for good.", 20, PALE))
	for id in w.skills.boon_offer:
		var b: Dictionary = WSkills.BOONS[id]
		var bid: String = id
		_body.add_child(_action("%s: %s" % [b.name, b.text], func():
			if w.skills.take_boon(bid):
				w.sfx("jingle_up", -6)
				w.hud.notify("%s is yours." % WSkills.BOONS[bid].name)
				w.autosave_soon(1.0)
			close_all(), "", GOLD))
	_body.add_child(_action("Later (it waits at any lit beacon)", close_all, "Esc", DIM))


func ask_rest(kind := "fire", pid := -1) -> void:
	_rest_kind = kind
	_rest_pid = pid
	_open("rest")
	_draw_rest()


## At a fire (0.53): how grand the place is, and whether it stands in balance; the High Seat tells it in full.
func _grand_row(fire: int) -> void:
	if not w.pieces.has(fire) or w.pieces[fire].kind != "campfire":
		return
	var g := WBuildGrand.grandeur(w, fire)
	var ln := "Grandeur %d: %s." % [int(g.score), str(g.word)]
	ln += " It stands in balance." if bool(g.balanced) else " %d in a hundred of it mirrored (%d to stand in balance)." % [roundi(float(g.balance) * 100.0), roundi(WBuildGrand.BALANCE_AT * 100.0)]
	if int(g.rank) >= WBuildGrand.SNUG_RANK:
		ln += " Snugger for it."
	var lb := _wrap(ln, 16, DIM, 900)
	lb.tooltip_text = WBuildGrand.reckoning(w, fire)
	lb.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.add_child(lb)


## At a fire with settlers (0.50): what the place is, what it lacks to grow, what it is short of, and its name.
func _town_rows(fire: int) -> void:
	var st: WSettlers = w.settlers
	var n := st.at_fire(fire).size()
	if n == 0:
		return
	var stn := st.step_at(fire)
	var nm := st.town_name(fire)
	var head := "%s, a %s: %d of %d settlers" % [nm, WSettlers.STEPS[stn].name, n, st.cap_at(fire)] if nm != "" else "A %s: %d of %d settlers" % [WSettlers.STEPS[stn].name, n, st.cap_at(fire)]
	_body.add_child(_label(head, 18, GOLD))
	if stn + 1 < WSettlers.STEPS.size():
		_body.add_child(_wrap("To grow into a %s it wants %s." % [WSettlers.STEPS[stn + 1].name, ", ".join(st.missing_for(fire, stn + 1))], 16, DIM, 900))
	var short := st.short_at(fire)
	if not short.is_empty():
		_body.add_child(_wrap("Short of %s: the settlers bring half at dawn until it is put right." % WSettlers.short_words(short), 16, Color(0.95, 0.7, 0.45), 900))
	if n >= WSettlers.NAME_AT:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		var field := LineEdit.new()
		field.text = nm
		field.placeholder_text = "What is this place called?"
		field.max_length = 24
		field.custom_minimum_size = Vector2(320, 0)
		field.add_theme_font_size_override("font_size", 18)
		hb.add_child(field)
		var save := func(): w.shared("_rq_portal_name", [fire, field.text])
		field.text_submitted.connect(func(_t): save.call())
		hb.add_child(_chip("Rename it" if nm != "" else "Name it", false, save))
		_body.add_child(hb)


func _draw_rest() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title({"fire": "The Fire", "inn": "The Inn"}.get(_rest_kind, "The Bedroll")))
	_body.add_child(top)
	_close_and_rule(top)
	_body.add_child(_label("Food %d     Rest %d" % [int(w.food), int(w.rest)], 18, DIM))
	if _rest_kind == "bed":
		_bed_rows()
	if _rest_kind == "fire" and _rest_pid >= 0:
		_body.add_child(_fuel_row(_rest_pid))
		_town_rows(_rest_pid)
		_grand_row(_rest_pid)
		if not w.burning(_rest_pid):
			_body.add_child(_wrap("Add wood before you rest.", 20, PALE))
			return
		_body.add_child(_action("Brew draughts", func(): open_brew()))
		w.spirits.rekindle()
	var near := 0
	for e in w.enemies:
		if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(w.player.global_position) < 40.0:
			near += 1
	if near > 0:
		_body.add_child(_wrap("You cannot rest with enemies so close.", 20, PALE))
	elif w.night:
		var t := "Sleep until dawn?" if not Net.online else ("Sleep until dawn? Everyone must lie down by a fire or a bedroll before the night passes." if Net.pilgrims().size() <= 4 else "Sleep until dawn? Three in four of the fellowship must lie down by a fire or a bedroll.")
		_body.add_child(_wrap(t, 20, PALE))
		# The town's reach (0.41): out in the open the night may be broken, and the rest is light
		var here: Vector3 = w.player.global_position
		if not w.sheltered_at(here):
			var b: int = w.reach_band(here)
			var odds := int(round(float(w.REACH_BROKEN[b]) * 100.0))
			_body.add_child(_wrap("You are out in %s, with no roof or walls about the fire. You will sleep light%s." % [w.REACH_NAMES[b],
				(", and there is about a %d in 100 chance something finds you before dawn" % odds) if odds > 0 else ""], 18, DIM))
		if not w.scars.wounds.is_empty():
			_body.add_child(_wrap("A night in this bed halves the time your hurts have left (%s)." % w.scars.describe() if w.in_a_bed(here)
				else "A night in a bed would halve the time your hurts have left (%s)." % w.scars.describe(), 18, GOLD if w.in_a_bed(here) else DIM))
		if w._my_vote:
			_body.add_child(_action("Get up", func(): w.vote_sleep(false); _draw_rest()))
		else:
			_body.add_child(_action("Sleep until dawn", func(): w.vote_sleep(true); _draw_rest(), "", GOLD))
		_vote_label = _label("", 18, GOLD)
		_body.add_child(_vote_label)
	else:
		_body.add_child(_wrap("It is day. A short sleep will leave you rested.", 20, PALE))
		_body.add_child(_action("Sleep a while", func(): close_all(); w.nap(), "", GOLD))


## Whose bed this is, and giving it: to yourself, to another of the fellowship, or to no one.
func _bed_rows() -> void:
	var pid := _rest_pid
	if pid < 0 or not w.pieces.has(pid):
		_body.add_child(_wrap("You will wake here if you fall.", 18, DIM))
		return
	var owner: String = w.bed_owner(pid)
	var me: String = w.bed_name()
	var may: bool = owner == "" or owner == me or (Net.online and Net.is_host())
	if owner == "":
		_body.add_child(_wrap("No one's bed. You will wake here if you fall. Make it yours, or give it to one of the fellowship.", 18, DIM))
	elif owner == me:
		_body.add_child(_wrap("Your bed. You will wake here if you fall.", 18, GOLD))
	else:
		_body.add_child(_wrap("%s's bed. You may rest in it, but you will not wake here." % owner, 18, PALE))
	if not may:
		return
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	if owner != me:
		row.add_child(_bed_chip("Make it mine", func(): w.shared("_rq_bed_owner", [Net.me(), pid, me]), GOLD))
	if Net.online:
		for id in Net.players:
			var nm: String = Net.name_of(id)
			if nm != owner and nm != me:
				row.add_child(_bed_chip("Give to %s" % nm, func(): w.shared("_rq_bed_owner", [Net.me(), pid, nm]), Net.color_of(id).lightened(0.3)))
	if owner != "":
		row.add_child(_bed_chip("Free it", func(): w.shared("_rq_bed_owner", [Net.me(), pid, ""]), DIM))
	_body.add_child(row)


func _bed_chip(text: String, cb: Callable, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", col.lightened(0.3))
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.1 if st == "hover" else 0.04)
		sb.border_color = Color(col, 0.6)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	return b


func bed_changed(pid: int) -> void:
	if _panel_name == "rest" and _rest_kind == "bed" and _rest_pid == pid:
		_draw_rest()


func sleep_count(have: int, of: int) -> void:
	if _panel_name == "rest" and is_instance_valid(_vote_label) and of > 1:
		_vote_label.text = "%d of %d are ready to sleep." % [have, of]


# ------------------------------------------------------------------ the planter

var _pid := -1


func open_planter(pid: int) -> void:
	_pid = pid
	_open("planter")


func planter_changed(pid: int) -> void:
	if pid == _pid and _panel_name in ["planter", "coop", "portal", "hall"]:
		_redraw()
	elif pid == _rest_pid and _panel_name == "rest":
		_draw_rest()


func _draw_planter() -> void:
	_clear()
	var top := HBoxContainer.new()
	var pc: Dictionary = w.pieces.get(_pid, {})
	top.add_child(_title({"rack": "Curing Rack", "smokehouse": "Smokehouse"}.get(pc.get("kind", ""), "Planter Box")))
	_body.add_child(top)
	_close_and_rule(top)
	if pc.is_empty():
		return
	if pc.kind == "smokehouse":
		_draw_smokehouse(pc)
		return
	if pc.kind == "rack":
		_draw_rack(pc)
		return
	if pc.crop == "":
		_body.add_child(_wrap("The soil is turned and waiting. What will you plant?", 20, PALE))
		var any := false
		for id in Items.DB:
			if Items.info(id).kind == "seed" and w.inv.count(id) > 0:
				any = true
				var b := _action("Plant %s  (you have %d)" % [Items.iname(id), w.inv.count(id)], func():
					if w.inv.take(id, 1) == 1:
						w.shared("_rq_plant", [Net.me(), _pid, id]))
				b.tooltip_text = Items.info(id).text
				_body.add_child(b)
		if not any:
			_body.add_child(_wrap("You carry no seeds. Tuber eyes come from tubers, from camps and caravans, or from the traders.", 18, DIM))
	else:
		var left: float = w.crop_left(_pid)
		var grows: String = Items.iname(Items.info(pc.crop).grows)
		if left > 0.0:
			_body.add_child(_wrap("%s, growing. Ready in about %d hours." % [grows, ceili(left)], 20, PALE))
		else:
			_body.add_child(_wrap("%s, ready to lift." % grows, 20, PALE))
			_body.add_child(_action("Harvest", func(): w.shared("_rq_harvest", [Net.me(), _pid]), "", GOLD))


func _draw_smokehouse(pc: Dictionary) -> void:
	var n: int = w.RACK_N
	if pc.crop == "":
		_body.add_child(_wrap("Bare hooks over a smouldering fire. Hang %d raw meat and leave it a day." % n, 20, PALE))
		var any := false
		for id in Items.DB:
			if Items.info(id).has("smokes") and w.inv.count(id) > 0:
				any = true
				var enough: bool = w.inv.count(id) >= n
				var b := _action("Hang %d %s  (you have %d)" % [n, Items.iname(id), w.inv.count(id)], func():
					if w.inv.count(id) >= n and w.inv.take(id, n) == n:
						w.shared("_rq_plant", [Net.me(), _pid, id]), "", PALE if enough else DIM)
				b.disabled = not enough
				_body.add_child(b)
		if not any:
			_body.add_child(_wrap("You carry no raw meat. Hunt a beast for it.", 18, DIM))
	else:
		var left: float = w.crop_left(_pid)
		var into: String = Items.iname(str(Items.info(pc.crop).get("smokes", "smoked_meat")))
		if left > 0.0:
			_body.add_child(_wrap("%s, smoking. Ready in about %d hours." % [into, ceili(left)], 20, PALE))
		else:
			_body.add_child(_wrap("%d %s, ready." % [n, into], 20, PALE))
			_body.add_child(_action("Take it down", func(): w.shared("_rq_harvest", [Net.me(), _pid]), "", GOLD))


func _draw_rack(pc: Dictionary) -> void:
	var n: int = w.RACK_N
	if pc.crop == "":
		_body.add_child(_wrap("Bare cords, waiting. Hang %d leaves and leave them a day." % n, 20, PALE))
		var any := false
		for id in Items.DB:
			if Items.info(id).has("cures") and w.inv.count(id) > 0:
				any = true
				var enough: bool = w.inv.count(id) >= n
				var b := _action("Hang %d %s  (you have %d)" % [n, Items.iname(id), w.inv.count(id)], func():
					if w.inv.count(id) >= n and w.inv.take(id, n) == n:
						w.shared("_rq_plant", [Net.me(), _pid, id]), "", PALE if enough else DIM)
				b.disabled = not enough
				_body.add_child(b)
		# Two leaves of different kinds, two of each, hung together: a blend of your own
		var leaves: Array = WSmokeWays.LEAVES.keys().filter(func(l): return w.inv.count(l) >= n / 2)
		for i in leaves.size():
			for j in range(i + 1, leaves.size()):
				var a: String = leaves[i]
				var b: String = leaves[j]
				any = true
				_body.add_child(_action("Blend %d %s with %d %s" % [n / 2, Items.iname(a), n / 2, Items.iname(b)], func():
					if w.inv.count(a) >= n / 2 and w.inv.count(b) >= n / 2:
						w.inv.take(a, n / 2)
						w.inv.take(b, n / 2)
						w.shared("_rq_plant", [Net.me(), _pid, "blend:%s+%s" % [a, b]]), "", PALE))
		if not any:
			_body.add_child(_wrap("You carry no ash-leaf. It grows from seed in a planter, and traders sell the seed. Two kinds of leaf, two of each, hang together as a blend.", 18, DIM))
	else:
		var left: float = w.crop_left(_pid)
		var into: String = Items.iname(Items.info(pc.crop).cures)
		if left > 0.0:
			_body.add_child(_wrap("%s, curing. Ready in about %d hours." % [into, ceili(left)], 20, PALE))
			_body.add_child(_wrap("Rain slows it, unless a roof stands over the rack.", 17, DIM))
		else:
			_body.add_child(_wrap("%d %s, ready." % [n, into], 20, PALE))
			_body.add_child(_action("Take them down", func(): w.shared("_rq_harvest", [Net.me(), _pid]), "", GOLD))
	if (w.smoke_stats.get("blend", []) as Array).size() == 2:
		_body.add_child(_action("Your blend: %s" % w.smokeways.brand_name(), func(): open_brand(), "", DIM))


# ------------------------------------------------------------------ your blend and its brand

func open_brand() -> void:
	_open("brand")


func _draw_brand() -> void:
	_clear()
	var sw: WSmokeWays = w.smokeways
	var top := HBoxContainer.new()
	top.add_child(_title("Your blend"))
	_body.add_child(top)
	_close_and_rule(top)
	var bl: Array = w.smoke_stats.get("blend", [])
	if bl.size() != 2:
		_body.add_child(_wrap("You have no blend yet. Hang two kinds of leaf together on a curing rack, two of each, and leave them a day.", 18, DIM))
		return
	_body.add_child(_wrap("%s and %s, cured together." % [Items.iname(bl[0]), Items.iname(bl[1])], 19, PALE))
	var ways: Array = sw.blend_spec(bl).traits.map(func(t): return WSmokeWays.TRAIT_WORDS.get(t, t))
	if not ways.is_empty():
		_body.add_child(_wrap("It " + ", and ".join(ways) + ".", 17, DIM))
	_body.add_child(_wrap("Give it a brand name. It goes on your packs, and on a trader's shelf once a town has taken enough of it.", 17, DIM))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var field := LineEdit.new()
	field.text = str(w.smoke_stats.get("brand", ""))
	field.placeholder_text = "A brand name"
	field.max_length = 24
	field.custom_minimum_size = Vector2(360, 0)
	field.add_theme_font_size_override("font_size", 20)
	hb.add_child(field)
	var save := func():
		sw.set_brand(field.text)
		_redraw.call_deferred()
	field.text_submitted.connect(func(_t): save.call())
	hb.add_child(_chip("Name it", false, save))
	_body.add_child(hb)
	var towns: Dictionary = sw.brands.get(sw.my_key(), {}).get("towns", {})
	var names: Array = towns.keys().filter(func(k): return WPlaces.SETTLEMENTS.has(k)).map(func(k): return WPlaces.SETTLEMENTS[k].name)
	if not names.is_empty():
		_body.add_child(_wrap("Sold in: " + ", ".join(names), 17, GOLD))
	else:
		_body.add_child(_wrap("No trader stocks it yet. Sell or give %d in a town and its trader will." % WSmokeWays.SOLD_TO_STOCK, 16, DIM))


# ------------------------------------------------------------------ the coop

func open_coop(pid: int) -> void:
	_pid = pid
	_open("coop")


func _draw_coop() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("Coop"))
	_body.add_child(top)
	_close_and_rule(top)
	var fl: WFlock = w.flock
	var f: Dictionary = w.pieces.get(_pid, {}).get("flock", {})
	if fl == null or not w.pieces.has(_pid):
		return
	if f.is_empty():
		f = WFlock.empty()
	var me := Net.me()
	var birds: Array = f.birds
	var hens := WFlock.count(f, "hen")
	var roos := WFlock.count(f, "rooster")
	var chicks := WFlock.count(f, "chick")
	if birds.is_empty():
		_body.add_child(_wrap("An empty coop. Farm folk at the traders sell crated hens and roosters.", 20, PALE))
	else:
		var parts: Array = []
		if hens > 0:
			parts.append("%d hen%s" % [hens, "" if hens == 1 else "s"])
		if roos > 0:
			parts.append("%d rooster%s" % [roos, "" if roos == 1 else "s"])
		if chicks > 0:
			parts.append("%d chick%s" % [chicks, "" if chicks == 1 else "s"])
		var fed := fl.feed_left(f)
		var mood := "The trough is empty: they will not lay until fed." if fed <= 0.0 else ("Fed for about %d hours." % ceili(fed))
		_body.add_child(_wrap("%s. %s" % [", ".join(parts), mood], 20, PALE))
	# Feeding
	var need := fl.fill_need(f, w.inv.count("grain"), w.inv.count("tuber"))
	if int(need[0]) + int(need[1]) > 0:
		var what := []
		if int(need[0]) > 0:
			what.append("%d grain" % int(need[0]))
		if int(need[1]) > 0:
			what.append("%d tuber%s" % [int(need[1]), "" if int(need[1]) == 1 else "s"])
		_body.add_child(_action("Fill the trough  (%s)" % ", ".join(what), func():
			if w.inv.count("grain") >= int(need[0]) and w.inv.count("tuber") >= int(need[1]):
				w.inv.take("grain", int(need[0]))
				w.inv.take("tuber", int(need[1]))
				w.shared("_rq_coop", [me, _pid, "feed", [int(need[0]), int(need[1])]])))
	elif fl.feed_left(f) < WFlock.FEED_CAP - WFlock.TUBER_H:
		_body.add_child(_wrap("You have no grain or tubers for the trough.", 17, DIM))
	# The nest box
	if int(f.eggs) > 0 or int(f.feathers) > 0:
		var got := []
		if int(f.eggs) > 0:
			got.append("%d egg%s" % [int(f.eggs), "" if int(f.eggs) == 1 else "s"])
		if int(f.feathers) > 0:
			got.append("%d feather%s" % [int(f.feathers), "" if int(f.feathers) == 1 else "s"])
		_body.add_child(_action("Take from the nest box  (%s)" % ", ".join(got), func(): w.shared("_rq_coop", [me, _pid, "eggs", 0]), "", GOLD))
	if roos > 0 and hens > 0:
		if not f.sit.is_empty():
			_body.add_child(_wrap("A hen sits on %d egg%s." % [f.sit.size(), "" if f.sit.size() == 1 else "s"], 17, DIM))
		if int(f.eggs) > 0 and f.sit.size() < WFlock.SIT_N and birds.size() < WFlock.MAX_BIRDS:
			_body.add_child(_action("Let her sit on an egg  (hatches in about 2 days)", func(): w.shared("_rq_coop", [me, _pid, "sit", 0])))
	# Letting birds loose
	if birds.size() < WFlock.MAX_BIRDS:
		for id in ["crate_hen", "crate_rooster"]:
			if w.inv.count(id) > 0:
				_body.add_child(_action("Let a %s loose  (you have %d)" % ["rooster" if id == "crate_rooster" else "hen", w.inv.count(id)], func():
					if w.inv.take(id, 1) == 1:
						w.shared("_rq_coop", [me, _pid, "loose", id])))
	else:
		_body.add_child(_wrap("The coop is full: six birds.", 17, DIM))
	# Each bird: crate it, or butcher it
	if not birds.is_empty():
		var grid := GridContainer.new()
		grid.columns = 3
		for b in birds:
			var age := int(fl.age_days(b))
			var who: String = str(b.s).capitalize()
			grid.add_child(_wrap("%s, %d day%s%s" % [who, age, "" if age == 1 else "s", " (old)" if age > WFlock.OLD_DAYS else ""], 17, PALE, 220))
			var bid := int(b.id)
			var cb := _action("Crate", func(): w.shared("_rq_coop", [me, _pid, "crate", bid]), "", DIM)
			cb.disabled = b.s == "chick"
			grid.add_child(cb)
			grid.add_child(_action("Butcher", func(): w.shared("_rq_coop", [me, _pid, "butcher", bid]), "", DIM))
		_body.add_child(grid)


# ------------------------------------------------------------------ the trophy shrine

# ------------------------------------------------------------------ the end of the road

func open_page() -> void:
	_open("page")


func _draw_page() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("The Tenth Page"))
	_body.add_child(top)
	_close_and_rule(top)
	_body.add_child(_wrap("A long table, and five who never stood up. At its head, a white page, and a pen still wet.", 20, PALE, 1000))
	_body.add_child(_gap(6))
	_body.add_child(_wrap("At the foot of the page, one line, in a hand you almost know:\n\"It asked us not to look at it, and we were so tired of looking.\"", 19, DIM, 1000))
	_body.add_child(_gap(14))
	_body.add_child(_action("Leave it blank.", func():
		w.shared("_rq_ending", [Net.me(), "keeper"])
		close_all(), "1", GOLD))
	var read: int = w.hall.pages_read()
	if read >= 6:
		_body.add_child(_action("Write on it.", func():
			w.shared("_rq_ending", [Net.me(), "writer"])
			close_all(), "2", GOLD))
	else:
		_body.add_child(_wrap("You do not know what to write. The rest of the Tenth Page lies torn up across the waste, in sealed chests: %d of 6 leaves read." % read, 17, DIM, 1000))
	if w.flags.has("unlit_pact"):
		_body.add_child(_action("Take the stair down, to Ruth's people.", func():
			w.shared("_rq_ending", [Net.me(), "unlit"])
			close_all(), "3", Color(0.75, 0.7, 0.85)))
	if w.endings.can_pilgrim():
		_body.add_child(_action("Look up. Someone is standing at the end of the table.", func():
			w.shared("_rq_ending", [Net.me(), "pilgrim"])
			close_all(), "4", Color(0.85, 0.85, 0.7)))
	_body.add_child(_action("Not yet.", close_all, "Esc", DIM))


var _end_title := ""
var _end_text := ""
var _end_note := ""


func open_ending(title: String, text: String, note := "") -> void:
	_end_title = title
	_end_text = text
	_end_note = note
	_open("ending")


func _draw_ending() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title(_end_title))
	_body.add_child(top)
	_close_and_rule(top)
	if _end_note != "":
		_body.add_child(_wrap(_end_note, 17, DIM, 1000))
	_body.add_child(_wrap(_end_text, 21, PALE, 1000))
	_body.add_child(_gap(14))
	_body.add_child(_wrap("The world goes on. The fires still need keeping, and the roads are still long.", 17, DIM, 1000))
	_body.add_child(_action("Go on", close_all, "Esc", GOLD))


func open_shrine(pid: int) -> void:
	_pid = pid
	_open("shrine")


func open_hall(pid: int) -> void:
	_pid = pid
	_open("hall")


func _draw_hall() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("Trophy Hall"))
	_body.add_child(top)
	_close_and_rule(top)
	var pc: Dictionary = w.pieces.get(_pid, {})
	if pc.is_empty():
		return
	var hung: Array = pc.get("hung", [])
	var places: int = w.skills.hall_places()
	_body.add_child(_wrap("%d of %d places hung. Each trophy gives a third of its power to all within %d m. One who takes up a power at the shrine has that instead, never both." % [hung.size(), maxi(places, hung.size()), int(w.HALL_REACH)], 17, DIM))
	for t in hung:
		var pw: Dictionary = w.POWERS[t]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var nm := _label("%s:  %s" % [Items.iname(t), w.HALL_FORMS.get(pw.key, pw.text)], 17, GOLD)
		nm.custom_minimum_size.x = 520
		row.add_child(nm)
		row.add_child(_secondary("Take down", func(): w.hang_trophy(_pid, t, false), true, 14))
		_body.add_child(row)
	var any := false
	for t in w.POWERS:
		if t in hung or w.inv.count(t) <= 0:
			continue
		any = true
		var pw2: Dictionary = w.POWERS[t]
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 12)
		var nm2 := _label("%s:  %s" % [Items.iname(t), w.HALL_FORMS.get(pw2.key, pw2.text)], 17, PALE)
		nm2.custom_minimum_size.x = 520
		row2.add_child(nm2)
		row2.add_child(_secondary("Hang it", func(): w.hang_trophy(_pid, t, true), hung.size() < places, 14))
		_body.add_child(row2)
	if hung.is_empty() and not any:
		_body.add_child(_wrap("The hall is bare. Bring a great one's trophy, and hang it here.", 18, DIM))
	if w.afterward:
		# The hall's own keepsake shelf (WAfter): the named finds, laid where the fellowship can see them
		_body.add_child(_action("The keepsake shelf  (%d of %d laid)" % [w.afterward.laid_count(), WAfter.named_finds().size()], func(): open_shelf(), "", GOLD))


# ------------------------------------------------------------------ the keepsake shelf (WAfter)

func open_shelf() -> void:
	_open("shelf")


## The Ledger Board (0.50): the last dawn's tally at the fires.
func open_ledger() -> void:
	_open("ledger")


func ledger_changed() -> void:
	if _panel_name == "ledger":
		_redraw()


func _draw_ledger() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("Ledger Board"))
	_body.add_child(top)
	_close_and_rule(top)
	var lines: Array = w.ledger.get("lines", [])
	var d := int(w.ledger.get("day", -1))
	if d < 0 or lines.is_empty():
		_body.add_child(_wrap("Nothing pinned up yet. When settlers keep your fires, each dawn's tally is set down here: what they brought, what they were paid, what was mended, and what they still want.", 18, DIM, 900))
		return
	_body.add_child(_label("The tally of the dawn of day %d%s" % [d + 1, "" if d == w.day else " (a while ago)"], 18, GOLD))
	for l in lines:
		_body.add_child(_wrap(str(l), 18, PALE, 900))


## Something laid or taken down, or a set paid: the shelf redrawn if it is open.
func after_changed() -> void:
	if _panel_name == "shelf":
		_redraw()


func _draw_shelf() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("Keepsake Shelf"))
	_body.add_child(top)
	_close_and_rule(top)
	var af: WAfter = w.afterward
	if af == null:
		return
	_body.add_child(_wrap("%d of %d named finds laid. Every shelf shows them all. A set laid out whole pays once, to all of the fellowship; every set, a step of renown." % [
		af.laid_count(), WAfter.named_finds().size()], 17, DIM, 1000))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	sc.add_child(list)
	_body.add_child(sc)
	for k in WAfter.SETS:
		var sd: Dictionary = WAfter.SETS[k]
		var star: bool = sd.get("star", false)
		var head := "%s:  %d of %d%s" % [sd.name, af.laid_count(k), sd.items.size(), "  (laid out whole)" if af.set_done(k) else ""]
		if star:
			head += "  (at the Still Star's foot, once it has burned)"
		if list.get_child_count() > 0:
			list.add_child(_gap(8))   # air between sets, so each reads as one
		list.add_child(_label(head, 18, GOLD if af.set_done(k) else PALE))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 4)
		for it in sd.items:
			var nm: String = Items.iname(str(it))
			if af.laid(str(it)):
				if star:
					row.add_child(_label(nm, 15, GOLD))
				else:
					var b := _secondary("%s  (take down)" % nm, func(): af.lay(str(it), false), true, 14)
					b.tooltip_text = str(Items.info(str(it)).get("text", ""))
					row.add_child(b)
			elif w.inv.count(str(it)) > 0 and not star:
				var b2 := _secondary("Lay %s" % nm, func(): af.lay(str(it), true), true, 14)
				b2.tooltip_text = str(Items.info(str(it)).get("text", ""))
				row.add_child(b2)
			else:
				row.add_child(_label(nm + ("  (in your pack)" if w.inv.count(str(it)) > 0 else ""), 15, DIM))
		list.add_child(row)
	var told := WAfter.LINES.keys().filter(func(f): return w.flags.has("told_" + str(f))).size()
	_body.add_child(_wrap("In Brynja's verse: %d of %d delve finds. Show her one, and keep it: she only wants the line." % [told, WAfter.LINES.size()], 15, DIM, 1000))


func _draw_shrine() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("Trophy Shrine"))
	_body.add_child(top)
	_close_and_rule(top)
	if w.power != "" and w.power_left > 0.0:
		_body.add_child(_wrap("You carry %s for %d more minutes." % [w.POWERS[w.power].name, ceili(w.power_left / 60.0)], 20, GOLD))
	var any := false
	for t in w.POWERS:
		var pw: Dictionary = w.POWERS[t]
		if w.flags.has("shrine_" + t):
			any = true
			var b := _action("Take up %s" % pw.name, func():
				w.take_power(t)
				_redraw())
			b.tooltip_text = pw.text
			_body.add_child(b)
			_body.add_child(_wrap(pw.text, 16, DIM))
		elif w.inv.count(t) > 0:
			any = true
			var b2 := _action("Lay %s on the shrine" % Items.iname(t), func():
				w.lay_trophy(t)
				_redraw())
			b2.tooltip_text = "Once laid, %s is yours to take up here: %s" % [pw.name, pw.text.to_lower()]
			_body.add_child(b2)
	if not any:
		_body.add_child(_wrap("The shrine is bare. Bring the trophy of a great one, and lay it here.", 18, DIM))
	else:
		_body.add_child(_wrap("One power at a time. Each lasts half an hour.", 16, DIM))


# ------------------------------------------------------------------ your cat

var _cat_on: WCat   ## the cat whose screen is open: your cat, or its kit

func open_cat(c: WCat = null) -> void:
	_cat_on = c if c != null else w.cat
	_open("cat")


func _draw_cat() -> void:
	_clear()
	var c = _cat_on if is_instance_valid(_cat_on) and (_cat_on == w.cat or _cat_on == w.kit) else w.cat
	if c == null:
		return
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	top.add_child(_title(c.cat_name))
	var field := LineEdit.new()
	field.text = c.cat_name
	field.placeholder_text = "Name your cat"
	field.max_length = 20
	field.custom_minimum_size = Vector2(220, 0)
	field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	field.add_theme_font_size_override("font_size", 17)
	top.add_child(field)
	var save := func():
		var t := field.text.strip_edges()
		if t != "" and t != c.cat_name:
			c.cat_name = t
			c._refresh()
	field.text_submitted.connect(func(_t): save.call(); _redraw.call_deferred())
	field.focus_exited.connect(save)
	_body.add_child(top)
	_close_and_rule(top)
	_stat(_body, "Health", "%d / %d" % [int(c.hp), int(WCat.HP_MAX)], clampf(c.hp / WCat.HP_MAX, 0.02, 1.0))
	if not c.young():
		# Its breath, deepened by running in a Cat Wheel (to half again what it was born with)
		_stat(_body, "Breath", "%d / %d" % [roundi(c.breath_top()), roundi(WCat.BREATH_MAX + WCat.FIT_MAX)],
			clampf(c.breath_top() / (WCat.BREATH_MAX + WCat.FIT_MAX), 0.02, 1.0))
		if c.fit > 0.0 and not c.wheel_run:
			var keeps: float = c.fit_keeps()
			_body.add_child(_wrap("Run it in a Cat Wheel within %d hours, or its trained breath starts to fade." % ceili(keeps) if keeps > 0.0
				else "Out of the wheel too long: its trained breath is fading. Run it in a Cat Wheel to build it again.", 15, DIM))
	if c.young():
		_body.add_child(_wrap("A kit. It follows you, and grows. In %d days it will be big enough to ride; then ride it, and your other cat waits where you leave it." % ceili((WCat.KIT_GROW_H - (w.world_hours() - c.born)) / 24.0), 16, DIM))
		return
	_body.add_child(_wrap("Ride with [%s]. Hold [%s] while riding to sprint on its breath. Whistle with [%s] and it comes to you." % [Game.key_text("interact"), Game.key_text("run"), Game.key_text("whistle")], 16, DIM))
	if c == w.cat:
		# Kept fed at home, it has a kit
		var fr := HBoxContainer.new()
		fr.add_theme_constant_override("separation", 12)
		var fl: float = c.fed_left()
		fr.add_child(_label("Fed for %d more hours" % ceili(fl) if fl > 0.0 else "Hungry", 17, GOLD if fl > 0.0 else PALE))
		fr.add_child(_secondary("Feed it meat", func(): w.feed_cat(c); _redraw.call_deferred(), fl <= WCat.FEED_CAP - WCat.FEED_H))
		_body.add_child(fr)
		var hint := "Keep it fed and leave it at home (by your burning campfire, or in a town) for %d dawns, and it will have a kit." % WCat.KIT_DAWNS
		if w.kit != null:
			hint = "%s has a kit already: %s." % [c.cat_name, w.kit.cat_name]
		elif c.home > 0:
			hint = "Kept fed at home for %d of %d dawns. A kit is coming." % [c.home, WCat.KIT_DAWNS]
		_body.add_child(_wrap(hint, 15, DIM))
	_body.add_child(_label("Barding", 18, GOLD))
	for id in WCat.BARDING:
		if id == "":
			continue
		var b: Dictionary = WCat.BARDING[id]
		if b.get("renown", false) and not w.skills.has_reward("barding"):
			continue   # a renown step's cosmetic
		var on: bool = c.barding == id
		var cost: Dictionary = b.cost
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var nm := _label("%s  (turns aside %d%%)" % [b.name, int(b.guard * 100.0)], 17, GOLD if on else PALE)
		nm.custom_minimum_size.x = 300
		row.add_child(nm)
		if on:
			row.add_child(_label("Worn", 16, GOLD))
		else:
			row.add_child(_secondary("Make and fit", func(): _arms_pay(cost, func(): c.barding = id; c._refresh()), w.stock_has_all(_acost(cost))))
			row.add_child(_cost_line(_acost(cost)))
		_body.add_child(row)


# ------------------------------------------------------------------ naming a child born in a town

var _child := -1

func ask_child(id: int) -> void:
	_child = id
	_open("child")


## A short, plain prompt: three names from the land's own words, or one's own; or leave it to the town.
func _draw_child() -> void:
	_clear()
	var c: Dictionary = w.births.kid(_child)
	var top := HBoxContainer.new()
	top.add_child(_title("A child is born"))
	_body.add_child(top)
	_close_and_rule(top)
	if c.is_empty() or str(c.name) != "":
		_body.add_child(_wrap("The child has a name: %s." % str(c.get("name", "")), 19, PALE))
		return
	var tn: String = w.births.name_of(str(c.town))
	_body.add_child(_wrap("A child is born in %s. Its people ask you to give it a name. The first name given is the one it keeps." % tn, 19, PALE))
	var id := _child
	var give := func(n: String):
		if w.births.answer(id, n):
			close_all()
		else:
			w.hud.notify("Give it a short name, of letters only.")
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	for n in w.births.offer(str(c.town), int(c.seed)):
		hb.add_child(_chip(n, false, func(): give.call(n)))
	_body.add_child(hb)
	var hb2 := HBoxContainer.new()
	hb2.add_theme_constant_override("separation", 12)
	var field := LineEdit.new()
	field.placeholder_text = "Or a name of your own"
	field.max_length = WBirths.NAME_MAX
	field.custom_minimum_size = Vector2(320, 0)
	field.add_theme_font_size_override("font_size", 20)
	hb2.add_child(field)
	field.text_submitted.connect(func(t): give.call(t))
	hb2.add_child(_chip("Name it", false, func(): give.call(field.text)))
	_body.add_child(hb2)
	_body.add_child(_action("Let the town name it", func(): w.births.asking = -1; close_all(), "Esc", DIM))


# ------------------------------------------------------------------ the post box (WPost, 0.51)

func open_postbox(pid: int) -> void:
	_pid = pid
	_open("postbox")


## What lies in the box, and the fellowship's other camps a rider can take it to, each with its carriage.
func _draw_postbox() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("Post box"))
	_body.add_child(top)
	_close_and_rule(top)
	if not w.pieces.has(_pid):
		return
	var pid := _pid
	_body.add_child(_wrap("Leave goods in the box, then choose a camp. A Guild Post rider carries them there by day, by the old roads, to a crate by its fire.", 18, DIM))
	var inv := Inventory.new(int(Items.PIECES[WPost.BOX].get("slots", 8)))
	var cid := "p%d" % pid
	if w.containers.has(cid):
		inv.from_data(w.containers[cid])
	var held: Array = []
	for st in inv.slots:
		if st != null:
			held.append("%d %s" % [int(st.n), Items.iname(str(st.id)).to_lower()])
	_body.add_child(_wrap(("In the box: %s." % ", ".join(held)) if not held.is_empty() else "The box is empty.", 19, PALE))
	_body.add_child(_action("Open the box", func(): close_all(); w.shared("_rq_open", [Net.me(), cid]), "", GOLD))
	if not w.post.mine.is_empty():
		_body.add_child(_wrap("One of your rides is on the road. " + w.post.where(), 18, Color(0.95, 0.6, 0.45)))
		return
	var bp: Vector3 = w.pieces[pid].pos
	var list: Array = w.post.camps(bp)
	if list.is_empty():
		_body.add_child(_wrap("No other camp to send to. A camp is a campfire with a chest or a bed by it, at least %d paces from here." % int(WPost.CAMP_APART), 18, DIM))
		return
	for c in list.slice(0, 6):
		var fire: int = c.fire
		var est := WPost.carry_price(Vector2(bp.x, bp.z).distance_to(Vector2(c.pos.x, c.pos.z)) * 1.2)
		_body.add_child(_action("Send to %s  (about %d salt)" % [c.label, est], func():
			var said: String = w.post.carry(pid, fire)
			close_all()
			w.hud.notify(said), "", PALE))


# ------------------------------------------------------------------ the waystone

func open_portal(pid: int) -> void:
	_pid = pid
	_open("portal")


func _draw_portal() -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_child(_title("Waystone"))
	_body.add_child(top)
	_close_and_rule(top)
	var pc: Dictionary = w.pieces.get(_pid, {})
	if pc.is_empty():
		return
	_body.add_child(_wrap("Two waystones of the same name lead to each other. One must stand in a lit beacon's ground or a town. People pass; cargo, ore and keys go by road and sea.", 18, DIM))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var field := LineEdit.new()
	field.text = str(pc.name)
	field.placeholder_text = "A name"
	field.max_length = 24
	field.custom_minimum_size = Vector2(360, 0)
	field.add_theme_font_size_override("font_size", 20)
	hb.add_child(field)
	var save := func(): w.shared("_rq_portal_name", [_pid, field.text])
	field.text_submitted.connect(func(_t): save.call())
	hb.add_child(_chip("Name it", false, save))
	_body.add_child(hb)
	var to: int = w.portal_pair(_pid)
	if to >= 0 and w.waystone_why(_pid, to) != "":
		_body.add_child(_wrap(w.waystone_why(_pid, to), 18, Color(0.95, 0.6, 0.45)))
	elif to >= 0:
		var d := int(pc.pos.distance_to(w.pieces[to].pos))
		_body.add_child(_action("Step through  (%d m)" % d, func(): close_all(); w.step_through(_pid), "", GOLD))
		var cw: String = w.waystone_carry_why()
		if cw != "":
			_body.add_child(_wrap(cw, 16, Color(0.95, 0.6, 0.45)))
	elif str(pc.name) != "":
		_body.add_child(_wrap("No other waystone bears this name yet.", 18, DIM))
	var names := {}
	for q in w.pieces:
		if w.pieces[q].kind == "portal" and str(w.pieces[q].name) != "":
			names[w.pieces[q].name] = names.get(w.pieces[q].name, 0) + 1
	if not names.is_empty():
		var parts: Array = []
		for n in names:
			parts.append("%s%s" % [n, "" if names[n] > 1 else " (alone)"])
		_body.add_child(_wrap("Named waystones: " + ", ".join(parts), 16, DIM))


# ------------------------------------------------------------------ searching the lists

var _search := {}            ## what is typed in each list's search box, by tab
var _search_edit: LineEdit   ## the search box on the screen now, if any
var _search_focus := false   ## the box had the keys when the screen was drawn again

## Letters with marks, and the plain letter each is searched as ("grim" finds "Grímur").
const FOLD := {"á": "a", "à": "a", "â": "a", "ä": "a", "ã": "a", "å": "a", "ā": "a", "æ": "ae", "ç": "c",
	"é": "e", "è": "e", "ê": "e", "ë": "e", "ē": "e", "í": "i", "ì": "i", "î": "i", "ï": "i", "ī": "i",
	"ñ": "n", "ó": "o", "ò": "o", "ô": "o", "ö": "o", "õ": "o", "ø": "o", "ō": "o", "œ": "oe", "ú": "u",
	"ù": "u", "û": "u", "ü": "u", "ū": "u", "ý": "y", "ÿ": "y", "ð": "d", "þ": "th", "ß": "ss"}


## Lower case, without marks on the letters.
static func fold(t: String) -> String:
	var out := ""
	for ch in t.to_lower():
		out += FOLD.get(ch, ch)
	return out


## True when every word typed is found in the fields (a name, its group, its short text).
## Every typed word is found in the fields: anywhere in a name, but in the fields from `whole_from` on
## (a description) only at the start of a word and not as its plural. So "snug" finds the bed that is
## "snugger than a bedroll", and "wall" finds the walls, not the campfire that wants "walls about it".
static func search_hit(q: String, fields: Array, whole_from := 1 << 20) -> bool:
	var hay := fold(" ".join(fields.slice(0, whole_from).map(func(f): return str(f))))
	var words: Array = []
	for f in fields.slice(whole_from):
		for t in fold(str(f)).split(" ", false):
			words.append(t.rstrip(".,:;!?\"'"))
	for word in fold(q).split(" ", false):
		if word in hay:
			continue
		if not words.any(func(t: String): return t.begins_with(word) and t != word + "s" and t != word + "es"):
			return false
	return true


## What is typed in the search box of the tab open now.
func search_q() -> String:
	return str(_search.get(_tab, "")).strip_edges()


## The search box over a list's groups. It takes the keys only when clicked, or with / or Ctrl+F, so
## the keys that open and close screens still work; a controller passes over it. Escape empties it,
## then closes the screen. While something is typed, the whole list is searched, not one group.
func _search_box(rail: BoxContainer) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	var e := LineEdit.new()
	e.placeholder_text = "Search   /"
	e.text = str(_search.get(_tab, ""))
	e.focus_mode = Control.FOCUS_CLICK
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.custom_minimum_size.x = 120 if rail is VBoxContainer else 220
	e.add_theme_font_size_override("font_size", 16)
	e.tooltip_text = "Find by name, group or what it does.  Click, or press / or Ctrl+F."
	e.text_changed.connect(func(t):
		_search[_tab] = t
		_search_focus = true
		_redraw())
	hb.add_child(e)
	if e.text != "":
		var x := _btn("✕", func(): _search[_tab] = ""; _redraw(), 16, DIM)
		x.focus_mode = Control.FOCUS_NONE
		x.tooltip_text = "Clear the search (Esc)"
		hb.add_child(x)
	rail.add_child(hb)
	_search_edit = e
	if _search_focus:
		_search_focus = false
		e.caret_column = e.text.length()
		e.grab_focus.call_deferred()


## Said in a list that the search has emptied.
func _no_match(grid: GridContainer) -> void:
	grid.add_child(_wrap("Nothing matches \"%s\"." % search_q(), 17, DIM, 260))


# ------------------------------------------------------------------ the build guide

var _bcat := "Camp"
const LOCKED_C := Color(0.86, 0.62, 0.42)   ## what a barred piece waits on


func _draw_build_guide() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(_pill("Pick a piece and Build.    [%s] stop building    [%s] turn    wheel: next piece    [%s] take pieces down (half back)" % [Game.key_text("build"), Game.key_text("reload"), Game.key_text("aim")], true))
	_body.add_child(top)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 4)
	rail.custom_minimum_size.x = 170
	split.add_child(rail)
	_search_box(rail)
	var q := search_q()
	for g in Items.GROUPS:
		rail.add_child(_rail_btn(g, 0, g == _bcat and q == "", func(): _bcat = g; _search[_tab] = ""; _redraw()))
	var grid := _card_grid()
	split.add_child(grid.get_parent())
	var side := _side_panel(split)
	side.custom_minimum_size.x = 250
	var chosen := ""
	for k in build_list(q):
		var pc: Dictionary = Items.PIECES[k]
		var cost: Dictionary = w.builder.piece_cost(k)
		if chosen == "" or Items.PIECE_ORDER[w.builder.sel] == k:
			chosen = k
		var pick := func():
			w.builder.sel = Items.PIECE_ORDER.find(k)
			_redraw()
		var go := func():
			w.builder.sel = Items.PIECE_ORDER.find(k)
			close_all()
			if not w.builder.active:
				w.builder.toggle()
				w.player.set_armed(false)
			w.builder._hint()
		# A piece the world has not opened yet shows greyed, with what opens it (WBuildTiers)
		var barred := WBuildTiers.why(w, k)
		var sub: String = ("Holds well" if float(pc.hp) >= 600.0 else pc.group) if barred == "" else barred
		var card := _card("pc_" + k, pc.name, sub, DIM if barred == "" else LOCKED_C, cost, "Build", go, barred == "" and w.stock_has_all(cost), Items.PIECE_ORDER[w.builder.sel] == k, pick)
		if barred != "":
			card.modulate = Color(1, 1, 1, 0.5)
		card.tooltip_text = "%s\n%s\nStrength %d" % [pc.name, pc.text, int(pc.hp)]
		card.bb = piece_tip_bb(k)
		grid.add_child(card)
	if chosen == "":
		if q != "":
			_no_match(grid)
		return
	var pcs: Dictionary = Items.PIECES[chosen]
	side.add_child(WGlyph.make("pc_" + chosen, 72))
	side.add_child(_name_label(pcs.name))
	side.add_child(_wrap(pcs.text, 16, Color(PALE, 0.85), 220))
	if WBuildTiers.why(w, chosen) != "":
		side.add_child(_wrap("Not yet: %s." % WBuildTiers.why(w, chosen), 16, LOCKED_C, 220))
	_stat(side, "Strength", str(int(pcs.hp)), clampf(float(pcs.hp) / 900.0, 0.05, 1.0))
	side.add_child(_cost_line(w.builder.piece_cost(chosen)))
	if WBuildStyles.takes(chosen):
		side.add_child(_style_box(chosen))
	if chosen in WBuilder.UPGRADES:
		side.add_child(_upgrade_box(chosen))
	side.add_child(_move_button())
	side.add_child(_take_down_button())
	side.add_child(_plans_box())


## Under the build guide's side: Move, to take up a piece already built and set it down elsewhere, for nothing.
func _move_button() -> Control:
	var b := _btn("Move a piece", func():
		close_all()
		if not w.builder.active:
			w.builder.toggle()
			w.player.set_armed(false)
		w.builder.cancel_move()
		w.builder.pick_to_move = true
		w.builder._hint(), UiKit.LABEL, PALE)
	b.tooltip_text = "Take up a piece you have built and set it down somewhere else, for nothing. A chest keeps what is in it. While building, [%s] on a piece does the same." % Game.key_text("grenade")
	return b


## Under the build guide's side (0.53): the plans, the fellowship's and the pilgrim's own, each to set down or
## forget, and a button to copy a building into a new one.
func _plans_box() -> Control:
	var tl: WBuildTools = w.builder.tools
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var head := _label("Plans", UiKit.LABEL, GOLD)
	head.tooltip_text = "A plan is a building copied whole: set it down anywhere, turned as you like, for the makings of all its pieces. The fellowship's plans are kept with the world; your own go with you to every world."
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(head)
	var start := func():
		close_all()
		if not w.builder.active:
			w.builder.toggle()
			w.player.set_armed(false)
	var cb := _btn("Copy a building", func():
		start.call()
		tl.cancel()
		tl.copying = true
		w.builder._hint(), UiKit.LABEL, PALE)
	cb.tooltip_text = "Aim at any piece of a building and click: it and every piece joined to it go into a plan. While building, [%s] on a piece does the same." % Game.key_text("streak")
	v.add_child(cb)
	var plans: Array = tl.all_plans()
	if plans.is_empty():
		v.add_child(_wrap("No plans yet. Build a house you like and copy it.", UiKit.SMALL, DIM, 220))
	for p in plans.slice(maxi(0, plans.size() - 8)):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var nm := _label("%s (%d)" % [str(p.name), (p.pieces as Array).size()], UiKit.SMALL, PALE)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		nm.custom_minimum_size.x = 130
		nm.tooltip_text = "%s, copied by %s: %d pieces." % [str(p.name), str(p.by), (p.pieces as Array).size()]
		nm.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(nm)
		var id := str(p.id)
		row.add_child(_btn("Build", func():
			start.call()
			tl.take_plan(id), UiKit.SMALL, PALE))
		row.add_child(_btn("Forget", func():
			tl.forget_plan(id)
			_redraw(), UiKit.SMALL, DIM))
		v.add_child(row)
	return v


## Under the Move button: Take down, to turn to taking pieces down (a click then takes down the piece marked red).
func _take_down_button() -> Control:
	var b := _btn("Take down pieces", func():
		close_all()
		if not w.builder.active:
			w.builder.toggle()
			w.player.set_armed(false)
		w.builder.set_taking(true)
		w.builder._hint(), UiKit.LABEL, PALE)
	b.tooltip_text = "Turn to taking down what you have built, for half its makings back. The piece in sight shows red and a click takes it down; one that holds goods asks a second click. While building, [%s] turns this on and off." % Game.key_text("aim")
	return b


## Under a frame piece in the build guide: the look it will be built in, with the ways learned to step through
## (each town's way is learned when its roads are Safe), and what the rest wait on.
func _style_box(k: String) -> Control:
	var box := RichTip.new()
	box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.mouse_default_cursor_shape = Control.CURSOR_HELP
	box.tooltip_text = "Ways of building"
	var known: Array = WBuildStyles.known(w)
	var lines: Array = []
	for st in WBuildStyles.ORDER:
		var why := WBuildStyles.why(w, st)
		if why == "":
			lines.append("[color=#dccca8]%s[/color]  %s" % [WBuildStyles.name_of(st), WBuildStyles.STYLES[st].text])
		else:
			lines.append("[color=#8d877b]%s: %s[/color]" % [WBuildStyles.name_of(st), why])
	box.bb = "\n".join(lines) + "\n[color=#9e988c][%s] while building changes the look. [%s] on a built piece gives it the look chosen, for a quarter of its makings.[/color]" % [Game.key_text("swap_gun"), Game.key_text("interact")]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var head := _label("The look  (?)", UiKit.LABEL, GOLD)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var cur: String = w.builder.style_for(k)
	var go := func(d: int):
		w.builder.next_style(d)
		_redraw()
	var lb := _btn("‹", func(): go.call(-1), UiKit.BODY, PALE)
	lb.disabled = known.size() <= 1
	row.add_child(lb)
	var nm := _label(WBuildStyles.name_of(cur), UiKit.LABEL, PALE)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(nm)
	var rb := _btn("›", func(): go.call(1), UiKit.BODY, PALE)
	rb.disabled = known.size() <= 1
	row.add_child(rb)
	v.add_child(row)
	var t := _wrap("%d of %d ways learned. A town teaches its way when its roads are Safe." % [known.size(), WBuildStyles.ORDER.size()], UiKit.SMALL, DIM, 220)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	return box


## The pieces the build guide lists: those of the chosen group, or with something typed, every piece
## whose name, group or text has it (those not yet open too, shown greyed).
func build_list(q: String) -> Array:
	var out: Array = []
	for k in Items.PIECE_ORDER:
		var pc: Dictionary = Items.PIECES[k]
		if (q == "" and pc.group == _bcat) or (q != "" and search_hit(q, [pc.name, pc.group, pc.text], 2)):
			out.append(k)
	return out


## A build card's tip: what the piece is and does, and for a wall or floor, how it is built up.
func piece_tip_bb(k: String) -> String:
	var pc: Dictionary = Items.PIECES[k]
	var bb := "[color=#dccca8]%s[/color]\n%s\nStrength %d    Costs  %s" % [pc.name, pc.text, int(pc.hp), cost_bb(w.builder.piece_cost(k))]
	if k in WBuilder.UPGRADES:
		for t in WBuildTiers.MATERIALS.size() - 1:
			bb += "\n\n" + upgrade_bb(k, t, false)
		bb += "\n[color=#9e988c]Build it, then aim at it while building and press [%s].[/color]" % Game.key_text("interact")
	return bb


## Under a wall or floor in the build guide: building it up, stone then iron, with a tip that says it all.
func _upgrade_box(k: String) -> Control:
	var box := RichTip.new()
	box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.mouse_default_cursor_shape = Control.CURSOR_HELP
	box.tooltip_text = "Build it up"
	var steps: Array = []
	for st in WBuildTiers.MATERIALS.size() - 1:
		steps.append(upgrade_bb(k, st, false))
	box.bb = "\n\n".join(steps) + "\n[color=#9e988c]Aim at it while building and press [%s].[/color]" % Game.key_text("interact")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var head := _label("Build it up  (?)", 17, GOLD)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var hp: float = float(Items.PIECES[k].hp)
	var mats: Array = WBuildTiers.MATERIALS
	var bits: Array = []
	for m in range(1, mats.size()):
		bits.append("%s: %d" % [mats[m].name, roundi(hp * float(mats[m].hp))])
	var t := _wrap("%s strength.\n[%s] on it while building." % ["  ".join(bits), Game.key_text("interact")], 15, DIM, 220)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	return box


## A cost with what is carried beside each part: pale when there is enough, red when not.
func cost_bb(cost: Dictionary) -> String:
	var parts: Array = []
	for k in cost:
		var have: int = w.stock_count(k)
		var need := int(cost[k])
		var c := "#e9e4d6" if have >= need else "#d0665a"
		parts.append("[color=%s]%s %d/%d[/color]" % [c, Items.iname(k), have, need])
	return "   ".join(parts)


## What building a piece up one step gives and costs, in short lines (BBCode): the kind of piece, and
## the step it stands at now (0 timber, 1 stone, 2 iron). Empty for a piece that cannot be built up.
func upgrade_bb(k: String, t: int, with_key := true) -> String:
	if not k in WBuilder.UPGRADES:
		return ""
	var mats: Array = WBuildTiers.MATERIALS
	if t >= mats.size() - 1:
		return "[color=#dccca8]%s, %s:[/color]  [color=#9e988c]as strong as it can be built[/color]" % [Items.PIECES[k].name, str(mats[-1].name).to_lower()]
	var hp: float = float(Items.PIECES[k].hp)
	var to: String = mats[t + 1].name
	var lines := ["[color=#dccca8]Build up to %s:[/color]  strength %d to %d, mended whole" % [to.to_lower(), roundi(hp * float(mats[t].hp) * w.skills.build_hp_mult()), roundi(hp * float(mats[t + 1].hp) * w.skills.build_hp_mult())]]
	var why := WBuildTiers.material_why(w, t + 1)
	if why != "":
		lines.append("[color=#d0904a]Not yet: %s[/color]" % why)
	if t == 0 and k != "floor" and not with_key:
		lines.append("A stone or iron wall makes a home snug.")
	var cost := "Costs  " + cost_bb(w.skills.cost(mats[t + 1].cost))
	if with_key:
		cost += "      [color=#9e988c][%s] build it up[/color]" % Game.key_text("interact")
	lines.append(cost)
	return "\n".join(lines)


var _up_sig := ""


## The tip under the crosshair while building: what the aimed wall or floor would gain from building it up.
## An empty kind hides it.
func set_upgrade_tip(k: String, t: int) -> void:
	if _up_tip == null:
		return
	var bb := upgrade_bb(k, t) if k != "" else ""
	if bb == _up_sig:
		return
	_up_sig = bb
	_up_tip.text = "[center]%s[/center]" % bb if bb != "" else ""
	_up_tip.visible = bb != ""


## The tip under the crosshair while taking down: the piece in sight, what comes back, and what else it costs.
func set_take_tip(k: String, tier: int, why: String, asked: bool) -> void:
	if _up_tip == null:
		return
	var back := {}
	for it in w.builder._cost_items(k, 0.5) + WBuilder.tier_back(tier):
		back[it[0]] = int(back.get(it[0], 0)) + int(it[1])
	var bb := "[color=#e08a7a]Take down the %s[/color]      [color=#9e988c][%s][/color]\nBack  %s" % [Items.PIECES[k].name, Game.key_text("fire"), Items.cost_text(back) if not back.is_empty() else "nothing"]
	if why != "":
		bb += "\n[color=#e0b070]%s%s[/color]" % [why, "  Click again to be sure." if asked else ""]
	if bb == _up_sig:
		return
	_up_sig = bb
	_up_tip.text = "[center]%s[/center]" % bb
	_up_tip.visible = true


## The tip under the crosshair when [E] on the aimed piece would mend it (0.50).
func set_mend_tip(k: String, hp: float, most: float, cost: Dictionary) -> void:
	if _up_tip == null:
		return
	var bb := "[color=#dccca8]%s, hurt:[/color]  strength %d of %d\nCosts  %s      [color=#9e988c][%s] mend it[/color]%s" % [
		Items.PIECES[k].name, roundi(hp), roundi(most), cost_bb(cost), Game.key_text("interact"),
		"" if w.inv.count("mallet") > 0 else "\n[color=#9e988c]A Mallet in the pack mends for half.[/color]"]
	if bb == _up_sig:
		return
	_up_sig = bb
	_up_tip.text = "[center]%s[/center]" % bb
	_up_tip.visible = true


## The tip under the crosshair when [E] on the aimed piece would give it the look chosen.
func set_restyle_tip(k: String, st: String) -> void:
	if _up_tip == null:
		return
	var bb := "[color=#dccca8]Build it in the %s way[/color]\nCosts  %s      [color=#9e988c][%s] give it the look[/color]" % [
		WBuildStyles.name_of(st), cost_bb(w.skills.cost(WBuildStyles.restyle_cost(k))), Game.key_text("interact")]
	if bb == _up_sig:
		return
	_up_sig = bb
	_up_tip.text = "[center]%s[/center]" % bb
	_up_tip.visible = true


## A tip that can be coloured: BBCode, shown in the tooltip's own frame.
class RichTip extends PanelContainer:
	var bb := ""

	func _make_custom_tooltip(_for_text: String) -> Object:
		if bb == "":
			return null
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.scroll_active = false
		l.custom_minimum_size.x = 330
		l.add_theme_font_size_override("normal_font_size", 17)
		l.add_theme_color_override("default_color", Color(0.93, 0.92, 0.88))
		l.text = bb
		return l


## A measure's bar in the gun view: the gold part is what it is now; a change being tried is drawn on it, turquoise
## where it grows better and madder where it grows worse.
class CompareBar extends Control:
	var now := 0.0
	var then := 0.0
	var better := true

	func _draw() -> void:
		var h := 6.0
		var y := (size.y - h) * 0.5
		draw_rect(Rect2(0, y, size.x, h), Color(1, 1, 1, 0.08))
		var lo := minf(now, then) * size.x
		var hi := maxf(now, then) * size.x
		draw_rect(Rect2(0, y, lo, h), Color(UiKit.GOLD, 0.85))
		if absf(then - now) > 0.002:
			var c: Color = UiKit.GAIN if better else UiKit.LOSS
			draw_rect(Rect2(lo, y - 1.0, maxf(2.0, hi - lo), h + 2.0), c if then > now else Color(c, 0.55))
			draw_rect(Rect2(then * size.x - 1.0, y - 3.0, 2.0, h + 6.0), c)


## An empty place on a gun: a dashed socket, so "nothing here" reads at a glance.
class EmptySocket extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(32, 32)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		var c := Color(UiKit.DIM, 0.6)
		var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
		for i in 4:
			draw_dashed_line(pts[i], pts[i + 1], c, 1.5, 4.0)
		var m := r.get_center()
		draw_line(m - Vector2(7, 0), m + Vector2(7, 0), c, 1.5)


# ================================================================== drawn things

## A base's colour on the map and the compass (0.51): ember for a camp, gold for a named place, faint while its fire is out.
static func base_colour(nm: String, lit: bool) -> Color:
	var c := Color(0.95, 0.82, 0.5) if nm != "" else Color(1.0, 0.55, 0.25)
	return c if lit else Color(c.darkened(0.35), 0.6)


## A base's name on the map and the compass: its own, or "Your camp"; and when no fire there burns, so.
static func base_label(nm: String, lit: bool) -> String:
	var s := nm if nm != "" else "Your camp"
	return s if lit else "%s (fire out)" % s


class Compass extends Control:
	const LABEL_SIZE := 12
	const LABEL_ROWS := [48.0, 65.0]   ## baselines of the two rows of names under the band, a line apart
	const LABEL_PAD := 5.0             ## room kept clear on each side of a name
	var w
	var labels: Array = []   ## the names drawn last, as place_labels gives them (for the HUD check)
	var test_marks: Array = []   ## testing aid: more marks, as [where, colour, size, name]

	func _draw() -> void:
		if w == null or w.player == null or not w.ready_world:
			return
		var wd := size.x
		var cx := wd * 0.5
		var fwd: Vector3 = -w.player.global_transform.basis.z
		var heading := atan2(fwd.x, -fwd.z)
		if w.lost:
			# Lost on the Pale Steppe: the needle wanders
			var tt := Time.get_ticks_msec() * 0.001
			heading += sin(tt * 0.37) * 1.1 + sin(tt * 1.3) * 0.25
		draw_rect(Rect2(0, 18, wd, 1), Color(1, 1, 1, 0.18))
		var discern: bool = w.has_verb(7)
		var lens_k: float = w.power_k("lens")
		if lens_k > 0.0 or discern:
			# The Archivist's Lens: forms near you, as red marks on the band. Discern (the seventh fire):
			# the hidden and the unseen near you
			# How far each sees: the Lens taken up 90 m; a hung Lens 20 m; Discern, the hidden only, 50 m
			var all_reach: float = 90.0 if lens_k >= 1.0 else (20.0 if lens_k > 0.0 else 0.0)
			for e in w.enemies:
				if not is_instance_valid(e) or not e.is_alive():
					continue
				var dv: Vector3 = e.global_position - w.player.global_position
				var hid: bool = e.get("hidden") == true or e.get("kind") == "unseen" or (e.get("_buried") is float and e.get("_buried") > 0.5)
				if dv.length() > maxf(all_reach, 50.0 if discern and hid else 0.0):
					continue
				var dxe := wrapf(atan2(dv.x, -dv.z) - heading, -PI, PI)
				if absf(dxe) <= 1.2:
					var xe := cx + dxe / 1.2 * cx
					draw_rect(Rect2(xe - 2, 12, 4, 13), Color(0.95, 0.25, 0.2, 1.0 - dv.length() / 110.0))
		var font := ThemeDB.fallback_font
		for k in 8:
			var ang := k * TAU / 8.0
			var dx := wrapf(ang - heading, -PI, PI)
			if absf(dx) > 1.2:
				continue
			var x := cx + dx / 1.2 * cx
			var lab: String = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][k]
			draw_string(font, Vector2(x - 8, 14), lab, HORIZONTAL_ALIGNMENT_CENTER, -1, 14 if k % 2 == 0 else 11, Color(0.9, 0.88, 0.8, 0.8 if k % 2 == 0 else 0.45))
		var marks: Array = []
		var q = w.quests.quests.get(w.quests.tracked)
		if q != null:
			var t = w.quests.target_of(q)
			if t != null:
				marks.append([t, Color(0.95, 0.82, 0.5), 7.0])
		for i in w.lit:
			marks.append([w.beacon_nodes[i].pos, Color(1, 0.97, 0.85, 0.6), 4.0])
		if q == null:
			# Nothing tracked: the beacon road still shows the way
			var nb: int = w.next_dark_beacon(w.player.global_position)
			if nb >= 0:
				marks.append([w.beacon_nodes[nb].pos, Color(0.95, 0.5, 0.35, 0.9), 6.0])
		if w.events:
			for id in w.events.active:
				var ev: Dictionary = w.events.active[id]
				marks.append([ev.pos, Color(1.0, 0.85, 0.35), 6.5, w.events.title_of(ev)])
		if w.open_sea and not w.open_sea.ev.is_empty():
			# A sea event under way (WOpenSea), and where the castaways are to be brought
			marks.append([w.open_sea.ev.pos, Color(0.7, 0.9, 1.0), 6.5, WOpenSea.KINDS[w.open_sea.ev.kind].name])
		for wm in w.wanted.marks() + (w.bands.marks() if w.get("bands") else []):
			marks.append([wm[0], Color(0.95, 0.45, 0.35), 6.5, wm[1]])
		for fm in w.festivals.marks():
			marks.append([fm[0], Color(1.0, 0.78, 0.4), 6.5, fm[1]])
		if w.post and not w.post.mark().is_empty():
			var pm: Array = w.post.mark()
			marks.append([pm[0], Color(0.55, 0.72, 0.89), 6.0, pm[1]])   # a Guild Post rider, near (0.50)
		if w.get("unlit_road") and not w.unlit_road.mark().is_empty():
			var um: Array = w.unlit_road.mark()
			marks.append([um[0], Color(0.7, 0.66, 0.8), 6.5, um[1]])   # Mother Ruth, once she has sent for the pilgrim
		if w.get("quiet_choir") and not w.quiet_choir.mark().is_empty():
			var qm: Array = w.quiet_choir.mark()
			marks.append([qm[0], Color(0.72, 0.72, 0.74), 6.5, qm[1]])   # the Quiet Choir's ring, while Ivar is held there
		if w.get("rook_brothers") and not w.rook_brothers.mark().is_empty():
			var rkm: Array = w.rook_brothers.mark()
			marks.append([rkm[0], Color(0.8, 0.74, 0.62), 6.5, rkm[1]])   # the Watcher's ground, on the walk there with the Rooks
		if w.get("long_line") and not w.long_line.mark().is_empty():
			var llm: Array = w.long_line.mark()
			marks.append([llm[0], Color(0.9, 0.62, 0.55), 6.0, llm[1]])   # Orla's Long Line on the road, near
		if w.get("dark_sailers") and not w.dark_sailers.mark().is_empty():
			var dsm: Array = w.dark_sailers.mark()
			marks.append([dsm[0], Color(0.72, 0.76, 0.82), 6.5, dsm[1]])   # the nearest dark light on Edda's chart
		if w.get("wardens") and not w.wardens.mark().is_empty():
			var wdm: Array = w.wardens.mark()
			marks.append([wdm[0], Color(0.85, 0.8, 0.75), 6.5, wdm[1]])   # the gate the Road Wardens walk a cast-out to
		# (0.51.1) The Sweetwater Mariachi are not marked: the town's folk say where they were last seen (WRoadshow.hint)
		if w.towns and not w.towns.caravan_mark().is_empty():
			var cm: Array = w.towns.caravan_mark()
			marks.append([cm[0], Color(0.85, 0.9, 0.55), 6.0, cm[1]])   # the day's caravan, near (0.41)
		if not w.dusk_mark.is_empty():
			marks.append([w.dusk_mark[0], Color(0.95, 0.72, 0.45), 6.5, w.dusk_mark[1]])   # the nearest town, at dusk (0.41)
		for sg in w.signals_now():
			marks.append([sg[0], Color(sg[1].r, sg[1].g, sg[1].b).lightened(0.35), 7.0, "%s's smoke" % Net.name_of(int(sg[2])) if Net.online else "Smoke"])
		for bs in w.bases_on_map():
			marks.append([bs[0], WUI.base_colour(bs[1], bs[2]), 5.5, WUI.base_label(bs[1], bs[2])])   # your bases, named or not (0.51)
		for m in w.map_marks:
			marks.append([m[0] + Vector3(0, w.player.global_position.y, 0), Color(0.6, 0.85, 1.0, 0.95) if not Net.online else Net.color_of(int(m[1])).lightened(0.25), 6.0])
		for k in w.visited:
			marks.append([w.gpos(WPlaces.spos(k)), Color(0.8, 0.6, 0.4, 0.7), 4.0])
		var witness: bool = w.night and w.skills.rank("witness") > 0
		for e in w.enemies:
			if is_instance_valid(e) and e.is_alive() and (e.seen_t > 0.0 or (witness and e.global_position.distance_to(w.player.global_position) < 40.0)):
				marks.append([e.global_position, Color(0.85, 0.25, 0.2, 0.85), 3.5])
		for id in w.avatars:
			var a = w.avatars[id]
			if is_instance_valid(a) and a.visible:
				marks.append([a.global_position, Net.color_of(id).lightened(0.2), 6.0, Net.name_of(id)])
			elif is_instance_valid(a) and a is Companion and a.placed() and Net.players.has(id):
				# Not heard from for a while: kept at the last known spot, faint, until they truly leave
				marks.append([a.global_position, Color(Net.color_of(id).lightened(0.2), 0.45), 5.0, "%s, last seen" % Net.name_of(id)])
		marks.append_array(test_marks)
		var me: Vector3 = w.player.global_position
		var names: Array = []
		for m in marks:
			var p: Vector3 = m[0]
			var d := p - me
			var dist := Vector2(d.x, d.z).length()
			if dist < 6.0:
				continue
			var ang := atan2(d.x, -d.z)
			var dx := wrapf(ang - heading, -PI, PI)
			var x := cx + clampf(dx / 1.2, -1.0, 1.0) * cx
			var r: float = m[2]
			draw_colored_polygon(PackedVector2Array([Vector2(x, 26 - r), Vector2(x + r, 26), Vector2(x, 26 + r), Vector2(x - r, 26)]), m[1])
			# The tracked quest's name comes first, then fellows and events, then the rest, nearest first
			if m.size() > 3:
				names.append([x, "%s  %d m" % [m[3], int(dist)], m[1], 1000000.0 + dist])
			elif r > 5.0:
				names.append([x, "%d m" % int(dist), Color(0.95, 0.85, 0.6, 0.9), (0.0 if r >= 7.0 else 2000000.0) + dist])
		labels = place_labels(names, wd, font)
		for l in labels:
			draw_string(font, Vector2(l[0].position.x + LABEL_PAD, l[3]), l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, l[2])

	## Lays out the names and distances under the band so that none is drawn over another: in order of
	## [x, text, colour, rank] (lowest rank first), each on the first row where it fits; one that fits
	## on neither row is left out (its mark still shows). Returns [rect, text, colour, baseline] in the band's space.
	static func place_labels(items: Array, wd: float, font: Font) -> Array:
		items.sort_custom(func(a, b): return a[3] < b[3])
		var out: Array = []
		# The letters' own height, not the font's line (which can be scaled with the screen)
		var asc := LABEL_SIZE * 0.85
		var h := LABEL_SIZE * 1.15
		for it in items:
			var tw := font.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
			var x0 := clampf(float(it[0]) - tw * 0.5, 0.0, maxf(wd - tw, 0.0))
			for y in LABEL_ROWS:
				var r := Rect2(x0 - LABEL_PAD, y - asc, tw + LABEL_PAD * 2.0, h)
				if out.all(func(o): return not o[0].intersects(r)):
					out.append([r, it[1], it[2], y])
					break
		return out


class MapFrame extends Control:
	var zoom := 1.0

	func _draw() -> void:
		var gold := Color(0.86, 0.80, 0.66)
		draw_rect(Rect2(Vector2.ZERO, size), Color(gold, 0.35), false, 1.0)
		var font := ThemeDB.fallback_font
		# North
		var n := Vector2(size.x - 30, 34)
		draw_colored_polygon(PackedVector2Array([n + Vector2(0, -16), n + Vector2(6, 2), n + Vector2(0, -2), n + Vector2(-6, 2)]), Color(gold, 0.9))
		draw_string(font, n + Vector2(-6, 18), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(gold, 0.9))
		# The scale: the longest round length that fits in about a quarter of the view
		var px_per_m := size.x * zoom / (WIsles.MAP_HALF * 2.0)
		var m := 100.0
		for c in [100.0, 250.0, 500.0, 1000.0, 2000.0, 5000.0]:
			if c * px_per_m <= size.x * 0.28:
				m = c
		var len := m * px_per_m
		var a := Vector2(18, size.y - 22)
		draw_rect(Rect2(a - Vector2(8, 22), Vector2(len + 16, 34)), Color(0, 0, 0, 0.45))
		draw_line(a, a + Vector2(len, 0), Color(gold, 0.9), 2.0)
		draw_line(a + Vector2(0, -5), a + Vector2(0, 5), Color(gold, 0.9), 2.0)
		draw_line(a + Vector2(len, -5), a + Vector2(len, 5), Color(gold, 0.9), 2.0)
		var t := ("%d km" % int(m / 1000.0)) if m >= 1000.0 else ("%d m" % int(m))
		draw_string(font, a + Vector2(0, -8), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(gold, 0.95))
		if Game.using_pad:
			# Where Y marks: a small cross in the middle
			var c := size * 0.5
			for d in [Vector2(1, 0), Vector2(0, 1)]:
				draw_line(c - d * 9.0, c - d * 3.0, Color(0, 0, 0, 0.6), 3.0)
				draw_line(c + d * 3.0, c + d * 9.0, Color(0, 0, 0, 0.6), 3.0)
				draw_line(c - d * 9.0, c - d * 3.0, Color(gold, 0.95), 1.5)
				draw_line(c + d * 3.0, c + d * 9.0, Color(gold, 0.95), 1.5)


class MapDraw extends Control:
	var w
	var zoom := 1.0

	func _to(p: Vector3) -> Vector2:
		return Vector2((p.x + WIsles.MAP_HALF) / (WIsles.MAP_HALF * 2.0), (p.z + WIsles.MAP_HALF) / (WIsles.MAP_HALF * 2.0)) * size

	func _draw() -> void:
		if w == null or w.player == null:
			return
		var font := ThemeDB.fallback_font
		# Far out, only the land, its towns and the fellowship: the rest comes back nearer (WUI.MARKS_ZOOM)
		var near := zoom >= WUI.MARKS_ZOOM
		# A faint grid, one square to a kilometre
		var km := 1000.0 / (WIsles.MAP_HALF * 2.0) * size.x
		if km > 14.0:
			var o := _to(Vector3.ZERO)
			var grid := Color(0.86, 0.80, 0.66, 0.045)
			var x := fposmod(o.x, km)
			while x < size.x:
				draw_rect(Rect2(x - 1.0, 0, 2.0, size.y), grid)
				x += km
			var y := fposmod(o.y, km)
			while y < size.y:
				draw_rect(Rect2(0, y - 1.0, size.x, 2.0), grid)
				y += km
		for il in w.terrain.isles:
			if not w.is_revealed(Vector3(il.c.x, 0, il.c.y)):
				continue
			var ip := _to(Vector3(il.c.x, 0, il.c.y))
			draw_string(font, ip + Vector2(-80, -float(il.r) / (WIsles.MAP_HALF * 2.0) * size.x - 6.0), il.name, HORIZONTAL_ALIGNMENT_CENTER, 160, 15, Color(0.85, 0.9, 0.92, 0.9))
		if near:
			_marks_ground(font)
		for k in WPlaces.SETTLEMENTS:
			var s: Dictionary = WPlaces.SETTLEMENTS[k]
			var p3: Vector3 = w.gpos(WPlaces.spos(k))
			if w.visited.has(k) or w.is_revealed(p3):
				var p := _to(p3)
				# How safe its roads are, as a soft ring of colour: red, amber, green, pale gold
				if w.visited.has(k) and w.staged("standing"):
					var sv: int = w.town_roads.safety_of(k)
					var tint := Game.safety_tint(sv)
					var rad: float = (_to(p3 + Vector3(WTownRoads.SAFETY_REACH, 0, 0)) - p).length()
					draw_circle(p, rad, Color(tint, 0.13))
					draw_arc(p, rad, 0.0, TAU, 48, Color(tint, 0.5), 1.5)
				if s.get("city", false) and zoom >= WUI.CITY_ZOOM and w.city:
					# Close in, the city draws itself (_city): its name over its north wall
					var wr: float = (_to(p3 + Vector3(float(s.radius), 0, 0)) - p).length()
					draw_string(font, p + Vector2(-160, -wr - 30.0), s.name, HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Color(0.95, 0.9, 0.8))
					continue
				draw_circle(p, 6.0, Color(0.85, 0.6, 0.35))
				draw_string(font, p + Vector2(9, 5), s.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.9, 0.8))
		if w.isle_folk:
			# The near isles' few dwellings: smaller than a town, once seen
			for hk in w.isle_folk.at:
				var hp3: Vector3 = w.gpos(w.isle_folk.at[hk])
				if w.visited.has(hk) or w.is_revealed(hp3):
					var hp2 := _to(hp3)
					draw_circle(hp2, 4.0, Color(0.85, 0.65, 0.4))
					draw_string(font, hp2 + Vector2(7, 4), str(WIsleFolk.HAMLETS[hk].name), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.92, 0.86, 0.74))
		if w.city and (w.visited.has("hesk") or w.is_revealed(w.city.c)) and zoom >= WUI.CITY_ZOOM:
			_city(font)
		if near:
			_marks_tasks(font)
		for id in w.avatars:
			var a = w.avatars[id]
			if is_instance_valid(a) and a.visible:
				var ap := _to(a.global_position)
				draw_circle(ap, 7.0, Color(0, 0, 0, 0.7))
				draw_circle(ap, 5.0, Net.color_of(id))
				draw_string(font, ap + Vector2(9, 5), Net.name_of(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Net.color_of(id).lightened(0.3))
			elif is_instance_valid(a) and a is Companion and a.placed() and Net.players.has(id):
				# Gone quiet (a stall, a bad link): an open ring where they were last heard from, until they truly leave
				var ap := _to(a.global_position)
				draw_circle(ap, 7.0, Color(0, 0, 0, 0.5))
				draw_arc(ap, 5.0, 0.0, TAU, 20, Color(Net.color_of(id), 0.75), 1.5)
				draw_string(font, ap + Vector2(9, 5), "%s (last seen)" % Net.name_of(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Net.color_of(id).lightened(0.3), 0.6))
		if near:
			_marks_ours(font)
		var me := _to(w.player.global_position)
		if w.lost:
			# The map cannot find you: only somewhere on the grass
			var lr := (_to(w.player.global_position + Vector3(400, 0, 0)) - me).length()
			var off := Vector2(sin(w.day * 1.7), cos(w.day * 2.3)) * lr * 0.5
			draw_circle(me + off, lr, Color(1, 1, 1, 0.08))
			draw_arc(me + off, lr, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 1.5)
			draw_string(font, me + off + Vector2(-30, 4), "Lost", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.7))
			return
		var f: Vector3 = -w.player.global_transform.basis.z
		var dir := Vector2(f.x, f.z).normalized()
		var side := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([me + dir * 10.0, me - dir * 6.0 + side * 6.0, me - dir * 6.0 - side * 6.0]), Color(1, 1, 1))

	## Saint Hesk's Crossing close in: its walls and streets, and its quarters and attractions by name
	## (WCity.map_spots); the lesser ones only closer still.
	func _city(font: Font) -> void:
		var cc: Vector3 = w.city.c
		var o := _to(cc)
		var ppm: float = (_to(cc + Vector3(100, 0, 0)) - o).length() / 100.0
		var line := Color(0.86, 0.80, 0.66, 0.55)
		draw_arc(o, float(WPlaces.SETTLEMENTS.hesk.radius) * ppm, 0.0, TAU, 96, Color(0.86, 0.80, 0.66, 0.85), 3.0)
		draw_arc(o, WCity.CITADEL * ppm, 0.0, TAU, 64, Color(0.86, 0.80, 0.66, 0.7), 2.0)
		for rs in WCity.RINGS:
			draw_arc(o, float(rs) * ppm, 0.0, TAU, 80, Color(line, 0.3), maxf(1.0, WCity.RING_HALF * 2.0 * ppm))
		draw_line(o + Vector2(0, -float(WPlaces.SETTLEMENTS.hesk.radius) * ppm), o + Vector2(0, float(WPlaces.SETTLEMENTS.hesk.radius) * ppm), Color(line, 0.3), maxf(1.0, WCity.GATE_HALF * 2.0 * ppm))
		# The Sluice's race, tower to pool, in its water's blue
		var race := PackedVector2Array()
		for pt in WSluice.plan():
			race.append(o + (pt[0] as Vector2) * ppm)
		draw_polyline(race, Color(0.45, 0.75, 0.85, 0.9), maxf(2.0, ppm * 1.4))
		var close := zoom >= WUI.CITY_ZOOM2
		for sp in WCity.map_spots(w.flags.has("cl_house")):
			if int(sp[2]) > 1 and not close:
				continue
			var p: Vector2 = o + (sp[0] as Vector2) * ppm
			var col: Color = {"square": Color(0.95, 0.82, 0.5), "sluice": Color(0.55, 0.85, 0.95), "house": Color(1.0, 0.9, 0.55),
				"trade": Color(0.9, 0.7, 0.5), "gate": Color(0.8, 0.76, 0.68)}[sp[3]]
			var rad := 5.0 if int(sp[2]) == 1 else 3.5
			draw_circle(p, rad + 1.5, Color(0, 0, 0, 0.7))
			if sp[3] == "house":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 4), p + Vector2(-5, -1), p + Vector2(0, -6), p + Vector2(5, -1), p + Vector2(5, 4)]), col)
			else:
				draw_circle(p, rad, col)
			var fs := 13 if int(sp[2]) == 1 else 11
			# (outside the wall, the name goes to the left: the gate's own is to the right, just inside)
			var lp := p + Vector2(rad + 4, 4)
			if (sp[0] as Vector2).length() > float(WPlaces.SETTLEMENTS.hesk.radius) + 2.0:
				lp = p + Vector2(-rad - 4 - font.get_string_size(str(sp[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 4)
			draw_string_outline(font, lp, str(sp[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.75))
			draw_string(font, lp, str(sp[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.25))
			if close and sp.size() > 4 and str(sp[4]) != "":
				draw_string_outline(font, p + Vector2(rad + 4, 17), str(sp[4]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0, 0, 0, 0.75))
				draw_string(font, p + Vector2(rad + 4, 17), str(sp[4]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.78, 0.66))

	## Far out these are hidden (WUI.MARKS_ZOOM): ruins and lairs.
	func _marks_ground(font: Font) -> void:
		for r in w.ruins:
			if w.known_ruins.has(r.id) or w.is_revealed(r.pos):
				var p := _to(r.pos)
				draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(0.75, 0.68, 0.58, 0.85))
				if w.known_ruins.has(r.id):
					draw_string(font, p + Vector2(6, 4), r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.8, 0.7, 0.8))
		for l in w.lairs:
			if w.is_revealed(l.pos):
				var p := _to(l.pos)
				var lc := Color(0.85, 0.2, 0.12) if w.lair_ready(l) else Color(0.4, 0.3, 0.28)
				draw_line(p + Vector2(-6, -6), p + Vector2(6, 6), lc, 2.5)
				draw_line(p + Vector2(-6, 6), p + Vector2(6, -6), lc, 2.5)
				draw_circle(p, 3.0, lc)
				draw_string(font, p + Vector2(9, 4), l.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.6, 0.55, 0.9))

	## Far out these are hidden: the sea's places, festivals, notices, beacons, the lights, bed, cat, what you left, your task.
	func _marks_tasks(font: Font) -> void:
		if w.open_sea:
			# The open sea's own (WOpenSea): the Grey Ferry and the sea's rare places, once seen or charted
			for sm in w.open_sea.marks():
				var sp2 := _to(sm[0])
				draw_circle(sp2, 4.0, Color(0.6, 0.8, 0.85))
				draw_string(font, sp2 + Vector2(7, 4), str(sm[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.9, 0.92))
		for fm in w.festivals.marks():
			# The festival today or tomorrow, and a run's next post
			var fp := _to(fm[0])
			var fc := Color(1.0, 0.78, 0.4)
			draw_circle(fp, 7.0, fc)
			draw_string(font, fp + Vector2(10, -6), fm[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, fc.lightened(0.3))
		for wm in w.wanted.marks() + (w.bands.marks() if w.get("bands") else []):
			# A notice taken up (where the named one was seen), or the town owed a mark carried
			var wp := _to(wm[0])
			var wc := Color(0.95, 0.45, 0.35)
			draw_colored_polygon(PackedVector2Array([wp + Vector2(0, -7), wp + Vector2(7, 0), wp + Vector2(0, 7), wp + Vector2(-7, 0)]), wc)
			draw_string(font, wp + Vector2(10, 4), wm[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, wc.lightened(0.3))
		for i in WPlaces.BEACONS.size():
			var p3: Vector3 = w.beacon_nodes[i].pos
			if w.is_revealed(p3) or i in w.lit:
				var p := _to(p3)
				var c := Color(1, 0.97, 0.8) if i in w.lit else Color(0.45, 0.42, 0.4)
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8), p + Vector2(7, 5), p + Vector2(-7, 5)]), c)
		if w.lights:
			# The Lighthouse chain: a lit lane as a gold line over the water, each light as a small tower
			for lane in w.lights.lanes:
				if w.lights.lane_lit(lane):
					var ln: Array = w.lights.lanes[lane]
					draw_dashed_line(_to(Vector3(ln[0].x, 0, ln[0].y)), _to(Vector3(ln[1].x, 0, ln[1].y)), Color(0.95, 0.82, 0.45, 0.8), 2.0, 8.0)
			for i in w.lights.houses.size():
				var hp: Vector3 = w.lights.houses[i].pos
				if w.is_revealed(hp) or w.lights.lit(i):
					var p := _to(hp)
					var hc := Color(1.0, 0.9, 0.55) if w.lights.lit(i) else Color(0.5, 0.48, 0.45)
					draw_rect(Rect2(p + Vector2(-2.5, -7), Vector2(5, 10)), hc)
					draw_circle(p + Vector2(0, -8), 3.0, hc)
			if w.lights.kelp != Vector3.INF and w.is_revealed(w.lights.kelp):
				var kp := _to(w.lights.kelp)
				var kr: float = (_to(w.lights.kelp + Vector3(WLights.KELP_R, 0, 0)) - kp).length()
				draw_circle(kp, kr, Color(0.25, 0.4, 0.2, 0.35))
				draw_string(font, kp + Vector2(-40, 4), "Kelp Forest", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.85, 0.65))
		if w.bedroll is Vector3:
			var p := _to(w.bedroll)
			draw_line(p - Vector2(5, 0), p + Vector2(5, 0), Color(0.6, 0.85, 1.0), 2.0)
			draw_line(p - Vector2(0, 5), p + Vector2(0, 5), Color(0.6, 0.85, 1.0), 2.0)
		if w.cat and not w.cat.ridden:
			# Your cat: a little head with two ears, and its name
			var p := _to(w.cat.global_position)
			var cc := Color(0.98, 0.8, 0.45)
			draw_circle(p, 5.5, cc)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -2), p + Vector2(-4, -9), p + Vector2(-1, -4)]), cc)
			draw_colored_polygon(PackedVector2Array([p + Vector2(5, -2), p + Vector2(4, -9), p + Vector2(1, -4)]), cc)
			draw_string(font, p + Vector2(9, 5), w.cat.cat_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cc)
		for sid in w.satchels:
			if w.satchels[sid].grave:
				var p := _to(w.satchels[sid].pos)
				draw_line(p - Vector2(5, 5), p + Vector2(5, 5), Color(0.7, 0.8, 1.0), 2.0)
				draw_line(p + Vector2(-5, 5), p + Vector2(5, -5), Color(0.7, 0.8, 1.0), 2.0)
		var q = w.quests.quests.get(w.quests.tracked)
		if q != null:
			var t = w.quests.target_of(q)
			if t != null:
				var p := _to(t)
				var pulse := 7.0 + sin(Time.get_ticks_msec() * 0.006) * 2.0
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -pulse), p + Vector2(pulse, 0), p + Vector2(0, pulse), p + Vector2(-pulse, 0)]), Color(0.95, 0.82, 0.5))

	## Far out these are hidden: bases, signals and marked spots.
	func _marks_ours(font: Font) -> void:
		for bs in w.bases_on_map():
			# The fellowship's bases (0.51): a little house with its fire in the door, ember for a camp, gold for a
			# named place; faint while no fire there burns
			var bp := _to(bs[0])
			var bc: Color = WUI.base_colour(bs[1], bs[2])
			var outline := PackedVector2Array([bp + Vector2(-8, 7), bp + Vector2(-8, -1), bp + Vector2(0, -9), bp + Vector2(8, -1), bp + Vector2(8, 7)])
			draw_colored_polygon(outline, Color(0, 0, 0, 0.75))
			draw_colored_polygon(PackedVector2Array([bp + Vector2(-6, 5.5), bp + Vector2(-6, -0.5), bp + Vector2(0, -6.5), bp + Vector2(6, -0.5), bp + Vector2(6, 5.5)]), bc)
			draw_rect(Rect2(bp + Vector2(-2, 1), Vector2(4, 4.5)), Color(1.0, 0.92, 0.6) if bs[2] else Color(0.12, 0.1, 0.09))
			draw_string(font, bp + Vector2(11, 5), WUI.base_label(bs[1], bs[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(bc.lightened(0.3), bc.a))
		for sg in w.signals_now():
			var sp := _to(sg[0])
			draw_circle(sp, 8.0, Color(0, 0, 0, 0.6))
			draw_circle(sp, 6.0, Color(sg[1].r, sg[1].g, sg[1].b).lightened(0.35))
		for m in w.map_marks:
			var mp := _to(m[0])
			var mc: Color = Net.color_of(int(m[1])).lightened(0.2) if Net.online else Color(0.95, 0.82, 0.5)
			draw_line(mp, mp + Vector2(0, -16), Color(0, 0, 0, 0.7), 3.0)
			draw_line(mp, mp + Vector2(0, -16), Color(0.95, 0.92, 0.85), 1.5)
			draw_colored_polygon(PackedVector2Array([mp + Vector2(0, -16), mp + Vector2(11, -12), mp + Vector2(0, -8)]), mc)
			draw_circle(mp, 2.5, Color(0.95, 0.92, 0.85))
			var dist := int(Vector2(m[0].x - w.player.global_position.x, m[0].z - w.player.global_position.z).length())
			draw_string(font, mp + Vector2(13, -6), "%d m" % dist, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.92, 0.85, 0.9))
