class_name WGullStack
extends RefCounted
## The Gull Stack Hermit and his Keepers (the road ledger, 24): Ambrin, the Lamp Fleet's last lookout, who saw the
## star they steered by go out and climbed a sea stack to keep looking, and will not come down. Two road-hermits in
## white with gull feathers row him eggs and water by day. He wants to see the Still Star lit before he dies.
##
## Met from a boat at the stack's foot: "Don't come up. Shout. I'll hear." The turn: the Still Star rises at Lens Camp
## (done_star3). The ends: row him to Lens Camp to see it (he sits by the Star a night, and dies there glad; the
## pilgrim finds his page), or tell him from the foot of the stack (he stays, and lights a lamp on the stack each
## night).

const ID := "gull_stack"
const SIDE := 150.0           ## the stack stands this far to one side of the Quietglass lane's middle
const TALL := 26.0
const SHOW := 300.0
const MEET := 32.0            ## shouted up from this near the foot
const SEE_HIM := 70.0         ## at Lens Camp, near enough to find him by the Star

const SAY_MEET := "\"Don't come up. Shout. I'll hear.\""
const SAY_AGAIN := "\"Still looking. Shout if you see it before I do.\""
const SAY_STAR := "\"You're shouting something about a star.\" A long quiet from the top of the stack. \"Say it again. Slowly.\""
const SAY_ROW := "It burns at Lens Camp. Come and see it."
const SAY_TELL := "It burns at Lens Camp. I saw it."
const SAY_ROWED := "Ambrin comes down the stack for the first time in sixty years, rope by rope. His keepers row him toward Lens Camp."
const SAY_TOLD := "\"Then I'll keep a lamp for it. Somebody up here should.\""
const SAY_GONE := "Ambrin sits where he can see the Still Star, his face to it. He died in the night, his keepers say, and he was smiling. They give you a page from his book."
const SAY_LAMP := "A small lamp burns on top of Gull Stack."

var w
var said: Array = []          ## (testing aid)
var foot := Vector3.INF       ## the stack's foot, on the water
var _laid := false
var _nodes := {}
var _met_key := ""
var _gone_told := false


func _init(world) -> void:
	w = world


func lay() -> void:
	_laid = true
	foot = Vector3.INF
	if w.get("lights") == null or w.lights.lanes.is_empty() or w.get("terrain") == null:
		return
	var key: String = "quiet" if w.lights.lanes.has("quiet") else str(w.lights.lanes.keys()[0])
	var ln: Array = w.lights.lanes[key]
	var mid: Vector2 = (ln[0] as Vector2).lerp(ln[1], 0.55)
	var side: Vector2 = ((ln[1] as Vector2) - (ln[0] as Vector2)).normalized().orthogonal()
	for k in 10:
		var q: Vector2 = mid + side * (1.0 if k % 2 == 0 else -1.0) * (SIDE + 40.0 * (k / 2))
		if float(w.terrain.height_at(q.x, q.y)) < WIsles.SEA_Y - 3.0:
			foot = Vector3(q.x, WIsles.SEA_Y, q.y)
			return


func ready() -> bool:
	if not _laid:
		lay()
	return foot != Vector3.INF


func ended() -> String:
	for e in ["rowed", "told"]:
		if w.flags.has("bandend_%s_%s" % [ID, e]):
			return e
	return ""


func star_lit() -> bool:
	return w.flags.has("done_star3")


func night_now() -> bool:
	var h := float(w.clock)
	return h >= float(w.weather.dusk()) or h < float(w.weather.dawn())


func top() -> Vector3:
	return foot + Vector3(0, TALL + 0.2, 0)


## Where Ambrin sits by the Star at Lens Camp, once rowed there; INF otherwise.
func by_star() -> Vector3:
	if ended() != "rowed" or w.get("still_star") == null or w.still_star.site == Vector2.INF:
		return Vector3.INF
	return w.gpos(w.still_star.site + Vector2(6.0, 4.0))


func local_tick(_delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null or not ready():
		return
	var pp: Vector3 = w.player.global_position
	var bs := by_star()
	if bs != Vector3.INF and bs.distance_to(pp) < SEE_HIM and not _gone_told and not w.flags.has("ambrin_page_given"):
		_gone_told = true
		ambrin_gone()
	if foot.distance_to(pp) > SHOW and (bs == Vector3.INF or bs.distance_to(pp) > SHOW):
		_free()
		return
	_draw()
	var key := "%d:%s:%s" % [int(w.day), str(star_lit()), ended()]
	if Vector2(foot.x, foot.z).distance_to(Vector2(pp.x, pp.z)) < MEET and _met_key != key and w.ui != null and not w.ui.is_open() and ended() != "rowed":
		_met_key = key
		meet()


func meet() -> void:
	var e := ended()
	if e == "told":
		_tell("Ambrin: " + SAY_TOLD)
		return
	if not w.flags.has("bandmet_" + ID):
		w.shared("_w_flag", ["bandmet_" + ID])
		_tell("Ambrin: " + SAY_MEET)
		return
	if not star_lit():
		_tell("Ambrin: " + SAY_AGAIN)
		return
	said.append(SAY_STAR)
	w.ui.open_meeting({"name": "Ambrin", "title": "The Gull Stack Hermit, once the Lamp Fleet's lookout", "say": SAY_STAR,
		"replies": [[SAY_ROW, func(): w.ui.close_all(); row()], [SAY_TELL, func(): w.ui.close_all(); tell()]]})


func row() -> void:
	if not star_lit():
		return
	w.shared("_w_flag", ["bandend_%s_rowed" % ID])
	_tell(SAY_ROWED)


func tell() -> void:
	if not star_lit():
		return
	w.shared("_w_flag", ["bandend_%s_told" % ID])
	_tell("Ambrin: " + SAY_TOLD)


func ambrin_gone() -> void:
	w.shared("_w_flag", ["ambrin_page_given"])
	w.inv.add("ambrin_page", 1)
	_tell(SAY_GONE)


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if _nodes.is_empty() or not is_instance_valid(_nodes.root):
		_build()
	var e := ended()
	var amb: Figure = _nodes.ambrin
	var bs := by_star()
	if e == "rowed":
		amb.visible = bs != Vector3.INF and not w.flags.has("ambrin_page_given")
		if bs != Vector3.INF:
			amb.global_position = Vector3(bs.x, w.terrain.height_at(bs.x, bs.z) - Figure.SIT_DROP, bs.z)
			var s3: Vector3 = w.gpos(w.still_star.site)
			amb.rotation.y = atan2(s3.x - bs.x, s3.z - bs.z)
			amb.sit = 1.0
	else:
		amb.visible = true
		amb.global_position = top() - Vector3(0, Figure.SIT_DROP, 0)
		amb.sit = 1.0
	var lamp_on := e == "told" and night_now()
	(_nodes.lamp as Node3D).visible = lamp_on
	# His keepers, rowing to the foot by day; gone with him once he is rowed away
	var boat: Node3D = _nodes.boat
	boat.visible = e != "rowed" and not night_now()
	boat.global_position = foot + Vector3(7.0, 0, 3.0)
	for k in (_nodes.keepers as Array).size():
		var f: Figure = _nodes.keepers[k]
		f.visible = boat.visible
		f.global_position = boat.global_transform * Vector3(0, 0.5 - Figure.SIT_DROP * 0.6, 0.8 - 1.4 * k)
		f.rotation.y = boat.rotation.y
		f.sit = 1.0


func _build() -> void:
	_free()
	var root := Node3D.new()
	root.name = "GullStack"
	w.add_child(root)
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.34, 0.33, 0.31)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.86, 0.85, 0.8)
	var stack := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.2
	cm.bottom_radius = 5.0
	cm.height = TALL + 6.0
	stack.mesh = cm
	stack.material_override = rock
	root.add_child(stack)
	stack.global_position = foot + Vector3(0, TALL * 0.5 - 3.0, 0)
	# Gull-white on its top, a rope down one side
	var cap := MeshInstance3D.new()
	var capm := CylinderMesh.new()
	capm.top_radius = 2.25
	capm.bottom_radius = 2.4
	capm.height = 0.6
	cap.mesh = capm
	cap.material_override = white
	root.add_child(cap)
	cap.global_position = top() - Vector3(0, 0.3, 0)
	var rope := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.05, TALL, 0.05)
	rope.mesh = rm
	var ropem := StandardMaterial3D.new()
	ropem.albedo_color = Color(0.5, 0.42, 0.3)
	rope.material_override = ropem
	root.add_child(rope)
	rope.global_position = foot + Vector3(3.4, TALL * 0.5, 0)
	# His lamp
	var lamp := Node3D.new()
	root.add_child(lamp)
	lamp.global_position = top() + Vector3(0.8, 0.3, 0)
	var fl := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(0.2, 0.3, 0.2)
	fl.mesh = fb
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.85, 0.55)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.75, 0.4)
	fm.emission_energy_multiplier = 3.0
	fl.material_override = fm
	lamp.add_child(fl)
	var ol := OmniLight3D.new()
	ol.light_color = Color(1.0, 0.75, 0.45)
	ol.light_energy = 2.0
	ol.omni_range = 22.0
	lamp.add_child(ol)
	# Ambrin, and his keepers in their boat
	var al := Figure.seeded(hash("ambrin"))
	al.coat = 4
	al.dye = 6
	al.hair = 3
	al.face = 3
	al.head = 0
	var amb := Figure.new().setup(al)
	amb.arms_forward = false
	root.add_child(amb)
	var lbl := Label3D.new()
	lbl.text = "Ambrin"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.008
	lbl.modulate = Color(0.9, 0.9, 0.86)
	lbl.position = Vector3(0, 2.3, 0)
	lbl.visibility_range_end = 90.0
	amb.add_child(lbl)
	var boat := Node3D.new()
	root.add_child(boat)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.26, 0.2)
	var hull := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(1.3, 0.45, 3.6)
	hull.mesh = hb
	hull.material_override = wood
	hull.position.y = 0.15
	boat.add_child(hull)
	var keepers: Array = []
	for k in 2:
		var kl := Figure.seeded(hash("gullkeeper:%d" % k))
		kl.coat = 0
		kl.dye = 6
		kl.head = 1
		var f := Figure.new().setup(kl)
		f.arms_forward = true
		root.add_child(f)
		keepers.append(f)
		# A gull feather in the hood
		var fe := MeshInstance3D.new()
		var feb := BoxMesh.new()
		feb.size = Vector3(0.03, 0.22, 0.07)
		fe.mesh = feb
		fe.material_override = white
		fe.position = Vector3(0.13, 1.9, 0)
		fe.rotation.z = -0.4
		f.add_child(fe)
	_nodes = {"root": root, "ambrin": amb, "boat": boat, "keepers": keepers, "lamp": lamp}


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)
