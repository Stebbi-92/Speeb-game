class_name WBands
extends Node
## The road ledger, first step (overhaul Phase 3; bible, The road ledger and Road lines). Behind a switch
## (Game.road_bands, off by default) until it is turned on for an update after Early Access.
##
## Each band is a row in a host-side table: the raider bands of the written ledger in the home lands, and a few
## smaller ones drawn from the ledger's tables by the world's seed. A band keeps a camp, and goes out on its route at
## its hours (the road nearest its camp), whether anyone is near or not; it is only built as bodies when a pilgrim
## comes within reach, and sent back to being a row when all have gone. Its losses are written back to the row.
## A band hails before it fires (Road lines, 1): the leader says one line and the pilgrim has about eight seconds to
## answer: pay the toll, show their standing (or bluff, without it), offer food, or fight. Saying nothing is
## taken as no. Paid or believed, the band lets them by for the day; fed, the band is owed and lets them by from
## then on; a fight, a bluff caught or a shot at them makes it hostile, and a hostile band never hails again.
## Not yet in this step: the bands' own colours and looks (they wear the Hearthless's for now), their turns and
## ends, campfire talk, letters on bodies, and the non-raider bands of the ledger.

## The written raider bands of the home lands (the road ledger, section 2). camp: where it is, from a town (dir and
## metres) or at a landmark of its land; route: "dawn" (the first three hours of the day), "day", or "never".
const WRITTEN := {
	"cold_pans": {"name": "The Cold Pans", "leader": "Garrow Pike", "land": "ash", "size": 6, "town": "cinderwick", "dir": Vector2(-1, 0), "dist": 600.0,
		"route": "dawn", "toll": "salt", "meet": "Salt or blood. We'll take the salt."},
	"ford_lot": {"name": "The Ford Lot", "leader": "Nan Okes", "land": "ash", "size": 5, "town": "hesk", "ford": true, "dir": Vector2(0, 1), "dist": 1000.0,
		"route": "day", "toll": "coin", "meet": "Half the Guild's toll. Fair, isn't it?"},
	"sand_captains": {"name": "The Sand Captains", "leader": "Ruel Dask", "land": "dunes", "at": "camp", "size": 8, "route": "day", "toll": "salt",
		"meet": "Orla's road? Then you owe me a wagon."},
	"seventh_gate": {"name": "The Seventh Gate", "leader": "Sergeant Brask", "land": "salt", "at": "vault", "size": 6, "route": "day", "toll": "coin",
		"meet": "Wall-coat? No. Not any more. Who are you with?"},
	"gilt_hands": {"name": "The Gilt-Hands", "leader": "Wenzel Kade", "land": "basalt", "at": "tower", "size": 6, "route": "day", "toll": "coin",
		"meet": "Gold on the stones is anyone's. That's the law up here."},
	"causeway_folk": {"name": "The Causeway Folk", "leader": "Grandfather Teague", "land": "marsh", "size": 5, "route": "never", "toll": "salt",
		"meet": "Causeway's ours. Pay in eels or pay in salt."},
	"gallows_widows": {"name": "The Widows of the Gallows Road", "leader": "Brenna Stook", "land": "", "size": 7, "town": "gallowmere", "dir": Vector2(0, -1), "dist": 400.0,
		"route": "dawn", "toll": "coin", "meet": "We're not after you. Unless you're Wall."},
}
## The procedural fill (the road ledger, section 5): names, leaders and the raiders' hails.
const FIRST := ["The Salt", "The Ash", "The Hungry", "The Cold", "The Red", "The Last", "The Little", "The Grey", "The Long", "The Lean"]
const SECOND := ["Hands", "Road", "Lot", "Pans", "Boys", "Widows", "Crew", "Dogs", "Wagon", "Kin"]
const LEADERS := ["Arn", "Bett", "Cole", "Dana", "Eamon", "Fritha", "Gil", "Hana", "Isak", "Jem", "Kesh", "Lark", "Moll", "Ned", "Oona", "Piers", "Quin", "Roz", "Sten", "Tova"]
const BYNAMES := ["Half-Ear", "the Tall", "Salt-Hand", "Two-Guns", "the Widow", "Slow", "the Preacher", "Bootless", "the Quiet", "Red"]
const HAILS := ["Salt or blood. Choose quick.", "That's far enough. What are you carrying?", "Road's ours today. Pay or go round.",
	"Hands where I can see them. Now talk.", "We're hungry. You don't look hungry.", "Toll's a sack. Or that gun.",
	"Easy. Nobody needs to bleed today.", "You're alone. That's brave. Or stupid."]
## The lands a drawn band may hold, and how many each holds at most (the ledger allows three).
const FILL_LANDS := ["ash", "dunes", "forest", "salt", "marsh", "basalt"]
const FILL_EACH := 2
const FILL_CLEAR := 300.0     ## no drawn band camps this near a town

## What is said after the answer (Road lines, 3)
const AFTER := {
	"paid": ["Smart. Go on, then.", "Pleasure doing business. Mind the next lot.", "We'll remember you paid. Some don't."],
	"believed": ["Didn't know. No harm done.", "Go on, then. And tell them we let you by."],
	"caught": ["Liar. Get them.", "Never heard of you. Neither has anyone."],
	"fed": ["...Thank you. Nobody's done that.", "You're mad. Sit down. Sit down.", "We owe you now. We pay what we owe."],
	"owed": ["It's the one who fed us. Let them by."],
	"fight": ["Your choice.", "Should've paid."],
}
## The pilgrim's answers (Road lines, 2)
const SAY := {"pay": "Take it. Let me pass.", "standing": "The town knows my name. Ask them.", "bluff": "Your town would hang you for this.",
	"food": "You're hungry. Eat. Then talk.", "fight": "No."}

const BUILD := 140.0     ## a band is built as bodies when a pilgrim comes this near
const LEAVE := 280.0     ## and goes back to being a row when all are this far
const HAIL_R := 26.0     ## its leader hails one this near
const ANSWER_SECS := 8.0
const TOLL_EACH := 3      ## salt asked for each of the band (the waste's coin; a "coin" band asks half again)
const BLUFF_ODDS := 0.35
const FOOD_GIVE := 2

var w
var rows := {}         ## (host) id -> the band: its kind (written or drawn), name, leader, land, camp, road, route, size,
                       ## meet, toll, and how it stands: alive, mood ("wary", "owed", "hostile"), let_day, met, broken
var built := {}        ## (host) id -> its foes while it stands about
var hailing := {}      ## (host) id -> {by, t}: a hail waiting for its answer
var _t := 0.0
var _laid := false
var answered := []     ## (testing aid) the answers settled: [id, answer, outcome]


func setup(world) -> WBands:
	w = world
	return self


static func on() -> bool:
	return Game.road_bands


# ---------------------------------------------------------------- the rows

## (host) Lays the bands once a world is raised: the written ones at their camps, then the drawn ones by the seed.
## Kept rows (from a save) keep how they stand.
func lay() -> void:
	if _laid or w.terrain == null:
		return
	_laid = true
	var kept := rows.duplicate(true)
	rows.clear()
	var rr := RandomNumberGenerator.new()
	for id in WRITTEN:
		var b: Dictionary = WRITTEN[id]
		rr.seed = hash([int(w.world_seed), id])
		var camp := _camp_for(b, rr)
		if camp == Vector3.INF:
			continue
		rows[id] = _row(id, b, camp, true)
	for land in FILL_LANDS:
		for n in FILL_EACH:
			rr.seed = hash([int(w.world_seed), land, n, "band"])
			var camp := _open_spot(land, rr)
			if camp == Vector3.INF:
				continue
			var id := "%s_%d" % [land, n]
			var b := {"name": "%s %s" % [FIRST[rr.randi() % FIRST.size()], SECOND[rr.randi() % SECOND.size()]],
				"leader": "%s %s" % [LEADERS[rr.randi() % LEADERS.size()], BYNAMES[rr.randi() % BYNAMES.size()]],
				"land": land, "size": rr.randi_range(3, 5), "route": "day" if rr.randf() < 0.6 else "dawn",
				"toll": "salt" if rr.randf() < 0.5 else "coin", "meet": HAILS[rr.randi() % HAILS.size()]}
			rows[id] = _row(id, b, camp, false)
	for id in kept:
		if rows.has(id):
			for k in ["alive", "mood", "let_day", "met", "broken"]:
				if (kept[id] as Dictionary).has(k):
					rows[id][k] = kept[id][k]


func _row(id: String, b: Dictionary, camp: Vector3, written: bool) -> Dictionary:
	return {"id": id, "written": written, "name": b.name, "leader": b.leader, "land": b.land, "camp": camp, "road": _road_near(camp),
		"route": b.route, "size": int(b.size), "meet": b.meet, "toll": b.toll, "alive": int(b.size), "mood": "wary", "let_day": -1,
		"met": false, "broken": false}


## Where a written band camps: from its town, at a ford if it keeps one, or at a landmark of its land.
func _camp_for(b: Dictionary, rr: RandomNumberGenerator) -> Vector3:
	if b.has("town") and WPlaces.SETTLEMENTS.has(str(b.town)):
		var c: Vector2 = WPlaces.spos(str(b.town))
		if b.get("ford", false):
			var best := Vector3.INF
			for ru in w.ruins:
				if str(ru.kind) == "ford" and Vector2(ru.pos.x, ru.pos.z).distance_to(c) < 2200.0 and (best == Vector3.INF or Vector2(ru.pos.x, ru.pos.z).distance_to(c) < Vector2(best.x, best.z).distance_to(c)):
					best = ru.pos
			if best != Vector3.INF:
				return _clear(best + Vector3(12, 0, 0))
		var at: Vector2 = c + (b.dir as Vector2).normalized() * (float(b.dist) + float(WPlaces.SETTLEMENTS[str(b.town)].radius))
		return _clear(Vector3(at.x, 0, at.y))
	return _landmark_spot(str(b.land), rr, str(b.get("at", "")))


## A camp at one of a land's old wrecks, camps or towers, drawn by the seed (not one the Hearthless hold).
func _landmark_spot(land: String, rr: RandomNumberGenerator, at := "") -> Vector3:
	var picks: Array = []
	for ru in w.ruins:
		if ru.has("far") or ru.has("isle") or not str(ru.kind) in ["wreck", "camp", "tower", "shrine", "stones", "vault"] or WHearthless.held(w, ru):
			continue
		if str(w.land_at(ru.pos)) == land and w.settlement_at(ru.pos, FILL_CLEAR) == "":
			picks.append(ru)
	var kind_picks := picks.filter(func(ru): return str(ru.kind) == at)
	if not kind_picks.is_empty():
		picks = kind_picks
	if picks.is_empty():
		return _open_spot(land, rr)
	picks.sort_custom(func(a, b): return str(a.id) < str(b.id))
	var ru: Dictionary = picks[rr.randi() % picks.size()]
	return _clear((ru.pos as Vector3) + Vector3(rr.randf_range(-14, 14), 0, rr.randf_range(-14, 14)))


## A spot well inside a land, clear of towns, water and camps; drawn by the seed. INF if none is found.
func _open_spot(land: String, rr: RandomNumberGenerator) -> Vector3:
	var half: float = WTerrain.N * WTerrain.CELL * 0.5
	for i in 80:
		var x := rr.randf_range(-half * 0.92, half * 0.92)
		var z := rr.randf_range(-half * 0.92, half * 0.92)
		var p := Vector3(x, 0, z)
		if str(w.land_at(p)) != land or w.terrain.is_water(x, z, 4.0) or w.settlement_at(p, FILL_CLEAR) != "" or w.base_at(p, 60.0) >= 0:
			continue
		return _clear(p)
	return Vector3.INF


func _clear(p: Vector3) -> Vector3:
	return Vector3(p.x, w.terrain.height_at(p.x, p.z), p.z)


## The point on the old roads nearest a camp, where the band stands on its route (its camp if no road is near).
static func _road_near_of(camp: Vector3, roads: Array) -> Vector3:
	var best := Vector2.INF
	var bd := INF
	var c := Vector2(camp.x, camp.z)
	for road in roads:
		var pts := PackedVector2Array(road[2])
		for i in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(c, pts[i], pts[i + 1])
			var d := q.distance_to(c)
			if d < bd:
				bd = d
				best = q
	if bd > 700.0:
		return camp
	return Vector3(best.x, camp.y, best.y)


func _road_near(camp: Vector3) -> Vector3:
	var p := _road_near_of(camp, WPlaces.roads)
	return _clear(p) if p != camp else camp


## Where a band is at this hour: on its road in its route's hours, else at its camp.
func where(r: Dictionary) -> Vector3:
	var h := float(w.clock)
	var dawn: float = w.weather.dawn()
	var dusk: float = w.weather.dusk()
	var out := false
	match str(r.route):
		"dawn":
			out = h >= dawn and h < dawn + 3.0
		"day":
			out = h >= dawn + 1.0 and h < dusk - 1.0
	return r.road if out else r.camp


# ---------------------------------------------------------------- the host, every second

func _process(delta: float) -> void:
	if not on() or w == null or not w.get("ready_world") or not Net.authority():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	host_tick(1.0)


func host_tick(dt: float) -> void:
	if not _laid:
		lay()
	var tg: Array = w.targets()
	for id in rows:
		var r: Dictionary = rows[id]
		if r.broken:
			continue
		var at := where(r)
		var near := INF
		var who: Node3D = null
		for t in tg:
			var d: float = (t.global_position as Vector3).distance_to(at if not built.has(id) else _centre(id, at))
			if d < near:
				near = d
				who = t
		if built.has(id):
			_tend(id, r, near, who, dt)
		elif near < BUILD and near > 40.0 and int(r.alive) > 0 and not w.night:
			_build(id, r, at)


## Built as bodies about where it is now: the leader first, then the rest.
func _build(id: String, r: Dictionary, at: Vector3) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash([int(w.world_seed), id, int(w.day)])
	var kinds: Array = WHearthless.roster(rr, int(r.alive))
	var foes: Array = []
	for i in kinds.size():
		var f = w._spawn_near(kinds[i], at, 1.0, 7.0, true)
		if f == null:
			continue
		f.set_meta("band", hash(id))
		f.set_meta("ledger", id)
		f.set_meta("hp0", float(f.hp))
		if i == 0:
			f.set_meta("leader", str(r.leader))
		if r.mood != "hostile":
			f.set_meta("parley", true)
		else:
			f.set_meta("ambush", true)
		foes.append(f)
	for f in foes:
		f.set_meta("band_n", foes.size())
	built[id] = foes


func _centre(id: String, fallback: Vector3) -> Vector3:
	for f in built[id]:
		if is_instance_valid(f) and f.is_alive():
			return f.global_position
	return fallback


## A built band, each second: its losses written back, its hail, and back to a row when all have gone.
func _tend(id: String, r: Dictionary, near: float, who: Node3D, dt: float) -> void:
	var foes: Array = built[id]
	var alive: Array = foes.filter(func(f): return is_instance_valid(f) and f.is_alive())
	if alive.is_empty():
		_gone(id, r, 0)
		return
	if near > LEAVE:
		for f in alive:
			f.die(false)
		_gone(id, r, alive.size())
		return
	# Struck while it talks: the talk is over
	if r.mood != "hostile" and alive.any(func(f): return f.has_meta("parley") and float(f.hp) < float(f.get_meta("hp0", f.hp)) - 0.5):
		_turn_hostile(id, r, "", null)
		return
	if not alive.any(func(f): return f.has_meta("parley")):
		return
	var let: bool = r.mood == "owed" or int(r.let_day) == int(w.day)
	if hailing.has(id):
		var hl: Dictionary = hailing[id]
		hl.t = float(hl.t) - dt
		if float(hl.t) <= -2.0:   # (a little longer than the pilgrim's eight seconds, for the word to come back)
			answer(id, int(hl.by), "silent")
		return
	if who == null or near > HAIL_R or let and int(r.get("told_day", -1)) == int(w.day):
		return
	var by: int = w.pid_of(who)
	if let:
		r["told_day"] = int(w.day)
		var line: String = AFTER.owed[0] if r.mood == "owed" else "Paid's paid. Go on."
		w.shared("_w_band_says", [id, _leader_at(id), line])
		return
	r.met = true
	hailing[id] = {"by": by, "t": ANSWER_SECS}
	w.shared("_w_band_hail", [id, by, _leader_at(id), str(r.meet), str(r.name), str(r.leader), toll_of(r), _town_of(r)])


func _leader_at(id: String) -> Vector3:
	for f in built.get(id, []):
		if is_instance_valid(f) and f.is_alive() and f.has_meta("leader"):
			return f.global_position + Vector3(0, 2.1, 0)
	return _centre(id, Vector3.ZERO) + Vector3(0, 2.1, 0)


## The town nearest the band's camp, whose standing it heeds.
func _town_of(r: Dictionary) -> String:
	var best := ""
	var bd := INF
	for k in WPlaces.SETTLEMENTS:
		var d := WPlaces.spos(k).distance_to(Vector2(r.camp.x, r.camp.z))
		if d < bd:
			bd = d
			best = k
	return best


## Back to being a row: how many are left; none left of those built, and it is broken.
func _gone(id: String, r: Dictionary, left: int) -> void:
	built.erase(id)
	hailing.erase(id)
	r.alive = left
	if left <= 0:
		r.broken = true
		var town := _town_of(r)
		w.shared("_w_news", ["band", town])
		w.shared("_w_note", ["%s are broken. The road near %s is quieter." % [str(r.name), WPlaces.place_name(town)]])


# ---------------------------------------------------------------- the answer (host)

## (host) A pilgrim's answer to a hail, or "silent" when none came. Settles how the band stands, and says so.
func answer(id: String, by: int, said: String) -> void:
	if not rows.has(id) or not hailing.has(id):
		return
	var r: Dictionary = rows[id]
	hailing.erase(id)
	var out := ""
	match said:
		"pay":
			r.let_day = int(w.day)
			out = "paid"
		"standing":
			r.let_day = int(w.day)
			out = "believed"
		"bluff":
			out = "believed" if randf() < BLUFF_ODDS else "caught"
			if out == "believed":
				r.let_day = int(w.day)
		"food":
			r.mood = "owed"
			out = "fed"
		_:
			out = "fight"
	answered.append([id, said, out])
	var lines: Array = AFTER[out]
	var line: String = lines[randi() % lines.size()]
	r["told_day"] = int(w.day)
	if out in ["caught", "fight"]:
		_turn_hostile(id, r, line, by)
	else:
		w.shared("_w_band_says", [id, _leader_at(id), line])


func _turn_hostile(id: String, r: Dictionary, line: String, _by) -> void:
	r.mood = "hostile"
	hailing.erase(id)
	if line != "":
		w.shared("_w_band_says", [id, _leader_at(id), line])
	var tg: Array = w.targets()
	for f in built.get(id, []):
		if is_instance_valid(f) and f.is_alive():
			f.remove_meta("parley")
			var t = w.nearest_target(f.global_position)
			if t and f.has_method("_alarm"):
				f._alarm(t.global_position, false)


# ---------------------------------------------------------------- what a pilgrim sees (every machine)

var _ui: WHail

## A band hails: everyone near sees the leader's words over him; the one hailed is asked to answer.
func on_hail(id: String, by: int, at: Vector3, line: String, band_name: String, leader: String, toll: int, town: String) -> void:
	if Net.dedicated or w.player == null:
		return
	if w.player.global_position.distance_to(at) < 60.0:
		speak(at, line)
		w.hud.notify("%s, of %s: \"%s\"" % [leader, band_name, line])
	if by != Net.me():
		return
	if is_instance_valid(_ui):
		_ui.queue_free()
	_ui_toll = toll
	_ui = WHail.new()
	_ui.setup(self, id, line, "%s, of %s" % [leader, band_name], choices(toll, town))
	w.hud.root.add_child(_ui)


## The leader's words over the one standing nearest where the host said they stand (in their own voice), or only
## in the notes if none is near on this machine.
func speak(at: Vector3, line: String) -> bool:
	var best: Node3D = null
	var bd := 6.0
	for e in w.enemies:
		if is_instance_valid(e) and e.is_alive() and e.has_method("_say_line"):
			var d: float = (e.global_position + Vector3(0, 2.1, 0)).distance_to(at)
			if d < bd:
				bd = d
				best = e
	if best == null:
		return false
	best._say_line(best.wound_voice(), line)
	return true


## What the pilgrim can answer, each [key, words, why not (or "")]: the toll if it can be paid; their standing in the
## town the band heeds if it is high enough, else a bluff; food if there is any in the pack; or no.
func choices(toll: int, town: String) -> Array:
	var out: Array = []
	var inv = w.inv
	var tn := WPlaces.place_name(town) if town != "" else "the town"
	var can_pay: bool = inv.count("salt") >= toll
	out.append(["pay", "\"%s\" (%d salt)" % [SAY.pay, toll], "" if can_pay else "Not enough salt."])
	var st := int(w.rep.get(town, 0)) if w.get("rep") != null else 0
	if st >= WTownRoads.HONOUR_FRIEND:
		out.append(["standing", "\"%s knows my name. Ask them.\"" % tn, ""])
	else:
		out.append(["bluff", "\"%s would hang you for this.\"" % tn, ""])
	var food := food_in_pack()
	out.append(["food", "\"%s\" (some food)" % SAY.food, "" if food.size() >= 1 else "No food in your pack."])
	out.append(["fight", "\"%s\"" % SAY.fight, ""])
	return out


## The salt this band asks: so much for each of them still standing, half again for one that asks a coin toll.
static func toll_of(r: Dictionary) -> int:
	return int(ceil(TOLL_EACH * maxi(int(r.get("alive", r.get("size", 4))), 1) * (1.5 if str(r.get("toll", "")) == "coin" else 1.0)))


func food_in_pack() -> Array:
	var out: Array = []
	for s in w.inv.slots:
		if s != null and str(Items.DB.get(s.id, {}).get("kind", "")) == "food" and not out.has(s.id):
			out.append(str(s.id))
	return out


## The pilgrim answers (on their own machine): what is given goes from their pack, and the host is told.
func say(id: String, key: String) -> void:
	match key:
		"pay":
			if w.inv.count("salt") < _ui_toll:
				key = "silent"
			else:
				w.inv.take("salt", _ui_toll)
		"food":
			var left := FOOD_GIVE
			for f in food_in_pack():
				left -= w.inv.take(f, left)
				if left <= 0:
					break
			if left == FOOD_GIVE:
				key = "silent"
	if key != "silent":
		w.hud.notify("You: \"%s\"" % (SAY.get(key, "") if key != "standing" and key != "bluff" else ("I'm known there. Ask them." if key == "standing" else "They'd hang you for this.")))
	w.shared("_rq_band_answer", [id, Net.me(), key])

var _ui_toll := 0


# ---------------------------------------------------------------- kept with the world

func to_data() -> Dictionary:
	var out := {}
	for id in rows:
		var r: Dictionary = rows[id]
		var alive := int(r.alive)
		if built.has(id):
			alive = (built[id] as Array).filter(func(f): return is_instance_valid(f) and f.is_alive()).size()
		out[id] = {"alive": alive, "mood": r.mood, "let_day": r.let_day, "met": r.met, "broken": r.broken}
	return out


func from_data(d) -> void:
	rows.clear()
	built.clear()
	_laid = false
	if not d is Dictionary:
		return
	for id in d:
		var e = d[id]
		if e is Dictionary:
			rows[str(id)] = {"alive": int(e.get("alive", 0)), "mood": str(e.get("mood", "wary")) if str(e.get("mood", "wary")) in ["wary", "owed", "hostile"] else "wary",
				"let_day": int(e.get("let_day", -1)), "met": bool(e.get("met", false)), "broken": bool(e.get("broken", false))}
