class_name WIsleFolk
extends RefCounted
## The near isles' own few (0.36): a keeper's kin on Hrafnsey, a wrecker family on Kalaja and a hermit on the
## Sunk Fen, each in a small dwelling of their own, with the tales they tell; and what those tales go out to:
## the old pier on the waste's shore, the deep channel off the fen where Old Mossback lies, and the Lamp-Mother,
## the Lamp Fleet's flagship, wrecked on the strand of Quietglass with her drowned captain still at the wheel
## and the Fleet Log under his arm (the key to the seventh fire: he must be beaten for it).
## Laid out last of all, after the rare places, by their own dice and with their own ids, clear of all that
## stands, so an older world gets them and keeps every place it had. The ground is not changed for them.
## The world's flags keep the rest: tale_felled_<beast> (beaten), ketil_left (Ketil has gone to the mainland).

## id -> name, the isle it stands on, and what it looks like
const HAMLETS := {
	"croft": {"name": "Keeper's Croft", "isle": "hrafn", "kind": "croft",
		"blurb": "A turf house under a dark lamp-tower. The keeper's daughter and her grandson, and a great deal of wind."},
	"cove": {"name": "Brine Cove", "isle": "kala", "kind": "cove",
		"blurb": "A salvagers' shack on the strand, roofed with ship's planking, a mast for a flagpole. The Brines have lived off the wrecks for four generations."},
	"stilts": {"name": "The Stilt House", "isle": "fen", "kind": "stilts",
		"blurb": "A hut on posts over the black water, and eel-traps on stakes all round it. A brother of the Drowned Chapel keeps it."},
}
## The beasts the tales send you after, and the drowned captain: where each waits, how near it wakes, and
## what is told when it does. Only one of each is up at a time; beaten, it stays down (tale_felled_<id>).
const BEASTS := {
	"mossback": {"place": "fen_channel", "near": 50.0, "tale_only": true,
		"wake": "The water over the channel heaves, and a long green back comes up through the weed. Old Mossback has come to see what you are."},
	"drowned_captain": {"place": "fleet_flagship", "near": 28.0, "lane": "quiet", "crew": ["drowned", "kelp_drowner", "drowned"],
		"card": ["The Lamp-Mother", "Flagship of the Lamp Fleet"],
		"wake": "Her deck is tilted and white with salt. At the wheel a man in a captain's coat still has both hands on the spokes, steering for the Still Star after sixty years. He turns his head. The log is under his arm, and he will not give it up to anyone who has not beaten him.",
		"fell": "The captain lets go of the wheel at last, and sits down on his own deck. His chest stands open: the Fleet Log is in it."},
}
const WAVE_EVERY := 14.0   ## a night hold at a wreck: a wave of her crew this often while someone holds her
const WAVE_FORMS := ["drowned", "drowned", "kelp_drowner", "mire_grabber"]
const RISE_AGAIN := 25.0   ## seconds before a beast that only went away may rise again

var w
var at := {}                    ## hamlet -> its middle (Vector2)
var yaws := {}                  ## hamlet -> which way it faces
var flagship := Vector2.INF     ## where the Lamp-Mother's chest stands, on the strand
var _ship_dir := Vector2.ZERO
var passengers := {}            ## (every machine) pid -> the one being brought along, while it is so
var walking_on := {}            ## (every machine) pid -> one brought where they were going, walking on from there
## What one brought along says as they walk on, and where they walk to (Ketil, at the old pier: on to Cinderwick).
const WALK_ON := {"ketil": ["The mainland. I'll walk the rest myself.", "cinderwick"]}
var beasts := {}                ## (host) beast -> the one up now
var _rise_cd := {}
var _wave_t := 0.0
var _told := {}
var _hidden := {}


func _init(world) -> void:
	w = world


static func of(k: String) -> Dictionary:
	return HAMLETS.get(k, {})


## Whether this world found room for a dwelling.
func placed(k: String) -> bool:
	return at.has(k)


## Whether every place a tale goes to is in this world (a tale of the near isles' own, or the Lamp-Mother's).
static func tale_ready(world, sid: String) -> bool:
	var need: Array = {"croft1": ["pier_hrafn"], "cove1": ["wreck_kala_1"], "cove2": ["wreck_kala_0"], "stilts1": ["fen_channel"],
		"corra1": ["fleet_flagship"], "round1": ["rare_dunes"], "round2": ["rare_salt"], "round3": ["rare_basalt"],
		"lena_ferry": [WAfter.JETTY], "ketil_home": ["pier_hrafn", WAfter.POINT], "round4": ["rare_ash", "rare_forest", "rare_salt", "rare_marsh", "rare_basalt"]}.get(sid, [])
	for id in need:
		if not WPlaces.ruin_at.has(id):
			return false
		if str(id).begins_with("wreck_") and not world.crates.has(id):
			return false   # a wreck whose cargo lay in the sea
	if sid == "corra1" and not world.crates.has("fleet_flagship_0"):
		return false
	if sid == "round1" and not world.crates.has("rare_dunes_0"):
		return false
	# The late road's own (0.39): the Still Star's spot by Lens Camp, and the heralds' shores
	if sid in WStillStar.TALES and (world.get("still_star") == null or not world.still_star.placed()):
		return false
	var hk := {"keeper_frost": ["herald_frost"], "keeper_sun": ["herald_sun"], "keeper_steppe": ["herald_steppe"],
		"lay1": ["herald_frost", "herald_sun", "herald_steppe"]}
	for h in hk.get(sid, []):
		if world.get("heralds") == null or not world.heralds.ready_for(str(h)):
			return false
	return true


func _isle(key: String) -> Dictionary:
	for il in w.terrain.isles:
		if str(il.key) == key:
			return il
	return {}


# ------------------------------------------------------------------ where they stand

const PASSES := [[0.92, 1.2, 70.0], [0.88, 1.8, 55.0], [0.84, 2.6, 45.0]]
const REACH := 9.0

func plan() -> void:
	at.clear()
	for k in HAMLETS:
		var il := _isle(str(HAMLETS[k].isle))
		if il.is_empty():
			continue
		var r := RandomNumberGenerator.new()
		r.seed = int(w.world_seed) + 7311 + hash(k)
		var heart: Vector2 = w.terrain.isle_heart(il)
		var landing: Vector2 = w.life._shore(Vector2(il.c), -Vector2(il.c).normalized(), float(il.r) * 1.6) if w.life else Vector2.INF
		var found = null
		for ps in PASSES:
			for t in 700:
				var a := r.randf() * TAU
				var q: Vector2 = heart + Vector2(cos(a), sin(a)) * float(il.r) * r.randf_range(0.2, 0.85)
				if _fits(q, str(il.key), ps, heart, landing):
					found = q
					break
			if found != null:
				break
		if found == null:
			continue
		at[k] = found
		yaws[k] = r.randf() * TAU
		WPlaces.settle_at[k] = found   # (only for where they are spoken of; no road or town knows them)
	_plan_flagship()
	_plan_channel()


func _fits(q: Vector2, key: String, ps: Array, heart: Vector2, landing: Vector2) -> bool:
	var here: Dictionary = w.terrain.isle_at(q.x, q.y, 1.0)
	if here.is_empty() or str(here.key) != key:
		return false
	var y0: float = w.terrain.height_at(q.x, q.y)
	if y0 < WIsles.SEA_Y + 1.2 or w.terrain.normal_at(q.x, q.y).y < float(ps[0]) or w.terrain.is_water(q.x, q.y, REACH + 3.0):
		return false
	for k in 8:
		var o := q + Vector2.from_angle(k * TAU / 8.0) * REACH
		if absf(w.terrain.height_at(o.x, o.y) - y0) > float(ps[1]):
			return false
	if q.distance_to(heart) < 70.0 or (landing != Vector2.INF and q.distance_to(landing) < 40.0):
		return false
	if not w._clear_of_places(q, 120.0, float(ps[2])):
		return false
	for id in WPlaces.ruin_at:
		if str(id).begins_with("wreck_") and q.distance_to(WPlaces.ruin_at[id]) < 45.0:
			return false
	for nd in w.nodes:
		var np: Vector3 = nd.pos
		if absf(np.x - q.x) < REACH + 3.0 and absf(np.z - q.y) < REACH + 3.0:
			return false
	return true


## The Lamp-Mother lies on a strand of Quietglass, clear of its places, its camp and its great one.
func _plan_flagship() -> void:
	flagship = Vector2.INF
	var il := _isle("quiet")
	if il.is_empty() or w.life == null:
		return
	var r := RandomNumberGenerator.new()
	r.seed = int(w.world_seed) + 9133
	var heart: Vector2 = w.terrain.isle_heart(il)
	var a0 := r.randf() * TAU
	for tries in 24:
		var a := a0 + tries * TAU / 24.0
		var dir := Vector2(cos(a), sin(a))
		var s: Vector2 = w.life._shore(heart, dir, float(il.r) * 1.8)
		if s == Vector2.INF or s == heart:
			continue
		var c := s - dir * 5.0
		if w.terrain.height_at(c.x, c.y) < WIsles.SEA_Y + 0.4:
			continue
		if not w._clear_of_places(c, 90.0, 50.0):
			continue
		if c.distance_to(WIsles.camp_spot(il)) < 90.0 or c.distance_to(WIsles.lair_spot(il)) < 110.0:
			continue
		if w.lairs.any(func(l): return Vector2(l.pos.x, l.pos.z).distance_to(c) < 110.0):
			continue
		flagship = c
		_ship_dir = dir
		WPlaces.ruin_at["fleet_flagship"] = c
		return


## The deep channel off the fen: open water a little way out from its shore, on the side away from its wrecks.
func _plan_channel() -> void:
	var il := _isle("fen")
	if il.is_empty() or w.life == null:
		return
	var r := RandomNumberGenerator.new()
	r.seed = int(w.world_seed) + 9177
	var heart: Vector2 = w.terrain.isle_heart(il)
	var a0 := r.randf() * TAU
	for tries in 24:
		var a := a0 + tries * TAU / 24.0
		var dir := Vector2(cos(a), sin(a))
		var s: Vector2 = w.life._shore(heart, dir, float(il.r) * 1.8)
		if s == Vector2.INF or s == heart:
			continue
		var q := s + dir * 50.0
		if not w.terrain.is_water(q.x, q.y, 14.0):
			continue
		var near_wreck := false
		for id in WPlaces.ruin_at:
			if str(id).begins_with("wreck_") and q.distance_to(WPlaces.ruin_at[id]) < 60.0:
				near_wreck = true
		if near_wreck:
			continue
		WPlaces.ruin_at["fen_channel"] = q
		return


# ------------------------------------------------------------------ how they look

func build() -> void:
	for k in at:
		var c: Vector2 = at[k]
		var g: Vector3 = w.gpos(c)
		var yaw: float = yaws[k]
		var rr := RandomNumberGenerator.new()
		rr.seed = int(w.world_seed) + hash(k + "look")
		match str(HAMLETS[k].kind):
			"croft":
				_croft(g, yaw, rr)
			"cove":
				_cove(g, yaw, rr)
			"stilts":
				_stilts(g, yaw, rr)
		var lbl: Label3D = w.label3d(str(HAMLETS[k].name), g + Vector3(0, 5.5, 0), 0.9, Color(0.95, 0.85, 0.65), 0.0, true)
		lbl.visibility_range_end = 60.0
		for pid in WPlaces.PEOPLE:
			var pd: Dictionary = WPlaces.PEOPLE[pid]
			if str(pd.at) != k:
				continue
			var off: Vector2 = pd.off
			var p: Vector3 = w.gpos(c + off.rotated(yaw))
			w.town_people._person(pid, p, w.yaw_to(p, g))
	_build_flagship()
	_build_channel()


func _piece(kit: String, model: String, p: Vector3, yaw := 0.0, s := 1.0, solid := false, tilt := Vector3.ZERO) -> Node3D:
	var n := WIsleLife.put(w, kit, model, Vector3.ZERO, yaw, s, solid, tilt, null, 500.0)
	n.global_position = p
	return n


func _at(g: Vector3, yaw: float, off: Vector2) -> Vector3:
	var q := Vector2(g.x, g.z) + off.rotated(yaw)
	return w.gpos(q)


func _lamp(p: Vector3, energy := 1.3) -> void:
	_piece("town", "lantern", p, 0.0, 1.5)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = energy
	l.omni_range = 10.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 140.0
	w.add_child(l)
	l.global_position = p + Vector3(0, 2.2, 0)


## A turf-roofed house, the dark lamp-tower the keeper kept, a bench and a rack of oil jars.
func _croft(g: Vector3, yaw: float, rr: RandomNumberGenerator) -> void:
	var hp := _at(g, yaw, Vector2(0, -9))
	_piece("pirate", "structure", hp, -yaw, 1.6, false)
	_piece("pirate", "structure-roof", hp + Vector3(0, 3.4, 0), -yaw, 1.6, true)
	_piece("pirate", "tower-watch", _at(g, yaw, Vector2(9, -6)), -yaw + 0.4, 1.8, true)
	_piece("grave", "bench-damaged", _at(g, yaw, Vector2(-3, -2)), -yaw, 1.8, true)
	for k in 3:
		_piece("pirate", "barrel", _at(g, yaw, Vector2(-6.0 + k * 0.9, -5.0)), rr.randf() * TAU, 0.8, true)
	_piece("pirate", "bottle-large", _at(g, yaw, Vector2(-4.5, -4.0)), 0.0, 0.8)
	_lamp(_at(g, yaw, Vector2(2.5, -3.5)))
	w.town_build._smoke(hp + Vector3(0, 5.0, 0))


## Brine Cove: a shack of ship's planking, a mast for a flagpole, a salvage stall, heaps of what came ashore.
func _cove(g: Vector3, yaw: float, rr: RandomNumberGenerator) -> void:
	var hp := _at(g, yaw, Vector2(0, -8))
	_piece("pirate", "structure", hp, -yaw, 1.5, false)
	_piece("pirate", "structure-roof", hp + Vector3(0, 3.2, 0), -yaw, 1.5, true)
	_piece("pirate", "mast-ropes", _at(g, yaw, Vector2(7, -4)), -yaw, 1.3, true)
	_piece("town", "stall", _at(g, yaw, Vector2(-6, -2)), -yaw + PI * 0.5, 1.3, true)
	for k in 5:
		var m: String = ["crate", "barrel", "crate-bottles", "cannon-ball", "chest"][k]
		_piece("pirate", m, _at(g, yaw, Vector2(rr.randf_range(3.0, 7.0), rr.randf_range(1.0, 5.0))), rr.randf() * TAU, 0.9, k < 3)
	_piece("pirate", "cannon", _at(g, yaw, Vector2(-7, 4)), -yaw + 0.6, 1.0, true)
	_piece("pirate", "boat-row-small", _at(g, yaw, Vector2(-3, 6)) + Vector3(0, 0.1, 0), -yaw + 1.2, 1.1, false, Vector3(0, 0, 0.3))
	_lamp(_at(g, yaw, Vector2(1.5, -3.0)))
	w.town_build._smoke(hp + Vector3(0, 4.8, 0))


## The Stilt House: a hut up on dock-posts, a ladder of planks, eel-traps on stakes, a chapel candle.
func _stilts(g: Vector3, yaw: float, rr: RandomNumberGenerator) -> void:
	var hp := _at(g, yaw, Vector2(0, -8))
	_piece("pirate", "structure-platform-dock", hp + Vector3(0, -0.2, 0), -yaw, 1.4, true)
	_piece("pirate", "structure", hp + Vector3(0, 1.3, 0), -yaw, 1.3, false)
	_piece("pirate", "structure-roof", hp + Vector3(0, 4.1, 0), -yaw, 1.3, true)
	_piece("pirate", "platform-planks", _at(g, yaw, Vector2(0, -3.5)), -yaw, 1.2, true)
	for k in 6:
		var q := _at(g, yaw, Vector2(rr.randf_range(-9, 9), rr.randf_range(2, 9)))
		var stake: MeshInstance3D = w.cyl(Vector3.ZERO, 0.06, 2.2, w._m.darkwood, false, 0.05, 6)
		stake.global_position = q + Vector3(0, 1.0, 0)
		_piece("pirate", "crate-bottles", q + Vector3(0.3, 0.0, 0.2), rr.randf() * TAU, 0.5)
	_piece("grave", "candle", _at(g, yaw, Vector2(2.0, -4.0)), 0.0, 1.6)
	_lamp(_at(g, yaw, Vector2(-2.5, -3.5)), 1.0)
	w.town_build._smoke(hp + Vector3(0, 5.5, 0))


## The Lamp-Mother, heeled over in the shallows of Quietglass, her masts down; her captain's chest on the strand.
func _build_flagship() -> void:
	if flagship == Vector2.INF:
		return
	var dir := _ship_dir
	var q := flagship + dir * 14.0
	var hull := WIsleLife.put(w, "pirate", "ship-wreck", Vector3.ZERO, atan2(dir.y, -dir.x) + 0.3, 2.3, true, Vector3(0.05, 0, 0.26), null, 700.0)
	hull.global_position = Vector3(q.x, WIsles.SEA_Y - 2.6, q.y)
	_piece("pirate", "mast", w.gpos(flagship + dir * 4.0 + Vector2(dir.y, -dir.x) * 5.0) + Vector3(0, 0.2, 0), 0.4, 1.4, false, Vector3(1.3, 0, 0.2))
	var cg: Vector3 = w.gpos(flagship)
	w._crate("fleet_flagship_0", cg, "vault", atan2(dir.x, dir.y), false)
	_piece("pirate", "flag-pirate-high", cg + Vector3(1.8, 0, 1.2), 0.0, 1.2)
	_piece("grave", "lantern-candle", cg + Vector3(-1.4, 0, 0.6), 0.0, 1.4)
	var lbl: Label3D = w.label3d("The Lamp-Mother\nFlagship of the Lamp Fleet", cg + Vector3(0, 6.0, 0), 0.8, Color(0.75, 0.85, 0.9), 0.0, true)
	lbl.visibility_range_end = 90.0


## Over the deep channel: a ring of broken eel-trap stakes standing out of the water.
func _build_channel() -> void:
	if not WPlaces.ruin_at.has("fen_channel"):
		return
	var c: Vector2 = WPlaces.ruin_at.fen_channel
	for k in 7:
		var a := TAU * k / 7.0
		var q := c + Vector2(cos(a), sin(a)) * 11.0
		var stake: MeshInstance3D = w.cyl(Vector3.ZERO, 0.08, 3.4, w._m.darkwood, false, 0.06, 6)
		stake.global_position = Vector3(q.x, WIsles.SEA_Y + 0.4, q.y)
		stake.rotation.z = 0.15 * (1 if k % 2 == 0 else -1)


# ------------------------------------------------------------------ the one brought along

## Whether the one being brought along is beside this spot (for a reach step "with").
func beside(pid: String, p: Vector3) -> bool:
	var n: Node3D = passengers.get(pid)
	return n != null and is_instance_valid(n) and n.global_position.distance_to(p) < 14.0


## Every machine, each frame: the one being brought along follows the nearest of the fellowship; aboard a boat
## they take its last seat. They will not swim: left on the shore, they wait. Those who have gone stay gone.
func local_tick(delta: float) -> void:
	if w.player == null or w.quests == null:
		return
	var want := {}
	for q in w.quests.active():
		var s: Dictionary = w.quests.step_of(q)
		if s.get("t", "") == "reach" and s.has("with"):
			want[str(s.with)] = true
	for pid in passengers.keys():
		if not want.has(pid):
			if is_instance_valid(passengers[pid]):
				if WALK_ON.has(pid) and w.flags.has("%s_left" % pid) and not passengers[pid].get_meta("aboard", false):
					_walk_on(pid, passengers[pid])   # brought where they were going: a word, and they walk on
				else:
					passengers[pid].queue_free()
			passengers.erase(pid)
	for pid in walking_on.keys():
		if not _walking(walking_on[pid], delta):
			walking_on.erase(pid)
	for pid in want:
		if not passengers.has(pid) or not is_instance_valid(passengers[pid]):
			_board(pid)
		_follow(passengers.get(pid), delta)
	# Who has gone (to the mainland), or is out walking with you, is not at home
	for pid in ["ketil"]:
		var gone: bool = want.has(pid) or w.flags.has("ketil_left")
		if w.people.has(pid) and _hidden.get(pid, false) != gone:
			_hidden[pid] = gone
			var e: Dictionary = w.people[pid]
			if is_instance_valid(e.node):
				e.node.visible = not gone
				var body = e.node.get_meta("body") if e.node.has_meta("body") else null
				if body is CollisionObject3D:
					body.collision_layer = 0 if gone else (1 | 16)
	_flagship_word()


func _board(pid: String) -> void:
	if not WPlaces.PEOPLE.has(pid):
		return
	var pd: Dictionary = WPlaces.PEOPLE[pid]
	var n := Node3D.new()
	w.add_child(n)
	var fig := Figure.new().setup(Figure.townsman(pid.hash(), str(pd.at)))
	fig.arms_forward = false
	n.add_child(fig)
	var lbl: Label3D = w.label3d(str(pd.name), Vector3.ZERO, 0.3, Color(0.92, 0.88, 0.78), 0.0, true)
	lbl.reparent(n, false)
	lbl.position = Vector3(0, 2.1, 0)
	lbl.visibility_range_end = 25.0
	var from: Vector3 = w.people[pid].pos if w.people.has(pid) else w.player.global_position + Vector3(2, 0, 2)
	n.global_position = from
	n.set_meta("fig", fig)
	passengers[pid] = n


## Brought where they were going: they turn, say their word, and walk on, until they pass from sight.
func _walk_on(pid: String, n: Node3D) -> void:
	var wo: Array = WALK_ON[pid]
	var line: String = wo[0]
	var to: Vector2 = WPlaces.spos(str(wo[1])) if WPlaces.SETTLEMENTS.has(str(wo[1])) else Vector2(n.global_position.x, n.global_position.z) + Vector2(200, 0)
	n.set_meta("to", to)
	n.set_meta("t", 0.0)
	walking_on[pid] = n
	if w.player != null and n.global_position.distance_to(w.player.global_position) < 30.0:
		w.hud.notify("%s: \"%s\"" % [str(WPlaces.PEOPLE[pid].name), line])
		var b: Label3D = w.label3d(line, Vector3.ZERO, 0.25, Color(1.0, 0.95, 0.8), 0.0, true)
		b.reparent(n, false)
		b.position = Vector3(0, 2.45, 0)
		n.set_meta("bubble", b)
		var fig = n.get_meta("fig", null)
		if fig is Figure:
			fig.talk_t = 2.5
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 4.0
		v.max_distance = 30.0
		v.volume_db = -6.0
		v.position.y = 1.6
		n.add_child(v)
		v.stream = WBabble.make(pid, line, clampf(line.length() / 55.0, 0.5, 2.0))
		v.play()
		var me: Vector3 = w.player.global_position - n.global_position
		n.rotation.y = atan2(me.x, me.z)


## One walking on, a frame: whether they are still about (else they have passed from sight, and are gone).
func _walking(n, delta: float) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	var t: float = float(n.get_meta("t", 0.0)) + delta
	n.set_meta("t", t)
	var fig = n.get_meta("fig", null)
	if t > 5.0 and n.has_meta("bubble") and is_instance_valid(n.get_meta("bubble")):
		n.get_meta("bubble").queue_free()
		n.remove_meta("bubble")
	if t > 1.5:
		var to: Vector2 = n.get_meta("to")
		var me: Vector3 = n.global_position
		var d := to - Vector2(me.x, me.z)
		# Straight on when the way is clear, round what stands in it when not (WSteer)
		var hp: float = float(n.get_meta("probe", 0.0)) - delta
		var hd: Vector3 = n.get_meta("heading", Vector3.ZERO)
		var want := Vector3(d.x, 0, d.y).normalized()
		if hp <= 0.0 or hd == Vector3.ZERO:
			hp = WSteer.PROBE_EVERY
			hd = want if WSteer.ahead_clear(w, me, want) else WSteer.detour(w, me, want)
			n.set_meta("heading", hd)
		n.set_meta("probe", hp)
		if d.length() > 1.0 and hd != Vector3.ZERO:
			var step := Vector2(hd.x, hd.z) * 1.6 * delta
			var nx := Vector3(me.x + step.x, 0, me.z + step.y)
			nx.y = maxf(w.terrain.height_at(nx.x, nx.z), WIsles.SEA_Y - 0.6)
			n.global_position = nx
			n.rotation.y = lerp_angle(n.rotation.y, atan2(hd.x, hd.z), minf(1.0, delta * 3.0))
			if fig is Figure:
				fig.stride = move_toward(fig.stride, 1.0, delta * 3.0)
				fig.walk += delta * 1.6 * 5.5
	var far: float = n.global_position.distance_to(w.player.global_position) if w.player != null else INF
	var cam: Camera3D = n.get_viewport().get_camera_3d() if n.is_inside_tree() else null
	var seen: bool = cam != null and cam.is_position_in_frustum(n.global_position + Vector3(0, 1.0, 0))
	if (far > 30.0 and not seen) or far > 80.0 or t > 150.0:
		n.queue_free()
		return false
	return true


func _follow(n, delta: float) -> void:
	if n == null or not is_instance_valid(n):
		return
	var lead: Node3D = w.player
	var best := INF
	for t in w.targets():
		var d: float = (t as Node3D).global_position.distance_to(n.global_position)
		if d < best:
			best = d
			lead = t
	var v = lead.get("vessel") if lead == w.player else null
	var aboard: bool = v != null and is_instance_valid(v) and (n.get_meta("aboard", false) or n.global_position.distance_to(lead.global_position) < 14.0)
	if aboard:
		# Aboard: the last seat on the deck
		var seats: Array = WBoat.SEATS.get(str(v.kind), [Vector3.ZERO])
		n.global_position = v._deck.to_global(seats[seats.size() - 1]) + Vector3(0, -0.4, 0)
		n.rotation.y = v.global_rotation.y
		n.set_meta("aboard", true)
		return
	if n.get_meta("aboard", false):
		# Off the boat with whoever brought them: they step ashore beside them
		n.set_meta("aboard", false)
		n.global_position = lead.global_position + Vector3(1.2, 0, 1.2)
		return
	var me: Vector3 = n.global_position
	var to: Vector3 = lead.global_position - me
	to.y = 0.0
	var d := to.length()
	if d > 3.0 and d < 40.0:
		var step := to.normalized() * minf(d - 2.5, 5.5 * delta)
		var nx := me + step
		var gy: float = w.terrain.height_at(nx.x, nx.z)
		if gy < WIsles.SEA_Y - 0.6 and w.terrain.height_at(me.x, me.z) >= WIsles.SEA_Y - 0.6:
			return   # they will not walk into the sea
		n.global_position = Vector3(nx.x, maxf(gy, WIsles.SEA_Y - 0.6), nx.z)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 6.0))
		var fig = n.get_meta("fig", null)
		if fig is Figure:
			# They walk after you, not slide: the legs go with the ground covered
			fig.stride = move_toward(fig.stride, 1.0, delta * 4.0)
			fig.walk += step.length() * 2.6
		return
	var still = n.get_meta("fig", null)
	if still is Figure:
		still.stride = move_toward(still.stride, 0.0, delta * 4.0)
	if me.y < w.terrain.height_at(me.x, me.z) - 0.2:
		n.global_position.y = w.terrain.height_at(me.x, me.z)


## Come to the Lamp-Mother before her lane is lit: a word, once.
func _flagship_word() -> void:
	if flagship == Vector2.INF or _told.has("ship") or w.player == null:
		return
	var me: Vector3 = w.player.global_position
	if Vector2(me.x, me.z).distance_to(flagship) > 40.0:
		return
	_told["ship"] = true
	if w.lights and not w.lights.lane_lit("quiet") and not w.flags.has("tale_felled_drowned_captain"):
		w.hud.say("The Lamp-Mother lies heeled over on the strand, her lamps all out. A man in a captain's coat sits at the wheel and does not move. The Fleet came here by a dark sea; until a light is kept on the way here, he sleeps.", 7.0)


# ------------------------------------------------------------------ the host: holds, beasts and the captain

func host_tick(delta: float) -> void:
	if not Net.authority() or w.quests == null:
		return
	_wave_t -= delta
	for b in _rise_cd.keys():
		_rise_cd[b] = float(_rise_cd[b]) - delta
	# A night hold at a wreck: her crew come up in waves while someone stands by her
	if w.night and _wave_t <= 0.0:
		for q in w.quests.active():
			var s: Dictionary = w.quests.step_of(q)
			if s.get("t", "") != "watch" or not s.has("ruin"):
				continue
			var c = w.quests.target_of(q)
			if c == null or not w.targets().any(func(t): return (t as Node3D).global_position.distance_to(c) < 45.0):
				continue
			_wave_t = WAVE_EVERY
			var near: int = w.enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("hold") and e.global_position.distance_to(c) < 50.0).size()
			if near >= 5:
				continue
			for k in 2:
				var e = w._spawn_near(WAVE_FORMS[randi() % WAVE_FORMS.size()], c, 5.0, 12.0, true)
				if e:
					e.set_meta("raid", true)
					e.set_meta("hold", true)
	# The beasts: each rises when one comes near its place (the captain only once his lane is lit)
	for b in BEASTS:
		var bd: Dictionary = BEASTS[b]
		var e = beasts.get(b)
		if e != null:
			if not is_instance_valid(e):
				beasts.erase(b)
				_rise_cd[b] = RISE_AGAIN
			elif not e.is_alive():
				beasts.erase(b)
				if bool(e.get_meta("fell_slain", false)):
					w.shared("_w_tale_felled", [b])
				else:
					_rise_cd[b] = RISE_AGAIN
			continue
		if w.flags.has("tale_felled_" + b) or float(_rise_cd.get(b, 0.0)) > 0.0 or not WPlaces.ruin_at.has(str(bd.place)):
			continue
		if bd.get("tale_only", false) and not _hunted(b):
			continue
		if bd.has("lane") and (w.lights == null or not w.lights.lane_lit(str(bd.lane))):
			continue
		var c2: Vector2 = WPlaces.ruin_at[str(bd.place)]
		if not w.targets().any(func(t): return Vector2((t as Node3D).global_position.x, (t as Node3D).global_position.z).distance_to(c2) < float(bd.near)):
			continue
		rise(b)


## Whether a tale now wants this beast hunted.
func _hunted(b: String) -> bool:
	for q in w.quests.active():
		var s: Dictionary = w.quests.step_of(q)
		if s.get("t", "") == "kill" and str(s.get("beast", "")) == b:
			return true
	return false


## The host: a beast comes up at its place.
func rise(b: String):
	var bd: Dictionary = BEASTS[b]
	var c2: Vector2 = WPlaces.ruin_at[str(bd.place)]
	var p: Vector3
	if b == "mossback":
		p = Vector3(c2.x, WIsles.SEA_Y - 2.0, c2.y)
	else:
		p = w.gpos(c2 + _ship_dir * 6.0) + Vector3(0, 0.8, 0)
		p.y = maxf(p.y, WIsles.SEA_Y + 0.8)
	var e = w.spawn_at(b, p)
	if e == null:
		return null
	w.crowd_great(e)
	e.set_meta("raid", true)
	e.set_meta("tale", b)
	beasts[b] = e
	for k in (bd.get("crew", []) as Array).size():
		var m = w._spawn_near(str(bd.crew[k]), w.gpos(c2), 3.0, 8.0, true)
		if m:
			m.set_meta("raid", true)
	w.shared("_w_tale_rise", [b])
	return e


## Everyone near: what is told as it rises (the captain's is a scene: a card and its words).
func on_rise(b: String) -> void:
	if Net.dedicated or w.player == null or not BEASTS.has(b):
		return
	var bd: Dictionary = BEASTS[b]
	var c2: Vector2 = WPlaces.ruin_at.get(str(bd.place), Vector2.INF)
	if c2 == Vector2.INF or Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(c2) > 120.0:
		return
	if bd.has("card"):
		w.hud.alert_banner(str(bd.card[0]), str(bd.card[1]))
		w.sfx("bell", -4, w.gpos(c2), 0.55)
	else:
		w.sfx("horror_deep", -2, w.gpos(c2), 0.6)
	w.hud.say(str(bd.wake), 8.0)


## Everyone: a beast is beaten, and stays beaten. The host moves on the tale that hunted it.
func on_felled(b: String) -> void:
	w.flags["tale_felled_" + b] = true
	if Net.authority():
		for q in w.quests.active():
			var s: Dictionary = w.quests.step_of(q)
			if s.get("t", "") == "kill" and str(s.get("beast", "")) == b:
				w.quests.advance(str(q.id), int(q.stage))
	if Net.dedicated or w.player == null:
		return
	var bd: Dictionary = BEASTS.get(b, {})
	if bd.has("fell"):
		var c2: Vector2 = WPlaces.ruin_at.get(str(bd.place), Vector2.INF)
		if c2 != Vector2.INF and Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(c2) < 150.0:
			w.hud.say(str(bd.fell), 7.0)
	w.autosave_soon(2.0)
