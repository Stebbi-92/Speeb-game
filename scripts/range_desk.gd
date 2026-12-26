extends PanelContainer
## The shooting range's desk (levels/range.gd): arms, what is over the ears, foes to set out, the targets, and
## the gun in hand's drop card. The range waits while it is open.

const RangeLevel := preload("res://levels/range.gd")
const DISTANCES := [10, 25, 50, 100, 200, 400]
const WALK_TO := [100, 200, 300, 500, 700, 1000]

var site: Node   ## the range
var hud
var _body: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.035, 0.9)
	sb.set_content_margin_all(36)
	add_theme_stylebox_override("panel", sb)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_body = VBoxContainer.new()
	_body.custom_minimum_size = Vector2(1240, 0)
	_body.add_theme_constant_override("separation", 6)
	center.add_child(_body)
	_rebuild()


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()


func _rebuild() -> void:
	for c in _body.get_children():
		c.queue_free()
	var t: Label = hud._label("Range desk", 44, hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	t.add_theme_font_override("font", hud.title_font)
	_body.add_child(t)
	_body.add_child(_note("Every gun and part is here to try, and none runs dry. Hits are told in the log at the top right."))

	_head("Arms")
	var row := _row()
	row.add_child(_btn("Choose arms and parts", func(): queue_free(); site._choose_arms(), 20, hud.PALE))
	_card()

	_head("Hearing")
	row = _row()
	var on := str(Game.loadout.get("wear", {}).get("ears", ""))
	row.add_child(_pick("Bare ears", on == "", func(): site.wear_ears(""); _rebuild()))
	for id in WArms.WEAR:
		if str(WArms.WEAR[id].get("slot", "")) == "ears":
			var i: String = id
			row.add_child(_pick(WArms.WEAR[id].name, on == id, func(): site.wear_ears(i); _rebuild()))

	_head("Foes")
	row = _row()
	row.add_child(_note("Set out at"))
	for d in DISTANCES:
		var dd := float(d)
		row.add_child(_pick("%d m" % d, is_equal_approx(site.foe_dist, dd), func(): site.foe_dist = dd; _rebuild()))
	row = _row()
	row.add_child(_pick("Hold still", site.combat_frozen, func(): site.combat_frozen = true; _rebuild()))
	row.add_child(_pick("Move and fight", not site.combat_frozen, func(): site.combat_frozen = false; _rebuild()))
	row.add_child(_note("   "))
	row.add_child(_pick("Cannot hurt you", not site.foes_hurt, func(): site.let_foes_hurt(false); _rebuild()))
	row.add_child(_pick("Can hurt you", site.foes_hurt, func(): site.let_foes_hurt(true); _rebuild()))
	_foes("The Unlit (bandits)", RangeLevel.BANDITS)
	_foes("Lesser forms", RangeLevel.FORMS)
	row = _row()
	row.add_child(_btn("Take every foe off the range", func(): site.clear_foes(), 18, hud.PALE))

	_head("The range")
	row = _row()
	row.add_child(_btn("Paint over the targets", func(): site.clean_targets(), 18, hud.PALE))
	row.add_child(_note("   Walk out to"))
	for d in WALK_TO:
		var dd := float(d)
		row.add_child(_btn("%d m" % d, func(): queue_free(); site.go_to_row(dd), 18, hud.PALE))
	row.add_child(_btn("The firing line", func(): queue_free(); site.back_to_line(), 18, hud.PALE))

	var sp := Control.new()
	sp.custom_minimum_size.y = 10
	_body.add_child(sp)
	var close := _btn("Close (Esc)", queue_free, 26, hud.GOLD)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_body.add_child(close)
	close.grab_focus.call_deferred()


## The gun in hand's drop card: how far below the line of the sights it lands at each row.
func _card() -> void:
	var card: Array = site.drop_card()
	if card.is_empty():
		_body.add_child(_note("The arm in hand has no drop card."))
		return
	var g: String = site.player.weapon.gun()
	var zero := float(Calibres.ZERO.get(g, Calibres.ZERO.get(ArmsDB.look(g), 0.0)))
	_body.add_child(_note("%s, %s, zeroed at %d m. Hold over by the drop:" % [ArmsDB.GUNS[g].name, str(Calibres.row(g).get("round", "")), int(zero)]))
	var grid := GridContainer.new()
	grid.columns = card.size() + 1
	grid.add_theme_constant_override("h_separation", 18)
	_body.add_child(grid)
	var heads := ["metres", "drop", "mrad", "flight", "speed"]
	for r in 5:
		grid.add_child(_cell(heads[r], hud.GOLD))
		for c in card:
			var x: Array = c
			var s: String
			if x.size() == 1:
				grid.add_child(_cell("spent" if r == 1 else "", hud.DIM) if r > 0 else _cell("%d" % int(x[0]), hud.PALE))
				continue
			match r:
				0: s = "%d" % int(x[0])
				1: s = ("%.0f cm" % x[1]) if absf(x[1]) < 100.0 else ("%.1f m" % (x[1] / 100.0))
				2: s = "%.1f" % x[2]
				3: s = "%.2f s" % x[3]
				4: s = "%.0f" % x[4]
			grid.add_child(_cell(s, hud.PALE))


func _foes(title: String, kinds: Array) -> void:
	var row := _row()
	row.add_child(_note(title))
	for k in kinds:
		var kind: String = k
		var nm := str(LesserSpeeb.KINDS.get(kind, {}).get("name", kind))
		row.add_child(_btn(nm, func(): site.set_out(kind), 16, hud.PALE))


func _head(text: String) -> void:
	var l: Label = hud._label(text, 22, hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	l.add_theme_font_override("font", hud.title_font)
	_body.add_child(l)


func _row() -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 6)
	r.add_theme_constant_override("v_separation", 2)
	_body.add_child(r)
	return r


func _note(text: String) -> Label:
	return hud._label(text, 16, hud.DIM, HORIZONTAL_ALIGNMENT_LEFT)


func _cell(text: String, col: Color) -> Label:
	return hud._label(text, 15, col, HORIZONTAL_ALIGNMENT_RIGHT)


func _pick(text: String, chosen: bool, cb: Callable) -> Button:
	return _btn(("◆ " if chosen else "") + text, cb, 17, hud.GOLD if chosen else hud.PALE)


func _btn(text: String, cb: Callable, size := 18, color: Color = Color(0.93, 0.92, 0.88)) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_hover_color", hud.GOLD)
	b.pressed.connect(cb)
	return b
