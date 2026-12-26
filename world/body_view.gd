class_name WBodyView
extends Control
## The body's page of the pack: the pilgrim's figure drawn plain, each hurt place lit by how bad it is; beside it every
## wound, what it does, and what treats it, to be chosen; and what lies in the first aid kit. (WWounds)

const WHOLE := Color(0.42, 0.40, 0.36)
const TINT := {"heavy": Color(0.82, 0.18, 0.13), "chest": Color(0.86, 0.38, 0.2), "break": Color(0.88, 0.62, 0.26),
	"light": Color(0.72, 0.36, 0.3), "knock": Color(0.6, 0.56, 0.72), "set": Color(0.62, 0.68, 0.46)}
const RANK := ["heavy", "chest", "break", "light", "knock", "set"]

var tints := {}   ## place -> its colour


static func make(wo: WWounds) -> WBodyView:
	var v := WBodyView.new()
	v.custom_minimum_size = Vector2(230, 400)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var worst := {}
	for k in wo.open:
		var kind := WWounds.kind_of(k)
		if kind == "break" and float(wo.open[k]) > 0.0:
			kind = "set"
		var at := WWounds.place_of(k)
		if not worst.has(at) or RANK.find(kind) < RANK.find(worst[at]):
			worst[at] = kind
	for at in worst:
		v.tints[at] = TINT[worst[at]]
	return v


func _draw() -> void:
	var s := minf(size.x / 230.0, size.y / 400.0)
	var o := Vector2(size.x * 0.5, 0.0)
	var col := func(at: String) -> Color: return tints.get(at, WHOLE)
	var limb := func(a: Vector2, b: Vector2, wd: float, c: Color) -> void:
		draw_line(o + a * s, o + b * s, c, wd * s, true)
		draw_circle(o + a * s, wd * 0.5 * s, c)
		draw_circle(o + b * s, wd * 0.5 * s, c)
	draw_circle(o + Vector2(0, 40) * s, 27.0 * s, col.call("head"))
	limb.call(Vector2(0, 62), Vector2(0, 80), 18.0, col.call("head"))
	# Both arms and both legs are drawn hurt alike: a wound is on "an arm", not on the left one
	limb.call(Vector2(-54, 104), Vector2(-68, 160), 21.0, col.call("arm"))
	limb.call(Vector2(-68, 160), Vector2(-74, 214), 18.0, WHOLE)
	limb.call(Vector2(54, 104), Vector2(68, 160), 21.0, WHOLE)
	limb.call(Vector2(68, 160), Vector2(74, 214), 18.0, WHOLE)
	limb.call(Vector2(-20, 216), Vector2(-25, 294), 28.0, WHOLE)
	limb.call(Vector2(-25, 294), Vector2(-28, 372), 22.0, WHOLE)
	limb.call(Vector2(20, 216), Vector2(25, 294), 28.0, col.call("leg"))
	limb.call(Vector2(25, 294), Vector2(28, 372), 22.0, WHOLE)
	var trunk := PackedVector2Array()
	for p in [[-46, 88], [46, 88], [40, 150], [34, 216], [-34, 216], [-40, 150]]:
		trunk.append(o + Vector2(p[0], p[1]) * s)
	draw_colored_polygon(trunk, col.call("trunk"))


## The page itself, drawn into the open pack (WUI._draw_pack, tab "body").
static func draw_page(ui: WUI) -> void:
	var w = ui.w
	var wo: WWounds = w.wounds
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 24)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ui._body.add_child(split)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 300
	left.add_theme_constant_override("separation", 10)
	split.add_child(left)
	var fig := make(wo)
	fig.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(fig)
	var side := ui._side_panel(split)
	side.add_child(ui._label("Wounds", 22, WUI.GOLD))
	if wo.open.is_empty():
		side.add_child(ui._label("You have no open wound.", 17, WUI.DIM))
	var wanting := wo.wanting()
	var keys: Array = wanting + wo.open.keys().filter(func(k): return not k in wanting)
	for k in keys:
		var kind := WWounds.kind_of(k)
		side.add_child(ui._label(wo.title(k), 18, TINT["set" if kind == "break" and float(wo.open[k]) > 0.0 else kind].lightened(0.2)))
		side.add_child(ui._wrap(wo.does(k), 15, WUI.DIM, 520))
		if not k in wanting:
			continue
		var ways := WWounds.care_of(k, Game.simple_wounds)
		var c := wo._ready_way(ways)
		var key: String = k
		if c.is_empty():
			side.add_child(ui._wrap("Needs %s." % WWounds.need_text(WWounds._ids(ways)), 15, WUI.HURT, 520))
		else:
			side.add_child(ui._action("Treat it with %s" % Items.iname(c[0]), func(): _treat(ui, key)))
	if not wanting.is_empty():
		side.add_child(ui._wrap("Out in the waste, hold [%s] to treat the worst wound. A blow or a sprint breaks it off." % WWounds.key(), 15, WUI.DIM, 520))
	side.add_child(ui._gap(8))
	if w.inv.has_kit() or not w.inv.kit.is_empty():
		side.add_child(ui._label("First aid kit   %d of %d" % [w.inv.kit_count(), Inventory.KIT_ROOM], 18, WUI.GOLD))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		for id in w.inv.kit:
			row.add_child(_kit_tile(ui, id, int(w.inv.kit[id])))
		side.add_child(row)
		side.add_child(ui._wrap("It keeps bandages, tourniquets, ash-moss, splints and wax patches out of your pack." if w.inv.kit.is_empty()
			else "Click a thing to move it to your pack.", 15, WUI.DIM, 520))
	else:
		side.add_child(ui._wrap("A first aid kit keeps twelve small things for wounds in one place in your pack. Healers sell them, and one can be made.", 15, WUI.DIM, 520))
	ui._char_falls(side)


## Shuts the pack and begins on the chosen wound, both hands free.
static func _treat(ui: WUI, k: String) -> void:
	var w = ui.w
	ui.close_all()
	w.wounds.chosen = k
	w.wounds.begin(k, true)


static func _kit_tile(ui: WUI, id: String, n: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(72, 72)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "%s\n%s" % [Items.iname(id), Items.info(id).text]
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.1 if st == "hover" else 0.035)
		sb.border_color = Color(Items.info(id).color, 0.35)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override(st, sb)
	var gl := WGlyph.make(id, 54, false)
	gl.position = Vector2(9, 6)
	gl.size = Vector2(54, 54)
	b.add_child(gl)
	var cnt := ui._label(str(n), 15, WUI.PALE)
	cnt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cnt.offset_left = -40
	cnt.offset_top = -24
	cnt.offset_right = -6
	cnt.offset_bottom = -3
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_child(cnt)
	b.pressed.connect(func():
		if not ui.w.inv.kit_out(id):
			ui.w.hud.notify("There is no room in your pack.")
		ui._redraw())
	return b
