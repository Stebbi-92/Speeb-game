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
		return []
	var h := float(w.clock)
	if funeral(w, k):
		return ["graves", "pray"]
	if seventh(w) and h >= SEVENTH_IN and h < 23.5 and place in ["about", "fire", "well", "stall", "yard", "edge", "craft"]:
		return ["home", ""]
	if not child and market_day(w, k) and h >= MARKET_FROM and h < MARKET_TO and place in ["about", "fire", "well", "yard"]:
		return ["stall", "browse"]
	return []
