class_name WAfter
extends RefCounted
## After the page (0.40): the keeping, given something to keep and something new to hear.
##
## The keepsake shelf. Every named find (the Round's six, each far land's rare and delve finds, the Bell-Wound's three)
## may be laid on a keepsake shelf at the base, or from the trophy hall's own shelf; the Drowned Fleet's six keepsakes are
## laid at the Still Star's foot instead, once it has burned through its first night, and with all six there the grey
## ships come in and ride at anchor off the strand by night. A whole set laid out pays once, to everyone; every set laid
## pays a step of renown. What is laid is the world's (flags laid_<find>, shelfset_<set>), and may be taken down again.
## Brynja hears the delve finds for her verse: each one shown her (flags told_<find>) is a line, and a land's all a fitting.
##
## The rebuilding. From the day after the page the towns build again, one town a turn (every REBUILD_DAYS dawns): a new
## house by the gate, raised in three stages, the town that has the least first. Each stage asks something of the
## fellowship (timber, stone, cloth for the roof); it goes up anyway, but brought in it pays and is remembered.
## The Night of the Fires: every FIRE_EVERY days after the page (never on a festival's day) the towns go up to the lit
## beacons with lanterns; one who keeps a beacon with them that night is given a gift, and its nearest town thinks better
## of the fellowship.
## Nothing here is saved but the world's flags, so an older world, ended already, starts the keeping from its next dawn.

## The named finds, set by set. "star": laid at the Still Star's foot, not on a shelf.
const SETS := {
	"round": {"name": "The Round", "items": ["home_hook", "home_veil", "home_linen", "home_glass", "home_pattens", "home_apron"],
		"say": "Six finds of the Round in a row, one from every station, the way the pilgrims hung their beads at the forge.",
		"give": [["fittings_storied", 1], ["coin", 6], ["salt", 40]]},
	"frost": {"name": "The Frostmark's finds", "items": ["rare_sunstone", "rare_lawstick", "find_barrow_0", "find_barrow_1", "find_barrow_2"],
		"say": "The Frostmark laid out whole: the helmsman's stone, the law-speaker's tally, and what the barrows held.",
		"give": [["fittings_storied", 1], ["ice_iron", 3], ["coin", 4]]},
	"sun": {"name": "The Sunward Reach's finds", "items": ["rare_mirror", "rare_barge_seal", "find_cistern_0", "find_cistern_1", "find_cistern_2"],
		"say": "The Reach laid out whole: a mirror that answered a town, a barge with no river, and the cisterns' last cups.",
		"give": [["fittings_storied", 1], ["sunglass", 3], ["coin", 4]]},
	"steppe": {"name": "The Pale Steppe's finds", "items": ["rare_torc", "rare_herd_bell", "find_kurgan_0", "find_kurgan_1", "find_kurgan_2"],
		"say": "The grass laid out whole: a king's gold, the herd-mother's bell, and what the riders buried with their own.",
		"give": [["fittings_storied", 1], ["steppe_horn", 3], ["coin", 4]]},
	"quiet": {"name": "Quietglass's finds", "items": ["rare_glass_rose", "find_archive_0", "find_archive_1"],
		"say": "Quietglass laid out whole: the gardener's rose, and what the archives kept when nobody came to read.",
		"give": [["fittings_storied", 1], ["lens_glass", 3], ["coin", 3]]},
	"domes": {"name": "The Thousand Domes' finds", "items": ["rare_last_order", "find_bunker_0", "find_bunker_1"],
		"say": "The Domes laid out whole: Dren's last order, a keeper's tag, and a tin nobody came back to open.",
		"give": [["fittings_storied", 1], ["dome_steel", 3], ["coin", 3]]},
	"sea": {"name": "The Bell-Wound's finds", "items": ["sea_bell_tongue", "sea_eagle_hood", "sea_ebb_censer"],
		"say": "The open sea's three laid side by side: a name-plate, a hood and a censer. Somewhere a bell answers.",
		"give": [["fittings_storied", 1], ["coin", 5]]},
	"fleet": {"name": "The Lamp Fleet", "star": true, "items": ["fleetfind_0", "fleetfind_1", "fleetfind_2", "fleetfind_3", "fleetfind_4", "fleetfind_5"],
		"say": "Six keepsakes at the Still Star's foot, one from every grey ship. At dusk the Fleet comes in out of the fog and drops anchor off the strand, all six in a line, and stays.",
		"give": [["fittings_storied", 1], ["lens_glass", 4], ["coin", 8]]},
}
const ALL := "all"   ## every set laid: a step of renown for each of the fellowship
const ALL_SAY := "Every named find of the road, laid out where people can see them. The towns hear of it, and say your name a little louder."

## The delve finds of each far land, and the line Brynja puts each one into.
const DELVE := {
	"frost": ["find_barrow_0", "find_barrow_1", "find_barrow_2"],
	"quiet": ["find_archive_0", "find_archive_1"],
	"domes": ["find_bunker_0", "find_bunker_1"],
	"steppe": ["find_kurgan_0", "find_kurgan_1", "find_kurgan_2"],
	"sun": ["find_cistern_0", "find_cistern_1", "find_cistern_2"],
}
const LINES := {
	"find_barrow_0": "\"The barrow-wife pinned her own shroud, and lay down before the dead could ask her to.\" There. She is in the verse now, brooch and all.",
	"find_barrow_1": "\"A jarl the sea gave back to the mound, ring and all, and the mound kept him.\" Short. He would have liked it short.",
	"find_barrow_2": "\"They froze the horn shut so the dead could not drink the living's health.\" My teacher knew that line. I had lost it. Now I have it back.",
	"find_archive_0": "\"The index stops mid-word, where the keeper looked up.\" I will leave the line unfinished too. That is the honest way.",
	"find_archive_1": "\"Two lenses, one cracked: he read the world half clear for forty years, and never asked for new.\" Quietglass will laugh at that. Good.",
	"find_bunker_0": "\"A tag for a keeper of a shelter, and the shelter kept nobody.\" Hard line. Some are.",
	"find_bunker_1": "\"The last tin, still sealed, for whoever came back.\" Nobody came back. The verse can keep it shut.",
	"find_kurgan_0": "\"The horse-lord's bit of beaten gold, so his horse would know him in the dark.\" The riders say a horse always knows. I believe them.",
	"find_kurgan_1": "\"A deer that runs with its legs folded, so it can run for ever and never tire.\" I will sing that one slowly.",
	"find_kurgan_2": "\"A bowl that still smells of mare's milk, set by a rider for the road.\" Yeva will want to hear this one first.",
	"find_cistern_0": "\"The water-priest's cup, that nobody drank from, because the water was owed.\" Marah's grandmother would have known his name.",
	"find_cistern_1": "\"Water owed and paid, in a careful hand.\" That is the whole Reach in one line. I did not have to write it.",
	"find_cistern_2": "\"A ladle bleached as white as bone, for a well that went dry.\" Sad. They are mostly sad, the Reach's.",
}
const TELLER := "brynja"

## The rebuilding: a turn every REBUILD_DAYS dawns, each raising one stage of one town's new house.
const REBUILD_DAYS := 2
const STAGES := [
	{"name": "footing and frame", "item": "wood", "n": 20, "ask": "Timber for the new house's frame.", "say": "Good timber. The frame goes up straighter for it, and the children have stopped climbing the old one."},
	{"name": "walls", "item": "stone", "n": 16, "ask": "Stone for the new house's walls.", "say": "Stone. They will lay it in courses the way their grandparents did, if anyone remembers how. Somebody always does."},
	{"name": "roof and lamp", "item": "cloth", "n": 6, "ask": "Cloth and a lamp for the new house's roof.", "say": "A roof, and a lamp in the window. The first house built here since the fires went out. They have put your mark over the door."},
]
## The bowls begin it (review 3): when a shore's bowl burns, before the page, its two towns raise a house too, a turn
## every REBUILD_DAYS dawns; the walls want the shore's own goods instead of stone. The flags are the same.
const SHORE_STAGE := {
	"frost": {"name": "hearth and walls", "item": "ice_iron", "n": 6, "ask": "Ice iron for the new house's hearth.", "say": "Ice iron. It will hold the heat all winter. The old women say it is the first good iron since the bowl went cold."},
	"sun": {"name": "walls and windows", "item": "sunglass", "n": 4, "ask": "Sunglass for the new house's windows.", "say": "Sunglass. The light will come in and the heat will stay out. They will fight over who sits by those windows."},
	"steppe": {"name": "walls and horn beams", "item": "steppe_horn", "n": 4, "ask": "Horn for the new house's roof beams.", "say": "Horn for the beams. The riders say a house with horn in it never falls down. We will see. I think they are right."},
}
const HELP_COIN := 3
const HELP_REP := 2
const DRAW_NEAR := 360.0
## The Night of the Fires
const FIRE_EVERY := 6
const FIRE_NEAR := 35.0
const FIRE_GIFT := [["coin", 2], ["beacon_oil", 1]]
const FIRE_SAY := "Tonight the towns go up to the beacons with lanterns, the way the Order's keepers did. Keep a fire with them."
## Where the epilogue tales go: Lena's jetty on Gallowmere's dry lake, the point by Keeper's Croft
const JETTY := "lena_jetty"
const POINT := "croft_point"

var w
var _star_area: Area3D
var _ships: Node3D
var _houses := {}          ## town -> [stage drawn, Node3D]
var _shelf_n := -1         ## finds laid when the shelves were last dressed
var _t := 0.0
var _host_t := 0.0
var _fire_given := -1      ## (each pilgrim) the fire night this pilgrim was given its gift
var _fire_seen := {}       ## (each pilgrim) beacon -> the fire night its lanterns went up
var _fire_card := -1
var _fire_told := -1
var _fire_host := {}       ## (host) "day:by" -> true


func _init(world) -> void:
	w = world


# ------------------------------------------------------------------ places

## The epilogue tales' own spots: Lena's jetty at the edge of Gallowmere's dry lake (toward the ninth beacon), and the
## point by Keeper's Croft (toward the open sea). Found by no dice: an older world gets them as they are.
func plan() -> void:
	WPlaces.ruin_at.erase(JETTY)
	WPlaces.ruin_at.erase(POINT)
	if WPlaces.SETTLEMENTS.has("gallowmere"):
		var g: Vector2 = WPlaces.spos("gallowmere")
		var to: Vector2 = WPlaces.bpos(8) - g
		var q = _ring(g, to.angle() if to.length() > 1.0 else 0.0, [55.0, 70.0, 85.0], 6.0)
		if q != null:
			WPlaces.ruin_at[JETTY] = q
	if w.isle_folk and w.isle_folk.placed("croft"):
		var c: Vector2 = w.isle_folk.at["croft"]
		var il: Dictionary = w.terrain.isle_at(c.x, c.y, 1.3)
		var out: Vector2 = c - (il.c as Vector2) if not il.is_empty() else Vector2.RIGHT
		var q2 = _ring(c, out.angle(), [16.0, 22.0, 28.0], 0.0)
		if q2 != null:
			WPlaces.ruin_at[POINT] = q2


func _ring(c: Vector2, a0: float, radii: Array, town_clear: float):
	for rad in radii:
		for k in 16:
			var a := a0 + (k / 2) * 0.35 * (1 if k % 2 == 0 else -1)
			var q := c + Vector2.from_angle(a) * float(rad)
			if w.terrain.is_water(q.x, q.y, 1.0) or w.terrain.height_at(q.x, q.y) < WIsles.SEA_Y + 1.0 or w.terrain.normal_at(q.x, q.y).y < 0.8:
				continue
			if town_clear > 0.0 and w.settlement_at(w.gpos(q), town_clear) != "":
				continue
			return q
	return null


# ------------------------------------------------------------------ the keepsake shelf

static func set_of(item: String) -> String:
	for k in SETS:
		if item in SETS[k].items:
			return k
	return ""


static func named_finds() -> Array:
	var out: Array = []
	for k in SETS:
		out.append_array(SETS[k].items)
	return out


func laid(item: String) -> bool:
	return w.flags.has("laid_" + item)


func laid_count(k := "") -> int:
	var n := 0
	for s in SETS:
		if k != "" and s != k:
			continue
		for it in SETS[s].items:
			if laid(it):
				n += 1
	return n


func set_done(k: String) -> bool:
	return w.flags.has("shelfset_" + k)


## The Still Star has burned through its first night: the Fleet's keepsakes may be laid at its foot.
func star_open() -> bool:
	return w.flags.has("done_star3") and w.still_star != null and w.still_star.placed()


## Why a find cannot be laid where one stands now ("" if it can). at_star: at the Still Star's foot.
func why_not(item: String, at_star: bool) -> String:
	var k := set_of(item)
	if k == "":
		return "Not a named find"
	if laid(item):
		return "Laid already"
	if bool(SETS[k].get("star", false)) != at_star:
		return "It goes to the Still Star's foot" if not at_star else "It goes on a keepsake shelf"
	if at_star and not star_open():
		return "Not until the Star has burned"
	if w.inv.count(item) <= 0:
		return "Not in your pack"
	return ""


## This pilgrim lays a find from the pack (on), or takes one down into it.
func lay(item: String, on := true, at_star := false) -> void:
	if on:
		if why_not(item, at_star) != "" or w.inv.take(item, 1) < 1:
			return
	elif not laid(item) or bool(SETS.get(set_of(item), {}).get("star", false)):
		return   # the Fleet's keepsakes stay with the Star
	w.shared("_rq_after", [Net.me(), "lay", [item, on]])


# ------------------------------------------------------------------ the host

func host_rq(by: int, act: String, a: Array) -> void:
	match act:
		"lay":
			var item := str(a[0])
			var on := bool(a[1])
			if set_of(item) == "" or laid(item) == on:
				if on:
					Net.call_peer(by, "_w_give", [[[item, 1]]])   # laid already: it goes back
				return
			w.shared("_w_after", ["laid", [item, on]])
			if not on:
				Net.call_peer(by, "_w_give", [[[item, 1]]])
				return
			for k in SETS:
				if not set_done(k) and laid_count(k) == SETS[k].items.size():
					w.shared("_w_after", ["set", [k, by]])
			if not set_done(ALL) and SETS.keys().all(func(k): return set_done(k)):
				w.shared("_w_after", ["set", [ALL, by]])
		"tell":
			var f := str(a[0])
			if not LINES.has(f) or w.flags.has("told_" + f):
				return
			w.shared("_w_after", ["told", [f, by]])
		"help":
			var k := str(a[0])
			var s := int(a[1])
			if s < 1 or s > STAGES.size() or stage(k) < s or w.flags.has("rebuilt_help_%s_%d" % [k, s]):
				var st: Dictionary = stage_def(k, s)
				Net.call_peer(by, "_w_give", [[[str(st.item), int(st.n)]]])   # helped already: it goes back
				return
			w.shared("_w_after", ["helped", [k, s, by]])
		"fire":
			var d := int(a[0])
			var key := "%d:%d" % [d, by]
			if not fire_night(d) or _fire_host.has(key):
				return
			_fire_host[key] = true
			w.shared("_w_after", ["fire", [d, by, int(a[1])]])


## Everyone: what the host has settled.
func on_shared(act: String, a: Array) -> void:
	match act:
		"laid":
			if bool(a[1]):
				w.flags["laid_" + str(a[0])] = true
			else:
				w.flags.erase("laid_" + str(a[0]))
			_shelf_n = -1
			if not Net.dedicated and w.ui:
				w.ui.after_changed()
		"set":
			var k := str(a[0])
			w.flags["shelfset_" + k] = true
			if Net.dedicated:
				return
			if k == ALL:
				var steps: int = w.skills.gain_renown(WSkills.RENOWN_STEP)
				w.skills.changed.emit()
				w.hud.title_card("Every named find laid out", "The keeping")
				w.hud.notify(ALL_SAY + (" Renown %d." % w.skills.renown if steps > 0 else ""))
				w.char_save_soon()
			else:
				var sd: Dictionary = SETS[k]
				w.hud.title_card(str(sd.name), "A set laid out whole")
				w.hud.notify(str(sd.say))
				w.give(sd.give)
				if k == "fleet":
					_ships_tick(true)
			w.sfx("choir", -6)
			w.award("ruin", 3.0)
			if w.ui:
				w.ui.after_changed()
		"told":
			var f := str(a[0])
			w.flags["told_" + f] = true
			if Net.dedicated or int(a[1]) != Net.me():
				return
			var pay: Array = [["fittings_fine", 1], ["coin", 2]]
			var land := delve_land(f)
			if land != "" and (DELVE[land] as Array).all(func(x): return w.flags.has("told_" + str(x))):
				pay.append(["fittings_storied", 1])
				w.hud.notify("Brynja has every find of %s in the verse now." % WWanted.land_name(land))
			w.give(pay)
			w.award("ruin", 1.0)
		"start":
			w.flags["after_day"] = int(a[0])
			w.flags["after_next"] = int(a[0]) + 1
		"turn", "bturn":
			var k := str(a[0])
			w.flags["rebuilt_" + k] = int(a[1])
			w.flags["after_next" if act == "turn" else "bowl_next"] = int(a[2])
			if not Net.dedicated and w.hud:
				var st: Dictionary = stage_def(k, int(a[1]))
				w.hud.notify("Word from %s: they have raised the %s of a new house by the gate. They would be glad of %d %s." % [
					WPlaces.place_name(k), st.name, int(st.n), Items.iname(str(st.item))])
		"helped":
			var k := str(a[0])
			var s := int(a[1])
			w.flags["rebuilt_help_%s_%d" % [k, s]] = true
			var before := int(w.rep.get(k, 0))
			w.rep[k] = before + HELP_REP
			if Net.dedicated:
				return
			w.town_roads._honour_check(k, before)
			if int(a[2]) == Net.me():
				w.give([["coin", HELP_COIN]] + ([["fittings_fine", 1]] if s == STAGES.size() else []))
				w.award("quest", 0.5)
		"fire":
			var bi := int(a[2])
			var k := nearest_town(w.beacon_nodes[bi].pos) if bi >= 0 and bi < w.beacon_nodes.size() else ""
			if k != "":
				w.rep[k] = int(w.rep.get(k, 0)) + 1
			if Net.dedicated or int(a[1]) != Net.me():
				return
			w.give(FIRE_GIFT)
			w.hud.notify("You keep %s with the folk of %s till the lanterns are all up. They will not let you leave with empty hands." % [
				WPlaces.BEACONS[bi].name, WPlaces.place_name(k) if k != "" else "the towns"])
			w.award("quest", 0.5)


# ------------------------------------------------------------------ Brynja's verse

static func delve_land(f: String) -> String:
	for land in DELVE:
		if f in DELVE[land]:
			return land
	return ""


## Talk options this adds: Brynja hears the delve finds; a town's folk take what its new house wants.
func talk_options(pid: String) -> Array:
	var out: Array = []
	if pid == TELLER:
		for f in LINES:
			if not w.flags.has("told_" + f) and w.inv.count(f) > 0:
				out.append(["Show Brynja %s, for the verse." % Items.iname(f), _tell.bind(f)])
	var k := str(WPlaces.PEOPLE.get(pid, {}).get("at", ""))
	var s := ask_open(k)
	if s > 0:
		var st: Dictionary = stage_def(k, s)
		if w.inv.count(str(st.item)) >= int(st.n):
			out.append(["%s (%d %s)" % [st.ask, int(st.n), Items.iname(str(st.item))], _help.bind(k, s)])
	return out


func _tell(f: String) -> String:
	if w.inv.count(f) <= 0:
		return "Show me, then."
	w.shared("_rq_after", [Net.me(), "tell", [f]])
	return "Let me hold it. Hm.\n\n" + str(LINES[f]) + "\n\nTake it back. A thing in a verse does not need to be in a skald's pocket too."


func _help(k: String, s: int) -> String:
	var st: Dictionary = stage_def(k, s)
	if w.inv.take(str(st.item), int(st.n)) < int(st.n):
		return "You have not got it all."
	w.shared("_rq_after", [Net.me(), "help", [k, s]])
	return str(st.say)


# ------------------------------------------------------------------ the rebuilding

func stage(k: String) -> int:
	return int(w.flags.get("rebuilt_" + k, 0))


## The shore whose bowl has burned that this town stands on ("" if none).
static func shore_of(w2, k: String) -> String:
	for land in WBowls.BOWLS:
		if k in WBowls.BOWLS[land].towns and w2.flags.has("shrine_" + land):
			return land
	return ""


## What a stage of a town's house wants: a burnt bowl's towns want their shore's goods for the walls.
func stage_def(k: String, s: int) -> Dictionary:
	var st: Dictionary = STAGES[clampi(s - 1, 0, STAGES.size() - 1)]
	var land := shore_of(w, k)
	if s == 2 and SHORE_STAGE.has(land):
		return SHORE_STAGE[land]
	return st


## Some bowl has burned: its shore's towns build before the page.
func bowls_begun() -> bool:
	return WBowls.BOWLS.keys().any(func(l): return w.flags.has("shrine_" + str(l)))


## The stage of a town's house whose ask is open (raised, and not yet brought), or 0.
func ask_open(k: String) -> int:
	var s := stage(k)
	if s <= 0 or w.flags.has("rebuilt_help_%s_%d" % [k, s]):
		return 0
	return s


## The town whose turn it is: of the towns the fellowship knows, the one with least built, nearest the start first.
func next_town() -> String:
	var best := ""
	var bs := 99
	var bd := INF
	var before_page: bool = not w.keeping()
	for k in WPlaces.SETTLEMENTS:
		if not w.visited.has(k) or stage(k) >= STAGES.size():
			continue
		if before_page and shore_of(w, k) == "":
			continue   # before the page only a burnt bowl's towns build
		var d: float = WPlaces.spos(k).distance_to(WPlaces.start)
		if stage(k) < bs or (stage(k) == bs and d < bd):
			best = k
			bs = stage(k)
			bd = d
	return best


static func fire_day(d: int, after: int) -> bool:
	return d > after and (d - after) % FIRE_EVERY == 0 and not WFestivals.is_turn(d)


func fire_night(d: int) -> bool:
	return w.keeping() and w.flags.has("after_day") and fire_day(d, int(w.flags.after_day))


func host_tick(dt: float) -> void:
	if not Net.authority() or not w.ready_world:
		return
	if not w.keeping():
		if not bowls_begun():
			return
		_host_t -= dt
		if _host_t > 0.0:
			return
		_host_t = 5.0
		if int(w.day) >= int(w.flags.get("bowl_next", 0)):
			var kb := next_town()
			if kb != "":
				w.shared("_w_after", ["bturn", [kb, stage(kb) + 1, int(w.day) + REBUILD_DAYS]])
		return
	_host_t -= dt
	if _host_t > 0.0:
		return
	_host_t = 5.0
	if not w.flags.has("after_day"):
		w.shared("_w_after", ["start", [int(w.day)]])
		return
	if int(w.day) >= int(w.flags.get("after_next", 0)):
		var k := next_town()
		if k != "":
			w.shared("_w_after", ["turn", [k, stage(k) + 1, int(w.day) + REBUILD_DAYS]])


func nearest_town(p: Vector3) -> String:
	var best := ""
	var bd := INF
	for k in WPlaces.SETTLEMENTS:
		var d: float = WPlaces.spos(k).distance_to(Vector2(p.x, p.z))
		if d < bd:
			bd = d
			best = k
	return best


## (every machine) The shelves dressed, the Star's foot and its ships, the new houses near, the Night of the Fires.
func local_tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or Net.dedicated or w.player == null:
		return
	_t = 1.0
	_shelves_tick()
	_star_tick()
	_ships_tick(false)
	_houses_tick()
	_fire_tick()


func _shelves_tick() -> void:
	var n := laid_count()
	if n == _shelf_n:
		for pid in w.pieces:
			var pc: Dictionary = w.pieces[pid]
			if pc.kind == "keepsake_shelf" and is_instance_valid(pc.node) and int(pc.node.get_meta("kept_n", -1)) != n:
				dress_shelf(pc.node)
		return
	_shelf_n = n
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind == "keepsake_shelf" and is_instance_valid(pc.node):
			dress_shelf(pc.node)


## A shelf piece shows every find laid on any shelf: a small thing of the find's own colour in its place, the sets
## one to a board.
func dress_shelf(n: Node3D) -> void:
	if not n.has_meta("holder"):
		return
	var h: Node3D = n.get_meta("holder")
	for c in h.get_children():
		c.queue_free()
	var row := 0
	for k in SETS:
		if bool(SETS[k].get("star", false)):
			continue
		var col := 0
		for it in SETS[k].items:
			if laid(it):
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.18, 0.2 if col % 2 == 0 else 0.14, 0.16)
				mi.mesh = bm
				var m := StandardMaterial3D.new()
				m.albedo_color = Items.info(it).get("color", Color(0.7, 0.6, 0.5))
				m.roughness = 0.6
				if set_done(k):
					m.emission_enabled = true
					m.emission = m.albedo_color
					m.emission_energy_multiplier = 0.35
				mi.material_override = m
				mi.position = Vector3(-0.95 + col * 0.36 + (0.12 if row >= 4 else 0.0), 0.43 + (row % 4) * 0.55 + bm.size.y * 0.5, 0.12 if row >= 4 else -0.1)
				h.add_child(mi)
			col += 1
		row += 1
	n.set_meta("kept_n", laid_count())


func _star_tick() -> void:
	if not star_open():
		if is_instance_valid(_star_area):
			_star_area.queue_free()
		return
	if is_instance_valid(_star_area):
		var left := 6 - laid_count("fleet")
		_star_area.set_meta("prompt", "Lay the Fleet's keepsakes at the Star's foot (%d of 6 here)" % laid_count("fleet") if left > 0 else "")
		return
	var at: Vector3 = w.gpos(w.still_star.site + Vector2(2.6, 2.6))
	_star_area = w.interact_area(at + Vector3(0, 1.0, 0), 2.4, "Lay the Fleet's keepsakes at the Star's foot", func(): lay_fleet(), 0.0, false)


## Lays every Fleet keepsake this pilgrim carries at the Star's foot.
func lay_fleet() -> void:
	var any := false
	for it in SETS.fleet.items:
		if why_not(str(it), true) == "":
			lay(str(it), true, true)
			any = true
	if not any and w.hud:
		var have := laid_count("fleet")
		w.hud.notify("%d of the six keepsakes lie here. The rest are in the grey ships' holds, out on the sea at night." % have if have < 6 else "All six lie here. The Fleet is in.")


## With all six laid, the grey ships ride at anchor off the strand by night.
func _ships_tick(force: bool) -> void:
	var want: bool = set_done("fleet") and star_open() and w.night
	if want and w.player.global_position.distance_to(w.gpos(w.still_star.site)) > 900.0:
		want = false
	if want == is_instance_valid(_ships) and not force:
		return
	if is_instance_valid(_ships):
		_ships.queue_free()
	_ships = null
	if not want:
		return
	var c: Vector2 = w.still_star.site
	var il: Dictionary = w.terrain.isle_at(c.x, c.y, 1.5)
	var out: Vector2 = (c - (il.c as Vector2)).normalized() if not il.is_empty() else Vector2.RIGHT
	var side := out.orthogonal()
	_ships = Node3D.new()
	w.add_child(_ships)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.62, 0.66, 0.66, 0.7)
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.emission_enabled = true
	grey.emission = Color(0.45, 0.55, 0.6)
	grey.emission_energy_multiplier = 0.35
	for i in 6:
		var p := c + out * 150.0 + side * (i - 2.5) * 34.0
		for k in 8:
			if w.terrain.is_water(p.x, p.y, 0.0):
				break
			p += out * 30.0
		var hold := Node3D.new()
		_ships.add_child(hold)
		hold.position = Vector3(p.x, WIsles.SEA_Y, p.y)
		hold.rotation.y = atan2(side.x, side.y)
		var hull := WIsleLife.put(hold, "pirate", "ship-ghost", Vector3(0, -1.2, 0), 0.0, 1.0, false, Vector3.ZERO, grey, 900.0)
		if hull:
			var bb := WIsleLife.bounds("pirate/ship-ghost", hull)
			hull.scale = Vector3.ONE * (20.0 / maxf(1.0, maxf(bb.size.x, bb.size.z)))
		var l := OmniLight3D.new()
		l.light_color = Color(0.75, 0.88, 1.0)
		l.light_energy = 1.2
		l.omni_range = 18.0
		l.position = Vector3(0, 8, 0)
		hold.add_child(l)
		var lbl: Label3D = w.label3d(WDeep.SHIPS[i][0], Vector3(p.x, WIsles.SEA_Y + 12.0, p.y), 0.8, Color(0.75, 0.85, 0.9), 0.0, true)
		lbl.visibility_range_end = 260.0
		lbl.reparent(_ships)


## A new house by each town's gate, as far as it is built; drawn only while a pilgrim is near.
func _houses_tick() -> void:
	var me: Vector3 = w.player.global_position
	for k in WPlaces.SETTLEMENTS:
		var s := stage(k)
		var near: bool = s > 0 and WPlaces.spos(k).distance_to(Vector2(me.x, me.z)) < DRAW_NEAR
		var had: Array = _houses.get(k, [0, null])
		if near and (int(had[0]) != s or not is_instance_valid(had[1])):
			if is_instance_valid(had[1]):
				had[1].queue_free()
			_houses[k] = [s, build_house(k, s)]
		elif not near and is_instance_valid(had[1]):
			had[1].queue_free()
			_houses.erase(k)


## Where a town's new house stands: just outside its wall, toward the start (by no dice).
func house_spot(k: String):
	var c: Vector2 = WPlaces.spos(k)
	var r := float(WPlaces.SETTLEMENTS[k].get("radius", 30.0))
	var to := WPlaces.start - c
	return _ring(c, to.angle() if to.length() > 1.0 else 0.0, [r + 8.0, r + 14.0, r + 20.0], 0.0)


func build_house(k: String, s: int) -> Node3D:
	var q = house_spot(k)
	if q == null:
		return null
	var n := Node3D.new()
	w.add_child(n)
	n.global_position = w.gpos(q)
	n.rotation.y = (WPlaces.spos(k) - (q as Vector2)).angle()
	var wood: StandardMaterial3D = w.mat(Color(0.42, 0.32, 0.22), 0.9)
	var stone: StandardMaterial3D = w.mat(Color(0.55, 0.53, 0.5), 0.9)
	var thatch: StandardMaterial3D = w.mat(Color(0.6, 0.5, 0.32), 1.0)
	w._add(n, w.box(Vector3.ZERO, Vector3(5.4, 0.5, 4.4), stone, false), Vector3(0, -0.1, 0))
	for x in [-2.5, 2.5]:
		for z in [-2.0, 2.0]:
			w._add(n, w.box(Vector3.ZERO, Vector3(0.25, 3.2, 0.25), wood, false), Vector3(x, 1.6, z))
	if s == 1:
		w._add(n, w.box(Vector3.ZERO, Vector3(5.4, 0.18, 0.18), wood, false), Vector3(0, 3.1, -2.0))
		w._add(n, w.box(Vector3.ZERO, Vector3(5.4, 0.18, 0.18), wood, false), Vector3(0, 3.1, 2.0))
		w._add(n, w.box(Vector3.ZERO, Vector3(1.2, 0.7, 0.9), stone, false), Vector3(3.6, 0.3, 1.0))
	if s >= 2:
		w._add(n, w.box(Vector3.ZERO, Vector3(5.0, 3.0, 0.3), stone, false), Vector3(0, 1.5, -2.0))
		w._add(n, w.box(Vector3.ZERO, Vector3(0.3, 3.0, 4.0), stone, false), Vector3(-2.5, 1.5, 0))
		w._add(n, w.box(Vector3.ZERO, Vector3(0.3, 3.0, 4.0), stone, false), Vector3(2.5, 1.5, 0))
		w._add(n, w.box(Vector3.ZERO, Vector3(1.7, 3.0, 0.3), stone, false), Vector3(-1.65, 1.5, 2.0))
		w._add(n, w.box(Vector3.ZERO, Vector3(1.7, 3.0, 0.3), stone, false), Vector3(1.65, 1.5, 2.0))
	if s >= 3:
		w._add(n, w.box(Vector3.ZERO, Vector3(5.8, 0.25, 2.9), thatch, false, Vector3(0.55, 0, 0)), Vector3(0, 3.7, -1.15))
		w._add(n, w.box(Vector3.ZERO, Vector3(5.8, 0.25, 2.9), thatch, false, Vector3(-0.55, 0, 0)), Vector3(0, 3.7, 1.15))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.45)
		l.light_energy = 1.4
		l.omni_range = 10.0
		l.position = Vector3(0, 2.2, 2.6)
		n.add_child(l)
	var helped := 0
	for i in s:
		if w.flags.has("rebuilt_help_%s_%d" % [k, i + 1]):
			helped += 1
	var lbl: Label3D = w.label3d("The new house (%s)" % ("built" if s >= STAGES.size() else str(stage_def(k, s).name)) + ("\nraised with the fellowship's help" if helped > 0 else ""),
		Vector3.ZERO, 0.4, Color(0.9, 0.82, 0.65), 0.0, true)
	w._add(n, lbl, Vector3(0, 4.8, 0))
	lbl.visibility_range_end = 45.0
	return n


func _fire_tick() -> void:
	if not w.keeping() or not w.flags.has("after_day"):
		return
	var d := int(w.day)
	if fire_night(d + 1) and not w.night and _fire_told != d:
		_fire_told = d
		w.hud.notify("Tomorrow night is the Night of the Fires. The towns will go up to the lit beacons with lanterns.")
	if not fire_night(d) or not w.night:
		return
	if _fire_card != d:
		_fire_card = d
		w.hud.title_card("The Night of the Fires", "The keeping")
		w.hud.notify(FIRE_SAY)
	var me: Vector3 = w.player.global_position
	for i in w.lit:
		if i < 0 or i >= w.beacon_nodes.size():
			continue
		var bp: Vector3 = w.beacon_nodes[i].pos
		var dd := bp.distance_to(me)
		if dd < DRAW_NEAR and int(_fire_seen.get(i, -1)) != d and w.festivals:
			_fire_seen[i] = d
			w.festivals._lanterns(bp, 28, 60.0)
		if dd < FIRE_NEAR and _fire_given != d:
			_fire_given = d
			w.shared("_rq_after", [Net.me(), "fire", [d, int(i)]])


# ------------------------------------------------------------------ shown

## For What Now: tonight's fire, a town's house asking for what you carry, the Fleet's keepsakes for the Star.
func goal(me: Vector3) -> Dictionary:
	if not w.keeping() and not star_open() and not bowls_begun():
		return {}
	var d := int(w.day)
	if fire_night(d) and w.night and _fire_given != d:
		var best = null
		for i in w.lit:
			if i >= 0 and i < w.beacon_nodes.size() and (best == null or w.beacon_nodes[i].pos.distance_to(me) < (best as Vector3).distance_to(me)):
				best = w.beacon_nodes[i].pos
		if best != null:
			return {"kind": "near", "title": "The Night of the Fires", "text": "Go up to a lit beacon and keep it with the towns' folk till the lanterns are up.", "at": best}
	var near := {}
	var nd := INF
	for k in WPlaces.SETTLEMENTS:
		var s := ask_open(k)
		if s <= 0:
			continue
		var st: Dictionary = stage_def(k, s)
		var p: Vector3 = w.gpos(WPlaces.spos(k))
		if p.distance_to(me) < nd:
			nd = p.distance_to(me)
			var have: bool = w.inv.count(str(st.item)) >= int(st.n)
			near = {"kind": "near", "title": "The new house at %s" % WPlaces.place_name(k),
				"text": ("Bring the %d %s to anyone there." if have else "Its %s is up. It wants %d %s.") % ([int(st.n), Items.iname(str(st.item))] if have else [st.name, int(st.n), Items.iname(str(st.item))]),
				"at": p}
	if star_open() and laid_count("fleet") < 6 and SETS.fleet.items.any(func(it): return w.inv.count(str(it)) > 0):
		var sp: Vector3 = w.gpos(w.still_star.site)
		if sp.distance_to(me) < nd:
			near = {"kind": "near", "title": "The Still Star's foot", "text": "Lay the Fleet's keepsakes you carry at the foot of the Star.", "at": sp}
	return near


## For the journal: "Keepsakes laid: 9 of 36 (The Round, ...). Raised since the page: ...", or "".
func journal() -> String:
	var bits: Array = []
	var n := laid_count()
	if n > 0:
		var done: Array = SETS.keys().filter(func(k): return set_done(k)).map(func(k): return str(SETS[k].name))
		bits.append("Keepsakes laid: %d of %d%s" % [n, named_finds().size(), (" (%s whole)" % ", ".join(done)) if not done.is_empty() else ""])
	var told := LINES.keys().filter(func(f): return w.flags.has("told_" + str(f))).size()
	if told > 0:
		bits.append("In Brynja's verse: %d of %d" % [told, LINES.size()])
	var built: Array = []
	for k in WPlaces.SETTLEMENTS:
		if stage(k) > 0:
			built.append("%s %d/%d" % [WPlaces.place_name(k), stage(k), STAGES.size()])
	if not built.is_empty():
		bits.append("New houses: " + ", ".join(built))
	return "    ".join(bits)


## What the road bot reads (debug_worlddump): the sets, Brynja's lines, the rebuilding and the fires, the epilogue
## tales and the keeping's wanted notices.
func dump(v2: Callable) -> Dictionary:
	var d := {"sets": {}, "delve": DELVE, "rebuild_days": REBUILD_DAYS, "stages": STAGES.map(func(s): return {"item": str(s.item), "n": int(s.n)}),
		"fire_every": FIRE_EVERY, "fire_near": FIRE_NEAR, "places": {}, "tales": {},
		"wanted": {"extra": WWanted.KEEP_CAP, "rmin": WWanted.KEEP_RMIN, "rmax": WWanted.KEEP_RMAX, "tier": WWanted.KEEP_TIER, "coin": WWanted.KEEP_COIN}}
	for k in SETS:
		d.sets[k] = {"name": str(SETS[k].name), "items": SETS[k].items, "star": bool(SETS[k].get("star", false))}
	for id in [JETTY, POINT]:
		if WPlaces.ruin_at.has(id):
			d.places[id] = v2.call(WPlaces.ruin_at[id])
	for sid in TALES:
		if not WQuests.STORIES.has(sid):
			continue
		var sto: Dictionary = WQuests.STORIES[sid]
		d.tales[sid] = {"title": str(sto.title), "giver": str(sto.giver), "at": str(sto.get("at", "")), "after": str(sto.get("after", "")),
			"after_all": sto.get("after_all", []), "ready": WIsleFolk.tale_ready(w, sid),
			"steps": (sto.steps as Array).map(func(s): return {"t": str(s.t), "who": str(s.get("who", "")), "ruin": str(s.get("ruin", "")),
				"at": str(s.get("at", "")), "n": int(s.get("n", 0)), "item": str(s.get("item", ""))})}
	return d


## The epilogue tales, opened by the page (WQuests.STORIES).
const TALES := ["lena_ferry", "ketil_home", "round4"]
