extends Control
## The shooting range's hit board (levels/range.gd), at the top right: the last hit drawn as a spotter would see
## it (the target's face with every round on it, the newest ringed; or where a foe was struck), a few short
## lines on what it did, and under it the last hits, one line each. It dims when nothing has been hit a while.
## The whole history is on the range desk.

const W := 400.0
const PIC := 150.0
const ROWS := 6
const GOLD := Color(0.86, 0.80, 0.66)
const PALE := Color(0.93, 0.92, 0.88)
const DIM := Color(0.62, 0.60, 0.56)
const STEEL := Color(0.80, 0.82, 0.85)
const WOOD := Color(0.78, 0.62, 0.40)
const FOE := Color(0.85, 0.42, 0.36)
const NEW := Color(1.0, 0.36, 0.22)

var site: Node          ## the range
var font: Font
var _quiet := 99.0      ## seconds since the last hit


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -W - 24.0
	offset_right = -24.0
	offset_top = 96.0
	offset_bottom = 96.0 + PIC + 60.0 + ROWS * 20.0
	font = ThemeDB.fallback_font
	var f = load("res://assets/fonts/Marcellus-Regular.ttf")
	if f:
		font = f


func hit() -> void:
	_quiet = 0.0
	modulate.a = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	_quiet += delta
	var to := 1.0 if _quiet < 8.0 else 0.4
	if not is_equal_approx(modulate.a, to):
		modulate.a = move_toward(modulate.a, to, delta * 0.8)


func _draw() -> void:
	var h: Array = site.history
	var shots: int = site.shots
	var hits: int = site.hits_n
	var body_h := PIC + 34 + ROWS * 20
	draw_rect(Rect2(0, 0, W, body_h + 16), Color(0.02, 0.02, 0.02, 0.6))
	var pct := "" if shots == 0 else "   %d%%" % int(round(100.0 * minf(hits, shots) / shots))
	_text(Vector2(10, 18), "Shots %d   Hits %d%s" % [shots, hits, pct], 14, GOLD)
	_text(Vector2(W - 10, 18), site.head_text(), 12, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	if h.is_empty():
		_text(Vector2(10, 50), "Hits show here.", 15, DIM)
		return
	var e: Dictionary = h[0]
	var pic := Rect2(10, 28, PIC, PIC)
	draw_rect(pic, Color(0.42, 0.47, 0.30, 0.55))
	if e.what == "target":
		_draw_target(pic, e)
	else:
		_draw_foe(pic, e)
	# What it did, beside the picture
	var x := pic.end.x + 12
	var tw := W - x - 8
	_text(Vector2(x, 46), _fit(str(e.title), 17, tw), 17, _col(e))
	_text(Vector2(x, 66), "%d m" % int(e.dist), 15, PALE)
	var y := 88.0
	for l in e.lines:
		for part in _wrap(str(l), 13, tw):
			if y > pic.end.y:
				break
			_text(Vector2(x, y), part, 13, PALE if y < 110 else DIM)
			y += 16
	# The hits before it
	y = pic.end.y + 22
	for i in range(1, mini(h.size(), ROWS + 1)):
		var o: Dictionary = h[i]
		draw_circle(Vector2(16, y - 5), 4, _col(o))
		_text(Vector2(28, y), _fit("%d m  %s" % [int(o.dist), o.title], 14, 220), 14, PALE)
		_text(Vector2(W - 10, y), _fit(str(o.short), 13, 140), 13, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 20


func _col(e: Dictionary) -> Color:
	if e.what == "foe":
		return FOE
	return STEEL if e.get("steel", false) else WOOD


## The target's face as its shapes are, every round on it grey and the newest ringed.
func _draw_target(pic: Rect2, e: Dictionary) -> void:
	var shapes: Array = e.shapes
	var box := Rect2()
	for i in shapes.size():
		var s: Array = shapes[i]
		var r: Rect2 = s[1] if s[0] == "rect" else Rect2(s[1] - Vector2.ONE * s[2], Vector2.ONE * s[2] * 2.0)
		box = r if i == 0 else box.merge(r)
	box = box.grow(box.size.length() * 0.06)
	var k := minf(pic.size.x / box.size.x, pic.size.y / box.size.y)
	var mid := pic.get_center()
	var to := func(p: Vector2) -> Vector2: return mid + Vector2(p.x - box.get_center().x, box.get_center().y - p.y) * k
	var face: Color = Color(0.94, 0.94, 0.92) if e.steel else Color(0.80, 0.66, 0.46)
	for s in shapes:
		match s[0]:
			"rect":
				var r: Rect2 = s[1]
				var a: Vector2 = to.call(Vector2(r.position.x, r.end.y))
				draw_rect(Rect2(a, r.size * k), face)
			"circle":
				draw_circle(to.call(s[1]), s[2] * k, face)
			"ring":
				draw_circle(to.call(s[1]), s[2] * k, Color(0.08, 0.08, 0.08) if s[3] else Color(0.95, 0.94, 0.9))
	var marks: Array = e.marks
	for i in marks.size():
		var p: Vector2 = to.call(marks[i])
		if i == marks.size() - 1:
			draw_circle(p, 3.0, NEW)
			draw_arc(p, 7.0, 0, TAU, 20, NEW, 1.5)
		else:
			draw_circle(p, 2.2, Color(0.25, 0.25, 0.28) if e.steel else Color(0.06, 0.05, 0.04))


## A standing body, and where the round met it (across and up, in metres, as the shooter saw it).
func _draw_foe(pic: Rect2, e: Dictionary) -> void:
	var tall := maxf(float(e.get("tall", 1.8)), 0.4)
	var k := pic.size.y * 0.9 / tall
	var foot := Vector2(pic.get_center().x, pic.end.y - pic.size.y * 0.05)
	var to := func(p: Vector2) -> Vector2: return foot + Vector2(p.x, -p.y) * k
	var c := Color(0.15, 0.14, 0.13, 0.85)
	var u := tall / 1.8
	draw_circle(to.call(Vector2(0, 1.65 * u)), 0.12 * u * k, c)
	draw_rect(Rect2(to.call(Vector2(-0.2 * u, 1.5 * u)), Vector2(0.4, 0.65) * u * k), c)
	for sx in [-0.2, 0.06]:
		draw_rect(Rect2(to.call(Vector2(sx * u, 0.85 * u)), Vector2(0.14, 0.85) * u * k), c)
	for sx in [-0.3, 0.2]:
		draw_rect(Rect2(to.call(Vector2(sx * u, 1.45 * u)), Vector2(0.1, 0.6) * u * k), c)
	if e.has("at"):
		var p: Vector2 = to.call(e.at)
		draw_circle(p, 3.0, NEW)
		draw_arc(p, 7.0, 0, TAU, 20, NEW, 1.5)
	if e.get("slain", false):
		_text(Vector2(pic.position.x + 6, pic.position.y + 16), "slain", 13, NEW)


func _text(at: Vector2, s: String, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


## s, cut short to fit w pixels.
func _fit(s: String, sz: int, w: float) -> String:
	if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= w:
		return s
	while s.length() > 1 and font.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w:
		s = s.substr(0, s.length() - 1)
	return s + "…"


func _wrap(s: String, sz: int, w: float) -> Array:
	var out: Array = []
	var line := ""
	for word in s.split(" "):
		var t := word if line == "" else line + " " + word
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w and line != "":
			out.append(line)
			line = word
		else:
			line = t
	if line != "":
		out.append(line)
	return out
