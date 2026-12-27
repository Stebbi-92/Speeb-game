class_name WAirship
extends WBoat
## The Rag-Bag (canon, approved 26 December 2026; docs/bible/02-gameplay.md): a makeshift airship, a small boat's
## hull hung under a bag of patched grey sailcloth and lifted by a lamp-oil burner. The Wrights drew it for
## Castellan Dren of Kalaja; Gaffer Brine of Brine Cove keeps their Lift-Book, and gives it once a pilgrim has
## finished a near isle (its heart searched, its lost book found). The book teaches five parts made at the
## workbench. The hull is set down and the craft grows as each part goes on. One to a world, shared like a boat.
##
## It is a boat of the world's (WBoat): the same seats, stations, riders, hull and keeping, so co-op, saving and
## the sea's own watchers treat it as they treat a sloop. What is its own: it flies. The helm steers, cranks the
## propeller and sets the height; the stoker feeds the burner (it climbs twice as fast and burns less); the
## lookout calls what moves below; the gunner holds the swivel. It goes with the wind, burns lamp oil, flies
## no higher than CEIL over what is under it, and is stepped off only once it is down. It carries people, not
## cargo. It may go only where the road has opened the sea (reach_why), and a storm drives it down and
## toward the nearest shore. A burnt-out bag brings it down where it is; it is mended where it lies.

## The five parts, in the order they go on, and the item each is made as.
const PARTS := ["hull", "bag", "rigging", "burner", "screw"]
const PART_ITEM := {"hull": "ragbag_hull", "bag": "ragbag_bag", "rigging": "ragbag_rigging", "burner": "ragbag_burner", "screw": "ragbag_screw"}
const PART_NAME := {"hull": "the hull", "bag": "the bag", "rigging": "the rigging", "burner": "the burner", "screw": "the ballast and propeller"}
const BOOK := "book_lift"
const KIND := "ragbag"

const TANK := 4.0          ## flasks of lamp oil the burner holds
const FLASK_S := 170.0     ## seconds aloft one flask lasts with a stoker: about two kilometres at its usual pace
const ALONE_BURN := 1.3    ## with nobody at the burner but the helm, it burns this much more
const CEIL := 80.0         ## how high it flies over what is under it, at most
const CLIMB := 2.4         ## metres a second it climbs with a stoker at the burner
const CLIMB_ALONE := 1.2   ## and without
const SINK := 2.2          ## how fast the helm can let it down
const DRY_SINK := 1.0      ## a cold burner: it comes down slowly where it is
const ALONE_SAG := 0.35    ## with no stoker the height wanted sags this fast, unless the helm keeps the burner going
const FALL := 6.0          ## a burnt-out bag: how fast it comes down
const WIND_SPEED := 7.0    ## its drift before a full wind, metres a second (a sloop runs 12 before it)
const PROP := [0.0, 2.5, 5.0]   ## the propeller's push at each setting (furled, half, full)
const TURN := 0.5          ## radians a second the helm turns it
const AIRBORNE := 1.5      ## this far over what is under it, it is flying (and may not be stepped off)
const GALE_SINK := 0.6     ## a gale pushes it down this fast
const SCRAPE := 4.0        ## metres a second into a hillside that harm it
const MEND := {"cloth": 6, "tar": 1}   ## a patch for the bag, mending 40% of it

var parts: Array = []      ## the parts on it so far, of PARTS
var fuel := 0.0            ## flasks in the burner
var alt_want := 0.0        ## (the helm) how high over the ground it is to fly
var burning := false       ## the burner is lit (every machine: the helm's from its flight, the rest from where it is)
var _vy := 0.0
var _shore_dir := Vector2.ZERO
var _shore_t := 0.0
var _said := {}
var _gauge: Label3D
var _flame: MeshInstance3D
var _glow: OmniLight3D
var _bag_n: Node3D
var _screw_n: Node3D
var _pennant: Node3D
var _roar: AudioStreamPlayer3D
var _wind_snd: AudioStreamPlayer3D
var _was_down := true
var scraped := 0           ## (for the checks) times it struck a hillside
var pushed := 0            ## (for the checks) times the wind drove it back from where the road has not opened


func setup(lvl, bid: int, k: String) -> WBoat:
	super.setup(lvl, bid, k)
	lamp_lit = false
	return self


func complete() -> bool:
	return parts.size() >= PARTS.size()


## The next part it wants, of PARTS ("" once whole).
func missing() -> String:
	for p in PARTS:
		if not p in parts:
			return p
	return ""


## The top of whatever is under a point: the ground, a roof, a tree, or the sea.
func ground_y(x: float, z: float, from_y := INF) -> float:
	var g: float = maxf(w.terrain.height_at(x, z), WIsles.SEA_Y)
	if not is_inside_tree():
		return g
	var top := (global_position.y if from_y == INF else from_y) + 2.0
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, g - 0.5, z), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		g = maxf(g, (hit.position as Vector3).y)
	return g


## How high it is over what is under it.
func height() -> float:
	return global_position.y - ground_y(global_position.x, global_position.z)


func aloft() -> bool:
	return height() > AIRBORNE


func on_water() -> bool:
	return w.terrain.is_water(global_position.x, global_position.z, 0.3)


## Why it may not go here, or "": short of the far sea before the fifth fire, and never over the Far Shores
## before the seventh. (Boats may go anywhere they can live; the Rag-Bag is turned back by the wind.)
static func reach_why(world, p: Vector3) -> String:
	var lit: int = world.most_lit() if world.has_method("most_lit") else 0
	var q := Vector2(p.x, p.z)
	if lit < 5 and world.get("open_sea") != null and world.open_sea and not world.open_sea.near_sea(q):
		return "The wind off the far sea is too strong for the bag. It will not go further out until the fifth fire burns."
	if lit < 7:
		for il in world.terrain.isles:
			if bool(WIsles.THEMES.get(str(il.get("key", "")), {}).get("shore", false)) and q.distance_to(Vector2(il.c)) < float(il.r) + 250.0:
				return "A wind off the Far Shores drives the bag back. The road has not opened them yet."
	return ""


# ------------------------------------------------------------------ how it looks

func _ready() -> void:
	process_physics_priority = -10   # moves before those aboard read their seats
	_net_to = global_position
	_net_yaw = yaw
	_deck = Node3D.new()
	add_child(_deck)
	_body = StaticBody3D.new()
	_body.collision_layer = 16
	_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 1.6, 5.0)
	cs.shape = bs
	cs.position.y = 0.6
	_body.add_child(cs)
	_deck.add_child(_body)
	w.personal_interactable(_body, "", func(): used(), 0.0)
	_gauge = Label3D.new()
	_gauge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_gauge.font_size = 26
	_gauge.pixel_size = 0.004
	_gauge.outline_size = 6
	_gauge.modulate = Color(0.95, 0.82, 0.5)
	_gauge.position = Vector3(0, 1.9, -1.0)
	_gauge.no_depth_test = true
	_deck.add_child(_gauge)
	_roar = AudioStreamPlayer3D.new()
	_roar.stream = Arms.flame_loop()
	_roar.unit_size = 10.0
	_roar.max_distance = 160.0
	_roar.volume_db = -10.0
	_roar.pitch_scale = 0.6
	_roar.bus = Game.bus_of("burner")
	_roar.position = Vector3(0, 2.6, 0)
	_deck.add_child(_roar)
	var ws = load("res://assets/audio/wind.ogg") if ResourceLoader.exists("res://assets/audio/wind.ogg") else null
	if ws is AudioStreamOggVorbis:
		ws = (ws as AudioStreamOggVorbis).duplicate()
		ws.loop = true
	_wind_snd = AudioStreamPlayer3D.new()
	_wind_snd.stream = ws
	_wind_snd.unit_size = 6.0
	_wind_snd.max_distance = 40.0
	_wind_snd.volume_db = -14.0
	_wind_snd.bus = Game.bus_of("wind")
	_deck.add_child(_wind_snd)
	_draw()
	_refresh_prompt()


## Draws what is on it: each part as it goes on. Patched, tarred and roped; nothing shiny (art bible). Every
## surface wears the vessel kit's painted pictures (WVessels), laid on in the craft's own space.
func _draw() -> void:
	for c in _deck.get_children():
		if c.has_meta("drawn"):
			_deck.remove_child(c)
			c.queue_free()
	var n := Node3D.new()
	n.set_meta("drawn", true)
	_deck.add_child(n)
	_flame = null
	_glow = null
	_bag_n = null
	_screw_n = null
	_pennant = null
	var wood := WVessels.mat("planks", WVessels.DARKWOOD)
	var plank := WVessels.mat("planks")
	var iron := WVessels.mat("iron")
	var tar := WVessels.mat("tar")
	var sack := WVessels.mat("sack")
	if "hull" in parts:
		# A short boat's hull, as the sloop's but smaller: the gondola, pieced from odd boards
		var hull = w.box(Vector3.ZERO, Vector3(2.0, 0.8, 4.2), wood, false)
		WDress._own(n, hull)
		hull.position = Vector3(0, 0.4, 0)
		var bow := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(2.0, 1.0, 0.8)
		bow.mesh = pm
		bow.material_override = wood
		WDress._own(n, bow)
		bow.position = Vector3(0, 0.4, 2.5)
		bow.rotation = Vector3(PI * 0.5, 0, 0)
		var deck = w.box(Vector3.ZERO, Vector3(1.8, 0.08, 4.0), plank, false)
		WDress._own(n, deck)
		deck.position = Vector3(0, 0.82, 0)
		var keel = w.box(Vector3.ZERO, Vector3(0.16, 0.14, 4.6), WVessels.mat("planks", Color(0.45, 0.4, 0.37)), false)
		WDress._own(n, keel)
		keel.position = Vector3(0, 0.02, 0.15)
		var stem: MeshInstance3D = w.cyl(Vector3.ZERO, 0.07, 1.3, wood, false, 0.05, 6)
		WDress._own(n, stem)
		stem.position = Vector3(0, 0.75, 2.88)
		stem.rotation.x = 0.35
		for side in [-1.0, 1.0]:
			var rail = w.box(Vector3.ZERO, Vector3(0.1, 0.32, 4.0), plank, false)
			WDress._own(n, rail)
			rail.position = Vector3(side * 0.95, 1.02, 0)
			# Rub strakes along the sides, and a mismatched board nailed over a split
			for y in [0.22, 0.6]:
				var strake = w.box(Vector3.ZERO, Vector3(0.06, 0.1, 4.1), WVessels.mat("planks", Color(0.5, 0.44, 0.4)), false)
				WDress._own(n, strake)
				strake.position = Vector3(side * 1.02, y, 0)
			var mend = w.box(Vector3.ZERO, Vector3(0.04, 0.3, 0.7), WVessels.mat("planks", WVessels.PALEWOOD, 0.6), false)
			WDress._own(n, mend)
			mend.position = Vector3(side * 1.02, 0.42, -0.9 * side)
			mend.rotation.x = 0.12 * side
			# Corner posts at the rails' ends
			for z in [-1.95, 1.95]:
				var post: MeshInstance3D = w.cyl(Vector3.ZERO, 0.06, 0.5, wood, false, 0.05, 6)
				WDress._own(n, post)
				post.position = Vector3(side * 0.95, 1.1, z)
		# What the crew keep on deck: a coil of line, a bucket against fire, two jugs of oil lashed to the rail
		WVessels.coil(w, n, Vector3(-0.5, 0.86, 1.5))
		WVessels.bucket(w, n, Vector3(0.55, 0.86, 1.55))
		for z in [-1.1, -1.4]:
			var jug: MeshInstance3D = w.cyl(Vector3.ZERO, 0.11, 0.3, tar, false, 0.06, 8)
			WDress._own(n, jug)
			jug.position = Vector3(-0.72, 1.01, z)
		_pennant = WVessels.pennant(w, n, Vector3(0.82, 1.1, 2.0), 2.6, Color(0.86, 0.36, 0.26))
	if "bag" in parts:
		# The bag: old sails of every grey and buff sewn in twelve gores, patched over tears, sooted at the mouth
		# (the picture is one painting round it, on the sphere's own UVs)
		_bag_n = Node3D.new()
		WDress._own(n, _bag_n)
		_bag_n.position = Vector3(0, 9.2, 0)
		var bag := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 36
		sm.rings = 18
		bag.mesh = sm
		bag.scale = Vector3(3.6, 4.4, 4.8)
		bag.material_override = WVessels.mat("ragbag_bag", Color(0.8, 0.77, 0.72))
		WDress._own(_bag_n, bag)
		# Bands and tapes in the bag's own (unit-sphere) space, so they lie on its skin
		var skin := Node3D.new()
		skin.scale = Vector3(3.6, 4.4, 4.8)
		WDress._own(_bag_n, skin)
		for k in 6:
			# Load tapes over every other gore seam, crown to mouth (u = k/6 round: the picture's seams)
			var tape := _band(skin, 1.0, WVessels.mat("rope", Color.WHITE, 40.0), 0.006)
			tape.rotation = Vector3(0, TAU * k / 6.0, PI * 0.5)
		for y in [0.6, 0.0]:
			# The tarred girth seams
			var ring := _band(skin, sqrt(1.0 - y * y), tar, 0.006)
			ring.position.y = y
		# The load ring the rigging hangs from, a thick rope round the lower bag
		var load_y := -1.5 / 4.4
		var lr := _band(skin, sqrt(1.0 - load_y * load_y) * 1.004, WVessels.mat("rope", Color.WHITE, 60.0), 0.009)
		lr.position.y = load_y
		# The mouth: an iron hoop and a sooted canvas skirt under it, where the heat goes in
		var hoop := _band(_bag_n, 1.0, iron, 0.05)
		hoop.position.y = -4.35
		var skirt: MeshInstance3D = w.cyl(Vector3.ZERO, 0.85, 0.9, WVessels.mat("sack", Color(0.32, 0.29, 0.27)), false, 1.0, 14)
		WDress._own(_bag_n, skirt)
		skirt.position.y = -4.75
	if "rigging" in parts:
		# Ropes from the hull's corners and sides up to the bag's load ring, sandbags on the rails
		var top_y := 9.2 - 1.5
		for c in [Vector3(-0.9, 1.0, -1.9), Vector3(0.9, 1.0, -1.9), Vector3(-0.9, 1.0, 1.9), Vector3(0.9, 1.0, 1.9), Vector3(-0.95, 1.0, 0), Vector3(0.95, 1.0, 0)]:
			# Tied to the bag's girth, on the skin
			var a0 := atan2(c.z, c.x * 0.5)
			var to := Vector3(cos(a0) * 3.38, top_y, sin(a0) * 4.5)
			WVessels.rope(w, n, c, to, 0.03)
		for s in [-1.0, 1.0]:
			for z in [-1.2, 0.0, 1.2]:
				var sb: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.24, 0.34, 0.3), sack, false)
				WDress._own(n, sb)
				sb.position = Vector3(s * 1.08, 0.78, z)
				sb.rotation.y = 0.2 * s * z
				var tie: MeshInstance3D = w.cyl(Vector3.ZERO, 0.02, 0.3, WVessels.mat("rope", Color.WHITE, 1.0), false, 0.02, 5)
				WDress._own(n, tie)
				tie.position = Vector3(s * 1.04, 1.05, z)
	if "burner" in parts:
		# The burner: a scrap-iron firepot on a frame over the deck, fed by a pipe from the tank, its flame up into
		# the bag's mouth
		var pot: MeshInstance3D = w.cyl(Vector3.ZERO, 0.32, 0.5, iron, false, 0.42, 12)
		WDress._own(n, pot)
		pot.position = Vector3(0, 2.7, 0)
		var lip := _band(n, 0.42, iron, 0.03)
		lip.position.y = 2.95
		for k in 4:
			var a := TAU * k / 4.0 + PI * 0.25
			WHorse._bar(w, n, Vector3(cos(a) * 0.8, 0.86, sin(a) * 0.8), Vector3(cos(a) * 0.32, 2.5, sin(a) * 0.32), 0.035, iron)
		var tank: MeshInstance3D = w.cyl(Vector3.ZERO, 0.22, 0.7, iron, false, 0.22, 12)
		WDress._own(n, tank)
		tank.position = Vector3(0.5, 1.2, 0.6)
		for y in [0.95, 1.45]:
			var hb := _band(n, 0.23, WVessels.mat("iron", Color(0.7, 0.7, 0.7)), 0.02)
			hb.position = Vector3(0.5, y, 0.6)
		WHorse._bar(w, n, Vector3(0.5, 1.55, 0.6), Vector3(0.1, 2.5, 0.1), 0.025, WVessels.mat("brass"))
		var wheel := _band(n, 0.09, WVessels.mat("painted"), 0.015)
		wheel.position = Vector3(0.5, 1.62, 0.6)
		_flame = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = 0.26
		cm.height = 1.4
		_flame.mesh = cm
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(1.0, 0.62, 0.2, 0.8)
		fm.emission_enabled = true
		fm.emission = Color(1.0, 0.55, 0.15)
		fm.emission_energy_multiplier = 3.0
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flame.material_override = fm
		WDress._own(n, _flame)
		_flame.position = Vector3(0, 3.6, 0)
		_flame.visible = false
		_glow = OmniLight3D.new()
		_glow.light_color = Color(1.0, 0.6, 0.3)
		_glow.light_energy = 0.0
		_glow.omni_range = 14.0
		_glow.position = Vector3(0, 3.8, 0)
		WDress._own(n, _glow)
	if "screw" in parts:
		# A hand-cranked propeller at the stern on an iron shaft: two pitched blades with painted tips, and a rudder
		# board under it
		var shaft: MeshInstance3D = w.cyl(Vector3.ZERO, 0.05, 0.9, iron, false, 0.05, 8)
		WDress._own(n, shaft)
		shaft.position = Vector3(0, 1.2, -2.4)
		shaft.rotation.x = PI * 0.5
		_screw_n = Node3D.new()
		WDress._own(n, _screw_n)
		_screw_n.position = Vector3(0, 1.2, -2.9)
		var hub: MeshInstance3D = w.cyl(Vector3.ZERO, 0.11, 0.2, iron, false, 0.07, 10)
		WDress._own(_screw_n, hub)
		hub.rotation.x = PI * 0.5
		for k in 2:
			var arm := Node3D.new()
			WDress._own(_screw_n, arm)
			arm.rotation.z = k * PI
			var blade: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.22, 0.7, 0.04), wood, false)
			WDress._own(arm, blade)
			blade.position.y = 0.42
			blade.rotation.y = 0.45
			var tip: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.23, 0.12, 0.05), WVessels.mat("painted"), false)
			WDress._own(arm, tip)
			tip.position.y = 0.72
			tip.rotation.y = 0.45
		var crank: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.06, 0.5, 0.06), iron, false)
		WDress._own(n, crank)
		crank.position = Vector3(0.25, 1.15, -1.9)
		var grip: MeshInstance3D = w.cyl(Vector3.ZERO, 0.035, 0.2, WVessels.mat("hide"), false, 0.035, 8)
		WDress._own(n, grip)
		grip.position = Vector3(0.35, 1.38, -1.9)
		grip.rotation.z = PI * 0.5
		var rudder: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.06, 0.8, 0.7), wood, false)
		WDress._own(n, rudder)
		rudder.position = Vector3(0, 0.3, -2.4)


## A thin ring (a torus of radius r, its tube t thick) lying flat under parent, for bands, hoops and tapes.
func _band(parent: Node3D, r: float, m: Material, t: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - t
	tm.outer_radius = r + t
	tm.rings = 32
	tm.ring_segments = 4
	ring.mesh = tm
	ring.material_override = m
	WDress._own(parent, ring)
	return ring


# ------------------------------------------------------------------ using it

## Interact on it: fit the next parts while it is being built; board it, or step off it once it is down.
func used() -> void:
	if riders.has(Net.me()):
		if aloft():
			w.hud.notify("You are %d m up. Bring it down first." % int(height()))
			return
		w._leave_boat(self)
		return
	if not complete():
		_fit()
		return
	if hp <= 0.0:
		w.hud.notify("The bag hangs in rags. Hold [%s] to patch it (%s)." % [Game.key_text("interact"), _cost_text(MEND)])
		return
	if w.player.mount != null:
		w.hud.notify("Get down from %s first." % w.mount_name())
		return
	var heavy: String = w.heavy_cargo()
	if heavy != "":
		w.hud.notify("%s is too heavy for the Rag-Bag. Cargo goes by road and sea." % Items.iname(heavy))
		return
	w.boat_used(self)


func _fit() -> void:
	var next := missing()
	var item: String = PART_ITEM[next]
	if w.inv.count(item) < 1:
		w.hud.notify("It needs %s next (%s, made at the workbench from the Wrights' Lift-Book)." % [PART_NAME[next], Items.iname(item)])
		return
	w.inv.take(item, 1)
	w.shared("_rq_air_part", [id, next])
	w.sfx("carve", -6, global_position, 0.5)


## A part has gone on (every machine).
func parts_set(p: Array) -> void:
	var had := parts.size()
	parts = p.duplicate()
	_draw()
	_refresh_prompt()
	if parts.size() > had and w.player and w.player.global_position.distance_to(global_position) < 40.0:
		if complete():
			w.hud.title_card("The Rag-Bag", "The Wrights' bag is whole")
			w.hud.notify("The last part goes on. Fill its burner with lamp oil (hold [%s]), take the helm, and give it heat with [%s]." % [Game.key_text("interact"), Game.key_text("jump")])
		else:
			w.hud.notify("You fit %s. It wants %s next." % [PART_NAME[parts[-1]], PART_NAME[missing()]])


## Hold on it: lamp oil from the pack into the burner, a flask at a time, until it is full.
func fill() -> void:
	var room := int(floor(TANK - fuel + 0.05))
	var n := mini(room, w.inv.count("oil"))
	if n <= 0:
		w.hud.notify("The burner is full." if room <= 0 else "You have no lamp oil.")
		return
	w.inv.take("oil", n)
	w.shared("_rq_air_fuel", [id, float(n)])
	w.sfx("carve", -10, global_position, 1.4)
	w.hud.notify("You fill the burner: %d flask%s of lamp oil." % [n, "" if n == 1 else "s"])


## Hold on it while the bag is torn: cloth and tar patch it.
func mend() -> void:
	for k in MEND:
		if w.inv.count(k) < int(MEND[k]):
			w.hud.notify("You need %s to patch the bag." % _cost_text(MEND))
			return
	for k in MEND:
		w.inv.take(k, int(MEND[k]))
	w.shared("_rq_boat_hp", [id, float(spec.hp) * 0.4])
	w.hud.notify("You patch the bag and tar the seams.")
	w.sfx("carve", -8, global_position)


static func _cost_text(c: Dictionary) -> String:
	var bits: Array = []
	for k in c:
		bits.append("%d %s" % [int(c[k]), Items.iname(k).to_lower()])
	return " and ".join(bits)


func fuel_set(f: float) -> void:
	fuel = clampf(f, 0.0, TANK)
	_refresh_prompt()


func _refresh_prompt() -> void:
	if not is_instance_valid(_body):
		return
	var t := ""
	var me := Net.me()
	if riders.has(me):
		t = "Step off the Rag-Bag" if not aloft() else ""
	elif not complete():
		var next := missing()
		t = "Fit %s" % PART_NAME[next] if w.inv.count(PART_ITEM[next]) > 0 else "The Rag-Bag: needs %s" % PART_NAME[next]
	elif hp <= 0.0:
		t = "The Rag-Bag: the bag is torn"
	elif free_seat() == 0:
		t = "Take the helm of the Rag-Bag"
	elif free_seat() > 0:
		t = "Climb aboard the Rag-Bag"
	_body.set_meta("prompt", t)
	var hold := ""
	var cb := Callable()
	if riders.has(me) and int(riders[me]) != 0 and next_free_after(int(riders[me])) > 0:
		var to := next_free_after(int(riders[me]))
		hold = "Move to the %s" % str(STATIONS[kind][to])
		cb = func(): w.shared("_rq_station", [id, me, to])
	elif complete() and hp < float(spec.hp) - 1.0 and not riders.has(me):
		hold = "Patch the bag (%s)" % _cost_text(MEND)
		cb = func(): mend()
	elif complete() and fuel < TANK - 0.05 and (not riders.has(me) or station_of(me) == "stoker"):
		hold = "Fill the burner (lamp oil)"
		cb = func(): fill()
	if hold != "":
		_body.set_meta("on_hold", cb)
		_body.set_meta("hold_prompt", hold)
	else:
		if _body.has_meta("on_hold"):
			_body.remove_meta("on_hold")
		_body.set_meta("hold_prompt", "")


func set_lamp(_on: bool) -> void:
	pass   # its only lamp is the burner


## A lit burner by night: seen from far off, and over the deep it draws what a lit lamp draws.
func shows_light() -> bool:
	return burning and w.night


# ------------------------------------------------------------------ flying

func _physics_process(delta: float) -> void:
	if w.terrain == null:
		return
	var me := Net.me()
	if station_of(me) == "lookout":
		_look_out(delta)
	if riders.has(me) and int(riders[me]) == 0:
		_fly(delta)
		_send_t -= delta
		if _send_t <= 0.0:
			_send_t = 0.12
			w.shared("_w_boat_move", [id, global_position, yaw, speed, sail, fuel])
	elif not 0 in riders.values() and Net.authority() and _net_to.distance_to(global_position) < 0.05:
		_settle(delta)   # nobody at the helm: it comes down where it is (the host's to say)
	else:
		global_position = global_position.lerp(_net_to, minf(1.0, delta * 8.0))
		yaw = lerp_angle(yaw, _net_yaw, minf(1.0, delta * 8.0))
		burning = complete() and hp > 0.0 and fuel > 0.0 and aloft()
	rotation.y = yaw
	_show(delta)
	if riders.has(me) and hp <= 0.0 and not aloft() and w.player.vessel == self:
		# Down hard with the bag burnt out: everyone aboard is thrown clear
		w._leave_boat(self)
		w.hud.notify("The Rag-Bag comes down hard, its bag in rags. Patch it with cloth and tar.")
		w.damage_player(12.0, global_position)


## Nobody aboard: it sinks to the ground or the water where it is, and lies there.
func _settle(delta: float) -> void:
	var g := ground_y(global_position.x, global_position.z)
	if global_position.y > g + 0.01:
		global_position.y = maxf(g, global_position.y - DRY_SINK * delta)
		_net_to = global_position
		_send_t -= delta
		if _send_t <= 0.0:
			_send_t = 0.5
			w.shared("_w_boat_move", [id, global_position, yaw, 0.0, 0, fuel])
	burning = false


## The helm: [jump] gives it heat and it climbs, [soft] lets it down; forward and back crank the propeller;
## left and right turn it. The wind carries it.
func _fly(delta: float) -> void:
	var pl = w.player
	var free: bool = not pl.input_locked and not w.hud.pause_panel.visible
	var input := Vector2.ZERO
	if free:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var stoker := manned("stoker") > 0
	var up: bool = free and Input.is_action_pressed("jump")
	var down: bool = free and Input.is_action_pressed("soft")
	if free and complete() and "screw" in parts:
		if Input.is_action_just_pressed("move_forward"):
			sail = mini(2, sail + 1)
			w.hud.notify(["The propeller stops.", "You crank the propeller slowly.", "You crank the propeller hard."][sail])
		if Input.is_action_just_pressed("move_back"):
			sail = maxi(0, sail - 1)
			w.hud.notify(["The propeller stops.", "You crank the propeller slowly.", "You crank the propeller hard."][sail])
	var can_lift := complete() and hp > 0.0 and fuel > 0.0
	var climb := CLIMB if stoker else CLIMB_ALONE
	if up and can_lift:
		alt_want = minf(CEIL, maxf(alt_want, height()) + climb * delta)
	elif down:
		alt_want = maxf(0.0, alt_want - SINK * delta)
	elif not stoker and alt_want > 0.0:
		alt_want = maxf(0.0, alt_want - ALONE_SAG * delta)   # alone, it sags unless the helm keeps the burner going
	if not can_lift:
		alt_want = 0.0
	var x := global_position.x
	var z := global_position.z
	var g := ground_y(x, z)
	var h := global_position.y - g
	var storm: bool = w.get("weather") != null and w.weather != null and str(w.weather.kind) == "gale"
	# Up and down: the burner works to hold the height wanted; cold, it comes down slowly; burnt out, it falls
	var want_vy := clampf((g + alt_want - global_position.y) * 0.8, -SINK, climb)
	if hp <= 0.0:
		want_vy = -FALL
	elif fuel <= 0.0 or not complete():
		want_vy = -DRY_SINK
	if storm and h > AIRBORNE:
		want_vy -= GALE_SINK
	_vy = lerpf(_vy, want_vy, minf(1.0, delta * 2.0))
	burning = can_lift and (h > 0.6 or up)
	if burning:
		var burn := delta / FLASK_S * (1.0 if stoker else ALONE_BURN) * (1.4 if _vy > 0.5 else 1.0)
		fuel = maxf(0.0, fuel - burn)
		if fuel <= 0.0:
			_tell("dry", "The burner gutters out. The Rag-Bag comes down slowly.")
		elif fuel < 0.5:
			_tell("low", "The burner is nearly dry. Set down soon, or fill it.")
	# Along: with the wind once off the ground, and the propeller's push
	yaw -= input.x * TURN * delta
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var air := clampf((h - 0.6) / 5.0, 0.0, 1.0)
	var sea: WSea = w.sea
	var wind_v := Vector2.ZERO
	if sea:
		wind_v = Vector2(cos(sea.wind_ang), sin(sea.wind_ang)) * (0.3 + 0.7 * sea.wind)
	if storm and air > 0.0:
		wind_v = _toward_shore(delta) * 1.4
	var v := Vector3(wind_v.x, 0, wind_v.y) * WIND_SPEED * air
	var push: float = PROP[sail] if "screw" in parts and complete() else 0.0
	if air > 0.0 or on_water():
		v += f * push * (1.0 if air > 0.0 else 0.5)
	speed = Vector2(v.x, v.z).length()
	var next := global_position + v * delta
	var why := reach_why(w, next)
	if why != "":
		# Where the road has not opened the sea: the wind drives it back the way it came
		var back := -Vector2(next.x, next.z).normalized() * 3.0
		next = global_position + Vector3(back.x, 0, back.y) * delta
		if not _said.has("reach") or Time.get_ticks_msec() - int(_said.reach) > 12000:
			_said.reach = Time.get_ticks_msec()
			pushed += 1
			w.hud.notify(why)
	var gn := ground_y(next.x, next.z)
	var ny := global_position.y + _vy * delta
	if gn > ny - 0.05 and gn > g + 0.4 and (next - global_position).length() > 0.001:
		# The ground ahead stands higher than it can climb to: it stops against it, and a fast blow harms it
		if speed > SCRAPE:
			scraped += 1
			w.hurt_boat(self, 8.0 + speed)
			w.sfx("thud", -4, global_position)
			_tell("scrape", "The hull scrapes the hillside. Give it heat ([%s]) to clear the ground." % Game.key_text("jump"), 8000)
		next = global_position
		speed = 0.0
		gn = g
	ny = maxf(ny, gn)
	if ny <= gn + 0.01:
		_vy = maxf(_vy, 0.0)
	global_position = Vector3(next.x, ny, next.z)
	var down_now := not aloft()
	if down_now and not _was_down and w.player.vessel == self:
		w.hud.notify("The Rag-Bag sets down on the water." if on_water() else "The Rag-Bag sets down.")
		w.sfx("thud", -10, global_position, 0.7)
	_was_down = down_now


## A gale drives it toward the nearest shore: looked for in rings now and then, else toward the waste.
func _toward_shore(delta: float) -> Vector2:
	_shore_t -= delta
	if _shore_t > 0.0 and _shore_dir != Vector2.ZERO:
		return _shore_dir
	_shore_t = 3.0
	var p := global_position
	var best := -Vector2(p.x, p.z).normalized()
	for ring in range(1, 9):
		var r := ring * 50.0
		var found := false
		for k in 16:
			var a := TAU * k / 16.0
			if not w.terrain.is_water(p.x + cos(a) * r, p.z + sin(a) * r, -0.5):
				best = Vector2(cos(a), sin(a))
				found = true
				break
		if found:
			break
	_shore_dir = best
	if w.player.vessel == self:
		_tell("gale", "The gale has the bag. It drives you down and toward the shore.", 30000)
	return _shore_dir


## A word to those aboard, once in a while.
func _tell(key: String, text: String, every := 20000) -> void:
	if not riders.has(Net.me()):
		return
	if _said.has(key) and Time.get_ticks_msec() - int(_said[key]) < every:
		return
	_said[key] = Time.get_ticks_msec()
	w.hud.notify(text)


## Every machine: the flame, the glow, the propeller, a slow sway of the bag, the gauge and the sounds.
func _show(delta: float) -> void:
	if _flame:
		_flame.visible = burning
		_flame.scale = Vector3.ONE * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.02))
	if _glow:
		_glow.light_energy = lerpf(_glow.light_energy, 2.4 if burning else 0.0, minf(1.0, delta * 4.0))
	if _screw_n:
		_screw_n.rotation.z += [0.0, 6.0, 14.0][sail] * delta
	if _pennant:
		# The pennant streams aft and snaps about in the wind
		var tp := Time.get_ticks_msec() * 0.001
		_pennant.rotation.y = sin(tp * 5.0) * 0.25 + sin(tp * 11.0) * 0.08
	if _bag_n:
		var t := Time.get_ticks_msec() * 0.001
		_bag_n.rotation = Vector3(sin(t * 0.7) * 0.03, 0, sin(t * 0.5) * 0.04) if aloft() else Vector3.ZERO
		_bag_n.scale.y = 1.0 if hp > 0.0 else 0.35   # a burnt-out bag hangs slack over the hull
	if Net.dedicated:
		return
	var near: bool = w.player != null and w.player.global_position.distance_to(global_position) < 160.0
	if _roar and _roar.stream:
		var on := burning and near
		if on != _roar.playing:
			if on:
				_roar.play()
			else:
				_roar.stop()
	if _wind_snd and _wind_snd.stream:
		var on2: bool = riders.has(Net.me()) and aloft()
		if on2 != _wind_snd.playing:
			if on2:
				_wind_snd.play()
			else:
				_wind_snd.stop()
	if _gauge:
		_gauge.visible = riders.has(Net.me()) or (complete() and near and w.player.global_position.distance_to(global_position) < 12.0)
		if _gauge.visible:
			_gauge.text = gauge_text()


## What the gauge on the deck reads: the oil in the burner and how high it flies.
func gauge_text() -> String:
	if not complete():
		return "The Rag-Bag (%d of %d parts)" % [parts.size(), PARTS.size()]
	if hp <= 0.0:
		return "The Rag-Bag (the bag is torn)"
	var oil := "dry" if fuel <= 0.01 else "%.1f of %d flasks" % [fuel, int(TANK)]
	return "Oil: %s\n%d m up" % [oil, maxi(0, int(round(height())))] if riders.has(Net.me()) else "The Rag-Bag (oil: %s)" % oil


# ------------------------------------------------------------------ the world's side

## The hull from the pack, set down before the pilgrim: the Rag-Bag begins. One to a world.
static func set_down(world, item: String) -> bool:
	if item != PART_ITEM.hull:
		world.hud.notify("Fit it to the Rag-Bag: set its hull down first, then use the hull.")
		return false
	for b in world.boats.values():
		if b is WAirship and is_instance_valid(b):
			world.hud.notify("The fellowship has a Rag-Bag already. Fit the parts to it.")
			return false
	if world.player.mount != null or world.player.vessel != null:
		world.hud.notify("Get down first.")
		return false
	var at: Vector3 = world.player.global_position - world.player.global_transform.basis.z * 3.5
	at.y = maxf(world.terrain.height_at(at.x, at.z), WIsles.SEA_Y)
	if world.inv.take(item, 1) < 1:
		return false
	world.shared("_rq_air_new", [Net.me(), at, world.player.yaw + PI])
	world.sfx("carve", -6, at, 0.5)
	world.hud.notify("You set the hull down. Fit the bag, the rigging, the burner and the propeller to it, in that order.")
	return true


## What is kept of it beyond a boat's own: its parts and its oil.
func extra_data() -> Dictionary:
	return {"parts": parts.duplicate(), "fuel": snappedf(fuel, 0.01)}


func extra_set(d: Dictionary) -> void:
	var p: Array = []
	for k in d.get("parts", []):
		if str(k) in PARTS and not str(k) in p:
			p.append(str(k))
	parts = p
	fuel = clampf(float(d.get("fuel", 0.0)), 0.0, TANK)
	if is_inside_tree():
		_draw()
		_refresh_prompt()
