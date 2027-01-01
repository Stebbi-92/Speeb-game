class_name WSluice
extends Node3D
## The Sluice (approved 30 December 2026; Saint Hesk's day book, "The Sluice"): the stone water-race the Order cut
## to carry the citadel cistern's overflow down through the lower town. The Guild found it could charge for sliding
## it. For 2 salt (nothing on the Hesk, when nothing at the Crossing is tolled) a pilgrim climbs the cistern stair
## and rides the race down on a waxed plank, in three long bends between the terraces, under both ring streets, and
## out into the river pool, where Old Mag's washers work on the steps. The race runs on out under the wall as the
## Crossing's river, and the north road crosses it at Corrigan's toll bridge.
##
## The ride is timed. Lean into the bends (left and right) to keep off the rails: a rail costs speed. The Guild's
## clerk at the top chalks the best time on a slate; beat it and he pays out the day's pot, a salt from every ride.
## The cold water washes the day off you: you come out Refreshed (dread gone, breath full, and the heat and the
## burning put out). Shut from dusk to dawn, on the Seventh, in an ash storm and in salt frost (the race ices).
##
## Laid out from the city's middle alone (WCity), so every machine builds the same race and no save holds any of it;
## only the best time and the day's pot are kept, in the world's flags, and told to all.

const PRICE := 2
const AXIS := 5.061454830783556      ## the race runs out from the citadel at 290 degrees
const R0 := 50.0                     ## from the cistern tower's lip...
const R1 := 89.5                     ## ...to the pool's edge
const TOWER_R := 47.0                ## the cistern tower's middle, off the city's middle
const TOWER_W := 2.8                 ## its reach
const TOP := 12.0                    ## the race's lip above the tower's foot
const WAVE := 3.2                    ## how far the bends swing to either side
const BENDS := 1.5                   ## three bends: a wave and a half
const HALF := 0.55                   ## the channel's half width, inside its rails
const SEAT := 0.32                   ## the plank rides this far over the water
const POOL_R := 91.5                 ## the pool's middle
const POOL := Vector2(3.0, 4.5)      ## its half sizes: out along the axis, and across
const RIVER_R := 122.0               ## outside the wall the river bends round the city at this reach...
const RIVER_FROM := 5.061454830783556
const RIVER_TO := 3.9269908169872414  ## ...from the race's way out (290) round past the north road to 225 degrees
const RIVER_OUT := 210.0             ## and then runs straight out until the ground takes it
const BRIDGE_A := 4.71238898038469   ## the north road (270 degrees) crosses it at the toll bridge
const CUT := 7.0                     ## no house stands within this of the race
const CUT_RIVER := 2.4               ## or of the channel out to the wall
const GRAV := 9.0
const DRAG := 0.018                  ## the water's drag on the plank, per speed squared
const PUSH := 0.16                   ## how hard a bend throws the plank to its outside
const STEER := 2.2                   ## paces a second the plank is leaned across
const RAIL_LOSS := 0.75               ## a rail takes this share of the speed with it
const WYNN_SPARE := 0.6              ## Wynn's record, before anyone beats it: the best ride and this long again
const DEFAULT_NAME := "Wynn"

var w
var city                 ## WCity
var c := Vector3.ZERO    ## the city's middle
var path: Array = []     ## the race in the world, lip to pool: Vector3 at the water
var cum: Array = []      ## the distance along it to each point
var length := 0.0
var bridge := Vector3.INF   ## the toll bridge's middle (for Corrigan and the checks)
var pool := Vector3.INF     ## the pool's middle
var top := Vector3.INF      ## the cistern stair's foot, where one pays
# The ride, on this machine
var riding := false
var s := 0.0             ## how far down
var v := 0.0             ## how fast
var x := 0.0             ## how far across the channel, -HALF to HALF
var t := 0.0             ## seconds since the lip
var rails := 0           ## rails struck this ride
var last_time := -1.0    ## (for the checks) the last ride's time
var _rail_cd := 0.0


func setup(world, the_city) -> WSluice:
	w = world
	city = the_city
	c = the_city.c
	name = "Sluice"
	return self


# ------------------------------------------------------------------ the plan (off the city's middle)

static func axis_u() -> Vector2:
	return Vector2(cos(AXIS), sin(AXIS))


static func axis_v() -> Vector2:
	return Vector2(-sin(AXIS), cos(AXIS))


## The race, off the city's middle: [Vector2 where, height above the tower's foot], lip to pool.
static func plan() -> Array:
	var out: Array = []
	var n := 64
	for i in n + 1:
		var k := float(i) / n
		var r := lerpf(R0, R1, k)
		# The bends die away at both ends, so the plank leaves the lip and meets the pool straight
		var lat := WAVE * sin(k * BENDS * TAU) * smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.9, 1.0, k))
		# Down steadily under both ring streets (over the second by a head and more), then quickly into the pool
		var h := lerpf(TOP, 2.9, clampf((r - R0) / (83.5 - R0), 0.0, 1.0))
		if r > 83.5:
			h = lerpf(2.9, 0.7, smoothstep(83.5, R1, r))
		out.append([axis_u() * r + axis_v() * lat, h])
	return out


## How far a point (off the middle) lies from the race and the channel out to the wall, and how far it must be.
## Whether a house there would stand in the way.
static func in_cut(b: Dictionary) -> bool:
	if (b.c as Vector2).distance_to(axis_u() * 80.0) > 60.0:
		return false
	for q in plan():
		if WCity.dist_to(b, q[0]) < CUT:
			return true
	if WCity.dist_to(b, axis_u() * TOWER_R) < TOWER_W + 2.0:
		return true
	if WCity.dist_to(b, axis_u() * POOL_R) < POOL.length() + 1.5:
		return true
	var r := POOL_R
	while r < 112.0:
		if WCity.dist_to(b, axis_u() * r) < CUT_RIVER:
			return true
		r += 1.0
	return false


## Whether a point (off the middle) is in the race's way (a street lamp is not stood there).
static func blocks(p: Vector2) -> bool:
	if p.distance_to(axis_u() * 80.0) > 60.0:
		return false
	for q in plan():
		if p.distance_to(q[0]) < CUT - 3.0:
			return true
	return p.distance_to(axis_u() * POOL_R) < POOL.length() + 1.0 or p.distance_to(axis_u() * TOWER_R) < TOWER_W + 1.0


# ------------------------------------------------------------------ building it

func _g(p: Vector2) -> float:
	return w.terrain.height_at(c.x + p.x, c.z + p.y)


func _wp(p: Vector2, y: float) -> Vector3:
	return Vector3(c.x + p.x, y, c.z + p.y)


## A transform at a, its +Z along b - a (pitched), for a box from a to b.
static func span(a: Vector3, b: Vector3) -> Transform3D:
	var d := b - a
	var basis := Basis.looking_at(-d.normalized(), Vector3.UP) if d.length() > 0.01 else Basis()
	return Transform3D(basis, (a + b) * 0.5)


func build() -> void:
	var stone := Color(0.62, 0.6, 0.56)
	var tile := Color(0.2, 0.27, 0.46)      ## the Guild's indigo glaze, lining the race
	var brass := Color(0.72, 0.56, 0.26)
	var dark := Color(0.1, 0.1, 0.11)
	var blk := WCityBlock.new()
	var water := WCityBlock.new()
	var base := _g(axis_u() * TOWER_R)
	var pl := plan()
	path.clear()
	cum.clear()
	for q in pl:
		var y: float = maxf(base + float(q[1]), _g(q[0]) + 0.5)
		path.append(_wp(q[0], y))
	length = 0.0
	for i in path.size():
		if i > 0:
			length += (path[i] as Vector3).distance_to(path[i - 1])
		cum.append(length)
	# The race: its floor, its sides and brass rails, segment by segment; the water running in it
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var X := span(a, b)
		var L := a.distance_to(b) + 0.08
		# (its bed and sides are solid: a pilgrim walking on or against it fell through it, 0.53 playtest)
		blk.box(X * Transform3D(Basis(), Vector3(0, -0.32, 0)), Vector3(HALF * 2.0 + 0.5, 0.22, L), stone, true)
		blk.box(X * Transform3D(Basis(), Vector3(0, -0.2, 0)), Vector3(HALF * 2.0, 0.04, L), tile)
		for sx in [-1.0, 1.0]:
			blk.box(X * Transform3D(Basis(), Vector3(sx * (HALF + 0.13), 0.02, 0)), Vector3(0.24, 0.62, L), stone, true)
			blk.box(X * Transform3D(Basis(), Vector3(sx * (HALF + 0.13), 0.38, 0)), Vector3(0.08, 0.06, L), brass)
		# A pier under it, where it is not over a street
		if i % 3 == 1:
			var mid := (a + b) * 0.5
			var off := Vector2(mid.x - c.x, mid.z - c.z)
			var gy := _g(off)
			if mid.y - gy > 1.0 and not WCity.on_street(off):
				blk.box(Transform3D(Basis(Vector3.UP, X.basis.get_euler().y), Vector3(mid.x, (gy + mid.y - 0.4) * 0.5, mid.z)), Vector3(0.9, mid.y - 0.4 - gy, 0.9), stone, true)
	# Where it passes over a ring street: an arch's face either side, so it reads as a bridge
	for rs in WCity.RINGS:
		for sx in [-1.0, 1.0]:
			# (the race's own point on the street's edge, either side: the face stands under the race, not beside it)
			var want: float = float(rs) + sx * (WCity.RING_HALF + 0.6)
			var at: Vector3 = path[0]
			for q in path:
				if absf(Vector2(q.x - c.x, q.z - c.z).length() - want) < absf(Vector2(at.x - c.x, at.z - c.z).length() - want):
					at = q
			var off := Vector2(at.x - c.x, at.z - c.z)
			var gy := _g(off)
			var X2 := Transform3D(Basis(Vector3.UP, atan2(off.x, off.y)), _wp(off, gy))
			blk.box(X2 * Transform3D(Basis(), Vector3(0, (at.y - 0.4 - gy) * 0.5, 0)), Vector3(HALF * 2.0 + 0.5, at.y - 0.4 - gy, 1.0), stone, true)
	# The cistern tower: dressed stone, its door toward the citadel side of the race, the tank on top
	var tw := axis_u() * TOWER_R
	var T := Transform3D(Basis(Vector3.UP, atan2(axis_u().x, axis_u().y)), _wp(tw, base))
	blk.box(T * Transform3D(Basis(), Vector3(0, (TOP + 0.6) * 0.5, 0)), Vector3(TOWER_W * 2.0, TOP + 0.6, TOWER_W * 2.0), stone, true)
	blk.box(T * Transform3D(Basis(), Vector3(0, TOP + 1.3, 0)), Vector3(TOWER_W * 2.0 + 0.4, 1.4, TOWER_W * 2.0 + 0.4), stone.darkened(0.1), true)
	water.box(T * Transform3D(Basis(), Vector3(0, TOP + 1.95, 0)), Vector3(TOWER_W * 2.0 - 0.2, 0.05, TOWER_W * 2.0 - 0.2), Color(0.3, 0.5, 0.58))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			blk.box(T * Transform3D(Basis(), Vector3(sx * (TOWER_W + 0.1), TOP * 0.5, sz * (TOWER_W + 0.1))), Vector3(0.5, TOP, 0.5), stone.darkened(0.08), true)
	# The stair door, on the side away from the race, and the clerk's slate beside it
	var door_off := -axis_u() * (TOWER_W + 0.05)
	var D := Transform3D(Basis(Vector3.UP, atan2(-axis_u().x, -axis_u().y)), _wp(tw + door_off, base))
	blk.box(D * Transform3D(Basis(), Vector3(0, 1.2, 0.02)), Vector3(1.2, 2.4, 0.08), dark)
	blk.box(D * Transform3D(Basis(), Vector3(1.4, 1.5, 0.1)), Vector3(0.9, 0.7, 0.06), Color(0.16, 0.18, 0.17))
	blk.box(D * Transform3D(Basis(), Vector3(1.4, 1.9, 0.12)), Vector3(1.0, 0.08, 0.1), Color(0.3, 0.2, 0.12))
	top = _wp(tw + door_off * 1.25, base)
	# The pool: a walled basin, the river steps on its near side, a way out on the far side under the lane
	var pc := axis_u() * POOL_R
	var P := Transform3D(Basis(Vector3.UP, atan2(axis_u().x, axis_u().y)), _wp(pc, _g(pc)))
	pool = _wp(pc, _g(pc) + 0.1)
	blk.box(P * Transform3D(Basis(), Vector3(0, 0.02, 0)), Vector3(POOL.y * 2.0, 0.06, POOL.x * 2.0), Color(0.35, 0.36, 0.34))
	water.box(P * Transform3D(Basis(), Vector3(0, 0.5, 0)), Vector3(POOL.y * 2.0 - 0.4, 0.04, POOL.x * 2.0 - 0.4), Color(0.3, 0.5, 0.58))
	# (P's z runs out along the axis, its x across it)
	for sx in [-1.0, 1.0]:
		# the side walls, along the axis, the whole length
		blk.box(P * Transform3D(Basis(), Vector3(sx * (POOL.y - 0.2), 0.4, 0)), Vector3(0.4, 0.8, POOL.x * 2.0), stone, true)
	var inner := POOL.y - 0.4   # (the end walls run between the side walls, no gap at the corners)
	var notch := HALF + 0.45    # (the near wall is open just where the race comes in over it)
	blk.box(P * Transform3D(Basis(), Vector3(0, 0.4, POOL.x - 0.2)), Vector3(inner * 2.0, 0.8, 0.4), stone, true)
	for sx in [-1.0, 1.0]:
		blk.box(P * Transform3D(Basis(), Vector3(sx * (notch + inner) * 0.5, 0.4, -POOL.x + 0.2)), Vector3(inner - notch, 0.8, 0.4), stone, true)
	# The river steps: three broad steps up to the near wall's top, on the city side, beside the race (Old Mag stands on the other side)
	for j in 3:
		var sh := 0.27 * (j + 1)
		blk.box(P * Transform3D(Basis(), Vector3(-(POOL.y - 1.6), sh * 0.5, -POOL.x - 1.0 + j * 0.4)), Vector3(1.8, sh, 0.4), stone.lightened(0.05), true)
	# Washing boards and a basket by the steps
	blk.box(P * Transform3D(Basis(), Vector3(POOL.y - 0.6, 0.9, POOL.x - 0.6)), Vector3(0.7, 0.04, 0.9), Color(0.55, 0.42, 0.28))
	blk.box(P * Transform3D(Basis(), Vector3(POOL.y + 0.6, 0.3, POOL.x - 0.8)), Vector3(0.6, 0.6, 0.6), Color(0.62, 0.5, 0.32))
	# The channel on out to the wall: covered over where the lane crosses it, open between
	var r := POOL_R + POOL.x
	while r < 109.0:
		var a2 := axis_u() * r
		var b2 := axis_u() * (r + 2.0)
		var ga := _g(a2)
		var gb := _g(b2)
		var X3 := span(_wp(a2, ga), _wp(b2, gb))
		var covered: bool = absf(r + 1.0 - WCity.LANE) < WCity.LANE_HALF + 1.0
		blk.box(X3 * Transform3D(Basis(), Vector3(0, 0.05, 0)), Vector3(2.6, 0.1, 2.05), stone.darkened(0.12))
		if covered:
			blk.box(X3 * Transform3D(Basis(), Vector3(0, 0.12, 0)), Vector3(2.6, 0.06, 2.05), stone.lightened(0.04))
		else:
			water.box(X3 * Transform3D(Basis(), Vector3(0, 0.2, 0)), Vector3(1.8, 0.03, 2.05), Color(0.3, 0.5, 0.58))
			for sx in [-1.0, 1.0]:
				blk.box(X3 * Transform3D(Basis(), Vector3(sx * 1.1, 0.25, 0)), Vector3(0.4, 0.5, 2.05), stone)
		r += 2.0
	# A culvert's dark arch in the wall's foot
	var R: float = WPlaces.SETTLEMENTS[city.k].radius
	var cv := axis_u() * (R - 0.75)
	blk.box(Transform3D(Basis(Vector3.UP, atan2(axis_u().x, axis_u().y)), _wp(cv, _g(cv) + 0.5)), Vector3(1.8, 1.0, 0.2), dark)
	var cvo := axis_u() * (R + 0.75)
	blk.box(Transform3D(Basis(Vector3.UP, atan2(axis_u().x, axis_u().y)), _wp(cvo, _g(cvo) + 0.5)), Vector3(1.8, 1.0, 0.2), dark)
	_river(blk, water, stone, R)
	blk.commit(self, city._m, city._gm, 0.0)
	var wm := StandardMaterial3D.new()
	wm.vertex_color_use_as_albedo = true
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.albedo_color = Color(1, 1, 1, 0.78)
	wm.roughness = 0.08
	wm.metallic_specular = 0.8
	water.commit(self, wm, wm, 0.0)
	_race_water()
	# The stair, and the slate: what the clerk says
	w.interact_area(top + Vector3(0, 1.0, 0), 1.6, "Ride the Sluice (%d salt)" % PRICE, ride, 0.0, false)
	w.interact_area(top + Vector3(0, 1.4, 0) + Vector3(axis_v().x, 0, axis_v().y) * 1.4, 1.0, "Read the clerk's slate", func(): w.hud.notify(slate()), 0.0, false)
	var lab: Label3D = w.label3d("The Sluice", top + Vector3(0, 3.4, 0), 0.5, Color(0.9, 0.84, 0.7), 0.0, true)
	lab.visibility_range_end = 45.0


## The water running down the race: one smooth ribbon along its whole length, joined at every bend, where it was a
## flat box for each stretch that stepped and overlapped at the joins (0.53 playtest: "very blocky"). It streams
## down the race, quicker where it falls steeper, with white at its edges where it rubs the sides.
func _race_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := path.size()
	var rows: Array = []
	for i in n:
		var a: Vector3 = path[maxi(i - 1, 0)]
		var b: Vector3 = path[mini(i + 1, n - 1)]
		var f := b - a
		f.y = 0.0
		var right := f.normalized().cross(Vector3.UP)
		var mid: Vector3 = (path[i] as Vector3) + Vector3(0, -0.1, 0)
		rows.append([mid - right * HALF, mid + right * HALF, float(cum[i])])
	for i in n - 1:
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		var q := [[r0[0], Vector2(0, r0[2])], [r0[1], Vector2(1, r0[2])], [r1[1], Vector2(1, r1[2])], [r1[0], Vector2(0, r1[2])]]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_uv(q[k][1])
			st.set_normal(Vector3.UP)
			st.add_vertex(q[k][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 160.0
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
void fragment() {
	// UV.x across the race (0 to 1), UV.y paces down it; the water runs downhill, toward larger UV.y
	float t = TIME * 3.2;
	float a = sin(UV.y * 2.1 - t * 2.0 + sin(UV.x * 9.0) * 0.6);
	float b = sin(UV.y * 5.3 - t * 3.1 + UV.x * 4.0);
	float w = a * 0.55 + b * 0.45;
	float edge = 1.0 - smoothstep(0.0, 0.18, min(UV.x, 1.0 - UV.x));
	float foam = clamp(edge * (0.55 + 0.45 * b) + smoothstep(0.7, 1.0, w) * 0.35, 0.0, 1.0);
	ALBEDO = mix(vec3(0.16, 0.36, 0.44), vec3(0.82, 0.9, 0.92), foam);
	ALPHA = mix(0.8, 0.95, foam);
	ROUGHNESS = mix(0.06, 0.5, foam);
	SPECULAR = 0.8;
	vec3 nrm = normalize(vec3(cos(UV.x * 9.0) * 0.15, 1.0, w * 0.35));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(nrm, 0.0)).xyz, 0.4));
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	add_child(mi)


## Outside the wall: the river bends round the city at RIVER_R, under the toll bridge on the north road, then out
## across the waste until the ground takes it.
func _river(blk: WCityBlock, water: WCityBlock, stone: Color, R: float) -> void:
	var pts: Array = []
	var r := R + 0.5
	while r < RIVER_R:
		pts.append(axis_u() * r)
		r += 2.5
	var n := int(absf(RIVER_FROM - RIVER_TO) * RIVER_R / 3.0)
	for i in n + 1:
		var a := lerpf(RIVER_FROM, RIVER_TO, float(i) / n)
		pts.append(Vector2(cos(a), sin(a)) * RIVER_R)
	var out := Vector2(cos(RIVER_TO), sin(RIVER_TO))
	r = RIVER_R + 3.0
	while r < RIVER_OUT:
		pts.append(out * r)
		r += 3.0
	for i in pts.size() - 1:
		var a2: Vector2 = pts[i]
		var b2: Vector2 = pts[i + 1]
		var X := span(_wp(a2, _g(a2)), _wp(b2, _g(b2)))
		var L := a2.distance_to(b2) + 0.1
		var wide := 2.2 + minf(1.4, float(i) * 0.03)
		var fade := 1.0 - smoothstep(RIVER_OUT - 40.0, RIVER_OUT, b2.length())
		blk.box(X * Transform3D(Basis(), Vector3(0, 0.03, 0)), Vector3(wide + 0.6, 0.06, L), Color(0.32, 0.3, 0.27))
		water.box(X * Transform3D(Basis(), Vector3(0, 0.14, 0)), Vector3(wide * maxf(fade, 0.25), 0.03, L), Color(0.3, 0.48, 0.55))
		if fade > 0.5 and i % 2 == 0:
			for sx in [-1.0, 1.0]:
				blk.box(X * Transform3D(Basis(), Vector3(sx * (wide * 0.5 + 0.25), 0.16, 0)), Vector3(0.45, 0.32, L), stone.darkened(0.1))
	# The toll bridge: a humped stone bridge where the north road crosses, the toll house on its town side
	var bp := Vector2(cos(BRIDGE_A), sin(BRIDGE_A)) * RIVER_R
	var gy := _g(bp)
	bridge = _wp(bp, gy)
	var B := Transform3D(Basis(), _wp(bp, gy))   # (the road runs along z here)
	for sz in [-1.0, 1.0]:
		blk.box(B * Transform3D(Basis(Vector3.RIGHT, sz * 0.16), Vector3(0, 0.32, sz * 2.6)), Vector3(6.4, 0.3, 3.4), stone.lightened(0.04), true)
	blk.box(B * Transform3D(Basis(), Vector3(0, 0.58, 0)), Vector3(6.4, 0.3, 2.0), stone.lightened(0.04), true)
	for sx in [-1.0, 1.0]:
		blk.box(B * Transform3D(Basis(), Vector3(sx * 3.35, 1.0, 0)), Vector3(0.3, 0.6, 7.0), stone, true)
	# Its toll house: a stone hut with a bar across the road's verge and a lamp
	var th := bp + Vector2(6.0, 4.5)
	var H := Transform3D(Basis(), _wp(th, _g(th)))
	blk.box(H * Transform3D(Basis(), Vector3(0, 1.4, 0)), Vector3(3.2, 2.8, 3.0), stone, true)
	blk.gable(H * Transform3D(Basis(), Vector3(0, 2.8, 0)), 3.6, 3.4, 1.4, Color(0.32, 0.3, 0.32), stone)
	blk.box(H * Transform3D(Basis(), Vector3(-1.62, 1.2, 0.4)), Vector3(0.06, 2.2, 0.9), Color(0.17, 0.21, 0.32))
	blk.box(H * Transform3D(Basis(), Vector3(-1.62, 1.6, -0.8)), Vector3(0.06, 0.6, 0.6), Color(1.0, 0.78, 0.45), false, true)
	blk.box(H * Transform3D(Basis(), Vector3(-2.3, 1.0, -2.0)), Vector3(0.18, 2.0, 0.18), Color(0.25, 0.17, 0.12), true)


# ------------------------------------------------------------------ the ride

## Why the Sluice is shut now, or "".
func shut_why() -> String:
	if w.night or float(w.clock) < float(w.weather.dawn()) or float(w.clock) > float(w.weather.dusk()):
		return "The race is shut after the bell. The clerk has gone home with his slate."
	if WCalendar.seventh(w):
		return "No rides on the Seventh. The cistern stair is chained."
	if w.weather.kind == "ashstorm":
		return "Shut for the ash: the race is grey sludge. Come back when it has blown over."
	if w.weather.kind == "frost":
		return "Shut. The race has iced, and the clerk will not be blamed for your neck."
	return ""


func price_now() -> int:
	return 0 if WCalendar.holy_today(w, "hesk") else PRICE


## The best ride on the slate: [seconds, who].
func best() -> Array:
	var b = w.flags.get("cl_sluice_best")
	if b is Array and b.size() >= 2:
		return [float(b[0]), str(b[1])]
	return [snappedf(ideal_time() + WYNN_SPARE, 0.1), DEFAULT_NAME]


## The day's pot: a salt from every ride since the best was last beaten.
func pot() -> int:
	var p = w.flags.get("cl_sluice_pot")
	if p is Array and p.size() >= 2 and int(p[0]) == int(w.day):
		return int(p[1])
	return 0


func slate() -> String:
	var b := best()
	var line := "The clerk's slate: \"Best down the Sluice: %s, %.1f seconds.\" Under it, today's pot: %d salt." % [b[1], b[0], pot()]
	if price_now() == 0:
		line += " Chalked over the price: \"The Hesk. No toll today.\""
	return line


## The time a plank takes kept dead in the middle all the way down: what a perfect ride would be.
func ideal_time() -> float:
	if path.size() < 2:
		return 7.0
	var ss := 0.0
	var vv := 0.0
	var tt := 0.0
	var dt := 1.0 / 60.0
	while ss < length and tt < 60.0:
		vv = maxf(0.5, vv + (GRAV * _slope(ss) - DRAG * vv * vv) * dt)
		ss += vv * dt
		tt += dt
	return tt


func ride() -> void:
	if riding:
		return
	var why := shut_why()
	if why != "":
		w.hud.notify(why)
		return
	if w.player == null or w.player.mount != null or w.player.vessel != null:
		w.hud.notify("Not with a cat or a boat. Leave it at the bottom of the stair.")
		return
	var cost := price_now()
	if w.inv.count("salt") < cost:
		w.hud.notify("\"%d salt to ride. The water is free; the wax is not.\"" % cost)
		return
	if cost > 0:
		w.inv.take("salt", cost)
		w.shared("_w_city", ["sluice_paid", [int(w.day)]])
	start()


## Onto the plank at the lip (the checks start it here too).
func start() -> void:
	riding = true
	s = 0.0
	v = 0.6
	x = 0.0
	t = 0.0
	rails = 0
	_rail_cd = 0.0
	w.player.rail = self
	var d: Vector3 = (path[1] as Vector3) - (path[0] as Vector3)
	w.player.yaw = atan2(-d.x, -d.z)
	w.player.pitch = -0.35
	w.hud.notify("You sit on the waxed plank. The clerk shoves.")
	w.sfx("whoosh", -6)


## Where the rider sits now.
func seat_pos(_pl: Node3D) -> Vector3:
	var at := _at(s)
	return at[0] + at[1] * x + Vector3(0, SEAT, 0)


## The point along the race, and the way across it (to the right): [Vector3, Vector3].
func _at(d: float) -> Array:
	var i := _seg(d)
	var a: Vector3 = path[i]
	var b: Vector3 = path[i + 1]
	var k := clampf((d - float(cum[i])) / maxf(0.01, float(cum[i + 1]) - float(cum[i])), 0.0, 1.0)
	var f := (b - a)
	f.y = 0.0
	var right := f.normalized().cross(Vector3.UP)
	return [a.lerp(b, k), right]


func _seg(d: float) -> int:
	var i := 0
	while i < path.size() - 2 and float(cum[i + 1]) < d:
		i += 1
	return i


## The slope at a distance down (the sine of its fall).
func _slope(d: float) -> float:
	var i := _seg(d)
	var a: Vector3 = path[i]
	var b: Vector3 = path[i + 1]
	return clampf((a.y - b.y) / maxf(0.01, a.distance_to(b)), 0.0, 1.0)


## How sharply the race turns here, to the right (+) or the left (-), per pace.
func curve(d: float) -> float:
	var p0: Vector3 = _at(maxf(0.0, d - 1.5))[0]
	var p1: Vector3 = _at(d)[0]
	var p2: Vector3 = _at(minf(length, d + 1.5))[0]
	var a := Vector2(p1.x - p0.x, p1.z - p0.z)
	var b := Vector2(p2.x - p1.x, p2.z - p1.z)
	if a.length() < 0.01 or b.length() < 0.01:
		return 0.0
	# (a turn toward the right in the world's x-z is a negative angle from a to b)
	return -a.angle_to(b) / ((a.length() + b.length()) * 0.5)


## Each frame on this machine while riding: down the race, leaning with the player's left and right.
func tick(delta: float, steer := INF) -> void:
	if not riding:
		return
	if w.player == null or w.player.rail != self or w.player.health <= 0.0:
		_stop(false)
		return
	var lean := steer
	if lean == INF:
		lean = Input.get_axis("move_left", "move_right") if not w.player.input_locked else 0.0
	t += delta
	v = maxf(0.5, v + (GRAV * _slope(s) - DRAG * v * v) * delta)
	# A bend throws the plank to its outside; a lean takes it back
	x += (-curve(s) * v * v * PUSH + lean * STEER) * delta
	_rail_cd = maxf(0.0, _rail_cd - delta)
	if absf(x) > HALF:
		x = signf(x) * HALF
		if _rail_cd <= 0.0:
			v *= RAIL_LOSS
			rails += 1
			_rail_cd = 0.35
			w.sfx("thud", -8, null, 1.3)
			if w.player.has_method("shake"):
				w.player.shake(0.15)
		else:
			v *= 1.0 - delta * 0.6
	s += v * delta
	if s >= length:
		_stop(true)


func _stop(finished: bool) -> void:
	riding = false
	if w.player and w.player.rail == self:
		w.player.rail = null
	if not finished:
		return
	last_time = t
	w.player.global_position = pool + Vector3(axis_u().x, 0, axis_u().y) * 0.5
	w.player.velocity = Vector3.ZERO
	w.sfx("splash", -2)
	refresh()
	var b := best()
	var line := "Into the pool in %.1f seconds%s." % [t, "" if rails == 0 else (", off the rails %d time%s" % [rails, "" if rails == 1 else "s"])]
	if t < float(b[0]):
		line += " The clerk shouts the time up the stair: the best on the slate!"
	else:
		line += " The best on the slate is %s's, %.1f." % [b[1], b[0]]
	w.hud.notify(line + " The cold takes the day off you.")
	w.shared("_w_city", ["sluice_run", [Net.my_name(), snappedf(t, 0.1), Net.me(), int(w.day)]])


## Out of the cold water: Refreshed. Dread gone, breath full, the heat and the burning put out.
func refresh() -> void:
	if w.dread:
		w.dread.level = 0.0
	if w.player:
		w.player.stamina = w.player.stamina_max
		if w.player.get("burning") != null:
			w.player.set("burning", 0.0)


## Told to all: a ride paid (a salt to the pot), or a ride run (the best beaten: the pot paid to the rider).
func on_shared(op: String, args: Array) -> void:
	match op:
		"sluice_paid":
			var d := int(args[0])
			w.flags["cl_sluice_pot"] = [d, (pot() if d == int(w.day) else 0) + 1]
		"sluice_run":
			var who := str(args[0])
			var secs := float(args[1])
			var b := best()
			if secs < float(b[0]):
				var paid := pot()
				w.flags["cl_sluice_best"] = [secs, who]
				w.flags["cl_sluice_pot"] = [int(args[3]), 0]
				if int(args[2]) == Net.me() and not Net.dedicated:
					if paid > 0:
						w.give([["salt", paid]])
					w.hud.notify("\"%s, %.1f! New best!\" The clerk pays you the pot: %d salt." % [who, secs, paid])
				elif not Net.dedicated and w.player and w.player.global_position.distance_to(pool) < 120.0:
					w.hud.notify("A shout from the Sluice: %s has the best time on the slate, %.1f seconds." % [who, secs])
