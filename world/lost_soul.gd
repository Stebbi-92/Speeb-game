class_name WLost
extends Node3D
## Someone a town's "Finding <name>" work sends the pilgrim after (WQuests._make_offer "find"). They used to sit
## on a crate without moving, and were gone the moment they were spoken to. Now they are alive: sat hunched where
## they hid, they hear the pilgrim come and get up; they talk (WUI.open_meeting), in three short beats, of how they
## came to be there; then they say goodbye and walk off home toward the giver's town, and pass from sight on the
## road. Once the step is passed they are home, near the one who asked (WLost.home_folk), and say so when spoken to.
##
## Each has one of four ways of having been lost, picked by the quest's id: hurt in a fall, hiding from forms, lost
## in the dust, or waiting for someone who went further in. Seen by each pilgrim alone, like the townsfolk; the
## quest moves on for everyone when one of them sends the lost one home.

const SORTS := ["hurt", "hiding", "lost", "waiting"]
const NOTICE := 14.0     ## how near the pilgrim comes before they are heard
const FACE := 18.0       ## how near the pilgrim stays for them to keep turning to face them
const GONE_NEAR := 30.0  ## walking home, they pass from sight once this far off and out of view
const GONE_FAR := 80.0   ## or this far off, in view or not
const GONE_T := 150.0    ## or after this long on the road

## {nm} the lost one, {giver} who asked, {town} the giver's town, {dir} the way to it from here, {other} the one
## a waiting soul waits for. Each beat is [what they say, what may be said back]; the last reply sends them home.
const WORDS := {
	"hurt": {
		"hail": "Who's there? Say something. Forms don't talk.",
		"beats": [
			["Stay there. Let me see you.\n\nYou're breathing. Forms don't breathe like that.", "{giver} sent me. From {town}."],
			["{giver}. {giver} sent somebody.\n\nI went through a floor two nights ago. My ankle's gone the size of a loaf. I couldn't climb out till yesterday, and by then it was dark again.", "Can you walk on it?"],
			["If I go slow. I'll keep to the way you came. It's clear, isn't it? It must be. You're here.", "It's clear. Go home."],
		],
		"bind_ask": "Let me bind it first.",
		"bind": "Tighter. There. That's better than it's been in two days.\n\nI can walk on that. Not fast. But I can walk.",
		"bye": "Tell {giver} I'm coming. Slowly. Tell them to leave the door open.",
		"home": ["Ankle's mending. {giver} won't let me carry a thing.", "Still limping. Still here. That's your doing."],
	},
	"hiding": {
		"hail": "Down. Get down, they'll see you.",
		"beats": [
			["... You're not one of them. You walked straight in. Nobody walks straight in here.", "{giver} sent me. From {town}."],
			["{giver}? Then they didn't give up on me.\n\nForms came up out of the ground the first night. I got behind the wall and stayed there. Every night they walked past. Every night I counted them and kept still.", "They're gone now."],
			["Gone. You say it like it's easy.\n\nI ate the last of the bread yesterday. I'll eat when I'm home.", "Then go home. The way is clear."],
		],
		"bye": "I won't stop till I see the {town} fire.",
		"home": ["I sleep with the lamp lit now. Don't tell anyone.", "You walked straight in. I still think about that."],
	},
	"lost": {
		"hail": "Hello? Is someone there? Please.",
		"beats": [
			["A person. A real one. I'd started talking to the walls.", "{giver} sent me. From {town}."],
			["{giver}.\n\nI came out for scrap and the dust came down. When it lifted, nothing looked like anything. I've walked round this place two days. I was afraid to leave it and be lost somewhere worse.", "{town} lies {dir} of here."],
			["{dir}. I'd have gone the other way. I did, twice.\n\nI'll keep my face to it the whole way. Thank you.", "Go home. Keep to the road."],
		],
		"bye": "{dir}. {dir}. I'll say it all the way home.",
		"home": ["I don't go out when the dust is up. Not now. Not ever.", "Two days walking round one ruin. Don't laugh."],
	},
	"waiting": {
		"hail": "{other}? Is that you?",
		"beats": [
			["No. You're not.\n\nSorry. I thought you were someone.", "{giver} sent me. From {town}."],
			["{giver} sent you. Not {other}.\n\nWe came here together. {other} went down below for the good scrap, two days ago. I said I'd wait. So I waited.", "{giver} is waiting too."],
			["I know. I know.\n\nI'll leave a mark on the wall, so {other} knows I went home. That's what you do. You leave a mark.", "Come on. Go home."],
		],
		"bye": "If you see {other}, tell them I waited.",
		"home": ["I left the mark. Nobody's answered it yet.", "{giver} says I can stop waiting now. I can't."],
	},
}
const HOME_ALL := ["You found me. I won't forget it.", "{giver} hasn't let me out of sight since."]

var w
var qid := ""
var nm := ""
var sort := "hurt"
var fills := {}
var town_pos := Vector3.ZERO
var fig: Figure
var body: StaticBody3D
var beat := 0
var bound := false       ## (hurt) the ankle bound with a bandage: they walk home quicker
var leaving := false
var seen := false
var _sit := 1.0
var _left_t := 0.0
var _look_t := 0.0
var _look_yaw := 0.0
var _rest_yaw := 0.0
var _bubble: Label3D
var _bubble_t := 0.0
var _label: Label3D
var _probe_t := 0.0
var _heading := Vector3.ZERO   ## walking home: the way they go now (round what is in the way, WSteer.detour)
var _round_t := 0.0            ## and how much longer they keep to a way round before trying straight again


## The sort of being lost a quest's lost one has, by its id.
static func sort_of(id: String) -> String:
	return SORTS[absi(id.hash()) % SORTS.size()]


## The words of the quest's lost one, with the names put in: {nm}, {giver}, {town}, {dir}, {other}.
static func fills_for(lvl, q: Dictionary, s: Dictionary, at: Vector3) -> Dictionary:
	var giver := str(q.get("giver", ""))
	var town := str(q.get("at", ""))
	var name := str(s.get("name", "someone"))
	var others: Array = WQuests.LOST.filter(func(n): return n != name)
	var f := {"nm": name, "giver": str(WPlaces.PEOPLE.get(giver, {}).get("name", "your people")),
		"town": str(WPlaces.SETTLEMENTS.get(town, {}).get("name", "home")), "dir": "", "other": others[absi(str(q.get("id", "")).hash()) % others.size()]}
	if WPlaces.SETTLEMENTS.has(town):
		f.dir = WPlaces.dir_word(Vector2(at.x, at.z), WPlaces.spos(town))
	return f


static func fill(t: String, f: Dictionary) -> String:
	for k in f:
		t = t.replace("{%s}" % k, str(f[k]))
	# A direction that starts a sentence is capitalised ("North-east. I'd have gone the other way.")
	var dir := str(f.get("dir", ""))
	if dir != "":
		var up := dir[0].to_upper() + dir.substr(1)
		t = t.replace(". " + dir, ". " + up).replace("\n" + dir, "\n" + up)
	if t.length() > 0:
		t = t[0].to_upper() + t.substr(1)
	return t


func setup(lvl, id: String, at: Vector3, who: String) -> WLost:
	w = lvl
	qid = id
	nm = who
	sort = sort_of(id)
	var q: Dictionary = lvl.quests.quests.get(id, {})
	var s: Dictionary = {}
	for st in q.get("steps", []):
		if str(st.get("t", "")) == "find":
			s = st
	if s.is_empty():
		s = {"name": who}
	fills = fills_for(lvl, q, s, at)
	var town := str(q.get("at", ""))
	if WPlaces.SETTLEMENTS.has(town):
		var tp: Vector2 = WPlaces.spos(town)
		town_pos = Vector3(tp.x, 0, tp.y)
	else:
		town_pos = at + Vector3(200, 0, 0)
	position = at
	_rest_yaw = float(absi(id.hash()) % 628) / 100.0
	rotation.y = _rest_yaw
	return self


func _ready() -> void:
	fig = Figure.new().setup(Figure.townsman(qid.hash(), str(w.quests.quests.get(qid, {}).get("at", ""))))
	fig.arms_forward = false
	fig.sit = 1.0
	fig.position.y = -Figure.SIT_DROP
	add_child(fig)
	# What they carried out, and dropped beside them: a scavenger's bag (and a lamp gone out, for the one in the dust)
	WDress.kp(self, "food", "bag", Vector3(0.7, 0, 0.4), 0.4, 1.6, false, Vector3.ZERO, 120.0)
	_label = Label3D.new()
	_label.text = nm
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.pixel_size = 0.0075
	_label.modulate = Color(0.92, 0.88, 0.78)
	_label.outline_size = 8
	_label.position.y = 1.4
	_label.visibility_range_end = 25.0
	add_child(_label)
	body = StaticBody3D.new()
	body.collision_layer = 1 | 16
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	body.add_child(cs)
	add_child(body)
	w.personal_interactable(body, "Speak with %s" % nm, talk)


func line(t: String) -> String:
	return fill(t, fills)


func words() -> Dictionary:
	return WORDS[sort]


## What they say now, and what may be said back: [say, [[reply, callable], ...]].
func current() -> Array:
	var wd := words()
	var beats: Array = wd["beats"]
	var b: Array = beats[mini(beat, beats.size() - 1)]
	var replies: Array = []
	if beat < beats.size() - 1:
		replies.append([line(b[1]), func(): _next()])
		if sort == "hurt" and beat == 1 and not bound and w.inv.count("bandage") > 0:
			replies.append(["%s (a bandage)" % line(wd["bind_ask"]), func(): _bind()])
	else:
		replies.append([line(b[1]), func(): send_home()])
	return [line(b[0]), replies]


## Spoken to: the meeting opens where it was left off.
func talk() -> void:
	if leaving:
		return
	if not seen:
		seen = true
	_open()


func _open(said := "") -> void:
	var c := current()
	var text: String = said if said != "" else c[0]
	w.ui.open_meeting({"name": nm, "title": "Lost at %s" % _ruin_name(), "who": "lost_" + qid, "say": text, "replies": c[1], "node": self})
	fig.talk_t = clampf(text.length() / 15.0, 1.5, 4.0)


func _ruin_name() -> String:
	var q: Dictionary = w.quests.quests.get(qid, {})
	for st in q.get("steps", []):
		if str(st.get("t", "")) == "find":
			return str(st.get("text", "")).trim_prefix("Find %s at " % nm).trim_suffix(".")
	return "the ruin"


func _next() -> void:
	beat += 1
	_open()


func _bind() -> void:
	if w.inv.count("bandage") <= 0:
		_open()
		return
	w.inv.take("bandage", 1)
	bound = true
	beat += 1
	var c := current()
	_open(line(words()["bind"]) + "\n\n" + str(c[0]))


## The last word said: the panel shuts, the quest moves on (for everyone), and they set off home.
func send_home() -> void:
	w.ui.close_all()
	w.quests.ask_advance(qid)
	leave()


## Off home. Said on every machine once the step has passed (WQuests._place_things), and at once on the one
## that sent them; said twice, the second does nothing.
func leave() -> void:
	if leaving:
		return
	leaving = true
	seen = true
	if is_instance_valid(body):
		body.collision_layer = 0
		body.set_meta("prompt", "")
	if w.player != null and global_position.distance_to(w.player.global_position) < 25.0:
		say(line(words()["bye"]))


func say(t: String) -> void:
	if w.hud:
		w.hud.notify("%s: \"%s\"" % [nm, t])
	if is_instance_valid(_bubble):
		_bubble.queue_free()
	var secs := clampf(t.length() / 15.0, 1.5, 4.0)
	var v: WVoices = null
	if not Net.dedicated:
		v = WVoices.on(self, "lost." + sort, "lost_" + qid)   # from their own head, in the voice of their sort of lost
		secs = maxf(secs, v.say(t))
	fig.talk_t = secs
	if not WVoices.text_over_head(v):
		return   # heard in their own voice: the words are in the notice, not over their head
	_bubble = Label3D.new()
	_bubble.text = t
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 40
	_bubble.pixel_size = 0.005
	_bubble.modulate = Color(1.0, 0.95, 0.8)
	_bubble.outline_size = 8
	_bubble.position = Vector3(0, 2.25, 0)
	_bubble.width = 900
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_bubble)
	_bubble_t = clampf(t.length() / 12.0, 3.0, 7.0)


func _process(delta: float) -> void:
	if w == null or w.player == null or fig == null:
		return
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0 and is_instance_valid(_bubble):
			_bubble.queue_free()
	var me: Vector3 = w.player.global_position
	var d := global_position.distance_to(me)
	if leaving:
		_walk_home(delta, d)
		return
	if d > 90.0:
		return
	if not seen and d < NOTICE:
		seen = true
		say(line(words()["hail"]))
	# Unseen they sit hunched where they hid, and look about now and then; heard, they get up and face whoever came
	_sit = move_toward(_sit, 0.0 if seen else 1.0, delta * 1.2)
	fig.sit = _sit
	fig.position.y = -Figure.SIT_DROP * smoothstep(0.0, 1.0, _sit)
	fig.arms_forward = seen and sort == "hiding" and d > 4.0   # hands up before them, until they see who it is
	if seen and d < FACE:
		var to := me - global_position
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta * 4.0))
	else:
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = randf_range(2.5, 6.0)
			_look_yaw = _rest_yaw + randf_range(-0.9, 0.9)
		rotation.y = lerp_angle(rotation.y, _look_yaw, minf(1.0, delta * 1.5))


func speed() -> float:
	if sort == "hurt":
		return 1.15 if bound else 0.75
	return 1.9 if sort == "hiding" else 1.4


func _walk_home(delta: float, d: float) -> void:
	_left_t += delta
	_sit = move_toward(_sit, 0.0, delta * 1.5)
	fig.sit = _sit
	fig.position.y = -Figure.SIT_DROP * smoothstep(0.0, 1.0, _sit)
	fig.arms_forward = false
	if _left_t > 1.2:   # a moment to get up and say goodbye, then off
		var to := town_pos - global_position
		to.y = 0.0
		_probe_t -= delta
		_round_t -= delta
		if _probe_t <= 0.0 or _heading == Vector3.ZERO:
			# Straight for home when the way is clear; round what stands in it when not
			_probe_t = WSteer.PROBE_EVERY
			var want := to.normalized() if to.length() > 0.01 else Vector3.ZERO
			if _round_t <= 0.0 and WSteer.ahead_clear(w, global_position, want):
				_heading = want
			elif not WSteer.ahead_clear(w, global_position, _heading if _heading != Vector3.ZERO else want):
				_heading = WSteer.detour(w, global_position, want)
				_round_t = 1.5
		if to.length() > 1.0 and _heading != Vector3.ZERO:
			var sp := speed()
			global_position += _heading * sp * delta
			global_position.y = w.terrain.height_at(global_position.x, global_position.z)
			rotation.y = lerp_angle(rotation.y, atan2(_heading.x, _heading.z), minf(1.0, delta * 3.0))
			fig.stride = move_toward(fig.stride, 1.0, delta * 3.0)
			fig.walk += delta * sp * 5.5
		else:
			fig.stride = move_toward(fig.stride, 0.0, delta * 3.0)
			if sort == "hurt" and not bound:
				# A limp: a dip on the bad foot every second step
				fig.position.y = -0.07 * maxf(0.0, sin(fig.walk))
				fig.rotation.z = 0.06 * sin(fig.walk)
	if (d > GONE_NEAR and not _in_view()) or d > GONE_FAR or _left_t > GONE_T:
		queue_free()


func _in_view() -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam != null and cam.is_position_in_frustum(global_position + Vector3(0, 1.0, 0))


# ------------------------------------------------------------------ home again

## Once the step that found them is passed, they are home in the giver's town, near the one who asked, and say
## so when spoken to. The three most lately found in each town.
const HOME_PER_TOWN := 3

static func home_folk(lvl, q: Dictionary) -> Node3D:
	var s: Dictionary = {}
	for st in q.get("steps", []):
		if str(st.get("t", "")) == "find":
			s = st
	var giver := str(q.get("giver", ""))
	var town := str(q.get("at", ""))
	if s.is_empty() or not WPlaces.SETTLEMENTS.has(town):
		return null
	var at := Vector3.ZERO
	if lvl.people.has(giver):
		at = lvl.people[giver].pos
	else:
		var tp: Vector2 = WPlaces.spos(town)
		at = Vector3(tp.x, 0, tp.y)
	var qid := str(q.get("id", ""))
	var rr := RandomNumberGenerator.new()
	rr.seed = qid.hash()
	var a := rr.randf() * TAU
	at += Vector3(cos(a), 0, sin(a)) * rr.randf_range(2.5, 4.5)
	at.y = lvl.terrain.height_at(at.x, at.z)
	var f := fills_for(lvl, q, s, at)
	var tf := WTownsfolk.new().setup(lvl, at, 4.0, qid.hash())
	tf.who = qid   # the look they had out in the waste (Figure.townsman of the quest's id and town)
	var pool: Array = []
	for l in WORDS[sort_of(qid)]["home"] + HOME_ALL:
		pool.append(fill(str(l), f))
	tf.lines = pool
	tf.voice_id = "lost." + sort_of(qid)   # the same voice they spoke in out in the waste
	tf.name = "Found_" + qid
	lvl.add_child(tf)
	tf.global_position = at
	return tf
