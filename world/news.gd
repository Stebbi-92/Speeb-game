class_name WNews
## What happened lately, as the townsfolk talk of it (Voices and barks, section 6, "What happened lately"; section 17,
## "event lines win"). Each happening is kept as the day it happened, in the world's flags, so it is saved with the
## world and every machine keeps the same: "news:<kind>:<town>" (town "" for news the whole waste hears).
## The happenings, as the crowd lines are tagged (tools/voices/export_lines.py, CROWD_COND):
##   lit         a beacon was kindled, yesterday or today
##   lost        a beacon went dark again, in the last two days
##   greatfell   a great one fell, in the last two days (its lair's flag holds the day)
##   raidheld    the night came to this town's wall last night and nobody died of it
##   raiddeath   one of this town's people died of a night at the wall, in the last two days
##   cvin        today's caravan has come in here, or came in yesterday
##   cvlost      a caravan near this town was set upon and left to it, in the last two days
##   seventh     the great raid is one or two nights off, or tonight
##   heat        High Ember, a clear sky, and the hot hours of the day
##   fog         the dawn mist lies thick, or the forest's mist after rain
## And those said only to the pilgrim's face (WChatter.pick_line, to_pilgrim):
##   wounded     the pilgrim has an open wound, or fell in the last day
##   carries     the pilgrim carries a lot of salt or coin
##   band        the pilgrim spared a bandit, or brought in a wanted mark here, in the last two days

const LATELY := 2           ## days a happening stays news
const CARRY_SALT := 80      ## salt that is "a lot to carry"
const CARRY_COIN := 150
## The happenings that win over everyday talk while they are fresh: news, before the weather and the season.
const EVENTS := ["lit", "lost", "greatfell", "raidheld", "raiddeath", "cvin", "cvlost", "seventh", "festival"]


static func key(kind: String, town := "") -> String:
	return "news:%s:%s" % [kind, town]


## A happening, today. Every machine notes it as it hears of it (the callers are told to all).
static func note(w, kind: String, town := "") -> void:
	if w == null or w.get("flags") == null:
		return
	w.flags[key(kind, town)] = int(w.day)


## Days since it last happened (0 today), or 999 if it never has.
static func since(w, kind: String, town := "") -> int:
	var f = w.get("flags")
	if f == null or not f.has(key(kind, town)):
		return 999
	return int(w.day) - int(f[key(kind, town)])


## Days since a great one last fell (the lairs' flags hold the day each fell).
static func since_great(w) -> int:
	var best := 999
	var f = w.get("flags")
	if f == null:
		return best
	for k in f:
		if str(k).begins_with("lair_") and (f[k] is int or f[k] is float):
			best = mini(best, int(w.day) - int(f[k]))
	return best


## What the folk of a town may talk of now, for the lines kept for it.
static func of(w, town: String) -> Array:
	var out: Array = []
	if w == null or w.get("day") == null:
		return out
	var night: bool = bool(w.get("night"))
	if since(w, "lit") <= 1:
		out.append("lit")
	if since(w, "dark") <= LATELY:
		out.append("lost")
	if since_great(w) <= LATELY:
		out.append("greatfell")
	if town != "":
		var dead := since(w, "dead", town)
		if dead <= LATELY:
			out.append("raiddeath")
		elif not night and since(w, "raid", town) <= 1:
			out.append("raidheld")
		if since(w, "cvlost", town) <= LATELY:
			out.append("cvlost")
		elif since(w, "cvin", town) <= 1 or _caravan_in(w, town):
			out.append("cvin")
	if w.has_method("nights_to_great") and not str(w.get("flags").get("ending", "")) in ["writer", "unlit"]:
		var n: int = w.nights_to_great()
		if n in [1, 2] or (n == 0 and not night):
			out.append("seventh")
	var wt = w.get("weather")
	var clock := float(w.get("clock") if w.get("clock") != null else 12.0)
	if wt != null:
		if str(wt.season().name) == "High Ember" and str(wt.kind) == "clear" and clock >= 11.0 and clock < 17.0:
			out.append("heat")
		var mist := float(w.get("dawn_mist") if w.get("dawn_mist") != null else 0.0)
		if mist > 0.4 or (wt.has_method("mist_k") and wt.mist_k() > 0.5 and w.has_method("land_at") and town != ""
				and str(w.land_at(w.gpos(WPlaces.spos(town)))) == "forest"):
			out.append("fog")
	return out


## What the folk may say to the pilgrim's own face, beyond what everyone talks of.
static func to_pilgrim(w, town: String) -> Array:
	var out: Array = []
	if w == null or w.get("day") == null:
		return out
	var wd = w.get("wounds")
	if (wd != null and not (wd.open as Dictionary).is_empty()) or int(w.day) - int(w.get("fell_day") if w.get("fell_day") != null else -99) <= 1:
		out.append("wounded")
	var inv = w.get("inv")
	if inv != null and (inv.count("salt") >= CARRY_SALT or inv.count("coin") >= CARRY_COIN):
		out.append("carries")
	if since(w, "band") <= LATELY or (town != "" and since(w, "band", town) <= LATELY):
		out.append("band")
	return out


## Whether today's caravan has come in at this town (worked out from the clock, the same on every machine).
static func _caravan_in(w, town: String) -> bool:
	var t = w.get("towns")
	if t == null or not t.has_method("caravan_today"):
		return false
	var c: Dictionary = t.caravan_today()
	return not c.is_empty() and str(c.to) == town and t.caravan_along(c) >= float(c.len) - 0.5 and not (t.has_method("is_lost") and t.is_lost(c))


## Rumours (bible: the Calendar, section 7, "Rumours and how far they travel"): what happened in one town, heard in
## the towns near it the next day, and kept a season. The folk say them between themselves and to the pilgrim, as
## news (WChatter.pick_line). Worked out from the same flags, so every machine hears the same.
const RUMOUR_DAYS := 5     ## a season
const NEAR_TOWNS := 2      ## "the nearest two towns", "its two towns"

## The towns nearest town k (by the map), nearest first.
static func near_towns(k: String, n := NEAR_TOWNS) -> Array:
	if not WPlaces.SETTLEMENTS.has(k):
		return []
	var me := WPlaces.spos(k)
	var ks: Array = WPlaces.SETTLEMENTS.keys().filter(func(o): return o != k)
	ks.sort_custom(func(a, b): return WPlaces.spos(a).distance_to(me) < WPlaces.spos(b).distance_to(me))
	return ks.slice(0, n)


## "Saint Hesk's Crossing" -> "Saint Hesk's Crossing", "The Quiet Kiln" -> "the Quiet Kiln": a name mid-line.
static func mid(nm: String) -> String:
	return "the" + nm.substr(3) if nm.begins_with("The ") else nm


## The rumours town k's folk may tell now: lines, newest happening first.
static func rumours(w, k: String) -> Array:
	var out: Array = []
	if w == null or w.get("flags") == null or k == "":
		return out
	for o in near_towns(k):
		# A caravan lost near o: its neighbours hear it the next day ("No caravan. No salt money.")
		var cv := since(w, "cvlost", o)
		if cv >= 1 and cv <= RUMOUR_DAYS:
			out.append("No caravan from %s. No salt money." % mid(WPlaces.place_name(o)))
		# A band broken by o's road
		var bd := since(w, "band", o)
		if bd >= 1 and bd <= RUMOUR_DAYS:
			out.append("They say the road by %s is quieter. Someone broke a band out there." % mid(WPlaces.place_name(o)))
	# A festival kept: the other towns that have kept one hear of it the next day
	var fs = w.get("festivals")
	if fs != null and fs.held_at(k) > 0:
		var ks: Array = fs.kept()
		if not ks.is_empty():
			var h: Dictionary = ks[-1]
			var ago := int(w.day) - int(h.day)
			if str(h.town) != k and ago >= 1 and ago <= RUMOUR_DAYS:
				var first: bool = fs.kept().filter(func(x): return str(x.town) == str(h.town)).size() == 1
				out.append("Bunting at %s. First in years." % mid(WPlaces.place_name(str(h.town))) if first
					else "Bunting at %s again. They're getting good at it." % mid(WPlaces.place_name(str(h.town))))
	# How a written band's story ended: its own town at once, the two nearest the next day
	out.append_array(WBandTalk.heard(w, k))
	# A beacon lit, heard everywhere, and a beacon lost: talked of for the rest of the season, once they stop being news
	var lit := since(w, "lit")
	if lit >= 2 and lit <= RUMOUR_DAYS:
		out.append("The hill's white again. Which one's next?")
	var dark := since(w, "dark")
	if dark > LATELY and dark <= RUMOUR_DAYS:
		out.append("Bootprints at the bowl, they say. Not claws.")
	# A great one fallen, heard everywhere
	var gl := great_fallen(w)
	if not gl.is_empty() and int(gl.ago) > LATELY and int(gl.ago) <= RUMOUR_DAYS:
		var nm := mid(str(gl.boss))
		out.append("%s Never known it quiet. They say %s fell." % [QUIET.get(str(gl.land), "It's quiet out there."), nm] if QUIET.has(str(gl.land))
			else "They say %s fell. Nobody believed it at first." % nm)
	# A pilgrim's grave sat upon or robbed: the nearest town
	if since(w, "gravesat", k) <= RUMOUR_DAYS:
		out.append("Something's sitting on a pilgrim's grave out past the walls. Nobody's going near it.")
	if since(w, "graverobbed", k) <= RUMOUR_DAYS:
		out.append("Scavengers got at a pilgrim's grave out there. Picked it clean.")
	return out


## How each land sounds once its great one is gone (the Calendar, section 7: "The marsh is quiet. Never known it quiet.").
const QUIET := {"ash": "The plains are quiet.", "dunes": "The dunes are quiet.", "forest": "The forest is quiet.",
	"salt": "The flats are quiet.", "marsh": "The marsh is quiet.", "basalt": "The heights are quiet."}

## The great one that fell last: {land, boss (its name), ago (days)}, or {} if none has.
static func great_fallen(w) -> Dictionary:
	var best := {}
	var f = w.get("flags")
	var ls = w.get("lairs")
	if f == null or ls == null:
		return best
	for l in ls:
		var v = f.get("lair_" + str(l.id))
		if not (v is int or v is float):
			continue
		var ago := int(w.day) - int(v)
		if best.is_empty() or ago < int(best.ago):
			var b: Dictionary = LesserSpeeb.BOSSES.get(str(l.get("boss", "")), {})
			best = {"land": str(l.land), "boss": str(b.get("name", "the great one")), "ago": ago}
	return best


## The town nearest a place in the world (by the map), or "" for no place.
static func town_near(w, p) -> String:
	if not p is Vector3 or not (p as Vector3).is_finite():
		return ""
	var best := ""
	var best_d := INF
	for k in WPlaces.SETTLEMENTS:
		var q: Vector3 = w.gpos(WPlaces.spos(k))
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < best_d:
			best_d = d
			best = k
	return best
