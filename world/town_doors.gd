class_name WTownDoors
extends Node
## The doors of the towns and the city, which open (art bible, Places: "Doors open. No door is a picture."). Each
## hangs on its hinge, shut, and is opened by a pilgrim's hand or by the townsfolk going in and out about their
## day, who shut it again behind them. A pilgrim's open or shut is shared with the fellowship; the folk's comings and
## goings are each machine's own, as the folk are (Gameplay bible, the living world: computed, not simulated). By
## day in fair weather a household may leave its door standing open for a while, and an inn's stands open all day
## (ambient). At dusk, in rain and storm the town shuts up, and the host shuts what a pilgrim left open, away from
## any pilgrim (the night shows on the town). Saint Hesk's closed homes (art bible, Building rule 5) have real doors on hinges too: their
## own people go in and out by them, and a pilgrim may knock.

const OPEN_A := PI * 0.5 - 0.15   ## how far a door swings in, as the kits drew them standing open
const SWING := 2.4                 ## radians a second, opening; shutting is a little slower, then the thud
const NEAR := 48.0                 ## doors further than this from the pilgrim are not looked at for the folk
const CELL := 16.0
const HOLD := 1.3                  ## seconds a door is held open after someone goes through it
const FOLK_DB := -4.0              ## the townsfolk's doors, a little under a pilgrim's (a busy street is not all doors)
const SLOT_H := 1.5                ## hours a household keeps its door as it is, before it may change its mind

static var all: Array = []        ## every door hung: see hang()
static var _by_id := {}
static var _cells := {}           ## Vector2i -> [door], by CELL metres, once placed
static var _pending: Array = []   ## hung, not yet placed in the world's cells (its house may not stand yet)

var w
var _t := 0.0
var _moving: Array = []
var _was_night := false


func setup(lvl) -> WTownDoors:
	w = lvl
	name = "TownDoors"
	all.clear()
	_by_id.clear()
	_cells.clear()
	_pending.clear()
	return self


# ------------------------------------------------------------------ hanging them

## Hangs a door on parent: its hinge at xf (in parent's space), the leaf running along +x from the hinge with its
## outer face toward +z, shut. leaf: the drawn leaf, put under the hinge. wd, ht: the leaf's size, for its body.
## opts: "sign" (-1 for a leaf hung on its right, running along -x), "kind" ("wood", "iron", "city"), "word"
## ("door"), "open_a" (how far it swings), "locked" (what a pilgrim is told, for one that is never opened),
## "knock" (a closed home: knocked at, not opened by a pilgrim), "pair" (a second leaf: [xf, leaf], hung on its
## right, for double doors). Returns the door: {id, hinges, body, at, out, ...}.
static func hang(parent: Node3D, xf: Transform3D, wd: float, ht: float, leaf: Node3D, opts := {}) -> Dictionary:
	var sgn := float(opts.get("sign", 1.0))
	var d := {"hinges": [], "wd": wd, "ht": ht, "kind": str(opts.get("kind", "wood")), "word": str(opts.get("word", "door")),
		"open_a": float(opts.get("open_a", OPEN_A)), "locked": str(opts.get("locked", "")), "knock": bool(opts.get("knock", false)),
		"day_open": false, "open": false, "hold": 0.0, "a": 0.0, "id": "", "at": Vector3.ZERO, "out": Vector3.BACK,
		"parent": parent, "xf": xf, "body": null, "loud": 0.0}
	d.hinges.append([_hinge(parent, xf, leaf), sgn])
	if opts.has("pair"):
		var pr: Array = opts.pair
		d.hinges.append([_hinge(parent, pr[0], pr[1]), -sgn])
	# Its body: on the leaf, swinging with it, for a door that opens; still in the doorway for one that does not
	var body := StaticBody3D.new()
	body.name = "DoorBody"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	var span := wd * (2.0 if opts.has("pair") else 1.0)
	bs.size = Vector3(span, ht, 0.1)
	cs.shape = bs
	cs.position = Vector3(span * 0.5 * sgn, ht * 0.5, 0.0)
	body.add_child(cs)
	var still: bool = d.knock or d.locked != "" or opts.has("pair")
	if still:
		# (a pair's body stands in the doorway and is let through once the leaves are open)
		var holder := Node3D.new()
		holder.transform = xf
		parent.add_child(holder)
		holder.add_child(body)
		body.collision_layer = 16 if d.knock else (1 | 16)
		if d.knock:
			cs.position.z = 0.06   # (before the leaf, so a pilgrim's eye finds it, not the house behind)
	else:
		(d.hinges[0][0] as Node3D).add_child(body)
		body.collision_layer = 1 | 16
	d.body = body
	body.set_meta("door", true)   # (a doorway a pilgrim opens, not a wall: the walk checks pass through it)
	body.set_meta("prompt", _prompt(d))
	body.set_meta("on_interact", func(): _used(d))
	all.append(d)
	_pending.append(d)
	return d


static func _hinge(parent: Node3D, xf: Transform3D, leaf: Node3D) -> Node3D:
	var h := Node3D.new()
	h.name = "Hinge"
	h.transform = xf
	h.set_meta("hinge", true)   # (never gathered into a town's still meshes: WBatch.KEEP_META)
	parent.add_child(h)
	if leaf != null:
		h.add_child(leaf)
	return h


## The leaves a town kit's Mesher was given (WTownKit.Mesher.leaf), drawn with its trim sheet and hung on n.
## Called where the kit's mesh is put on n. Gives back the doors hung.
static func hang_kit(n: Node3D, m, k: String) -> Array:
	var out: Array = []
	for lf in m.leaves:
		var size: Vector3 = lf.size
		var lm = WTownKit.Mesher.new(WTownKit.STYLE[k].parts, float(WTownKit.STYLE[k].vh))
		lm.col = lf.col
		var mid := Transform3D(Basis(), Vector3(size.x * 0.5, size.y * 0.5, 0.0))
		lm.cbox(mid, size, 0.01, "door", float(lf.uoff))
		if bool(lf.latch):
			# its latch, a ring of iron at hand height, on both faces
			for sz in [1.0, -1.0]:
				lm.cbox(Transform3D(Basis(), Vector3(size.x * 0.88, 1.05, sz * (size.z * 0.5 + 0.02))), Vector3(0.06, 0.12, 0.04), 0.01, "iron")
		var mi := MeshInstance3D.new()
		mi.mesh = lm.commit(WTownKit.mats(k))
		mi.name = "Leaf"
		mi.visibility_range_end = 120.0
		out.append(hang(n, lf.xf, size.x, size.y, mi, {"open_a": float(lf.open_a)}))
	m.leaves.clear()
	return out


## Marks the doors hung on n as an inn's: they stand open by day.
static func mark_inn(n: Node3D) -> void:
	for d in all:
		if d.parent == n:
			d.day_open = true


static func _prompt(d: Dictionary) -> String:
	if d.knock:
		return "Knock at the door"
	if d.locked != "":
		return "Try the " + str(d.word)
	return ("Close the " if d.open else "Open the ") + str(d.word)


static func _used(d: Dictionary) -> void:
	var lvl = Game.main.level if Game.main and "level" in Game.main else null
	if lvl == null or not lvl.get("doors"):
		return
	(lvl.doors as WTownDoors).use(d)


# ------------------------------------------------------------------ a pilgrim's hand

## A pilgrim's hand on a door: knocked at, tried, or opened and shut for the fellowship.
func use(d: Dictionary) -> void:
	_place_pending()
	if d.knock:
		_sound("door_knock", 0.0, d.at, ["door_locked", "carve"])
		w.hud.notify("You knock. No one comes to the door.")
		return
	if d.locked != "":
		_sound("door_locked", 0.0, d.at, ["carve"])
		w.hud.notify(d.locked)
		return
	w.shared("_rq_tdoor", [str(d.id)])


## Asked of the host: the door opened if it was shut, or shut if open.
func rq(id: String) -> void:
	_place_pending()
	if Net.authority() and _by_id.has(id):
		var d: Dictionary = _by_id[id]
		w.shared("_w_tdoor", [id, not (d.open or _a_want(d))])


## Shared: a pilgrim opened (or shut) the door.
func set_open(id: String, open: bool) -> void:
	_place_pending()
	if not _by_id.has(id):
		return
	var d: Dictionary = _by_id[id]
	d.open = open
	if not open:
		d.hold = 0.0
	d.loud = 0.0
	_aim(d)


## Whether a door is open or opening (the leaf off its frame).
static func is_open(d: Dictionary) -> bool:
	return float(d.a) > 0.05


## The door nearest p within r, or {}.
static func near(p: Vector3, r := 2.0) -> Dictionary:
	var best := {}
	var bd := r
	for d in all:
		if not is_instance_valid(d.parent):
			continue
		var at: Vector3 = d.at if d.id != "" else (d.parent as Node3D).global_transform * (d.xf as Transform3D) * Vector3(float(d.wd) * 0.5, 0, 0)
		var dd := Vector2(at.x - p.x, at.z - p.z).length()
		if dd < bd:
			bd = dd
			best = d
	return best


## Someone went in or came out at p (the city's crowd, at their own front doors): the door there opens and shuts
## behind them, if a pilgrim is near enough to see it.
func pass_near(p: Vector3) -> void:
	if w.player == null or (w.player.global_position as Vector3).distance_to(p) > NEAR:
		return
	_place_pending()
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for d in _cells.get(c + Vector2i(dx, dz), []):
				if Vector2((d.at as Vector3).x - p.x, (d.at as Vector3).z - p.z).length() < 1.6:
					_held(d, HOLD + 0.6)


# ------------------------------------------------------------------ the tick

func _process(delta: float) -> void:
	if w == null or not w.get("ready_world"):
		return
	_place_pending()
	for d in _moving.duplicate():
		_swing(d, delta)
	_t -= delta
	if _t > 0.0:
		return
	var step := 0.2 - _t
	_t = 0.2
	if w.player == null:
		return
	var pp: Vector3 = w.player.global_position
	var c := Vector2i(floori(pp.x / CELL), floori(pp.z / CELL))
	var reach := int(ceil(NEAR / CELL))
	for dx in range(-reach, reach + 1):
		for dz in range(-reach, reach + 1):
			for d in _cells.get(c + Vector2i(dx, dz), []):
				if not is_instance_valid(d.parent):
					continue
				var was_hold: bool = float(d.hold) > 0.0
				d.hold = maxf(0.0, float(d.hold) - step)
				# (a closed home's door opens only for its own household going in or out, WCityCrowd by pass_near:
				# a stall-keeper stands by the door all day and held it open, 0.53 playtest)
				if d.locked == "" and not d.knock and _folk_through(d):
					d.hold = HOLD
				var amb_was: bool = d.get("amb", false)
				d.amb = ambient(d)
				var now := Time.get_ticks_msec()
				if now - int(d.get("seen", 0)) > 1000:
					# (come into sight: as its household left it, not swung before the pilgrim's eyes)
					d.seen = now
					_snap(d)
					continue
				d.seen = now
				if was_hold != (float(d.hold) > 0.0) or amb_was != bool(d.amb):
					d.loud = FOLK_DB
					_aim(d)
	_night_tick(pp)


## Whether the household keeps its door standing open now, by the hour, the season, the weather and its own whim
## (the same on every machine: from the door's name, the day and the clock). Shut at night and from a little before
## dusk (the town closing up), shut in rain, storm, gale and frost; by day in fair weather some stand open for the
## air, more about the busy hours of morning and evening when the household goes in and out, more at midday in the
## warm seasons and fewer in Salt Frost, each changing its mind every hour or two. An inn's stands open all the fair
## day. Saint Hesk's closed homes and a locked door never stand open.
func ambient(d: Dictionary) -> bool:
	if d.knock or d.locked != "" or d.id == "":
		return false
	var wt = w.get("weather")
	if wt != null and str(wt.kind) != "clear" and float(wt.k) > 0.5:
		return false
	var h := float(w.clock)
	var dawn: float = wt.dawn() if wt != null else 6.0
	var dusk: float = wt.dusk() if wt != null else 19.0
	if bool(w.get("night")) or h < dawn + 0.75 or h >= dusk - 0.5:
		return false
	if d.day_open:
		return true
	var sn: String = str(wt.season().name) if wt != null else ""
	var p := 0.18
	if h < dawn + 3.0 or h > dusk - 3.0:
		p += 0.12   # the household about its comings and goings
	if h > 11.0 and h < 16.0:
		p += 0.1 if sn in ["High Ember", "The Thaw"] else 0.04
	if sn == "Salt Frost":
		p *= 0.35
	elif sn == "Ashfall":
		p *= 0.6
	var off := float(posmod(str(d.id).hash(), 100)) / 100.0 * SLOT_H
	var slot := floori((h + off) / SLOT_H)
	var r := float(posmod(("%s:%d:%d" % [d.id, int(w.get("day")), slot]).hash(), 1000)) / 1000.0
	return r < p


## Whether one of the townsfolk is going through the door now: near its doorway and the next point of their way
## on its other side, or standing in the doorway itself.
func _folk_through(d: Dictionary) -> bool:
	var at: Vector3 = d.at
	var out: Vector3 = d.out
	var c := Vector2i(floori(at.x / WTownsfolk.CELL), floori(at.z / WTownsfolk.CELL))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for f in WTownsfolk._cells.get(c + Vector2i(dx, dz), []):
				if not is_instance_valid(f) or f._hidden or not f.visible:
					continue
				var fp: Vector3 = f.global_position
				var off := Vector2(fp.x - at.x, fp.z - at.z)
				if off.length() > 2.4:
					continue
				var s1 := off.dot(Vector2(out.x, out.z))
				if absf(s1) < 0.45 and off.length() < 1.0:
					return true   # in the doorway
				var way: Array = f._way
				if way.is_empty():
					continue
				var t: Vector3 = way[0]
				var s2 := Vector2(t.x - at.x, t.z - at.z).dot(Vector2(out.x, out.z))
				if s1 * s2 < 0.0:
					return true
	return false


func _held(d: Dictionary, t: float) -> void:
	var was: bool = float(d.hold) > 0.0
	d.hold = maxf(float(d.hold), t)
	if not was:
		d.loud = FOLK_DB
		_aim(d)


## At dusk the town shuts its doors: the host closes what a pilgrim left open, unless a pilgrim is near it.
func _night_tick(pp: Vector3) -> void:
	var night := bool(w.get("night"))
	if night == _was_night:
		return
	_was_night = night
	if not night or not Net.authority():
		return
	for d in all:
		if d.open and d.id != "" and (d.at as Vector3).distance_to(pp) > 20.0 and not _pilgrim_near(d.at, 20.0):
			w.shared("_w_tdoor", [str(d.id), false])


func _pilgrim_near(p: Vector3, r: float) -> bool:
	for pl in get_tree().get_nodes_in_group("players"):
		if pl is Node3D and (pl as Node3D).global_position.distance_to(p) < r:
			return true
	return false


# ------------------------------------------------------------------ the swing

static func _a_want(d: Dictionary) -> bool:
	return bool(d.open) or float(d.hold) > 0.0 or bool(d.get("amb", false))


func _aim(d: Dictionary) -> void:
	if not _moving.has(d):
		_moving.append(d)
	if d.body and is_instance_valid(d.body):
		(d.body as Node).set_meta("prompt", _prompt(d) if d.knock or d.locked != "" else (("Close the " if _a_want(d) else "Open the ") + str(d.word)))


## Straight to where it should be, unheard.
func _snap(d: Dictionary) -> void:
	d.a = float(d.open_a) if _a_want(d) else 0.0
	for h in d.hinges:
		(h[0] as Node3D).rotation.y = float(d.a) * float(h[1])
	var body: StaticBody3D = d.body
	if is_instance_valid(body) and not d.knock and d.locked == "":
		body.collision_layer = 16 if float(d.a) > 0.25 else (1 | 16)
	_moving.erase(d)
	_aim(d)
	_moving.erase(d)


func _swing(d: Dictionary, delta: float) -> void:
	if not is_instance_valid(d.parent):
		_moving.erase(d)
		return
	var want := _a_want(d)
	var goal: float = float(d.open_a) if want else 0.0
	var a: float = d.a
	if want and a <= 0.001:
		_sound("door_iron_open" if d.kind == "iron" else "door_open", float(d.loud), d.at, ["carve"])
	# Shutting waits for a pilgrim standing in its sweep to step out of it
	if not want and a > 0.0 and _in_sweep(d):
		return
	var sp := SWING if want else SWING * 0.8
	a = move_toward(a, goal, sp * delta)
	d.a = a
	for h in d.hinges:
		(h[0] as Node3D).rotation.y = a * float(h[1])
	var body: StaticBody3D = d.body
	if is_instance_valid(body) and not d.knock and d.locked == "":
		body.collision_layer = 16 if a > 0.25 else (1 | 16)
	if a == goal:
		_moving.erase(d)
		if not want:
			_sound("door_iron_close" if d.kind == "iron" else "door_close", float(d.loud), d.at, ["carve"])
		d.loud = 0.0


## Whether a pilgrim stands where the leaf swings (within its width of the hinge, inside the doorway's line).
func _in_sweep(d: Dictionary) -> bool:
	if w.player == null:
		return false
	var pp: Vector3 = w.player.global_position
	var at: Vector3 = d.at
	return Vector2(pp.x - at.x, pp.z - at.z).length() < float(d.wd) * (1.2 if d.hinges.size() > 1 else 0.9) + 0.35


func _sound(name: String, db: float, pos: Vector3, fallback: Array) -> void:
	var n := name
	if Level.takes_of(n).is_empty():
		n = ""
		for f in fallback:
			if not Level.takes_of(f).is_empty():
				n = f
				break
		if n == "":
			return
		if n == "carve":
			db -= 10.0
	w.sfx(n, db, pos + Vector3(0, 1.0, 0), 0.7 if n == "carve" else 1.0)


# ------------------------------------------------------------------ placing

## The doors hung since the last look, placed in the world once their houses stand: their middle at the floor,
## their outer face, their name (the same on every machine: where they are), their cell.
static func _place_pending() -> void:
	if _pending.is_empty():
		return
	var still: Array = []
	for d in _pending:
		if not is_instance_valid(d.parent):
			continue
		var par: Node3D = d.parent
		if not par.is_inside_tree():
			still.append(d)
			continue
		var g: Transform3D = par.global_transform * (d.xf as Transform3D)
		var span: float = float(d.wd) * (1.0 if d.hinges.size() == 1 else 2.0) * float(d.hinges[0][1])
		d.at = g * Vector3(span * 0.5, 0, 0)
		var o := g.basis.z
		o.y = 0.0
		d.out = o.normalized()
		var id := "%d:%d:%d" % [roundi(d.at.x * 4.0), roundi(d.at.z * 4.0), roundi(d.at.y)]
		while _by_id.has(id):
			id += "'"
		d.id = id
		_by_id[id] = d
		var c := Vector2i(floori(d.at.x / CELL), floori(d.at.z / CELL))
		if not _cells.has(c):
			_cells[c] = []
		_cells[c].append(d)
	_pending = still
