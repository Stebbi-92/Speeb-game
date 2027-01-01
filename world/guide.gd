class_name WGuide
extends Control
## The first steps in the waste: one short task at a time, each done by doing it. Shown to a new
## survivor until the last step, and kept with the character. Turned off in Settings.

var w
var step := -1          ## which step is shown; -1 when the guide is done or was never wanted
var _from := Vector3.ZERO
var _base := 0
var _t := 0.0
var _seen := {}         ## things that happened: make, build, settlement, step_main, map, dawn
var _head: Label
var _text: Label
var _box: PanelContainer

## [id, what to do]. Keys are written as {action}.
const STEPS := [
	["walk", "Walk with {move_forward} {move_left} {move_back} {move_right}. Look around with the mouse."],
	["dodge", "Press {dash} to dodge. When an enemy's head swells and glows, it is about to attack: step aside."],
	["gather", "Hold {interact} at a dead tree or a rock to gather wood and stone."],
	["pack", "Open your pack with {pack}."],
	["make", "In your pack, open Make and make a bandage."],
	["build", "Press {build} to build. Place a campfire: you can rest by it, and it keeps the dark back."],
	["town", "Follow the gold diamond on the compass to Cinderwick."],
	["talk", "Speak with the elder of Cinderwick ({interact})."],
	["map", "Open the map with {map}. Right click marks a spot."],
	["journal", "Open the journal with {journal}. Its top row always shows what to do next."],
	["night", "Live through the night. Rest by a fire or a bedroll to sleep through it."],
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(36, 142)
	size = Vector2(440, 90)
	_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.045, 0.04, 0.55)
	sb.border_color = Color(0.86, 0.80, 0.66, 0.7)
	sb.border_width_left = 3
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	_box.add_theme_stylebox_override("panel", sb)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.custom_minimum_size.x = 440
	add_child(_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(v)
	_head = _lab(15, Color(0.86, 0.80, 0.66))
	v.add_child(_head)
	_text = _lab(19, Color(0.93, 0.92, 0.88))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 410
	v.add_child(_text)
	visible = false


func _lab(px: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func begin(at: int) -> void:
	step = at
	_seen.clear()
	_base = -1
	_enter()


func event(kind: String) -> void:
	_seen[kind] = int(_seen.get(kind, 0)) + 1


func _enter() -> void:
	if step < 0 or step >= STEPS.size() or not Game.guide:
		visible = false
		return
	_from = Vector3.INF
	_head.text = "First steps   %d of %d" % [step + 1, STEPS.size()]
	_text.text = _keys(STEPS[step][1])
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)


var _pad_shown := false
var _dodge_later := false   ## the dodge step came with no foe about: it is taught when the first one comes near


func _keys(t: String) -> String:
	_pad_shown = Game.using_pad
	if Game.using_pad and t.begins_with("Walk with {move_forward}"):
		return "Walk with the left stick. Look around with the right stick."
	if Game.using_pad:
		t = t.replace("Right click marks a spot.", "[Y] marks the spot in its middle.")   # (the map on a pad: wui.gd)
	var re := RegEx.create_from_string("\\{([a-z_]+)\\}")
	for m in re.search_all(t):
		t = t.replace(m.get_string(0), "[%s]" % Game.key_text(m.get_string(1)))
	return t


func _done() -> bool:
	match STEPS[step][0]:
		"walk":
			return Vector2(w.player.global_position.x - _from.x, w.player.global_position.z - _from.z).length() > 12.0
		"dodge":
			if _seen.has("dodge"):
				return true
			if _foe_near(45.0):
				return false
			_dodge_later = true   # nothing to dodge yet: taught when a foe first comes near
			return true
		"gather":
			# two pulls at a tree or rock, even if the wood went into a fire before this step came up
			return int(_seen.get("gather", 0)) >= 2 or w.inv.count("wood") + w.inv.count("stone") >= _base + 5
		"pack":
			return _seen.has("pack")
		"make":
			return _seen.has("make")
		"build":
			return _seen.has("build")
		"town":
			return w.visited.has("cinderwick") or _seen.has("settlement")
		"talk":
			return w.quests.main_stage() > 0 or _seen.has("step_main")
		"map":
			return _seen.has("map")
		"journal":
			return _seen.has("journal")
		"night":
			return _seen.has("dawn")
	return true


var _more_h := 0.0   ## how tall the quest card's lower lines were when they were folded away


## Sits under the quest card, as wide as it, however many lines the quest takes. When the two would
## reach down into the rows at the lower left, the quest card folds to its name and step; its other
## lines (how far, how many more) are still in the journal, and come back when there is room.
func follow_quest() -> void:
	var q: Control = w.hud._quest
	var more: Label = w.hud._quest_more
	var floor_y: float = get_viewport_rect().size.y + (w.ui.left_top if w.ui != null else -64.0) - 8.0
	var gh: float = _box.get_combined_minimum_size().y
	if visible and q.visible and more.visible and q.position.y + q.size.y + 14.0 + gh > floor_y:
		_more_h = more.size.y + 1.0
		more.visible = false
		q.reset_size()
	elif more.text != "" and not more.visible and (not visible or not q.visible \
			or q.position.y + q.size.y + _more_h + 14.0 + gh <= floor_y):
		more.visible = true
		q.reset_size()
	position.y = maxf(142.0, q.position.y + q.get_combined_minimum_size().y + 14.0) if q.visible else 142.0
	_box.custom_minimum_size.x = q.size.x + 6.0
	_text.custom_minimum_size.x = q.size.x - 24.0
	_box.size.x = 0.0


func _process(delta: float) -> void:
	if visible and step >= 0 and step < STEPS.size() and _pad_shown != Game.using_pad:
		_text.text = _keys(STEPS[step][1])   # a controller picked up, or put down: the words follow it
	if step < 0 or w == null or w.player == null:
		if w != null and w.player != null and Game.guide:
			_teach_dodge()
		return
	if not Game.guide:
		visible = false
		return
	if not visible:
		_enter()
	follow_quest()
	_teach_dodge()
	# A dodge lasts less than a check's wait, so the key is watched every frame
	# Done early still counts: a step already done when it comes up is passed at once
	if w.player.dodge_t > 0.0 or Input.is_action_just_pressed("dash"):
		_seen["dodge"] = true
	if w.ui != null and w.ui._panel_name in ["pack", "map", "journal"]:
		_seen[w.ui._panel_name] = true
	# Kept out of the way of open screens
	_box.visible = w.ui == null or not w.ui.is_open() or STEPS[step][0] in ["make", "pack"]
	_t -= delta
	if _t > 0.0:
		return
	if _base < 0:   # what was carried when the guide began: wood and stone gathered since count
		_base = w.inv.count("wood") + w.inv.count("stone")
	if _from == Vector3.INF:
		_from = w.player.global_position
		return
	_t = 0.4
	if _done():
		w.sfx("tick", -4, null, 1.4)
		step += 1
		if step >= STEPS.size():
			step = -1
			visible = false
			w.hud.notify("That is the way of it. Open your journal (%s) whenever you wonder what to do next: it always shows three goals." % Game.key_text("journal"))
		else:
			_enter()
		w.autosave_soon(5.0)


func _foe_near(r: float) -> bool:
	var p: Vector3 = w.player.global_position
	for e in w.enemies:
		if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(p) < r:
			return true
	return false


## The dodge, put off for want of a foe, said once the first one comes near.
func _teach_dodge() -> void:
	if _dodge_later and _foe_near(30.0):
		_dodge_later = false
		w.hud.say(_keys(STEPS[1][1]), 7.0)
