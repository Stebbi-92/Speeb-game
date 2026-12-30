class_name WChatter
extends Node
## The townsfolk talk among themselves. Every generated townsperson has a crowd voice of their own town
## (assets/voice/crowd.json, from tools/voices): a child a child's, a hawker a trader's, a bearded one a man's,
## kept for the whole game. As the pilgrim walks through a town, now and then two of the folk near them stop,
## turn to each other and trade a few lines, each from inside their own head (WVoices), so the talk of a
## market is many people in many places, never one recording. Lines come from that voice's own pool, fit to the
## hour, and are not said again in that town until most of the others have been heard.

const DIR := "res://assets/voice/crowd.json"
const NEAR := 18.0          ## how close to the pilgrim a talk can start (and is heard)
const PAIR := 7.0           ## how far apart two folk can be to fall into talk
const MAX_TALKS := 2        ## talks going at once about the pilgrim
const EVERY := Vector2(5.0, 11.0)   ## seconds between one talk starting and the next being looked for
const TURNS := Vector2i(2, 4)       ## lines in a talk

static var _towns := {}
static var _loaded := false
static var test_towns := {}  ## laid in by the tests in place of the file

var w
var talks: Array = []       ## [{a, b, left, next, turn}]
var started := 0            ## (for the tests)
var said := 0
var _t := 3.0
var _heard := {}            ## town -> {line: true}, cleared when most have been heard
var _rng := RandomNumberGenerator.new()


static func town_voices(town: String) -> Array:
	if not test_towns.is_empty():
		return test_towns.get(town, [])
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists(DIR):
			var d = JSON.parse_string(FileAccess.get_file_as_string(DIR))
			if d is Dictionary:
				_towns = d
	return _towns.get(town, [])


## A townsperson's crowd voice: the same one every time for the same person. {} where the town has none.
static func voice_for(town: String, seed: int, child: bool, hawker: bool, man := false) -> Dictionary:
	var all := town_voices(town)
	if all.is_empty():
		return {}
	var fit: Array = all.filter(func(v): return bool(v.child) == child)
	if hawker:
		var h: Array = fit.filter(func(v): return (v.lines as Array).any(func(l): return l[1] == "hawk"))
		if not h.is_empty():
			fit = h
	elif man and not child:
		var m: Array = fit.filter(func(v): return v.sex == "m")
		if not m.is_empty():
			fit = m
	if fit.is_empty():
		fit = all
	return fit[posmod(seed, fit.size())]


## When in the day it is, as the lines are tagged.
static func when(clock: float) -> String:
	if clock >= 5.0 and clock < 11.0:
		return "morning"
	if clock >= 11.0 and clock < 18.0:
		return "day"
	if clock >= 18.0 and clock < 21.0:
		return "dusk"
	return "night"


## The lines a voice can say now: any-time ones and this hour's (never a hawker's cry: that is for passers-by).
## also: what else may be met now (WResidents.moods: the weather, how the town stands with the pilgrim), for the
## written residents' lines that wait for it.
static func lines_now(voice: Dictionary, clock: float, also: Array = []) -> Array:
	var now := when(clock)
	var out: Array = []
	for l in voice.get("lines", []):
		if l[1] == "" or l[1] == now or also.has(l[1]):
			out.append(l[0])
	return out


## What else the folk may talk of now, for the crowd lines kept for it (Voices and barks, sections 4, 6, 9, 10 and
## 11): the weather (WResidents.moods gives rain, ash, snow and storm; a fair sky is "clear"), the season, how
## dangerous the land is where the town stands, a festival, and what happened lately in the town and the waste
## (WNews: a beacon, a great one, a raid, a death, a caravan, the Seventh, heat and fog). The lines of the moment are
## said first (see pick_line).
static func conds(w, town := "") -> Array:
	var out: Array = []
	var wt = w.get("weather")
	if wt != null:
		if str(wt.kind) == "clear":
			out.append("clear")
		var sn: String = {"The Thaw": "thaw", "High Ember": "ember", "Ashfall": "ashfall", "Salt Frost": "frostseason"}.get(str(wt.season().name), "")
		if sn != "":
			out.append(sn)
	var me = w.get("player")
	if me != null and w.has_method("tier_at"):
		var t: int = w.tier_at(me.global_position)
		out.append("danger1" if t <= 1 else ("danger23" if t <= 3 else "danger45"))
	var fs = w.get("festivals")
	if fs != null and fs.active():
		out.append("festival")
	return out + WNews.of(w, town)


static func cries(voice: Dictionary) -> Array:
	return (voice.get("lines", []) as Array).filter(func(l): return l[1] == "hawk").map(func(l): return l[0])


static func ensure(lvl) -> WChatter:
	var c = lvl.get_node_or_null("Chatter")
	if c == null:
		c = WChatter.new()
		c.name = "Chatter"
		c.w = lvl
		lvl.add_child(c)
	return c


func _ready() -> void:
	_rng.randomize()


## The lines a voice keeps for one of these moments (no any-time or hour lines).
static func lines_of(voice: Dictionary, moment: Array) -> Array:
	return (voice.get("lines", []) as Array).filter(func(l): return l[1] != "" and moment.has(l[1])).map(func(l): return l[0])


## A line this person has not been heard saying lately in their town. to_pilgrim: said to the pilgrim's face, when
## they stop to talk, so it may also be of how the town stands with them, their wounds, their load, and a band they
## spared or broke (WNews.to_pilgrim); between two of the folk, it is never one of those.
func pick_line(f, to_pilgrim := false) -> String:
	var moment: Array = WResidents.moods(w, f.town, to_pilgrim) + conds(w, f.town)
	var face: Array = WNews.to_pilgrim(w, f.town) if to_pilgrim else []
	moment += face
	var pool: Array = lines_now(f.crowd, float(w.get("clock") if w.get("clock") != null else 12.0), moment)
	if pool.is_empty():
		return ""
	var heard: Dictionary = _heard.get(f.town, {})
	# News first (section 17, "event lines win"): a beacon, a raid, a death, a caravan, the Seventh, a festival, and to
	# the pilgrim's face what is plain on them, said while any are fresh
	var news: Array = moment.filter(func(c): return c in WNews.EVENTS or face.has(c))
	var of_news: Array = lines_of(f.crowd, news).filter(func(t): return not heard.has(t))
	if news.is_empty():   # nothing of their own: what they've heard from the towns near (the Calendar, section 7)
		of_news = WNews.rumours(w, f.town).filter(func(t): return not heard.has(t))
	if not of_news.is_empty():
		var ln0: String = of_news[_rng.randi() % of_news.size()]
		heard[ln0] = true
		_heard[f.town] = heard
		return ln0
	# Then the other lines of the moment (the weather, the season, the land's danger, the town's standing with the
	# pilgrim), while some are fresh; half the time, so the everyday talk still runs between them
	var of_now: Array = lines_of(f.crowd, moment).filter(func(t): return not heard.has(t))
	if not of_now.is_empty() and _rng.randf() < 0.5:
		var ln: String = of_now[_rng.randi() % of_now.size()]
		heard[ln] = true
		_heard[f.town] = heard
		return ln
	var fresh: Array = pool.filter(func(t): return not heard.has(t))
	if fresh.size() * 4 < pool.size():   # most heard: start again (but not with the same line twice running)
		for t in pool:
			heard.erase(t)
		fresh = pool.duplicate()
	var line: String = fresh[_rng.randi() % fresh.size()]
	heard[line] = true
	_heard[f.town] = heard
	return line


func _free(f) -> bool:
	return is_instance_valid(f) and f.visible and not f.at_work and not f.crowd.is_empty() and f.calls.is_empty() and f.talking_to == null \
		and f.fig.talk_t <= 0.0 and not f.on_talk.is_valid() and f.lines.is_empty()


func _process(delta: float) -> void:
	var me: Node3D = w.get("player")
	if me == null or not is_instance_valid(me):
		return
	for t in talks.duplicate():
		_tick(t, delta, me)
	_t -= delta
	if _t > 0.0:
		return
	_t = _rng.randf_range(EVERY.x, EVERY.y)
	if talks.size() >= MAX_TALKS:
		return
	var near: Array = get_tree().get_nodes_in_group("townsfolk").filter(
		func(f): return _free(f) and (f as Node3D).global_position.distance_to(me.global_position) < NEAR)
	near.shuffle()
	for a in near:
		var best = null
		var bd := PAIR
		for b in near:
			if b == a:
				continue
			var d: float = (a as Node3D).global_position.distance_to((b as Node3D).global_position)
			if d < bd:
				bd = d
				best = b
		if best != null:
			start(a, best)
			return


## Two folk fall into talk: they stop, face each other, and take turns.
func start(a, b) -> void:
	a.talking_to = b
	b.talking_to = a
	var t := {"a": a, "b": b, "left": _rng.randi_range(TURNS.x, TURNS.y), "next": 0.2, "turn": 0}
	talks.append(t)
	started += 1


func _tick(t: Dictionary, delta: float, me: Node3D) -> void:
	var a = t.a
	var b = t.b
	if not is_instance_valid(a) or not is_instance_valid(b) or (a as Node3D).global_position.distance_to(me.global_position) > NEAR * 1.6:
		_end(t)
		return
	for f in [a, b]:
		var o = b if f == a else a
		f.hold(o.global_position, 1.0)
	t.next -= delta
	if t.next > 0.0:
		return
	if t.left <= 0:
		_end(t)
		return
	var who = a if t.turn % 2 == 0 else b
	var line := pick_line(who)
	if line == "":
		_end(t)
		return
	var secs: float = who.speak(line)
	said += 1
	t.left -= 1
	t.turn += 1
	t.next = secs + _rng.randf_range(0.35, 0.9)


func _end(t: Dictionary) -> void:
	talks.erase(t)
	for f in [t.a, t.b]:
		if is_instance_valid(f):
			f.talking_to = null
