class_name WTownsfolk
extends Node3D
## The ordinary people of a settlement: they walk about their business, stop to rest, and mutter a word
## to whoever stops them. Seen by each pilgrim alone; they are the life of the place, not its story.

const LINES := [
	"Mind the well. It's deeper than it looks.", "Salt's dear this week.", "Were you out past the rim? Mad.",
	"Keep your fire fed. A cold camp draws them.", "The roads are safer by day. Mostly.", "Seen my goat? Brown, bad-tempered.",
	"Trader's in. Bring something worth selling.", "My brother went for wood. Two days now.", "Hush. Listen. No. Just the wind.",
	"Cook your meat. Trust me.", "There's work if you ask the right people.", "Another one from the dust. Welcome, I suppose.",
	"Hunting's good past the dunes.", "Don't sleep where you can't see the sky.", "They say the beacons can be lit again.",
]

var w
var home := Vector3.ZERO
var radius := 20.0
var fig: Figure
var who := ""
var lines: Array = []   ## their own words, if they have any; else the town's talk
var on_talk: Callable   ## or someone with more to say: returns the line
var _to := Vector3.ZERO
var _wait := 0.0
var _speed := 1.3
var _voice: WVoices   ## their voice, in their head (WVoices): a recording where there is one, else their murmur
var _rng := RandomNumberGenerator.new()
var smoker := false     ## one who asks a pilgrim for a smoke now and then
var _asked := false     ## has asked, and waits to see
var _smoked_day := -1   ## the day they were given one: they ask once a day at most
var _greet_day := -1    ## the day they last greeted a friend
var size := 1.0         ## a child stands smaller (see WBirths)

## Seen from further than FAR_IN, a townsperson is drawn as their baked body (Figure.baked, its limbs swung by
## folk_far.gdshader, as WCityCrowd's middle crowd): one draw in place of the figure's eight to fourteen. Nearer
## than FAR_OUT the full figure is back (a little nearer, so no one flickers). The day, the walk and the body go on
## the same either way; only the drawing changes.
const FAR_IN := 30.0
const FAR_OUT := 26.0
var _far := false
var _far_mi: MeshInstance3D
var _far_t := 0.0
var _far_pose := Vector4(-1, -1, -1, -1)
static var far_off := false   ## testing aid: always the full figure
var bundle := false     ## carries a newborn in a bundle
var route: Array = []   ## a street to walk (a loop of points), never cutting through what stands beside it (0.41)
var route_i := 0
var route_slack := 1.0  ## how far to either side of the street's middle they wander
var calls: Array = []   ## a hawker's cries, called out to those walking by
var _call_t := 0.0
var _bubble: Label3D
var town := ""          ## the settlement they live in
var crowd := {}         ## their crowd voice of that town (WChatter), {} outside a town that has them
var talking_to = null   ## the townsperson they are talking with (WChatter), or null
var look_fix := {}      ## what their look must be, over the townsman's draw (WResidents: no beard on a woman)
var voice_id := ""      ## a voice of their own (set before they are added), in place of a crowd voice: the found (WLost)
var _body: StaticBody3D
var _skip: Array = []    ## what their own rays pass through: their own body
var _probe_t := 0.0     ## until the next look ahead (WSteer)
var _push := Vector3.ZERO   ## a step apart from those too near, looked at with the look ahead
var _cell := Vector2i(1 << 30, 0)
var book := ""          ## their trade's day (WDayBook.TRADES), or "" to walk about as the folk always have
var post := {}          ## their own place of work (WDayBook.note): where they stand and face, and the way in
var town_c := Vector3.ZERO   ## the town's middle, for the fire and the way round
var at_work := false    ## standing at their place, about their act (not free to stop and chat)
var place := ""         ## where their day has them now (WDayBook.block)
var _act := ""
var _book_t := 0.0      ## until they look at the clock again
var _way: Array = []    ## the points still to walk to reach it
var _probe_way: Array = []   ## whether each of those legs is looked along (not inside a house or through a door)
var _back: Array = []   ## the way back out of where they are (an inn, a house)
var _goal := {}         ## the spot their day has them at: {stand, face}
var _hidden := false    ## indoors, unseen (asleep, or in from the rain)
var _stuck := 0.0
var _leg_t := 0.0       ## how long they have been on this leg of the way
var _leg_routed := false   ## this leg of the way has been found round what stands in the town (WWalkGrid)
var _grid_legs := 0     ## how many of the first points of the way are the grid's turns, put before the leg's end
var _grid := {}         ## their town's walk grid (WWalkGrid), or {} outside a settlement
var _apart_t := 0.0     ## until they next look whether someone stands too near where they stand
var _shuffle := Vector3.ZERO   ## a little way still to step aside, standing
var house := {}         ## their own front door, where the town knows it ({stand, face}): home is in there (WCityCrowd)
var crowd_i := -1       ## their place in the city's crowd (WCityCrowd), while drawn near; -1 for anyone else
var hours := Vector2(-1, -1)   ## the hours they are out of doors at all (WCityCrowd.out_hours), or (-1, -1): their trade's

## Who walks where, by cells of CELL metres, so each finds those near it without searching the scene (WSteer.apart).
const CELL := 16.0
static var _cells := {}

## What a smoker gives back for one: a thing or two, and sometimes a word worth more.
const THANKS := [["shells", 3], ["rounds", 5], ["bandage", 1], ["salt", 4], ["meat", 1], ["cloth", 2], ["coin", 1]]
const TIPS := [
	"Eat cooked. Raw meat makes you slow and sick.", "Light a beacon and the land round it grows quieter.",
	"Crouch and keep still: your aim steadies.", "A camp needs a fire fed through the night. A cold one draws them.",
	"Rain puts out a smoke. Find a roof first.", "The caravans pay best for salt.",
	"Hold your breath behind a scope. Not too long.", "Ruins hold more than dust. Bring light.",
]


func setup(lvl, at: Vector3, r: float, seed: int) -> WTownsfolk:
	w = lvl
	home = at
	radius = r
	who = "folk%d" % seed
	_rng.seed = seed
	_speed = _rng.randf_range(1.0, 1.6)
	smoker = _rng.randf() < 0.3
	add_to_group("townsfolk")
	return self


func _ready() -> void:
	var drawn: Dictionary = Figure.townsman(who.hash(), w.settlement_at(home) if w.has_method("settlement_at") else "")
	drawn.merge(look_fix, true)
	fig = Figure.reused(drawn)   # (theirs again, if they were near before: Figure.put_by)
	fig.arms_forward = bundle
	fig.scale = Vector3.ONE * size
	add_child(fig)
	if bundle:
		# A newborn wrapped in cloth, held before them
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.13
		cm.height = 0.46
		mi.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.8, 0.68)
		m.roughness = 1.0
		mi.material_override = m
		mi.rotation.z = PI / 2
		mi.position = Vector3(0, 1.08, 0.3)
		mi.name = "Bundle"
		add_child(mi)
	if size < 1.0:
		_speed *= 1.15   # children run about
	# A voice of their own town's crowd, for life: a child's for a child, a trader's for a hawker
	town = w.settlement_at(home) if w.has_method("settlement_at") else ""
	var look: Dictionary = Figure.townsman(who.hash(), town)
	if voice_id == "" and crowd.is_empty():   # (one of the written residents comes with their own: WResidents)
		crowd = WChatter.voice_for(town, who.hash(), size < 1.0, not calls.is_empty(), int(look.get("face", 0)) in [2, 3])
	_voice = WVoices.on(fig, voice_id if voice_id != "" else str(crowd.get("id", "")), who)
	if not crowd.is_empty():
		WChatter.ensure(w)
		var cr := WChatter.cries(crowd)
		if not calls.is_empty() and not cr.is_empty():
			calls = cr   # the same cries, now in the voice they were recorded in
	var body := StaticBody3D.new()
	# Solid (layer 1) as the named people are: the pilgrim and the other folk walk round them, not through
	body.collision_layer = 1 | 16
	_body = body
	_skip = [body.get_rid()]
	if town != "" and WPlaces.SETTLEMENTS.has(town) and w.has_method("gpos"):
		_grid = WWalkGrid.of(w, town)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35 * size
	cap.height = 1.7 * size
	cs.shape = cap
	cs.position.y = 0.85 * size
	body.add_child(cs)
	add_child(body)
	w.personal_interactable(body, "Talk", _chat)
	if book != "":
		town_c = home if town_c == Vector3.ZERO else town_c
		_book_t = 0.0
	else:
		_pick()


func _exit_tree() -> void:
	_leave_cell()
	if _follow_t > 0.0:
		_follow_t = 0.0
		following = maxi(0, following - 1)


func _leave_cell() -> void:
	var l: Array = _cells.get(_cell, [])
	l.erase(self)
	if l.is_empty():
		_cells.erase(_cell)


func _enter_cell() -> void:
	var c := Vector2i(floori(global_position.x / CELL), floori(global_position.z / CELL))
	if c == _cell:
		return
	_leave_cell()
	_cell = c
	if not _cells.has(c):
		_cells[c] = []
	_cells[c].append(self)


## Where those near stand: the folk of this cell and the cells about it, and the pilgrims.
func _near_spots() -> Array:
	var out: Array = []
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for f in _cells.get(_cell + Vector2i(dx, dz), []):
				if f != self and is_instance_valid(f):
					out.append(f.global_position)
	if w.has_method("targets"):
		for t in w.targets():
			out.append((t as Node3D).global_position)
	elif w.player != null:
		out.append(w.player.global_position)
	return out


func _chat() -> void:
	if is_instance_valid(_ask_ui) and _ask_ui.id == who:
		return   # (their few words are waiting: interact answers there, and does not stop them again)
	if _smoke_talk():
		return
	if keeps() != "" and w.get("ui") != null and w.ui.has_method("open_shop"):
		_open_shop()
		return
	var line := _line()
	w.hud.notify(line)
	var secs := _voice.say(line, clampf(line.length() / 55.0, 0.5, 2.0))
	fig.talk_t = maxf(secs, 1.5) if _voice.spoken else clampf(line.length() / 15.0, 1.5, 4.0)
	_wait = 3.0
	look_at(Vector3(w.player.global_position.x, global_position.y, w.player.global_position.z), Vector3.UP, true)
	ask(line)


# ------------------------------------------------------------------ a few words more (the roadmap's light prompt)

## Stopped, a townsperson waits a moment for a word more: up to four choices in the hail's box low on the screen
## (WHail; keys 1 to 4, or the d-pad and interact), no panel and nothing stopped. Ask what they are doing (their
## day book), ask the way to one of the town's named people (theirs), ask after the Sweetwater Mariachi (WRoadshow.hint),
## or give them something to eat. What they
## answer follows the town's standing: a town that does not trust the pilgrim says little.
const ASK_SECS := 7.0
static var _ask_ui: WHail
var _given_day := -1

func ask(said: String) -> void:
	if on_talk.is_valid() or w.get("hud") == null or w.get("day_book") == null or town == "" or Net.dedicated:
		return
	if is_instance_valid(_ask_ui):
		_ask_ui.queue_free()
	var ch: Array = [["doing", "What are you doing?", ""]]
	var pid := ask_about()
	if pid != "":
		ch.append(["where:" + pid, "Where's %s?" % str(WPlaces.PEOPLE[pid].name).split(" ")[0], ""])
	if w.get("roadshow") != null and w.roadshow.town_on(int(w.get("day"))) != "":
		ch.append(["band", "Seen the band?", ""])   # (0.51.1: the mariachi are not on the compass; folk say where they are)
	var food: Array = _food_in_pack()
	var why := ""
	if food.is_empty():
		why = "No food in your pack."
	elif int(w.get("day")) == _given_day:
		why = "You've given them something today."
	ch.append(["give", "Give them something to eat.", why])
	_ask_ui = WHail.new()
	_ask_ui.on_pick = _answer
	_ask_ui.setup(null, who, said, _ask_name(), ch, ASK_SECS)
	w.hud.root.add_child(_ask_ui)


## Who they would be asked after: the one of their town a tale now waits on, or else one of its named people
## in turn by the day (and never one of their own; nor a town with none).
func ask_about() -> String:
	var mine: Array = []
	for pid in WPlaces.PEOPLE:
		if str(WPlaces.PEOPLE[pid].get("at", "")) == town and w.people.has(pid):
			mine.append(pid)
	if mine.is_empty():
		return ""
	if w.get("quests") != null:
		for q in w.quests.active():
			var st: Dictionary = w.quests.step_of(q)
			if mine.has(str(st.get("who", ""))):
				return str(st.who)
	mine.sort()
	return mine[posmod(int(w.get("day")) + absi(who.hash()), mine.size())]


func _ask_name() -> String:
	if str(crowd.get("name", "")) != "":
		return str(crowd.name)
	return "A child of %s" % WPlaces.place_name(town) if _is_child() else "One of %s" % WPlaces.place_name(town)


func _food_in_pack() -> Array:
	var out: Array = []
	if w.get("inv") == null:
		return out
	for sl in w.inv.slots:
		if sl != null and str(Items.DB.get(sl.id, {}).get("kind", "")) == "food" and not out.has(sl.id):
			out.append(str(sl.id))
	return out


## Where they are, as they would say it (by the place their day book has them at), and what at.
const PLACE_SAY := {"work": "At my work.", "well": "At the well.", "fire": "By the fire.", "inn": "In the inn.",
	"yard": "Out in the inn yard.", "stall": "At the stalls.", "home": "Going home.", "edge": "Out past the wall.",
	"gate": "Minding the gate.", "craft": "At the pans and the vats.", "about": "Just walking.", "graves": "At the graves.",
	"muster": "To the gate!"}
const ACT_SAY := {"draw": "Drawing water.", "dig": "Digging.", "carry": "Carrying.", "sweep": "Sweeping.", "scrub": "Washing.",
	"hammer": "Smithing.", "stir": "Cooking.", "serve": "Serving.", "tend": "Minding things.", "browse": "Seeing what's for sale.",
	"drink": "Having a drink.", "warm": "Getting warm.", "watch": "Keeping watch.", "pray": "Praying.", "sit": "Resting.",
	"talk": "Talking."}
## A town that does not trust the pilgrim (its standing below nothing) answers short.
const CURT := ["Busy. Move along.", "Why do you want to know?", "Ask someone else."]

func _answer(key: String) -> String:
	if not is_instance_valid(self) or key == "silent":
		return ""
	var cold := int(w.rep.get(town, 0)) < 0 if w.get("rep") != null else false
	var said := ""
	if key == "doing":
		said = CURT[_rng.randi() % CURT.size()] if cold else answer_doing()
	elif key.begins_with("where:"):
		said = CURT[_rng.randi() % CURT.size()] if cold else answer_where(key.substr(6))
	elif key == "band":
		said = CURT[_rng.randi() % CURT.size()] if cold else w.roadshow.hint(town)
	elif key == "give":
		said = _give()
	if said != "":
		_say(said)
	return said


## "What are you doing?": their place and act now, by their day book (and so the same on every machine).
func answer_doing() -> String:
	var t := str(PLACE_SAY.get(place, "Just walking."))
	var a := str(ACT_SAY.get(_act, ""))
	if a != "" and not (place == "gate" and _act == "watch"):
		t += " " + a
	return t


## "Where's Maud?": where the day book has them now, as the journal says it (WDayBook.NAMED_DAYS), or at their
## usual place for one without a day of their own.
func answer_where(pid: String) -> String:
	if not WPlaces.PEOPLE.has(pid):
		return ""
	var nm := str(WPlaces.PEOPLE[pid].name).split(" ")[0]
	var nb: Array = w.day_book.named_block(pid, float(w.clock))
	if nb.is_empty():
		return "%s? At the usual place." % nm
	var ph := str(nb[2])
	return "%s? %s." % [nm, ph.substr(0, 1).to_upper() + ph.substr(1)]


## Given something to eat (once a day): they take it, and remember (a friend in this town, as for a smoke given).
func _give() -> String:
	var food := _food_in_pack()
	if food.is_empty() or int(w.get("day")) == _given_day:
		return ""
	w.inv.take(food[0], 1)
	_given_day = int(w.get("day"))
	w.shared("_w_flag", [friend_flag()])
	return ["Thank you. I won't forget it.", "For me? Thank you.", "That's kind. Truly."][_rng.randi() % 3]


## What they would say now: their own words, their voice's recorded ones for the hour, or the town's talk.
## also: tags their voice's lines may carry besides the hour's and the weather's (a keeper's "stall").
func _line(also: Array = []) -> String:
	var pool: Array = lines if not lines.is_empty() else LINES
	if lines.is_empty() and not crowd.is_empty():
		var own := WChatter.lines_now(crowd, float(w.get("clock") if w.get("clock") != null else 12.0), WResidents.moods(w, town) + also)
		if not own.is_empty():
			pool = own   # what their voice was recorded saying
	# A crowd voice, stopped by the pilgrim, says what fits the moment and them, news first (WChatter.pick_line)
	if lines.is_empty() and not crowd.is_empty() and also.is_empty() and not on_talk.is_valid() and w.get_node_or_null("Chatter") != null:
		var said: String = (w.get_node("Chatter") as WChatter).pick_line(self, true)
		if said != "":
			pool = [said]
	var line: String = on_talk.call() if on_talk.is_valid() else pool[_rng.randi() % pool.size()]
	# Now and then the town's folk talk of its children, by name
	if not on_talk.is_valid() and lines.is_empty() and w.get("births") != null and _rng.randf() < 0.35:
		var kl: String = w.births.folk_line(w.settlement_at(home) if w.has_method("settlement_at") else "")
		if kl != "":
			line = kl
	return line


## What each business's sign sells (WTownKit.SIGN_NAMES' pictures): the stock of that trade (Items.STOCK).
const SIGN_TRADE := {"smith": "smith", "goods": "trader", "bread": "baker", "oil": "oilwright", "healer": "healer"}

## The business they keep while their day has them at it (a smithy's or a stall's sign, as hung over it), or "".
## (Before they first look at the clock, put at their post as the town was raised, they keep it.)
func keeps() -> String:
	if not book in ["smith", "stallkeeper"] or _hidden or post.is_empty():
		return ""
	if place != "work" and not (place == "" and global_position.distance_to(post.stand) < 1.0):
		return ""
	return str(post.get("name", ""))


## What the pilgrim is shown, looking at them: the business they keep, or a word.
func show_prompt() -> void:
	if is_instance_valid(_body):
		_body.set_meta("prompt", "Trade at " + keeps() if keeps() != "" else "Talk")


## Spoken to at their business: a word in their own voice, and its wares to trade (WUI.open_shop). One of the
## written residents is named; a roll keeper is the business's own smith or keeper.
func _open_shop() -> void:
	var nm := keeps()
	var named := has_meta("town_key") and str(crowd.get("name", "")) != ""
	var role: String = "smith" if book == "smith" else SIGN_TRADE.get(str(post.get("pic", "goods")), "trader")
	var trade := "Smith" if book == "smith" else "Keeper"
	var line := _line(["stall"] if book == "stallkeeper" else [])
	_wait = 3.0
	fig.talk_t = clampf(line.length() / 15.0, 1.5, 4.0)
	look_at(Vector3(w.player.global_position.x, global_position.y, w.player.global_position.z), Vector3.UP, true)
	w.ui.open_shop({"name": str(crowd.name) if named else nm, "title": ("%s of %s" % [trade, nm]) if named else "Its %s, %s" % [trade.to_lower(), WPlaces.place_name(town)],
		"who": who, "say": line, "node": fig, "voice": voice_id if voice_id != "" else str(crowd.get("id", ""))},
		{"name": nm, "short": nm, "at": town, "role": role})


## A smoker asks for one, once a day, of a pilgrim who carries some; asked again, they get it and give back.
func _smoke_talk() -> bool:
	if not smoker or on_talk.is_valid() or w.get("inv") == null or int(w.get("day")) == _smoked_day:
		return false
	var has: bool = (w.cig_pick() != "") if w.has_method("cig_pick") else w.inv.count("cigarettes") > 0
	if not _asked:
		if not has:
			return false
		_asked = true
		_say(["Spare a smoke? I'll make it worth your while.", "Got a cigarette? I'll trade you for it.", "You smoke? Spare one and I'll see you right."][_rng.randi() % 3])
		return true
	if not has:
		_asked = false
		return false
	var id: String = w.cig_pick() if w.has_method("cig_pick") else "cigarettes"
	w.inv.take(id, 1)
	_asked = false
	_smoked_day = int(w.get("day"))
	if w.has_method("smoke_log"):
		w.smoke_log("given", id)
	# Remembered: a friend in this town now (the town's traders go a little easier too)
	w.shared("_w_flag", [friend_flag()])
	var t: Array = THANKS[_rng.randi() % THANKS.size()]
	w.inv.add(t[0], t[1])
	var tip: String = "" if _rng.randf() < 0.5 else " " + TIPS[_rng.randi() % TIPS.size()]
	_say("Bless you. Here, take this.%s" % tip)
	w.hud.notify("+%d %s" % [t[1], Items.info(t[0]).get("name", t[0])])
	return true


## Held out a cigarette from the smoke wheel: a smoker takes it gladly (once a day) and gives something
## back; anyone else says no thanks.
func offer_smoke() -> void:
	if not smoker:
		_say(["I don't, thank you. Keep it.", "Never took to them. Kind of you.", "Not for me, friend."][_rng.randi() % 3])
		return
	if int(w.get("day")) == _smoked_day:
		_say("I've had mine today. Save it for the road.")
		return
	_asked = true
	_smoke_talk()


## The world flag that says a pilgrim gave this one a smoke: "smokefriend:<town>:<who>".
func friend_flag() -> String:
	return "smokefriend:%s:%s" % [w.settlement_at(home) if w.has_method("settlement_at") else "", who]


func is_friend() -> bool:
	return w.get("flags") != null and w.flags.has(friend_flag())


const GREET := ["Evening, walker. Thanks again for the smoke.", "Ah, you. Good to see you whole.", "There's my friend with the smokes.",
	"Walk safe. Keep your matches dry."]
const HEARD := ["Heard of a camp out east, past the dead trees. Watch yourself.", "A caravan came through scared. Something on the north road.",
	"Ruins south of here. Folk say there's still a crate or two inside.", "The man in the coat was seen at dusk. He likes a smoke, they say."]


## A townsman you gave a smoke to greets you once a day when you pass, sometimes with news.
func _greet() -> void:
	_greet_day = int(w.get("day"))
	_say(GREET[_rng.randi() % GREET.size()] + ("" if _rng.randf() < 0.6 else " " + HEARD[_rng.randi() % HEARD.size()]))


func _say(line: String) -> void:
	w.hud.notify(line)
	var secs := _voice.say(line, clampf(line.length() / 55.0, 0.5, 2.0))
	fig.talk_t = maxf(secs, 1.5) if _voice.spoken else clampf(line.length() / 15.0, 1.5, 4.0)
	_wait = 3.0
	look_at(Vector3(w.player.global_position.x, global_position.y, w.player.global_position.z), Vector3.UP, true)


## Stops where they stand for a while, facing someone (WChatter).
func hold(at: Vector3, secs: float) -> void:
	_wait = maxf(_wait, secs)
	var to := at - global_position
	to.y = 0.0
	if to.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 0.25)


## Says a line to whoever is near, from their head; a bubble over them with "Words over people's heads" on.
## Returns its length.
func speak(line: String) -> float:
	var secs := _voice.say(line, clampf(line.length() / 55.0, 0.5, 2.2))
	fig.talk_t = maxf(secs, 1.2) if _voice.spoken else clampf(line.length() / 15.0, 1.2, 3.5)
	if Game.get("speech_text") == true:   # talk between two of them: never written over them unless asked for
		if is_instance_valid(_bubble):
			_bubble.queue_free()
		_bubble = _make_bubble(line)
		get_tree().create_timer(maxf(secs, 2.0) + 0.6, false).timeout.connect(_unbubble.bind(line))
	return secs if _voice.spoken else fig.talk_t


func _unbubble(line: String) -> void:
	if is_instance_valid(_bubble) and _bubble.text == line:
		_bubble.queue_free()


func _make_bubble(line: String) -> Label3D:
	var b := Label3D.new()
	b.text = line
	b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	b.font_size = 40
	b.pixel_size = 0.005
	b.modulate = Color(1.0, 0.95, 0.8)
	b.outline_size = 8
	b.position = Vector3(0, 2.25 * size, 0)
	add_child(b)
	return b


func _pick() -> void:
	# A place to go only if the way there is clear and it is open ground; else they stand a moment and choose again
	_probe_t = 0.0   # (and the first step of the new way is looked at before it is taken)
	if not _grid.is_empty() and WWalkGrid.known(_grid, global_position) and not WWalkGrid.open_at(_grid, global_position):
		# Standing in something (put down here before the town's grid knew the ground): out of it first
		var out := WWalkGrid.nearest_open(_grid, global_position, 2.5)
		if out != Vector3.INF:
			_to = out + (out - global_position).normalized() * 0.3   # (a step past the edge)
			_to.y = w.terrain.height_at(_to.x, _to.z)
			_wait = 0.0
			return
	for k in 4:
		_pick_once()
		if not is_inside_tree():
			return
		if not _grid.is_empty() and WWalkGrid.known(_grid, global_position) and WWalkGrid.known(_grid, _to):
			# (the town's grid knows: a lookup, no rays)
			if WWalkGrid.line_open(_grid, global_position, _to):
				return
		elif WSteer.way_clear(w, global_position, _to, _skip):
			return
	_to = global_position
	_wait = _rng.randf_range(1.5, 4.0)


func _pick_once() -> void:
	if not route.is_empty():
		# Along the street a few houses, this way or that; after dusk not far from where they live
		var reach := 1 if bool(w.get("night")) else 3
		route_i = posmod(route_i + _rng.randi_range(-reach, reach), route.size())
		var off := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).limit_length(1.0) * route_slack
		_to = (route[route_i] as Vector3) + off
		_to.y = w.terrain.height_at(_to.x, _to.z)
		return
	var a := _rng.randf() * TAU
	# After dusk the folk draw in about the hearth (0.41)
	var d := _rng.randf_range(2.0, minf(radius, 7.0) if bool(w.get("night")) else radius)
	_to = home + Vector3(cos(a) * d, 0, sin(a) * d)
	_to.y = w.terrain.height_at(_to.x, _to.z)


func _process(delta: float) -> void:
	if away:
		return
	WWalkGrid.pump(w)   # (once a frame, whoever asks first: the town's grid about a pilgrim)
	_far_look(delta)
	# Only those near enough to be seen go about their day
	var off := global_position.distance_to(w.player.global_position) if w.player != null else INF
	if off > 90.0:
		if off > REST_PAST and _far:
			_rest()
		return
	# (0.53) Past a few houses' length, every other frame, for the time of both: the same walk and day, at half the
	# cost (some 80 stood about Saint Hesk's inner ring, 1.4 ms of its frame)
	_owed_dt += delta
	if off > HALF_PAST and (Engine.get_process_frames() + _parity) % 2 == 1:
		return
	delta = _owed_dt
	_owed_dt = 0.0
	if WPerf.on:
		var t0 := Time.get_ticks_usec()
		_live(delta)
		WPerf.took_over("townsfolk", t0, 99.0)
		return
	_live(delta)


const HALF_PAST := 30.0   ## (m) past this from the pilgrim they go about their day every other frame
var _owed_dt := 0.0
var _parity := randi() % 2


## Far from everyone, they and their figure are not stepped at all, only looked at again within the second. (Every town in
## the world has its folk standing from the start: some 270 of them, each with a figure and a voice, were stepped every
## frame wherever one was, near half of what an empty camp's frame cost.)
const REST_PAST := 130.0
static var resting := 0   ## (for the checks)

func _rest() -> void:
	set_process(false)
	fig.set_process(false)
	resting += 1
	get_tree().create_timer(_rng.randf_range(0.5, 0.9)).timeout.connect(_wake)


func _wake() -> void:
	resting -= 1
	fig.set_process(true)
	set_process(true)


## Drawn near or far, by how far the eye is (see FAR_IN), looked at a few times a second; while far, the baked
## body is told how they stand (walking, sat, at what) when that changes.
func _far_look(delta: float) -> void:
	_far_t -= delta
	if _far_t <= 0.0:
		_far_t = _rng.randf_range(0.2, 0.3)
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		var eye: Vector3 = cam.global_position if cam != null else (w.player.global_position if w.player != null else global_position)
		var d := global_position.distance_to(eye)
		var want := not far_off and fig != null and (d > (FAR_OUT if _far else FAR_IN))
		if want != _far:
			_set_far(want)
	if _far:
		var act := fig.act if fig.stride < 0.3 else ""
		var pose := Vector4(1.0 if fig.stride > 0.3 else 0.0, fig.sit, _speed * 5.5, fmod(fig.walk, TAU))
		# (the stride's phase is the shader's own once they walk: only a change of how they stand is sent)
		if not is_equal_approx(pose.x, _far_pose.x) or not is_equal_approx(pose.y, _far_pose.y) or pose.z != _far_pose.z:
			_far_pose = pose
			_far_mi.set_instance_shader_parameter("pose", pose)
			var ar: Array = WCityCrowd.ARM.get(act, [0.0, 0.0, 0.0, 1.0])
			_far_mi.set_instance_shader_parameter("arm", Vector4(ar[0], ar[1], ar[2], ar[3]))


func _set_far(on: bool) -> void:
	if on and _far_mi == null:
		var look: Dictionary = Figure.townsman(who.hash(), w.settlement_at(home) if w.has_method("settlement_at") else "")
		look.merge(look_fix, true)
		_far_mi = MeshInstance3D.new()
		_far_mi.name = "Far"
		_far_mi.mesh = Figure.baked(look)
		_far_mi.material_override = WCityCrowd.far_material()
		_far_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_far_mi.scale = Vector3.ONE * size
		add_child(_far_mi)
	_far = on
	_far_pose = Vector4(-1, -1, -1, -1)
	fig.visible = not on
	if _far_mi != null:
		_far_mi.visible = on


func _live(delta: float) -> void:
	if _clap_to > 0 and _clapping(delta):
		return
	if not calls.is_empty():
		_hawk(delta)
	if _greet_day != int(w.get("day")) and global_position.distance_to(w.player.global_position) < 5.0 and is_friend():
		_greet()
	if _follow(delta):
		return
	if book != "" and _day(delta):
		return
	if fig.sit > 0.0:
		# Up from where their day had them sit before they walk about (they walked about seated: Stefan, 27 December)
		_sit_to(0.0, delta)
		fig.stride = move_toward(fig.stride, 0.0, delta * 4.0)
		return
	if _wait > 0.0:
		_wait -= delta
		fig.stride = move_toward(fig.stride, 0.0, delta * 4.0)
		if _wait > 0.0:
			return
		# (the moment ends: on at once, not a frame stood doing nothing, two while every other frame is skipped)
	var to := _to - global_position
	to.y = 0
	if to.length() < 0.5:
		_wait = _rng.randf_range(2.0, 9.0)
		_pick()
		return
	# Now and then: what is ahead (something put down since, or someone in the way), and who is too near
	_probe_t -= delta
	if _probe_t <= 0.0:
		_probe_t = WSteer.PROBE_EVERY * _rng.randf_range(0.8, 1.2)
		_enter_cell()
		_push = WSteer.apart(global_position, _near_spots())
		# Where the town's grid knows the way is open, a look ahead now and then is enough (for what was put down
		# since); and one stepping out of something they were put down in is not stopped by it
		var gridded := not _grid.is_empty() and WWalkGrid.known(_grid, global_position) and WWalkGrid.known(_grid, _to)
		if gridded:
			_probe_t *= 3.0
		var escaping := gridded and not WWalkGrid.open_at(_grid, global_position)
		if not escaping and not WSteer.ahead_clear(w, global_position, to, _skip):
			_wait = _rng.randf_range(0.6, 1.6)
			_pick()
			return
	var step := (to.normalized() + _push * 1.5 + _give_way(to.normalized())).limit_length(1.0) * _speed * delta
	step = _keep_open(step, to.normalized() * _speed * delta)
	global_position += step
	global_position.y = _ground_y(global_position)
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta * 6.0))
	fig.stride = move_toward(fig.stride, 1.0, delta * 4.0)
	fig.walk += Vector2(step.x, step.z).length() * Figure.WALK_PER_M   # (by the ground covered: held up, it steps short)


## Towns remember (WKnown): where the town trusts the pilgrim, its children now and then follow them about for a while
## by day, and its folk step aside for them in the street.
const FOLLOW_NEAR := 9.0          ## a child this near a trusted pilgrim may fall in behind them
const FOLLOW_SECS := Vector2(25.0, 45.0)
const FOLLOW_BEHIND := 2.4        ## how far behind they keep
const FOLLOW_LOSE := 16.0         ## a pilgrim who runs on further than this has lost them
const FOLLOW_MAX := 2             ## children following at once
const FOLLOW_LINES := ["Can I carry something?", "Where are we going? I'm coming too."]   # (bible: Voices, 13)
const FOLLOW_BYE := ["Bye! I have to go in! Bye!"]
const ASIDE_LINES := ["Make room. Let them by.", "After you. Always after you."]   # (stepping aside, trusted; keeper)
var _aside_day := -1
## Those who follow any pilgrim in town, whatever the town thinks of them, from an hour of the day (the day books:
## Pim "follows the pilgrim if one is in town" in the afternoon): [from hour, the line of their own they say]
const FOLLOWS_ANYONE := {"cinderwick.pim": [13.0, "Where are we going? I’m coming."]}
var _follow_again_ms := 0
const GIVE_WAY_R := 3.2           ## a trusted pilgrim coming at them this near, from ahead: they step aside
static var following := 0         ## children following a pilgrim now (this machine's)
static var followed := 0          ## (for the checks) times a child fell in behind
var _follow_t := 0.0              ## seconds left following (0: not)
var _follow_look := 0.0
var _followed_day := -1
var _follow_side := 0.0           ## which side of behind they keep


## Clapping when the Sweetwater Mariachi finish a song (WRoadshow): after a moment, for a few seconds, where they
## stand or sit. False if they cannot: indoors, away, frightened, following a pilgrim, or their hands already busy.
var _clap_from := 0
var _clap_to := 0
var _clap_rate := 4.0
var _clap_ph := 0.0
static var clapped := 0   ## (for the checks) times anyone began to clap

func clap(delay: float, secs: float) -> bool:
	if away or _hidden or not is_inside_tree() or fig == null or not fig.hands_at.is_empty() or _follow_t > 0.0 \
			or (town != "" and frightened(town)):
		return false
	var now := Time.get_ticks_msec()
	_clap_from = now + int(delay * 1000.0)
	_clap_to = _clap_from + int(secs * 1000.0)
	_clap_rate = _rng.randf_range(3.4, 4.6)
	_clap_ph = _rng.randf() * TAU
	clapped += 1
	return true


func clapping() -> bool:
	var now := Time.get_ticks_msec()
	return _clap_to > 0 and now >= _clap_from and now < _clap_to


func _clapping(delta: float) -> bool:
	var now := Time.get_ticks_msec()
	if now < _clap_from:
		return false
	if now >= _clap_to:
		_clap_to = 0
		fig.hands_at = []
		return false
	fig.stride = move_toward(fig.stride, 0.0, delta * 4.0)
	_clap_ph += delta * _clap_rate * TAU
	var gap := 0.025 + 0.11 * (0.5 + 0.5 * cos(_clap_ph))   # (the hands meet as the phase comes round)
	fig.hands_at = [Vector3(-gap, 1.22, 0.3), Vector3(gap, 1.24, 0.3)]
	return true


func _is_child() -> bool:
	return size < 0.9 or book == "child"


## A child of a town that trusts the pilgrim, out by day and near them, falls in behind them a while, once a day.
## True while following (their day waits).
func _follow(delta: float) -> bool:
	if _follow_t > 0.0:
		return _follow_on(delta)
	if not _is_child() or _hidden or at_work or w.player == null or following >= FOLLOW_MAX:
		return false
	_follow_look -= delta
	if _follow_look > 0.0:
		return false
	_follow_look = _rng.randf_range(1.5, 2.5)
	var anyone: bool = FOLLOWS_ANYONE.has(who) and float(w.get("clock")) >= float(FOLLOWS_ANYONE[who][0])
	if frightened(town) or not _out_by_day():
		return false
	if anyone:
		if Time.get_ticks_msec() < _follow_again_ms:
			return false
	elif _followed_day == int(w.get("day")) or not WKnown.trusted_in(w, town):
		return false
	var p: Vector3 = w.player.global_position
	if global_position.distance_to(p) > FOLLOW_NEAR or w.settlement_at(p) != town or _rng.randf() > 0.5:
		return false
	_followed_day = int(w.get("day"))
	_follow_t = _rng.randf_range(FOLLOW_SECS.x, FOLLOW_SECS.y)
	_follow_side = -1.0 if _rng.randf() < 0.5 else 1.0
	following += 1
	followed += 1
	_way = []
	_probe_way = []
	_goal = {}
	_say(str(FOLLOWS_ANYONE[who][1]) if anyone else FOLLOW_LINES[_rng.randi() % FOLLOW_LINES.size()])
	return true


func _out_by_day() -> bool:
	var c := float(w.get("clock") if w.get("clock") != null else 12.0)
	return c >= 7.0 and c < 18.0 and not bool(w.get("night"))


func _follow_on(delta: float) -> bool:
	var p: Vector3 = w.player.global_position if w.player != null else global_position
	_follow_t -= delta
	var d := Vector2(p.x - global_position.x, p.z - global_position.z)
	if _follow_t <= 0.0 or d.length() > FOLLOW_LOSE or w.settlement_at(p) != town or not _out_by_day() or frightened(town) or not (WKnown.trusted_in(w, town) or FOLLOWS_ANYONE.has(who)):
		_stop_following(d.length() <= FOLLOW_LOSE)
		return false
	if fig.sit > 0.0:
		_sit_to(0.0, delta)
		return true
	fig.act = ""
	# Behind them, a little to one side, from wherever the child is now
	var back := Vector3(global_position.x - p.x, 0, global_position.z - p.z).normalized()
	if back.length() < 0.1:
		back = Vector3(0, 0, 1)
	var side := back.cross(Vector3.UP) * _follow_side * 0.8
	var tgt := p + back * FOLLOW_BEHIND + side
	var to := tgt - global_position
	to.y = 0.0
	if to.length() < 0.4:
		fig.stride = move_toward(fig.stride, 0.0, delta * 4.0)
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.y), minf(1.0, delta * 5.0))
		return true
	var spd := clampf(to.length() * 1.2, _speed, 4.2)   # (they run to keep up)
	var step := to.normalized() * minf(spd * delta, to.length())
	step = _keep_open(step, step)
	global_position += step
	global_position.y = _ground_y(global_position)
	rotation.y = lerp_angle(rotation.y, atan2(step.x, step.z), minf(1.0, delta * 6.0))
	fig.stride = move_toward(fig.stride, 1.0, delta * 4.0)
	fig.walk += Vector2(step.x, step.z).length() * Figure.WALK_PER_M
	return true


func _stop_following(near: bool) -> void:
	_follow_t = 0.0
	_follow_again_ms = Time.get_ticks_msec() + 120000   # (one who follows anyone picks them up again after a while)
	following = maxi(0, following - 1)
	_book_t = 0.0   # (their day, from where they are now)
	if near and _rng.randf() < 0.6:
		speak(FOLLOW_BYE[_rng.randi() % FOLLOW_BYE.size()])


## A step aside for a trusted pilgrim coming at them in the street: a push to the side away from them, or zero.
func _give_way(dir: Vector3) -> Vector3:
	if w.player == null or _is_child() or not WKnown.trusted_in(w, town):
		return Vector3.ZERO
	var off: Vector3 = w.player.global_position - global_position
	off.y = 0.0
	var d := off.length()
	if d > GIVE_WAY_R or d < 0.05 or dir.dot(off / d) < 0.4:
		return Vector3.ZERO
	var side := dir.cross(Vector3.UP)
	if side.dot(off) > 0.0:
		side = -side   # (to the side they are not on)
	if _aside_day != int(w.get("day")) and _rng.randf() < 0.02:
		_aside_day = int(w.get("day"))
		speak(ASIDE_LINES[1 if (keeps() != "" or book in ["stallkeeper", "smith", "innkeeper"]) else 0])
	return side * (1.0 - d / GIVE_WAY_R) * 1.4


## A shot inside the walls (bible: Day books, "What changes their day"; Voices, 13, "Reactions in town"), or at its
## gates (a pilgrim's gun is carried low within: WWasteland.noise): the town's folk run indoors and keep in a while; one or two near cry out as they go, the watch to the one who fired. After,
## one near the pilgrim who fired says so, by how the town stands with them.
const FRIGHT_SECS := 45.0
const SHOT_NEAR := 70.0          ## the folk this near the shot run in
const RUN := 2.3                 ## how much faster they go, running in
const SHOT_CRIES := ["Inside! Get inside!", "Who's shooting? Who's shooting?", "Not in the town! Never in the town!",
	"The children. Where are the children?"]
const SHOT_WATCH := ["Drop it. Now.", "That came from here. Stay where you are."]
const SHOT_CHILD := ["Mum! Mum!"]
const SHOT_AFTER := {"stranger": "You fire in here again, you're out.", "trusted": "What was that? Was it one of them?"}
static var fright := {}          ## town -> the msec until which its folk keep indoors
static var shots_heard := 0      ## (for the checks)


static func frightened(k: String) -> bool:
	return k != "" and fright.has(k) and Time.get_ticks_msec() < int(fright[k])


## (Every machine, WWasteland._w_town_shot) A shot was fired in town k at `at`; mine: by this machine's pilgrim.
static func shot_in(w, k: String, at: Vector3, mine: bool) -> void:
	var was := frightened(k)
	fright[k] = Time.get_ticks_msec() + int(FRIGHT_SECS * 1000.0)
	shots_heard += 1
	if was:
		return
	var cried := 0
	for f in w.get_tree().get_nodes_in_group("townsfolk"):
		if not f is WTownsfolk or f.town != k or f.away:
			continue
		var dd: float = (f.global_position as Vector3).distance_to(at)
		if dd > SHOT_NEAR:
			continue
		f._book_t = 0.0
		if f._follow_t > 0.0:
			f._follow_t = 0.01
		if cried < 2 and not f._hidden and dd < 30.0 and f._rng.randf() < 0.6:
			var pool: Array = SHOT_CHILD if f._is_child() else (SHOT_WATCH if f.book in ["watch", "nightwatch"] and mine else SHOT_CRIES)
			var line: String = pool[f._rng.randi() % pool.size()]
			f.speak(line)
			if cried == 0 and w.get("hud") != null:
				w.hud.notify(line)
			cried += 1
	if mine and w.is_inside_tree():
		w.get_tree().create_timer(FRIGHT_SECS + 2.0, false).timeout.connect(_after_shot.bind(w, k))


## The shot's after: the one nearest the pilgrim who fired, out again, says a word, by the town's standing with them.
static func _after_shot(w, k: String) -> void:
	if frightened(k) or w.player == null or not is_instance_valid(w.player):
		return
	var best: WTownsfolk = null
	var bd := 15.0
	for f in w.get_tree().get_nodes_in_group("townsfolk"):
		if f is WTownsfolk and f.town == k and not f._hidden and not f._is_child():
			var dd: float = (f.global_position as Vector3).distance_to(w.player.global_position)
			if dd < bd:
				bd = dd
				best = f
	if best == null:
		return
	var line: String = SHOT_AFTER.trusted if WKnown.trusted_in(w, k) else (SHOT_AFTER.stranger if int(w.rep.get(k, 0)) <= 0 else "")
	if line != "":
		best._say(line)


## A raid at the wall (bible: Day books, "What changes their day"; Voices, 13): while the night is at a town's wall
## (WTowns.wall_at), its able folk stand just inside the gates, watching out, and its old ones and children go to
## the hall (the inn). One or two cry out as the bell starts; when the wall is quiet one says so.
const HALL := ["child", "elder", "cook", "mourner", "innkeeper"]
const WALL_CRIES := ["To the gate! Bring what you've got!", "Old ones and children to the hall!", "They're at the wall. They're at the wall!",
	"Lamps! Get the lamps up on the wall!"]
const WALL_SMITH := "Here, take this one. It's loaded."
const WALL_ELDER := "Hold the gate. Hold it!"
const WALL_HELD := "That's all of them. I think that's all."


## Where a town's roads are Dangerous (WTownRoads.safety_word), its day closes in (bible: Cinderwick's day book, "The
## town is Unsafe"): the stalls shut at three, and the diggers work only by the south gate (WDayBook.place_spot).
const UNSAFE_SHUT := 15.0

static func unsafe(w, k: String) -> bool:
	return k != "" and w.get("town_roads") != null and WPlaces.SETTLEMENTS.has(k) and WTownRoads.safety_word(w.town_roads.safety_of(k)) == "Dangerous"


static func at_wall(w, k: String) -> bool:
	return k != "" and bool(w.get("night")) and w.get("towns") != null and int(w.towns.wall_at.get(k, -1)) == int(w.nights)


## (Every machine) The bell at town k's wall has started (on) or stopped: its folk look at their day again at once.
static func wall_rung(w, k: String, on: bool) -> void:
	if Net.dedicated or w.player == null:
		return
	var cried := 0
	for f in w.get_tree().get_nodes_in_group("townsfolk"):
		if not f is WTownsfolk or f.town != k or f.away:
			continue
		f._book_t = 0.0
		if f._follow_t > 0.0:
			f._follow_t = 0.01
		if cried >= (2 if on else 1) or (f.global_position as Vector3).distance_to(w.player.global_position) > 30.0 or f._is_child():
			continue
		var line: String = WALL_HELD
		if on:
			line = WALL_SMITH if f.book == "smith" else (WALL_ELDER if f.book == "elder" else WALL_CRIES[f._rng.randi() % WALL_CRIES.size()])
		f.speak(line)
		if cried == 0:
			w.hud.notify(line)
		cried += 1


## Where the feet come down: on a built floor (its slab can stand a metre proud of the land on a slope), or
## anything else up to half a metre above them, as a step; else the land. They used to keep to the land
## alone, and so waded through a base's floor.
const STEP_UP := 0.5
const FLOOR_UP := 1.3

func _ground_y(p: Vector3) -> float:
	var g: float = w.terrain.height_at(p.x, p.z)
	if not is_inside_tree():
		return g
	var feet := maxf(p.y, g)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, feet + FLOOR_UP, p.z), Vector3(p.x, g - 0.5, p.z), 1)
	q.exclude = _skip   # (not their own body, now that it is solid)
	var r := space.intersect_ray(q)
	# (through a doorway and within, a house's own floor is walked onto however high its edge: its plinth has no
	# "floor" mark, its body being the walls' too)
	var indoors := not _way.is_empty() and not _probe_way.is_empty() and not bool(_probe_way[0])
	if not r.is_empty() and r.position.y > g and r.position.y > feet + STEP_UP and not (r.collider as Object).has_meta("floor") \
			and not (indoors and (r.normal as Vector3).y > 0.8):
		# Too high a step, and no floor: look again from a step's height, under it
		q.from = Vector3(p.x, feet + STEP_UP, p.z)
		r = space.intersect_ray(q)
	return r.position.y if not r.is_empty() and r.position.y > g else g


## A hawker's cry, over their head (not in the notices: a market is loud, and you need not read every cry).
func _hawk(delta: float) -> void:
	_call_t -= delta
	if is_instance_valid(_bubble) and _call_t < 6.0:
		_bubble.queue_free()
		_bubble = null
	if _call_t > 0.0 or bool(w.get("night")) or global_position.distance_to(w.player.global_position) > 12.0:
		return
	_call_t = _rng.randf_range(16.0, 26.0)
	var line: String = calls[_rng.randi() % calls.size()]
	if is_instance_valid(_bubble):
		_bubble.queue_free()
	_voice.say(line, clampf(line.length() / 55.0, 0.5, 2.0))
	if WVoices.text_over_head(_voice):   # a hawker's cry heard in their voice needs no words over them
		_bubble = _make_bubble(line)
	fig.talk_t = 2.5


# ------------------------------------------------------------------ hurt in a raid, or dead of it (WWounded)

var away := false   ## not about their day: hurt at the gate tonight (WWounded shows them there), or dead

func go_away() -> void:
	away = true
	visible = false
	_leave_cell()
	_cell = Vector2i(1 << 30, 0)
	if is_instance_valid(_body):
		_body.collision_layer = 0


## Back about their day, from where they were hurt.
func come_back(at: Vector3) -> void:
	away = false
	_hidden = true
	_unhide()
	global_position = at
	_way.clear()
	_probe_way.clear()
	_back = []
	_goal = {}
	place = ""
	_book_t = 0.0
	if book == "":
		_pick()


# ------------------------------------------------------------------ their day (WDayBook)

## Their day, when they have one: the clock read every few seconds, then walked to where it puts them, and
## the act played there. Returns false when the day has them walking about as the folk always have.
func _day(delta: float) -> bool:
	_book_t -= delta
	if _book_t <= 0.0:
		_book_t = _rng.randf_range(2.0, 3.0)
		_replan()
	if _hidden:
		return true
	if not _way.is_empty():
		_walk_way(delta)
		return true
	if place == "about":
		fig.act = _act if _wait > 0.0 else ""
		return false
	# There: face the way the place wants, and be at it
	fig.stride = move_toward(fig.stride, 0.0, delta * 4.0)
	if _wait > 0.0:
		_wait -= delta   # (turned to someone who spoke to them)
		return true
	if not _goal.is_empty():
		rotation.y = lerp_angle(rotation.y, float(_goal.face), minf(1.0, delta * 4.0))
	_stand_apart(delta)
	fig.act = _act
	_sit_to(1.0 if _act == "sit" else 0.0, delta)
	return true


## Standing where their day has them, and someone else stands there too (a crowd at a stall, the ring at the
## fire): a short step aside, now and then looked at, never into what stands there. Not seated.
func _stand_apart(delta: float) -> void:
	if _act == "sit" or fig.sit > 0.01 or place == "work":
		return   # (seated, or at their own post: a keeper behind the counter stays behind it)
	_apart_t -= delta
	if _apart_t <= 0.0:
		_apart_t = _rng.randf_range(0.5, 0.8)
		if not _grid.is_empty() and not _goal.get("indoors", false) and not _goal.get("home", false) \
				and WWalkGrid.known(_grid, global_position) and not WWalkGrid.open_at(_grid, global_position):
			# Standing in something (their place was chosen before the town's grid knew the ground here): off it
			var to := WWalkGrid.nearest_open(_grid, global_position, 2.0)
			if to != Vector3.INF:
				_shuffle = Vector3(to.x - global_position.x, 0, to.z - global_position.z)
				_apart_t = 3.0
				return
		_enter_cell()
		var push := WSteer.apart(global_position, _near_spots(), 0.62)
		if push.length() > 0.05:
			_shuffle = push.normalized() * clampf(push.length(), 0.15, 0.4)
	if _shuffle.length() < 0.01:
		return
	var step := _shuffle.limit_length(delta * 0.7)
	_shuffle -= step
	if not _grid.is_empty() and WWalkGrid.open_at(_grid, global_position) and not WWalkGrid.open_at(_grid, global_position + step.normalized() * minf(0.3, _shuffle.length() + step.length())):
		_shuffle = Vector3.ZERO
		return
	global_position += step
	global_position.y = _ground_y(global_position)


func _sit_to(v: float, delta: float) -> void:
	if fig.sit == v:
		return
	fig.sit = move_toward(fig.sit, v, delta * 1.5)
	fig.position.y = -Figure.SIT_DROP * smoothstep(0.0, 1.0, fig.sit) * size


## Where the clock has them now, and the way there. Far from any pilgrim they are simply there (bible: far folk
## have no body until someone comes near), so a town come upon is already at the hour's work.
func _replan() -> void:
	var kind: String = str(w.weather.kind) if w.get("weather") else "clear"
	var b: Array = w.day_book.block(book, float(w.clock), kind) if hours.x < 0.0 else WCityCrowd.block_of(w, book, float(w.clock), kind, hours, who)
	var nplace: String = b[0]
	_act = b[1]
	if at_wall(w, town):
		# The night at the wall: the able to the gate, the old and the children to the hall (the inn)
		var hall := _is_child() or book in HALL
		nplace = "inn" if hall else "muster"
		_act = "" if hall else "watch"
	elif frightened(town):
		nplace = "home"   # a shot inside the walls: everyone indoors (WTownsfolk.shot_in)
		_act = ""
	elif not WCalendar.change(w, town, book, nplace, _is_child()).is_empty():
		var cb := WCalendar.change(w, town, book, nplace, _is_child())   # the week's market, the Seventh, a funeral
		nplace = cb[0]
		_act = cb[1]
	elif nplace == "work" and book == "stallkeeper" and float(w.clock) >= UNSAFE_SHUT and unsafe(w, town):
		nplace = "inn"   # (the stalls shut at three where the roads are Dangerous: the day books' Fortune)
		_act = "drink"
	if nplace == place and (not _way.is_empty() or not _goal.is_empty() or nplace == "about" or _hidden):
		return
	place = nplace
	show_prompt()
	var goal := _spot_for(nplace)
	var far: bool = w.player == null or global_position.distance_to(w.player.global_position) > 40.0
	at_work = nplace in ["work", "well", "stall"]
	if goal.is_empty():
		# Walking about: out of wherever they were first, then as the folk always have
		_goal = {}
		_set_way(_back.duplicate(), [], far)
		_back = []
		_unhide()
		if far and is_inside_tree():
			global_position = home
		_wait = 0.0
		_pick()
		return
	_goal = goal
	var inway0: Array = goal.get("way", [])
	if _back.is_empty() and global_position.distance_to(goal.stand) < 0.6:
		# Already there (put at their post as the town was raised)
		_way.clear()
		_probe_way.clear()
		for i in range(inway0.size() - 1, -1, -1):
			_back.append(inway0[i])
		_arrive()
		return
	var pts: Array = []
	var probe: Array = []
	for p in _back:   # out of the house or inn they are in
		pts.append(p)
		probe.append(false)
	var inway: Array = goal.get("way", [])
	# Round by the town's middle when the way to the place is not clear
	var first: Vector3 = inway[0] if not inway.is_empty() else goal.stand
	var from: Vector3 = pts[-1] if not pts.is_empty() else global_position
	if is_inside_tree() and first.distance_to(from) > 3.0 and not WSteer.way_clear(w, from, first, _skip):
		var hub := town_c + (first - town_c).normalized() * 5.0
		hub.y = w.terrain.height_at(hub.x, hub.z)
		pts.append(hub)
		probe.append(true)
	for i in inway.size():
		pts.append(inway[i])
		probe.append(i == 0)   # (the first leg is outside; the rest are through the door and within)
	pts.append(goal.stand)
	probe.append(inway.is_empty())
	_back = []
	for i in range(inway.size() - 1, -1, -1):
		_back.append(inway[i])
	_set_way(pts, probe, far)
	if not far:
		_unhide()


func _set_way(pts: Array, probe: Array, far: bool) -> void:
	_way = pts
	_probe_way = probe
	_leg_routed = false
	_grid_legs = 0
	while _probe_way.size() < _way.size():
		_probe_way.append(true)
	_stuck = 0.0
	_leg_t = 0.0
	fig.act = ""
	if far and not _way.is_empty():
		global_position = _way[-1]
		_way.clear()
		_probe_way.clear()
		_arrive()


## The spot for a place in their day: {stand, face, way}, or {} to walk about.
func _spot_for(p: String) -> Dictionary:
	return spot_of(w, town, who, p, global_position, post, town_c, house, home)


## The spot for place p in the day of townsperson `who` of town k, standing now at `from`: {stand, face, way}, or
## {} to walk about. The same for the near figure and for the crowd far off (WCityCrowd), so both stand where the
## other would. post: their place of work, if they have one; house: their own front door, if the town knows it
## ({stand} before it: they go in there at "home"); home: where they live about, to find a door near.
static func spot_of(w, k: String, who: String, p: String, from: Vector3, post: Dictionary, town_c: Vector3,
		house := {}, home := Vector3.ZERO) -> Dictionary:
	var sp := _spot_of(w, k, who, p, from, post, town_c, house, home)
	return sp if p == "work" else open_spot(w, k, sp)   # (a post is stood at as its trade has it)


## A spot out of doors moved off what stands there, to the nearest open ground (WWalkGrid), where the town's grid
## knows the ground: a well's ring, a cart by the road, a house's plinth, a lamp's post. Indoors, a door and a
## place of work are as they are (a post is stood at as its trade has it).
static func open_spot(w, k: String, spot: Dictionary) -> Dictionary:
	if spot.is_empty() or spot.get("indoors", false) or spot.get("home", false) or not spot.has("stand") or k == "" or not WPlaces.SETTLEMENTS.has(k):
		return spot
	var g := WWalkGrid.of(w, k)
	var at: Vector3 = spot.stand
	if not WWalkGrid.known(g, at) or WWalkGrid.open_at(g, at):
		return spot
	var to := WWalkGrid.nearest_open(g, at, 2.5)
	if to == Vector3.INF:
		return spot
	var out := spot.duplicate()
	to.y = w.terrain.height_at(to.x, to.z)
	out.stand = to
	return out


static func _spot_of(w, k: String, who: String, p: String, from: Vector3, post: Dictionary, town_c: Vector3,
		house := {}, home := Vector3.ZERO) -> Dictionary:
	var db = w.day_book
	match p:
		"work":
			return post
		"well":
			var wl: Dictionary = db.nearest(k, "wells", from)
			if wl.is_empty():
				return fire_spot(w, who, town_c)
			var a := float(hash(who) % 628) / 100.0
			var at: Vector3 = (wl.stand as Vector3) + Vector3(cos(a), 0, sin(a)) * 1.85   # (the well's ring and its frame are 2 m across)
			at.y = w.terrain.height_at(at.x, at.z)
			return {"stand": at, "face": atan2((wl.stand as Vector3).x - at.x, (wl.stand as Vector3).z - at.z)}
		"stall":
			var sts: Array = db.spots.get(k, {}).get("stalls", [])
			if sts.is_empty():
				return {}
			var st: Dictionary = sts[posmod(hash(who) + int(w.clock), sts.size())]
			var fr: Vector3 = st.front
			# five places along its front, and a row behind them, so a crowd at a stall stands side by side
			var slot := posmod(hash(who + "stall"), 10)
			var side := float(slot % 5 - 2) * 0.65
			var fwd := Vector3(sin(float(st.face)), 0, cos(float(st.face)))
			var at2 := fr + fwd.cross(Vector3.UP) * side + fwd * (0.7 if slot >= 5 else 0.0)
			at2.y = w.terrain.height_at(at2.x, at2.z)
			return {"stand": at2, "face": float(st.face) + PI}
		"inn", "yard":
			var inn: Dictionary = db.nearest(k, "inns", from)
			if inn.is_empty():
				return fire_spot(w, who, town_c)
			if p == "yard":
				var out: Vector3 = (inn.way as Array)[0]
				# out before the door, not back toward the house it stands before
				var away := Vector3(out.x - (inn.stand as Vector3).x, 0, out.z - (inn.stand as Vector3).z).normalized()
				var a2 := atan2(away.z, away.x) + (float(posmod(hash(who), 1000)) / 1000.0 - 0.5) * 2.6
				var yd := out + Vector3(cos(a2), 0, sin(a2)) * 1.4
				yd.y = w.terrain.height_at(yd.x, yd.z)
				return {"stand": yd, "face": a2 + PI * 0.5}
			var seat: Vector3 = inn.seat
			var j := float(hash(who) % 5 - 2) * 0.6   # (a body's width apart along the tables)
			return {"stand": seat + Vector3(0, 0, 0).lerp((inn.seat_side as Vector3), j), "face": float(inn.seat_face),
				"way": (inn.way as Array).slice(0, 2), "indoors": true}
		"fire":
			return fire_spot(w, who, town_c)
		"home":
			if not house.is_empty():
				return {"stand": house.stand, "face": float(house.get("face", 0.0)), "home": true}
			var d: Array = db.door_near(k, home + Vector3(cos(float(hash(who) % 628) / 100.0), 0, sin(float(hash(who) % 628) / 100.0)) * 12.0)
			if d.is_empty():
				return fire_spot(w, who, town_c)
			return {"stand": d[1], "face": 0.0, "way": [d[0]], "home": true}
	return db.place_spot(k, p, who)   # the places the written residents' days add (gate, edge, craft; muster)


## Where they stand about the town's fire: their own place in the ring round it, facing in.
static func fire_spot(w, who: String, town_c: Vector3) -> Dictionary:
	var a := float(hash(who + "fire") % 628) / 100.0
	var at := town_c + Vector3(cos(a), 0, sin(a)) * (3.0 + float(posmod(hash(who + "ring"), 120)) / 100.0)
	at.y = w.terrain.height_at(at.x, at.z)
	return {"stand": at, "face": atan2(town_c.x - at.x, town_c.z - at.z)}


## Along the way, a leg at a time; looked along outside (round what stands there), not through a doorway.
func _walk_way(delta: float) -> void:
	if fig.sit > 0.0:
		_sit_to(0.0, delta)   # (up before they go: never walked off seated)
		fig.stride = move_toward(fig.stride, 0.0, delta * 4.0)
		return
	var tgt: Vector3 = _way[0]
	var to := tgt - global_position
	to.y = 0.0
	# (a point on the way is reached near enough; the last, where they stand, closely, and so is
	# one before a doorway, so they turn in on the door's line and not across the wall's corner)
	var near := 0.8
	if _way.size() == 1:
		near = 0.35
	elif _probe_way.size() > 1 and not bool(_probe_way[1]):
		near = 0.3
	if to.length() < near:
		_way.pop_front()
		_probe_way.pop_front()
		_stuck = 0.0
		_leg_t = 0.0
		# (the grid's turns and the end they lead to are found already; the next leg after them is not)
		_leg_routed = _grid_legs > 0
		_grid_legs = maxi(0, _grid_legs - 1)
		if _way.is_empty():
			_arrive()
		return
	if not _leg_routed and bool(_probe_way[0]) and not _grid.is_empty() and WWalkGrid.known(_grid, global_position) and WWalkGrid.known(_grid, tgt):
		# An outdoor leg, begun (or the grid has come to know the ground on it since): the way round what stands
		# between, from the town's grid; and where they are to stand at its end is open ground, not a cart's bed
		_leg_routed = true
		if _way.size() == 1 and not WWalkGrid.open_at(_grid, tgt):
			var to2 := WWalkGrid.nearest_open(_grid, tgt, 2.5)
			if to2 != Vector3.INF:
				to2.y = w.terrain.height_at(to2.x, to2.z)
				_way[0] = to2
				tgt = to2
		if _route_leg(tgt):
			return
	var dir := to.normalized()
	_leg_t += delta
	if bool(_probe_way[0]) and (to.length() <= 2.5 or _leg_t > 12.0):
		# Near a door its ramp and sill are no wall; and a leg walked round and round too long is walked straight
		_probe_way[0] = false
	_probe_t -= delta
	if bool(_probe_way[0]) and _probe_t <= 0.0:
		_probe_t = WSteer.PROBE_EVERY * _rng.randf_range(0.8, 1.2) * (3.0 if _leg_routed else 1.0)   # (the grid's way: looked along less)
		_enter_cell()
		_push = WSteer.apart(global_position, _near_spots())
		if not (_leg_routed and not WWalkGrid.open_at(_grid, global_position)) and not WSteer.ahead_clear(w, global_position, to, _skip):
			var d2 := WSteer.detour(w, global_position, to, _skip)
			if d2 == Vector3.ZERO:
				_stuck += WSteer.PROBE_EVERY
			else:
				_push = d2 - dir
	if _stuck > 0.0:
		_stuck += delta
		fig.stride = move_toward(fig.stride, 0.0, delta * 4.0)
		if _stuck > 3.0:
			# Shut in (someone in the way, a cart in the lane): unseen, they find another way; seen, they step on
			# along this leg as it lies (the look ahead is a knee-high ray, and a floor's edge or a step stops it)
			if w.player == null or global_position.distance_to(w.player.global_position) > 18.0:
				global_position = tgt
			elif not _route_leg(tgt, true):
				_probe_way[0] = false
			_stuck = 0.0
		return
	if not bool(_probe_way[0]):
		_push = Vector3.ZERO   # (through a doorway, and within: straight on)
	var push := _push + _give_way(dir)
	if push.dot(dir) < 0.0:
		push -= dir * push.dot(dir)   # a step aside from someone, never one back the way they came
	var spd := _speed * (RUN if frightened(town) or place == "muster" else 1.0)   # (running in, or to the gate)
	var step := (dir + push * 1.2).limit_length(1.0) * minf(spd * delta, to.length())   # (never past the point, at a slow frame)
	if bool(_probe_way[0]) or _leg_routed:
		step = _keep_open(step, dir * minf(_speed * delta, to.length()))
	global_position += step
	global_position.y = _ground_y(global_position)
	rotation.y = lerp_angle(rotation.y, atan2(step.x, step.z), minf(1.0, delta * 6.0))
	fig.stride = move_toward(fig.stride, 1.0, delta * 4.0)
	fig.walk += Vector2(step.x, step.z).length() * Figure.WALK_PER_M


## The leg to tgt walked round what stands in the town (WWalkGrid): its turns put before it on the way, each an
## outdoor leg of its own. False where the grid does not know the ground there, or the straight way is open
## (nothing to add), or no way round is found. `again`: found anew from here (they were shut in on it).
func _route_leg(tgt: Vector3, again := false) -> bool:
	if _grid.is_empty():
		return false
	var pts: Array = WWalkGrid.way(_grid, global_position, tgt)
	if pts.size() < 2:
		return false
	pts.pop_back()   # (tgt is on the way already)
	for i in range(pts.size() - 1, -1, -1):
		_way.push_front(pts[i])
		_probe_way.push_front(true)
	_grid_legs = pts.size()
	_leg_routed = true
	_leg_t = 0.0
	if again:
		_stuck = 0.0
	return true


## A step as it is to be taken, kept off what stands in the town: a step aside (from someone too near) that
## would take them into something is taken straight on instead (the way itself is the grid's, or looked along).
func _keep_open(step: Vector3, straight: Vector3) -> Vector3:
	if _grid.is_empty() or step.length() < 0.0001:
		return step
	var here := global_position
	if not WWalkGrid.open_at(_grid, here):
		return step   # (already on a shut cell: a doorway, a ramp; walked as it lies)
	var ahead := here + step.normalized() * maxf(step.length(), 0.3)
	if WWalkGrid.open_at(_grid, ahead):
		return step
	if straight.length() > 0.0001 and WWalkGrid.open_at(_grid, here + straight.normalized() * maxf(straight.length(), 0.3)):
		return straight
	return step


func _arrive() -> void:
	if _goal.get("home", false):
		_hide()
		return
	if not _goal.is_empty():
		global_position.y = _ground_y(global_position)


## Indoors and unseen; out again when the day calls them.
func _hide() -> void:
	_hidden = true
	visible = false
	fig.act = ""
	if is_instance_valid(_body):
		_body.collision_layer = 0
	_back = []   # (they come out of their own door: it is where they went in)
	if not _goal.is_empty() and _goal.has("way"):
		_back = [_goal.way[0]]


func _unhide() -> void:
	if not _hidden:
		return
	_hidden = false
	visible = true
	if is_instance_valid(_body):
		_body.collision_layer = 1 | 16
