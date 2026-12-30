extends PanelContainer
## The shooting range's desk (levels/range.gd): arms, what is over the ears, foes to set out, the targets, and
## the gun in hand's drop card. The range waits while it is open.

const RangeLevel := preload("res://levels/range.gd")
const DISTANCES := [10, 25, 50, 100, 200, 400]
const WALK_TO := [100, 200, 300, 500, 700, 1000]

var site: Node   ## the range
var hud
var _body: VBoxContainer


const HANDS := [["Green (3)", 3], ["Practised (8)", 8], ["Trained (12)", 12], ["Master (18)", 18]]   ## (P2) Marksman ranks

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
	match page:
		"arms":
			_arms_page()
		"history":
			_history_page()
		_:
			_main_page()
	var sp := Control.new()
	sp.custom_minimum_size.y = 10
	_body.add_child(sp)
	var row := _row()
	row.alignment = FlowContainer.ALIGNMENT_END
	if page != "main":
		row.add_child(_btn("Back to the desk", func(): page = "main"; _rebuild(), 22, hud.PALE))
	var close := _btn("Close (Esc)", queue_free, 26, hud.GOLD)
	row.add_child(close)
	close.grab_focus.call_deferred()


func _title(text: String) -> void:
	var t: Label = hud._label(text, 44, hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	t.add_theme_font_override("font", hud.title_font)
	_body.add_child(t)


func _main_page() -> void:
	_title("Range desk")
	_body.add_child(_note("Every gun, part, blade and throw is here to try, and none runs dry."))

	_head("Arms")
	var row := _row()
	row.add_child(_btn("Arms and parts", func(): page = "arms"; _rebuild(), 20, hud.PALE))
	row.add_child(_btn("Hit history (%d)" % site.history.size(), func(): page = "history"; _rebuild(), 20, hud.PALE))
	_card()

	_head("Hand")
	row = _row()
	for h in HANDS:
		var r: int = h[1]
		row.add_child(_pick(h[0], site.hand == r, func(): site.set_hand(r); _rebuild()))
	_body.add_child(_note("How steady the shooter is: a new pilgrim starts green with pistols and shotguns (rank 3)."))

	_head("Hearing")
	row = _row()
	var on := str(Game.arms_now().get("wear", {}).get("ears", ""))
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



# ---- The arms page: the bar's three guns, their parts, and the blade, throw and kit ----

func _arms_page() -> void:
	var a: Dictionary = Game.range_arms
	_title("Arms")
	_body.add_child(_note("Choose a place on the bar, then the gun for it and its parts. Keys 1, 2 and 3 take them up, 4 the blade."))
	var row := _row()
	for pl in PLACES:
		var place: String = pl[0]
		var g := str(a.get(place, ""))
		var nm: String = ArmsDB.GUNS[g].name if ArmsDB.GUNS.has(g) else "none"
		row.add_child(_pick("%s  %s: %s" % [pl[2], pl[1], nm], _place == place, func(): _place = place; _rebuild()))
	# The guns that fit the chosen place
	_head(_place_name())
	row = _row()
	var want := "secondary" if _place == "secondary" else "primary"
	if _place == "primary2":
		row.add_child(_pick("None", str(a.primary2) == "", func(): a.primary2 = ""; _changed()))
	for g in ArmsDB.GUNS:
		if str(ArmsDB.GUNS[g].slot) != want:
			continue
		var gun: String = g
		row.add_child(_pick(ArmsDB.GUNS[g].name, str(a.get(_place, "")) == g, func(): _carry(gun)))
	var held := str(a.get(_place, ""))
	if not ArmsDB.GUNS.has(held):
		return
	_figures(held)
	# Its parts, slot by slot
	var by := {}
	for m in WArms.mounts_for(held):
		var sl := str(ArmsDB.ATTACHMENTS[m].slot)
		if not by.has(sl):
			by[sl] = []
		by[sl].append(m)
	var on: Array = a.mounts.get(held, [])
	for sl in ArmsDB.SLOT_NAMES:
		if not by.has(sl):
			continue
		row = _row()
		var lab := _note(ArmsDB.SLOT_NAMES[sl])
		lab.custom_minimum_size.x = 110
		row.add_child(lab)
		var slot: String = sl
		var none := true
		for m in by[sl]:
			if m in on:
				none = false
		row.add_child(_pick("None", none, func(): _fit(held, slot, "")))
		for m in by[sl]:
			var part: String = m
			var b := _pick(ArmsDB.ATTACHMENTS[m].name, m in on, func(): _fit(held, slot, part))
			b.tooltip_text = str(ArmsDB.ATTACHMENTS[m].get("text", ""))
			row.add_child(b)
	_head("Blade, throw and kit")
	for kk in [["melee", "Blade", ArmsDB.MELEE], ["grenade", "Throw", ArmsDB.GRENADES], ["gadget", "Kit", ArmsDB.GADGETS]]:
		row = _row()
		var lab := _note(kk[1])
		lab.custom_minimum_size.x = 110
		row.add_child(lab)
		var key: String = kk[0]
		for id in kk[2]:
			var it: String = id
			row.add_child(_pick(kk[2][id].name, str(a.get(key, "")) == id, func(): a[key] = it; _changed()))


const PLACES := [["primary", "Long gun", "1"], ["primary2", "Second long gun", "2"], ["secondary", "Side arm", "3"]]
var _place := "primary"
var arms_changed := false   ## the arms were changed here: the range takes them up again when the desk closes
var page := "main"


func _place_name() -> String:
	for pl in PLACES:
		if pl[0] == _place:
			return pl[1]
	return ""


func _carry(g: String) -> void:
	WArms.carry(Game.range_arms, g, _place)   # (a long gun already in the other long place trades places)
	_changed()


## Fits part m to gun g in its slot (one to a slot), or with m "" takes off what is there.
func _fit(g: String, slot: String, m: String) -> void:
	var a: Dictionary = Game.range_arms
	var on: Array = (a.mounts.get(g, []) as Array).filter(func(x): return str(ArmsDB.ATTACHMENTS[x].slot) != slot)
	if m != "":
		on.append(m)
	if on.is_empty():
		a.mounts.erase(g)
	else:
		a.mounts[g] = on
	_changed()


func _changed() -> void:
	arms_changed = true
	_rebuild()


## What gun g does as it is fitted: its round, how fast it leaves, its harm, rate and magazine.
func _figures(g: String) -> void:
	var sp: Dictionary = Arms.spec_with(g, Game.gun_mods(g))
	var bits: Array = []
	var row := Calibres.row(g)
	if row.has("round"):
		bits.append(str(row.round))
		bits.append("leaves at %d m/s" % int(Calibres.speed(g, Game.mounts_of(g))))
	bits.append("harm %.0f%s" % [float(sp.dmg), (" x %d" % int(sp.pellets)) if int(sp.pellets) > 1 else ""])
	if float(sp.rate) > 0.0:
		bits.append("%d a minute" % int(60.0 / float(sp.rate)))
	bits.append("%d in the magazine" % Arms.mag_of(g))
	var md := WArms.mods_text(Game.gun_mods(g))
	if md != "":
		bits.append(md)
	var l: Label = hud._label("   ·   ".join(bits), 16, hud.PALE, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1200
	_body.add_child(l)
	var tx := _note(str(ArmsDB.GUNS[g].get("text", "")))
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size.x = 1200
	_body.add_child(tx)


# ---- The hit history ----

func _history_page() -> void:
	_title("Hit history")
	var h: Array = site.history
	var shots: int = site.shots
	_body.add_child(_note("%d shots, %d struck something%s. Newest first; the last %d are kept." % [shots, site.hits_n,
		(" (%d%%)" % int(round(100.0 * minf(site.hits_n, shots) / shots))) if shots > 0 else "", RangeLevel.HISTORY_N]))
	var row := _row()
	row.add_child(_btn("Clear the history", func(): site.clear_history(); _rebuild(), 18, hud.PALE))
	if h.is_empty():
		_body.add_child(_note("Nothing hit yet."))
		return
	for e in h:
		var l: Label = hud._label(str(e.get("said", "")), 15, Color(0.85, 0.42, 0.36) if e.what == "foe" else hud.PALE, HORIZONTAL_ALIGNMENT_LEFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 1200
		_body.add_child(l)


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
