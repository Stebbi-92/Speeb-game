class_name WOpenSea
extends RefCounted
## The open Grey Sea between the four near isles and the Bell-Wound (0.37): what a crew meets out there.
## Sea events: now and then, while a crewed boat is out on that water, something happens near it: a ghost-light
## to run down before dawn, a whale pod to follow, a sinking boat whose folk want bringing to land, a storm-wreck's
## flotsam to haul in while the eels come for it. Which comes is rolled by the danger of the water.
## Sea rare places: the Drowned Bell-Buoy (rung by night for the drowned), the Sea-Stack Eyrie (kept by raven-masks)
## and the Ebb Chapel (up out of the sea at low water only), each with a short scene and a named find.
## And Ronja Greywake, who keeps the Grey Ferry moored out on the water, with her tale (ronja1 in WQuests.STORIES).
## Laid last of all, after the isles' own folk, by their own dice and with their own ids; the ground is not
## changed for them, so an older world gets them and keeps every place it had. The world's flags keep the rest:
## seadone_<rare> (its rite or guard done), seafind_<rare> (its find given), sea4_won_<kind> (events won, a count),
## sea4_castaways (folk pulled from the sea, not yet settled), sea4_vane (Ronja's vane: boats run a little faster).

# ------------------------------------------------------------------ the events

const EVERY := Vector2(1200.0, 1800.0)   ## seconds a crewed boat is out on this water between one sea event and the next
const LAST := 540.0                       ## a sea event left alone goes by after this long
const FROM_FIRES := 5                     ## the sea is open (the fifth fire): before that, rafts keep to the isles
const FAR_EDGE := 3500.0                  ## past this far out (or near a far isle) is the far sea, not this stretch
const KINDS := {
	"ghostlight": {"name": "A ghost-light", "say": "A pale light is running over the water, low, like a lamp carried on a deck. It will be gone at dawn",
		"color": Color(0.75, 0.95, 0.85, 0.22)},
	"whales": {"name": "A whale pod", "say": "Spouts on the water: a pod of grey whales is passing. Follow them and see where they go",
		"color": Color(0.7, 0.8, 0.9, 0.2)},
	"sinking": {"name": "A sinking boat", "say": "Shouting over the water: a boat is going down, and there are folk in the sea beside it",
		"color": Color(1.0, 0.6, 0.3, 0.24)},
	"flotsam": {"name": "A storm-wreck's flotsam", "say": "Crates and barrels are floating loose: a ship broke up in the last storm. Something is already at them",
		"color": Color(0.85, 0.75, 0.5, 0.22)},
}
## Which come on water of each danger, and how often: a ghost-light only by night, and only on the harder water.
const BY_TIER := {3: {"whales": 3, "sinking": 3, "flotsam": 2}, 4: {"ghostlight": 3, "whales": 1, "sinking": 2, "flotsam": 3}}
## What each gives every one near when it is won: [item, low, high], scaled by danger (WEvents.TIER_MULT).
const GIVES := {
	"ghostlight": [["ghost_wick", 1, 1], ["oil", 2, 4], ["fittings_fine", 1, 2], ["salt", 30, 50]],
	"whales": [["ambergris", 1, 2], ["meat", 2, 4], ["oil", 2, 3]],
	"sinking": [["coin", 3, 6], ["salt", 30, 60], ["fittings_fine", 1, 1]],
	"flotsam": [["scrap", 6, 12], ["cloth", 3, 6], ["rounds", 12, 24], ["oil", 1, 3], ["fittings_fine", 1, 2]],
}
const GHOST_SPEED := 7.0     ## it runs a little slower than a sloop (12) or a longboat (10.5)
const GHOST_CATCH := 18.0
const WHALE_SPEED := 4.0
const WHALE_NEAR := 70.0     ## within this of the pod, it counts as followed
const WHALE_FOLLOW := 60.0   ## seconds followed before they show you
const PULL_REACH := 16.0     ## a boat this near the castaways can take them aboard
const LANDFALL := 60.0       ## the castaways are set down this near a town, a dwelling, the ferry or a fire
const FLOTSAM_N := 5
const HAUL_REACH := 7.0
const CASTAWAYS := ["Hild", "Tam", "Orla", "Bram", "Sigrun", "Pell", "Ysa", "Corm", "Edda", "Lun"]

# ------------------------------------------------------------------ the rare places

## id -> {name, kind, find, story, and either guard (risen when one comes near; the find is in its chest once
## they are down) and wake, or rite: {night (only by dark) | tide (only at low water), item, n, prompt, want, done}}
const RARES := {
	"sea4_buoy": {"name": "The Drowned Bell-Buoy", "kind": "buoy", "find": "sea_bell_tongue",
		"story": "A bell-buoy out on open water, a long way from any rock it could warn of. The Lamp Fleet set it for their dead. Names are scratched into its float, hundreds, small. The bell is green and still.",
		"rite": {"night": true, "prompt": "Ring the bell for the drowned",
			"want": "The bell will not swing by day. The Fleet rang it at night, for those still out on the water.",
			"done": "The bell rings out over the dark water. Far off, under the sea, other bells answer, one after another, until the last one stops. A copper plate drops off the float into your hand: the first name the Fleet ever cut there."}},
	"sea4_eyrie": {"name": "The Sea-Stack Eyrie", "kind": "eyrie", "find": "sea_eagle_hood",
		"story": "A stack of black rock with an eyrie on its ledge, where the Lamp Fleet kept sea-eagles to carry word between the isles. The eagles are long gone. Something else roosts there now, and it wears their feathers.",
		"guard": ["raven_mask", "raven_mask", "draugr"], "wake": "Masked shapes drop from the ledges of the stack, feathers rattling. The eyrie's keepers will not give it up."},
	"sea4_chapel": {"name": "The Ebb Chapel", "kind": "chapel", "find": "sea_ebb_censer",
		"story": "A chapel on a skerry the sea took back. Twice a day the tide goes out and it stands up out of the water, dripping, its door open. The Fleet's widows came here at low water to burn oil for the ones who did not come home.",
		"rite": {"tide": true, "item": "oil", "n": 1, "prompt": "Fill and light the censer on the altar (1 Lamp Oil)",
			"want": "The censer on the altar is cold and full of sea.",
			"high": "The chapel is under the tide. Only its roof shows. Come back at low water.",
			"done": "The oil catches. Smoke goes up through the broken roof, and for a moment the whole chapel smells of lamps and not of the sea. The censer is warm in your hands, and empty, and yours."}},
}
const SKERRY := 11.0   ## a skerry's reach: nothing else stands this near

## Ronja Greywake's barge (WPlaces.PEOPLE.ronja, at "ferry"): where it is moored.
const FERRY := {"name": "The Grey Ferry", "blurb": "A broad ferry-barge moored on open water, a lamp at its stern. Ronja Greywake carries whoever pays, between the isles, as her family always has."}

var w
var spots := {}          ## rare id or "ferry" -> where it stands (Vector2), on the open water
var yaws := {}
var ev := {}             ## the sea event under way (every machine): {id, kind, pos, dir, left, node, ...}
var _next_id := 1
var _sea_t := 0.0        ## (host) seconds a crewed boat has been out on this water since the last event
var _next := 1500.0
var _was_night := false
var _risen := {}         ## (host) rare id -> its guard, while up
var _cong_t := 0.0       ## (host) the Ebb Chapel's congregation, for Ronja's tale
var _nodes := {}         ## rare id -> its node (every machine but the server)
var _chapel_up := -1     ## whether the chapel is shown up out of the water (1), down (0), or not yet set (-1)
var _told := {}
var _bell_t := 0.0
var _charted := false
var _castaways: Array = []   ## (every machine) the figures being brought to land


func _init(world) -> void:
	w = world


static func of(id: String) -> Dictionary:
	return RARES.get(id, {})


func placed() -> bool:
	return spots.has("ferry")


## Whether Ronja's tale can be told here: the ferry, the buoy and the chapel (with its chest) all found room.
func tale_ready() -> bool:
	return spots.has("ferry") and spots.has("sea4_buoy") and spots.has("sea4_chapel") and w.crates.has("sea4_chapel_0")


## Low water: twice a day, from eight to half past eleven, morning and evening.
static func low_tide(clock: float) -> bool:
	var h := fmod(clock, 12.0)
	return h >= 8.0 and h < 11.5


## The water this is all about: open sea, not on a near isle, short of the far sea, past the first rings.
func in_stretch(p: Vector3) -> bool:
	if not w.terrain.is_water(p.x, p.z, 4.0) or not w.terrain.isle_at(p.x, p.z, 1.3).is_empty():
		return false
	if not near_sea(Vector2(p.x, p.z)):
		return false
	return int(w.tier_at(p)) >= 3


## Short of the far sea: not too far out, and clear of the far isles' own water.
func near_sea(q: Vector2) -> bool:
	if q.length() > FAR_EDGE * WPlaces.K:
		return false
	for il in w.terrain.isles:
		if WIsles.far(il) and q.distance_to(Vector2(il.c)) < float(il.r) + 250.0:
			return false
	return true


# ------------------------------------------------------------------ where they stand

## Each rare place and the ferry on open water round the Bell-Wound's tower (or the Sunk Fen, in a world without
## it), on the way there from the near isles, each by its own dice: clear of every isle, lighthouse and each other.
func plan() -> void:
	spots.clear()
	var c := Vector2.INF
	if w.kraken and w.kraken.spot != Vector3.INF:
		c = Vector2(w.kraken.spot.x, w.kraken.spot.z)
	else:
		for il in w.terrain.isles:
			if str(il.key) == "fen":
				c = Vector2(il.c)
	if c == Vector2.INF:
		return
	for id in ["sea4_buoy", "sea4_eyrie", "sea4_chapel", "ferry"]:
		var r := RandomNumberGenerator.new()
		r.seed = int(w.world_seed) + 4417 + hash(id)
		var found = null
		for pass_i in 3:
			var lo: float = [350.0, 300.0, 220.0][pass_i]
			var hi: float = [1400.0, 2000.0, 2600.0][pass_i]
			for t in 400:
				var a := r.randf() * TAU
				var q := c + Vector2(cos(a), sin(a)) * r.randf_range(lo, hi)
				if _fits(q, c, pass_i):
					found = q
					break
			if found != null:
				break
		if found == null:
			continue
		spots[id] = found
		yaws[id] = r.randf() * TAU
		if id == "ferry":
			WPlaces.settle_at["ferry"] = found   # (only for where it is spoken of; no road knows it)
		else:
			WPlaces.ruin_at[id] = found


func _fits(q: Vector2, c: Vector2, pass_i: int) -> bool:
	if q.length() > FAR_EDGE * WPlaces.K - 150.0 or not near_sea(q) or maxf(absf(q.x), absf(q.y)) < WIsles.INLAND + 120.0:
		return false
	if not w.terrain.is_water(q.x, q.y, 8.0) or not w.terrain.isle_at(q.x, q.y, 1.6).is_empty():
		return false
	if pass_i < 2 and int(w.tier_at(Vector3(q.x, WIsles.SEA_Y, q.y))) < 3:
		return false
	if w.sea.open_water(Vector3(q.x, WIsles.SEA_Y, q.y), 90.0) < 45.0:
		return false
	if q.distance_to(c) < 220.0:
		return false   # the Bell-Wound's own water
	if w.lights and w.lights.houses.any(func(h): return Vector2(h.pos.x, h.pos.z).distance_to(q) < 260.0):
		return false
	if w.lights and w.lights.kelp != Vector3.INF and Vector2(w.lights.kelp.x, w.lights.kelp.z).distance_to(q) < WLights.KELP_R + 80.0:
		return false
	for k in spots:
		if (spots[k] as Vector2).distance_to(q) < 450.0:
			return false
	for id in ["fen_channel", "pier_hrafn"]:
		if WPlaces.ruin_at.has(id) and q.distance_to(WPlaces.ruin_at[id]) < 200.0:
			return false
	return true


# ------------------------------------------------------------------ how they look

func build() -> void:
	for id in spots:
		var g := Vector3((spots[id] as Vector2).x, WIsles.SEA_Y, (spots[id] as Vector2).y)
		var yaw: float = yaws[id]
		var n := Node3D.new()
		w.add_child(n)
		n.global_position = g
		n.rotation.y = yaw
		_nodes[id] = n
		var name: String = FERRY.name if id == "ferry" else str(RARES[id].name)
		match id:
			"sea4_buoy":
				_buoy(n)
			"sea4_eyrie":
				_skerry(n, 1.0)
				_eyrie(n)
			"sea4_chapel":
				_skerry(n, 0.8)
				_chapel(n)
			"ferry":
				_ferry(n, g, yaw)
		if not Net.dedicated:
			var lbl: Label3D = w.label3d(name, Vector3.ZERO, 0.8, Color(0.82, 0.86, 0.85), 0.0, true)
			lbl.reparent(n, false)
			lbl.position = Vector3(0, 7.0 if id != "sea4_eyrie" else 20.0, 0)
			lbl.visibility_range_end = 120.0
		# The chests, and where a rite is done
		var rd: Dictionary = of(id)
		if rd.has("guard") or id == "sea4_chapel":
			w._crate(id + "_0", n.to_global(Vector3(0, 0.1, -2.6) if id == "sea4_chapel" else Vector3(-3.0, 0.95, 2.0)), "shrine", yaw)
		if rd.has("rite"):
			var at: Vector3 = n.to_global(Vector3(0, 1.2, 0) if id == "sea4_buoy" else Vector3(0, 1.6, -4.2))
			var body := StaticBody3D.new()
			body.collision_layer = 16
			var cs := CollisionShape3D.new()
			var sp := SphereShape3D.new()
			sp.radius = 3.5 if id == "sea4_buoy" else 1.4
			cs.shape = sp
			body.add_child(cs)
			w.add_child(body)
			body.global_position = at
			var rid: String = id
			w.personal_interactable(body, str(rd.rite.prompt), func(): rite(rid), 0.6)
			n.set_meta("rite", body)
	refresh()


## Once the world's memory is in: each place as it was left.
func refresh() -> void:
	for id in RARES:
		if _nodes.has(id) and _nodes[id].has_meta("rite"):
			var body: StaticBody3D = _nodes[id].get_meta("rite")
			if w.flags.has("seadone_" + id):
				body.set_meta("prompt", "")
				_show_done(id)
	_chapel_up = -1


func _m(c: Color, rough := 0.9) -> StandardMaterial3D:
	return w.mat(c, rough)


## A low, wide skerry of dark rock, its top just clear of the sea, so a boat or a swimmer can come up onto it.
func _skerry(n: Node3D, s: float) -> void:
	var stone := _m(Color(0.2, 0.21, 0.2))
	w._add(n, w.cyl(Vector3.ZERO, SKERRY * s, 14.0, stone, true, SKERRY * s * 0.8, 11), Vector3(0, -7.0 + 0.5, 0))
	w._add(n, w.cyl(Vector3.ZERO, SKERRY * s * 1.25, 1.4, _m(Color(0.16, 0.18, 0.16)), true, SKERRY * s * 0.95, 11), Vector3(0, -0.6, 0))
	if Net.dedicated:
		return
	for k in 4:
		var a := TAU * k / 4.0 + 0.5
		WIsleLife.put(n, "pirate", ["rocks-a", "rocks-b", "rocks-c", "rocks-a"][k], Vector3(cos(a), 0, sin(a)) * SKERRY * s * 0.95 + Vector3(0, -0.2, 0), a, 1.6, false, Vector3.ZERO, null, 600.0)


## A bell-buoy: a float of rusted iron, a cage on it, and the bell in the cage.
func _buoy(n: Node3D) -> void:
	var red := _m(Color(0.42, 0.16, 0.12), 0.7)
	var iron := _m(Color(0.2, 0.22, 0.22), 0.6)
	w._add(n, w.cyl(Vector3.ZERO, 1.6, 1.6, red, true, 1.1, 14), Vector3(0, 0.1, 0))
	w._add(n, w.cyl(Vector3.ZERO, 1.2, 0.2, iron, false, -1.0, 14), Vector3(0, 1.0, 0))
	for k in 4:
		var a := TAU * k / 4.0
		var bar: MeshInstance3D = w._add(n, w.box(Vector3.ZERO, Vector3(0.1, 2.4, 0.1), iron, false), Vector3(cos(a) * 0.8, 2.2, sin(a) * 0.8))
		bar.rotation.z = 0.12 * cos(a)
	w._add(n, w.cyl(Vector3.ZERO, 0.6, 0.1, iron, false, -1.0, 10), Vector3(0, 3.4, 0))
	var bronze := _m(Color(0.35, 0.45, 0.35), 0.5)
	n.set_meta("bell", w._add(n, w.cyl(Vector3.ZERO, 0.55, 0.8, bronze, false, 0.25, 12), Vector3(0, 2.9, 0)))


## The stack, black and streaked white, with its eyrie on a ledge at its foot: sticks, bones, feathers.
func _eyrie(n: Node3D) -> void:
	var dark := _m(Color(0.14, 0.14, 0.15))
	w._add(n, w.cyl(Vector3.ZERO, 3.4, 18.0, dark, true, 1.8, 9), Vector3(4.0, 9.0, -2.0))
	w._add(n, w.cyl(Vector3.ZERO, 2.0, 6.0, dark, true, 1.0, 7), Vector3(-5.5, 3.0, -4.0))
	if Net.dedicated:
		return
	var streak := _m(Color(0.85, 0.84, 0.8))
	w._add(n, w.box(Vector3.ZERO, Vector3(0.6, 9.0, 0.1), streak, false), Vector3(4.3, 12.0, 1.3))
	var nest := _m(Color(0.3, 0.24, 0.16))
	w._add(n, w.cyl(Vector3.ZERO, 3.0, 0.7, nest, false, 2.4, 12), Vector3(-2.5, 0.6, 1.8))
	var rr := RandomNumberGenerator.new()
	rr.seed = int(w.world_seed) + 51
	for k in 14:
		var a := rr.randf() * TAU
		var stick: MeshInstance3D = w._add(n, w.box(Vector3.ZERO, Vector3(0.08, 0.08, rr.randf_range(1.2, 2.4)), nest, false), Vector3(-2.5 + cos(a) * 2.4, 0.95, 1.8 + sin(a) * 2.4))
		stick.rotation.y = a + PI * 0.5 + rr.randf_range(-0.4, 0.4)
	w._bones(n, Vector3(-1.6, 0.95, 2.6), rr)
	WIsleLife.put(n, "grave", "lantern-candle", Vector3(1.0, 0.1, 3.4), 0.0, 1.4, false, Vector3.ZERO, null, 400.0)


## A small stone chapel, roof half gone, an altar with a censer; it is drawn down under the sea at high water.
func _chapel(n: Node3D) -> void:
	var body := Node3D.new()
	n.add_child(body)
	n.set_meta("chapel", body)
	var stone := _m(Color(0.42, 0.42, 0.38))
	var weed := _m(Color(0.22, 0.3, 0.18))
	for side in [-1.0, 1.0]:
		w._add(body, w.box(Vector3.ZERO, Vector3(0.6, 3.6, 9.0), stone, true), Vector3(side * 3.0, 1.8, -1.0))
		w._add(body, w.box(Vector3.ZERO, Vector3(0.62, 0.8, 9.0), weed, false), Vector3(side * 3.0, 0.4, -1.0))
	w._add(body, w.box(Vector3.ZERO, Vector3(6.6, 3.6, 0.6), stone, true), Vector3(0, 1.8, -5.6))
	for side in [-1.0, 1.0]:
		w._add(body, w.box(Vector3.ZERO, Vector3(2.0, 3.6, 0.6), stone, true), Vector3(side * 2.2, 1.8, 3.6))
	# The roof: one side still on, the other open to the sky
	w._add(body, w.box(Vector3.ZERO, Vector3(3.8, 0.3, 9.6), _m(Color(0.25, 0.23, 0.22)), false, Vector3(0, 0, 32)), Vector3(-1.6, 4.4, -1.0))
	w._add(body, w.box(Vector3.ZERO, Vector3(1.2, 1.0, 0.8), stone, true), Vector3(0, 0.5, -4.4))
	if not Net.dedicated:
		WIsleLife.put(body, "grave", "candle-multiple", Vector3(-0.4, 1.0, -4.4), 0.0, 1.2, false, Vector3.ZERO, null, 400.0)
		WIsleLife.put(body, "grave", "detail-bowl", Vector3(0.0, 1.0, -4.2), 0.0, 1.6, false, Vector3.ZERO, null, 400.0)
		for k in 3:
			WIsleLife.put(body, "grave", "bench-damaged", Vector3(k % 2 * 1.6 - 0.8, 0.0, -1.5 + k * 1.6), PI, 1.6, false, Vector3.ZERO, null, 400.0)


## The Grey Ferry: a broad barge on the water, a deckhouse, a stern lamp, Ronja on her deck.
func _ferry(n: Node3D, g: Vector3, yaw: float) -> void:
	var wood := _m(Color(0.3, 0.24, 0.18))
	var dark := _m(Color(0.2, 0.16, 0.12))
	w._add(n, w.box(Vector3.ZERO, Vector3(5.0, 1.6, 13.0), dark, true), Vector3(0, -0.3, 0))
	w._add(n, w.box(Vector3.ZERO, Vector3(5.2, 0.15, 13.2), wood, true), Vector3(0, 0.55, 0))
	w._add(n, w.box(Vector3.ZERO, Vector3(3.0, 2.2, 3.2), wood, true), Vector3(0, 1.7, -4.0))
	w._add(n, w.box(Vector3.ZERO, Vector3(3.4, 0.15, 3.6), _m(Color(0.35, 0.36, 0.34)), false), Vector3(0, 2.85, -4.0))
	if not Net.dedicated:
		WIsleLife.put(n, "pirate", "mast", Vector3(0, 0.6, 1.5), 0.0, 1.1, false, Vector3.ZERO, null, 700.0)
		for k in 3:
			WIsleLife.put(n, "pirate", ["barrel", "crate", "barrel"][k], Vector3(-1.6 + k * 0.4, 0.6, 3.5 + k * 0.9), k * 1.3, 0.9, false, Vector3.ZERO, null, 400.0)
		WIsleLife.put(n, "grave", "lantern-glass", Vector3(1.8, 0.6, 5.8), 0.0, 1.4, false, Vector3.ZERO, null, 600.0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.45)
		l.light_energy = 1.4
		l.omni_range = 12.0
		n.add_child(l)
		l.position = Vector3(1.8, 2.4, 5.8)
		# The mooring: a line down to a float off the bow
		var buoy: MeshInstance3D = w._add(n, w.cyl(Vector3.ZERO, 0.5, 0.6, _m(Color(0.5, 0.45, 0.3)), false, -1.0, 10), Vector3(0, 0.1, -12.0))
		buoy.name = "Mooring"
	for pid in WPlaces.PEOPLE:
		if str(WPlaces.PEOPLE[pid].at) != "ferry":
			continue
		var p: Vector3 = n.to_global(Vector3(-1.0, 0.65, 0.5))
		w.town_people._person(pid, p, yaw + PI)


# ------------------------------------------------------------------ the rites, the guard, the find

## Someone at a rare place's rite (every machine, as asked): the hour, the tide and the thing laid down.
func rite(id: String) -> void:
	var rd := of(id)
	if rd.is_empty() or not rd.has("rite"):
		return
	var rt: Dictionary = rd.rite
	if w.flags.has("seadone_" + id):
		w.hud.notify("That was done here already.")
		return
	if rt.get("night", false) and not w.night:
		w.hud.notify(str(rt.want))
		return
	if rt.get("tide", false) and not low_tide(w.clock):
		w.hud.notify(str(rt.high))
		return
	if rt.has("item"):
		if w.inv.count(str(rt.item)) < int(rt.n):
			w.hud.notify("%s\nIt wants %d %s." % [str(rt.want), int(rt.n), Items.iname(str(rt.item))])
			return
		w.inv.take(str(rt.item), int(rt.n))
	w.shared("_rq_sea4", [Net.me(), "rite", [id]])


## Host: a rite done, once for the world; whoever did it is given the find.
func host_rite(by: int, id: String) -> void:
	if not RARES.has(id) or w.flags.has("seadone_" + id) or not RARES[id].has("rite"):
		return
	w.shared("_w_sea4", ["done", [id, by]])
	Net.call_peer(by, "_w_give", [[[str(RARES[id].find), 1]]])
	Net.call_peer(by, "_w_rare_find", [str(RARES[id].find)])


func _done(id: String, by: int) -> void:
	w.flags["seadone_" + id] = true
	if RARES.has(id) and RARES[id].has("rite"):
		w.flags["seafind_" + id] = true
	if _nodes.has(id) and _nodes[id].has_meta("rite"):
		(_nodes[id].get_meta("rite") as Node).set_meta("prompt", "")
	_show_done(id)
	if Net.dedicated or w.player == null or not spots.has(id):
		return
	var g := _at3(id)
	if w.player.global_position.distance_to(g) < 120.0:
		var rd := of(id)
		w.hud.notify(str(rd.rite.done) if rd.has("rite") else "The eyrie is quiet. Its keepers' chest is open to you.")
	if by == Net.me() or w.player.global_position.distance_to(g) < 120.0:
		w.award("ruin", 1.0)
	w.autosave_soon(2.0)


## A rite done shows: the buoy's bell lit green, smoke going up from the chapel.
func _show_done(id: String) -> void:
	if Net.dedicated or not _nodes.has(id) or _told.has("shown_" + id):
		return
	_told["shown_" + id] = true
	var n: Node3D = _nodes[id]
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 1.0, 0.8) if id == "sea4_buoy" else Color(1.0, 0.8, 0.5)
	l.light_energy = 1.3
	l.omni_range = 9.0
	n.add_child(l)
	l.position = Vector3(0, 3.0, 0) if id == "sea4_buoy" else Vector3(0, 2.0, -4.2)
	if id == "sea4_chapel" and n.has_meta("chapel"):
		WDress.steam(n.get_meta("chapel"), Vector3(0, 1.4, -4.2), 0.6, 6)


func _at3(id: String) -> Vector3:
	var q: Vector2 = spots.get(id, Vector2.ZERO)
	return Vector3(q.x, WIsles.SEA_Y, q.y)


## The named find in a sea rare's chest (crate id) once its guard is down; "" for any other, or once given.
func chest_find(crate_id: String) -> String:
	if not crate_id.begins_with("sea4_") or not crate_id.ends_with("_0"):
		return ""
	var id := crate_id.trim_suffix("_0")
	var rd := of(id)
	if rd.is_empty() or not rd.has("guard") or not w.flags.has("seadone_" + id) or w.flags.has("seafind_" + id):
		return ""
	return str(rd.find)


## Host: the eyrie's keepers drop down when one comes near; all down, the eyrie is done.
func _guard_host() -> void:
	for id in RARES:
		var rd: Dictionary = RARES[id]
		if not rd.has("guard") or not spots.has(id) or w.flags.has("seadone_" + id):
			continue
		var g := _at3(id)
		if _risen.has(id):
			var alive: Array = (_risen[id] as Array).filter(func(e): return is_instance_valid(e) and e.is_alive())
			if alive.is_empty():
				_risen.erase(id)
				w.shared("_w_sea4", ["done", [id, -1]])
			elif not w.targets().any(func(t): return (t as Node3D).global_position.distance_to(g) < 220.0):
				for e in alive:
					e.die(false)   # no one stayed: they go back up to the ledges
				_risen.erase(id)
			continue
		if not w.targets().any(func(t): return (t as Node3D).global_position.distance_to(g) < 45.0):
			continue
		var up: Array = []
		for k in (rd.guard as Array).size():
			var a := TAU * k / 3.0 + 0.4
			var at: Vector3 = g + Vector3(cos(a) * 5.0, 1.6, sin(a) * 5.0)
			if _nodes.has(id):
				at = (_nodes[id] as Node3D).to_global(Vector3(-3.0 + cos(a) * 3.0, 1.6, 3.5 + sin(a) * 3.0))   # clear of the stack
			var e = w.spawn_at(str(rd.guard[k]), at)
			if e:
				e.set_meta("raid", true)
				up.append(e)
		if not up.is_empty():
			_risen[id] = up
			w.shared("_w_sea4", ["wake", [id]])


# ------------------------------------------------------------------ the host's watch

func host_tick(delta: float) -> void:
	if not Net.authority() or not w.ready_world:
		return
	_dawn_watch()
	_guard_host()
	_tale_host(delta)
	if not ev.is_empty():
		_ev_host(delta)
		return
	if w.most_lit() < FROM_FIRES:
		return
	var b = _boat_out()
	if b == null:
		return
	_sea_t += delta
	if _sea_t >= _next:
		_sea_t = 0.0
		_next = randf_range(EVERY.x, EVERY.y)
		start_near(b.global_position)


## A crewed boat out on this water, if any.
func _boat_out():
	for b in w.boats.values():
		if is_instance_valid(b) and not b.riders.is_empty() and in_stretch(b.global_position):
			return b
	return null


## Which kind comes here: by the water's danger, and the hour.
func roll_kind(p: Vector3, night: bool, rr: RandomNumberGenerator = null) -> String:
	var r := rr if rr != null else RandomNumberGenerator.new()
	if rr == null:
		r.randomize()
	var t := clampi(int(w.tier_at(p)), 3, 4)
	var table: Dictionary = BY_TIER[t].duplicate()
	if not night:
		table.erase("ghostlight")
	var total := 0
	for k in table:
		total += int(table[k])
	var x := r.randi_range(1, total)
	for k in table:
		x -= int(table[k])
		if x <= 0:
			return str(k)
	return str(table.keys()[0])


## Host: a sea event starts a way off from a boat, on open water.
func start_near(from: Vector3, kind := "") -> bool:
	if kind == "":
		kind = roll_kind(from, w.night)
	for tries in 40:
		var a := randf() * TAU
		var d := randf_range(140.0, 240.0)
		var q := Vector3(from.x + cos(a) * d, WIsles.SEA_Y, from.z + sin(a) * d)
		if not w.terrain.is_water(q.x, q.z, 6.0) or not w.terrain.isle_at(q.x, q.z, 1.4).is_empty():
			continue
		var away := Vector3(q.x - from.x, 0, q.z - from.z).normalized()
		var id := _next_id
		w.shared("_w_sea4", ["start", [id, kind, q, away, CASTAWAYS[randi() % CASTAWAYS.size()]]])
		if ev.is_empty():
			return false
		ev.foes = []
		if kind == "flotsam":
			for k in WCrowd.scale(w, randi_range(2, 3)):
				var b := randf() * TAU
				var e = w.spawn_at("weed_eel", q + Vector3(cos(b), 0, sin(b)) * randf_range(10.0, 18.0) + Vector3(0, 0.3, 0))
				if e:
					e.set_meta("raid", true)
					ev.foes.append(e)
		return true
	return false


## Host, each second: the ghost-light runs, the whales swim on, the castaways are carried, the flotsam hauled.
func _ev_host(delta: float) -> void:
	ev.left = float(ev.left) - delta
	var id := int(ev.id)
	if float(ev.left) <= 0.0 or (ev.kind == "ghostlight" and not w.night):
		w.shared("_w_sea4", ["end", [id, false, -1]])
		return
	match str(ev.kind):
		"ghostlight", "whales":
			var sp := GHOST_SPEED if ev.kind == "ghostlight" else WHALE_SPEED
			var dir: Vector3 = ev.dir
			var p: Vector3 = ev.pos
			for k in 8:
				var nx := p + dir * sp * 4.0
				if w.terrain.is_water(nx.x, nx.z, 6.0) and w.terrain.isle_at(nx.x, nx.z, 1.3).is_empty():
					break
				dir = dir.rotated(Vector3.UP, 0.7 if k % 2 == 0 else -1.4)
			p += dir * sp * delta
			ev.dir = dir
			w.shared("_w_sea4", ["move", [id, p, dir]])
			if ev.kind == "ghostlight":
				if w.targets().any(func(t): return Vector2((t as Node3D).global_position.x - p.x, (t as Node3D).global_position.z - p.z).length() < GHOST_CATCH):
					w.shared("_w_sea4", ["end", [id, true, -1]])
			else:
				if w.targets().any(func(t): return (t as Node3D).global_position.distance_to(p) < WHALE_NEAR):
					ev.followed = float(ev.get("followed", 0.0)) + delta
				if float(ev.get("followed", 0.0)) >= WHALE_FOLLOW:
					w.shared("_w_sea4", ["end", [id, true, -1]])
		"sinking":
			var bid := int(ev.get("bid", -1))
			if bid < 0:
				return
			var b = w.boats.get(bid)
			if b == null or not is_instance_valid(b):
				w.shared("_w_sea4", ["end", [id, false, -2]])   # the boat that carried them went down
				return
			if landfall(b.global_position):
				w.shared("_w_sea4", ["end", [id, true, int(ev.by)]])
		"flotsam":
			var left := 0
			for t in ev.taken:
				if not t:
					left += 1
			if left == 0:
				w.shared("_w_sea4", ["end", [id, true, -1]])


## Where castaways may be set down: a town, one of the near isles' dwellings, the Grey Ferry, or a fire of yours.
func landfall(p: Vector3) -> bool:
	if w.settlement_at(p, LANDFALL) != "":
		return true
	if w.isle_folk:
		for k in w.isle_folk.at:
			if Vector2(p.x, p.z).distance_to(w.isle_folk.at[k]) < LANDFALL + 20.0:
				return true
	if spots.has("ferry") and Vector2(p.x, p.z).distance_to(spots.ferry) < LANDFALL:
		return true
	return int(w.base_at(p, LANDFALL, true)) >= 0


## Host: a request (pull the castaways aboard, haul a crate, a rite).
func host_rq(by: int, what: String, args: Array) -> void:
	if not Net.authority():
		return
	match what:
		"rite":
			host_rite(by, str(args[0]))
		"pull":
			if ev.is_empty() or ev.kind != "sinking" or int(ev.id) != int(args[0]) or int(ev.get("bid", -1)) >= 0:
				return
			for bid in w.boats:
				var b = w.boats[bid]
				if is_instance_valid(b) and b.riders.has(by) and b.global_position.distance_to(ev.pos) < PULL_REACH + 6.0:
					ev.left = maxf(float(ev.left), LAST * 2.0)   # time enough to bring them in
					w.shared("_w_sea4", ["aboard", [int(ev.id), by, int(bid)]])
					return
		"haul":
			if ev.is_empty() or ev.kind != "flotsam" or int(ev.id) != int(args[0]):
				return
			var k := int(args[1])
			if k < 0 or k >= (ev.taken as Array).size() or ev.taken[k]:
				return
			w.shared("_w_sea4", ["haul", [int(ev.id), k, by]])


## Host: at dawn, castaways brought to land may come to a fire of yours with room, one at a time.
func _dawn_watch() -> void:
	var dawn: bool = _was_night and not w.night
	_was_night = w.night
	if not dawn or int(w.flags.get("sea4_castaways", 0)) <= 0 or w.settlers == null:
		return
	for pid in w.pieces.keys():
		if w.settlers.room_at(pid):
			var job: String = WSettlers.JOBS.keys()[randi() % WSettlers.JOBS.size()]
			var wl: Array = WSettlers.WANTS[job]
			var nm: String = str(w.flags.get("sea4_castaway_name", CASTAWAYS[randi() % CASTAWAYS.size()]))
			w.shared("_w_sea4", ["settle", [nm]])
			w.shared("_w_settler", [{"id": w.settlers._next, "fire": pid, "job": job, "name": nm, "seed": randi(), "want": wl[randi() % wl.size()]}])
			return


# ------------------------------------------------------------------ Ronja's tale: the Ebb Chapel's congregation

## Host: while Ronja's tale wants Ansel's horn from the chapel, his drowned crew come up at low water for whoever is there.
func _tale_host(delta: float) -> void:
	_cong_t -= delta
	if _cong_t > 0.0 or w.quests == null or not spots.has("sea4_chapel") or not low_tide(w.clock):
		return
	var want := false
	for q in w.quests.active():
		var s: Dictionary = w.quests.step_of(q)
		if s.get("t", "") == "recover" and str(s.get("crate", "")) == "sea4_chapel_0":
			want = true
	if not want:
		return
	var g := _at3("sea4_chapel")
	if not w.targets().any(func(t): return (t as Node3D).global_position.distance_to(g) < 50.0):
		return
	_cong_t = 45.0
	var near: int = w.enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("ebb")).size()
	if near >= 4:
		return
	for k in WCrowd.scale(w, 3):
		var a := randf() * TAU
		var e = w.spawn_at(["drowned", "kelp_drowner", "drowned"][k % 3], g + Vector3(cos(a) * 6.0, 1.4, sin(a) * 6.0))
		if e:
			e.set_meta("raid", true)
			e.set_meta("ebb", true)
	w.shared("_w_note", ["Ansel's crew come up out of the water and sit down at the benches. They do not want his horn moved."])


# ------------------------------------------------------------------ everyone: what the host says

func on_shared(what: String, args: Array) -> void:
	match what:
		"start":
			_start(int(args[0]), str(args[1]), args[2], args[3], str(args[4]))
		"move":
			if not ev.is_empty() and int(ev.id) == int(args[0]):
				ev.pos = args[1]
				ev.dir = args[2]
		"aboard":
			if not ev.is_empty() and int(ev.id) == int(args[0]):
				ev.by = int(args[1])
				ev.bid = int(args[2])
				ev.left = maxf(float(ev.left), LAST * 2.0)
				if is_instance_valid(ev.node) and ev.node.has_meta("area"):
					(ev.node.get_meta("area") as Node).set_meta("prompt", "")
				if is_instance_valid(ev.node):
					for c in (ev.node as Node3D).get_children():
						if not c is Figure and c is Node3D:
							(c as Node3D).visible = false   # the wreck and its column stay behind; the folk come along
				if not Net.dedicated and w.player.global_position.distance_to(ev.pos) < 150.0:
					w.hud.notify("%s and the others are pulled aboard, coughing up the sea. Bring them to land: a town, a dwelling, the Grey Ferry or your own fire." % str(ev.who))
		"haul":
			if not ev.is_empty() and int(ev.id) == int(args[0]):
				var k := int(args[1])
				ev.taken[k] = true
				var crates: Array = ev.get("crates", [])
				if k < crates.size() and is_instance_valid(crates[k]):
					(crates[k] as Node3D).queue_free()
				if int(args[2]) == Net.me():
					var left: int = (ev.taken as Array).filter(func(x): return not x).size()
					w.hud.notify("Hauled aboard. %d left in the water." % left if left > 0 else "The last of it is aboard.")
		"end":
			_end(int(args[0]), bool(args[1]), int(args[2]))
		"done":
			_done(str(args[0]), int(args[1]))
		"wake":
			if not Net.dedicated and w.player.global_position.distance_to(_at3(str(args[0]))) < 160.0:
				w.hud.notify(str(RARES[str(args[0])].wake))
				w.sfx("horror_deep", -4, _at3(str(args[0])), 0.8)
		"settle":
			w.flags["sea4_castaways"] = maxi(0, int(w.flags.get("sea4_castaways", 0)) - 1)
			w.flags.erase("sea4_castaway_name")
			if not Net.dedicated:
				w.hud.notify("%s, whom you pulled out of the Grey Sea, has come to your fire to stay." % str(args[0]))


func _start(id: int, kind: String, p: Vector3, dir: Vector3, who: String) -> void:
	if not KINDS.has(kind) or (not ev.is_empty() and int(ev.id) == id):
		return
	if not ev.is_empty():
		_clear()
	_next_id = maxi(_next_id, id + 1)
	ev = {"id": id, "kind": kind, "pos": p, "dir": dir, "left": LAST, "who": who, "by": -1, "bid": -1, "followed": 0.0}
	if kind == "flotsam":
		ev.taken = []
		for k in FLOTSAM_N:
			ev.taken.append(false)
	var n := Node3D.new()
	w.add_child(n)
	n.global_position = p
	ev.node = n
	if not Net.dedicated:
		var col: MeshInstance3D = Wasteland.landmark_column(KINDS[kind].color, 160.0, 0.7)
		col.position = Vector3(0, 80, 0)
		n.add_child(col)
	match kind:
		"ghostlight":
			_ghost(n)
		"whales":
			_whales(n)
		"sinking":
			_sinking(n, id)
		"flotsam":
			_flotsam(n, id)
	if not Net.dedicated and w.player:
		var me: Vector3 = w.player.global_position
		w.hud.notify("%s, %d m %s." % [KINDS[kind].say, int(Vector2(p.x - me.x, p.z - me.z).length()), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(p.x, p.z))])
		w.sfx("bell", -10, null, 0.9)


func _ghost(n: Node3D) -> void:
	if Net.dedicated:
		return
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.7, 0.85, 0.8, 0.55)
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.emission_enabled = true
	pale.emission = Color(0.55, 0.9, 0.75)
	pale.emission_energy_multiplier = 1.2
	WIsleLife.put(n, "pirate", "ship-ghost", Vector3(0, -0.8, 0), 0.0, 0.7, false, Vector3.ZERO, pale, 900.0)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 1.0, 0.8)
	l.light_energy = 2.5
	l.omni_range = 30.0
	n.add_child(l)
	l.position = Vector3(0, 5.0, 0)


func _whales(n: Node3D) -> void:
	if Net.dedicated:
		return
	var grey: StandardMaterial3D = w.mat(Color(0.26, 0.29, 0.31), 0.5)
	for k in 3:
		var body: MeshInstance3D = w._add(n, w.sphere(Vector3.ZERO, 2.2, grey, false, 0.45), Vector3((k - 1) * 9.0, -0.6, (k % 2) * 7.0))
		body.scale = Vector3(1.0, 1.0, 3.4)
		body.set_meta("phase", k * 1.7)
		var fluke: MeshInstance3D = w._add(body, w.box(Vector3.ZERO, Vector3(2.6, 0.2, 0.8), grey, false), Vector3(0, 0.2, -0.95))
		fluke.scale = Vector3(1.0, 1.0, 0.3)


func _sinking(n: Node3D, id: int) -> void:
	if not Net.dedicated:
		WIsleLife.put(n, "pirate", "boat-row-large", Vector3(0, -0.9, 0), 0.4, 1.3, false, Vector3(0.3, 0, 0.5), null, 700.0)
		var r := RandomNumberGenerator.new()
		r.seed = id * 77
		for k in 3:
			var fig := Figure.new().setup(Figure.townsman(r.randi(), ""))
			fig.arms_forward = true
			n.add_child(fig)
			fig.position = Vector3(-3.0 + k * 2.4, -1.3, 3.0 + r.randf_range(-1.0, 1.0))
	var eid := id
	var a: Area3D = w.interact_area(n.global_position + Vector3(0, 0.5, 0), PULL_REACH, "Pull them aboard", func():
		if w.player.vessel == null:
			w.hud.notify("You cannot carry them swimming. Bring a boat alongside.")
			return
		w.shared("_rq_sea4", [Net.me(), "pull", [eid]]), 0.5, false)
	n.set_meta("area", a)


func _flotsam(n: Node3D, id: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = id * 91
	var crates: Array = []
	for k in FLOTSAM_N:
		var a := TAU * k / FLOTSAM_N + r.randf_range(-0.4, 0.4)
		var off := Vector3(cos(a), 0, sin(a)) * r.randf_range(6.0, 20.0)
		var c := Node3D.new()
		n.add_child(c)
		c.position = off + Vector3(0, -0.3, 0)
		if not Net.dedicated:
			WIsleLife.put(c, "pirate", ["crate", "barrel", "crate-bottles", "barrel", "chest"][k], Vector3.ZERO, r.randf() * TAU, 1.1, false, Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3)), null, 500.0)
		var eid := id
		var kk := k
		var ar: Area3D = w.interact_area(Vector3.ZERO, HAUL_REACH, "Haul it aboard", func(): w.shared("_rq_sea4", [Net.me(), "haul", [eid, kk]]), 0.4, false)
		ar.reparent(c, false)
		ar.position = Vector3(0, 0.6, 0)
		crates.append(c)
	ev.crates = crates


## Everyone: it is won (or it went by). Those near when it was won share what it gives.
func _end(id: int, won: bool, by: int) -> void:
	if ev.is_empty() or int(ev.id) != id:
		return
	var e := ev
	_clear()
	var kind: String = e.kind
	if won:
		var key := "sea4_won_" + kind
		w.flags[key] = int(w.flags.get(key, 0)) + 1
		if kind == "sinking":
			w.flags["sea4_castaways"] = int(w.flags.get("sea4_castaways", 0)) + 1
			w.flags["sea4_castaway_name"] = str(e.who)
	if Net.dedicated or w.player == null:
		return
	var p: Vector3 = e.pos
	if kind == "sinking" and int(e.get("bid", -1)) >= 0 and w.boats.has(int(e.bid)) and is_instance_valid(w.boats[int(e.bid)]):
		p = w.boats[int(e.bid)].global_position
	var near: bool = w.player.global_position.distance_to(p) < 120.0 or by == Net.me()
	if not won:
		if near or w.player.global_position.distance_to(e.pos) < 300.0:
			match kind:
				"ghostlight":
					w.hud.notify("The ghost-light thins and goes out. Whatever carried it has gone back under.")
				"whales":
					w.hud.notify("The whales sound, one after another, and do not come up again.")
				"sinking":
					w.hud.notify("No one came. The boat is gone, and the folk with it." if by != -2 else "The castaways went into the sea with your boat.")
				_:
					w.hud.notify("The flotsam drifts apart and sinks.")
		return
	if not near:
		return
	w.give(gives_for(kind, int(w.tier_at(p))))
	w.award("quest", 0.6)
	w.sfx("jingle_find", -6)
	match kind:
		"ghostlight":
			w.hud.say("You come up alongside it, and there is nothing there: a lamp on a plank, still lit, and a smell of old oil. The wick comes away in your fingers and does not go out.", 6.0)
		"whales":
			w.hud.say("The whales lead you to a slick of grey on the water, and sound. Floating in it, waxy lumps that smell of the sea and of something sweeter. The traders pay well for it.", 6.0)
		"sinking":
			w.hud.say("You set %s and the others down. They have nothing, and they give you what they have. %s says that if you have a fire with a spare bed, they would sooner sit by it than by the sea." % [str(e.who), str(e.who)], 7.0)
		"flotsam":
			w.hud.say("The last crate is aboard. The eels lose interest, and the sea is empty again.", 5.0)
	if int(w.flags.get("sea4_won_" + kind, 0)) == 1:
		w.hud.title_card("The open sea", str(KINDS[kind].name))
	w.autosave_soon(3.0)


func _clear() -> void:
	if ev.is_empty():
		return
	if is_instance_valid(ev.get("node")):
		var n: Node3D = ev.node
		if n.has_meta("area") and is_instance_valid(n.get_meta("area")):
			(n.get_meta("area") as Node).queue_free()
		n.queue_free()
	for f in ev.get("foes", []):
		if is_instance_valid(f) and f.is_alive():
			f.die(false)
	ev = {}


## What a sea event gives one pilgrim, scaled to the danger where it was won.
static func gives_for(kind: String, tier: int, rng: RandomNumberGenerator = null) -> Array:
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var k: float = WEvents.TIER_MULT[clampi(tier, 1, 5)]
	var out: Array = []
	for g in GIVES.get(kind, []):
		var item := str(g[0])
		if not Items.DB.has(item):
			continue
		var n := r.randi_range(int(g[1]), int(g[2]))
		if n <= 0:
			continue
		if item.begins_with("fittings_") or item in ["ghost_wick", "ambergris"]:
			n = maxi(n, int(round(n * (1.0 + (k - 1.0) * 0.5))))
		else:
			n = maxi(1, int(round(n * k)))
		out.append([item, n])
	return out


# ------------------------------------------------------------------ every machine, now and then

func local_tick(delta: float) -> void:
	if w.player == null or Net.dedicated:
		return
	var me: Vector3 = w.player.global_position
	# The sea event under way: the ghost and the whales move, the castaways ride with whoever pulled them in
	if not ev.is_empty() and is_instance_valid(ev.get("node")):
		var n: Node3D = ev.node
		if ev.kind in ["ghostlight", "whales"]:
			var to: Vector3 = ev.pos
			n.global_position = n.global_position.lerp(to, minf(1.0, delta * 2.0))
			var d: Vector3 = ev.dir
			if d.length() > 0.1:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), minf(1.0, delta * 1.5))
			if ev.kind == "whales":
				var t := Time.get_ticks_msec() / 1000.0
				for c in n.get_children():
					if c.has_meta("phase"):
						(c as Node3D).position.y = -1.6 + sin(t * 0.6 + float(c.get_meta("phase"))) * 1.3
		elif ev.kind == "sinking" and int(ev.get("bid", -1)) >= 0:
			var b = w.boats.get(int(ev.bid))
			if b != null and is_instance_valid(b):
				n.global_position = b.global_position + Vector3(0, 0.6, 0)
				for c in n.get_children():
					if c is Figure:
						(c as Node3D).position.y = 0.0
	# The rare places: told once when first come to, the buoy's bell heard, the chapel up or down with the tide
	for id in spots:
		var g := _at3(id)
		if not _told.has(id) and me.distance_to(g) < 40.0:
			_told[id] = true
			var name: String = FERRY.name if id == "ferry" else str(RARES[id].name)
			w.hud.title_card("A rare place" if id != "ferry" else "", name)
			w.hud.notify(str(RARES[id].story) if id != "ferry" else FERRY.blurb)
			w.sfx("jingle_find", -8)
			w.award("ruin")
			w.reveal_place(spots[id], 80.0)
	_bell_t -= delta
	if _bell_t <= 0.0 and spots.has("sea4_buoy"):
		_bell_t = 9.0
		if me.distance_to(_at3("sea4_buoy")) < 220.0:
			w.sfx("bell", -16, _at3("sea4_buoy"), 0.6)
	_tide_show()
	if w.flags.has("sea4_vane") and not _charted:
		_charted = true
		for id in spots:
			w.reveal_place(spots[id], 90.0)


## The Ebb Chapel stands up out of the sea at low water, and goes under again; its chest goes with it.
func _tide_show() -> void:
	if not _nodes.has("sea4_chapel") or not _nodes.sea4_chapel.has_meta("chapel"):
		return
	var up := 1 if low_tide(w.clock) else 0
	if up == _chapel_up:
		return
	var first := _chapel_up < 0
	_chapel_up = up
	var body: Node3D = _nodes.sea4_chapel.get_meta("chapel")
	var y := 0.0 if up == 1 else -3.6
	if first:
		body.position.y = y
	else:
		var tw := body.create_tween()
		tw.tween_property(body, "position:y", y, 8.0).set_trans(Tween.TRANS_SINE)
	if w.crates.has("sea4_chapel_0"):
		var cb: StaticBody3D = w.crates.sea4_chapel_0.body
		cb.collision_layer = (1 | 16) if up == 1 else 0
		(cb.get_parent() as Node3D).visible = up == 1
	if not first and w.player.global_position.distance_to(_at3("sea4_chapel")) < 200.0:
		w.hud.notify("The tide is out. The Ebb Chapel stands up out of the sea, dripping." if up == 1 else "The tide comes in over the Ebb Chapel.")


# ------------------------------------------------------------------ the journal, the map, the road bot

func journal() -> String:
	var won := 0
	for k in KINDS:
		won += int(w.flags.get("sea4_won_" + k, 0))
	var finds: int = RARES.keys().filter(func(id): return w.flags.has("seafind_" + id)).size()
	if won == 0 and finds == 0:
		return ""
	return "At sea:  %d met    Sea finds:  %d of %d" % [won, finds, RARES.size()]


## For the map: the ferry and the rare places, once seen (or charted by Ronja).
func marks() -> Array:
	var out: Array = []
	for id in spots:
		var g := _at3(id)
		if _told.has(id) or w.flags.has("sea4_vane") or w.is_revealed(g):
			out.append([g, FERRY.name if id == "ferry" else str(RARES[id].name)])
	return out


## For the world dump (tools/roadbot.py): where all this lies, and the rules of the events.
func dump(v2: Callable) -> Dictionary:
	var d := {"every": [EVERY.x, EVERY.y], "from_fires": FROM_FIRES, "far_edge": FAR_EDGE, "last": LAST, "by_tier": BY_TIER,
		"ghost_speed": GHOST_SPEED, "whale_follow": WHALE_FOLLOW, "flotsam": FLOTSAM_N, "rares": [], "ferry": []}
	for id in RARES:
		if spots.has(id):
			var rd: Dictionary = RARES[id]
			d.rares.append({"id": id, "name": str(rd.name), "kind": str(rd.kind), "find": str(rd.find), "pos": v2.call(_at3(id)),
				"by": "rite" if rd.has("rite") else "guard", "night": bool(rd.get("rite", {}).get("night", false)), "tide": bool(rd.get("rite", {}).get("tide", false)),
				"tier": int(w.tier_at(_at3(id)))})
	if spots.has("ferry"):
		d.ferry = v2.call(_at3("ferry"))
	return d
