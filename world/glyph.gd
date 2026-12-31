class_name WGlyph
extends Control
## A small picture of a thing, on a dark tile with a rim of its colour. Things with a kit model show a
## picture rendered from it (assets/icons); the rest are drawn here from plain shapes.

var id := ""
var tile := true        ## draw the tile behind the picture
var dim := false        ## greyed, for what cannot be had or made here
var rim := Color(0, 0, 0, 0)   ## when set, the tile's rim takes this colour (a grade, a selection)


static func make(item: String, px := 40, with_tile := true) -> WGlyph:
	var g := WGlyph.new()
	g.id = item
	g.tile = with_tile
	g.custom_minimum_size = Vector2(px, px)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


var _s := 1.0
var _o := Vector2.ZERO
var _ink := Color.WHITE


## A point in the picture's own 0..1 square.
func P(x: float, y: float) -> Vector2:
	return _o + Vector2(x, y) * _s


func _poly(pts: Array, c: Color) -> void:
	var v := PackedVector2Array()
	for p in pts:
		v.append(P(p[0], p[1]))
	draw_colored_polygon(v, c)


func _ln(a: Array, b: Array, c: Color, wdt := 0.06) -> void:
	draw_line(P(a[0], a[1]), P(b[0], b[1]), c, maxf(1.0, wdt * _s), true)


func _dot(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(P(x, y), r * _s, c)


func _ring(x: float, y: float, r: float, c: Color, wdt := 0.05) -> void:
	draw_arc(P(x, y), r * _s, 0, TAU, 28, c, maxf(1.0, wdt * _s), true)


func _box(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(P(x, y), Vector2(w, h) * _s), c)


func _draw() -> void:
	var info: Dictionary = Items.info(id) if id != "" else {"color": Color.GRAY, "kind": "material"}
	var base: Color = info.color
	var side := minf(size.x, size.y)
	if tile:
		var r := Rect2(Vector2.ZERO, Vector2(side, side))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.085, 0.08, 0.95).lerp(base.darkened(0.6), 0.25)
		sb.border_color = rim if rim.a > 0.0 else Color(base.lightened(0.1), 0.55)
		sb.set_border_width_all(2 if rim.a > 0.0 else 1)
		sb.set_corner_radius_all(int(side * 0.14))
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 2
		draw_style_box(sb, r)
		# A soft light from above
		draw_rect(Rect2(Vector2(side * 0.12, side * 0.06), Vector2(side * 0.76, side * 0.05)), Color(1, 1, 1, 0.05))
	_s = side * (0.72 if tile else 0.96)
	_o = Vector2(side, side) * 0.5 - Vector2(_s, _s) * 0.5
	_ink = base.lightened(0.25)
	var a := 0.35 if dim else 1.0
	modulate.a = a
	var tex := icon(WKitchen.base_of(id))
	if tex:
		var k := 1.12 if tile else 1.0
		var sz := Vector2(_s, _s) * k
		draw_texture_rect(tex, Rect2(Vector2(side, side) * 0.5 - sz * 0.5, sz), false)
	else:
		_picture(WKitchen.base_of(id), info, base)
	_grade_mark(side)


## A cooked dish's grade (0.51), as marks along the tile's foot: one for Good, two for Fine, a dark one for
## Rough, a black one for Burnt. Plain has none.
func _grade_mark(side: float) -> void:
	var g := WKitchen.grade_in(id)
	if g < 0:
		return
	var c: Color = WKitchen.GRADE_COLORS[g]
	var r := maxf(2.0, side * 0.06)
	var n := 2 if g == WKitchen.FINE else 1
	for i in n:
		var at := Vector2(side - r * 2.0 - i * r * 2.6, side - r * 2.0)
		draw_circle(at, r + 1.0, Color(0, 0, 0, 0.6))
		draw_circle(at, r, Color(0.12, 0.1, 0.09) if g == WKitchen.BURNT else c)


static var _icons := {}


## A picture made from the thing's own 3D model (tools/icons.gd renders them), when there is one.
static func icon(item: String) -> Texture2D:
	if not _icons.has(item):
		var path := "res://assets/icons/%s.png" % item
		_icons[item] = load(path) if Items.MODELS.has(item) and ResourceLoader.exists(path) else null
	return _icons[item]


func _picture(item: String, info: Dictionary, c: Color) -> void:
	var lt := c.lightened(0.35)
	var dk := c.darkened(0.45)
	var steel := Color(0.72, 0.73, 0.75)
	var wood := Color(0.55, 0.38, 0.24)
	var paper := Color(0.9, 0.86, 0.76)
	# Things made in play are drawn as what they are: a pack of cigarettes, a leaf
	if item.begins_with("brand:") or item.begins_with("loose:") or item == "cig_house":
		item = "cig_house"
	elif item.begins_with("blend:"):
		item = "blend_leaf"
	match item:
		"wood":
			for i in 2:
				var y := 0.38 + i * 0.26
				_box(0.12, y - 0.1, 0.7, 0.2, wood.darkened(0.1 * i))
				_dot(0.82, y, 0.1, Color(0.72, 0.56, 0.38))
				_ring(0.82, y, 0.05, wood.darkened(0.3), 0.025)
		"stone":
			_poly([[0.15, 0.7], [0.25, 0.35], [0.5, 0.22], [0.78, 0.32], [0.88, 0.65], [0.6, 0.82], [0.3, 0.82]], Color(0.55, 0.53, 0.5))
			_poly([[0.25, 0.35], [0.5, 0.22], [0.55, 0.45], [0.35, 0.5]], Color(0.68, 0.66, 0.62))
		"scrap":
			_dot(0.5, 0.5, 0.3, Color(0.55, 0.38, 0.28))
			for i in 8:
				var ang := i * TAU / 8.0
				_ln([0.5 + cos(ang) * 0.28, 0.5 + sin(ang) * 0.28], [0.5 + cos(ang) * 0.4, 0.5 + sin(ang) * 0.4], Color(0.55, 0.38, 0.28), 0.12)
			_dot(0.5, 0.5, 0.11, Color(0.1, 0.09, 0.08))
		"bar_iron":
			for i in 3:
				var y := 0.66 - i * 0.16
				var x := 0.18 + (i % 2) * 0.06
				_poly([[x, y], [x + 0.6, y], [x + 0.54, y - 0.12], [x + 0.06, y - 0.12]], c.lightened(0.08 * i))
				_ln([x + 0.08, y - 0.1], [x + 0.52, y - 0.1], c.lightened(0.35), 0.02)
		"charcoal":
			for q in [[0.3, 0.6, 0.2], [0.62, 0.62, 0.22], [0.46, 0.38, 0.2]]:
				_poly([[q[0] - q[2], q[1]], [q[0] - q[2] * 0.4, q[1] - q[2]], [q[0] + q[2], q[1] - q[2] * 0.6], [q[0] + q[2] * 0.8, q[1] + q[2] * 0.5], [q[0] - q[2] * 0.3, q[1] + q[2] * 0.6]], Color(0.14, 0.13, 0.13))
				_ln([q[0] - q[2] * 0.5, q[1] - q[2] * 0.3], [q[0] + q[2] * 0.6, q[1] - q[2] * 0.1], Color(0.32, 0.3, 0.3), 0.025)
		"red_ore", "ice_ore":
			_poly([[0.15, 0.7], [0.25, 0.35], [0.5, 0.22], [0.78, 0.32], [0.88, 0.65], [0.6, 0.82], [0.3, 0.82]], c.darkened(0.25))
			_poly([[0.25, 0.35], [0.5, 0.22], [0.55, 0.45], [0.35, 0.5]], c)
			for d in [[0.42, 0.6, 0.06], [0.64, 0.5, 0.05], [0.56, 0.7, 0.04]]:
				_dot(d[0], d[1], d[2], Color(0.85, 0.4, 0.25) if item == "red_ore" else Color(0.75, 0.9, 1.0))
		"salt":
			_poly([[0.5, 0.12], [0.75, 0.42], [0.62, 0.86], [0.38, 0.86], [0.25, 0.42]], Color(0.92, 0.92, 0.9))
			_poly([[0.5, 0.12], [0.75, 0.42], [0.5, 0.5]], Color(1, 1, 1))
			_poly([[0.25, 0.42], [0.38, 0.86], [0.5, 0.5]], Color(0.78, 0.78, 0.76))
		"cloth", "hide":
			_poly([[0.15, 0.3], [0.85, 0.22], [0.82, 0.78], [0.18, 0.82]], c)
			_ln([0.2, 0.5], [0.8, 0.45], dk, 0.04)
			_ln([0.22, 0.65], [0.78, 0.6], dk, 0.04)
		"herb", "herb_seed":
			_ln([0.5, 0.9], [0.5, 0.45], Color(0.4, 0.55, 0.3), 0.06)
			for sx in [-1, 1]:
				_poly([[0.5, 0.62], [0.5 + sx * 0.3, 0.5], [0.5 + sx * 0.12, 0.72]], Color(0.45, 0.62, 0.36))
			for i in 5:
				var ang := i * TAU / 5.0 - PI / 2
				_dot(0.5 + cos(ang) * 0.13, 0.32 + sin(ang) * 0.13, 0.09, Color(0.88, 0.88, 0.8))
			_dot(0.5, 0.32, 0.06, Color(0.95, 0.8, 0.4))
			if item == "herb_seed":
				_seeds(Color(0.65, 0.7, 0.58))
		"bone":
			_ln([0.25, 0.75], [0.75, 0.25], Color(0.88, 0.85, 0.76), 0.14)
			for p in [[0.2, 0.7], [0.3, 0.8], [0.7, 0.2], [0.8, 0.3]]:
				_dot(p[0], p[1], 0.1, Color(0.88, 0.85, 0.76))
		"oil", "beacon_oil":
			_flask(c, item == "beacon_oil")
		"raw_meat", "roast", "meat", "pie", "smoked_meat":
			_poly([[0.2, 0.5], [0.35, 0.25], [0.65, 0.2], [0.8, 0.4], [0.7, 0.7], [0.4, 0.78]], c)
			_poly([[0.35, 0.32], [0.6, 0.28], [0.68, 0.42], [0.45, 0.5]], c.lightened(0.2))
			_ln([0.62, 0.68], [0.82, 0.86], Color(0.9, 0.86, 0.76), 0.08)
			_dot(0.85, 0.88, 0.06, Color(0.9, 0.86, 0.76))
		"tuber", "tuber_seed":
			_poly([[0.22, 0.55], [0.35, 0.3], [0.65, 0.28], [0.8, 0.5], [0.68, 0.76], [0.35, 0.78]], c)
			for p in [[0.42, 0.45], [0.6, 0.55], [0.45, 0.65]]:
				_dot(p[0], p[1], 0.03, dk)
			_ln([0.5, 0.3], [0.45, 0.14], Color(0.45, 0.6, 0.35), 0.05)
			if item == "tuber_seed":
				_seeds(lt)
		"stew", "broth", "tea":
			_poly([[0.12, 0.45], [0.88, 0.45], [0.75, 0.82], [0.25, 0.82]], Color(0.42, 0.3, 0.22))
			_box(0.12, 0.42, 0.76, 0.07, c.lightened(0.15))
			for i in 3:
				_ln([0.35 + i * 0.15, 0.36], [0.38 + i * 0.15, 0.15], Color(1, 1, 1, 0.35), 0.04)
		"torchwood":
			_ln([0.35, 0.88], [0.6, 0.38], wood, 0.1)
			_poly([[0.52, 0.42], [0.58, 0.1], [0.75, 0.3], [0.72, 0.45]], Color(1.0, 0.65, 0.2))
			_poly([[0.58, 0.4], [0.62, 0.22], [0.7, 0.35]], Color(1.0, 0.9, 0.5))
		"milk":
			_poly([[0.14, 0.48], [0.86, 0.48], [0.72, 0.8], [0.28, 0.8]], Color(0.75, 0.62, 0.48))
			_box(0.14, 0.44, 0.72, 0.07, Color(0.97, 0.96, 0.92))
		"ash_leaf", "ash_leaf_seed", "salt_leaf", "ember_leaf", "cured_leaf", "rust_leaf", "hollow_leaf", "basalt_leaf", "tar_leaf", "blend_leaf", \
				"rust_leaf_seed", "hollow_leaf_seed", "basalt_leaf_seed", "tar_leaf_seed", "salt_leaf_seed":
			var lc: Color = Color(0.62, 0.5, 0.28) if item.begins_with("ash_leaf") else Items.info(item.trim_suffix("_seed")).color
			_ln([0.5, 0.9], [0.5, 0.35], lc.darkened(0.3), 0.05)
			for sx in [-1, 1]:
				_poly([[0.5, 0.75], [0.5 + sx * 0.36, 0.42], [0.5 + sx * 0.08, 0.38]], lc)
			_poly([[0.5, 0.45], [0.38, 0.18], [0.5, 0.08], [0.62, 0.18]], lc.lightened(0.12))
			if item.ends_with("_seed"):
				_seeds(Color(0.55, 0.5, 0.36))
		"papers":
			_poly([[0.2, 0.3], [0.8, 0.24], [0.84, 0.72], [0.24, 0.78]], Color(0.94, 0.92, 0.86))
			_poly([[0.26, 0.24], [0.74, 0.18], [0.78, 0.3], [0.2, 0.36]], Color(0.75, 0.3, 0.25))
		"cigarettes", "cig_salt", "cig_ember", "cig_fine", "cig_rust", "cig_hollow", "cig_basalt", "cig_tar", "cig_house":
			# An open pack, three standing up out of it
			for i in 3:
				var x := 0.33 + i * 0.13
				_box(x, 0.12 + i * 0.04, 0.1, 0.36, Color(0.92, 0.9, 0.85))
				_box(x, 0.12 + i * 0.04, 0.1, 0.08, Color(0.8, 0.55, 0.3))
			_box(0.24, 0.4, 0.52, 0.48, info.get("pack", Color(0.62, 0.16, 0.14)))
		"matches":
			_box(0.2, 0.42, 0.6, 0.36, Color(0.75, 0.62, 0.35))
			_box(0.2, 0.5, 0.6, 0.08, Color(0.55, 0.25, 0.15))
			for i in 4:
				_ln([0.3 + i * 0.12, 0.42], [0.34 + i * 0.12, 0.16], Color(0.9, 0.82, 0.6), 0.035)
				_dot(0.34 + i * 0.12, 0.16, 0.035, Color(0.75, 0.2, 0.15))
		"lighter", "lighter_steel", "lighter_bone", "lighter_black":
			var lb: Color = Items.info(item).color
			_box(0.32, 0.36, 0.36, 0.48, lb)
			_box(0.32, 0.24, 0.36, 0.14, lb.darkened(0.25))
			_poly([[0.5, 0.06], [0.42, 0.2], [0.5, 0.24], [0.58, 0.2]], Color(1.0, 0.7, 0.25))
		"crate_hen", "crate_rooster":
			var bc: Color = Items.info(item).color
			_dot(0.5, 0.5, 0.2, bc)
			_dot(0.64, 0.34, 0.09, bc.lightened(0.1))
			_poly([[0.72, 0.33], [0.8, 0.36], [0.72, 0.39]], Color(0.9, 0.62, 0.2))
			_poly([[0.6, 0.25], [0.66, 0.18], [0.7, 0.26]], Color(0.8, 0.12, 0.1))
			for i in 5:
				_ln([0.18 + i * 0.16, 0.16], [0.18 + i * 0.16, 0.84], wood, 0.04)
			_ln([0.14, 0.16], [0.86, 0.16], wood.darkened(0.2), 0.06)
			_ln([0.14, 0.84], [0.86, 0.84], wood.darkened(0.2), 0.06)
		"grain", "grain_seed":
			for i in 3:
				var gx := 0.35 + i * 0.15
				_ln([gx, 0.9], [gx + 0.05, 0.3], Color(0.7, 0.6, 0.35), 0.03)
				for j in 4:
					_dot(gx + 0.05 + (0.03 if j % 2 == 0 else -0.03), 0.3 + j * 0.07, 0.035, c)
			if item == "grain_seed":
				_seeds(Color(0.78, 0.66, 0.38))
		"egg":
			_poly([[0.5, 0.18], [0.66, 0.3], [0.72, 0.55], [0.62, 0.8], [0.38, 0.8], [0.28, 0.55], [0.34, 0.3]], c)
			_dot(0.43, 0.4, 0.05, c.lightened(0.4))
		"fried_egg":
			_poly([[0.2, 0.45], [0.35, 0.25], [0.65, 0.22], [0.82, 0.42], [0.75, 0.7], [0.45, 0.78], [0.24, 0.66]], Color(0.97, 0.96, 0.92))
			_dot(0.5, 0.48, 0.13, Color(0.98, 0.75, 0.2))
		"skewers":
			for i in 2:
				var x := 0.3 + i * 0.3
				_ln([x - 0.12, 0.88], [x + 0.12, 0.12], wood, 0.04)
				for j in 3:
					_dot(x - 0.06 + j * 0.06, 0.66 - j * 0.18, 0.08, c if j != 1 else Color(0.6, 0.5, 0.32))
		"bread":
			_poly([[0.12, 0.66], [0.2, 0.42], [0.4, 0.3], [0.6, 0.3], [0.8, 0.42], [0.88, 0.66], [0.8, 0.74], [0.2, 0.74]], c)
			for i in 3:
				_ln([0.32 + i * 0.16, 0.42], [0.4 + i * 0.16, 0.56], c.darkened(0.35), 0.04)
		"oven_roast":
			_poly([[0.08, 0.66], [0.92, 0.66], [0.84, 0.8], [0.16, 0.8]], Color(0.4, 0.4, 0.42))
			_poly([[0.2, 0.62], [0.3, 0.38], [0.55, 0.32], [0.78, 0.42], [0.82, 0.64]], c)
			_dot(0.3, 0.62, 0.07, Color(0.6, 0.48, 0.3))
			_dot(0.72, 0.63, 0.07, Color(0.6, 0.48, 0.3))
		"hash":
			_ln([0.55, 0.52], [0.95, 0.3], Color(0.3, 0.3, 0.32), 0.07)
			_dot(0.4, 0.55, 0.3, Color(0.25, 0.25, 0.27))
			for p in [[0.32, 0.5], [0.45, 0.45], [0.38, 0.62], [0.5, 0.6]]:
				_dot(p[0], p[1], 0.07, c)
			_dot(0.42, 0.53, 0.06, Color(0.98, 0.8, 0.3))
		"egg_pie":
			_poly([[0.12, 0.55], [0.88, 0.55], [0.78, 0.78], [0.22, 0.78]], c.darkened(0.2))
			_poly([[0.16, 0.55], [0.5, 0.32], [0.84, 0.55]], c)
			_dot(0.5, 0.48, 0.07, Color(0.98, 0.8, 0.3))
		"feather":
			_ln([0.25, 0.85], [0.72, 0.15], Color(0.7, 0.66, 0.58), 0.03)
			_poly([[0.3, 0.75], [0.36, 0.45], [0.62, 0.15], [0.74, 0.2], [0.6, 0.5]], c)
		"cig_case":
			_box(0.18, 0.26, 0.64, 0.5, Color(0.6, 0.6, 0.62))
			_box(0.18, 0.48, 0.64, 0.04, Color(0.4, 0.4, 0.42))
			_dot(0.5, 0.38, 0.06, Color(0.75, 0.66, 0.4))
			_box(0.24, 0.4, 0.52, 0.08, Color(0.85, 0.82, 0.75))
		"bandage":
			_poly([[0.2, 0.32], [0.68, 0.2], [0.8, 0.68], [0.32, 0.8]], Color(0.9, 0.87, 0.8))
			_box(0.44, 0.3, 0.12, 0.4, Color(0.75, 0.2, 0.18))
			_box(0.3, 0.44, 0.4, 0.12, Color(0.75, 0.2, 0.18))
		"tourniquet":
			_ring(0.5, 0.56, 0.27, Color(0.42, 0.3, 0.22), 0.13)
			_ring(0.5, 0.56, 0.27, Color(0.58, 0.43, 0.32), 0.05)
			_ln([0.2, 0.36], [0.8, 0.2], wood.darkened(0.15), 0.1)
			_box(0.44, 0.24, 0.12, 0.14, Color(0.7, 0.68, 0.62))
		"ash_moss":
			for q in [[0.32, 0.6, 0.18], [0.64, 0.62, 0.2], [0.48, 0.42, 0.2], [0.5, 0.68, 0.16]]:
				_dot(q[0], q[1], q[2], c.darkened(0.25))
			for i in 14:
				var ma := i * 2.4
				var mr := 0.05 + 0.022 * i
				_dot(0.49 + cos(ma) * mr, 0.55 + sin(ma) * mr * 0.8, 0.045, c.lightened(0.12 + 0.05 * (i % 4)))
		"splint":
			_ln([0.32, 0.12], [0.36, 0.88], wood, 0.12)
			_ln([0.62, 0.12], [0.66, 0.88], wood.darkened(0.15), 0.12)
			for i in 3:
				_ln([0.24, 0.3 + i * 0.2], [0.76, 0.27 + i * 0.2], paper, 0.08)
		"wax_patch":
			_poly([[0.2, 0.28], [0.76, 0.2], [0.82, 0.74], [0.26, 0.82]], c)
			_poly([[0.3, 0.37], [0.68, 0.31], [0.72, 0.65], [0.35, 0.71]], lt)
			_poly([[0.76, 0.2], [0.82, 0.74], [0.66, 0.6]], Color(1, 1, 1, 0.16))
			_ln([0.36, 0.44], [0.6, 0.4], Color(1, 1, 1, 0.45), 0.03)
		"first_aid_kit":
			_ring(0.5, 0.28, 0.13, dk, 0.06)
			_box(0.12, 0.3, 0.76, 0.52, c)
			_box(0.12, 0.3, 0.76, 0.1, c.darkened(0.25))
			_box(0.45, 0.43, 0.1, 0.32, paper)
			_box(0.34, 0.54, 0.32, 0.1, paper)
		"salve":
			_dot(0.5, 0.58, 0.3, Color(0.4, 0.42, 0.38))
			_dot(0.5, 0.55, 0.24, Color(0.62, 0.72, 0.5))
			_box(0.24, 0.3, 0.52, 0.1, Color(0.3, 0.3, 0.28))
		"salts":
			_flask(Color(0.85, 0.85, 0.95), false)
			_dot(0.5, 0.62, 0.05, Color(1, 1, 1))
		"shells":
			for i in 3:
				var x := 0.24 + i * 0.22
				_box(x, 0.28, 0.16, 0.42, Color(0.75, 0.2, 0.15))
				_box(x, 0.66, 0.16, 0.14, Color(0.78, 0.62, 0.32))
		"rounds", "rifle":
			var n := 3 if item == "rounds" else 2
			for i in n:
				var x := 0.3 + i * (0.2 if n == 3 else 0.26)
				var top := 0.36 if item == "rounds" else 0.18
				_box(x - 0.07, top + 0.1, 0.14, 0.82 - top - 0.1, Color(0.78, 0.62, 0.32))
				_poly([[x - 0.07, top + 0.1], [x + 0.07, top + 0.1], [x, top - 0.02]], Color(0.65, 0.45, 0.3))
		"rockets", "rockets_og", "rockets_tbg":
			var head := Color(0.45, 0.48, 0.38) if item == "rockets" else (Color(0.4, 0.42, 0.4) if item == "rockets_og" else Color(0.55, 0.48, 0.3))
			_poly([[0.5, 0.08], [0.62, 0.3], [0.62, 0.75], [0.38, 0.75], [0.38, 0.3]] if item != "rockets_tbg" else [[0.5, 0.06], [0.68, 0.24], [0.68, 0.75], [0.32, 0.75], [0.32, 0.24]], head)
			_poly([[0.38, 0.62], [0.24, 0.85], [0.38, 0.78]], Color(0.3, 0.3, 0.28))
			_poly([[0.62, 0.62], [0.76, 0.85], [0.62, 0.78]], Color(0.3, 0.3, 0.28))
			_box(0.38, 0.32, 0.24, 0.06, Color(0.75, 0.2, 0.15) if item == "rockets" else (Color(0.85, 0.8, 0.7) if item == "rockets_og" else Color(0.9, 0.55, 0.1)))
		"pick":
			_ln([0.3, 0.88], [0.62, 0.3], wood, 0.09)
			draw_arc(P(0.58, 0.45), 0.36 * _s, -PI * 0.95, -PI * 0.12, 16, steel, 0.09 * _s, true)
		"hatchet":
			_ln([0.32, 0.9], [0.6, 0.2], wood, 0.09)
			_poly([[0.5, 0.2], [0.82, 0.12], [0.86, 0.45], [0.56, 0.36]], steel)
		"mallet":
			_ln([0.3, 0.9], [0.56, 0.38], wood, 0.08)
			_poly([[0.3, 0.32], [0.62, 0.12], [0.8, 0.4], [0.48, 0.6]], wood.lightened(0.15))
			_ln([0.44, 0.23], [0.62, 0.51], steel, 0.05)
		"ash_radio":
			_box(0.2, 0.38, 0.6, 0.44, Color(0.42, 0.36, 0.28))
			draw_circle(P(0.36, 0.6), 0.1 * _s, Color(0.2, 0.18, 0.16))
			_box(0.52, 0.5, 0.2, 0.04, Color(0.8, 0.7, 0.4))
			_box(0.52, 0.62, 0.2, 0.04, Color(0.8, 0.7, 0.4))
			_ln([0.7, 0.38], [0.82, 0.1], steel, 0.04)
		"prybar":
			_ln([0.25, 0.85], [0.7, 0.2], steel, 0.08)
			draw_arc(P(0.62, 0.2), 0.1 * _s, -PI, 0.3, 10, steel, 0.08 * _s, true)
		"coin", "order_seal":
			_dot(0.5, 0.5, 0.33, Color(0.82, 0.68, 0.32))
			_ring(0.5, 0.5, 0.25, Color(0.6, 0.46, 0.18), 0.04)
			_poly([[0.5, 0.33], [0.62, 0.5], [0.5, 0.67], [0.38, 0.5]], Color(0.6, 0.46, 0.18))
		"icon":
			_box(0.25, 0.15, 0.5, 0.7, Color(0.62, 0.45, 0.2))
			_box(0.3, 0.2, 0.4, 0.6, Color(0.3, 0.2, 0.15))
			_dot(0.5, 0.4, 0.1, Color(0.9, 0.75, 0.4))
			_poly([[0.36, 0.75], [0.5, 0.5], [0.64, 0.75]], Color(0.55, 0.25, 0.2))
		"bell":
			_poly([[0.5, 0.15], [0.68, 0.3], [0.72, 0.65], [0.85, 0.75], [0.15, 0.75], [0.28, 0.65], [0.32, 0.3]], Color(0.85, 0.86, 0.88))
			_dot(0.5, 0.82, 0.07, Color(0.6, 0.6, 0.62))
		"ledger", "letter":
			_box(0.2, 0.18, 0.6, 0.66, paper if item == "letter" else Color(0.45, 0.3, 0.2))
			if item == "ledger":
				_box(0.25, 0.22, 0.5, 0.58, paper)
			for i in 4:
				_ln([0.3, 0.32 + i * 0.12], [0.7, 0.32 + i * 0.12], Color(0.35, 0.3, 0.25), 0.03)
			if item == "letter":
				_dot(0.5, 0.72, 0.09, Color(0.7, 0.15, 0.12))
		"goods":
			_box(0.18, 0.35, 0.64, 0.48, Color(0.6, 0.48, 0.32))
			_ln([0.5, 0.35], [0.5, 0.83], Color(0.35, 0.25, 0.15), 0.05)
			_ln([0.18, 0.55], [0.82, 0.55], Color(0.35, 0.25, 0.15), 0.05)
			_poly([[0.35, 0.35], [0.5, 0.2], [0.65, 0.35]], Color(0.35, 0.25, 0.15))
		"keepsake", "piet_ring":
			_ring(0.5, 0.58, 0.24, Color(0.85, 0.7, 0.35), 0.09)
			_poly([[0.5, 0.18], [0.62, 0.32], [0.5, 0.42], [0.38, 0.32]], Color(0.6, 0.8, 0.9))
		"fittings_fine", "fittings_rare", "fittings_storied":
			_dot(0.38, 0.42, 0.2, c)
			_dot(0.38, 0.42, 0.08, Color(0.1, 0.1, 0.1))
			for i in 6:
				var ang := i * TAU / 6.0
				_ln([0.38 + cos(ang) * 0.18, 0.42 + sin(ang) * 0.18], [0.38 + cos(ang) * 0.27, 0.42 + sin(ang) * 0.27], c, 0.08)
			_ln([0.55, 0.78], [0.85, 0.48], steel, 0.06)
			_ln([0.6, 0.85], [0.88, 0.62], steel, 0.04)
		"shotgun", "autoshotgun", "smg", "machine_gun", "lmg", "sniper", "pistol", "pistol9", "revolver", "rocket", "minigun", "flamer", "carbine", "hand_cannon":
			_gun(ArmsDB.look(item))
		"war_pick":
			_ln([0.22, 0.92], [0.68, 0.18], Color(0.88, 0.84, 0.7), 0.08)
			_poly([[0.5, 0.22], [0.66, 0.16], [0.92, 0.3], [0.7, 0.26], [0.66, 0.34]], Color(0.62, 0.8, 0.95))
			_poly([[0.56, 0.2], [0.42, 0.06], [0.62, 0.14]], Color(0.62, 0.8, 0.95))
		"knife":
			_ln([0.3, 0.82], [0.44, 0.66], wood, 0.1)
			_poly([[0.42, 0.66], [0.74, 0.28], [0.78, 0.34], [0.48, 0.7]], steel)
		"sword":
			_ln([0.18, 0.92], [0.3, 0.78], wood, 0.08)
			_ln([0.2, 0.7], [0.4, 0.88], steel, 0.06)
			_poly([[0.29, 0.77], [0.86, 0.1], [0.9, 0.14], [0.33, 0.81]], steel)
		"glaive":
			_ln([0.18, 0.95], [0.66, 0.3], wood, 0.07)
			_poly([[0.62, 0.34], [0.86, 0.04], [0.8, 0.3], [0.68, 0.4]], Color(0.2, 0.18, 0.24))
		"battle_axe":
			_ln([0.22, 0.92], [0.7, 0.14], wood, 0.08)
			_poly([[0.58, 0.3], [0.78, 0.12], [0.92, 0.38], [0.74, 0.5]], Color(0.55, 0.55, 0.58))
			_poly([[0.58, 0.3], [0.48, 0.2], [0.6, 0.14]], Color(0.55, 0.55, 0.58))
		"belt":
			for i in 4:
				var x := 0.2 + i * 0.18
				_box(x - 0.05, 0.3, 0.1, 0.45, Color(0.78, 0.62, 0.32))
				_poly([[x - 0.05, 0.3], [x + 0.05, 0.3], [x, 0.2]], Color(0.65, 0.45, 0.3))
			_box(0.12, 0.6, 0.76, 0.08, Color(0.35, 0.35, 0.38))
		"fuel":
			_box(0.3, 0.3, 0.4, 0.55, Color(0.55, 0.22, 0.12))
			_box(0.42, 0.2, 0.16, 0.1, Color(0.3, 0.3, 0.32))
			_box(0.34, 0.52, 0.32, 0.08, Color(0.85, 0.65, 0.25))
		"machete":
			_ln([0.25, 0.85], [0.38, 0.68], wood, 0.1)
			_poly([[0.36, 0.7], [0.82, 0.12], [0.88, 0.2], [0.42, 0.74]], steel)
		"sledge":
			_ln([0.3, 0.9], [0.62, 0.3], wood, 0.08)
			_poly([[0.45, 0.25], [0.7, 0.1], [0.85, 0.35], [0.6, 0.5]], Color(0.5, 0.5, 0.52))
		"frag", "incendiary":
			_dot(0.5, 0.58, 0.28, Color(0.35, 0.4, 0.3) if item == "frag" else Color(0.6, 0.3, 0.15))
			_box(0.42, 0.18, 0.16, 0.16, Color(0.6, 0.6, 0.62))
			_ring(0.68, 0.22, 0.08, Color(0.75, 0.75, 0.78), 0.03)
			if item == "incendiary":
				_poly([[0.42, 0.6], [0.5, 0.42], [0.58, 0.6], [0.5, 0.7]], Color(1.0, 0.7, 0.25))
		"bandages":
			_picture("bandage", info, c)
		"flare":
			_box(0.4, 0.35, 0.2, 0.55, Color(0.75, 0.2, 0.15))
			_poly([[0.4, 0.35], [0.5, 0.1], [0.6, 0.35]], Color(1.0, 0.45, 0.3))
			_dot(0.5, 0.2, 0.08, Color(1, 0.9, 0.7))
		"mine":
			_poly([[0.12, 0.7], [0.25, 0.48], [0.75, 0.48], [0.88, 0.7]], Color(0.4, 0.42, 0.36))
			_box(0.44, 0.38, 0.12, 0.1, Color(0.75, 0.2, 0.15))
		"claw":
			_ln([0.5, 0.9], [0.5, 0.45], Color(0.5, 0.42, 0.32), 0.05)
			for sx in [-1, 0, 1]:
				draw_arc(P(0.5 + sx * 0.14, 0.32), 0.14 * _s, PI * 0.6 if sx < 0 else (PI * 1.1 if sx == 0 else PI * 1.6), PI * 1.4 if sx < 0 else (PI * 1.9 if sx == 0 else PI * 2.4), 10, steel, 0.06 * _s, true)
		"raft":
			for i in 5:
				_box(0.14 + i * 0.15, 0.45, 0.12, 0.38, Color(0.5, 0.38, 0.26).darkened(0.1 * (i % 2)))
			_box(0.1, 0.52, 0.8, 0.05, Color(0.3, 0.22, 0.15))
			_box(0.1, 0.72, 0.8, 0.05, Color(0.3, 0.22, 0.15))
			_ln([0.8, 0.15], [0.55, 0.6], Color(0.35, 0.26, 0.18), 0.05)
		"longboat":
			_poly([[0.05, 0.66], [0.95, 0.66], [0.84, 0.82], [0.16, 0.82]], Color(0.33, 0.24, 0.17))
			_ln([0.5, 0.18], [0.5, 0.66], Color(0.3, 0.22, 0.15), 0.05)
			_poly([[0.53, 0.2], [0.8, 0.6], [0.53, 0.6]], Color(0.82, 0.78, 0.68))
			for i in 4:
				_ln([0.22 + i * 0.17, 0.74], [0.14 + i * 0.17, 0.92], Color(0.3, 0.22, 0.15), 0.03)
		"sloop":
			_poly([[0.1, 0.68], [0.9, 0.68], [0.78, 0.86], [0.2, 0.86]], Color(0.35, 0.25, 0.18))
			_ln([0.5, 0.1], [0.5, 0.68], Color(0.3, 0.22, 0.15), 0.05)
			_poly([[0.53, 0.14], [0.85, 0.6], [0.53, 0.6]], Color(0.82, 0.78, 0.68))
			_poly([[0.47, 0.22], [0.2, 0.6], [0.47, 0.6]], Color(0.72, 0.68, 0.6))
		"sloop_keel", "longboat_keel":
			# A keel with its stem and stern posts, and the first ribs standing on it
			var kw := Color(0.42, 0.31, 0.21)
			var ribs := 3 if item == "sloop_keel" else 5
			for i in ribs:
				var x := 0.28 + i * 0.44 / float(ribs - 1)
				_ln([x - 0.06, 0.4], [x, 0.74], kw.darkened(0.15), 0.035)
				_ln([x + 0.06, 0.4], [x, 0.74], kw.darkened(0.15), 0.035)
			_box(0.1, 0.72, 0.8, 0.07, kw)
			_ln([0.86, 0.75], [0.94, 0.34], kw, 0.06)
			_ln([0.14, 0.75], [0.1, 0.42], kw, 0.06)
		"tempered":
			_poly([[0.15, 0.55], [0.7, 0.4], [0.85, 0.55], [0.3, 0.7]], c)
			_poly([[0.15, 0.55], [0.7, 0.4], [0.72, 0.46], [0.2, 0.6]], c.lightened(0.35))
		"clockwork":
			_ring(0.5, 0.5, 0.28, c, 0.08)
			for i in 8:
				var an := i * TAU / 8.0
				_dot(0.5 + cos(an) * 0.34, 0.5 + sin(an) * 0.34, 0.06, c)
			_dot(0.5, 0.5, 0.07, c.darkened(0.3))
		"feast":
			_poly([[0.12, 0.6], [0.88, 0.6], [0.75, 0.82], [0.25, 0.82]], Color(0.55, 0.42, 0.3))
			_dot(0.38, 0.5, 0.15, c)
			_dot(0.6, 0.48, 0.13, c.lightened(0.2))
			_dot(0.5, 0.42, 0.1, Color(0.5, 0.65, 0.3))
		"elixir":
			_box(0.44, 0.1, 0.12, 0.16, Color(0.45, 0.32, 0.2))
			_poly([[0.44, 0.26], [0.56, 0.26], [0.56, 0.4], [0.76, 0.6], [0.7, 0.88], [0.3, 0.88], [0.24, 0.6], [0.44, 0.4]], Color(0.75, 0.85, 0.8, 0.5))
			_poly([[0.27, 0.6], [0.73, 0.6], [0.69, 0.86], [0.31, 0.86]], c)
		"censer":
			_ln([0.5, 0.08], [0.5, 0.3], Color(0.6, 0.6, 0.6), 0.03)
			_poly([[0.3, 0.35], [0.7, 0.35], [0.64, 0.7], [0.36, 0.7]], Color(0.75, 0.6, 0.3))
			for i in 3:
				_dot(0.42 + i * 0.08, 0.8 + (i % 2) * 0.06, 0.05, Color(0.85, 0.85, 0.85, 0.5))
		_:
			if ArmsDB.ATTACHMENTS.has(item):
				_part(item)   # every gun part has a picture of its own
				return
			if item.begins_with("heart_"):
				# A great one's heart, still warm
				_poly([[0.5, 0.86], [0.18, 0.5], [0.22, 0.28], [0.38, 0.2], [0.5, 0.32], [0.62, 0.2], [0.78, 0.28], [0.82, 0.5]], c.darkened(0.35))
				_poly([[0.5, 0.74], [0.28, 0.5], [0.3, 0.34], [0.4, 0.3], [0.5, 0.42], [0.6, 0.3], [0.7, 0.34], [0.72, 0.5]], c)
			elif item.begins_with("coal_"):
				# A coal from a far shrine-bowl, glowing
				_dot(0.5, 0.55, 0.3, Color(c, 0.3))
				_poly([[0.3, 0.6], [0.4, 0.38], [0.6, 0.34], [0.72, 0.52], [0.62, 0.72], [0.4, 0.74]], Color(0.15, 0.12, 0.1))
				_poly([[0.42, 0.56], [0.48, 0.44], [0.6, 0.44], [0.62, 0.58], [0.5, 0.64]], c)
			elif item.begins_with("fit_"):
				# A great one's own fittings: a gear with its mark at the heart
				_dot(0.42, 0.46, 0.22, c)
				for i in 6:
					var ang := i * TAU / 6.0
					_ln([0.42 + cos(ang) * 0.2, 0.46 + sin(ang) * 0.2], [0.42 + cos(ang) * 0.3, 0.46 + sin(ang) * 0.3], c, 0.09)
				_dot(0.42, 0.46, 0.09, Color(0.3, 0.12, 0.08))
				_poly([[0.72, 0.62], [0.8, 0.74], [0.92, 0.76], [0.82, 0.84], [0.84, 0.96], [0.72, 0.88], [0.6, 0.96], [0.62, 0.84], [0.52, 0.76], [0.64, 0.74]], Color(1, 0.92, 0.6))
			elif item in WArms.FAR_STUFF:
				# A lump of a far land's stuff: a raw chunk with a bright cut face
				_poly([[0.16, 0.68], [0.3, 0.3], [0.58, 0.18], [0.84, 0.4], [0.8, 0.74], [0.46, 0.86]], c.darkened(0.35))
				_poly([[0.3, 0.3], [0.58, 0.18], [0.62, 0.5], [0.36, 0.56]], c)
				_poly([[0.58, 0.18], [0.84, 0.4], [0.62, 0.5]], c.lightened(0.4))
			elif item in ["deep_oil", "bell_ichor"]:
				# A stoppered jar, green-black
				_box(0.42, 0.14, 0.16, 0.12, wood)
				_poly([[0.34, 0.28], [0.66, 0.28], [0.74, 0.5], [0.7, 0.86], [0.3, 0.86], [0.26, 0.5]], c.darkened(0.4) if item == "deep_oil" else c)
				_poly([[0.32, 0.56], [0.68, 0.56], [0.68, 0.84], [0.32, 0.84]], c)
			elif item == "fleet_log":
				# A sea-stained book, bound in cord
				_poly([[0.2, 0.18], [0.78, 0.14], [0.82, 0.84], [0.24, 0.88]], c)
				_poly([[0.26, 0.24], [0.74, 0.2], [0.76, 0.78], [0.3, 0.82]], Color(0.85, 0.8, 0.68))
				_ln([0.24, 0.52], [0.8, 0.48], Color(0.3, 0.22, 0.15), 0.04)
			elif item.begins_with("ale_"):
				# A squat brown bottle, corked, with a twine-tied label in the ale's colour
				var glass := Color(0.32, 0.2, 0.1, 0.95)
				_box(0.44, 0.1, 0.12, 0.08, wood)
				_poly([[0.43, 0.18], [0.57, 0.18], [0.58, 0.36], [0.7, 0.46], [0.72, 0.88], [0.28, 0.88], [0.3, 0.46], [0.42, 0.36]], glass)
				_box(0.32, 0.56, 0.36, 0.2, c)
				_ln([0.32, 0.6], [0.68, 0.6], Color(0.85, 0.78, 0.6), 0.02)
				_ln([0.36, 0.48], [0.4, 0.8], Color(1, 1, 1, 0.18), 0.03)
			elif item.begins_with("brew_"):
				# A stoppered flask of the draught's colour
				_box(0.44, 0.12, 0.12, 0.2, wood)
				_poly([[0.42, 0.3], [0.58, 0.3], [0.8, 0.62], [0.74, 0.88], [0.26, 0.88], [0.2, 0.62]], Color(0.75, 0.8, 0.78, 0.5))
				_poly([[0.26, 0.58], [0.74, 0.58], [0.78, 0.66], [0.72, 0.86], [0.28, 0.86], [0.22, 0.66]], c)
			elif item.begins_with("spirit_"):
				# A cat's skull-charm, glowing in the spirit's colour
				_ring(0.5, 0.52, 0.36, Color(c, 0.45), 0.05)
				_poly([[0.28, 0.38], [0.34, 0.16], [0.44, 0.32], [0.56, 0.32], [0.66, 0.16], [0.72, 0.38], [0.66, 0.72], [0.34, 0.72]], c)
				_dot(0.41, 0.48, 0.05, Color(0.1, 0.1, 0.15))
				_dot(0.59, 0.48, 0.05, Color(0.1, 0.1, 0.15))
				_poly([[0.46, 0.6], [0.54, 0.6], [0.5, 0.65]], Color(0.1, 0.1, 0.15))
			elif item.begins_with("pc_"):
				_piece(item.substr(3))
			elif item.begins_with("t_"):
				# A trophy of a great one: a shard of its land's colour
				_poly([[0.5, 0.1], [0.75, 0.45], [0.55, 0.9], [0.3, 0.55]], c)
				_poly([[0.5, 0.1], [0.75, 0.45], [0.52, 0.5]], c.lightened(0.35))
				_ring(0.5, 0.5, 0.42, Color(c, 0.4), 0.03)
			elif item.begins_with("book_") or item.begins_with("jpage_"):
				# A lost book: a worn cover, its spine, and the edge of its pages
				_poly([[0.22, 0.14], [0.78, 0.14], [0.78, 0.86], [0.22, 0.86]], c)
				_box(0.22, 0.14, 0.08, 0.72, c.darkened(0.35))
				_box(0.74, 0.18, 0.04, 0.64, Color(0.86, 0.82, 0.7))
				_ring(0.52, 0.45, 0.12, Color(0.9, 0.78, 0.4, 0.8), 0.03)
			elif WArms.WEAR.has(item):
				_wear(WArms.WEAR[item].slot, c, item)
			else:
				_dot(0.5, 0.5, 0.28, c)


func _seeds(c: Color) -> void:
	for p in [[0.2, 0.85], [0.3, 0.9], [0.8, 0.86]]:
		_dot(p[0], p[1], 0.05, c)


func _flask(c: Color, glow: bool) -> void:
	_box(0.42, 0.1, 0.16, 0.16, Color(0.45, 0.32, 0.2))
	_poly([[0.42, 0.26], [0.58, 0.26], [0.82, 0.62], [0.72, 0.88], [0.28, 0.88], [0.18, 0.62]], Color(0.75, 0.8, 0.82, 0.45))
	_poly([[0.25, 0.6], [0.75, 0.6], [0.7, 0.85], [0.3, 0.85]], c)
	if glow:
		_dot(0.5, 0.7, 0.08, Color(1, 1, 0.9))


func _wear(slot: String, c: Color, item := "") -> void:
	var cl := Color(0.55, 0.48, 0.4)
	match slot:
		"ears":
			_ears(item)
		"head":
			draw_arc(P(0.5, 0.62), 0.3 * _s, PI, TAU, 18, cl, 0.18 * _s, true)
			_box(0.12, 0.62, 0.76, 0.08, cl.darkened(0.2))
		"body":
			_poly([[0.3, 0.18], [0.7, 0.18], [0.88, 0.38], [0.76, 0.46], [0.72, 0.88], [0.28, 0.88], [0.24, 0.46], [0.12, 0.38]], cl)
			_poly([[0.42, 0.18], [0.58, 0.18], [0.5, 0.32]], cl.darkened(0.4))
		"feet":
			_poly([[0.3, 0.2], [0.5, 0.2], [0.5, 0.65], [0.85, 0.7], [0.85, 0.85], [0.3, 0.85]], cl)
		"eyes":
			_box(0.08, 0.44, 0.84, 0.08, cl.darkened(0.3))
			_dot(0.32, 0.48, 0.16, Color(0.78, 0.58, 0.32))
			_dot(0.68, 0.48, 0.16, Color(0.78, 0.58, 0.32))
			_dot(0.28, 0.44, 0.05, Color(1, 1, 1, 0.5))
			_dot(0.64, 0.44, 0.05, Color(1, 1, 1, 0.5))
		"face":
			_poly([[0.22, 0.3], [0.78, 0.3], [0.82, 0.58], [0.5, 0.8], [0.18, 0.58]], cl.darkened(0.15))
			_dot(0.36, 0.44, 0.08, Color(0.6, 0.66, 0.62))
			_dot(0.64, 0.44, 0.08, Color(0.6, 0.66, 0.62))
			_dot(0.5, 0.74, 0.12, cl.darkened(0.5))
		"neck":
			_poly([[0.15, 0.3], [0.85, 0.3], [0.8, 0.5], [0.2, 0.5]], cl)
			_poly([[0.55, 0.45], [0.72, 0.45], [0.68, 0.88], [0.52, 0.85]], cl.darkened(0.2))
		"cloak":
			_poly([[0.38, 0.14], [0.62, 0.14], [0.86, 0.88], [0.14, 0.88]], Color(0.5, 0.2, 0.15) if c.r > 0.5 else cl)
			_box(0.36, 0.14, 0.28, 0.07, cl.darkened(0.4))
		"hands":
			_poly([[0.3, 0.85], [0.3, 0.4], [0.38, 0.22], [0.46, 0.4], [0.5, 0.18], [0.58, 0.4], [0.64, 0.24], [0.7, 0.42], [0.82, 0.5], [0.72, 0.85]], cl)


## Hearing protection, each as it is: tufts of cotton, a corded pair of rolled plugs, padded muffs on an iron
## band, and the electronic pair (olive cups, a microphone on each, a gain knob and its small green light).
func _ears(item: String) -> void:
	match item:
		"cotton_plugs":
			for x in [0.3, 0.7]:
				var cw := Color(0.94, 0.93, 0.9)
				_dot(x, 0.52, 0.15, cw.darkened(0.12))
				_dot(x - 0.06, 0.46, 0.1, cw)
				_dot(x + 0.07, 0.48, 0.09, cw)
				_dot(x, 0.6, 0.09, cw.darkened(0.05))
				_dot(x + 0.03, 0.4, 0.06, Color(1, 1, 1))
		"earplugs":
			# Two rolled plugs, wax-yellow, joined by a cord
			var wax := Color(0.86, 0.68, 0.3)
			draw_arc(P(0.5, 0.42), 0.26 * _s, 0.15 * PI, 0.85 * PI, 16, Color(0.35, 0.3, 0.25), maxf(1.0, 0.03 * _s), true)
			for x in [0.26, 0.74]:
				_poly([[x - 0.09, 0.42], [x + 0.09, 0.42], [x + 0.07, 0.8], [x - 0.07, 0.8]], wax)
				_dot(x, 0.42, 0.09, wax.lightened(0.15))
				_dot(x, 0.8, 0.07, wax.darkened(0.15))
				_ln([x - 0.07, 0.56], [x + 0.07, 0.56], wax.darkened(0.25), 0.025)
				_ln([x - 0.07, 0.68], [x + 0.07, 0.68], wax.darkened(0.25), 0.025)
		"earmuffs", "electronic_earmuffs":
			var e := item == "electronic_earmuffs"
			var band := Color(0.42, 0.43, 0.46) if not e else Color(0.18, 0.18, 0.17)
			var cup := Color(0.5, 0.36, 0.24) if not e else Color(0.36, 0.42, 0.28)
			var pad := Color(0.22, 0.16, 0.12)
			draw_arc(P(0.5, 0.55), 0.34 * _s, PI * 1.02, TAU * 0.99, 22, band, maxf(1.0, 0.07 * _s), true)
			for sx in [-1, 1]:
				var x: float = 0.5 + sx * 0.32
				_box(x - 0.13, 0.42, 0.26, 0.4, pad)
				_box(x - 0.11 + sx * 0.03, 0.4, 0.22, 0.42, cup)
				_box(x - 0.11 + sx * 0.03, 0.4, 0.22, 0.05, cup.lightened(0.2))
				if e:
					_dot(x + sx * 0.03, 0.5, 0.045, Color(0.08, 0.08, 0.08))   # the microphone
			if e:
				_dot(0.82 + 0.03, 0.72, 0.05, Color(0.12, 0.12, 0.12))   # the gain knob
				_dot(0.18 - 0.03, 0.72, 0.03, Color(0.4, 1.0, 0.45))     # its light


func _gun(g: String) -> void:
	var dark := Color(0.42, 0.43, 0.46)
	var steel := Color(0.75, 0.77, 0.8)
	var wood := Color(0.66, 0.44, 0.26)
	var olive := Color(0.5, 0.56, 0.4)
	match g:
		"shotgun", "autoshotgun":
			_poly([[0.05, 0.42], [0.62, 0.42], [0.62, 0.5], [0.05, 0.5]], steel)
			_box(0.24, 0.5, 0.2, 0.07, wood)
			_poly([[0.6, 0.4], [0.72, 0.4], [0.95, 0.5], [0.92, 0.68], [0.72, 0.56], [0.6, 0.56]], wood)
		"machine_gun", "lmg", "smg":
			_box(0.05, 0.4, 0.55, 0.08, dark)
			_box(0.25, 0.48, 0.12, 0.22, dark)
			_box(0.55, 0.36, 0.2, 0.16, olive)
			_poly([[0.75, 0.38], [0.95, 0.4], [0.95, 0.58], [0.75, 0.52]], olive)
		"carbine":
			# A long rifle in one wooden stock, its box magazine under, and its sunglass sights
			_box(0.02, 0.44, 0.5, 0.05, dark)
			_poly([[0.22, 0.47], [0.62, 0.45], [0.7, 0.5], [0.98, 0.54], [0.96, 0.7], [0.68, 0.58], [0.22, 0.54]], wood)
			_box(0.44, 0.52, 0.08, 0.16, dark)
			_box(0.08, 0.38, 0.05, 0.07, Color(1.0, 0.72, 0.3))
			_box(0.6, 0.37, 0.05, 0.08, Color(1.0, 0.72, 0.3))
		"sniper":
			_box(0.02, 0.46, 0.62, 0.05, dark)
			_box(0.38, 0.32, 0.28, 0.08, dark)
			_poly([[0.3, 0.5], [0.66, 0.48], [0.98, 0.52], [0.95, 0.68], [0.66, 0.58], [0.3, 0.56]], wood)
		"pistol", "pistol9":
			_box(0.22, 0.32, 0.56, 0.14, dark)
			_poly([[0.52, 0.46], [0.72, 0.46], [0.78, 0.78], [0.58, 0.78]], wood)
		"hand_cannon":
			# Two short barrels side by side over a cut-down wooden fore-end, and a pistol grip
			_box(0.06, 0.34, 0.5, 0.07, steel)
			_box(0.06, 0.42, 0.5, 0.06, Color(0.55, 0.52, 0.5))
			_box(0.2, 0.48, 0.3, 0.08, wood)
			_box(0.54, 0.34, 0.16, 0.16, dark)
			_poly([[0.62, 0.46], [0.8, 0.46], [0.9, 0.8], [0.72, 0.82]], wood)
		"revolver":
			_box(0.12, 0.36, 0.4, 0.08, steel)
			_dot(0.56, 0.42, 0.11, steel)
			_poly([[0.58, 0.46], [0.76, 0.46], [0.84, 0.78], [0.64, 0.78]], wood)
		"rocket":
			_box(0.05, 0.38, 0.9, 0.16, olive)
			_box(0.3, 0.54, 0.08, 0.16, dark)
			_poly([[0.0, 0.36], [0.12, 0.36], [0.12, 0.56], [0.0, 0.56]], Color(0.45, 0.42, 0.36))
		"flamer":
			_box(0.08, 0.42, 0.62, 0.08, steel)
			_box(0.5, 0.5, 0.28, 0.22, Color(0.55, 0.22, 0.12))
			_box(0.7, 0.46, 0.08, 0.26, dark)
			_dot(0.08, 0.46, 0.06, Color(1.0, 0.6, 0.2))
		"minigun":
			for i in 3:
				_box(0.05, 0.38 + i * 0.06, 0.5, 0.04, steel)
			_box(0.5, 0.32, 0.3, 0.3, dark)
			_box(0.8, 0.5, 0.08, 0.2, dark)


## A gun part, seen from the side (the muzzle to the right). Each part has its own picture; a far land's part
## is drawn as the part it grows from, in the colour of its stuff (tint).
func _part(m: String, tint := Color(0, 0, 0, 0)) -> void:
	var dark := Color(0.5, 0.51, 0.54).lerp(Color(tint, 1.0), tint.a)
	var deep := dark.darkened(0.3)
	var lite := dark.lightened(0.3)
	var wood := Color(0.55, 0.38, 0.24).lerp(Color(tint, 1.0), tint.a)
	var brass := Color(0.82, 0.64, 0.32)
	var red := Color(1, 0.2, 0.15)
	var glass := Color(0.6, 0.8, 0.95, 0.45)
	var stock := [[0.08, 0.3], [0.58, 0.36], [0.9, 0.38], [0.9, 0.54], [0.58, 0.56], [0.16, 0.8], [0.08, 0.8]]
	match m:
		"red_dot":
			_box(0.25, 0.55, 0.5, 0.12, dark)
			_ring(0.5, 0.42, 0.18, dark, 0.07)
			_dot(0.5, 0.42, 0.05, red)
		"reflex":
			# An open glass, leaning back on a low rail
			_box(0.2, 0.62, 0.6, 0.1, dark)
			_poly([[0.34, 0.62], [0.42, 0.26], [0.64, 0.26], [0.7, 0.62]], glass)
			_ln([0.34, 0.62], [0.42, 0.26], dark, 0.06)
			_ln([0.42, 0.26], [0.64, 0.26], dark, 0.06)
			_ln([0.64, 0.26], [0.7, 0.62], dark, 0.06)
			_dot(0.54, 0.44, 0.045, red)
		"holo":
			# A boxed window with a ring to aim by
			_box(0.18, 0.62, 0.64, 0.12, dark)
			_poly([[0.26, 0.26], [0.74, 0.26], [0.74, 0.62], [0.26, 0.62]], glass)
			for e in [[[0.26, 0.26], [0.74, 0.26]], [[0.74, 0.26], [0.74, 0.62]], [[0.26, 0.26], [0.26, 0.62]]]:
				_ln(e[0], e[1], dark, 0.08)
			_ring(0.5, 0.44, 0.09, red, 0.025)
			_dot(0.5, 0.44, 0.02, red)
		"scope":
			_box(0.15, 0.4, 0.7, 0.16, dark)
			_box(0.08, 0.36, 0.12, 0.24, dark)
			_box(0.8, 0.36, 0.12, 0.24, dark)
			_box(0.35, 0.56, 0.06, 0.12, dark)
			_box(0.6, 0.56, 0.06, 0.12, dark)
		"combat_scope":
			# Short and stout
			_box(0.24, 0.36, 0.52, 0.22, dark)
			_box(0.14, 0.32, 0.14, 0.3, dark)
			_box(0.72, 0.3, 0.16, 0.34, dark)
			_box(0.86, 0.34, 0.03, 0.26, glass)
			_box(0.4, 0.58, 0.2, 0.12, deep)
		"foregrip":
			_box(0.2, 0.25, 0.6, 0.1, dark)
			_poly([[0.42, 0.35], [0.6, 0.35], [0.58, 0.85], [0.44, 0.85]], dark)
		"angled_grip":
			_box(0.16, 0.25, 0.68, 0.1, dark)
			_poly([[0.3, 0.35], [0.76, 0.35], [0.4, 0.72], [0.3, 0.72]], dark)
		"slim_grip":
			_box(0.2, 0.25, 0.6, 0.1, dark)
			_poly([[0.46, 0.35], [0.56, 0.35], [0.55, 0.88], [0.47, 0.88]], dark)
			for i in 4:
				_box(0.47, 0.44 + i * 0.1, 0.08, 0.02, deep)
		"gun_light":
			# A lamp on its clamp: the body, a broad head with its lens to the right, the clamp's foot under it
			var tan := Color(0.62, 0.55, 0.4).lerp(Color(tint, 1.0), tint.a)
			_box(0.14, 0.38, 0.12, 0.2, deep)
			_box(0.26, 0.4, 0.34, 0.16, tan)
			_box(0.6, 0.32, 0.2, 0.32, tan)
			for i in 3:
				_box(0.63 + i * 0.05, 0.32, 0.02, 0.32, tan.darkened(0.25))
			_box(0.8, 0.34, 0.05, 0.28, Color(1.0, 0.92, 0.7))
			_box(0.34, 0.56, 0.24, 0.12, deep)
			_dot(0.88, 0.48, 0.05, Color(1.0, 0.92, 0.7, 0.5))
		"bipod":
			# A grip whose legs fold out
			_box(0.2, 0.22, 0.6, 0.1, dark)
			_poly([[0.44, 0.32], [0.56, 0.32], [0.55, 0.6], [0.45, 0.6]], dark)
			_ln([0.47, 0.58], [0.26, 0.9], lite, 0.05)
			_ln([0.53, 0.58], [0.74, 0.9], lite, 0.05)
		"suppressor":
			_box(0.1, 0.38, 0.8, 0.22, dark)
			for i in 4:
				_box(0.2 + i * 0.16, 0.38, 0.02, 0.22, Color(0.4, 0.4, 0.42))
		"heavy_suppressor":
			# A thick can
			_box(0.06, 0.3, 0.88, 0.36, deep)
			_box(0.06, 0.34, 0.88, 0.06, dark)
			for i in 5:
				_box(0.16 + i * 0.15, 0.3, 0.03, 0.36, dark.darkened(0.45))
		"compensator":
			# A short muzzle with ports cut along its top
			_box(0.22, 0.38, 0.56, 0.24, dark)
			for i in 3:
				_box(0.34 + i * 0.14, 0.38, 0.07, 0.08, Color(0.12, 0.12, 0.13))
			_box(0.1, 0.44, 0.12, 0.12, deep)
		"muzzle_brake":
			# A broad brake: plates either side of the bore
			_box(0.12, 0.44, 0.76, 0.12, dark)
			for i in 3:
				_box(0.32 + i * 0.18, 0.28, 0.06, 0.44, dark)
		"flash_hider":
			# A tube that splits into prongs
			_box(0.1, 0.4, 0.4, 0.2, dark)
			for y in [0.4, 0.47, 0.54]:
				_box(0.5, y, 0.36, 0.05, dark)
		"ext_mag":
			_poly([[0.38, 0.1], [0.62, 0.1], [0.7, 0.9], [0.46, 0.9]], dark)
			for i in 4:
				_box(0.44, 0.2 + i * 0.16, 0.18, 0.03, brass)
		"long_barrel":
			# Long and thin, a post at the muzzle
			_box(0.04, 0.45, 0.92, 0.1, dark)
			_box(0.04, 0.42, 0.14, 0.16, deep)
			_box(0.84, 0.36, 0.04, 0.09, deep)
			_box(0.92, 0.43, 0.04, 0.14, lite)
		"sawn_barrel":
			# Two short barrels, cut ragged
			_box(0.16, 0.36, 0.5, 0.12, dark)
			_box(0.16, 0.5, 0.5, 0.12, dark)
			_poly([[0.66, 0.36], [0.72, 0.4], [0.68, 0.46], [0.74, 0.52], [0.68, 0.58], [0.72, 0.62], [0.66, 0.62]], lite)
			_box(0.1, 0.34, 0.1, 0.3, deep)
		"heavy_barrel":
			# Thick walled, fluted
			_box(0.08, 0.36, 0.84, 0.26, dark)
			for y in [0.42, 0.5, 0.56]:
				_box(0.2, y, 0.62, 0.025, deep)
			_box(0.86, 0.34, 0.06, 0.3, deep)
		"light_stock":
			# A frame of bent rod
			for e in [[[0.1, 0.3], [0.9, 0.4]], [[0.1, 0.78], [0.9, 0.52]], [[0.1, 0.3], [0.1, 0.78]], [[0.4, 0.35], [0.4, 0.68]]]:
				_ln(e[0], e[1], dark, 0.06)
			_box(0.82, 0.36, 0.1, 0.2, deep)
		"padded_stock":
			_poly(stock, wood)
			_poly([[0.04, 0.28], [0.16, 0.3], [0.2, 0.8], [0.04, 0.82]], Color(0.62, 0.5, 0.36).lerp(Color(tint, 1.0), tint.a * 0.5))
			for i in 3:
				_box(0.08, 0.4 + i * 0.14, 0.08, 0.025, Color(0.4, 0.3, 0.2))
		"heavy_stock":
			_poly([[0.06, 0.24], [0.58, 0.32], [0.92, 0.34], [0.92, 0.58], [0.58, 0.62], [0.16, 0.86], [0.06, 0.86]], wood)
			_ln([0.2, 0.4], [0.8, 0.44], wood.darkened(0.25), 0.03)
			_ln([0.2, 0.6], [0.7, 0.54], wood.darkened(0.25), 0.03)
			_box(0.04, 0.24, 0.05, 0.62, deep)
		"rapid_receiver":
			# A light action, cut away to save weight
			_box(0.14, 0.32, 0.72, 0.32, dark)
			for i in 3:
				_dot(0.3 + i * 0.16, 0.5, 0.05, Color(0.12, 0.12, 0.13))
			_box(0.56, 0.36, 0.2, 0.08, lite)
		"heavy_receiver":
			# A thick action, bolted
			_box(0.1, 0.26, 0.8, 0.44, deep)
			_box(0.1, 0.26, 0.8, 0.08, dark)
			for x in [0.2, 0.8]:
				for y in [0.42, 0.6]:
					_dot(x, y, 0.035, lite)
			_box(0.5, 0.4, 0.22, 0.1, Color(0.12, 0.12, 0.13))
		"smooth_receiver":
			# Polished and oiled
			_box(0.14, 0.32, 0.72, 0.32, dark)
			_poly([[0.2, 0.36], [0.5, 0.36], [0.36, 0.44], [0.2, 0.44]], Color(1, 1, 1, 0.45))
			_poly([[0.7, 0.66], [0.75, 0.76], [0.72, 0.84], [0.66, 0.8], [0.66, 0.74]], Color(0.75, 0.6, 0.25))
		"piercing_rounds", "hollow_rounds", "dome_rounds":
			# Three rounds standing, their tips telling the load
			for i in 3:
				var x := 0.24 + i * 0.2
				_box(x, 0.46, 0.14, 0.38, brass)
				_box(x, 0.8, 0.14, 0.04, brass.darkened(0.25))
				match m:
					"piercing_rounds":
						_poly([[x, 0.46], [x + 0.14, 0.46], [x + 0.07, 0.14]], Color(0.25, 0.25, 0.28))
					"hollow_rounds":
						_poly([[x, 0.46], [x + 0.14, 0.46], [x + 0.12, 0.28], [x + 0.02, 0.28]], Color(0.75, 0.5, 0.35))
						_box(x + 0.05, 0.28, 0.04, 0.06, Color(0.2, 0.12, 0.08))
					_:
						_poly([[x, 0.46], [x + 0.14, 0.46], [x + 0.11, 0.22], [x + 0.03, 0.22]], Color(0.62, 0.62, 0.62))
						_box(x + 0.05, 0.2, 0.04, 0.06, Color(0.85, 0.85, 0.85))
		_:
			var look := ArmsDB.part_look(m)
			if look != m:
				var at: Dictionary = ArmsDB.ATTACHMENTS.get(m, {})
				_part(look, at.get("tint", Color(0.85, 0.7, 0.4, 0.5)))
			else:
				_box(0.2, 0.4, 0.6, 0.2, dark)


func _piece(k: String) -> void:
	var wood := Color(0.55, 0.38, 0.24)
	var stone := Color(0.55, 0.53, 0.5)
	var cloth := Color(0.6, 0.55, 0.45)
	match k:
		"floor":
			_poly([[0.05, 0.6], [0.5, 0.38], [0.95, 0.6], [0.5, 0.82]], wood)
			_ln([0.27, 0.49], [0.72, 0.71], wood.darkened(0.3), 0.02)
		"wall", "window", "doorway", "stonewall", "palisade":
			var c := stone if k == "stonewall" else wood
			_box(0.15, 0.18, 0.7, 0.66, c)
			for i in 3:
				_ln([0.15, 0.36 + i * 0.16], [0.85, 0.36 + i * 0.16], c.darkened(0.3), 0.02)
			if k == "window":
				_box(0.38, 0.32, 0.24, 0.2, Color(0.15, 0.2, 0.25))
			elif k == "doorway":
				_box(0.38, 0.44, 0.24, 0.4, Color(0.08, 0.08, 0.08))
			elif k == "palisade":
				for i in 5:
					_poly([[0.15 + i * 0.14, 0.18], [0.22 + i * 0.14, 0.06], [0.29 + i * 0.14, 0.18]], c)
		"door":
			_box(0.3, 0.12, 0.4, 0.76, wood)
			_dot(0.62, 0.52, 0.04, Color(0.75, 0.62, 0.3))
		"roof":
			_poly([[0.05, 0.7], [0.5, 0.2], [0.95, 0.7]], wood.darkened(0.15))
			_box(0.05, 0.7, 0.9, 0.06, wood.darkened(0.35))
		"stairs":
			for i in 4:
				_box(0.15 + i * 0.175, 0.75 - i * 0.18, 0.175, 0.13 + i * 0.18, wood.darkened(0.06 * i))
		"campfire":
			_ln([0.2, 0.82], [0.8, 0.7], wood, 0.07)
			_ln([0.2, 0.7], [0.8, 0.82], wood, 0.07)
			_poly([[0.3, 0.72], [0.45, 0.25], [0.55, 0.45], [0.62, 0.2], [0.72, 0.72]], Color(1.0, 0.6, 0.2))
			_poly([[0.42, 0.72], [0.5, 0.42], [0.6, 0.72]], Color(1.0, 0.88, 0.45))
		"grill":
			_box(0.15, 0.55, 0.7, 0.3, Color(0.5, 0.48, 0.45))
			_box(0.18, 0.5, 0.64, 0.06, Color(1.0, 0.5, 0.2))
			for i in 5:
				_ln([0.18 + i * 0.16, 0.44], [0.18 + i * 0.16, 0.52], Color(0.3, 0.3, 0.32), 0.03)
			_ln([0.12, 0.44], [0.88, 0.44], Color(0.3, 0.3, 0.32), 0.05)
		"oven":
			_poly([[0.12, 0.82], [0.12, 0.5], [0.3, 0.26], [0.5, 0.2], [0.7, 0.26], [0.88, 0.5], [0.88, 0.82]], Color(0.6, 0.55, 0.5))
			_poly([[0.36, 0.82], [0.36, 0.6], [0.5, 0.5], [0.64, 0.6], [0.64, 0.82]], Color(0.12, 0.08, 0.06))
			_poly([[0.42, 0.82], [0.46, 0.7], [0.5, 0.74], [0.55, 0.68], [0.58, 0.82]], Color(1.0, 0.6, 0.2))
		"cookpot", "stove":
			_ln([0.2, 0.2], [0.2, 0.85], Color(0.4, 0.4, 0.42), 0.04)
			_ln([0.8, 0.2], [0.8, 0.85], Color(0.4, 0.4, 0.42), 0.04)
			_ln([0.18, 0.22], [0.82, 0.22], Color(0.4, 0.4, 0.42), 0.04)
			_poly([[0.3, 0.4], [0.7, 0.4], [0.65, 0.7], [0.35, 0.7]], Color(0.25, 0.25, 0.27))
		"torch", "lamp":
			_picture("torchwood" if k == "torch" else "oil", {}, Color(0.75, 0.55, 0.2))
		"bedroll", "bed":
			_poly([[0.08, 0.62], [0.92, 0.52], [0.92, 0.7], [0.08, 0.8]], cloth)
			_dot(0.2, 0.66, 0.1, cloth.lightened(0.2))
		"chest":
			_box(0.15, 0.4, 0.7, 0.42, wood)
			_box(0.15, 0.28, 0.7, 0.14, wood.lightened(0.1))
			_box(0.45, 0.42, 0.1, 0.1, Color(0.75, 0.62, 0.3))
		"armoury":
			# A bench, and a rack of guns standing behind it
			_box(0.12, 0.14, 0.05, 0.42, wood.darkened(0.3))
			_box(0.83, 0.14, 0.05, 0.42, wood.darkened(0.3))
			_box(0.12, 0.18, 0.76, 0.04, wood.darkened(0.3))
			for x in [0.3, 0.48, 0.66]:
				_box(x, 0.1, 0.05, 0.36, Color(0.3, 0.31, 0.33))
				_box(x - 0.02, 0.36, 0.09, 0.1, wood)
			_box(0.08, 0.56, 0.84, 0.1, wood)
			_box(0.14, 0.66, 0.07, 0.26, wood.darkened(0.2))
			_box(0.79, 0.66, 0.07, 0.26, wood.darkened(0.2))
		"bench":
			_box(0.08, 0.38, 0.84, 0.1, wood)
			_box(0.14, 0.48, 0.07, 0.4, wood.darkened(0.2))
			_box(0.79, 0.48, 0.07, 0.4, wood.darkened(0.2))
			_ln([0.4, 0.35], [0.6, 0.15], Color(0.6, 0.62, 0.64), 0.05)
		"planter":
			_box(0.12, 0.55, 0.76, 0.3, wood)
			for i in 3:
				_ln([0.3 + i * 0.2, 0.55], [0.3 + i * 0.2, 0.3], Color(0.45, 0.62, 0.36), 0.05)
				_dot(0.3 + i * 0.2, 0.28, 0.06, Color(0.5, 0.7, 0.4))
		"coop":
			_box(0.2, 0.42, 0.6, 0.36, wood)
			_poly([[0.12, 0.44], [0.5, 0.14], [0.88, 0.44]], wood.darkened(0.3))
			_box(0.44, 0.56, 0.14, 0.22, Color(0.12, 0.1, 0.08))
			_ln([0.2, 0.78], [0.2, 0.9], wood.darkened(0.2), 0.05)
			_ln([0.8, 0.78], [0.8, 0.9], wood.darkened(0.2), 0.05)
		"featherbed":
			_box(0.12, 0.5, 0.76, 0.22, Color(0.92, 0.9, 0.84))
			_box(0.16, 0.38, 0.22, 0.14, Color(0.96, 0.95, 0.9))
			_box(0.4, 0.46, 0.48, 0.26, Color(0.6, 0.55, 0.45))
		"smokehouse":
			_box(0.2, 0.42, 0.6, 0.44, wood)
			_poly([[0.12, 0.46], [0.5, 0.16], [0.88, 0.46]], wood.darkened(0.35))
			_box(0.6, 0.12, 0.1, 0.18, stone)
			_dot(0.65, 0.08, 0.05, Color(0.6, 0.6, 0.6, 0.6))
			for i in 3:
				_box(0.3 + i * 0.14, 0.54, 0.08, 0.16, Color(0.4, 0.2, 0.14))
		"watch_fire":
			_box(0.38, 0.32, 0.24, 0.56, stone)
			_box(0.3, 0.84, 0.4, 0.08, stone.darkened(0.3))
			_poly([[0.26, 0.24], [0.74, 0.24], [0.66, 0.34], [0.34, 0.34]], Color(0.3, 0.3, 0.32))
			_poly([[0.36, 0.24], [0.5, 0.04], [0.64, 0.24]], Color(1.0, 0.62, 0.25))
			_poly([[0.44, 0.24], [0.5, 0.12], [0.56, 0.24]], Color(1.0, 0.88, 0.5))
		"well":
			_box(0.18, 0.56, 0.64, 0.3, stone)
			_ln([0.24, 0.56], [0.24, 0.2], wood, 0.05)
			_ln([0.76, 0.56], [0.76, 0.2], wood, 0.05)
			_poly([[0.14, 0.24], [0.5, 0.06], [0.86, 0.24]], Color(0.6, 0.5, 0.3))
			_ln([0.24, 0.3], [0.76, 0.3], wood.darkened(0.3), 0.04)
			_box(0.44, 0.38, 0.12, 0.12, wood.darkened(0.1))
		"ledger_board":
			_box(0.14, 0.16, 0.72, 0.5, wood)
			_ln([0.22, 0.66], [0.22, 0.92], wood.darkened(0.3), 0.05)
			_ln([0.78, 0.66], [0.78, 0.92], wood.darkened(0.3), 0.05)
			for q in [[0.2, 0.22], [0.5, 0.26], [0.32, 0.44]]:
				_box(q[0], q[1], 0.22, 0.18, Color(0.88, 0.84, 0.72))
		"cat_wheel":
			_ln([0.2, 0.9], [0.5, 0.5], Color(0.45, 0.34, 0.2), 0.06)
			_ln([0.8, 0.9], [0.5, 0.5], Color(0.45, 0.34, 0.2), 0.06)
			_ring(0.5, 0.5, 0.34, Color(0.62, 0.48, 0.3), 0.08)
			for i in 6:
				var a := TAU * i / 6.0
				_ln([0.5, 0.5], [0.5 + cos(a) * 0.32, 0.5 + sin(a) * 0.32], Color(0.4, 0.4, 0.42), 0.025)
			_dot(0.5, 0.5, 0.05, Color(0.4, 0.4, 0.42))
		"chart_table":
			_box(0.08, 0.5, 0.84, 0.08, wood)
			for x in [0.14, 0.8]:
				_ln([x, 0.58], [x, 0.88], wood.darkened(0.3), 0.05)
			_poly([[0.2, 0.48], [0.3, 0.14], [0.72, 0.14], [0.66, 0.48]], Color(0.33, 0.28, 0.22))
			_poly([[0.22, 0.48], [0.28, 0.26], [0.52, 0.2], [0.6, 0.36], [0.5, 0.48]], Color(0.87, 0.8, 0.63))
			_dot(0.76, 0.4, 0.05, Color(0.15, 0.15, 0.18))
		"cat_basket":
			_poly([[0.12, 0.5], [0.88, 0.5], [0.8, 0.8], [0.2, 0.8]], Color(0.6, 0.48, 0.28))
			_box(0.16, 0.44, 0.68, 0.08, Color(0.75, 0.7, 0.62))
			for i in 4:
				_ln([0.26 + i * 0.16, 0.54], [0.26 + i * 0.16, 0.78], Color(0.45, 0.34, 0.2), 0.02)
		"sentry":
			_box(0.3, 0.82, 0.4, 0.1, Color(0.55, 0.55, 0.56))
			_ln([0.5, 0.82], [0.5, 0.45], Color(0.35, 0.35, 0.38), 0.07)
			_box(0.34, 0.3, 0.32, 0.18, Color(0.38, 0.38, 0.4))
			_ln([0.34, 0.37], [0.1, 0.37], Color(0.55, 0.32, 0.2), 0.04)
			_dot(0.6, 0.39, 0.07, Color(0.6, 0.38, 0.22))
		"long_table":
			_box(0.08, 0.44, 0.84, 0.08, wood)
			for x in [0.14, 0.8]:
				_ln([x, 0.52], [x, 0.84], wood.darkened(0.3), 0.05)
			_box(0.06, 0.66, 0.88, 0.05, wood.darkened(0.15))
			for x in [0.24, 0.5, 0.76]:
				_dot(x, 0.42, 0.05, Color(0.85, 0.82, 0.75))
		"oil_trench":
			_poly([[0.08, 0.5], [0.92, 0.5], [0.84, 0.72], [0.16, 0.72]], Color(0.5, 0.5, 0.52))
			_poly([[0.16, 0.54], [0.84, 0.54], [0.78, 0.68], [0.22, 0.68]], Color(0.08, 0.07, 0.06))
			for x in [0.3, 0.5, 0.7]:
				_poly([[x - 0.07, 0.54], [x, 0.3], [x + 0.07, 0.54]], Color(1.0, 0.6, 0.25))
		"tripwire":
			_ln([0.18, 0.88], [0.18, 0.45], wood, 0.06)
			_ln([0.82, 0.88], [0.82, 0.45], wood, 0.06)
			_ln([0.18, 0.6], [0.82, 0.6], Color(0.72, 0.73, 0.75), 0.02)
			_box(0.13, 0.22, 0.1, 0.24, Color(0.75, 0.25, 0.18))
			_dot(0.18, 0.18, 0.06, Color(1.0, 0.6, 0.4))
		"rack":
			for x in [0.2, 0.8]:
				_ln([x, 0.9], [x, 0.15], wood, 0.06)
			for y in [0.25, 0.5]:
				_ln([0.15, y], [0.85, y], wood.darkened(0.2), 0.04)
				for i in 3:
					_poly([[0.3 + i * 0.2, y], [0.25 + i * 0.2, y + 0.2], [0.35 + i * 0.2, y + 0.2]], Color(0.55, 0.42, 0.22))
		"portal":
			_poly([[0.3, 0.9], [0.35, 0.2], [0.5, 0.08], [0.65, 0.2], [0.7, 0.9]], stone)
			_dot(0.5, 0.4, 0.08, Color(0.6, 0.85, 1.0))
		"trophy_hall":
			_box(0.12, 0.18, 0.76, 0.62, wood.darkened(0.2))
			for i in 3:
				_box(0.18 + i * 0.23, 0.3, 0.18, 0.24, stone)
				_dot(0.27 + i * 0.23, 0.42, 0.06, Color(1.0, 0.75, 0.35))
			_box(0.08, 0.8, 0.84, 0.08, stone.darkened(0.2))
		"keepsake_shelf":
			_box(0.18, 0.1, 0.64, 0.82, wood.darkened(0.25))
			for i in 3:
				_box(0.2, 0.32 + i * 0.22, 0.6, 0.04, wood)
				_dot(0.32 + i * 0.12, 0.27 + i * 0.22, 0.05, [Color(0.95, 0.78, 0.3), Color(0.7, 0.8, 0.9), Color(0.6, 0.75, 0.55)][i])
				_dot(0.62 - i * 0.08, 0.27 + i * 0.22, 0.04, Color(0.85, 0.6, 0.4))
		"shrine":
			_box(0.15, 0.6, 0.7, 0.26, stone)
			_poly([[0.42, 0.6], [0.45, 0.12], [0.5, 0.06], [0.55, 0.12], [0.58, 0.6]], stone.darkened(0.2))
			_dot(0.5, 0.52, 0.08, Color(1.0, 0.7, 0.35))
		"tent":
			_poly([[0.1, 0.85], [0.5, 0.15], [0.9, 0.85]], Color(0.72, 0.64, 0.5))
			_poly([[0.42, 0.85], [0.5, 0.45], [0.58, 0.85]], Color(0.2, 0.17, 0.14))
		"barrel":
			_box(0.28, 0.15, 0.44, 0.72, wood)
			_box(0.26, 0.3, 0.48, 0.05, Color(0.45, 0.45, 0.48))
			_box(0.26, 0.67, 0.48, 0.05, Color(0.45, 0.45, 0.48))
		"furnace":
			_box(0.2, 0.62, 0.6, 0.26, stone)
			_poly([[0.26, 0.62], [0.34, 0.3], [0.66, 0.3], [0.74, 0.62]], stone.darkened(0.12))
			_box(0.42, 0.1, 0.16, 0.22, stone.darkened(0.25))
			_box(0.4, 0.66, 0.2, 0.14, Color(1.0, 0.55, 0.2))
			_dot(0.5, 0.7, 0.05, Color(1.0, 0.85, 0.45))
		"anvil":
			_poly([[0.12, 0.35], [0.85, 0.35], [0.7, 0.5], [0.3, 0.5]], Color(0.42, 0.43, 0.46))
			_box(0.4, 0.5, 0.2, 0.25, Color(0.35, 0.36, 0.38))
			_box(0.28, 0.75, 0.44, 0.1, Color(0.35, 0.36, 0.38))
		"brazier":
			_box(0.32, 0.55, 0.36, 0.32, stone)
			_poly([[0.2, 0.42], [0.8, 0.42], [0.7, 0.56], [0.3, 0.56]], Color(0.35, 0.36, 0.38))
			_poly([[0.34, 0.44], [0.44, 0.16], [0.52, 0.3], [0.6, 0.12], [0.68, 0.44]], Color(1.0, 0.6, 0.2))
		"lamppost":
			_box(0.46, 0.2, 0.07, 0.7, Color(0.3, 0.3, 0.32))
			_ln([0.5, 0.22], [0.7, 0.22], Color(0.3, 0.3, 0.32), 0.04)
			_box(0.64, 0.24, 0.12, 0.16, Color(1.0, 0.78, 0.45))
			_box(0.36, 0.86, 0.28, 0.06, stone)
		"strongbox":
			_box(0.12, 0.36, 0.76, 0.48, wood.darkened(0.15))
			for x in [0.2, 0.74]:
				_box(x, 0.36, 0.06, 0.48, Color(0.42, 0.43, 0.46))
			_box(0.45, 0.5, 0.1, 0.12, Color(0.75, 0.62, 0.3))
		"watchtower":
			_poly([[0.22, 0.1], [0.5, 0.02], [0.78, 0.1]], wood.darkened(0.25))
			_box(0.2, 0.1, 0.6, 0.18, wood)
			for x in [0.24, 0.7]:
				_ln([x, 0.28], [x - 0.08 if x < 0.5 else x + 0.08, 0.9], wood.darkened(0.2), 0.05)
			_ln([0.22, 0.6], [0.78, 0.6], wood.darkened(0.3), 0.03)
		"banner":
			_ln([0.3, 0.08], [0.3, 0.92], wood.darkened(0.2), 0.04)
			_poly([[0.32, 0.12], [0.78, 0.12], [0.78, 0.66], [0.55, 0.56], [0.32, 0.66]], Color(0.62, 0.2, 0.18))
			_dot(0.55, 0.34, 0.08, Color(0.95, 0.75, 0.4))
		"barricade":
			for i in 5:
				_poly([[0.12 + i * 0.16, 0.86], [0.12 + i * 0.16, 0.24], [0.19 + i * 0.16, 0.1], [0.26 + i * 0.16, 0.24], [0.26 + i * 0.16, 0.86]], wood)
			for y in [0.36, 0.7]:
				_box(0.08, y, 0.84, 0.06, Color(0.62, 0.3, 0.2))
		"dome_barricade":
			_poly([[0.1, 0.86], [0.1, 0.3], [0.5, 0.14], [0.9, 0.3], [0.9, 0.86]], Color(0.44, 0.43, 0.41))
			for y in [0.42, 0.68]:
				_box(0.1, y, 0.8, 0.05, Color(0.3, 0.3, 0.3))
			for x in [0.2, 0.5, 0.8]:
				_dot(x, 0.55, 0.03, Color(0.7, 0.7, 0.68))
		"lens_lamp":
			_box(0.46, 0.2, 0.07, 0.7, Color(0.44, 0.43, 0.41))
			_ln([0.5, 0.22], [0.7, 0.22], Color(0.44, 0.43, 0.41), 0.04)
			_dot(0.7, 0.32, 0.1, Color(0.8, 0.9, 1.0))
			_box(0.36, 0.86, 0.28, 0.06, stone)
		"far_hearth":
			_box(0.08, 0.58, 0.84, 0.26, stone)
			_box(0.08, 0.56, 0.84, 0.05, Color(0.6, 0.74, 0.86))
			for i in 3:
				_poly([[0.18 + i * 0.24, 0.58], [0.26 + i * 0.24, 0.3], [0.34 + i * 0.24, 0.58]], Color(1.0, 0.55, 0.2))
		"pelt_bed":
			_box(0.12, 0.5, 0.76, 0.26, wood)
			_box(0.12, 0.4, 0.76, 0.14, Color(0.9, 0.9, 0.88))
			_box(0.12, 0.4, 0.2, 0.14, Color(0.5, 0.48, 0.44))
		"spikes":
			for i in 3:
				_ln([0.15 + i * 0.3, 0.85], [0.3 + i * 0.25, 0.2], wood, 0.07)
			_ln([0.1, 0.65], [0.9, 0.65], wood.darkened(0.3), 0.06)
		"slope":
			_poly([[0.08, 0.8], [0.92, 0.36], [0.92, 0.46], [0.08, 0.9]], wood.darkened(0.15))
			_box(0.08, 0.78, 0.84, 0.04, wood.darkened(0.35))
			_box(0.86, 0.36, 0.06, 0.48, wood.darkened(0.4))
		"gable":
			_poly([[0.1, 0.84], [0.9, 0.84], [0.9, 0.3]], wood)
			_ln([0.1, 0.84], [0.9, 0.3], wood.darkened(0.35), 0.05)
			_box(0.1, 0.82, 0.8, 0.05, wood.darkened(0.35))
		"half_wall":
			_box(0.12, 0.52, 0.76, 0.34, wood)
			_box(0.1, 0.48, 0.8, 0.06, wood.darkened(0.35))
			_ln([0.12, 0.68], [0.88, 0.68], wood.darkened(0.3), 0.02)
		"railing":
			for x in [0.14, 0.5, 0.86]:
				_box(x - 0.03, 0.36, 0.06, 0.52, wood.darkened(0.2))
			for y in [0.38, 0.6]:
				_box(0.1, y, 0.8, 0.05, wood.darkened(0.3))
		"pillar":
			_box(0.42, 0.18, 0.16, 0.7, wood.darkened(0.1))
			_box(0.36, 0.14, 0.28, 0.06, wood.darkened(0.35))
			_box(0.36, 0.84, 0.28, 0.06, wood.darkened(0.35))
		"gate":
			_box(0.1, 0.2, 0.08, 0.66, wood.darkened(0.35))
			_box(0.82, 0.2, 0.08, 0.66, wood.darkened(0.35))
			for i in 5:
				_box(0.2 + i * 0.12, 0.3, 0.1, 0.5, wood)
			_box(0.18, 0.34, 0.64, 0.05, wood.darkened(0.3))
			_box(0.18, 0.72, 0.64, 0.05, wood.darkened(0.3))
			_ln([0.2, 0.36], [0.8, 0.72], wood.darkened(0.3), 0.04)
		"iron_fence":
			_box(0.08, 0.8, 0.84, 0.08, stone)
			for i in 6:
				var x := 0.14 + i * 0.14
				_ln([x, 0.8], [x, 0.26], Color(0.3, 0.3, 0.32), 0.03)
				_poly([[x - 0.03, 0.27], [x, 0.18], [x + 0.03, 0.27]], Color(0.3, 0.3, 0.32))
			_ln([0.1, 0.38], [0.9, 0.38], Color(0.3, 0.3, 0.32), 0.03)
		"candles":
			_ln([0.5, 0.86], [0.5, 0.5], Color(0.3, 0.3, 0.32), 0.04)
			_ln([0.26, 0.5], [0.74, 0.5], Color(0.3, 0.3, 0.32), 0.04)
			for x in [0.26, 0.5, 0.74]:
				_box(x - 0.04, 0.32, 0.08, 0.18, Color(0.92, 0.88, 0.76))
				_poly([[x - 0.03, 0.31], [x, 0.18], [x + 0.03, 0.31]], Color(1.0, 0.75, 0.3))
		"paw_stone":
			_poly([[0.28, 0.88], [0.24, 0.4], [0.36, 0.14], [0.64, 0.14], [0.76, 0.4], [0.72, 0.88]], Color(0.86, 0.84, 0.8))
			var gold := Color(0.86, 0.68, 0.3)
			_dot(0.5, 0.56, 0.09, gold)
			for t in 4:
				var a := -0.9 + t * 0.6
				_dot(0.5 + sin(a) * 0.14, 0.56 - cos(a) * 0.14, 0.035, gold)
		"lantern":
			_box(0.24, 0.1, 0.06, 0.8, wood.darkened(0.3))
			_ln([0.27, 0.16], [0.66, 0.16], Color(0.3, 0.3, 0.32), 0.03)
			_box(0.56, 0.24, 0.2, 0.26, Color(0.3, 0.3, 0.32))
			_box(0.59, 0.28, 0.14, 0.18, Color(1.0, 0.78, 0.45))
		"chimney":
			_poly([[0.05, 0.9], [0.95, 0.56], [0.95, 0.66], [0.05, 1.0]], wood.darkened(0.2))
			_box(0.56, 0.2, 0.22, 0.5, stone)
			_box(0.52, 0.16, 0.3, 0.06, stone.darkened(0.3))
			_dot(0.62, 0.1, 0.06, Color(0.7, 0.7, 0.7, 0.7))
			_dot(0.72, 0.04, 0.05, Color(0.7, 0.7, 0.7, 0.5))
		"bell":
			for x in [0.2, 0.8]:
				_ln([x, 0.9], [x, 0.14], wood.darkened(0.2), 0.05)
			_ln([0.14, 0.16], [0.86, 0.16], wood, 0.06)
			_poly([[0.42, 0.2], [0.58, 0.2], [0.66, 0.56], [0.34, 0.56]], Color(0.75, 0.56, 0.25))
			_dot(0.5, 0.6, 0.04, Color(0.3, 0.3, 0.32))
		"gargoyle":
			_poly([[0.2, 0.88], [0.26, 0.5], [0.38, 0.3], [0.32, 0.14], [0.46, 0.22], [0.62, 0.22], [0.76, 0.12], [0.7, 0.32], [0.8, 0.5], [0.82, 0.88]], Color(0.32, 0.31, 0.3))
			_dot(0.44, 0.34, 0.03, Color(0.85, 0.5, 0.2))
			_dot(0.6, 0.34, 0.03, Color(0.85, 0.5, 0.2))
		"fountain":
			_poly([[0.1, 0.62], [0.9, 0.62], [0.8, 0.86], [0.2, 0.86]], stone)
			_box(0.44, 0.3, 0.12, 0.32, stone.darkened(0.1))
			_box(0.14, 0.6, 0.72, 0.05, Color(0.35, 0.6, 0.75))
			_dot(0.5, 0.26, 0.08, Color(0.45, 0.7, 0.85))
		"awning":
			for i in 5:
				_poly([[0.1 + i * 0.16, 0.2], [0.26 + i * 0.16, 0.2], [0.26 + i * 0.16, 0.42], [0.1 + i * 0.16, 0.42]], Color(0.18, 0.62, 0.6) if i % 2 == 0 else Color(0.9, 0.88, 0.8))
			for x in [0.14, 0.86]:
				_ln([x, 0.42], [x, 0.9], wood.darkened(0.3), 0.04)
		# The grand pieces (0.53)
		"paving":
			_poly([[0.05, 0.62], [0.5, 0.4], [0.95, 0.62], [0.5, 0.84]], Color(0.58, 0.56, 0.52))
			_ln([0.27, 0.51], [0.72, 0.73], Color(0.38, 0.36, 0.34), 0.025)
			_ln([0.27, 0.73], [0.72, 0.51], Color(0.38, 0.36, 0.34), 0.025)
		"column":
			var pl := Color(0.86, 0.84, 0.8)
			_box(0.3, 0.84, 0.4, 0.08, pl.darkened(0.15))
			_box(0.39, 0.22, 0.22, 0.62, pl)
			_ln([0.44, 0.24], [0.44, 0.82], pl.darkened(0.18), 0.02)
			_ln([0.56, 0.24], [0.56, 0.82], pl.darkened(0.18), 0.02)
			_box(0.3, 0.12, 0.4, 0.1, pl.darkened(0.15))
		"archway":
			var pl := Color(0.86, 0.84, 0.8)
			_box(0.1, 0.14, 0.8, 0.76, pl)
			_box(0.32, 0.46, 0.36, 0.44, Color(0.1, 0.1, 0.1))
			_dot(0.5, 0.46, 0.18, Color(0.1, 0.1, 0.1))
			_ring(0.5, 0.46, 0.2, pl.darkened(0.25), 0.03)
			_dot(0.5, 0.25, 0.03, Color(0.86, 0.68, 0.3))
		"battlement":
			var dk := Color(0.7, 0.68, 0.64)
			_box(0.08, 0.56, 0.84, 0.3, dk)
			for x in [0.08, 0.38, 0.68]:
				_box(x, 0.3, 0.24, 0.28, dk)
		"spire":
			_poly([[0.5, 0.06], [0.84, 0.78], [0.16, 0.78]], Color(0.22, 0.25, 0.3))
			_poly([[0.5, 0.06], [0.84, 0.78], [0.56, 0.78]], Color(0.3, 0.33, 0.38))
			_box(0.12, 0.78, 0.76, 0.06, Color(0.2, 0.16, 0.13))
			_dot(0.5, 0.06, 0.035, Color(0.86, 0.68, 0.3))
		"dome":
			_dot(0.5, 0.68, 0.34, Color(0.93, 0.92, 0.89))
			_box(0.1, 0.68, 0.8, 0.2, Color(0.7, 0.68, 0.64))
			_ln([0.5, 0.34], [0.5, 0.22], Color(0.86, 0.68, 0.3), 0.04)
			for x in [0.22, 0.4, 0.6, 0.78]:
				_dot(x, 0.78, 0.025, Color(0.86, 0.68, 0.3))
		"high_seat":
			var dk := wood.darkened(0.45)
			_box(0.14, 0.82, 0.72, 0.08, Color(0.86, 0.84, 0.8))
			_box(0.3, 0.12, 0.4, 0.62, dk)
			_box(0.36, 0.2, 0.28, 0.4, Color(0.5, 0.12, 0.1))
			_box(0.24, 0.56, 0.52, 0.12, dk)
			_box(0.28, 0.5, 0.44, 0.07, Color(0.5, 0.12, 0.1))
			_dot(0.5, 0.18, 0.035, Color(0.86, 0.68, 0.3))
		"runner":
			_poly([[0.3, 0.1], [0.7, 0.1], [0.7, 0.9], [0.3, 0.9]], Color(0.42, 0.1, 0.09))
			_ln([0.36, 0.14], [0.36, 0.86], Color(0.72, 0.55, 0.24), 0.025)
			_ln([0.64, 0.14], [0.64, 0.86], Color(0.72, 0.55, 0.24), 0.025)
		"chandelier":
			_ln([0.5, 0.06], [0.5, 0.42], Color(0.3, 0.3, 0.32), 0.03)
			_poly([[0.18, 0.56], [0.82, 0.56], [0.72, 0.64], [0.28, 0.64]], Color(0.3, 0.3, 0.32))
			for x in [0.22, 0.36, 0.5, 0.64, 0.78]:
				_box(x - 0.025, 0.44, 0.05, 0.12, Color(0.92, 0.88, 0.76))
				_dot(x, 0.4, 0.03, Color(1.0, 0.75, 0.3))
		"hedge":
			_box(0.08, 0.4, 0.84, 0.44, Color(0.24, 0.34, 0.17))
			for x in [0.2, 0.4, 0.6, 0.8]:
				_dot(x, 0.4, 0.11, Color(0.29, 0.4, 0.2))
		"flower_bed":
			_box(0.12, 0.66, 0.76, 0.2, Color(0.86, 0.84, 0.8))
			_box(0.18, 0.64, 0.64, 0.06, Color(0.17, 0.13, 0.1))
			for i in 5:
				var x := 0.22 + i * 0.14
				_ln([x, 0.64], [x, 0.44], Color(0.3, 0.38, 0.2), 0.025)
				_dot(x, 0.42, 0.05, Color(0.72, 0.22, 0.14) if i == 1 or i == 3 else Color(0.84, 0.86, 0.76))
		_:
			_dot(0.5, 0.5, 0.25, wood)
