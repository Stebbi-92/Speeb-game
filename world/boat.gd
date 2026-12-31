class_name WBoat
extends Node3D
## A boat on the Grey Sea: a raft to paddle, or a sloop that runs before the wind. Whoever takes the
## helm steers it on their own machine and tells the fellowship where it is; the rest ride along.

const KINDS := {
	"raft": {"name": "Raft", "seats": 2, "hp": 160.0, "row": 4.2, "sail": 0.0, "turn": 0.9,
		"text": "Logs lashed together. Paddle it with the walking keys. Slow, and the waves come over it."},
	"sloop": {"name": "Sloop", "seats": 4, "hp": 420.0, "row": 1.8, "sail": 12.0, "turn": 0.55,
		"text": "A small boat with a mast. Raise the sail and run before the wind; steer with the walking keys."},
	"longboat": {"name": "Longboat", "seats": 8, "hp": 640.0, "row": 2.4, "sail": 10.5, "turn": 0.42,
		"text": "A long boat with oars and a mast, for a whole fellowship. Slower to turn than a sloop."},
	# The Rag-Bag (WAirship): it flies, and its own file says how
	"ragbag": {"name": "Rag-Bag", "seats": 4, "hp": 300.0, "row": 0.0, "sail": 0.0, "turn": 0.5,
		"text": "A boat's hull under a patched bag of sailcloth, lifted by a lamp-oil burner. It goes with the wind."},
}
## Where each seat is, on the deck: the helm first
const SEATS := {
	"raft": [Vector3(0, 0.45, -0.9), Vector3(0, 0.45, 0.9)],
	"sloop": [Vector3(0, 0.9, -2.4), Vector3(-0.7, 0.9, 0.2), Vector3(0.7, 0.9, 0.2), Vector3(0, 0.9, 2.0)],
	"longboat": [Vector3(0, 0.9, -3.9), Vector3(-0.7, 0.9, -2.2), Vector3(0.7, 0.9, -2.2), Vector3(-0.7, 0.9, -0.6),
		Vector3(0.7, 0.9, -0.6), Vector3(-0.7, 0.9, 1.6), Vector3(0.7, 0.9, 1.6), Vector3(0, 0.9, 3.3)],
	"ragbag": [Vector3(0, 0.9, -1.6), Vector3(-0.55, 0.9, 0.5), Vector3(0, 0.9, 1.7), Vector3(0.6, 0.9, -0.5)],
}

## What each seat is for. The helm steers; the sail-hand works the sail and trims it to run faster;
## the lookout calls what moves on the water; the gunner shoots harder from the swivel; each oar adds
## to the rowing. One pilgrim can sail a boat alone, but a full crew sails it best.
const STATIONS := {
	"raft": ["helm", "paddle"],
	"sloop": ["helm", "sail", "lookout", "gun"],
	"longboat": ["helm", "sail", "lookout", "gun", "oar", "oar", "oar", "oar"],
	"ragbag": ["helm", "stoker", "lookout", "gun"],
}
const STATION_TEXT := {
	"sail": "You work the sail: [%s] raises it, [%s] lowers it. Trimmed by your hand it runs a quarter faster.",
	"lookout": "You keep the lookout. You will see what moves on the water long before the others, and call it.",
	"gun": "You hold the swivel. Your shots strike a third harder from here.",
	"oar": "You take an oar. Each oar manned makes the rowing faster.",
	"paddle": "You take the second paddle. Two paddle faster than one.",
	"stoker": "You feed the burner. With you at it the Rag-Bag climbs twice as fast and burns less oil. Hold [%s] to pour in lamp oil from your pack.",
}
const TRIM := 1.25          ## sail speed with a sail-hand at it
const GUN_MULT := 1.33      ## the gunner's harm at the swivel
const OAR_ADD := 0.22       ## rowing speed added by each manned oar (or second paddle)

## Boat building (0.53). The sloop and the longboat are built on the shore. Their books teach a keel, made at a
## workbench and laid down on dry ground by the water: the boat is then on the stocks. Anyone in the fellowship
## adds the next stage from their own pack, and the boat grows as each goes on. Whole, it is launched down into
## the water and is an ordinary boat from then on. Each boat costs what it cost made whole at a bench (the
## stages sum to the old recipe), so the road's pace is kept; it is only spread over hands. The raft stays a
## quick make at the bench.
const KEEL_ITEM := {"sloop": "sloop_keel", "longboat": "longboat_keel"}
const KEEL_OF := {"sloop_keel": "sloop", "longboat_keel": "longboat"}
const STAGES := {
	"sloop": [
		{"id": "keel", "name": "the keel", "cost": {"wood": 8, "heartwood": 4}},
		{"id": "ribs", "name": "the ribs", "cost": {"wood": 8, "heartwood": 2}},
		{"id": "planks", "name": "the planking", "cost": {"wood": 12, "scrap": 4}},
		{"id": "mast", "name": "the mast and rigging", "cost": {"wood": 2, "cloth": 4, "scrap": 2}},
		{"id": "sail", "name": "the sail", "cost": {"cloth": 6}},
	],
	"longboat": [
		{"id": "keel", "name": "the keel", "cost": {"wood": 12, "heartwood": 6}},
		{"id": "ribs", "name": "the ribs", "cost": {"wood": 12, "heartwood": 4}},
		{"id": "planks", "name": "the planking", "cost": {"wood": 18, "scrap": 6, "salt_crystal": 2}},
		{"id": "mast", "name": "the oars, mast and rigging", "cost": {"wood": 8, "heartwood": 2, "cloth": 6, "scrap": 4}},
		{"id": "sail", "name": "the sail", "cost": {"cloth": 8}},
	],
}
const LAY_REACH := 15.0     ## a keel is laid no further than this from water deep enough to float the boat
const LAY_DEPTH := 1.8      ## how deep that water must be
const STOCKS_LIFT := 0.6    ## on the stocks the keel rests this high over the ground, on its cradle
const SLIDE_S := 3.0        ## seconds a launched boat takes to slide down into the water

var id := 0
var kind := "raft"
var spec: Dictionary
var hp := 100.0
var w   ## the wasteland
var yaw := 0.0
var speed := 0.0
var sail := 0             ## 0 furled, 1 half, 2 full
var riders := {}          ## peer -> seat
var _deck: Node3D
var _sail_n: Node3D
var _body: StaticBody3D
var _net_to := Vector3.ZERO
var _net_yaw := 0.0
var _send_t := 0.0
var _beached := false
var _wake: GPUParticles3D
var lamp_lit := true      ## a lit lamp at sea by night draws the Lamp-Eater up from the deep
var _lamp: OmniLight3D
var stocks := false       ## on the shore, being built (not yet launched)
var built := 0            ## (on the stocks) how many of its STAGES are on
var _stage_n: Array = []  ## the drawing of each stage, shown as it goes on
var _cradle: Node3D
var _slide := 0.0         ## (just launched) the time left of its slide into the water


func setup(lvl, bid: int, k: String) -> WBoat:
	w = lvl
	id = bid
	kind = k
	spec = KINDS[k]
	hp = float(spec.hp)
	return self


func _ready() -> void:
	process_physics_priority = -10   # moves before those aboard read their seats
	_net_to = global_position
	_net_yaw = yaw
	_deck = Node3D.new()
	add_child(_deck)
	if kind == "raft":
		var mi := MeshInstance3D.new()
		mi.mesh = raft_mesh()
		_deck.add_child(mi)
	else:
		_draw_boat()
	# Something to look at and step aboard by
	_body = StaticBody3D.new()
	_body.collision_layer = 16
	_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.0, 1.4, 3.8) if kind == "raft" else Vector3(2.6, 1.8, 10.0 if kind == "longboat" else 6.4)
	cs.shape = bs
	cs.position.y = 0.4
	_body.add_child(cs)
	_deck.add_child(_body)
	w.personal_interactable(_body, "", func(): w.boat_used(self), 0.0)
	_refresh_prompt()


static var _raft: ArrayMesh


## The raft, drawn once and shared: seven logs side by side, their bark half gone, lashed with rope to three cross
## timbers, and a paddle lying along them. Its logs' tops stand 0.4 m over its keel's line; it is about 3 m across and
## 3.8 m long.
static func raft_mesh() -> ArrayMesh:
	if _raft != null:
		return _raft
	var b := WProps.Builder.new()
	var rr := RandomNumberGenerator.new()
	rr.seed = 7101
	var bark := WProps.mat("bark", Color(0.8, 0.74, 0.68))
	var bare := WProps.mat("deadwood", Color(0.86, 0.78, 0.66))
	var rope := WProps.mat("rope", Color.WHITE, 3.0)
	for i in 7:
		var x := -1.2 + i * 0.4 + rr.randf_range(-0.02, 0.02)
		var r := rr.randf_range(0.18, 0.21)
		var l0 := -1.72 - rr.randf_range(0.0, 0.06)
		var l1 := 1.72 + rr.randf_range(0.0, 0.06)
		var pts: Array = []
		var rad: Array = []
		for k in 5:
			var t := float(k) / 4.0
			pts.append(Vector3(x + sin(t * 3.0 + i) * 0.02, 0.2, lerpf(l0, l1, t)))
			rad.append(r * lerpf(1.05, 0.92, t))
		b.tube(bark if i % 2 == 0 else bare, pts, rad, 8, 2.0, 0.6, rr, 0.04, false, true, true)
	for z in [-1.4, 0.0, 1.4]:
		b.tube(bark, [Vector3(-1.5, 0.47, z), Vector3(1.5, 0.47, z + 0.04)], [0.09, 0.085], 7, 1.0, 1.0, rr, 0.04, false, true, true)
		# a lashing round the timber and each log it crosses
		for i in 7:
			var x := -1.2 + i * 0.4
			var loop: Array = []
			var lr: Array = []
			for k in 10:
				var a := float(k) / 10.0 * TAU
				loop.append(Vector3(x, 0.33 + sin(a) * 0.31, z + cos(a) * 0.12))
				lr.append(0.016)
			b.tube(rope, loop, lr, 5, 1.0, 0.1, null, 0.0, true)
	# the paddle: a shaft and a broad blade, lying along the logs at one side
	var dark := WVessels.mat("planks", WVessels.DARKWOOD)
	b.tube(dark, [Vector3(1.32, 0.59, -1.5), Vector3(1.25, 0.43, 0.3)], [0.03, 0.03], 6, 1.0, 1.0, null, 0.0, false, true, true)
	b.box(dark, Transform3D(Basis(Vector3.UP, 0.04), Vector3(1.22, 0.42, 0.75)), Vector3(0.17, 0.03, 0.85), 0.01)
	_raft = b.commit()
	return _raft


## The sloop or the longboat, drawn in its stages (STAGES): the keel with its stem and stern posts, the ribs,
## the planking (hull, deck, rails, strakes, a coil and a bucket), the mast with its stays and the stern lantern
## (and the longboat's oars), then the sail. On the stocks only the stages on so far are shown, over a cradle.
func _draw_boat() -> void:
	var k := 1.6 if kind == "longboat" else 1.0   # the longboat is the sloop drawn out
	_stage_n.clear()
	for i in 5:
		var sn := Node3D.new()
		_deck.add_child(sn)
		_stage_n.append(sn)
	var keel_n: Node3D = _stage_n[0]
	var ribs_n: Node3D = _stage_n[1]
	var plank_n: Node3D = _stage_n[2]
	var mast_n: Node3D = _stage_n[3]
	var dark := WVessels.mat("planks", Color(0.48, 0.43, 0.4))
	# The keel, and the stem and stern posts that rise from it
	var keel = w.box(Vector3.ZERO, Vector3(0.18, 0.16, 5.6 * k), dark, false)
	keel.reparent(keel_n, false)
	keel.position = Vector3(0, -0.42, 0.2)
	var stem = w.box(Vector3.ZERO, Vector3(0.16, 1.5, 0.16), dark, false)
	stem.reparent(keel_n, false)
	stem.position = Vector3(0, 0.25, 2.8 * k + 0.35)
	stem.rotation.x = 0.45
	var stern = w.box(Vector3.ZERO, Vector3(0.16, 1.3, 0.16), dark, false)
	stern.reparent(keel_n, false)
	stern.position = Vector3(0, 0.2, -2.6 * k)
	stern.rotation.x = -0.15
	# The ribs: a frame of bent timbers along the keel, as the boat's bones
	var ribs := 5 if kind == "sloop" else 8
	for i in ribs:
		var z := lerpf(-2.2 * k, 2.4 * k, float(i) / float(ribs - 1))
		var wide := 1.0 - 0.35 * pow(absf(z - 0.1) / (2.6 * k), 2.0)   # narrower toward bow and stern
		var floor_t = w.box(Vector3.ZERO, Vector3(2.2 * wide, 0.1, 0.12), WVessels.mat("planks", WVessels.DARKWOOD), false)
		floor_t.reparent(ribs_n, false)
		floor_t.position = Vector3(0, -0.34, z)
		for side in [-1.0, 1.0]:
			var post = w.box(Vector3.ZERO, Vector3(0.1, 1.25, 0.12), WVessels.mat("planks", WVessels.DARKWOOD), false)
			post.reparent(ribs_n, false)
			post.position = Vector3(side * 1.08 * wide, 0.22, z)
			post.rotation.z = -side * 0.12
	# The planking: the hull and its deck
	var hull = w.box(Vector3.ZERO, Vector3(2.4, 1.0, 5.4 * k), WVessels.mat("planks", WVessels.DARKWOOD), false)
	hull.reparent(plank_n, false)
	hull.position = Vector3(0, 0.1, 0)
	var bow := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(2.4, 1.6, 1.0)
	bow.mesh = pm
	bow.material_override = WVessels.mat("planks", WVessels.DARKWOOD)
	plank_n.add_child(bow)
	bow.position = Vector3(0, 0.1, 2.7 * k + 0.5)
	bow.rotation = Vector3(PI * 0.5, 0, 0)
	var deck = w.box(Vector3.ZERO, Vector3(2.2, 0.1, 5.2 * k), WVessels.mat("planks"), false)
	deck.reparent(plank_n, false)
	deck.position = Vector3(0, 0.62, 0)
	for side in [-1.0, 1.0]:
		var rail = w.box(Vector3.ZERO, Vector3(0.12, 0.35, 5.2 * k), WVessels.mat("planks"), false)
		rail.reparent(plank_n, false)
		rail.position = Vector3(side * 1.15, 0.85, 0)
		if kind == "longboat":
			for i in 4:
				var oar = w.box(Vector3.ZERO, Vector3(2.2, 0.08, 0.1), WVessels.mat("planks", WVessels.DARKWOOD), false)
				oar.reparent(mast_n, false)
				oar.position = Vector3(side * 2.0, 0.55, -2.6 + i * 1.6)
				oar.rotation.z = side * 0.35
		# Detail (vessel kit): rub strakes, a coil of line and a bucket on deck
		for y in [-0.05, 0.38]:
			var strake = w.box(Vector3.ZERO, Vector3(0.06, 0.1, 5.3 * k), dark, false)
			strake.reparent(plank_n, false)
			strake.position = Vector3(side * 1.22, y, 0)
	WVessels.coil(w, plank_n, Vector3(-0.6, 0.68, 1.8 * k))
	WVessels.bucket(w, plank_n, Vector3(0.6, 0.67, -1.6 * k))
	# The mast, its stays and shrouds from the masthead, and the stern lantern's iron cage
	var mast = w.cyl(Vector3.ZERO, 0.12, 6.5, WVessels.mat("planks", WVessels.DARKWOOD), false, 0.09, 8)
	mast.reparent(mast_n, false)
	mast.position = Vector3(0, 3.8, 0.6)
	for side in [-1.0, 1.0]:
		WVessels.rope(w, mast_n, Vector3(side * 1.15, 0.9, 0.6), Vector3(side * 0.08, 6.9, 0.6), 0.02)
	WVessels.rope(w, mast_n, Vector3(0, 0.9, 2.7 * k + 0.6), Vector3(0, 6.9, 0.65), 0.02)
	WVessels.rope(w, mast_n, Vector3(0, 0.9, -2.5 * k), Vector3(0, 6.9, 0.55), 0.02)
	var cage: MeshInstance3D = w.cyl(Vector3.ZERO, 0.13, 0.3, WVessels.mat("iron"), false, 0.1, 6)
	cage.reparent(mast_n, false)
	cage.position = Vector3(0, 2.0, -2.6 * k)
	var cap: MeshInstance3D = w.cyl(Vector3.ZERO, 0.16, 0.12, WVessels.mat("iron"), false, 0.03, 6)
	cap.reparent(mast_n, false)
	cap.position = Vector3(0, 2.21, -2.6 * k)
	var lpost: MeshInstance3D = w.cyl(Vector3.ZERO, 0.04, 1.0, WVessels.mat("planks", WVessels.DARKWOOD), false, 0.04, 6)
	lpost.reparent(mast_n, false)
	lpost.position = Vector3(0, 1.35, -2.6 * k)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.75, 0.45)
	_lamp.light_energy = 1.2
	_lamp.omni_range = 8.0
	_lamp.position = Vector3(0, 2.0, -2.6 * k)
	mast_n.add_child(_lamp)
	# The sail and its boom
	_sail_n = _stage_n[4]
	_sail_n.position = Vector3(0, 0, 0.6)
	var cloth = w.box(Vector3.ZERO, Vector3(0.04, 4.6, 2.8), WVessels.mat("sailcloth"), false)
	cloth.reparent(_sail_n, false)
	cloth.position = Vector3(0, 4.0, -1.4)
	var boom = w.cyl(Vector3.ZERO, 0.07, 3.0, WVessels.mat("planks", WVessels.DARKWOOD), false, -1.0, 6)
	boom.reparent(_sail_n, false)
	boom.position = Vector3(0, 1.6, -1.4)
	boom.rotation.x = PI * 0.5
	# The cradle it is built on: two trestles under the keel, left on the shore when it is launched
	_cradle = Node3D.new()
	add_child(_cradle)
	for z in [-1.8 * k, 1.8 * k]:
		var beam = w.box(Vector3.ZERO, Vector3(1.8, 0.14, 0.3), WVessels.mat("planks", WVessels.DARKWOOD), false)
		beam.reparent(_cradle, false)
		beam.position = Vector3(0, -0.57, z)
		for side in [-1.0, 1.0]:
			var chock = w.box(Vector3.ZERO, Vector3(0.22, 0.4, 0.3), dark, false)
			chock.reparent(_cradle, false)
			chock.position = Vector3(side * 0.55, -0.35, z)
			chock.rotation.z = side * 0.5
	_show_stages()


## Shows the stages on so far (all of them once launched), and the cradle while it is on the stocks.
func _show_stages() -> void:
	var n := built if stocks else _stage_n.size()
	for i in _stage_n.size():
		(_stage_n[i] as Node3D).visible = i < n
	if _stage_n.size() > 1:
		(_stage_n[1] as Node3D).visible = n == 2   # the ribs are hidden inside the planking once it is on
	if _cradle:
		_cradle.visible = stocks
	if _lamp:
		_lamp.visible = lamp_lit and not stocks


## The seat this pilgrim holds aboard, in the world.
func seat_pos(pl: Node3D) -> Vector3:
	var seat := int(riders.get(Net.me(), 0))
	if pl != w.player:
		for p in riders:
			if w.avatars.get(p) == pl:
				seat = int(riders[p])
	var seats: Array = SEATS[kind]
	return _deck.to_global(seats[clampi(seat, 0, seats.size() - 1)]) + Vector3(0, 0.1, 0)


## The station a pilgrim holds aboard ("" if not aboard).
func station_of(peer: int) -> String:
	if not riders.has(peer):
		return ""
	var st: Array = STATIONS.get(kind, ["helm"])
	var seat := int(riders[peer])
	return str(st[seat]) if seat < st.size() else "seat"


## How many pilgrims hold this station.
func manned(station: String) -> int:
	var n := 0
	for p in riders:
		if station_of(int(p)) == station:
			n += 1
	return n


## The next free seat after this pilgrim's own, round the boat (never the helm), or -1.
func next_free_after(seat: int) -> int:
	var taken := riders.values()
	var n := int(spec.seats)
	for k in range(1, n):
		var s := (seat + k) % n
		if s != 0 and not s in taken:
			return s
	return -1


func pilot() -> int:
	for p in riders:
		if int(riders[p]) == 0:
			return int(p)
	return 0


func free_seat() -> int:
	var taken := riders.values()
	for s in int(spec.seats):
		if not s in taken:
			return s
	return -1


func _refresh_prompt() -> void:
	if not is_instance_valid(_body):
		return
	if stocks:
		_stocks_prompt()
		return
	var t := ""
	if riders.has(Net.me()):
		t = "Step off the %s" % str(spec.name).to_lower()
	elif free_seat() == 0:
		t = "Take the helm of the %s" % str(spec.name).to_lower()
	elif free_seat() > 0:
		t = "Climb aboard the %s" % str(spec.name).to_lower()
	_body.set_meta("prompt", t)
	if hp < float(spec.hp) - 1.0 and not riders.has(Net.me()) and t != "":
		_body.set_meta("on_hold", func(): w.mend_boat(self))
		_body.set_meta("hold_prompt", "Mend (4 wood)")
	elif riders.has(Net.me()) and int(riders[Net.me()]) != 0 and next_free_after(int(riders[Net.me()])) > 0:
		var to := next_free_after(int(riders[Net.me()]))
		_body.set_meta("on_hold", func(): w.shared("_rq_station", [id, Net.me(), to]))
		_body.set_meta("hold_prompt", "Move to the %s" % str(STATIONS[kind][to]))
	elif riders.has(Net.me()) and _lamp != null:
		_body.set_meta("on_hold", func(): w.shared("_w_boat_lamp", [id, not lamp_lit]))
		_body.set_meta("hold_prompt", "Douse the lamp" if lamp_lit else "Light the lamp")
	elif _body.has_meta("on_hold"):
		_body.remove_meta("on_hold")


func set_lamp(on: bool) -> void:
	lamp_lit = on
	if _lamp:
		_lamp.visible = on and not stocks
	_refresh_prompt()


## Whether this boat shows a light on the water.
func shows_light() -> bool:
	return _lamp != null and lamp_lit and not stocks


func set_riders(r: Dictionary) -> void:
	riders = r
	_refresh_prompt()


func _physics_process(delta: float) -> void:
	var sea: WSea = w.sea
	if sea == null:
		return
	if stocks:
		# On the stocks: it rests on its cradle, still
		rotation.y = yaw
		_deck.position = Vector3.ZERO
		_deck.rotation = Vector3.ZERO
		return
	var settle := 1.0   # (sliding down into the water) how far it has come to ride the waves
	if _slide > 0.0:
		_slide = maxf(0.0, _slide - delta)
		settle = 1.0 - _slide / SLIDE_S
	if station_of(Net.me()) == "sail":
		_work_sail()
	elif station_of(Net.me()) == "lookout":
		_look_out(delta)
	if riders.has(Net.me()) and int(riders[Net.me()]) == 0:
		_steer(delta)
		_send_t -= delta
		if _send_t <= 0.0:
			_send_t = 0.12
			w.shared("_w_boat_move", [id, global_position, yaw, speed, sail])
	else:
		# Carried along where its pilot says it is
		global_position = global_position.lerp(_net_to, minf(1.0, delta * (1.4 if _slide > 0.0 else 8.0)))
		yaw = lerp_angle(yaw, _net_yaw, minf(1.0, delta * 8.0))
	rotation.y = yaw
	# Riding the waves: up and down with them, and tipped by their slope
	var x := global_position.x
	var z := global_position.z
	var h := sea.wave(x, z)
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var r := Vector3(f.z, 0, -f.x)
	var ahead := sea.wave(x + f.x * 2.0, z + f.z * 2.0) - sea.wave(x - f.x * 2.0, z - f.z * 2.0)
	var side := sea.wave(x + r.x * 1.2, z + r.z * 1.2) - sea.wave(x - r.x * 1.2, z - r.z * 1.2)
	_deck.position.y = (h - (0.15 if kind == "raft" else 0.35) - global_position.y + WIsles.SEA_Y) * settle
	_deck.rotation = Vector3(-atan(ahead / 4.0), 0, atan(side / 2.4) * 0.8) * settle
	if _sail_n:
		# The sail swings to take the wind, and is drawn up when furled
		var rel := wrapf(sea.wind_ang - (PI * 0.5 - yaw), -PI, PI)
		_sail_n.rotation.y = lerp_angle(_sail_n.rotation.y, clampf(-rel * 0.5, -1.2, 1.2), minf(1.0, delta * 2.0))
		_sail_n.scale.y = lerpf(_sail_n.scale.y, [0.15, 0.6, 1.0][sail], minf(1.0, delta * 3.0))


## The helm: forward and back paddle (or raise and lower the sail), left and right turn.
func _steer(delta: float) -> void:
	var sea: WSea = w.sea
	var pl = w.player
	var input := Vector2.ZERO
	if not pl.input_locked and not w.hud.pause_panel.visible:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var want := 0.0
	var hand := manned("sail") > 0     # a sail-hand has the sail: the helm only steers
	var rowing := 1.0 + OAR_ADD * (manned("oar") + manned("paddle"))
	if float(spec.sail) > 0.0:
		if Input.is_action_just_pressed("move_forward") and not pl.input_locked and not hand:
			sail = mini(2, sail + 1)
			w.hud.notify(["The sail is furled.", "Half sail.", "Full sail."][sail])
		if Input.is_action_just_pressed("move_back") and not pl.input_locked and not hand:
			sail = maxi(0, sail - 1)
			w.hud.notify(["The sail is furled.", "Half sail.", "Full sail."][sail])
		# Before the wind is fastest; across it, good; into it, barely at all
		var heading := Vector2(sin(yaw), cos(yaw))
		var wind_v := Vector2(cos(sea.wind_ang), sin(sea.wind_ang))
		var catch_k := 0.2 + 0.8 * maxf(0.0, (heading.dot(wind_v) + 0.4) / 1.4)
		want = float(spec.sail) * sail / 2.0 * catch_k * (0.4 + 0.6 * sea.wind) * w.boat_speed_mult() * (TRIM if hand else 1.0)
		if sail == 0:
			want = -input.y * float(spec.row) * rowing
	else:
		want = -input.y * float(spec.row) * w.boat_speed_mult() * rowing
	if w.lights and w.lights.in_kelp(global_position):
		want *= WLights.KELP_SLOW   # the kelp drags at the hull
	speed = lerpf(speed, want, minf(1.0, delta * (0.6 if float(spec.sail) > 0.0 else 1.5)))
	yaw -= input.x * float(spec.turn) * delta * clampf(absf(speed) / 3.0 + 0.4, 0.4, 1.2)
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var next := global_position + f * speed * delta
	# Run aground in the shallows: it stops, and must be backed off or pushed round
	var probe := next + f * signf(speed) * (2.0 if kind == "raft" else (5.0 if kind == "longboat" else 3.2))
	if w.terrain.height_at(probe.x, probe.z) > WIsles.SEA_Y - (0.4 if kind == "raft" else 0.9):
		if not _beached and absf(speed) > 1.5:
			w.hud.notify("You run aground.")
			w.sfx("thud", -6, global_position)
		_beached = true
		speed = 0.0
		return
	_beached = false
	global_position = Vector3(next.x, WIsles.SEA_Y, next.z)


## The sail-hand raises and lowers the sail and tells the fellowship (the helm takes it up).
func _work_sail() -> void:
	if float(spec.sail) <= 0.0 or w.player.input_locked or w.hud.pause_panel.visible:
		return
	var to := sail
	if Input.is_action_just_pressed("move_forward"):
		to = mini(2, sail + 1)
	if Input.is_action_just_pressed("move_back"):
		to = maxi(0, sail - 1)
	if to != sail:
		w.shared("_w_boat_sail", [id, to])


func sail_set(to: int) -> void:
	sail = clampi(to, 0, 2)
	if riders.has(Net.me()) and station_of(Net.me()) in ["helm", "sail"]:
		w.hud.notify(["The sail is furled.", "Half sail.", "Full sail."][sail])


var _look_t := 0.0
var _called := {}
const LOOK_FAR := 280.0    ## how far the lookout sees what moves on the water

## The lookout sees every form near the boat long before the others, and calls it with where it lies.
func _look_out(delta: float) -> void:
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = 2.0
	var f := Vector3(sin(yaw), 0, cos(yaw))
	for e in w.enemies:
		if not is_instance_valid(e) or not e.is_alive() or _called.has(e.get_instance_id()):
			continue
		var d: Vector3 = e.global_position - global_position
		d.y = 0
		if d.length() > LOOK_FAR or d.length() < 25.0:
			continue
		_called[e.get_instance_id()] = true
		w.shared("_w_lookout", [id, e.global_position, str(e.spec.name), bearing(f, d)])
		return


## Where a thing lies from the boat, in a sailor's words.
static func bearing(f: Vector3, d: Vector3) -> String:
	var a := rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(d.x, d.z)))
	if absf(a) < 30.0:
		return "dead ahead"
	if absf(a) > 150.0:
		return "astern"
	var side := "starboard" if a > 0.0 else "port"   # facing +z, starboard lies toward -x
	return ("off the %s bow" if absf(a) < 90.0 else "off the %s quarter") % side


## Where its pilot says it is.
func net_set(p: Vector3, y: float, sp: float, sl: int) -> void:
	_net_to = p
	_net_yaw = y
	speed = sp
	if manned("sail") == 0 or station_of(Net.me()) != "sail":
		sail = sl


# ------------------------------------------------------------------ boat building: on the stocks

## The stage it wants next (on the stocks), or {} once whole.
func next_stage() -> Dictionary:
	var st: Array = STAGES.get(kind, [])
	return st[built] if stocks and built < st.size() else {}


## Whole on the stocks: every stage on, waiting to be launched.
func ready_to_launch() -> bool:
	return stocks and built >= (STAGES.get(kind, []) as Array).size()


static func cost_text(c: Dictionary) -> String:
	var bits: Array = []
	for k in c:
		bits.append("%d %s" % [int(c[k]), Items.iname(k).to_lower()])
	return ", ".join(bits)


func _stocks_prompt() -> void:
	var nm := str(spec.name).to_lower()
	var t := "Launch the %s" % nm if ready_to_launch() else "Add %s to the %s (%s)" % [next_stage().name, nm, cost_text(next_stage().cost)]
	_body.set_meta("prompt", t)
	if _body.has_meta("on_hold"):
		_body.remove_meta("on_hold")
	_body.set_meta("hold_prompt", "")


## Interact on it while it is on the stocks: add the next stage from the pack, or launch it once whole.
func stocks_used() -> void:
	if ready_to_launch():
		var to := water_near(w, global_position, kind)
		if to == Vector3.INF:
			w.hud.notify("There is no water deep enough near it to launch it.")
			return
		w.shared("_rq_hull_launch", [id, to])
		return
	var s := next_stage()
	if s.is_empty():
		return
	var short: Array = []
	for k in s.cost:
		var need: int = int(s.cost[k]) - int(w.inv.count(k))
		if need > 0:
			short.append("%d more %s" % [need, Items.iname(k).to_lower()])
	if not short.is_empty():
		w.hud.notify("To add %s you need %s." % [s.name, " and ".join(short)])
		return
	for k in s.cost:
		w.inv.take(k, int(s.cost[k]))
	w.shared("_rq_hull_stage", [id, kind, built, Net.me()])
	w.sfx("carve", -5, global_position, 0.8)


## A stage has gone on (every machine). `by` is the pilgrim who added it.
func built_set(n: int, by: int) -> void:
	var had := built
	built = clampi(n, 1, (STAGES[kind] as Array).size())
	_show_stages()
	_refresh_prompt()
	if built <= had or w.player == null or w.player.global_position.distance_to(global_position) > 40.0:
		return
	var nm := str(spec.name).to_lower()
	var who := "You add" if by == Net.me() else "%s adds" % Net.name_of(by)
	var done: Dictionary = STAGES[kind][built - 1]
	if ready_to_launch():
		w.hud.title_card("The %s" % spec.name, "Built on the shore")
		w.hud.notify("%s %s. The %s is whole: launch it into the water with [%s]." % [who, done.name, nm, Game.key_text("interact")])
	else:
		w.hud.notify("%s %s. The %s wants %s next." % [who, done.name, nm, next_stage().name])


## Launched (every machine): off the cradle and down into the water at p.
func launch_to(p: Vector3) -> void:
	stocks = false
	built = (STAGES.get(kind, []) as Array).size()
	_slide = SLIDE_S
	_net_to = p
	_show_stages()
	_refresh_prompt()
	w.sfx("splash", -6, p)
	if w.player and w.player.global_position.distance_to(global_position) < 40.0:
		w.hud.notify("The %s slides off the cradle and down into the water." % str(spec.name).to_lower())


## Water deep enough to float a boat of this kind, as near p as can be found within LAY_REACH (INF if none).
static func water_near(world, p: Vector3, k: String) -> Vector3:
	var depth := 1.2 if k == "raft" else LAY_DEPTH
	for ring in range(1, 7):
		var r := ring * LAY_REACH / 6.0
		for j in 16:
			var a := TAU * j / 16.0
			var q := p + Vector3(cos(a), 0, sin(a)) * r
			if world.terrain.is_water(q.x, q.z, depth):
				return Vector3(q.x, WIsles.SEA_Y, q.z)
	return Vector3.INF


## A keel from the pack, laid down on the shore before the pilgrim: a boat on the stocks begins.
static func lay_keel(world, item: String) -> bool:
	var k: String = KEEL_OF.get(item, "")
	if k == "":
		return false
	var pl = world.player
	if pl.mount != null or pl.vessel != null:
		world.hud.notify("Get down first.")
		return false
	var at: Vector3 = pl.global_position - pl.global_transform.basis.z * 4.0
	var len := 3.4 * (1.6 if k == "longboat" else 1.0)
	if world.terrain.is_water(at.x, at.z, -0.1):
		world.hud.notify("Lay the keel on dry ground at the water's edge, not in the water.")
		return false
	var to := water_near(world, at, k)
	if to == Vector3.INF:
		world.hud.notify("Lay the keel on the shore, close to water deep enough to float a %s." % k)
		return false
	var dir := Vector3(to.x - at.x, 0, to.z - at.z).normalized()
	var yaw := atan2(dir.x, dir.z)   # its bow toward the water
	var g := -INF
	for f in [-len, 0.0, len]:
		var q: Vector3 = at + dir * f
		g = maxf(g, world.terrain.height_at(q.x, q.z))
	g = maxf(g, WIsles.SEA_Y)
	if world.inv.take(item, 1) < 1:
		return false
	world.shared("_rq_keel", [Net.me(), k, Vector3(at.x, g + STOCKS_LIFT, at.z), yaw])
	world.sfx("carve", -6, at, 0.5)
	world.hud.notify("You lay the keel down on the shore. Add the ribs, the planking, the mast and the sail to it; anyone in the fellowship can bring a stage.")
	return true


## What is kept of it beyond its kind, place, heading and hull: on the stocks, how far it is built.
func extra_data() -> Dictionary:
	return {"stocks": true, "built": built} if stocks else {}


func extra_set(d: Dictionary) -> void:
	var n := (STAGES.get(kind, []) as Array).size()
	stocks = bool(d.get("stocks", false)) and n > 0
	built = clampi(int(d.get("built", 1)), 1, n) if stocks else n
	if is_inside_tree():
		_show_stages()
		_refresh_prompt()
