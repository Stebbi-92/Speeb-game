class_name WWardens
extends RefCounted
## The Road Wardens (bible: Peoples and factions, "The Road Wardens"): the Crossing's patrols, raised by Captain Varro
## under the Order's old charter. Four in grey road-coats with the Crossing's red at the collar walk the roads between
## the towns nearest the Crossing, the last of them carrying a lamp on a pole. By day they walk their road end to end
## and back; at night they keep a fire at its middle. Like the day's caravan, where they are comes from the clock
## alone, so every machine sees them in the same place and nothing is saved.
##
## They ask a pilgrim's town before their name. One with a town that speaks for them (Trusted or better) they let by,
## and warn of a band camped near; at night they share their fire and their supper. One with no town to speak for
## them they send on by day, and at night walk to the nearest town's gate (two of them, at the pilgrim's side, until
## the pilgrim is inside its ward).

const SQUAD := 4
const PATROLS := 3          ## the roads they keep: the ones nearest the Crossing
const PACE := 1.3           ## paces a second, walking their road
const SPACE := 2.6          ## between one and the next, in file
const SHOW := 180.0         ## drawn within this of the pilgrim
const MEET := 14.0          ## they speak to one this near (the leader, by day; the fire, at night)
const SIT_R := 1.7          ## sat this far from their fire
const SUPPER := 15.0        ## food shared at their fire
const WARN_R := 1500.0      ## a band camped this near the road is worth a word
const ESCORT_ON := 2        ## who walk a cast-out to a gate
const ESCORT_GAP := 2.2
const LEFT := 80.0          ## an escort that falls this far behind (a pilgrim who rode off) gives it up

const SAY_ASK := "Halt. Your town, pilgrim?"
const SAY_VOUCHED := "%s speaks for you. The road's kept."
const SAY_WARN := "Mind the road %s. %s camp out there."
const SAY_QUIET := "Quiet as far as %s."
const SAY_NONE := "None? Keep to the road, then, and keep moving."
const SAY_FIRE := "Sit. The fire's shared, and the pot."
const SAY_ESCORT := "No town speaks for you, and it's dark. We walk you to %s's gate."
const SAY_GATE := "%s's gate. Go in, and stay in till light."

## Varro's Second Patrol (the road ledger, 11): Warden-Sergeant Ilse Marten and four riders, who ride a circuit of
## the Crossing's roads over four days. Ride with them, and the Widows of the Gallows Road or the Seventh Gate,
## whichever still rides, fall on them; hold the ambush, and they are owed and ride to the pilgrim's next Hunger
## Night; let them fall, and Ilse comes home alone and never rides out again.
const SECOND := "second_patrol"
const SECOND_NAMES := ["Ilse Marten", "Tomas", "Gudrun", "Hal Oak", "Hob Oak", "Petrik"]
const SECOND_N := 5            ## Ilse and four (the Oaks are twins; one of them rides each day)
const RIDE_WITH := 45.0        ## a pilgrim this near is riding with them
const RIDE_SECS := 30.0        ## and for this long, on a day after the first, before the ambush comes
const AMBUSH_FROM := 0.3       ## between these parts of their road
const AMBUSH_TO := 0.7
const HOLD_SECS := 150.0       ## the ambush is held if every foe is down by then
const AMBUSH_BANDS := ["gallows_widows", "seventh_gate"]
const SAY_SECOND := "Your town? Good. Ride with us to the river."
const SAY_AMBUSH := "Ambush! Off the road, and hold!"
const SAY_HELD := "Every rider home. That's a debt, pilgrim. We'll ride to your fire on the next Hunger Night."
const SAY_FALLEN := "Ilse rides for the Crossing alone."
const SAY_VIGIL := "The Second rides in to your fire. \"We said we'd come. Get some sleep. We'll watch.\""

var w
var patrols: Array = []     ## [{ri, a, b, pts, len, camp}]
var _nodes := {}            ## patrol index -> {root, figs, fire, lamp}
var _met := {}              ## "day:patrol:by night" -> true: spoken to once each meeting
var escort := {}            ## {pi, town, figs} while two of them walk a cast-out to a gate
var _laid := false
var said: Array = []        ## (testing aid) what they said
var second := {}            ## the Second Patrol's roads: {roads: [road index]} (its patrol entry is today's)
var _second_day := -999
var _ride := 0.0            ## (host) seconds today a pilgrim has ridden with the Second
var _ride_day := -1
var _ambush_t := 0.0        ## (host) seconds the ambush has gone on
var _ambush_foes: Array = []   ## (host)
var _ambush_at := {}        ## day -> where the Second stood when it was set upon (each machine, when it heard)
var fed_n := 0              ## (testing aid) suppers shared


func _init(world) -> void:
	w = world


## The roads they keep: those whose middles lie nearest the Crossing, the few it can spare riders for.
func lay() -> void:
	_laid = true
	patrols.clear()
	if WPlaces.roads.is_empty() or not WPlaces.SETTLEMENTS.has("hesk"):
		return
	var hk := WPlaces.spos("hesk")
	var order: Array = []
	for ri in WPlaces.roads.size():
		var road: Array = WPlaces.roads[ri]
		var pts := PackedVector2Array(road[2])
		if pts.size() < 2 or not WPlaces.SETTLEMENTS.has(str(road[0])) or not WPlaces.SETTLEMENTS.has(str(road[1])):
			continue
		order.append([pts[pts.size() / 2].distance_to(hk), ri])
	order.sort_custom(func(x, y): return x[0] < y[0])
	for o in order.slice(0, PATROLS):
		var road: Array = WPlaces.roads[int(o[1])]
		var pts := PackedVector2Array(road[2])
		var ln := 0.0
		for i in pts.size() - 1:
			ln += pts[i].distance_to(pts[i + 1])
		patrols.append({"ri": int(o[1]), "a": str(road[0]), "b": str(road[1]), "pts": pts, "len": ln, "camp": at_along(pts, ln * 0.5), "n": SQUAD})
	# The Second Patrol: the roads out of the Crossing, one a day round the circuit
	var hr: Array = []
	for ri in WPlaces.roads.size():
		var road: Array = WPlaces.roads[ri]
		if (str(road[0]) == "hesk" or str(road[1]) == "hesk") and PackedVector2Array(road[2]).size() >= 2:
			hr.append(ri)
	second = {"roads": hr} if not hr.is_empty() else {}
	_second_day = -999
	_second_today()


## The Second's patrol entry for today (the last of patrols), on today's road of its circuit; none once it has fallen.
func _second_today() -> void:
	if second.is_empty() or int(w.day) == _second_day:
		return
	_second_day = int(w.day)
	if not patrols.is_empty() and bool(patrols[-1].get("second", false)):
		patrols.pop_back()
	var hr: Array = second.roads
	var ri := int(hr[posmod(posmod(int(w.day), 4), hr.size())])
	var road: Array = WPlaces.roads[ri]
	var pts := PackedVector2Array(road[2])
	var ln := 0.0
	for i in pts.size() - 1:
		ln += pts[i].distance_to(pts[i + 1])
	patrols.append({"ri": ri, "a": str(road[0]), "b": str(road[1]), "pts": pts, "len": ln, "camp": at_along(pts, ln * 0.5), "n": SECOND_N,
		"second": true})


func second_index() -> int:
	return patrols.size() - 1 if not patrols.is_empty() and bool(patrols[-1].get("second", false)) else -1


func fallen() -> bool:
	return w.flags.has("bandend_%s_fallen" % SECOND)


func held() -> bool:
	return w.flags.has("bandend_%s_held" % SECOND)


## The ambush today, if one has begun and is not yet over.
func ambushed() -> bool:
	return w.flags.has("patrol_ambush_%d" % int(w.day)) and not held() and not fallen()


## The night the owed Second keeps watch at the pilgrim's fire: the next Hunger Night after it was held, once.
func vigil_fire() -> Vector3:
	if not held() or w.get("post") == null or not night_now() or not WCalendar.seventh(w):
		return Vector3.INF
	var key := "patrol_vigil_%d" % int(w.nights)
	for f in w.flags:
		if str(f).begins_with("patrol_vigil_") and str(f) != key:
			return Vector3.INF   # (kept once already)
	var fid: int = w.post.home_fire()
	if fid < 0 or not w.pieces.has(fid):
		return Vector3.INF
	if not w.flags.has(key) and Net.authority():
		w.shared("_w_flag", [key])
		if w.player and (w.pieces[fid].pos as Vector3).distance_to(w.player.global_position) < 80.0:
			_say(w.pieces[fid].pos, SAY_VIGIL)
	return w.pieces[fid].pos


static func at_along(pts: PackedVector2Array, a: float) -> Vector2:
	if pts.size() < 2:
		return pts[pts.size() - 1]
	# (0.53) The road's length at each point, worked out once a road and looked up, where each call walked it point by
	# point: the road bands ask where their walkers are every frame, a dozen times over (the Quiet Choir alone took
	# 0.3 ms of the raid bench's frame by its camp)
	var cum: PackedFloat32Array = _cums.get(pts, PackedFloat32Array())
	if cum.is_empty():
		cum.resize(pts.size())
		var run := 0.0
		for i in range(1, pts.size()):
			run += pts[i - 1].distance_to(pts[i])
			cum[i] = run
		if _cums.size() > 64:
			_cums.clear()
		_cums[pts] = cum
	var j := cum.bsearch(a, true)
	if j >= cum.size():
		return pts[pts.size() - 1]
	var i := maxi(j - 1, 0)
	var seg := cum[i + 1] - cum[i]
	return pts[i].lerp(pts[i + 1], (a - cum[i]) / maxf(seg, 0.01))

static var _cums := {}   ## (at_along) a road's points -> the length along it at each


## Whether it is their night: from dusk until dawn they keep their fire.
func night_now() -> bool:
	var h := float(w.clock)
	return h >= float(w.weather.dusk()) or h < float(w.weather.dawn())


## How far along its road the patrol's leader is now, and which way it walks (+1 from a to b): end to end and back
## from dawn, a little further on each day, so they are not always at one end at one hour.
func along(p: Dictionary) -> Vector2:
	var ln: float = maxf(1.0, float(p.len))
	var hrs := fposmod(float(w.clock) - float(w.weather.dawn()), 24.0)
	var secs: float = hrs / 24.0 * w.DAY_SECONDS + float(int(w.day) % 7) * ln * 0.31 / PACE
	var d := fposmod(secs * PACE, ln * 2.0)
	return Vector2(d, 1.0) if d <= ln else Vector2(ln * 2.0 - d, -1.0)


## Where each of the patrol stands now, and which way they face: [[pos, yaw, walking]].
func spots(pi: int) -> Array:
	var p: Dictionary = patrols[pi]
	var out: Array = []
	var n := int(p.get("n", SQUAD))
	if bool(p.get("second", false)):
		var vf := vigil_fire()
		if vf != Vector3.INF:
			for i in n:
				var th := TAU * float(i) / n + 0.9
				var at := vf + Vector3(sin(th), 0, cos(th)) * 3.2
				at.y = w.terrain.height_at(at.x, at.z)
				out.append([at, atan2(at.x - vf.x, at.z - vf.z), false])   # facing out, watching
			return out
		if ambushed():
			var d := int(w.day)
			if not _ambush_at.has(d):
				_ambush_at[d] = along(p)
			var al0: Vector2 = _ambush_at[d]
			for i in n:
				var a := clampf(al0.x - al0.y * SPACE * 0.6 * i, 0.0, float(p.len))
				var here := WRoadKeep.round(w, at_along(p.pts, a) + Vector2(1.2 * (i % 2 * 2 - 1), 0))
				out.append([w.gpos(here), float(i) * 1.3, false])
			return out
	if night_now():
		var c: Vector3 = w.gpos(p.camp)
		for i in n:
			var th := TAU * float(i) / n + 0.4
			var at := c + Vector3(sin(th), 0, cos(th)) * SIT_R
			out.append([at, atan2(c.x - at.x, c.z - at.z), false])
		return out
	var al := along(p)
	for i in n:
		var a := clampf(al.x - al.y * SPACE * i, 0.0, float(p.len))
		var here := WRoadKeep.round(w, at_along(p.pts, a))
		var ahead := WRoadKeep.round(w, at_along(p.pts, clampf(a + al.y * 2.0, 0.0, float(p.len))))
		var to := ahead - here
		out.append([w.gpos(here), atan2(to.x, to.y) if to.length() > 0.01 else 0.0, true])
	return out


func local_tick(delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null:
		return
	if not _laid:
		lay()
	_second_today()
	var pp: Vector3 = w.player.global_position
	for pi in patrols.size():
		if bool(patrols[pi].get("second", false)) and fallen():
			_free(pi)
			continue
		var sp := spots(pi)
		if (sp[0][0] as Vector3).distance_to(pp) > SHOW:
			_free(pi)
			continue
		_draw(pi, sp, delta)
		_meet(pi, sp, pp)
	_escort_tick(delta, pp)


func _draw(pi: int, sp: Array, delta: float) -> void:
	var nd: Dictionary = _nodes.get(pi, {})
	if nd.is_empty() or not is_instance_valid(nd.root):
		nd = _make(pi)
		_nodes[pi] = nd
	var n: int = (nd.figs as Array).size()
	var vigil := bool(patrols[pi].get("second", false)) and vigil_fire() != Vector3.INF
	var dark := night_now() and not vigil
	var standing := bool(patrols[pi].get("second", false)) and (ambushed() or vigil)
	for i in n:
		var f: Figure = nd.figs[i]
		var at: Vector3 = sp[i][0]
		var was: Vector3 = f.global_position
		f.global_position = Vector3(at.x, at.y - (Figure.SIT_DROP if dark else 0.0), at.z)
		f.rotation.y = lerp_angle(f.rotation.y, float(sp[i][1]), clampf(delta * 6.0, 0.0, 1.0))
		f.sit = 1.0 if dark else 0.0
		var moved := Vector2(at.x - was.x, at.z - was.z).length()
		f.stride = move_toward(f.stride, 1.0 if bool(sp[i][2]) and moved > 0.001 and moved < 3.0 else 0.0, delta * 3.0)
		f.walk += clampf(moved, 0.0, 1.0) * Figure.WALK_PER_M
		f.hold = standing   # rifles up, holding the road (or watching from the fire)
	var fire: Node3D = nd.fire
	fire.visible = dark
	if dark:
		fire.global_position = w.gpos(patrols[pi].camp)
	var lamp: Node3D = nd.lamp
	var last: Figure = nd.figs[n - 1]
	if dark:
		var c: Vector3 = w.gpos(patrols[pi].camp)
		lamp.global_position = c + Vector3(0.0, 0.0, SIT_R + 0.9)   # the pole planted by the fire
	else:
		lamp.global_position = last.global_position + last.global_transform.basis.x * 0.35
	(nd.light as OmniLight3D).visible = bool(w.night) or dark


## The Wardens drawn: four in grey road-coats with the Crossing's red at the collar, the last with a lamp on a pole,
## and their fire (lit at night).
func _make(pi: int) -> Dictionary:
	var root := Node3D.new()
	root.name = "Wardens%d" % pi
	w.add_child(root)
	var figs: Array = []
	var sec := bool(patrols[pi].get("second", false))
	for i in int(patrols[pi].get("n", SQUAD)):
		var look := Figure.seeded(hash("warden:%s:%d" % ["second" if sec else str(pi), i]))
		look.coat = 1    # the road-coat
		look.dye = 0     # grey
		look.trim = 2    # the Crossing's red
		look.head = 2 if i % 2 == 0 else 0
		look.pack = 3    # a bedroll: they sleep out on the road
		look.held = 0
		var f := Figure.new().setup(look)
		f.arms_forward = false
		root.add_child(f)
		figs.append(f)
	var lamp := Node3D.new()
	root.add_child(lamp)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.25, 0.18, 0.12)
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.03
	cm.height = 2.6
	pole.mesh = cm
	pole.material_override = wood
	pole.position.y = 1.3
	lamp.add_child(pole)
	var glass := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.22, 0.16)
	glass.mesh = bm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.8, 0.45)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.7, 0.35)
	gm.emission_energy_multiplier = 1.5
	glass.material_override = gm
	glass.position.y = 2.55
	lamp.add_child(glass)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.45)
	l.light_energy = 1.2
	l.omni_range = 10.0
	l.position.y = 2.5
	lamp.add_child(l)
	var lbl: Label3D = w.label3d("Varro's Second Patrol" if sec else "Road Wardens", Vector3.ZERO, 0.3, Color(0.85, 0.8, 0.75), 0.0, true)
	lbl.get_parent().remove_child(lbl)
	figs[0].add_child(lbl)
	lbl.position = Vector3(0, 2.3, 0)
	lbl.visibility_range_end = 40.0
	var fire: Node3D = _fire()
	root.add_child(fire)
	return {"root": root, "figs": figs, "fire": fire, "lamp": lamp, "light": l}


func _fire() -> Node3D:
	var n := Node3D.new()
	n.name = "WardenFire"
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.22, 0.15, 0.1)
	for i in 4:
		var lg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.07
		cm.height = 0.8
		lg.mesh = cm
		lg.material_override = wood
		lg.rotation = Vector3(PI * 0.5, i * PI * 0.25, 0)
		lg.position.y = 0.08
		n.add_child(lg)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.3)
	l.light_energy = 2.0
	l.omni_range = 11.0
	l.position.y = 0.6
	n.add_child(l)
	var e := WFire.make(0.5, true, true).with_light(l)
	e.position.y = 0.05
	n.add_child(e)
	n.visible = false
	return n


func _free(pi: int) -> void:
	var nd: Dictionary = _nodes.get(pi, {})
	if not nd.is_empty() and is_instance_valid(nd.root):
		(nd.root as Node3D).queue_free()
	_nodes.erase(pi)


# ------------------------------------------------------------------ what they say

## The town that speaks for this pilgrim: the one where they stand highest, if that is Trusted or better; else "".
func vouched() -> String:
	var best := ""
	var bs := WTownRoads.HONOUR_FRIEND - 1
	for k in w.rep:
		if WPlaces.SETTLEMENTS.has(str(k)) and int(w.rep[k]) > bs:
			bs = int(w.rep[k])
			best = str(k)
	return best


## The nearest town to a point, for a gate to walk to.
static func nearest_town(at: Vector2) -> String:
	var best := ""
	var bd := INF
	for k in WPlaces.SETTLEMENTS:
		var d := WPlaces.spos(k).distance_to(at)
		if d < bd:
			bd = d
			best = k
	return best


## A word of warning: a band not friendly to the fellowship camped near, which way; or the road quiet to a town.
func warning(from: Vector3) -> String:
	var bands = w.get("bands")
	var best: Dictionary = {}
	var bd := WARN_R
	if bands != null:
		for id in bands.rows:
			var r: Dictionary = bands.rows[id]
			if bool(r.get("broken", false)) or int(r.get("alive", 0)) <= 0 or str(r.get("mood", "")) == "owed":
				continue
			var c: Vector3 = r.camp
			var d := Vector2(c.x, c.z).distance_to(Vector2(from.x, from.z))
			if d < bd:
				bd = d
				best = r
	if not best.is_empty():
		var c: Vector3 = best.camp
		return SAY_WARN % [WPlaces.dir_word(Vector2(from.x, from.z), Vector2(c.x, c.z)), str(best.name)]
	return SAY_QUIET % WPlaces.place_name(nearest_town(Vector2(from.x, from.z)))


func _say(at: Vector3, line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify("Road Warden: \"%s\"" % line)


func _meet(pi: int, sp: Array, pp: Vector3) -> void:
	var dark := night_now()
	var c: Vector3 = w.gpos(patrols[pi].camp) if dark else sp[0][0]
	if c.distance_to(pp) > MEET or w.player.vessel != null:
		return
	# (one meeting a day, and one a night: the night's counted from the dusk it began)
	var nd := int(w.day) - (1 if dark and float(w.clock) < float(w.weather.dawn()) else 0)
	var key := "%d:%d:%s" % [nd, pi, "n" if dark else "d"]
	if _met.has(key):
		return
	_met[key] = true
	var town := vouched()
	if town != "":
		if dark:
			_say(c, SAY_FIRE)
			w.food = minf(100.0, float(w.food) + SUPPER)
			fed_n += 1
		elif bool(patrols[pi].get("second", false)):
			_say(c, SAY_SECOND)   # Ilse
			if not w.flags.has("bandmet_" + SECOND):
				w.shared("_w_flag", ["bandmet_" + SECOND])
				w.shared("_w_flag", ["patrol_met_%d" % int(w.day)])
			return
		else:
			_say(c, SAY_ASK)
			_say(c, SAY_VOUCHED % WPlaces.place_name(town))
		_say(c, warning(c))
		return
	if dark:
		var to := nearest_town(Vector2(pp.x, pp.z))
		_say(c, SAY_ESCORT % WPlaces.place_name(to))
		_start_escort(pi, to)
	else:
		_say(c, SAY_ASK)
		_say(c, SAY_NONE)


# ------------------------------------------------------------------ the walk to a gate

func _start_escort(pi: int, town: String) -> void:
	_end_escort()
	var root := Node3D.new()
	root.name = "WardenEscort"
	w.add_child(root)
	var figs: Array = []
	for i in ESCORT_ON:
		var look := Figure.seeded(hash("warden:%d:%d" % [pi, i]))
		look.coat = 1
		look.dye = 0
		look.trim = 2
		look.head = 2 if i % 2 == 0 else 0
		look.pack = 3
		look.held = 12   # a lantern, after dark
		var f := Figure.new().setup(look)
		root.add_child(f)
		f.global_position = w.player.global_position + Vector3(ESCORT_GAP * (1 if i == 0 else -1), 0, -1.0)
		figs.append(f)
	escort = {"pi": pi, "town": town, "root": root, "figs": figs}


func _end_escort() -> void:
	if not escort.is_empty() and is_instance_valid(escort.root):
		(escort.root as Node3D).queue_free()
	escort = {}


## Two of them at the pilgrim's sides, keeping up, until the pilgrim is inside the town's ward; or dawn comes; or the
## pilgrim rides off and leaves them behind.
func _escort_tick(delta: float, pp: Vector3) -> void:
	if escort.is_empty():
		return
	var k := str(escort.town)
	var c: Vector3 = w.gpos(WPlaces.spos(k))
	var inside := Vector2(pp.x - c.x, pp.z - c.z).length() < float(w.ward_r(k))
	var figs: Array = escort.figs
	var behind := INF
	for i in figs.size():
		var f: Figure = figs[i]
		if not is_instance_valid(f):
			continue
		var yaw: float = w.player.rotation.y
		var side := Vector3(cos(yaw), 0, -sin(yaw)) * ESCORT_GAP * (1.0 if i == 0 else -1.0)
		var want := pp + side
		want.y = w.terrain.height_at(want.x, want.z)
		var was := f.global_position
		behind = minf(behind, was.distance_to(pp))
		var step := minf(was.distance_to(want), delta * 6.0)
		var nxt := was.move_toward(want, step) if was.distance_to(want) < 30.0 else want
		nxt.y = w.terrain.height_at(nxt.x, nxt.z)
		f.global_position = nxt
		var to := want - was
		if Vector2(to.x, to.z).length() > 0.05:
			f.rotation.y = lerp_angle(f.rotation.y, atan2(to.x, to.z), clampf(delta * 6.0, 0.0, 1.0))
		f.stride = move_toward(f.stride, 1.0 if step > 0.002 else 0.0, delta * 3.0)
		f.walk += step * Figure.WALK_PER_M
	if inside:
		_say(c, SAY_GATE % WPlaces.place_name(k))
		_end_escort()
	elif not night_now() or behind > LEFT or w.player.vessel != null:
		_end_escort()


## The town an escort walks to, for the compass: [where, label], or [].
func mark() -> Array:
	if escort.is_empty():
		return []
	return [w.gpos(WPlaces.spos(str(escort.town))), "%s's gate" % WPlaces.place_name(str(escort.town))]


# ------------------------------------------------------------------ the Second's ambush (host)

## The band that falls on the Second: the Widows or the Seventh Gate, whichever still rides; or "".
func ambushers() -> String:
	var bands = w.get("bands")
	if bands == null:
		return ""
	for id in AMBUSH_BANDS:
		if bands.rows.has(id) and int(bands.rows[id].alive) > 0 and not bool(bands.rows[id].broken) and not bool(bands.rows[id].settled) \
				and not w.flags.has("bandgone_" + id):
			return id
	return ""


## (host) Once a second: a pilgrim riding with the Second, on a day after they met it, past the first part of its road,
## brings the ambush; then it is held when every foe is down, or the Second falls when it runs too long or the
## pilgrim leaves them to it.
func host_tick(dt: float) -> void:
	var si := second_index()
	if si < 0 or held() or fallen() or not w.flags.has("bandmet_" + SECOND) or w.get("weather") == null:
		return
	var p: Dictionary = patrols[si]
	var lead: Vector3 = spots(si)[0][0]
	var tg: Array = w.targets()
	var near: Array = tg.filter(func(t): return (t.global_position as Vector3).distance_to(lead) < RIDE_WITH)
	if ambushed():
		_ambush_t += dt
		var up: Array = _ambush_foes.filter(func(e): return is_instance_valid(e) and e.is_alive())
		if up.is_empty() and _ambush_t > 2.0:
			w.shared("_w_flag", ["bandend_%s_held" % SECOND])
			w.shared("_w_flag", ["bandowed_" + SECOND])
			_tell_all(lead, SAY_HELD)
		elif _ambush_t > HOLD_SECS or not tg.any(func(t): return (t.global_position as Vector3).distance_to(lead) < 150.0):
			w.shared("_w_flag", ["bandend_%s_fallen" % SECOND])
			for e in up:
				if e.has_method("seek"):
					e.seek(lead, 30.0)
			_tell_all(lead, SAY_FALLEN)
		return
	if night_now() or near.is_empty() or w.flags.has("patrol_met_%d" % int(w.day)):
		return
	if _ride_day != int(w.day):
		_ride_day = int(w.day)
		_ride = 0.0
	_ride += dt
	var al := along(p)
	var part := al.x / maxf(1.0, float(p.len))
	var band := ambushers()
	if _ride < RIDE_SECS or part < AMBUSH_FROM or part > AMBUSH_TO or band == "":
		return
	_ambush(band, lead)


func _ambush(band: String, at: Vector3) -> void:
	_ambush_t = 0.0
	_ambush_foes.clear()
	w.shared("_w_flag", ["patrol_ambush_%d" % int(w.day)])
	var r: Dictionary = w.bands.rows[band]
	var rr := RandomNumberGenerator.new()
	rr.seed = hash([int(w.world_seed), band, int(w.day), "ambush"])
	var kinds: Array = WHearthless.roster(rr, clampi(int(r.alive), 3, 6), WHearthless.early(w))
	for k in kinds:
		var e = w._spawn_near(k, at, 18.0, 30.0, true)
		if e == null:
			continue
		e.set_meta("ambush", true)
		e.set_meta("raid", true)
		if e.has_method("seek"):
			e.seek(at, 60.0)
		_ambush_foes.append(e)
	if not _ambush_foes.is_empty():
		w.shared("_w_band_dress", [_ambush_foes.map(func(f): return int(f.net_id)), r.colour, str(r.wear)])
	_tell_all(at, SAY_AMBUSH)


## Said to everyone near (the host decides; each machine hears it).
func _tell_all(at: Vector3, line: String) -> void:
	said.append(line)
	w.shared("_w_band_says", [SECOND, at + Vector3(0, 2.1, 0), line])
