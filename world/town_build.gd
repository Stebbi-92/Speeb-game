class_name WTownBuild
extends RefCounted
## How a settlement is built: its palisade and gates, the fire at its heart, its houses and inn (each town laid
## out in its own way, see TOWN_STYLES), what stands between them, and the inn's room. Moved out of
## world/wasteland.gd as it was (overhaul Phase 2 groundwork): nothing here plays any differently. The named
## people and the folk who walk the town are placed by WTownPeople.

var w: Wasteland


func _init(world: Wasteland) -> void:
	w = world


func _build_settlement(k: String) -> void:
	var s: Dictionary = WPlaces.SETTLEMENTS[k]
	var c := w.gpos(WPlaces.spos(k))
	var r: float = w.ward_r(k)   # a city's old palisade, its inner ward (0.41)
	var wall := w.mat(s.wall, 1.0, 0.35, 0.5)
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k)
	# A palisade of stakes, broken by two gates. Drawn from the town's own kit (WTownWall) where the kits are on
	var kit := WTownWall.use(k)
	var stakes: Array = []
	var n := int(TAU * r / 0.9)
	# (no stake where the gate's posts stand: a post 0.3 across at 0.14 from the gate's middle, a stake 0.22)
	var post_gap := 0.14 + (0.3 + 0.22 + 0.05) / r
	for i in n:
		var a := TAU * i / n
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < post_gap or absf(wrapf(a + PI * 0.5, -PI, PI)) < post_gap:
			continue
		var wr := town_wall_r(k, a)
		var p := c + Vector3(cos(a) * wr, 0, sin(a) * wr)
		p.y = w.terrain.height_at(p.x, p.z)
		var hgt := rr.randf_range(3.2, 4.2)
		var sk := w.cyl(p + Vector3(0, hgt * 0.5 - 0.4, 0), 0.22, hgt, wall, true, 0.14, 6)
		if kit:
			sk.visible = false   # (drawn from the town's kit below: the plain stake only stands solid)
			stakes.append({"p": p, "h": hgt, "a": a})
	if kit:
		WTownWall.palisade(w, k, c, r, stakes, rr)
	# The gates themselves: two heavy leaves in each gap, open by day; barred at night when the roads are dangerous
	var leaves: Array = []
	for g in [-1.0, 1.0]:
		var ga: float = PI * 0.5 * g
		var gp := c + Vector3(cos(ga) * r, 0, sin(ga) * r)
		gp.y = w.terrain.height_at(gp.x, gp.z)
		var gw := 2.0 * r * sin(0.12)
		var gyaw := -ga + PI * 0.5
		# (the gate's frame: x along the wall, z outward; its posts at (±px, pz), the leaves shut between them)
		var px := r * sin(0.14)
		var pz := r * (cos(0.14) - 1.0)
		var lp := gp + Vector3(0, 1.8, 0) + (Basis(Vector3.UP, gyaw) * Vector3(0, 0, pz) if kit else Vector3.ZERO)
		var leaf: MeshInstance3D = w.box(lp, Vector3(gw, 3.6, 0.3), w._m.darkwood, true)
		leaf.rotation.y = gyaw
		leaf.visible = false
		var lb = leaf.get_child(0) if leaf.get_child_count() > 0 else null
		if lb is CollisionObject3D:
			lb.collision_layer = 0
		var gi := leaves.size()
		var ka := k
		var knock := _gate_knock(lp, gyaw, Vector3(gw, 3.6, 1.0), func(): w._knock(ka, gi))
		var gate := {"leaf": leaf, "body": lb, "knock": knock}
		if kit:
			# The leaves as they shut (drawn into the shut leaf's own mesh, out to the posts), and as they stand
			# open by day, and the gate's frame
			var W := 2.0 * px - WTownWall.POST_W - 0.04
			var lm := WTownWall.mesher(k)
			WTownWall.shut_pair(lm, k, W, rr)
			leaf.mesh = lm.commit(WTownKit.mats(k))
			leaf.material_override = null
			leaf.set_meta("keep_apart", true)
			var om := WTownWall.mesher(k)
			WTownWall.open_pair(om, k, W * 0.5, W * 0.5, rr)
			var open := WTownWall.place(w, om, k, lp, "TownGateOpen")
			open.rotation.y = gyaw
			gate["open"] = open
			var feet := []
			for side in [-1.0, 1.0]:
				var fa: float = ga - side * 0.14   # (the frame's -x is the bearing ga + 0.14)
				var fp := c + Vector3(cos(fa) * r, 0, sin(fa) * r)
				feet.append(w.terrain.height_at(fp.x, fp.z) - gp.y)
			var fm := WTownWall.mesher(k)
			WTownWall.frame(fm, k, px, pz, feet, rr)
			var fr := WTownWall.place(w, fm, k, gp, "TownGate")
			fr.rotation.y = gyaw
		leaves.append(gate)
	w.town_roads.gates[k] = leaves
	# Gate posts with lanterns
	for g in [-1.0, 1.0]:
		for side in [-1.0, 1.0]:
			var a: float = PI * 0.5 * g + side * 0.14
			var p := c + Vector3(cos(a) * r, 0, sin(a) * r)
			p.y = w.terrain.height_at(p.x, p.z)
			var post := w.cyl(p + Vector3(0, 2.4, 0), 0.3, 5.2, w._m.darkwood, true, -1.0, 8)
			post.visible = not kit   # (the kit's square post stands over it, WTownWall.frame)
			var lan := WFireKit.lantern(null, 1.3)   # (an iron lantern on the post's head, a small flame in it)
			lan.position = p + Vector3(0, 5.0, 0)
			w.add_child(lan)
			w.omni(p + Vector3(0, 5.3, 0), Color(1.0, 0.65, 0.35), 1.2, 9.0)
	# Houses you can walk into about the edge, an inn, and a fire at the heart
	for b in _town_plan(k):
		_town_house(k, c, b)
	var folk: Array = []
	for pid in WPlaces.PEOPLE:
		if WPlaces.PEOPLE[pid].at == k:
			folk.append(WPlaces.PEOPLE[pid].off)
	WDress.town(w, k, c, r, _town_plan(k), folk)
	w.cyl(c + Vector3(0, 0.15, 0), 1.3, 0.3, w._m.stone, true, -1.0, 10)
	for i in 5:
		var lg := w.box(c + Vector3(0, 0.35, 0), Vector3(0.22, 0.22, 1.6), w._m.darkwood, false)
		lg.rotation.y = i * TAU / 5.0
		lg.rotation.x = 0.3
	var fl := w.omni(c + Vector3(0, 2.0, 0), Color(1.0, 0.6, 0.3), 2.6, 22.0, true)
	# Its light reaches as far as the lamps' (LAMP_FADE), its shadows only to the near streets (0.52, towns bench:
	# each town's hearth in view had its shadows drawn from any distance); and by day none (lights_tick)
	fl.distance_fade_enabled = true
	fl.distance_fade_begin = Wasteland.LAMP_FADE
	fl.distance_fade_shadow = 60.0
	fl.distance_fade_length = 20.0
	var fire := WFire.make(1.9, true, false).with_light(fl)
	fire.position = c + Vector3(0, 0.2, 0)
	w.add_child(fire)
	w.settle_nodes[k] = {"center": c, "fire": fire, "light": fl}
	if WCalendar.MARKETS.has(k):
		_market_visitors(k, c, r, rr)
	_smoke(c + Vector3(0, 1.0, 0), true)   # (the hearth burns all day: the town's mark across the waste)
	var lbl := w.label3d(s.name, c + Vector3(0, 6.5, 0), 1.2, Color(0.95, 0.85, 0.65), 0.0, true)
	lbl.visibility_range_end = 70.0
	# Its people
	w.town_people.place_named(k, c)
	if s.get("city", false):
		_build_city(k, c)
	# And the folk who live there, about their day
	w.town_people.place_folk(k, c, r)


## A column of smoke over a hearth, seen from far across the waste.
func _smoke(at: Vector3, always := false) -> void:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 22.0
	p.preprocess = 22.0
	var q := QuadMesh.new()
	q.size = Vector2(7, 7)
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Relics._soft_dot()
	p.material_override = m
	p.direction = Vector3.UP
	p.spread = 6.0
	p.gravity = Vector3(0.35, 0.5, 0.1)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(1, 4.0))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, Color(0.2, 0.19, 0.18, 0.75))
	g.set_color(1, Color(0.35, 0.33, 0.31, 0.0))
	p.color_ramp = g
	p.visibility_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 160, 120))
	m.disable_fog = false
	# Drawn and moved on the card (a CPU plume in every town would cost the frame), and smoking at meal
	# times only: see smoke_on. A works chimney stands far above its foot.
	var gp := GPUParticles3D.new()
	gp.convert_from_particles(p)
	gp.material_override = m   # (the conversion leaves the soft, see-through puff behind: square white cards)
	p.free()
	gp.position = at
	w.add_child(gp)
	var works: bool = at.y - float(w.terrain.height_at(at.x, at.z)) > 9.0 if w.get("terrain") else false
	if always:   # a hearth or a spring: never turned off by the hour
		return
	_smokes.append([gp, works, randf_range(-0.4, 0.4)])
	gp.emitting = smoke_on(float(w.clock), works, 0.0)


func _hut(p: Vector3, yaw: float, rr: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	w.add_child(n)
	var hw := rr.randf_range(4.0, 5.5)
	var d := rr.randf_range(3.5, 4.5)
	var hut := w.box(Vector3.ZERO, Vector3(hw, 2.6, d), w._m.wood)
	hut.reparent(n, false)
	hut.position = Vector3(0, 1.1, 0)
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(hw + 0.8, 1.6, d + 0.8)
	roof.mesh = pm
	roof.material_override = w._m.thatch
	roof.position = Vector3(0, 3.2, 0)
	n.add_child(roof)
	var door := w.box(Vector3.ZERO, Vector3(1.1, 1.9, 0.1), w._m.darkwood, false)
	door.reparent(n, false)
	door.position = Vector3(0, 0.95, d * 0.5 + 0.05)
	var win := w.box(Vector3.ZERO, Vector3(0.6, 0.5, 0.1), w._m.ember, false)
	win.reparent(n, false)
	win.position = Vector3(hw * 0.3, 1.6, d * 0.5 + 0.05)


const INN_NAMES := ["The Banked Ember", "The Last Lamp", "The Dry Cup", "The Crooked Kettle", "The Bone and Bowl",
	"The Sleeping Cat", "The White Hearth", "The Salt Cellar", "The Long Night"]
## Each town's inn by its own name (the names above fell to the towns by their hash, and several towns shared
## one). Saint Hesk's quarters' inn is the bible's Lamplit Inn (Margery's); its inner ward's is the Gate Bell.
const INN_OF := {"cinderwick": "The Dry Cup", "lanternwell": "The Sleeping Cat", "hesk": "The Gate Bell",
	"kiln": "The Salt Cellar", "mourners": "The Mourner's Cup", "gallowmere": "The Long Night",
	"saltreach": "The Crooked Kettle", "emberhollow": "The Banked Ember", "lastlight": "The Steady Flame",
	"hearthholm": "The Warm Stone", "rimefold": "The Ice Kettle", "lenscamp": "The Clear Glass",
	"hatchpost": "The Patched Dome", "shadewell": "The Bone and Bowl", "hanging": "The High Ledge",
	"stillwater": "The White Hearth", "hornring": "The Horn Cup"}


var _signs_hung := {}   ## how many businesses of each sign each town has named (WTownKit.sign_name)


## The next business with sign pic in town k: its name, none repeated before the list runs out.
func next_sign_name(k: String, pic: String) -> String:
	var key := k + "/" + pic
	var i: int = _signs_hung.get(key, 0)
	_signs_hung[key] = i + 1
	return WTownKit.sign_name(k, pic, i)


## The inn's name: its town's, or the Lamplit Inn for the city's quarters' inn (the one far out from the fire).
func inn_name(k: String, b: Dictionary) -> String:
	if k == "hesk" and (b.off as Vector2).length() > 50.0:
		return "The Lamplit Inn"
	return INN_OF.get(k, INN_NAMES[absi(hash(k)) % INN_NAMES.size()])


const INN_MEALS := ["stew", "broth", "tea", "pie", "roast"]


var inn_beds: Array = []      ## where the inns' beds stand: a night there is the snuggest rest in the waste


## Where a town's buildings stand, the same every time. Each town has its own way of being laid out:
## a ring about the fire, a street between the gates, or houses clustered as they were put up.
## Each: {kind, off, yaw, w, d} (w, d in cells for houses and the inn; a few metres for the rest).
## No two towns are laid out alike: each has its own way, its own lean to one side, and its own wall.
## ring: about the fire. street: two rows from gate to gate. cluster: put up as they came.
## crescent: crowded to one side, a yard left open on the other. terrace: rows set square to a line of
## its own, not to the fire. lane: houses along a crooked lane from gate to gate. quarters: two knots of
## houses with open ground between.
const TOWN_STYLES := ["ring", "street", "cluster", "crescent", "terrace", "lane", "quarters"]


const TOWN_STYLE_OF := {"cinderwick": "cluster", "lanternwell": "crescent", "hesk": "street", "kiln": "terrace",
	"mourners": "ring", "gallowmere": "lane", "saltreach": "terrace", "emberhollow": "quarters", "lastlight": "crescent",
	"maud": "cluster", "tobin": "lane", "wren": "quarters", "hornring": "ring", "lenscamp": "cluster", "hatchpost": "ring"}


func town_style(k: String) -> String:
	return TOWN_STYLE_OF.get(k, TOWN_STYLES[absi(hash(k + "style")) % TOWN_STYLES.size()])


## Which way a town leans: the bearing its houses crowd toward (or its terrace is squared to).
func town_lean(k: String) -> float:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k + "lean")
	# Kept off the gate road, so the crowded side is to one hand of it
	return (PI if rr.randf() < 0.5 else 0.0) + rr.randf_range(-0.9, 0.9)


## How far out a town's wall stands at bearing a: no wall is a true ring. It runs in and out as the
## ground and the builders had it, full out only at its two gates.
func town_wall_r(k: String, a: float) -> float:
	var r: float = w.ward_r(k)
	var h := absi(hash(k + "wall"))
	var p1 := float(h % 628) / 100.0
	var p2 := float((h / 628) % 628) / 100.0
	var p3 := float((h / 394384) % 628) / 100.0
	var bump := 0.5 + 0.25 * sin(a * 2.0 + p1) + 0.15 * sin(a * 3.0 + p2) + 0.1 * sin(a * 5.0 + p3)
	var lean := town_lean(k)
	bump = clampf(bump + 0.25 * cos(a - (lean + PI)), 0.0, 1.0)   # the open side is pulled in least
	var to_gate := minf(absf(wrapf(a - PI * 0.5, -PI, PI)), absf(wrapf(a + PI * 0.5, -PI, PI)))
	var g := smoothstep(0.12, 0.5, to_gate)
	return r * (1.0 - 0.2 * (1.0 - bump) * g)


func _town_plan(k: String) -> Array:
	var s: Dictionary = WPlaces.SETTLEMENTS[k]
	var r: float = w.ward_r(k)
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k) + 77
	var G := WBuilder.GRID
	var style := town_style(k)
	var folk: Array = []
	for pid in WPlaces.PEOPLE:
		if WPlaces.PEOPLE[pid].at == k and not WPlaces.PEOPLE[pid].get("city", false):
			folk.append(WPlaces.PEOPLE[pid].off)
	var out: Array = []
	# Whether a footprint of radius fr fits at off: inside the wall, off the gate road and the hearth,
	# clear of the people who stand there and of what is built already
	var fits := func(off: Vector2, fr: float) -> bool:
		if off.length() + fr > town_wall_r(k, atan2(off.y, off.x)) - 2.5 or off.length() - fr < 5.5:
			return false
		if absf(off.x) < fr + 2.2 and absf(off.y) > r * 0.45:
			return false   # the gate road, north to south
		for f in folk:
			if (f as Vector2).distance_to(off) < fr + 2.0:
				return false
		for o in out:
			if (o.off as Vector2).distance_to(off) < fr + float(o.fr) + 1.2:
				return false
		return true
	var foot := func(cw: float, d: float) -> float:
		return 0.5 * Vector2(cw, d).length()
	var face_c := func(off: Vector2) -> float:
		return atan2(-off.x, -off.y)
	# And whether what stands there, as it is drawn (a house with its eaves and the porch before its door),
	# keeps clear of what is already put up: the rounder test above lets eaves and porches run into a neighbour
	var clear := func(cand: Dictionary) -> bool:
		var mine := _plan_rect(cand)
		for o in out:
			if not Geometry2D.intersect_polygons(mine, _plan_rect(o)).is_empty():
				return false
		return true
	# The inn first, toward the middle
	var inn_fr: float = foot.call(3 * G, 2 * G)
	# The inn first, toward the middle, on the side the town leans to (or across from it)
	var inn_a := town_lean(k) + (0.0 if style in ["crescent", "quarters", "lane"] else rr.randf_range(-1.2, 1.2))
	var inn_d := r * rr.randf_range(0.42, 0.55)
	# Clear of the hearth whatever the roll: in a small camp (Hatch Post) the roll could set the inn so close in that
	# no bearing fitted it, and the town was raised with no inn at all
	inn_d = maxf(inn_d, inn_fr - 1.0 + 5.6)
	for a0 in [0.0, 0.5, -0.5, 1.0, -1.0, PI, PI - 0.5, PI + 0.5, 1.5, -1.5]:
		var a: float = inn_a + a0
		var off := Vector2(cos(a), sin(a)) * inn_d
		if fits.call(off, inn_fr - 1.0):
			out.append({"kind": "inn", "off": off, "yaw": face_c.call(off), "w": 3, "d": 2, "fr": inn_fr - 1.0})
			break   # (the first thing put up: nothing to keep clear of)
	# The town's signature building (WTownMarks), across the hearth from the inn
	if WTownMarks.has(k):
		var mr := WTownMarks.reach(k)
		var placed := false
		for a0 in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6]:
			for dd in [0.42, 0.34, 0.5, 0.58]:
				var a: float = inn_a + PI + a0
				var off := Vector2(cos(a), sin(a)) * maxf(r * dd, mr + 5.6)
				var mb := {"kind": "mark", "off": off, "yaw": face_c.call(off), "w": 1, "d": 1, "fr": mr}
				if fits.call(off, mr) and clear.call(mb):
					out.append(mb)
					placed = true
					break
			if placed:
				break
	# Then the houses, of a few sizes
	var want := 8 + rr.randi() % 4
	if style in ["crescent", "quarters"]:
		want -= 1   # room left for the yard
	elif style == "terrace":
		want += 1
	var tries := 0
	var put := out.size()   # (the inn, and the signature building: neither takes a house's place)
	while tries < 600 and out.size() < want + put:
		tries += 1
		var cw: int = [2, 2, 2, 3][rr.randi() % 4]
		var d: int = [2, 2, 3][rr.randi() % 3]
		var fr: float = foot.call(cw * G, d * G) - 0.6
		var off := Vector2.ZERO
		var yaw := 0.0
		var lean := town_lean(k)
		match style:
			"crescent":
				# Crowded on one side; the other left open for a yard
				var a := lean + rr.randf_range(-1.8, 1.8)
				off = Vector2(cos(a), sin(a)) * r * rr.randf_range(0.3, 0.78)
				yaw = face_c.call(off) + rr.randf_range(-0.25, 0.25)
			"terrace":
				# Rows on a line of the town's own, each house square to it, back to back across a lane
				var ax := Vector2(cos(lean), sin(lean))
				var nx := Vector2(-ax.y, ax.x)
				var row := rr.randi_range(-2, 2)
				var col := rr.randi_range(-3, 3)
				off = ax * (col * (G * 2.0 + 2.5) + (row % 2) * 2.0) + nx * (row * (G * 2.0 + 3.5))
				yaw = atan2(nx.x, nx.y) + (PI if row % 2 == 0 else 0.0)
			"lane":
				# Along a crooked lane from the south gate to the north, bent to one side and back
				var t := rr.randf_range(-0.82, 0.82)
				var bend := (1.0 if lean < PI * 0.5 or lean > PI * 1.5 else -1.0) * r * 0.32
				var lane := Vector2(sin(t * PI) * bend, t * r)
				var tng := Vector2(cos(t * PI) * bend * PI / r, 1.0).normalized()
				var nrm := Vector2(-tng.y, tng.x) * (-1.0 if rr.randf() < 0.5 else 1.0)
				if absf(t) < 0.2:
					continue   # the square about the fire
				off = lane + nrm * rr.randf_range(6.5, 9.5)
				yaw = atan2(-nrm.x, -nrm.y) + rr.randf_range(-0.08, 0.08)
			"quarters":
				# Two knots of houses, open ground between
				var q := lean + (0.0 if rr.randf() < 0.6 else 2.3)
				var mid := Vector2(cos(q), sin(q)) * r * 0.52
				off = mid + Vector2(rr.randf_range(-1, 1), rr.randf_range(-1, 1)) * r * 0.32
				yaw = atan2(-(off - mid).x, -(off - mid).y) + rr.randf_range(-0.4, 0.4) if (off - mid).length() > 2.0 else rr.randf() * TAU
			"ring":
				var a := rr.randf() * TAU
				off = Vector2(cos(a), sin(a)) * r * rr.randf_range(0.58, 0.7)
				yaw = face_c.call(off) + rr.randf_range(-0.12, 0.12)
			"street":
				# Two rows facing each other across the road from gate to gate
				var side := -1.0 if rr.randf() < 0.5 else 1.0
				off = Vector2(side * rr.randf_range(7.5, 9.5), rr.randf_range(-r * 0.75, r * 0.75))
				if absf(off.y) < 7.0:
					continue   # the square about the fire
				yaw = -PI * 0.5 * side + rr.randf_range(-0.06, 0.06)
			_:
				var a := rr.randf() * TAU
				off = Vector2(cos(a), sin(a)) * r * rr.randf_range(0.32, 0.72)
				yaw = face_c.call(off) + rr.randf_range(-0.7, 0.7)
		if style == "street" and absf(off.x) < fr + 2.2:
			continue
		if not fits.call(off, fr):
			continue
		var hb := {"kind": "house", "off": off, "yaw": yaw, "w": cw, "d": d, "fr": fr}
		if not clear.call(hb):
			continue
		out.append(hb)
	# A town too tight for its way still has its homes: the rest put up wherever they fit
	var homes := out.filter(func(o): return o.kind == "house").size()
	tries = 0
	while homes < 7 and tries < 400:
		tries += 1
		var cw: int = [2, 2, 3][rr.randi() % 3]
		var d: int = 2
		var fr: float = foot.call(cw * G, d * G) - 0.6
		var a := rr.randf() * TAU
		var off := Vector2(cos(a), sin(a)) * r * rr.randf_range(0.3, 0.75)
		if fits.call(off, fr):
			var hb := {"kind": "house", "off": off, "yaw": face_c.call(off) + rr.randf_range(-0.5, 0.5), "w": cw, "d": d, "fr": fr}
			if clear.call(hb):
				out.append(hb)
				homes += 1
	# And what a town has besides: a smithy, a well, market stalls, a watchtower by the wall
	var extras := [["smithy", 3.2], ["well", 1.6], ["stall", 1.8], ["stall", 1.8], ["tower", 1.8]]
	if s.get("far", false) or s.has("shore"):
		extras = [["well", 1.6], ["stall", 1.8], ["tower", 1.8]]
	# A yard on the open side: a pen, a patch of ground worked for what will grow, the town's stores
	if style in ["crescent", "quarters", "terrace"]:
		var ya := town_lean(k) + PI + (1.15 if style == "quarters" else 0.0)
		for t in 8:
			var off := Vector2(cos(ya), sin(ya)) * r * (0.5 - t * 0.03)
			var yb := {"kind": "yard", "off": off, "yaw": face_c.call(off), "w": 1, "d": 1, "fr": 4.0}
			if fits.call(off, 4.0) and clear.call(yb):
				out.append(yb)
				break
			ya += 0.25 * (1.0 if t % 2 == 0 else -1.0) * (t + 1)
	for ex in extras:
		for t in 60:
			var a := rr.randf() * TAU
			var dist: float = r * (rr.randf_range(0.82, 0.88) if ex[0] == "tower" else rr.randf_range(0.25, 0.6))
			var off := Vector2(cos(a), sin(a)) * dist
			var wr := town_wall_r(k, a)
			if ex[0] == "tower":
				off = off.normalized() * minf(off.length(), wr - float(ex[1]) - 1.2)
			var ok := true
			if ex[0] == "tower":
				for o in out:
					if (o.off as Vector2).distance_to(off) < float(o.fr) + float(ex[1]) + 1.0:
						ok = false
				if absf(off.x) < 6.0 and absf(off.y) > r * 0.45:
					ok = false
			else:
				ok = fits.call(off, float(ex[1]))
			if ok:
				var eb := {"kind": ex[0], "off": off, "yaw": face_c.call(off) + rr.randf_range(-0.3, 0.3), "w": 1, "d": 1, "fr": float(ex[1])}
				if clear.call(eb):
					out.append(eb)
					break
	return out


## The ground a planned building covers as it is drawn: a house or inn with its eaves (half a pace out)
## and the porch before its door (two paces), a little room kept about it; the rest a square of their reach.
static func _plan_rect(b: Dictionary) -> PackedVector2Array:
	var G := WBuilder.GRID
	var hw: float
	var front: float
	var back: float
	if b.kind in ["house", "inn"]:
		hw = float(b.w) * G * 0.5 + 0.6
		front = float(b.d) * G * 0.5 + 2.1
		back = float(b.d) * G * 0.5 + 0.6
	else:
		hw = {"smithy": 2.7, "well": 1.2, "stall": 1.6, "tower": 1.6, "yard": 4.0, "mark": float(b.fr)}.get(b.kind, float(b.fr) * 0.8)
		front = hw
		back = hw
	var pts := PackedVector2Array()
	for q in [Vector2(-hw, -back), Vector2(hw, -back), Vector2(hw, front), Vector2(-hw, front)]:
		var v := Vector3(q.x, 0, q.y).rotated(Vector3.UP, float(b.yaw))
		pts.append((b.off as Vector2) + Vector2(v.x, v.z))
	return pts


## Footpaths worn from the gates through the middle, and from each door to the fire.
func _town_paths(k: String) -> void:
	var c := WPlaces.spos(k)
	var r: float = w.ward_r(k)
	if WPlaces.SETTLEMENTS[k].get("city", false):
		_city_paths(k)
	if town_style(k) == "lane":
		# The crooked lane, gate to gate
		var bend := (1.0 if town_lean(k) < PI * 0.5 or town_lean(k) > PI * 1.5 else -1.0) * r * 0.32
		var pts := PackedVector2Array([c + Vector2(0, -r - 4.0)])
		for i in 11:
			var t := -0.9 + i * 0.18
			pts.append(c + Vector2(sin(t * PI) * bend, t * r))
		pts.append(c + Vector2(0, r + 4.0))
		w.terrain.add_road(pts, 3.2)
	else:
		w.terrain.add_road(PackedVector2Array([c + Vector2(0, -r - 4.0), c, c + Vector2(0, r + 4.0)]), 3.2)
	for b in _town_plan(k):
		if not b.kind in ["house", "inn"]:
			continue
		# From the door (on the house's front) out and on toward the fire
		var front := Vector2(sin(float(b.yaw)), cos(float(b.yaw)))
		var side := Vector2(cos(float(b.yaw)), -sin(float(b.yaw)))
		# The door is in the middle cell of the front: off the middle of a house two cells wide
		var door_x := -float(b.w) * WBuilder.GRID * 0.5 + (int(b.w) / 2 + 0.5) * WBuilder.GRID
		var door: Vector2 = c + b.off + front * (float(b.d) * WBuilder.GRID * 0.5 + 1.0) + side * door_x
		var mid: Vector2 = door + front * 2.5
		w.terrain.add_road(PackedVector2Array([door, mid, c + (mid - c).normalized() * 3.0]), 2.0)


## A house of the kit, its door toward the fire: floor, walls, a roof, and what people keep inside.
## An inn is larger, with tables, a counter for hot meals and talk, and beds to rent.
var town_doors: Array = []   ## [a step outside a house's door, a step inside it], for the walk test


func _town_house(k: String, c: Vector3, b: Dictionary) -> void:
	if k != _smoke_town:
		# (each town has its own few chimneys smoking, not the first three built in the world)
		_smoke_town = k
		_town_smokes = 0
	if not b.kind in ["house", "inn"]:
		_town_extra(k, c, b)
		return
	var G := WBuilder.GRID
	var W: float = float(b.w) * G
	var D: float = float(b.d) * G
	var n := Node3D.new()
	w.add_child(n)
	b["node"] = n
	var at := c + Vector3(b.off.x, 0, b.off.y)
	# The floor sits on the highest ground under the house, so no corner of the land pokes through it
	var hi := w.terrain.height_at(at.x, at.z)
	for cx in [-0.5, 0.5]:
		for cz in [-0.5, 0.5]:
			var q := at + Vector3(cx * W, 0, cz * D).rotated(Vector3.UP, b.yaw)
			hi = maxf(hi, w.terrain.height_at(q.x, q.z))
	# ...and its footing reaches down to the lowest ground under its edges, so no side hangs in the air
	var lo := hi
	for cx in [-0.5, 0.0, 0.5]:
		for cz in [-0.5, 0.0, 0.5]:
			var q := at + Vector3(cx * (W + 0.4), 0, cz * (D + 0.4)).rotated(Vector3.UP, b.yaw)
			lo = minf(lo, w.terrain.height_at(q.x, q.z))
	n.position = Vector3(at.x, hi + 0.05, at.z)
	n.rotation.y = b.yaw
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k) + int(b.off.x * 13.0) + int(b.off.y * 7.0)
	# Each house its own: timber or stone, one storey or two, its roof, a porch, a chimney, its yard
	var stony: float = 0.7 if k in ["kiln", "hesk", "gallowmere", "lastlight"] else 0.25
	var tier := 1 if rr.randf() < stony else 0
	var inn: bool = b.kind == "inn"
	var tall: bool = inn or (rr.randf() < 0.3 and int(b.w) >= 2)
	var roof_kind := rr.randi() % 4   # 0 thatch, 1 plank, 2 flat with a parapet, 3 iron lean-to
	if inn:
		roof_kind = 1
	# A town with its own kit builds its houses and its inn from it (Cinderwick's inn not yet)
	var kit := WTownKit.use(k) and (not inn or WTownKit.two_storey(k) or WTownKit.inn_kit(k))
	if kit:
		tier = 1
	# The floor: one slab, its top at the house's ground, a plinth a hand wider than the walls' footings
	# (so no face of the two lies in one plane) and deep enough to meet the land under every edge
	var fb := StaticBody3D.new()
	fb.collision_layer = 1
	n.add_child(fb)
	var deep := maxf(1.0, n.position.y - lo + 0.3)
	w.builder._part(n, fb, Vector3(W + 0.4, deep, D + 0.4), Vector3(0, -0.02 - deep * 0.5, 0), w._m.stone if tier else w._m.darkwood, false)
	w.builder._kit(n, "planks", Vector3(W, 1.0, D), Vector3(0, -0.02, 0), 0.0)
	# The walls, cell by cell; the door in the middle of the front, toward the fire
	var door_i := int(b.w) / 2
	# A ramp up to the door where the ground falls away below the floor
	var door_x := -W * 0.5 + (door_i + 0.5) * G
	var ramp_len := 1.8
	var outside := n.position + Vector3(door_x, 0, D * 0.5 + ramp_len).rotated(Vector3.UP, b.yaw)
	var lip := n.position.y - w.terrain.height_at(outside.x, outside.z)
	var empty := bool(b.get("empty", false))   # a house left empty out in the waste (WShells.lone_barns): nobody's door
	if not empty:
		town_doors.append([outside, n.position + Vector3(door_x, 0.2, D * 0.5 - G * 0.6).rotated(Vector3.UP, b.yaw)])
		w.day_book.note_door(k, outside, town_doors[-1][1])
	if lip > 0.12:
		var run := sqrt(ramp_len * ramp_len + lip * lip)
		var tilt := atan2(lip, ramp_len)
		# Where the land also falls across the ramp, it is deeper below, so neither edge hangs over the ground
		var extra := 0.0
		for rz in [D * 0.5, D * 0.5 + ramp_len]:
			var mid := _ground_under(n, Vector3(door_x, 0, rz))
			for rx in [-G * 0.4, G * 0.4]:
				extra = maxf(extra, mid - _ground_under(n, Vector3(door_x + rx, 0, rz)))
		var thick := 0.2 + extra
		var down := Vector3(0, cos(tilt), sin(tilt)) * (thick - 0.2) * 0.5
		var ramp := w.builder._part(n, fb, Vector3(G * 0.8, thick, run), Vector3(door_x, -lip * 0.5 - 0.1, D * 0.5 + ramp_len * 0.5) - down, w._m.darkwood, false)
		if ramp is Node3D:
			(ramp as Node3D).rotation.x = tilt
		var rcs := fb.get_child(fb.get_child_count() - 1)
		if rcs is CollisionShape3D:
			(rcs as CollisionShape3D).rotation.x = tilt
	var front := D * 0.5
	if kit:
		# The town's own houses (WTownKit): Cinderwick's salt-block walls and red doors, the boiling house under
		# its chimney; Saint Hesk's two storeys of stone and limewash under slate, which lay their own upper floor
		if not WTownKit.two_storey(k) and not WTownKit.ROUND.has(k):   # (a round tent's roof is its ceiling)
			w.builder._part(n, fb, Vector3(W + 0.3, 0.12, D + 0.3), Vector3(0, 3.06, 0), w._m.darkwood, false)
		WTownKit.house(self, k, n, fb, W, D, door_x, rr, b)
	else:
		# Each piece turned with its outer face (shutters, sill) out: the back walls a half turn, each side
		# a quarter turn its own way. The side walls' end cells reach out over the corner, closing it.
		for i in int(b.w):
			var x := -W * 0.5 + (i + 0.5) * G
			_town_wall(n, "doorway" if i == door_i else ("window" if rr.randf() < 0.6 else "wall"), Vector3(x, 0, D * 0.5), 0.0, tier)
			if i == door_i:
				_town_door(n, Vector3(x, 0, D * 0.5))
			_town_wall(n, "window" if rr.randf() < 0.4 else "wall", Vector3(x, 0, -D * 0.5), PI, tier)
		for j in int(b.d):
			var z := -D * 0.5 + (j + 0.5) * G
			for side in [-1.0, 1.0]:
				_town_wall(n, "window" if rr.randf() < 0.35 else "wall", Vector3(side * W * 0.5, 0, z), PI * 0.5 * side, tier, true, _corner_end(j, int(b.d), side))
		# A ceiling; a second storey for some (seen from without, a loft within)
		w.builder._part(n, fb, Vector3(W + 0.3, 0.12, D + 0.3), Vector3(0, 3.06, 0), w._m.darkwood, false)
		var top := 3.12
		if tall:
			# The upper storey stands on the floor between: its walls have no footing to hang down through it
			for i in int(b.w):
				var x := -W * 0.5 + (i + 0.5) * G
				_town_wall(n, "window" if rr.randf() < 0.5 else "wall", Vector3(x, top, D * 0.5), 0.0, tier, false)
				_town_wall(n, "window" if rr.randf() < 0.4 else "wall", Vector3(x, top, -D * 0.5), PI, tier, false)
			for j in int(b.d):
				var z := -D * 0.5 + (j + 0.5) * G
				for side in [-1.0, 1.0]:
					_town_wall(n, "wall", Vector3(side * W * 0.5, top, z), PI * 0.5 * side, tier, false, _corner_end(j, int(b.d), side))
			w.builder._part(n, fb, Vector3(W + 0.3, 0.12, D + 0.3), Vector3(0, top + 3.06, 0), w._m.darkwood, false)
			top += 3.12
		var roof_h := _town_roof(n, fb, roof_kind, W, D, top, rr)
		# A porch over the door, a chimney with its smoke, a lantern, and what is left out in the yard
		if rr.randf() < (1.0 if inn else 0.45):
			var pw: float = minf(W - 0.4, 4.2)
			# Its roof falls away from the wall, and its posts stand on the ground and carry it
			const TILT := 0.18
			var post_top := 2.62 - 0.7 * tan(TILT) - 0.05 / cos(TILT)
			for side in [-1.0, 1.0]:
				var pp := Vector3(side * pw * 0.5, 0, front + 1.6)
				var foot := minf(0.0, _ground_under(n, pp)) - 0.1
				w.builder._part(n, fb, Vector3(0.16, post_top - foot, 0.16), Vector3(pp.x, (post_top + foot) * 0.5, pp.z), w._m.darkwood, false)
			var aw := w.builder._part(n, null, Vector3(pw + 0.5, 0.1, 1.9), Vector3(0, 2.62, front + 0.9), w._m.thatch if roof_kind == 0 else w._m.darkwood, false)
			aw.rotation.x = TILT
		if rr.randf() < 0.4 or inn:
			var cx := rr.randf_range(-W * 0.3, W * 0.3)
			var cz := -D * 0.25
			# Standing on the ceiling and up through the roof, its top well clear of the roof where it rises
			var over := 0.0
			for q in [Vector2(-0.35, -0.35), Vector2(0.35, -0.35), Vector2(-0.35, 0.35), Vector2(0.35, 0.35)]:
				over = maxf(over, float(roof_h.call(cx + q.x, cz + q.y)))
			# (and over the ridge, as a chimney should be, that its smoke clears the roof)
			var ch := maxf(maxf(over + 0.7, float(roof_h.call(cx, 0.0)) + 0.3), 1.6)
			w.builder._part(n, fb, Vector3(0.7, ch + 0.06, 0.7), Vector3(cx, top + (ch - 0.06) * 0.5, cz), w._m.stone, false)   # its foot in the ceiling
			if _town_smokes < 3 and not empty:
				_town_smokes += 1
				_smoke(n.position + Vector3(cx, top + ch + 0.2, cz).rotated(Vector3.UP, n.rotation.y))
	if empty:
		w._fade_far(n, WShells.FAR)   # a landmark from afar; no lamp, no one at home
		return
	if not (kit and WTownKit.ROUND.has(k)):   # (no flat wall for it on a round tent)
		var lan := w.builder._part(n, null, Vector3(0.18, 0.26, 0.18), Vector3(G * 0.5 + 0.2 - W * 0.5 + int(b.w) / 2 * G + 0.75, 2.2, front + 0.18), w._m.ember, false)
		lan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in rr.randi() % 4:
		var at2 := Vector3(rr.randf_range(-W * 0.5, W * 0.5), 0, rr.randf_range(-D * 0.5, D * 0.5))
		at2 += (Vector3(W * 0.5 + 0.7, 0, 0) if rr.randf() < 0.5 else Vector3(-W * 0.5 - 0.7, 0, 0)) * Vector3(1, 0, 0)
		at2.x = clampf(at2.x, -W * 0.5 - 0.9, W * 0.5 + 0.9)
		if absf(at2.x) < W * 0.5 + 0.4:
			at2.x = signf(at2.x if at2.x != 0.0 else 1.0) * (W * 0.5 + 0.7)
		# on the land beside the house, not at its floor's height (where it falls away, at its lowest under the thing)
		at2.y = minf(minf(_ground_under(n, at2 + Vector3(0.4, 0, 0)), _ground_under(n, at2 - Vector3(0.4, 0, 0))),
			minf(_ground_under(n, at2 + Vector3(0, 0, 0.4)), _ground_under(n, at2 - Vector3(0, 0, 0.4))))
		_yard_room(n, WDress.yard(n, k, at2, rr))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42) if rr.randf() < 0.7 else Color(1.0, 0.82, 0.6)
	lamp.light_energy = 1.4 if inn else 0.9
	lamp.omni_range = 8.0 if inn else 5.5
	lamp.position = Vector3(0, 2.4, 0)
	n.add_child(lamp)
	_keep_lamp(lamp, inn, rr, _window_panes(n), k)
	if k == "cinderwick" and not inn:
		_sill_cat(n, rr)
	if inn:
		n.set_meta("inn_name", inn_name(k, b))
		if kit and (WTownKit.inn_kit(k) or WTownKit.two_storey(k)):
			n.set_meta("inn_sign", WTownKit.inn_sign(self, k, n, fb, W, D, door_x, rr, str(n.get_meta("inn_name"))))
		_inn_inside(k, n, W, D)
		WTownDoors.mark_inn(n)
	elif b.get("empty", false):
		pass   # (the fellowship's house in the city: its pieces are theirs, WCityLife)
	elif kit and WTownKit.inside(self, k, n, fb, W, D, rr, b):
		pass
	else:
		# Furnished a little differently in each house: which side the bed is, what else is kept
		var flip := -1.0 if rr.randf() < 0.5 else 1.0
		_furnish(n, "bed", Vector3(flip * (W * 0.5 - 1.1), 0, -D * 0.5 + 1.3), 0.0)
		_furnish(n, "table", Vector3(-flip * (W * 0.5 - 1.4), 0, -0.3), PI * 0.5)
		WDress.table_top(n, Vector3(-flip * (W * 0.5 - 1.4), 0.76, -0.3), PI * 0.5, rr)
		_furnish(n, "chair", Vector3(-flip * (W * 0.5 - 1.4), 0, 0.8), PI)
		if rr.randf() < 0.7:
			# (the photographed cupboards are wider than the kit's shelf: a little further from the corner)
			_furnish(n, "shelf", Vector3(-flip * (W * 0.5 - 0.6), 0, -D * 0.5 + (0.95 if Game.town_art else 0.5)), PI * 0.5 * flip)
		if rr.randf() < 0.6:
			_furnish(n, "rug", Vector3(0.3, 0.02, 0.6), rr.randf() * 0.3)
		if rr.randf() < 0.4:
			var sv := Vector3(flip * (W * 0.5 - 0.6), 0, D * 0.5 - 1.6 if D > 6.5 else 0.6)
			var stove := _furnish(n, "stove", sv, -PI * 0.5 * flip)
			var pot := "pot-stew" if rr.randf() < 0.6 else "frying-pan"
			if stove != null:   # (on it, wherever there was room for it)
				WDress.kp(n, "food", pot, (stove.get_parent() as Node3D).position + Vector3(0, 0.99, 0), rr.randf() * TAU, 0.8, false, Vector3.ZERO, 60.0)
		if rr.randf() < 0.35:
			_furnish(n, "floorlamp", Vector3(flip * (W * 0.5 - 0.5), 0, -D * 0.5 + 2.6), 0.0)
		if Game.town_art:
			_furnish_more(n, W, D, flip, door_x)
	w._fade_far(n, 260.0)


## The door in a plain house's doorway (the kit doorway's opening, 1.2 by 2.25): a timber leaf on its hinge, shut,
## that opens (WTownDoors), with its iron latch.
func _town_door(n: Node3D, at: Vector3) -> void:
	var leaf := Node3D.new()
	var slab := w.builder._part(leaf, null, Vector3(1.16, 2.21, 0.1), Vector3(0.58, 1.115, 0), w._m.darkwood, false)
	for y in [0.45, 1.75]:
		w.builder._part(leaf, null, Vector3(1.08, 0.12, 0.04), Vector3(0.58, y, 0.07), w._m.darkwood, false)
	for sz in [1.0, -1.0]:
		w.builder._part(leaf, null, Vector3(0.08, 0.1, 0.06), Vector3(1.02, 1.05, sz * 0.08), w._m.iron, false)
	if slab == null:
		return
	WTownDoors.hang(n, Transform3D(Basis(), at + Vector3(-0.59, 0, 0)), 1.18, 2.23, leaf)


## With the new town buildings, a home keeps a little more, and not the same in each: a stand by the bed, a
## chest of drawers or a sideboard against the back wall, a bench under the front window, a side table.
func _furnish_more(n: Node3D, W: float, D: float, flip: float, door_x: float) -> void:
	var fr := RandomNumberGenerator.new()
	fr.seed = hash(str(n.position.snapped(Vector3.ONE))) + 5
	var stand := fr.randf() < 0.6
	if stand:
		_furnish(n, "nightstand", Vector3(flip * (W * 0.5 - 2.25), 0, -D * 0.5 + 0.6), 0.0)
	if W > 7.0 and fr.randf() < 0.7:
		_furnish(n, "dresser", Vector3(-flip * 0.4, 0, -D * 0.5 + 0.6), 0.0)
	elif not stand and fr.randf() < 0.5:
		_furnish(n, "sidetable", Vector3(flip * (W * 0.5 - 2.4), 0, -D * 0.5 + 0.6), 0.0)
	if fr.randf() < 0.45:
		# under a front window, on the side away from the door
		var side := -flip if absf(door_x) < 0.5 else -signf(door_x)
		_furnish(n, "bench", Vector3(side * (W * 0.5 - 1.2), 0, D * 0.5 - 0.6), PI)


var _town_smokes := 0
var jar_lamps := {}   ## k -> the Quiet Kiln's jar lamps (WTownMarks), lit on Lantern Night
var _smoke_town := ""

## Windows tell the hour (art bible, Light and air): each house's lamp is lit from dusk until its people go
## to bed, dark after, and lit again a while before dawn for the early risers; by day it only fills the
## room a little. The inn keeps its light late. Past 30 m a lamp fades out (the light budget of a town at
## night), so only the houses about the pilgrim light the ground.
var _lamps: Array = []   ## [light, full energy, dusk, bed, wake, lit state]


func _keep_lamp(lamp: OmniLight3D, inn: bool, rr: RandomNumberGenerator, panes: MeshInstance3D = null, k := "") -> void:
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 30.0
	lamp.distance_fade_length = 12.0
	var dusk := rr.randf_range(17.8, 18.8)
	var bed := 25.5 if inn else rr.randf_range(21.0, 23.6)   # (past 24: after midnight)
	var wake := rr.randf_range(4.8, 6.2) if rr.randf() < 0.6 else 99.0   # some rise before the light
	_lamps.append([lamp, lamp.light_energy, dusk, bed, wake, -1, panes, k if not inn else "", k])   # (8: the town, inns too: the Blink)


const GLASS_CLEAR := 2.5   ## nearer than this a window's glass is clear (m)...
const GLASS_FULL := 7.0    ## ...and from here on it is whole: dark by day, lamplit at night
static var _glass_lit: StandardMaterial3D
static var _glass_dark: StandardMaterial3D


## The glass of a house's windows, as the house kit lists them (meta "windows": [centre on the wall's outer
## face, size, facing yaw]), in one mesh: lit warm while the house's lamp is lit, so a town at night shows
## its windows from far off where the lamps themselves have faded (art bible: windows are emissive past 30 m).
func _window_panes(n: Node3D) -> MeshInstance3D:
	if not n.has_meta("windows"):
		return null
	var wins: Array = n.get_meta("windows")
	if wins.is_empty():
		return null
	if _glass_lit == null:
		_glass_lit = StandardMaterial3D.new()
		_glass_lit.albedo_color = Color(1.0, 0.78, 0.45)
		_glass_lit.emission_enabled = true
		_glass_lit.emission = Color(1.0, 0.68, 0.34)
		_glass_lit.emission_energy_multiplier = 1.6
		_glass_lit.roughness = 0.4
		_glass_dark = StandardMaterial3D.new()
		_glass_dark.albedo_color = Color(0.1, 0.1, 0.11)
		_glass_dark.roughness = 0.12
		_glass_dark.metallic_specular = 0.8
		# Clear up close: from a few steps off the glass fades out, so a pilgrim at a window sees into the
		# room, and one inside sees out (both faces drawn). Far off it stays dark glass, or lamplight.
		for g in [_glass_lit, _glass_dark]:
			g.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
			g.distance_fade_min_distance = GLASS_CLEAR
			g.distance_fade_max_distance = GLASS_FULL
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for wv in wins:
		var c: Vector3 = wv[0]
		var sz: Vector2 = wv[1]
		var b := Basis(Vector3.UP, float(wv[2]))
		var out := b * Vector3(0, 0, 1)
		var o := c - out * 0.02
		var hx := b * Vector3(sz.x * 0.5, 0, 0)
		var hy := Vector3(0, sz.y * 0.5, 0)
		var q := [o - hx - hy, o + hx - hy, o + hx + hy, o - hx + hy]
		st.set_normal(out)
		for i in [0, 2, 1, 0, 3, 2]:   # (front faces wind clockwise seen from outside, as WCityBlock._quad)
			st.add_vertex(q[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _glass_dark
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 450.0
	mi.set_meta("keep_apart", true)   # (not gathered into the town's still meshes: lights_tick swaps its glass)
	n.add_child(mi)
	return mi


## The lamps of the towns' dark houses (WFortune) that are dark now: lamp -> true. A town's dark house is one of its
## ordinary houses, picked from its key among them in the order they were built, the same on every machine.
var snuffed := {}   ## lamps the Unlit put out (WUnlitRoad): light -> the day of the dawn they burn again

func dark_lamps() -> Dictionary:
	var out := {}
	for l in snuffed.keys():
		var back := int(snuffed[l])
		if not is_instance_valid(l) or int(w.day) > back or (int(w.day) == back and float(w.clock) >= float(w.weather.dawn())):
			snuffed.erase(l)
		else:
			out[l] = true
	if w.get("fortune") == null:
		return out
	var by_town := {}
	for e in _lamps:
		var k := str(e[7]) if e.size() > 7 else ""
		if k != "" and WFortune.DARK_HOUSES.has(k) and is_instance_valid(e[0]):
			if not by_town.has(k):
				by_town[k] = []
			by_town[k].append(e[0])
	for k in by_town:
		if w.fortune.house_dark(k):
			out[by_town[k][WFortune.dark_index(k, by_town[k].size())]] = true
	return out


## The lamp's state at hour h: 2 lit, 1 dim day light, 0 dark (asleep)
static func lamp_state(h: float, dusk: float, bed: float, wake: float) -> int:
	if h >= dusk or h < bed - 24.0:
		return 2 if h < bed or h < bed - 24.0 else 0
	if h >= 6.8:
		return 1
	return 2 if h >= wake else 0


## Market day's visitors (WCalendar.MARKETS; bible: the Calendar, section 6, "Plus outsiders and carts"): a carter's
## cart drawn up just inside the south gate, beside the gate road and clear of it, and an outsider's trestle of
## wares before it with its keeper behind, from another town. Built with the town, there only on its market day.
const VISITOR_FROM := {"cinderwick": "lanternwell", "saltreach": "cinderwick", "lanternwell": "cinderwick", "kiln": "hesk", "emberhollow": "kiln"}
const VISITOR_HOURS := Vector2(7.0, 15.0)
var visitors := {}   ## k -> [the node, its body]

func _market_visitors(k: String, c: Vector3, r: float, rr: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	n.name = "MarketVisitors"
	var at := c + Vector3(-5.2, 0, r - 8.0)
	at.y = w.terrain.height_at(at.x, at.z)
	n.position = at
	n.rotation.y = PI * 0.5   # (its +Z toward the gate road)
	w.add_child(n)
	var body := StaticBody3D.new()
	n.add_child(body)
	var shapes := [[Vector3(1.0, 1.2, 2.4), Vector3(0, 0.6, 0.3)], [Vector3(3.4, 1.3, 1.8), Vector3(0, 0.65, -1.9)]]
	for sh in shapes:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = sh[0]
		cs.shape = bx
		cs.position = sh[1]
		body.add_child(cs)
	var put := func(mi: Node3D, pos: Vector3, rot := Vector3.ZERO) -> void:
		mi.reparent(n, false)
		mi.position = pos
		mi.rotation = rot
	# The trestle: a board on two trestles, the visitor's wares on it
	put.call(w.box(Vector3.ZERO, Vector3(2.4, 0.08, 0.9), w._m.wood, false), Vector3(0, 0.86, 0.3))
	for tx in [-1.0, 1.0]:
		put.call(w.box(Vector3.ZERO, Vector3(0.08, 0.84, 0.7), w._m.darkwood, false), Vector3(tx, 0.42, 0.3))
	WDress.wares(n, k, Vector3(0, 0.9, 0.3), rr)
	# The cart behind it: its bed, two wheels, the shafts down on the ground, a load under a cloth
	put.call(w.box(Vector3.ZERO, Vector3(3.2, 0.5, 1.6), w._m.darkwood, false), Vector3(0, 0.85, -1.9))
	for wz in [-0.86, 0.86]:
		put.call(w.cyl(Vector3.ZERO, 0.6, 0.12, w._m.wood, false, -1.0, 12), Vector3(0.3, 0.6, -1.9 + wz), Vector3(PI * 0.5, 0, 0))
	for sz in [-0.45, 0.45]:
		put.call(w.box(Vector3.ZERO, Vector3(2.2, 0.08, 0.08), w._m.wood, false), Vector3(2.5, 0.45, -1.9 + sz), Vector3(0, 0, -0.32))
	put.call(w.box(Vector3.ZERO, Vector3(2.6, 0.55, 1.3), w._m.cloth, false), Vector3(-0.1, 1.35, -1.9), Vector3(0, 0, 0.04))
	# Its keeper, from the town the cart came from, behind the trestle
	var who := Figure.new().setup(Figure.townsman(("visitor:" + k).hash(), str(VISITOR_FROM.get(k, ""))))
	n.add_child(who)
	who.position = Vector3(0.2, 0, -0.45)
	who.act = "tend"
	visitors[k] = [n, body]
	_visitors_show(k, false)


func _visitors_show(k: String, on: bool) -> void:
	var v: Array = visitors.get(k, [])
	if v.is_empty() or not is_instance_valid(v[0]):
		return
	(v[0] as Node3D).visible = on
	(v[1] as StaticBody3D).collision_layer = 1 if on else 0


## Whether market day's visitors are in town k now.
func visitors_in(k: String) -> bool:
	var h := float(w.clock)
	return WCalendar.market_day(w, k) and h >= VISITOR_HOURS.x and h < VISITOR_HOURS.y


## The Blink in Cinderwick (bible: the Calendar, section 3): the children set clay cats on the sills. One on the
## sill of a house's first window, there only on the year's last day.
var _cats: Array = []
static var _clay: StandardMaterial3D

func _sill_cat(n: Node3D, rr: RandomNumberGenerator) -> void:
	if not n.has_meta("windows") or (n.get_meta("windows") as Array).is_empty():
		return
	var wv: Array = (n.get_meta("windows") as Array)[0]
	var wc: Vector3 = wv[0]
	var sz: Vector2 = wv[1]
	var b := Basis(Vector3.UP, float(wv[2]))
	var out := b * Vector3(0, 0, 1)
	if _clay == null:
		_clay = StandardMaterial3D.new()
		_clay.albedo_color = Color(0.62, 0.36, 0.24)   # (fired red clay)
		_clay.roughness = 0.9
	var cat := Node3D.new()
	cat.name = "ClayCat"
	cat.position = wc - Vector3(0, sz.y * 0.5, 0) + out * 0.09 + b * Vector3(rr.randf_range(-0.25, 0.25) * sz.x, 0, 0)
	cat.rotation.y = float(wv[2]) + rr.randf_range(-0.6, 0.6)
	n.add_child(cat)
	var parts := [[0.075, Vector3(0, 0.07, 0), Vector3(1.0, 1.15, 0.85)], [0.05, Vector3(0, 0.17, 0.03), Vector3.ONE]]
	for pt in parts:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = pt[0]
		sm.height = pt[0] * 2.0
		sm.radial_segments = 10
		sm.rings = 5
		mi.mesh = sm
		mi.position = pt[1]
		mi.scale = pt[2]
		mi.material_override = _clay
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cat.add_child(mi)
	for ex in [-0.028, 0.028]:   # the ears (one of them, as like as not, chipped)
		var ear := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.03, 0.04 if rr.randf() < 0.8 else 0.02, 0.015)
		ear.mesh = pm
		ear.position = Vector3(ex, 0.225, 0.03)
		ear.material_override = _clay
		cat.add_child(ear)
	cat.set_meta("keep_apart", true)   # (not gathered into the town's still meshes: shown and hidden)
	cat.visible = WCalendar.blink(w)
	_cats.append(cat)


var _hearths_out := {}   ## the towns whose hearth is out for the Blink, now

## The Blink (WCalendar.blink_out): a lamp is out from dusk until the light, lit again at the hearth, reaches it.
func _blink_out(e: Array) -> bool:
	var k := str(e[8]) if e.size() > 8 else ""
	if k == "" or not (WCalendar.blink(w) or (k == "gallowmere" and WCalendar.year_day(w) in [WCalendar.SWALLOWING_DAY, WCalendar.SWALLOWING_DAY + 1]) \
			or (k == "stillwater" and (WCalendar.year_day(w) - 1) % 10 < 2)) \
			or not WPlaces.SETTLEMENTS.has(k):
		return false
	var l: Node3D = e[0]
	var c: Vector3 = w.gpos(WPlaces.spos(k))
	var out := Vector2(l.global_position.x - c.x, l.global_position.z - c.z).length() / maxf(1.0, float(w.ward_r(k)))
	return WCalendar.lamp_out(w, k, out)


## Once a second: the town's lamps, and the chimneys that smoke at meal times
func lights_tick() -> void:
	var h := float(w.clock)
	var dark := dark_lamps()
	var i := 0
	while i < _lamps.size():
		var e: Array = _lamps[i]
		var l: OmniLight3D = e[0]
		if not is_instance_valid(l):
			_lamps.remove_at(i)
			continue
		var st := 0 if (_blink_out(e) or snuffed.has(l)) else (2 if e.size() > 7 and str(e[7]) != "" and WCalendar.lantern_windows(w, str(e[7])) \
			else (0 if dark.has(l) else lamp_state(h, e[2], e[3], e[4])))   # Lantern Night: every window lit, the dark ones too
		if st != int(e[5]):
			e[5] = st
			l.visible = st > 0
			l.light_energy = float(e[1]) * (1.0 if st == 2 else 0.45)
			var pn = e[6]
			if pn != null and is_instance_valid(pn):
				(pn as MeshInstance3D).material_override = _glass_lit if st == 2 else _glass_dark
		i += 1
	# The hearths cast shadows only while the sun is low: by day theirs are lost under the sun's, and each is six
	# shadow faces of all within 22 m, drawn again every frame someone walks by (the towns bench, 0.52: in Saint
	# Hesk's, the hearth's shadows were near half of all the city's draw calls at noon)
	var sun_low := h < float(w.weather.dawn()) + 1.0 or h > float(w.weather.dusk()) - 1.0
	for k in w.settle_nodes:
		var hl = w.settle_nodes[k].get("light")
		if hl is OmniLight3D and is_instance_valid(hl) and (hl as OmniLight3D).shadow_enabled != sun_low:
			(hl as OmniLight3D).shadow_enabled = sun_low
	var jars_on := WCalendar.jar_lamps(w)
	for k in jar_lamps:
		if is_instance_valid(jar_lamps[k]) and (jar_lamps[k] as Node3D).visible != jars_on:
			(jar_lamps[k] as Node3D).visible = jars_on
	var cats_on := WCalendar.blink(w)
	if not _cats.is_empty() and is_instance_valid(_cats[0]) and (_cats[0] as Node3D).visible != cats_on:
		for ct in _cats:
			if is_instance_valid(ct):
				(ct as Node3D).visible = cats_on
	for k in visitors:
		var on := visitors_in(str(k))
		if is_instance_valid(visitors[k][0]) and (visitors[k][0] as Node3D).visible != on:
			_visitors_show(str(k), on)
	# The Blink: the hearth out for a breath at dusk, then lit again from the coal (and the lamps from it, above)
	if WCalendar.blink(w) or not _hearths_out.is_empty():
		for k in w.settle_nodes:
			var sn: Dictionary = w.settle_nodes[k]
			var out := WCalendar.blink_out(w, str(k), 0.0)
			if out == _hearths_out.has(k):
				continue
			if out:
				_hearths_out[k] = true
			else:
				_hearths_out.erase(k)
			for nk in ["fire", "light"]:
				if sn.get(nk) != null and is_instance_valid(sn[nk]):
					(sn[nk] as Node3D).visible = not out
	i = 0
	while i < _smokes.size():
		var sm: Array = _smokes[i]
		var p: GPUParticles3D = sm[0]
		if not is_instance_valid(p):
			_smokes.remove_at(i)
			continue
		var on := smoke_on(h, bool(sm[1]), float(sm[2]))
		if p.emitting != on:
			p.emitting = on
		i += 1


## Smoke rises at meal times (dawn, midday, dusk: the day books' meals); the boiling house's works chimney
## all the working day. j shifts each house's meals a little.
static func smoke_on(h: float, works: bool, j: float) -> bool:
	if works:
		return h >= 6.0 and h < 20.0
	h -= j
	return (h >= 5.8 and h < 8.2) or (h >= 11.6 and h < 13.2) or (h >= 17.8 and h < 20.6)


var _smokes: Array = []   ## [particles, works chimney, meal shift]


## A house's roof: thatch or planks pitched over it, a flat top behind a low parapet, or a rusted lean-to.
## Returns how high the roof's top stands over (x, z), above `top`, for what must clear it (a chimney).
func _town_roof(n: Node3D, fb: StaticBody3D, kind: int, W: float, D: float, top: float, rr: RandomNumberGenerator) -> Callable:
	match kind:
		0, 1:
			var roof := MeshInstance3D.new()
			var pm := PrismMesh.new()
			var pitch := rr.randf_range(1.3, 2.3)
			# Ridge along the longer side
			var along_x := W >= D
			# A prism's slope spans its x and its ridge runs along its z: the slope over the short side,
			# the ridge along the long one (turned a quarter when that long side is the house's x)
			pm.size = Vector3(D + 1.0, pitch, W + 1.0) if along_x else Vector3(W + 1.0, pitch, D + 1.0)
			roof.mesh = pm
			roof.material_override = w._m.thatch if kind == 0 else w._m.darkwood
			roof.position = Vector3(0, top + pitch * 0.5, 0)
			if along_x:
				roof.rotation.y = PI * 0.5
			n.add_child(roof)
			var half := ((D if along_x else W) + 1.0) * 0.5
			return func(x: float, z: float) -> float: return pitch * clampf(1.0 - absf(z if along_x else x) / half, 0.0, 1.0)
		2:
			w.builder._part(n, fb, Vector3(W + 0.3, 0.2, D + 0.3), Vector3(0, top + 0.1, 0), w._m.stone, false)
			for side in [-1.0, 1.0]:
				w.builder._part(n, fb, Vector3(W + 0.3, 0.6, 0.25), Vector3(0, top + 0.5, side * (D * 0.5 + 0.03)), w._m.stone, false)
				# The side parapets run between the front and back ones, not through them
				w.builder._part(n, fb, Vector3(0.25, 0.6, D - 0.19), Vector3(side * (W * 0.5 + 0.03), top + 0.5, 0), w._m.stone, false)
			return func(_x: float, _z: float) -> float: return 0.8
		_:
			# A lean-to: the roof rises from one long wall to the other over plank gables that close its
			# sides, the rusted sheet laid on the slope with its eaves out over the walls
			var hs := 1.0 if rr.randf() < 0.5 else -1.0   # which side stands high
			var span := D + 0.3
			var rise := span * tan(0.2)
			var wedge := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(span, rise, W + 0.3)
			pm.left_to_right = 0.0 if hs > 0.0 else 1.0   # its top edge over the high wall (the prism's x is the house's -z)
			wedge.mesh = pm
			wedge.material_override = w._m.darkwood
			wedge.position = Vector3(0, top + rise * 0.5, 0)
			wedge.rotation.y = PI * 0.5
			n.add_child(wedge)
			var lo_e := Vector3(0, top, -hs * span * 0.5)
			var hi_e := Vector3(0, top + rise, hs * span * 0.5)
			var u := (hi_e - lo_e).normalized()
			var up := Vector3(0, absf(u.z), -u.y * signf(u.z))
			var sheet := w.builder._part(n, null, Vector3(W + 0.8, 0.1, (hi_e - lo_e).length() + 0.9), Vector3.ZERO, w._m.rust, false)
			sheet.transform = Transform3D(Basis(Vector3.RIGHT, up, u), (lo_e + hi_e) * 0.5 - u * 0.15 + up * 0.05)
			return func(_x: float, z: float) -> float: return rise * clampf(0.5 + hs * z / span, 0.0, 1.0) + 0.1


## How high the land stands under a point of a house (its own space), against the house's floor.
func _ground_under(n: Node3D, local: Vector3) -> float:
	var g := n.position + Vector3(local.x, 0, local.z).rotated(Vector3.UP, n.rotation.y)
	return w.terrain.height_at(g.x, g.z) - n.position.y


## Which way a side wall's cell reaches over the corner: its end cells do, toward their end of the house.
func _corner_end(j: int, cells: int, side: float) -> float:
	var e := -1.0 if j == 0 else (1.0 if j == cells - 1 else 0.0)
	return -e * side


## What a town has besides houses: a smithy with its glowing forge, a well, market stalls under
## cloth, a watchtower by the wall.
func _town_extra(k: String, c: Vector3, b: Dictionary) -> void:
	var n := Node3D.new()
	w.add_child(n)
	var at := c + Vector3(b.off.x, 0, b.off.y)
	n.position = Vector3(at.x, w.terrain.height_at(at.x, at.z), at.z)
	n.rotation.y = b.yaw
	var fb := StaticBody3D.new()
	fb.collision_layer = 1
	n.add_child(fb)
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k) + int(b.off.x * 17.0) + int(b.off.y * 3.0)
	if b.kind == "mark":
		# The town's signature building, its floor on the highest ground under its middle
		var hi := n.position.y
		for i in 8:
			var q := n.position + Vector3(3.6, 0, 0).rotated(Vector3.UP, i * TAU / 8.0)
			hi = maxf(hi, w.terrain.height_at(q.x, q.z))
		n.position.y = hi + 0.05
		WTownMarks.build(self, k, n, fb, rr)
		w.day_book.note(k, "marks", n.global_position if n.is_inside_tree() else n.position, float(b.yaw), [], {"fr": float(b.fr)})   # (named people's days go to it)
		var din := WTownMarks.door_in(k)
		if din != Vector3.INF:
			town_doors.append([n.position + (din + Vector3(0, 0, 2.6)).rotated(Vector3.UP, b.yaw), n.position + (din - Vector3(0, -0.2, 1.6)).rotated(Vector3.UP, b.yaw)])
		return
	match str(b.kind):
		"smithy":
			# An open shed: four posts and a roof, the forge at the back, the anvil before it
			# The posts reach from the ground up to the sloping roof's underside
			for p in [Vector2(-2.2, -1.8), Vector2(2.2, -1.8), Vector2(-2.2, 1.8), Vector2(2.2, 1.8)]:
				_stand(n, fb, Vector2(0.2, 0.2), p, 3.1 - p.y * tan(0.15) - 0.07 / cos(0.15), w._m.darkwood)
			var rf := w.builder._part(n, null, Vector3(5.2, 0.14, 4.4), Vector3(0, 3.1, 0), w._m.rust, false)
			rf.rotation.x = 0.15
			_stand(n, fb, Vector2(1.6, 1.2), Vector2(0, -1.4), 1.0, w._m.stone)
			var coals := w.builder._part(n, null, Vector3(1.1, 0.12, 0.8), Vector3(0, 1.04, -1.4), w._m.ember, false)
			coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.builder._part(n, fb, Vector3(0.5, 2.6, 0.5), Vector3(0, 2.3, -1.6), w._m.darkstone, false)
			var fl := OmniLight3D.new()
			fl.light_color = Color(1.0, 0.5, 0.2)
			fl.light_energy = 1.6
			fl.omni_range = 7.0
			fl.position = Vector3(0, 1.4, -1.0)
			n.add_child(fl)
			_stand(n, fb, Vector2(0.35, 0.35), Vector2(0.4, 0.4), 0.6, w._m.darkwood)
			w.builder._part(n, fb, Vector3(0.7, 0.22, 0.3), Vector3(0.4, 0.71, 0.4), w._m.iron, false)
			WDress.kp(n, "scan", "barrel_03", _on_ground(n, Vector3(-1.7, 0, 1.2)), rr.randf(), 1.0, true)
			WDress.kp(n, "castle", "tree-log", _on_ground(n, Vector3(1.8, 0, 1.0)), 0.2, 2.4)
			WDress.kp(n, "castle", "tree-log", _on_ground(n, Vector3(1.8, 0.6, 1.0)), -0.1, 2.4)
			WDress.kp(n, "pirate", "cannon-ball", _on_ground(n, Vector3(-1.2, 0, -0.4)), 0.0, 0.5)
			# its sign on a post of its own at the shed's front corner, the board over the way in
			var sp := Vector3(-2.75, 0, 2.3)
			var smithy := next_sign_name(k, "smith")
			WTownKit.hang_sign(n, fb, sp, minf(0.0, float(_ground_under(n, sp))) - 0.15, Vector3.RIGHT, "smith", smithy, 0.75, 3.25)
			if n.is_inside_tree():
				w.day_book.note(k, "smithies", n.to_global(Vector3(0.4, 0, -0.25)), n.global_rotation.y,
					[n.to_global(Vector3(-0.8, 0, 2.8)), n.to_global(Vector3(-0.9, 0, 0.6))], {"name": smithy})
		"well":
			var ring := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 1.0
			cm.bottom_radius = 1.05
			cm.height = 0.9
			ring.mesh = cm
			ring.material_override = w._m.stone
			ring.position = Vector3(0, 0.45, 0)
			n.add_child(ring)
			w.builder._part(n, fb, Vector3(2.0, 0.9, 2.0), Vector3(0, 0.45, 0), null, false)
			w.builder._part(n, null, Vector3(1.6, 0.05, 1.6), Vector3(0, 0.8, 0), w._m.cold, false)
			# Its posts carry the little roof (its underside at 2.46), the windlass beam between them
			for side in [-1.0, 1.0]:
				_stand(n, fb, Vector2(0.15, 0.15), Vector2(side * 0.9, 0), 2.46, w._m.darkwood)
			w.builder._part(n, null, Vector3(1.65, 0.14, 0.14), Vector3(0, 2.15, 0), w._m.darkwood, false)
			w.builder._part(n, null, Vector3(2.4, 0.08, 1.6), Vector3(0, 2.5, 0), w._m.thatch, false)
			if n.is_inside_tree():
				w.day_book.note(k, "wells", n.global_position, 0.0)
		"stall":
			var cloths := [Color(0.5, 0.18, 0.12), Color(0.55, 0.45, 0.2), Color(0.25, 0.32, 0.36), Color(0.4, 0.38, 0.3)]
			var cm := w.mat(cloths[rr.randi() % cloths.size()], 1.0, 0.3, 1.0)
			# Posts up to the tilted cloth's underside
			for p in [Vector2(-1.3, -0.8), Vector2(1.3, -0.8), Vector2(-1.3, 0.8), Vector2(1.3, 0.8)]:
				_stand(n, fb, Vector2(0.12, 0.12), p, 2.35 + p.y * tan(0.12) - 0.03 / cos(0.12), w._m.darkwood)
			var awn := w.builder._part(n, null, Vector3(3.0, 0.06, 2.1), Vector3(0, 2.35, 0), cm, false)
			awn.rotation.x = -0.12
			_stand(n, fb, Vector2(2.4, 0.9), Vector2(0, 0.3), 0.9, w._m.wood)
			WDress.wares(n, k, Vector3(0, 0.9, 0.3), rr)
			WDress.kp(n, "town", "stall-stool", _on_ground(n, Vector3(0.6, 0, -0.5)), rr.randf(), 2.4)
			# a little painted board hung on two cords from the awning's front edge, over its counter
			var pic := "oil" if k in ["kiln", "lanternwell"] and rr.randf() < 0.6 else ("bread" if rr.randf() < 0.35 else "goods")
			var cz := 1.05
			var cy := 2.35 + cz * tan(0.12) - 0.05
			for cx in [-0.28, 0.28]:
				var cord := w.builder._part(n, null, Vector3(0.015, 0.18, 0.015), Vector3(cx, cy - 0.09, cz), w._m.darkwood, false)
				cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var stall := next_sign_name(k, pic)
			WTownKit.sign_board(n, Vector3(0, cy - 0.18 - 0.45 * 0.5, cz), 0.0, pic, stall, 0.5)
			# Its keeper stands behind the counter, facing those who come (its +Z: toward the fire or the street)
			if n.is_inside_tree():
				w.day_book.note(k, "stalls", n.to_global(Vector3(-0.35, 0, -0.5)), n.global_rotation.y,
					[n.to_global(Vector3(0, 0, 1.6)), n.to_global(Vector3(1.95, 0, 0.6)), n.to_global(Vector3(1.95, 0, -0.6))],
					{"front": n.to_global(Vector3(0, 0, 1.4)), "name": stall, "pic": pic})
		"tower":
			for p in [Vector2(-1.1, -1.1), Vector2(1.1, -1.1), Vector2(-1.1, 1.1), Vector2(1.1, 1.1)]:
				_stand(n, fb, Vector2(0.24, 0.24), p, 6.4, w._m.darkwood)
			w.builder._part(n, fb, Vector3(2.8, 0.18, 2.8), Vector3(0, 5.2, 0), w._m.wood, false)
			for side in [-1.0, 1.0]:
				w.builder._part(n, fb, Vector3(2.8, 0.8, 0.1), Vector3(0, 5.7, side * 1.35), w._m.wood, false)
				# the side boards between the front and back ones, not through their ends
				w.builder._part(n, fb, Vector3(0.1, 0.8, 2.6), Vector3(side * 1.35, 5.7, 0), w._m.wood, false)
			var tr := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(3.2, 1.2, 3.2)
			tr.mesh = pm
			tr.material_override = w._m.thatch
			tr.position = Vector3(0, 7.0, 0)
			n.add_child(tr)
			WDress.kp(n, "castle", "flag-banner-long", Vector3(1.3, 6.1, 1.3), 0.8, 1.6, false, Vector3.ZERO, 400.0)
			var lt := OmniLight3D.new()
			lt.light_color = Color(1.0, 0.65, 0.35)
			lt.light_energy = 1.0
			lt.omni_range = 8.0
			lt.position = Vector3(0, 6.0, 0)
			n.add_child(lt)
		"yard":
			# The open side of the town: a rail fence about worked ground, its gap toward the fire, and stores
			var half := 3.6
			# One post at each spot: the corners are shared by two sides of the fence
			var posts := {}
			for i in 9:
				var t := -half + i * half * 2.0 / 8.0
				for post in [Vector2(t, -half), Vector2(-half, t), Vector2(half, t)]:
					posts[post] = true
				if absf(t) > 1.2:
					posts[Vector2(t, half)] = true
			for post in posts:
				_stand(n, fb, Vector2(0.14, 0.14), post, 1.05, w._m.darkwood)
			for h in [0.45, 0.9]:
				w.builder._part(n, fb, Vector3(half * 2.0, 0.08, 0.06), Vector3(0, h, -half), w._m.wood, false)
				for side in [-1.0, 1.0]:
					# the side rails stop at the back and front rails, not through them
					w.builder._part(n, fb, Vector3(0.06, 0.08, half * 2.0 - 0.06), Vector3(side * half, h, 0), w._m.wood, false)
					w.builder._part(n, fb, Vector3(half - 1.2, 0.08, 0.06), Vector3(side * (half + 1.2) * 0.5, h, half), w._m.wood, false)
			for row in 5:
				var furrow := w.box(Vector3.ZERO, Vector3(half * 1.6, 0.12, 0.45), w._m.darkwood, false)
				w._add(n, furrow, Vector3(0, _ground_under(n, Vector3(0, 0, -2.4 + row * 1.0)) + 0.02, -2.4 + row * 1.0))
			WDress.kp(n, "scan", "cement_bag", _on_ground(n, Vector3(half + 1.0, 0, -1.5)), rr.randf() * TAU, 1.2)
			WDress.kp(n, "scan", "cement_bag", _on_ground(n, Vector3(half + 1.3, 0, -0.8)), rr.randf() * TAU, 1.2)
			WDress.kp(n, "scan", "wooden_bucket_01", _on_ground(n, Vector3(-half - 0.8, 0, 1.0)), 0.0, 1.0)
			WDress.kp(n, "scan", "barrel_03", _on_ground(n, Vector3(-half - 1.0, 0, -1.6)), rr.randf() * TAU, 1.0, true)
			WDress.kp(n, "scan", "old_military_crate", _on_ground(n, Vector3(-half - 1.1, 0, -0.4)), rr.randf() * TAU, 1.2, true)
	w._fade_far(n, 260.0)


## A point of an extra (its own space) lifted or lowered onto the land there, keeping its height above it.
func _on_ground(n: Node3D, local: Vector3) -> Vector3:
	return Vector3(local.x, local.y + _ground_under(n, local), local.z)


## A box standing on the land under an extra (a post, a forge, a counter): from just below the ground,
## wherever it lies at that spot, up to top (in the extra's own space).
func _stand(n: Node3D, fb: StaticBody3D, size: Vector2, at: Vector2, top: float, m: Material) -> void:
	var foot := 0.0
	for c in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
		foot = minf(foot, _ground_under(n, Vector3(at.x + c.x * size.x, 0, at.y + c.y * size.y)))
	foot -= 0.1
	w.builder._part(n, fb, Vector3(size.x, top - foot, size.y), Vector3(at.x, (top + foot) * 0.5, at.y), m, false)


## A kit wall of a town house. reach: a side wall's end cell is drawn a little longer toward that end
## (along its own x, +1 or -1), over the outer corner the walls' thickness would otherwise leave open.
func _town_wall(n: Node3D, kind: String, pos: Vector3, yaw: float, tier: int, footing := true, reach := 0.0) -> void:
	var wl := w.builder._make(kind, false, tier, footing)
	wl.position = pos
	wl.rotation.y = yaw
	if reach != 0.0:
		const OVER := 0.16   # the walls' half thickness, and a centimetre proud so no two faces share a plane
		for c in wl.get_children():
			if c is Node3D and (c as Node3D).scene_file_path != "":
				var kit := c as Node3D
				kit.transform = Transform3D(Basis.from_scale(Vector3((WBuilder.GRID + OVER) / WBuilder.GRID, 1, 1)), Vector3(reach * OVER * 0.5, 0, 0)) * kit.transform
	n.add_child(wl)


func _furnish(n: Node3D, kind: String, pos: Vector3, yaw: float) -> StaticBody3D:
	# With the new town buildings, photographed furniture (WFurniture), each house its own pieces: the same
	# kind is the same piece within a house (its chairs match), and another in the next
	var f: Node3D
	if Game.town_art and WFurniture.has(kind):
		f = WFurniture.make(kind, absi(hash(str(n.position.snapped(Vector3.ONE)) + kind)))
	else:
		f = w.builder._make(kind, false)
	f.position = pos
	f.rotation.y = yaw
	n.add_child(f)
	var body: StaticBody3D = f.get_meta("body")
	if kind != "rug" and not _make_room(n, f, body, kind in ["table", "bed"]):
		n.remove_child(f)
		f.queue_free()
		return null
	return body


## What is left out in a house's yard keeps clear of the house (its plinth, its porch, a chimney breast) and of
## what else stands in the yard: moved out from the wall and along it until it is, or left out.
func _yard_room(n: Node3D, it: Node3D) -> void:
	if it == null:
		return
	var body: StaticBody3D = null
	for b in it.find_children("*", "StaticBody3D", true, false):
		body = b
		break
	if body == null:
		return   # (nothing solid: a lantern on the ground, a bucket)
	if not n.has_meta("_yard"):
		var fr: Array = []
		for fb in n.get_children():
			if fb is StaticBody3D:
				for ft in _foot_of(n, fb as StaticBody3D, true, true):
					fr.append([ft])
				break
		n.set_meta("_yard", fr)
	var laid: Array = n.get_meta("_yard")
	var start := it.position
	var out := Vector3(signf(start.x) if start.x != 0.0 else 1.0, 0, 0)
	for t in [Vector3.ZERO, out * 0.25, out * 0.5, Vector3(0, 0, 0.6), Vector3(0, 0, -0.6), out * 0.5 + Vector3(0, 0, 1.2), out * 0.5 + Vector3(0, 0, -1.2), out * 0.9]:
		it.position = start + t
		it.position.y = minf(start.y, _ground_under(n, it.position))
		var mine := _foot_of(n, body)
		var clash := false
		for o in laid:
			if _feet_cut(mine, o):
				clash = true
				break
		# (nor into what the next house has left out in its yard, nor what stands about the town)
		var flat := feet_out(n, mine)
		if not clash and not ground_free(flat):
			clash = true
		if not clash:
			laid.append(mine)
			ground_taken.append(flat)
			return
	n.remove_child(it)
	it.queue_free()


## What has been set down out of doors in the towns, outside the plan (a house's yard things, what stands about
## the town): footprints in the world's own space ([outline, low, high] lists), so the next thing put down keeps
## clear of them. Filled as the towns are built; nothing reads it after.
var ground_taken: Array = []


## Footprints in a node's own space, as they lie in the world's.
static func feet_out(n: Node3D, feet: Array) -> Array:
	var out: Array = []
	var xf := n.global_transform if n.is_inside_tree() else n.transform
	for f in feet:
		var pl := PackedVector2Array()
		for p in (f[0] as PackedVector2Array):
			var v: Vector3 = xf * Vector3(p.x, 0, p.y)
			pl.append(Vector2(v.x, v.z))
		out.append([pl, float(f[1]) + xf.origin.y, float(f[2]) + xf.origin.y])
	return out


## Whether world-space footprints are clear of all that is set down already (the near ones only are looked at).
func ground_free(feet: Array) -> bool:
	if feet.is_empty():
		return true
	var mid: Vector2 = (feet[0][0] as PackedVector2Array)[0]
	for o in ground_taken:
		if not (o as Array).is_empty() and ((o[0][0] as PackedVector2Array)[0] as Vector2).distance_to(mid) < 12.0 and _feet_cut(feet, o):
			return false
	return true


## The footprints of what a solid prop stands on (its bodies' boxes), in the world's own space.
func prop_feet(it: Node3D) -> Array:
	var out: Array = []
	for b in it.find_children("*", "StaticBody3D", true, false):
		out.append_array(feet_out(w, _foot_of(w, b as StaticBody3D)))
	return out


## Each piece of a room keeps clear of the others and of what the house itself stands inside it (its walls, a
## stair, a chimney breast): where a piece set down would cut into one, it is slid along its wall a little at a
## time, then out from it, and if no place near is clear it is left out (a room with one stool fewer, not a stool
## in the bed). A table or a bed stands where it was put (what is laid on it, and the inn's beds, are put by it).
## Returns false when the piece is to be left out.
const ROOM_SLIDES := [0.25, -0.25, 0.5, -0.5, 0.75, -0.75, 1.0, -1.0, 1.3, -1.3]

func _make_room(n: Node3D, f: Node3D, body: StaticBody3D, anchor: bool) -> bool:
	if body == null:
		return true
	if not n.has_meta("_laid"):
		n.set_meta("_laid", _house_frame(n))
	var laid: Array = n.get_meta("_laid")
	var start := f.position
	var tries: Array = [Vector3.ZERO]
	if not anchor:
		var along := f.basis.x
		var outw := f.basis.z
		for d in ROOM_SLIDES:
			tries.append(along * d)
		for d in [0.2, 0.4]:
			for a in [0.0, 0.25, -0.25, 0.5, -0.5]:
				tries.append(outw * d + along * a)
	for t in tries:
		f.position = start + t
		var mine := _foot_of(n, body)
		var clash := false
		for o in laid:
			if _feet_cut(mine, o):
				clash = true
				break
		if not clash:
			laid.append(mine)
			return true
	f.position = start
	if anchor:
		laid.append(_foot_of(n, body))
		return true
	return false


## What a house stands inside its rooms, as footprints: its own body's boxes (its kit walls, a stair, a chimney
## breast) other than the floor it all stands on.
func _house_frame(n: Node3D) -> Array:
	var out: Array = []
	for fb in n.get_children():
		if not fb is StaticBody3D:
			continue
		for ft in _foot_of(n, fb as StaticBody3D, true):
			out.append([ft])
		break   # (the house's own body is its first)
	return out


## The footprints of a body's boxes in the house's own space: [[outline (PackedVector2Array), low, high], ...],
## each a few centimetres in from the box (a piece set against a wall touches it). Where `split`, each box is its
## own entry; else the whole is one list.
func _foot_of(n: Node3D, b: StaticBody3D, split := false, with_floor := false) -> Array:
	var out: Array = []
	var inv := n.global_transform.affine_inverse() if n.is_inside_tree() else Transform3D.IDENTITY
	for cs in b.get_children():
		if not cs is CollisionShape3D or not ((cs as CollisionShape3D).shape is BoxShape3D or (cs as CollisionShape3D).shape is CylinderShape3D):
			continue
		var xf: Transform3D
		if n.is_inside_tree():
			xf = inv * (cs as CollisionShape3D).global_transform
		else:
			xf = Transform3D.IDENTITY
			var q: Node3D = cs
			while q != null and q != n:
				xf = q.transform * xf
				q = q.get_parent() as Node3D
		var sh: Shape3D = (cs as CollisionShape3D).shape
		var corners: Array = []
		if sh is BoxShape3D:
			var h := (sh as BoxShape3D).size * 0.5 - Vector3.ONE * 0.03
			if h.x <= 0.0 or h.y <= 0.0 or h.z <= 0.0:
				continue
			for c in 8:
				corners.append(Vector3(h.x * (1 if c & 1 else -1), h.y * (1 if c & 2 else -1), h.z * (1 if c & 4 else -1)))
		else:
			# a round thing (a tent's wall, a post) as eight sides about it
			var r := (sh as CylinderShape3D).radius - 0.03
			var hh := (sh as CylinderShape3D).height * 0.5 - 0.03
			for c in 16:
				var a := TAU * (c % 8) / 8.0
				corners.append(Vector3(cos(a) * r, hh if c >= 8 else -hh, sin(a) * r))
		var pts := PackedVector2Array()
		var lo := INF
		var hi := -INF
		for c3 in corners:
			var v: Vector3 = xf * (c3 as Vector3)
			pts.append(Vector2(v.x, v.z))
			lo = minf(lo, v.y)
			hi = maxf(hi, v.y)
		if split and hi < 0.08 and not with_floor:
			continue   # (the floor, and the plinth under it)
		out.append([Geometry2D.convex_hull(pts), lo, hi])
	return out


## Whether two pieces' footprints cut into one another (both lists of [outline, low, high]).
static func _feet_cut(a: Array, b: Array) -> bool:
	for x in a:
		for y in b:
			if minf(float(x[2]), float(y[2])) - maxf(float(x[1]), float(y[1])) < 0.03:
				continue
			for cut in Geometry2D.intersect_polygons(x[0], y[0]):
				var area := 0.0
				var pl: PackedVector2Array = cut
				for i in pl.size():
					area += pl[i].cross(pl[(i + 1) % pl.size()])
				if absf(area) * 0.5 > 0.004:
					return true
	return false


## The inn's room: tables and chairs before the door, a counter at one end, and beds at the back.
func _inn_inside(k: String, n: Node3D, W: float, D: float) -> void:
	# Saint Hesk's inn (its town's kit) keeps its rooms to rent upstairs
	var up := WTownKit.HK_FLOOR if n.has_meta("hesk_stair") else 0.0
	if not n.has_meta("inn_sign"):
		# (a kit inn's name is painted on its hanging sign; any other's is put up on the wall over its porch)
		var name: String = n.get_meta("inn_name", INN_NAMES[absi(hash(k)) % INN_NAMES.size()])
		var sign_l := w.label3d(name, Vector3.ZERO, 0.7, Color(0.95, 0.82, 0.55))
		sign_l.reparent(n, false)
		sign_l.position = Vector3(0, 3.45 if up > 0.0 else 3.5, D * 0.5 + 0.17 + (0.03 if up > 0.0 else 0.0))   # on the wall, between the porch roof and the upper windows
		sign_l.rotation = Vector3.ZERO
		sign_l.visibility_range_end = 60.0
	var ir := RandomNumberGenerator.new()
	ir.seed = hash(k + "inn")
	if WTownKit.ROUND.has(k) and n.has_meta("inn_sign"):
		_tent_inn_inside(k, n, W, D, ir)
		return
	var talk: StaticBody3D = null   # (the first table is where the talk of the road is had)
	for x in [-2.3, 0.8]:
		var tb := _furnish(n, "table", Vector3(x, 0, 0.9), 0.0)
		if talk == null:
			talk = tb
		WDress.table_top(n, Vector3(x, 0.76, 0.9), 0.0, ir)
		_furnish(n, "chair", Vector3(x - 0.2, 0, 0.1), PI)
		_furnish(n, "chair", Vector3(x + 0.6, 0, 1.8), 0.0)
	_furnish(n, "stove", Vector3(W * 0.5 - 0.7, 0, 1.6), -PI * 0.5)
	_furnish(n, "rug", Vector3(-0.8, 0.02, -0.6), 0.0)
	# The counter: hot meals and the talk of the road
	# (room behind it for its keeper, between it and the wall)
	var counter := _furnish(n, "table", Vector3(W * 0.5 - 1.4, 0, -0.2), PI * 0.5)
	WDress.table_top(n, Vector3(W * 0.5 - 1.4, 0.76, -0.2), PI * 0.5, ir, 1)
	# (its barrels behind its far end, against the wall, clear of the counter and of one another)
	WDress.kp(n, "food", "barrel", Vector3(W * 0.5 - 0.45, 0, -2.2), 0.0, 1.2, true, Vector3.ZERO, 60.0)
	WDress.kp(n, "food", "barrel", Vector3(W * 0.5 - 0.45, 0, -1.35), 0.4, 1.2, true, Vector3.ZERO, 60.0)
	w.personal_interactable(counter, "Buy a hot meal (6 salt)", func(): w.town_people.inn_meal())
	# Where its keeper stands, behind the counter, and where a drinker stands among the tables (WDayBook)
	_note_inn(k, n, Vector3(W * 0.5 - 0.5, 0, 0.45), Vector3(-0.75, 0, 0.9), -PI * 0.5)
	w.personal_interactable(talk, "Listen to the talk", func(): w.town_people.inn_talk(k))
	for x in [-W * 0.5 + 1.0, -W * 0.5 + 3.2]:
		var bed := _furnish(n, "bed", Vector3(x, up, -D * 0.5 + 1.2), 0.0)
		w.personal_interactable(bed, "Rent a bed (4 salt)", func(): w.town_people.inn_bed(k))
		inn_beds.append(n.to_global(Vector3(x, up, -D * 0.5 + 1.2)) if n.is_inside_tree() else n.position)
	if up > 0.0:
		_furnish(n, "rug", Vector3(-W * 0.5 + 2.1, up + 0.02, 0.6), 0.0)
		_furnish(n, "shelf", Vector3(-W * 0.5 + 0.6, up, D * 0.5 - 1.0), PI * 0.5)
		_furnish(n, "floorlamp", Vector3(-W * 0.5 + 2.2, up, -0.4), 0.0)


## A felt inn's room (Hornring): the stove in the middle under the crown, tables between it and the door,
## the counter and its barrels on one side, two beds laid along the curve at the back.
func _tent_inn_inside(k: String, n: Node3D, W: float, D: float, ir: RandomNumberGenerator) -> void:
	_furnish(n, "stove", Vector3(0.0, 0, -0.2), 0.0)
	_furnish(n, "rug", Vector3(-0.4, 0.02, 0.5), 0.2)
	var talk: StaticBody3D = null   # (the first table is where the talk of the road is had)
	for t in [Vector2(-2.2, 1.0), Vector2(1.6, 1.3)]:
		var tb := _furnish(n, "table", Vector3(t.x, 0, t.y), 0.0)
		if talk == null:
			talk = tb
		WDress.table_top(n, Vector3(t.x, 0.76, t.y), 0.0, ir)
		_furnish(n, "chair", Vector3(t.x - 0.2, 0, t.y + 0.8), 0.0)   # (on the door's side: the beds lie behind)
	var counter := _furnish(n, "table", Vector3(3.0, 0, -0.5), PI * 0.5)
	WDress.table_top(n, Vector3(3.0, 0.76, -0.5), PI * 0.5, ir, 1)
	WDress.kp(n, "food", "barrel", Vector3(2.6, 0, -1.9), 0.0, 1.2, true, Vector3.ZERO, 60.0)
	WDress.kp(n, "food", "barrel", Vector3(1.6, 0, -2.45), 0.4, 1.2, true, Vector3.ZERO, 60.0)
	w.personal_interactable(counter, "Buy a hot meal (6 salt)", func(): w.town_people.inn_meal())
	_note_inn(k, n, Vector3(3.6, 0, -0.5), Vector3(-0.4, 0, 1.7), PI)
	w.personal_interactable(talk, "Listen to the talk", func(): w.town_people.inn_talk(k))
	for bp in [Vector3(-2.9, 0, -0.4), Vector3(-0.7, 0, -2.0)]:
		var bed := _furnish(n, "bed", bp, PI * 0.5)
		w.personal_interactable(bed, "Rent a bed (4 salt)", func(): w.town_people.inn_bed(k))
		inn_beds.append(n.to_global(bp) if n.is_inside_tree() else n.position)


## An inn's places for the day books: its keeper's spot behind the counter (facing the room), a spot among
## the tables, and the way in through its door (the last door noted, which is the inn's own).
func _note_inn(k: String, n: Node3D, keep: Vector3, seat: Vector3, seat_yaw: float) -> void:
	if not n.is_inside_tree() or town_doors.is_empty():
		return
	var door: Array = town_doors[-1]
	var yaw := n.global_rotation.y
	w.day_book.note(k, "inns", n.to_global(keep), yaw - PI * 0.5, [door[0], door[1]],
		{"seat": n.to_global(seat), "seat_face": yaw + seat_yaw, "seat_side": n.global_basis * Vector3(0, 0, 1)})


# ------------------------------------------------------------------ the city (0.41)
## Saint Hesk's Crossing grew into the waste's one city: its old palisade is the inner ward, and out to a stone
## wall a hundred paces from the fire stand the quarters (the market, the gunwrights' row, the pit, the inn,
## the Order's archive, the barracks) and the houses of those who came in from the dark. Its two great gates
## shut at the dusk bell. The quarters' folk do not serve the cast-out until the little towns speak for them.

const CITY_GATE_W := 7.0
const CITY_TOLL := 10         ## salt at the night gate, for one the city does not know
const CITY_KNOWN := 5         ## standing in the city that has the night gate opened without a toll
const CITY_WALL_H := 6.5
var city_pit := Vector3.INF   ## the pit's middle


## The quarters' named buildings, off the city's middle: [kind, off, w, d]. They stand in WCity's squares.
const CITY_QUARTERS := [
	["stall", Vector2(64, -7), 1, 1], ["stall", Vector2(70, -7), 1, 1], ["stall", Vector2(76, -7), 1, 1],
	["stall", Vector2(64, 7), 1, 1], ["stall", Vector2(70, 7), 1, 1], ["stall", Vector2(76, 7), 1, 1],
	["well", Vector2(66, 12), 1, 1],
	["smithy", Vector2(45.3, 53.7), 1, 1], ["smithy", Vector2(53.7, 45.3), 1, 1],
	["inn", Vector2(-71.5, -15.2), 3, 2],
	["house", Vector2(-52.3, -52.3), 3, 3],   # the Order's archive
	["tower", Vector2(72.0, -60.4), 1, 1], ["tower", Vector2(60.4, -72.0), 1, 1],
]
const CITY_PIT_OFF := Vector2(-42.1, 55.9)


func city_key() -> String:
	for k in WPlaces.SETTLEMENTS:
		if WPlaces.SETTLEMENTS[k].get("city", false):
			return k
	return ""


## Whether the quarters serve the fellowship: the little towns have spoken for them (standing 10 in all, or three
## fires lit).
func city_earned() -> bool:
	var total := 0
	for k in w.rep:
		if WPlaces.SETTLEMENTS.has(k) and not WPlaces.SETTLEMENTS[k].get("city", false):
			total += int(w.rep[k])
	return total >= 10 or w.lit.size() >= 3


## The quarters' buildings that are entered or used (the inn, the archive, the smithies, the stalls, the towers),
## as a town's plan. The terraces between them are WCity's.
func _city_plan(_k: String) -> Array:
	var G := WBuilder.GRID
	var out: Array = []
	for q in CITY_QUARTERS:
		var off: Vector2 = q[1]
		var yaw: float = atan2(-off.x, -off.y)   # toward the citadel
		if q[0] == "stall":
			yaw = 0.0 if off.y < 0.0 else PI     # across the market street
		var fr: float = 0.5 * Vector2(float(q[2]) * G, float(q[3]) * G).length() if q[0] in ["house", "inn"] else {"stall": 1.8, "well": 1.6, "smithy": 3.2, "tower": 1.8}[q[0]]
		out.append({"kind": q[0], "off": off, "yaw": yaw, "w": q[2], "d": q[3], "fr": fr, "city": true})
	return out


## The city's streets worn into the ground: gate to gate, the two ring streets, the lane under the wall, the
## streets east and west from the citadel's side gates.
func _city_paths(k: String) -> void:
	var c := WPlaces.spos(k)
	var R: float = WPlaces.SETTLEMENTS[k].radius
	w.terrain.add_road(PackedVector2Array([c + Vector2(0, -R - 6.0), c + Vector2(0, -w.ward_r(k))]), 6.5)
	w.terrain.add_road(PackedVector2Array([c + Vector2(0, w.ward_r(k)), c + Vector2(0, R + 6.0)]), 6.5)
	for side in [-1.0, 1.0]:
		w.terrain.add_road(PackedVector2Array([c + Vector2(side * WCity.CITADEL, 0), c + Vector2(side * (R - 2.0), 0)]), 4.8)
	for rs in [WCity.RINGS[0], WCity.RINGS[1], WCity.LANE]:
		var ring := PackedVector2Array()
		var m := int(TAU * float(rs) / 6.0)
		for i in m + 1:
			var a := i * TAU / m
			ring.append(c + Vector2(cos(a), sin(a)) * float(rs))
		w.terrain.add_road(ring, 5.4 if rs != WCity.LANE else 3.4)


## What a gate is knocked at: a thin box over its shut leaves, both faces (a sphere before the gate could be walked
## into, and the look that finds what can be used does not see a shape from inside it, so the prompt went as one
## came close). Off while the gate stands open (WWasteland._gates_tick), so it hides nothing behind it.
func _gate_knock(at: Vector3, yaw: float, size: Vector3, cb: Callable) -> Area3D:
	var a := Area3D.new()
	a.position = at
	a.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	a.add_child(cs)
	w.add_child(a)
	w.make_interactable(a, "", cb, 0.0, false)
	a.collision_layer = 0
	return a


func _build_city(k: String, c: Vector3) -> void:
	var R: float = WPlaces.SETTLEMENTS[k].radius
	var stone := w.mat(Color(0.46, 0.42, 0.38), 1.0, 0.3, 0.4)
	# Drawn from the city's own kit (WCityWall) where the kits are on: the plain shapes below then only stand solid
	var kit := WTownKit.use("hesk")
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(k + ":wall")
	var sectors: Array = []
	for i in 12:
		sectors.append(WCityWall.mesher() if kit else null)
	# The stone wall, broken only by the two great gates, north and south, with a tower every thirty degrees
	var seg := 4.2
	var n := int(TAU * R / seg)
	var gap := (CITY_GATE_W * 0.5 + seg * 0.5) / R
	for i in n:
		var a := TAU * (i + 0.5) / n
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < gap or absf(wrapf(a + PI * 0.5, -PI, PI)) < gap:
			continue
		var p := c + Vector3(cos(a) * R, 0, sin(a) * R)
		var lo := minf(w.terrain.height_at(p.x, p.z), w.terrain.height_at(p.x + sin(a) * 2.0, p.z - cos(a) * 2.0))
		var blk := w.box(Vector3(p.x, lo + CITY_WALL_H * 0.5 - 0.8, p.z), Vector3(1.4, CITY_WALL_H + 1.6, seg + 0.15), stone, true)
		blk.rotation.y = -a
		blk.set_meta("joined", true)   # (each stretch runs a little into the next and into its towers: no seam shows)
		if kit:
			blk.visible = false
			var sm: WTownKit.Mesher = sectors[int(a / (TAU / 12.0)) % 12]
			WCityWall.stretch(sm, Transform3D(Basis(Vector3.UP, -a), p - c), seg + 0.15, lo - 0.8 - c.y, lo + CITY_WALL_H + 0.8 - c.y, 1.4, i, rr)
			continue
		# Its battlements
		for s2 in [-1.0, 1.0]:
			var mp: Vector3 = p + Vector3(cos(a), 0, sin(a)) * 0.45 + Vector3(-sin(a), 0, cos(a)) * s2 * seg * 0.25
			var mb := w.box(Vector3(mp.x, lo + CITY_WALL_H + 1.2, mp.z), Vector3(0.5, 0.8, seg * 0.4), stone, false)
			mb.rotation.y = -a
	for i in 12:
		var a := i * TAU / 12.0 + TAU / 24.0
		var p := c + Vector3(cos(a) * R, 0, sin(a) * R)
		p.y = w.terrain.height_at(p.x, p.z)
		var tw := w.cyl(p + Vector3(0, CITY_WALL_H * 0.75, 0), 2.4, CITY_WALL_H * 1.5 + 1.0, stone, true, 2.2, 10)
		tw.set_meta("joined", true)
		if kit:
			tw.visible = false
			WCityWall.tower(sectors[i], Vector3(p.x - c.x, 0, p.z - c.z), 2.4, 2.2, p.y - c.y - 0.5, p.y - c.y + CITY_WALL_H * 1.5 + 0.5, 12, rr)
			continue
		w.cyl(p + Vector3(0, CITY_WALL_H * 1.5 + 2.2, 0), 2.8, 2.6, w.mat(Color(0.34, 0.32, 0.33), 1.0, 0.2), false, 0.15, 10)
	if kit:
		for i in 12:
			WCityWall.place(w, sectors[i], c, "CityWall%d" % i)
	# The great gates: oak leaves, open by day, shut at the dusk bell
	var leaves: Array = w.town_roads.gates.get(k, [])
	for g in [-1.0, 1.0]:
		var ga: float = PI * 0.5 * g
		var gp := c + Vector3(cos(ga) * R, 0, sin(ga) * R)
		gp.y = w.terrain.height_at(gp.x, gp.z)
		var leaf: MeshInstance3D = w.box(gp + Vector3(0, 2.6, 0), Vector3(CITY_GATE_W + 0.6, 5.2, 0.4), w._m.darkwood, true)
		leaf.rotation.y = -ga + PI * 0.5
		leaf.visible = false
		var lb = leaf.get_child(0) if leaf.get_child_count() > 0 else null
		if lb is CollisionObject3D:
			lb.collision_layer = 0
		var gi := leaves.size()
		var ka := k
		var knock := _gate_knock(gp + Vector3(0, 2.6, 0), -ga + PI * 0.5, Vector3(CITY_GATE_W + 0.6, 5.2, 1.0), func(): w._knock(ka, gi))
		var gate := {"leaf": leaf, "body": lb, "knock": knock, "outer": true}
		var gm: WTownKit.Mesher = WCityWall.mesher() if kit else null
		if kit:
			# The leaves as they shut (drawn into the shut leaf's own mesh), and as they stand open by day
			var lm := WCityWall.mesher()
			WCityWall.shut_pair(lm, CITY_GATE_W + 0.6, rr)
			leaf.mesh = lm.commit(WTownKit.mats("hesk"))
			leaf.material_override = null
			leaf.set_meta("keep_apart", true)
			var om := WCityWall.mesher()
			WCityWall.open_pair(om, (CITY_GATE_W + 0.6) * 0.5, CITY_GATE_W * 0.5 - 0.2, -0.3, rr)
			var open := WCityWall.place(w, om, gp + Vector3(0, 2.6, 0), "CityGateOpen")
			open.rotation.y = -ga + PI * 0.5
			gate["open"] = open
		leaves.append(gate)
		for side in [-1.0, 1.0]:
			var tp := gp + Vector3(side * (CITY_GATE_W * 0.5 + 1.6), 0, 0)
			var gt := w.cyl(tp + Vector3(0, CITY_WALL_H * 0.8, 0), 1.6, CITY_WALL_H * 1.6, stone, true, 1.4, 8)
			gt.set_meta("joined", true)
			if kit:
				gt.visible = false
				WCityWall.tower(gm, tp - gp, 1.6, 1.4, -0.3, CITY_WALL_H * 1.6, 10, rr, false)
			var bz := WFireKit.brazier(rr, 0.8)   # (a brazier burning on the tower's head, for the watch)
			bz.position = tp + Vector3(0, CITY_WALL_H * 1.6, 0)
			w.add_child(bz)
			w.omni(tp + Vector3(0, CITY_WALL_H * 1.6 + 1.4, 0), Color(1.0, 0.65, 0.35), 1.6, 16.0)
		# The arch over the gate, high enough for a cart and its load
		var arch := w.box(gp + Vector3(0, CITY_WALL_H + 0.6, 0), Vector3(CITY_GATE_W + 1.2, 2.0, 1.8), stone, true)
		arch.rotation.y = -ga + PI * 0.5
		arch.set_meta("joined", true)   # (its ends in the gate's towers)
		if kit:
			arch.visible = false
			WCityWall.arch(gm, Transform3D(Basis(Vector3.UP, -ga + PI * 0.5), Vector3.ZERO), CITY_GATE_W, CITY_GATE_W + 1.2, CITY_WALL_H - 0.4, 1.8, rr)
			WCityWall.place(w, gm, gp, "CityGate")
	w.town_roads.gates[k] = leaves
	# The quarters: what is entered or used
	for b in _city_plan(k):
		_town_house(k, c, b)
	# The pit: sand in a ring of stakes, its way in toward the citadel
	city_pit = c + Vector3(CITY_PIT_OFF.x, 0, CITY_PIT_OFF.y)
	city_pit.y = w.terrain.height_at(city_pit.x, city_pit.z)
	w.cyl(city_pit + Vector3(0, 0.02, 0), 9.0, 0.1, w.mat(Color(0.62, 0.55, 0.42), 1.0, 0.4, 0.3), false, -1.0, 24)
	var way_in := atan2(-CITY_PIT_OFF.y, -CITY_PIT_OFF.x)
	for i in 28:
		var a := i * TAU / 28.0
		if absf(wrapf(a - way_in, -PI, PI)) < 0.18:
			continue
		w.cyl(city_pit + Vector3(cos(a) * 9.6, 0.9, sin(a) * 9.6), 0.16, 1.8, w._m.darkwood, true, 0.12, 6)
	# And the city itself: the citadel, the terraces, the streets and squares, and the life in them
	w.city = WCity.new().setup(w, k, c)
	w.add_child(w.city)
	w.city.build()
