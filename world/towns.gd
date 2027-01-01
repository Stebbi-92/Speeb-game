class_name WTowns
extends RefCounted
## What a town is for (0.41), beyond its notices and its festival:
##   - the smith sees to your guns: a field bench only cleans a gun to FIELD_CLEAN; in town it is made as new;
##   - the healer tends you: health, a sleeping draught's rest, the dread and the ringing ears taken off;
##   - a coffer at the town: a chest kept for the fellowship behind its walls, safe from the night's raids;
##   - what the town needs this week: three goods it pays over the odds for, most of them from other lands;
##   - caravans: at first light one goes out from a town with safe roads to its neighbour along the old road.
##     Walk with it; past halfway it is set upon, and it stops until its foes are down; those with it when it
##     comes in are paid;
##   - the night at the wall: on the great night, on some nights when its roads are dangerous, and now and then
##     besides, never two close together, the night comes to a town's wall while one of the fellowship is inside.
##     The bell rings and the wall's music starts a little before they come; those who hold it are thought better of;
##   - a town grows with its standing: a stable by the gate for your cat (FRIEND), and the warden's lamps along
##     its wall (WARDEN), which carry its watch further out.
## The needs and the caravan's road are drawn from the day and the world's seed, so every machine knows them
## without being told; only what is done (a need filled, a caravan held up) is shared.

var w
var hurt: WWounded.Raid   ## those of its people hurt by the night at a town's wall
var word: WElderWord   ## what the one who speaks for a town says of its safety

const FIELD_CLEAN := 80.0      ## a gun cleaned at a bench in the field comes back to this condition, no better
const CARE_PER := 8.0          ## a smith asks a salt for each this many points of wear, on all the guns at once
const CARE_MIN := 3
const TEND_COST := 5           ## salt for the healer's tending
const TEND_REST := 35.0        ## rest her sleeping draught gives
const COFFER_COST := 10        ## salt to take a coffer at a town, once for the fellowship
const COFFER_SLOTS := 16

const NEEDS_N := 3
const NEED_STUFF := ["oil", "red_iron", "heartwood", "salt_crystal", "tar", "obsidian"]
const NEED_COMMON := ["hide", "raw_meat", "cloth", "scrap", "wood", "feather", "bandage"]
const NEED_REP := 2

const CARAVAN_SPEED := 1.6     ## paces a second, the pace of an ox-cart on the old road
const CARAVAN_OUT := 1.0       ## hours after dawn it leaves
const CARAVAN_NEAR := 45.0     ## within this of it, one walks with it
const CARAVAN_COIN := 10       ## the carter's pay for a short road; a longer one pays more (caravan_pay)
const CARAVAN_COIN_PER := 50.0 ## a coin more for each this many paces of road
const CARAVAN_COIN_MAX := 30
const CARAVAN_REP := 2         ## standing at the town it comes in to (and one at the town it left)
const CARAVAN_AMBUSH := 0.5    ## how far along the road it is set upon
## (Caravan overhaul) What a caravan is for: it carries what its town makes, and what it carries matters. Its wagon
## can be lost: each of its attackers within CART_REACH wears it down, and at nothing they take it, and the town it
## was bound for goes without. Come in, its load is sold cheaper there for a few days; lost, prices there rise for a week.
const CART_REACH := 25.0       ## attackers this near the wagon wear it down
const CART_WEAR := 0.3         ## of the wagon's 100, each such attacker takes this much a second
const CART_WEAR_MAX := 2.4     ## and never more than this a second, however many there are
const CARGO_DAYS := 3          ## days a caravan's load is sold cheaper where it came in
const CARGO_PRICE := 0.75
const LOST_DAYS := 7           ## days prices are higher where a caravan bound there was lost
const LOST_PRICE := 1.15
## What each town sends out (the bible, The wider world: salt from Cinderwick, oil from the Lantern Well, iron from the
## Kiln, glacier iron from Hearthholm, sunglass from the Reach); a town not named sends its land's own stuff.
const CARGO := {"cinderwick": "salt_crystal", "saltreach": "salt_crystal", "lanternwell": "oil", "kiln": "red_iron", "hesk": "cloth",
	"hearthholm": "ice_iron", "rimefold": "ice_iron", "hanging": "sunglass", "shadewell": "sunglass", "lenscamp": "lens_glass",
	"hatchpost": "dome_steel", "stillwater": "steppe_horn", "hornring": "steppe_horn"}
## Caravan masters (new names, by the land the caravan is in): each caravan has a named master (Peoples and factions).
const MASTERS := {
	"waste": ["Hadda Venn", "Corm Ashby", "Liss Tanner", "Wil Harrow", "Brannock Dale", "Ysolde Marsh", "Tam Cobble", "Merrin Coldwater"],
	"frost": ["Hrefna Sledwright", "Ulf Kettil", "Ingrid Ice-Road"],
	"sun": ["Tarik Ben Sadi", "Marisa Ochoa", "Nuno Sandoval"],
	"steppe": ["Arslan of the Grass", "Saule Two-Horse", "Temir Long-Rein"],
	"quiet": ["Vell Glasscart", "Ione Lenner", "Osk the Lamp"],
	"domes": ["Halim Hatchward", "Neve Steelcart", "Kalan Duneson"]}

const WALL_EVERY := 100.0      ## seconds between the night's comings at a wall
const WALL_MAX := 4            ## at most this many in a night, at one town
const WALL_DANGER := 0.35      ## the chance, on a night its roads are Dangerous, that the night comes to its wall (0.44.1)
const WALL_PLAIN := 0.06       ## the chance, on a plain night from the third, that the night comes to a wall anyway
const WALL_REST := 3           ## after the night comes to a wall, it comes to none for this many nights (the great night aside)
const WALL_WARN := 30.0        ## the bell rings and the banner goes up this long before the first of them reach the gate
const WALL_PER_REP := 5        ## a standing for each this many put down at the wall, up to WALL_REP_MAX
const WALL_REP_MAX := 3

const FRIEND := 5              ## standing for the stable (as WTownRoads.HONOUR_FRIEND)
const WARDEN := 12             ## and for the warden's lamps (as WTownRoads.HONOUR_WARDEN)
const LAMPS_REACH := 20.0      ## the warden's lamps carry a town's watch this much further


func _init(world) -> void:
	w = world
	word = WElderWord.new(world)
	hurt = WWounded.Raid.new(world)


# ------------------------------------------------------------------ talk

## What one may ask of this person, by their trade: [line, callable that returns what they say, and the group of
## the talk menu it goes in when it is not one of the services: "work"].
func talk_options(pid: String) -> Array:
	var pd: Dictionary = WPlaces.PEOPLE.get(pid, {})
	var k := str(pd.get("at", ""))
	var ledger := ledger_word(pid)
	if not WPlaces.SETTLEMENTS.has(k):
		return ledger   # (the near isles' folk: only what a road band has brought them)
	var role := str(pd.get("role", ""))
	var out: Array = []
	if refuses(pid):
		return out
	match role:
		"archivist":
			out.append(["Read me what the Order wrote of this land. (%d coin)" % ARCHIVE_COST, func(): return archive()])
		"captain":
			out.append(["Will the night come to the wall?", func(): return captain(k)])
		"pitmaster":
			out.append(["Put me in the pit.", func(): return pit_ask()])
	if role == "smith" or (role == "trader" and not w.town_roads._town_has_role(k, "smith")):
		var cost := care_cost()
		if cost > 0 and forge_free(pid):
			out.append(["See to my guns. (free today)", func(): return care(k, true)])
		elif cost > 0:
			out.append(["See to my guns. (%d salt)" % cost, func(): return care(k)])
	if role == "healer":
		w.wounds.healer_met()
		out.append(["Tend me. (%d salt)" % TEND_COST, func(): return tend()])
		if w.scars and w.scars.wound_count() > 0:
			out.append(["Treat my wounds: %s. (%d salt)" % [w.scars.describe(), w.scars.treat_cost()], func(): return w.scars.treat()])
	if role in ["elder", "trader", "warden", "quartermaster"] or (role != "healer" and not _has_any(k, ["elder", "trader"])):
		out.append(["Open the fellowship's coffer here." if has_coffer(k) else "Keep a coffer for us here. (%d salt)" % COFFER_COST, func(): return coffer(k)])
	if role in ["trader", "quartermaster", "elder"]:
		out.append(["What does the town need?", func(): return needs_talk(k), "work"])
		var c := caravan_today()
		if not c.is_empty() and c.from == k:
			out.append(["Is a caravan going out?", func(): return caravan_talk(c), "work"])
	if role in ["elder", "captain", "warden"] and w.get("bands") != null:
		for jb in w.bands.jobs_at(k):
			var jid := str(jb[0])
			out.append([WBands.speak_label(str(jb[1])), func(): return w.bands.speak_for(jid, k)])   # (a band's lost one)
	out.append_array(ledger)
	if pid == "orla" and w.post:
		out.append_array(w.post.talk_options())   # the Guild Post (0.50)
	if role == "elder" and stable_here(k):
		out.append(["Stable my cat.", func(): return stable(k)])
	if w.city_life:
		out.append_array(w.city_life.talk_options(pid))   # the city's attractions (0.52)
	out.append_array(word.talk_options(pid))
	return out


## What the road ledger's bands have given one to say (the road ledger, 4 to 16).
func ledger_word(pid: String) -> Array:
	var out: Array = []
	if pid == "sister_agna" and w.get("lamp_walk") != null:
		out.append_array(w.lamp_walk.agna_options())   # the one the Lamp-Walk sent her
	if pid in ["corvin", "hal"] and w.get("penitents") != null:
		out.append_array(w.penitents.corvin_options() if pid == "corvin" else w.penitents.hal_options())   # Gallowmere's young; Ebba's bowl
	if pid == "benedek" and w.get("lampless") != null:
		out.append_array(w.lampless.benedek_options())   # the marked barrel; Mattie, back at the Well
	if pid == "corra" and w.get("dark_sailers") != null:
		out.append_array(w.dark_sailers.corra_options())   # Sander, come to tell her about the star
	if pid in ["nell", "solveig"] and w.get("low_brines") != null:
		out.append_array(w.low_brines.word(pid))   # the false lamps off Kalaja
	if pid in ["thora", "ennis", "idris", "bair", "ileana"] and w.get("ninth_bands") != null:
		out.append_array(w.ninth_bands.word(pid))   # the Ninth's men on the Far Shores
	return out


## Whether this one of the city's quarters turns the fellowship away: the cast-out are not served there until the
## little towns speak for them (WTownBuild.city_earned).
func refuses(pid: String) -> bool:
	var pd: Dictionary = WPlaces.PEOPLE.get(pid, {})
	if w.get("low_brines") != null and w.low_brines.croft_shut(pid):
		return true   # (the road ledger, 16: a share of the Brines' wrecking, and the Keeper's Croft is shut)
	return bool(pd.get("city", false)) and not w.town_build.city_earned()


const REFUSALS := [
	"\"We do not serve the cast-out here. Go and be useful to the little towns. Word gets back.\"",
	"\"Not to you. Not yet. The Crossing's old ward will trade with anyone; the quarters will not.\"",
	"\"The city has its own to look after. Come back when someone outside the wall will vouch for you.\"",
]

func refusal(pid: String) -> String:
	if w.get("low_brines") != null and w.low_brines.croft_shut(pid):
		return WLowBrines.SAY_SHUT
	return REFUSALS[absi(hash(pid)) % REFUSALS.size()]


# ------------------------------------------------------------------ the archive, the captain, the pit

const ARCHIVE_COST := 5
const ARCHIVE_FINDS := 3
const PIT_ROUNDS := 3
const PIT_COIN := 15

func archive() -> String:
	if w.inv.count("coin") < ARCHIVE_COST:
		return "\"%d coin for the reading. The lamps do not fill themselves.\"" % ARCHIVE_COST
	var me: Vector3 = w.player.global_position
	var left: Array = w.ruins.filter(func(r): return not r.has("isle") and not w.known_ruins.has(r.id))
	if left.is_empty():
		return "\"There is nothing in the Order's papers that you have not walked over already.\""
	w.inv.take("coin", ARCHIVE_COST)
	left.sort_custom(func(a, b): return me.distance_to(a.pos) < me.distance_to(b.pos))
	var names: Array = []
	for i in mini(ARCHIVE_FINDS, left.size()):
		var r: Dictionary = left[i]
		w.known_ruins[r.id] = true
		w.town_people._rumoured[r.id] = true
		names.append("%s, %s" % [r.name, WPlaces.dir_word(Vector2(me.x, me.z), Vector2(r.pos.x, r.pos.z))])
	return "He reads from three brittle sheets, slowly, tracing the lines with a finger: %s. They are marked on your map." % "; ".join(names)


func captain(k: String) -> String:
	if w.night:
		return "\"It is already night. Get on the wall or get under a roof.\""
	var will: bool = wall_night(k)
	return ("\"Tonight? The roads are bad enough that something will try the gates. If you are inside, be on the wall when the bell goes. The city remembers who was.\"" if will
		else "\"Most nights the wall is quiet. Not all. When our bell rings after dark, come up. The city remembers who was there.\"")


var pit_on := false        ## a fight is on in the pit (told to all)
var wall_at := {}          ## the towns the night has come to: key -> the night it came (told to all)

## Whether there is a fight here within a town (0.41), where the watch keeps no one safe: in the pit while its rounds
## are on; or out of doors in a town the night has come to, till dawn (under a roof one is let be). armed: asked for
## a gun in the hand, which there comes off safe only with a foe near.
func fight_at(p: Vector3, armed := false) -> bool:
	if pit_on and w.town_build.city_pit != Vector3.INF and p.distance_to(w.town_build.city_pit) < 12.0:
		return true
	if not w.night or wall_at.is_empty():
		return false
	var k: String = w.settlement_at(p, w.TOWN_SAFE)
	if k == "" or int(wall_at.get(k, -1)) != w.nights:
		return false
	if armed:
		return w.enemies.any(func(e): return is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(p) < 60.0)
	return not w.enclosed(p)


var _pit := {}   ## the host's: {"round", "foes", "by"} while a fight is on

func pit_ask() -> String:
	if w.night:
		return "\"The pit is shut after the bell. Come back by day.\""
	if WCalendar.seventh(w):
		return "\"Not on the Seventh. That is my one rule, and I have kept it longer than the wall has stood.\""
	if not _pit.is_empty() or pit_on:
		return "\"There is a fight on. Wait your turn.\""
	var rg: int = w.city_life.next_rung() if w.city_life else 0
	w.shared("_w_town", ["pit_start", [Net.me(), rg]])
	var line: String = w.city_life.pit_line() if w.city_life else "Three rounds."
	return "\"%s Walk in when you hear the gate in the floor. Bring friends if you like; the crowd likes a crowd. If you walk out, you have lost.\" (The pit is in the south-west quarter.)" % line


## The host, each second: the pit's rounds, one after another, while the fighter stays in it.
func host_pit(_delta: float) -> void:
	if _pit.is_empty() or w.town_build.city_pit == Vector3.INF:
		return
	var who: Node3D = null
	for t in w.targets():
		if w.pid_of(t) == int(_pit.by):
			who = t
	_pit.t = float(_pit.get("t", 0.0)) + 1.0
	if who == null or (float(_pit.t) > 30.0 and who.global_position.distance_to(w.town_build.city_pit) > 14.0) or w.night:
		for e in _pit.foes:
			if is_instance_valid(e):
				e.die(false)
		w.shared("_w_town", ["pit_over", [int(_pit.by), false, int(_pit.get("rung", 0)), _in_pit()]])
		_pit = {}
		return
	if float(_pit.t) < 20.0 or who.global_position.distance_to(w.town_build.city_pit) > 12.0 and int(_pit.round) == 0:
		return   # time to walk there, and in
	var live: Array = (_pit.foes as Array).filter(func(e): return is_instance_valid(e) and e.is_alive())
	if not live.is_empty():
		return
	if int(_pit.round) >= PIT_ROUNDS:
		var rg := int(_pit.get("rung", 0))
		if w.city_life:
			w.city_life.pit_won(rg)
		w.shared("_w_town", ["pit_over", [int(_pit.by), true, rg, _in_pit()]])
		_pit = {}
		return
	_pit.round = int(_pit.round) + 1
	var roster: Array = w.forms_at(w.town_build.city_pit)
	var foes: Array = []
	var rg := int(_pit.get("rung", 0))
	for i in WCityLife.pit_foes(int(_pit.round), rg):
		var e = w._spawn_near(roster[randi() % roster.size()], w.town_build.city_pit, 3.0, 7.0, true, false, 0.0)   # (in the pit with its fighter)
		if e:
			e.set_meta("raid", true)
			if e.has_method("seek"):
				e.seek(who.global_position, 30.0)
			foes.append(e)
	# The ladder's fifth and tenth rungs: a named one out of the deep cages, last of all
	if int(_pit.round) == PIT_ROUNDS and WCityLife.CHAMP_RUNGS.has(rg):
		var ce = w._spawn_near(roster[randi() % roster.size()], w.town_build.city_pit, 3.0, 6.0, true, false, 0.0)
		if ce:
			ce.set_meta("raid", true)
			if ce.champion == "":
				ce.become_champion("plated" if rg >= 9 else "swift")
			ce.max_hp *= 1.5 if rg >= 9 else 1.2
			ce.hp = ce.max_hp
			if ce._name_l:
				ce._name_l.text = WCityLife.CHAMP_RUNGS[rg]
			if ce.has_method("seek"):
				ce.seek(who.global_position, 30.0)
			foes.append(ce)
	_pit.foes = foes
	w.shared("_w_town", ["pit_round", [int(_pit.round)]])


## (Host) everyone in the pit's ring just now.
func _in_pit() -> Array:
	var out: Array = []
	for t in w.targets():
		if t.global_position.distance_to(w.town_build.city_pit) < 12.0:
			out.append(w.pid_of(t))
	return out


func _has_any(k: String, roles: Array) -> bool:
	for r in roles:
		if w.town_roads._town_has_role(k, r):
			return true
	return false


# ------------------------------------------------------------------ the smith

## Salt to see to every gun one carries that is worn at all; 0 when none is.
func care_cost() -> int:
	var wear := 0.0
	for g in _guns():
		wear += 100.0 - Arms.cond_of(g)
	if wear < 1.0:
		return 0
	return maxi(CARE_MIN, int(ceil(wear / CARE_PER)))


func _guns() -> Array:
	var out: Array = []
	if w.arms and w.arms.get("owned") is Array:
		for g in w.arms.owned:
			if Arms.LIFE.has(g):
				out.append(g)
	return out


## Ember Hollow's holy day, the day the crater first burned: Gorm forges for anyone, free.
func forge_free(pid: String) -> bool:
	return pid == "gorm" and WCalendar.holy_today(w, "emberhollow")


func care(k: String, free := false) -> String:
	var cost := 0 if free else care_cost()
	if care_cost() <= 0:
		return "\"There is nothing wrong with these. Go and use them.\""
	if w.inv.count("salt") < cost:
		return "\"%d salt, and I strip every one of them down. You have not got it.\"" % cost
	w.inv.take("salt", cost)
	var a: Dictionary = Game.arms_now()
	if not a.get("cond") is Dictionary:
		a["cond"] = {}
	for g in _guns():
		a.cond[g] = 100.0
	if w.player and w.player.weapon:
		w.player.weapon.set_jammed(false)
	w.sfx("thud", -6)
	if free:
		return "\"The day the crater first burned. I forge for anyone today, and take nothing for it.\" Your guns are as good as new."
	return "\"Springs, pins, the lot. A bench in the field gets the grit out; it does not do this.\" Your guns are as good as new."


# ------------------------------------------------------------------ the healer

func tend() -> String:
	if w.inv.count("salt") < TEND_COST:
		return "\"%d salt. I do not like to ask, but the herbs do not grow themselves.\"" % TEND_COST
	w.inv.take("salt", TEND_COST)
	w.player.health = w.player.max_health
	w.hud.set_health(1.0, true)
	w.wounds.clear()   # what bleeds is closed and what is broken is set
	w.rest = minf(100.0, w.rest + TEND_REST)
	if w.dread:
		w.dread.level = 0.0
	var ears = WEars.of(w)
	if ears:
		ears.clear()
	return "She cleans what needs cleaning and binds the rest, then gives you something bitter to drink. \"Sleep tonight. Under a roof.\""


# ------------------------------------------------------------------ the coffer

func coffer_id(k: String) -> String:
	return "coffer_" + k


func has_coffer(k: String) -> bool:
	return w.containers.has(coffer_id(k))


func coffer(k: String) -> String:
	var first := not has_coffer(k)
	if first:
		if w.inv.count("salt") < COFFER_COST:
			return "\"A strongbox behind the wall costs %d salt, once. It is kept for all of you, here in %s.\"" % [COFFER_COST, town_name(k)]
		w.inv.take("salt", COFFER_COST)
		w.hud.notify("A coffer is kept for the fellowship at %s." % town_name(k))
	w.shared("_rq_coffer", [Net.me(), k])
	if first:
		return "\"Here. Whatever you leave in it stays in it, whatever comes in the night. Ask me for it when you are back.\""
	return "\"Here it is, as you left it.\""


func town_name(k: String) -> String:
	return str(WPlaces.SETTLEMENTS.get(k, {}).get("name", k.capitalize()))


## The coffer of a container id, else "" (its town's key).
static func coffer_town(id: String) -> String:
	return id.substr(7) if id.begins_with("coffer_") else ""


## The host: the coffer made (if it was not) and opened for the asker.
func rq_coffer(by: int, k: String) -> void:
	var id := coffer_id(k)
	if not w.containers.has(id):
		var slots: Array = []
		slots.resize(COFFER_SLOTS)
		w.shared("_w_cont", [id, slots])
	if by == Net.me():
		# After the talk window has said its line (the talk menu draws what coffer() says once it returns, and
		# drawn now it would cover the coffer: the coffer bought or opened, and nothing to put anything in)
		w._w_opened.call_deferred(id)
	else:
		Net.call_peer(by, "_w_opened", [id])


# ------------------------------------------------------------------ what the town needs

func week() -> int:
	return int((w.day - 1) / 7)


## This week's needs of a town: [item, how many, coin each], drawn from the world's seed, the town and the week.
func needs(k: String) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s:%s:%d" % [w.world_seed, k, week()])
	var own := str(w.HOME_STEP_STUFF.get(w.land_at(w.gpos(WPlaces.spos(k))), ""))
	var stuff: Array = NEED_STUFF.filter(func(s): return s != own and Items.DB.has(s))
	var common: Array = NEED_COMMON.filter(func(s): return Items.DB.has(s))
	var out: Array = []
	for i in NEEDS_N:
		var from_stuff := i < 2
		var pool: Array = stuff if from_stuff else common
		if pool.is_empty():
			continue
		var it: String = pool[r.randi() % pool.size()]
		pool.erase(it)
		out.append([it, r.randi_range(2, 4) if from_stuff else r.randi_range(6, 10), 4 if from_stuff else 1])
	return out


func need_flag(k: String, i: int) -> String:
	return "need_%s_%d_%d" % [k, week(), i]


func needs_talk(k: String) -> String:
	var lines: Array = []
	var paid := 0
	for i in needs(k).size():
		var n: Array = needs(k)[i]
		if w.flags.has(need_flag(k, i)):
			lines.append("%s: we have had it, thank you." % Items.iname(n[0]).capitalize())
			continue
		if w.inv.count(n[0]) >= int(n[1]):
			w.inv.take(n[0], int(n[1]))
			var coin := int(n[1]) * int(n[2])
			w.give([["coin", coin]])
			w.shared("_w_flag", [need_flag(k, i)])
			w.shared("_w_town_rep", [Net.my_name(), k, NEED_REP])
			paid += coin
			lines.append("%d %s: here, %d coin for it." % [int(n[1]), Items.iname(n[0]), coin])
		else:
			lines.append("%d %s, %d coin each (you have %d)." % [int(n[1]), Items.iname(n[0]), int(n[2]), w.inv.count(n[0])])
	var head := "\"This week we are short of these. Bring them and we pay over the odds.\"" if paid == 0 else "\"Good. That will see us through.\""
	return head + "\n\n" + "\n".join(lines) + "\n\nThe list changes every seventh day."


# ------------------------------------------------------------------ caravans

## What a town's caravans carry (CARGO, else its land's own stuff).
static func cargo_of(w, k: String) -> String:
	if CARGO.has(k):
		return str(CARGO[k])
	if WPlaces.SETTLEMENTS.has(k) and w != null:
		var own := str(Wasteland.HOME_STEP_STUFF.get(w.land_at(w.gpos(WPlaces.spos(k))), ""))
		if own != "" and Items.DB.has(own):
			return own
	return "cloth"


## A caravan master's name, drawn by a seed from the land's own (MASTERS; the home lands' where it has none).
static func master_for(land: String, sd: int) -> String:
	var names: Array = MASTERS.get(land, MASTERS.waste)
	return str(names[absi(sd) % names.size()])


## How much of its load a caravan's master gives each who saved it: more of a cheap load, less of a dear one.
static func cargo_share(item: String) -> int:
	return clampi(int(24.0 / maxf(1.0, float(Items.info(item).get("value", 6)))), 1, 4)


## "carts of lamp oil"
static func carts_of(item: String) -> String:
	return "carts of %s" % Items.iname(item).to_lower()


## What a caravan's coming or loss does to a town's prices, for one good: its load cheaper for CARGO_DAYS after it
## came in, and everything dearer for LOST_DAYS after one bound there was lost.
func caravan_price(k: String, id: String) -> float:
	var m := 1.0
	if w.flags.has("cargo:%s:%s" % [k, id]) and int(w.day) - int(w.flags["cargo:%s:%s" % [k, id]]) <= CARGO_DAYS:
		m *= CARGO_PRICE
	if w.flags.has("cvgone:" + k) and int(w.day) - int(w.flags["cvgone:" + k]) <= LOST_DAYS:
		m *= LOST_PRICE
	return m


## (Every machine) a caravan's load has come in at a town: sold cheaper there for a few days.
func cargo_in(k: String, item: String) -> void:
	w.flags["cargo:%s:%s" % [k, item]] = int(w.day)
	WNews.note(w, "cvin", k)


## (Every machine) a caravan bound for a town was lost: its prices rise for a week, and it talks of it.
func cargo_lost(k: String) -> void:
	w.flags["cvgone:" + k] = int(w.day)
	WNews.note(w, "cvlost", k)


## What the day's carter pays each who walked with the cart, by the length of its road.
func caravan_pay(c: Dictionary) -> int:
	return mini(CARAVAN_COIN_MAX, CARAVAN_COIN + int(float(c.get("len", 0.0)) / CARAVAN_COIN_PER))


## Today's caravan, or {}: from a town with safe roads to a neighbour on the old road. {from, to, pts, len, out}
var _cv_frame := -1
var _cv_day := -1
var _cv_safe := 0   ## the towns' safety it was worked out with: a road is taken only from a town safe enough
var _cv: Dictionary = {}

## Asked several times a frame (the cart, the compass twice, the talk): worked out once a frame. The road copied and
## measured each time was most of what the compass cost.
func caravan_today() -> Dictionary:
	var f := Engine.get_process_frames()
	var sh: int = w.town_roads.safety.hash() if w.town_roads else 0
	if f == _cv_frame and _cv_day == int(w.day) and _cv_safe == sh:
		return _cv
	_cv = _caravan_today()
	_cv_frame = f
	_cv_day = int(w.day)
	_cv_safe = sh
	return _cv


func _caravan_today() -> Dictionary:
	if WPlaces.roads.is_empty():
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash("caravan:%s:%d" % [w.world_seed, w.day])
	var order: Array = range(WPlaces.roads.size())
	for i in order.size():
		var j := r.randi_range(i, order.size() - 1)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	var flip := r.randf() < 0.5
	for idx in order:
		var road: Array = WPlaces.roads[idx]
		var a := str(road[0])
		var b := str(road[1])
		var pts := PackedVector2Array(road[2])
		if flip:
			var t2 := a
			a = b
			b = t2
			pts.reverse()
		if w.town_roads.safety_of(a) < 60:
			continue
		var length := 0.0
		for i in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
		return {"from": a, "to": b, "pts": pts, "len": length, "out": w.weather.dawn() + CARAVAN_OUT, "day": w.day,
			"master": master_for("waste", r.randi()), "cargo": cargo_of(w, a)}
	return {}


var held := 0.0          ## seconds the day's caravan has stood while it was set upon (the host's, told to all)
var _held_day := -1
var _ambushed := -1      ## the day it was set upon (host)
var _ambush: Array = []  ## its foes (host)
var cond := 100.0        ## what is left of the day's wagon, of 100 (the host's, told to all)
var _cond_day := -1
var _cond_told := 100.0  ## (host) what it was when last told to all
var _lost := -1          ## the day its wagon was taken
var _told_out := -1      ## (each machine) the day one at its town was told it was going out
var _arrived := -1       ## the day it came in
var _on_road := -1       ## the day it was last seen under way (host): a world loaded after it came in does not pay again
var _node: Node3D
var _node_day := -1
var _wheels: Array = []      ## the cart's wheels, turned as it goes
var _carters: Array = []     ## the two who walk beside it, their feet kept on the ground
var _last_along := -1.0      ## how far along it was last frame, so the wheels and feet go as far as the cart
const WHEEL_R := 0.45
## (0.51.1) One who stands in the cart's road stops it until they step aside: it does not roll through them.
const CART_FRONT := 1.4      ## from the middle to the front of the cart
const CART_WAY := 3.2        ## how far ahead of its front it looks for one in its way (two seconds at its pace)
const CART_SIDE := 1.25      ## how far either side of the road's line one is in its way (half the cart, and a body)
var _block_at := -1.0        ## the hour the cart was stopped by one in its way, -1 when it is not (told to all)
var _block_day := -1
const CART_WHEELBASE := 0.9  ## from the middle to the front and back axles
const CART_TRACK := 0.85     ## from the middle to the wheels on either side


func caravan_talk(c: Dictionary) -> String:
	var hrs: float = float(c.len) / CARAVAN_SPEED / w.DAY_SECONDS * 24.0
	var to: String = WPlaces.SETTLEMENTS[c.to].name
	var it := str(c.get("cargo", "cloth"))
	var when := "It went out at first light. Catch it up on the road." if caravan_along(c) >= 0.0 else "It goes out an hour after first light."
	if is_lost(c):
		return "\"Gone. They took the wagon on the road to %s, load and all. %s will go short this week.\"" % [to, to]
	if _arrived == w.day:
		return "\"In already, at %s. Come back tomorrow.\"" % to
	return "\"%s takes the %s to %s. %s It is %d paces of old road, and it does not go fast. Past halfway they are always set upon. Keep them off the wagon and there is %d coin for you at the other end, and a share of the load. Let them take it and %s goes without.\" (It takes about %d minutes.)" % [
		str(c.get("master", "The carter")), carts_of(it), to, when, int(c.len / 10.0) * 10, caravan_pay(c), to, int(round(hrs / 24.0 * w.DAY_SECONDS / 60.0))]


## Whether the day's wagon was taken on the road.
func is_lost(c: Dictionary) -> bool:
	return not c.is_empty() and (_lost == int(c.get("day", -1)) or int(w.flags.get("cvtaken", -1)) == int(c.get("day", -1)))


## What is left of the day's wagon, of 100.
func cart_cond() -> float:
	return cond if _cond_day == w.day else 100.0


## How far along its road the caravan is, in paces: -1 before it leaves, its length once it is in.
func caravan_along(c: Dictionary) -> float:
	if c.is_empty():
		return -1.0
	# The day turns at midnight, so in the small hours this is already the new day's cart, still in its yard. (Read as
	# long in, it was counted as arrived before it had left, and the day's walk was never set upon nor paid.)
	if w.clock < float(c.out):
		return -1.0
	var hours: float = w.clock - float(c.out)
	var stood := held if _held_day == w.day else 0.0
	if _block_at >= 0.0 and _block_day == w.day:
		stood += maxf(0.0, w.clock - _block_at) / 24.0 * w.DAY_SECONDS   # stopped for one in its way, since then
	var secs: float = hours / 24.0 * w.DAY_SECONDS - stood
	return clampf(secs * CARAVAN_SPEED, 0.0, float(c.len))


func caravan_pos(c: Dictionary, along: float) -> Vector3:
	var pts: PackedVector2Array = c.pts
	var left := along
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if left <= seg:
			var p := pts[i].lerp(pts[i + 1], left / maxf(seg, 0.01))
			return w.gpos(p)
		left -= seg
	return w.gpos(pts[pts.size() - 1])


## The host, each second: the caravan set upon once it is past halfway with one of the fellowship by it; held
## while its foes stand; those by it when it comes in, paid.
func host_caravan(delta: float) -> void:
	var c := caravan_today()
	if c.is_empty():
		return
	var along := caravan_along(c)
	if along < 0.0 or _arrived == w.day or is_lost(c):
		return
	var at := caravan_pos(c, along)
	var near: Array = w.targets().filter(func(t): return t.global_position.distance_to(at) < CARAVAN_NEAR)
	if _ambushed != w.day and along >= float(c.len) * CARAVAN_AMBUSH and along < float(c.len) and not near.is_empty():
		_ambushed = w.day
		_ambush = []
		var roster: Array = w.forms_at(at)
		for i in 4 + mini(w.nights / 3, 4):
			var e = w._spawn_near(roster[randi() % roster.size()], at, 18.0, 28.0, true)
			if e:
				e.set_meta("raid", true)
				if e.has_method("seek"):
					e.seek(at, 60.0)
				_ambush.append(e)
		w.shared("_w_town", ["caravan_hit", [c.from, c.to]])
	var standing := _ambush.any(func(e): return is_instance_valid(e) and e.is_alive())
	if standing:
		# Its attackers at the wagon wear it down; at nothing they have it
		var at_cart := _ambush.filter(func(e): return is_instance_valid(e) and e.is_alive() and (e as Node3D).global_position.distance_to(at) < CART_REACH).size()
		if _cond_day != w.day:
			_cond_day = w.day
			cond = 100.0
			_cond_told = 100.0
		cond = maxf(0.0, cond - minf(CART_WEAR_MAX, CART_WEAR * at_cart) * delta)
		if cond <= 0.0:
			w.shared("_w_town", ["caravan_lost", [c.from, c.to, w.day]])
			w.shared("_w_safety", [str(c.from), -WTownRoads.SAFETY_FLED, ""])   # the road it was taken on is the less safe
			return
		if _cond_told - cond >= 5.0:
			_cond_told = cond
			w.shared("_w_town", ["cart", [w.day, cond]])
	_host_way(c, along, standing)
	if standing:
		if _held_day != w.day:
			_held_day = w.day
			held = 0.0
		held += delta
		w.shared("_w_town", ["held", [w.day, held]])
	if along < float(c.len) - 0.5:
		_on_road = w.day
	else:
		_arrived = w.day
		if _on_road != w.day:
			return
		var by: Array = []
		for t in near:
			by.append(w.pid_of(t))
		w.shared("_w_town", ["caravan_in", [c.to, by, w.day, cart_cond()]])


## Whether one of the fellowship stands in the cart's road, in front of it or in it.
func in_way(c: Dictionary, along: float) -> bool:
	if c.is_empty() or along < 0.0 or along >= float(c.len) - 0.5:
		return false
	var at := caravan_pos(c, along)
	var ahead := caravan_pos(c, minf(along + 3.0, float(c.len)))
	var f := Vector2(ahead.x - at.x, ahead.z - at.z)
	if f.length() < 0.05:
		return false
	f = f.normalized()
	for t in w.targets():
		var tp: Vector3 = (t as Node3D).global_position
		if absf(tp.y - at.y) > 3.0:
			continue
		var o := Vector2(tp.x - at.x, tp.z - at.z)
		var fwd := o.dot(f)
		if fwd > -CART_FRONT and fwd < CART_FRONT + CART_WAY and absf(o.cross(f)) < CART_SIDE:
			return true
	return false


## The host, each second: the cart stops for one in its way, and goes on once they have stepped aside. (Set upon,
## it is stood anyway: that is counted in held.)
func _host_way(c: Dictionary, along: float, standing: bool) -> void:
	var blocked: bool = not standing and in_way(c, along)
	var stopped: bool = _block_at >= 0.0 and _block_day == w.day
	if blocked == stopped:
		return
	var h: float = held if _held_day == w.day else 0.0
	if stopped:
		h += maxf(0.0, w.clock - _block_at) / 24.0 * w.DAY_SECONDS
	w.shared("_w_town", ["way", [w.day, h, w.clock if blocked else -1.0]])


func on_shared(op: String, args: Array) -> void:
	if op.begins_with("hurt"):
		hurt.on_shared(op, args)
		return
	match op:
		"way":
			_held_day = int(args[0])
			held = float(args[1])
			_block_day = int(args[0])
			_block_at = float(args[2])
		"caravan_hit":
			var ch := caravan_today()
			if not Net.dedicated and w.player and not ch.is_empty() and w.player.global_position.distance_to(caravan_pos(ch, caravan_along(ch))) < 200.0:
				w.hud.notify("%s: \"They're on us! Keep them off the wagon, or they'll have the lot!\" The cart stands until they are down." % str(ch.get("master", "The carter")))
				w.sfx("bell", -8, null, 1.1)
		"cart":
			_cond_day = int(args[0])
			cond = float(args[1])
			var cc := caravan_today()
			if not Net.dedicated and w.player and not cc.is_empty() and w.player.global_position.distance_to(caravan_pos(cc, caravan_along(cc))) < 200.0:
				if cond <= 50.0 and cond > 45.0:
					w.hud.notify("The wagon is half broken. %s is shouting for help." % str(cc.get("master", "The carter")))
				elif cond <= 25.0 and cond > 20.0:
					w.hud.notify("The wagon will not hold much longer!")
		"caravan_lost":
			_lost = int(args[2])
			_arrived = int(args[2])
			w.flags["cvtaken"] = int(args[2])
			var kl := str(args[1])
			cargo_lost(kl)
			if not Net.dedicated and w.player and w.player.global_position.distance_to(w.gpos(WPlaces.spos(str(args[0])))) < 2500.0:
				w.hud.notify("The caravan to %s is taken, load and all. %s will go short this week." % [WPlaces.SETTLEMENTS[kl].name, WPlaces.SETTLEMENTS[kl].name])
		"cargo_in":
			cargo_in(str(args[0]), str(args[1]))
		"cargo_lost":
			cargo_lost(str(args[0]))
		"held":
			_held_day = int(args[0])
			held = float(args[1])
		"caravan_in":
			_arrived = int(args[2])
			var k := str(args[0])
			var cin := caravan_today()
			var item := str(cin.get("cargo", "")) if str(cin.get("to", "")) == k else ""
			if item != "":
				cargo_in(k, item)
			else:
				WNews.note(w, "cvin", k)
			if Net.dedicated:
				return
			if Net.me() in (args[1] as Array):
				var pay := caravan_pay(cin)
				var got: Array = [["coin", pay]]
				var whole: bool = args.size() > 3 and float(args[3]) >= 100.0
				if item != "":
					got.append([item, cargo_share(item) + (1 if whole else 0)])
				w.give(got)
				var tn: String = WPlaces.SETTLEMENTS[k].name
				var said := "The caravan is in at %s. %s pays you %d coin and %d %s from the load%s. %s will sell it cheaper for a few days, and the town thinks better of you." % [
					tn, str(cin.get("master", "The carter")), pay, int(got[1][1]) if got.size() > 1 else 0, Items.iname(item).to_lower() if item != "" else "goods",
					" (not a scratch on the wagon)" if whole else "", tn]
				w.hud.notify(said)
				w.shared("_w_town_rep", [Net.my_name(), k, CARAVAN_REP])
				if WPlaces.SETTLEMENTS.has(str(cin.get("from", ""))):
					w.shared("_w_town_rep", [Net.my_name(), str(cin.from), 1])
		"pit_start":
			pit_on = true
			if Net.authority() and _pit.is_empty():
				_pit = {"round": 0, "foes": [], "by": int(args[0]), "t": 0.0, "rung": int(args[1]) if args.size() > 1 else 0}
		"pit_round":
			if not Net.dedicated and w.player and w.player.global_position.distance_to(w.town_build.city_pit) < 40.0:
				w.hud.notify("Round %d. The crowd stamps on the boards." % int(args[0]))
				w.sfx("thud", -2, null, 0.6)
		"pit_over":
			pit_on = false
			var in_pit: Array = args[3] if args.size() > 3 and args[3] is Array else [int(args[0])]
			if not in_pit.has(int(args[0])):
				in_pit.append(int(args[0]))
			if w.city_life:
				w.city_life.pit_over(bool(args[1]), int(args[2]) if args.size() > 2 else 0, in_pit)
			elif int(args[0]) == Net.me() and not Net.dedicated and bool(args[1]):
				w.give([["coin", PIT_COIN], ["fittings_fine", 1]])
		"wall":
			wall_at[str(args[0])] = w.nights
			WNews.note(w, "raid", str(args[0]))   # the day the raid is talked of as last night's is the next one
			_wall_told(str(args[0]))
			WTownsfolk.wall_rung(w, str(args[0]), true)   # the able to the gate, the old and the children to the hall
		"wall_quiet":
			var kq := str(args[0])
			wall_at.erase(kq)
			WTownsfolk.wall_rung(w, kq, false)
			if not Net.dedicated and w.player and w.settlement_at(w.player.global_position, w.TOWN_SAFE + 40.0) == kq:
				w.hud.notify("The bell stops. %s's wall is quiet again." % WPlaces.SETTLEMENTS[kq].name)
		"wall_held":
			if not Net.dedicated and Net.my_name() in (args[2] as Array):
				var k2 := str(args[0])
				w.hud.notify("%s held its wall through the night, and you with it." % WPlaces.SETTLEMENTS[k2].name)
				w.shared("_w_town_rep", [Net.my_name(), k2, int(args[1])])


## Every machine, each frame: the caravan seen on its road, near enough to be seen.
func local_tick(delta: float) -> void:
	if w.player == null or Net.dedicated:
		return
	hurt.local_tick(delta)
	var c := caravan_today()
	var along := caravan_along(c)
	_tell_out(c, along)
	var show := not c.is_empty() and along >= 0.0 and along < float(c.len) - 0.5 and not is_lost(c)
	var at := caravan_pos(c, along) if show else Vector3.ZERO
	show = show and at.distance_to(w.player.global_position) < 300.0
	if not show:
		if is_instance_valid(_node):
			_node.queue_free()
		_node = null
		_last_along = -1.0
		return
	if not is_instance_valid(_node) or _node_day != w.day:
		if is_instance_valid(_node):
			_node.queue_free()
		_node = _make_cart()
		_node_day = w.day
		_last_along = -1.0
	var ahead := caravan_pos(c, minf(along + 3.0, float(c.len)))
	var to := ahead - at
	var yaw := _node.rotation.y
	if Vector2(to.x, to.z).length() > 0.1:
		yaw = atan2(to.x, to.z)
	# The cart sits on its four wheels: tilted with the ground under them, not level over its middle
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var hf := _ground_y(at + fwd * CART_WHEELBASE)
	var hb := _ground_y(at - fwd * CART_WHEELBASE)
	var hl := _ground_y(at - side * CART_TRACK)
	var hr := _ground_y(at + side * CART_TRACK)
	var pitch := -atan2(hf - hb, CART_WHEELBASE * 2.0)
	var roll := atan2(hr - hl, CART_TRACK * 2.0)
	_node.global_position = Vector3(at.x, (hf + hb + hl + hr) * 0.25, at.z)
	_cart_label(c)
	_node.rotation = Vector3(pitch, yaw, roll)
	# It goes as far as the road says: the wheels roll that far and the carters walk it; stood (set upon), all stop
	var moved := 0.0 if _last_along < 0.0 else clampf(along - _last_along, 0.0, 5.0)
	_last_along = along
	for wh in _wheels:
		(wh as Node3D).rotation.x += moved / WHEEL_R
	var going := moved > 0.0005 and delta > 0.0
	for f in _carters:
		var fig: Figure = f
		fig.stride = move_toward(fig.stride, 1.0 if going else 0.0, delta * 4.0)
		fig.walk += moved * 5.5
		# Each carter walks on the ground beside the cart, not at the cart's own height and tilt
		var gp := fig.global_position
		fig.global_position = Vector3(gp.x, _ground_y(gp), gp.z)
		fig.global_rotation = Vector3(0, yaw, 0)


func _ground_y(p: Vector3) -> float:
	return w.terrain.height_at(p.x, p.z)


func caravan_mark() -> Array:
	var c := caravan_today()
	var along := caravan_along(c)
	if c.is_empty() or along < 0.0 or along >= float(c.len) - 0.5 or w.player == null or is_lost(c):
		return []
	var at := caravan_pos(c, along)
	if at.distance_to(w.player.global_position) > 600.0:
		return []
	var cc := cart_cond()
	return [at, "%s to %s%s" % [Items.iname(str(c.get("cargo", "cloth"))), WPlaces.SETTLEMENTS[c.to].name, " (set upon, %d%%)" % int(ceil(cc)) if cc < 100.0 else ""]]


## (Each machine) one in or by the town it leaves from is told, as it goes out, whose it is, what it carries and where.
func _tell_out(c: Dictionary, along: float) -> void:
	if c.is_empty() or along < 0.0 or along > 40.0 or _told_out == w.day or w.player == null or is_lost(c):
		return
	_told_out = w.day
	var from: Vector3 = w.gpos(WPlaces.spos(str(c.from)))
	if w.player.global_position.distance_to(from) > float(WPlaces.SETTLEMENTS[c.from].get("radius", 30.0)) + 80.0:
		return
	w.hud.notify("%s's %s go out of %s for %s. Walk with them for pay; past halfway they will be set upon." % [
		str(c.get("master", "The carter")), carts_of(str(c.get("cargo", "cloth"))), WPlaces.SETTLEMENTS[c.from].name, WPlaces.SETTLEMENTS[c.to].name])


## The words over the cart: whose it is, and what is left of it once it has been set upon.
func _cart_label(c: Dictionary) -> void:
	var lbl = _node.get_meta("label") if _node.has_meta("label") else null
	if not is_instance_valid(lbl):
		return
	var cc := cart_cond()
	var t := "%s's caravan" % str(c.get("master", "The carter")) + ("\nWagon %d%%" % int(ceil(cc)) if cc < 100.0 else "")
	if (lbl as Label3D).text != t:
		(lbl as Label3D).text = t
		(lbl as Label3D).modulate = Color(0.95, 0.85, 0.6) if cc > 50.0 else (Color(1.0, 0.6, 0.3) if cc > 25.0 else Color(1.0, 0.35, 0.25))


func _make_cart() -> Node3D:
	var n := Node3D.new()
	w.add_child(n)
	var wood: Material = w.mat(Color(0.36, 0.26, 0.18))
	var cloth: Material = w.mat(Color(0.7, 0.64, 0.52))
	for part in [[Vector3(0, 0.9, 0), Vector3(1.6, 0.5, 2.8), wood], [Vector3(0, 1.6, -0.2), Vector3(1.5, 0.9, 2.2), cloth]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[1]
		mi.mesh = bm
		mi.material_override = part[2]
		mi.position = part[0]
		n.add_child(mi)
	# Spoked wheels, so they are seen to turn (a plain disc turning looks the same as one standing still)
	_wheels.clear()
	var dark: Material = w.mat(Color(0.24, 0.17, 0.12))
	var iron: Material = w.mat(Color(0.2, 0.2, 0.21))
	for x in [-CART_TRACK, CART_TRACK]:
		for z in [-CART_WHEELBASE, CART_WHEELBASE]:
			var wh := Node3D.new()
			wh.position = Vector3(x, WHEEL_R, z)
			n.add_child(wh)
			var tyre := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = WHEEL_R - 0.07
			tm.outer_radius = WHEEL_R
			tm.rings = 24
			tm.ring_segments = 6
			tyre.mesh = tm
			tyre.material_override = iron
			tyre.rotation.z = PI * 0.5   # the torus lies in its own xz: stood up, about the axle (x)
			wh.add_child(tyre)
			for k in 3:
				var sp := MeshInstance3D.new()
				var sb := BoxMesh.new()
				sb.size = Vector3(0.06, (WHEEL_R - 0.05) * 2.0, 0.06)
				sp.mesh = sb
				sp.material_override = dark
				sp.rotation.x = k * PI / 3.0
				wh.add_child(sp)
			var hub := MeshInstance3D.new()
			var hm := CylinderMesh.new()
			hm.top_radius = 0.09
			hm.bottom_radius = 0.09
			hm.height = 0.16
			hub.mesh = hm
			hub.material_override = dark
			hub.rotation.z = PI * 0.5
			wh.add_child(hub)
			_wheels.append(wh)
	_carters.clear()
	for i in 2:
		var f := Figure.new().setup(Figure.townsman(("carter%d" % i).hash(), ""))
		f.position = Vector3(-1.3 if i == 0 else 1.3, 0, 1.6 - i * 2.4)
		f.arms_forward = false
		n.add_child(f)
		_carters.append(f)
	var lbl: Label3D = w.label3d("Caravan", Vector3(0, 3.0, 0), 0.35, Color(0.95, 0.85, 0.6), 0.0, true)
	lbl.get_parent().remove_child(lbl)
	n.add_child(lbl)
	lbl.position = Vector3(0, 3.0, 0)
	lbl.visibility_range_end = 60.0
	n.set_meta("label", lbl)
	return n


# ------------------------------------------------------------------ the night at the wall

var _wall := {}   ## town -> {"t": seconds to the next coming, "n": comings tonight, "foes": [], "down": put down, "by": {name: true}}
var _wall_night := -1


## Whether the night comes to this town's wall tonight: always on the great night; otherwise not within WALL_REST
## nights of the last time it came to any wall, and then by a roll of the night, likelier where the roads are
## Dangerous. (Until 0.44.1 Dangerous roads brought it every night, and roads left alone go Dangerous within a
## week, so most nights spent in a town ended at its gate.) The roll is drawn from the world's seed and the night,
## so the captain can say by day what the night will bring.
func wall_night(k: String) -> bool:
	if not w.great.is_empty() or (Wasteland.great_night(w.nights + 1) and not w.flags.get("ending", "") in ["writer", "unlit"]):
		return true
	if w.nights - int(w.flags.get("wall_last", -100)) <= WALL_REST:
		return false
	var r := RandomNumberGenerator.new()
	r.seed = hash("wall:%s:%s:%d" % [w.world_seed, k, w.nights])
	var odds := WALL_DANGER if w.town_roads.safety_of(k) < WTownRoads.SAFETY_PLEA else (WALL_PLAIN if w.nights >= 3 else 0.0)
	return r.randf() < odds


## Every machine: the night has come to a town's wall. Those in it, or near, see the banner and hear the bell; the
## wall's music plays while they are there (WMusic).
func _wall_told(k: String) -> void:
	if Net.dedicated or w.player == null or not WPlaces.SETTLEMENTS.has(k):
		return
	var nm: String = WPlaces.SETTLEMENTS[k].name
	var p: Vector3 = w.player.global_position
	if w.settlement_at(p, w.TOWN_SAFE + 40.0) == k:
		w.hud.alert_banner("%s is under attack" % nm, "The bell on the wall is ringing: the night is coming to the gates. Get up on the wall and hold them.")
		w.sfx("bell", -4, null, 0.55)
		for i in 3:
			w.get_tree().create_timer(1.1 * (i + 1), false).timeout.connect(func(): w.sfx("bell", -6, null, 0.55))
	elif p.distance_to(w.gpos(WPlaces.spos(k))) < float(WPlaces.SETTLEMENTS[k].radius) + 400.0:
		w.hud.notify("Far off, %s's bell is ringing over and over. The night has come to its wall." % nm)
		w.sfx("bell", -18, null, 0.55)


## Whether one standing here is in, or by, a town the night has come to tonight (for the wall's music).
func wall_here(p: Vector3) -> bool:
	if not w.night or wall_at.is_empty():
		return false
	var k: String = w.settlement_at(p, w.TOWN_SAFE + 40.0)
	return k != "" and int(wall_at.get(k, -1)) == w.nights


## The host, each second of the night.
func host_wall(delta: float) -> void:
	hurt.host_tick()
	if not w.night:
		return
	if _wall_night != w.nights:
		_wall_night = w.nights
		_wall.clear()
	for t in w.targets():
		var k: String = w.settlement_at(t.global_position, w.TOWN_SAFE)
		if k == "":
			continue
		if not _wall.has(k):
			if not wall_night(k):
				_wall[k] = {"off": true}
				continue
			# The bell first, and the banner; the first of them reach the gate a little after
			_wall[k] = {"t": WALL_WARN, "n": 0, "foes": [], "down": 0, "by": {}}
			w.flags["wall_last"] = w.nights
			w.shared("_w_town", ["wall", [k]])
		var s: Dictionary = _wall[k]
		if s.get("off", false):
			continue
		s.by[Net.name_of(w.pid_of(t)) if Net.online else Net.my_name()] = true
	for k in _wall:
		var s: Dictionary = _wall[k]
		if s.get("off", false):
			continue
		var live: Array = []
		for e in s.foes:
			if is_instance_valid(e) and e.is_alive():
				live.append(e)
			else:
				s.down = int(s.down) + 1
		s.foes = live
		hurt.town_tick(k, s, delta)
		s.t = float(s.t) - delta
		if float(s.t) <= 0.0 and int(s.n) < WALL_MAX and live.size() < 4:
			s.t = WALL_EVERY
			s.n = int(s.n) + 1
			_wall_wave(k, s)
		elif int(s.n) >= WALL_MAX and live.is_empty() and not s.get("quiet", false):
			# The last of them put down: the bell stops, the music with it, and the town keeps its watch again
			s["quiet"] = true
			w.shared("_w_town", ["wall_quiet", [k]])


func _wall_wave(k: String, s: Dictionary) -> void:
	var c: Vector3 = w.gpos(WPlaces.spos(k))
	var r: float = WPlaces.SETTLEMENTS[k].radius
	# From the dark, toward one of its two gates (north and south of its middle)
	var gate: Vector3 = c + Vector3(0, 0, -r if randf() < 0.5 else r)
	var from: Vector3 = c + (gate - c).normalized() * (r + w.TOWN_SAFE + 14.0)
	hurt.wave(s, gate)
	var roster: Array = w.forms_at(from)
	var n := 3 + mini(w.nights / 2, 5)
	for i in n:
		var e = w._spawn_near(roster[randi() % roster.size()], from, 2.0, 10.0, true)
		if e:
			e.set_meta("raid", true)   # meant to come in: the watch's ground does not take it
			if e.has_method("seek"):
				e.seek(gate, 90.0)
			w._night_grit(e)
			s.foes.append(e)


## The host, at dawn: those who were inside a town the night came to are thought better of, by what was put down.
func dawn_wall() -> void:
	for k in _wall:
		var s: Dictionary = _wall[k]
		if s.get("off", false) or int(s.get("n", 0)) == 0:
			continue
		var up := mini(WALL_REP_MAX, maxi(1, int(s.down) / WALL_PER_REP))
		w.shared("_w_town", ["wall_held", [k, up, (s.by as Dictionary).keys()]])
	_wall.clear()
	hurt.dawn()


# ------------------------------------------------------------------ a town grows

func stable_here(k: String) -> bool:
	return int(w.rep.get(k, 0)) >= FRIEND


func lamps_here(k: String) -> bool:
	return int(w.rep.get(k, 0)) >= WARDEN


## How far past its wall a town's watch reaches: further with the warden's lamps up.
func watch_of(k: String) -> float:
	return w.TOWN_SAFE + (LAMPS_REACH if lamps_here(k) else 0.0)


func stable(k: String) -> String:
	var m = w.get("mount")
	if m == null or not is_instance_valid(m):
		return "\"Bring the beast and we will see to it. There is hay, and a dry corner.\""
	if m.global_position.distance_to(w.gpos(WPlaces.spos(k))) > WPlaces.SETTLEMENTS[k].radius + 40.0:
		return "\"Your cat is not here. Whistle it in first.\""
	m.hp = m.HP_MAX
	m.breath = m.breath_top() if m.has_method("breath_top") else m.BREATH_MAX
	m.winded = false
	if "fed_to" in m:
		m.fed_to = maxf(float(m.fed_to), w.world_hours() + 24.0)
	return "\"We have rubbed it down and fed it. It bit the boy, but only a little.\" Your cat is rested, fed and whole."


var _built := {}   ## town -> what of its growth has been put up here: "stable", "lamps"

## Every machine, now and then: what a town has grown into, put up where it stands.
func grow_tick() -> void:
	for k in WPlaces.SETTLEMENTS:
		if not WPlaces.settle_at.has(k):
			continue
		var b: Dictionary = _built.get(k, {})
		if stable_here(k) and not b.has("stable"):
			b["stable"] = _put_stable(k)
		if lamps_here(k) and not b.has("lamps"):
			b["lamps"] = _put_lamps(k)
		_built[k] = b


func _put_stable(k: String) -> Node3D:
	var c: Vector3 = w.gpos(WPlaces.spos(k))
	var r: float = WPlaces.SETTLEMENTS[k].radius
	var at: Vector3 = w.gpos(Vector2(c.x + 7.0, c.z + r + 9.0))   # outside the south gate, to one side of the road
	var n := Node3D.new()
	w.add_child(n)
	n.global_position = at
	var wood: Material = w.mat(Color(0.4, 0.3, 0.2))
	var hay: Material = w.mat(Color(0.75, 0.66, 0.38))
	for p in [Vector3(-2, 1.3, -1.5), Vector3(2, 1.3, -1.5), Vector3(-2, 1.3, 1.5), Vector3(2, 1.3, 1.5)]:
		var post := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.25, 2.6, 0.25)
		post.mesh = bm
		post.material_override = wood
		post.position = p
		n.add_child(post)
	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(4.8, 0.2, 3.8)
	roof.mesh = rm
	roof.material_override = wood
	roof.position = Vector3(0, 2.7, 0)
	roof.rotation.x = 0.12
	n.add_child(roof)
	var bale := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.4, 0.7, 0.9)
	bale.mesh = hm
	bale.material_override = hay
	bale.position = Vector3(-1.0, 0.35, -0.9)
	n.add_child(bale)
	var lbl: Label3D = w.label3d("Stable", at + Vector3(0, 3.4, 0), 0.35, Color(0.9, 0.85, 0.7), 0.0, true)
	lbl.visibility_range_end = 30.0
	return n


func _put_lamps(k: String) -> Node3D:
	var c: Vector3 = w.gpos(WPlaces.spos(k))
	var n := Node3D.new()
	w.add_child(n)
	var glass: StandardMaterial3D = w.mat(Color(1.0, 0.8, 0.45))
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.7, 0.35)
	glass.emission_energy_multiplier = 2.0
	var iron: Material = w.mat(Color(0.18, 0.17, 0.16), 0.6, 0.2, 0.25, 0.6)
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		var rr: float = w.town_build.town_wall_r(k, a) + 2.5
		var p: Vector3 = w.gpos(Vector2(c.x + cos(a) * rr, c.z + sin(a) * rr))
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.07
		pm.bottom_radius = 0.1
		pm.height = 3.4
		pole.mesh = pm
		pole.material_override = iron
		pole.position = p + Vector3(0, 1.7, 0)
		n.add_child(pole)
		# An arm from the pole's head, and an iron lantern hung from it (once a glowing box on the pole)
		var out := Vector3(-cos(a), 0, -sin(a))   # toward the town
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.05, 0.05, 0.55)
		arm.mesh = am
		arm.material_override = iron
		arm.position = p + Vector3(0, 3.32, 0) + out * 0.26
		arm.rotation.y = atan2(out.x, out.z)
		n.add_child(arm)
		var lamp := WFireKit.lantern(glass, 1.1)
		lamp.position = p + Vector3(0, 2.72, 0) + out * 0.5
		n.add_child(lamp)
		if i % 2 == 0:
			var li := OmniLight3D.new()
			li.light_color = Color(1.0, 0.72, 0.4)
			li.light_energy = 1.2
			li.omni_range = 14.0
			li.position = p + Vector3(0, 3.4, 0)
			li.distance_fade_enabled = true
			li.distance_fade_begin = 180.0
			li.distance_fade_length = 40.0
			n.add_child(li)
	return n
