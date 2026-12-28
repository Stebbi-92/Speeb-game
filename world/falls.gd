class_name WFalls
extends RefCounted
## What a fall costs (0.42). Before, waking from a fall was nearly a gift: whole health, a full magazine and more,
## food and rest made good. Now the fall stays with the pilgrim a while:
##   - one wakes hurt (WAKE_HP of one's health), with the rounds and the hunger and weariness one fell with;
##   - each fall leaves a wound (WOUNDS) that takes WOUND_HOURS of the world's time to knit, or the healer's work;
##     a second of the same kind makes it worse (MAX_STACK); a night slept in a bed halves what is left (bed_night);
##   - the worn plate and the gun in hand take the fall (GEAR_WEAR off their condition);
##   - the gun in hand goes rusty: for RUST_HOURS it works one mastery rank lower (WSkills.rust);
##   - fallen by night, the next night remembers: the dread rises DARK_MULT as fast;
##   - in a fellowship, a second fall in one night bleeds out in BLEED_AGAIN, not BLEED_FIRST; whoever raises
##     a friend gives RAISE_REST of their own rest, and the one raised gets up with a wound.
## The grave (what was carried, left where one fell) is no longer safe either (host): by night a form comes to sit on
## it when someone draws near, and at each dusk it has lain out past GRAVE_GRACE hours, scavengers take a share.
## Everything but the graves is the pilgrim's own and kept with the character ("falls" in char_data); the graves are
## the world's (flags.graves).

const WAKE_HP := 0.4
const WOUND_HOURS := 30.0     ## a wound knits in thirty hours of the world's time (fifty minutes of play, or a night's sleep and more)
const BED_SHARE := 0.5        ## of the hours a wound has left, what a night in a bed leaves
const RUST_HOURS := 24.0
const MAX_STACK := 2
const TREAT_COST := 12        ## salt for the healer to treat each wound
const GEAR_WEAR := 15.0       ## condition taken off the gun in hand, and a share of the worn plate's
const DARK_MULT := 1.5
const BLEED_FIRST := 45.0
const BLEED_AGAIN := 20.0
const RAISE_REST := 10.0
const GRAVE_GRACE := 8.0      ## hours a grave lies safe before a dusk brings the scavengers
const GRAVE_SHARE := 0.25     ## the share of what lies there that each dusk takes
const GUARD_NEAR := 70.0      ## a pilgrim this near a grave by night wakes its guard

const WOUNDS := {
	"ribs": {"name": "Cracked ribs", "text": "%d less most health", "hp": 15.0,
		"got": "Your ribs grind when you breathe.", "healed": "Your ribs have knit."},
	"hands": {"name": "Shaky hands", "text": "guns kick and sway %d%% more", "kick": 0.25,
		"got": "Your hands will not keep still.", "healed": "Your hands are steady again."},
	"skull": {"name": "Cracked skull", "text": "your sight swims now and then", "blur": 0.35,
		"got": "Your head rings, and the world will not hold still.", "healed": "Your head has cleared."},
}

var w
var wounds := {}         ## kind -> [hours left, how bad (1..MAX_STACK)]
var rust := {}           ## gun -> hours left
var dark_night := -1     ## the night (1-based, as nights + 1 counts it) on which the dark remembers this pilgrim
var downs_night := -1    ## the night of the last fall in a fellowship, and how many falls in it
var downs := 0
var _last_clock := -1.0
var _guard_t := 0.0


func _init(world) -> void:
	w = world


# ------------------------------------------------------------------ kept with the character

func to_data() -> Dictionary:
	return {"wounds": wounds, "rust": rust, "dark": dark_night}


func from_data(d) -> void:
	wounds = {}
	rust = {}
	dark_night = -1
	if not d is Dictionary:
		return
	var wd = d.get("wounds", {})
	if wd is Dictionary:
		for k in wd:
			if WOUNDS.has(k) and wd[k] is Array and wd[k].size() == 2:
				wounds[k] = [float(wd[k][0]), clampi(int(wd[k][1]), 1, MAX_STACK)]
	var rd = d.get("rust", {})
	if rd is Dictionary:
		for g in rd:
			rust[str(g)] = float(rd[g])
	dark_night = int(d.get("dark", -1))
	_apply()


# ------------------------------------------------------------------ what the wounds do

## Health taken off the most one can have.
func hp_loss() -> float:
	return float(WOUNDS.ribs.hp) * _bad("ribs")


## How much harder guns kick and sway in shaking hands (1 for steady ones).
func kick_mult() -> float:
	return (1.0 + float(WOUNDS.hands.kick) * _bad("hands")) * (w.wounds.kick_mult() if w.wounds else 1.0)   # (and a broken arm)


## How far the sight swims with a cracked skull (0 for none): WSleepless shows it in its waves.
func blur_k() -> float:
	return maxf(minf(1.0, float(WOUNDS.skull.blur) * _bad("skull")), w.wounds.blur_k() if w.wounds else 0.0)   # (or a knock, WWounds)


## How much faster the dread rises tonight, for one who fell last night.
func dread_mult() -> float:
	return DARK_MULT if w.night and int(w.nights) + 1 == dark_night else 1.0


func _bad(k: String) -> int:
	return int(wounds[k][1]) if wounds.has(k) else 0


func wound_count() -> int:
	var n := 0
	for k in wounds:
		n += int(wounds[k][1])
	return n


## The wounds, for the line over the food and rest bars: "Cracked ribs 23h". Rusty hands are left to the
## character screen (0.51): the HUD keeps only what the body carries.
func status_bits() -> Array:
	var out: Array = []
	for k in wounds:
		out.append("%s%s %dh" % [WOUNDS[k].name, " (bad)" if int(wounds[k][1]) > 1 else "", ceili(float(wounds[k][0]))])
	return out


## The wounds, for the healer and the journal.
func describe() -> String:
	var bits: Array = []
	for k in wounds:
		bits.append(WOUNDS[k].name.to_lower() + (" (badly)" if int(wounds[k][1]) > 1 else ""))
	return ", ".join(bits)


# ------------------------------------------------------------------ the world's time, and wounds knitting

## Each frame: the hours that have gone by (a sleep or a smoke break counts all its hours) knit wounds and rust.
func tick(_delta: float) -> void:
	var c := float(w.clock)
	if _last_clock < 0.0:
		_last_clock = c
		return
	var dh := c - _last_clock
	_last_clock = c
	if dh < 0.0:
		dh += 24.0   # past midnight, or a night slept through to the dawn
	if dh <= 0.0 or dh >= 23.9 or (wounds.is_empty() and rust.is_empty()):
		return
	var changed := false
	for k in wounds.keys():
		wounds[k][0] = float(wounds[k][0]) - dh
		if float(wounds[k][0]) <= 0.0:
			wounds.erase(k)
			w.hud.notify(WOUNDS[k].healed)
			changed = true
	for g in rust.keys():
		rust[g] = float(rust[g]) - dh
		if float(rust[g]) <= 0.0:
			rust.erase(g)
			w.hud.notify("Your hands remember the %s again." % _gun_name(g))
			changed = true
	if changed:
		_apply()


## A night slept through in a bed: what is left of each wound once the night's own hours are off it is halved.
## hours: how long the night still was when one lay down. The clock is moved on after this (a joiner hears of it when
## the host tells it), and tick takes those hours off then, so they are left in here. Returns what to tell on waking.
func bed_night(hours: float) -> String:
	var told: Array = []
	for k in wounds:
		var left := float(wounds[k][0]) - hours
		if left <= 0.0:
			continue   # (knit by morning as it is)
		wounds[k][0] = hours + left * BED_SHARE
		told.append("%s, %d hours to go" % [str(WOUNDS[k].name).to_lower(), ceili(left * BED_SHARE)])
	return "" if told.is_empty() else "A night in a bed has done you good: %s." % "; ".join(told)


## Puts the wounds and the rust where they act: the most health, the guns' worked-out figures.
func _apply() -> void:
	if w.skills:
		w.skills.rust = rust.duplicate()
	if w.player and w.player.weapon:
		w._apply_skills()


# ------------------------------------------------------------------ a fall

## A new wound, or a worse one: a kind not yet had if there is one. Returns its name.
func add_wound() -> String:
	var fresh: Array = WOUNDS.keys().filter(func(k): return not wounds.has(k))
	var k: String
	if not fresh.is_empty():
		k = fresh[randi() % fresh.size()]
		wounds[k] = [WOUND_HOURS, 1]
	else:
		var worse: Array = WOUNDS.keys().filter(func(q): return int(wounds[q][1]) < MAX_STACK)
		k = (worse if not worse.is_empty() else WOUNDS.keys())[randi() % (worse.size() if not worse.is_empty() else WOUNDS.size())]
		wounds[k] = [WOUND_HOURS, mini(int(wounds[k][1]) + 1, MAX_STACK)]
	_apply()
	return k


## Death in the waste (Wasteland._perish), before the waking: what the fall leaves. Returns the lines to tell on waking.
func on_perish() -> Array:
	var lines: Array = []
	var k := add_wound()
	lines.append(WOUNDS[k].got + " (%s)" % WOUNDS[k].name.to_lower())
	# The gun in hand and the plate worn take the fall
	var wpn = w.player.weapon if w.player else null
	var g := ""
	if wpn and wpn.enabled and not wpn.blade_out and Arms.LIFE.has(wpn.gun()):
		g = wpn.gun()
	var a: Dictionary = w.arms
	var hurt: Array = []
	if g != "":
		if not a.get("cond") is Dictionary:
			a["cond"] = {}
		a.cond[g] = maxf(0.0, Arms.cond_of(g) - GEAR_WEAR)
		hurt.append("your " + _gun_name(g))
	for slot in ["head", "body"]:
		var left := WArms.plate_left(a, slot)
		if left > 0.0:
			var id := str(a.wear[slot])
			if not a.has("plate"):
				a["plate"] = {}
			a.plate[id] = maxf(0.0, left - float(WArms.WEAR[id].plate) * GEAR_WEAR / 100.0)
			hurt.append("your " + str(WArms.WEAR[id].get("name", "plate")).to_lower())
	if not hurt.is_empty():
		lines.append("The fall has knocked %s about." % _and(hurt))
	# The hand goes rusty with the gun it fell holding (a green hand has nothing to forget)
	if g != "" and w.skills and w.skills.use_level(g) > 0:
		rust[g] = RUST_HOURS
		lines.append("Your hands have half forgotten the %s. It will come back in a day." % _gun_name(g))
	# Fallen in the dark: the next night knows where to find you
	if w.night:
		dark_night = int(w.nights) + 2
		lines.append("The dark saw you fall. Tomorrow night it will find you sooner.")
	_apply()
	return lines


## A fall in a fellowship, waiting to be raised: how long before one bleeds out.
func on_down() -> float:
	if not w.night:
		return BLEED_FIRST
	var n := int(w.nights) + 1
	if downs_night == n:
		downs += 1
	else:
		downs_night = n
		downs = 1
	return BLEED_AGAIN if downs >= 2 else BLEED_FIRST


## Raised by a friend: one gets up, but not whole.
func on_raised() -> void:
	var k := add_wound()
	w.hud.notify("You are up, but the fall stays with you: %s." % WOUNDS[k].name.to_lower())


## Raising a friend takes it out of the one who does it.
func on_raise_other() -> void:
	w.rest = maxf(0.0, float(w.rest) - RAISE_REST)


## Night falls: a word for one the dark remembers.
func on_nightfall() -> void:
	if int(w.nights) + 1 == dark_night:
		w.hud.notify("The dark remembers where you fell. Tonight it will find you sooner.")


# ------------------------------------------------------------------ the healer

func treat_cost() -> int:
	return TREAT_COST * wound_count()


func treat() -> String:
	var cost := treat_cost()
	if cost <= 0:
		return "\"There is nothing broken in you that I can mend.\""
	if w.inv.count("salt") < cost:
		return "\"%d salt for %s. Bones take more than herbs.\"" % [cost, describe()]
	w.inv.take("salt", cost)
	wounds.clear()
	_apply()
	w.player.health = w.player.max_health
	w.hud.set_health(1.0, true)
	return "She sets what is cracked and binds it tight, and makes you hold still while it takes. \"You fell. Do not make a habit of it.\""


# ------------------------------------------------------------------ the graves (host)

func _graves() -> Dictionary:
	if not w.flags.get("graves") is Dictionary:
		w.flags["graves"] = {}
	return w.flags.graves


func _now_h() -> float:
	return float(w.day) * 24.0 + float(w.clock)


## Host: a grave was laid. by: the name of the one who fell there.
func grave_made(sid: String, by: String) -> void:
	_graves()[sid] = {"t": _now_h(), "by": by, "guard": -1}


func _tidy() -> void:
	var g := _graves()
	for sid in g.keys():
		if not w.satchels.has(sid):
			g.erase(sid)


## Host, at dusk: graves that have lain out long enough lose a share to the scavengers.
func dusk_graves() -> void:
	if not Net.authority():
		return
	_tidy()
	var g := _graves()
	var wanted: Dictionary = w.quests.wanted_items() if w.quests else {}
	for sid in g:
		var rec: Dictionary = g[sid]
		if _now_h() - float(rec.get("t", _now_h())) < GRAVE_GRACE:
			continue
		var data: Array = w.containers.get(sid, []).duplicate(true)
		var can: Array = []
		for i in data.size():
			var it = data[i]
			if it is Array and Items.info(str(it[0])).get("kind", "") != "quest" and not wanted.has(str(it[0])):
				can.append(i)
		if can.is_empty():
			continue
		can.shuffle()
		var take := ceili(can.size() * GRAVE_SHARE)
		for j in take:
			data[can[j]] = null
		w.shared("_w_cont", [sid, data])
		w.shared("_w_scavenged", [str(rec.get("by", "")), w.satchels[sid].pos])


## Host, now and then by night: a grave someone draws near gets its sitter, once a night.
func guard_tick(delta: float) -> void:
	if not Net.authority() or not w.night:
		return
	_guard_t -= delta
	if _guard_t > 0.0:
		return
	_guard_t = 2.0
	var g := _graves()
	var n := int(w.nights) + 1
	for sid in g:
		var rec: Dictionary = g[sid]
		if int(rec.get("guard", -1)) == n or not w.satchels.has(sid):
			continue
		var p: Vector3 = w.satchels[sid].pos
		if w.settlement_at(p, w.TOWN_SAFE) != "" or w.base_at(p) >= 0:
			continue   # what lies in a town's watch, or in a camp, is let be
		var near := false
		for t in w.targets():
			if t.global_position.distance_to(p) < GUARD_NEAR:
				near = true
				break
		if not near:
			continue
		if spawn_guard(p) != null:
			rec["guard"] = n
			w.shared("_w_grave_guard", [p])


## The form that comes to sit on a grave: one of the land's heavier ones, and past the first ring a champion.
func spawn_guard(p: Vector3):
	var roster: Array = w.forms_at(p)
	var hard: Array = roster.filter(func(f): var sp: Dictionary = LesserSpeeb.KINDS.get(f, {}); return float(sp.get("hp", 0.0)) >= 150.0 or str(sp.get("role", "")) == "gun")
	var pool: Array = hard if not hard.is_empty() else roster
	if pool.is_empty():
		return null
	var e = w._spawn_one(str(pool[randi() % pool.size()]), p, 2.5, 5.0, true, false)
	if e == null:
		return null
	e.set_meta("raid", true)
	e.set_meta("night_raid", true)
	e.set_meta("grave_guard", true)
	if w.tier_at(p) >= 2 and e.champion == "" and e.boss == "":
		e.become_champion(LesserSpeeb.CHAMPION.keys()[randi() % LesserSpeeb.CHAMPION.size()])
	return e


# ------------------------------------------------------------------ words

static func _gun_name(g: String) -> String:
	return str(ArmsDB.GUNS.get(g, {}).get("name", g))


static func _and(bits: Array) -> String:
	if bits.size() <= 1:
		return "".join(bits)
	return ", ".join(bits.slice(0, bits.size() - 1)) + " and " + str(bits[-1])
