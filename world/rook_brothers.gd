class_name WRookBrothers
extends RefCounted
## The Rook Brothers (the road ledger, 6): Abe and Corl Rook, hunters with black feathers in their caps and three
## dogs, who sell pelts and warnings. Their hide is a hollow oak at the Dead Forest's edge; by day they walk the edge
## round it after the tuskers, by night they keep to the hide.
##
## Met: "Don't shoot. We're the only honest men in the trees." Met again, another day, the turn: they want heartwood
## for a new bow from where the Long Watcher stands, and their sister lies there (Sister Maelis watched her grave one
## night, as she watched every grave). They ask the pilgrim to come. The ends: go with them (they cut their heartwood
## and lay a stone at Maelis's feet; heartwood, and their friendship: a pelt and a warning whenever met), or refuse
## (Corl goes alone and does not come back; Abe walks the forest calling his name).
##
## Where they walk comes from the clock and the day; the walk to the Watcher is this machine's, and what is settled
## is in the flags.

const ID := "rook_brothers"
const SHOW := 160.0
const MEET := 8.0
const ROUND_R := 34.0         ## their round about the hide by day
const ROUND_H := 2.0          ## hours to walk it
const GO_SPEED := 3.2         ## m/s on the walk to the Watcher's ground, while the pilgrim keeps up
const KEEP_UP := 30.0
const AT_GROUND := 14.0
const WORK_SECS := 20.0       ## the branch felled and the stone set
const CALL_R := 70.0

const SAY_MEET := "Don't shoot. We're the only honest men in the trees."
const SAY_ASK := "\"We want heartwood for a bow. The best stands where the Long Watcher stands.\" Abe looks at his boots. \"Our sister's buried there. Sister Maelis watched her grave the night we put her in. We'd like to thank her. Come with us?\""
const SAY_COME := "I'll come."
const SAY_NOT := "Not there."
const SAY_GOING := "\"Keep close, and keep your eyes on her if she shows. She doesn't move while she's watched.\""
const SAY_WORK := "Corl climbs and cuts a branch from the dead oak. Abe sets a stone at the foot of the grave, and says his sister's name."
const SAY_DONE := "\"That's a bow's worth, and some for you. Come to the hide any day. There's always a pelt, and a word on what's moving.\""
const SAY_ALONE := "\"Then I'll go,\" Corl says. Abe tells him not to, and he goes anyway."
const SAY_CALL := "Somewhere in the trees, Abe Rook is calling. \"Corl! Corl!\""
const SAY_ABE := "\"Have you seen him? Tall, black feather. He went to the Watcher's ground.\""
const SAY_FRIEND := "\"Pelt for you, friend. And a warning: %s.\""

var w
var said: Array = []          ## (testing aid)
var camp := Vector3.INF
var _laid := false
var _nodes := {}
var _met_day := -1
var _call_day := -1
var _gift_day := -1
var going := false            ## on the walk to the Watcher's ground (this machine)
var _go_at := Vector3.INF
var _work := 0.0


func _init(world) -> void:
	w = world


## Their hide: at the Dead Forest's edge, on the side of the forest's lair nearest the Crossing.
func lay() -> void:
	_laid = true
	camp = Vector3.INF
	var g := ground()
	if g == Vector3.INF or w.get("terrain") == null:
		return
	var rr := RandomNumberGenerator.new()
	rr.seed = hash([int(w.world_seed), ID])
	for attempt in 600:
		var th := rr.randf() * TAU
		var d := rr.randf_range(160.0, 420.0)
		var p := Vector2(g.x, g.z) + Vector2(sin(th), cos(th)) * d
		var k: float = w.terrain.weights(p.x, p.y)[3]
		if k < 0.35 or k > 0.7 or w.settlement_at(Vector3(p.x, 0, p.y), 40.0) != "":
			continue
		camp = w.gpos(p)
		return


func ready() -> bool:
	if not _laid:
		lay()
	return camp != Vector3.INF


## The Watcher's ground: the Dead Forest's lair.
func ground() -> Vector3:
	for l in w.lairs:
		if str(l.land) == "forest":
			return w.gpos(Vector2(l.pos.x, l.pos.z))
	return Vector3.INF


func ended() -> String:
	for e in ["went", "alone"]:
		if w.flags.has("bandend_%s_%s" % [ID, e]):
			return e
	return ""


func met_day() -> int:
	for f in w.flags:
		var fs := str(f)
		if fs.begins_with("rook_met_"):
			return int(fs.substr(9))
	return -1


func night_now() -> bool:
	var h := float(w.clock)
	return h >= float(w.weather.dusk()) or h < float(w.weather.dawn())


## Who walks: both, or Abe alone once Corl has gone to the Watcher by himself.
func brothers() -> Array:
	return ["Abe Rook"] if ended() == "alone" else ["Abe Rook", "Corl Rook"]


## Where they are now (the first of them): on their round by day, at the hide by night; on the walk, where it is.
func where() -> Vector3:
	if going and _go_at != Vector3.INF:
		return _go_at
	if night_now():
		return camp + Vector3(2.0, 0, 0)
	var t := fmod((float(w.clock) - float(w.weather.dawn())) / ROUND_H, 1.0)
	var th := TAU * t
	return w.gpos(Vector2(camp.x, camp.z) + Vector2(sin(th), cos(th)) * ROUND_R)


func local_tick(delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null or not ready():
		return
	var pp: Vector3 = w.player.global_position
	if going:
		_go_tick(delta, pp)
	var at := where()
	if at.distance_to(pp) > SHOW and not going:
		_free()
		return
	_draw(at, delta)
	if not going and at.distance_to(pp) < MEET and _met_day != int(w.day) and w.player.vessel == null and w.ui != null and not w.ui.is_open():
		_met_day = int(w.day)
		meet()
	if ended() == "alone" and _call_day != int(w.day) and at.distance_to(pp) < CALL_R and at.distance_to(pp) > MEET * 2.0:
		_call_day = int(w.day)
		_tell(SAY_CALL)


# ------------------------------------------------------------------ meeting them

func meet() -> void:
	var e := ended()
	if e == "went":
		if _gift_day == int(w.day):
			return
		_gift_day = int(w.day)
		w.inv.add("hide", 1)
		_tell("Abe Rook: " + SAY_FRIEND % warning())
		return
	if e == "alone":
		_tell("Abe Rook: " + SAY_ABE)
		return
	var m := met_day()
	if m < 0:
		w.shared("_w_flag", ["bandmet_" + ID])
		w.shared("_w_flag", ["rook_met_%d" % int(w.day)])
		_tell("Abe Rook: \"%s\"" % SAY_MEET)
		return
	if m == int(w.day):
		return
	said.append(SAY_ASK)
	w.ui.open_meeting({"name": "Abe Rook", "title": "Of the Rook Brothers, who sell pelts and warnings", "say": SAY_ASK,
		"replies": [[SAY_COME, func(): w.ui.close_all(); come()], [SAY_NOT, func(): w.ui.close_all(); refuse()]]})


## What is moving: the nearest great one's lair the pilgrim has not yet beaten, by its direction; or the weather.
func warning() -> String:
	var pp: Vector3 = w.player.global_position
	var best := {}
	var bd := INF
	for l in w.lairs:
		if not w.lair_ready(l):
			continue
		var d := Vector2(pp.x, pp.z).distance_to(Vector2(l.pos.x, l.pos.z))
		if d < bd:
			bd = d
			best = l
	if best.is_empty():
		return "nothing big, for once"
	return "something big keeps to the %s" % WPlaces.dir_word(Vector2(pp.x, pp.z), Vector2(best.pos.x, best.pos.z))


func come() -> void:
	if ground() == Vector3.INF:
		return
	going = true
	_go_at = where()
	_work = 0.0
	_tell("Abe Rook: " + SAY_GOING)


func refuse() -> void:
	w.shared("_w_flag", ["bandend_%s_alone" % ID])
	_tell(SAY_ALONE)


## The walk: they go at a walk while the pilgrim keeps up; at the ground they work, and then it is done.
func _go_tick(delta: float, pp: Vector3) -> void:
	var g := ground()
	if g == Vector3.INF or ended() != "":
		going = false
		return
	if _go_at.distance_to(pp) > KEEP_UP:
		return
	var to := g - _go_at
	to.y = 0.0
	if to.length() > AT_GROUND * 0.6:
		_go_at += to.normalized() * minf(to.length(), GO_SPEED * delta)
		_go_at = w.gpos(Vector2(_go_at.x, _go_at.z))
		return
	if _work == 0.0:
		_tell(SAY_WORK)
	_work += delta
	if _work >= WORK_SECS:
		going = false
		w.shared("_w_flag", ["bandend_%s_went" % ID])
		w.shared("_w_flag", ["rook_stone"])
		w.inv.add("heartwood", 3)
		_tell("Abe Rook: " + SAY_DONE)


## The Watcher's ground, for the compass, while they walk there with the pilgrim: [where, label].
func mark() -> Array:
	if not going:
		return []
	return [ground(), "The Watcher's ground"]


# ------------------------------------------------------------------ drawing

func _draw(at: Vector3, delta: float) -> void:
	var who := brothers()
	if _nodes.is_empty() or not is_instance_valid(_nodes.root) or (_nodes.figs as Array).size() != who.size():
		_build(who)
	var night := night_now() and not going
	var figs: Array = _nodes.figs
	for i in figs.size():
		var f: Figure = figs[i]
		var p := at + Vector3(1.6 * i, 0, -1.2 * i)
		if night:
			p = camp + Vector3(1.8 + 1.4 * i, 0, 1.0)
		p.y = w.terrain.height_at(p.x, p.z) - (Figure.SIT_DROP if night else 0.0)
		var was := f.global_position
		var mv := Vector2(p.x - was.x, p.z - was.z)
		if mv.length() > 0.001 and mv.length() < 3.0:
			f.rotation.y = atan2(mv.x, mv.y)
		f.global_position = p
		f.sit = 1.0 if night else 0.0
		f.stride = 1.0 if not night and mv.length() > 0.0005 and mv.length() < 3.0 else 0.0
		f.walk += clampf(mv.length(), 0.0, 1.0) * Figure.WALK_PER_M
	var dogs: Array = _nodes.dogs
	for i in dogs.size():
		var dg: Node3D = dogs[i]
		var th := float(i) * 2.1 + float(w.clock) * 0.7
		var p := at + Vector3(sin(th), 0, cos(th)) * (3.0 + i) if not night else camp + Vector3(-2.0 - i, 0, 1.5 * i)
		p.y = w.terrain.height_at(p.x, p.z)
		var was := dg.global_position
		var mv := Vector2(p.x - was.x, p.z - was.z)
		if mv.length() > 0.001 and mv.length() < 3.0:
			dg.rotation.y = atan2(mv.x, mv.y)
		dg.global_position = p
		if dg is SculptForm:
			(dg as SculptForm).pace = clampf(mv.length() / maxf(delta, 0.001), 0.0, 6.0) if mv.length() < 3.0 else 0.0
			(dg as SculptForm).tick(delta)
	(_nodes.stone as Node3D).visible = w.flags.has("rook_stone")


func _build(who: Array) -> void:
	_free()
	var root := Node3D.new()
	root.name = "RookBrothers"
	w.add_child(root)
	var figs: Array = []
	for i in who.size():
		var look := Figure.seeded(hash("rook:" + str(who[i])))
		look.head = 2      # caps with a black feather (a wide brim)
		look.coat = 3      # dusters
		look.dye = 5       # umber
		look.trinket = 1   # bandolier
		look.pack = 2
		var f := Figure.new().setup(look)
		f.arms_forward = false
		root.add_child(f)
		figs.append(f)
		var feather := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(0.03, 0.26, 0.08)
		feather.mesh = fb
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.04, 0.04, 0.05)
		feather.material_override = fm
		feather.position = Vector3(0.14, 1.95, 0)
		feather.rotation.z = -0.4
		f.add_child(feather)
	var lbl := Label3D.new()
	lbl.text = "The Rook Brothers"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.006
	lbl.modulate = Color(0.8, 0.74, 0.62)
	lbl.position = Vector3(0, 2.3, 0)
	lbl.visibility_range_end = 40.0
	figs[0].add_child(lbl)
	# Three dogs
	var dogs: Array = []
	for i in 3:
		var dg: Node3D
		if SculptForm.ready_for("kdog"):
			var sf := SculptForm.new()
			root.add_child(sf)
			sf.setup("kdog", 1.0)
			sf.ground_at = func(x: float, z: float) -> float: return float(w.terrain.height_at(x, z))
			dg = sf
		else:
			dg = MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.3, 0.4, 0.8)
			(dg as MeshInstance3D).mesh = bm
			root.add_child(dg)
		dogs.append(dg)
	# The hide: a hollow oak
	var oak := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 1.6
	cm.height = 7.0
	oak.mesh = cm
	var om := StandardMaterial3D.new()
	om.albedo_color = Color(0.17, 0.14, 0.11)
	oak.material_override = om
	root.add_child(oak)
	oak.global_position = Vector3(camp.x, w.terrain.height_at(camp.x, camp.z) + 3.3, camp.z)
	# The stone at Maelis's feet
	var stone := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.5, 0.35, 0.35)
	stone.mesh = sm
	var stm := StandardMaterial3D.new()
	stm.albedo_color = Color(0.55, 0.54, 0.5)
	stone.material_override = stm
	root.add_child(stone)
	var g := ground()
	if g != Vector3.INF:
		var sp := g + Vector3(3.0, 0, 2.0)
		stone.global_position = Vector3(sp.x, w.terrain.height_at(sp.x, sp.z) + 0.15, sp.z)
	_nodes = {"root": root, "figs": figs, "dogs": dogs, "stone": stone}


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)
