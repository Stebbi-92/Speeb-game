class_name Companion
extends Node3D
## Another pilgrim of the fellowship, as seen from here: a figure dressed as they chose, lit faintly in their colour,
## their name carried above them. When fallen they lie still, and may be raised by holding [E] over them.

var peer_id := 0
var downed := false
var hurts: Array = []     ## their open wounds, worst first, as their own pose says (WWounds.codes)
var hp := 1.0
var _to := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _has_pose := false
var _body: Node3D
var _cig: WSmoke   ## their cigarette, when they light one
var _gun: Node3D
var _gun_model: Node3D
var _gun_key := ""
var _gun_id := ""
var _cat: WCat = null       ## the cat a friend rides, under them
var _kit: WCat = null       ## their second cat: a kit at their heel, or the one left waiting
var _kit_key := ""
var _stray: WCat = null     ## a stray cat about them, not yet won over
var _stray_key := ""
var _ride_key := ""
var _tip := Vector3(0, -0.2, 1.2)
var _label: Label3D
var _lamp: OmniLight3D
var _flash: OmniLight3D
var _area: Area3D
var _fig: Figure
var _look := {}
var _walk := 0.0
var _last := Vector3.ZERO
var crouched := false     ## crouching, as their own pose says (foes see them from less far)
var crouch_drop := 0.0    ## how much lower their eye is just now (foes look and aim that much lower)
var _crouch := 0.0
var sitting := false      ## sat down for a smoke, as their own pose says
var _sit := 0.0
var _tend_t := 0.0
var tending := ""         ## the wound they are treating: a place of their own, "other", or ""


## Whether a pose has ever come from them here, so the spot they stand on means something. A friend who has
## gone quiet is hidden in the world, but the map and compass keep them at this last known spot until they leave.
func placed() -> bool:
	return _has_pose


func setup(id: int) -> Companion:
	peer_id = id
	return self


func _ready() -> void:
	var col: Color = Net.color_of(peer_id)
	_body = Node3D.new()
	add_child(_body)
	# Dressed as they chose to be
	_fig = Figure.new().setup(Net.look_of(peer_id))
	_fig.bends = true   # they crouch
	_look = _fig.look.duplicate()
	_body.add_child(_fig)
	Net.roster_changed.connect(_relook)
	# What they carry, held in both hands and raised with their eye
	_gun = Node3D.new()
	_gun.position = Vector3(0, Figure.SHOULDER_Y, 0)
	_body.add_child(_gun)
	_fig.hold = true
	_fig.ground = self
	_show_gun("shotgun")
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.75, 0.4)
	_flash.light_energy = 0.0
	_flash.omni_range = 6.0
	_gun.add_child(_flash)
	_place_flash()
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.78, 0.5)
	_lamp.light_energy = 0.0
	_lamp.omni_range = 12.0
	_lamp.position = Vector3(-0.35, 1.0, 0.2)
	_body.add_child(_lamp)
	# A faint light of their own colour, so a companion is never lost in the dark
	var glow := OmniLight3D.new()
	glow.light_color = col
	glow.light_energy = 0.35
	glow.omni_range = 2.5
	glow.position = Vector3(0, 1.9, 0.6)
	_body.add_child(glow)
	for c in find_children("*", "MeshInstance3D", true, false):
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_label = Label3D.new()
	_label.text = Net.name_of(peer_id)
	_label.font = load("res://assets/fonts/Marcellus-Regular.ttf")
	_label.font_size = 48
	_label.pixel_size = 0.005
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.fixed_size = false
	_label.modulate = col.lightened(0.3)
	_label.outline_size = 8
	_label.outline_modulate = Color(0, 0, 0, 0.8)
	_label.position.y = 2.25
	add_child(_label)
	# Where a companion may be raised when fallen
	_area = Area3D.new()
	_area.collision_layer = 16
	_area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.6
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.6
	_area.add_child(cs)
	add_child(_area)
	_area.set_meta("prompt", "")
	_area.set_meta("hold", 2.0)
	_area.set_meta("on_interact", func():
		if downed:
			# A land may ask something of the one who raises (smelling salts in the waste)
			var lvl = Game.main.level
			var strength := 0.5
			if lvl and lvl.has_method("raise_strength"):
				strength = lvl.raise_strength(true)
			Net.revive(peer_id, strength)
			Game.main.hud.notify("You raise %s." % Net.name_of(peer_id)))
	visible = false


## data: [position, yaw, pitch, downed, health, relic in hand, armed, lantern lit, gun, its fittings,
## their cat, smoking, crouched, their kit, what is left of their smoke, sat for a smoke break, their wounds]
func pose(data: Array) -> void:
	# (Sent by another machine: words of the wrong kind, or not finite, are not taken)
	if data.size() < 8 or not (data[0] is Vector3 and (data[0] as Vector3).is_finite()) or not _num(data[1]) or not _num(data[2]) \
			or not data[3] is bool or not _num(data[4]) or not (data[5] is String or data[5] is StringName) or not data[6] is bool:
		return
	_to = data[0]
	_yaw = float(data[1])
	_pitch = float(data[2])
	downed = data[3]
	hp = float(data[4])
	crouched = data.size() > 12 and bool(data[12]) and not downed
	sitting = data.size() > 15 and bool(data[15]) and not downed
	hurts = data[16].slice(0, 8) if data.size() > 16 and data[16] is Array else []
	tending = str(data[17]).left(8) if data.size() > 17 and data[17] is String and not downed else ""
	# (treating a wound takes both hands: the gun is put by till it is done)
	var armed: bool = data[6] and data[5] == "shotgun" and tending == ""
	_gun.visible = armed
	_fig.hold = armed
	_fig.arms_forward = (armed or data[5] != "") and tending == ""
	if data.size() > 8:
		# What they have fitted shows too: the same gun with the same sights, grips and magazine
		var mn: Array = (data[9] as Array).slice(0, 8) if data.size() > 9 and data[9] is Array else []
		var key := str(data[8]) + "|" + ",".join(mn)
		if key != _gun_key:
			_gun_key = key
			_show_gun(str(data[8]), mn)
	# Riding: their cat under them, with its face and barding
	# Not riding, their cat waits where they left it, and friends see it there too
	var ride := str(data[10]) if data.size() > 10 else ""
	var bits := ride.split("|")
	var parked := bits.size() >= 7 and bits[2] == "@"
	var key := "|".join(bits.slice(0, 3))
	if key != _ride_key:
		_ride_key = key
		if _cat:
			_cat.queue_free()
			_cat = null
		if ride != "" and bits[0] in WCat.FACES and WCat.BARDING.has(bits[1] if bits.size() > 1 else ""):
			_cat = WCat.new().setup(null, bits[0], false)
			_cat.barding = bits[1] if bits.size() > 1 else ""
			_cat.ridden = not parked
			_cat.puppet = true
			_cat.cat_name = _name_of(data, 0)
			if parked:
				get_parent().add_child(_cat)
			else:
				add_child(_cat)
	if _cat and parked:
		var at := Vector3(float(bits[3]), float(bits[4]), float(bits[5]))
		_cat.global_position = _cat.global_position.lerp(at, 0.5) if _cat.global_position.distance_to(at) < 6.0 else at
		_cat.rotation.y = float(bits[6])
		_in_wheel(_cat, bits, 7)
	if _cat and not parked:
		_body.position.y = 0.38
	elif _body.position.y != 0.0 and not sitting and _sit <= 0.0:
		_body.position.y = 0.0   # (sat down, their body is lowered each frame: see _process)
	_fig.seated = _cat != null and not parked
	_lamp.light_energy = 2.0 if data[7] else 0.0
	# Their kit, small at their heel (or their other cat, waiting while they ride the grown kit)
	var kb := (str(data[13]) if data.size() > 13 else "").split("|")
	var kkey := ("|".join(kb.slice(0, 2)) + ("|small" if float(kb[2]) < 0.99 else "")) if kb.size() >= 7 else ""
	if kkey != _kit_key:
		_kit_key = kkey
		if _kit and is_instance_valid(_kit):
			_kit.queue_free()
		_kit = null
		if kkey != "" and kb[0] in WCat.FACES and WCat.BARDING.has(kb[1]):
			_kit = WCat.new().setup(null, kb[0], false)
			_kit.barding = kb[1]
			_kit.puppet = true
			_kit.bare = float(kb[2]) < 0.99
			_kit.cat_name = _name_of(data, 1)
			get_parent().add_child(_kit)
	if _kit and is_instance_valid(_kit):
		var kat := Vector3(float(kb[3]), float(kb[4]), float(kb[5]))
		_kit.scale = Vector3.ONE * clampf(float(kb[2]), 0.2, 1.0)
		_kit.global_position = _kit.global_position.lerp(kat, 0.5) if _kit.global_position.distance_to(kat) < 6.0 else kat
		_kit.rotation.y = float(kb[6])
		_in_wheel(_kit, kb, 7)
	_strays(str(data[18]) if data.size() > 18 and data[18] is String else "")
	# A cigarette at their mouth, smoke and all, while they have one lit
	var smoking := data.size() > 11 and bool(data[11])
	if _cig != null and not is_instance_valid(_cig):
		_cig = null   # their figure was made anew (a change of look)
	if smoking and _cig == null:
		var eye := Node3D.new()
		eye.position = Vector3(0, 1.742, 0.05)   # as their own eye sees it: just behind the mouth, a little above
		eye.rotation.y = PI                      # facing where they face
		_fig.add_child(eye)
		_cig = WSmoke.new()
		eye.add_child(_cig)
	if _cig:
		if smoking and not _cig.lit:
			_cig.light(null)
		elif not smoking and _cig.lit:
			_cig.put_out()
		if smoking and data.size() > 14:
			_cig.set_left_k(float(data[14]))   # theirs burns down as it does in their own hand
	if not _has_pose or global_position.distance_to(_to) > 6.0:
		global_position = _to
		_last = _to
	_has_pose = true
	visible = true
	if downed:
		var lvl = Game.main.level
		if lvl and lvl.has_method("raise_hold"):
			_area.set_meta("hold", lvl.raise_hold())
	# Checked every pose, not only on a change: word of the fall may come before the pose that shows it
	var want := "Raise %s" % Net.name_of(peer_id) if downed else ""
	if str(_area.get_meta("prompt", "")) != want:
		_area.set_meta("prompt", want)
	var word := "\nfallen" if downed else ("\nbleeding badly" if hurts.any(func(c): return str(c).contains("heavy")) else ("\nwounded" if not hurts.is_empty() else ""))
	if _label.text != Net.name_of(peer_id) + word:
		_label.text = Net.name_of(peer_id) + word


## A name for one of their cats from their pose (0: their cat, 1: their kit), or "" (an older game sends none).
static func _name_of(data: Array, i: int) -> String:
	if data.size() > 19 and data[19] is Array and (data[19] as Array).size() > i:
		return str(data[19][i]).left(20)
	return ""


## The stray about them, as their pose says ("face|fed|x|y|z|yaw", or ""): it wanders here as it does there.
func _strays(st: String) -> void:
	var sb := st.split("|")
	var skey := (sb[0] + "|" + sb[1]) if sb.size() >= 6 and sb[0] in WCat.FACES else ""
	if skey != _stray_key:
		_stray_key = skey
		if _stray and is_instance_valid(_stray):
			_stray.queue_free()
		_stray = null
		if skey != "":
			_stray = WCat.new().setup(null, sb[0], true)
			_stray.puppet = true
			_stray.fed = clampi(int(sb[1]), 0, 3)
			get_parent().add_child(_stray)
	if _stray and is_instance_valid(_stray):
		var at := Vector3(float(sb[2]), float(sb[3]), float(sb[4]))
		if not at.is_finite():
			return
		_stray.global_position = _stray.global_position.lerp(at, 0.5) if _stray.global_position.distance_to(at) < 6.0 else at
		_stray.rotation.y = float(sb[5])


## Their cat in a Cat Wheel, as their pose says (its pace at bits[at]): it runs, and the drum it stands in turns.
func _in_wheel(c: WCat, bits: PackedStringArray, at: int) -> void:
	if bits.size() <= at or bits[at] == "":
		c.puppet_wheel = -1.0
		c.puppet_drum = null
		return
	c.puppet_wheel = clampf(float(bits[at]), 0.0, 30.0)
	if is_instance_valid(c.puppet_drum):
		return
	var lvl = Game.main.level if Game.main else null
	if lvl == null or not "pieces" in lvl:
		return
	for id in lvl.pieces:
		var q: Dictionary = lvl.pieces[id]
		if q.kind == "cat_wheel" and is_instance_valid(q.get("node")) and q.node.has_meta("wheel") \
				and Vector2(q.pos.x - c.global_position.x, q.pos.z - c.global_position.z).length() < WBuilder.WHEEL_NEAR:
			c.puppet_drum = q.node.get_meta("wheel")
			return


## Builds the gun they hold, the same shape the holder sees, turned to face the way they face.
func _show_gun(g: String, mn: Array = []) -> void:
	if not ArmsDB.GUNS.has(g):
		return
	_gun_id = g
	if _gun_model:
		_gun_model.queue_free()
	var maker := Arms.new()
	_gun_model = maker._build(g, mn.duplicate())
	maker.free()
	_gun_model.rotation.y = PI
	# Held as the holder holds it: the right hand on its own grip, the left on its fore-end (a side arm's
	# both on the grip), a long gun's butt in the shoulder and a side arm out at arm's length
	var lg := ArmsDB.look(g)
	var gd: Dictionary = Arms.GRIP.get(lg, Arms.GRIP[""])
	var r: Vector3 = gd.get("R", Arms.GRIP[""].R)
	var side_arm: bool = ArmsDB.GUNS[g].slot == "secondary"
	var l: Vector3 = r + Vector3(-0.034, 0.008, -0.012) if side_arm and not gd.has("L") else gd.get("L", (_gun_model.get_meta("fore", Vector3(0, -0.04, -0.3)) as Vector3) + Vector3(0, 0.004, 0.0))
	var grip_body := Figure.GRIP
	if not side_arm:
		var bb := AABB()
		var first := true
		for mi in _gun_model.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = WTrees._chain(mi, _gun_model) * (mi as MeshInstance3D).get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		# Its back end just before the right shoulder, the gun at the cheek
		var origin := Vector3(0.1, Figure.SHOULDER_Y - 0.03, 0.04 + bb.end.z)
		if lg == "minigun":
			origin = Vector3(0.18, 1.05, 0.12 + bb.end.z)   # at the hip, on its handles
		grip_body = origin + _flip(r)
	_gun_model.position = grip_body - _flip(r) - Vector3(0, Figure.SHOULDER_Y, 0)
	_fig.grip_at = grip_body
	_fig.fore_at = grip_body + _flip(l - r)
	_gun.add_child(_gun_model)
	_tip = _gun_model.position + (_gun_model.get_meta("tip") as Vector3) * Vector3(-1, 1, -1)
	for c in _gun_model.find_children("*", "MeshInstance3D", true, false):
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_place_flash()


## A point of the gun's own (muzzle to -Z) as the held gun has it, turned to face the way they face.
static func _flip(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, -v.z)


func _place_flash() -> void:
	if _flash:
		_flash.position = _tip


func muzzle() -> void:
	_flash.light_energy = 4.0
	var tw := create_tween()
	tw.tween_property(_flash, "light_energy", 0.0, 0.12)


func muzzle_point() -> Vector3:
	return _flash.global_position


func _process(delta: float) -> void:
	if not _has_pose:
		return
	global_position = global_position.lerp(_to, minf(1.0, delta * 14.0))
	rotation.y = lerp_angle(rotation.y, _yaw + PI, minf(1.0, delta * 14.0))
	_gun.rotation.x = lerpf(_gun.rotation.x, -_pitch, minf(1.0, delta * 10.0))
	var moved := global_position - _last
	var speed := moved.length() / maxf(delta, 0.001)
	_last = global_position
	_walk += delta * minf(speed, 6.0) * 2.2
	# Crouched: the body comes down and leans over the hips, the gun with it; the legs bend under it
	var riding := _cat != null and _cat.ridden
	_crouch = move_toward(_crouch, 1.0 if (crouched or tending in ["leg", "other"]) and not downed and not riding else 0.0, delta / Player.CROUCH_TIME)
	var ck := smoothstep(0.0, 1.0, _crouch)
	crouch_drop = Player.CROUCH_DROP * ck if crouched or tending == "" else 0.0   # (kneeling to a wound is only how it is drawn)
	var lean := Figure.CROUCH_LEAN * ck
	if ck > 0.0 or _fig.crouch > 0.0:
		var hips := Vector3(0, Figure.HIP_Y, 0)
		var lb := Basis(Vector3.RIGHT, lean)
		_fig.transform = Transform3D(lb, hips - lb * hips)
		_gun.position = _fig.transform * Vector3(0, Figure.SHOULDER_Y, 0)
		_label.position.y = 2.25 - 0.5 * ck
	_fig.crouch = ck
	_tend_t = _tend_t + delta if tending != "" else 0.0
	_fig.hands_at = Figure.hands_for(tending, ck > 0.5 or _sit > 0.5, 0.01 + _tend_t * 5.2) if tending != "" else []
	# Sat for a smoke: they get down onto the ground over most of a second, and up again quicker
	_sit = move_toward(_sit, 1.0 if sitting and not riding else 0.0, delta * (1.4 if sitting else 2.5))
	_fig.sit = _sit
	_fig.aim = _gun.rotation.x - lean
	if speed > 0.2:
		var lv := basis.inverse() * moved
		if Vector2(lv.x, lv.z).length() > 0.0001:
			_fig.going = Vector2(lv.x, lv.z).normalized()
	_fig.trod += minf(speed, 6.0) * delta
	var lie := 1.0 if downed else 0.0
	_body.rotation.x = lerpf(_body.rotation.x, -PI / 2 * lie, minf(1.0, delta * 5.0))
	_body.position.y = lerpf(_body.position.y, 0.25 * lie, minf(1.0, delta * 5.0))
	if not downed:
		# Riding, they sit up in the saddle, not down inside the cat
		var lift := 0.75 if _cat and _cat.ridden else 0.0
		_body.position.y = lift + absf(sin(_walk)) * 0.04 * clampf(speed / 3.0, 0.0, 1.0) * (0.0 if lift > 0.0 else 1.0 - ck) - Figure.CROUCH_DROP * ck \
				- Figure.SIT_DROP * smoothstep(0.0, 1.0, _sit)
		_body.rotation.z = sin(_walk * 0.5) * 0.03 * clampf(speed / 3.0, 0.0, 1.0)
	_fig.walk = _walk
	_fig.stride = 0.0 if downed else clampf(speed / 3.0, 0.0, 1.0)


func _relook() -> void:
	var l := Net.look_of(peer_id)
	if l != _look:
		_look = l.duplicate()
		_fig.look = Figure.clean(l)
		_fig.rebuild()


func _exit_tree() -> void:
	# A friend's waiting cat goes with them when they leave
	if _cat and is_instance_valid(_cat) and _cat.get_parent() != self:
		_cat.queue_free()
	if _kit and is_instance_valid(_kit):
		_kit.queue_free()
	if _stray and is_instance_valid(_stray):
		_stray.queue_free()


## Whether a word sent by another machine is a finite number.
static func _num(v) -> bool:
	return (v is float and is_finite(v)) or v is int
