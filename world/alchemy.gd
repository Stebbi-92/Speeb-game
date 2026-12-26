class_name WAlchemy
extends RefCounted
## Brewing by a fire. Six things of the waste each hold two hidden virtues. Taste one to learn its
## first; brew two that share a virtue and the draught carries it, and you learn it in both.
## A draught works for a few minutes. Each virtue lies in exactly two things, round in a ring:
## ash-bloom, tuber, salt crystal, bone, tar, heartwood, and back to ash-bloom.

const INGREDIENTS := {
	"herb": ["mend", "breath"],
	"tuber": ["breath", "swift"],
	"salt_crystal": ["swift", "ward"],
	"bone": ["ward", "keen"],
	"tar": ["keen", "fireskin"],
	"heartwood": ["fireskin", "mend"],
}
const EFFECTS := {
	"mend": {"name": "Mending", "text": "wounds close", "mins": 4},
	"breath": {"name": "Long Breath", "text": "breath comes back fast", "mins": 5},
	"swift": {"name": "Swiftness", "text": "a faster stride", "mins": 4},
	"ward": {"name": "Warding", "text": "a quarter less harm", "mins": 4},
	"keen": {"name": "Keenness", "text": "harder blows and shots", "mins": 4},
	"fireskin": {"name": "Fireskin", "text": "fire does not take you", "mins": 5},
}
const BASE := {"salt": 2}   ## the brine every draught is steeped in

## Ale, brewed at the same fire from grain (the birds' feed, malted over the coals), with ash-bloom for the bitter
## in place of hops. Each brew gives a few bottles. Strength is how much it puts in the blood: about one ale
## takes the edge off, three makes one drunk, six puts one on the ground.
const ALES := {
	"ale_bloom": {"cost": {"grain": 4, "herb": 1}, "n": 2, "strength": 0.15},
	"ale_dark": {"cost": {"grain": 3, "tuber": 2}, "n": 2, "strength": 0.18, "food": 12.0},
	"ale_shore": {"cost": {"grain": 3, "salt": 4, "herb": 1}, "n": 3, "strength": 0.12, "stam": 20.0},
	"ale_heartwood": {"cost": {"grain": 6, "heartwood": 1, "herb": 1}, "n": 1, "strength": 0.38},
}

## Drink, in the blood (0 sober, 1 out cold). What is drunk goes to the belly first and into the blood over half a
## minute or so, as in life; the body burns it off at a steady rate, not faster for having more.
const ABSORB := 0.045      ## share of the belly taken into the blood each second
const BURN := 0.0011       ## burned off each second: one ale in a little over two minutes
const TIPSY := 0.08        ## warm, a little braver, a little numb
const DRUNK := 0.32        ## the world sways, the aim wanders, the feet drift
const SMASHED := 0.62      ## stumbling, sick, the eyes doubling
const OUT := 1.0           ## the ground comes up to meet you
const HANGOVER := 240.0    ## seconds the morning after lasts, after a night past DRUNK
const STAGES := [[OUT, "Out cold"], [SMASHED, "Very drunk"], [DRUNK, "Drunk"], [TIPSY, "Tipsy"]]

var w
var known := {}    ## ingredient -> [virtues learned]
var active := {}   ## virtue -> seconds left
var belly := 0.0   ## drink taken but not yet in the blood
var drunk := 0.0   ## drink in the blood (see ALES)
var peak := 0.0    ## the most it reached since sober: past DRUNK, a hangover follows
var hangover := 0.0   ## seconds of it left
var _sway_t := 0.0
var _stumble_t := 8.0
var _sick_t := 30.0
var _out_t := 0.0     ## seconds left on the ground, passed out
var _said := 0        ## the stage last told of, so each is told once on the way up
var stumbles := 0     ## (for the tests)
var sicks := 0        ## (for the tests)


func _init(world) -> void:
	w = world


func knows(ing: String, eff: String) -> bool:
	return eff in known.get(ing, [])


func _learn(ing: String, eff: String) -> bool:
	var k: Array = known.get(ing, [])
	if eff in k:
		return false
	k.append(eff)
	known[ing] = k
	return true


## What the pilgrim knows of a thing, in words: "Mending, ?" until both are learned.
func known_text(ing: String) -> String:
	var bits := []
	for e in INGREDIENTS[ing]:
		bits.append(EFFECTS[e].name if knows(ing, e) else "?")
	return ", ".join(bits)


## Eats one to learn its first unknown virtue. Returns the virtue learned, or "".
func taste(ing: String) -> String:
	if not INGREDIENTS.has(ing) or w.inv.count(ing) < 1:
		return ""
	for e in INGREDIENTS[ing]:
		if not knows(ing, e):
			w.inv.take(ing, 1)
			_learn(ing, e)
			w.hud.notify("You taste the %s. %s." % [Items.iname(ing).to_lower(), EFFECTS[e].name])
			return e
	w.hud.notify("You already know what the %s holds." % Items.iname(ing).to_lower())
	return ""


## The virtues two things share.
static func shared(a: String, b: String) -> Array:
	var out := []
	if a == b or not INGREDIENTS.has(a) or not INGREDIENTS.has(b):
		return out
	for e in INGREDIENTS[a]:
		if e in INGREDIENTS[b]:
			out.append(e)
	return out


func can_brew(a: String, b: String) -> bool:
	return a != b and w.inv.count(a) >= 1 and w.inv.count(b) >= 1 and w.inv.count("salt") >= int(BASE.salt)


## Steeps two things together. Returns the virtue brewed, or "" if they share none (both are spent).
func brew(a: String, b: String) -> String:
	if not can_brew(a, b):
		return ""
	w.inv.take(a, 1)
	w.inv.take(b, 1)
	w.inv.take("salt", int(BASE.salt))
	var sh := shared(a, b)
	if sh.is_empty():
		w.hud.notify("It turns grey and sour. They share nothing.")
		return ""
	var e: String = sh[0]
	_learn(a, e)
	_learn(b, e)
	w.give([["brew_" + e, brew_yield()]])   # (a full pack leaves it on the ground, not in the air)
	w.hud.notify("A draught of %s." % EFFECTS[e].name)
	w.sfx("drink", -8, null, 0.8)
	return e


## Draughts a brew gives: two in an alchemist's hands.
func brew_yield() -> int:
	return 2 if w.trades.is_("alchemist") else 1


## Bottles an ale's brew gives: one more in a cook's or an alchemist's hands.
func ale_yield(id: String) -> int:
	return int(ALES[id].n) + (1 if w.trades.is_("cook") or w.trades.is_("alchemist") else 0) if ALES.has(id) else 0


func drink(id: String) -> bool:
	if ALES.has(id):
		return drink_ale(id)
	var e := id.trim_prefix("brew_")
	if not EFFECTS.has(e) or w.inv.take(id, 1) < 1:
		return false
	active[e] = float(EFFECTS[e].mins) * 60.0
	w.hud.notify("%s: %s for %d minutes." % [EFFECTS[e].name, EFFECTS[e].text, int(EFFECTS[e].mins)])
	w.sfx("drink", -6)
	if e == "keen" or e == "swift":
		w._apply_skills()
	return true


# ------------------------------------------------------------------ ale

func can_brew_ale(id: String) -> bool:
	if not ALES.has(id):
		return false
	for k in ALES[id].cost:
		if w.inv.count(k) < int(ALES[id].cost[k]):
			return false
	return true


## Mashes, boils and bottles an ale at the fire. The cook's hand gets one bottle more.
func brew_ale(id: String) -> bool:
	if not can_brew_ale(id):
		return false
	for k in ALES[id].cost:
		w.inv.take(k, int(ALES[id].cost[k]))
	var n := ale_yield(id)
	w.give([[id, n]])
	w.hud.notify("%d bottles of %s." % [n, Items.iname(id)] if n > 1 else "A bottle of %s." % Items.iname(id))
	w.sfx("drink", -10, null, 0.6)
	return true


func drink_ale(id: String) -> bool:
	if not ALES.has(id) or _out_t > 0.0 or w.inv.take(id, 1) < 1:
		return false
	var a: Dictionary = ALES[id]
	belly += float(a.strength)
	if hangover > 0.0:
		hangover = 0.0
		w.hud.notify("The ache behind the eyes lets go. For now.")
	if a.has("food") and w.get("food") != null:
		w.food = minf(100.0, float(w.food) + float(a.food))
	if a.has("stam") and w.player:
		w.player.stamina = minf(w.player.stamina_max, w.player.stamina + float(a.stam))
	w.sfx("drink", -6, null, randf_range(0.85, 0.95))
	return true


## How drunk, 0 (no more than tipsy) to 1 (about to drop): what sways the view and the aim.
func drunk_k() -> float:
	return clampf((drunk - TIPSY) / (OUT - TIPSY), 0.0, 1.0)


func stage() -> String:
	for st in STAGES:
		if drunk >= float(st[0]):
			return str(st[1])
	return ""


func _ale_tick(delta: float) -> void:
	if belly <= 0.0 and drunk <= 0.0 and hangover <= 0.0 and _out_t <= 0.0:
		return
	var took := belly * minf(1.0, ABSORB * delta)
	belly -= took
	if belly < 0.0005:
		belly = 0.0
	drunk = maxf(0.0, drunk + took - BURN * delta)
	peak = maxf(peak, drunk)
	if drunk <= 0.0 and belly <= 0.0 and peak > 0.0:
		if peak >= DRUNK:
			hangover = HANGOVER
			w.hud.notify("Your head pounds. Water, and a while, will see to it.")
		peak = 0.0
		_said = 0
	if hangover > 0.0:
		hangover = maxf(0.0, hangover - delta)
		if w.player:   # the morning after: no wind in you
			w.player.stamina = minf(w.player.stamina, w.player.stamina_max * 0.7)
	_tell()
	var p = w.player
	if p == null or not is_instance_valid(p) or w.downed:
		_apply_view(0.0)
		return
	if _out_t > 0.0:
		_out_t -= delta
		var fade := clampf(minf(_out_t, 9.0 - _out_t), 0.0, 1.0)
		w.hud.set_fx("dark", 0.97 * fade)
		if _out_t <= 0.0:
			_out_t = 0.0
			w.hud.set_fx("dark", 0.0)
			p.input_locked = false
			w.hud.notify("You come to on the ground. Your mouth tastes of ash.")
		return
	if drunk >= OUT:
		pass_out()
		return
	_apply_view(drunk_k())
	if drunk >= SMASHED:
		_stumble_t -= delta
		if _stumble_t <= 0.0:
			_stumble_t = randf_range(4.0, 10.0) * (1.4 - drunk)
			stumble()
		_sick_t -= delta
		if _sick_t <= 0.0:
			_sick_t = randf_range(25.0, 50.0)
			if randf() < 0.5:
				be_sick()


func _tell() -> void:
	var lines := {"Tipsy": "I'm not drunk. I'm keeping the cold out.", "Drunk": "The ground has started to lean.",
		"Very drunk": "Your feet are somebody else's."}
	var st := stage()
	var lv := ["", "Tipsy", "Drunk", "Very drunk"].find(st)
	if lv > _said and lines.has(st):
		_said = lv
		w.hud.notify(lines[st])


## The feet go out from under one for a moment: a lurch to the side.
func stumble() -> void:
	var p = w.player
	if p == null or p.mount != null or not p.is_on_floor():
		return
	var side: Vector3 = p.global_transform.basis.x * (1.0 if randf() < 0.5 else -1.0)
	p.velocity += side * randf_range(2.5, 4.0) + Vector3.DOWN
	p.shake(0.5)
	stumbles += 1


## What was still in the belly comes back up, and the supper with it. Grim, but it stops more getting in.
func be_sick() -> void:
	belly = 0.0
	if w.get("food") != null:
		w.food = maxf(0.0, float(w.food) - 20.0)
	if w.player:
		w.player.stamina = maxf(0.0, w.player.stamina - 30.0)
		w.player.shake(0.4)
	w.hud.notify("You are sick on your boots.")
	sicks += 1


## Down on the ground for a few seconds, the world gone dark. One wakes a little less drunk.
func pass_out() -> void:
	if _out_t > 0.0 or w.player == null:
		return
	_out_t = 9.0
	drunk = SMASHED + 0.05
	belly = 0.0
	w.player.input_locked = true
	_apply_view(0.0)
	w.hud.notify("The ground comes up to meet you.")


## The view sways and doubles with the drink: the camera's own roll is the player's (drunk), the doubling the veil's.
func _apply_view(k: float) -> void:
	if w.player and w.player.get("drunk") != null:
		w.player.drunk = k
	w.hud.set_fx("drunk", k)


## How much harder guns kick and sway in a drinker's hands (1 sober).
func kick_mult() -> float:
	return 1.0 + 1.3 * drunk_k()


## How much slower the dark gets to one with drink in them: false courage, but courage.
func dread_mult() -> float:
	return 1.0 - 0.4 * clampf(drunk / DRUNK, 0.0, 1.0)


## Feeling warm, and not: past tipsy the frost bites harder, for the blood runs out to the skin.
func cold_mult() -> float:
	return 1.5 if drunk >= TIPSY else 1.0


func on(e: String) -> bool:
	return float(active.get(e, 0.0)) > 0.0


func tick(delta: float) -> void:
	_ale_tick(delta)
	if active.is_empty():
		return
	var gone := []
	for e in active:
		active[e] = float(active[e]) - delta
		if float(active[e]) <= 0.0:
			gone.append(e)
	for e in gone:
		active.erase(e)
		w.hud.notify("The %s wears off." % EFFECTS[e].name.to_lower())
		if e == "keen" or e == "swift":
			w._apply_skills()
	if w.player == null or w.downed:
		return
	if on("mend"):
		w.player.health = minf(w.player.max_health, w.player.health + 1.5 * delta)
	if on("breath"):
		w.player.stamina = minf(w.player.stamina_max, w.player.stamina + 8.0 * delta)


## Drink numbs: past tipsy a blow is felt a little less (a tenth at most).
func harm_mult() -> float:
	return (0.75 if on("ward") else 1.0) * (1.0 - 0.1 * clampf(drunk / DRUNK, 0.0, 1.0))


func damage_mult() -> float:
	return 1.15 if on("keen") else 1.0


## Very drunk, one cannot keep a straight run.
func speed_mult() -> float:
	return (1.2 if on("swift") else 1.0) * (0.88 if drunk >= SMASHED else 1.0)


func to_data() -> Dictionary:
	return {"known": known, "active": active, "belly": belly, "drunk": drunk, "peak": peak, "hangover": hangover}


func from_data(d) -> void:
	known = {}
	active = {}
	belly = 0.0
	drunk = 0.0
	peak = 0.0
	hangover = 0.0
	_said = 0
	if not d is Dictionary:
		return
	belly = maxf(0.0, float(d.get("belly", 0.0)))
	drunk = clampf(float(d.get("drunk", 0.0)), 0.0, OUT - 0.01)
	peak = maxf(drunk, float(d.get("peak", 0.0)))
	hangover = maxf(0.0, float(d.get("hangover", 0.0)))
	var k = d.get("known", {})
	if k is Dictionary:
		for ing in k:
			if INGREDIENTS.has(ing) and k[ing] is Array:
				for e in k[ing]:
					if str(e) in INGREDIENTS[ing]:
						_learn(ing, str(e))
	var a = d.get("active", {})
	if a is Dictionary:
		for e in a:
			if EFFECTS.has(e):
				active[e] = float(a[e])
