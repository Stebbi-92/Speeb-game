class_name WCalendar
## The week as the waste keeps it (bible: The calendar, sections 2 and 6), and what it does to a town's day.
## Computed from the night count, never stored, so every co-op machine agrees without being told: the Seventh is
## the day whose night brings the great raid (Wasteland.great_night), and the six named days come before it.

const NAMES := ["Ash-day", "Salt-day", "Oil-day", "Iron-day", "Bone-day", "Cloth-day", "the Seventh"]

## The towns' market days (section 2, and the day books' "Market and holy days"), by the day's number (1 to 7).
## Saint Hesk's Crossing keeps a market every day but the Seventh, in its own crowd (WCityCrowd).
const MARKETS := {"cinderwick": 2, "saltreach": 2, "lanternwell": 3, "kiln": 4, "emberhollow": 4}

## The market's hours: the midday block, when folk spend it at the stalls.
const MARKET_FROM := 11.0
const MARKET_TO := 14.0
## On the Seventh the stalls shut at noon, and folk are in by late afternoon (section 6).
const SEVENTH_SHUT := 12.0
const SEVENTH_IN := 16.0
## A funeral: the day after a death in town, from dusk, for this long, the town at the graves.
const FUNERAL_HOURS := 1.5

## The play year: four seasons of five days (WWeather.SEASON_DAYS), twenty days in all (section 1).
const YEAR_DAYS := 20
## The nine feasts by the day of the play year (section 3); the twentieth is the Blink, Chillspeeb's.
const FEASTS := {2: "Restraint", 4: "Humility", 7: "Bounty", 9: "The Swift Cast", 12: "The Rift", 14: "Discernment",
	17: "Wakefulness", 19: "The Oath", 20: "The Blink"}
## A feast's evening at the fire, from dusk, for this long (section 6: "At the chapel or fire").
const FEAST_HOURS := 1.5
## The Blink (section 3, "The Blink in play"): at dusk every town fire and lamp goes out for a breath, then the
## hearth is lit again from the one coal kept, and the town's lamps from it, nearest the hearth first.
const BLINK_DARK := 0.1    ## hours dark (ten seconds of play)
const BLINK_WAVE := 0.3    ## hours for the light to go from the hearth out to the wall
const BLINK_GATHER := 0.4  ## hours before dusk the town is at the hearth
## Gallowmere does not keep it (section 3: "In Gallowmere, nobody celebrates at all").
const NO_BLINK := ["gallowmere"]

## The Oath (the nineteenth day): weddings are held (section 3; section 6, "A wedding": all out, the stalls shut
## after noon, dancing at the fire). The evening at the fire lasts this long.
const OATH_DAY := 19
const WEDDING_HOURS := 3.0
const WEDDING_SHUT := 12.0
## Each town's own holy days (section 5) that change its day:
## Gallowmere's Night of the Swallowing (day 13, Ashfall): every lamp put out, dusk to dawn. Nobody says why.
const SWALLOWING_DAY := 13
## Mourner's Rest on every Bone-day: folk visit their dead; the Rest's own at the graves at midday.
const BONE_DAY := 5

## Those whose day the market and the funeral leave be: the keepers at their posts, the watch, the night's work.
const KEEP_POST := ["innkeeper", "stallkeeper", "smith", "watch", "nightwatch", "nightcraft", "lamp"]


## The day of the week, 1 (Ash-day) to 7 (the Seventh). Tonight's night is nights + 1 (Wasteland.nights_to_great).
static func weekday(w) -> int:
	return posmod(int(w.nights), 7) + 1


static func day_name(w) -> String:
	return NAMES[weekday(w) - 1]


## The HUD's clock line names the day: "Salt-day, High Ember" (section 9, "Plain words on screen").
static func clock_name(w) -> String:
	var n := day_name(w)
	return n.substr(0, 1).to_upper() + n.substr(1)


static func seventh(w) -> bool:
	return weekday(w) == 7


static func market_day(w, k: String) -> bool:
	return MARKETS.get(k, 0) == weekday(w)


## The day of the play year, 1 to 20.
static func year_day(w) -> int:
	return posmod(int(w.day) - 1, YEAR_DAYS) + 1


## Today's feast ("" if none): the nine visions' days, the Blink the last of them.
static func feast(w) -> String:
	return str(FEASTS.get(year_day(w), ""))


static func wedding(w) -> bool:
	return year_day(w) == OATH_DAY


## Gallowmere's dark night: from dusk on the thirteenth until the next dawn.
static func swallowing(w, k: String) -> bool:
	if k != "gallowmere" or w.get("weather") == null:
		return false
	var h := float(w.clock)
	if year_day(w) == SWALLOWING_DAY and h >= float(w.weather.dusk()):
		return true
	return year_day(w) == SWALLOWING_DAY + 1 and h < float(w.weather.dawn())


## Whether a lamp of town k, this far from its hearth (0 to 1), is out now by the calendar: the Blink, or the
## Night of the Swallowing.
static func lamp_out(w, k: String, out: float) -> bool:
	return blink_out(w, k, out) or swallowing(w, k) or moving_out(w, k, out)


## Stillwater's moving night: from dusk its lamps go first, carried off to the water one by one from the outside in,
## and the town stays dark until dawn.
static func moving_out(w, k: String, out: float) -> bool:
	if k != "stillwater" or w.get("weather") == null:
		return false
	var h := float(w.clock)
	var yd := year_day(w)
	if yd in MOVING_DAYS:
		return h >= float(w.weather.dusk()) + (1.0 - clampf(out, 0.0, 1.0)) * MOVING_CARRY
	return (posmod(yd - 2, YEAR_DAYS) + 1) in MOVING_DAYS and h < float(w.weather.dawn())


static func blink(w) -> bool:
	return year_day(w) == YEAR_DAYS


## Whether a lamp of town k, this far out from its hearth (0 at the hearth, 1 at the wall), is out for the Blink now.
static func blink_out(w, k: String, out: float) -> bool:
	if not blink(w) or k in NO_BLINK or w.get("weather") == null:
		return false
	var dk: float = w.weather.dusk()
	var h := float(w.clock)
	return h >= dk and h < dk + BLINK_DARK + clampf(out, 0.0, 1.0) * BLINK_WAVE


## Said to a pilgrim in a town on the Blink, once each: before dusk, and once the light has caught (the Voices
## tab's Blink lines). Gallowmere's own.
static var _said := {}
static func tick(w) -> void:
	if w.get("player") == null or w.get("hud") == null or w.get("weather") == null:
		return
	if wedding(w) and not seventh(w):
		var wk: String = w.settlement_at(w.player.global_position, 10.0)
		var wh := float(w.clock)
		var key0 := "%d:%s:wedding" % [int(w.day), wk]
		if wk != "" and wk != "hesk" and not wk in NO_BLINK and wh >= WEDDING_SHUT and wh < float(w.weather.dusk()) + WEDDING_HOURS and not _said.has(key0):
			_said[key0] = true
			w.hud.notify("The Oath. \"Two weddings at the fire tonight.\"")
	var hk: String = w.settlement_at(w.player.global_position, 10.0)
	if hk != "":
		holy_tick(w, hk)
		elsewhere_tick(w, hk)
	if not blink(w):
		return
	var k: String = w.settlement_at(w.player.global_position, 10.0)
	if k == "" or k == "hesk":
		return
	var dk: float = w.weather.dusk()
	var h := float(w.clock)
	var line := ""
	var when := ""
	if k in NO_BLINK:
		if h >= dk - BLINK_GATHER and h < dk + 1.0:
			when = "no"
			line = "\"We don't keep the Blink. Go somewhere that does.\""
	elif h >= dk - BLINK_GATHER and h < dk:
		when = "before"
		line = "The last night of the year. The town is at the hearth: \"Don't be scared when it goes dark. It comes back.\""
	elif h >= dk + BLINK_DARK and h < dk + 1.0:
		_take_coal(w, k)
	if when == "" and h >= dk + BLINK_DARK + BLINK_WAVE and h < dk + 1.0 and not k in NO_BLINK:
		when = "after"
		line = "The hearth is lit again from the coal. \"It caught. It always catches.\""
	var key := "%d:%s:%s" % [int(w.day), k, when]
	if when == "" or _said.has(key):
		return
	_said[key] = true
	w.hud.notify(line)


## The coal (section 3): a pilgrim at a town hearth once it is lit again at the Blink takes a coal home, and the
## fellowship's own fires burn a little warmer for a year (they keep off the cold, and light a smoke, from further).
const COAL_NEAR := 5.0       ## how near the hearth (m)
const COAL_DAYS := 20        ## a year of play
const COAL_REACH := 4.0      ## how much further a base fire reaches

static func coal(w) -> bool:
	var f = w.get("flags")
	if f == null:
		return false
	for d in range(maxi(1, int(w.day) - COAL_DAYS + 1), int(w.day) + 1):
		if f.has("blinkcoal_%d" % d):
			return true
	return false


static func _take_coal(w, k: String) -> void:
	if not w.settle_nodes.has(k) or w.flags.has("blinkcoal_%d" % int(w.day)):
		return
	var c: Vector3 = w.settle_nodes[k].center
	if w.player.global_position.distance_to(c) > COAL_NEAR:
		return
	w.shared("_w_flag", ["blinkcoal_%d" % int(w.day)])
	w.hud.notify("You take a coal from the hearth, home in a clay cat. Your own fires will burn a little warmer for a year.")


## The day after one of the town's people died (WNews "dead"): its dusk is the funeral's.
static func funeral(w, k: String) -> bool:
	if k == "" or k == "hesk" or w.get("weather") == null:
		return false
	if WNews.since(w, "dead", k) != 1:
		return false
	var dk: float = w.weather.dusk()
	return float(w.clock) >= dk and float(w.clock) < dk + FUNERAL_HOURS


## The day's place and act changed by the calendar, or [] to keep the day book's. place: what the day book gives.
static func change(w, k: String, trade: String, place: String, child: bool) -> Array:
	var hc := holy_change(w, k, trade, place, child) if k != "" and not trade in KEEP_POST else []
	if not hc.is_empty():
		return hc
	var ec := elsewhere_change(w, k, place, child) if k != "" and k != "hesk" and not trade in KEEP_POST else []
	if not ec.is_empty():
		return ec
	if k == "" or k == "hesk" or trade in KEEP_POST:
		if trade == "stallkeeper" and k != "hesk" and seventh(w) and place == "work" and float(w.clock) >= SEVENTH_SHUT:
			return ["inn", "drink"]   # the stalls shut by noon on the Seventh
		if trade == "stallkeeper" and k != "hesk" and wedding(w) and not seventh(w) and place == "work" and float(w.clock) >= WEDDING_SHUT:
			return ["fire", "talk"]   # shut after noon for the weddings
		return []
	var h := float(w.clock)
	if funeral(w, k):
		return ["graves", "pray"]
	var dk: float = w.weather.dusk() if w.get("weather") else 18.0
	if blink(w) and not k in NO_BLINK and h >= dk - BLINK_GATHER and h < dk + 1.0:
		return ["fire", "warm"]   # all at the hearth for the Blink
	if wedding(w) and not seventh(w) and h >= dk and h < dk + WEDDING_HOURS and place in ["about", "well", "yard", "inn", "home", "fire"]:
		return ["fire", "talk"]   # the Oath: weddings at the fire, the whole town about it
	if k == "mourners" and weekday(w) == BONE_DAY and not child and h >= MARKET_FROM and h < MARKET_TO and place in ["about", "fire", "well", "yard"]:
		return ["graves", "pray"]   # Bone-day at the Rest: visiting the dead
	if feast(w) != "" and not blink(w) and not seventh(w) and h >= dk and h < dk + FEAST_HOURS \
			and place in ["about", "well", "yard", "inn", "home", "fire"]:
		return ["fire", "warm"]   # a feast's evening at the fire (the Seventh wins: in by dusk)
	if seventh(w) and h >= SEVENTH_IN and h < 23.5 and place in ["about", "fire", "well", "stall", "yard", "edge", "craft"]:
		return ["home", ""]
	if not child and market_day(w, k) and h >= MARKET_FROM and h < MARKET_TO and place in ["about", "fire", "well", "yard"]:
		return ["stall", "browse"]
	return []


## Holy days by town (bible: the Calendar, section 5): each town's own day, by the play year's day. A day may come
## every season (the Thing, the Sun Clock's noon, Hatch Post's pay-day). Cinderwick's is the Blink, Mourner's Rest's
## Bone-day and Gallowmere's the Swallowing, done above. [name, what changes, as the journal and town panel say it]
const THING_DAYS := [1, 6, 11, 16]       ## the first day of each season
const SUN_DAYS := [3, 8, 13, 18]         ## the third
const PAY_DAYS := [5, 10, 15, 20]        ## the last
const HOLY := {
	"hesk": [[6], "the Hesk", "no toll at the night gate"],
	"emberhollow": [[8], "the day the crater first burned", "the pits shut, and Gorm forges for anyone, free"],
	"saltreach": [[1], "first salt", "Brannoch digs the first sack himself"],
	"lastlight": [[12], "the Rift", "Aud does not sleep, and the lamp is trimmed every hour"],
	"hearthholm": [THING_DAYS, "the Thing", "law spoken at the fire from mid-morning"],
	"rimefold": [THING_DAYS, "the Thing", "law spoken at the fire from mid-morning"],
	"hanging": [SUN_DAYS, "the noon of the Sun Clock", "water shared free at noon"],
	"shadewell": [SUN_DAYS, "the noon of the Sun Clock", "water shared free at noon"],
	"hornring": [[11], "the herd's return", "the bell posts all rung at dusk"],
	"hatchpost": [PAY_DAYS, "pay-day", "Brann Hatch pays out, and the inn is loud"],
	"lanternwell": [FEAST_DAYS, "a vision's feast", "Agna's chapel is open all night, and no oil is drawn"],
	"kiln": [[], "Lantern Night", "every jar in the yard is lit with a small lamp"],
	"stillwater": [MOVING_DAYS, "a moving day", "the town moves at night, and the lamps go first"],
}
const FEAST_DAYS := [2, 4, 7, 9, 12, 14, 17, 19, 20]   ## FEASTS' days: the Lantern Well's (every vision's feast)
const MOVING_DAYS := [1, 11]   ## Stillwater's: the first days of the Thaw and of Ashfall
const MOVING_CARRY := 1.0      ## the hour after dusk in which its lamps are carried off, the far ones first
const MOVING_HOURS := 3.0      ## from dusk, its folk at the water's edge, readying the boats
const THING_HOURS := Vector2(10.0, 13.0)
const SUN_HOURS := Vector2(11.5, 12.5)
const PAY_HOURS := 3.0     ## the inn's loud evening, from dusk

## Town k's holy day on play-year day yd (today if -1): its HOLY entry, or [].
static func holy(w, k: String, yd := -1) -> Array:
	var e: Array = HOLY.get(k, [])
	if e.is_empty():
		return []
	if k == "kiln":   # the Quiet Kiln's is Lantern Night, wherever it is kept this year
		var f = w.get("festivals")
		var fd := -1 if f == null or (f.cur as Dictionary).is_empty() or int(f.cur.kind) != 2 else int(f.cur.day)
		return e if fd > 0 and (year_day(w) if yd < 0 else yd) == posmod(fd - 1, YEAR_DAYS) + 1 else []
	return e if (year_day(w) if yd < 0 else yd) in e[0] else []


static func holy_today(w, k: String) -> bool:
	return not holy(w, k).is_empty()


## The journal's line: today's feast, and the holy days today and tomorrow in the towns the fellowship has been to.
static func journal(w) -> String:
	var bits: Array = []
	var f := feast(w)
	if f != "" and not blink(w):
		bits.append("Today is the feast of %s." % f)
	elif blink(w):
		bits.append("Today is the Blink, the year's last night.")
	var yd := year_day(w)
	for when in [["Today", yd], ["Tomorrow", yd % YEAR_DAYS + 1]]:
		var here: Array = []
		for k in HOLY:
			if w.visited.has(k) and not holy(w, k, int(when[1])).is_empty():
				here.append("%s, %s: %s" % [WPlaces.SETTLEMENTS[k].name, HOLY[k][1], HOLY[k][2]])
		if not here.is_empty():
			bits.append("%s at %s." % [when[0], "; at ".join(here)])
	return " ".join(bits)


## The town panel's line for k: its holy day today or tomorrow, as [text, kind].
static func panel_lines(w, k: String) -> Array:
	var yd := year_day(w)
	if not holy(w, k, yd).is_empty():
		return [["Today is %s: %s." % [HOLY[k][1], HOLY[k][2]], "notice"]]
	if not holy(w, k, yd % YEAR_DAYS + 1).is_empty():
		return [["Tomorrow is %s: %s." % [HOLY[k][1], HOLY[k][2]], "record"]]
	return []


## Where the town's folk are on its holy day, or []: like change, for the hours the day takes.
static func holy_change(w, k: String, trade: String, place: String, child: bool) -> Array:
	if not holy_today(w, k) or seventh(w):
		return []
	var h := float(w.clock)
	var dk: float = w.weather.dusk() if w.get("weather") else 18.0
	var free := place in ["about", "fire", "well", "yard", "edge", "craft"]
	match k:
		"hearthholm", "rimefold":
			if not child and free and h >= THING_HOURS.x and h < THING_HOURS.y:
				return ["fire", "talk"]
		"hanging", "shadewell":
			if free and h >= SUN_HOURS.x and h < SUN_HOURS.y:
				return ["fire", "drink"]
		"hatchpost":
			if not child and place in ["about", "fire", "well", "yard", "home"] and h >= dk and h < dk + PAY_HOURS:
				return ["inn", "drink"]
		"emberhollow":
			if place in ["edge", "craft"] and h < dk:
				return ["fire", "talk"]   # the pits shut
		"stillwater":
			if not child and place in ["about", "fire", "well", "yard", "home", "inn"] and h >= dk and h < dk + MOVING_HOURS:
				return ["edge", "talk"]   # down at the water, readying the boats
	return []


## The named people's days on their town's holy day: [place, act, words], or [] to keep their book's.
static func holy_block(w, pid: String, h: float) -> Array:
	var dk: float = w.weather.dusk() if w.get("weather") else 18.0
	match pid:
		"gorm":
			if holy_today(w, "emberhollow") and h >= 6.0 and h < dk:
				return ["post", "hammer", "at the forge all day, free to anyone"]
		"pell":
			if holy_today(w, "emberhollow") and h >= 6.0 and h < dk:
				return ["post", "tend", "in his hut; the pits are shut"]
		"brannoch":
			if holy_today(w, "saltreach") and h >= 5.0 and h < 14.0:
				return ["edge", "dig", "digging the year's first sack himself"]
		"aud":
			if holy_today(w, "lastlight"):
				return ["mark", "tend", "up the tower all day, trimming the lamp every hour"]
		"sister_agna":
			if vigil(w):
				return ["post", "pray", "her chapel open all night, keeping the vigil"]
		"benedek":
			if holy_today(w, "lanternwell") and h >= 5.5 and h < dk:
				return ["post", "tend", "at the vats; no oil is drawn on a feast"]
		"sigrun":
			if holy_today(w, "hearthholm") and h >= THING_HOURS.x and h < THING_HOURS.y:
				return ["fire", "talk", "speaking the law at the fire"]
	return []


## Said to a pilgrim in the town on its holy day, once each (and the Sun Clock's water, the herd's bells).
static func holy_tick(w, k: String) -> void:
	if not holy_today(w, k) or seventh(w):
		return
	var h := float(w.clock)
	var dk: float = w.weather.dusk()
	var line := ""
	match k:
		"hanging", "shadewell":
			if h >= SUN_HOURS.x and h < SUN_HOURS.y:
				line = "The noon of the Sun Clock. Water for anyone, free. You drink your fill."
				if not _said.has("%d:%s:holy" % [int(w.day), k]):
					w.player.stamina = w.player.stamina_max
		"hornring":
			if h >= dk and h < dk + 0.5:
				line = "The herd's come home. Every bell post is rung at dusk."
				if not _said.has("%d:%s:holy" % [int(w.day), k]) and w.settle_nodes.has(k):
					for i in 3:
						w.get_tree().create_timer(1.6 * i).timeout.connect(func(): w.sfx("bell", -4, w.settle_nodes[k].center, 0.8 + 0.1 * i))
		"hatchpost":
			if h >= dk and h < dk + PAY_HOURS:
				line = "Pay-day at Hatch Post. Brann Hatch pays out, and the inn is loud."
		"hearthholm", "rimefold":
			if h >= THING_HOURS.x and h < THING_HOURS.y:
				line = "The Thing. Law is spoken at the fire, and disputes are settled."
		"emberhollow":
			if h >= 6.0 and h < dk:
				line = "The day the crater first burned. The pits are shut, and Gorm forges for anyone, free."
		"saltreach":
			if h >= 5.0 and h < 14.0:
				line = "First salt. Brannoch is digging the first sack himself."
		"lastlight":
			line = "The Rift. Aud won't sleep today. The lamp is trimmed every hour."
		"lanternwell":
			if h >= dk and h < dk + FEAST_HOURS:
				line = "A vision's feast. Sister Agna's chapel stays open all night, and no oil is drawn today."
		"kiln":
			if lantern_night(w) and h >= dk:
				line = "Lantern Night at the Quiet Kiln. Every jar in the drying yard has a small lamp lit in it."
		"stillwater":
			if h >= dk and h < dk + MOVING_HOURS:
				line = "A moving night at Stillwater. The lamps go first, carried down to the water ahead of the boats."
		"hesk":
			if w.night:
				line = "The Hesk, the day the toll began. No toll at the night gate."
	var key := "%d:%s:holy" % [int(w.day), k]
	if line == "" or _said.has(key):
		return
	_said[key] = true
	w.hud.notify(line)


## The season's festival in the towns not keeping it (bible: the Calendar, section 4, "In every other town"): the
## new children carried to the fire and named quietly; children racing round the well on the Long Day; a lamp in
## every window through Lantern Night; doors left open at supper on the Hearth Feast. WFestivals keeps today's.
const NAMING_HOURS := Vector2(11.0, 12.0)
const GAMES_HOURS := Vector2(13.0, 16.0)
const SUPPER_HOURS := 2.0   ## from dusk
const SUPPER_FOOD := 30.0

## Today's festival kind (WFestivals.FESTS: 0 Naming Day, 1 the games, 2 Lantern Night, 3 the Hearth Feast), and
## the town keeping it, or [-1, ""].
static func festival(w) -> Array:
	var f = w.get("festivals")
	if f == null or (f.cur as Dictionary).is_empty() or int(f.cur.day) != int(w.day):
		return [-1, ""]
	return [int(f.cur.kind), str(f.cur.town)]


## Whether it is Lantern Night now, from dusk until the next dawn, wherever it is kept.
static func lantern_night(w) -> bool:
	var f = w.get("festivals")
	if f == null or (f.cur as Dictionary).is_empty() or int(f.cur.kind) != 2 or w.get("weather") == null:
		return false
	var h := float(w.clock)
	return (int(f.cur.day) == int(w.day) and h >= float(w.weather.dusk())) or (int(f.cur.day) == int(w.day) - 1 and h < float(w.weather.dawn()))


## The Quiet Kiln on Lantern Night: a small lamp in every jar of the drying yard (WTownMarks, the kiln's racks).
static func jar_lamps(w) -> bool:
	return lantern_night(w)


## The Lantern Well's feast night: from dusk on a vision's feast until the next dawn, Agna keeps her chapel open.
static func vigil(w) -> bool:
	if w.get("weather") == null:
		return false
	var h := float(w.clock)
	var yd := year_day(w)
	return (yd in FEAST_DAYS and h >= float(w.weather.dusk())) or ((posmod(yd - 2, YEAR_DAYS) + 1) in FEAST_DAYS and h < float(w.weather.dawn()))


## Whether town k's windows are all lit tonight for the year's dead: from dusk on Lantern Night until dawn.
static func lantern_windows(w, k: String) -> bool:
	var f = w.get("festivals")
	if f == null or (f.cur as Dictionary).is_empty() or int(f.cur.kind) != 2 or str(f.cur.town) == k or w.get("weather") == null:
		return false
	var h := float(w.clock)
	return (int(f.cur.day) == int(w.day) and h >= float(w.weather.dusk())) or (int(f.cur.day) == int(w.day) - 1 and h < float(w.weather.dawn()))


static func elsewhere_change(w, k: String, place: String, child: bool) -> Array:
	var fe := festival(w)
	if int(fe[0]) < 0 or str(fe[1]) == k or seventh(w):
		return []
	var h := float(w.clock)
	var dk: float = w.weather.dusk() if w.get("weather") else 18.0
	var free := place in ["about", "fire", "well", "yard"]
	match int(fe[0]):
		0:
			if not child and free and h >= NAMING_HOURS.x and h < NAMING_HOURS.y:
				return ["fire", "talk"]
		1:
			if child and place in ["about", "fire", "home", "yard"] and h >= GAMES_HOURS.x and h < GAMES_HOURS.y:
				return ["well", ""]
		3:
			if place in ["about", "fire", "well", "yard", "inn"] and h >= dk and h < dk + SUPPER_HOURS:
				return ["home", ""]   # at supper, doors open
	return []


## Said once to a pilgrim in a town not keeping the festival; on the Hearth Feast, they feed you.
static func elsewhere_tick(w, k: String) -> void:
	var fe := festival(w)
	if (int(fe[0]) < 0 or str(fe[1]) == k or seventh(w)) and not lantern_windows(w, k):
		return
	var h := float(w.clock)
	var dk: float = w.weather.dusk()
	var line := ""
	var host_name: String = WPlaces.SETTLEMENTS[str(fe[1])].name if WPlaces.SETTLEMENTS.has(str(fe[1])) else ""
	if lantern_windows(w, k):
		line = "Lantern Night. There's a lamp in every window tonight, one for each of the year's dead."
	else:
		match int(fe[0]):
			0:
				if h >= NAMING_HOURS.x and h < NAMING_HOURS.y:
					line = "Naming Day. %s has the big one; here the new children are carried to the fire and named quietly." % host_name
			1:
				if h >= GAMES_HOURS.x and h < GAMES_HOURS.y:
					line = "The Long Day. The real games are at %s. Here the children race round the well." % host_name
			3:
				if h >= dk and h < dk + SUPPER_HOURS:
					line = "The Hearth Feast. Doors are left open at supper for anyone passing. Someone feeds you."
					if not _said.has("%d:%s:fest" % [int(w.day), k]):
						w.food = minf(100.0, float(w.food) + SUPPER_FOOD)
	var key := "%d:%s:fest" % [int(w.day), k]
	if line == "" or _said.has(key):
		return
	_said[key] = true
	w.hud.notify(line)
