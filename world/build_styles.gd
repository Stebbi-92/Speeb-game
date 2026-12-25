class_name WBuildStyles
extends RefCounted
## Ways of building: the looks a fellowship's walls, floors and roofs can wear. A camp is built of rough
## timber; each town builds its own way, from its own kit (art bible, "Town kits"), and once the roads about a
## town are Safe its builders show the fellowship how. From then on, the build menu offers that town's walls,
## roofs and trim for every frame piece, and any piece already built can be given the look (aim at it, [E]).
##
## A look is only a look: strength comes from building up (WBuildTiers.MATERIALS), and a wall built up in a
## town's way wears its step as a plinth along its foot. The kit's pictures are the town's own files, but the
## materials here are the fellowship's, so a base far from the town keeps its pictures when the town's own
## houses let theirs go (WTownKit.stream).
##
## This file also draws the frame pieces that have no older camp model (the pitched roof, the gable end, the
## low wall, the railing and the post), in the camp's timber or in a town's way, from the same kit pieces.

## [name, town, the kit's wall picture, a line on the look]. The camp's look is the older timber and thatch.
const STYLES := {
	"camp": {"name": "Camp Timber", "town": "", "text": "Rough timber and thatch: how a camp is built."},
	"cinderwick": {"name": "Cinderwick Salt-block", "town": "cinderwick", "text": "Cut salt blocks with dressed quoins, black timber frames and a white-crusted roof."},
	"lanternwell": {"name": "Lantern Well Tarred Board", "town": "lanternwell", "text": "Black-tarred boards on a rubble footing, under steep oil-dark shingle."},
	"hesk": {"name": "Saint Hesk's Limewash", "town": "hesk", "wall": "lime", "text": "Limewashed walls in the city's way, under steep grey slate."},
	"kiln": {"name": "Quiet Kiln Brick", "town": "kiln", "text": "Kiln-fired red brick in uneven courses, under clay pantiles."},
	"mourners": {"name": "Mourner's Rest Limewash", "town": "mourners", "text": "Pale limewashed stone, low, under thatch weighted with stones."},
	"gallowmere": {"name": "Gallowmere Basalt", "town": "gallowmere", "text": "Dark basalt rubble and tar-sealed timber, under dark slate."},
	"saltreach": {"name": "Saltreach Plank", "town": "saltreach", "text": "Salt-crusted plank walls, with canvas stretched over the roof."},
	"emberhollow": {"name": "Ember Hollow Coal-stone", "town": "emberhollow", "text": "Coal-black stone and iron sheet, under rusted corrugated iron."},
	"lastlight": {"name": "Last Light Stone", "town": "lastlight", "text": "Pale stone rounded by the wind, roofed in lead sheet."},
	"hearthholm": {"name": "Hearthholm Turf", "town": "hearthholm", "text": "Turf on a stone footing with timber gables, and grass growing on the roof."},
	"rimefold": {"name": "Rimefold Lava-stone", "town": "rimefold", "text": "Black lava stone and turf, trimmed in woad blue."},
	"lenscamp": {"name": "Lens Camp Canvas", "town": "lenscamp", "text": "Canvas over salvaged frames, as under the dead glass towers."},
	"shadewell": {"name": "Shadewell Mud Brick", "town": "shadewell", "text": "Mud brick and dark stone, under flat roofs and awnings."},
	"hanging": {"name": "Hanging Town Render", "town": "hanging", "wall": "front", "text": "Rendered fronts in turquoise and white, as on the canyon wall."},
	"stillwater": {"name": "Stillwater Planking", "town": "stillwater", "text": "Planked like a riverboat's hull, the prows painted."},
	"hornring": {"name": "Hornring Felt", "town": "hornring", "text": "Felt over a lattice, red and saffron, worn by the wind."},
}
const ORDER := ["camp", "cinderwick", "lanternwell", "hesk", "kiln", "mourners", "gallowmere", "saltreach", "emberhollow", "lastlight",
	"hearthholm", "rimefold", "lenscamp", "shadewell", "hanging", "stillwater", "hornring"]
## The pieces that take a look. The new frame pieces are always drawn here; the rest only in a town's way.
const KINDS := ["floor", "wall", "window", "doorway", "door", "roof", "slope", "gable", "half_wall", "railing", "pillar"]
const DRAWN := ["slope", "gable", "half_wall", "railing", "pillar"]
## A town's way is learned when its roads are this safe ("Safe", WTownRoads.SAFETY_WORDS), and kept after.
const LEARN_AT := 60

const H := 3.0           ## a wall's top over its base, where the roof sits
const T := 0.3           ## a wall's thickness
const LOW := 1.2         ## a low wall's top
const RISE := 1.5        ## a pitched roof's rise over its run of three paces (about 27 degrees)
const EAVE := 0.4        ## how far a pitched roof reaches past the wall it rests on
const SLAB := 0.2        ## a roof's thickness
const WIN := [-0.5, 1.0, 1.0, 1.0]      ## a window's opening: [x, y, width, height]
const DOOR := [-0.6, -0.1, 1.2, 2.35]   ## a doorway's, to the door's 1.18 by 2.23 and a hand above the floor


## Whether this world has learned a way of building.
static func learned(w, s: String) -> bool:
	if s == "camp":
		return true
	if not STYLES.has(s):
		return false
	var town: String = STYLES[s].town
	if w.flags.has("ways_" + town):
		return true
	if w.get("town_roads") != null and w.town_roads.safety_of(town) >= LEARN_AT:
		w.flags["ways_" + town] = true   # (kept from now on, though the roads grow worse: a save from before the flag)
		return true
	return false


## The ways this world has learned, in the build menu's order.
static func known(w) -> Array:
	return ORDER.filter(func(s): return learned(w, s))


## What still bars a way, in a few words, or "".
static func why(w, s: String) -> String:
	if learned(w, s):
		return ""
	return "Make the roads about %s safe" % town_name(STYLES[s].town)


## A town's name for the middle of a sentence ("the Lantern Well").
static func town_name(town: String) -> String:
	var n: String = WPlaces.SETTLEMENTS[town].name
	return "the " + n.substr(4) if n.begins_with("The ") else n


static func name_of(s: String) -> String:
	return str(STYLES.get(s, STYLES.camp).name)


## Whether a piece of this kind may wear this look (the camp's look fits every piece).
static func takes(k: String) -> bool:
	return k in KINDS


## Whether this piece is drawn here, not by the builder's older code.
static func drawn_here(k: String, s: String) -> bool:
	return k in DRAWN or (s != "camp" and STYLES.has(s) and k in KINDS)


## What giving a built piece another look costs: a quarter of what it cost to build, at least one of something.
static func restyle_cost(k: String) -> Dictionary:
	var out := {}
	var c: Dictionary = Items.PIECES[k].cost
	for it in c:
		out[it] = maxi(1, ceili(float(c[it]) / 4.0))
	return out


## Called as a town's roads change (on every peer, as WTownRoads._w_safety is): the first time they are Safe the
## fellowship learns the town's way of building, and keeps it however the roads go after.
static func roads_changed(w, town: String, safety: int) -> void:
	if safety < LEARN_AT or w.flags.has("ways_" + town):
		return
	for s in ORDER:
		if STYLES[s].town == town:
			w.flags["ways_" + town] = true
			if not Net.dedicated and w.hud:
				w.hud.notify("The builders of %s show you their way. %s is in your build menu now ([%s] while building to change the look)." % [
					town_name(town), STYLES[s].name, Game.key_text("swap_gun")])
			return


# ------------------------------------------------------------------ the materials

static var _mats := {}

## The surfaces of a look: wall, roof (laid by its own uv), roof_tri (laid by the world, so roofs that overlap
## at their eaves match where they meet), trim and the step it is built up to.
static func mats(w, s: String) -> Dictionary:
	if _mats.has(s):
		return _mats[s]
	var m: Dictionary = w._m
	var out := {}
	if s == "camp" or not STYLES.has(s):
		out = {"wall": m.wood, "roof": m.thatch, "roof_tri": m.thatch, "trim": m.darkwood}
	else:
		var town: String = STYLES[s].town
		out.wall = _kit_mat(town, str(STYLES[s].get("wall", "wall")), false)
		out.roof = _kit_mat(town, "roof", false)
		out.roof_tri = _kit_mat(town, "roof", true)
		out.trim = _kit_mat(town, "trim", false)
	_mats[s] = out
	return out


static func _kit_mat(town: String, part: String, world_laid: bool) -> ORMMaterial3D:
	var mt := ORMMaterial3D.new()
	mt.albedo_texture = load(WTownKit.TEX % [town, part, "albedo"])
	mt.normal_enabled = true
	mt.normal_texture = load(WTownKit.TEX % [town, part, "normal"])
	mt.orm_texture = load(WTownKit.TEX % [town, part, "orm"])
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if world_laid:
		mt.uv1_triplanar = true
		mt.uv1_world_triplanar = true
		mt.uv1_scale = Vector3.ONE * 0.25   # the roof's picture is four metres across
	return mt


# ------------------------------------------------------------------ the pieces

static var _meshes := {}

## The mesh of a piece in a look, made once for each look, kind, step and footing, and shared by every piece
## like it. step_m is the material of the step it is built up to (a plinth along a wall's foot), or null.
static func mesh(w, s: String, k: String, tier: int, footing: bool, step_m: Material) -> ArrayMesh:
	var key := "%s|%s|%d|%s" % [s, k, tier, footing]
	if _meshes.has(key):
		return _meshes[key]
	var vh: float = float(WTownKit.STYLE[STYLES[s].town].vh) if s != "camp" and STYLES.has(s) else 5.0
	var me := WTownKit.Mesher.new(["wall", "roof", "roof_tri", "trim", "step"], vh)
	var foot := -1.05 if footing else 0.0
	match k:
		"wall":
			_wall(me, H, foot, [])
		"window":
			_wall(me, H, foot, [WIN])
			_frame(me, WIN, true)
		"doorway":
			_wall(me, H, foot, [DOOR])
			_frame(me, DOOR, false)
		"half_wall":
			_wall(me, LOW, foot, [])
		"railing":
			for x in [-1.43, 0.0, 1.43]:
				me.cbox(Transform3D(Basis(), Vector3(x, (1.1 + foot) * 0.5, 0)), Vector3(0.14, 1.1 - foot, 0.14), 0.02, "beam")
			for y in [1.04, 0.55]:
				me.cbox(Transform3D(Basis(), Vector3(0, y, 0)), Vector3(GRID_W, 0.09, 0.12), 0.02, "beam2")
		"gable":
			_gable(me)
		"pillar":
			me.cbox(Transform3D(Basis(), Vector3(0, (H + foot) * 0.5, 0)), Vector3(0.36, H - foot, 0.36), 0.04, "beam3")
			me.cbox(Transform3D(Basis(), Vector3(0, H - 0.07, 0)), Vector3(0.52, 0.14, 0.52), 0.03, "beam")
			me.cbox(Transform3D(Basis(), Vector3(0, 0.1, 0)), Vector3(0.5, 0.2, 0.5), 0.03, "beam4")
		"slope":
			_slope(me)
		"floor":
			_floor(me)
		"roof":
			_flat_roof(me)
		"door":
			_door(me)
	if tier > 0 and step_m != null:
		if k in ["wall", "window", "doorway", "half_wall"]:
			# The step it is built up to, as a plinth along its foot (the doorway's gap left open)
			if k == "doorway":
				for sx in [-1.0, 1.0]:
					me.cbox(Transform3D(Basis(), Vector3(sx * 1.05, 0.2, 0)), Vector3(0.9, 0.44, T + 0.08), 0.03, "beam4", 0.0, "step")
			else:
				me.cbox(Transform3D(Basis(), Vector3(0, 0.2, 0)), Vector3(GRID_W, 0.44, T + 0.08), 0.03, "beam4", 0.0, "step")
		elif k == "floor":
			for e in [[Vector3(0, -0.12, 1.47), Vector3(GRID_W, 0.3, 0.06)], [Vector3(0, -0.12, -1.47), Vector3(GRID_W, 0.3, 0.06)],
					[Vector3(1.47, -0.12, 0), Vector3(0.06, 0.3, GRID_W - 0.12)], [Vector3(-1.47, -0.12, 0), Vector3(0.06, 0.3, GRID_W - 0.12)]]:
				me.cbox(Transform3D(Basis(), e[0]), e[1], 0.01, "beam4", 0.0, "step")
	var ms: Dictionary = mats(w, s).duplicate()
	ms.step = step_m if step_m != null else ms.trim
	var am := me.commit(ms)
	_meshes[key] = am
	return am


const GRID_W := 3.0

## A wall's face, both sides, its top and the reveals round its openings ([x, y, w, h]). Its picture's foot
## sits at the wall's foot (v runs up from the ground), its u along it.
static func _wall(me: WTownKit.Mesher, top: float, foot: float, opens: Array) -> void:
	var y0 := maxf(foot, -0.3)   # under that, the footing
	var xs := [-1.5, 1.5]
	var ys := [y0, top]
	for o in opens:
		xs.append_array([o[0], o[0] + o[2]])
		ys.append_array([maxf(o[1], y0), o[1] + o[3]])
	xs.sort()
	ys.sort()
	var uv := func(x: float, y: float) -> Vector2: return Vector2((x + 1.5) / 4.0, 1.0 - (y + 0.3) / me.vh)
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		if x1 - x0 < 0.001:
			continue
		for j in ys.size() - 1:
			var ya: float = ys[j]
			var yb: float = ys[j + 1]
			if yb - ya < 0.001:
				continue
			var hole := false
			for o in opens:
				if x0 >= o[0] - 0.001 and x1 <= o[0] + o[2] + 0.001 and ya >= maxf(o[1], y0) - 0.001 and yb <= o[1] + o[3] + 0.001:
					hole = true
			if hole:
				continue
			for side in [1.0, -1.0]:
				var z: float = side * T * 0.5
				me.quad("wall", [Vector3(x0, ya, z), Vector3(x1, ya, z), Vector3(x1, yb, z), Vector3(x0, yb, z)],
					[uv.call(x0, ya), uv.call(x1, ya), uv.call(x1, yb), uv.call(x0, yb)], Vector3(0, 0, side))
	# its top
	var hz := T * 0.5
	me.quad("wall", [Vector3(-1.5, top, -hz), Vector3(1.5, top, -hz), Vector3(1.5, top, hz), Vector3(-1.5, top, hz)],
		[Vector2(0, 0), Vector2(0.75, 0), Vector2(0.75, T / me.vh), Vector2(0, T / me.vh)], Vector3.UP)
	# the reveals: the wall cut back round each opening
	for o in opens:
		var ox0: float = o[0]
		var ox1: float = o[0] + o[2]
		var oy0: float = maxf(o[1], y0)
		var oy1: float = o[1] + o[3]
		var faces := [[Vector3(ox0, oy0, 0), Vector3(ox0, oy1, 0), Vector3.RIGHT], [Vector3(ox1, oy0, 0), Vector3(ox1, oy1, 0), Vector3.LEFT],
			[Vector3(ox0, oy1, 0), Vector3(ox1, oy1, 0), Vector3.DOWN]]
		if oy0 > y0 + 0.01:
			faces.append([Vector3(ox0, oy0, 0), Vector3(ox1, oy0, 0), Vector3.UP])
		for f in faces:
			var a: Vector3 = f[0]
			var b: Vector3 = f[1]
			var l := a.distance_to(b)
			me.quad("wall", [a + Vector3(0, 0, hz), b + Vector3(0, 0, hz), b - Vector3(0, 0, hz), a - Vector3(0, 0, hz)],
				[Vector2(0, 0), Vector2(l / 4.0, 0), Vector2(l / 4.0, T / me.vh), Vector2(0, T / me.vh)], f[2])
	# the corner posts that close its ends (and meet a wall turning the corner), the beam along its top, the footing
	var bot := foot if foot < 0.0 else 0.0
	for sx in [-1.0, 1.0]:
		me.cbox(Transform3D(Basis(), Vector3(sx * 1.5, (top + bot) * 0.5, 0)), Vector3(0.3, top - bot, T + 0.08), 0.03, "beam")
	me.cbox(Transform3D(Basis(), Vector3(0, top - 0.08, 0)), Vector3(GRID_W - 0.3, 0.16, T + 0.05), 0.03, "beam2")
	if foot < -0.3:
		me.cbox(Transform3D(Basis(), Vector3(0, (foot - 0.28) * 0.5, 0)), Vector3(GRID_W - 0.3, -0.28 - foot, T + 0.06), 0.03, "beam4")


## The frame round a window or a door: its jambs, its head, and a window's sill.
static func _frame(me: WTownKit.Mesher, o: Array, sill: bool) -> void:
	var x0: float = o[0]
	var x1: float = o[0] + o[2]
	var y0: float = maxf(o[1], 0.0)
	var y1: float = o[1] + o[3]
	var d := T + 0.1
	for x in [x0 - 0.05, x1 + 0.05]:
		me.cbox(Transform3D(Basis(), Vector3(x, (y0 + y1) * 0.5, 0)), Vector3(0.1, y1 - y0, d), 0.02, "beam")
	me.cbox(Transform3D(Basis(), Vector3((x0 + x1) * 0.5, y1 + 0.07, 0)), Vector3(x1 - x0 + 0.3, 0.14, d + 0.02), 0.02, "beam2")
	if sill:
		me.cbox(Transform3D(Basis(), Vector3((x0 + x1) * 0.5, y0 - 0.05, 0.03)), Vector3(x1 - x0 + 0.34, 0.1, d + 0.1), 0.02, "beam2")


## A gable end: the wall under a pitched roof's side, a right triangle three paces long rising RISE to its high
## end (+x), with a verge board along its slope.
static func _gable(me: WTownKit.Mesher) -> void:
	var hz := T * 0.5
	var a := Vector3(-1.5, 0, 0)
	var b := Vector3(1.5, 0, 0)
	var c := Vector3(1.5, RISE, 0)
	var uv := func(p: Vector3) -> Vector2: return Vector2((p.x + 1.5) / 4.0, 1.0 - (p.y + H + 0.3) / me.vh)   # its picture goes on up from the wall's
	for side in [1.0, -1.0]:
		var z := Vector3(0, 0, side * hz)
		me.tri("wall", a + z, b + z, c + z, uv.call(a), uv.call(b), uv.call(c), Vector3(0, 0, side))
	var up := Vector3(-RISE, GRID_W, 0).normalized()
	me.quad("wall", [a + Vector3(0, 0, hz), c + Vector3(0, 0, hz), c - Vector3(0, 0, hz), a - Vector3(0, 0, hz)],
		[Vector2(0, 0), Vector2(0.84, 0), Vector2(0.84, T / me.vh), Vector2(0, T / me.vh)], up)
	var ang := atan2(RISE, GRID_W)
	var mid := (a + c) * 0.5 + up * 0.07
	me.cbox(Transform3D(Basis(Vector3.BACK, ang), mid), Vector3(a.distance_to(c) + 0.1, 0.14, T + 0.12), 0.02, "beam2")
	me.cbox(Transform3D(Basis(), Vector3(1.5, RISE * 0.5, 0)), Vector3(0.3, RISE, T + 0.08), 0.03, "beam")
	me.cbox(Transform3D(Basis(), Vector3(0, 0.06, 0)), Vector3(GRID_W - 0.3, 0.12, T + 0.05), 0.02, "beam2")


## A pitched roof over one square: its foot rests on the wall at -z (reaching EAVE past it), its top meets the
## ridge over the wall at +z, RISE higher. Two set back to back over neighbouring squares make a gabled roof.
static func _slope(me: WTownKit.Mesher) -> void:
	var run := GRID_W
	var ang := atan2(RISE, run)
	var dirv := Vector3(0, sin(ang), cos(ang))   # up the slope
	var nrm := Vector3(0, cos(ang), -sin(ang))   # off its top
	var lo := Vector3(0, 0, -1.5) - dirv * (EAVE / cos(ang))
	var hi := Vector3(0, RISE, 1.5)
	var len := lo.distance_to(hi)
	var top := nrm * SLAB
	var hx := 1.5
	var p := func(x: float, base: Vector3, up: bool) -> Vector3: return Vector3(x, 0, 0) + base + (top if up else Vector3.ZERO)
	# the top and the underside, in the roof's own picture (v down the slope)
	me.quad("roof", [p.call(-hx, lo, true), p.call(hx, lo, true), p.call(hx, hi, true), p.call(-hx, hi, true)],
		[Vector2(0, len / 4.0), Vector2(0.75, len / 4.0), Vector2(0.75, 0), Vector2(0, 0)], nrm)
	me.quad("roof", [p.call(-hx, lo, false), p.call(hx, lo, false), p.call(hx, hi, false), p.call(-hx, hi, false)],
		[Vector2(0, len / 4.0), Vector2(0.75, len / 4.0), Vector2(0.75, 0), Vector2(0, 0)], -nrm)
	# the sides, thin, in trim
	for sx in [-1.0, 1.0]:
		me.quad("trim", [p.call(sx * hx, lo, false), p.call(sx * hx, hi, false), p.call(sx * hx, hi, true), p.call(sx * hx, lo, true)],
			[Vector2(0, 0.874), Vector2(len / 8.0, 0.874), Vector2(len / 8.0, 0.9), Vector2(0, 0.9)], Vector3(sx, 0, 0))
	# the fascia board at the eave, and the ridge cap at the top (set back, so two back to back meet and do not cross)
	var fas := lo + top * 0.5 - dirv * 0.03
	me.cbox(Transform3D(Basis(Vector3.RIGHT, -ang), fas), Vector3(GRID_W, SLAB + 0.06, 0.06), 0.01, "eave")
	me.cbox(Transform3D(Basis(Vector3.RIGHT, -ang), hi + top - dirv * 0.11 + nrm * 0.04), Vector3(GRID_W, 0.1, 0.22), 0.02, "beam2")


## A styled floor: boards of the kit's trim across its top, its sides in the wall's picture (set in a hair, so
## a step's band can go round them), on the old floor's box (its top FLOOR_WALK over the piece's base).
static func _floor(me: WTownKit.Mesher) -> void:
	var y1 := 0.15
	var y0 := -1.05
	var r: Array = WTownKit.TRIM.boards_a
	var v0: float = float(r[0]) / WTownKit.TRIM_PX
	var v1: float = (float(r[0]) + float(r[1]) - 1.0) / WTownKit.TRIM_PX
	var k := WTownKit.PX / WTownKit.TRIM_PX
	for row in 3:
		var z0 := -1.5 + row
		var uo := row * 0.37
		me.quad("trim", [Vector3(-1.5, y1, z0), Vector3(1.5, y1, z0), Vector3(1.5, y1, z0 + 1.0), Vector3(-1.5, y1, z0 + 1.0)],
			[Vector2(uo, v0), Vector2(uo + 3.0 * k, v0), Vector2(uo + 3.0 * k, v1), Vector2(uo, v1)], Vector3.UP)
	var e := 1.49
	for f in [[Vector3(-e, 0, e), Vector3(e, 0, e), Vector3.BACK], [Vector3(e, 0, -e), Vector3(-e, 0, -e), Vector3.FORWARD],
			[Vector3(e, 0, e), Vector3(e, 0, -e), Vector3.RIGHT], [Vector3(-e, 0, -e), Vector3(-e, 0, e), Vector3.LEFT]]:
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		var uvs := [Vector2(0, 1.0), Vector2(0.75, 1.0), Vector2(0.75, 1.0 - (y1 - y0) / me.vh), Vector2(0, 1.0 - (y1 - y0) / me.vh)]
		me.quad("wall", [a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0)], uvs, f[2])
	me.quad("trim", [Vector3(-e, y0, -e), Vector3(e, y0, -e), Vector3(e, y0, e), Vector3(-e, y0, e)],
		[Vector2(0, v0), Vector2(3.0 * k, v0), Vector2(3.0 * k, v1), Vector2(0, v1)], Vector3.DOWN)


## A flat roof in a town's way: a slab a little wider than its square, laid by the world (roof_tri) so where
## two overlap at the eaves the pictures agree.
static func _flat_roof(me: WTownKit.Mesher) -> void:
	var h := 1.6
	var y0 := 0.0
	var y1 := 0.25
	var flat := [Vector2(0, 0), Vector2(0.8, 0), Vector2(0.8, 0.8), Vector2(0, 0.8)]
	me.quad("roof_tri", [Vector3(-h, y1, -h), Vector3(h, y1, -h), Vector3(h, y1, h), Vector3(-h, y1, h)], flat, Vector3.UP)
	me.quad("roof_tri", [Vector3(-h, y0, -h), Vector3(h, y0, -h), Vector3(h, y0, h), Vector3(-h, y0, h)], flat, Vector3.DOWN)
	for f in [[Vector3(-h, 0, h), Vector3(h, 0, h), Vector3.BACK], [Vector3(h, 0, -h), Vector3(-h, 0, -h), Vector3.FORWARD],
			[Vector3(h, 0, h), Vector3(h, 0, -h), Vector3.RIGHT], [Vector3(-h, 0, -h), Vector3(-h, 0, h), Vector3.LEFT]]:
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		me.quad("roof_tri", [a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0)], [Vector2(0, 0), Vector2(0.8, 0), Vector2(0.8, 0.06), Vector2(0, 0.06)], f[2])


## A door in a town's way, hung at its hinge (the builder's door turns about x = 0): the trim sheet's door strip on
## both faces, its edges in beam.
static func _door(me: WTownKit.Mesher) -> void:
	var w := 1.18
	var h := 2.23
	me.cbox(Transform3D(Basis(), Vector3(w * 0.5, h * 0.5, 0)), Vector3(w, h, 0.1), 0.015, "beam")
	var r: Array = WTownKit.TRIM.door
	var k := WTownKit.PX / WTownKit.TRIM_PX
	var vt: float = float(r[0]) / WTownKit.TRIM_PX
	var vb: float = (float(r[0]) + float(r[1]) - 1.0) / WTownKit.TRIM_PX
	for side in [1.0, -1.0]:
		var z: float = side * 0.062
		me.quad("trim", [Vector3(0.01, 0.01, z), Vector3(w - 0.01, 0.01, z), Vector3(w - 0.01, h - 0.01, z), Vector3(0.01, h - 0.01, z)],
			[Vector2(0, vb), Vector2(w * k, vb), Vector2(w * k, vt), Vector2(0, vt)], Vector3(0, 0, side))


## The boxes a piece in a look is felt by: [size, centre, turn about x]. As the older pieces' where they share a
## kind, so a styled wall stops what a timber one does.
static func boxes(k: String, footing: bool) -> Array:
	var foot := -1.05 if footing else 0.0
	match k:
		"wall":
			return [[Vector3(3, 4, T), Vector3(0, 1, 0), 0.0]]
		"window":
			return [[Vector3(3, 2, T), Vector3(0, 0, 0), 0.0], [Vector3(3, 1, T), Vector3(0, 2.5, 0), 0.0],
				[Vector3(1, 1, T), Vector3(-1, 1.5, 0), 0.0], [Vector3(1, 1, T), Vector3(1, 1.5, 0), 0.0]]
		"doorway":
			return [[Vector3(0.9, 4, T), Vector3(-1.05, 1, 0), 0.0], [Vector3(0.9, 4, T), Vector3(1.05, 1, 0), 0.0], [Vector3(1.2, 0.75, T), Vector3(0, 2.625, 0), 0.0]]
		"half_wall":
			return [[Vector3(3, LOW - foot, T), Vector3(0, (LOW + foot) * 0.5, 0), 0.0]]
		"railing":
			return [[Vector3(3, 1.1, 0.16), Vector3(0, 0.55, 0), 0.0]]
		"pillar":
			return [[Vector3(0.4, H - foot, 0.4), Vector3(0, (H + foot) * 0.5, 0), 0.0]]
		"gable":
			# two steps under the slope: enough to keep the rain and the night out, and a pilgrim on the roof
			return [[Vector3(1.5, RISE * 0.25, T), Vector3(-0.75, RISE * 0.125, 0), 0.0], [Vector3(1.5, RISE * 0.75, T), Vector3(0.75, RISE * 0.375, 0), 0.0]]
		"slope":
			var ang := atan2(RISE, GRID_W)
			var lo := Vector3(0, -EAVE * tan(ang), -1.5 - EAVE)
			var hi := Vector3(0, RISE, 1.5)
			return [[Vector3(GRID_W, SLAB, lo.distance_to(hi)), (lo + hi) * 0.5 + Vector3(0, cos(ang), -sin(ang)) * SLAB * 0.5, -ang]]
		"floor":
			return [[Vector3(GRID_W, 1.2, GRID_W), Vector3(0, -0.45, 0), 0.0]]
		"roof":
			return [[Vector3(GRID_W + 0.2, 0.25, GRID_W + 0.2), Vector3(0, 0.12, 0), 0.0]]
	return []
