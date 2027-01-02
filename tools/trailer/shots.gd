extends RefCounted
## The trailer's shots (docs/trailer/plan.md), one function each, named as in timeline.json. Each sets its stage out of
## sight and gives back what the director plays (director.gd):
##   settle   seconds for the ground, the folk and the haze to come to rest before it rolls
##   beats    [time, what, ...], played by the hand on the mouse and keys: look (at what, how unhurried, how near is
##            near enough, how far the gaze strays), ahead, walk (points, run), stop, down/up/tap (a key), draw (a gun), do, fight
##   rail     {path, look, fov, shake}: a camera on its own way, for the shots nobody is standing in
##   hud      whether the game's own screen shows
## What is in the first person is played in the game by its own rules: the mouse is counts, the feet are keys, the guns
## fire, kick, rack and miss as they do, and the foes die of where they are hit.

var d                ## the director
var w                ## the waste
var p                ## the player

var foes: Array = []
var hidden: Array = []
var over: Array = []     ## what puts the stage back after


func strike() -> void:
	RenderingServer.render_loop_enabled = false
	foes.clear()
	for h in hidden:
		if is_instance_valid(h[0]):
			h[0].global_position = h[1]
			h[0].process_mode = h[2]
	hidden.clear()
	for c in over:
		c.call()
	over.clear()
	Engine.time_scale = 1.0


# ------------------------------------------------------------------ setting a stage

## The ground at x, z of the world, and up from it.
func g(x: float, z: float, up := 0.0) -> Vector3:
	return w.gpos(Vector2(x, z)) + Vector3(0, up, 0)


func sky(hour: float, kind := "clear", k := 1.0) -> void:
	untag(w)
	p.weapon.light_on = false
	w.clock = hour
	# (turned over by hand: the game's own daybreak and nightfall ring bells, send raids and fell every foe standing)
	w.night = hour >= w.weather.dusk() or hour < w.weather.dawn()
	w.weather.kind = kind
	w.weather.left = 9999.0
	w.weather.k = 0.0 if kind == "clear" else k
	w._apply_time(true)


## The names that float over people, places and foes are for a player, not for a film.
func untag(n: Node) -> void:
	for l in n.find_children("*", "Label3D", true, false):
		if (l as Label3D).billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			l.layers = 0


## The hour the sun goes down, by the season, and hours from it: the dusk is the hour before, the blue hour the quarter
## after, and then it is black.
func dusk(from := 0.0) -> float:
	return w.weather.dusk() - 2.0 + from


## And the hour it comes up: first light is the quarter before.
func dawn(from := 0.0) -> float:
	return w.weather.dawn() + 1.0 + from


## The pilgrim stands at x, z, looking toward a point.
func stand(x: float, z: float, at: Vector3) -> void:
	var c := g(x, z, 0.1)
	p.set_physics_process(true)
	p.place(c, atan2(-(at.x - c.x), -(at.z - c.z)))


## One foe at a place, held still till let go (loose).
func foe(kind: String, at: Vector3, tough := 0.7):
	var e = w.spawn_at(kind, at + Vector3(0, 0.15, 0))
	if e == null:
		d.say("no room for a " + kind)
		return null
	e.global_position = at + Vector3(0, 0.15, 0)
	e.mind = "hunt"
	e.set_meta("band", 77)
	e.look_at(Vector3(p.global_position.x, e.global_position.y, p.global_position.z))
	e.set_physics_process(false)
	e.hp *= tough
	untag(e)
	foes.append(e)
	return e


func loose(from := 0, to := 99) -> void:
	for i in range(from, mini(to, foes.size())):
		if is_instance_valid(foes[i]):
			foes[i].set_physics_process(true)
			foes[i].mind = "hunt"


## A point ahead of a place, along a heading (rad, 0 is north, turning right) and off to the right.
func off(from: Vector3, heading: float, ahead: float, right := 0.0, up := 0.0) -> Vector3:
	var f := Vector3(sin(heading), 0, -cos(heading))
	var r := Vector3(cos(heading), 0, sin(heading))
	var q := from + f * ahead + r * right
	return g(q.x, q.z, up)


func beacon(lit: bool, i := 0) -> Dictionary:
	w._light_beacon(i, lit)
	return w.beacon_nodes[i]


## The thick of the Dead Forest: where the most stands of trees crowd together (WTrees.woods plants them by the same
## chances, so its trees are known here too), and in it the clearest way between them: [from, heading].
var _wood: Array = []
func wood() -> Array:
	if not _wood.is_empty():
		return _wood
	var rr := RandomNumberGenerator.new()
	rr.seed = w.world_seed + 7731
	var half := 950.0 * WPlaces.K
	var at: Array = []
	var trees: Array = []
	var tries := 0
	while at.size() < int(WTrees.STANDS * WPlaces.K * WPlaces.K) and tries < 8000:
		tries += 1
		var c := Vector2(rr.randf_range(-half, half), rr.randf_range(-half, half))
		if w.terrain.biome_name(c.x, c.y) != "forest" or w.terrain.is_water(c.x, c.y, 0.5):
			continue
		at.append(c)
		for i in rr.randi_range(WTrees.STAND_MIN, WTrees.STAND_MAX):
			trees.append(c + Vector2(rr.randf_range(-1, 1), rr.randf_range(-1, 1)).limit_length(1.0) * 36.0 * sqrt(rr.randf()))
	var best := Vector2.ZERO
	var most := -1.0
	for c in at:
		var n := 0.0
		for o in at:
			n += maxf(0.0, 1.0 - c.distance_to(o) / 75.0)
		if n > most and w._clear_of_places(c, 70.0, 30.0) and w.settlement_at(g(c.x, c.y), 60.0) == "":
			most = n
			best = c
	var near := trees.filter(func(t): return t.distance_to(best) < 95.0)
	var top := -INF
	for x in range(-40, 41, 5):
		for z in range(-40, 41, 5):
			var q := best + Vector2(x, z)
			if near.any(func(t): return t.distance_to(q) < 4.0):
				continue
			for k in 16:
				var h := TAU * k / 16.0
				var f := Vector2(sin(h), -cos(h))
				var room := 7.0
				var wall := 0.0
				for t in near:
					var to: Vector2 = t - q
					var ahead := to.dot(f)
					var side := absf(to.cross(f))
					if ahead > -1.0 and ahead < 24.0:
						room = minf(room, side - ahead * 0.06)
					if ahead > 5.0 and ahead < 60.0 and side < ahead * 0.9:
						wall += 1.0
				var rise: float = absf(w.terrain.height_at(q.x + f.x * 18.0, q.y + f.y * 18.0) - w.terrain.height_at(q.x, q.y))
				var good := room * 2.0 + minf(wall, 30.0) * 0.25 - rise
				if good > top:
					top = good
					_wood = [g(q.x, q.y), h]
	d.say("the way through the wood: %s %.2f (%.1f)" % [_wood[0], _wood[1], top])
	return _wood


## The town's windows, lit a little earlier in the evening than each house would by itself: three in four of them.
func light_up() -> void:
	var ls: Array = w.town_build._lamps
	for i in ls.size():
		if i % 4 != 3:
			ls[i][2] = minf(ls[i][2], w.clock)
	w.town_build.lights_tick()
	if w.city:
		w.city.evening = 17.0


## Nobody stands in the way from here to there, or walks into it while it is filmed: they are put out of sight till after.
func clear_way(a: Vector3, b: Vector3, but: Node, wide := 2.6) -> void:
	for n in w.get_tree().get_nodes_in_group("townsfolk") + w.people.values().map(func(x): return x.node):
		if n == but or not is_instance_valid(n) or not n is Node3D or hidden.any(func(x): return x[0] == n):
			continue
		var q := Geometry3D.get_closest_point_to_segment(n.global_position, a, b)
		if q.distance_to(n.global_position) < wide:
			hidden.append([n, n.global_position, n.process_mode])
			n.process_mode = Node.PROCESS_MODE_DISABLED
			n.global_position += Vector3(0, -60, 0)


# ------------------------------------------------------------------ I. the nine are out

func dead_beacon(_ln: float) -> Dictionary:
	sky(6.4)
	var b := beacon(false)
	var c: Vector3 = b.pos
	return {"settle": 5.0, "rail": {"path": [off(c, 2.2, 62, 0, 1.1), off(c, 2.0, 54, 0, 1.5), off(c, 1.8, 47, 0, 2.2)],
		"look": [c + Vector3(0, 9, 0), c + Vector3(0, 10.5, 0)], "fov": 58.0}}


func ridge(_ln: float) -> Dictionary:
	sky(7.1)
	p.weapon.light_on = false
	d._dress("shotgun", "machine_gun", false)
	var b := beacon(false)
	var town := g(-592, -437, 7.0)
	stand(-762, -466, b.pos)
	# From the dead bowl behind, round to the smoke of a town, and off toward it
	return {"settle": 4.0, "beats": [
		[-0.5, "look", b.pos + Vector3(0, 17, 0), 1.5, 0.05, 0.015],
		[1.5, "look", town, 1.45, 0.04, 0.015], [2.2, "walk", [g(-700, -462), g(-640, -450)]],
		[4.6, "look", g(-592, -425, 4.0), 1.6, 0.04, 0.02]]}


# ------------------------------------------------------------------ II. the road

func dunes_run(_ln: float) -> Dictionary:
	sky(16.6)
	d._dress("shotgun", "machine_gun", false)
	var a := g(947, -1159)
	var h := 2.5
	stand(a.x, a.z, off(a, h, 20))
	return {"settle": 4.0, "beats": [[-0.5, "walk", [off(a, h, 14, 0.6), off(a, h, 40, -1)], true], [-0.5, "ahead", 1.2],
		[1.1, "look", off(a, h, 60, 22, 6.0), 1.2, 0.05, 0.02], [2.2, "ahead", 1.1]]}


func forest(_ln: float) -> Dictionary:
	sky(dawn(1.6))
	d._dress("shotgun", "machine_gun", false)
	var a: Vector3 = wood()[0]
	var h: float = wood()[1]
	stand(a.x, a.z, off(a, h, 20))
	return {"settle": 4.0, "beats": [[-0.5, "walk", [off(a, h, 20)]], [-0.5, "ahead", 1.4],
		[0.8, "look", off(a, h, 16, -9, 5.0), 1.3, 0.05, 0.03], [2.1, "look", off(a, h, 18, 3, 1.5), 1.2, 0.05, 0.03]]}


## In at Cinderwick's gate to Maud, who says what she says to everyone who walks in.
func cinderwick(_ln: float) -> Dictionary:
	sky(8.6)
	d._dress("shotgun", "machine_gun", false)
	var maud: Dictionary = w.people.maud
	# (her pitch by the stalls, and not where the day has her)
	var was: Vector3 = maud.pos
	var m := g(-591.8, -443.6)
	maud.pos = m
	maud.node.global_position = m
	over.append(func(): maud.pos = was)
	var from := g(-591.4, -436.6)
	stand(from.x, from.z, m)
	clear_way(from, m, maud.node)
	var say := func():
		var v = w.town_people.speaker_voice("maud")
		var secs: float = v.say("You walked out of the dust alive. Few do. Sit, if you can still bend.")
		w.town_people.speaker_says("maud", secs)
	# (again as it rolls, and wider: nobody walking by can come before the eye while it lasts)
	return {"settle": 5.0, "ready": func(): clear_way(from, m, maud.node, 6.0), "beats": [[-0.5, "walk", [m + (from - m).normalized() * 2.3]],
		[-0.5, "look", g(m.x + 4, m.z + 3, 2.6), 1.5, 0.05, 0.03],
		[0.9, "look", func(): return maud.node.global_position + Vector3(0, 1.55, 0), 1.3, 0.03, 0.012],
		[1.2, "do", say]]}


func hesk_wide(_ln: float) -> Dictionary:
	sky(dusk(-0.6))
	var c := g(-960, 275)
	return {"settle": 6.0, "rail": {"path": [c + Vector3(150, 46, 130), c + Vector3(128, 42, 138), c + Vector3(104, 39, 142)],
		"look": [c + Vector3(-10, 4, 0), c + Vector3(-14, 6, -6)], "fov": 52.0}}


func hesk_street(_ln: float) -> Dictionary:
	sky(dusk(-0.3))
	d._dress("machine_gun", "shotgun", false)
	p.weapon.draw_named("shotgun")
	light_up()
	var c := Vector3(-960, 0, 275)
	var way: Array = []
	for i in 7:
		var a := deg_to_rad(20.0 + i * 7.0)
		way.append(g(c.x + 82.0 * cos(a), c.z + 82.0 * sin(a)))
	stand(way[0].x, way[0].z, way[1])
	for i in way.size() - 1:
		clear_way(way[i], way[i + 1], null, 1.5)
	return {"settle": 6.0, "beats": [[-0.5, "walk", way.slice(1)], [-0.5, "ahead", 1.4],
		[1.3, "look", way[3] + Vector3(5, 4.2, 2), 1.5, 0.05, 0.02], [3.0, "ahead", 1.4], [4.4, "look", way[6] + Vector3(-5, 2.4, 0), 1.4, 0.05, 0.02]]}


func lamps(_ln: float) -> Dictionary:
	sky(dusk(-0.05))
	light_up()
	var c := g(-592, -437)
	return {"settle": 6.0, "rail": {"path": [c + Vector3(44, 20, 40), c + Vector3(38, 15, 36), c + Vector3(33, 11.5, 33)],
		"look": [c + Vector3(0, 1, 0), c + Vector3(-4, 2, -4)], "fov": 54.0}}


# ------------------------------------------------------------------ III. the dark

const ASH := Vector2(-689, -723)

## Night comes. The electronic earmuffs go on, and the small sounds come up in them: the wind, one's own feet, and
## something that is not one's own.
func ears(_ln: float) -> Dictionary:
	sky(dusk(-0.02))
	d._dress("machine_gun", "shotgun", false)
	p.weapon.draw_named("machine_gun")
	var a := g(ASH.x, ASH.y)
	var h := 0.5
	stand(a.x, a.z, off(a, h, 20))
	for q in [[43, 0], [47, 4], [50, -6], [55, 2]]:
		foe("cinder_hound", off(a, h, q[0], q[1]))
	return {"settle": 3.0, "ready": func(): loose(); return, "beats": [
		[-0.5, "look", off(a, h, 20, 1, 1.2), 1.4, 0.04, 0.02],
		[0.5, "do", func(): w.toggle_ears()],
		[1.6, "look", off(a, h, 30, -12, 2.0), 1.3, 0.05, 0.02],
		[2.6, "look", off(a, h, 36, 3, 1.0), 0.9, 0.03, 0.01],
		[4.3, "down", "aim"]]}


func machine_gun(_ln: float) -> Dictionary:
	sky(dusk(-0.02))
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("machine_gun")
	var a := g(ASH.x, ASH.y)
	var h := 0.5
	stand(a.x, a.z, off(a, h, 20))
	for q in [[15, 0], [19, 3], [22, -4], [26, 2], [29, -2], [33, 5]]:
		foe("cinder_hound", off(a, h, q[0], q[1]))
	return {"settle": 2.0, "ready": func(): loose(0, 6), "beats": [
		[-0.5, "look", foes[0], 0.6, 0.01], [-0.5, "down", "aim"],
		[-0.04, "down", "fire"], [0.3, "up", "fire"],      # (the first round is the song's own blow, to the frame)
		[0.32, "fight", {"foes": foes.duplicate(), "rounds": 7, "gap": 0.14}]]}


func shotgun(_ln: float) -> Dictionary:
	sky(dawn(1.3))
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("shotgun")
	var a: Vector3 = wood()[0]
	var h: float = wood()[1]
	stand(a.x, a.z, off(a, h, 20))
	for q in [["unlit_blade", 9, 0.5], ["unlit_blade", 14, 4], ["unlit_blade", 17, -4], ["unlit_brute", 21, 1]]:
		foe(q[0], off(a, h, q[1], q[2]))
	return {"settle": 2.5, "ready": func(): loose(), "beats": [
		[-0.5, "look", foes[0], 0.7, 0.02], [-0.4, "down", "aim"],
		[-0.22, "fight", {"foes": foes.duplicate(), "rounds": 1, "gap": 0.1, "near": 0.03}]]}


func sniper(_ln: float) -> Dictionary:
	sky(dusk(-0.8))
	d._dress("sniper", "shotgun")
	p.weapon.draw_named("sniper")
	var a := g(-644, -1559)
	var h := 1.3
	stand(a.x, a.z, off(a, h, 20))
	for q in [[60, 0], [66, 5]]:
		foe("hl_rifle", off(a, h, q[0], q[1]))
	return {"settle": 2.5, "ready": func(): loose(), "beats": [
		[-0.5, "look", foes[0], 0.8, 0.006], [-0.5, "down", "aim"],
		[0.55, "fight", {"foes": foes.duplicate(), "rounds": 1, "gap": 0.1, "near": 0.004}]]}


func pistol(_ln: float) -> Dictionary:
	sky(22.4)
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("shotgun")
	p.weapon.light_on = true
	p.weapon.shells = 1
	var a := g(-800, -620)
	var h := 4.0
	stand(a.x, a.z, off(a, h, 20))
	for q in [["hollow", 7, -0.5], ["hollow", 10, 2.5], ["hollow", 11, -3], ["hollow", 14, 1]]:
		foe(q[0], off(a, h, q[1], q[2]))
	return {"settle": 2.5, "ready": func(): loose(), "beats": [
		[-0.5, "look", foes[0], 0.7, 0.02], [0.0, "fight", {"foes": foes.slice(0, 1), "rounds": 1, "aim": false, "near": 0.05}],
		[0.75, "ceasefire"], [0.75, "draw", "pistol"], [0.9, "look", foes[1], 0.7, 0.02],
		[1.15, "fight", {"foes": foes.slice(1), "rounds": 1, "gap": 0.1}]]}


func rocket(_ln: float) -> Dictionary:
	sky(dusk(-0.12))
	d._dress("rocket", "shotgun")
	p.weapon.draw_named("rocket")
	var a := g(-800, -620)
	var h := 4.0
	stand(a.x, a.z, off(a, h, 20))
	# A pack at the run, and one round for all of it
	for q in [[17, 0], [19, 1.5], [18, -1.4], [21, 0.6], [22, -2.4], [23, 2.6]]:
		foe("hollow" if int(q[0]) % 2 else "rust_stalker", off(a, h, q[0], q[1]), 0.3)
	# (from the shoulder and not down its sights, which would hide what it is fired at)
	return {"settle": 2.5, "ready": func(): loose(), "beats": [
		[-0.5, "look", foes[0], 0.8, 0.03], [0.55, "fight", {"foes": foes.duplicate(), "rounds": 1, "near": 0.05, "aim": false}]]}


func stand_(hour: float, near: float) -> void:
	sky(hour)
	var c: Vector3 = w.beacon_nodes[0].pos
	beacon(false)
	var a := g(c.x + 5, c.z + 4)
	stand(a.x, a.z, off(a, 2.2, 20))
	for i in 9:
		foe(["hollow", "rust_stalker", "cinder_hound"][i % 3], off(a, 2.2 + (i - 4) * 0.13, near + (i * 5) % 9))


func last_stand(_ln: float) -> Dictionary:
	stand_(21.6, 7.0)
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("machine_gun")
	p.weapon.light_on = true
	return {"settle": 2.5, "ready": func(): loose(), "beats": [
		[-0.5, "look", foes[0], 0.6, 0.03], [0.0, "fight", {"foes": foes.duplicate(), "rounds": 8, "gap": 0.06, "aim": false, "near": 0.16}]]}


# ------------------------------------------------------------------ IV. light one

func bowl(_ln: float) -> Dictionary:
	sky(22.0)
	d._dress("machine_gun", "shotgun")
	p.weapon.light_on = true
	var b := beacon(false)
	var c: Vector3 = b.pos
	var a := off(c, 2.2, 15)
	stand(a.x, a.z, c)
	return {"settle": 4.0, "beats": [[-0.5, "look", off(c, 2.2, 5, 0, 0.8), 1.6, 0.05, 0.02], [0.2, "walk", [off(c, 2.2, 7.5)]],
		[2.2, "look", c + Vector3(0, 11.0, 0), 2.0, 0.05, 0.015]]}


func catches(_ln: float) -> Dictionary:
	sky(22.0)
	d._dress("machine_gun", "shotgun")
	p.weapon.light_on = true
	var b := beacon(false)
	var c: Vector3 = b.pos
	var a := off(c, 2.2, 7.5)
	stand(a.x, a.z, c)
	return {"settle": 4.0, "beats": [[-0.5, "look", c + Vector3(0, 11.0, 0), 1.2, 0.04, 0.015],
		[0.02, "do", func(): _catch(b)], [0.3, "down", "move_back"], [0.5, "look", c + Vector3(0, 12.5, 0), 1.3, 0.04, 0.02],
		[3.0, "up", "move_back"]]}


## The bowl catches: a burst that lights the land about, settling to the fire it keeps.
func _catch(b: Dictionary) -> void:
	w._light_beacon(0, true)
	b.dark.visible = false
	b.flame.scale = Vector3.ONE * 0.3
	var t: Tween = b.flame.create_tween()
	t.tween_property(b.flame, "scale", Vector3(2.3, 2.9, 2.3), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(b.flame, "scale", Vector3.ONE * 1.5, 1.1).set_trans(Tween.TRANS_SINE)
	var reach: float = b.light.omni_range
	b.light.omni_range = maxf(reach, 90.0)
	b.light.light_energy = 26.0
	var l: Tween = b.light.create_tween()
	l.tween_property(b.light, "light_energy", 9.0, 1.4).set_ease(Tween.EASE_OUT)
	over.append(func(): b.light.omni_range = reach)


func pillar(_ln: float) -> Dictionary:
	sky(dawn(-0.2))
	var b := beacon(true)
	var c: Vector3 = b.pos
	return {"settle": 5.0, "rail": {"path": [off(c, 2.4, 34, 0, 4), off(c, 2.2, 52, 0, 9), off(c, 2.0, 76, 0, 15)],
		"look": [c + Vector3(0, 13, 0), c + Vector3(0, 24, 0)], "fov": 62.0}}


func gun_a(_ln: float) -> Dictionary:
	sky(dawn(1.3))
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("shotgun")
	var a := off(wood()[0], wood()[1], 5)
	var h: float = wood()[1] + 0.25
	stand(a.x, a.z, off(a, h, 20))
	for q in [[5.5, 0.3], [8.5, -1.8]]:
		foe("unlit_blade", off(a, h, q[0], q[1]))
	return {"settle": 2.5, "ready": func(): loose(), "beats": [[-0.5, "look", foes[0], 0.6, 0.03], [-0.5, "down", "aim"],
		[-0.05, "fight", {"foes": foes.duplicate(), "rounds": 1, "gap": 0.05, "near": 0.05}]]}


func gun_b(_ln: float) -> Dictionary:
	stand_(21.8, 6.0)
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("machine_gun")
	p.weapon.light_on = true
	return {"settle": 2.5, "ready": func(): loose(), "beats": [[-0.5, "look", foes[2], 0.6, 0.04], [-0.08, "down", "fire"],
		[0.55, "look", foes[4], 0.6, 0.04], [1.1, "look", foes[5], 0.6, 0.04], [1.9, "up", "fire"]]}


func gun_c(_ln: float) -> Dictionary:
	sky(dusk(-0.6))
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("pistol")
	var a := g(-644, -1559)
	stand(a.x, a.z, off(a, 2.6, 20))
	for q in [["hl_spear", 6, 0], ["hl_knife", 8, 2.2], ["hl_pistol", 11, -2]]:
		foe(q[0], off(a, 2.6, q[1], q[2]), 0.3)
	return {"settle": 2.5, "ready": func(): loose(), "beats": [[-0.5, "look", foes[0], 0.6, 0.03], [-0.5, "down", "aim"],
		[-0.05, "fight", {"foes": foes.duplicate(), "rounds": 1, "gap": 0.04, "near": 0.1}]]}


## The fire from a long way off, over the town it belongs to, and the name.
func title(_ln: float) -> Dictionary:
	sky(dawn(-0.14))
	beacon(true)
	var c := g(-592, -437)
	var to: Vector3 = w.beacon_nodes[0].pos
	return {"settle": 6.0, "title": 0.0, "rail": {"path": [c + Vector3(74, 17, 8), c + Vector3(80, 21, 9)],
		"look": [to + Vector3(0, 34, -165), to + Vector3(0, 46, -165)], "fov": 50.0}}


func map() -> void:
	print("K=", WPlaces.K, " start=", WPlaces.start)
	for k in WPlaces.SETTLEMENTS: print("TOWN ", k, " ", w.gpos(WPlaces.spos(k)), " ", w.land_at(w.gpos(WPlaces.spos(k))))
	for i in 9: print("BEACON ", i, " ", w.beacon_nodes[i].pos, " ", w.land_at(w.beacon_nodes[i].pos), " ", WPlaces.BEACONS[i].name)
	for l in w.lairs: print("LAIR ", l.get("id"), " ", l.pos, " ", l.get("boss"))
	for r in w.roads if "roads" in w else WPlaces.roads: print("ROAD ", r[0], " ", r[1], " n=", r[2].size(), " ", r[2][0], " ", r[2][r[2].size() / 2], " ", r[2][r[2].size() - 1])
	print("STONES ", w.land_marks.stones.size(), " ", w.land_marks.stones.slice(0, 12).map(func(s): return [s.at, s.h]))
	var sp: Dictionary = w._land_spots() if w.has_method("_land_spots") else {}
	print("SPOTS ", sp)


## (scouting) film=live: a picture from each place in the order's peek, [name, x, up, z, to x, to up, to z, hour].
func peek(rows: Array) -> void:
	for r in rows:
		var eye: Vector3 = w.gpos(Vector2(r[1], r[3])) + Vector3(0, r[2], 0)
		var to: Vector3 = w.gpos(Vector2(r[4], r[6])) + Vector3(0, r[5], 0)
		w.clock = float(r[7])
		p.place(eye - Vector3(0, 1.0, 0), 0.0)
		p.set_physics_process(false)
		d.rail.global_position = eye
		d.rail.look_at(to)
		d.rail.fov = 70.0
		d.rail.current = true
		w.hud.root.visible = false
		await d.wait(3.0)
		w._apply_time(true)
		await d.wait(1.0)
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await d.get_tree().process_frame
		d.get_viewport().get_texture().get_image().save_jpg(d.out.path_join("peek_%s.jpg" % r[0]), 0.85)
		RenderingServer.render_loop_enabled = false
