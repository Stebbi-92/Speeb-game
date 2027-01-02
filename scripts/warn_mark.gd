class_name WarnMark
extends Node3D
## The warning laid on the ground before a blow lands (a charge's lane, a slam's or a burst's circle, where a spit
## will fall): a bright outline pressed into the ground the moment the blow is gathered, and a glowing fill that runs
## out from the foe to the outline's end (a lane) or from the middle to the rim (a circle) as the blow gathers, so the
## fill reaching the edge is the blow landing. Then a flash, and gone. Drawn as decals, so it lies on the ground
## whatever its slope, and never on anything standing over it. Where there are no decals (the compatibility
## renderer) the old flat sheet is drawn instead (Level._w_warn).
##
## (Stefan, 2 January: "make sure the wind-ups aren't just big red blocks extending from the foe, give it a more
## modern game look")

const LANE := 1
const COLORS := [Color(1.0, 0.32, 0.12), Color(1.0, 0.2, 0.1), Color(1.0, 0.55, 0.12)]   ## by kind: burst, lane, spit
const DEPTH := 2.2        ## how far above and below the ground a mark reaches (m): the ground under it, no more
const FILL_AT := 0.92     ## how far into the wind the fill reaches the edge

static var _tex := {}

var _edge: Decal
var _fill: Decal
var _kind := 0
var _len := 0.0          ## a lane's length, or a circle's width
var _wide := 0.0
var _t := 0.0
var _total := 1.0
var _color := Color.WHITE


## The pictures, made once (a new picture costs the decal sheet a frame: see warm).
static func tex(what: String) -> ImageTexture:
	if _tex.has(what):
		return _tex[what]
	var w := 64 if what.begins_with("lane") else 128
	var h := 256 if what.begins_with("lane") else 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w
			var v := (y + 0.5) / h
			var a := 0.0
			match what:
				"lane_edge":
					# two bright rails down its sides with a soft glow inward, a bar across its far end, and faint
					# chevrons between pointing the way it will come
					var side := minf(u, 1.0 - u) * w
					a = maxf(a, _line(side, 2.5, 9.0))
					a = maxf(a, _line(v * h, 2.5, 9.0))
					var chev := fposmod(v * 8.0 + absf(u - 0.5) * 1.6, 1.0)
					if side > 10.0:
						a = maxf(a, 0.22 * _line(absf(chev - 0.5) * 24.0, 1.5, 3.0))
					a = maxf(a, 0.08)
				"lane_fill":
					# even, with a bright front at each end (the end that runs out ahead of the foe is its front)
					var end := minf(v, 1.0 - v) * h
					a = 0.34 + 0.66 * _line(end, 3.0, 14.0)
				"ring_edge":
					var r := Vector2(u - 0.5, v - 0.5).length() * 2.0
					if r <= 1.0:
						a = maxf(_line(absf(r - 0.96) * w * 0.5, 1.5, 6.0), 0.07)
						var ang := atan2(v - 0.5, u - 0.5)
						if r > 0.82 and r < 0.9 and absf(fposmod(ang * 12.0 / TAU, 1.0) - 0.5) > 0.42:
							a = maxf(a, 0.55)   # ticks round inside the rim
				"ring_fill":
					var r := Vector2(u - 0.5, v - 0.5).length() * 2.0
					if r <= 1.0:
						a = 0.18 + 0.2 * r + 0.62 * _line(absf(r - 0.96) * w * 0.5, 2.0, 8.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	var t := ImageTexture.create_from_image(img)
	_tex[what] = t
	# its glow: the same picture with the light where the picture is (a decal's glow pays no heed to the alpha)
	var glow := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var a := img.get_pixel(x, y).a
			glow.set_pixel(x, y, Color(a, a, a, 1.0))
	_tex[what + "_glow"] = ImageTexture.create_from_image(glow)
	return t


## 1 on a line (d: how far from it, in pixels), falling off over soft.
static func _line(d: float, core: float, soft: float) -> float:
	if d <= core:
		return 1.0
	return clampf(1.0 - (d - core) / soft, 0.0, 1.0) * 0.55


## Every picture put on the decal sheet at once, hidden, as the level starts (not in the middle of a fight).
static func warm(parent: Node) -> void:
	if not Stain.has_decals():
		return
	for what in ["lane_edge", "lane_fill", "ring_edge", "ring_fill"]:
		var d := Decal.new()
		d.texture_albedo = tex(what)
		d.texture_emission = _tex[what + "_glow"]
		d.visible = false
		parent.add_child(d)


## A mark: at its middle; r its half-length (a lane) or radius (a circle); t how long the blow gathers; kind 0 burst,
## 1 lane, 2 spit; angle the lane's way; half its half-width. ground: (x, z) -> the ground's height there.
static func make(parent: Node, at: Vector3, r: float, t: float, kind: int, angle: float, half: float, ground: Callable) -> WarnMark:
	var m := WarnMark.new()
	m._kind = kind
	m._total = maxf(t, 0.2)
	m._color = COLORS[clampi(kind, 0, COLORS.size() - 1)]
	parent.add_child(m)
	var basis := Basis(Vector3.UP, angle)
	if kind == LANE:
		m._len = r * 2.0
		m._wide = half * 2.0
		# tipped to lie along the slope from its start to its end
		var ahead := basis.z
		var a := at - ahead * r
		var b := at + ahead * r
		var ya: float = ground.call(a.x, a.z)
		var yb: float = ground.call(b.x, b.z)
		at.y = (ya + yb) * 0.5
		basis = basis * Basis(Vector3.RIGHT, -atan2(yb - ya, r * 2.0))
	else:
		m._len = r * 2.0
		m._wide = r * 2.0
		at.y = ground.call(at.x, at.z)
	m.global_transform = Transform3D(basis, at)
	m._edge = m._decal("lane_edge" if kind == LANE else "ring_edge", Vector3(m._wide, DEPTH, m._len))
	m._fill = m._decal("lane_fill" if kind == LANE else "ring_fill", Vector3(0.01, DEPTH, 0.01))
	m._edge.modulate = Color(m._color, 0.0)
	m._fill.modulate = Color(m._color, 0.0)
	m._step(0.0)
	return m


func _decal(what: String, size: Vector3) -> Decal:
	var d := Decal.new()
	d.texture_albedo = tex(what)
	d.texture_emission = _tex[what + "_glow"]
	d.emission_energy = 1.6
	d.size = size
	d.upper_fade = 0.5
	d.lower_fade = 0.3
	d.normal_fade = 0.55   # (not smeared down a wall it runs into)
	d.distance_fade_enabled = true
	d.distance_fade_begin = 90.0
	d.distance_fade_length = 20.0
	add_child(d)
	return d


func _process(delta: float) -> void:
	_step(delta)


func _step(delta: float) -> void:
	_t += delta
	var k := clampf(_t / (_total * FILL_AT), 0.0, 1.0)
	var grow := k   # (steady: the time left is read off how far it has to go)
	var show := clampf(_t / 0.12, 0.0, 1.0)   # (pressed in quickly)
	var done := _t - _total
	var fade := 1.0
	var flash := 0.0
	if done > 0.0:
		flash = clampf(1.0 - done / 0.08, 0.0, 1.0)
		fade = clampf(1.0 - done / 0.25, 0.0, 1.0)
		if fade <= 0.0:
			queue_free()
			return
	# the outline breathes faster as the blow comes
	var beat := 0.5 + 0.5 * sin(_t * lerpf(6.0, 16.0, k))
	_edge.modulate = Color(_color, (0.55 + 0.25 * beat * k) * show * fade)
	_edge.emission_energy = 1.2 + 1.2 * k + 3.0 * flash
	_fill.modulate = Color(_color.lightened(0.15 * k), (0.5 + 0.4 * k) * show * fade)
	_fill.emission_energy = 1.0 + 1.5 * k + 4.0 * flash
	if _kind == LANE:
		var l := maxf(_len * grow, 0.01)
		_fill.size = Vector3(_wide * 0.96, DEPTH, l)
		_fill.position = Vector3(0, 0, -_len * 0.5 + l * 0.5)   # (from the foe's end, running out ahead)
	else:
		var w := maxf(_wide * grow, 0.01)
		_fill.size = Vector3(w, DEPTH, w)
