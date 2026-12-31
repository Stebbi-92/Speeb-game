class_name WFurniture
extends RefCounted
## The furniture of the towns' homes and inns (with the new town buildings on, Game.town_art), drawn in code in
## the art bible's painted style (sections 4 and 6): oak worn pale where hands go, boards under old chipped paint,
## iron and brass fittings, linen and wool on the beds, and rugs woven in the bible's dyes (painted by
## tools/make_town_kit.py rugs). Each kind has a few pieces, and each house takes its own, so no two homes are
## furnished quite alike.
##
## A piece stands as the build kit's did: on the floor, its middle at the spot given, its front toward +z and
## its back toward -z (what stands against a wall has its back a hand off the wall's line, 0.42 m behind the
## spot), with a box to bump into.

const RUGS := "res://assets/textures/towns/rugs/rug_%d.png"
const NEAR := 60.0   ## drawn no further than this: inside a house there is nothing to see from far off

## kind -> its pieces, by the name each is drawn under (_draw)
const SETS := {
	"bed": ["post_bed"],
	"table": ["plank_table", "round_table", "trestle_table"],
	"chair": ["arm_chair", "painted_chair", "stool"],
	"shelf": ["bookshelf", "painted_cupboard", "dresser_hutch"],
	"dresser": ["chest_of_drawers", "painted_drawers", "sideboard"],
	"nightstand": ["nightstand", "painted_nightstand"],
	"bench": ["painted_settle", "low_bench"],
	"sidetable": ["side_table", "console_table"],
	"stove": ["barrel_stove"],
	"floorlamp": ["nightstand", "painted_nightstand"],
}
## What stands against a wall, its back to it
const BACKED := ["shelf", "dresser", "nightstand", "bench", "stove", "sidetable"]
## The rugs' sizes, across by along
const RUG_SIZES := [Vector2(1.4, 2.1), Vector2(1.2, 1.8), Vector2(1.7, 2.4), Vector2(1.3, 2.0)]
## The old paints of the homes' painted pieces: sage, a faded blue and ochre, muted so the town's own accent rules
const PAINTS := {"painted_chair": Color(0.52, 0.64, 0.48), "painted_cupboard": Color(0.42, 0.54, 0.7), "painted_drawers": Color(0.86, 0.68, 0.4),
	"painted_nightstand": Color(0.52, 0.64, 0.48), "painted_settle": Color(0.42, 0.54, 0.7)}

static var _meshes := {}
static var _rug_m := {}


## Whether a kind is furnished from here.
static func has(kind: String) -> bool:
	return SETS.has(kind) or kind == "rug"


## One piece of a kind, the pick'th of its pieces (any whole number: it wraps). Its body is its "body" meta,
## as WBuilder._make gives one.
static func make(kind: String, pick: int) -> Node3D:
	var n := Node3D.new()
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 16
	body.collision_mask = 0
	n.add_child(body)
	n.set_meta("body", body)
	if kind == "rug":
		_rug(n, body, pick)
		return n
	var set: Array = SETS[kind]
	var piece: String = set[absi(pick) % set.size()]
	var mi := MeshInstance3D.new()
	if piece == "barrel_stove":
		mi.mesh = WProps.mesh("barrel_stove")
		mi.scale = Vector3.ONE * (0.98 / mi.mesh.get_aabb().size.y)
	else:
		mi.mesh = piece_mesh(piece)
	mi.visibility_range_end = NEAR
	n.add_child(mi)
	var ab: AABB = mi.transform * mi.mesh.get_aabb()
	var size := ab.size
	var back := 0.0
	if kind in BACKED:
		back = -0.42 + size.z * 0.5   # its back a hand off the wall
	mi.position += Vector3(-ab.get_center().x, -ab.position.y, -ab.get_center().z + back)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(maxf(size.x, 0.3), maxf(size.y, 0.12), maxf(size.z, 0.3))
	cs.shape = bs
	cs.position = Vector3(0, bs.size.y * 0.5, back)
	body.add_child(cs)
	if kind == "stove":
		# its fire, glowing
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.3)
		l.light_energy = 1.3
		l.omni_range = 8.0
		l.position = Vector3(0, size.y * 0.75 + 0.3, back)
		n.add_child(l)
	elif kind == "floorlamp":
		# a lantern lit on a stand by the bed or the wall
		var lan := WIsleLife.make("scan", "wooden_lantern_01")
		n.add_child(lan)
		lan.position = Vector3(0, size.y, back)
		lan.scale = Vector3.ONE * 1.1
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.5)
		l.light_energy = 1.4
		l.omni_range = 9.0
		l.position = Vector3(0, size.y + 0.4, back)
		n.add_child(l)
	return n


## A piece's mesh, drawn once and shared: its feet on y = 0, its front toward +z.
static func piece_mesh(piece: String) -> ArrayMesh:
	if _meshes.has(piece):
		return _meshes[piece]
	var b := WProps.Builder.new()
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(piece + "furniture")
	_draw(b, piece, rr)
	var am := b.commit()
	_meshes[piece] = am
	return am


# ------------------------------------------------------------------ the pieces

static func _oak(tone := 1.0) -> Material:
	return WProps.mat("oak", Color(tone, tone * 0.97, tone * 0.93))


static func _paint(piece: String) -> Material:
	return WProps.mat("paintwood", PAINTS.get(piece, Color(0.8, 0.76, 0.68)))


## Four legs under a top of w by d at height h, square (sq) or turned (round), set in by inset.
static func _legs(b: WProps.Builder, m: Material, w: float, d: float, h: float, sq: float, inset: float, turned := false) -> void:
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var at := Vector3(sx * (w * 0.5 - inset), 0, sz * (d * 0.5 - inset))
			if turned:
				b.lathe(m, Transform3D(Basis.IDENTITY, at), [Vector2(sq * 0.4, 0.0), Vector2(sq * 0.5, 0.03), Vector2(sq * 0.36, h * 0.25), Vector2(sq * 0.55, h * 0.45),
					Vector2(sq * 0.38, h * 0.6), Vector2(sq * 0.45, h - 0.04), Vector2(sq * 0.5, h)], 8, 1.0, 1.0)
			else:
				b.box(m, Transform3D(Basis.IDENTITY, at + Vector3(0, h * 0.5, 0)), Vector3(sq, h, sq), 0.006)


## A drawer front with its knob(s), on the face z = zf, centred at x, y.
static func _drawer(b: WProps.Builder, m: Material, x: float, y: float, w: float, h: float, zf: float, knobs := 2) -> void:
	b.box(m, Transform3D(Basis.IDENTITY, Vector3(x, y, zf + 0.008)), Vector3(w, h, 0.02), 0.006)
	var brass := WProps.mat("brass")
	for k in knobs:
		var kx := x + (0.0 if knobs == 1 else (float(k) / (knobs - 1) - 0.5) * w * 0.55)
		b.lathe(brass, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(kx, y, zf + 0.018)), [Vector2(0.008, 0.0), Vector2(0.014, 0.012), Vector2(0.0, 0.022)], 8, 1.0, 0.2)


## A carcass (a box with a top that overhangs it a little and a plinth), w by h by d.
static func _carcass(b: WProps.Builder, m: Material, w: float, h: float, d: float, top: Material = null) -> void:
	b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), Vector3(w - 0.02, 0.1, d - 0.02), 0.01)
	b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, -0.01)), Vector3(w - 0.04, h - 0.06, d - 0.04), 0.008)
	b.box(top if top else m, Transform3D(Basis.IDENTITY, Vector3(0, h - 0.02, 0)), Vector3(w, 0.04, d), 0.012)


## Books on a shelf from x0 to x1 at height y, leaning and of all heights and bindings.
static func _books(b: WProps.Builder, x0: float, x1: float, y: float, d: float, zc: float, rr: RandomNumberGenerator, hmax: float) -> void:
	var cols := [Color(0.45, 0.2, 0.15), Color(0.25, 0.3, 0.22), Color(0.5, 0.42, 0.3), Color(0.3, 0.26, 0.2), Color(0.55, 0.5, 0.42)]
	var x := x0
	while x < x1 - 0.03:
		var bw := rr.randf_range(0.025, 0.06)
		if rr.randf() < 0.12:
			x += rr.randf_range(0.05, 0.15)   # a gap
			continue
		var bh := rr.randf_range(hmax * 0.6, hmax)
		var lean := rr.randf_range(-0.06, 0.06)
		b.box(WProps.mat("hide", cols[rr.randi() % cols.size()]), Transform3D(Basis(Vector3.BACK, lean), Vector3(x + bw * 0.5, y + bh * 0.5, zc)), Vector3(bw, bh, d * rr.randf_range(0.7, 0.9)), 0.004)
		x += bw + 0.002


static func _draw(b: WProps.Builder, piece: String, rr: RandomNumberGenerator) -> void:
	var oak := _oak()
	var dark := _oak(0.72)
	var iron := WProps.mat("iron")
	match piece:
		"post_bed":
			var W := 1.45
			var D := 2.0
			# four posts, a tall headboard of panels at the back, a low footboard, rails, slats under a mattress
			for sx in [-1, 1]:
				b.lathe(dark, Transform3D(Basis.IDENTITY, Vector3(sx * (W * 0.5 - 0.04), 0, -D * 0.5 + 0.04)), [Vector2(0.045, 0.0), Vector2(0.045, 1.38), Vector2(0.055, 1.42), Vector2(0.03, 1.53)], 8)
				b.lathe(dark, Transform3D(Basis.IDENTITY, Vector3(sx * (W * 0.5 - 0.04), 0, D * 0.5 - 0.04)), [Vector2(0.045, 0.0), Vector2(0.045, 0.82), Vector2(0.055, 0.85), Vector2(0.03, 0.92)], 8)
				b.box(oak, Transform3D(Basis.IDENTITY, Vector3(sx * (W * 0.5 - 0.04), 0.32, 0)), Vector3(0.05, 0.16, D - 0.1), 0.008)
			for k in 3:
				var x := (k - 1) * (W - 0.12) / 3.0
				b.box(oak, Transform3D(Basis.IDENTITY, Vector3(x, 0.95, -D * 0.5 + 0.04)), Vector3((W - 0.16) / 3.0 - 0.02, 0.62, 0.03), 0.006)
			b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, 1.3, -D * 0.5 + 0.04)), Vector3(W - 0.06, 0.08, 0.06), 0.01)
			b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -D * 0.5 + 0.04)), Vector3(W - 0.06, 0.06, 0.06), 0.01)
			b.box(oak, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, D * 0.5 - 0.04)), Vector3(W - 0.06, 0.4, 0.03), 0.006)
			b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, 0.82, D * 0.5 - 0.04)), Vector3(W - 0.06, 0.06, 0.06), 0.01)
			b.pillow(WProps.mat("linen"), Transform3D(Basis.IDENTITY, Vector3(0, 0.48, 0)), Vector3(W - 0.14, 0.2, D - 0.12), 0.85)
			# a wool blanket over the lower two thirds, its edge turned down, and a bolster at the head
			b.pillow(WProps.mat("sack", Color(0.62, 0.52, 0.44)), Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0.22)), Vector3(W - 0.08, 0.1, D * 0.62), 0.8, rr, 0.2)
			b.pillow(WProps.mat("linen"), Transform3D(Basis.IDENTITY, Vector3(0, 0.64, -D * 0.5 + 0.32)), Vector3(W - 0.3, 0.16, 0.36), 0.5, rr)
		"plank_table", "trestle_table":
			var W := 1.09
			var D := 0.68
			var H := 0.77
			b.box(oak, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.025, 0)), Vector3(W, 0.05, D), 0.012)
			for k in 3:   # the top's boards
				b.box(WProps.mat("tar"), Transform3D(Basis.IDENTITY, Vector3(0, H + 0.0005, -D * 0.5 + D * (k + 1) / 4.0)), Vector3(W - 0.01, 0.002, 0.004), 0.0)
			if piece == "plank_table":
				_legs(b, dark, W, D, H - 0.05, 0.06, 0.06, true)
				for s in [-1, 1]:
					b.box(oak, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.1, s * (D * 0.5 - 0.06))), Vector3(W - 0.16, 0.09, 0.025), 0.005)
					b.box(oak, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 - 0.06), H - 0.1, 0)), Vector3(0.025, 0.09, D - 0.16), 0.005)
			else:
				# two trestles joined by a stretcher, pegged through
				for s in [-1, 1]:
					var x: float = s * (W * 0.5 - 0.14)
					b.box(dark, Transform3D(Basis.IDENTITY, Vector3(x, 0.04, 0)), Vector3(0.08, 0.08, D - 0.06), 0.01)
					b.box(dark, Transform3D(Basis.IDENTITY, Vector3(x, (H - 0.05) * 0.5, 0)), Vector3(0.08, H - 0.05, 0.1), 0.01)
					b.box(dark, Transform3D(Basis.IDENTITY, Vector3(x, H - 0.08, 0)), Vector3(0.08, 0.06, D - 0.12), 0.01)
				b.box(oak, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), Vector3(W - 0.24, 0.07, 0.05), 0.008)
		"round_table":
			var R := 0.536
			var H := 0.77
			b.lathe(oak, Transform3D.IDENTITY, [Vector2(R - 0.02, H - 0.045), Vector2(R, H - 0.03), Vector2(R, H - 0.008), Vector2(R - 0.008, H)], 28, 3.0, 1.0, true, true)
			b.lathe(dark, Transform3D.IDENTITY, [Vector2(0.06, 0.06), Vector2(0.05, 0.2), Vector2(0.07, 0.35), Vector2(0.045, 0.5), Vector2(0.05, H - 0.05), Vector2(0.12, H - 0.045)], 10)
			for k in 3:   # three splayed feet
				var a := float(k) / 3.0 * TAU
				var d := Vector3(cos(a), 0, sin(a))
				b.tube(dark, [d * 0.04 + Vector3(0, 0.12, 0), d * 0.2 + Vector3(0, 0.06, 0), d * 0.34 + Vector3(0, 0.025, 0)], [0.035, 0.03, 0.025], 6, 1.0, 1.0, null, 0.0, false, true)
		"arm_chair", "painted_chair":
			var paint := piece == "painted_chair"
			var m := _paint(piece) if paint else oak
			var W := 0.52 if not paint else 0.42
			var D := 0.54 if not paint else 0.5
			var SH := 0.45
			var TOP := 1.02 if not paint else 0.95
			_legs(b, m, W, D, SH - 0.04, 0.04, 0.03, not paint)
			b.box(m if paint else WProps.mat("wicker", Color(0.9, 0.85, 0.75)), Transform3D(Basis.IDENTITY, Vector3(0, SH - 0.02, 0)), Vector3(W, 0.04, D), 0.01)
			for s in [-1, 1]:
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 - 0.03), (SH + TOP) * 0.5, -D * 0.5 + 0.03)), Vector3(0.04, TOP - SH, 0.04), 0.006)
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 - 0.03), 0.14, 0)), Vector3(0.025, 0.025, D - 0.06), 0.004)   # stretchers
			# the back: a top rail and spindles (or, painted, two slats)
			b.box(m, Transform3D(Basis(Vector3.RIGHT, -0.08), Vector3(0, TOP - 0.05, -D * 0.5 + 0.03)), Vector3(W - 0.02, 0.09, 0.03), 0.008)
			if paint:
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, TOP - 0.25, -D * 0.5 + 0.03)), Vector3(W - 0.06, 0.07, 0.02), 0.006)
			else:
				for k in 5:
					b.lathe(m, Transform3D(Basis.IDENTITY, Vector3((k - 2) * (W - 0.1) / 4.5, SH, -D * 0.5 + 0.03)), [Vector2(0.012, 0.0), Vector2(0.016, (TOP - SH) * 0.4), Vector2(0.011, TOP - SH - 0.08)], 6)
				# its arms, on turned posts at the front
				for s in [-1, 1]:
					b.box(m, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 + 0.0), 0.66, -0.02)), Vector3(0.05, 0.03, D - 0.02), 0.008)
					b.lathe(m, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 + 0.0), SH, D * 0.5 - 0.05)), [Vector2(0.015, 0.0), Vector2(0.02, 0.1), Vector2(0.014, 0.2)], 6)
		"stool":
			var H := 0.437
			b.lathe(oak, Transform3D.IDENTITY, [Vector2(0.2, H - 0.04), Vector2(0.212, H - 0.02), Vector2(0.205, H)], 18, 2.0, 1.0, true, true)
			for k in 3:
				var a := float(k) / 3.0 * TAU
				var d := Vector3(cos(a), 0, sin(a))
				b.tube(dark, [d * 0.21, d * 0.12 + Vector3(0, H - 0.04, 0)], [0.022, 0.025], 6)
				var e := Vector3(cos(a + TAU / 3.0), 0, sin(a + TAU / 3.0))
				b.tube(dark, [d * 0.18 + Vector3(0, 0.15, 0), e * 0.18 + Vector3(0, 0.15, 0)], [0.012, 0.012], 5)
		"bookshelf":
			var W := 1.37
			var H := 2.06
			var D := 0.4
			var m := _oak(0.85)
			for s in [-1, 1]:
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 - 0.02), H * 0.5, 0)), Vector3(0.04, H, D), 0.008)
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, H * 0.5, -D * 0.5 + 0.01)), Vector3(W - 0.06, H - 0.04, 0.02), 0.004)
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.03, 0.01)), Vector3(W + 0.04, 0.06, D + 0.04), 0.012)
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.01)), Vector3(W, 0.1, D + 0.02), 0.01)
			for k in 4:
				var y := 0.1 + k * 0.47
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), Vector3(W - 0.06, 0.03, D - 0.02), 0.005)
				if k < 4 and rr.randf() < 0.9:
					_books(b, -W * 0.5 + 0.06, W * 0.5 - 0.06 - (0.3 if k == 2 else 0.0), y + 0.015, D - 0.06, 0.0, rr, 0.36)
		"painted_cupboard":
			var W := 1.0
			var H := 2.4
			var D := 0.6
			var m := _paint(piece)
			_carcass(b, m, W, H, D, dark)
			# two tall doors with fielded panels, iron hinges and a turn-button
			for s in [-1, 1]:
				var x: float = s * (W * 0.25 - 0.005)
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(x, H * 0.52, D * 0.5 - 0.01)), Vector3(W * 0.5 - 0.04, H - 0.32, 0.03), 0.01)
				for pv in [0.3, 0.72]:
					b.box(m, Transform3D(Basis.IDENTITY, Vector3(x, H * pv, D * 0.5 + 0.008)), Vector3(W * 0.5 - 0.16, H * 0.3, 0.012), 0.008)
				for hv in [0.25, 0.8]:
					b.box(iron, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 - 0.04), H * hv, D * 0.5 + 0.01)), Vector3(0.1, 0.03, 0.01), 0.003)
			b.box(iron, Transform3D(Basis.IDENTITY, Vector3(0, H * 0.5, D * 0.5 + 0.012)), Vector3(0.025, 0.08, 0.015), 0.004)
		"dresser_hutch":
			var W := 1.26
			var H := 2.5
			var D := 0.52
			var m := _oak(0.9)
			# the low cupboard, its worktop, and the open rack of shelves above it with plates and jugs
			_carcass(b, m, W, 0.9, D, dark)
			for s in [-1, 1]:
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(s * W * 0.25, 0.48, D * 0.5 - 0.01)), Vector3(W * 0.5 - 0.04, 0.68, 0.03), 0.01)
				b.lathe(WProps.mat("brass"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * 0.06, 0.55, D * 0.5 + 0.006)), [Vector2(0.01, 0.0), Vector2(0.016, 0.014), Vector2(0.0, 0.026)], 8)
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 - 0.02), 0.9 + (H - 0.9) * 0.5, -D * 0.5 + 0.13)), Vector3(0.035, H - 0.9, 0.24), 0.006)
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.9 + (H - 0.9) * 0.5, -D * 0.5 + 0.015)), Vector3(W - 0.06, H - 0.9, 0.02), 0.004)
			b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.04, -D * 0.5 + 0.13)), Vector3(W + 0.04, 0.08, 0.3), 0.012)
			var clay := WProps.mat("paintwood", Color(0.66, 0.44, 0.32))
			for k in 3:
				var y := 1.25 + k * 0.4
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, y, -D * 0.5 + 0.13)), Vector3(W - 0.06, 0.025, 0.24), 0.004)
				# plates stood on edge along the shelf, and a jug or two
				for j in 5:
					var px := -W * 0.5 + 0.16 + j * 0.2
					if rr.randf() < 0.75:
						b.lathe(WProps.plain(Color(0.86, 0.83, 0.74), 0.4), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.15), Vector3(px, y + 0.11, -D * 0.5 + 0.08)), [Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.1, 0.012)], 14)
				if rr.randf() < 0.7:
					b.lathe(clay, Transform3D(Basis.IDENTITY, Vector3(W * 0.5 - 0.15, y + 0.012, -D * 0.5 + 0.15)), [Vector2(0.04, 0.0), Vector2(0.06, 0.06), Vector2(0.04, 0.14), Vector2(0.05, 0.17)], 10, 1.0, 0.5, true)
		"chest_of_drawers", "painted_drawers", "nightstand", "painted_nightstand":
			var paint := piece.begins_with("painted")
			var small := piece.ends_with("nightstand")
			var m := _paint(piece) if paint else _oak(0.9)
			var W := (0.5 if paint else 0.56) if small else (1.19 if paint else 1.2)
			var H := (0.62 if paint else 0.7) if small else (1.18 if paint else 1.21)
			var D := (0.48 if paint else 0.42) if small else (0.6 if paint else 0.56)
			var legs := 0.12 if not paint else 0.06
			_legs(b, dark if not paint else m, W - 0.02, D - 0.02, legs + 0.02, 0.05, 0.03, not paint)
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, legs + (H - legs) * 0.5 - 0.02, -0.01)), Vector3(W - 0.04, H - legs - 0.04, D - 0.04), 0.008)
			b.box(dark if not paint else m, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.02, 0)), Vector3(W, 0.04, D), 0.012)
			var rows := 1 if small else (4 if not paint else 3)
			var span := H - legs - 0.08
			for r in rows:
				var y := legs + 0.02 + span * (r + 0.5) / rows
				if not small and not paint and r == rows - 1:
					for s in [-1, 1]:   # two small drawers at the top
						_drawer(b, m, s * (W * 0.25 - 0.015), y, W * 0.5 - 0.07, span / rows - 0.03, D * 0.5 - 0.02, 1)
				else:
					_drawer(b, m, 0, y, W - 0.08, span / rows - 0.03, D * 0.5 - 0.02, 1 if small else 2)
			if small:
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, legs + 0.12, D * 0.5 - 0.02)), Vector3(W - 0.08, 0.02, 0.02), 0.004)
		"sideboard":
			var W := 2.0
			var H := 2.2
			var D := 0.6
			var m := _oak(0.78)
			_carcass(b, m, W, 0.95, D, dark)
			for k in 3:
				var x := (k - 1) * (W - 0.1) / 3.0
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(x, 0.5, D * 0.5 - 0.01)), Vector3((W - 0.1) / 3.0 - 0.03, 0.66, 0.03), 0.01)
				_drawer(b, m, x, 0.86, (W - 0.1) / 3.0 - 0.05, 0.1, D * 0.5 - 0.02, 1)
			# the glazed cabinet set back on top, with its cornice
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.95 + (H - 0.95) * 0.5 - 0.04, -D * 0.5 + 0.18)), Vector3(W - 0.2, H - 0.95 - 0.08, 0.34), 0.01)
			b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.04, -D * 0.5 + 0.18)), Vector3(W - 0.12, 0.08, 0.4), 0.012)
			var glass := WProps.plain(Color(0.7, 0.78, 0.8, 0.3), 0.08, 0.0, true)
			for k in 3:
				var x := (k - 1) * (W - 0.3) / 3.0
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(x, 1.55, -D * 0.5 + 0.355)), Vector3((W - 0.3) / 3.0 - 0.02, 1.0, 0.02), 0.006)
				b.box(glass, Transform3D(Basis.IDENTITY, Vector3(x, 1.55, -D * 0.5 + 0.368)), Vector3((W - 0.3) / 3.0 - 0.12, 0.9, 0.006), 0.001)
		"painted_settle":
			var W := 1.16
			var D := 0.48
			var m := _paint(piece)
			# a bench with a high back and ends, a box seat
			for s in [-1, 1]:
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 - 0.02), 0.34, 0)), Vector3(0.04, 0.68, D), 0.008)
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0.02)), Vector3(W - 0.08, 0.4, D - 0.06), 0.008)
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.44, 0.02)), Vector3(W - 0.04, 0.04, D - 0.02), 0.01)
			b.box(m, Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0, 0.68, -D * 0.5 + 0.04)), Vector3(W - 0.06, 0.42, 0.03), 0.008)
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.88, -D * 0.5 + 0.02)), Vector3(W, 0.04, 0.07), 0.01)
		"low_bench":
			var W := 1.8
			var D := 0.6
			var H := 0.55
			b.box(oak, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.03, 0)), Vector3(W, 0.06, D), 0.014)
			_legs(b, dark, W, D, H - 0.06, 0.07, 0.12, false)
			for s in [-1, 1]:
				b.box(dark, Transform3D(Basis.IDENTITY, Vector3(s * (W * 0.5 - 0.12), 0.12, 0)), Vector3(0.04, 0.04, D - 0.24), 0.006)
			b.box(dark, Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)), Vector3(W - 0.24, 0.04, 0.04), 0.006)
		"side_table", "console_table":
			var W := 0.92 if piece == "side_table" else 1.33
			var D := 0.44 if piece == "side_table" else 0.56
			var H := 0.53 if piece == "side_table" else 0.83
			var m := _oak(0.95)
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.02, 0)), Vector3(W, 0.04, D), 0.01)
			_legs(b, dark, W, D, H - 0.04, 0.045, 0.05, piece == "console_table")
			b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, H - 0.09, D * 0.5 - 0.05)), Vector3(W - 0.12, 0.1, 0.02), 0.005)
			if piece == "console_table":
				_drawer(b, m, 0, H - 0.09, W * 0.4, 0.08, D * 0.5 - 0.04, 1)
				b.box(m, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)), Vector3(W - 0.12, 0.025, D - 0.12), 0.004)   # a low shelf


## A rug on the floor: one of the woven pictures at one of the sizes, its fringe let through; flat to walk over.
static func _rug(n: Node3D, body: StaticBody3D, pick: int) -> void:
	var tex_i := absi(pick) % 6
	var sz: Vector2 = RUG_SIZES[absi(pick / 6) % RUG_SIZES.size()]
	if not _rug_m.has(tex_i):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(RUGS % tex_i)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.roughness = 1.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_rug_m[tex_i] = m
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sz.x, 0.012, sz.y)
	mi.mesh = bm
	mi.material_override = _rug_m[tex_i]
	mi.position.y = 0.006
	mi.visibility_range_end = NEAR
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	# (a rug's box stays flat: a ledge a hand high in the middle of a floor stops a pilgrim dead)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(sz.x, 0.02, sz.y)
	cs.shape = bs
	cs.position.y = 0.01
	body.add_child(cs)
