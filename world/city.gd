class_name WCity
extends Node3D
## Saint Hesk's Crossing built tight (0.41): a citadel and a lower town. The old palisade stands within a stone
## citadel wall; below it a lower town of terraced houses, two and three storeys, shoulder to shoulder along two
## ring streets and the lane under the city wall, broken by alleys, by the streets from the four citadel gates,
## and by the squares where the city's life is: the market, the gunwrights' yard, the pit, the inn yard, the
## Order's archive, the barracks and the chapel. Only the named buildings are entered; the terraces are shells,
## all of them gathered into a few meshes and bodies, so three hundred houses cost about what thirty did.
## Laid out from the town's key alone, so every machine builds the same city, and no save holds any of it.

const CITADEL := 42.0          ## the citadel wall, about the old ward
const CITADEL_H := 8.0
const RINGS := [58.0, 82.0]    ## the two ring streets
const RING_HALF := 3.0
const LANE := 96.5             ## the lane under the city wall
const LANE_HALF := 2.0
const GATE_HALF := 3.9         ## the street from gate to gate (north to south) and a hand to spare
const CROSS_HALF := 2.9        ## the street east to west, from the citadel's side gates to the wall
const STOREY := 3.0
const PLINTH := 0.25           ## the ground floor stands this far above the street
## The terraces: [street, which side of it (-1 within, 1 without), depth, the street's half width, alleys]
const ROWS := [[58.0, -1.0, 8.0, 3.0, true], [58.0, 1.0, 7.5, 3.0, true], [82.0, -1.0, 7.5, 3.0, true],
	[82.0, 1.0, 8.0, 3.0, true], [96.5, 1.0, 10.4, 2.0, false]]
## The open places, kept clear of houses: [middle (off the city's middle), reach]
const SQUARES := {
	"market": [Vector2(70, 0), 15.0],
	"smiths": [Vector2(49.5, 49.5), 11.0],
	"pit": [Vector2(-42.1, 55.9), 15.0],
	"inn": [Vector2(-68.5, -14.6), 13.0],
	"archive": [Vector2(-49.5, -49.5), 12.0],
	"barracks": [Vector2(62.2, -62.2), 15.0],
	"chapel": [Vector2(-25.4, -88.4), 14.0],
	"house": [Vector2(-65.8, 23.9), 8.5],   # the house a pilgrim may buy (WCityLife), on its own yard between the rings
}
const SQUARE_NAMES := {"market": "The Market", "smiths": "The Gunwrights' Yard", "pit": "The Pit",
	"inn": "The Inn Yard", "archive": "The Order's Archive", "barracks": "The Barracks", "chapel": "Saint Hesk's Chapel"}
const CHAPEL_AT := Vector2(-26.2, -91.3)
const CANDLE_COST := 1

const PLASTER := [Color(0.86, 0.8, 0.66), Color(0.8, 0.7, 0.52), Color(0.9, 0.86, 0.76), Color(0.78, 0.62, 0.5),
	Color(0.7, 0.72, 0.66), Color(0.86, 0.74, 0.6), Color(0.68, 0.58, 0.46), Color(0.82, 0.66, 0.42)]
const STONE := [Color(0.52, 0.49, 0.45), Color(0.58, 0.53, 0.46), Color(0.46, 0.44, 0.42)]
const TIMBER := Color(0.25, 0.17, 0.12)
const ROOF := [Color(0.55, 0.27, 0.18), Color(0.46, 0.22, 0.16), Color(0.36, 0.34, 0.34), Color(0.6, 0.36, 0.22),
	Color(0.32, 0.3, 0.32), Color(0.5, 0.3, 0.2)]
const SHUTTER := [Color(0.22, 0.36, 0.26), Color(0.52, 0.18, 0.14), Color(0.2, 0.3, 0.44), Color(0.46, 0.34, 0.16)]
const CLOTH := [Color(0.7, 0.18, 0.14), Color(0.8, 0.62, 0.22), Color(0.22, 0.36, 0.6), Color(0.3, 0.5, 0.3),
	Color(0.88, 0.86, 0.8), Color(0.55, 0.3, 0.5)]
const GLASS := Color(0.12, 0.11, 0.1)
const CALLS := ["Hot broth! Two coin, and it's hot!", "Salt fish, salted this week!", "Lamp oil, good oil, burns clean!",
	"Shells, sorted and dry!", "Bread from the citadel ovens!", "Needles, thread, a patch for your coat!",
	"Roast tubers, roast tubers!", "News from the roads, a coin a telling!"]

var w
var k := ""
var c := Vector3.ZERO
var plots: Array = []      ## the terraces' houses, as laid out
var lamps: Array = []      ## where the street lamps stand (off the middle)
var _birds: Array = []     ## the market's hens: {node, home, to, wait, fly}
var _candle_day := -1
var _lit := true
var evening := 18.5      ## the hour the windows are lit from
var _m: StandardMaterial3D
var _gm: StandardMaterial3D
var shops: Array = []        ## each shop front built: [its counter's middle at the street, the way it faces]
var _kit := false            ## the terraces built in Saint Hesk's own kit (WTownKit): stone, limewash, slate
const HK_SHUT := Color(0.17, 0.21, 0.32)   ## the Guild's indigo, on shutters and doors
const HK_STONE := Color(0.6, 0.58, 0.54)   ## dressed stone, for sills, lintels and steps in plain colour


func setup(world, key: String, centre: Vector3) -> WCity:
	w = world
	k = key
	c = centre
	name = "City"
	return self


# ------------------------------------------------------------------ the plan

## Where each terrace house stands: {c (off the middle), yaw (its front's facing), fw (frontage), dp (depth), row, a, seed}
static func plan(key: String) -> Array:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(key) + 9191
	var out: Array = []
	for ri in ROWS.size():
		var row: Array = ROWS[ri]
		var rs: float = row[0]
		var side: float = row[1]
		var dp: float = row[2]
		var fr := rs + side * (float(row[3]) + 0.2)
		var circ := TAU * fr
		var s := 0.0
		var run := 0
		var next_alley := rr.randi_range(4, 7)
		while s < circ - 4.0:
			var fw := rr.randf_range(5.2, 8.4)
			var a := (s + fw * 0.5) / fr
			var u := Vector2(cos(a), sin(a))
			var face := -side * u
			var b := {"c": u * (fr + side * dp * 0.5), "yaw": atan2(face.x, face.y), "fw": fw, "dp": dp, "row": ri,
				"a": a, "seed": rr.randi()}
			if not plot_clear(b) or not clear_of_towers(b, key):
				s += 1.0
				run = 0
				continue
			out.append(b)
			s += fw
			run += 1
			if bool(row[4]) and run >= next_alley:
				# An alley through to the lane behind: wider within a ring, where the houses close in toward their backs
				s += 3.4 if side < 0.0 else 2.4
				run = 0
				next_alley = rr.randi_range(4, 7)
	return out


## A house's corners (off the city's middle).
static func corners(b: Dictionary, grow := 0.0) -> PackedVector2Array:
	var hw: float = float(b.fw) * 0.5 + grow
	var hd: float = float(b.dp) * 0.5 + grow
	var cs := cos(float(b.yaw))
	var sn := sin(float(b.yaw))
	var out := PackedVector2Array()
	for q in [Vector2(-hw, -hd), Vector2(hw, -hd), Vector2(hw, hd), Vector2(-hw, hd)]:
		out.append((b.c as Vector2) + Vector2(q.x * cs + q.y * sn, -q.x * sn + q.y * cs))
	return out


## Whether a house leaves the streets and squares clear.
static func plot_clear(b: Dictionary) -> bool:
	var pts := corners(b)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	if lo.x < GATE_HALF and hi.x > -GATE_HALF:
		return false
	if lo.y < CROSS_HALF and hi.y > -CROSS_HALF:
		return false
	for sk in SQUARES:
		if dist_to(b, SQUARES[sk][0]) < float(SQUARES[sk][1]):
			return false
	return not WSluice.in_cut(b)


## Whether a house stands clear of the towers in the city wall behind the lane (twelve about it, and the two
## at each great gate: WTownBuild._build_city), a hand's room between: the wall lane's backs ran into them.
static func clear_of_towers(b: Dictionary, key: String) -> bool:
	if int(b.row) != ROWS.size() - 1:
		return true   # (only the lane's row backs onto the wall)
	var R: float = WPlaces.SETTLEMENTS[key].radius if WPlaces.SETTLEMENTS.has(key) else 0.0
	if R <= 0.0:
		return true
	for i in 12:
		var a := i * TAU / 12.0 + TAU / 24.0
		if dist_to(b, Vector2(cos(a), sin(a)) * R) < 2.4 + 0.3:
			return false
	for g in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			if dist_to(b, Vector2(sx * (WTownBuild.CITY_GATE_W * 0.5 + 1.6), g * R)) < 1.6 + 0.3:
				return false
	return true


## How far a point (off the middle) lies from a house's footprint.
static func dist_to(b: Dictionary, p: Vector2) -> float:
	var d: Vector2 = p - (b.c as Vector2)
	var cs := cos(float(b.yaw))
	var sn := sin(float(b.yaw))
	var lx := d.x * cs - d.y * sn
	var lz := d.x * sn + d.y * cs
	var q := Vector2(maxf(absf(lx) - float(b.fw) * 0.5, 0.0), maxf(absf(lz) - float(b.dp) * 0.5, 0.0))
	return q.length()


## Whether a point (off the middle) is on one of the city's streets or squares (not in a house or a wall).
static func on_street(p: Vector2) -> bool:
	var r := p.length()
	if r > CITADEL + 1.0 and r < LANE + LANE_HALF + 0.2:
		for rs in RINGS:
			if absf(r - float(rs)) < RING_HALF:
				return true
		if absf(r - LANE) < LANE_HALF:
			return true
		if absf(p.x) < GATE_HALF - 0.5 or absf(p.y) < CROSS_HALF - 0.5:
			return true
	for sk in SQUARES:
		if p.distance_to(SQUARES[sk][0]) < float(SQUARES[sk][1]) - 2.0:
			return true
	return false


## The street lamps: along both ring streets and the lane, off the gate streets, outside the squares.
## What the map shows of the city, close in (WUI.MapDraw): [off the middle, name, tier, kind]. Tier 1 is named
## from the first close look (the quarters and the attractions), tier 2 only closer still (who stands where, the gates).
## kind: "square", "sluice", "house", "trade", "gate"; a fifth, if any, is named under it close in
static func map_spots(owned_house: bool) -> Array:
	var out: Array = []
	# (who keeps a stand in a quarter is named under it, close in: too near its middle for a dot of their own)
	var under := {"pit": "Dagny's board, Crispin's book", "market": "Percival's grille"}
	for sk in SQUARE_NAMES:
		out.append([SQUARES[sk][0], SQUARE_NAMES[sk], 1, "square", under.get(sk, "")])
	out.append([WPlaces.PEOPLE.hesk_marro.off, "The Guild Exchange", 1, "trade"])
	out.append([WSluice.axis_u() * WSluice.TOWER_R, "The Sluice", 1, "sluice"])
	out.append([SQUARES.house[0], "Your house" if owned_house else "The Pilgrims' House", 1, "house"])
	out.append([WSluice.axis_u() * WSluice.POOL_R, "The Sluice's pool", 2, "sluice"])
	out.append([Vector2(0, -110), "North gate", 2, "gate"])
	out.append([Vector2(0, 110), "South gate", 2, "gate"])
	out.append([Vector2(0, -122), "Toll bridge", 2, "gate"])
	return out


static func lamp_spots() -> Array:
	var out: Array = []
	var lines := [[58.0, 2.5, 20.0], [82.0, 2.5, 20.0], [LANE, -1.4, 26.0]]
	for li in lines:
		var rs: float = li[0]
		var n := int(TAU * rs / float(li[2]))
		for i in n:
			var a := (i + 0.5) * TAU / n
			var side := (1.0 if i % 2 == 0 else -1.0) if float(li[1]) > 0.0 else 1.0
			var p := Vector2(cos(a), sin(a)) * (rs + side * absf(float(li[1])))
			if absf(p.x) < GATE_HALF + 1.2 or absf(p.y) < CROSS_HALF + 1.2:
				continue
			var in_sq := false
			for sk in SQUARES:
				if p.distance_to(SQUARES[sk][0]) < float(SQUARES[sk][1]):
					in_sq = true
			if not in_sq and not WSluice.blocks(p):
				out.append(p)
	return out


# ------------------------------------------------------------------ building it

func build() -> void:
	_m = StandardMaterial3D.new()
	_m.vertex_color_use_as_albedo = true
	_m.vertex_color_is_srgb = true
	_m.roughness = 0.92
	var grit: StandardMaterial3D = w.mat(Color.WHITE, 0.92, 0.22, 0.35)
	_m.albedo_texture = grit.albedo_texture
	_m.uv1_triplanar = true
	_m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	_gm = StandardMaterial3D.new()
	_gm.albedo_color = Color(1.0, 0.78, 0.45)
	_gm.emission_enabled = true
	_gm.emission = Color(1.0, 0.62, 0.3)
	_gm.emission_energy_multiplier = 1.6
	_kit = WTownKit.use(k)
	plots = plan(k)
	# No house is raised over a camp built here before the city was (an older world)
	var camps: Array = w._built_at.map(func(p): return (p as Vector2) - Vector2(c.x, c.z)).filter(func(p): return p.length() < 125.0)
	if not camps.is_empty():
		plots = plots.filter(func(b): return not camps.any(func(p): return dist_to(b, p) < 3.0))
	# The terraces, gathered by eighths of the city, so what is behind you is not drawn
	var blocks: Array = []
	for i in 8:
		blocks.append(WCityBlock.new())
	for b in plots:
		var oct := int(floor(wrapf(float(b.a), 0.0, TAU) / (TAU / 8.0))) % 8
		_shell(blocks[oct], b)
	_laundry(blocks)
	var walls := WCityBlock.new()
	_citadel(walls)
	_lamps(walls)
	_squares(walls)
	_chapel(walls)
	for blk in blocks:
		if not (blk as WCityBlock).is_empty():
			(blk as WCityBlock).commit(self, _m, _gm, 0.0, _kit_mats())
	walls.commit(self, _m, _gm, 0.0, _kit_mats()).set_meta("joined", true)   # (the citadel's wall, its towers stand in it)
	sluice = WSluice.new().setup(w, self)
	add_child(sluice)
	sluice.build()
	if w.get("city_life") != null:
		w.city_life.build_city(self)
	_folk()


func _ground(p: Vector2) -> float:
	return w.terrain.height_at(c.x + p.x, c.z + p.y)


func _xf(origin: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), origin)


## The kit's materials for the terraces' textured surfaces, with the shops' awnings and goods; none without the kit.
func _kit_mats() -> Dictionary:
	if not _kit:
		return {}
	var out: Dictionary = WTownKit.mats(k).duplicate()
	out.merge(WTownKit.mats("shop"))
	return out


func _at(xf: Transform3D, x: float, y: float, z: float, rot := Vector3.ZERO) -> Transform3D:
	var t := Transform3D(Basis.from_euler(rot), Vector3(x, y, z))
	return xf * t


## One terrace house, as a shell: a stone or plastered ground floor, timber-framed upper storeys jettied out over
## the street, windows (some lit), a door, a shop's counter and awning for some, signs, flower boxes, a chimney,
## a pitched roof with its ridge along the street or its gable to it, and the odd crate or barrel by the door.
func _shell(blk: WCityBlock, b: Dictionary) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = int(b.seed)
	var fw: float = b.fw
	var dp: float = b.dp
	var hi := -INF
	var lo := INF
	for q in corners(b, 0.3):
		var h := _ground(q)
		hi = maxf(hi, h)
		lo = minf(lo, h)
	var bc: Vector2 = b.c
	var X := _xf(Vector3(c.x + bc.x, hi, c.z + bc.y), float(b.yaw))
	var row := int(b.row)
	var floors := 3 if rr.randf() < (0.5 if row == 0 else 0.32) else 2
	var timbered := rr.randf() < 0.62
	var jet := 0.45 if timbered else 0.0
	var plaster: Color = PLASTER[rr.randi() % PLASTER.size()]
	var stone: Color = STONE[rr.randi() % STONE.size()]
	var roof: Color = ROOF[rr.randi() % ROOF.size()]
	var shutters := rr.randf() < 0.45
	var shut: Color = SHUTTER[rr.randi() % SHUTTER.size()]
	var stony := rr.randf() < 0.55
	# In Hesk's kit: the ground floor of dressed stone, limewash above, slate over, indigo shutters and doors
	var sp := ""
	var lp := ""
	var rp := ""
	var stone_t := stone
	var plaster_t := plaster
	var door_c := TIMBER.darkened(0.2)
	if _kit:
		var kr := RandomNumberGenerator.new()
		kr.seed = int(b.seed) + 7
		sp = "stone"
		lp = "lime"
		rp = "roof"
		stony = true
		timbered = false   # (no timber framing on Hesk's stone and limewash: a stone string course instead)
		jet = 0.0
		shutters = kr.randf() < 0.8
		shut = HK_SHUT.lightened(kr.randf_range(0.0, 0.12))
		door_c = HK_SHUT.darkened(float(int(kr.randf_range(0.0, 0.2) * 20.0)) / 20.0)   # (four shades: a leaf's mesh is shared)
		stone_t = Color(1, 1, 1).darkened(kr.randf_range(0.0, 0.12))
		plaster_t = WTownKit.HK_LIME[kr.randi() % WTownKit.HK_LIME.size()]
		roof = Color(1, 1, 1).darkened(kr.randf_range(0.0, 0.12))
		stone = HK_STONE.darkened(kr.randf_range(0.0, 0.1))
	var main_street := row < 4
	var shop := main_street and rr.randf() < 0.24
	var eaves := PLINTH + floors * STOREY
	var open_sides: Array = []
	var cs := cos(float(b.yaw))
	var sn := sin(float(b.yaw))
	for sx in [-1.0, 1.0]:
		var lx: float = sx * (fw * 0.5 + 1.6)
		if on_street(bc + Vector2(lx * cs, -lx * sn)):
			open_sides.append(sx)
	# The footing, down to the lowest ground under it, and the whole house solid
	var foot := hi - lo + 0.6
	blk.box(_at(X, 0, PLINTH - (foot + PLINTH) * 0.5, 0), Vector3(fw, foot + PLINTH, dp), stone_t.darkened(0.1) if _kit else stone.darkened(0.1), false, false, true, sp)
	blk.shapes.append([_at(X, 0, (eaves - foot) * 0.5, 0), Vector3(fw, eaves + foot, dp)])
	# The storeys, each upper one out over the street a little further
	for f in floors:
		var y0 := PLINTH + f * STOREY
		var d := dp + jet * f
		var zc := jet * f * 0.5
		var low := f == 0 and stony
		var col: Color = (stone_t if low else plaster_t) if _kit else (stone if low else plaster)
		# (a jettied storey keeps its underside: from the street one looks up at it)
		blk.box(_at(X, 0, y0 + STOREY * 0.5, zc), Vector3(fw, STOREY, d), col, false, false, not (f > 0 and jet > 0.0), sp if low else lp)
		var front := zc + d * 0.5
		if _kit and f > 0:
			# the string course between the storeys, dressed stone in the walls' own picture, round the front
			blk.box(_at(X, 0, y0 + 0.02, front + 0.04), Vector3(fw + 0.02, 0.2, 0.12), stone_t.lightened(0.15), false, false, true, sp)
		elif f > 0 or timbered:
			blk.box(_at(X, 0, y0 + 0.11, front + 0.03), Vector3(fw, 0.22, 0.1), TIMBER)
		if timbered and f > 0:
			var posts := [-fw * 0.5 + 0.1, fw * 0.5 - 0.1]
			if fw > 6.4:
				posts.append(0.0)
			for px in posts:
				blk.box(_at(X, px, y0 + STOREY * 0.5, front + 0.03), Vector3(0.18, STOREY, 0.08), TIMBER)
			if rr.randf() < 0.55:
				for sx in [-1.0, 1.0]:
					blk.box(_at(X, sx * fw * 0.3, y0 + STOREY * 0.5, front + 0.035, Vector3(0, 0, sx * 0.62)), Vector3(0.13, 2.4, 0.06), TIMBER)
		# Its windows, and on the ground floor its door (and its counter, if it keeps a shop)
		var nwin := clampi(int(fw / 2.2), 1, 3)
		var door_i := rr.randi() % nwin
		for i in nwin:
			var x := -fw * 0.5 + (i + 0.5) * fw / nwin
			if f == 0 and i == door_i:
				_door(blk, X * Transform3D(Basis(), Vector3(x, PLINTH, front)), door_c)
				# (their people go in and come out here: WCityCrowd)
				var stand := X * Vector3(x, 0, front + 0.6)
				b["door2"] = Vector2(stand.x - c.x, stand.z - c.z)
				blk.box(_at(X, x, PLINTH + 2.24, front + 0.06), Vector3(1.4, 0.18, 0.12), stone.lightened(0.15))
				blk.box(_at(X, x, PLINTH * 0.5, front + 0.3), Vector3(1.3, PLINTH, 0.6), stone)
				if rr.randf() < 0.3:
					_crate(blk, X, x + (1.3 if x < 0.0 else -1.3), front, rr)
				continue
			if f == 0 and shop:
				continue
			var lit := rr.randf() < (0.4 if f > 0 else 0.2)
			var wy := y0 + 1.65
			blk.box(_at(X, x, wy, front + 0.03), Vector3(0.8, 1.15, 0.06), GLASS, false, lit)
			blk.box(_at(X, x, wy - 0.62, front + 0.06), Vector3(0.98, 0.08, 0.14), stone.lightened(0.2))
			if shutters and f > 0:
				for sx in [-1.0, 1.0]:
					blk.box(_at(X, x + sx * 0.6, wy, front + 0.05), Vector3(0.36, 1.15, 0.05), shut)
			if f > 0 and rr.randf() < 0.2:
				blk.box(_at(X, x, wy - 0.75, front + 0.16), Vector3(0.9, 0.18, 0.26), TIMBER.lightened(0.15))
				blk.box(_at(X, x, wy - 0.6, front + 0.16), Vector3(0.84, 0.12, 0.2), Color(0.28, 0.46, 0.22))
				for j in 3:
					blk.box(_at(X, x - 0.3 + j * 0.3, wy - 0.52, front + 0.18), Vector3(0.12, 0.1, 0.12), CLOTH[rr.randi() % 3])
		if f == 0 and shop:
			_shop(blk, X, fw, front, door_i, nwin, rr)
		# The end of a terrace, where its side looks onto a street or a square: windows there too, and a side door
		for sx in open_sides:
			var n := maxi(1, int(dp / 3.0))
			for i in n:
				var z := zc - d * 0.5 + (i + 0.5) * d / n
				var sxf: float = sx
				if f == 0 and i == n - 1:
					_door(blk, X * Transform3D(Basis(Vector3.UP, sxf * PI * 0.5), Vector3(sxf * fw * 0.5, PLINTH, z)), door_c)
					continue
				blk.box(_at(X, sxf * (fw * 0.5 + 0.03), y0 + 1.65, z), Vector3(0.06, 1.15, 0.8), GLASS, false, rr.randf() < 0.2)
				blk.box(_at(X, sxf * (fw * 0.5 + 0.06), y0 + 1.03, z), Vector3(0.14, 0.08, 0.98), stone.lightened(0.2))
				if shutters and f > 0:
					for sz in [-1.0, 1.0]:
						blk.box(_at(X, sxf * (fw * 0.5 + 0.05), y0 + 1.65, z + sz * 0.6), Vector3(0.05, 1.15, 0.36), shut)
		# One window at the back of each storey, over the yards
		blk.box(_at(X, rr.randf_range(-fw * 0.25, fw * 0.25), y0 + 1.65, -dp * 0.5 - 0.03), Vector3(0.7, 1.0, 0.06), GLASS, false, rr.randf() < 0.15)
	var top_d := dp + jet * (floors - 1)
	var top_z := jet * (floors - 1) * 0.5
	# A sign hung out over the street
	if main_street and rr.randf() < 0.2:
		var sx := (fw * 0.5 - 0.7) * (1.0 if rr.randf() < 0.5 else -1.0)
		var sf := dp * 0.5 + jet
		blk.box(_at(X, sx, PLINTH + STOREY + 0.1, sf + 0.55), Vector3(0.07, 0.07, 1.1), TIMBER)
		blk.box(_at(X, sx, PLINTH + STOREY - 0.42, sf + 0.7), Vector3(0.06, 0.66, 0.8), CLOTH[rr.randi() % CLOTH.size()])
	# The roof: its ridge along the street, or its gable to it; a chimney standing a little over the ridge
	var roof_h: float
	var along := rr.randf() < 0.62
	if along:
		var rd := top_d + 0.9
		roof_h = rd * rr.randf_range(0.44, 0.56)
		blk.gable(_at(X, 0, eaves, top_z), fw + 0.04, rd, roof_h, roof, plaster_t, rp, lp)
	else:
		var span := fw + 0.3
		roof_h = span * rr.randf_range(0.6, 0.8)
		blk.gable(_at(X, 0, eaves, top_z, Vector3(0, PI * 0.5, 0)), top_d + 0.7, span, roof_h, roof, plaster_t, rp, lp)
	if rr.randf() < 0.38:
		var cx := rr.randf_range(-fw * 0.3, fw * 0.3) if along else 0.0
		var cz := top_z - 0.5 if along else top_z - top_d * 0.3
		var ch := roof_h + 0.9
		blk.box(_at(X, cx, eaves + ch * 0.5, cz), Vector3(0.62, ch, 0.62), stone.darkened(0.15))
		blk.box(_at(X, cx, eaves + ch + 0.06, cz), Vector3(0.78, 0.12, 0.78), stone.darkened(0.3))


## A closed home's door (art bible, Building rule 5: in Saint Hesk's some homes stay shut), on the wall at F (its foot's
## middle on the wall's face, +z out): the dark of the hall behind drawn on the wall, and the leaf before it on its
## own hinge (WTownDoors), which swings in over that dark when the household goes in or comes out. A pilgrim may
## knock. The leaves are one mesh for each shade of door, shared.
var _leaf_meshes := {}


func _door(blk: WCityBlock, F: Transform3D, col: Color) -> void:
	blk.box(F * Transform3D(Basis(), Vector3(0, 1.06, 0.01)), Vector3(1.0, 2.12, 0.02), Color(0.035, 0.03, 0.028))
	var key := col.to_html()
	if not _leaf_meshes.has(key):
		var lb := WCityBlock.new()
		lb.box(Transform3D(Basis(), Vector3(0.525, 1.075, 0.035)), Vector3(1.05, 2.15, 0.07), col)
		for y in [0.4, 1.1, 1.8]:
			lb.box(Transform3D(Basis(), Vector3(0.525, y, 0.08)), Vector3(0.97, 0.1, 0.03), col.darkened(0.25))
		lb.box(Transform3D(Basis(), Vector3(0.9, 1.05, 0.1)), Vector3(0.07, 0.12, 0.04), Color(0.2, 0.2, 0.22))
		lb.box(Transform3D(Basis(), Vector3(0.525, 1.55, 0.1)), Vector3(0.16, 0.2, 0.02), Color(0.62, 0.5, 0.26))   # the brass knocker
		var tmp := Node3D.new()
		lb.commit(tmp, _m, _gm)
		var found: Array = tmp.find_children("*", "MeshInstance3D", true, false)
		_leaf_meshes[key] = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
		tmp.free()
	var mi := MeshInstance3D.new()
	mi.mesh = _leaf_meshes[key]
	mi.material_override = _m
	mi.visibility_range_end = 70.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WTownDoors.hang(self, F * Transform3D(Basis(), Vector3(-0.525, 0, 0.03)), 1.05, 2.15, mi, {"kind": "city", "knock": true})


func _crate(blk: WCityBlock, X: Transform3D, x: float, front: float, rr: RandomNumberGenerator) -> void:
	if rr.randf() < 0.5:
		var s := rr.randf_range(0.55, 0.75)
		blk.box(_at(X, x, PLINTH * 0.0 + s * 0.5, front + 0.5, Vector3(0, rr.randf_range(-0.3, 0.3), 0)), Vector3(s, s, s), Color(0.5, 0.38, 0.24), true)
		if rr.randf() < 0.5:
			blk.box(_at(X, x, s + 0.22, front + 0.5, Vector3(0, rr.randf(), 0)), Vector3(0.44, 0.44, 0.44), Color(0.56, 0.42, 0.26))
	else:
		blk.box(_at(X, x, 0.45, front + 0.45), Vector3(0.6, 0.9, 0.6), Color(0.36, 0.24, 0.15), true)
		for y in [0.2, 0.7]:
			blk.box(_at(X, x, y, front + 0.45), Vector3(0.64, 0.06, 0.64), Color(0.2, 0.2, 0.22))


## A shop's front: the shutters let down as a counter, the goods on it, and a cloth awning over.
var _shop_names := {}   ## how many of the city's shops have been named, by their sign's picture


func _shop_name(pic: String) -> String:
	var i: int = _shop_names.get(pic, 0)
	_shop_names[pic] = i + 1
	return WTownKit.sign_name("hesk_city", pic, i)


func _shop(blk: WCityBlock, X: Transform3D, fw: float, front: float, door_i: int, nwin: int, rr: RandomNumberGenerator) -> void:
	var door_x := -fw * 0.5 + (door_i + 0.5) * fw / nwin
	var wd := fw - 1.8
	var x := 0.0 if nwin == 1 else (-0.6 if door_x > 0.0 else 0.6)
	if nwin == 1:
		wd = fw - 2.2
		x = (0.0 if door_x == 0.0 else -signf(door_x) * 0.5)
	wd = maxf(wd, 1.6)
	shops.append([X * Vector3(x, PLINTH, front), X.basis.z.normalized()])
	# its painted sign hung out from the wall over the awning, under the windows above, at the shop's far end
	# from the door, edge-on to the wall so it is read from along the street
	var pic: String = ["goods", "bread", "oil", "healer", "goods", "bread"][rr.randi() % 6]
	var end := x + (wd * 0.5 + 0.1) * (-1.0 if door_x > x else 1.0)
	var nm := _shop_name(pic)
	WTownKit.wall_sign(self, X * Vector3(end, PLINTH + STOREY + 0.72, front + 0.02), X.basis.z, pic, nm, 0.6)
	# Its keeper (the day books' stall-keeper): in the street at the counter's door end, facing those who come,
	# from 7:00 to dusk (WDayBook.settle gives every noted stall one)
	if w.get("day_book") != null:
		var out := (X.basis.z * Vector3(1, 0, 1)).normalized()
		var kx := x + (wd * 0.5 + 0.4) * (1.0 if door_x >= x else -1.0)
		w.day_book.note(k, "stalls", X * Vector3(kx, PLINTH, front + 0.45), atan2(out.x, out.z), [],
			{"front": X * Vector3(x, PLINTH, front + 1.5), "name": nm, "pic": pic})
	if _kit:
		_kit_shop(blk, X, front, x, wd, rr)
		return
	blk.box(_at(X, x, PLINTH + 1.55, front + 0.03), Vector3(wd, 1.5, 0.06), Color(0.24, 0.17, 0.11), false, rr.randf() < 0.3)
	blk.box(_at(X, x, PLINTH + 0.8, front + 0.3), Vector3(wd + 0.2, 0.1, 0.6), TIMBER.lightened(0.2))
	for j in int(wd / 0.5):
		var gx := x - wd * 0.5 + 0.3 + j * 0.5
		var g: Color = [Color(0.7, 0.5, 0.2), Color(0.5, 0.22, 0.16), Color(0.6, 0.6, 0.55), Color(0.3, 0.42, 0.2), Color(0.45, 0.32, 0.22)][rr.randi() % 5]
		var s := rr.randf_range(0.16, 0.3)
		blk.box(_at(X, gx, PLINTH + 0.85 + s * 0.5, front + 0.3 + rr.randf_range(-0.12, 0.12)), Vector3(s, s, s), g)
	var cl: Color = CLOTH[rr.randi() % CLOTH.size()]
	blk.box(_at(X, x, PLINTH + 2.6, front + 0.62, Vector3(0.38, 0, 0)), Vector3(wd + 0.4, 0.05, 1.35), cl)
	blk.box(_at(X, x, PLINTH + 2.32, front + 1.24), Vector3(wd + 0.4, 0.24, 0.04), cl.darkened(0.2))


## A shop's front in the town's kit: the opening backed with boards, the lower shutter let down on two brackets
## as the counter (the town's shutter paint), crates and open sacks of one or two goods on it, and a striped
## canvas awning in the shop's dye on a pole, its valance hanging at the front.
func _kit_shop(blk: WCityBlock, X: Transform3D, front: float, x: float, wd: float, rr: RandomNumberGenerator) -> void:
	var um := WTownKit.PX / WTownKit.TRIM_PX
	var strip := func(name: String) -> Vector2:
		var r: Array = WTownKit.TRIM[name]
		return Vector2(float(r[0]) + 2.0, float(r[0]) + float(r[1]) - 2.0) / WTownKit.TRIM_PX
	var sb := func(xf: Transform3D, size: Vector3, name: String, col := Color.WHITE) -> void:
		var v: Vector2 = strip.call(name)
		blk.sbox(xf, size, col, "trim", um, v.x, v.y, rr.randf())
	if rr.randf() < 0.3:
		blk.box(_at(X, x, PLINTH + 1.55, front + 0.03), Vector3(wd, 1.5, 0.06), Color(0.24, 0.17, 0.11), false, true)
	else:
		sb.call(_at(X, x, PLINTH + 1.55, front + 0.03), Vector3(wd, 1.5, 0.06), "boards_b", Color(0.45, 0.42, 0.4))
	# the counter: the shutter let down flat, a rail along its edge, two brackets under it
	sb.call(_at(X, x, PLINTH + 0.8, front + 0.32), Vector3(wd + 0.1, 0.06, 0.6), "boards_a")
	sb.call(_at(X, x, PLINTH + 0.85, front + 0.6), Vector3(wd + 0.1, 0.06, 0.05), "beam4")
	for sx in [-1.0, 1.0]:
		sb.call(_at(X, x + sx * (wd * 0.5 - 0.2), PLINTH + 0.55, front + 0.2, Vector3(0.6, 0, 0)), Vector3(0.07, 0.5, 0.07), "beam2")
	# the goods: crates and open sacks along the counter, each heaped with one of the shop's one or two kinds
	var kinds := [rr.randi() % 8]
	if rr.randf() < 0.6:
		kinds.append(rr.randi() % 8)
	var gx := x - wd * 0.5 + 0.12
	while gx < x + wd * 0.5 - 0.45:
		var cw := rr.randf_range(0.36, 0.5)
		var cd := rr.randf_range(0.3, 0.42)
		var ch := rr.randf_range(0.14, 0.24)
		var cz := front + 0.32 + rr.randf_range(-0.06, 0.06)
		var cx := gx + cw * 0.5
		var y0 := PLINTH + 0.83
		var sack := rr.randf() < 0.35
		var turn := Vector3(0, rr.randf_range(-0.12, 0.12), 0)
		if sack:
			blk.sbox(_at(X, cx, y0 + ch * 0.5, cz, turn), Vector3(cw * 0.9, ch, cd * 0.9), Color(0.62, 0.52, 0.38), "cloth", 1.0 / 4.0, -1.0, -1.0, rr.randf())
		else:
			# a crate: four board sides round the heap
			var t := 0.025
			for e in [[Vector3(0, 0, cd * 0.5 - t * 0.5), Vector3(cw, ch, t)], [Vector3(0, 0, -cd * 0.5 + t * 0.5), Vector3(cw, ch, t)],
					[Vector3(cw * 0.5 - t * 0.5, 0, 0), Vector3(t, ch, cd - 2 * t)], [Vector3(-cw * 0.5 + t * 0.5, 0, 0), Vector3(t, ch, cd - 2 * t)]]:
				sb.call(_at(X, cx, y0 + ch * 0.5, cz, turn) * Transform3D(Basis(), e[0]), e[1], "boards_b", Color(1.0, 0.95, 0.86))
		# the heap on top, a little proud of the rim
		var g: int = kinds[rr.randi() % kinds.size()]
		var gu := float(g % 4) * 0.25
		var gv := float(g / 4) * 0.5
		var top := _at(X, cx, y0 + ch + (0.02 if sack else -0.02), cz, turn)
		var hw := cw * 0.5 - (0.06 if sack else 0.025)
		var hd := cd * 0.5 - (0.06 if sack else 0.025)
		var span := Vector2(hw / 0.5 * 0.25, hd / 0.5 * 0.5) * 0.5   # 1 m of picture in each tile, a piece of it
		var o := Vector2(gu + 0.125 - span.x, gv + 0.25 - span.y)
		blk.squad("goods", top * Vector3(-hw, 0, -hd), top * Vector3(-hw, 0, hd), top * Vector3(hw, 0, hd), top * Vector3(hw, 0, -hd),
				top.basis.y.normalized(), Color.WHITE, [o, o + Vector2(0, span.y * 2.0), o + span * 2.0, o + Vector2(span.x * 2.0, 0)])
		gx += cw + rr.randf_range(0.04, 0.14)
	# the awning: striped canvas sloping out from over the opening, its valance at the front, a pole at each end
	var cl: Color = CLOTH[rr.randi() % CLOTH.size()]
	cl = cl.lightened(0.15)
	blk.sbox(_at(X, x, PLINTH + 2.6, front + 0.62, Vector3(0.38, 0, 0)), Vector3(wd + 0.4, 0.04, 1.35), cl, "cloth", 1.0 / 4.0, -1.0, -1.0, rr.randf())
	blk.sbox(_at(X, x, PLINTH + 2.32, front + 1.24), Vector3(wd + 0.4, 0.26, 0.03), cl, "cloth", 1.0 / 4.0, 0.0, 0.06, rr.randf())
	for sx in [-1.0, 1.0]:
		sb.call(_at(X, x + sx * (wd * 0.5 + 0.15), PLINTH + 1.22, front + 1.22), Vector3(0.06, 2.44, 0.06), "beam2")


## Washing hung across the ring streets, from an upper window to the house over the way.
func _laundry(blocks: Array) -> void:
	var by_row := {}
	for b in plots:
		if not by_row.has(b.row):
			by_row[b.row] = []
		by_row[b.row].append(b)
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k) + 3131
	for pair in [[1, 0, 58.0], [3, 2, 82.0]]:
		for b in by_row.get(pair[0], []):
			if rr.randf() > 0.13:
				continue
			var a: float = b.a
			var other := false
			for o in by_row.get(pair[1], []):
				if absf(wrapf(float(o.a) - a, -PI, PI)) * float(pair[2]) < float(o.fw) * 0.5 - 0.5:
					other = true
					break
			if not other:
				continue
			var u := Vector2(cos(a), sin(a))
			var rs: float = pair[2]
			var mid := u * rs
			var y := _ground(mid) + PLINTH + STOREY + 2.4
			var X := _xf(Vector3(c.x + mid.x, y, c.z + mid.y), atan2(u.x, u.y))   # its z along the line, across the street
			var blk: WCityBlock = blocks[int(floor(wrapf(a, 0.0, TAU) / (TAU / 8.0))) % 8]
			var span := (RING_HALF + 0.2) * 2.0 - 0.8
			blk.box(_at(X, 0, 0, 0), Vector3(0.03, 0.03, span), Color(0.3, 0.28, 0.25))
			var z := -span * 0.5 + 0.5
			while z < span * 0.5 - 0.5:
				var cw := rr.randf_range(0.45, 0.9)
				var chh := rr.randf_range(0.5, 0.95)
				blk.box(_at(X, 0, -chh * 0.5, z + cw * 0.5, Vector3(0, 0, rr.randf_range(-0.05, 0.05))), Vector3(0.03, chh, cw), CLOTH[rr.randi() % CLOTH.size()])
				z += cw + rr.randf_range(0.1, 0.5)


## The citadel: a stone wall about the old palisade, its north and south gates great gatehouses of two towers,
## side gates east and west, a tower at each corner, and the Hesk's red hung from it.
func _citadel(blk: WCityBlock) -> void:
	var stone := Color(0.5, 0.47, 0.43)
	var n := int(TAU * CITADEL / 3.0)
	var seg := TAU * CITADEL / n
	var gaps := [[PI * 0.5, GATE_HALF - 0.3], [-PI * 0.5, GATE_HALF - 0.3], [0.0, CROSS_HALF - 0.2], [PI, CROSS_HALF - 0.2]]
	for i in n:
		var a := (i + 0.5) * TAU / n
		var skip := false
		for g in gaps:
			if absf(wrapf(a - float(g[0]), -PI, PI)) * CITADEL < float(g[1]) + seg * 0.5:
				skip = true
		if skip:
			continue
		var p := Vector2(cos(a), sin(a)) * CITADEL
		var gy := minf(_ground(p), _ground(p * 1.03))
		var X := _xf(Vector3(c.x + p.x, gy, c.z + p.y), atan2(p.x, p.y))   # its z outward
		blk.box(_at(X, 0, CITADEL_H * 0.5 - 0.8, 0), Vector3(seg + 0.08, CITADEL_H + 1.6, 1.6), stone, true)
		blk.box(_at(X, -seg * 0.25, CITADEL_H + 0.4, 0.55), Vector3(seg * 0.4, 0.8, 0.5), stone.lightened(0.05))
		blk.box(_at(X, seg * 0.25, CITADEL_H + 0.4, 0.55), Vector3(seg * 0.4, 0.8, 0.5), stone.lightened(0.05))
		if i % 9 == 4:
			blk.box(_at(X, 0, CITADEL_H - 2.4, 0.84), Vector3(1.3, 4.4, 0.04), Color(0.56, 0.12, 0.1))
			blk.box(_at(X, 0, CITADEL_H - 2.4, 0.85), Vector3(0.3, 4.4, 0.04), Color(0.8, 0.62, 0.22))
	for g in gaps:
		var ga: float = g[0]
		var half: float = g[1]
		var gp := Vector2(cos(ga), sin(ga)) * CITADEL
		var X := _xf(Vector3(c.x + gp.x, _ground(gp), c.z + gp.y), atan2(gp.x, gp.y))
		var great := absf(absf(ga) - PI * 0.5) < 0.01
		var top := (CITADEL_H + 3.0) if great else CITADEL_H
		# The arch over the way: high enough for a cart and its load
		blk.box(_at(X, 0, top - 1.2, 0), Vector3(half * 2.0 + 0.4, 2.4, 2.0), stone.darkened(0.05), true)
		if great:
			for sx in [-1.0, 1.0]:
				var tx: float = sx * (half + 2.6)
				blk.box(_at(X, tx, (CITADEL_H + 7.0) * 0.5 - 0.8, 0.2), Vector3(4.6, CITADEL_H + 8.6, 4.6), stone.darkened(0.03), true)
				blk.gable(_at(X, tx, CITADEL_H + 6.2, 0.2), 5.2, 5.2, 4.2, ROOF[2], stone)
				blk.box(_at(X, tx, CITADEL_H + 3.6, 2.52), Vector3(0.6, 1.4, 0.06), GLASS, false, true)
				blk.box(_at(X, tx, CITADEL_H + 0.2, 2.53), Vector3(1.4, 5.0, 0.04), Color(0.56, 0.12, 0.1))
			for j in 5:
				blk.box(_at(X, -half + j * half * 0.5, top + 0.45, 0.6), Vector3(0.8, 0.9, 0.6), stone)
	# A round tower at each of the four corners between the gates
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		var p := Vector2(cos(a), sin(a)) * CITADEL
		var tp := Vector3(c.x + p.x, _ground(p), c.z + p.y)
		w.cyl(tp + Vector3(0, (CITADEL_H + 3.0) * 0.5 - 0.5, 0), 2.4, CITADEL_H + 4.0, w.mat(stone, 1.0, 0.3, 0.4), true, 2.3, 12).set_meta("joined", true)   # (built into the wall)
		w.cyl(tp + Vector3(0, CITADEL_H + 4.2, 0), 2.8, 2.6, w.mat(ROOF[2], 1.0, 0.2), false, 0.15, 12)


## Lamps on posts along the streets; one in two carries a light. Each gives a little light by day as well (a
## lamplighter is never quite on time), and they all burn from dusk.
func _lamps(blk: WCityBlock) -> void:
	lamps = lamp_spots()
	for i in lamps.size():
		var p: Vector2 = lamps[i]
		_lamp(blk, p, i % 2 == 0)


func _lamp(blk: WCityBlock, p: Vector2, light: bool) -> void:
	var g := _ground(p)
	var X := _xf(Vector3(c.x + p.x, g, c.z + p.y), 0.0)
	blk.box(_at(X, 0, 1.75, 0), Vector3(0.14, 3.5, 0.14), TIMBER, true)
	blk.box(_at(X, 0, 0.15, 0), Vector3(0.4, 0.3, 0.4), STONE[0])
	blk.box(_at(X, 0, 3.62, 0), Vector3(0.34, 0.42, 0.34), Color(0.18, 0.17, 0.16))
	blk.box(_at(X, 0, 3.6, 0), Vector3(0.26, 0.3, 0.36), GLASS, false, true)
	blk.box(_at(X, 0, 3.6, 0), Vector3(0.36, 0.3, 0.26), GLASS, false, true)
	if light:
		var l: OmniLight3D = w.omni(Vector3(c.x + p.x, g + 3.4, c.z + p.y), Color(1.0, 0.7, 0.42), 1.1, 11.0)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 70.0
		l.distance_fade_length = 20.0


## What stands in the squares besides their named buildings: the market's notice board and a cart, benches and
## a water trough, the barracks' training posts, lamps.
func _squares(blk: WCityBlock) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k) + 6161
	for sk in SQUARES:
		if not SQUARE_NAMES.has(sk):
			continue   # (the house's yard: WCityLife builds it)
		var sc: Vector2 = SQUARES[sk][0]
		var sr: float = SQUARES[sk][1]
		var lab: Label3D = w.label3d(SQUARE_NAMES[sk], Vector3(c.x + sc.x, _ground(sc) + 5.5, c.z + sc.y), 0.55, Color(0.9, 0.84, 0.7), 0.0, true)
		lab.visibility_range_end = 45.0
		# Two lamps at its edge, toward the citadel
		var inward := -sc.normalized()
		var side := Vector2(-inward.y, inward.x)
		for s in [-1.0, 1.0]:
			_lamp(blk, sc + inward * (sr - 3.5) + side * s * (sr * 0.5), true)
		if sk in ["market", "inn", "smiths"]:
			# A bench and a trough
			var bp := sc + side * (sr - 4.0)
			var X := _xf(Vector3(c.x + bp.x, _ground(bp), c.z + bp.y), atan2(inward.x, inward.y))
			blk.box(_at(X, 0, 0.45, 0), Vector3(2.0, 0.1, 0.45), TIMBER.lightened(0.2), true)
			for sx in [-0.8, 0.8]:
				blk.box(_at(X, sx, 0.22, 0), Vector3(0.12, 0.44, 0.4), TIMBER)
			var tp := sc - side * (sr - 4.0)
			var T := _xf(Vector3(c.x + tp.x, _ground(tp), c.z + tp.y), atan2(inward.x, inward.y))
			blk.box(_at(T, 0, 0.35, 0), Vector3(2.2, 0.7, 0.8), STONE[1], true)
			blk.box(_at(T, 0, 0.66, 0), Vector3(2.0, 0.04, 0.6), Color(0.26, 0.34, 0.38))
	# The market's notice board, where the city posts what it wants this week
	var nb := Vector2(70, -12)
	var N := _xf(Vector3(c.x + nb.x, _ground(nb), c.z + nb.y), 0.0)
	for sx in [-0.85, 0.85]:
		blk.box(_at(N, sx, 1.1, 0), Vector3(0.14, 2.2, 0.14), TIMBER, true)
	blk.box(_at(N, 0, 1.55, 0), Vector3(1.8, 1.0, 0.08), TIMBER.lightened(0.25))
	blk.box(_at(N, 0, 2.15, 0.05), Vector3(2.1, 0.1, 0.4), ROOF[0])
	for i in 6:
		blk.box(_at(N, -0.6 + (i % 3) * 0.6 + rr.randf_range(-0.08, 0.08), 1.32 + (i / 3) * 0.45, 0.05, Vector3(0, 0, rr.randf_range(-0.1, 0.1))), Vector3(0.36, 0.32, 0.02), Color(0.9, 0.86, 0.74))
	var ka := k
	w.interact_area(Vector3(c.x + nb.x, _ground(nb) + 1.2, c.z + nb.y + 0.8), 1.4, "Read the notices", func(): _notices(ka), 0.0, false)
	# A cart left by the market, its shafts down
	var cp := Vector2(80, -10)
	var C := _xf(Vector3(c.x + cp.x, _ground(cp), c.z + cp.y), 0.4)
	blk.box(_at(C, 0, 0.9, 0), Vector3(1.6, 0.12, 2.6), TIMBER.lightened(0.25), true)
	for sx in [-0.82, 0.82]:
		blk.box(_at(C, sx, 1.15, 0), Vector3(0.06, 0.4, 2.6), TIMBER.lightened(0.2))
		blk.box(_at(C, sx * 1.05, 0.55, -0.3, Vector3(PI * 0.5, 0, 0)), Vector3(0.12, 1.1, 1.1), TIMBER)
		blk.box(_at(C, sx * 0.4, 0.3, 1.9, Vector3(0.25, 0, 0)), Vector3(0.08, 0.08, 1.8), TIMBER)
	for i in 5:
		blk.box(_at(C, rr.randf_range(-0.5, 0.5), 1.2, rr.randf_range(-1.0, 1.0), Vector3(0, rr.randf(), 0)), Vector3(0.5, 0.4, 0.5), Color(0.6, 0.5, 0.32))
	# The barracks: straw men to drill on, and a rack of poles
	var bk: Vector2 = SQUARES["barracks"][0]
	for i in 4:
		var dp := bk + Vector2(-5.0 + i * 3.2, 4.0).rotated(-PI * 0.25)
		var D := _xf(Vector3(c.x + dp.x, _ground(dp), c.z + dp.y), PI * 0.75)
		blk.box(_at(D, 0, 0.9, 0), Vector3(0.12, 1.8, 0.12), TIMBER, true)
		blk.box(_at(D, 0, 1.35, 0), Vector3(0.55, 0.75, 0.3), Color(0.78, 0.68, 0.4))
		blk.box(_at(D, 0, 1.88, 0), Vector3(0.3, 0.3, 0.3), Color(0.74, 0.64, 0.38))
		blk.box(_at(D, 0, 1.45, 0), Vector3(1.2, 0.08, 0.08), TIMBER)


func _notices(key: String) -> void:
	var parts: Array = []
	for i in w.towns.needs(key).size():
		var nd: Array = w.towns.needs(key)[i]
		if not w.flags.has(w.towns.need_flag(key, i)):
			parts.append("%d %s" % [int(nd[1]), Items.iname(nd[0])])
	if parts.is_empty():
		w.hud.notify("The notices: \"Filled, with thanks.\" Someone has drawn a cat in the corner.")
	else:
		w.hud.notify("Posted at the market: wanted this week, %s. Paid over the odds, ask Odile." % ", ".join(parts))


## Saint Hesk's chapel: a stone nave with its bell tower behind, its door toward the citadel, benches within and
## candles at the altar. A candle lit there (a coin) takes the dread off you, once a day.
func _chapel(blk: WCityBlock) -> void:
	var p := CHAPEL_AT
	var face := -p.normalized()
	var X := _xf(Vector3(c.x + p.x, _ground(p) + 0.1, c.z + p.y), atan2(face.x, face.y))
	var stone := Color(0.6, 0.56, 0.5)
	var W := 8.0
	var L := 12.0
	var H := 7.0
	var t := 0.6
	# The floor, the walls (the front with a door in it), the roof
	blk.box(_at(X, 0, -0.4, 0), Vector3(W + 0.6, 1.0, L + 0.6), stone.darkened(0.15), true)
	for sx in [-1.0, 1.0]:
		blk.box(_at(X, sx * (W - t) * 0.5, H * 0.5, 0), Vector3(t, H, L), stone, true)
		for j in 3:
			blk.box(_at(X, sx * (W * 0.5 + 0.02), 4.0, -3.5 + j * 3.5), Vector3(0.06, 2.4, 0.8), GLASS, false, true)
	blk.box(_at(X, 0, H * 0.5, -(L - t) * 0.5), Vector3(W, H, t), stone, true)
	var dw := 2.2
	var side_w := (W - dw) * 0.5
	for sx in [-1.0, 1.0]:
		blk.box(_at(X, sx * (dw * 0.5 + side_w * 0.5), H * 0.5, (L - t) * 0.5), Vector3(side_w, H, t), stone, true)
	blk.box(_at(X, 0, 3.4 + (H - 3.4) * 0.5, (L - t) * 0.5), Vector3(dw, H - 3.4, t), stone, true)
	_chapel_doors(X * Transform3D(Basis(), Vector3(0, 0.1, (L - t) * 0.5)), dw)
	blk.box(_at(X, 0, 5.0, L * 0.5 + 0.02), Vector3(1.1, 1.1, 0.05), GLASS, false, true)
	blk.gable(_at(X, 0, H, 0, Vector3(0, PI * 0.5, 0)), L + 0.6, W + 0.8, 4.6, ROOF[2], stone)
	blk.box(_at(X, 0, H - 0.1, 0), Vector3(W - t * 2.0, 0.2, L - t * 2.0), TIMBER)   # the ceiling, seen from within
	# The bell tower behind
	blk.box(_at(X, 0, 9.0, -L * 0.5 - 2.0), Vector3(4.2, 18.0, 4.2), stone, true)
	for r in 4:
		var R := _xf(Vector3.ZERO, r * PI * 0.5)
		var o := X * _at(_xf(Vector3(0, 0, -L * 0.5 - 2.0), 0.0), 0, 0, 0) * R
		blk.box(o * Transform3D(Basis(), Vector3(0, 15.5, 2.12)), Vector3(1.4, 2.4, 0.05), Color(0.08, 0.07, 0.07))
	blk.gable(_at(X, 0, 18.0, -L * 0.5 - 2.0), 4.8, 4.8, 4.5, ROOF[2], stone)
	# Within: benches, the altar and its candles
	for j in 4:
		for sx in [-1.0, 1.0]:
			blk.box(_at(X, sx * 2.0, 0.45, 2.6 - j * 1.8), Vector3(2.0, 0.1, 0.45), TIMBER.lightened(0.15), true)
			blk.box(_at(X, sx * 2.0, 0.22, 2.6 - j * 1.8), Vector3(1.8, 0.44, 0.08), TIMBER)
	blk.box(_at(X, 0, 0.55, -L * 0.5 + 1.6), Vector3(2.4, 1.1, 1.0), stone.lightened(0.1), true)
	blk.box(_at(X, 0, 1.12, -L * 0.5 + 1.6), Vector3(2.5, 0.04, 1.1), Color(0.7, 0.62, 0.42))
	for i in 7:
		blk.box(_at(X, -0.9 + i * 0.3, 1.25, -L * 0.5 + 1.5 + (i % 2) * 0.2), Vector3(0.06, 0.2 + (i % 3) * 0.06, 0.06), Color(0.95, 0.92, 0.8))
		blk.box(_at(X, -0.9 + i * 0.3, 1.4 + (i % 3) * 0.06, -L * 0.5 + 1.5 + (i % 2) * 0.2), Vector3(0.05, 0.08, 0.05), GLASS, false, true)
	var alt: Vector3 = X * Vector3(0, 1.4, -L * 0.5 + 1.6)
	var l: OmniLight3D = w.omni(alt + Vector3(0, 0.6, 0), Color(1.0, 0.72, 0.4), 1.4, 9.0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 50.0
	l.distance_fade_length = 15.0
	var inl: OmniLight3D = w.omni(X * Vector3(0, 5.0, 1.0), Color(0.9, 0.82, 0.7), 0.6, 10.0)
	inl.distance_fade_enabled = true
	inl.distance_fade_begin = 50.0
	inl.distance_fade_length = 15.0
	w.interact_area(X * Vector3(0, 1.0, -L * 0.5 + 2.6), 1.6, "Light a candle (%d coin)" % CANDLE_COST, _candle, 0.0, false)


## The chapel's two doors of oak, iron-strapped, on their hinges in the middle of the wall (WTownDoors): each swings
## in toward the benches. They stand open through the fair day.
func _chapel_doors(F: Transform3D, dw: float) -> void:
	var half := dw * 0.5
	var leaves: Array = []
	for sx in [1.0, -1.0]:
		var lb := WCityBlock.new()
		lb.box(Transform3D(Basis(), Vector3(sx * half * 0.5, 1.64, 0)), Vector3(half - 0.02, 3.28, 0.12), TIMBER)
		for y in [0.5, 1.6, 2.7]:
			for sz in [1.0, -1.0]:
				lb.box(Transform3D(Basis(), Vector3(sx * half * 0.5, y, sz * 0.075)), Vector3(half - 0.1, 0.09, 0.03), Color(0.16, 0.16, 0.17))
		lb.box(Transform3D(Basis(), Vector3(sx * (half - 0.14), 1.2, 0.09)), Vector3(0.1, 0.16, 0.05), Color(0.16, 0.16, 0.17))
		var root := Node3D.new()
		lb.commit(root, _m, _gm)
		leaves.append(root)
	var d := WTownDoors.hang(self, F * Transform3D(Basis(), Vector3(-half, 0, 0)), half, 3.28, leaves[0],
		{"word": "chapel doors", "pair": [F * Transform3D(Basis(), Vector3(half, 0, 0)), leaves[1]], "open_a": PI * 0.5 - 0.3})
	d.day_open = true   # (open to all who come, through the fair day)


func _candle() -> void:
	if _candle_day == int(w.day):
		w.hud.notify("Your candle still burns among the others.")
		return
	if w.inv.count("coin") < CANDLE_COST:
		w.hud.notify("A candle is a coin. You have none.")
		return
	w.inv.take("coin", CANDLE_COST)
	_candle_day = int(w.day)
	w.dread.level = 0.0
	w.hud.notify("You light a candle for Saint Hesk. For a while the dark feels further off.")


# ------------------------------------------------------------------ its life

## The city's folk: the drawn roll of its terraces (WCityCrowd), about their trades' days on the ring streets, at
## the stalls, the well, the fire and the inn, full figures near a pilgrim and a cheaper crowd beyond. The
## stalls' keepers and their cries are WDayBook's.
var crowd: WCityCrowd
var sluice: WSluice   ## the water-race down to the river pool (0.52)


func _folk() -> void:
	crowd = WCityCrowd.new().setup(w, self)
	add_child(crowd)


## Hens loose about the market, scattering when someone walks through them.
func _hens() -> void:
	var mk: Vector2 = SQUARES["market"][0]
	for i in 6:
		var b: Node3D = w.flock.make_bird("rooster" if i == 0 else "hen", i)
		add_child(b)
		var home := Vector3(c.x + mk.x - 4.0, 0, c.z + mk.y + 10.0)
		home.y = w.terrain.height_at(home.x, home.z)
		b.global_position = home + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		_birds.append({"node": b, "home": home, "to": b.global_position, "wait": randf_range(0.5, 3.0), "s": "hen", "fly": 0.0})


func tick(delta: float) -> void:
	if w.player == null:
		return
	if sluice:
		sluice.tick(delta)
	if crowd:
		crowd.tick(delta)
	var tb := Time.get_ticks_usec() if WPerf.on else 0
	if _birds.is_empty() and w.flock:
		_hens()
	# The windows lit from dusk; by day only a dull glass
	var dark := bool(w.get("night")) or float(w.clock) < 6.5 or float(w.clock) > evening
	if _gm and dark != _lit:
		_lit = dark
		_gm.emission_energy_multiplier = 1.6 if dark else 0.05
		_gm.albedo_color = Color(1.0, 0.78, 0.45) if dark else Color(0.16, 0.14, 0.12)
	var pp: Vector3 = w.player.global_position
	if pp.distance_to(c) > 160.0:
		return
	for b in _birds:
		var n: Node3D = b.node
		if not is_instance_valid(n):
			continue
		var away: Vector3 = n.global_position - pp
		away.y = 0.0
		if away.length() < 2.2 and float(b.fly) <= 0.0:
			# A flutter and a squawk, and off a few paces
			b.fly = 0.6
			b.to = n.global_position + away.normalized() * 3.5
			b.to = b.home + (b.to - b.home).limit_length(6.0)
		if float(b.fly) > 0.0:
			b.fly = float(b.fly) - delta
			var to: Vector3 = b.to - n.global_position
			to.y = 0.0
			n.global_position += to.limit_length(delta * 5.0)
			n.global_position.y = w.terrain.height_at(n.global_position.x, n.global_position.z) + sin(maxf(b.fly, 0.0) / 0.6 * PI) * 0.5
			continue
		w.flock._walk(b, b.home, delta, true, 5.0)
	if WPerf.on:
		WPerf.add("city.birds", Time.get_ticks_usec() - tb)
