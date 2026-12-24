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
var voice_id := ""      ## a voice of their own (set before they are added), in place of a crowd voice: the found (WLost)
var _body: StaticBody3D
var _skip: Array = []    ## what their own rays pass through: their own body
var _probe_t := 0.0     ## until the next look ahead (WSteer)
var _push := Vector3.ZERO   ## a step apart from those too near, looked at with the look ahead
var _cell := Vector2i(1 << 30, 0)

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
	fig = Figure.new().setup(Figure.townsman(who.hash(), w.settlement_at(home) if w.has_method("settlement_at") else ""))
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
	if voice_id == "":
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
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35 * size
	cap.height = 1.7 * size
	cs.shape = cap
	cs.position.y = 0.85 * size
	body.add_child(cs)
	add_child(body)
	w.personal_interactable(body, "Talk", _chat)
	_pick()


func _exit_tree() -> void:
	_leave_cell()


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
	if _smoke_talk():
		return
	var pool: Array = lines if not lines.is_empty() else LINES
	if lines.is_empty() and not crowd.is_empty():
		var own := WChatter.lines_now(crowd, float(w.get("clock") if w.get("clock") != null else 12.0))
		if not own.is_empty():
			pool = own   # what their voice was recorded saying
	var line: String = on_talk.call() if on_talk.is_valid() else pool[_rng.randi() % pool.size()]
	# Now and then the town's folk talk of its children, by name
	if not on_talk.is_valid() and lines.is_empty() and w.get("births") != null and _rng.randf() < 0.35:
		var kl: String = w.births.folk_line(w.settlement_at(home) if w.has_method("settlement_at") else "")
		if kl != "":
			line = kl
	w.hud.notify(line)
	var secs := _voice.say(line, clampf(line.length() / 55.0, 0.5, 2.0))
	fig.talk_t = maxf(secs, 1.5) if _voice.spoken else clampf(line.length() / 15.0, 1.5, 4.0)
	_wait = 3.0
	look_at(Vector3(w.player.global_position.x, global_position.y, w.player.global_position.z), Vector3.UP, true)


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


## Says a line to whoever is near, from their head; a bubble over them if subtitles are on. Returns its length.
func speak(line: String) -> float:
	var secs := _voice.say(line, clampf(line.length() / 55.0, 0.5, 2.2))
	fig.talk_t = maxf(secs, 1.2) if _voice.spoken else clampf(line.length() / 15.0, 1.2, 3.5)
	if Game.get("subtitles"):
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
	for k in 4:
		_pick_once()
		if not is_inside_tree() or WSteer.way_clear(w, global_position, _to, _skip):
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
	# Only those near enough to be seen go about their day
	if w.player == null or global_position.distance_to(w.player.global_position) > 90.0:
		return
	if not calls.is_empty():
		_hawk(delta)
	if _greet_day != int(w.get("day")) and global_position.distance_to(w.player.global_position) < 5.0 and is_friend():
		_greet()
	if _wait > 0.0:
		_wait -= delta
		fig.stride = move_toward(fig.stride, 0.0, delta * 4.0)
		return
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
		if not WSteer.ahead_clear(w, global_position, to, _skip):
			_wait = _rng.randf_range(0.6, 1.6)
			_pick()
			return
	var step := (to.normalized() + _push * 1.5).limit_length(1.0) * _speed * delta
	global_position += step
	global_position.y = _ground_y(global_position)
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta * 6.0))
	fig.stride = move_toward(fig.stride, 1.0, delta * 4.0)
	fig.walk += delta * _speed * 5.5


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
	if not r.is_empty() and r.position.y > g and r.position.y > feet + STEP_UP and not (r.collider as Object).has_meta("floor"):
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
	_bubble = _make_bubble(line)
	_voice.say(line, clampf(line.length() / 55.0, 0.5, 2.0))
	fig.talk_t = 2.5
