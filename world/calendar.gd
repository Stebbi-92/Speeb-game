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
	return blink_out(w, k, out) or swallowing(w, k)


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
