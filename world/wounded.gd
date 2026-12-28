class_name WWounded
extends Node3D
## One of a town's people hurt while the night was at its wall: they sit or lie where they fell, near the gate,
## and call out now and then for someone with a bandage. A pilgrim can treat them (any node of the group
## "wounded" has wound_kind() and treated(by)), and the town thinks better of the one who does. A pilgrim can
## never hurt them: neither they nor any of the townsfolk have a hurt() for a shot, a blade, a blast or a fire to
## call. Who is hurt, and who dies, is the host's to say; every machine shows the same (WWounded.Raid, kept by
## WTowns; its words go by _w_town, "hurt_...").

const KINDS := ["leg", "bleed", "chest", "arm", "belly", "head"]
const LIES := ["bleed", "belly"]   ## those who lie down with it; the rest sit
const DIE_T := 240.0        ## seconds a heavy bleed may be left before an ordinary person dies of it
const FADING := 0.6         ## past this share of it, they speak of the end
const HEAR := 26.0          ## they call out to a pilgrim this near
const CALL_EVERY := Vector2(11.0, 21.0)
const HOLD := 2.0           ## seconds the key is held to treat them
const UP_T := 1.2           ## seconds to get to their feet at dawn
const LIE_Y := 0.17         ## how high a lying body's middle is off the ground
## What treats each wound, till the pilgrim's own wound care says (WWounds.care_for); a bandage always will.
const CARE := {"leg": ["splint"], "bleed": ["tourniquet", "bandage"], "chest": ["wax_patch"],
	"arm": ["bandage", "splint"], "belly": ["ash_moss", "bandage"], "head": ["bandage"]}
const WHERE := {"leg": "leg", "bleed": "bleeding", "chest": "chest", "arm": "arm", "belly": "belly", "head": "head"}
const WOUNDS := "res://world/wounds.gd"   ## the pilgrim's own wound care, where the game has it

static var _care = null     ## its script, once looked for (false: none)
static var _call_gap := 0   ## no two of them call out at once: the tick the next may

var w
var rec := {}               ## who they are and what is wrong (WWounded.Raid.pick)
var state := "hurt"         ## hurt, treated, dead, up (on their feet again, at dawn)
var t := 0.0                ## seconds since they were hurt
var fig: Figure
var body: StaticBody3D
var last_line := ""         ## what they said last (for the tests)
var _asked := false         ## treated here, and the host not yet heard from
var _lie := 0.0
var _call_t := 0.0
var _first := true
var _bubble: Label3D
var _bubble_t := 0.0
var _up_t := 0.0


## Whether this person may die of a wound: only the nameless folk who walk a town about no work of their own. Not
## one with a name, a post, words of their own, or a child; and not anyone the game is unsure of. p: a
## WTownsfolk, or one of WWounded.Raid's own picks.
static func may_die(p) -> bool:
	if p is WTownsfolk:
		var f: WTownsfolk = p
		return ordinary(f) and f.crowd.get("name", "") == "" and f.who.begins_with("folk") and f.post.is_empty() \
			and f.calls.is_empty() and not str(f.crowd.get("role", "")) in ["healer", "elder", "trader"]
	if p is Dictionary:
		return p.get("plain", false) == true and p.get("child", true) == false
	return false


## Whether a townsperson is one of their town's own people, grown, with no story put on them: only these are hurt.
static func ordinary(f: WTownsfolk) -> bool:
	return f.size >= 1.0 and not f.bundle and not bool(f.crowd.get("child", false)) and f.lines.is_empty() \
		and not f.on_talk.is_valid() and f.voice_id == "" and f.town != "" and not f.crowd.is_empty()


## The things that treat a wound, the best first.
static func care(kind: String) -> Array:
	if _care == null:
		_care = load(WOUNDS) if ResourceLoader.exists(WOUNDS) else false
		if not _care is Script or not (_care as Script).get_script_method_list().any(func(m): return m.name == "care_for"):
			_care = false
	var out: Array = (_care.care_for(kind) as Array).duplicate() if _care is Script else (CARE.get(kind, []) as Array).duplicate()
	if not out.has("bandage"):
		out.append("bandage")
	return out


func setup(lvl, r: Dictionary) -> WWounded:
	w = lvl
	rec = r
	state = str(r.get("state", "hurt"))
	t = float(r.get("t", 0.0))
	name = "Wounded_" + str(r.id).replace(":", "_")
	position = r.pos
	rotation.y = float(r.yaw)
	return self


func _ready() -> void:
	if state == "hurt":
		add_to_group("wounded")
	_lie = 1.0 if lying() else 0.0
	_call_t = randf_range(1.0, 3.0)
	if not Net.dedicated:
		var look: Dictionary = Figure.townsman(str(rec.who).hash(), str(rec.k))
		look.merge(rec.get("look", {}), true)
		fig = Figure.new().setup(look)
		fig.arms_forward = false
		add_child(fig)
		_pose(0.0)
	body = StaticBody3D.new()
	body.collision_layer = 16   # to be looked at and treated; no one walking or fighting there is stopped by them
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 0.5, 1.9) if lying() else Vector3(0.9, 1.1, 1.0)
	cs.shape = box
	cs.position = Vector3(0, box.size.y * 0.5, 0.0 if lying() else 0.15)
	body.add_child(cs)
	add_child(body)
	_prompt()


func lying() -> bool:
	return state == "dead" or (state == "hurt" and LIES.has(str(rec.kind)))


## (group "wounded") What is wrong with them: leg, bleed, chest, arm, belly or head.
func wound_kind() -> String:
	return str(rec.kind)


## (group "wounded") Someone has seen to the wound. by: their id (Net.me()).
func treated(by: int) -> void:
	if state != "hurt" or _asked:
		return
	_asked = true
	get_tree().create_timer(5.0, false).timeout.connect(set.bind("_asked", false))   # (no word from the host: try again)
	w.shared("_w_town", ["hurt_treat", [str(rec.id), by]])


## Treated by the talk key, as WLost's are, while the game has no wound care of its own.
func _prompt() -> void:
	if state != "hurt" or Net.dedicated or not w.has_method("personal_interactable"):
		body.set_meta("prompt", "")
		return
	care(wound_kind())
	if _care is Script:
		return
	w.personal_interactable(body, "Treat them (%s)" % WHERE[wound_kind()], _by_hand, HOLD)


func _by_hand() -> void:
	if state != "hurt" or _asked:
		return
	for id in care(wound_kind()):
		if w.inv.count(id) > 0:
			w.inv.take(id, 1)
			w.sfx("cloth", -6, global_position)
			treated(Net.me())
			return
	w.hud.notify("You need a bandage.")


## The host has said how it went with them (every machine).
func turn(to: String, tell := true) -> void:
	if state == to:
		return
	state = to
	remove_from_group("wounded")
	body.set_meta("prompt", "")
	_unbubble()
	if not tell:
		return
	match to:
		"treated":
			say("after")
			_call_t = INF
		"dead":
			_call_t = INF
			if fig != null:
				fig.talk_t = 0.0


## Says a line of a kind (WVoices.WOUND_KINDS), if they have one and a pilgrim is near.
func say(kind: String) -> void:
	if fig == null or w.player == null or global_position.distance_to(w.player.global_position) > HEAR:
		return
	var line := WVoices.wounded_line(str(rec.voice), kind)
	if line == "":
		return
	last_line = line
	var v := WVoices.on(fig, str(rec.voice), str(rec.who))
	var secs := v.say(line, clampf(line.length() / 40.0, 0.7, 2.6))
	fig.talk_t = maxf(secs, 1.5)
	_call_gap = Time.get_ticks_msec() + int(secs * 1000.0) + 3000
	_unbubble()
	if WVoices.text_over_head(v):
		_bubble = Label3D.new()
		_bubble.text = line
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.font_size = 40
		_bubble.pixel_size = 0.005
		_bubble.modulate = Color(1.0, 0.95, 0.8)
		_bubble.outline_size = 8
		_bubble.position = Vector3(0, 1.1 if lying() else 1.6, 0)
		_bubble.width = 900
		_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(_bubble)
		_bubble_t = clampf(line.length() / 12.0, 3.0, 6.0)


func _unbubble() -> void:
	if is_instance_valid(_bubble):
		_bubble.queue_free()
	_bubble = null


func _process(delta: float) -> void:
	if state == "hurt":
		t += delta
	if fig == null:
		return
	if state == "up":
		_up_t += delta
		if _up_t > UP_T:
			w.towns.hurt.back(self)
			queue_free()
			return
	if _bubble != null:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_unbubble()
	if w.player == null or global_position.distance_to(w.player.global_position) > 90.0:
		return
	_pose(delta)
	if state != "hurt":
		return
	_call_t -= delta
	if _call_t <= 0.0:
		if Time.get_ticks_msec() < _call_gap:
			_call_t = 1.0
			return
		_call_t = randf_range(CALL_EVERY.x, CALL_EVERY.y)
		if _first:
			_first = false
			say(wound_kind())
		elif rec.get("dies", false) and t > DIE_T * FADING:
			say("fading")
		else:
			say("plea" if randf() < 0.4 else wound_kind())


## Lying on their back, sat hunched as a lost one sits (WLost), or getting up.
func _pose(delta: float) -> void:
	_lie = move_toward(_lie, 1.0 if lying() else 0.0, delta * 1.2) if delta > 0.0 else _lie
	var l := smoothstep(0.0, 1.0, _lie)
	fig.sit = 1.0 - l if state != "up" else maxf(0.0, 1.0 - _up_t)
	var sat := smoothstep(0.0, 1.0, fig.sit)
	# Their hands are on it, and come away once it is seen to
	fig.hands_at = Figure.hands_for({"bleed": "leg"}.get(wound_kind(), wound_kind()), fig.sit > 0.5) if state == "hurt" else []
	fig.rotation.x = -PI * 0.5 * l
	fig.position = Vector3(0, lerpf(-Figure.SIT_DROP * sat, LIE_Y, l), 0.85 * l)
	if l < 0.01 and state == "hurt":
		# Bent over it, and rocking a little with each breath
		fig.rotation.x = 0.16 + 0.03 * sin(t * (3.4 if wound_kind() == "chest" else 2.1))


# ------------------------------------------------------------------ the raid's hurt

## Those hurt in the night's raids on the towns, on every machine; the host picks them and keeps their time.
class Raid extends RefCounted:
	const MAX := 3              ## the most hurt in a night at one town...
	const REP_MAX := 3          ## ...and the most standing had for helping them, on top of the wall's own
	const AFTER := Vector2(12.0, 32.0)   ## seconds after a coming reaches for the gate that someone is hurt by it
	const APART := 2.6

	var w
	var hurt := {}              ## id -> WWounded, till dawn
	var missing := {}           ## "<town>:<who>" of those not about their day: hurt tonight, or dead
	var _dead_n := -1           ## how many flags there were when the dead were last looked up
	var _sweep_t := 0.0
	var _dark := {}             ## the dead whose windows have been put out
	var _n := 0
	var _who_heard := {}        ## (testing aid) who last said they saw it

	func _init(world) -> void:
		w = world

	static func key(k: String, who: String) -> String:
		return k + ":" + who

	static func dead_flag(k: String, who: String) -> String:
		return "raid_dead:" + key(k, who)

	func is_missing(k: String, who: String) -> bool:
		return not missing.is_empty() and missing.has(key(k, who))

	# -------------------------------------------------------------- the host

	## A coming has set out for a town's gate. s: the town's night (WTowns._wall).
	func wave(s: Dictionary, gate: Vector3) -> void:
		if not s.has("hurt_max"):
			s["hurt_max"] = randi_range(1, MAX)
			s["hurt_n"] = 0
			s["hurt_kinds"] = KINDS.duplicate()
			(s.hurt_kinds as Array).shuffle()
		s["gate"] = gate
		if int(s.hurt_n) < int(s.hurt_max):
			s["hurt_t"] = randf_range(AFTER.x, AFTER.y)

	## Each second a town's night is on.
	func town_tick(k: String, s: Dictionary, delta: float) -> void:
		if not s.has("hurt_t"):
			return
		s.hurt_t = float(s.hurt_t) - delta
		if float(s.hurt_t) > 0.0:
			return
		s.erase("hurt_t")
		if int(s.hurt_n) >= int(s.hurt_max):
			return
		var r := pick(k, s.gate, str((s.hurt_kinds as Array)[int(s.hurt_n) % KINDS.size()]))
		if r.is_empty():
			return
		s.hurt_n = int(s.hurt_n) + 1
		w.shared("_w_town", ["hurt", [r]])

	## Each second: whoever has bled too long.
	func host_tick() -> void:
		for id in hurt.keys():
			var h = hurt[id]
			if is_instance_valid(h) and h.state == "hurt" and h.rec.get("dies", false) and h.t >= DIE_T:
				w.shared("_w_town", ["hurt_dead", [id]])

	## At dawn everyone still living is on their feet.
	func dawn() -> void:
		if not hurt.is_empty():
			w.shared("_w_town", ["hurt_dawn", []])

	## What a newcomer is to see: everyone hurt tonight, as they are now.
	func now() -> Array:
		var out: Array = []
		for h in hurt.values():
			if is_instance_valid(h):
				var r: Dictionary = h.rec.duplicate()
				r["state"] = h.state
				r["t"] = h.t
				out.append(r)
		return out

	## Someone of the town, and where they fall; {} if there is no one, or nowhere.
	func pick(k: String, gate: Vector3, kind: String) -> Dictionary:
		var who := someone(k)
		if who.is_empty():
			return {}
		var at := spot(k, gate)
		if at == Vector3.INF:
			return {}
		_n += 1
		return {"id": "%s:%d:%d" % [k, int(w.nights), _n], "k": k, "who": who.who, "voice": who.voice, "look": who.look,
			"kind": kind, "pos": at, "yaw": randf() * TAU, "dies": kind == "bleed" and WWounded.may_die(who)}

	## One of the town's grown people: the nameless folk before the named, the watch and the carters before others.
	func someone(k: String) -> Dictionary:
		var best := {}
		var top := -INF
		for p in people(k):
			var sc := randf() * 1.6 + (1.5 if p.plain else 0.0) + (0.8 if p.suits else 0.0)
			if sc > top:
				top = sc
				best = p
		return best

	const SUITS := ["watch", "nightwatch", "carter", "soldier", "porter"]

	## Everyone of a town who could be hurt tonight: {who, voice, look, plain (nameless, no post), suits, child}.
	func people(k: String) -> Array:
		_look_up()
		var out: Array = []
		var seen := {}
		for f in w.get_tree().get_nodes_in_group("townsfolk"):
			if not f is WTownsfolk or f.town != k or f.is_queued_for_deletion() or not WWounded.ordinary(f) or not f.post.is_empty():
				continue   # (one at a post, a counter or a stall, is kept from it)
			seen[f.who] = true
			if not is_missing(k, f.who):
				out.append({"who": f.who, "voice": str(f.crowd.get("id", "")), "look": f.look_fix, "plain": WWounded.may_die(f),
					"suits": SUITS.has(f.book) or SUITS.has(str(f.crowd.get("role", ""))), "child": false})
		# The city's own, most of whom have no body till a pilgrim is by
		var city = w.get("city")
		if city != null and city.crowd != null and city.crowd.k == k:
			for p in city.crowd.roll:
				if seen.has(p.who) or p.trade == "child" or float(p.size) < 1.0 or is_missing(k, p.who):
					continue
				var res: Dictionary = p.res
				var v := res if not res.is_empty() else WChatter.voice_for(k, str(p.who).hash(), false, false,
					int(Figure.townsman(str(p.who).hash(), k).get("face", 0)) in [2, 3])
				if v.is_empty() or bool(v.get("child", false)):
					continue
				var role := str(v.get("role", ""))
				out.append({"who": p.who, "voice": str(v.id), "look": p.look_fix,
					"plain": res.is_empty() and str(p.who).begins_with("folk") and not role in ["healer", "elder", "trader"],
					"suits": SUITS.has(p.book) or SUITS.has(role), "child": false})
		return out

	## Open ground a few steps in from the gate, to the side of the road, in sight of the road: never in a wall.
	func spot(k: String, gate: Vector3) -> Vector3:
		var c: Vector3 = w.gpos(WPlaces.spos(k))
		var into := Vector3(c.x - gate.x, 0, c.z - gate.z).normalized()
		var side := into.cross(Vector3.UP)
		var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.0, 1.2, 2.0)
		q.shape = box
		q.collision_mask = 1
		for i in 40:
			# (further in, and nearer the road, the longer the search)
			var road := gate + into * randf_range(3.0, 9.0 + i * 0.3)
			var p := road + side * (randf_range(1.0, 4.5) if i < 30 else randf_range(0.0, 2.0)) * (1.0 if randf() < 0.5 else -1.0)
			p = w.ground_below(Vector3(p.x, w.terrain.height_at(p.x, p.z) + 1.0, p.z))
			road = w.ground_below(Vector3(road.x, w.terrain.height_at(road.x, road.z) + 1.0, road.z))
			if p.y < WIsles.SEA_Y + 0.5 or absf(p.y - road.y) > 1.5:
				continue
			if hurt.values().any(func(h): return is_instance_valid(h) and h.position.distance_to(p) < APART):
				continue
			q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
			if space.intersect_shape(q, 8).any(func(h): return _solid(h.collider)):
				continue
			var ray := PhysicsRayQueryParameters3D.create(road + Vector3(0, 1.0, 0), p + Vector3(0, 0.8, 0), 1)
			ray.hit_from_inside = true
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or not _solid(hit.collider):
				return p
		return Vector3.INF

	## What stands there for good (not someone walking by, nor the ground).
	func _solid(o) -> bool:
		return not o is CharacterBody3D and not (o is Node and (o.get_parent() is WTownsfolk or o.has_meta("floor")))

	# -------------------------------------------------------------- every machine

	func on_shared(op: String, args: Array) -> void:
		match op:
			"hurt":
				_fell(args[0])
				if near(str(args[0].k)):
					w.hud.notify("Someone is hurt near the gate.")
			"hurt_all":
				for r in args[0]:
					_fell(r)
			"hurt_treat":
				var h = hurt.get(str(args[0]))
				if is_instance_valid(h) and h.state == "hurt":
					h.turn("treated")
					_helped(str(h.rec.k), int(args[1]))
			"hurt_helped":
				if int(args[0]) == Net.me() and not Net.dedicated:
					w.hud.notify("You helped them. %s thinks better of you." % WPlaces.SETTLEMENTS[str(args[1])].name)
			"hurt_dead":
				var h = hurt.get(str(args[0]))
				if is_instance_valid(h) and h.state == "hurt":
					h.turn("dead")
					w._w_flag(dead_flag(str(h.rec.k), str(h.rec.who)))
					WNews.note(w, "dead", str(h.rec.k))
					if near(str(h.rec.k)):
						w.hud.notify("One of %s's people bled to death." % WPlaces.SETTLEMENTS[str(h.rec.k)].name)
			"hurt_dawn":
				for h in hurt.values():
					if is_instance_valid(h):
						_rise(h)
				hurt.clear()
				missing.clear()
				_dead_n = -1
				_look_up()

	## Whether this pilgrim is in a town, or by it.
	func near(k: String) -> bool:
		return not Net.dedicated and w.player != null and w.settlement_at(w.player.global_position, w.TOWN_SAFE + 40.0) == k

	func _fell(r: Dictionary) -> void:
		var id := str(r.get("id", ""))
		if id == "" or hurt.has(id) or not WPlaces.SETTLEMENTS.has(str(r.get("k", ""))) or not KINDS.has(str(r.get("kind", ""))):
			return
		var h := WWounded.new().setup(w, r)
		hurt[id] = h
		w.add_child(h)
		missing[key(str(r.k), str(r.who))] = true
		_sweep()
		if h.state == "hurt" and not Net.dedicated:
			w.get_tree().create_timer(randf_range(1.5, 3.0), false).timeout.connect(_seen.bind(id))

	## Someone by them saw it, and says so: one of the folk out of doors, or another of the hurt.
	func _seen(id: String) -> void:
		var h = hurt.get(id)
		if not is_instance_valid(h) or h.state != "hurt" or w.player == null or h.global_position.distance_to(w.player.global_position) > HEAR:
			return
		var best: Node3D = null
		var bd := 22.0
		for f in w.get_tree().get_nodes_in_group("townsfolk") + hurt.values():
			if not is_instance_valid(f) or f == h or not f.visible or (f is WWounded and f.state == "dead") or (f is WTownsfolk and f.crowd.is_empty()):
				continue
			var d: float = f.global_position.distance_to(h.global_position)
			if d < bd:
				bd = d
				best = f
		if best is WWounded:
			best.say("witness")
		elif best is WTownsfolk:
			var line := WVoices.wounded_line(str(best.crowd.get("id", "")), "witness")
			if line != "":
				WWounded._call_gap = Time.get_ticks_msec() + int(best.speak(line) * 1000.0) + 1000
		_who_heard = {"by": best}

	## (the host) A standing for the one who helped, to so many a night. Kept in the save as the night and the
	## count, so the same night loaded again gives no more.
	func _helped(k: String, by: int) -> void:
		if not Net.authority():
			return
		var f := "raid_helped:" + k
		var had: int = int(w.flags.get(f, 0))
		var n := had % 10 if had / 10 == int(w.nights) else 0
		if n >= REP_MAX:
			return
		w.flags[f] = int(w.nights) * 10 + n + 1
		w.shared("_w_town_rep", [Net.name_of(by) if Net.online else Net.my_name(), k, 1])
		w.shared("_w_town", ["hurt_helped", [by, k]])

	## On their feet at dawn: the townsperson they are is back about their day, from where they were. The dead are
	## carried off.
	func _rise(h: WWounded) -> void:
		if h.state == "dead" or Net.dedicated:
			if h.state != "dead":
				back(h)
			h.queue_free()
			return
		h.turn("up", false)

	func back(h: WWounded) -> void:
		for f in w.get_tree().get_nodes_in_group("townsfolk"):
			if f is WTownsfolk and f.away and f.town == str(h.rec.k) and f.who == str(h.rec.who):
				f.come_back(h.global_position)

	## The dead, from the world's flags (again whenever there is a new flag).
	func _look_up() -> void:
		if _dead_n == w.flags.size():
			return
		_dead_n = w.flags.size()
		for fl in w.flags:
			if str(fl).begins_with("raid_dead:"):
				missing[str(fl).trim_prefix("raid_dead:")] = true

	## Now and then: those hurt or dead are not also about the town.
	func local_tick(delta: float) -> void:
		_sweep_t -= delta
		if _sweep_t <= 0.0:
			_sweep_t = 2.0
			_look_up()
			if not missing.is_empty():
				_sweep()

	func _sweep() -> void:
		for f in w.get_tree().get_nodes_in_group("townsfolk"):
			if f is WTownsfolk and not f.away and is_missing(f.town, f.who):
				f.go_away()
		for m in missing:
			if not _dark.has(m) and w.flags.has("raid_dead:" + m):
				_darken(m)

	## The window of the one who died is dark from now on (a town's plain houses; the city's glass is painted).
	func _darken(m: String) -> void:
		var k := m.get_slice(":", 0)
		if Net.dedicated or w.day_book == null or w.town_build == null or (w.day_book.spots.get(k, {}).get("doors", []) as Array).is_empty():
			return
		_dark[m] = true
		if WPlaces.SETTLEMENTS[k].get("city", false):
			return
		var c: Vector3 = w.gpos(WPlaces.spos(k))
		var sp := WTownsfolk.spot_of(w, k, m.substr(k.length() + 1), "home", c, {}, c, {}, c)
		if not sp.get("home", false):
			return
		var best: Array = []
		var bd := 9.0
		for e in w.town_build._lamps:
			if is_instance_valid(e[0]) and float(e[3]) < 24.0:   # (not an inn's)
				var d: float = (e[0] as Node3D).global_position.distance_to(sp.stand)
				if d < bd:
					bd = d
					best = e
		if not best.is_empty():
			best[2] = 99.0   # never lit at dusk
			best[3] = 0.0
			best[4] = 99.0   # nor before dawn
			best[5] = -1
