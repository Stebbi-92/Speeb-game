class_name WSpared
extends Node3D
## One of the Hearthless a pilgrim bound and let go (Wasteland._rq_foe_bind) is met again, once: some days later he
## stands by the road with nothing in his hands, and waves. He tells where a band of his old people keeps a camp
## (WHearthless.held), it is marked on everyone's map, and he walks off. He stays an outcast: he will not come in.
##   - the host decides when and where (due, meet), in the place of something else met on the road, by day only, and
##     only with a held camp near enough to tell of;
##   - left alone, he is gone when everyone is far, and waits by another road another day;
##   - what is kept is in the world's flags: "hl_due" (when, his voice, his kind) and "hl_back" (it is done).

const DAYS := 2.0            ## how long after he was let go
const CAMP_FROM := 150.0     ## the camp he tells of is at least this far from him...
const CAMP_TO := 700.0       ## ...and no further than this
const NOTICE := 45.0         ## he waves till someone is this near
const HAIL := 14.0           ## and speaks when they are this near
const GONE := 230.0
const WORDS := {
	"hail": "Don't shoot. You bound my wound once. I walk because of it.",
	"say": ["I can't pay you. I can tell you where not to walk.", "There's a band past the next bend. I used to eat with them."],
	"come_in": "No, I won't come in. No town has a door for me.",
}

static var now: WSpared = null   ## the one waiting just now, on this machine

var w
var camp := Vector3.ZERO
var camp_name := ""
var voice := "road.bandit_1"
var kind := "hl_rifle"
var form: SculptForm
var body: StaticBody3D
var beat := 0
var leaving := false
var _hailed := false
var _alone := 0.0
var _left_t := 0.0
var _way := Vector3.ZERO
var _probe_t := 0.0
var _label: Label3D
var _words: Label3D


# ---------------------------------------------------------------- the host's part

## A man has been let go: when he will be met again, if none has been yet.
static func let_go(w, his_voice: String, his_kind: String) -> void:
	if not w.flags.has("hl_back") and not w.flags.has("hl_due"):
		w.flags["hl_due"] = "%.1f|%s|%s" % [w.world_hours() + DAYS * 24.0, his_voice, his_kind]


## [voice, kind] of one who is due, or [] for none. (One let go before this was kept is due at once.)
static func due(w) -> Array:
	if w.flags.has("hl_back") or is_instance_valid(now):
		return []
	if not w.flags.has("hl_due"):
		return ["road.bandit_1", "hl_rifle"] if int(w.flags.get("hl_spared", 0)) > 0 else []
	var p := str(w.flags["hl_due"]).split("|")
	if p.size() < 3 or w.world_hours() < float(p[0]):
		return []
	return [p[1], p[2] if p[2] in LesserSpeeb.HEARTHLESS else "hl_rifle"]


## The nearest camp of the Hearthless he could tell of from `at`: its landmark, or {}.
static func camp_near(w, at: Vector3) -> Dictionary:
	var best := {}
	var bd := CAMP_TO
	for ru in w.ruins:
		var d := (ru.pos as Vector3).distance_to(at)
		if d > CAMP_FROM and d < bd and WHearthless.held(w, ru):
			bd = d
			best = ru
	return best


## (host) Something is to be met on the road at `at`: whether it is him.
static func meet(w, at: Vector3) -> bool:
	if not Net.authority() or w.night:
		return false
	var who := due(w)
	if who.is_empty():
		return false
	var ru := camp_near(w, at)
	if ru.is_empty():
		return false
	w.shared("_w_spared", [at, who[0], who[1], ru.pos, str(ru.get("name", "the camp"))])
	return true


# ---------------------------------------------------------------- the man himself

func setup(lvl, at: Vector3, his_voice: String, his_kind: String, camp_at: Vector3, camp_is: String) -> WSpared:
	w = lvl
	position = at
	voice = his_voice
	kind = his_kind
	camp = camp_at
	camp_name = camp_is
	return self


func _ready() -> void:
	now = self
	if Net.dedicated:
		return
	form = SculptForm.new()
	add_child(form)
	form.ground_at = w.terrain.height_at
	form.keep_near = true   # (he is seen from as far as his wave is)
	# (without helmet or long gun: those forms are made with the hand that waves closed about a fore-end)
	form.setup("xknife" if kind in ["hl_knife", "hl_spear"] else "xpistol", 1.0)
	form.set_process(false)
	form.disarmed = true
	form.wound_side = 0.0
	form.care = WoundPose.HAIL
	_label = Label3D.new()
	_label.text = "A man you spared"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.pixel_size = 0.0075
	_label.modulate = Color(0.92, 0.88, 0.78)
	_label.outline_size = 8
	_label.position.y = 2.1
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
	w.personal_interactable(body, "Speak with him", talk)


func _exit_tree() -> void:
	if now == self:
		now = null


## What he says now, and what may be said back.
func current() -> Array:
	if beat == 0:
		return [WORDS.say[0], [["Where?", func(): _next()]]]
	if beat == 1:
		return [WORDS.say[1], [["Come in to a fire. There's room.", func(): _next()], ["I'll go carefully.", func(): done()]]]
	return [WORDS.come_in, [["Go well, then.", func(): done()]]]


func talk() -> void:
	if leaving:
		return
	var c := current()
	w.ui.open_meeting({"name": "A man you spared", "title": "Hearthless", "who": voice, "say": c[0], "replies": c[1], "node": self})
	say(c[0], false)


func _next() -> void:
	beat += 1
	talk()


func done() -> void:
	w.ui.close_all()
	w.shared("_rq_spared_heard", [Net.me()])


## He has said it (every machine): off he goes, away from the camp and from everyone.
func leave() -> void:
	if leaving:
		return
	leaving = true
	if form:
		form.care = 0
	if is_instance_valid(body):
		body.collision_layer = 0
		body.set_meta("prompt", "")
	_way = global_position - camp
	_way.y = 0.0
	_way = _way.normalized() if _way.length() > 0.1 else Vector3.BACK


func say(t: String, over_head := true) -> void:
	var v := WVoices.on(self, voice, voice, 1.7)
	v.say(t)
	if is_instance_valid(_words):
		_words.queue_free()
	if not over_head or not WVoices.text_over_head(v):
		return
	_words = Label3D.new()
	_words.text = t
	_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_words.font_size = 40
	_words.pixel_size = 0.005
	_words.modulate = Color(1.0, 0.95, 0.8)
	_words.outline_size = 8
	_words.width = 900
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.position.y = 2.45
	add_child(_words)
	get_tree().create_timer(clampf(t.length() / 12.0, 3.0, 6.0), false).timeout.connect(_words.queue_free)


func _process(delta: float) -> void:
	if Net.authority():
		var near := INF
		for t in w.targets():
			near = minf(near, (t.global_position as Vector3).distance_to(global_position))
		_alone = _alone + delta if near > GONE else 0.0
		if _alone > 15.0:
			w.shared("_w_spared_gone", [])
			return
	if leaving:
		_left_t += delta
	if form == null or w.player == null:
		if _left_t > 60.0:
			queue_free()
		return
	var me: Vector3 = w.player.global_position
	var d := global_position.distance_to(me)
	form.pace = 0.0
	if leaving and _left_t > 1.0:
		_walk(delta)
		if (d > 40.0 and not _in_view()) or d > 110.0 or _left_t > 120.0:
			queue_free()
			return
	elif not leaving:
		form.care = WoundPose.HAIL if d > NOTICE else 0
		if d < 120.0:
			rotation.y = lerp_angle(rotation.y, atan2(me.x - global_position.x, me.z - global_position.z), minf(1.0, delta * 4.0))
		if not _hailed and d < HAIL:
			_hailed = true
			say(WORDS.hail)
	form.tick(delta)


func _walk(delta: float) -> void:
	_probe_t -= delta
	if _probe_t <= 0.0:
		_probe_t = WSteer.PROBE_EVERY
		if not WSteer.ahead_clear(w, global_position, _way):
			_way = WSteer.detour(w, global_position, _way)
	if _way == Vector3.ZERO:
		return
	global_position += _way * 1.5 * delta
	global_position.y = w.terrain.height_at(global_position.x, global_position.z)
	rotation.y = lerp_angle(rotation.y, atan2(_way.x, _way.z), minf(1.0, delta * 3.0))
	form.pace = 1.5


func _in_view() -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.is_position_in_frustum(global_position + Vector3(0, 1.0, 0))
