class_name WTrials
extends RefCounted
## The shrine-bowls' own trials (0.40): how the Sun Bowl and the Horn Bowl are kept, and the Frost Bowl warden's
## breath. The Frost Bowl is still a hold (the world's bowl vigil); see WBowls for the three.
## The Sun Bowl ("carry"): it takes oil only under the sun. Its coal is lifted at once by the one who poured, and
## round the bowl a dust wall stands up and spreads; the coal must be carried into the shade of one of the shore's
## towns before the wall comes over its bearer. Partway there the Glass Abbess stands up in the road; while she
## stands, her glare throws the wall on, and the coal will not settle in the shade until she is broken.
## The Horn Bowl ("chase"): the flame stands up and Old Tarkhan's ghost herd takes it out of the bowl and runs round
## the Spine with it. A rider kept close to its lead mare cuts her out; then Tarkhan stands to fight, and his horn
## calls the herd and the grass against the fellowship. Put down, he lets the flame go home to the bowl.
## The host decides; every machine keeps a copy (runs) to show the dust wall, the herd and the prompts. Nothing here
## is saved: a trial cut short by a save is begun again (its oil is kept in the pack of the one who poured, as a
## beacon vigil's is: Wasteland._pack_kept).

var w
var runs := {}          ## land -> {kind, by, t, ...} (every machine; the host's is the one that counts)
var _nodes := {}        ## (every machine) land -> the dust wall's or the herd's node
var _sync_t := 0.0
var _told := {}


func _init(world) -> void:
	w = world


func active(land: String) -> bool:
	return runs.has(land)


## Where a trial under way wants its keepers: the shade for the coal, or the herd (else null).
func target(land: String):
	var r: Dictionary = runs.get(land, {})
	if r.is_empty():
		return null
	if r.kind == "carry":
		return r.goal
	if r.kind == "chase" and str(r.get("phase", "herd")) == "herd":
		return herd_pos(land)
	return null


## The Sun Bowl's goal: the nearest of its shore's towns within reach of the bowl ([key, Vector3]), or [] on a
## world without one.
func carry_goal(land: String) -> Array:
	var bp = w.bowl_pos(land)
	if bp == null:
		return []
	var best: Array = []
	var bd := INF
	for k in WBowls.of(land).get("goal", []):
		if not WPlaces.SETTLEMENTS.has(str(k)):
			continue
		var g: Vector3 = w.gpos(WPlaces.spos(str(k)))
		var d: float = Vector2(g.x, g.z).distance_to(Vector2(bp.x, bp.z))
		if d < WBowls.CARRY_FAR and d < bd:
			bd = d
			best = [str(k), g]
	return best


## The words for where the coal goes: "Shadewell".
func goal_name(land: String) -> String:
	var g := carry_goal(land)
	return str(WPlaces.SETTLEMENTS[g[0]].name) if not g.is_empty() else "the shade"


# ------------------------------------------------------------------ the host

## The host: the oil is in. Refused (and the oil sent back) where the trial cannot be kept now.
func begin(by: int, land: String) -> bool:
	var sb: Dictionary = w.shrine_bowl(land)
	var kind := WBowls.trial(land)
	if sb.is_empty() or runs.has(land):
		return false
	if kind == "carry":
		if w.night:
			Net.call_peer(by, "_w_note", ["The Sun Bowl will not take oil in the dark. It wants the sun on it: come back by day."])
			return false
		if carry_goal(land).is_empty():
			return false
		w.shared("_w_trial", [land, "begin", [by, kind, 0.0, 1.0]])
		return true
	if kind == "chase":
		var ring := _herd_ring(sb.pos)
		w.shared("_w_trial", [land, "begin", [by, kind, randf() * TAU, ring]])
		return true
	return false


## How far out the herd runs: as wide as the dry grass round the bowl allows.
func _herd_ring(at: Vector3) -> float:
	for rad in [WBowls.HERD_RING, WBowls.HERD_RING * 0.75, WBowls.HERD_RING * 0.5]:
		var dry := true
		for k in 16:
			var q := Vector2(at.x, at.z) + Vector2.from_angle(TAU * k / 16.0) * float(rad)
			if w.terrain.is_water(q.x, q.y, 2.0) or w.terrain.height_at(q.x, q.y) < WIsles.SEA_Y + 0.8:
				dry = false
				break
		if dry:
			return float(rad)
	return WBowls.HERD_RING * 0.4


func host_tick(delta: float) -> void:
	if not Net.authority() or runs.is_empty():
		return
	_sync_t -= delta
	var sync := _sync_t <= 0.0
	if sync:
		_sync_t = 1.0
	for land in runs.keys():
		var r: Dictionary = runs[land]
		if r.kind == "carry":
			_carry_tick(land, r, delta, sync)
		elif r.kind == "chase":
			_chase_tick(land, r, delta, sync)


func _bearer(by: int):
	var c = w.player if by == Net.me() else w.avatars.get(by)
	if c == null or not is_instance_valid(c) or not w.targets().has(c):
		return null
	return c


func _carry_tick(land: String, r: Dictionary, delta: float, sync: bool) -> void:
	var sb: Dictionary = w.shrine_bowl(land)
	r.t = float(r.t) + delta
	var c = _bearer(int(r.by))
	if c == null:
		r.lost = float(r.get("lost", 0.0)) + delta
		if float(r.lost) > 4.0:
			_end(land, false, "The coal goes dark in the dust. It wants the bowl again, and the sun.")
		return
	r.lost = 0.0
	var p: Vector3 = c.global_position
	var from_bowl := Vector2(p.x, p.z).distance_to(Vector2(sb.pos.x, sb.pos.z))
	if float(r.t) > WBowls.CARRY_HEAD:
		r.wall = float(r.get("wall", 0.0)) + WBowls.WALL_SPEED * delta
	var ab = r.get("warden")
	var ab_up: bool = ab != null and is_instance_valid(ab) and ab.is_alive()
	# The Abbess: she stands up in the road, partway; while she stands her glare throws the wall on
	if not r.get("risen", false) and from_bowl >= float(r.dist) * WBowls.ABBESS_AT:
		r.risen = true
		var ahead: Vector3 = p + (r.goal - p).normalized() * 34.0
		r.warden = w._bowl_warden_rise(land, sb.pos, ahead)
		r.glare_t = WBowls.GLARE_EVERY * 0.6
	if ab_up:
		r.glare_t = float(r.get("glare_t", WBowls.GLARE_EVERY)) - delta
		if float(r.glare_t) <= 0.0:
			r.glare_t = WBowls.GLARE_EVERY
			if float(r.t) > WBowls.CARRY_HEAD:
				r.wall = float(r.get("wall", 0.0)) + WBowls.GLARE_SURGE
			w.shared("_w_trial", [land, "move", [ab.global_position]])
	# The shore's forms come at the coal now and then, a few at a time
	r.forms_t = float(r.get("forms_t", 4.0)) - delta
	if float(r.forms_t) <= 0.0:
		r.forms_t = WBowls.CARRY_FORMS_EVERY
		if w.alive_count() < WCrowd.ALIVE_CAP:
			var roster: Array = WBowls.of(land).forms
			for k in WCrowd.scale_near(w, p, 2, 60.0):
				var e = w._spawn_near(roster[randi() % roster.size()], p, 28.0, 40.0)
				if e:
					e.set_meta("raid", true)
					e.set_meta("trial", land)
					if e.has_method("seek"):
						e.seek(p, 40.0)
	if sync:
		w.shared("_w_trial", [land, "wall", [float(r.get("wall", 0.0)), int(r.by), float(r.t)]])
	if float(r.get("wall", 0.0)) >= from_bowl:
		_end(land, false, "The dust wall comes over the coal, and it chokes out in your hands. The Sun Bowl is cold again.")
		return
	if Vector2(p.x, p.z).distance_to(Vector2(r.goal.x, r.goal.z)) < WBowls.CARRY_SAFE:
		if ab_up:
			if not r.get("told_abbess", false):
				r.told_abbess = true
				Net.call_peer(int(r.by), "_w_note", ["The coal will not settle while the Abbess sings. Break her glass."])
			return
		_end(land, true, "")


func _chase_tick(land: String, r: Dictionary, delta: float, sync: bool) -> void:
	var sb: Dictionary = w.shrine_bowl(land)
	r.t = float(r.t) + delta
	var near_any := false
	for t in w.targets():
		if (t as Node3D).global_position.distance_to(sb.pos) < WBowls.TRIAL_LOST + float(r.ring):
			near_any = true
	r.gone = 0.0 if near_any else float(r.get("gone", 0.0)) + delta
	if float(r.gone) > WBowls.TRIAL_GONE:
		_end(land, false, "Nobody rides after the herd. It goes into the mound, and the flame with it.")
		return
	if str(r.get("phase", "herd")) == "herd":
		r.ang = wrapf(float(r.ang) + float(r.dir) * WBowls.HERD_SPEED / float(r.ring) * delta, 0.0, TAU)
		var hp := herd_pos(land)
		r.horn_t = float(r.get("horn_t", WBowls.HORN_EVERY)) - delta
		if float(r.horn_t) <= 0.0:
			r.horn_t = WBowls.HORN_EVERY
			r.dir = -float(r.dir)
			_horn(land, hp, "grass_stalker")
			sync = true
		for t in w.targets():
			if Vector2((t as Node3D).global_position.x, (t as Node3D).global_position.z).distance_to(Vector2(hp.x, hp.z)) < WBowls.HERD_CATCH:
				r.held = float(r.get("held", 0.0)) + delta
				break
		if float(r.get("held", 0.0)) >= WBowls.HERD_CATCH_SECS:
			r.phase = "warden"
			r.warden = w._bowl_warden_rise(land, sb.pos, hp)
			r.horn_t = WBowls.HORN_EVERY * 0.7
			w.shared("_w_trial", [land, "cut", [hp]])
			return
		if float(r.t) > WBowls.HERD_MAX:
			_end(land, false, "The herd runs into the mound under the Spine, and the flame goes in with it. The Horn Bowl is cold again.")
			return
		if sync:
			w.shared("_w_trial", [land, "herd", [float(r.ang), float(r.dir), float(r.get("held", 0.0))]])
		return
	# Tarkhan stands: his horn calls the herd back through the fight; down, the flame goes home
	var wd = r.get("warden")
	if wd == null or not is_instance_valid(wd) or not wd.is_alive():
		_end(land, true, "")
		return
	if not w.targets().any(func(t): return (t as Node3D).global_position.distance_to(wd.global_position) < WBowls.WARDEN_LOST):
		r.far = float(r.get("far", 0.0)) + delta
		if float(r.far) > WBowls.TRIAL_GONE:
			wd.die(false)
			_end(land, false, "Old Tarkhan rides back into the mound with the flame. The Horn Bowl is cold again.")
		return
	r.far = 0.0
	r.horn_t = float(r.get("horn_t", WBowls.HORN_EVERY)) - delta
	if float(r.horn_t) <= 0.0:
		r.horn_t = WBowls.HORN_EVERY
		_horn(land, wd.global_position, "herd_ghost")


## Tarkhan's horn: two of the shore's forms stand up out of the grass near the one nearest the herd.
func _horn(land: String, at: Vector3, kind: String) -> void:
	var best = null
	for t in w.targets():
		if best == null or (t as Node3D).global_position.distance_to(at) < (best as Node3D).global_position.distance_to(at):
			best = t
	if best != null and w.alive_count() < WCrowd.ALIVE_CAP:
		var p: Vector3 = (best as Node3D).global_position.lerp(at, 0.5)
		for k in 2:
			var e = w._spawn_near(kind, p, 6.0, 16.0)
			if e:
				e.set_meta("raid", true)
				e.set_meta("trial", land)
				e.set_meta("rush", true)
	w.shared("_w_trial", [land, "move", [at]])


## The host: a trial ends. Kept, the bowl's flame holds as a kept vigil does (WBowls flags); the carried coal goes
## straight into its bearer's pack. Lost, the oil goes back to the one who poured.
func _end(land: String, ok: bool, why: String) -> void:
	var r: Dictionary = runs.get(land, {})
	if r.is_empty():
		return
	var by := int(r.by)
	var who := {}
	var sb: Dictionary = w.shrine_bowl(land)
	for t in w.targets():
		var near_at: Vector3 = r.goal if r.kind == "carry" else sb.pos
		if (t as Node3D).global_position.distance_to(near_at) < 120.0 + float(r.get("ring", 0.0)) or w.pid_of(t) == by:
			who[w.pid_of(t)] = true
	var wd = r.get("warden")
	if wd != null and is_instance_valid(wd) and wd.is_alive() and not ok:
		wd.die(false)
	w.shared("_w_trial", [land, "end", [ok, why]])
	if not ok:
		if by != 0 and not w.flags.has("bowlfed_" + land):
			Net.call_peer(by, "_w_give", [[["oil", 1]]])   # nothing on the road is lost for good (a fed bowl took none)
		return
	w.shared("_w_bowl_end", [land, true, who.keys()])
	if r.kind == "carry":
		w._rq_bowl_take(by, land)   # the coal never went back into the bowl: it is in its bearer's hands


# ------------------------------------------------------------------ every machine

## What the host says of a trial: begin, wall, herd, cut, move (a warden's move), end.
func on_w(land: String, what: String, a: Array) -> void:
	var sb: Dictionary = w.shrine_bowl(land)
	if sb.is_empty():
		return
	var bd := WBowls.of(land)
	var me_near: bool = w.player != null and w.player.global_position.distance_to(sb.pos) < 260.0
	match what:
		"begin":
			var kind := str(a[1])
			var r := {"kind": kind, "by": int(a[0]), "t": 0.0}
			if kind == "carry":
				var g := carry_goal(land)
				r.goal = g[1]
				r.goal_key = g[0]
				r.dist = Vector2(r.goal.x, r.goal.z).distance_to(Vector2(sb.pos.x, sb.pos.z))
				r.wall = 0.0
			else:
				r.ang = float(a[2])
				r.ring = float(a[3])
				r.dir = 1.0
				r.phase = "herd"
			runs[land] = r
			w._shrine_bowl_show(sb)
			w.sfx("bell", -2, sb.pos)
			if kind == "carry":
				(sb.flame as OmniLight3D).light_energy = 2.4
				if int(a[0]) == Net.me():
					w.hud.alert_banner(str(bd.name), "Carry the coal to %s before the dust wall comes over you." % goal_name(land))
					w.hud.say("The oil takes the sun, and a white coal stands up out of the ash. You lift it in the bowl's tongs. Behind the Sun Clock the dust is already standing up, red, all the way round. Carry it to the shade of %s before the wall comes over you." % goal_name(land), 8.0)
				elif me_near:
					w.hud.notify("%s lifts the Sun Bowl's coal. The dust wall is standing up: keep ahead of it, all of you, to %s." % [Net.name_of(int(a[0])), goal_name(land)])
				_build_wall(land)
			else:
				(sb.flame as OmniLight3D).light_energy = 0.0
				if me_near or int(a[0]) == Net.me():
					w.hud.alert_banner(str(bd.name), "Old Tarkhan's herd has taken the flame. Ride it down.")
					w.hud.say("The flame stands up white, and out of the mound under the Spine comes the ghost herd, grey horses with no weight to them. The lead mare takes the flame in her mane and the whole herd turns away round the hill. Old Tarkhan rides among them. On foot you will never close on them. Take the cat.", 8.0)
				_build_herd(land)
		"wall":
			var r: Dictionary = runs.get(land, {})
			if r.is_empty():
				return
			r.wall = float(a[0])
			r.t = float(a[2])
			if int(a[1]) == Net.me() and w.player:
				var gap: float = Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(Vector2(sb.pos.x, sb.pos.z)) - float(r.wall)
				var left: float = Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(Vector2(r.goal.x, r.goal.z))
				var tick := int(float(r.t)) / 10
				if tick != int(_told.get(land, -1)):
					_told[land] = tick
					if float(r.t) < WBowls.CARRY_HEAD:
						w.hud.notify("The dust is standing up behind you. %d m to %s." % [int(left), goal_name(land)])
					else:
						w.hud.notify("The dust wall is %d m behind you. %d m to %s." % [maxi(0, int(gap)), int(left), goal_name(land)])
		"herd":
			var r: Dictionary = runs.get(land, {})
			if r.is_empty():
				return
			r.ang = float(a[0])
			r.dir = float(a[1])
			r.held = float(a[2])
		"cut":
			var r: Dictionary = runs.get(land, {})
			if r.is_empty():
				return
			r.phase = "warden"
			var n: Node3D = _nodes.get(land)
			if is_instance_valid(n):
				n.queue_free()
			_nodes.erase(land)
			if w.player and w.player.global_position.distance_to(a[0]) < 220.0:
				w.hud.alert_banner(str(bd.warden_name), "The lead mare is cut out and the herd breaks. Tarkhan turns to keep the flame himself.")
		"move":
			w.sfx("great_roar", 1, a[0], 0.9 if WBowls.trial(land) == "chase" else 1.3)
			if w.player and w.player.global_position.distance_to(a[0]) < 220.0:
				w.hud.notify(str(bd.get("move_text", "")))
		"end":
			var r: Dictionary = runs.get(land, {})
			runs.erase(land)
			_told.erase(land)
			var n: Node3D = _nodes.get(land)
			if is_instance_valid(n):
				n.queue_free()
			_nodes.erase(land)
			w._shrine_bowl_show(sb)
			if not bool(a[0]) and (me_near or (not r.is_empty() and int(r.by) == Net.me())):
				w.hud.notify(str(a[1]) + ("" if w.flags.has("bowlfed_" + land) else " The oil goes back to the one who poured it."))


## Where the herd is now (every machine moves it between the host's words).
func herd_pos(land: String) -> Vector3:
	var r: Dictionary = runs.get(land, {})
	var sb: Dictionary = w.shrine_bowl(land)
	if r.is_empty() or sb.is_empty():
		return Vector3.ZERO
	var q := Vector2(sb.pos.x, sb.pos.z) + Vector2.from_angle(float(r.ang)) * float(r.ring)
	return Vector3(q.x, w.terrain.height_at(q.x, q.y), q.y)


func local_tick(delta: float) -> void:
	if runs.is_empty():
		return
	for land in runs:
		var r: Dictionary = runs[land]
		if r.kind == "chase" and str(r.get("phase", "herd")) == "herd":
			if not Net.authority():
				r.ang = wrapf(float(r.ang) + float(r.dir) * WBowls.HERD_SPEED / float(r.ring) * delta, 0.0, TAU)
			var n: Node3D = _nodes.get(land)
			if is_instance_valid(n):
				var hp := herd_pos(land)
				n.global_position = hp
				n.rotation.y = -float(r.ang) - (0.0 if float(r.dir) > 0.0 else PI)
		elif r.kind == "carry":
			_place_wall(land, r)


## The herd: grey horses with no weight to them, the lead mare with the flame in her mane.
func _build_herd(land: String) -> void:
	if Net.dedicated:
		return
	var n := Node3D.new()
	w.add_child(n)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.78, 0.82, 0.86, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.6, 0.66, 0.75)
	m.emission_energy_multiplier = 0.6
	for k in 7:
		var h := Node3D.new()
		n.add_child(h)
		h.position = Vector3(float(k % 3 - 1) * 2.6 + randf_range(-0.6, 0.6), 0.0, -float(k / 3) * 3.4 + (2.5 if k == 0 else 0.0))
		w._add(h, w.box(Vector3.ZERO, Vector3(0.55, 0.7, 1.7), m, false), Vector3(0, 1.35, 0))
		w._add(h, w.box(Vector3.ZERO, Vector3(0.3, 0.75, 0.35), m, false, Vector3(-0.6, 0, 0)), Vector3(0, 1.85, 0.85))
		w._add(h, w.box(Vector3.ZERO, Vector3(0.25, 0.3, 0.6), m, false), Vector3(0, 2.2, 1.15))
		for lg in 4:
			w._add(h, w.box(Vector3.ZERO, Vector3(0.14, 1.0, 0.14), m, false), Vector3(0.2 if lg % 2 == 0 else -0.2, 0.5, 0.65 if lg < 2 else -0.65))
	var fl := OmniLight3D.new()
	fl.light_color = Color(0.95, 0.97, 1.0)
	fl.light_energy = 2.4
	fl.omni_range = 14.0
	fl.position = Vector3(0, 2.6, 2.5)
	n.add_child(fl)
	var col := Wasteland.landmark_column(Color(0.9, 0.95, 1.0, 0.18), 60.0, 0.4, true)
	n.add_child(col)
	col.position = Vector3(0, 32.0, 2.5)
	_nodes[land] = n


## The dust wall: a red front on the bowl's ring, behind the bearer, as far out as it has come.
func _build_wall(land: String) -> void:
	if Net.dedicated or w.events == null:
		return
	var n := Node3D.new()
	w.add_child(n)
	for k in 3:
		var p: CPUParticles3D = w.events._dust_wall()
		p.position = Vector3(-6.0, 4.0, float(k - 1) * 50.0)
		n.add_child(p)
	_nodes[land] = n


func _place_wall(land: String, r: Dictionary) -> void:
	var n: Node3D = _nodes.get(land)
	var sb: Dictionary = w.shrine_bowl(land)
	if not is_instance_valid(n) or sb.is_empty():
		return
	var by = w.player if int(r.by) == Net.me() else w.avatars.get(int(r.by))
	var toward: Vector3 = r.goal
	if by != null and is_instance_valid(by):
		toward = (by as Node3D).global_position
	var dir := Vector2(toward.x - sb.pos.x, toward.z - sb.pos.z).normalized()
	var q := Vector2(sb.pos.x, sb.pos.z) + dir * maxf(float(r.get("wall", 0.0)), 6.0)
	n.global_position = Vector3(q.x, w.terrain.height_at(q.x, q.y), q.y)
	n.rotation.y = -dir.angle()
	n.visible = float(r.t) > WBowls.CARRY_HEAD * 0.5
