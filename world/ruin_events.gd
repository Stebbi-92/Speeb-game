class_name WRuinEvents
extends RefCounted
## Small happenings at the waste's old ruins, so no two visits are quite the same. Now and then, when the
## fellowship comes to one, someone or something is there already: a squatter by a little fire, who shares
## what they have for a meal; a cache left under a cairn, its lid wired to a charge (ease it open crouched);
## a nest of the land's forms, with what they dragged home in it. The host rolls one when a ruin's guard
## rises (once a day each ruin), by the danger there: squatters keep to the gentle ground, nests to the hard.
## Nothing of it is saved but the world's flags for the first of each (ruinev_<kind>), so an older world gets
## them as it is.

## Of a ruin's guard rising, the share that brings a happening, by danger (1 to 5).
const CHANCE := [0.0, 0.2, 0.22, 0.25, 0.28, 0.3]
## How likely each is, by danger (1 to 5): squatters on the gentle ground, nests where it is hard.
const WEIGHTS := {"squatter": [0, 6, 4, 3, 2, 1], "cache": [0, 2, 3, 3, 3, 3], "nest": [0, 0, 2, 3, 4, 5]}
const LAST := 600.0   ## a happening left alone is gone after this long (seconds of day)
const KINDS := {
	"squatter": {"name": "A squatter", "say": "Someone is living in the ruin. A little fire, and a face that watches you come."},
	"cache": {"name": "A wired cache", "say": "A cairn by the ruin, and under it a box. A thin wire runs from its lid."},
	"nest": {"name": "A nest", "say": "Something has nested in the ruin. Bones and rags in a heap, and things about it."},
}
## What each gives one pilgrim, before the danger's measure (WEvents.TIER_MULT): [item, low, high].
const GIVES := {
	"squatter": [["rounds", 6, 12], ["salt", 10, 20], ["papers", 2, 5], ["bandage", 1, 1], ["matches", 2, 5], ["cigarettes", 2, 6]],
	"cache": [["rifle", 15, 30], ["shells", 6, 12], ["bandage", 1, 2], ["salt", 15, 30], ["oil", 1, 2], ["fittings_fine", 1, 1]],
	"nest": [["bone", 2, 4], ["hide", 1, 3], ["feather", 1, 3], ["coin", 1, 3], ["rounds", 4, 10], ["fittings_fine", 1, 1]],
}
## The squatter's word, when spoken to; the second part is said when they are given a meal.
const SQUATTER := [
	"'This roof is mine. The forms do not come in, if you keep the fire small.'",
	"'I was a carter once. The road went on without me.'",
	"'Sit, if you like. Do not touch the pot.'",
	"'They lit a fire on the hill last night. Was that you? Good.'",
	"'I counted the beacons once. Nine. I will count them again when they are lit.'",
	"'There is a place to the <dir>. <near>. I would not sleep there.'",
	"'My sister went to Cinderwick. If you see a woman with my nose, tell her I am well.'",
	"'I hear the box cats at night. They sound like children. They are not children.'",
]
const NEST_FOES := ["spider", "spider", "swarm", "howler"]

var w
var active := {}   ## ruin id -> {kind, tier, node, body, left, done, at}


func _init(world) -> void:
	w = world


## Host: a ruin's guard has just risen. Maybe something is there too.
func roll(r: Dictionary, tier: int, gentle: bool, rng: RandomNumberGenerator = null) -> String:
	var rr := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		rr.randomize()
	if active.has(r.id) or not str(r.kind) in Wasteland.OLD_RUIN_KINDS:
		return ""
	var t := clampi(tier, 1, 5)
	if rr.randf() >= float(CHANCE[t]):
		return ""
	var kind := pick(t, gentle, rr)
	var a := rr.randf() * TAU
	var at: Vector3 = r.pos + Vector3(cos(a), 0, sin(a)) * rr.randf_range(7.5, 9.5)
	at.y = w.terrain.height_at(at.x, at.z)
	w.shared("_w_ruin_event", [str(r.id), kind, at, t, rr.randi()])
	if kind == "nest":
		for k in 2 + t / 2:
			w._spawn_near(nest_foe(t, rr), at, 2.0, 6.0, true)
	return kind


## Which happening, by the danger (the gentle ground about the start has only squatters).
static func pick(t: int, gentle: bool, rr: RandomNumberGenerator) -> String:
	if gentle:
		return "squatter"
	var sum := 0
	for k in WEIGHTS:
		sum += int(WEIGHTS[k][t])
	var roll_n := rr.randi() % maxi(1, sum)
	for k in WEIGHTS:
		roll_n -= int(WEIGHTS[k][t])
		if roll_n < 0:
			return k
	return "squatter"


func nest_foe(t: int, rr: RandomNumberGenerator) -> String:
	var ok: Array = NEST_FOES.filter(func(k): return int(LesserSpeeb.FORM_TIER.get(k, 1)) <= t)
	return ok[rr.randi() % ok.size()] if not ok.is_empty() else "spider"


## What a happening gives one pilgrim, at its danger.
static func gives(kind: String, t: int, rr: RandomNumberGenerator) -> Array:
	var k: float = WEvents.TIER_MULT[clampi(t, 1, 5)]
	var pool: Array = (GIVES[kind] as Array).duplicate()
	var out: Array = []
	for i in (2 if kind == "squatter" else 3):
		if pool.is_empty():
			break
		var g: Array = pool.pop_at(rr.randi() % pool.size())
		var n := rr.randi_range(int(g[1]), int(g[2]))
		if not str(g[0]).begins_with("fittings_"):
			n = maxi(1, int(round(n * k)))
		out.append([str(g[0]), n])
	return out


## Every machine: the happening, set down by the ruin.
func show(id: String, kind: String, at: Vector3, t: int, sd: int) -> void:
	if active.has(id):
		return
	var rr := RandomNumberGenerator.new()
	rr.seed = sd
	var n := Node3D.new()
	n.position = at
	n.rotation.y = rr.randf() * TAU
	w.add_child(n)
	var body: StaticBody3D = null
	var prompt := ""
	match kind:
		"squatter":
			var f: Node3D = w.figure(at, n.rotation.y, Color(0.4, 0.36, 0.3))
			for c in f.get_children():
				if c is MeshInstance3D:
					c.queue_free()
			var dressed := Figure.new().setup(Figure.townsman(sd, ""))
			dressed.arms_forward = false
			f.add_child(dressed)
			f.reparent(n, true)
			body = f.get_meta("body")
			body.collision_layer = 1 | 16
			var fire := WFire.make(0.3, true, true)
			n.add_child(fire)
			fire.position = Vector3(0, 0.05, 1.1)
			WDress.kp(n, "food", "pot", Vector3(0.45, 0, 1.0), rr.randf() * TAU, 1.3)
			WDress._slab(w, n, Vector3(-1.1, 0.06, 0.2), Vector3(0.7, 0.12, 1.8), w._m.cloth, false, 0.3)
			var lbl: Label3D = w.label3d("A squatter", Vector3(0, 2.2, 0), 0.3, Color(0.92, 0.88, 0.78), 0.0, true)
			lbl.reparent(n, false)
			lbl.position = Vector3(0, 2.2, 0)
			lbl.visibility_range_end = 16.0
			prompt = "Speak with the squatter"
		"cache":
			for k in 4:
				var a := TAU * k / 4.0 + rr.randf_range(-0.3, 0.3)
				WDress.kp(n, "castle", "rocks-small", Vector3(cos(a), 0, sin(a)) * 0.9, rr.randf() * TAU, rr.randf_range(1.0, 1.4))
			WDress.kp(n, "pirate", "chest", Vector3.ZERO, rr.randf() * TAU, 1.2)
			# The wire, from the lid to a stake
			WDress._slab(w, n, Vector3(0.0, 0.25, -1.0), Vector3(0.02, 0.02, 2.0), w._m.rust, false)
			WDress._slab(w, n, Vector3(0.0, 0.3, -2.0), Vector3(0.06, 0.6, 0.06), w._m.darkwood, false)
			prompt = "Open the cache (crouch to ease the wire)"
		"nest":
			for k in 7:
				var a := TAU * k / 7.0
				WDress.kp(n, "scan", "dry_branches_medium_01", Vector3(cos(a), 0, sin(a)) * 1.2, -a, rr.randf_range(1.2, 1.6))
			for k in 4:
				var egg := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.16
				sm.height = 0.42
				egg.mesh = sm
				egg.material_override = w._m.bone
				n.add_child(egg)
				egg.position = Vector3(rr.randf_range(-0.4, 0.4), 0.18, rr.randf_range(-0.4, 0.4))
			w._bones(n, Vector3(0.6, 0, -0.3), rr)
			prompt = "Search the nest"
	if body == null:
		body = StaticBody3D.new()
		body.collision_layer = 16
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 1.3
		cs.shape = sp
		cs.position.y = 0.6
		body.add_child(cs)
		n.add_child(body)
	w.personal_interactable(body, prompt, func(): use(id), 0.4 if kind != "squatter" else 0.0)
	active[id] = {"kind": kind, "tier": t, "node": n, "body": body, "left": LAST, "done": false, "at": at}
	if w.hud and not Net.dedicated and w.player and w.player.global_position.distance_to(at) < 90.0:
		w.hud.notify(str(KINDS[kind].say))


## This pilgrim takes up the happening: speaks, opens, searches.
func use(id: String) -> void:
	if not active.has(id) or active[id].done:
		return
	var e: Dictionary = active[id]
	match str(e.kind):
		"squatter":
			var line := squatter_line(id)
			var food := ""
			for f in ["stew", "meat", "raw_meat"]:
				if w.inv.count(f) > 0:
					food = f
					break
			if food == "":
				w.hud.say(line + " They look at your pack. 'Nothing to eat? Then nothing to trade.'", 5.0)
				return
			w.inv.take(food, 1)
			w.hud.say(line + " You share a meal by the little fire, and they open their bundle for you.", 5.0)
			w.shared("_rq_ruin_event_use", [Net.me(), id, false])
		"cache":
			var sprung := not WBeast._low(w.player)
			if sprung:
				w.sfx("boom", -4, e.at)
				w.damage_player(12.0 + 6.0 * float(e.tier), e.at)
				w.hud.say("The wire jerks, and the charge goes off in your face. What is left in the box is yours.", 4.5)
			else:
				w.hud.say("Low and slow, you ease the wire off its pin. The box is yours.", 4.0)
			w.shared("_rq_ruin_event_use", [Net.me(), id, sprung])
		"nest":
			var near: bool = w.enemies.any(func(x): return is_instance_valid(x) and x.is_alive() and x.global_position.distance_to(e.at) < 16.0)
			if near:
				w.hud.say("Not while they are still about it.", 3.0)
				return
			w.shared("_rq_ruin_event_use", [Net.me(), id, false])


## The squatter's word, with the way to the nearest other ruin filled in.
func squatter_line(id: String) -> String:
	var line: String = SQUATTER[absi(hash(id + str(w.day))) % SQUATTER.size()]
	if "<near>" in line:
		var here: Vector3 = active[id].at if active.has(id) else Vector3.ZERO
		var best = null
		for o in w.ruins:
			if str(o.id) == id or not str(o.kind) in Wasteland.OLD_RUIN_KINDS:
				continue
			if best == null or here.distance_to(o.pos) < here.distance_to(best.pos):
				best = o
		if best == null:
			return SQUATTER[0]
		line = line.replace("<near>", str(best.name)).replace("<dir>", WPlaces.dir_word(Vector2(here.x, here.z), Vector2(best.pos.x, best.pos.z)))
	return line


## Host: it is done; the one who did it gets what it gives (a sprung cache gives what the blast left: less).
func host_use(by: int, id: String, sprung: bool) -> void:
	if not active.has(id) or active[id].done:
		return
	var e: Dictionary = active[id]
	e.done = true
	var rr := RandomNumberGenerator.new()
	rr.randomize()
	var items := gives(str(e.kind), int(e.tier), rr)
	if sprung:
		items = items.map(func(it): return [it[0], maxi(1, int(it[1]) / 2)])
	Net.call_peer(by, "_w_give", [items])
	w.shared("_w_ruin_event_end", [id, true])


## Host: a happening left alone goes (the squatter moves on, the cache is found by others, the nest empties).
func host_tick(dt: float) -> void:
	for id in active.keys():
		var e: Dictionary = active[id]
		if e.done:
			continue
		e.left = float(e.left) - dt
		if float(e.left) <= 0.0:
			e.done = true
			w.shared("_w_ruin_event_end", [id, false])


## Every machine: it is over.
func end(id: String, won: bool) -> void:
	if not active.has(id):
		return
	var e: Dictionary = active[id]
	if is_instance_valid(e.node):
		e.node.queue_free()
	active.erase(id)
	if won:
		var key := "ruinev_" + str(e.kind)
		var first: bool = not w.flags.has(key)
		w.flags[key] = int(w.flags.get(key, 0)) + 1
		if first and w.hud and not Net.dedicated:
			w.hud.title_card(str(KINDS[e.kind].name), "At the ruins of the waste")
