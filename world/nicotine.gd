class_name WNicotine
extends Node
## What smoking does to you, beyond steadying the hands (the calm is the player's: calm_for, calm_k).
## A side path, like all of smoking: nothing on the road needs it, and none of it harms you for long.
##
## Modelled loosely on how nicotine works in a real body, with the day's hours as the waste keeps them
## (a game hour is DAY_SECONDS / 24 of play):
## - Each draw puts some nicotine in the lungs; it reaches the blood, and the head, some ten seconds later.
##   A whole cigarette takes in about 1 mg, which lifts the blood some 10 to 15 ng/mL. In a body it halves in
##   about two hours, some twenty times as long as a cigarette lasts; a cigarette here burns for about two of
##   the waste's hours, so the blood here halves in nine (BLOOD_HALF): five cigarettes' length, not
##   twenty, so that a day's ups and downs play out within the day. One after another still adds up, and a
##   night's sleep clears most of it.
## - The quick rise after a draw is the "head rush": a light, swimming moment, strongest for someone who has
##   not smoked in a long while, faint for a habit. The view dims at its edges and sways a little.
## - Too much at once for what you are used to (two or three back to back, or the first ones ever) is the
##   sickness: the head swims, the stomach turns, the hands shake rather than steady. It passes.
## - A habit (tolerance) grows over days of smoking and fades over days without. With a habit, the calm is a
##   little weaker, the rush and the sickness come later, the cough is rarer, and a long while without one
##   brings a craving: hands a touch less steady, until you light one.
## - A cough: a harsh leaf, a deep draw, an unused throat, a winded chest or a drunk one bring it on.
##
## With drink (the beer thread's player.drunk, 0..1, read if it is there): drinking brings the craving on
## sooner; the rush and the sickness hit harder together; a drunk mouth may let the cigarette slip.

var w   ## the world (the wasteland)

const BLOOD_HALF := 9.0     ## game hours for the blood's nicotine to halve
const PER_DRAW := 1.25      ## ng/mL a full draw of plain leaf adds, about ten draws to a cigarette
const TO_BLOOD := 9.0       ## seconds for a draw to reach the blood (lungs to the head)
const HABIT_GROW := 0.012   ## habit gained per game hour, per 10 ng/mL in the blood
const HABIT_HALF := 72.0    ## game hours for a habit to halve without smoking
const SICK_AT := 14.0       ## ng/mL that sickens someone with no habit
const SICK_HABIT := 40.0    ## how much higher a full habit can bear
const CRAVE_AT := 0.25      ## habit past which a long while without one is felt

## Harsher leaf makes one cough more: by kind (the rest are as plain ash-leaf)
const HARSH := {"cig_ember": 1.6, "cig_tar": 1.4, "cig_rust": 1.2, "cig_fine": 0.6, "cig_hollow": 0.8}

var blood := 0.0      ## nicotine in the blood, ng/mL
var lungs := 0.0      ## taken in, on its way to the blood
var habit := 0.0      ## tolerance, 0..1
var rush := 0.0       ## the head rush now, 0..1
var sick := 0.0       ## the sickness now, 0..1
var crave := 0.0      ## the craving now, 0..1
var coughs := 0       ## coughs today (for the journal's line)
var _last_h := -1.0
var _t := 0.0
var _sick_said := false
var _crave_said_h := -100.0
var _fx := {"rush": -1.0, "queasy": -1.0}


func setup(world) -> WNicotine:
	w = world
	name = "Nicotine"
	return self


## A draw on the lit cigarette: how deep (about 0.6 to 1.2), and what leaf.
func on_draw(depth: float) -> void:
	if not is_instance_valid(w.player) or w.smoking == null:
		return
	var sp: Dictionary = w.smoking.spec
	var dose := PER_DRAW * depth * clampf(float(sp.get("power", 1.0)), 0.5, 2.0)
	lungs += dose
	# A cough: a harsh leaf, a deep draw, an unused throat, winded, or drunk
	var harsh := float(HARSH.get(_kind(sp), 1.0))
	var p := 0.03 + 0.35 * pow(1.0 - habit, 2.0)
	p *= harsh * (0.6 + 0.6 * depth)
	var pl = w.player
	if pl.get("stamina") != null and pl.get("stamina_max") != null and float(pl.stamina) < float(pl.stamina_max) * 0.3:
		p += 0.25
	p += 0.1 * drunk()
	if randf() < clampf(p, 0.0, 0.85):
		_cough.call_deferred(clampf(0.5 + 0.5 * depth * harsh - 0.3 * habit, 0.3, 1.3))
		return
	# Drunk enough, it may fall from your lips
	if drunk() > 0.7 and randf() < 0.12 * (drunk() - 0.6) / 0.4:
		_slip.call_deferred()


func _cough(hard: float) -> void:
	if w.smoking == null or not w.smoking_lit():
		return
	w.smoking.cough(hard)
	coughs += 1
	var pl = w.player
	if pl.get("stamina") != null:
		pl.stamina = maxf(0.0, float(pl.stamina) - 6.0 * hard)
	if coughs == 1 or randf() < 0.15:
		w.hud.notify(["It catches in your throat. You cough.", "A harsh one. You cough it out.", "You cough. Your eyes water."][randi() % 3])


func _slip() -> void:
	if w.smoking == null or not w.smoking_lit():
		return
	w.smoking.put_out("slip")
	w.hud.notify("It slips from your lips. You watch it go.")


## The leaf's kind key from a spec (its label for house brands; plain otherwise).
func _kind(sp: Dictionary) -> String:
	for k in w.CIGS:
		var c: Dictionary = w.CIGS[k]
		if is_equal_approx(float(c.burn), float(sp.get("burn", 1.0))) and is_equal_approx(float(c.power), float(sp.get("power", 1.0))) \
				and (c.get("traits", []) as Array) == (sp.get("traits", []) as Array):
			return k
	return "cigarettes"


## How drunk you are (the beer thread's player.drunk, 0..1), or 0 with no drink in the game yet.
func drunk() -> float:
	var pl = w.player if w else null
	if pl == null or not is_instance_valid(pl):
		return 0.0
	var d = pl.get("drunk")
	return clampf(float(d), 0.0, 1.0) if d != null else 0.0


## The blood level that sickens you, for your habit.
func sick_at() -> float:
	return SICK_AT + SICK_HABIT * habit


func _process(delta: float) -> void:
	if Net.dedicated or w == null or not is_instance_valid(w.player):
		return
	_t += delta
	# The world's hours (so a night's sleep or a smoke break passes them too)
	var now: float = float(w.world_hours())
	var dh := 0.0 if _last_h < 0.0 else clampf(now - _last_h, 0.0, 240.0)
	_last_h = now
	# Lungs to blood, quickly; blood away, slowly
	var into := lungs * (1.0 - exp(-delta / TO_BLOOD))
	lungs -= into
	blood += into
	blood *= pow(0.5, dh / BLOOD_HALF)
	# The habit grows with what is in the blood, and fades when there is little
	habit = clampf(habit + HABIT_GROW * blood / 10.0 * dh * (1.0 - habit), 0.0, 1.0)
	if blood < 3.0:
		habit *= pow(0.5, dh / HABIT_HALF)
	var dr := drunk()
	# The rush: how quickly it is rising now, against how used to it you are
	var rate := into / maxf(delta, 0.001)   # ng/mL a second
	var want_rush := clampf(rate * 4.5 * (1.0 - 0.9 * habit) * (1.0 + 0.6 * dr) * (1.0 - clampf(blood / 30.0, 0.0, 0.6)), 0.0, 1.0)
	rush = move_toward(rush, want_rush, delta * (1.5 if want_rush > rush else 0.25))
	# The sickness: too much for your habit
	var over := (blood - sick_at()) / maxf(sick_at() * 0.6, 1.0)
	var want_sick := clampf(over * (1.0 + 0.5 * dr), 0.0, 1.0)
	sick = move_toward(sick, want_sick, delta * (0.08 if want_sick > sick else 0.03))
	if sick > 0.35 and not _sick_said:
		_sick_said = true
		w.hud.notify("Your head swims and your stomach turns. One too many." if dr < 0.3 else "The smoke and the drink together: the ground tilts. Sit a while.")
	elif sick < 0.05:
		_sick_said = false
	# The craving: a habit, little in the blood, and nothing lit (drink brings it on sooner)
	var lit: bool = w.smoking_lit()
	var low := clampf(1.0 - blood / (6.0 + 20.0 * habit), 0.0, 1.0)
	var want_crave := 0.0 if lit or habit < CRAVE_AT else clampf((habit - CRAVE_AT) / (1.0 - CRAVE_AT) * low * (1.0 + 0.8 * dr), 0.0, 1.0)
	crave = move_toward(crave, want_crave, delta * (0.02 * want_crave if want_crave > crave else 0.2))   # a strong want comes on faster
	if crave > 0.5 and now - _crave_said_h > 6.0 and not w.cigs_held().is_empty():
		_crave_said_h = now
		w.hud.notify("You want a smoke. Your fingers find the pack.")
	_apply(delta, dr)


## Onto the player and the view: the hands, the sway, the veil.
func _apply(_delta: float, dr: float) -> void:
	var pl = w.player
	# Sick or craving, the hands shake a little (the steady() spread and sway are multiplied by this)
	pl.set("nic_shake", 0.25 * sick + 0.08 * crave)
	# The head swims: a slow lean and drift of the view
	var swim := 0.6 * rush + 0.8 * sick
	var tt := _t
	pl.set("nic_sway", Vector3(sin(tt * 0.7) * 0.035 + sin(tt * 1.9) * 0.01, sin(tt * 0.5 + 1.0) * 0.03, sin(tt * 0.9 + 2.0) * 0.02) * swim)
	_set_fx("rush", clampf(rush * 0.9 + sick * 0.3, 0.0, 1.0))
	_set_fx("queasy", clampf(sick * (1.0 + 0.3 * dr), 0.0, 1.0))


func _set_fx(param: String, v: float) -> void:
	v = snappedf(v, 0.01)
	if v <= 0.0 and float(_fx[param]) <= 0.0:
		return   # (set every frame while it shows, as other veils may reset the overlay)
	_fx[param] = v
	if w.hud:
		w.hud.set_fx(param, v)


## A line for the journal's smoke page.
func journal_line() -> String:
	if habit >= 0.6:
		return "A habit, and a strong one: they barely touch you now, and you miss them when they are gone."
	if habit >= CRAVE_AT:
		return "Becoming a habit. You think of them between."
	if habit >= 0.08:
		return "Now and then. They still go to your head."
	return ""


func to_data() -> Dictionary:
	return {"blood": snappedf(blood, 0.01), "habit": snappedf(habit, 0.0001)}


func from_data(d) -> void:
	if d is Dictionary:
		blood = clampf(float(d.get("blood", 0.0)), 0.0, 200.0)
		habit = clampf(float(d.get("habit", 0.0)), 0.0, 1.0)
	lungs = 0.0
	_last_h = -1.0
