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


func strike() -> void:
	foes.clear()
	Engine.time_scale = 1.0


# ------------------------------------------------------------------ setting a stage

## The ground at x, z of the world, and up from it.
func g(x: float, z: float, up := 0.0) -> Vector3:
	return w.gpos(Vector2(x, z)) + Vector3(0, up, 0)


func sky(hour: float, kind := "clear", k := 1.0) -> void:
	w.clock = hour
	w.weather.kind = kind
	w.weather.left = 9999.0
	w.weather.k = 0.0 if kind == "clear" else k
	w._apply_time(true)


## The pilgrim stands at x, z, looking toward a point.
func stand(x: float, z: float, at: Vector3) -> void:
	var c := g(x, z, 0.1)
	p.set_physics_process(true)
	p.place(c, atan2(-(at.x - c.x), -(at.z - c.z)))


## One foe at a place, held still till let go (loose).
func foe(kind: String, at: Vector3):
	var e = w.spawn_at(kind, at + Vector3(0, 0.15, 0))
	if e == null:
		d.say("no room for a " + kind)
		return null
	e.global_position = at + Vector3(0, 0.15, 0)
	e.mind = "hunt"
	e.set_meta("band", 77)
	e.look_at(Vector3(p.global_position.x, e.global_position.y, p.global_position.z))
	e.set_physics_process(false)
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


# ------------------------------------------------------------------ I. the nine are out

func dead_beacon(_ln: float) -> Dictionary:
	sky(6.4)
	var b := beacon(false)
	var c: Vector3 = b.pos
	return {"settle": 5.0, "rail": {"path": [off(c, 2.2, 62, 0, 1.1), off(c, 2.0, 54, 0, 1.5), off(c, 1.8, 47, 0, 2.2)],
		"look": [c + Vector3(0, 9, 0), c + Vector3(0, 10.5, 0)], "fov": 58.0}}


func ridge(_ln: float) -> Dictionary:
	sky(7.1)
	d._dress("machine_gun", "shotgun", false)
	beacon(false)
	var a := g(-700, -560)
	var h := 0.9
	stand(a.x, a.z, off(a, h, 30))
	return {"settle": 4.0, "beats": [
		[-0.5, "walk", [off(a, h, 30, 1)]], [-0.5, "look", off(a, h, 60, 2, 5.0), 1.6, 0.05, 0.02],
		[1.5, "look", g(-592, -437, 6.0), 1.7, 0.05, 0.02],
		[3.6, "look", off(a, h, 60, 14, 2.0), 1.5, 0.05, 0.03]]}


# ------------------------------------------------------------------ II. the road

func dunes_run(_ln: float) -> Dictionary:
	sky(16.6)
	var a := g(947, -1159)
	var h := 2.5
	stand(a.x, a.z, off(a, h, 20))
	return {"settle": 4.0, "beats": [[-0.5, "walk", [off(a, h, 14, 0.6), off(a, h, 40, -1)], true], [-0.5, "ahead", 1.2],
		[1.1, "look", off(a, h, 60, 22, 6.0), 1.2, 0.05, 0.02], [2.2, "ahead", 1.1]]}


func forest(_ln: float) -> Dictionary:
	sky(8.2)
	var a := g(-738, -1726)
	var h := 1.2
	stand(a.x, a.z, off(a, h, 20))
	return {"settle": 4.0, "beats": [[-0.5, "walk", [off(a, h, 20)]], [-0.5, "ahead", 1.4],
		[0.8, "look", off(a, h, 16, -9, 5.0), 1.3, 0.05, 0.03], [2.1, "look", off(a, h, 18, 3, 1.5), 1.2, 0.05, 0.03]]}


## In at Cinderwick's gate to Maud, who says what she says to everyone who walks in.
func cinderwick(_ln: float) -> Dictionary:
	sky(8.6)
	var maud: Dictionary = w.people.maud
	var m: Vector3 = maud.pos
	var c := g(-592, -437)
	var way := (m - c)
	way.y = 0.0
	var from: Vector3 = m + (c - m).normalized() * 9.5
	stand(from.x, from.z, m)
	var say := func():
		var v = w.town_people.speaker_voice("maud")
		var secs: float = v.say("You walked out of the dust alive. Few do. Sit, if you can still bend.")
		w.town_people.speaker_says("maud", secs)
	return {"settle": 5.0, "beats": [[-0.5, "walk", [m + (from - m).normalized() * 2.3]],
		[-0.5, "look", g(m.x + 4, m.z + 3, 2.6), 1.5, 0.05, 0.03],
		[0.9, "look", func(): return maud.node.global_position + Vector3(0, 1.55, 0), 1.3, 0.03, 0.012],
		[1.2, "do", say]]}


func hesk_wide(_ln: float) -> Dictionary:
	sky(17.9)
	var c := g(-960, 275)
	return {"settle": 6.0, "rail": {"path": [c + Vector3(150, 46, 130), c + Vector3(128, 42, 138), c + Vector3(104, 39, 142)],
		"look": [c + Vector3(-10, 4, 0), c + Vector3(-14, 6, -6)], "fov": 52.0}}


func hesk_street(_ln: float) -> Dictionary:
	sky(18.8)
	var c := Vector3(-960, 0, 275)
	var way: Array = []
	for i in 7:
		var a := deg_to_rad(20.0 + i * 7.0)
		way.append(g(c.x + 82.0 * cos(a), c.z + 82.0 * sin(a)))
	stand(way[0].x, way[0].z, way[1])
	return {"settle": 6.0, "beats": [[-0.5, "walk", way.slice(1)], [-0.5, "ahead", 1.4],
		[1.3, "look", way[3] + Vector3(5, 4.2, 2), 1.5, 0.05, 0.02], [3.0, "ahead", 1.4], [4.4, "look", way[6] + Vector3(-5, 2.4, 0), 1.4, 0.05, 0.02]]}


func lamps(_ln: float) -> Dictionary:
	sky(20.3)
	var c := g(-592, -437)
	return {"settle": 6.0, "rail": {"path": [c + Vector3(44, 20, 40), c + Vector3(38, 15, 36), c + Vector3(33, 11.5, 33)],
		"look": [c + Vector3(0, 1, 0), c + Vector3(-4, 2, -4)], "fov": 54.0}}


# ------------------------------------------------------------------ III. the dark

const ASH := Vector2(-689, -723)

## Night comes. The electronic earmuffs go on, and the small sounds come up in them: the wind, one's own feet, and
## something that is not one's own.
func ears(_ln: float) -> Dictionary:
	sky(19.3)
	d._dress("machine_gun", "shotgun", false)
	var a := g(ASH.x, ASH.y)
	var h := 0.5
	stand(a.x, a.z, off(a, h, 20))
	for q in [[34, -4], [37, 2], [41, 7], [44, -9]]:
		foe("cinder_hound", off(a, h, q[0], q[1]))
	return {"settle": 3.0, "ready": func(): loose(); return, "beats": [
		[-0.5, "look", off(a, h, 20, 1, 1.2), 1.4, 0.04, 0.02],
		[0.5, "do", func(): w.toggle_ears()],
		[1.6, "look", off(a, h, 30, -12, 2.0), 1.3, 0.05, 0.02],
		[2.6, "look", off(a, h, 36, 3, 1.0), 0.9, 0.03, 0.01],
		[4.3, "down", "aim"]]}


func machine_gun(_ln: float) -> Dictionary:
	sky(19.3)
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("machine_gun")
	var a := g(ASH.x, ASH.y)
	var h := 0.5
	stand(a.x, a.z, off(a, h, 20))
	for q in [[17, 0], [22, 4], [26, -6], [31, 2], [35, -3], [38, 7]]:
		foe("cinder_hound", off(a, h, q[0], q[1]))
	return {"settle": 2.0, "ready": func(): loose(0, 6), "beats": [
		[-0.5, "look", foes[0], 0.6, 0.01], [-0.5, "down", "aim"],
		[0.0, "fight", {"foes": foes.duplicate(), "rounds": 4, "gap": 0.16}]]}


func shotgun(_ln: float) -> Dictionary:
	sky(18.6)
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("shotgun")
	var a := g(-738, -1726)
	var h := 1.2
	stand(a.x, a.z, off(a, h, 20))
	for q in [["unlit_blade", 9, 0.5], ["unlit_blade", 14, 4], ["unlit_blade", 17, -4], ["unlit_brute", 21, 1]]:
		foe(q[0], off(a, h, q[1], q[2]))
	return {"settle": 2.5, "ready": func(): loose(), "beats": [
		[-0.5, "look", foes[0], 0.7, 0.02], [-0.4, "down", "aim"],
		[0.0, "fight", {"foes": foes.duplicate(), "rounds": 1, "gap": 0.1, "near": 0.03}]]}


func sniper(_ln: float) -> Dictionary:
	sky(10.5)
	d._dress("sniper", "shotgun")
	p.weapon.draw_named("sniper")
	var a := g(-644, -1559)
	var h := 1.3
	stand(a.x, a.z, off(a, h, 20))
	for q in [[88, 0], [93, 6]]:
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
	sky(19.0)
	d._dress("rocket", "shotgun")
	p.weapon.draw_named("rocket")
	var a := g(-250, -330)
	var h := 2.2
	stand(a.x, a.z, off(a, h, 20))
	var e = foe("boss_ash", off(a, h, 44))
	return {"settle": 2.5, "ready": func(): loose(), "beats": [
		[-0.5, "look", e, 0.8, 0.02], [-0.5, "down", "aim"], [0.5, "fight", {"foes": [e], "rounds": 1, "near": 0.03}]]}


func stand_(hour: float, near: float) -> void:
	sky(hour)
	var c: Vector3 = w.beacon_nodes[0].pos
	beacon(false)
	var a := g(c.x + 5, c.z + 4)
	stand(a.x, a.z, off(a, 2.2, 20))
	for i in 9:
		foe(["hollow", "rust_stalker", "cinder_hound"][i % 3], off(a, 2.2 + (i - 4) * 0.13, near + (i * 5) % 9))


func last_stand(_ln: float) -> Dictionary:
	stand_(21.6, 9.0)
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("machine_gun")
	p.weapon.light_on = true
	return {"settle": 2.5, "ready": func(): loose(), "beats": [
		[-0.5, "look", foes[0], 0.6, 0.03], [0.0, "fight", {"foes": foes.duplicate(), "rounds": 6, "gap": 0.08, "aim": false, "near": 0.05}]]}


# ------------------------------------------------------------------ IV. light one

func bowl(_ln: float) -> Dictionary:
	sky(22.0)
	d._dress("machine_gun", "shotgun")
	var b := beacon(false)
	var c: Vector3 = b.pos
	var a := off(c, 2.2, 15)
	stand(a.x, a.z, c)
	return {"settle": 4.0, "beats": [[-0.5, "look", off(c, 2.2, 5, 0, 0.8), 1.6, 0.05, 0.02], [0.2, "walk", [off(c, 2.2, 7.5)]],
		[2.2, "look", c + Vector3(0, 11.0, 0), 2.0, 0.05, 0.015]]}


func catches(_ln: float) -> Dictionary:
	sky(22.0)
	d._dress("machine_gun", "shotgun")
	var b := beacon(false)
	var c: Vector3 = b.pos
	var a := off(c, 2.2, 7.5)
	stand(a.x, a.z, c)
	return {"settle": 4.0, "beats": [[-0.5, "look", c + Vector3(0, 11.0, 0), 1.2, 0.04, 0.015],
		[0.0, "do", func(): _catch(b)], [0.9, "look", c + Vector3(0, 19, 0), 1.6, 0.05, 0.02],
		[0.7, "down", "move_back"], [2.2, "up", "move_back"]]}


func _catch(b: Dictionary) -> void:
	w._light_beacon(0, true)
	b.dark.visible = false
	b.flame.scale = Vector3.ONE * 0.2
	var t: Tween = b.flame.create_tween()
	t.tween_property(b.flame, "scale", Vector3.ONE * 1.25, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(b.flame, "scale", Vector3.ONE, 0.6)
	var l = b.light.create_tween()
	b.light.light_energy = 9.0
	l.tween_property(b.light, "light_energy", 3.0, 1.2)


func pillar(_ln: float) -> Dictionary:
	sky(22.2)
	var b := beacon(true)
	var c: Vector3 = b.pos
	return {"settle": 5.0, "rail": {"path": [off(c, 2.4, 34, 0, 4), off(c, 2.2, 52, 0, 9), off(c, 2.0, 76, 0, 15)],
		"look": [c + Vector3(0, 13, 0), c + Vector3(0, 24, 0)], "fov": 62.0}}


func gun_a(_ln: float) -> Dictionary:
	sky(18.9)
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("shotgun")
	var a := g(-738, -1726)
	stand(a.x, a.z, off(a, 2.6, 20))
	for q in [[5.5, 0.3], [8.5, -1.8]]:
		foe("unlit_blade", off(a, 2.6, q[0], q[1]))
	return {"settle": 2.5, "ready": func(): loose(), "beats": [[-0.5, "look", foes[0], 0.6, 0.03], [-0.5, "down", "aim"],
		[-0.05, "fight", {"foes": foes.duplicate(), "rounds": 1, "gap": 0.05, "near": 0.05}]]}


func gun_b(_ln: float) -> Dictionary:
	stand_(21.8, 7.0)
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("machine_gun")
	return {"settle": 2.5, "ready": func(): loose(), "beats": [[-0.5, "look", foes[2], 0.6, 0.03],
		[-0.05, "fight", {"foes": foes.slice(2), "rounds": 9, "gap": 0.05, "aim": false, "near": 0.06}]]}


func gun_c(_ln: float) -> Dictionary:
	sky(17.4)
	d._dress("machine_gun", "shotgun")
	p.weapon.draw_named("pistol")
	var a := g(947, -1159)
	stand(a.x, a.z, off(a, 2.5, 20))
	for q in [[7, 0], [9, 2.4], [11, -2]]:
		foe("hl_knife", off(a, 2.5, q[0], q[1]))
	return {"settle": 2.5, "ready": func(): loose(), "beats": [[-0.5, "look", foes[0], 0.6, 0.02], [-0.5, "down", "aim"],
		[-0.05, "fight", {"foes": foes.duplicate(), "rounds": 1, "gap": 0.04, "near": 0.03}]]}


## The fire from a long way off, over the town it belongs to, and the name.
func title(_ln: float) -> Dictionary:
	sky(22.6)
	beacon(true)
	var c := g(-592, -437)
	var to: Vector3 = w.beacon_nodes[0].pos
	return {"settle": 6.0, "title": 0.0, "rail": {"path": [c + Vector3(74, 17, 8), c + Vector3(80, 21, 9)],
		"look": [to + Vector3(0, 34, 0), to + Vector3(0, 46, 0)], "fov": 50.0}}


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
