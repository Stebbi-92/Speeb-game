class_name WVaults
extends RefCounted
## The deep vaults: under every sealed vault in the waste, a stair goes down to a few rooms the Order
## cut for its dead, and a keeper at the end. For a fellowship: each room wakes when the living walk in,
## its gate opens when it is quiet again, and the keeper's fall gives every pilgrim below their own share.
## A vault empties for three days, then fills again. When the keeper falls the vault goes quiet with those below
## still in it: its candles burn up white, the card says so, the shares are given there, and light comes down on
## the altar. Stand in it to climb out, or walk back to the stair; the rooms are let go once no one is below.

const DEPTH := WHall.DEPTH   ## as deep as the Tenth Hall: the dark, the quiet and the light are the same
const REFILL := 3            ## days before a cleared vault has something in it again
const KEEPERS := ["knight", "colossus", "warden"]

var w
var built := {}      ## ruin id -> {rooms, gates, stair, holder}
var state := {}      ## host: ruin id -> {room (next to wake), foes [], woke}
var _t := 1.0
var _let_t := 1.0
var _climbing := false


func _init(world) -> void:
	w = world


func _ruin(id: String) -> Dictionary:
	for r in w.ruins:
		if r.id == id:
			return r
	return {}


## Each sealed vault on the waste gets its stair (far enough from the Tenth Hall to have room below).
func place_stairs() -> void:
	var b8: Vector2 = WPlaces.bpos(8)
	for r in w.ruins:
		if r.kind != "vault" or r.has("isle"):
			continue
		if Vector2(r.pos.x, r.pos.z).distance_to(b8) < 200.0:
			continue
		var id: String = r.id
		var at: Vector3 = r.pos + Vector3(0, 1.4, 0)
		var a: Area3D = w.interact_area(at, 3.2, "Go down into the vault", func(): go_down(id), 0.0, false)
		a.set_meta("prompt", "Go down into the vault")


## The rooms of one vault, in a line from the stair: [middle z, half width, half length]. From its id.
func plan(id: String) -> Array:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(id) + 77
	var out: Array = []
	var z := 0.0
	var n := 3 + rr.randi() % 2
	for i in n + 1:
		var hw := 7.0 if i == 0 else (13.0 if i == n else rr.randf_range(8.0, 11.0))
		var hl := 6.0 if i == 0 else (13.0 if i == n else rr.randf_range(8.0, 11.0))
		if i > 0:
			z += hl + 6.0   # a corridor of six paces between
		out.append([z, hw, hl])
		z += hl
	return out


func origin(id: String) -> Vector3:
	var r := _ruin(id)
	return Vector3(r.pos.x, DEPTH, r.pos.z)


func at(id: String, x: float, y: float, z: float) -> Vector3:
	return origin(id) + Vector3(x, y, z)


## Everyone builds a vault's rooms the first time someone goes down into it.
func build(id: String) -> void:
	if built.has(id) or _ruin(id).is_empty():
		return
	var holder := Node3D.new()
	holder.position = origin(id)
	w.add_child(holder)
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.13, 0.12, 0.12)
	rock.roughness = 1.0
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.24, 0.22, 0.21)
	stone.roughness = 1.0
	var rooms := plan(id)
	var gates: Array = []
	var winches: Array = []
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(id) + 78
	var slab := func(c: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
		var mi: MeshInstance3D = w.box(holder.position + c, size, m, true)
		mi.reparent(holder)
		return mi
	for i in rooms.size():
		var rm: Array = rooms[i]
		var z: float = rm[0]
		var hw: float = rm[1]
		var hl: float = rm[2]
		slab.call(Vector3(0, -0.5, z), Vector3(hw * 2.0, 1, hl * 2.0), rock)
		slab.call(Vector3(0, 7.5, z), Vector3(hw * 2.0 + 2.0, 1, hl * 2.0 + 2.0), rock)
		for sx in [-1.0, 1.0]:
			slab.call(Vector3(sx * (hw + 0.5), 3.5, z), Vector3(1, 8, hl * 2.0 + 2.0), rock)
		# End walls, with a doorway of four paces where a corridor goes on
		for sz in [-1.0, 1.0]:
			var open: bool = (sz < 0 and i > 0) or (sz > 0 and i < rooms.size() - 1)
			var ez: float = z + sz * (hl + 0.5)
			if open:
				for sx in [-1.0, 1.0]:
					var wdt: float = hw - 2.0
					slab.call(Vector3(sx * (2.0 + wdt * 0.5), 3.5, ez), Vector3(wdt + 1.0, 8, 1), rock)
				slab.call(Vector3(0, 5.5, ez), Vector3(4, 4, 1), rock)
			else:
				slab.call(Vector3(0, 3.5, ez), Vector3(hw * 2.0 + 2.0, 8, 1), rock)
		# The corridor on to the next room, and its gate (shut until this room is quiet). The stair's
		# room has no gate: the way into the first room is open.
		if i < rooms.size() - 1:
			var cz: float = z + hl + 3.0
			slab.call(Vector3(0, -0.5, cz), Vector3(4, 1, 6), rock)
			slab.call(Vector3(0, 4.0, cz), Vector3(6, 1, 6), rock)
			for sx in [-1.0, 1.0]:
				slab.call(Vector3(sx * 2.5, 1.75, cz), Vector3(1, 4.5, 6), rock)
			if i == 0:
				gates.append(null)
			else:
				var gate: MeshInstance3D = slab.call(Vector3(0, 1.75, z + hl + 1.0), Vector3(4, 3.5, 0.3), stone)
				gate.material_override = _iron()
				gates.append(gate)
		# The keeper's gate is too heavy to rise alone: two winches, one each side, wind it up
		if i == rooms.size() - 2:
			for sx in [-1.0, 1.0]:
				winches.append(_winch(holder, Vector3(sx * (hw - 1.6), 0, z + hl - 1.6)))
		# What the Order left: pillars, coffins, urns, candles
		for k in 4:
			var px := (hw - 2.0) * (1.0 if k % 2 == 0 else -1.0)
			var pz: float = z + (hl - 2.5) * (1.0 if k < 2 else -1.0)
			WIsleLife.put(holder, "grave", "pillar-large", Vector3(px, 0, pz), 0.0, 2.6, true, Vector3.ZERO, stone, 80.0)
		for k in 2 + rr.randi() % 3:
			var kind: String = ["coffin-old", "coffin", "urn-round", "gravestone-broken", "debris"][rr.randi() % 5]
			WDress.kp(holder, "grave", kind, Vector3(rr.randf_range(-hw + 2.5, hw - 2.5), 0, z + rr.randf_range(-hl + 2.5, hl - 2.5)), rr.randf() * TAU, 2.2)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.5)
		l.light_energy = 1.3
		l.omni_range = maxf(hw, hl) * 1.6
		l.position = Vector3(0, 5.0, z)
		holder.add_child(l)
		WDress.kp(holder, "grave", "candle-multiple", Vector3(hw - 1.5, 0, z), 0.0, 2.0)
		WDress.kp(holder, "grave", "candle-multiple", Vector3(-hw + 1.5, 0, z), 0.0, 2.0)
	# The stair up, at the back of the first room; the keeper's altar at the far end
	var first: Array = rooms[0]
	for k in 3:
		WIsleLife.put(holder, "castle", "stairs-stone", Vector3(0, k * 1.5 - 1.0, first[0] - first[2] + 1.2), PI, 2.2, false, Vector3.ZERO, stone, 80.0)
	var up: Area3D = w.interact_area(holder.position + Vector3(0, 1.4, first[0] - first[2] + 2.0), 2.4, "Climb out of the vault", func(): go_up(id), 0.0, false)
	up.set_meta("prompt", "Climb out of the vault")
	holder.tree_exiting.connect(func():
		if is_instance_valid(up):
			up.queue_free())
	var last: Array = rooms[rooms.size() - 1]
	WDress.kp(holder, "grave", "altar-stone", Vector3(0, 0, last[0] + last[2] - 3.0), PI, 2.8, true)
	built[id] = {"rooms": rooms, "gates": gates, "holder": holder, "winches": winches}
	# Gates already opened stay open for one coming down late (gate g follows room g)
	var opened := int(w.flags.get("vault_open_" + id, 0))
	for g in range(1, mini(opened + 1, gates.size())):
		if gates[g] != null:
			(gates[g] as Node3D).queue_free()
			gates[g] = null


## A winch: an iron drum on two posts, and a crank. Where it stands, in the vault's own space.
func _winch(holder: Node3D, p: Vector3) -> Vector3:
	var iron := _iron()
	for sz in [-0.5, 0.5]:
		var post: MeshInstance3D = w.box(holder.position + p + Vector3(0, 0.6, sz), Vector3(0.2, 1.2, 0.2), iron, true)
		post.reparent(holder)
	var drum := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.32
	cm.bottom_radius = 0.32
	cm.height = 0.9
	drum.mesh = cm
	drum.material_override = iron
	drum.position = p + Vector3(0, 1.0, 0)
	drum.rotation.x = PI / 2
	drum.name = "WinchDrum"
	holder.add_child(drum)
	var crank: MeshInstance3D = w.box(Vector3.ZERO, Vector3(0.08, 0.6, 0.08), iron, false)
	crank.reparent(drum)
	crank.position = Vector3(0, 0.55, 0.25)
	return p


func _iron() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.2, 0.22)
	m.metallic = 0.8
	m.roughness = 0.5
	return m


func inside(id: String, p: Vector3) -> bool:
	if not built.has(id) or p.y > DEPTH + 60.0:
		return false
	var o := origin(id)
	var rooms: Array = built[id].rooms
	var last: Array = rooms[rooms.size() - 1]
	return absf(p.x - o.x) < 16.0 and p.z > o.z + rooms[0][0] - rooms[0][2] - 2.0 and p.z < o.z + last[0] + last[2] + 2.0


## Which room of the vault this spot is in, or -1.
func room_at(id: String, p: Vector3) -> int:
	if not inside(id, p):
		return -1
	var o := origin(id)
	var rooms: Array = built[id].rooms
	for i in rooms.size():
		var rm: Array = rooms[i]
		if absf(p.z - (o.z + rm[0])) < rm[2] and absf(p.x - o.x) < rm[1]:
			return i
	return -1


# ------------------------------------------------------------------ going down and up

func go_down(id: String) -> void:
	var d := int(w.flags.get("vault_done_" + id, -99))
	if w.day - d < REFILL:
		w.hud.say("The vault is quiet now. Come back in a few days; the dark fills it again.", 4.0)
		return
	w.shared("_w_vault_build", [id])
	var first: Array = plan(id)[0]
	w.player.place(at(id, 0, 0.8, first[0] - first[2] + 4.0), PI)
	w.sfx("whoosh", -10)
	w.hud.say("Stone steps, worn hollow. Below, the Order kept its dead, and something keeps them still.", 4.5)


func go_up(id: String) -> void:
	var r := _ruin(id)
	if r.is_empty() or _climbing:
		return
	_climbing = true
	var dark: bool = w.hud != null and not Net.dedicated
	if dark:
		await w.hud.fade_to(1.0, 0.5)
	if is_instance_valid(w.player):
		w.player.place(r.pos + Vector3(4.0, 1.0, 4.0), 0.0)
	w.sfx("whoosh", -10)
	_climbing = false
	if dark and is_instance_valid(w.hud):
		w.hud.fade_to(0.0, 0.9)


# ------------------------------------------------------------------ the host keeps each vault

func host_tick(delta: float) -> void:
	if Net.dedicated:
		local_tick(delta)   # no one plays on a dedicated host: quiet vaults are let go from here
	if not Net.authority():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	for id in built:
		if built[id].get("quiet", false):
			continue   # its keeper is down: nothing wakes in it again until it is let go and fills
		var down: Array = []
		for t in w.targets():
			if inside(id, t.global_position):
				down.append(t)
		if down.is_empty():
			continue
		if not state.has(id):
			state[id] = {"room": 1 if int(w.flags.get("vault_open_" + id, 0)) == 0 else int(w.flags.get("vault_open_" + id, 0)) + 1, "foes": [], "woke": false}
		var st: Dictionary = state[id]
		var rooms: Array = built[id].rooms
		if int(st.room) >= rooms.size():
			continue
		if not st.woke:
			for t in down:
				if room_at(id, t.global_position) == int(st.room):
					_wake(id, st, int(st.room) == rooms.size() - 1)
					break
			continue
		var left := 0
		for e in st.foes:
			if is_instance_valid(e) and e.is_alive():
				left += 1
		if left > 0:
			continue
		if st.has("wind"):
			_wind_tick(id, st, down)
			continue
		# The room is quiet
		st.woke = false
		st.foes = []
		if int(st.room) == rooms.size() - 1:
			st.room = rooms.size()
			var shares: Array = []
			for t in down:
				for pid in w.avatars:
					if w.avatars[pid] == t:
						shares.append(int(pid))
				if t == w.player:
					shares.append(Net.me())
			w.shared("_w_vault_done", [id, w.day, shares])
		elif int(st.room) == rooms.size() - 2 and not built[id].winches.is_empty():
			# The keeper's gate: it waits for the winches
			st.woke = true
			st.wind = 0.0
			w.shared("_w_note", ["The last gate is too heavy to lift. Wind it up at the winches: two together, it goes quickly."])
		else:
			w.shared("_w_vault_gate", [id, int(st.room)])
			st.room = int(st.room) + 1


const WIND_ONE := 0.05    ## of the gate a second, with one pilgrim winding (twenty seconds)
const WIND_TWO := 0.25    ## with both winches manned (four seconds)

## How many of the winches have a pilgrim at them, and the gate rises by that.
func _wind_tick(id: String, st: Dictionary, down: Array) -> void:
	var manned := 0
	for p in built[id].winches:
		var wp := origin(id) + (p as Vector3)
		for t in down:
			if Vector2(t.global_position.x - wp.x, t.global_position.z - wp.z).length() < 1.8:
				manned += 1
				break
	if manned == 0:
		return
	st.wind = minf(1.0, float(st.wind) + (WIND_TWO if manned >= 2 else WIND_ONE))
	if float(st.wind) >= 1.0:
		st.erase("wind")
		st.woke = false
		w.shared("_w_vault_gate", [id, int(st.room)])
		st.room = int(st.room) + 1
	else:
		w.shared("_w_vault_wind", [id, float(st.wind), manned])


## The keeper's gate rising as it is wound, and the drums turning.
func wind_shown(id: String, frac: float, manned: int) -> void:
	if not built.has(id):
		return
	var gates: Array = built[id].gates
	var g = gates[gates.size() - 1]
	if g != null and is_instance_valid(g):
		(g as Node3D).position.y = 1.75 + frac * 3.2
	for d in (built[id].holder as Node3D).find_children("WinchDrum", "MeshInstance3D", false, false):
		(d as Node3D).rotate_object_local(Vector3.UP, 0.9)
	if w.player and inside(id, w.player.global_position):
		w.sfx("step", -10, w.player.global_position, 0.6)
		if manned < 2 and int(frac * 20.0) % 5 == 0:
			w.hud.notify("The gate rises slowly. A second pair of hands at the other winch would speed it.")


func _wake(id: String, st: Dictionary, last: bool) -> void:
	st.woke = true
	var rm: Array = built[id].rooms[int(st.room)]
	var roster: Array = w.forms_at(_ruin(id).pos)
	var n: int = WCrowd.scale_near(w, _ruin(id).pos, 3 + int(st.room), 120.0)
	var foes: Array = []
	for k in (2 if last else n):
		var p := _clear_spot(id, rm)
		var e = w.spawn_at(roster[randi() % roster.size()], p)
		if e:
			foes.append(e)
	if last:
		var kind: String = KEEPERS[hash(id) % KEEPERS.size()]
		var kp := at(id, 0, 1.6, rm[0] + rm[2] - 5.0)
		var e = w.spawn_at(kind, kp if clear_at(w, kp, 1.0) else _clear_spot(id, rm, 1.6))
		if e:
			e.hp *= 6.0
			e.max_hp *= 6.0
			w.crowd_great(e)
			foes.append(e)
		w.shared("_w_note", ["The vault's keeper stands up from the altar."])
	st.foes = foes


## A spot in a room's far half with nothing in it to stand inside. A form that took shape in a pillar or a
## coffin was thrown out of it, and could be thrown out through the wall behind: outside the room, it climbed
## the vault's outer wall and stood on its roof. Anywhere free will do; failing that, the room's middle line.
func _clear_spot(id: String, rm: Array, y := 1.4) -> Vector3:
	var p := Vector3.ZERO
	for attempt in 16:
		p = at(id, randf_range(-rm[1] + 2.0, rm[1] - 2.0), y, rm[0] + randf_range(0.0, rm[2] - 2.0))
		if clear_at(w, p, 1.0):
			return p
	return at(id, randf_range(-1.5, 1.5), y, rm[0] + randf_range(0.0, rm[2] - 2.0))


## Nothing solid within r of this point (the world's ground and what is built on it, not those who walk).
static func clear_at(world, p: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform = Transform3D(Basis(), p)
	q.collision_mask = 1
	q.collide_with_bodies = true
	for hit in world.get_world_3d().direct_space_state.intersect_shape(q, 4):
		if not hit.collider is CharacterBody3D:
			return false
	return true


# ------------------------------------------------------------------ everyone

func open_gate(id: String, room: int) -> void:
	w.flags["vault_open_" + id] = maxi(int(w.flags.get("vault_open_" + id, 0)), room)
	if built.has(id):
		var gates: Array = built[id].gates
		if room < gates.size() and gates[room] != null and is_instance_valid(gates[room]):
			(gates[room] as Node3D).queue_free()
			gates[room] = null
	if w.player and inside(id, w.player.global_position):
		w.sfx("crumble", -6, w.player.global_position)
		w.hud.notify("The room is quiet. A gate grinds open.")


## The keeper is down: every pilgrim below takes their own share, and the vault goes quiet around them. No one
## is lifted out: those below see it end where they fought, and climb out by the altar's light or the stair.
func done(id: String, d: int, shares: Array) -> void:
	w.flags["vault_done_" + id] = d
	w.flags.erase("vault_open_" + id)
	state.erase(id)
	# One lying fallen below is still below: they take their share with the rest
	var below: bool = w.player != null and built.has(id) and inside(id, w.player.global_position)
	if built.has(id):
		_hush(id)
	if Net.me() in shares or below:
		var rr := RandomNumberGenerator.new()
		rr.randomize()
		var items: Array = Items.roll("vault", 3, rr)
		items.append(["coin", rr.randi_range(3, 7)])
		if rr.randf() < 0.5:
			items.append(["fittings_rare", 1])
		w.give(items)
		var nm := str(_ruin(id).get("name", ""))
		w.hud.title_card("The vault is quiet", ("%s: its dead are still again" % nm) if nm != "" else "Its dead are still again")
		w.award("ruin", 6.0)
		w.sfx("choir", -8)
		w.sfx("bell", -12)
		w.hud.feed("The vault of %s is quiet. It fills again in %d days." % [nm if nm != "" else "the Order", REFILL])
		w.hud.say("The candles burn up white. Light comes down on the altar from far above: stand in it to climb out, or walk back to the stair.", 7.0)


## The keeper's fall, seen below: every room's candles burn up white, the iron gates still shut are gone, and a
## shaft of pale light falls on the altar with the way out in it.
func _hush(id: String) -> void:
	var b: Dictionary = built[id]
	if b.get("quiet", false):
		return
	b["quiet"] = true
	var holder: Node3D = b.holder
	for l in holder.find_children("*", "OmniLight3D", false, false):
		var tw := holder.create_tween()
		tw.tween_property(l, "light_color", Color(1.0, 0.95, 0.84), 2.5)
		tw.parallel().tween_property(l, "light_energy", 2.2, 2.5)
	var gates: Array = b.gates
	for g in gates.size():
		if gates[g] != null and is_instance_valid(gates[g]):
			(gates[g] as Node3D).queue_free()
			gates[g] = null
	var rooms: Array = b.rooms
	var last: Array = rooms[rooms.size() - 1]
	var spot := Vector3(0, 0, last[0] + last[2] - 6.5)   # before the altar, in the keeper's own room
	var beam := MeshInstance3D.new()
	beam.name = "QuietLight"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.3
	cyl.bottom_radius = 1.7
	cyl.height = 8.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	beam.mesh = cyl
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.96, 0.85, 0.0)
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = spot + Vector3(0, 4.0, 0)
	holder.add_child(beam)
	holder.create_tween().tween_property(m, "albedo_color:a", 0.16, 3.0)
	var sun := OmniLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.86)
	sun.light_energy = 0.0
	sun.omni_range = 9.0
	sun.position = spot + Vector3(0, 3.0, 0)
	holder.add_child(sun)
	holder.create_tween().tween_property(sun, "light_energy", 2.5, 3.0)
	var way: Area3D = w.interact_area(holder.position + spot + Vector3(0, 1.4, 0), 2.2, "Climb out into the light", func(): go_up(id), 0.0, false)
	way.set_meta("prompt", "Climb out into the light")
	holder.tree_exiting.connect(func():
		if is_instance_valid(way):
			way.queue_free())


## Every machine, about once a second: a quiet vault with no one left below is let go (its rooms freed).
func local_tick(delta: float) -> void:
	_let_t -= delta
	if _let_t > 0.0:
		return
	_let_t = 1.0
	for id in built.keys():
		if not built[id].get("quiet", false):
			continue
		var anyone := false
		for t in w.targets():
			if inside(id, t.global_position):
				anyone = true
				break
		if not anyone and w.player != null and inside(id, w.player.global_position):
			anyone = true   # fallen below: still below
		if anyone or _climbing:
			continue
		var holder: Node3D = built[id].holder
		built.erase(id)
		if is_instance_valid(holder):
			holder.queue_free()
