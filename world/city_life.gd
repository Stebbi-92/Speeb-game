class_name WCityLife
extends RefCounted
## Reasons to come to the city (approved by Stefan on 30 December 2026; Saint Hesk's day book, "The city's
## attractions"). Saint Hesk's Crossing is where effort on the road turns into things nowhere else has:
##
## - The Guild Exchange: Marro's slate in the citadel. Each week the Guild wants three goods and has too much of
##   two, drawn from the world's seed and the week, so every machine sees the same board. Wanted goods fetch half
##   again the usual price, a glut six tenths; each lot of five the fellowship sells of a wanted good that week takes
##   a twentieth off, down to the usual price, and it comes back next week. On Cloth-day the far goods come in.
## - The pit ladder: Sule's pit is ten rungs now, each harder, with a purse that grows; the fifth and the tenth
##   bring a named champion out of the cages. Everyone in the pit when it is won is paid. Shut on the Seventh
##   (Sule's one rule). Crispin takes bets: back yourself on your next rung, or bet on the day's bout on his card.
## - Dagny's bounty board, by the pit: each week a great one she wants dead, a pelt order, and she buys trophies
##   at their full worth.
## - A house in the city: once the Crossing calls you its friend (standing 8), Marro sells the fellowship the
##   house on the yard between the rings, with a chest, a bed, a trophy hall and an armoury in it.
## - Cloth-day, the great market: far goods on the Exchange (from the lands one has walked), Percival's grille
##   turns out new stock, and the pit's purse is half again.
## - The Sluice (WSluice), the water-race down to the river pool.
##
## The fellowship's part is kept in the world's flags (every key begins "cl_"), told to all with _w_city; a
## pilgrim's own bets are theirs, kept with their character.

const LOT := 5                 ## the Exchange buys in lots of this many
const WANTED_MULT := 1.5
const GLUT_MULT := 0.6
const LOT_DROP := 0.05         ## each lot sold of a wanted good this week takes this off its price
const N_WANTED := 3
const N_GLUT := 2
## What the Guild deals in on its slate: the goods of the road, not of the shores
const GOODS := ["salt_crystal", "hide", "oil", "tar", "red_iron", "bar_iron", "charcoal", "obsidian", "heartwood",
	"meat", "smoked_meat", "cloth", "white_pelt", "dune_pelt", "pale_pelt", "wolf_pelt", "crab_shell", "herb", "bone", "red_ore"]
## The far goods that come in on Cloth-day, by the land one must have walked to see them on the slate
const FAR_GOODS := {"ice_iron": "frost", "sunglass": "sun", "steppe_horn": "steppe", "lens_glass": "quiet", "dome_steel": "domes"}
const FAR_LOT := 2
const FAR_MULT := 3.0          ## a far good costs three times its worth: the road it came by is paid for
const CLOTH_DAY := 6

const PIT_RUNGS := 10
const PIT_PURSE := 15          ## coin for the first rung...
const PIT_PURSE_STEP := 6      ## ...and this much more each rung
const PIT_CLOTH := 1.5         ## Cloth-day's purse
const RUNG_NAMES := ["the cage-sweepings", "the Wall's leavings", "a cart's worth", "the night's catch", "the Cage-Breaker",
	"the hungry dozen", "the deep cages", "the Seventh's bait", "Sule's pick", "Sule's Best"]
const CHAMP_RUNGS := {4: "The Cage-Breaker", 9: "Sule's Best"}   ## (by the rung's index) a named champion comes up last
const BACK_STAKES := [10, 25]
const CARD_STAKE := 5
const CARD_AT := 17.0          ## the card's bout is fought at this hour
## Who fights on Crispin's card (the day book's pit folk): Red Anneka most days, against a challenger
const CARD_CHALLENGERS := ["Barty the porter", "Morris, Orla's guard", "a Wall soldier on a dare", "a Steppe drover passing through",
	"Magnus from the Row", "a gunwright's apprentice", "a cast-out let in last week"]

const GREAT_LANDS := ["ash", "dunes", "salt", "forest", "basalt", "marsh"]
const BOUNTY_GREAT_COIN := 40
const BOUNTY_GREAT_REP := 3
const PELTS := ["white_pelt", "dune_pelt", "pale_pelt", "wolf_pelt", "hide"]
const PELT_COIN := 6
const PELT_N := [3, 5]

const HOUSE_STANDING := 8
const HOUSE_PRICE := 300
## The standing steps the Crossing gives, from the gate in (WTownRoads keeps the titles; this gives them a name)
const STEPS := [[0, "Let in"], [5, "Known"], [8, "A city face"], [12, "Kin of the Crossing"]]

const PERCIVAL_STOCK := [["fittings_rare", 1, 2.0], ["fittings_storied", 1, 1.6], ["lighter_black", 1, 1.5], ["cig_case", 1, 2.0],
	["white_pelt", 3, 2.0], ["tusk", 4, 2.0]]

var w
var bets := {}            ## this pilgrim's bets: "back" -> {stake, rung}; "card" -> {day, pick, stake}
var house_node: Node3D = null
var house_at := Vector3.INF
var house_yaw := 0.0
var _placing := false     ## (host) the house's pieces are being set down


func _init(world) -> void:
	w = world


func k() -> String:
	return "hesk"


func week() -> int:
	return int((w.day - 1) / 7)


func cloth_day() -> bool:
	return WCalendar.weekday(w) == CLOTH_DAY


func standing() -> int:
	return int(w.rep.get(k(), 0))


## The step the Crossing has the fellowship at: "Cast out" until the little towns speak for them.
func step_name() -> String:
	if w.town_build and not w.town_build.city_earned():
		return "Cast out"
	var out := "Let in"
	for s in STEPS:
		if standing() >= int(s[0]):
			out = str(s[1])
	return out


# ------------------------------------------------------------------ the Exchange

## This week's slate: {"wanted": [ids], "glut": [ids]}, the same on every machine.
func board() -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("exchange:%s:%d" % [w.world_seed, week()])
	var pool: Array = GOODS.filter(func(g): return Items.DB.has(g))
	for i in pool.size():
		var j := r.randi_range(i, pool.size() - 1)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	return {"wanted": pool.slice(0, N_WANTED), "glut": pool.slice(N_WANTED, N_WANTED + N_GLUT)}


func sold_key(id: String) -> String:
	return "cl_exch:%d:%s" % [week(), id]


func lots_sold(id: String) -> int:
	return int(w.flags.get(sold_key(id), 0))


## What the Guild pays for one this week (0 if it does not deal in it this week).
func exch_price(id: String, extra_lots := 0) -> int:
	var b := board()
	var base: int = w.ui.sell_price(id)
	var mult := 0.0
	if id in b.wanted:
		mult = maxf(1.0, WANTED_MULT - LOT_DROP * (lots_sold(id) + extra_lots))
	elif id in b.glut:
		mult = GLUT_MULT
	if mult <= 0.0:
		return 0
	# Never past what one could buy it for anywhere, so the slate is never a well of salt
	return mini(maxi(1, int(round(base * mult))), w.ui._made_cap(id))


func board_text() -> String:
	var b := board()
	var want: Array = []
	for id in b.wanted:
		want.append("%s, %d salt" % [Items.iname(id), exch_price(id)])
	var glut: Array = []
	for id in b.glut:
		glut.append("%s, %d" % [Items.iname(id), exch_price(id)])
	var t := "The Guild Exchange, chalked this week: WANTED %s. Too much of: %s. Bought by the lot of %d, at the Factor's desk." % ["; ".join(want), "; ".join(glut), LOT]
	if cloth_day():
		var far := far_today()
		if not far.is_empty():
			var parts: Array = []
			for id in far:
				parts.append("%s, %d salt for %d" % [Items.iname(id), far_price(id), FAR_LOT])
			t += " Cloth-day, far goods in: " + "; ".join(parts) + "."
	return t


## Sell every lot of one good the pilgrim carries. Returns what Marro says.
func sell(id: String) -> String:
	var have: int = w.inv.count(id)
	var lots := have / LOT
	if lots <= 0:
		return "\"Lots of %d, friend. You have %d.\"" % [LOT, have]
	var paid := 0
	for i in lots:
		paid += exch_price(id, i) * LOT
	w.inv.take(id, lots * LOT)
	w.give([["salt", paid]])
	w.shared("_w_city", ["exch_sold", [week(), id, lots]])
	w.shared("_w_town_rep", [Net.my_name(), k(), 1 if lots >= 2 else 0])
	return "\"%d %s. %d salt, and the Guild thanks you.\" He writes it in the ledger before the salt is counted." % [lots * LOT, Items.iname(id).to_lower(), paid]


## The far goods on the slate this Cloth-day: those of the lands this pilgrim has walked.
func far_today() -> Array:
	var out: Array = []
	for id in FAR_GOODS:
		if Items.DB.has(id) and w.seen_biomes.has(FAR_GOODS[id]):
			out.append(id)
	return out


func far_price(id: String) -> int:
	return int(ceil(Items.info(id).value * FAR_MULT)) * FAR_LOT


func far_key(id: String) -> String:
	return "cl_far:%d:%s:%s" % [int(w.day), id, Net.my_name()]


func buy_far(id: String) -> String:
	if not cloth_day():
		return "\"The far carts come in on Cloth-day. Not before.\""
	if w.flags.has(far_key(id)):
		return "\"One lot to a buyer, and you have had yours. The carts carry only so much.\""
	var cost := far_price(id)
	if w.inv.count("salt") < cost:
		return "\"%d salt for the lot. The road it came by was not cheap.\"" % cost
	w.inv.take("salt", cost)
	w.give([[id, FAR_LOT]])
	w.shared("_w_flag", [far_key(id)])
	return "\"%d %s, off the far carts. Mind the crate.\"" % [FAR_LOT, Items.iname(id).to_lower()]


# ------------------------------------------------------------------ the pit ladder

func rung() -> int:
	return clampi(int(w.flags.get("cl_pit_rung", 0)), 0, PIT_RUNGS)


## The rung the next fight is for (0-based), capped at the top one (fought again for its purse).
func next_rung() -> int:
	return mini(rung(), PIT_RUNGS - 1)


func purse(rg: int) -> int:
	var p := PIT_PURSE + PIT_PURSE_STEP * rg
	if cloth_day():
		p = int(p * PIT_CLOTH)
	return p


func pit_line() -> String:
	var rg := next_rung()
	var champ := " %s comes up last." % CHAMP_RUNGS[rg] if CHAMP_RUNGS.has(rg) else ""
	var top := " (You hold the top of the ladder: Sule's Best is put back in for anyone who wants her purse.)" if rung() >= PIT_RUNGS else ""
	return "Rung %d of %d, %s: three rounds, %d coin in the purse.%s%s" % [rg + 1, PIT_RUNGS, RUNG_NAMES[rg], purse(rg), champ, top]


## How many come into the pit in a round of a rung.
static func pit_foes(round_n: int, rg: int) -> int:
	return 2 + round_n * 2 + rg / 2


## (Host) the pit is won: the rung climbed (told to all by _w_city).
func pit_won(rg: int) -> void:
	w.shared("_w_city", ["pit_rung", [maxi(rung(), rg + 1)]])


## On every machine, when the pit is over: paid if one was in it, and Crispin's "back" bet settled.
func pit_over(won: bool, rg: int, in_pit: Array) -> void:
	if Net.dedicated:
		return
	var me_in: bool = Net.me() in in_pit
	if me_in and won:
		var coin := purse(rg)
		var give: Array = [["coin", coin], ["fittings_fine", 1]]
		if CHAMP_RUNGS.has(rg):
			give.append(["fittings_rare" if rg < PIT_RUNGS - 1 else "fittings_storied", 1])
		if rg == PIT_RUNGS - 1 and w.inv.count("pit_belt") <= 0 and not w.flags.has("cl_belt:" + Net.my_name()):
			give.append(["pit_belt", 1])
			w.shared("_w_flag", ["cl_belt:" + Net.my_name()])
		w.give(give)
		w.hud.notify("You walk out of the pit on your own feet. Rung %d is yours: Sule pays %d coin%s." % [rg + 1, coin,
			", and Godwin calls your name over the second ring street" if CHAMP_RUNGS.has(rg) else ""])
		w.shared("_w_town_rep", [Net.my_name(), k(), 2 if CHAMP_RUNGS.has(rg) else 1])
	elif me_in:
		w.hud.notify("You left the pit. The crowd boos, and Sule keeps the purse.")
	if bets.has("back"):
		var b: Dictionary = bets.back
		bets.erase("back")
		if me_in and won:
			var pay := int(round(float(b.stake) * back_odds(int(b.rung))))
			w.give([["coin", pay]])
			w.hud.notify("Crispin pays out on you: %d coin." % pay)
		elif me_in:
			w.hud.notify("Crispin keeps your %d coin. \"The book is the book.\"" % int(b.stake))
		else:
			bets["back"] = b   # (someone else's fight: the bet waits for your own)


static func back_odds(rg: int) -> float:
	return 1.6 + 0.15 * rg


# ------------------------------------------------------------------ Crispin's book

## Today's card: [challenger, Anneka's odds, the challenger's odds, who wins: 0 Anneka, 1 the challenger].
func card() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("card:%s:%d" % [w.world_seed, int(w.day)])
	var ch: String = CARD_CHALLENGERS[r.randi() % CARD_CHALLENGERS.size()]
	var p_anneka := r.randf_range(0.55, 0.8)
	var win := 0 if r.randf() < p_anneka else 1
	return [ch, snappedf(0.92 / p_anneka, 0.1), snappedf(0.92 / (1.0 - p_anneka), 0.1), win]


func card_text() -> String:
	var cd := card()
	return "Today's bout, at five: Red Anneka (%.1f to one) against %s (%.1f to one)." % [cd[1], cd[0], cd[2]]


func bet_card(pick: int) -> String:
	if bets.has("card") and int(bets.card.day) == int(w.day):
		return "\"You have a coin on it already. One bet a bout.\""
	if float(w.clock) >= CARD_AT:
		return "\"It's fought. Come back tomorrow for the next card.\""
	if w.inv.count("coin") < CARD_STAKE:
		return "\"%d coin, or nothing.\"" % CARD_STAKE
	w.inv.take("coin", CARD_STAKE)
	bets["card"] = {"day": int(w.day), "pick": pick, "stake": CARD_STAKE}
	var cd := card()
	return "He chalks it: %d coin on %s. \"Five o'clock. Don't be late to collect; I'm never late to keep it.\"" % [CARD_STAKE, "Red Anneka" if pick == 0 else str(cd[0])]


func collect_card() -> String:
	var b: Dictionary = bets.get("card", {})
	if b.is_empty():
		return "\"You've nothing on my book.\""
	if int(b.day) == int(w.day) and float(w.clock) < CARD_AT:
		return "\"Not fought yet. Five o'clock.\""
	bets.erase("card")
	var r := RandomNumberGenerator.new()
	r.seed = hash("card:%s:%d" % [w.world_seed, int(b.day)])
	var ch: String = CARD_CHALLENGERS[r.randi() % CARD_CHALLENGERS.size()]
	var p_anneka := r.randf_range(0.55, 0.8)
	var win := 0 if r.randf() < p_anneka else 1
	var odds := snappedf(0.92 / p_anneka, 0.1) if win == 0 else snappedf(0.92 / (1.0 - p_anneka), 0.1)
	var who := "Red Anneka" if win == 0 else ch
	if int(b.pick) != win:
		return "\"%s took it. Your coin is mine. Better luck, friend.\"" % who
	var pay := int(round(float(b.stake) * odds))
	w.give([["coin", pay]])
	return "\"%s took it, and so do you: %d coin.\" He pays it from a purse that never looks lighter." % [who, pay]


func back_me(stake: int) -> String:
	if bets.has("back"):
		return "\"You're on my book already. Fight first.\""
	if w.inv.count("coin") < stake:
		return "\"%d coin, friend. I don't take promises; Sule's pit is full of them.\"" % stake
	w.inv.take("coin", stake)
	bets["back"] = {"stake": stake, "rung": next_rung()}
	return "\"%d on you at %.2f to one, for rung %d. Win, and I pay. Walk out, and I don't.\"" % [stake, back_odds(next_rung()), next_rung() + 1]


# ------------------------------------------------------------------ Dagny's board

func great_wanted() -> String:
	var lands: Array = GREAT_LANDS.filter(func(l): return w.lairs.any(func(x): return str(x.id) == l))
	if lands.is_empty():
		return ""
	var r := RandomNumberGenerator.new()
	r.seed = hash("dagny:%s:%d" % [w.world_seed, week()])
	return lands[r.randi() % lands.size()]


func great_name(land: String) -> String:
	for l in w.lairs:
		if str(l.id) == land:
			return str(LesserSpeeb.BOSSES[l.boss].name)
	return land


func week_start() -> int:
	return week() * 7 + 1


func pelt_order() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("dagny_pelt:%s:%d" % [w.world_seed, week()])
	var ids: Array = PELTS.filter(func(p): return Items.DB.has(p))
	return [ids[r.randi() % ids.size()], r.randi_range(PELT_N[0], PELT_N[1])]


func board_dagny() -> String:
	var lines: Array = []
	var g := great_wanted()
	if g != "":
		var done: bool = w.flags.has("cl_bty:%d:great" % week())
		lines.append("%s: %s. %d coin to whoever brings her word it is down this week." % ["PAID" if done else "WANTED DEAD", great_name(g), BOUNTY_GREAT_COIN])
	var po := pelt_order()
	lines.append("%s %d %s, %d coin each." % ["FILLED:" if w.flags.has("cl_bty:%d:pelt" % week()) else "WANTED:", int(po[1]), Items.iname(po[0]).to_lower(), PELT_COIN])
	lines.append("Trophies bought at their full worth, in salt. Ask within.")
	return "Dagny's bounty board, in a butcher's square hand: " + " ".join(lines)


func claim_great() -> String:
	var g := great_wanted()
	if g == "":
		return "\"Nothing on the board worth your neck this week.\""
	var key := "cl_bty:%d:great" % week()
	if w.flags.has(key):
		return "\"Paid already. Somebody got there first, and I don't pay twice.\""
	if int(w.flags.get("lair_" + g, -1)) < week_start():
		return "\"%s is still breathing. I hear about these things. Come back when it isn't.\"" % great_name(g)
	w.shared("_w_flag", [key])
	w.give([["coin", BOUNTY_GREAT_COIN], ["fittings_rare", 1]])
	w.shared("_w_town_rep", [Net.my_name(), k(), BOUNTY_GREAT_REP])
	return "\"%s, down. Good.\" She counts out %d coin and a rare fitting, and writes your name on the trophy wall in chalk." % [great_name(g), BOUNTY_GREAT_COIN]


func fill_pelts() -> String:
	var key := "cl_bty:%d:pelt" % week()
	var po := pelt_order()
	if w.flags.has(key):
		return "\"Filled. Next week's will be up on Ash-day.\""
	if w.inv.count(po[0]) < int(po[1]):
		return "\"%d %s. You have %d. I can count.\"" % [int(po[1]), Items.iname(po[0]).to_lower(), w.inv.count(po[0])]
	w.inv.take(po[0], int(po[1]))
	w.give([["coin", PELT_COIN * int(po[1])]])
	w.shared("_w_flag", [key])
	w.shared("_w_town_rep", [Net.my_name(), k(), 1])
	return "She turns each one over, sniffs one, and pays: %d coin." % (PELT_COIN * int(po[1]))


func trophies_held() -> Array:
	var out: Array = []
	for id in Items.DB:
		if str(id).begins_with("t_") and Items.info(id).kind == "trophy" and w.inv.count(id) > 0:
			out.append(id)
	return out


func sell_trophy(id: String) -> String:
	if w.inv.count(id) <= 0:
		return "\"You haven't got it.\""
	var pay := int(Items.info(id).value)
	w.inv.take(id, 1)
	w.give([["salt", pay]])
	return "\"%s.\" She holds it up to the light, then hangs it on her wall. %d salt." % [Items.iname(id), pay]


# ------------------------------------------------------------------ the house

func house_owned() -> bool:
	return w.flags.has("cl_house")


func house_talk() -> String:
	if house_owned():
		return "\"The house on the yard between the rings is yours. The key is the one you have. Don't lose it; Vincent will charge you.\""
	if standing() < HOUSE_STANDING:
		return "\"A house in the Crossing? For someone the city hardly knows? Do more for us, and ask me again.\" (Standing %d of %d.)" % [standing(), HOUSE_STANDING]
	if w.inv.count("salt") < HOUSE_PRICE:
		return "\"There is one, on its own yard between the rings, in the west of the lower town between the inn and the pit. %d salt, and it is the fellowship's for good: a chest, a bed, an armoury and a hall to hang your trophies in.\"" % HOUSE_PRICE
	w.inv.take("salt", HOUSE_PRICE)
	w.shared("_rq_city", ["house_buy", [Net.me(), Net.my_name()]])
	return "\"Sold, to the fellowship.\" He writes it twice, once for the Guild and once for you, and hands you an iron key. \"The house on the yard between the rings. A price is a promise.\""


## The house on its yard (WCity.SQUARES["house"]): built empty, in the city's own kit; its pieces are the
## fellowship's once it is bought, set down by the host and kept in the world like any other piece.
func build_city(city) -> void:
	var off: Vector2 = WCity.SQUARES["house"][0]
	var yaw: float = atan2(-off.x, -off.y)
	var b := {"kind": "house", "off": off, "yaw": yaw, "w": 3, "d": 2, "fr": 5.4, "city": true, "empty": true}
	var was := int(WTownKit.count.get(city.k, 0))
	w.town_build._town_house(city.k, city.c, b)
	WTownKit.count[city.k] = was   # (the fellowship's, no home of the city's)
	house_node = b.get("node")
	if house_node:
		house_at = house_node.global_position if house_node.is_inside_tree() else house_node.position
		house_yaw = yaw
		var lab: Label3D = w.label3d("The Pilgrims' House", house_at + Vector3(0, 6.6, 0), 0.45, Color(0.9, 0.84, 0.7), 0.0, true)
		lab.visibility_range_end = 40.0
	_build_places(city)


## Where each of the house's pieces stands, in the world: [kind, pos, yaw].
func house_pieces() -> Array:
	if house_node == null:
		return []
	var s: float = house_node.get_meta("hesk_stair", 1.0)
	var W := 3.0 * WBuilder.GRID
	var D := 2.0 * WBuilder.GRID
	var up := WTownKit.HK_FLOOR
	var X: Transform3D = house_node.global_transform if house_node.is_inside_tree() else house_node.transform
	var y := house_yaw
	return [
		["armoury", X * Vector3(-s * (W * 0.5 - 1.4), 0.0, D * 0.5 - 1.4), y + PI],
		["chest", X * Vector3(s * (W * 0.5 - 0.7), 0.0, D * 0.5 - 1.0), y - PI * 0.5 * s],
		["bed", X * Vector3(-s * (W * 0.5 - 1.1), up, D * 0.5 - 1.3), y + PI],
		["trophy_hall", X * Vector3(s * (W * 0.5 - 1.6), up, D * 0.5 - 1.6), y + PI],
	]


## (Host) the house bought: its pieces set down for the fellowship, once.
func rq_house(by: int, by_name: String) -> void:
	if not Net.authority() or house_owned():
		return
	w.shared("_w_flag", ["cl_house"])
	for pc in house_pieces():
		var kind: String = pc[0]
		var pid: int = w.piece_next
		w.piece_next += 1
		w.shared("_w_piece", [pid, kind, pc[1], float(pc[2]), float(Items.PIECES[kind].hp), "hesk" if WBuildStyles.takes(kind) else "camp"])
		if w.builder.acts(kind) == "chest":
			w.shared("_w_cont", ["p%d" % pid, Inventory.new(int(Items.PIECES[kind].get("slots", 16))).to_data()])
	w.shared("_w_city", ["house_bought", [by_name]])


## The bed in the house rests as an inn's does.
func house_bed() -> Vector3:
	for pc in house_pieces():
		if pc[0] == "bed":
			return pc[1]
	return Vector3.INF


# ------------------------------------------------------------------ the new places' furniture

## Dagny's board and trophy rack by the pit, Crispin's chalk board, Percival's grille in the market, the Exchange
## slate in the citadel: the things one reads.
func _build_places(city) -> void:
	var blk := WCityBlock.new()
	var timber := WCity.TIMBER
	var paper := Color(0.9, 0.86, 0.74)
	# Dagny's board, and her rack of skulls and horns beside it
	var dg: Vector2 = WPlaces.PEOPLE["dagny"].off + Vector2(0.8, 0.6) * 1.6
	_board(city, blk, dg, atan2(-0.8, -0.6), paper, "Read Dagny's bounty board", func(): w.hud.notify(board_dagny()))
	var rack: Vector2 = dg + Vector2(-0.6, 0.8) * 2.0
	var R := Transform3D(Basis(Vector3.UP, atan2(-0.8, -0.6)), Vector3(city.c.x + rack.x, city._ground(rack), city.c.z + rack.y))
	blk.box(R * Transform3D(Basis(), Vector3(0, 1.6, 0)), Vector3(2.2, 0.12, 0.2), timber, true)
	for sx in [-1.0, 1.0]:
		blk.box(R * Transform3D(Basis(), Vector3(sx * 1.0, 0.8, 0)), Vector3(0.14, 1.6, 0.14), timber, true)
	for i in 4:
		blk.box(R * Transform3D(Basis(), Vector3(-0.75 + i * 0.5, 1.35, 0.1)), Vector3(0.28, 0.32, 0.26), Color(0.86, 0.82, 0.7))
		blk.box(R * Transform3D(Basis(Vector3.FORWARD, 0.5 * (1 if i % 2 == 0 else -1)), Vector3(-0.75 + i * 0.5, 1.6, 0.1)), Vector3(0.06, 0.4, 0.06), Color(0.8, 0.74, 0.6))
	# Crispin's chalk board of odds
	var cr: Vector2 = WPlaces.PEOPLE["crispin"].off + Vector2(-0.6, -0.8) * 1.4
	_board(city, blk, cr, atan2(0.6, 0.8), Color(0.15, 0.17, 0.16), "Read Crispin's chalk board", func(): w.hud.notify("Crispin's board: %s Ladder: %s" % [card_text(), pit_line()]))
	# Percival's grille: an iron-barred counter
	var pv: Vector2 = WPlaces.PEOPLE["percival"].off + Vector2(-1.4, 0.0)
	var P := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(city.c.x + pv.x, city._ground(pv), city.c.z + pv.y))
	blk.box(P * Transform3D(Basis(), Vector3(0, 0.5, 0)), Vector3(2.4, 1.0, 0.7), timber.lightened(0.15), true)
	for i in 7:
		blk.box(P * Transform3D(Basis(), Vector3(-1.1 + i * 0.37, 1.55, 0.3)), Vector3(0.04, 1.1, 0.04), Color(0.2, 0.2, 0.21))
	blk.box(P * Transform3D(Basis(), Vector3(0, 2.12, 0.3)), Vector3(2.4, 0.08, 0.08), Color(0.2, 0.2, 0.21))
	# The Exchange's slate beside Marro
	var ex: Vector2 = WPlaces.PEOPLE["hesk_marro"].off + Vector2(3.2, -1.2)
	_board(city, blk, ex, 0.0, Color(0.15, 0.17, 0.16), "Read the Guild Exchange's slate", func(): w.hud.notify(board_text()))
	blk.commit(city, city._m, city._gm, 0.0)


func _board(city, blk: WCityBlock, at: Vector2, yaw: float, face: Color, prompt: String, cb: Callable) -> void:
	var g: float = city._ground(at)
	var X := Transform3D(Basis(Vector3.UP, yaw), Vector3(city.c.x + at.x, g, city.c.z + at.y))
	for sx in [-0.85, 0.85]:
		blk.box(X * Transform3D(Basis(), Vector3(sx, 1.1, 0)), Vector3(0.14, 2.2, 0.14), WCity.TIMBER, true)
	blk.box(X * Transform3D(Basis(), Vector3(0, 1.55, 0)), Vector3(1.8, 1.0, 0.08), face)
	blk.box(X * Transform3D(Basis(), Vector3(0, 2.15, 0.05)), Vector3(2.1, 0.1, 0.4), WCity.ROOF[0])
	if face.v > 0.5:
		for i in 5:
			blk.box(X * Transform3D(Basis(), Vector3(-0.6 + (i % 3) * 0.6, 1.32 + (i / 3) * 0.45, 0.05)), Vector3(0.36, 0.32, 0.02), face.darkened(0.1))
	else:
		for i in 4:
			blk.box(X * Transform3D(Basis(), Vector3(0, 1.25 + i * 0.18, 0.05)), Vector3(1.3 - (i % 2) * 0.4, 0.03, 0.01), Color(0.9, 0.9, 0.86))
	var front := X * Vector3(0, 1.2, 0.8)
	w.interact_area(front, 1.4, prompt, cb, 0.0, false)


# ------------------------------------------------------------------ Percival's grille

## What Percival has behind the grille this week (it turns over on Cloth-day): [[item, n, price], ...]
func percival_stock() -> Array:
	var wk := week() if WCalendar.weekday(w) >= CLOTH_DAY else week() - 1
	var r := RandomNumberGenerator.new()
	r.seed = hash("percival:%s:%d" % [w.world_seed, wk])
	var pool: Array = PERCIVAL_STOCK.filter(func(s): return Items.DB.has(s[0]))
	var out: Array = []
	for i in 2:
		if pool.is_empty():
			break
		var s: Array = pool[r.randi() % pool.size()]
		pool.erase(s)
		out.append([s[0], int(s[1]), int(ceil(Items.info(s[0]).value * float(s[2]) * int(s[1])))])
	return out


func percival_key(id: String) -> String:
	var wk := week() if WCalendar.weekday(w) >= CLOTH_DAY else week() - 1
	return "cl_pawn:%d:%s" % [wk, id]


func buy_percival(s: Array) -> String:
	if w.flags.has(percival_key(s[0])):
		return "\"Gone. Somebody of yours had it. Wait for Cloth-day.\""
	if w.inv.count("salt") < int(s[2]):
		return "\"%d salt. It was pledged for more, and never came back for.\"" % int(s[2])
	w.inv.take("salt", int(s[2]))
	w.give([[s[0], int(s[1])]])
	w.shared("_w_flag", [percival_key(s[0])])
	return "He passes it under the grille. \"Whoever pledged it isn't coming. That's how it is with most of them.\""


# ------------------------------------------------------------------ talk

## What may be asked of the city's people for the city's attractions (WTowns.talk_options adds these).
func talk_options(pid: String) -> Array:
	var out: Array = []
	match pid:
		"hesk_marro":
			out.append(["What is the Guild buying this week?", func(): return board_text(), "work"])
			for id in board().wanted + board().glut:
				if w.inv.count(id) >= LOT:
					out.append(["Sell the Guild my %s. (%d lots, %d salt each)" % [Items.iname(id).to_lower(), w.inv.count(id) / LOT, exch_price(id)], func(): return sell(id), "work"])
			if cloth_day():
				for id in far_today():
					if not w.flags.has(far_key(id)):
						out.append(["Buy %d %s off the far carts. (%d salt)" % [FAR_LOT, Items.iname(id).to_lower(), far_price(id)], func(): return buy_far(id), "work"])
			out.append(["Is there a house to be had in the city?" if not house_owned() else "About our house.", func(): return house_talk(), "work"])
			out.append(["Where do I stand with the Crossing?", func(): return stand_talk()])
		"crispin":
			out.append(["What's on the card today?", func(): return card_text()])
			if not bets.has("card") or int(bets.card.day) != int(w.day):
				if float(w.clock) < CARD_AT:
					var cd := card()
					out.append(["%d coin on Red Anneka." % CARD_STAKE, func(): return bet_card(0), "work"])
					out.append(["%d coin on %s." % [CARD_STAKE, cd[0]], func(): return bet_card(1), "work"])
			if bets.has("card") and (int(bets.card.day) != int(w.day) or float(w.clock) >= CARD_AT):
				out.append(["Pay me what I won on the card.", func(): return collect_card(), "work"])
			if not bets.has("back"):
				for st in BACK_STAKES:
					out.append(["Back me on my next rung. (%d coin, %.2f to one)" % [st, back_odds(next_rung())], func(): return back_me(st), "work"])
		"dagny":
			out.append(["What's on the board?", func(): return board_dagny()])
			var g := great_wanted()
			if g != "" and not w.flags.has("cl_bty:%d:great" % week()):
				out.append(["%s is down. Pay me." % great_name(g), func(): return claim_great(), "work"])
			var po := pelt_order()
			if not w.flags.has("cl_bty:%d:pelt" % week()) and w.inv.count(po[0]) >= int(po[1]):
				out.append(["Here are your %s." % Items.iname(po[0]).to_lower(), func(): return fill_pelts(), "work"])
			for id in trophies_held():
				out.append(["Sell her the %s. (%d salt)" % [Items.iname(id), int(Items.info(id).value)], func(): return sell_trophy(id), "work"])
		"percival":
			var stock := percival_stock()
			out.append(["What's behind the grille?", func(): return grille_text(stock)])
			for s in stock:
				if not w.flags.has(percival_key(s[0])):
					out.append(["Buy the %s%s. (%d salt)" % [Items.iname(s[0]).to_lower(), "" if int(s[1]) == 1 else " (%d)" % int(s[1]), int(s[2])], func(): return buy_percival(s), "work"])
		"sule":
			out.append(["Where am I on the ladder?", func(): return "\"%s\"" % pit_line()])
		"corrigan":
			out.append(["Is there a toll for me?", func(): return toll_talk()])
	return out


func grille_text(stock: Array) -> String:
	var parts: Array = []
	for s in stock:
		parts.append("%s%s, %d salt%s" % [Items.iname(s[0]), "" if int(s[1]) == 1 else " (%d)" % int(s[1]), int(s[2]), " (sold)" if w.flags.has(percival_key(s[0])) else ""])
	return "\"Pledged, and never come back for: %s. New on Cloth-day, when the carts bring new debts.\"" % "; ".join(parts)


func stand_talk() -> String:
	var st := step_name()
	var nxt := ""
	for s in STEPS:
		if standing() < int(s[0]):
			nxt = " %d more, and the Crossing will call you %s." % [int(s[0]) - standing(), str(s[1]).to_lower()]
			break
	return "\"In the Guild's ledger? %s. Standing %d.\"%s" % [st, standing(), nxt]


func toll_talk() -> String:
	if WCalendar.holy_today(w, "hesk"):
		return "\"The Hesk. No toll today, for anyone.\" He sits on the parapet with nothing to do and hates it."
	if standing() >= 5:
		return "\"Not from you. Your name is in my book with a line under it.\" He writes it in again anyway."
	return "\"Carts pay. Feet don't, not on this road. But I write every name.\" He writes yours."


# ------------------------------------------------------------------ told to all

func on_shared(op: String, args: Array) -> void:
	match op:
		"exch_sold":
			var key := "cl_exch:%d:%s" % [int(args[0]), str(args[1])]
			w.flags[key] = int(w.flags.get(key, 0)) + int(args[2])
		"pit_rung":
			w.flags["cl_pit_rung"] = maxi(rung(), int(args[0]))
		"house_bought":
			if not Net.dedicated and w.player:
				w.hud.notify("%s has bought the fellowship a house in Saint Hesk's Crossing, on the yard between the rings." % str(args[0]))
		"sluice_paid", "sluice_run":
			if w.city and w.city.sluice:
				w.city.sluice.on_shared(op, args)
	if w.has_method("autosave_soon"):
		w.autosave_soon(5.0)


## (Host) asked of the host by a pilgrim.
func on_rq(op: String, args: Array) -> void:
	match op:
		"house_buy":
			rq_house(int(args[0]), str(args[1]))


func to_char() -> Dictionary:
	return {"bets": bets}


func from_char(d) -> void:
	bets = {}
	if d is Dictionary and d.get("bets") is Dictionary:
		bets = (d.bets as Dictionary).duplicate(true)
