class_name WFurnaceArt
extends Control
## The furnace on its own screen, drawn: a stone shaft, the bellows, coals in the hearth and the fire above
## them. Cold and grey when nothing can be smelted; lit when the makings are there; it roars up a moment
## after each smelt (flared_at), and the molten iron runs down the spout into the mould.

var lit := false
var flared_at := -10.0   ## Time.get_ticks_msec() / 1000.0 at the last smelt
var out_colour := Color(0.62, 0.3, 0.2)   ## what runs from the spout: the colour of what is made

const STONE := Color(0.46, 0.44, 0.41)
const STONE_DK := Color(0.33, 0.31, 0.29)
const IRON := Color(0.28, 0.28, 0.3)


func _ready() -> void:
	custom_minimum_size = Vector2(220, 220)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func flare() -> void:
	flared_at = Time.get_ticks_msec() / 1000.0


func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _p(x: float, y: float) -> Vector2:
	var s := minf(size.x, size.y)
	return (size - Vector2(s, s)) * 0.5 + Vector2(x, y) * s


func _poly(pts: Array, c: Color) -> void:
	var v := PackedVector2Array()
	for p in pts:
		v.append(_p(p[0], p[1]))
	draw_colored_polygon(v, c)


func _draw() -> void:
	var s := minf(size.x, size.y)
	var t := Time.get_ticks_msec() / 1000.0
	var fl := clampf(1.0 - (t - flared_at) / 0.9, 0.0, 1.0)   # how much it roars just now
	var heat := (0.55 + 0.12 * sin(t * 5.3) + 0.08 * sin(t * 11.7)) if lit else 0.0
	heat = maxf(heat, fl)
	# Ground and footing
	_poly([[0.08, 0.92], [0.92, 0.92], [0.92, 0.96], [0.08, 0.96]], Color(0.2, 0.18, 0.16))
	_poly([[0.22, 0.92], [0.78, 0.92], [0.76, 0.84], [0.24, 0.84]], STONE_DK)
	# The shaft, narrowing up to the chimney
	_poly([[0.26, 0.84], [0.74, 0.84], [0.68, 0.38], [0.32, 0.38]], STONE)
	_poly([[0.36, 0.38], [0.64, 0.38], [0.6, 0.2], [0.4, 0.2]], STONE.darkened(0.08))
	_poly([[0.43, 0.2], [0.57, 0.2], [0.57, 0.08], [0.43, 0.08]], STONE_DK)
	_poly([[0.41, 0.09], [0.59, 0.09], [0.59, 0.06], [0.41, 0.06]], IRON)
	# Courses of stone
	for i in 5:
		var y := 0.46 + i * 0.08
		draw_line(_p(0.3 - i * 0.008, y), _p(0.7 + i * 0.008, y), STONE_DK, maxf(1.0, s * 0.006))
	# The mouth: dark when cold, glowing with the heat
	var mouth := Color(0.1, 0.08, 0.07).lerp(Color(1.0, 0.55, 0.18), heat)
	_poly([[0.4, 0.78], [0.6, 0.78], [0.6, 0.64], [0.5, 0.58], [0.4, 0.64]], mouth)
	if heat > 0.0:
		# Flames licking up in the mouth
		for k in 3:
			var x := 0.44 + k * 0.06
			var hgt := (0.08 + 0.05 * sin(t * (6.0 + k * 1.7) + k)) * (0.6 + heat)
			_poly([[x - 0.025, 0.78], [x + 0.025, 0.78], [x + 0.004 * sin(t * 9.0 + k), 0.78 - hgt]], Color(1.0, 0.82, 0.35, 0.85))
		# Glow over the stone
		draw_circle(_p(0.5, 0.7), s * (0.14 + 0.08 * heat), Color(1.0, 0.5, 0.15, 0.12 * heat))
		# Sparks and smoke from the chimney
		for k in 4:
			var ph := fmod(t * 0.7 + k * 0.25, 1.0)
			draw_circle(_p(0.5 + 0.04 * sin(t + k * 2.0) + ph * 0.06, 0.06 - ph * 0.06), s * (0.012 + ph * 0.03), Color(0.6, 0.58, 0.55, 0.3 * (1.0 - ph)))
			if fl > 0.0:
				draw_circle(_p(0.5 + 0.08 * sin(k * 3.1 + t * 4.0) * ph, 0.06 - ph * 0.05), s * 0.006, Color(1.0, 0.7, 0.3, fl))
	# The iron rim over the mouth
	_poly([[0.38, 0.6], [0.62, 0.6], [0.62, 0.57], [0.38, 0.57]], IRON)
	# The bellows at the left, pumping while it burns
	var squeeze := (0.5 + 0.5 * sin(t * 3.0)) * (1.0 if lit else 0.0) * 0.03
	_poly([[0.08, 0.72 - squeeze], [0.24, 0.7], [0.24, 0.76], [0.08, 0.8 + squeeze]], Color(0.42, 0.3, 0.2))
	draw_line(_p(0.04, 0.76), _p(0.09, 0.76), Color(0.55, 0.4, 0.26), maxf(1.0, s * 0.012))
	# The spout at the right, and the mould beneath it: molten iron runs when a smelt is done
	_poly([[0.68, 0.72], [0.82, 0.74], [0.82, 0.76], [0.68, 0.76]], IRON)
	_poly([[0.78, 0.86], [0.94, 0.86], [0.92, 0.9], [0.8, 0.9]], IRON)
	if fl > 0.0:
		var run := out_colour.lerp(Color(1.0, 0.75, 0.3), 0.6)
		draw_line(_p(0.82, 0.76), _p(0.85, 0.86), Color(run, fl), maxf(2.0, s * 0.014))
		_poly([[0.8, 0.86], [0.92, 0.86], [0.91, 0.88], [0.81, 0.88]], Color(run, fl))
	elif t - flared_at < 6.0:
		_poly([[0.8, 0.86], [0.92, 0.86], [0.91, 0.88], [0.81, 0.88]], out_colour)   # the bar cools in the mould
