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
## Each band wears its colour (the ledger's: white rags at the arm, indigo head-cloths, gold leaf on the brow...; a drawn
## band one no written band wears). From an hour before dusk it sits at a fire at its camp, and one who creeps near
## without coming close enough to be hailed hears it talk (Road lines, 4). Its people say a word as they fall
## (Road lines, 9), and now and then one carries a note (Road lines, 5). A band that is owed greets the one who fed
## it, who may feed it again; a drawn band fed three times comes to the pilgrim's fire as settlers (the ledger, 5).
## The written bands' ends that are a word in a town are told there (ENDS): spoken for to Maud, the eleventh wagon's
## letter to Orla or to Marro, the Ford Lot hired or given up, Brask pardoned, Davey Stook let out or the Widows given up.
## Not yet: the rest of the written bands' turns and ends, their own bodies (they are the Hearthless's, in their colours), and
## the non-raider bands of the ledger.

## The written raider bands of the home lands (the road ledger, section 2). camp: where it is, from a town (dir and
## metres) or at a landmark of its land; route: "dawn" (the first three hours of the day), "day", or "never".
const WRITTEN := {
	"cold_pans": {"colour": Color(0.9, 0.89, 0.84), "wear": "arm", "name": "The Cold Pans", "leader": "Garrow Pike", "land": "ash", "size": 6, "town": "cinderwick", "dir": Vector2(-1, 0), "dist": 600.0,
		"route": "dawn", "toll": "salt", "meet": "Salt or blood. We'll take the salt."},
	"ford_lot": {"colour": Color(0.2, 0.23, 0.52), "wear": "arm", "name": "The Ford Lot", "leader": "Nan Okes", "land": "ash", "size": 5, "town": "hesk", "ford": true, "dir": Vector2(0, 1), "dist": 1000.0,
		"route": "day", "toll": "coin", "meet": "Half the Guild's toll. Fair, isn't it?"},
	"sand_captains": {"colour": Color(0.17, 0.2, 0.5), "wear": "head", "name": "The Sand Captains", "leader": "Ruel Dask", "land": "dunes", "at": "camp", "size": 8, "route": "day", "toll": "salt",
		"meet": "Orla's road? Then you owe me a wagon."},
	"seventh_gate": {"colour": Color(0.48, 0.49, 0.5), "wear": "coat", "name": "The Seventh Gate", "leader": "Sergeant Brask", "land": "salt", "at": "vault", "size": 6, "route": "day", "toll": "coin",
		"meet": "Wall-coat? No. Not any more. Who are you with?"},
	"gilt_hands": {"colour": Color(0.95, 0.76, 0.3), "wear": "brow", "name": "The Gilt-Hands", "leader": "Wenzel Kade", "land": "basalt", "at": "tower", "size": 6, "route": "day", "toll": "coin",
		"meet": "Gold on the stones is anyone's. That's the law up here."},
	"causeway_folk": {"colour": Color(0.78, 0.62, 0.2), "wear": "arm", "name": "The Causeway Folk", "leader": "Grandfather Teague", "land": "marsh", "size": 5, "route": "never", "toll": "salt",
		"meet": "Causeway's ours. Pay in eels or pay in salt."},
	# The Far Shores (the ledger, 4): the raider bands, near the towns whose roads they work
	"unhearthed": {"colour": Color(0.5, 0.52, 0.55), "wear": "coat", "name": "The Unhearthed", "leader": "Bjarni Unhearthed", "land": "", "size": 4, "town": "hearthholm", "far": true,
		"dir": Vector2(1, 0.4), "dist": 650.0, "route": "day", "toll": "coin", "meet": "Hearthless. Yes. Want to make something of it?"},
	"cistern_takers": {"colour": Color(0.3, 0.68, 0.66), "wear": "arm", "name": "The Cistern-Takers", "leader": "Zara Nadir", "land": "", "size": 7, "town": "shadewell", "far": true,
		"dir": Vector2(-0.6, 1), "dist": 600.0, "route": "day", "toll": "salt", "meet": "Water. Not coin. Water, or we take it."},
	"grey_mares": {"colour": Color(0.62, 0.62, 0.6), "wear": "ribbon", "name": "The Grey Mares", "leader": "Kasim the Laughing", "land": "", "size": 6, "town": "hornring", "far": true,
		"dir": Vector2(0.3, -1), "dist": 700.0, "route": "day", "toll": "coin", "meet": "Ha! You ride a cat. We ride what we find."},
	"shell_pickers": {"colour": Color(0.82, 0.16, 0.12), "wear": "head", "name": "The Shell-Pickers", "leader": "Big Dorrit", "land": "", "size": 5, "town": "hatchpost", "far": true,
		"dir": Vector2(-1, -0.3), "dist": 500.0, "route": "never", "toll": "coin", "meet": "Trench is ours. Shells are ours. You're not."},
	"gallows_widows": {"colour": Color(0.06, 0.06, 0.07), "wear": "ribbon", "name": "The Widows of the Gallows Road", "leader": "Brenna Stook", "land": "", "size": 7, "town": "gallowmere", "dir": Vector2(0, -1), "dist": 400.0,
		"route": "dawn", "toll": "coin", "meet": "We're not after you. Unless you're Wall."},
}
## The procedural fill (the road ledger, section 5): names, leaders and the raiders' hails.
const FIRST := ["The Salt", "The Ash", "The Hungry", "The Cold", "The Red", "The Last", "The Little", "The Grey", "The Long", "The Lean"]
const SECOND := ["Hands", "Road", "Lot", "Pans", "Boys", "Widows", "Crew", "Dogs", "Wagon", "Kin"]
const LEADERS := ["Arn", "Bett", "Cole", "Dana", "Eamon", "Fritha", "Gil", "Hana", "Isak", "Jem", "Kesh", "Lark", "Moll", "Ned", "Oona", "Piers", "Quin", "Roz", "Sten", "Tova"]
const BYNAMES := ["Half-Ear", "the Tall", "Salt-Hand", "Two-Guns", "the Widow", "Slow", "the Preacher", "Bootless", "the Quiet", "Red"]
## Colours no written band wears, for the drawn ones (the ledger, 5: "No drawn band uses a written band's colour")
const FILL_COLOURS := [Color(0.62, 0.24, 0.12), Color(0.33, 0.42, 0.2), Color(0.2, 0.47, 0.46), Color(0.42, 0.22, 0.36), Color(0.55, 0.12, 0.12), Color(0.5, 0.38, 0.26)]
const FILL_WEAR := ["arm", "head", "arm", "ribbon"]
## One line of past, each drawn band its own (the ledger, 5); at their fire they say it last (Road lines, 4: "then
## one of its own"), in their own mouths
const PAST_SAID := ["We lost our pans in the collapse.", "Turned us out of the Crossing when the gates shut.", "We ran from a Hunger Night. Never went back.",
	"Nobody fed us. Not for a long time.", "We were a caravan once.", "We buried everyone at the last camp.", "Our elder walked into the dark.",
	"We were guards. Until the pay stopped."]
## Overheard at a raiders' fire (Road lines, 4)
const FIRE_TALK := ["Three nights on boiled boot. I'm done with boot.", "Saw a light on the hill. Someone lit a fire. Up there.",
	"If the fires come back, what's left for us?", "My mother's in Cinderwick. She thinks I'm dead.", "Don't sleep with your back to the dark.",
	"The Wardens hanged Col. Hanged him at the ford.", "We should go in. Ask for work. They'd hang us.", "Who took the first watch? Not me. Not again."]
## Each written band's own line at its fire (Road lines, 4: "then one of its own from the road ledger"): its want, or
## its past, in its own mouths
const OWN_TALK := {
	"cold_pans": "Prynne can't see the pans any more. He wants to die inside the wall.",
	"ford_lot": "Four hundred times I paid Corrigan's toll. Four hundred.",
	"sand_captains": "It wasn't my wagon that went into the lurker's run. It was his order.",
	"seventh_gate": "Ree still counts that night. Every night.",
	"gilt_hands": "Grandfather gilded that face every year. The gold is owed.",
	"causeway_folk": "Agathe went back into the tar. I watched her go. I didn't follow.",
	"gallows_widows": "Davey's fifteen now. Fifteen, behind their door.",
	"unhearthed": "I never swore it. Not on any ring that was true.",
	"cistern_takers": "Thirty mouths, and Marah wants coin for water.",
	"grey_mares": "No cats, no herd, the Riders said. Then we'll find our own herd.",
	"shell_pickers": "Two fingers last spring. Which shell's a dud? Nobody knows.",
}
## A drawn band's want, each with a way to end it without a fight (the ledger, 5): what the table calls it, what
## they say of it at their fire, what the pilgrim may offer when hailed, and how it is heard when it is done. (Of the
## table's wants, those that need a town's word, an escort or a proof are not drawn yet.)
const WANTS := {
	"food": {"text": "Food for the winter", "fire": "Winter's coming and there's nothing in the sacks.", "offer": "", "note": ""},
	"cure": {"text": "A cure for a sick one", "fire": "The fever's worse tonight. Nothing we have helps.", "offer": "Give them a salve for their sick one.",
		"note": "%s took the salve to their sick one, and left the road."},
	"debt": {"text": "Coin for a debt", "fire": "We owe, and they'll come for what we owe.", "offer": "Pay what they owe (%d coin).",
		"note": "%s paid what they owed, and left the road."},
	"settle": {"text": "A place to settle", "fire": "Somewhere to stop. That's all I want. Somewhere to stop.", "offer": "There's room at my fire.",
		"note": ""},
	# (Peoples and factions: the hail's fifth answer, take a job.) One of theirs held in the nearest town: the pilgrim
	# gives their word to speak for them there, and does, at Kin. Then the band is owed, and stays on the road.
	"held": {"text": "One of theirs held in a town", "fire": "They've got one of ours in the cells. We don't leave without them.",
		"offer": "I'll speak for your lost one at %s.", "note": "%s's lost one walked free. They're owed now."},
}
const PICK_WANTS := ["food", "cure", "debt", "settle"]   ## what a drawn band is rolled to want (as it always was)
const HELD_ODDS := 4   ## one drawn band in this many wants one of theirs back instead (by its id, not the roll)
## Said at the town when the pilgrim speaks for them: [at Kin, not yet]
const SAY_JOB := "Then go and say it. We'll wait."
const SPEAK_FOR := "Speak for the one %s are missing."
const SPOKEN := ["\"For you? Then they walk. Tell them to come to the gate at dusk.\"", "\"Speak for a raider? You're not kin here. Not yet.\""]
const DEBT_EACH := 4         ## coin a head, for a band's debt

const TALK_R := 50.0       ## a pilgrim this near the fire (and farther than a hail) hears them talk
const TALK_EVERY := 6.0
## Notes on bodies (Road lines, 5): the written bands' own, each found once in a world; and those any may carry.
## A note in quotes is read out; one without is only seen.
const LETTER_OF := {"sand_captains": "\"The eleventh wagon. Marro's mark. Tell Orla.\"", "gallows_widows": "\"Davey is in the barracks. Second door. They feed him.\"",
	"gilt_hands": "\"Gold from the face. It's ours. It was always ours.\""}
const LETTERS := ["\"Back by dark. Don't eat the stew.\"", "\"Ma, I'm alive. Don't tell Da.\"", "\"Owed: two salt to Nan. One to Big Asa.\"",
	"\"If you find this, I didn't make it home. Home is the Kiln.\"", "\"Meet at the gutted inn. Bring the boy.\"",
	"A list of names with lines through all but one.", "A child's drawing of a cat, folded small.", "A letter that ends mid-word."]
const NOTE_ODDS := 0.3     ## of a fallen one, that a note is on them (one a meeting at most)
## The dying (Road lines, 9): said once, quietly
const DYING := ["Tell my mother... no. Don't tell her.", "Should've paid. Should've... paid.", "Cold. It's cold out here."]
const DYING_WALL := "Open the gate. Just open it."
const DYING_ODDS := 0.5
const SETTLE_FED := 3      ## a drawn band spared and fed this many times (on as many days) may come to the pilgrim's fire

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
var talked := []       ## (testing aid) what was said at the fires
var ended := []        ## (testing aid) the ends seen done: [id, end]
var road_met := []     ## (testing aid) the bands the road's meetings drew
var dress_got := []    ## (testing aid) the dressings heard
var notes_left := []   ## (testing aid) the notes left on the fallen
var _dead_seen := {}   ## (host) id -> the fallen already looked at
var _noted := {}       ## (host) id -> whether this meeting has left a note


func setup(world) -> WBands:
	w = world
	return self


## Whether the bands are on: the host's switch (Game.road_bands), which a joiner is told (host_on).
static var host_on := false

static func on() -> bool:
	if Net.online and not Net.authority():
		return host_on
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
				"toll": "salt" if rr.randf() < 0.5 else "coin", "meet": HAILS[rr.randi() % HAILS.size()],
				"colour": FILL_COLOURS[rr.randi() % FILL_COLOURS.size()], "wear": FILL_WEAR[rr.randi() % FILL_WEAR.size()], "past": rr.randi() % PAST_SAID.size(), "want": PICK_WANTS[rr.randi() % PICK_WANTS.size()]}
			if posmod(hash("held:" + id), HELD_ODDS) == 0:
				b.want = "held"
			rows[id] = _row(id, b, camp, false)
	for id in kept:
		if rows.has(id):
			for k in KEPT:
				if (kept[id] as Dictionary).has(k):
					rows[id][k] = kept[id][k]


## What of a row is kept with the world: how the band stands
const KEPT := ["alive", "mood", "let_day", "met", "broken", "fed", "fed_day", "settle", "settled", "letter"]


func _row(id: String, b: Dictionary, camp: Vector3, written: bool) -> Dictionary:
	return {"id": id, "written": written, "name": b.name, "leader": b.leader, "land": b.land, "camp": camp, "road": _road_near(camp),
		"route": b.route, "size": int(b.size), "meet": b.meet, "toll": b.toll, "colour": b.colour, "wear": b.wear, "past": int(b.get("past", -1)), "want": str(b.get("want", "")),
		"alive": int(b.size), "mood": "wary", "let_day": -1, "met": false, "broken": false, "fed": 0, "fed_day": -1, "settle": false,
		"settled": false, "letter": false}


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
		if b.get("far", false):
			# A far shore's band: on its own isle's dry ground, turning from its way until it finds some
			for i in 16:
				var d := (b.dir as Vector2).normalized().rotated(i * TAU / 16.0)
				for k in [1.0, 0.7, 0.45]:
					var q: Vector2 = c + d * (float(b.dist) * k + float(WPlaces.SETTLEMENTS[str(b.town)].radius))
					if w.terrain.height_at(q.x, q.y) > WIsles.SEA_Y + 0.8 and w.settlement_at(Vector3(q.x, 0, q.y), 100.0) == "":
						return _clear(Vector3(q.x, 0, q.y))
			return Vector3.INF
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


## From an hour before dusk until dawn, a band sits at the fire at its camp.
func fire_hours() -> bool:
	var h := float(w.clock)
	return h >= float(w.weather.dusk()) - 1.0 or h < float(w.weather.dawn())


## (host) The road's meetings (Wasteland._road_event) draw from the ledger: of the Hearthless the road would have
## put ahead, ROAD_SHARE are a band of the ledger instead, the nearest of the land that is about and not built, met
## where the road put them for the rest of the day. Whether one was met.
const ROAD_SHARE := 0.5
const ROAD_REACH := 2500.0

func road_meet(at: Vector3) -> bool:
	if not on() or not Net.authority():
		return false
	if not _laid:
		lay()
	var land := str(w.land_at(at))
	var best := ""
	var bd := ROAD_REACH
	for id in rows:
		var r: Dictionary = rows[id]
		if r.broken or r.settled or int(r.alive) <= 0 or built.has(id) or w.flags.has("bandgone_" + str(id)) or str(r.land) != land:
			continue
		var d: float = (r.camp as Vector3).distance_to(at)
		if d < bd:
			bd = d
			best = id
	if best == "":
		return false
	var r: Dictionary = rows[best]
	r["roam"] = at
	r["roam_day"] = int(w.day)
	_build(best, r, at)
	road_met.append(best)
	return true


## Where a band is at this hour: where the road met it today; else on its road in its route's hours, else at its camp.
func where(r: Dictionary) -> Vector3:
	if int(r.get("roam_day", -1)) == int(w.day):
		return r.roam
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

var _rule_t := 0.0

func _process(delta: float) -> void:
	if w == null or not w.get("ready_world"):
		return
	if Net.online and Net.authority():
		# The host's switch, told to the fellowship now and then (and so to one who has just come)
		_rule_t -= delta
		if _rule_t <= 0.0:
			_rule_t = 5.0
			w.shared("_w_band_rule", [Game.road_bands])
	if not on():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	if not _laid:
		lay()
	if Net.authority():
		host_tick(1.0)
	if not Net.dedicated:
		see_tick()


func host_tick(dt: float) -> void:
	if not _laid:
		lay()
	var tg: Array = w.targets()
	for id in rows:
		var r: Dictionary = rows[id]
		if r.broken or r.settled:
			continue
		if r.settle and not built.has(id):
			_settle_tick(id, r, dt)
		if str(r.get("want", "")) == "held" and w.flags.has("bandjobdone_" + id) and not w.flags.has("bandend_%s_held" % id):
			end_band(id, "held")   # (a joiner spoke for them)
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
		elif near < BUILD and near > 40.0 and int(r.alive) > 0:
			_build(id, r, at)


## Built as bodies about where it is now: the leader first, then the rest.
func _build(id: String, r: Dictionary, at: Vector3) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash([int(w.world_seed), id, int(w.day)])
	var kinds: Array = WHearthless.roster(rr, int(r.alive), WHearthless.early(w))
	var foes: Array = []
	var by_fire: bool = at == r.camp and fire_hours()
	for i in kinds.size():
		var f = w._spawn_near(kinds[i], at, 2.6, 4.2, true) if by_fire else w._spawn_near(kinds[i], at, 1.0, 7.0, true)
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
	_dead_seen[id] = {}
	_noted[id] = false
	w.shared("_w_band_dress", [foes.map(func(f): return int(f.net_id)), r.colour, str(r.wear)])


func _centre(id: String, fallback: Vector3) -> Vector3:
	for f in built.get(id, []):
		if is_instance_valid(f) and f.is_alive():
			return f.global_position
	return fallback


## A built band, each second: its losses written back, its hail, and back to a row when all have gone.
func _tend(id: String, r: Dictionary, near: float, who: Node3D, dt: float) -> void:
	var foes: Array = built[id]
	var alive: Array = foes.filter(func(f): return is_instance_valid(f) and f.is_alive())
	_fallen(id, r, foes)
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
	if who != null and near > HAIL_R and near < TALK_R and where(r) == r.camp and fire_hours() and r.mood != "hostile":
		_talk(id, r, dt)
		return
	if who == null or near > HAIL_R or let and int(r.get("told_day", -1)) == int(w.day):
		return
	var by: int = w.pid_of(who)
	if r.mood == "owed":
		# The one who fed them: let by, and asked if there is more
		r["told_day"] = int(w.day)
		hailing[id] = {"by": by, "t": ANSWER_SECS}
		w.shared("_w_band_hail", [id, by, _leader_at(id), str(AFTER.owed[0]), str(r.name), str(r.leader), -1, _town_of(r)])
		return
	if let:
		r["told_day"] = int(w.day)
		w.shared("_w_band_says", [id, _leader_at(id), "Paid's paid. Go on."])
		return
	if not r.met:
		w.shared("_w_flag", ["bandmet_" + id])   # (met: a town may now be told of them)
	r.met = true
	hailing[id] = {"by": by, "t": ANSWER_SECS}
	var meet := GILT_HAIL if id == GILT and gilt_turn(w) else str(r.meet)
	w.shared("_w_band_hail", [id, by, _leader_at(id), meet, str(r.name), str(r.leader), toll_of(r), _town_of(r)])


## At their fire, with one listening from the dark: two or three of the raiders' lines, then (a drawn band) its own.
## Once a night.
func _talk(id: String, r: Dictionary, dt: float) -> void:
	var night_of := int(w.day) - (1 if float(w.clock) < float(w.weather.dawn()) else 0)
	if int(r.get("talk_night", -99)) != night_of:
		r["talk_night"] = night_of
		var rr := RandomNumberGenerator.new()
		rr.seed = hash([int(w.world_seed), id, night_of])
		var pool: Array = FIRE_TALK.duplicate()
		var lines: Array = []
		for n in 2 + rr.randi() % 2:
			lines.append(pool.pop_at(rr.randi() % pool.size()))
		if int(r.past) >= 0:
			lines.append(PAST_SAID[int(r.past)])
		elif OWN_TALK.has(id):
			lines.append(OWN_TALK[id])
		if WANTS.has(str(r.get("want", ""))):
			lines.insert(lines.size() - 1 if int(r.past) >= 0 else lines.size(), str(WANTS[str(r.want)].fire))
		r["talk"] = lines
		r["talk_t"] = 1.0
	var lines: Array = r.get("talk", [])
	if lines.is_empty():
		return
	r["talk_t"] = float(r.get("talk_t", 0.0)) - dt
	if float(r.talk_t) > 0.0:
		return
	r["talk_t"] = TALK_EVERY
	var alive: Array = built[id].filter(func(f): return is_instance_valid(f) and f.is_alive())
	if alive.is_empty():
		return
	var f: Node3D = alive[randi() % alive.size()]
	talked.append(lines[0])
	if WANTS.has(str(r.get("want", ""))) and lines[0] == str(WANTS[str(r.want)].fire) and not w.flags.has("bandheard_" + id):
		w.shared("_w_flag", ["bandheard_" + id])   # (what they want is known: the journal says it)
	w.shared("_w_band_says", [id, f.global_position + Vector3(0, 2.1, 0), str(lines.pop_front())])


## Those of a band who have fallen since the last look: a word from some as they go, and now and then a note on one.
func _fallen(id: String, r: Dictionary, foes: Array) -> void:
	var seen: Dictionary = _dead_seen.get(id, {})
	for f in foes:
		if not is_instance_valid(f) or f.is_alive() or seen.has(f.get_instance_id()):
			continue
		seen[f.get_instance_id()] = true
		var at: Vector3 = f.global_position
		if randf() < DYING_ODDS:
			w.shared("_w_band_dying", [at + Vector3(0, 0.6, 0), DYING_WALL if id == "seventh_gate" and randf() < 0.5 else DYING[randi() % DYING.size()]])
		var text := ""
		var flag := ""
		if LETTER_OF.has(id) and not r.letter:
			r.letter = true
			text = LETTER_OF[id]
			flag = "bandnote_" + id
		elif not _noted.get(id, false) and randf() < NOTE_ODDS:
			text = LETTERS[randi() % LETTERS.size()]
		if text != "":
			_noted[id] = true
			notes_left.append(text)
			w.shared("_w_band_note", [at + Vector3(0.5, 0, 0.3), text, flag])
	_dead_seen[id] = seen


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
		w.shared("_w_flag", ["bandgone_" + id])
		w.shared("_w_flag", ["bandslain_" + id])   # (put down: a price on them may be claimed)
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
	if said == "job" and not r.written and str(r.get("want", "")) == "held":
		answered.append([id, said, "job"])
		r.let_day = int(w.day)
		var tk := _town_of(r)
		if not w.flags.has(job_flag(id, tk)):
			w.shared("_w_flag", [job_flag(id, tk)])
		w.shared("_w_band_says", [id, _leader_at(id), SAY_JOB])
		return
	if said in ["cure", "debt", "settle"] and not r.written and str(r.get("want", "")) == said:
		answered.append([id, said, said])
		w.shared("_w_band_says", [id, _leader_at(id), AFTER.fed[2]])   # "We owe you now. We pay what we owe."
		if said == "settle":
			for f in built.get(id, []):
				if is_instance_valid(f) and f.is_alive():
					f.die(false)
			built.erase(id)
			r.settle = true
			r["settle_t"] = 0.0
			_settle_tick(id, r, 0.0)
		else:
			end_band(id, said)
		return
	if id == CAUSEWAY and said in ["grease", "moss"]:
		answered.append([id, said, said])
		if said == "grease":
			r["told_day"] = int(w.day)
			r.let_day = int(w.day)
			w.shared("_w_band_says", [id, _leader_at(id), "Grease? For moss? Take it, take it. We've more grease than legs."])
		else:
			w.shared("_w_band_says", [id, _leader_at(id), AFTER.fed[2]])
			end_band(id, "moss")
		return
	if said == "share" and id == GILT:
		answered.append([id, said, "share"])
		w.shared("_w_band_says", [id, _leader_at(id), "Ma Kade will weigh it twice. Go on, and go well."])
		end_band(id, "share")
		return
	if r.mood == "owed" and said != "food" and said != "fight":
		answered.append([id, said, "pass"])
		return   # (they let the one who fed them by, and ask nothing)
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
			if not w.flags.has("bandowed_" + id):
				w.shared("_w_flag", ["bandowed_" + id])
			if int(r.fed_day) != int(w.day):
				r.fed_day = int(w.day)
				r.fed = int(r.fed) + 1
				if not r.written and int(r.fed) >= SETTLE_FED:
					r.settle = true
		_:
			out = "fight"
	answered.append([id, said, out])
	var lines: Array = AFTER[out]
	var line: String = lines[randi() % lines.size()]
	if out == "fed" and r.settle:
		line = AFTER.fed[2]   # "We owe you now. We pay what we owe."
	r["told_day"] = int(w.day)
	if out in ["caught", "fight"]:
		_turn_hostile(id, r, line, by)
	else:
		w.shared("_w_band_says", [id, _leader_at(id), line])


func _turn_hostile(id: String, r: Dictionary, line: String, _by) -> void:
	if r.mood != "hostile":
		w.shared("_w_flag", ["bandfoe_" + id])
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


## (host) A drawn band fed three times comes to a fire of the fellowship's that has room (WSettlers.room_at): its
## leader and one more, as settlers; the rest go their way. With no room yet, it waits, and the fellowship is told so once.
func _settle_tick(id: String, r: Dictionary, dt: float) -> void:
	r["settle_t"] = float(r.get("settle_t", 0.0)) - dt
	if float(r.settle_t) > 0.0:
		return
	r["settle_t"] = 30.0
	var fire := fire_with_room(r.camp)
	if fire < 0:
		if not r.get("told_room", false):
			r["told_room"] = true
			w.shared("_w_note", ["%s would come to your fire, if it had room for them." % str(r.name)])
		return
	var stp: int = w.settlers.step_at(fire)
	var jobs: Array = WSettlers.JOBS.keys().filter(func(j): return int(WSettlers.JOBS[j].get("step", 0)) <= stp)
	var names: Array = [str(r.leader).split(" ")[0]]
	if int(r.alive) > 1:
		names.append(WSettlers.NAMES[randi() % WSettlers.NAMES.size()])
	var came: Array = []
	for nm in names:
		if not w.settlers.room_at(fire):
			break
		var job: String = jobs[randi() % jobs.size()]
		var wl: Array = WSettlers.WANTS[job]
		w.shared("_w_settler", [{"id": int(w.settlers._next) + came.size(), "fire": fire, "job": job, "name": nm, "seed": randi(), "want": wl[randi() % wl.size()]}])
		came.append(nm)
	r.settled = true
	r.settle = false
	w.shared("_w_flag", ["bandsettled_" + id])
	w.shared("_w_flag", ["bandgone_" + id])
	w.shared("_w_note", ["%s of %s came to your fire to stay. The rest have gone their way." % [" and ".join(came), str(r.name)]])


# ---------------------------------------------------------------- turns and ends, in town (the ledger, 2)

## The written bands' ends that are a word in town: [band, who is told, what the pilgrim says, what is said back,
## the end's key, how the band goes ("in": it leaves the road for good, and lives; "taken": it is broken),
## what it needs (flags, standing in the town of the one told: "trusted" or "kin"; "friendly": not hostile),
## the note when it is done, and what follows (rep: +1 to a town; salt: paid to the one who told)].
const ENDS := [
	{"band": "cold_pans", "who": "maud", "end": "inside", "goes": "in", "needs": ["bandmet_cold_pans"], "standing": "trusted", "friendly": true,
		"say": "Garrow Pike and the Cold Pans want to come home.",
		"reply": "Garrow stole from the salt store in a hungry winter, and I put him out for it. Nine years. Prynne is half blind now, and the boy was seven when they went. You are trusted here, so I will hear you. Tell them the west gate is open at dawn. Once.",
		"note": "The Cold Pans came in at Cinderwick's west gate at dawn. The pans have two more diggers.", "rep": "cinderwick"},
	{"band": "sand_captains", "who": "orla", "end": "orla", "goes": "in", "needs": ["bandnote_sand_captains"],
		"say": "A letter from one of Ruel Dask's men. It names the eleventh wagon.",
		"reply": "Marro's mark. On the eleventh. He had it driven into the lurker's run, and I put Ruel out for it. Tell Ruel to come in. I will say it to his face, in front of every driver: it was not his fault.",
		"note": "Ruel Dask walked into the Crossing and stood at Orla's wagons again. Marro did not come out to see it."},
	{"band": "sand_captains", "who": "hesk_marro", "end": "marro", "goes": "taken", "needs": ["bandnote_sand_captains"], "salt": 120,
		"say": "A letter with your mark on it. About the eleventh wagon.",
		"reply": "Where did you find this? No. Do not tell me. Here: for your trouble, and for your memory, which I think is poor.",
		"note": "Word on the dune road: Ruel Dask was found dead in a dune. The Sand Captains have scattered."},
	{"band": "ford_lot", "who": "orla", "end": "keepers", "goes": "in", "needs": ["bandmet_ford_lot"], "friendly": true,
		"say": "Nan Okes and the Ford Lot could keep a crossing for you. One the Guild won't see.",
		"reply": "Half Corrigan's toll and no Guild book to write it in? Tell Nan she has work. Ford-keepers, on my wagons' road.",
		"note": "The Ford Lot keep the old ford for Orla's wagons now."},
	{"band": "ford_lot", "who": "varro", "end": "wardens", "goes": "taken", "needs": ["bandmet_ford_lot"],
		"say": "The Ford Lot take tolls at the old ford below the bridge.",
		"reply": "Then they take them from my road. The Wardens will see to it.",
		"note": "The Road Wardens took the Ford Lot at the old ford.", "rep": "hesk"},
	{"band": "seventh_gate", "who": "varro", "end": "pardon", "goes": "in", "needs": ["bandmet_seventh_gate"], "standing": "kin", "friendly": true,
		"say": "Sergeant Brask asks for a pardon. He was right about the gate.",
		"reply": "Brask left the wall the night the gates shut on the cast-out. A child died out there that night. I heard it. You are Kin to this wall, and you have walked the flats. He is pardoned. And the gate will open to the cast-out, when a town speaks for them.",
		"note": "Sergeant Brask and the Seventh Gate came in from the flats, pardoned."},
	{"band": "gallows_widows", "who": "varro", "end": "davey", "goes": "in", "needs": ["bandnote_gallows_widows"], "standing": "kin", "friendly": true,
		"say": "Brenna Stook's boy, Davey. He's in your barracks for his father's crimes.",
		"reply": "The Stook boy. He was twelve. He has done nothing in here but sweep. You are Kin to this wall, so I will sign it. Take him to his mother, and tell her the Gallowmere road is not hers any more.",
		"note": "Davey Stook walked out of the barracks to his mother. The Widows have settled at Gallowmere, which needed hands.", "rep": "gallowmere"},
	{"band": "gilt_hands", "who": "", "end": "share", "goes": "in", "needs": ["lair_basalt"],
		"say": "", "reply": "", "note": "The Gilt-Hands took their share of the Idol's gilt and left the heights, rich, and kinder for it."},
	{"band": "unhearthed", "who": "sigrun", "end": "named", "goes": "in", "needs": ["bandmet_unhearthed", "done_frost2"], "friendly": true,
		"say": "Bjarni Unhearthed says his oath was sworn on a false ring. The true one is back at the Thing.",
		"reply": "Then the oath was sworn on nothing, and the outlawry with it. Bring him to the Thing-field. I will say his hearth's name aloud, and the dead may listen.",
		"note": "Sigrun named Bjarni's hearth again at the Thing. The Unhearthed have a hearth.", "rep": "hearthholm"},
	{"band": "grey_mares", "who": "yeva", "end": "herders", "goes": "in", "needs": ["bandmet_grey_mares"], "friendly": true,
		"say": "Kasim's Grey Mares want a herd of their own. I'll vouch for them.",
		"reply": "The old mares, then. They are slow and they are stubborn, and so is Kasim. If you vouch, he eats at my fire. If he steals, you answer for it.",
		"note": "The Grey Mares are herders at Hornring now. Esen rides with the herd.", "rep": "hornring"},
	{"band": "cistern_takers", "who": "tobiah", "end": "spring", "goes": "in", "needs": ["bandmet_cistern_takers"], "friendly": true,
		"say": "Zara Nadir's village has no water. Can you hear any under their rock?",
		"reply": "Under the cliff village? Yes. I have heard it for a year, a long way down. Tell Zara to bring picks. I will show them where.",
		"note": "Tobiah found a spring under Zara's village. The Cistern-Takers went home to dig it."},
	# The Causeway Folk's turn (the ledger, 9): Tamsin has fen moss for Mab's leg, and wants the marsh's eel-grease
	{"band": "causeway_folk", "who": "tamsin", "end": "ask_moss", "goes": "", "needs": ["bandmet_causeway_folk"], "friendly": true, "unless": ["bandturn_causeway_folk"],
		"say": "The Causeway Folk need fen moss. Mab's leg won't close.",
		"reply": "Then it wants fen moss, and I have some. I want eel-grease for it, from the marsh. No one here will go near the tar to get it. Bring me a pot, and the moss is yours.",
		"note": "Tamsin will trade fen moss for a pot of the marsh's eel-grease.", "flag": "bandturn_causeway_folk"},
	{"band": "causeway_folk", "who": "tamsin", "end": "trade_moss", "goes": "", "needs": ["bandturn_causeway_folk"], "item": "eel_grease", "gives": "fen_moss", "unless": ["bandmoss_causeway_folk"],
		"say": "Here's the marsh's eel-grease.",
		"reply": "Faugh. That's it, right enough. Here: the moss. Pack it into the wound and bind it, and tell her not to pick at it.",
		"note": "", "flag": "bandmoss_causeway_folk"},
	{"band": "causeway_folk", "who": "", "end": "moss", "goes": "owed", "needs": ["bandturn_causeway_folk"],
		"say": "", "reply": "", "note": "Mab's leg is closing. Teague says he will tell Wren what he saw her grandmother do."},
	{"band": "gallows_widows", "who": "varro", "end": "told", "goes": "taken", "needs": ["bandmet_gallows_widows"],
		"say": "I know where the Widows of the Gallows Road camp.",
		"reply": "Show me on the map. There. The Wardens ride at dawn.",
		"note": "The Wardens took the Widows at the gutted inn. Davey Stook was sent to the pit."},
]


# ---------------------------------------------------------------- a price on a band (the ledger, 1: "a town's wanted
# notice can name a written band's leader")

const PRICE_BASE := 8        ## coin, and PRICE_EACH more for each of the band
const PRICE_EACH := 2
const PRICE_REP := 2

## Whether a town has put a price on a band: one that has turned on the fellowship, and the Seventh Gate's deserters
## once met (Varro's notice names Brask: the ledger, 7).
func priced(id: String) -> bool:
	if not rows.has(id) or w.flags.has("bandpaid_" + id):
		return false
	if w.flags.has("bandgone_" + id) and not w.flags.has("bandslain_" + id):
		return false   # (ended in town: no one is hunting them now)
	return w.flags.has("bandfoe_" + id) or (id in ["seventh_gate", "cistern_takers"] and w.flags.has("bandmet_" + id))


func price_of(id: String) -> int:
	return PRICE_BASE + PRICE_EACH * int(rows[id].size)


## Who pays the price: the one who keeps the law in the town nearest the band's camp (its captain, warden or elder),
## else the first of its people.
const PAYER := {"seventh_gate": "varro", "cistern_takers": "marah"}   ## (Varro's notice names Brask; Marah pays to drive Zara off)

func payer_of(id: String) -> String:
	if PAYER.has(id):
		return PAYER[id]
	var town := _town_of(rows[id])
	var first := ""
	for pid in WPlaces.PEOPLE:
		var pd: Dictionary = WPlaces.PEOPLE[pid]
		if str(pd.get("at", "")) != town:
			continue
		if first == "":
			first = pid
		if str(pd.get("role", "")) in ["captain", "warden", "elder"]:
			return pid
	return first


## Why a town wants a band, for its notice: turned on the fellowship, else the ledger's own reason.
const PRICE_WHY := {"seventh_gate": "who left the Wall the night the gates shut", "cistern_takers": "who raid Shadewell's water road"}

## (Wanted draws from the ledger) The notices town k has up for bands: [words, "notice"], as WWanted.panel_lines.
func notice_lines(k: String) -> Array:
	var out: Array = []
	if not on() or w.player == null:
		return out
	var me: Vector3 = w.player.global_position
	for id in rows:
		if not priced(id) or str(WPlaces.PEOPLE.get(payer_of(id), {}).get("at", "")) != k:
			continue
		var r: Dictionary = rows[id]
		var payer := str(WPlaces.PEOPLE[payer_of(id)].name)
		if w.flags.has("bandslain_" + id):
			out.append(["Wanted: %s are broken. %s pays the price (%d coin)" % [str(r.name), payer, price_of(id)], "notice"])
			continue
		var why := "who turned on the fellowship" if w.flags.has("bandfoe_" + id) else str(PRICE_WHY.get(id, "who turned on the fellowship"))
		var at := where(r)
		out.append(["Wanted: %s and %s, %s, last seen %d m %s (%d coin, from %s)" % [str(r.leader), str(r.name).replace("The ", "the "), why,
			int(me.distance_to(at)), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(at.x, at.z)), price_of(id), payer], "notice"])
	return out


## For the map: where each band with a price on it was last seen, [pos, words]; and the payer's town once broken.
func marks() -> Array:
	var out: Array = []
	if not on():
		return out
	for id in rows:
		if not priced(id):
			continue
		var r: Dictionary = rows[id]
		if w.flags.has("bandslain_" + id):
			var pd: Dictionary = WPlaces.PEOPLE.get(payer_of(id), {})
			if not pd.is_empty():
				out.append([w.gpos(WPlaces.spos(str(pd.at))), "Price: %s" % str(r.leader)])
		else:
			out.append([where(r), "Wanted: %s" % str(r.leader)])
	return out


## (the one who claims) The price paid: coin to them, and standing in the town for all.
func claim(id: String) -> String:
	w.inv.add("coin", price_of(id))
	w.shared("_rq_band_claim", [id, Net.me()])
	return "%s and %s are put down, then. The road owes you for that. Here: %d coin, as the notice said." % [str(rows[id].leader), str(rows[id].name), price_of(id)]


## (host) A price claimed: marked paid, once.
func on_claim(id: String) -> void:
	if not rows.has(id) or w.flags.has("bandpaid_" + id) or not w.flags.has("bandslain_" + id):
		return
	w.shared("_w_flag", ["bandpaid_" + id])
	w.shared("_w_band_paid", [id, _town_of(rows[id])])


## What may be said to this one of the bands they know of: each [line, what it does (returns the reply)].
func talk_options(pid: String) -> Array:
	var out: Array = []
	if not on():
		return out
	for id in rows:
		if priced(id) and w.flags.has("bandslain_" + id) and payer_of(id) == pid:
			var key: String = id
			out.append(["%s are broken. I've come for the price on %s." % [str(rows[id].name), str(rows[id].leader)], func(): return claim(key)])
	for e in ENDS:
		if str(e.who) != pid or not open_end(e):
			continue
		out.append([str(e.say), func(): return tell(e)])
	return out


## Whether an end may be told now: the band still on the road, what it needs found, the standing it needs.
func open_end(e: Dictionary) -> bool:
	var id := str(e.band)
	if w.flags.has("bandgone_" + id):
		return false
	for f in e.get("needs", []):
		if not w.flags.has(f):
			return false
	if e.get("friendly", false) and w.flags.has("bandfoe_" + id):
		return false
	for f in e.get("unless", []):
		if w.flags.has(f):
			return false
	if e.has("item") and w.inv.count(str(e.item)) < 1:
		return false
	var town := str(WPlaces.PEOPLE.get(str(e.who), {}).get("at", ""))
	var st := int(w.rep.get(town, 0))
	match str(e.get("standing", "")):
		"trusted":
			return st >= WTownRoads.HONOUR_FRIEND
		"kin":
			return st >= WTownRoads.HONOUR_WARDEN
	return true


## (the one who tells) The end told: what is paid for it, and the host is asked to see it done.
func tell(e: Dictionary) -> String:
	if int(e.get("salt", 0)) > 0:
		w.inv.add("salt", int(e.salt))
	if e.has("item"):
		w.inv.take(str(e.item), 1)
	if e.has("gives"):
		w.inv.add(str(e.gives), 1)
	if str(e.goes) == "":
		# A step of a band's turn, not its end: marked, for what it opens
		w.shared("_w_flag", [str(e.flag)])
		if str(e.note) != "":
			w.hud.notify(str(e.note))
		return str(e.reply)
	w.shared("_rq_band_end", [str(e.band), Net.me(), str(e.end)])
	return str(e.reply)


## A band's end by its key: one of the written ENDS, or a drawn band's want met.
func end_of(id: String, end: String) -> Dictionary:
	for x in ENDS:
		if str(x.band) == id and str(x.end) == end:
			return x
	if rows.has(id) and not rows[id].written and str(rows[id].get("want", "")) == end and str(WANTS.get(end, {}).get("note", "")) != "":
		return {"band": id, "end": end, "goes": "owed" if end == "held" else "in", "note": str(WANTS[end].note) % str(rows[id].name)}
	return {}


## (host) A band's end: it leaves the road, alive or broken, and everyone hears how.
func end_band(id: String, end: String) -> void:
	var e := end_of(id, end)
	if e.is_empty() or not rows.has(id) or w.flags.has("bandgone_" + id):
		return
	var r: Dictionary = rows[id]
	if str(e.goes) == "owed":
		# Ended well, and still on the road: owed from now on
		r.mood = "owed"
		hailing.erase(id)
		ended.append([id, end])
		w.shared("_w_flag", ["bandend_%s_%s" % [id, end]])
		if not w.flags.has("bandowed_" + id):
			w.shared("_w_flag", ["bandowed_" + id])
		w.shared("_w_band_end", [id, end])
		return
	if w.flags.has("bandend_%s_%s" % [id, end]):
		return
	for f in built.get(id, []):
		if is_instance_valid(f) and f.is_alive():
			f.die(false)
	built.erase(id)
	hailing.erase(id)
	if str(e.goes) == "in":
		r.settled = true
	else:
		r.broken = true
		r.alive = 0
	ended.append([id, end])
	w.shared("_w_flag", ["bandend_%s_%s" % [id, end]])
	w.shared("_w_flag", ["bandgone_" + id])
	w.shared("_w_band_end", [id, end])


## (all) How a band's end is heard: the note, and a town that thinks better of the fellowship for it.
func on_end(id: String, end: String) -> void:
	for e in [end_of(id, end)]:
		if not e.is_empty():
			if e.has("rep"):
				w.rep[str(e.rep)] = int(w.rep.get(str(e.rep), 0)) + 1
			if str(e.get("who", "")) != "" and rows.has(id):
				WKnown.note(w, str(e.who), "band", str(rows[id].get("name", id)))
			if not Net.dedicated:
				w.hud.notify(str(e.note))


# ---------------------------------------------------------------- what a pilgrim sees (every machine)

var _fires := {}          ## band id -> its fire at camp, while one is near enough to see it
var _dress_wait := {}     ## net id -> [colour, wear]: a band's people to dress when they are here

## Every second, on every machine: the bands' fires at their camps from an hour before dusk, seen within reach; and
## the band's colours on those built since the last look.
func see_tick() -> void:
	if w.player == null:
		return
	var me: Vector3 = w.player.global_position
	var lit := fire_hours()
	for id in rows:
		var r: Dictionary = rows[id]
		var show: bool = lit and not w.flags.has("bandgone_" + id) and me.distance_to(r.camp) < 260.0
		if show and not _fires.has(id):
			_fires[id] = _make_fire(r.camp)
		elif not show and _fires.has(id):
			if is_instance_valid(_fires[id]):
				_fires[id].queue_free()
			_fires.erase(id)
	# A joiner may not have heard a band's colours (its world still arriving when they were told): any of the
	# Hearthless standing where a band of the ledger is now wears that band's
	if not Net.authority():
		for e in w.enemies:
			if not is_instance_valid(e) or e.has_meta("band_dressed") or not str(e.get("kind")).begins_with("hl_") or not e.is_alive():
				continue
			var ep: Vector3 = e.global_position
			if ep.distance_to(me) > 200.0:
				continue
			for id in rows:
				var r: Dictionary = rows[id]
				if not w.flags.has("bandgone_" + id) and ep.distance_to(where(r)) < 12.0:
					dress(e, r.colour, str(r.wear))
					break
	for nid in _dress_wait.keys():
		var f = w.foes.get(int(nid))
		if f != null and is_instance_valid(f):
			dress(f, _dress_wait[nid][0], str(_dress_wait[nid][1]))
			_dress_wait.erase(nid)


func _make_fire(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "BandFire"
	w.add_child(n)
	n.global_position = at
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.22, 0.15, 0.1)
	for i in 4:
		var lg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.07
		cm.height = 0.8
		lg.mesh = cm
		lg.material_override = wood
		lg.rotation = Vector3(PI * 0.5, i * PI * 0.25, 0)
		lg.position.y = 0.08
		n.add_child(lg)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.3)
	l.light_energy = 2.2
	l.omni_range = 12.0
	l.position.y = 0.6
	n.add_child(l)
	var e := WFire.make(0.5, true, true).with_light(l)
	e.position.y = 0.05
	n.add_child(e)
	return n


## (all) The band's people, in its colour: dressed now if they are here, or when they come.
func on_dress(ids: Array, colour: Color, wear: String) -> void:
	dress_got.append(ids)
	for nid in ids:
		_dress_wait[int(nid)] = [colour, wear]
	if not Net.dedicated:
		see_tick()


## A band's colour on one of its people: a rag at the arm, a cloth about the head, gold leaf on the brow, a ribbon,
## or a coat's grey. Tied to the body's own bones where it has them.
static func dress(f: Node3D, colour: Color, wear: String) -> void:
	if f.has_meta("band_dressed"):
		return
	f.set_meta("band_dressed", wear)
	var fb = f.get("_fb")
	var sk: Skeleton3D = fb.skel if fb != null and fb.get("skel") != null else null
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.95 if wear != "brow" else 0.35
	m.metallic = 0.0 if wear != "brow" else 0.6
	var mi := MeshInstance3D.new()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bone := ""
	var cm := CylinderMesh.new()
	match wear:
		"arm", "ribbon":
			cm.top_radius = 0.062
			cm.bottom_radius = 0.066
			cm.height = 0.07 if wear == "arm" else 0.03
			bone = "armL"
			mi.position = Vector3(0, -0.12, 0)
		"head", "brow":
			cm.top_radius = 0.118 if wear == "head" else 0.112
			cm.bottom_radius = 0.122 if wear == "head" else 0.112
			cm.height = 0.09 if wear == "head" else 0.022
			bone = "head"
			mi.position = Vector3(0, 0.08 if wear == "head" else 0.05, 0)
		_:   # "coat": a grey cape over the shoulders, its crest cut off
			cm.top_radius = 0.2
			cm.bottom_radius = 0.24
			cm.height = 0.32
			bone = "chest"
			mi.position = Vector3(0, -0.05, 0)
	mi.mesh = cm
	if sk != null and sk.find_bone(bone) >= 0:
		var at := BoneAttachment3D.new()
		at.bone_name = bone
		sk.add_child(at)
		at.add_child(mi)
	else:
		# (a body without those bones: about where they would be)
		mi.position += {"armL": Vector3(-0.22, 1.22, 0), "head": Vector3(0, 1.62, 0), "chest": Vector3(0, 1.3, 0)}[bone]
		f.add_child(mi)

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
	var ch: Array = choices(toll, town) if toll >= 0 else owed_choices()
	var want := str(rows.get(id, {}).get("want", "")) if rows.has(id) and not rows[id].written else ""
	if toll >= 0 and want in ["cure", "debt", "settle", "held"]:
		ch.insert(ch.size() - 1, want_offer(id, want))
	if id == CAUSEWAY and w.flags.has("bandturn_causeway_folk") and not w.flags.has("bandend_causeway_folk_moss"):
		if w.inv.count("fen_moss") >= 1:
			ch.push_front(["moss", "Give them the fen moss, for Mab's leg.", ""])
		elif not w.flags.has("bandmoss_causeway_folk") and w.inv.count("eel_grease") < 1:
			ch.push_front(["grease", "Ask them for a pot of eel-grease, for Tamsin.", ""])
	if id == GILT and gilt_turn(w):
		# The Idol fallen, they have come for its gilt: a share of it may be given (the ledger, the Gilt-Hands' end)
		ch.push_front(["share", "Give them a share of the Idol's Gilt.", "" if w.inv.count("t_basalt") >= 1 else "You carry none of the Idol's Gilt."])
	_ui.setup(self, id, line, "%s, of %s" % [leader, band_name], ch)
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


## What may be offered for a drawn band's want: [key, words, why not].
func want_offer(id: String, want: String) -> Array:
	match want:
		"cure":
			return ["cure", str(WANTS.cure.offer), "" if w.inv.count("salve") >= 1 else "You carry no salve."]
		"debt":
			var n := debt_of(id)
			return ["debt", str(WANTS.debt.offer) % n, "" if w.inv.count("coin") >= n else "Not enough coin."]
		"settle":
			return ["settle", str(WANTS.settle.offer), "" if fire_with_room(rows[id].camp) >= 0 else "No fire of yours has room."]
		"held":
			var tk := _town_of(rows[id])
			return ["job", str(WANTS.held.offer) % WPlaces.place_name(tk), "You've given them your word." if w.flags.has(job_flag(id, tk)) else ""]
	return []


## The town's option, for a band by its name: "Speak for the one the Ash Crew are missing."
static func speak_label(band_name: String) -> String:
	return SPEAK_FOR % (("the " + band_name.substr(4)) if band_name.begins_with("The ") else band_name)


## The flag of the pilgrim's word, to speak for a band's lost one at town k.
static func job_flag(id: String, k: String) -> String:
	return "bandjob_%s@%s" % [id, k]


## The words given to speak for a band's lost one at town k, not yet kept: [[band id, band name]].
func jobs_at(k: String) -> Array:
	var out: Array = []
	for f in w.flags:
		var fs := str(f)
		if fs.begins_with("bandjob_") and fs.ends_with("@" + k):
			var id := fs.trim_prefix("bandjob_").trim_suffix("@" + k)
			if not w.flags.has("bandjobdone_" + id) and not w.flags.has("bandgone_" + id):
				out.append([id, str(rows[id].name) if rows.has(id) else "band"])
	return out


## Spoken for at town k: at Kin the lost one walks, and the band is owed from then on; else not yet.
func speak_for(id: String, k: String) -> String:
	if int(w.rep.get(k, 0)) < WTownRoads.HONOUR_WARDEN:
		return SPOKEN[1]
	w.shared("_w_flag", ["bandjobdone_" + id])
	if rows.has(id):
		end_band(id, "held")
	return SPOKEN[0]


func debt_of(id: String) -> int:
	return DEBT_EACH * int(rows[id].size)


## The fellowship's fire nearest a place that has room for settlers (WSettlers.room_at), or -1.
func fire_with_room(near: Vector3) -> int:
	var fire := -1
	var bd := INF
	for pid in w.pieces.keys():
		if w.settlers.room_at(pid):
			var d: float = (w.pieces[pid].pos as Vector3).distance_to(near)
			if d < bd:
				bd = d
				fire = pid
	return fire


const CAUSEWAY := "causeway_folk"

## The Gilt-Hands' turn (the ledger, 8): after the Basalt Idol falls, they come for its gilt.
const GILT := "gilt_hands"
const GILT_HAIL := "The Idol's down. Its face is ours now. It was always ours."

static func gilt_turn(world) -> bool:
	return world.flags.has("lair_basalt") and not world.flags.has("bandgone_" + GILT)


## What the one who fed a band can say when it greets them: feed it again, or walk on.
func owed_choices() -> Array:
	return [["food", "\"%s\" (some food)" % SAY.food, "" if food_in_pack().size() >= 1 else "No food in your pack."], ["pass", "Walk on.", ""]]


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
		"cure":
			if w.inv.count("salve") < 1:
				key = "silent"
			else:
				w.inv.take("salve", 1)
		"debt":
			var n := debt_of(id)
			if w.inv.count("coin") < n:
				key = "silent"
			else:
				w.inv.take("coin", n)
		"grease":
			w.inv.add("eel_grease", 1)
		"moss":
			if w.inv.count("fen_moss") < 1:
				key = "silent"
			else:
				w.inv.take("fen_moss", 1)
		"share":
			if w.inv.count("t_basalt") < 1:
				key = "silent"
			else:
				w.inv.take("t_basalt", 1)
		"food":
			var left := FOOD_GIVE
			for f in food_in_pack():
				left -= w.inv.take(f, left)
				if left <= 0:
					break
			if left == FOOD_GIVE:
				key = "silent"
	if key != "silent" and not key in ["share", "pass", "cure", "debt", "settle", "grease", "moss", "job"]:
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
		var e := {"alive": alive}
		for k in KEPT:
			if k != "alive":
				e[k] = r.get(k)
		out[id] = e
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
				"let_day": int(e.get("let_day", -1)), "met": bool(e.get("met", false)), "broken": bool(e.get("broken", false)),
				"fed": int(e.get("fed", 0)), "fed_day": int(e.get("fed_day", -1)), "settle": bool(e.get("settle", false)),
				"settled": bool(e.get("settled", false)), "letter": bool(e.get("letter", false))}
