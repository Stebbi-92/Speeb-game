class_name WWounds
extends RefCounted
## The pilgrim's wounds (bible, Gameplay 16, "The pilgrim"): five kinds, each on one of four places, each closed by
## one held key and the right thing from the first aid kit or the pack.
##   light   a small bleed: 1 health in 3 s. It clots by itself in CLOT seconds spent not sprinting
##   heavy   a deep bleed: 2 health a second, and the sight greys. It never clots; it can kill
##   break   a broken bone. A leg: a limp and no sprint. An arm: guns sway more and load slower
##   chest   a wound through the chest: less stamina, and no breath to hold behind the sights
##   knock   a knock to the head: the sight swims for a minute, then it passes
## Which one a hit gives is worked out from what struck and how hard (wound_for); small hits give none, and one wound
## keeps the next away for GRACE seconds, so a fight asks for a hand once or twice, not at every blow. The long wounds
## a fall leaves are WFalls'. A splinted bone counts as a mended one but for a small part, until it knits (SPLINT_H
## hours of the world's time) or a healer sets it.
## The pilgrim's own machine keeps their wounds (as it keeps their health) and tells the others with its pose; the
## host decides whether a friend may treat them (Wasteland._rq_treat).
##
## For others to use: care_for(kind) names what treats a wound, and any Node3D in the group "wounded" that has
## wound_kind() -> String ("" when it wants nothing) and treated(by: int) -> void is treated with the same key, by
## whoever looks at it from within REACH. It may also have wound_name() -> String, for the words on the screen.

const LIGHT_RATE := 1.0 / 3.0   ## health a second
const HEAVY_RATE := 2.0
const CLOT := 40.0
const KNOCK := 60.0
const SPLINT_H := 8.0
const SMALL := 8.0              ## a blow that takes less than this (of a hundred health) leaves no wound
const GRACE := 15.0
const MOST := 4                 ## wounds open at one time
const BREAK_SPEED := 16.0       ## landing faster than this (a drop of about nine metres) breaks a leg

const REACH := 3.0
const FRIEND_K := 2.0 / 3.0     ## the time it takes to treat another, against oneself
const OWN_ARM_K := 1.25         ## one's own arm is done with the other hand
const PACE := 0.55              ## how fast one walks while treating

const KINDS := {
	"light": {"name": "Bleeding", "does": "You lose a little health. It stops by itself if you do not sprint.",
		"first": "You are bleeding a little. It stops by itself if you do not sprint, or a bandage closes it."},
	"heavy": {"name": "Bleeding badly", "does": "You lose health fast, and it will not stop by itself.", "first": ""},
	"break": {"name": "Broken bone", "does": "",
		"first": "A bone is broken. A splint holds it: wood and cloth, in Make. A healer can set it."},
	"chest": {"name": "Chest wound", "does": "Less stamina, and no breath to hold when you aim.",
		"first": "It went through your chest, and your breath is short. A wax patch seals it."},
	"knock": {"name": "Knock to the head", "does": "Your sight swims. It passes in a minute.",
		"first": "Your head rings from the blow. It will pass."},
}
const PLACES := {"head": "head", "trunk": "body", "arm": "arm", "leg": "leg"}

## What a held key does to each wound, best first: [the thing used, seconds, what the wound is after ("" closed)].
## A deep bleed is tied off or packed first and bandaged after. With neither, bandage over bandage holds it.
const SOUND := {"bandage": "wound_bind", "tourniquet": "wound_strap", "ash_moss": "wound_pack", "splint": "wound_splint", "wax_patch": "wound_seal"}
const CARE_LIMB := [["tourniquet", 4.0, "light"], ["bandage", 6.0, "light"]]
const CARE_BODY := [["ash_moss", 4.0, "light"], ["bandage", 6.0, "light"]]
const CARE := {
	"light": [["bandage", 2.0, ""]],
	"break": [["splint", 5.0, "set"]],
	"chest": [["wax_patch", 3.0, ""]],
	"out": [["tourniquet", 4.0, ""], ["ash_moss", 4.0, ""], ["bandage", 6.0, ""]],   # a fallen friend, bleeding out
	"simple": [["bandage", 2.0, ""]],
}
const WORST := ["heavy", "chest", "break", "light"]   ## the order the key takes them in
const DOING := {"bandage": "Binding", "tourniquet": "Tying off", "ash_moss": "Packing", "splint": "Splinting", "wax_patch": "Sealing"}

## What treats another's wound (townsfolk, WWounds.care_for), best first, and how long each takes at one's own body.
const CARE_FOR := {"leg": ["splint", "tourniquet"], "arm": ["splint", "bandage"], "bleed": ["tourniquet", "bandage"],
	"chest": ["wax_patch"], "belly": ["ash_moss", "bandage"], "head": ["bandage"]}
const SECS := {"bandage": 5.0, "tourniquet": 4.0, "ash_moss": 4.0, "splint": 5.0, "wax_patch": 3.0}

## How a foe strikes when the blow itself does not say (by its kind, or the kind it is made from). The rest bite.
const HOW := {"brute": "blunt", "colossus": "blunt", "idol": "blunt", "unlit_brute": "blunt", "unlit_gun": "blunt",
	"unlit_mark": "blunt", "saltrifle": "blunt", "stranger": "blunt", "unlit_blade": "blade", "knight": "blade",
	"warden": "blade", "saltbone": "blade", "unlit_flame": "fire", "swarm": "fire", "wisp": "fire", "vigil": "fire",
	"box_cat": "bite", "hl_rifle": "blunt", "hl_pistol": "blunt", "hl_shot": "blunt", "hl_knife": "blade", "hl_spear": "blade", "hl_bow": "blunt"}

var w
var open := {}            ## "kind:place" -> seconds left (light, knock), or hours of the splint left (break; 0 with none)
var taught := {}          ## kinds of wound the pilgrim has had explained to them
var stanched := false     ## fallen, and a friend has stopped the bleeding: no more bleeding out until raised
var chosen := ""          ## the wound chosen on the body's page, treated before a worse one
var grey := 0.0           ## how grey the sight is with blood lost (WDread shows it with the dread's own)
var lost := 0.0           ## health lost to the deep bleeds now open
var doing := {}           ## the care under way: {"who": "" oneself | "friend" | "node", "id", "key", "item", "secs", "t", "after", "auto", "label"}
var _view: CareView       ## what is used, low in one's sight, while it is
var rng := RandomNumberGenerator.new()

var _grace := 0.0
var _last_clock := -1.0
var _look_t := 0.0
var _seen = null          ## the wounded one looked at: a Companion, or a node of the group "wounded"
var _fall_v := 0.0
var _snd := 0.0
var _breath_t := 1.2   ## until one's own hurt breath is next heard
var _simple := false
var _reach_out := false   ## the key was pressed with nobody wounded in view


func _init(world) -> void:
	w = world
	rng.randomize()


# ------------------------------------------------------------------ kept with the character

func to_data() -> Dictionary:
	return {"open": open, "taught": taught.keys()}


func from_data(d) -> void:
	clear()
	taught = {}
	if not d is Dictionary:
		return
	var od = d.get("open", {})
	if od is Dictionary:
		for k in od:
			if valid(str(k)) and (od[k] is float or od[k] is int):
				open[str(k)] = float(od[k])
	var td = d.get("taught", [])
	if td is Array:
		for k in td:
			taught[str(k)] = true
	_changed()


static func valid(k: String) -> bool:
	var p := k.split(":")
	return p.size() == 2 and KINDS.has(p[0]) and PLACES.has(p[1])


static func kind_of(k: String) -> String:
	return k.get_slice(":", 0)


static func place_of(k: String) -> String:
	return k.get_slice(":", 1)


# ------------------------------------------------------------------ what a hit does

## What struck: "bite", "blade", "blunt", "shot", "blast", or "fire" (burns and scalds, which leave no wound). Worked
## out from the foe that stands where the blow came from, when the blow does not say.
static func how_of(foes: Array, from: Vector3) -> String:
	for e in foes:
		if is_instance_valid(e) and e.global_position.distance_squared_to(from) < 0.01:
			var k := str(e.kind)
			if HOW.has(k):
				return HOW[k]
			var v := str(e.variant) if "variant" in e else ""
			return str(HOW.get(v, "bite"))
	return "bite"


## The wound a hit gives, as "kind:place", or "" for none. hard: the health it took, of a hundred. r: three dice, 0..1:
## whether there is one, how bad, and where.
static func wound_for(how: String, hard: float, r: Array, at_place := "") -> String:
	if hard < SMALL or how in ["", "fire"]:
		return ""
	var chance := clampf((hard - 4.0) / 40.0, 0.1, 0.65)
	if how == "shot":
		chance += 0.15
	if float(r[0]) >= chance:
		return ""
	var bad := float(r[1])
	var at := float(r[2])
	var limb := "leg" if at < 0.5 else "arm"
	var place := limb if absf(at - 0.5) > 0.15 else "trunk"
	if at_place != "":
		# (B1) a round that knows where it struck
		place = at_place
		limb = at_place if at_place in ["leg", "arm"] else limb
	match how:
		"bite":
			return ("heavy:" if hard >= 22.0 and bad < 0.4 else "light:") + place
		"blade":
			return ("heavy:" if hard >= 18.0 and bad < 0.45 else "light:") + place
		"shot":
			if place == "trunk" and hard >= 12.0 and bad < 0.6:
				return "chest:trunk"
			return ("heavy:" if hard >= 14.0 and bad < 0.6 else "light:") + place
		"blunt":
			return "break:" + limb if hard >= 20.0 and bad < 0.6 else "knock:head"
		"blast":
			if hard >= 28.0 and bad < 0.25:
				return "heavy:" + place
			return "knock:head" if bad < 0.6 else "light:" + place
	return ""


## A blow has landed on the pilgrim (Wasteland.damage_player), taking this much health. It breaks off any care under
## way, and may leave a wound.
func struck(amount: float, how: String, place := "") -> void:
	if amount > 0.5:
		stop(true)
	if _grace > 0.0 or w.downed or w._pfail:
		return
	var hard := amount * 100.0 / maxf(100.0, w.player.max_health)
	var k := wound_for(how, hard, [rng.randf(), rng.randf(), rng.randf()], place)
	if k != "" and add(ease_in(k)):
		_grace = GRACE


## The land teaches one thing at a time: no deep bleed before the first night, and no broken bone or chest wound
## before the first fire is lit. Until then the wound is a lesser one.
func ease_in(k: String) -> String:
	var kind := kind_of(k)
	if kind in ["break", "chest"] and w.lit.size() < 1:
		k = "knock:head" if kind == "break" else "light:trunk"
	elif kind == "heavy" and int(w.nights) < 1 and not w.night:
		k = "light:" + place_of(k)
	return k


## Opens a wound. False when it adds nothing (the same is already there, or there are enough).
func add(k: String) -> bool:
	if not valid(k):
		return false
	if Game.simple_wounds:
		k = simple(k)
	var kind := kind_of(k)
	var at := place_of(k)
	if (kind == "light" and open.has("heavy:" + at)) or (not open.has(k) and open.size() >= MOST):
		return false
	if kind == "break" and open.has(k) and float(open[k]) <= 0.0:
		return false
	if kind == "heavy":
		open.erase("light:" + at)
	open[k] = {"light": CLOT, "knock": KNOCK}.get(kind, 0.0)
	if kind == "break":
		w.sfx("bone_break", 0)
	_teach(kind)
	_changed()
	return true


## With "Simple wounds" on, every wound is a bleed.
static func simple(k: String) -> String:
	return k if kind_of(k) == "heavy" else "light:" + place_of(k)


## The first of each kind is explained once, in a line. With the first deep bleed two bandages are found in the coat.
func _teach(kind: String) -> void:
	if taught.has(kind):
		return
	taught[kind] = true
	if kind == "heavy":
		w.inv.add("bandage", 2)
		w.hud.say("You are bleeding badly, and it will not stop by itself. Hold [%s] to bind it. You have two clean bandages in your coat." % key(), 8.0)
	else:
		w.hud.notify(KINDS[kind].first)


## A healer met once the first fire is lit shows how the two harder things are made.
func healer_met() -> void:
	if taught.has("healer") or w.lit.size() < 1:
		return
	taught["healer"] = true
	w.hud.notify("The healer shows you how a splint and a wax patch are made. Both are in Make, under Healing.")


## How this pilgrim's treat key is written.
static func key() -> String:
	return Game.key_text("treat", true)


# ------------------------------------------------------------------ what the wounds do

func has(kind: String) -> bool:
	for k in open:
		if kind_of(k) == kind:
			return true
	return false


## How bad a broken arm or leg is: 1 broken, 0.35 splinted, 0 whole.
func broken(at: String) -> float:
	var k := "break:" + at
	return 0.0 if not open.has(k) else (0.35 if float(open[k]) > 0.0 else 1.0)


## How much harder guns kick and sway with a broken arm (WFalls.kick_mult passes it on to Arms).
func kick_mult() -> float:
	return 1.0 + 0.6 * broken("arm")


func reload_mult() -> float:
	return 1.0 + 0.4 * broken("arm")


func stamina_mult() -> float:
	return 0.6 if has("chest") else 1.0


## How far the sight swims from a knock (0 for none; WFalls.blur_k passes it on), easing off as it passes.
func blur_k() -> float:
	return 0.35 * clampf(float(open.get("knock:head", 0.0)) / 15.0, 0.0, 1.0)


## A wound has opened, closed or changed: what is worked out from them is worked out again.
func _changed() -> void:
	if chosen != "" and not open.has(chosen):
		chosen = ""
	if not has("heavy"):
		lost = 0.0
	if w.player and w.player.weapon:
		w._apply_skills()
		w._meal_stats()
	if w.player:
		w.player.can_run = broken("leg") < 1.0 or w.player.mount != null
	if is_instance_valid(w.ui) and w.ui._panel_name == "pack" and w.ui._tab == "body":
		w.ui._redraw()


func clear() -> void:
	open.clear()
	stop()
	stanched = false
	chosen = ""
	lost = 0.0
	_grace = 0.0
	_changed()


# ------------------------------------------------------------------ each frame

## Each frame, after the walk's pace has been set (Wasteland._needs_tick): bleeding, healing, and the held key.
func tick(delta: float) -> void:
	_grace = maxf(0.0, _grace - delta)
	if Game.simple_wounds != _simple:
		_simple = Game.simple_wounds
		if _simple:
			_simplify()
	_hours()
	if not open.is_empty():
		_wounds_tick(delta)
		if w.downed or w._pfail:
			return
	grey = move_toward(grey, clampf(lost / 70.0, 0.0, 0.6), delta * 0.5)
	_landing()
	_treat_tick(delta)
	if _look_t == 0.15:   # as often as the wounded one looked at is sought
		_say_line()


## The setting turned on with wounds open: they become bleeds.
func _simplify() -> void:
	for k in open.keys():
		var to := simple(k)
		if to != k:
			open.erase(k)
			if kind_of(k) != "knock":
				open[to] = CLOT
	_changed()


## The world's hours, a sleep's among them, knit a splinted bone.
func _hours() -> void:
	var c := float(w.clock)
	var dh := 0.0 if _last_clock < 0.0 else c - _last_clock
	_last_clock = c
	if dh < 0.0:
		dh += 24.0
	if dh <= 0.0 or dh >= 23.9 or not has("break"):
		return
	for k in open.keys():
		if kind_of(k) == "break" and float(open[k]) > 0.0:
			open[k] = float(open[k]) - dh
			if float(open[k]) <= 0.0:
				open.erase(k)
				w.hud.notify("Your %s has knit." % PLACES[place_of(k)])
				_changed()


func _wounds_tick(delta: float) -> void:
	var p = w.player
	var sprint: bool = p.cur_speed > 4.5 and p.mount == null and p.vessel == null
	var rate := 0.0
	var deep := 0.0
	var gone := false
	for k in open.keys():
		match kind_of(k):
			"light":
				rate += LIGHT_RATE
				if not sprint:
					open[k] = float(open[k]) - delta
			"heavy":
				deep += HEAVY_RATE
			"knock":
				open[k] = float(open[k]) - delta
			_:
				continue
		if kind_of(k) != "heavy" and float(open[k]) <= 0.0:
			open.erase(k)
			gone = true
	if gone:
		_changed()
	if rate > 0.0 or deep > 0.0:
		# A light bleed never takes the last of one's health; a deep one does
		if p.health > 1.0:
			p.health = maxf(1.0, p.health - rate * delta)
		p.health -= deep * delta
		lost += deep * delta
		w._regen_wait = maxf(w._regen_wait, 2.0)
		w.hud.set_health(maxf(p.health, 0.0) / p.max_health, true)
		if p.weapon and deep > 0.0:
			p.weapon.heart = maxf(p.weapon.heart, 95.0 + minf(45.0, lost))   # the heart races to make up for it
		if p.health <= 0.0:
			w.health_gone("You bled out in the dust. A bandage would have held it.")
			return
	# One's own breath, caught at the hurt: a deep bleed, a chest wound or a fresh break
	if deep > 0.0 or has("chest") or broken("leg") >= 1.0 or broken("arm") >= 1.0:
		_breath_t -= delta
		if _breath_t <= 0.0:
			_breath_t = rng.randf_range(4.5, 7.5) if deep > 0.0 or has("chest") else rng.randf_range(9.0, 14.0)
			w.sfx("hurt_breath", -7)
	else:
		_breath_t = 1.2
	# A leg's limp and a splinted one's; a chest wound leaves no breath to hold behind the sights
	var leg := broken("leg")
	if leg > 0.0:
		p.walk_speed *= 1.0 - 0.25 * leg
		p.run_speed *= 1.0 - 0.25 * leg
		p.can_run = leg < 1.0 or p.mount != null
	if p.weapon and has("chest"):
		p.weapon._breath = 0.0


## A long drop breaks a leg as one lands.
func _landing() -> void:
	var p = w.player
	if p.mount != null or p.vessel != null or p.swimming or p.grappling or not w.ready_world or w.terrain == null:
		_fall_v = 0.0
		return
	if p.is_on_floor():
		if _fall_v < -BREAK_SPEED:
			landed(-_fall_v)
		_fall_v = 0.0
	else:
		_fall_v = minf(_fall_v, p.velocity.y)


func landed(speed: float) -> void:
	if speed >= BREAK_SPEED and add(ease_in("break:leg")):
		_grace = GRACE


# ------------------------------------------------------------------ what treats what

## What treats a wound of one of the townsfolk's kinds ("leg", "bleed", "chest", "arm", "belly", "head"), best first.
static func care_for(kind: String) -> Array:
	return CARE_FOR.get(kind, []).duplicate()


## The care a wound of one's own (or a friend's, from their pose) takes: rows of [item, seconds, what it is after].
static func care_of(k: String, is_simple := false) -> Array:
	var kind := kind_of(k)
	if is_simple:
		return CARE.simple if kind != "knock" else []
	if kind == "heavy":
		return CARE_LIMB if place_of(k) in ["arm", "leg"] else CARE_BODY
	return CARE.get(kind, [])


## The wounds that want care, worst first (the one chosen on the body's page before them).
func wanting() -> Array:
	var out: Array = []
	for kind in WORST:
		for k in open:
			if kind_of(k) == kind and not (kind == "break" and float(open[k]) > 0.0):
				out.append(k)
	if chosen in out:
		out.erase(chosen)
		out.push_front(chosen)
	return out


## The first way of care whose thing is carried, as [item, seconds, after], or [] when none is.
func _ready_way(ways: Array) -> Array:
	for c in ways:
		if w.inv.count(str(c[0])) > 0:
			return c
	return []


## Whether a bandage would close or hold something open now: it is kept for that, and not eaten up as healing.
func wants_bandage() -> bool:
	for k in wanting():
		for c in care_of(k, Game.simple_wounds):
			if c[0] == "bandage":
				return true
	return false


## "a splint", "a tourniquet or a bandage": what one lacks, in words.
static func need_text(ids: Array) -> String:
	var bits: Array = []
	for id in ids:
		bits.append(("%s" if id == "ash_moss" else "a %s") % str(Items.iname(id)).to_lower())
	return " or ".join(bits)


static func _ids(ways: Array) -> Array:
	return ways.map(func(c): return c[0])


## Healing taken by mouth or by hand (Wasteland.eat): the salve closes small bleeds, and the elixir clears the head too.
func took(id: String) -> void:
	if not id in ["salve", "elixir"]:
		return
	for k in open.keys():
		if kind_of(k) == "light" or (id == "elixir" and kind_of(k) == "knock"):
			open.erase(k)
	_changed()


## A night slept: what bled has been seen to, and the head is clear.
func slept() -> void:
	for k in open.keys():
		if kind_of(k) in ["light", "heavy", "knock"]:
			open.erase(k)
	_changed()


## Raised by a friend: a deep bleed has slowed while one lay there.
func raised() -> void:
	stanched = false
	for k in open.keys():
		if kind_of(k) == "heavy":
			open.erase(k)
			open["light:" + place_of(k)] = CLOT
	_changed()


# ------------------------------------------------------------------ the held key

func _treat_tick(delta: float) -> void:
	var p = w.player
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.15
		_seen = _wounded_ahead()
	var held: bool = Input.is_action_pressed("treat") and not p.input_locked and not w.get_tree().paused
	if doing.is_empty():
		if Input.is_action_just_pressed("treat") and held:
			_seen = _wounded_ahead()   # as the eye is now, not as it was at the last look
			_reach_out = _seen == null
			begin()
		elif held and _reach_out and is_instance_valid(_seen):
			_reach_out = false   # the key held already as the eye came to rest on them
			begin()
		if doing.is_empty():
			if is_instance_valid(_seen) and p.target == null and not p.input_locked:
				w.hud.set_prompt(_offer(_seen), 0.0)
			return
	elif bool(doing.auto) and Input.is_action_just_pressed("treat"):
		doing.auto = false   # the key taken up: it is held from here
	if not held and not bool(doing.auto):
		stop()
		return
	if p.input_locked or w.get_tree().paused:
		stop()
		return
	# Sprinting, and anything else that wants both hands, breaks it off. Walking slowly does not
	if (Game.held("run") and p.cur_speed > 0.8) or p.swimming or p.dodge_t > 0.0 \
			or Input.is_action_pressed("fire") or Input.is_action_pressed("aim") or Input.is_action_just_pressed("jump"):
		stop(true)
		return
	if not _still_there():
		stop()
		return
	p.walk_speed *= PACE
	p.run_speed = p.walk_speed
	doing.t = float(doing.t) + delta
	_snd -= delta
	if _snd <= 0.0:
		_snd = 1.5
		w.sfx(SOUND.get(str(doing.item), "wound_bind"), -5)
	w.hud.set_prompt(doing.label, clampf(float(doing.t) / float(doing.secs), 0.01, 1.0))
	if is_instance_valid(_view):
		_view.k = clampf(float(doing.t) / float(doing.secs), 0.0, 1.0)
	if float(doing.t) >= float(doing.secs):
		_finish()


## Begins the care the key asks for: the wounded one looked at, or one's own worst wound (k names another). auto: it
## goes on by itself, from the body's page or a controller's wheel, until done, broken off, or the key is pressed.
func begin(k := "", auto := false) -> void:
	stop()
	if w.downed or w._pfail:
		return
	if k == "" and is_instance_valid(_seen):
		if _seen is Companion:
			_begin_friend(_seen, auto)
		else:
			_begin_node(_seen, auto)
		return
	var all := wanting()
	if k == "":
		if all.is_empty():
			w.hud.notify("You have no wound to treat." if open.is_empty() else "Nothing more to do for it but wait.")
			return
		# The worst that can be treated with what is carried; with nothing for any, the worst says what it needs
		k = all[0]
		for q in all:
			if not _ready_way(care_of(q, Game.simple_wounds)).is_empty():
				k = q
				break
	elif not k in all:
		return
	var ways := care_of(k, Game.simple_wounds)
	var c := _ready_way(ways)
	if c.is_empty():
		_lacking("You need %s." % need_text(_ids(ways)))
		return
	var at := place_of(k)
	_start({"who": "", "id": 0, "key": k, "item": c[0], "after": c[2], "auto": auto,
		"secs": float(c[1]) * (OWN_ARM_K if at == "arm" else 1.0), "label": "%s your %s" % [DOING[c[0]], PLACES[at]]})


func _begin_friend(a: Companion, auto: bool) -> void:
	var name: String = Net.name_of(a.peer_id)
	var ways: Array = []
	for code in a.hurts:
		ways = care_of(str(code).trim_prefix("simple:"), str(code).begins_with("simple:"))
		var c := _ready_way(ways)
		if not c.is_empty():
			var out := kind_of(str(code)) == "out"
			_start({"who": "friend", "id": a.peer_id, "key": str(code), "item": c[0], "after": c[2], "auto": auto,
				"secs": float(c[1]) * FRIEND_K, "node": a,
				"label": "Stopping %s's bleeding" % name if out else "%s %s's %s" % [DOING[c[0]], name, PLACES[str(code).get_slice(":", str(code).get_slice_count(":") - 1)]]})
			return
	if not ways.is_empty():
		_lacking("%s needs %s." % [name, need_text(_ids(ways))])


func _begin_node(n: Node3D, auto: bool) -> void:
	var ids := care_for(str(n.wound_kind()))
	for id in ids:
		if w.inv.count(id) > 0:
			_start({"who": "node", "id": 0, "key": "", "item": id, "after": "", "auto": auto, "node": n,
				"secs": float(SECS[id]) * FRIEND_K, "label": "%s %s wound" % [DOING[id], _whose(n)]})
			return
	if not ids.is_empty():
		_lacking("That needs %s." % need_text(ids))


static func _whose(n: Node) -> String:
	return "%s's" % n.wound_name() if n.has_method("wound_name") and str(n.wound_name()) != "" else "their"


func _lacking(t: String) -> void:
	w.sfx("deny", -14)
	w.hud.notify(t)


func _start(d: Dictionary) -> void:
	doing = d
	doing["t"] = 0.0
	_snd = 0.0
	_show_care()
	Game.untoggle("run")


## The weapon goes down out of the way (Arms.tending) and what is used comes up in its place, low in the sight.
func _show_care() -> void:
	if is_instance_valid(_view):
		_view.queue_free()
	_view = null
	if w.player.weapon:
		w.player.weapon.tending = not doing.is_empty()
	if not doing.is_empty() and w.player.cam:
		_view = CareView.new().setup(str(doing.item))
		w.player.cam.add_child(_view)


## What this pilgrim is treating, for their friends to see: "" nothing, "other" someone else, or the place.
func at_work() -> String:
	if doing.is_empty():
		return ""
	if doing.who != "":
		return "other"
	if kind_of(str(doing.key)) == "chest":
		return "chest"
	return {"leg": "leg", "arm": "arm", "head": "head"}.get(place_of(str(doing.key)), "belly")


## Lets go of the care under way, with nothing used. broken_off: by a blow or a sprint, so it is said.
func stop(broken_off := false) -> void:
	if doing.is_empty():
		return
	doing = {}
	_show_care()
	w.hud.set_prompt("", 0.0)
	if broken_off:
		w.hud.notify("Broken off.")


func _still_there() -> bool:
	if doing.who == "":
		return open.has(doing.key)
	var n = doing.node
	if not is_instance_valid(n) or n.global_position.distance_to(w.player.global_position) > REACH + 0.6:
		return false
	return str(doing.key) in n.hurts if doing.who == "friend" else str(n.wound_kind()) != ""


## The time is up. One's own wound is closed here; a friend's is asked of the host, who lets the item be spent.
func _finish() -> void:
	var d := doing
	doing = {}
	_show_care()
	w.hud.set_prompt("", 0.0)
	match str(d.who):
		"":
			if w.inv.take(d.item, 1) < 1:
				return
			close(d.key, d.item, d.after)
			w.sfx("wound_done", -3)
		"friend":
			w.shared("_rq_treat", [Net.me(), int(d.id), str(d.key), str(d.item)])
		"node":
			if w.inv.take(d.item, 1) < 1:
				return
			w.sfx("wound_done", -3)
			d.node.treated(Net.me())
	w.inv.changed.emit()


## A wound of this pilgrim's has been treated with an item, by themselves or a friend: what it is after. The bandage
## that closes a wound gives its health back too, as it always has.
func close(k: String, item: String, after: String) -> void:
	if not open.has(k):
		return
	if after == "set":
		open[k] = SPLINT_H
	else:
		open.erase(k)
		if after != "":
			open[after + ":" + place_of(k)] = CLOT
	if after == "" and item == "bandage" and not w.downed:
		w.player.health = clampf(w.player.health + float(Items.info("bandage").heal), 1.0, w.player.max_health)
		w.hud.set_health(w.player.health / w.player.max_health, true)
	_changed()


# ------------------------------------------------------------------ friends, and others who are hurt

## This pilgrim's wounds as the others are told them, with the pose: worst first, "simple:" before one that any bandage
## closes, and only "out:trunk" while fallen and bleeding out.
func codes() -> Array:
	if w.downed:
		return [] if stanched else ["out:trunk"]
	if open.is_empty():
		return []
	var out := wanting()
	return out.map(func(k): return "simple:" + k) if Game.simple_wounds else out


## What treats a friend's wound, from its code: [item, seconds, after] rows.
static func care_of_code(code: String) -> Array:
	return care_of(code.trim_prefix("simple:"), code.begins_with("simple:"))


## A friend has treated one of this pilgrim's wounds (the host has allowed it).
func helped(by: int, code: String, item: String) -> void:
	var k := code.trim_prefix("simple:")
	var who: String = Net.name_of(by)
	if kind_of(k) == "out":
		if w.downed:
			stanched = true
			w.hud.notify("%s has stopped your bleeding." % who)
		return
	for c in care_of_code(code):
		if c[0] == item and open.has(k):
			close(k, item, str(c[2]))
			w.sfx("wound_done", -3)
			w.hud.notify("%s has seen to your %s." % [who, PLACES[place_of(k)]])
			return


## The wounded one this pilgrim is looking at within reach: a friend, or a node of the group "wounded".
func _wounded_ahead() -> Node3D:
	var cam: Camera3D = w.player.cam
	if cam == null or not cam.is_inside_tree():
		return null
	var best: Node3D = null
	var most := 0.8
	for id in w.avatars:
		var a = w.avatars[id]
		if is_instance_valid(a) and a.visible and not a.hurts.is_empty():
			var s := _facing(cam, a, 0.3 if a.downed else 1.1)
			if s > most:
				most = s
				best = a
	for n in w.get_tree().get_nodes_in_group("wounded"):
		if n is Node3D and n.is_inside_tree() and n.has_method("wound_kind") and str(n.wound_kind()) != "":
			var s := maxf(_facing(cam, n, 0.3), _facing(cam, n, 1.1))
			if s > most:
				most = s
				best = n
	return best


## How squarely the eye looks at someone this high off the ground (1 straight at them), or 0 out of reach.
func _facing(cam: Camera3D, n: Node3D, up: float) -> float:
	if n.global_position.distance_to(w.player.global_position) > REACH:
		return 0.0
	var to := n.global_position + Vector3(0, up, 0) - cam.global_position
	return to.normalized().dot(-cam.global_basis.z)


## The line under the crosshair at someone wounded: the key and the thing, or what is wanting.
func _offer(n: Node3D) -> String:
	var ids: Array = []
	var whose := ""
	if n is Companion:
		whose = "%s's wound" % Net.name_of(n.peer_id)
		for code in n.hurts:
			var way := _ready_way(care_of_code(str(code)))
			if not way.is_empty():
				ids = [way[0]]
				break
		if ids.is_empty() and not n.hurts.is_empty():
			return "%s needs %s" % [Net.name_of(n.peer_id), need_text(_ids(care_of_code(str(n.hurts[0]))))]
	else:
		whose = "%s wound" % _whose(n)
		var all := care_for(str(n.wound_kind()))
		ids = all.filter(func(id): return w.inv.count(id) > 0)
		if ids.is_empty():
			return "%s needs %s" % [whose.capitalize() if whose == "their wound" else whose, need_text(all)] if not all.is_empty() else ""
	return "" if ids.is_empty() else "Hold [%s]  Treat %s      %s" % [key(), whose, Items.iname(ids[0])]


# ------------------------------------------------------------------ words

## A wound in a few words: "Bleeding badly (leg)", "Broken arm", "Splinted leg".
func title(k: String) -> String:
	var kind := kind_of(k)
	var at: String = PLACES[place_of(k)]
	if kind == "break":
		return ("Splinted %s" if float(open.get(k, 0.0)) > 0.0 else "Broken %s") % at
	if kind in ["chest", "knock"]:
		return KINDS[kind].name
	return "%s (%s)" % [KINDS[kind].name, at]


func does(k: String) -> String:
	if kind_of(k) != "break":
		return KINDS[kind_of(k)].does
	if float(open.get(k, 0.0)) > 0.0:
		return "It knits in %d hours. A healer sets it at once." % ceili(float(open[k]))
	return "You limp, and cannot sprint." if place_of(k) == "leg" else "Your aim sways more, and you reload slower."


## The one line at the lower left while something is open: the worst wound, how many more, and what to do about it.
func line() -> String:
	var all := wanting()
	if is_instance_valid(_seen) and _seen is Companion and _seen.downed:
		var way := _ready_way(care_of_code("out:trunk"))
		return "%s is bleeding out. " % Net.name_of(_seen.peer_id) + ("Hold [%s] to stop it: %s" % [key(), Items.iname(way[0])] if not way.is_empty() else "It takes a tourniquet, ash-moss or a bandage.")
	if all.is_empty():
		return KINDS.knock.name if has("knock") else ""
	var k: String = all[0]
	var t := title(k)
	if all.size() > 1:
		t += ", and %d more" % (all.size() - 1)
	var ways := care_of(k, Game.simple_wounds)
	var c := _ready_way(ways)
	return t + (".  Hold [%s]: %s" % [key(), Items.iname(c[0])] if not c.is_empty() else ".  Needs %s." % need_text(_ids(ways)))


func _say_line() -> void:
	var t := line()
	if is_instance_valid(w.ui):
		w.ui.set_wound(t, has("heavy"))
