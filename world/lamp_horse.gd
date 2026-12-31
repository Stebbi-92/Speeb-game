class_name WHorse
extends Area3D
## The Lamp-Horse (0.45): Wendel Brand's two-wheeled iron horse that burns lamp oil (docs/bible/02-gameplay.md).
## Its ledger, found in Wendel's Shed on the salt flats once four fires burn, teaches five parts made at the
## workbench. The frame is set down from the pack, and the machine grows as each part goes on. Fast on hard
## ground, slow in sand, marsh and forest, where it can bog down and must be pushed out. A flask of lamp oil lasts
## a few kilometres; the tank holds three. It is loud: foes hear it from far off. It never goes on boats, through
## waystones or into deep water. Each pilgrim keeps their own, with their own engine block from Wendel's strongbox.
## (0.52) Its hide tyres wear down over some six hours of riding, and only a great one's blows can wreck it; a little
## scrap and hide mend both, where it stands (tend).

## The five parts, in the order they go on, each with the item it is made as and how many it takes.
const PARTS := ["frame", "wheels", "tank", "engine", "seat"]
const PART_ITEM := {"frame": "horse_frame", "wheels": "horse_wheel", "tank": "horse_tank", "engine": "horse_engine", "seat": "horse_seat"}
const PART_N := {"frame": 1, "wheels": 2, "tank": 1, "engine": 1, "seat": 1}
const PART_NAME := {"frame": "the frame", "wheels": "the wheels", "tank": "the tank", "engine": "the engine", "seat": "the seat and bags"}

const TANK := 3.0          ## flasks of lamp oil the tank holds
const KM_A_FLASK := 3.0    ## how far one flask carries it
const HARD := 4.2          ## times the rider's walking pace on roads, salt and ash
const OPEN := 3.0          ## on other firm ground
const SOFT := 1.1          ## in sand, marsh and forest
const THROTTLE := 1.25     ## the run key opens the throttle: this much faster, and it burns as much more
const BOG_CHANCE := 0.05   ## a second at speed on soft ground: the chance it bogs down
const HEARD := 75.0        ## how far foes hear its engine (half again by night)
const HP_MAX := 300.0
const TYRE_HOURS := 6.0    ## (0.52) hours of riding a set of hide tyres lasts (with the throttle open, a fifth less)
const RIMS := 0.6          ## worn through, it rolls on its rims: this much of its pace
const MEND_SCRAP := 8      ## scrap to mend it from a wreck (less for less harm)
const MEND_HIDE := 1       ## and hide, besides
const TYRE_HIDE := 2       ## hide for a new pair of tyres (less for tyres part worn)
const BLOW_K := 0.6        ## of a great one's blow on its rider, what lands on the machine
const BREATH_MAX := 100.0  ## (the rider's gauge shows the tank, as it shows a cat's breath)

var w                      ## the wasteland
var parts: Array = []      ## the parts on it so far, of PARTS
var fuel := 0.0            ## flasks in the tank
var hp := HP_MAX
var tyres := 1.0           ## (0.52) what is left of the hide tyres, 1 new to 0 worn through
var bogged := false
var ridden := false
var face := ""             ## (as a cat has: friends are shown no cat under a rider of this)
var barding := ""
var breath := 0.0          ## the tank, as the gauge reads it
var winded := false        ## dry: the gauge shows it spent
var _body: Node3D
var _label: Label3D
var _wheels: Array = []
var _roll := 0.0
var _speed := 0.0
var _heard_t := 0.0
var _bog_t := 0.0
var _engine: AudioStreamPlayer3D
var _lamp: SpotLight3D
var _last := Vector3.ZERO
var _settle_t := 0.0
var lift_t := 0.0  ## (set on loading) seconds it may still be lifted onto a floor the camp sets down under it
var heard_n := 0           ## (for the checks) times foes were told they heard it


func setup(lvl) -> WHorse:
	w = lvl
	return self


func complete() -> bool:
	return parts.size() >= PARTS.size()


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	monitoring = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.7, 1.1, 2.2)
	cs.shape = sh
	cs.position.y = 0.6
	add_child(cs)
	_body = Node3D.new()
	add_child(_body)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 28
	_label.pixel_size = 0.005
	_label.outline_size = 6
	_label.position.y = 1.7
	_label.modulate = Color(0.95, 0.82, 0.5)
	add_child(_label)
	_engine = AudioStreamPlayer3D.new()
	_engine.unit_size = 14.0
	_engine.max_distance = 140.0
	_engine.bus = Game.bus_of("horse_engine")
	add_child(_engine)
	_last = global_position
	_refresh()


## Draws what is on it: each part as it goes on.
func _refresh() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_wheels.clear()
	draw_frame(w, _body, parts)
	for c in _body.get_children():
		if c.has_meta("wheel"):
			_wheels.append(c)
	if _lamp == null:
		_lamp = SpotLight3D.new()
		_lamp.light_color = Color(1.0, 0.82, 0.55)
		_lamp.spot_range = 26.0
		_lamp.spot_angle = 28.0
		_lamp.light_energy = 0.0
		_lamp.shadow_enabled = false
		_lamp.position = Vector3(0, 1.02, 1.0)
		_lamp.rotation = Vector3(-0.12, PI, 0)   # (a spot shines down its -z: turned to the front)
		add_child(_lamp)
	_label.text = _label_text()
	_label.visible = not ridden
	set_meta("prompt", "" if ridden else _prompt())
	set_meta("hold", 0.0)
	set_meta("on_interact", func(): used())
	var hold := ""
	if complete() and not ridden:
		if fuel < TANK - 0.05 and w.inv.count("oil") > 0:
			hold = "Fill the tank"
		elif needs_tending():
			hold = "Mend it and re-tyre the wheels (%s)" % Items.cost_text(tend_cost())
		elif fuel < TANK - 0.05:
			hold = "Fill the tank"
	set_meta("hold_prompt", hold)
	if complete() and not ridden:
		set_meta("on_hold", func(): fill())
	elif has_meta("on_hold"):
		remove_meta("on_hold")


func _label_text() -> String:
	if not complete():
		return "The Lamp-Horse (%d of %d parts)" % [parts.size(), PARTS.size()]
	var tank := "dry" if fuel <= 0.01 else "%.1f of %d flasks" % [fuel, int(TANK)]
	if wrecked():
		return "The Lamp-Horse (wrecked)"
	var tyre := "tyres worn through" if tyres <= 0.0 else "tyres %d%%" % int(round(tyres * 100.0))
	return "The Lamp-Horse (tank %s, %s%s)" % [tank, tyre, ", battered" if hp < HP_MAX * 0.7 else ""]


func _prompt() -> String:
	if bogged:
		return "Push the Lamp-Horse out"
	if not complete():
		var next := missing()
		return "Fit %s" % PART_NAME[next] if w.inv.count(PART_ITEM[next]) >= int(PART_N[next]) else "The Lamp-Horse: needs %s" % PART_NAME[next]
	if wrecked():
		return "Mend the wrecked Lamp-Horse (%s)" % Items.cost_text(tend_cost())
	return "Ride the Lamp-Horse" if fuel > 0.01 else "The Lamp-Horse: the tank is dry"


## The next part it wants, of PARTS.
func missing() -> String:
	for p in PARTS:
		if not p in parts:
			return p
	return ""


## Interact on it: fit the next part, push it out of the mire, or ride.
func used() -> void:
	if ridden:
		return
	if bogged:
		bogged = false
		w.sfx("carve", -8, global_position, 0.6)
		w.hud.notify("You heave the Lamp-Horse up out of the mire.")
		_refresh()
		return
	if not complete():
		var fitted := 0
		while not complete():
			var next := missing()
			if w.inv.count(PART_ITEM[next]) < int(PART_N[next]):
				break
			w.inv.take(PART_ITEM[next], int(PART_N[next]))
			parts.append(next)
			fitted += 1
		if fitted == 0:
			var next := missing()
			w.hud.notify("It needs %s next (%s at the workbench, from Wendel's ledger)." % [PART_NAME[next], Items.iname(PART_ITEM[next])])
			return
		w.sfx("carve", -6, global_position, 0.5)
		if complete():
			w.hud.title_card("The Lamp-Horse", "Wendel's iron horse is whole")
			w.hud.notify("The last part goes on. Fill its tank with lamp oil (hold [%s]) and it will carry you." % Game.key_text("interact"))
		else:
			w.hud.notify("You fit %s. It wants %s next." % [PART_NAME[parts[-1]], PART_NAME[missing()]])
		_refresh()
		w.autosave_soon(2.0)
		return
	if wrecked():
		tend()
		return
	if fuel <= 0.01:
		w.hud.notify("The tank is dry. Hold [%s] to fill it with lamp oil." % Game.key_text("interact"))
		return
	if tyres <= 0.0:
		w.hud.notify("The tyres are worn through: it rolls on its rims, slowly. Hold [%s] with %d hide to re-tyre it." % [Game.key_text("interact"), TYRE_HIDE])
	w.ride_horse()


## Hold on it: lamp oil from the pack into the tank, a flask at a time, until it is full.
func fill() -> void:
	var n := 0
	while fuel < TANK - 0.05 and w.inv.count("oil") > 0:
		w.inv.take("oil", 1)
		fuel = minf(TANK, fuel + 1.0)
		n += 1
	if n == 0:
		if needs_tending():
			tend()
			return
		w.hud.notify("You have no lamp oil to pour in." if fuel < TANK - 0.05 else "The tank is full.")
		return
	w.sfx("drink", -10, global_position, 0.7)
	w.hud.notify("You pour in %d flask%s of lamp oil. The tank holds %.1f of %d." % [n, "" if n == 1 else "s", fuel, int(TANK)])
	_refresh()
	w.autosave_soon(2.0)


## The pace it carries its rider at, by the ground under it; the run key opens the throttle.
func pace(sprint: bool, _delta: float) -> float:
	if fuel <= 0.0:
		return 0.0
	var base: float = w.player.walk_speed
	if bogged:
		return base * 0.12
	return base * ground_k(global_position) * (THROTTLE if sprint else 1.0) * (RIMS if tyres <= 0.0 else 1.0)


## How fast it goes on the ground here: hard on roads, salt and ash; slow in sand, marsh and forest.
func ground_k(at: Vector3) -> float:
	if w.terrain.road_at(at.x, at.z) > 0.3 or w.settlement_at(at, 0.0) != "":
		return HARD
	var land: String = w.land_at(at)
	if land in ["salt", "ash"]:
		return HARD
	if land in ["dunes", "marsh", "forest"]:
		return SOFT
	return OPEN


func soft_here(at: Vector3) -> bool:
	return ground_k(at) <= SOFT


func _process(delta: float) -> void:
	breath = BREATH_MAX * clampf(fuel / TANK, 0.0, 1.0)
	winded = fuel <= 0.0
	if ridden:
		var p: Player = w.player
		global_position = p.global_position
		rotation.y = p.yaw + PI
		_speed = Vector2(p.velocity.x, p.velocity.z).length()
		_ride_tick(delta)
	else:
		_speed = 0.0
		# Set down, it rests on the ground, or on a base's floor (by the land alone it sank through one)
		_settle_t -= delta
		if _settle_t <= 0.0:
			_settle_t = 0.5
			lift_t = maxf(0.0, lift_t - 0.5)
			var skip: Array = [w.player.get_rid()] if is_instance_valid(w.player) else []
			var g: float = WSteer.stand_y(w, global_position, skip, 3.0 if lift_t > 0.0 else WSteer.FLOOR_UP)
			if absf(global_position.y - g) > 0.05:
				global_position.y = g
	_roll += _speed * delta / 0.55
	for wh in _wheels:
		(wh as Node3D).get_child(0).rotation.x = -_roll
	var run: bool = complete() and ridden and fuel > 0.0
	if run and not _engine.playing:
		_engine.stream = _engine_stream()
		if _engine.stream:
			_engine.play()
	elif not run and _engine.playing:
		_engine.stop()
	if _engine.playing:
		_engine.pitch_scale = 0.8 + clampf(_speed / 20.0, 0.0, 1.0) * 0.7
		_engine.volume_db = -4.0 + clampf(_speed / 20.0, 0.0, 1.0) * 4.0
	_lamp.light_energy = lerpf(_lamp.light_energy, 2.2 if run and w.night else 0.0, minf(1.0, delta * 4.0))


func _engine_stream() -> AudioStream:
	var all: Array = Level.takes_of("horse_engine")
	return all[0] if not all.is_empty() else null


## Ridden: it burns oil by the ground it covers, bogs down in soft ground, is heard far off, and stops at deep water.
func _ride_tick(delta: float) -> void:
	var moved := Vector2(global_position.x - _last.x, global_position.z - _last.z).length()
	_last = global_position
	if moved > 0.0 and moved < 30.0:
		var thr := 1.0 if _speed <= w.player.walk_speed * HARD * 1.05 else THROTTLE
		fuel = maxf(0.0, fuel - moved / (KM_A_FLASK * 1000.0) * thr)
		if _speed > 0.5 and tyres > 0.0:
			tyres = maxf(0.0, tyres - delta / (TYRE_HOURS * 3600.0) * thr)
			if tyres <= 0.0:
				w.hud.notify("The hide tyres are worn through. It rolls on its rims now, slowly: %d hide re-tyres it." % TYRE_HIDE)
		if fuel <= 0.0:
			w.hud.notify("The engine coughs and dies. The Lamp-Horse is dry; it stands where it stopped.")
			w.dismount()
			return
	if w.terrain.is_water(global_position.x, global_position.z, 0.6):
		w.hud.notify("The Lamp-Horse will not go into deep water.")
		w.dismount()
		return
	if not bogged and soft_here(global_position) and _speed > w.player.walk_speed * 0.9:
		_bog_t += delta
		if _bog_t >= 1.0:
			_bog_t = 0.0
			if randf() < BOG_CHANCE:
				bogged = true
				w.hud.notify("The wheels sink and spin. The Lamp-Horse is bogged down: get down and push it out.")
	# Loud: the forms near hear it come
	_heard_t -= delta
	if _heard_t <= 0.0 and _speed > 0.5:
		_heard_t = 1.0
		heard_n += 1
		var reach := HEARD * (1.5 if w.night else 1.0)
		for e in w.enemies:
			if is_instance_valid(e) and e.has_method("hear") and e.global_position.distance_to(global_position) < reach:
				e.hear(global_position, reach)


## What is kept of it: [parts, fuel, hp, x, z, turn, bogged].
func to_data() -> Dictionary:
	var at: Vector3 = Game.world_pos(self)
	return {"parts": parts.duplicate(), "fuel": fuel, "hp": hp, "tyres": tyres, "pos": [at.x, at.z], "yaw": rotation.y, "bogged": bogged}


func from_data(d: Dictionary) -> void:
	parts.clear()
	for p in d.get("parts", []):
		if str(p) in PARTS and not str(p) in parts:
			parts.append(str(p))
	fuel = clampf(float(d.get("fuel", 0.0)), 0.0, TANK)
	hp = clampf(float(d.get("hp", HP_MAX)), 0.0, HP_MAX)
	tyres = clampf(float(d.get("tyres", 1.0)), 0.0, 1.0)   # (older saves: new tyres)
	bogged = bool(d.get("bogged", false))
	rotation.y = float(d.get("yaw", 0.0))


# ------------------------------------------------------------------ wear and mending (0.52)

func wrecked() -> bool:
	return hp <= 0.0


func needs_tending() -> bool:
	return complete() and (hp < HP_MAX - 0.5 or tyres < 0.999)


## What mending it and re-tyring the wheels costs now: scrap and hide for the harm, hide for the tyres' wear.
func tend_cost() -> Dictionary:
	var lost := clampf(1.0 - hp / HP_MAX, 0.0, 1.0)
	var c := {}
	var scrap := int(ceil(MEND_SCRAP * lost - 0.001))
	var hide := (int(ceil(MEND_HIDE * lost - 0.001)) if lost > 0.0 else 0) + int(ceil(TYRE_HIDE * (1.0 - tyres) - 0.001))
	if scrap > 0:
		c["scrap"] = scrap
	if hide > 0:
		c["hide"] = hide
	return c


## Mends it and re-tyres it where it stands, from the pack.
func tend() -> bool:
	var c := tend_cost()
	if c.is_empty():
		return false
	for k in c:
		if w.inv.count(k) < int(c[k]):
			w.hud.notify("To mend the Lamp-Horse you need %s." % Items.cost_text(c))
			w.sfx("deny", -10)
			return false
	for k in c:
		w.inv.take(k, int(c[k]))
	var was_wreck := wrecked()
	hp = HP_MAX
	tyres = 1.0
	w.sfx("carve", -6, global_position, 0.6)
	w.hud.notify("You beat the frame straight and stitch new hide on the wheels. It will carry you again." if was_wreck else "You mend the Lamp-Horse and stitch new hide on its wheels.")
	_refresh()
	w.autosave_soon(2.0)
	return true


## A blow on its rider. Only a great one's lands on the machine: lesser forms cannot hurt the iron.
## Returns true when it is wrecked by it.
func struck(amount: float, great: bool) -> bool:
	if not great or wrecked() or amount <= 0.0:
		return false
	hp = maxf(0.0, hp - amount * BLOW_K)
	if wrecked():
		_refresh()
		return true
	return false


# ------------------------------------------------------------------ how it looks

## The machine drawn in parts, by what is on it: a red-iron frame and forks, two spoked heartwood wheels with hide
## tyres, a tarred iron tank, Wendel's finned engine block, a hide seat with bags, and a lamp up front.
## ("front" alone: the one wheel on the frame in Wendel's Shed.)
## (paint: the frame's paint, if not Wendel's red: the Guild Post's riders ride in indigo, WPost)
static func draw_frame(w, n: Node3D, on: Array, paint: Material = null) -> void:
	var red: Material = paint if paint else WVessels.mat("painted")
	var dark := WVessels.mat("iron", Color(0.7, 0.7, 0.7), 0.5)
	var hide := WVessels.mat("hide")
	var brass := WVessels.mat("brass")
	var tar := WVessels.mat("tar")
	if "frame" in on:
		# The backbone from the head to the rear hub, the down tube, the forks and the bars
		_bar(w, n, Vector3(0, 0.95, 0.75), Vector3(0, 0.55, -0.85), 0.05, red)
		_bar(w, n, Vector3(0, 0.95, 0.75), Vector3(0, 0.42, 0.05), 0.05, red)
		_bar(w, n, Vector3(0, 0.42, 0.05), Vector3(0, 0.55, -0.85), 0.045, red)
		for s in [-1, 1]:
			_bar(w, n, Vector3(s * 0.09, 1.0, 0.8), Vector3(s * 0.09, 0.55, 0.95), 0.03, dark)
			_bar(w, n, Vector3(s * 0.09, 0.55, -0.85), Vector3(s * 0.06, 0.8, -0.35), 0.025, red)
		_bar(w, n, Vector3(-0.38, 1.12, 0.72), Vector3(0.38, 1.12, 0.72), 0.022, dark)
		_bar(w, n, Vector3(0, 0.95, 0.78), Vector3(0, 1.12, 0.72), 0.03, dark)
		for s in [-1, 1]:
			var g: MeshInstance3D = w.cyl(Vector3.ZERO, 0.03, 0.12, hide, false, 0.03, 8)
			WDress._own(n, g)
			g.position = Vector3(s * 0.36, 1.12, 0.72)
			g.rotation.z = PI * 0.5
		# The lamp on the head
		var lp: MeshInstance3D = w.cyl(Vector3.ZERO, 0.09, 0.14, brass, false, 0.07, 10)
		WDress._own(n, lp)
		lp.position = Vector3(0, 1.02, 0.92)
		lp.rotation.x = PI * 0.5
		# Its lens: thick yellowed glass in a brass ring
		var lens: MeshInstance3D = w.cyl(Vector3.ZERO, 0.075, 0.02, _lens_mat(), false, 0.075, 12)
		WDress._own(n, lens)
		lens.position = Vector3(0, 1.02, 0.995)
		lens.rotation.x = PI * 0.5
	if "wheels" in on or "front" in on:
		var fw := Node3D.new()
		WDress._own(n, fw)
		fw.position = Vector3(0, 0.55, 0.95)
		fw.set_meta("wheel", true)
		draw_wheel(w, fw, 0.55)
	if "wheels" in on:
		var rw := Node3D.new()
		WDress._own(n, rw)
		rw.position = Vector3(0, 0.55, -0.85)
		rw.set_meta("wheel", true)
		draw_wheel(w, rw, 0.55)
	if "tank" in on:
		var tk: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.32, 0.22, 0.55), dark, false)
		WDress._own(n, tk)
		tk.position = Vector3(0, 1.0, 0.42)
		tk.rotation.x = -0.25
		for z in [-0.18, 0.18]:
			var seam: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.34, 0.24, 0.03), tar, false)
			WDress._own(tk, seam)
			seam.position.z = z
		for z in [-0.18, 0.18]:
			for x in [-0.12, 0.0, 0.12]:
				var rv: MeshInstance3D = w.cyl(Vector3.ZERO, 0.012, 0.02, brass, false, 0.012, 6)
				WDress._own(tk, rv)
				rv.position = Vector3(x, 0.125, z)
		var cap: MeshInstance3D = w.cyl(Vector3.ZERO, 0.045, 0.05, brass, false, 0.04, 8)
		WDress._own(tk, cap)
		cap.position = Vector3(0, 0.13, 0.12)
	if "engine" in on:
		var eng: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.34, 0.3, 0.42), dark, false)
		WDress._own(n, eng)
		eng.position = Vector3(0, 0.5, 0.0)
		for k in 4:
			var fin: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.42, 0.025, 0.46), dark, false)
			WDress._own(eng, fin)
			fin.position.y = 0.06 + k * 0.05
		for s in [-1, 1]:
			var pipe: MeshInstance3D = w.cyl(Vector3.ZERO, 0.035, 0.9, brass, false, 0.03, 8)
			WDress._own(n, pipe)
			pipe.position = Vector3(s * 0.2, 0.4, -0.45)
			pipe.rotation.x = PI * 0.5 - 0.15
		var crank: MeshInstance3D = w.cyl(Vector3.ZERO, 0.09, 0.08, brass, false, 0.09, 10)
		WDress._own(n, crank)
		crank.position = Vector3(0.21, 0.45, 0.0)
		crank.rotation.z = PI * 0.5
	if "seat" in on:
		var seat: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.3, 0.1, 0.55), hide, false)
		WDress._own(n, seat)
		seat.position = Vector3(0, 0.84, -0.2)
		var post: MeshInstance3D = w.cyl(Vector3.ZERO, 0.03, 0.14, dark, false, 0.03, 8)
		WDress._own(n, post)
		post.position = Vector3(0, 0.74, -0.2)
		for s in [-1, 1]:
			var bag: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.16, 0.32, 0.4), hide, false)
			WDress._own(n, bag)
			bag.position = Vector3(s * 0.27, 0.66, -0.62)
			var flap: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.17, 0.08, 0.38), tar, false)
			WDress._own(bag, flap)
			flap.position.y = 0.13
			for z in [-0.1, 0.1]:
				var strap: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.175, 0.3, 0.03), hide, false)
				WDress._own(bag, strap)
				strap.position = Vector3(0, 0.02, z)
				var buckle: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.18, 0.04, 0.035), brass, false)
				WDress._own(bag, buckle)
				buckle.position = Vector3(0, -0.05, z)
		# A bedroll of sackcloth strapped behind the seat
		var roll: MeshInstance3D = w.cyl(Vector3.ZERO, 0.09, 0.44, WVessels.mat("sack", Color(0.72, 0.64, 0.56)), false, 0.09, 10)
		WDress._own(n, roll)
		roll.position = Vector3(0, 0.95, -0.6)
		roll.rotation.z = PI * 0.5
		for x in [-0.12, 0.12]:
			var band := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.09
			tm.outer_radius = 0.11
			tm.rings = 12
			tm.ring_segments = 4
			band.mesh = tm
			band.material_override = hide
			WDress._own(n, band)
			band.position = Vector3(x, 0.95, -0.6)
			band.rotation.z = PI * 0.5


## A spoked wheel about n's x axis: a heartwood rim, iron spokes, a hide tyre and a hub. Its first child turns.
static func draw_wheel(w, n: Node3D, r: float) -> void:
	var wood := WVessels.mat("planks", Color(0.7, 0.55, 0.45), 0.25)
	var iron := WVessels.mat("iron", Color.WHITE, 0.3)
	var hide := WVessels.mat("hide", Color(0.4, 0.36, 0.34))
	var spin := Node3D.new()
	WDress._own(n, spin)
	var tyre := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.08
	tm.outer_radius = r
	tm.rings = 24
	tm.ring_segments = 8
	tyre.mesh = tm
	tyre.material_override = hide
	tyre.rotation.z = PI * 0.5
	WDress._own(spin, tyre)
	var rim := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = r - 0.13
	rm.outer_radius = r - 0.07
	rm.rings = 24
	rm.ring_segments = 6
	rim.mesh = rm
	rim.material_override = wood
	rim.rotation.z = PI * 0.5
	WDress._own(spin, rim)
	for k in 8:
		var sp: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.02, (r - 0.12) * 2.0, 0.02), iron, false)
		WDress._own(spin, sp)
		sp.rotation.x = k * PI / 8.0
	var hub: MeshInstance3D = w.cyl(Vector3.ZERO, 0.06, 0.14, iron, false, 0.06, 10)
	WDress._own(spin, hub)
	hub.rotation.z = PI * 0.5


static func _bar(w, n: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var len := a.distance_to(b)
	var c: MeshInstance3D = w.cyl(Vector3.ZERO, r, len, m, false, r, 8)
	WDress._own(n, c)
	c.position = (a + b) * 0.5
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD).normalized()
	c.basis = Basis(side, up, side.cross(up)).orthonormalized()


# ------------------------------------------------------------------ the world's side

## The frame from the pack, set down before the pilgrim: the Lamp-Horse begins. One to a pilgrim.
static func set_down(w, item: String) -> bool:
	if item != "horse_frame":
		w.hud.notify("Fit it to the Lamp-Horse's frame: set the frame down, then use it.")
		return false
	if w.horse != null:
		w.hud.notify("You already have a Lamp-Horse. Fit the parts to it.")
		return false
	if w.player.mount != null or w.player.vessel != null:
		w.hud.notify("Get down first.")
		return false
	var at: Vector3 = w.player.global_position - w.player.global_transform.basis.z * 2.2
	if w.terrain.is_water(at.x, at.z, 0.3):
		w.hud.notify("Set it down on dry ground.")
		return false
	if w.inv.take(item, 1) < 1:
		return false
	var h: WHorse = WHorse.new().setup(w)
	h.parts = ["frame"]
	w.horse = h
	w.add_child(h)
	h.global_position = w.gpos(Vector2(at.x, at.z))
	h.rotation.y = w.player.yaw + PI * 0.5
	h._last = h.global_position
	h._refresh()
	w.sfx("carve", -6, h.global_position, 0.5)
	w.hud.notify("You set the iron frame down. Fit the wheels, the tank, the engine and the seat to it, in that order.")
	w.autosave_soon(2.0)
	return true


## Wendel's strongbox, opened for the first time once four fires burn: his ledger. (0.52) The engine blocks are given
## to each pilgrim who opens it, one each (Wasteland._w_shed_block), so a fellowship can build one Lamp-Horse apiece.
static func shed_finds(w, crate_id: String) -> Array:
	var rd: Dictionary = WRares.of(crate_id.trim_suffix("_0"))
	if not crate_id.ends_with("_0") or not rd.get("shed", false):
		return []
	if w.flags.has("rarefind_" + crate_id.trim_suffix("_0")) or not w.has_verb(WRares.SHED_FIRES):
		return []
	return [str(rd.find)]


static var _lens: StandardMaterial3D


## The lamp's glass, shared by every Lamp-Horse.
static func _lens_mat() -> StandardMaterial3D:
	if _lens == null:
		_lens = StandardMaterial3D.new()
		_lens.albedo_color = Color(0.95, 0.88, 0.62)
		_lens.roughness = 0.08
		_lens.metallic = 0.2
	return _lens
