class_name WFestivals
extends RefCounted
## Festivals: on the first day of each season, from dawn to dusk, one town keeps that season's festival. The host
## picks it the day before, from the towns the fellowship has come to whose roads are Safe (else the safest of
## them; none yet, Cinderwick), and never the same town twice running. Each festival has one short thing to do,
## once for each pilgrim, and pays for it: Naming Day (the Thaw) names the town's new children, and seed or food
## brought to the table pays standing and seed; the Long Day games (High Ember) are a run round four posts outside
## the wall, and the best of the fellowship under the mark wins a fitting; Lantern Night (Ashfall) is a lantern lit
## for the dead, standing in every town the fellowship knows, and a word from the dead of each beacon lit; the
## Hearth Feast (Salt Frost) takes three cooked dishes, and the whole fellowship is fed and rested for a day.
## While it lasts the town is dressed (bunting on posts round the fire, a bigger fire, its folk gathered), and
## all of it is taken down at dusk. The host keeps the record, tells everyone, and keeps it in the world's save.

const SAFE_AT := 60          ## roads Safe or better
const DRAW_NEAR := 320.0     ## the dressing is drawn only while a pilgrim is this near
const NEAR := 60.0           ## paces past a town's wall that count as being at the festival
const NAMING_BRING := 2      ## seed or food for the Naming Day table
const FEAST_BRING := 3       ## cooked dishes for the Hearth Feast
const POST_OUT := 12.0       ## the games' posts stand this far outside the wall
const POST_R := 4.5          ## how near a post counts as touching it
const MARK_SPEED := 3.6      ## the games' mark: the course at this pace (paces a second); a perfect run at PERFECT_SPEED
const PERFECT_SPEED := 4.8
const GIVE_UP := 3.0         ## a run left this many times the mark is given up (it may be run again)

## One festival for each season, in WWeather.SEASONS order. "the": how it is named in a line ("keeps the Long
## Day games"); "card": its name at the head of a line; "what": what to do; "mins": about how long the doing takes.
const FESTS := [
	{"name": "Naming Day", "the": "Naming Day", "card": "Naming Day", "mins": 2,
		"what": "The town's new children are named aloud. Bring seed or food to the table.",
		"rewards": "standing +2 in the town, and seed"},
	{"name": "the Long Day games", "the": "the Long Day games", "card": "The Long Day games", "mins": 3,
		"what": "Run the four posts round the wall and back to the fire. The best run wins a fitting.",
		"rewards": "standing +1 in the town; the fellowship's best run under the mark wins a fine fitting (rare if perfect)"},
	{"name": "Lantern Night", "the": "Lantern Night", "card": "Lantern Night", "mins": 2,
		"what": "Light a lantern for the dead at the fire. At dusk they all go up.",
		"rewards": "standing +1 in every town the fellowship knows, and a word from the dead of each beacon lit"},
	{"name": "the Hearth Feast", "the": "the Hearth Feast", "card": "The Hearth Feast", "mins": 2,
		"what": "Bring three cooked dishes to the feast fire. The whole fellowship eats.",
		"rewards": "standing +2 in the town; the whole fellowship fed (a Wayfarer's Feast) and rested for a day"},
]
## What the dead of each beacon say on Lantern Night, once it burns again.
const DEAD := [
	"From the Beacon of Restraint: \"I kept my hand from it forty nights. On the forty-first I lit it.\"",
	"From the Beacon of Humility: \"I was nobody. I fed it anyway. That was enough.\"",
	"From the Beacon of Bounty: \"We ate well the year it burned. Tell the cooks.\"",
	"From the Beacon of the Swift Cast: \"I ran the oil up every night. I was never late.\"",
	"From the Beacon of the Rift: \"Something looked back at me out of the light. I did not look away.\"",
	"From the Beacon of Discernment: \"Watch how they walk. The false ones never touch the ground.\"",
	"From the Beacon of Wakefulness: \"I did not sleep, not one night. Sleep now, for me.\"",
	"From the Beacon of the Oath: \"I swore to keep it, and I kept it. Then they put it out.\"",
	"From the Beacon of Stillness: \"Be still. The fire hears you better.\"",
]
const STANDING := [2, 1, 1, 2]
const SEEDS := [["tuber_seed", 3], ["herb_seed", 2], ["grain_seed", 2]]

var w
## The festival now, or the next one once it is named: {day, town, kind, done: [names], runs: {name: [secs, peer]},
## paid: the games' prize given, over: dusk has come, lanterns: lit tonight}; {} before the first.
var cur := {}
var hist: Array = []      ## festivals held: [{day, town, kind, kept: [names]}], oldest first
var named := {}           ## town -> the world hour of its last Naming Day (children born after are named at the next)
var _told := -1           ## (each pilgrim) the day whose festival this pilgrim was last told of the day before
var _scene: Node3D        ## (each pilgrim) the town dressed for it
var _scene_t := 0.0
var _run := {}            ## (each pilgrim) a run under way: {t, post, posts: [Vector3], fire: Vector3}
var _fed := -1            ## (each pilgrim) the day the Hearth Feast fed this pilgrim
var _lit_here := 0        ## (each pilgrim) lanterns seen go up at the fire today
var _moved := {}          ## (each pilgrim) the keeper brought to the fire: {pid, pos, yaw}, so they go back at dusk


func _init(world) -> void:
	w = world


# ------------------------------------------------------------------ when, and where

## Whether a day is the first of a season (not the very first day of the world).
static func is_turn(d: int) -> bool:
	return d > 1 and WWeather.season_of(d) != WWeather.season_of(d - 1)


static func kind_of(d: int) -> int:
	return WWeather.season_of(d)


static func fest_name(kind: int) -> String:
	return str(FESTS[clampi(kind, 0, FESTS.size() - 1)].name)


static func town_name(k: String) -> String:
	return str(WPlaces.SETTLEMENTS[k].name) if WPlaces.SETTLEMENTS.has(k) else k


## The title of a festival kept: "Lantern Night at The Quiet Kiln".
static func card_of(kind: int, k: String) -> String:
	return "%s at %s" % [FESTS[clampi(kind, 0, FESTS.size() - 1)].card, town_name(k)]


## The towns the fellowship has come to: this pilgrim's own, and any a friend has reached (the host's record).
func known() -> Array:
	var out: Array = []
	for k in WPlaces.SETTLEMENTS:
		if w.visited.has(k) or (w.wanted and bool(w.wanted.towns.get(k, {}).get("reached", false))):
			out.append(k)
	return out


## The town that last kept a festival, or "".
func last_host() -> String:
	if not cur.is_empty():
		return str(cur.town)
	return str(hist.back().town) if not hist.is_empty() else ""


## How many festivals a town has kept.
func held_at(k: String) -> int:
	var n := 0
	for h in hist:
		if str(h.town) == k:
			n += 1
	return n


## (host) Who keeps the festival of day d: a known town with Safe roads, the one that has kept fewest (then by the
## world's seed), never the last one; else the safest known town; none known, Cinderwick (or the next home town).
func choose(d: int, last: String) -> String:
	var ks: Array = known().filter(func(k): return k != last)
	var safe: Array = ks.filter(func(k): return w.town_roads.safety_of(k) >= SAFE_AT)
	var pool: Array = safe
	if pool.is_empty() and not ks.is_empty():
		var best := -1
		for k in ks:
			best = maxi(best, w.town_roads.safety_of(k))
		pool = ks.filter(func(k): return w.town_roads.safety_of(k) == best)
	if pool.is_empty():
		if last != "cinderwick":
			return "cinderwick"
		pool = ["lanternwell"] if WPlaces.SETTLEMENTS.has("lanternwell") else [WPlaces.SETTLEMENTS.keys().filter(func(k): return k != last)[0]]
	var fewest := 1 << 30
	for k in pool:
		fewest = mini(fewest, held_at(k))
	pool = pool.filter(func(k): return held_at(k) == fewest)
	pool.sort()
	return str(pool[absi(hash([int(w.world_seed), d, "festival"])) % pool.size()])


## (host) The festival of day d is named, the old one put in the record, and everyone told.
func plan(d: int) -> void:
	if not Net.authority() or not is_turn(d):
		return
	if not cur.is_empty() and int(cur.day) == d:
		return
	close()
	var last := last_host()
	if not cur.is_empty():
		hist.append(_entry(cur))
	cur = {"day": d, "town": choose(d, last), "kind": kind_of(d), "done": [], "runs": {}, "paid": false, "over": false, "lanterns": 0}
	sync()


## (host) At dawn, before it is told: on the last day of a season, the next festival is named.
func plan_ahead(d: int) -> void:
	if is_turn(d + 1) and (cur.is_empty() or int(cur.day) < d + 1):
		plan(d + 1)
	elif is_turn(d) and (cur.is_empty() or int(cur.day) < d):
		plan(d)


static func _entry(c: Dictionary) -> Dictionary:
	return {"day": int(c.day), "town": str(c.town), "kind": int(c.kind), "kept": (c.get("done", []) as Array).duplicate()}


## (host) Each second: tomorrow's festival named if it is not yet, and today's ended at dusk.
func host_tick(_dt: float) -> void:
	if not Net.authority() or not w.ready_world:
		return
	var d: int = int(w.day)
	if is_turn(d) and (cur.is_empty() or int(cur.day) < d):
		plan(d)   # (a world kept on the day itself, or a festival missed)
	elif is_turn(d + 1) and not w.night and (cur.is_empty() or int(cur.day) < d + 1):
		plan(d + 1)   # (named at dawn, see plan_ahead; this catches a world loaded later that day)
	if not cur.is_empty() and not bool(cur.over) and (int(cur.day) < d or (int(cur.day) == d and w.night and float(w.clock) >= 12.0)):
		close()


## (host) Dusk: the games pay their prize, a Naming Day's children are counted named, and it is over.
func close() -> void:
	if cur.is_empty() or bool(cur.over):
		return
	if int(cur.kind) == 1:
		pay_games()
	if int(cur.kind) == 0 and not (cur.done as Array).is_empty():
		named[str(cur.town)] = w.world_hours()
	cur.over = true
	sync()


func sync() -> void:
	w.shared("_w_fest_all", [to_data()])


## Is the festival on now (its day, by day)?
func active() -> bool:
	return not cur.is_empty() and not bool(cur.over) and int(cur.day) == int(w.day) and not w.night


## Is there a festival tomorrow (named, not yet begun)?
func tomorrow() -> bool:
	return not cur.is_empty() and not bool(cur.over) and int(cur.day) == int(w.day) + 1


## The line added to the season's word the day before: "Cinderwick keeps the Long Day games tomorrow."
func ahead_line(d: int) -> String:
	if cur.is_empty() or int(cur.day) != d + 1:
		return ""
	return "%s keeps %s tomorrow." % [town_name(str(cur.town)), FESTS[int(cur.kind)].the]


## Said at dawn on the day: "Today Cinderwick keeps Lantern Night, until dusk. Light a lantern..."
func today_line() -> String:
	if not active():
		return ""
	return "Today %s keeps %s, until dusk. %s" % [town_name(str(cur.town)), FESTS[int(cur.kind)].the, FESTS[int(cur.kind)].what]


## The one of the town's people who keeps the festival: its elder, else the first of them.
static func giver(k: String) -> String:
	var first := ""
	for pid in WPlaces.PEOPLE:
		var pd: Dictionary = WPlaces.PEOPLE[pid]
		if str(pd.at) != k:
			continue
		if str(pd.get("role", "")) == "elder":
			return pid
		if first == "":
			first = pid
	return first


func centre() -> Vector3:
	return w.gpos(WPlaces.spos(str(cur.town)))


func _me_name() -> String:
	return w.bed_name()


func did(nm: String) -> bool:
	return not cur.is_empty() and nm in (cur.get("done", []) as Array)


## Near enough the festival town to be at it.
func at_it(p: Vector3) -> bool:
	if cur.is_empty():
		return false
	var c := centre()
	return Vector2(p.x, p.z).distance_to(Vector2(c.x, c.z)) < float(WPlaces.SETTLEMENTS[str(cur.town)].radius) + NEAR


# ------------------------------------------------------------------ the games' course

## The four posts round the wall: by the south gate, east, north gate, west.
func posts() -> Array:
	var k := str(cur.town)
	var c := centre()
	var r: float = float(WPlaces.SETTLEMENTS[k].radius) + POST_OUT
	var out: Array = []
	for a in [PI * 0.5, 0.0, -PI * 0.5, PI]:
		var p: Vector3 = c + Vector3(cos(a), 0, sin(a)) * r
		p.y = w.terrain.height_at(p.x, p.z) if w.terrain else c.y
		out.append(p)
	return out


## The course's length about (out, round three quarters, round to a gate and in), and its mark in seconds.
func course_len() -> float:
	var r: float = float(WPlaces.SETTLEMENTS[str(cur.town)].radius) + POST_OUT
	return r * (2.0 + TAU)


func mark_secs() -> int:
	return int(ceil(course_len() / MARK_SPEED))


func perfect_secs() -> int:
	return int(floor(course_len() / PERFECT_SPEED))


# ------------------------------------------------------------------ what a pilgrim says, and does

## What one may say to the festival's keeper: [words, what it does (returns what they answer)].
func talk_options(pid: String) -> Array:
	var out: Array = []
	if not active() or pid != giver(str(cur.town)) or did(_me_name()):
		return out
	match int(cur.kind):
		0:
			if _count(func(id): return _seedy(id)) >= NAMING_BRING:
				out.append(["I bring seed and food for the Naming Day table.", say_naming])
		1:
			if _run.is_empty():
				out.append(["I will run the posts.", say_run])
		2:
			out.append(["I will light a lantern for the dead.", say_lantern])
		3:
			if _count(func(id): return _cooked(id)) >= FEAST_BRING:
				out.append(["I bring food for the Hearth Feast.", say_feast])
	if out.is_empty():
		out.append(["What is the festival today?", func(): return about(pid)])
	return out


## What the keeper says when asked of it: what it is, and what to bring.
func about(pid: String) -> String:
	if not active() or pid != giver(str(cur.town)):
		return ""
	var need: String = ["Two of any seed or food will do.", "", "", "Three cooked dishes: roast, stew, pie, anything hot."][int(cur.kind)]
	if int(cur.kind) == 1 and not _run.is_empty():
		need = "You are running! Go on, the glass is turned."
	return "%s %s" % [FESTS[int(cur.kind)].what, need]


static func _seedy(id: String) -> bool:
	var k := str(Items.info(id).get("kind", ""))
	return k == "seed" or k == "food"


## Cooked: a food that does a body good (not raw meat, eggs or tubers).
static func _cooked(id: String) -> bool:
	var info: Dictionary = Items.info(id)
	return str(info.get("kind", "")) == "food" and (info.has("meal") or float(info.get("heal", 0.0)) >= 10.0)


func _carried(ok: Callable) -> Array:
	var out: Array = []
	for s in w.inv.slots:
		if s != null and ok.call(str(s.id)) and not str(s.id) in out:
			out.append(str(s.id))
	return out


func _count(ok: Callable) -> int:
	var n := 0
	for id in _carried(ok):
		n += int(w.inv.count(id))
	return n


## Takes n of what is carried that fits (cheapest first): the [id, n] taken.
func _take(ok: Callable, n: int) -> Array:
	var ids := _carried(ok)
	ids.sort_custom(func(a, b): return int(Items.info(a).get("value", 0)) < int(Items.info(b).get("value", 0)))
	var taken: Array = []
	for id in ids:
		if n <= 0:
			break
		var t: int = w.inv.take(id, mini(n, int(w.inv.count(id))))
		if t > 0:
			taken.append([id, t])
			n -= t
	return taken


func say_naming() -> String:
	if not active() or int(cur.kind) != 0:
		return ""
	var gift := _take(func(id): return _seedy(id), NAMING_BRING)
	if gift.is_empty():
		return ""
	var k := str(cur.town)
	w.shared("_rq_fest_do", [Net.me(), int(cur.day), 0, gift])
	return naming_words(k)


## The names said aloud: the town's children born since its last Naming Day, or the year's young beasts.
func naming_words(k: String) -> String:
	var since := float(named.get(k, -1.0))
	var ns: Array = w.births.kids_of(k).filter(func(c): return str(c.name) != "" and float(c.born) > since).map(func(c): return str(c.name))
	if not ns.is_empty():
		return "We say their names at the fire, so the dust hears them: %s. Born here, and safe.\n\nYour gift goes on the table. Take seed from ours, and plant it where you sleep." % ", ".join(ns)
	var pool: Array = WBirths.LAND_NAMES.get(w.births.land_of(k), WBirths.LAND_NAMES.ash)
	var a := absi(hash([k, int(cur.day)]))
	return "No child was born here this year. So we name the year's kids and foals instead: %s and %s. And we give thanks we are still here.\n\nYour gift goes on the table. Take seed from ours, and plant it where you sleep." % [pool[a % pool.size()], pool[(a + 3) % pool.size()]]


func say_run() -> String:
	if not active() or int(cur.kind) != 1:
		return ""
	_run = {"t": 0.0, "post": 0, "posts": posts(), "fire": centre()}
	w.shared("_rq_fest_start", [Net.me(), int(cur.day)])   # the host's glass is turned too: it times the run
	w.hud.notify("The glass is turned. Touch the four posts round the wall, then back to the fire. The mark is %d seconds." % mark_secs())
	return "Four posts with rags on them, outside the wall: by the south gate, then east, the north gate, west. Touch each one, then back to the fire.\n\nUnder %d seconds and you are in the running. The glass is turned. Go!" % mark_secs()


func say_lantern() -> String:
	if not active() or int(cur.kind) != 2:
		return ""
	w.shared("_rq_fest_do", [Net.me(), int(cur.day), 2, []])
	var lines: Array = []
	for i in w.lit:
		if int(i) >= 0 and int(i) < DEAD.size():
			lines.append(DEAD[int(i)])
	var head := "You light a lantern for the dead and let it go. It goes up over the fire."
	if lines.is_empty():
		return head + "\n\nThe beacons are all dark, and the dead say nothing yet. Light one, and they will."
	return head + "\n\nThe dead of the beacons speak tonight:\n" + "\n".join(lines)


func say_feast() -> String:
	if not active() or int(cur.kind) != 3:
		return ""
	var dish := _take(func(id): return _cooked(id), FEAST_BRING)
	if dish.is_empty():
		return ""
	w.shared("_rq_fest_do", [Net.me(), int(cur.day), 3, dish])
	return "Put it there, with the rest. Sit down. Eat.\n\nEveryone who walks with you eats at this fire tonight, and sleeps warm after."


# ------------------------------------------------------------------ the host's keeping

## (host) A pilgrim has done the festival's one thing: it is counted, and everyone told. Not now (it is over, or
## they did it already): what they brought goes back to them.
## (Host) When each runner's run began, by the host's clock: {peer: msec}.
var _starts := {}

## (Host) A runner turned the glass: the host starts its own count for them.
func start_run(by: int, d: int) -> void:
	if not cur.is_empty() and int(cur.day) == d and int(cur.kind) == 1 and not bool(cur.over):
		_starts[by] = Time.get_ticks_msec()


func do(by: int, d: int, kind: int, brought: Array, secs := 0.0) -> void:
	var nm: String = w.bed_name(by)
	if cur.is_empty() or int(cur.day) != d or int(cur.kind) != kind or bool(cur.over) or int(w.day) != d or nm in (cur.done as Array):
		if not brought.is_empty():
			Net.call_peer(by, "_w_give", [brought])
		return
	(cur.done as Array).append(nm)
	var extra := {}
	if kind == 2:
		cur.lanterns = int(cur.get("lanterns", 0)) + 1
		extra.towns = known()
		if not str(cur.town) in extra.towns:
			extra.towns.append(str(cur.town))
	if kind == 1:
		# Timed by the host's own glass, from the word the run began to the word it ended, not by the runner's
		# say: a changed copy cannot send a winning time. (The word's way there and back roughly cancels out.)
		var t0 = _starts.get(by)
		_starts.erase(by)
		if t0 == null:
			(cur.done as Array).erase(nm)
			return   # no start was heard (a run begun before a rejoin): not counted, and may be run again
		secs = snappedf(float(Time.get_ticks_msec() - int(t0)) / 1000.0, 0.1)
		cur.runs[nm] = [secs, by]
		extra.secs = secs
	sync()
	w.shared("_w_fest_kept", [by, str(cur.town), kind, extra])
	if kind == 1:
		var everyone: int = Net.players.size() if Net.online else 1
		if (cur.runs as Dictionary).size() >= everyone:
			pay_games()


## (host) The games' prize, once: the best run under the mark wins a fitting (rare on a perfect run).
func pay_games() -> void:
	if cur.is_empty() or int(cur.kind) != 1 or bool(cur.get("paid", false)):
		return
	var best := ""
	var bs := INF
	for nm in cur.runs:
		var r: Array = cur.runs[nm]
		if float(r[0]) <= float(mark_secs()) and float(r[0]) < bs:
			bs = float(r[0])
			best = str(nm)
	if (cur.runs as Dictionary).is_empty():
		return
	cur.paid = true
	var fit := ""
	if best != "":
		fit = "fittings_rare" if bs <= float(perfect_secs()) else "fittings_fine"
		Net.call_peer(int(cur.runs[best][1]), "_w_give", [[[fit, 1]]])
	sync()
	w.shared("_w_fest_won", [best, bs if best != "" else 0.0, fit])


# ------------------------------------------------------------------ everyone

## Everyone: one of the fellowship kept the festival. Standing for the town (or every known town, on Lantern
## Night); the one who did it has the moment; at the Hearth Feast every pilgrim eats.
func on_kept(by: int, k: String, kind: int, extra: Dictionary) -> void:
	var nm: String = w.bed_name(by)
	if not cur.is_empty() and int(cur.day) == int(w.day) and not nm in (cur.done as Array):
		(cur.done as Array).append(nm)
	var towns: Array = extra.get("towns", [k]) if kind == 2 else [k]
	var befores := {}
	for t in towns:
		if not WPlaces.SETTLEMENTS.has(str(t)):
			continue
		befores[str(t)] = int(w.rep.get(str(t), 0))
		w.rep[str(t)] = int(befores[str(t)]) + int(STANDING[kind])
	if Net.dedicated or w.hud == null:
		return
	for t in befores:
		w.town_roads._honour_check(t, int(befores[t]))
	var mine: bool = by == Net.me() or not Net.online
	var tn := town_name(k)
	if mine:
		w.hud.title_card(card_of(kind, k), "Festivals kept: %d" % kept_count())
		w.award("festival")
		w.sfx("choir", -8, null, 1.1)
	match kind:
		0:
			if mine:
				w.give(SEEDS)
				w.hud.notify("You bring your gift to the Naming Day table at %s. Its folk think better of you." % tn)
			else:
				w.hud.notify("%s brings a gift to the Naming Day table at %s." % [nm, tn])
		1:
			var secs := float(extra.get("secs", 0.0))
			if mine:
				w.hud.notify("You ran the posts at %s in %d seconds%s." % [tn, int(secs), ", under the mark" if secs <= mark_secs() else ""])
			else:
				w.hud.notify("%s ran the posts at %s in %d seconds." % [nm, tn, int(secs)])
		2:
			if mine:
				w.hud.notify("Your lantern goes up over %s. Every town you know thinks better of you." % tn)
			else:
				w.hud.notify("%s lights a lantern for the dead at %s." % [nm, tn])
			lantern_up()
		3:
			if mine:
				w.hud.notify("Your dishes go on the feast table at %s. Its folk think better of you." % tn)
			else:
				w.hud.notify("%s brings food to the Hearth Feast at %s. The whole fellowship eats." % [nm, tn])
			feed()
	w.autosave_soon(2.0)


## Everyone: the Hearth Feast feeds this pilgrim (once): the best meal there is, and rested for a day.
func feed() -> void:
	if _fed == int(w.day):
		return
	_fed = int(w.day)
	w._take_meal("feast", Items.info("feast").meal)
	w.rested = maxf(float(w.rested), Wasteland.DAY_SECONDS)
	w.hud.notify("Fed at the Hearth Feast, and rested for a day: more experience and breath.")


## Everyone: the games are done, and the best named.
func on_won(best: String, secs: float, fit: String) -> void:
	if Net.dedicated or w.hud == null or cur.is_empty():
		return
	var tn := town_name(str(cur.town))
	if best == "":
		w.hud.notify("The Long Day games at %s are done. No one beat the mark this year." % tn)
	elif best == _me_name():
		w.hud.notify("The Long Day games at %s are done. You ran best, in %d seconds: %s." % [tn, int(secs), Items.iname(fit)])
	else:
		w.hud.notify("The Long Day games at %s are done. %s ran best, in %d seconds." % [tn, best, int(secs)])


## Everyone: the host's record. A pilgrim who had not heard of tomorrow's festival is told now.
func on_sync(d: Dictionary) -> void:
	if not Net.authority():
		from_data(d)
	if Net.dedicated or w.hud == null or not w.ready_world:
		return
	if tomorrow() and _told != int(cur.day) and not w.night:
		_told = int(cur.day)   # (named after this pilgrim's dawn: told now; else the dawn's word tells it)
		w.hud.notify(ahead_line(int(w.day)))


# ------------------------------------------------------------------ each pilgrim: the town dressed, the run

func local_tick(dt: float) -> void:
	if Net.dedicated or w.player == null or not w.ready_world:
		return
	if not _run.is_empty():
		_run_tick(dt)
	_scene_t -= dt
	if _scene_t > 0.0:
		return
	_scene_t = 0.5
	var me: Vector3 = w.player.global_position
	var want := active() and Vector2(me.x, me.z).distance_to(WPlaces.spos(str(cur.town))) < DRAW_NEAR
	if want and _scene == null:
		_scene = dress()
	elif not want and _scene != null:
		undress(not cur.is_empty() and int(cur.kind) == 2 and int(cur.day) == int(w.day) and w.night)


func _run_tick(dt: float) -> void:
	if not active():
		_run = {}
		return
	_run.t = float(_run.t) + dt
	var me: Vector3 = w.player.global_position
	var i := int(_run.post)
	var ps: Array = _run.posts
	if float(_run.t) > float(mark_secs()) * GIVE_UP:
		_run = {}
		w.hud.notify("You were too long at it. Ask again, and run it from the start.")
		return
	if i < ps.size():
		var p: Vector3 = ps[i]
		if Vector2(me.x, me.z).distance_to(Vector2(p.x, p.z)) < POST_R:
			_run.post = i + 1
			w.sfx("jingle_find", -12, null, 1.0 + i * 0.1)
			w.hud.notify("Post %d of %d. %d seconds." % [i + 1, ps.size(), int(_run.t)] + ("" if i + 1 < ps.size() else " Now back to the fire!"))
	else:
		var f: Vector3 = _run.fire
		if Vector2(me.x, me.z).distance_to(Vector2(f.x, f.z)) < 7.0:
			var secs := snappedf(float(_run.t), 0.1)
			_run = {}
			w.shared("_rq_fest_do", [Net.me(), int(cur.day), 1, [], secs])


## Where a run must go next, for the compass, or null.
func run_target():
	if _run.is_empty():
		return null
	var i := int(_run.post)
	return (_run.posts as Array)[i] if i < (_run.posts as Array).size() else _run.fire


## The town dressed for its festival: posts round the fire with bunting strung between, a bigger fire, its folk
## gathered round, a word over the fire, and for the games the four posts out past the wall. A few draw calls.
func dress() -> Node3D:
	var k := str(cur.town)
	var kind := int(cur.kind)
	var c := centre()
	var n := Node3D.new()
	n.name = "Festival"
	w.add_child(n)
	var rr := RandomNumberGenerator.new()
	rr.seed = hash([k, int(cur.day)])
	var ring := 6.5
	var tops: Array = []
	var pole_tf: Array = []
	for i in 6:
		var a := TAU * i / 6.0 + 0.26
		var p := c + Vector3(cos(a), 0, sin(a)) * ring
		p.y = w.terrain.height_at(p.x, p.z) if w.terrain else c.y
		pole_tf.append(Transform3D(Basis(), p + Vector3(0, 1.6, 0)))
		tops.append(p + Vector3(0, 3.0, 0))
	if kind == 1:
		for p in posts():
			pole_tf.append(Transform3D(Basis(), (p as Vector3) + Vector3(0, 1.6, 0)))
	var pole := CylinderMesh.new()
	pole.top_radius = 0.09
	pole.bottom_radius = 0.12
	pole.height = 3.2
	pole.radial_segments = 6
	_multi(n, pole, pole_tf, w._m.darkwood)
	# Bunting: little flags of the town's ribbon colours along a sagging cord from pole to pole
	var flag := PrismMesh.new()
	flag.size = Vector3(0.34, 0.42, 0.02)
	var flag_tf: Array = []
	var flag_c: Array = []
	var cols := [Color(0.25, 0.4, 0.72), Color(0.9, 0.88, 0.82), Color(0.66, 0.2, 0.16), Color(0.85, 0.7, 0.3)]
	for i in tops.size():
		var a: Vector3 = tops[i]
		var b: Vector3 = tops[(i + 1) % tops.size()]
		var m := 9
		for j in m:
			var t := (j + 0.5) / m
			var p := a.lerp(b, t) + Vector3(0, -0.6 * sin(PI * t), 0)
			var yaw := atan2(b.x - a.x, b.z - a.z) + PI * 0.5
			flag_tf.append(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI), p + Vector3(0, -0.2, 0)))
			flag_c.append(cols[(i + j) % cols.size()])
	if kind == 1:
		for p in posts():
			for j in 3:
				flag_tf.append(Transform3D(Basis(Vector3.RIGHT, PI), (p as Vector3) + Vector3(0.2, 2.9 - j * 0.45, 0)))
				flag_c.append(cols[2])
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.roughness = 0.9
	_multi(n, flag, flag_tf, fm, flag_c)
	# The big fire, on the town's own hearth
	var fire := WFire.make(2.9, true, false, Color(1.0, 0.55, 0.15) if kind != 2 else Color(1.0, 0.7, 0.3))
	fire.position = c + Vector3(0, 0.25, 0)
	n.add_child(fire)
	# A word over the fire, so one coming in knows whom to ask
	var gp := giver(k)
	var lbl := Label3D.new()
	lbl.text = "%s\nSpeak with %s, by the fire" % [FESTS[kind].card, WPlaces.PEOPLE[gp].name if gp != "" else "the town"]
	lbl.font_size = 64
	lbl.pixel_size = 0.008
	lbl.modulate = Color(1.0, 0.86, 0.55)
	lbl.outline_size = 8
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.position = c + Vector3(0, 5.2, 0)
	lbl.visibility_range_end = 90.0
	n.add_child(lbl)
	# The keeper comes to the fire for the day, from their stall, forge or counter, marked over their head
	if gp != "" and keeper_to_fire():
		var kl := Label3D.new()
		kl.text = "Keeps %s" % FESTS[kind].the
		kl.font_size = 48
		kl.pixel_size = 0.006
		kl.modulate = Color(1.0, 0.82, 0.4)
		kl.outline_size = 8
		kl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		kl.no_depth_test = true
		kl.position = keeper_pos() + Vector3(0, 2.75, 0)
		kl.visibility_range_end = 60.0
		n.add_child(kl)
	if kind == 1:
		var ps := posts()
		for i in ps.size():
			var pl := Label3D.new()
			pl.text = str(i + 1)
			pl.font_size = 96
			pl.pixel_size = 0.01
			pl.outline_size = 10
			pl.modulate = Color(1.0, 0.8, 0.5)
			pl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			pl.position = (ps[i] as Vector3) + Vector3(0, 4.0, 0)
			pl.visibility_range_end = 120.0
			n.add_child(pl)
	# The town's folk gathered round it
	for i in 4:
		var f := WTownsfolk.new().setup(w, c, ring - 2.0, hash([k, "fest", i]))
		f.on_talk = folk_line
		n.add_child(f)
		var a := i * TAU / 4.0 + 0.7
		var fp := c + Vector3(cos(a), 0, sin(a)) * (ring - 2.5)
		fp.y = w.terrain.height_at(fp.x, fp.z) if w.terrain else c.y
		f.global_position = fp
	_lit_here = 0
	return n


## Where the keeper stands at the fire: beside it, between the gathered folk, on the side one comes in from.
func keeper_spot() -> Vector3:
	var c := centre()
	var a := PI * 0.5 + TAU / 8.0
	var p := c + Vector3(cos(a), 0, sin(a)) * 4.0
	p.y = w.terrain.height_at(p.x, p.z) if w.terrain else c.y
	return p


## Where the festival's keeper is now (at the fire on the day), or the fire if they are not to be found.
func keeper_pos() -> Vector3:
	var e: Dictionary = w.people.get(giver(str(cur.town)), {}) if not cur.is_empty() else {}
	return e.pos if not e.is_empty() else centre()


## (each pilgrim) The keeper leaves their stall, forge or counter and stands by the fire, turned to the town,
## while the festival is dressed. True if they stand there now.
func keeper_to_fire() -> bool:
	var pid := giver(str(cur.town))
	var e: Dictionary = w.people.get(pid, {})
	if e.is_empty() or not is_instance_valid(e.get("node")):
		return false
	if _moved.get("pid", "") == pid:
		return true
	keeper_home()
	var c := centre()
	var p := keeper_spot()
	_moved = {"pid": pid, "pos": e.pos, "yaw": float(e.yaw)}
	_place_person(pid, p, w.yaw_to(p, c))
	return true


## (each pilgrim) The keeper goes back to their own place.
func keeper_home() -> void:
	if _moved.is_empty():
		return
	var pid := str(_moved.pid)
	if w.people.has(pid) and is_instance_valid(w.people[pid].get("node")):
		_place_person(pid, _moved.pos, float(_moved.yaw))
	_moved = {}


func _place_person(pid: String, p: Vector3, yaw: float) -> void:
	var e: Dictionary = w.people[pid]
	var n: Node3D = e.node
	n.global_position = p
	n.rotation.y = yaw
	e.pos = p
	e.yaw = yaw
	if is_instance_valid(e.get("label")):
		(e.label as Node3D).global_position = p + Vector3(0, 2.25, 0)
	# (a smith's forge stays at the forge: its sound is still while they are away)
	for ch in n.get_children():
		if ch is AudioStreamPlayer3D:
			(ch as AudioStreamPlayer3D).stream_paused = _moved.get("pid", "") == pid and p != _moved.get("pos")


## What the gathered folk say: who keeps it, and where they stand.
func folk_line() -> String:
	if not active():
		return "A good day. Not many of those."
	var gp := giver(str(cur.town))
	var who: String = str(WPlaces.PEOPLE[gp].name) if gp != "" else "the elder"
	if did(_me_name()):
		return "You did your part. Stay by the fire a while."
	match int(cur.kind):
		1:
			return "%s keeps the games. There, by the fire. Ask, and the glass is turned for you." % who
		0:
			return "%s keeps the Naming Day. Bring two of seed or food, and speak with them, there by the fire." % who
		2:
			return "%s has the lanterns. There, by the fire. Light one for yours." % who
		3:
			return "%s keeps the feast. Bring three hot dishes, and speak with them, there by the fire." % who
	return "Speak with %s, by the fire." % who


func _multi(n: Node3D, mesh: Mesh, tfs: Array, m: Material, colors: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = tfs.size()
	for i in tfs.size():
		mm.set_instance_transform(i, tfs[i])
		if not colors.is_empty():
			mm.set_instance_color(i, colors[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = DRAW_NEAR
	n.add_child(mi)
	return mi


## Taken down (at dusk, or when one walks away). On Lantern Night, at dusk, the lanterns all go up first.
func undress(lanterns := false) -> void:
	keeper_home()
	if _scene != null and is_instance_valid(_scene):
		if lanterns:
			_lanterns(centre(), 14 + 6 * int(cur.get("lanterns", 0)), 40.0)
		_scene.queue_free()
	_scene = null


## One lantern going up over the fire (when one is lit, and one sees it).
func lantern_up() -> void:
	if _scene == null or w.player == null or not at_it(w.player.global_position):
		return
	_lit_here += 1
	_lanterns(centre(), 1, 14.0)


## Lanterns rising off the fire: small warm lights drifting up and away, then gone.
func _lanterns(at: Vector3, n: int, secs: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = maxi(1, n)
	p.lifetime = secs * 0.8
	p.one_shot = true
	p.explosiveness = 0.0 if n > 1 else 1.0
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.45)
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(1.0, 0.72, 0.35)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.6, 0.25)
	m.emission_energy_multiplier = 2.0
	m.albedo_texture = Relics._soft_dot()
	p.material_override = m
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 2.0
	p.direction = Vector3.UP
	p.spread = 18.0
	p.gravity = Vector3(0.25, 0.35, 0.1)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.6
	p.position = at + Vector3(0, 2.5, 0)
	w.add_child(p)
	p.emitting = true
	w.get_tree().create_timer(secs, false).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free())


# ------------------------------------------------------------------ shown

## For What Now: the festival today (until done) or tomorrow, as {kind, title, text, at}, or {}.
func goal(_me: Vector3) -> Dictionary:
	if cur.is_empty() or bool(cur.over) or did(_me_name()):
		return {}
	var k := str(cur.town)
	if active():
		var t = run_target()
		if t != null:
			return {"kind": "near", "title": card_of(int(cur.kind), k), "text": "Run! The next post, then back to the fire.", "at": t}
		var gp := giver(k)
		var who := ("Speak with %s at the fire. " % WPlaces.PEOPLE[gp].name) if gp != "" else ""
		return {"kind": "near", "title": card_of(int(cur.kind), k), "text": "Today, until dusk. " + who + str(FESTS[int(cur.kind)].what), "at": keeper_pos()}
	if tomorrow():
		return {"kind": "near", "title": card_of(int(cur.kind), k), "text": "Tomorrow, dawn to dusk. " + str(FESTS[int(cur.kind)].what), "at": centre()}
	return {}


## For the compass and the map: [where, label] of the festival today or tomorrow, and a run's next post.
func marks() -> Array:
	var out: Array = []
	if cur.is_empty() or bool(cur.over) or not (active() or tomorrow()):
		return out
	out.append([centre(), str(FESTS[int(cur.kind)].card)])
	var t = run_target()
	if t != null:
		out.append([t, "Post %d" % (int(_run.post) + 1) if int(_run.post) < 4 else "The fire"])
	return out


## Every festival the fellowship has kept: [{day, town, kind}], oldest first.
func kept() -> Array:
	var out: Array = []
	for h in hist:
		if not (h.kept as Array).is_empty():
			out.append(h)
	if not cur.is_empty() and not (cur.get("done", []) as Array).is_empty():
		out.append(_entry(cur))
	return out


func kept_count() -> int:
	return kept().size()


## For the journal: "Festivals kept: 2 (Naming Day at Cinderwick, The Thaw; ...)", or "".
func journal() -> String:
	var ks := kept()
	if ks.is_empty():
		return ""
	var bits: Array = ks.map(func(h): return "%s, %s" % [card_of(int(h.kind), str(h.town)), WWeather.SEASONS[int(h.kind)].name])
	return "Festivals kept: %d (%s)" % [ks.size(), "; ".join(bits)]


## What the town panel says: the festival on today or tomorrow, and its record. Lines of [text, kind].
func panel_lines(k: String) -> Array:
	var out: Array = []
	if not WPlaces.SETTLEMENTS.has(k):
		return out
	if not cur.is_empty() and str(cur.town) == k and (active() or tomorrow()):
		out.append(["%s: %s, until dusk" % [FESTS[int(cur.kind)].card, "today" if active() else "tomorrow from dawn"], "notice"])
	var rec := record(k)
	if rec != "":
		out.append([rec, "record"])
	return out


## The town's record of the festivals kept there: "Kept here: Naming Day (day 6), Lantern Night (day 16)", or "".
func record(k: String) -> String:
	var ns: Array = kept().filter(func(h): return str(h.town) == k).map(func(h): return "%s (day %d)" % [FESTS[int(h.kind)].card, int(h.day)])
	return "Kept here: " + ", ".join(ns) if not ns.is_empty() else ""


# ------------------------------------------------------------------ kept

func to_data() -> Dictionary:
	return {"cur": cur.duplicate(true), "hist": hist.duplicate(true), "named": named.duplicate()}


func from_data(d) -> void:
	cur = {}
	hist = []
	named = {}
	if not d is Dictionary:
		return
	var c = d.get("cur", {})
	if c is Dictionary and WPlaces.SETTLEMENTS.has(str(c.get("town", ""))):
		var runs := {}
		if c.get("runs") is Dictionary:
			for nm in c.runs:
				if c.runs[nm] is Array and c.runs[nm].size() >= 2:
					runs[str(nm)] = [float(c.runs[nm][0]), int(c.runs[nm][1])]
		cur = {"day": int(c.get("day", 0)), "town": str(c.town), "kind": clampi(int(c.get("kind", 0)), 0, FESTS.size() - 1),
			"done": (c.get("done", []) as Array).map(func(x): return str(x)) if c.get("done") is Array else [], "runs": runs,
			"paid": bool(c.get("paid", false)), "over": bool(c.get("over", false)), "lanterns": int(c.get("lanterns", 0))}
	var h = d.get("hist", [])
	if h is Array:
		for e in h:
			if e is Dictionary and WPlaces.SETTLEMENTS.has(str(e.get("town", ""))):
				hist.append({"day": int(e.get("day", 0)), "town": str(e.town), "kind": clampi(int(e.get("kind", 0)), 0, FESTS.size() - 1),
					"kept": (e.get("kept", []) as Array).map(func(x): return str(x)) if e.get("kept") is Array else []})
	var nd = d.get("named", {})
	if nd is Dictionary:
		for k in nd:
			if WPlaces.SETTLEMENTS.has(str(k)):
				named[str(k)] = float(nd[k])
