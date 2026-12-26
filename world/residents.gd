class_name WResidents
extends RefCounted
## The written residents of every town (bible: the day books' rolls, and the Town voices tab): the people with a
## first name, a trade, a voice and lines of their own, but no talk window. They are read from
## assets/voice/roll.json (tools/voices/export_lines.py, from the same rows the voices are recorded from, so every
## line is word for word the one in their recording), and WDayBook.settle puts them in their town: those whose trade
## has a post (the inn, the forge, a stall) at it, the rest about the trade's day (WDayBook.TRADES).

const ROLL := "res://assets/voice/roll.json"

static var _towns := {}
static var _loaded := false
static var test_towns := {}  ## laid in by the tests in place of the file


## A town's written residents: [{id, name, trade, sex, age, child, lines: [[words, when]]}], [] for none.
static func for_town(k: String) -> Array:
	if not test_towns.is_empty():
		return test_towns.get(k, [])
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists(ROLL):
			var d = JSON.parse_string(FileAccess.get_file_as_string(ROLL))
			if d is Dictionary:
				_towns = d
	return _towns.get(k, [])


## The words in a trade that give its day, in the order they are looked for: [words, day (WDayBook.TRADES), post].
## A post is the kind of place in the town (WDayBook.note) the resident stands at, while one is free.
const TRADE_WORDS := [
	[["inn", "long house", "hall kitchen"], "innkeeper", "inns"],
	[["drinker"], "drinker", ""],
	[["the old", "counter", "once a"], "elder", ""],
	[["cook", "kitchen"], "cook", ""],
	[["seller", "trader"], "stallkeeper", "stalls"],
	[["smith", "pick-mender", "cooper", "forge", "striker", "boat-wright", "stone-cutter"], "smith", "smithies"],
	[["night watch", "watch by night", "night guard"], "nightwatch", ""],
	[["night stoker", "night drawer", "night draw"], "nightcraft", ""],
	[["watch", "warden", "guard", "gate-keeper", "bridge-keeper", "hatch-barrer", "stair-keeper"], "watch", ""],
	[["gravedigger", "mourner", "chapel", "bell", "penitent"], "mourner", ""],
	[["digger", "diver"], "digger", ""],
	[["drawer", "draw", "water-"], "drawer", ""],
	[["boiler", "vat", "tar-"], "boiler", ""],
	[["stoker"], "stoker", ""],
	[["potter", "glazer", "felt", "jar", "rope", "mirror", "apprentice", "kiln-boy"], "maker", ""],
	[["carter", "sled", "rider", "runner", "caravan"], "carter", ""],
	[["herder", "fisher", "lens", "salvager", "river", "ice crew", "cat-keeper"], "forager", ""],
	[["lamp", "fire-keeper"], "lamp", ""],
	[["sweeper"], "sweeper", ""],
	[["healer", "refugee"], "water", ""],
	[["the young"], "buyer", ""],
]


## A resident's day and post from their trade: [day, post kind or ""]. Children keep a child's day whatever
## their trade says (a kiln-boy plays as much as he works); a trade the words miss takes one of the folk's days.
static func trade_of(r: Dictionary) -> Array:
	if bool(r.get("child", false)):
		return ["child", ""]
	var t := str(r.get("trade", ""))
	for tw in TRADE_WORDS:
		for word in tw[0]:
			if t.contains(word):
				return [tw[1], tw[2]]
	var fr: Array = WDayBook.FOLK_ROLES
	return [fr[posmod(str(r.get("id", "")).hash(), fr.size())], ""]


## A townsperson made one of the written: their name to the murmur, their own voice and lines (as WChatter reads a
## crowd voice, so they fall into talk with their neighbours in it), a child's size, a face that fits. Before
## they are added.
static func dress(f: WTownsfolk, r: Dictionary) -> void:
	f.who = str(r.id)
	f.crowd = {"id": str(r.id), "lines": r.get("lines", []), "child": bool(r.get("child", false)), "sex": str(r.get("sex", "")),
		"role": str(r.get("trade", "")), "name": str(r.get("name", ""))}
	if bool(r.get("child", false)):
		f.size = 0.72
		f.smoker = false
	# A woman or a girl is not given a beard or stubble by the townsman's draw
	if str(r.get("sex", "")) == "f":
		var face := int(Figure.townsman(str(r.id).hash(), str(r.id).get_slice(".", 0)).get("face", 0))
		if face in [1, 2, 3]:
			f.look_fix = {"face": 5 if int(r.get("age", 35)) >= 55 else 0}


## What else a line may wait for, beyond the hour (roll.json's "when"): the weather now, and, for words to the
## pilgrim, how the town stands with them (stranger, known, trusted, kin).
static func moods(w, k: String, to_pilgrim := true) -> Array:
	var out: Array = []
	var kind := str(w.weather.kind) if w.get("weather") != null else "clear"
	var wk: String = {"rain": "rain", "ashstorm": "ash", "frost": "snow", "gale": "storm"}.get(kind, "")
	if wk != "":
		out.append(wk)
	if to_pilgrim and k != "" and w.get("rep") != null:
		var st := int(w.rep.get(k, 0))
		out.append("stranger" if st <= 0 else ("known" if st < WTownRoads.HONOUR_FRIEND else ("trusted" if st < WTownRoads.HONOUR_WARDEN else "kin")))
	return out
