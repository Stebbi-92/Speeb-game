class_name WBuildGrand
extends RefCounted
## The grand pieces and a base's grandeur (0.53). A camp grows into a hamlet and a village by its settlers; past
## the village it grows by what is built there. Every piece within a fire's ground counts toward the place's
## grandeur: fine stone and iron more than rough timber, the fittings of a home, the many kinds of them, the storeys
## raised, and above all whether the place stands in balance, its halves mirrored about a line (Speeb "adores
## symmetry"). A grand place is snugger, its settlers bring more, and a village grown grand enough, with a High Seat
## in its hall, is a hold; a marvellous hold in balance, crowned with a dome or a spire, is a palace.
##
## The new pieces are drawn here, in code, from pale smooth stone, iron and cloth: no images of Speeb (the temples
## have none; art bible), only the pawprint in gold where a piece is his.

## What each kind adds to its place's grandeur. Frame pieces add one each, more as they are built up or given a
## town's look (see grandeur); kinds not named add nothing (a chest, a bench, a campfire are the work of a camp).
const GRAND := {
	"floor": 1, "wall": 1, "window": 1, "doorway": 1, "door": 1, "stonewall": 2, "roof": 1, "slope": 1, "gable": 1,
	"half_wall": 1, "railing": 1, "pillar": 1, "stairs": 1, "gate": 1, "iron_fence": 2, "palisade": 1,
	"column": 3, "archway": 4, "battlement": 3, "spire": 6, "dome": 10, "paving": 1, "high_seat": 12, "runner": 2,
	"chandelier": 4, "hedge": 1, "flower_bed": 2,
	"candles": 1, "paw_stone": 3, "lantern": 2, "chimney": 2, "bell": 3, "gargoyle": 3, "fountain": 6, "awning": 2,
	"banner": 3, "rug": 1, "table": 1, "chair": 1, "bed": 2, "shelf": 1, "floorlamp": 1, "keepsake_shelf": 4,
	"trophy_hall": 6, "shrine": 3, "well": 3, "watch_fire": 6, "far_hearth": 6, "lens_lamp": 3, "lamppost": 2,
	"brazier": 1, "watchtower": 2, "long_table": 2, "pelt_bed": 2, "featherbed": 1, "cat_basket": 1,
}
## The frame: built up, a piece of it adds its step again; in a town's look, one more.
const FRAME := ["floor", "wall", "window", "doorway", "door", "stonewall", "roof", "slope", "gable", "half_wall", "railing", "pillar", "stairs"]
## Each kind of these within the ground adds VARIETY once: a hall is grander for many kinds of fine thing.
const VARIETY := 2
const UPPER_FLOOR := 2      ## an upper storey's floor adds this more
const BALANCE_AT := 0.7     ## the share of a place's pieces mirrored about one line for it to stand in balance
const BALANCE_MIN := 12     ## and it must have this many pieces at least
const BALANCE_MULT := 1.25  ## a place in balance is this much grander
## The words for a place's grandeur, from its score. A handsome place is snugger by one; a grand one's settlers
## bring a quarter more, a marvellous one's half again.
const RANKS := [[0, "bare"], [30, "kept"], [90, "handsome"], [200, "grand"], [400, "marvellous"]]
const SNUG_RANK := 2
const GROUND := 40.0

## The grid pieces laid in a row (WBuildTools): over squares, along edges, and at corners.
const DECKS := ["floor", "roof", "slope", "spire", "dome", "paving"]
const POSTS := ["pillar", "column"]
## The new edge pieces (WBuilder.EDGE_KINDS has them too)
const EDGES := ["archway", "battlement", "hedge"]

static var _cache := {}   ## fire -> [msec, pieces, result]


## Whether this piece is one drawn here.
static func draws(k: String) -> bool:
	return k in ["column", "archway", "battlement", "spire", "dome", "paving", "high_seat", "runner", "chandelier", "hedge", "flower_bed"]


# ------------------------------------------------------------------ grandeur

## The campfire whose ground p stands in (the nearest within its ground), or -1.
static func fire_of(w, p: Vector3) -> int:
	var best := -1
	var bd := GROUND
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind != "campfire":
			continue
		var d := Vector2(pc.pos.x - p.x, pc.pos.z - p.z).length()
		if d < bd:
			bd = d
			best = pid
	return best


## A place's grandeur: {"score", "rank" (index into RANKS), "word", "balance" (share mirrored), "balanced", "parts"
## ([words, points] for the high seat's reckoning)}. Kept a few seconds, for the comfort asked often.
static func grandeur(w, fire: int) -> Dictionary:
	if not w.pieces.has(fire):
		return {"score": 0, "rank": 0, "word": "bare", "balance": 0.0, "balanced": false, "parts": []}
	var now := Time.get_ticks_msec()
	var c = _cache.get(fire)
	if c is Array and now - int(c[0]) < 4000 and int(c[1]) == w.pieces.size():
		return c[2]
	var fp: Vector3 = w.pieces[fire].pos
	var inside: Array = []
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if Vector2(pc.pos.x - fp.x, pc.pos.z - fp.z).length() < GROUND:
			inside.append(pid)
	var base := 0
	var fine := 0
	var styled := 0
	var upper := 0
	var kinds := {}
	var lowest := {}   ## a square's floor key -> its lowest floor (the rest are upper storeys)
	for pid in inside:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind == "floor":
			lowest[pc.key] = minf(float(lowest.get(pc.key, INF)), float(pc.pos.y))
	for pid in inside:
		var pc: Dictionary = w.pieces[pid]
		var k: String = pc.kind
		var g := int(GRAND.get(k, 0))
		base += g
		if k in FRAME or k in DECKS or k in EDGES:
			fine += int(pc.get("tier", 0))
			if str(pc.get("style", "camp")) != "camp":
				styled += 1
		if k == "floor" and float(pc.pos.y) > float(lowest.get(pc.key, INF)) + 1.0:
			upper += UPPER_FLOOR
		if g >= 2 and not k in FRAME:
			kinds[k] = true
	var variety := kinds.size() * VARIETY
	var bal := balance(w, inside)
	var raw := base + fine + styled + upper + variety
	var balanced := bal >= BALANCE_AT and inside.size() >= BALANCE_MIN
	var score := roundi(raw * (BALANCE_MULT if balanced else 1.0))
	var rank := 0
	for i in RANKS.size():
		if score >= int(RANKS[i][0]):
			rank = i
	var parts: Array = [["What stands", base], ["Built up", fine], ["In a town's way", styled], ["Upper storeys", upper], ["Kinds of fine thing", variety]]
	if balanced:
		parts.append(["In balance", score - raw])
	var out := {"score": score, "rank": rank, "word": str(RANKS[rank][1]), "balance": bal, "balanced": balanced, "parts": parts}
	_cache[fire] = [now, w.pieces.size(), out]
	return out


## The share of these pieces that have their like mirrored about one line through the middle of the place, the best
## of the line running north to south and the line running east to west. The middle is the middle of its floors (of
## all its pieces, with none), held to the grid's half squares, so a square's mirror is a square.
static func balance(w, pids: Array) -> float:
	if pids.size() < 2:
		return 0.0
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var any_floor := false
	for pid in pids:
		if w.pieces[pid].kind == "floor":
			any_floor = true
			break
	var by_cell := {}
	for pid in pids:
		var pc: Dictionary = w.pieces[pid]
		var p: Vector3 = pc.pos
		if pc.kind == "floor" or not any_floor:
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
		var ck := "%s|%d|%d" % [pc.kind, floori(p.x / 3.0), floori(p.z / 3.0)]
		if not by_cell.has(ck):
			by_cell[ck] = []
		by_cell[ck].append(p)
	var mid := Vector2(snappedf((lo.x + hi.x) * 0.5, 1.5), snappedf((lo.y + hi.y) * 0.5, 1.5))
	var best := 0.0
	for axis in [0, 1]:
		var hit := 0
		for pid in pids:
			var pc: Dictionary = w.pieces[pid]
			var p: Vector3 = pc.pos
			var q := Vector3(2.0 * mid.x - p.x, p.y, p.z) if axis == 0 else Vector3(p.x, p.y, 2.0 * mid.y - p.z)
			if _has_near(by_cell, pc.kind, q):
				hit += 1
		best = maxf(best, float(hit) / float(pids.size()))
	return best


static func _has_near(by_cell: Dictionary, k: String, q: Vector3) -> bool:
	var ci := floori(q.x / 3.0)
	var cj := floori(q.z / 3.0)
	for di in [-1, 0, 1]:
		for dj in [-1, 0, 1]:
			var ps = by_cell.get("%s|%d|%d" % [k, ci + di, cj + dj])
			if ps is Array:
				for p in ps:
					if Vector2((p as Vector3).x - q.x, (p as Vector3).z - q.z).length() < 0.8 and absf((p as Vector3).y - q.y) < 1.0:
						return true
	return false


## The comfort a place's grandeur adds where p stands: one, in a handsome place's ground or grander.
static func comfort_bonus(w, p: Vector3) -> int:
	var fire := fire_of(w, p)
	if fire < 0:
		return 0
	return 1 if int(grandeur(w, fire).rank) >= SNUG_RANK else 0


## What a place's settlers bring at dawn, for its grandeur: a grand place a quarter more, a marvellous one half again.
static func gift_mult(w, fire: int) -> float:
	var r := int(grandeur(w, fire).rank)
	return 1.0 + 0.25 * maxi(0, r - 2)


## The words for a score's rank: "grand".
static func word(score: int) -> String:
	var out := "bare"
	for r in RANKS:
		if score >= int(r[0]):
			out = str(r[1])
	return out


## The reckoning, in lines, as the High Seat gives it.
static func reckoning(w, fire: int) -> String:
	var g := grandeur(w, fire)
	var nm: String = w.settlers.town_name(fire) if w.get("settlers") != null else ""
	var lines: Array = ["%s is %s: grandeur %d." % [nm if nm != "" else "This place", g.word, int(g.score)]]
	var bits: Array = []
	for p in g.parts:
		if int(p[1]) > 0:
			bits.append("%s %d" % [p[0], int(p[1])])
	lines.append(", ".join(bits) + ".")
	if g.balanced:
		lines.append("It stands in balance (%d in a hundred mirrored)." % roundi(float(g.balance) * 100.0))
	else:
		lines.append("%d in a hundred of it is mirrored; at %d it would stand in balance." % [roundi(float(g.balance) * 100.0), roundi(BALANCE_AT * 100.0)])
	var nxt := int(g.rank) + 1
	if nxt < RANKS.size():
		lines.append("At %d it would be %s." % [int(RANKS[nxt][0]), str(RANKS[nxt][1])])
	return "\n".join(lines)


# ------------------------------------------------------------------ the pieces

static var _mats := {}

static func _mat(key: String, col: Color, rough := 0.9, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


## Pale smooth stone, as in the temples, with a little grit in it (not a white egg): a soft noise in its colour,
## laid across the world (triplanar) so it runs on unbroken from one piece to the next.
static func pale(key := "pale", col := Color(0.9, 0.88, 0.84)) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var nz := FastNoiseLite.new()
	nz.seed = 53
	nz.frequency = 0.035
	nz.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = nz
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	var ramp := Gradient.new()
	ramp.set_color(0, col.darkened(0.12))
	ramp.set_color(1, col.lightened(0.04))
	tex.color_ramp = ramp
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.6
	m.roughness = 0.85
	_mats[key] = m
	return m


## Clipped leaves: a fine, broken green, darker in its hollows, so a hedge's face reads as leaf, not as a box.
static func leafy(key: String, col: Color) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var nz := FastNoiseLite.new()
	nz.seed = 17
	nz.noise_type = FastNoiseLite.TYPE_CELLULAR
	nz.frequency = 0.09
	var tex := NoiseTexture2D.new()
	tex.noise = nz
	tex.seamless = true
	tex.width = 128
	tex.height = 128
	var ramp := Gradient.new()
	ramp.set_color(0, col.darkened(0.3))
	ramp.set_color(1, col.lightened(0.12))
	tex.color_ramp = ramp
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 1.4
	m.roughness = 1.0
	_mats[key] = m
	return m


static func gold() -> StandardMaterial3D:
	return _mat("gold", Color(0.86, 0.68, 0.3), 0.4, 0.6)


## Draws piece k into n (its collision on body). b is the builder, for its parts and lights.
static func draw(b, n: Node3D, body: StaticBody3D, k: String, is_ghost: bool, footing: bool) -> void:
	var m: Dictionary = b.w._m
	match k:
		"column":
			# a round shaft of pale stone between a square base and a capital, a storey high, on a corner of the grid
			var st := pale()
			if footing:
				b._part(n, null, Vector3(0.78, 0.7, 0.78), Vector3(0, -0.3, 0), pale("pale_dark", Color(0.7, 0.68, 0.64)), is_ghost)
			b._part(n, null, Vector3(0.72, 0.22, 0.72), Vector3(0, 0.11, 0), st, is_ghost)
			b._part(n, null, Vector3(0.6, 0.1, 0.6), Vector3(0, 0.27, 0), st, is_ghost)
			var sh: MeshInstance3D = b._cyl(n, 0.24, 2.46, Vector3(0, 1.55, 0), st, is_ghost)
			(sh.mesh as CylinderMesh).radial_segments = 14
			(sh.mesh as CylinderMesh).bottom_radius = 0.27   # a little swell to its foot
			for y in [0.42, 2.7]:
				var ring: MeshInstance3D = b._cyl(n, 0.29, 0.06, Vector3(0, y, 0), st, is_ghost)
				(ring.mesh as CylinderMesh).radial_segments = 14
			b._part(n, null, Vector3(0.62, 0.12, 0.62), Vector3(0, 2.8, 0), st, is_ghost)
			b._part(n, null, Vector3(0.76, 0.14, 0.76), Vector3(0, 2.93, 0), st, is_ghost)
			_hit(b, n, body, Vector3(0.5, 3.0, 0.5), Vector3(0, 1.5, 0), is_ghost)
		"archway":
			# two piers and a round arch of pale stone, its stones picked out round the curve; walked through
			var st := pale()
			var dk := pale("pale_dark", Color(0.7, 0.68, 0.64))
			var low := -1.0 if footing else 0.0
			for s in [-1.0, 1.0]:
				b._part(n, body, Vector3(0.7, 3.0 - low, 0.5), Vector3(s * 1.15, (3.0 + low) * 0.5, 0), st, is_ghost)
				b._part(n, null, Vector3(0.8, 0.14, 0.6), Vector3(s * 1.15, 2.02, 0), dk, is_ghost)   # the impost
			b._part(n, null, Vector3(GRID_W, 0.2, 0.56), Vector3(0, 2.92, 0), dk, is_ghost)   # the cornice
			# the spandrels: slabs that fill from the curve out to the piers, row by row
			var r := 0.8
			var spring := 2.0
			var rows := 8
			for j in rows:
				var y0 := spring + float(j) * (r / rows)
				var y1 := y0 + r / rows
				var half := sqrt(maxf(0.0, r * r - pow((y0 + y1) * 0.5 - spring, 2.0)))
				var wdt := 0.8 - half
				if wdt > 0.01:
					for s in [-1.0, 1.0]:
						b._part(n, null, Vector3(wdt, y1 - y0, 0.5), Vector3(s * (half + wdt * 0.5), (y0 + y1) * 0.5, 0), st, is_ghost)
			b._part(n, null, Vector3(1.6, 3.0 - spring - r, 0.5), Vector3(0, (spring + r + 2.82) * 0.5, 0), st, is_ghost)
			# the arch stones, close-set round the curve and standing a finger proud, the keystone gold-touched
			var nv := 11
			for i in nv:
				var a := PI * (float(i) + 0.5) / float(nv)
				var vs: MeshInstance3D = b._part(n, null, Vector3(PI * (r + 0.12) / float(nv) - 0.03, 0.24, 0.54), Vector3(cos(a) * (r + 0.12), spring + sin(a) * (r + 0.12), 0), gold() if i == nv / 2 else dk, is_ghost)
				if vs:
					vs.rotation.z = a - PI * 0.5
			_hit(b, n, body, Vector3(1.6, 0.55, 0.5), Vector3(0, 2.725, 0), is_ghost)   # (the lintel: head room under it)
			body.set_meta("hard", true)
		"battlement":
			# a parapet with three merlons, for a wall's top or a floor's edge: shoot through the crenels
			var st := pale("pale_dark", Color(0.7, 0.68, 0.64))
			if footing:
				b._part(n, null, Vector3(GRID_W, 1.0, 0.52), Vector3(0, -0.5, 0), st, is_ghost)   # on the ground: a footing
			b._part(n, body, Vector3(GRID_W, 0.55, 0.5), Vector3(0, 0.275, 0), st, is_ghost)
			b._part(n, null, Vector3(GRID_W + 0.04, 0.08, 0.58), Vector3(0, 0.58, 0), pale(), is_ghost)
			# spaced so the crenels between pieces in a row are as wide as those within one: an even parapet
			for x in [-1.0, 0.0, 1.0]:
				b._part(n, body, Vector3(0.55, 0.62, 0.5), Vector3(x, 0.93, 0), st, is_ghost)
				b._part(n, null, Vector3(0.61, 0.07, 0.56), Vector3(x, 1.27, 0), pale(), is_ghost)
			body.set_meta("hard", true)
		"spire":
			# a steep four-sided roof of dark slate over its square, a gold finial at its point
			var slate := _mat("slate", Color(0.22, 0.25, 0.3), 0.75)
			b._part(n, body, Vector3(GRID_W + 0.3, 0.25, GRID_W + 0.3), Vector3(0, 0.12, 0), m.darkwood, is_ghost)
			var cone: MeshInstance3D = b._cone(n, 2.3, 3.8, Vector3(0, 2.15, 0), slate, is_ghost)
			(cone.mesh as CylinderMesh).radial_segments = 4
			cone.rotation.y = PI * 0.25
			var ft: MeshInstance3D = b._cyl(n, 0.04, 0.7, Vector3(0, 4.3, 0), gold(), is_ghost)
			var ball: MeshInstance3D = b._cyl(n, 0.1, 0.16, Vector3(0, 4.55, 0), gold(), is_ghost)
			if ball:
				var sm := SphereMesh.new()
				sm.radius = 0.1
				sm.height = 0.2
				ball.mesh = sm
			if ft:
				ft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_hit(b, n, body, Vector3(2.0, 1.4, 2.0), Vector3(0, 0.95, 0), is_ghost)
		"dome":
			# a white dome on a low drum, the whole square, with a gold boss and a ring of paw-glyphs round its foot
			var white := pale("dome_white", Color(0.93, 0.92, 0.89))
			var drum: MeshInstance3D = b._cyl(n, 1.4, 1.1, Vector3(0, 0.55, 0), pale(), is_ghost)
			(drum.mesh as CylinderMesh).radial_segments = 24
			var band: MeshInstance3D = b._cyl(n, 1.47, 0.12, Vector3(0, 1.08, 0), pale("pale_dark", Color(0.7, 0.68, 0.64)), is_ghost)
			(band.mesh as CylinderMesh).radial_segments = 24
			b._part(n, body, Vector3(GRID_W + 0.1, 0.12, GRID_W + 0.1), Vector3(0, 0.06, 0), pale("pale_dark", Color(0.7, 0.68, 0.64)), is_ghost)
			var dm := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.36
			sm.height = 1.36
			sm.is_hemisphere = true
			sm.radial_segments = 28
			sm.rings = 10
			dm.mesh = sm
			dm.material_override = white if not is_ghost else b._ok_m
			dm.position = Vector3(0, 1.12, 0)
			n.add_child(dm)
			var boss: MeshInstance3D = b._cyl(n, 0.12, 0.4, Vector3(0, 2.62, 0), gold(), is_ghost)
			(boss.mesh as CylinderMesh).top_radius = 0.02
			for i in 8:
				var a := TAU * float(i) / 8.0
				var g: MeshInstance3D = b._cyl(n, 0.08, 0.03, Vector3(sin(a) * 1.41, 0.55, cos(a) * 1.41), gold(), is_ghost)
				if g:
					g.rotation = Vector3(PI * 0.5, a, 0)
			_hit(b, n, body, Vector3(2.0, 2.0, 2.0), Vector3(0, 1.2, 0), is_ghost)
		"paving":
			# flagstones laid on the ground over a square, set to its slope (WBuildGrand.settle)
			b._part(n, body, Vector3(GRID_W, 0.3, GRID_W), Vector3(0, -0.12, 0), pale("pave_bed", Color(0.3, 0.28, 0.26)), is_ghost)
			var stones := [pale("pave_a", Color(0.55, 0.52, 0.47)), pale("pave_b", Color(0.47, 0.45, 0.41)), pale("pave_c", Color(0.6, 0.57, 0.51))]
			for i in 3:
				for j in 3:
					var h := 0.05 + 0.015 * float((i * 7 + j * 3) % 3)
					b._part(n, null, Vector3(0.92, h, 0.92), Vector3(-1.0 + i * 1.0, 0.03 + h * 0.5, -1.0 + j * 1.0), stones[(i + j * 2) % 3], is_ghost)
			body.set_meta("floor", true)
		"high_seat":
			# a high-backed seat of dark wood on a stone dais, cushioned in red, a gold pawprint on its crest
			var dk: Material = m.darkwood
			var wd: Material = m.wood
			var red := _mat("seat_red", Color(0.5, 0.12, 0.1), 1.0)
			b._part(n, body, Vector3(1.7, 0.22, 1.5), Vector3(0, 0.11, 0), pale("pale_dais", Color(0.8, 0.78, 0.74)), is_ghost)
			b._part(n, null, Vector3(1.3, 0.12, 1.1), Vector3(0, 0.28, 0.05), pale("pale_dark", Color(0.7, 0.68, 0.64)), is_ghost)
			b._part(n, body, Vector3(1.0, 0.42, 0.8), Vector3(0, 0.55, 0.05), wd, is_ghost)
			b._part(n, null, Vector3(1.04, 0.06, 0.84), Vector3(0, 0.36, 0.05), dk, is_ghost)
			b._part(n, null, Vector3(0.84, 0.1, 0.7), Vector3(0, 0.81, 0.08), red, is_ghost)
			b._part(n, body, Vector3(1.0, 1.9, 0.16), Vector3(0, 1.25, -0.3), wd, is_ghost)
			b._part(n, null, Vector3(0.74, 1.3, 0.04), Vector3(0, 1.38, -0.21), red, is_ghost)
			# its back, for those who come in behind it: two carved panels of the paler wood in a dark frame,
			# gold-edged, and the pawprint again between them
			for y in [0.92, 1.68]:
				b._part(n, null, Vector3(0.7, 0.6, 0.03), Vector3(0, y, -0.39), dk, is_ghost)
				b._part(n, null, Vector3(0.56, 0.46, 0.02), Vector3(0, y, -0.41), wd, is_ghost)
			b._part(n, null, Vector3(0.84, 0.05, 0.035), Vector3(0, 1.3, -0.395), gold(), is_ghost)
			for y in [0.6, 2.0]:
				b._part(n, null, Vector3(0.84, 0.04, 0.035), Vector3(0, y, -0.395), gold(), is_ghost)
			var bp: MeshInstance3D = b._cyl(n, 0.07, 0.02, Vector3(0, 1.68, -0.425), gold(), is_ghost)
			if bp:
				bp.rotation.x = PI * 0.5
			for t in 4:
				var ba := -0.9 + t * 0.6
				var btoe: MeshInstance3D = b._cyl(n, 0.03, 0.02, Vector3(sin(ba) * 0.11, 1.68 + cos(ba) * 0.11, -0.425), gold(), is_ghost)
				if btoe:
					btoe.rotation.x = PI * 0.5
			for s in [-1.0, 1.0]:
				b._part(n, null, Vector3(0.04, 1.44, 0.035), Vector3(s * 0.42, 1.3, -0.395), gold(), is_ghost)
				b._part(n, null, Vector3(0.14, 0.42, 0.8), Vector3(s * 0.52, 0.97, 0.05), dk, is_ghost)
				b._part(n, null, Vector3(0.18, 0.08, 0.86), Vector3(s * 0.52, 1.2, 0.07), gold(), is_ghost)
				b._cyl(n, 0.05, 0.16, Vector3(s * 0.45, 2.32, -0.3), gold(), is_ghost)
				var knob: MeshInstance3D = b._cyl(n, 0.09, 0.18, Vector3(s * 0.45, 2.47, -0.3), gold(), is_ghost)
				var ks := SphereMesh.new()
				ks.radius = 0.09
				ks.height = 0.18
				knob.mesh = ks
			b._part(n, null, Vector3(1.06, 0.12, 0.2), Vector3(0, 2.18, -0.3), gold(), is_ghost)
			# the pawprint, on the crest's face
			var pd: MeshInstance3D = b._cyl(n, 0.11, 0.03, Vector3(0, 1.86, -0.2), gold(), is_ghost)
			if pd:
				pd.rotation.x = PI * 0.5
			for t in 4:
				var a := -0.9 + t * 0.6
				var toe: MeshInstance3D = b._cyl(n, 0.045, 0.03, Vector3(sin(a) * 0.17, 1.86 + cos(a) * 0.17, -0.2), gold(), is_ghost)
				if toe:
					toe.rotation.x = PI * 0.5
		"runner":
			# a long carpet in deep red with a gold border, for a hall's floor
			var red := _mat("runner_red", Color(0.42, 0.1, 0.09), 1.0)
			b._part(n, body, Vector3(1.3, 0.03, 5.6), Vector3(0, 0.015, 0), red, is_ghost)
			for s in [-1.0, 1.0]:
				b._part(n, null, Vector3(0.09, 0.035, 5.5), Vector3(s * 0.55, 0.018, 0), _mat("runner_gold", Color(0.72, 0.55, 0.24), 1.0), is_ghost)
				b._part(n, null, Vector3(1.2, 0.035, 0.09), Vector3(0, 0.018, s * 2.7), _mat("runner_gold", Color(0.72, 0.55, 0.24), 1.0), is_ghost)
		"chandelier":
			# an iron ring of candles hung on a chain from the ceiling above
			var iron: Material = m.iron
			b._cyl(n, 0.025, 0.7, Vector3(0, 2.62, 0), iron, is_ghost)
			for i in 4:
				var a := TAU * float(i) / 4.0
				var arm: MeshInstance3D = b._part(n, null, Vector3(0.03, 0.03, 0.62), Vector3(sin(a) * 0.3, 2.42, cos(a) * 0.3), iron, is_ghost)
				if arm:
					arm.rotation.y = a
					arm.rotation.x = 0.35
			var hoop := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.56
			tm.outer_radius = 0.62
			tm.rings = 24
			tm.ring_segments = 6
			hoop.mesh = tm
			hoop.material_override = iron if not is_ghost else b._ok_m
			hoop.position = Vector3(0, 2.3, 0)
			n.add_child(hoop)
			for i in 8:
				var a := TAU * float(i) / 8.0
				b._cyl(n, 0.035, 0.16, Vector3(sin(a) * 0.59, 2.4, cos(a) * 0.59), _mat("wax_lit", Color(0.95, 0.9, 0.78), 0.8, 0.0, 0.35), is_ghost)   # (lit from within, as a burning candle is)
				var fl: MeshInstance3D = b._cone(n, 0.034, 0.11, Vector3(sin(a) * 0.59, 2.535, cos(a) * 0.59), m.flame, is_ghost)
				if fl:
					fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_hit(b, n, body, Vector3(1.3, 0.3, 1.3), Vector3(0, 2.35, 0), is_ghost)
			if not is_ghost:
				b._glow(n, Vector3(0, 2.3, 0), 2.2, 12.0)
		"hedge":
			# a clipped hedge on a floor's or the ground's edge, waist high and a little more
			var leaf := leafy("hedge", Color(0.34, 0.47, 0.22))
			var leaf2 := leafy("hedge2", Color(0.39, 0.52, 0.25))
			# its roots: soil a little proud of the ground, down into it where the ground falls away
			var root := 1.0 if footing else 0.0
			b._part(n, null, Vector3(GRID_W - 0.1, 0.14 + root, 0.6), Vector3(0, -0.04 - root * 0.5, 0), m.soil, is_ghost)
			b._part(n, body, Vector3(GRID_W - 0.06, 1.15, 0.66), Vector3(0, 0.62, 0), leaf, is_ghost)
			# a clipped top, a little uneven, as a hedge is
			for i in 8:
				var lump: MeshInstance3D = b._cyl(n, 0.3, 0.3, Vector3(-1.27 + i * 0.363, 1.2 + 0.03 * float((i * 5) % 3), 0.03 * float((i * 7) % 3 - 1)), leaf2 if i % 2 == 0 else leaf, is_ghost)
				if lump:
					var sm := SphereMesh.new()
					sm.radius = 0.27
					sm.height = 0.36
					sm.radial_segments = 10
					sm.rings = 5
					lump.mesh = sm
			# and its faces bulge a little between clippings, as a living hedge does
			for sd in [-1.0, 1.0]:
				for i in 7:
					var bulge: MeshInstance3D = b._cyl(n, 0.3, 0.3, Vector3(-1.2 + i * 0.4 + sd * 0.07, 0.55 + 0.22 * float((i * 3 + int(sd > 0.0)) % 3), sd * 0.31), leaf2 if i % 2 == 0 else leaf, is_ghost)
					if bulge:
						var bs := SphereMesh.new()
						bs.radius = 0.24
						bs.height = 0.42
						bs.radial_segments = 10
						bs.rings = 5
						bulge.mesh = bs
						bulge.scale = Vector3(1.0, 1.0, 0.3)
		"flower_bed":
			# a kerb of pale stone round dark soil, ash-bloom in it and a few ember-red heads
			var st := pale()
			_hit(b, n, body, Vector3(1.7, 0.3, 0.9), Vector3(0, 0.15, 0), is_ghost)
			for s in [-1.0, 1.0]:
				b._part(n, null, Vector3(1.7, 0.3, 0.12), Vector3(0, 0.15, s * 0.39), st, is_ghost)
				b._part(n, null, Vector3(0.12, 0.3, 0.66), Vector3(s * 0.79, 0.15, 0), st, is_ghost)
			b._part(n, null, Vector3(1.48, 0.22, 0.68), Vector3(0, 0.12, 0), m.soil, is_ghost)
			var bloom := _mat("bloom", Color(0.84, 0.86, 0.76), 1.0)
			var ember := _mat("bloom_red", Color(0.72, 0.22, 0.14), 1.0)
			var stem := _mat("stem", Color(0.3, 0.38, 0.2), 1.0)
			for i in 10:
				var x := -0.6 + float(i % 5) * 0.3 + (0.06 if i >= 5 else -0.04)
				var z := -0.15 if i < 5 else 0.17
				var h := 0.28 + 0.06 * float((i * 5) % 3)
				b._cyl(n, 0.015, h, Vector3(x, 0.22 + h * 0.5, z), stem, is_ghost)
				var hd: MeshInstance3D = b._cyl(n, 0.06, 0.05, Vector3(x, 0.24 + h, z), ember if i % 4 == 1 else bloom, is_ghost)
				if hd:
					hd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


const GRID_W := 3.0


## A box that only stops things (no mesh), and none on a ghost, which stops nothing and shows only what is drawn.
static func _hit(b, n: Node3D, body: StaticBody3D, size: Vector3, pos: Vector3, is_ghost: bool) -> void:
	if not is_ghost:
		b._part(n, body, size, pos, null, false)


## A piece laid on the ground's slope (paving): tilted to the four corners of its square, its foot at their middle.
## Called with the piece's node where it stands (built, or the ghost as it follows the aim).
static func settle(w, n: Node3D, k: String, p: Vector3) -> void:
	if k != "paving" or not is_instance_valid(n):
		return
	var h := corners(w, p)
	var dx: float = ((h[1] + h[3]) - (h[0] + h[2])) * 0.5 / GRID_W
	var dz: float = ((h[2] + h[3]) - (h[0] + h[1])) * 0.5 / GRID_W
	n.rotation = Vector3(-atan(dz), 0.0, atan(dx))


## The ground's height at a square's four corners: [x0z0, x1z0, x0z1, x1z1].
static func corners(w, p: Vector3) -> Array:
	var ci := floori(p.x / GRID_W)
	var cj := floori(p.z / GRID_W)
	var out: Array = []
	for c in [[0, 0], [1, 0], [0, 1], [1, 1]]:
		out.append(w.terrain.height_at((ci + c[0]) * GRID_W, (cj + c[1]) * GRID_W))
	return out
