class_name WMouth
extends Node
## The ninth vigil. When the Beacon of Stillness takes, the thing that swallowed the ninth beacon comes up out of
## the Mouth to put it out: the Voice Below, that spoke to Gallowmere and asked for the eight fires. It rises at
## the lip a little way past the bowl, and the fight is a great one's (enemy.gd, "boss_mouth"): it pours itself
## over the flame (a smother the fellowship must break by striking it hard), calls up the fouled once wroth, and
## throws all it has left when low. Three smothers that land put the flame out. The flame holds only when the
## Voice falls: the vigil's time runs down as any other's, then the bowl waits for it.
## Gallowmere stands on the lip behind the bowl, as Corvin promised: a few of its people with lamps and rifles,
## who pick off what runs at the flame (never the Voice itself).
## With the Lay of the Ninth told (WHeralds.LIP_FLAG), Brynja the skald stands with them and says the names of the
## ninth beacon's keepers, whom the Voice wears: the flame bears one smother more before it goes out.
## With the Penitents let come (the road ledger, 13: WPenitents.on_lip), Aldo Kross and his three stand behind the
## line, and Hesper's lamp and Ban's questions keep Gallowmere's rifles quicker: a shot every PENITENT_SHOT.

const RISE_AT := 12.0      ## seconds into the vigil before it comes up
const RISE_AGAIN := 10.0   ## if it is unmade without falling (all fled far, a dawn), it comes up again after this
const SMOTHERS := 3        ## landed smothers that put the flame out
const PUSH := 25.0         ## seconds of vigil each landed smother drives the flame back
const SHOT_EVERY := 6.0    ## Gallowmere's rifles: a shot this often
const SHOT_REACH := 45.0
const SHOT_HARM := 45.0    ## (times the land's danger, as a form's health is)
const FOLK := 4
const LAY_SMOTHERS := 1    ## the smothers more the flame bears with Brynja on the lip
const PENITENT_SHOT := 4.0 ## Gallowmere's rifles, with the Penitents on the lip

var w
# Host: the fight
var t := 0.0
var beast = null
var spot := Vector3.INF
var fell := false
var smothers := 0
var next_rise := RISE_AT
var _rising := -1.0
var _shot_t := 4.0
var _told_wroth := false
# Every machine: what is shown
var _folk: Array = []
var _pen: Array = []         ## the Penitents on the lip, behind the line
var _beam: MeshInstance3D
var _smother_told := false


func setup(world) -> WMouth:
	w = world
	name = "Mouth"
	return self


## Its look, on every machine: the great worm's body black as the Mouth (see SCANS), and about it, still lit,
## the lamps of the ninth beacon's keepers that it swallowed with the tower, turning slowly round it.
static func dress(e: Node3D) -> void:
	var pivot := Node3D.new()
	pivot.name = "KeepersLamps"
	pivot.position = Vector3(0, 3.0, 0)
	e.add_child(pivot)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.92, 1.0)
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	for k in 5:
		var a := TAU * k / 5.0
		var lamp := MeshInstance3D.new()
		lamp.mesh = sm
		lamp.material_override = m
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.position = Vector3(cos(a) * 5.5, sin(a * 2.0) * 1.2, sin(a) * 5.5)
		pivot.add_child(lamp)
		if k % 2 == 0:
			var l := OmniLight3D.new()
			l.light_color = Color(0.7, 0.82, 1.0)
			l.light_energy = 1.4
			l.omni_range = 9.0
			lamp.add_child(l)
	var tw := pivot.create_tween().set_loops()
	tw.tween_property(pivot, "rotation:y", TAU, 11.0).as_relative()


# ------------------------------------------------------------------ host

## Every machine, as the ninth flame takes: the fight is set to begin, and Gallowmere comes to the lip.
func begin() -> void:
	t = 0.0
	fell = false
	smothers = 0
	beast = null
	next_rise = RISE_AT
	_rising = -1.0
	_told_wroth = false
	_smother_told = false
	spot = rise_spot()
	_place_folk()
	if not Net.dedicated and w.player.global_position.distance_to(bowl()) < 150.0:
		w.hud.say("Corvin, from the lip: \"Gallowmere is here. We stand with you, as we should have stood with them. Keep your eyes on the flame.\"" +
			("\n\nBrynja, beside him: \"And Hearthholm. I have three names for it, when it comes.\"" if lay() else "") +
			("\n\nAldo Kross, at the back: \"All four of us. Count us.\"" if penitents() else ""), 7.0)


## Whether Brynja stands on the lip to say the keepers' names (the Lay of the Ninth told).
func lay() -> bool:
	return w.flags.has(WHeralds.LIP_FLAG)


## Whether the Penitents stand on the lip (the road ledger, 13: let walk with the pilgrim to the ninth vigil).
func penitents() -> bool:
	return w.get("penitents") != null and w.penitents.on_lip()


## How often Gallowmere's rifles shoot.
func shot_every() -> float:
	return PENITENT_SHOT if penitents() else SHOT_EVERY


## How many landed smothers put the flame out.
func most_smothers() -> int:
	return SMOTHERS + (LAY_SMOTHERS if lay() else 0)


## Every machine, as the ninth vigil ends (held or not).
func end() -> void:
	for f in _folk:
		if is_instance_valid(f):
			f.queue_free()
	_folk = []
	for f in _pen:
		if is_instance_valid(f):
			f.queue_free()
	_pen = []
	_unbeam()
	if Net.authority() and is_instance_valid(beast) and beast.is_alive():
		beast.die(false)   # the flame is out: it goes back down
	beast = null


func bowl() -> Vector3:
	return w.beacon_nodes[8].pos


## The lip: past the bowl, away from the waste it looks over, on dry ground.
func rise_spot() -> Vector3:
	var b := bowl()
	var out := Vector2(b.x, b.z) - WPlaces.start
	out = out.normalized() if out.length() > 1.0 else Vector2(0, -1)
	for k in 12:
		var a := (k / 2) * 0.4 * (1 if k % 2 == 0 else -1)
		var q := Vector2(b.x, b.z) + out.rotated(a) * 26.0
		if not w.terrain.is_water(q.x, q.y, 2.0):
			return Vector3(q.x, w.terrain.height_at(q.x, q.y) + 2.5, q.y)
	return b + Vector3(out.x, 0, out.y) * 26.0 + Vector3(0, 2.5, 0)


## Host, each moment of the ninth vigil.
func host_tick(delta: float) -> void:
	t += delta
	if beast != null and (not is_instance_valid(beast) or not beast.is_alive()):
		# Slain (it was worn to nothing), or only unmade (it comes up again)
		var slain: bool = is_instance_valid(beast) and beast.hp <= 0.5
		var at: Vector3 = beast.global_position if is_instance_valid(beast) else spot
		beast = null
		if slain and not fell:
			fell = true
			w.shared("_w_mouth_down", [at])
		elif not fell:
			next_rise = t + RISE_AGAIN
	if fell:
		return
	_shot_t -= delta
	if _shot_t <= 0.0:
		_shot_t = shot_every()
		_gallow_shot()
	if beast == null and _rising < 0.0 and t >= next_rise:
		_rising = 2.5
		w.shared("_w_mouth_rise", [spot])
	if _rising >= 0.0:
		_rising -= delta
		if _rising < 0.0:
			beast = w.spawn_at("boss_mouth", spot)
			if beast:
				beast.set_meta("raid", true)
				beast.set_meta("bowl", bowl() + Vector3(0, 1.5, 0))
				beast.set_meta("tether", spot)
	if is_instance_valid(beast) and beast._wroth and not _told_wroth:
		_told_wroth = true
		w.shared("_w_note", ["The fouled climb up out of the Mouth after it: the drowned, and the kelp-wound."])


## Whether the bowl must still wait, its time run down, for the Voice to fall.
func holds() -> bool:
	return not fell


## Host: a smother landed. The flame is driven back, and at the third it goes out.
func smothered() -> void:
	smothers += 1
	if smothers >= most_smothers():
		_flame_out()
		return
	if w.vigils.has(8):
		w.vigils[8] = float(w.vigils[8]) + PUSH
	var name_said := ""
	if lay() and smothers <= WHeralds.HERALDS.size():
		name_said = "Brynja calls out over the lip: \"%s!\" The Voice flinches from its own lamp, and the flame steadies. " % \
			str(WHeralds.HERALDS.values()[smothers - 1].name).get_slice(" the ", 0)
	w.shared("_w_note", [name_said + "The flame gutters under it, and shrinks. Break the next smother: %d more and it goes out." % (most_smothers() - smothers)])


func _flame_out() -> void:
	var i := 8
	var paid: Dictionary = w.vigil_paid.get(i, {})
	w.vigil_paid.erase(i)
	if not paid.is_empty():
		Net.call_peer(int(paid.by), "_w_give", [paid.items])   # nothing poured is lost for good
	w.fronts.erase(i)
	w.shared("_w_note", ["The Voice Below closes over the bowl, and the ninth flame goes out."])
	w.shared("_w_vigil_end", [i, false])


## Gallowmere's rifles: the nearest of what runs at the flame takes a shot (never the Voice: that is yours).
func _gallow_shot() -> void:
	if _folk_spots().is_empty():
		return
	var b := bowl()
	var best = null
	var bd := SHOT_REACH
	for e in w.enemies:
		if is_instance_valid(e) and e.is_alive() and e.boss == "" and not e.hidden:
			var d: float = e.global_position.distance_to(b)
			if d < bd:
				bd = d
				best = e
	if best == null:
		return
	var from: Vector3 = _folk_spots()[randi() % FOLK] + Vector3(0, 1.5, 0)
	LesserSpeeb.harm_kind = "bullet"
	best.hurt(LesserSpeeb.HP_K * SHOT_HARM * float(Wasteland.TIER_HP[w.tier_at(b) - 1]), (best.global_position - from).normalized())
	LesserSpeeb.harm_kind = ""
	w.shared("_w_gallow_shot", [from, best.global_position + Vector3(0, 1.0, 0)])


# ------------------------------------------------------------------ every machine: what is seen

## Where Gallowmere's people stand: in a line behind the bowl, on the waste's side of it.
func _folk_spots() -> Array:
	if spot == Vector3.INF:
		return []
	var b := bowl()
	var back := b - spot
	back.y = 0.0
	back = back.normalized()
	var side := back.cross(Vector3.UP)
	var out: Array = []
	for k in FOLK:
		var p: Vector3 = b + back * 9.0 + side * (k - (FOLK - 1) * 0.5) * 3.2
		p.y = w.terrain.height_at(p.x, p.z)
		out.append(p)
	return out


func _place_folk() -> void:
	for f in _folk:
		if is_instance_valid(f):
			f.queue_free()
	_folk = []
	if Net.dedicated:
		return
	var spots := _folk_spots()
	for k in spots.size():
		var n := Node3D.new()
		w.add_child(n)
		n.global_position = spots[k]
		var to: Vector3 = spot - n.global_position
		n.rotation.y = atan2(to.x, to.z)
		var fig := Figure.new().setup(Figure.townsman(("gallow_lip_%d" % k).hash() if k > 0 else "corvin".hash(), "gallowmere"))
		n.add_child(fig)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.45)
		l.light_energy = 1.2
		l.omni_range = 6.0
		l.position = Vector3(0.4, 1.3, 0.3)
		n.add_child(l)
		var lab := Label3D.new()
		lab.text = "Corvin, Warden of Gallowmere" if k == 0 else "Gallowmere"
		if k == spots.size() - 1 and lay():
			# Brynja the skald takes the end of the line (the Lay of the Ninth)
			fig.queue_free()
			n.add_child(Figure.new().setup(Figure.townsman("brynja".hash(), "hearthholm")))
			lab.text = "Brynja, Skald of Hearthholm"
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.font_size = 28
		lab.pixel_size = 0.004
		lab.position = Vector3(0, 2.15, 0)
		lab.modulate = Color(0.9, 0.85, 0.75, 0.8)
		n.add_child(lab)
		_folk.append(n)
	_place_penitents(spots)


## The Penitents, in a line of their own behind Gallowmere's, Hesper's lamp among them.
func _place_penitents(spots: Array) -> void:
	for f in _pen:
		if is_instance_valid(f):
			f.queue_free()
	_pen = []
	if not penitents() or spots.is_empty():
		return
	var back: Vector3 = bowl() - spot
	back.y = 0.0
	back = back.normalized()
	var side := back.cross(Vector3.UP)
	var names: Array = WPenitents.NAMES
	for i in names.size():
		var p: Vector3 = bowl() + back * 12.5 + side * (i - (names.size() - 1) * 0.5) * 2.4
		p.y = w.terrain.height_at(p.x, p.z)
		var n := Node3D.new()
		w.add_child(n)
		n.global_position = p
		var to: Vector3 = spot - p
		n.rotation.y = atan2(to.x, to.z)
		n.add_child(Figure.new().setup(WPenitents.look_of(str(names[i]))))
		if names[i] == "Hesper":
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.78, 0.5)
			l.light_energy = 1.2
			l.omni_range = 7.0
			l.position = Vector3(0.35, 1.1, 0.2)
			n.add_child(l)
		if i == 0:
			var lab := Label3D.new()
			lab.text = "The Penitents"
			lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lab.font_size = 28
			lab.pixel_size = 0.004
			lab.position = Vector3(0, 2.15, 0)
			lab.modulate = Color(0.9, 0.85, 0.75, 0.8)
			n.add_child(lab)
		_pen.append(n)


func rise_fx(at: Vector3) -> void:
	spot = at
	w.sfx("great_roar", 10, at, 0.55)
	w.sfx("horror_deep", 6, at, 0.7)
	w.sfx("boom", 6, at, 0.5)
	w._w_slam_fx(at, 12.0)
	if Net.dedicated:
		return
	var d: float = w.player.global_position.distance_to(at)
	if d < 160.0:
		w.player.shake(0.5)
		w.hud.alert_banner("The Voice Below", "It comes up out of the Mouth to put the flame out. When it pours itself over the bowl, strike it hard to break the smother.")


## state 0: it begins to pour (from its mouth to the bowl, secs long); 1: broken off; 2: landed.
func smother_fx(state: int, from: Vector3, to: Vector3, secs: float) -> void:
	_unbeam()
	if Net.dedicated:
		return
	var near: bool = w.player.global_position.distance_to(to) < 150.0
	match state:
		0:
			_beam = MeshInstance3D.new()
			var cm := CylinderMesh.new()
			var len := from.distance_to(to)
			cm.top_radius = 0.6
			cm.bottom_radius = 1.4
			cm.height = len
			_beam.mesh = cm
			var m := StandardMaterial3D.new()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(0.03, 0.02, 0.05, 0.8)
			_beam.material_override = m
			_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.add_child(_beam)
			_beam.global_position = (from + to) * 0.5
			var dir := (to - from).normalized()
			if absf(dir.dot(Vector3.UP)) < 0.99:
				_beam.look_at(to, Vector3.UP)
				_beam.rotate_object_local(Vector3.RIGHT, PI / 2)
			var tw := _beam.create_tween()
			tw.tween_property(m, "albedo_color:a", 0.95, secs)
			w.sfx("whispers", 4, to, 0.7)
			if near:
				if not _smother_told:
					_smother_told = true
					w.hud.alert_banner("It pours itself over the flame", "Strike the Voice Below hard while it pours, or the flame is driven back.")
		1:
			w.sfx("bell", -2, to, 1.2)
		2:
			w.sfx("dissolve", 4, to, 0.6)
			var fl: Node3D = w.beacon_nodes[8].flame
			fl.scale = Vector3.ONE * 0.3


func _unbeam() -> void:
	if is_instance_valid(_beam):
		_beam.queue_free()
	_beam = null


func shot_fx(from: Vector3, to: Vector3) -> void:
	if Net.dedicated:
		return
	w.folk_shot("carbine", from, to, "rifle", -6)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.03
	cm.height = from.distance_to(to)
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.85, 0.5, 0.9)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi)
	mi.global_position = (from + to) * 0.5
	if absf((to - from).normalized().dot(Vector3.UP)) < 0.99:
		mi.look_at(to, Vector3.UP)
		mi.rotate_object_local(Vector3.RIGHT, PI / 2)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.2)
	tw.tween_callback(mi.queue_free)


## Every machine: the Voice Below has fallen back into the dark. The big moment, the pilgrims' rewards, and (the
## host) its spoils: a satchel for each, with the trophy.
func fall(at: Vector3) -> void:
	fell = true
	_unbeam()
	w.flags["mouth_felled"] = int(w.day)
	w.sfx("great_roar", 12, at, 0.45)
	w.sfx("boom", 8, at, 0.4)
	w.sfx("choir", 2, at)
	if Net.authority():
		w.drop_for_each(at, func():
			return Items.roll("corpse", 8, w._gen) + [["t_mouth", 1], ["fittings_storied", 1], ["salt", 120]])
		w.autosave_soon(2.0)
	if Net.dedicated:
		return
	if w.player.relics:
		w.player.relics.add_faith(Wasteland.FAITH_GREAT)
	if w.player.global_position.distance_to(at) < 160.0:
		w.player.shake(0.8)
		w.hud.title_card("The Mouth is held", "The Voice Below falls")
		w.award("kill_boss")
		w.skills.points += 1
		Game.gain_pxp(500)
		w.ui.skills_changed()
		w.hud.notify("The Voice Below goes back down into the dark, and does not answer.\nA point of skill is yours to spend [%s]." % Game.key_text("skills"))
		w.player.health = w.player.max_health
		w.hud.set_health(1.0, true)
		w.autosave_soon(4.0)
	if w.player.global_position.distance_to(at) < 160.0:
		get_tree().create_timer(6.0, false).timeout.connect(func():
			if is_instance_valid(w) and is_instance_valid(w.hud):
				w.hud.say("Corvin: \"It has gone back down. I have waited all my life to hear it quiet.\"", 6.0))


# ------------------------------------------------------------------ testing

func _frames(n: int) -> void:
	for k in n:
		await get_tree().physics_frame


func _wait_beast(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not is_instance_valid(beast) and (Time.get_ticks_msec() - t0) < secs * 1000.0:
		await get_tree().process_frame
	await _frames(4)


## Testing aid (call=debug_vigils): each beacon's vigil draws from its own land and danger (the first gentle),
## a fouled bowl sends the drowned, and the ninth's great one rises, smothers (broken off by harm, or landing),
## calls up the fouled, turns to its last loop, keeps the bowl waiting while it lives, falls, and the ninth holds.
## Three landed smothers put the flame out and the oil goes back. Its strength grows with the fellowship.
func debug_vigils() -> void:
	while not w.ready_world:
		await get_tree().create_timer(1.0).timeout
	w.clock = 12.0
	w.player.max_health = 1000000.0
	w.player.health = 1000000.0
	for e in w.enemies:
		if is_instance_valid(e):
			e.die(false)
	# Each beacon's roster: its land's forms at its danger; the first gentle
	var rosters := true
	var seen := {}
	for i in 9:
		var b: Vector3 = w.beacon_nodes[i].pos
		var land: String = w.land_at(b)
		var tier: int = w.tier_at(b)
		var r := WVigils.roster(w, i)
		var good: bool
		if i == 0:
			good = r == WVigils.GENTLE
		elif w.gentle_at(b):
			good = r.all(func(k): return k in Wasteland.GENTLE_FORMS)
		else:
			var src: Array = Wasteland.BIOME_FORMS.get(land, [])
			good = r.all(func(k): return k in src and int(LesserSpeeb.FORM_TIER.get(k, 1)) <= tier and not k in WVigils.SKIP) and r != WVigils.GENTLE
		rosters = rosters and good
		var kinds := {}
		for k in r:
			kinds[k] = true
		seen[str(kinds.keys())] = true
		print("VIGILS beacon %d %s land=%s tier=%d roster=%s good=%s" % [i + 1, WPlaces.BEACONS[i].name, land, tier, kinds.keys(), good])
	var lands: bool = seen.size() >= 4
	# After the turn with five lit, the dark bowls are fouled: every third wave climbs up from the deep
	w.lit = [0, 1, 2, 3, 4]
	w.flags["turned"] = true
	for i in 5:
		w.flags["clean_%d" % i] = true
	w.flags["most_lit"] = 5
	var fouled := not WVigils.is_fouled(w, 1) and not WVigils.fouled_wave(w, 1, 2)
	for i in [5, 6, 7]:
		var fw: Array = WVigils.wave(w, i, 4, 2)
		var plain: Array = WVigils.wave(w, i, 4, 0)
		var all_fouled: bool = fw.all(func(k): return k in WVigils.FOULED or k in WVigils.FOULED_DEEP)
		fouled = fouled and WVigils.is_fouled(w, i) and all_fouled and fw.size() == 4 and plain.size() == 4
		print("VIGILS fouled beacon %d wave=%s then=%s" % [i + 1, fw, plain])
	# The ninth: the eight burn
	w.lit = [0, 1, 2, 3, 4, 5, 6, 7]
	for i in 8:
		w.flags["clean_%d" % i] = true
	w.flags["most_lit"] = 8
	var bowl_at := bowl()
	w.player.place(bowl_at + Vector3(4, 1.5, 0), 0.0)
	await get_tree().create_timer(1.0).timeout
	# First, a flame put out: three smothers land, and what was poured goes back
	var oil0: int = w.inv.count("beacon_oil")
	w.vigil_paid[8] = {"by": Net.me(), "items": [["beacon_oil", 1]]}
	w._w_vigil(8, 150.0)
	next_rise = 0.2
	await _wait_beast(8.0)
	var rose1 := is_instance_valid(beast)
	smothered()
	smothered()
	var still_lit: bool = w.vigils.has(8)
	smothered()
	await get_tree().create_timer(0.5).timeout
	var out: bool = rose1 and still_lit and not w.vigils.has(8) and not 8 in w.lit and w.inv.count("beacon_oil") == oil0 + 1 and (beast == null or not beast.is_alive())
	for e in w.enemies:
		if is_instance_valid(e):
			e.die(false)
	await get_tree().create_timer(0.5).timeout
	# Now kept: it rises at the lip, Gallowmere stands behind the bowl
	w.vigil_paid[8] = {"by": Net.me(), "items": [["beacon_oil", 1]]}
	w._w_vigil(8, 150.0)
	next_rise = 0.2
	await _wait_beast(8.0)
	var rose: bool = is_instance_valid(beast) and beast.boss == "boss_mouth" and beast.global_position.distance_to(bowl_at) > 15.0
	var folk: bool = _folk.size() == FOLK
	var e: LesserSpeeb = beast
	if e == null:
		print("VIGILS rose=false all=false")
		get_tree().quit()
		return
	e._gap = 999.0   # its own loop waits: the test runs its ways
	var tune: String = w.music.want() if w.music else "none"
	# Its smother, broken by harm while it pours
	e._busy = 0.0
	e._spent = 0.0
	e._smother_start()
	var pouring: bool = e._smother > 0.0
	e.hurt(e.max_hp * (LesserSpeeb.SMOTHER_BREAK + 0.01), Vector3.FORWARD)
	await _frames(3)
	var broken: bool = pouring and e._smother <= 0.0 and e._spent > 0.0 and smothers == 0
	# ...or left to land: the flame is driven back
	e._spent = 0.0
	e._busy = 0.0
	var v0: float = float(w.vigils.get(8, 0.0))
	e._smother_start()
	e._smother = 0.05
	await _frames(12)
	var landed: bool = smothers == 1 and float(w.vigils.get(8, 0.0)) > v0 + 10.0
	# Wroth: it calls up the fouled
	e._spent = 0.0
	e.hurt(e.hp - e.max_hp * 0.45, Vector3.FORWARD)
	await _frames(3)
	var before: int = w.enemies.filter(func(x): return is_instance_valid(x) and x.is_alive() and x.kind == "drowned").size()
	e._busy = 0.0
	e._do_way("brood", w.player)
	await _frames(3)
	var after: int = w.enemies.filter(func(x): return is_instance_valid(x) and x.is_alive() and x.kind == "drowned").size()
	var brood: bool = e._wroth and after >= before + 3
	# Its last loop
	e._spent = 0.0
	e.hurt(e.hp - e.max_hp * 0.2, Vector3.FORWARD)
	await _frames(3)
	var last: bool = e._last and e._smother <= 0.0
	# The time runs out: the bowl waits while it lives
	w.vigils[8] = 0.01
	await get_tree().create_timer(0.6).timeout
	var waits: bool = w.vigils.has(8) and not 8 in w.lit
	# Gallowmere's rifles find what runs at the flame
	var hit := false
	var dr = w.spawn_at("drowned", bowl_at + Vector3(10, 1.5, 0))
	if dr:
		var h0: float = dr.hp
		_gallow_shot()
		hit = not is_instance_valid(dr) or not dr.is_alive() or dr.hp < h0
	# Co-op: shared doings any machine may run, and its strength grown for a fellowship of four
	var shared_ok: bool = ["_w_mouth_rise", "_w_mouth_down", "_w_smother", "_w_gallow_shot", "_w_boss_last"].all(func(m): return w.has_method(m) and not m in Net.HOST_ONLY and Net.CALL_PREFIXES.any(func(p): return m.begins_with(p)))
	var one: float = e.max_hp
	WCrowd.fake = 4
	var four = w.spawn_at("boss_mouth", spot)
	WCrowd.fake = 0
	var grows: bool = four != null and absf(four.max_hp / one - (1.0 + WCrowd.PER_BOSS * (WCrowd.weight_of(4) - 1.0))) < 0.05
	var four_hp: float = four.max_hp if four else -1.0
	if four:
		four.die(false)
	var coop: bool = shared_ok and grows
	print("VIGILS coop shared=%s one=%d four=%d" % [shared_ok, int(one), int(four_hp)])
	# It falls: the title card, the trophy, and the ninth holds
	var had: int = w.inv.count("t_mouth")
	e.last_hitter = Net.me()
	e.hurt(e.hp + 50.0, Vector3.FORWARD)
	await get_tree().create_timer(1.5).timeout
	var trophy: bool = w.inv.count("t_mouth") > had
	for sid in w.satchels:
		var bag := Inventory.new(14)
		bag.from_data(w.containers.get(sid, []))
		trophy = trophy or bag.count("t_mouth") > 0
	var held: bool = fell and 8 in w.lit and not w.vigils.has(8) and w.flags.has("mouth_felled") and _folk.is_empty()
	var all: bool = rosters and lands and fouled and out and rose and folk and broken and landed and brood and last and waits and hit and held and trophy and coop and tune == "seventh"
	print("VIGILS rosters=%s lands=%s fouled=%s out=%s rose=%s folk=%s music=%s broken=%s landed=%s brood=%s last=%s waits=%s gallowmere=%s coop=%s fell=%s trophy=%s hp=%d" % [rosters, lands, fouled, out, rose, folk, tune, broken, landed, brood, last, waits, hit, coop, held, trophy, int(one)])
	print("VIGILS all=%s" % all)
	get_tree().quit()
