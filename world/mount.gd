class_name WCat
extends Area3D
## A riding cat of the waste: a great, patient cat with a Speeb's face. Strays wander near the towns;
## feed one three times and it is yours. Saddled, it carries you a little faster than walking, and much
## faster for a short sprint on its own breath. It waits where you leave it, and comes when you whistle.
## Each pilgrim sees their own cat; friends see it under you while you ride.

const FACES := ["_speeb", "floofspeeb", "bunnyspeeb", "chillspeeb", "dapperspeeb", "scarfspeeb", "vikingspeeb",
	"autumnspeeb", "snowspeeb", "mintspeeb", "jadespeeb", "moonspeeb", "rosespeeb", "serenespeeb", "blushspeeb"]
const NAMES := ["Ember", "Soot", "Pebble", "Ashpaw", "Dune", "Biscuit", "Thistle", "Mote", "Cinder", "Saltwhisker",
	"Bramble", "Nutmeg", "Tallow", "Wick", "Juniper", "Clove", "Moth", "Fennel"]
## Armour a cat can wear: what it turns aside of the harm that reaches it, and its cost.
const BARDING := {
	"": {"name": "None", "guard": 0.0},
	"hide_barding": {"name": "Hide Barding", "guard": 0.2, "cost": {"hide": 6, "cloth": 2}},
	"bone_barding": {"name": "Bone Barding", "guard": 0.35, "cost": {"bone": 10, "hide": 4}},
	"iron_barding": {"name": "Iron Barding", "guard": 0.5, "cost": {"bar_iron": 10, "hide": 4}},
	"far_barding": {"name": "Far Barding", "guard": 0.6, "cost": {"steppe_horn": 6, "ice_iron": 2, "hide": 4}},
	"renown_barding": {"name": "Barding of Renown", "guard": 0.5, "cost": {"cloth": 4, "hide": 4}, "renown": true},
}
const WALK := 1.8         ## times the rider's walking pace
const SPRINT := 2.8       ## times the rider's walking pace, on the cat's breath
const BREATH_MAX := 100.0
const HP_MAX := 160.0
const SOLID_LAYER := 64   ## the cat's body: only foes collide with it
const REST_HURT := 30.0   ## seconds a hurt-out cat sulks before it will carry you again (meat ends it at once)
## Kits: your cat, kept fed at home (within a burning campfire's ground, or in a town) for KIT_DAWNS dawns,
## has a kit. The kit follows you and grows; in KIT_GROW_H it is big enough to ride as your own.
const FEED_H := 24.0      ## a meal of meat keeps it fed a day
const FEED_CAP := 72.0    ## three days ahead, at most
const KIT_DAWNS := 3
const KIT_GROW_H := 96.0
const KIT_SMALL := 0.35   ## a newborn kit's size, to a grown cat's 1.0
const NOT_KIT := -1.0e9   ## (the world's early hours can be below zero, so -1 would not do)

var w                       ## the wasteland
var face := "_speeb"
var cat_name := ""
var wild := true
var fed := 0               ## a stray's meals so far; three and it follows you
var barding := ""
var fed_to := 0.0          ## kept fed until this hour of the world (see FEED_H)
var home := 0              ## dawns in a row it was kept fed at home: at KIT_DAWNS it has a kit
var born := NOT_KIT        ## a kit: the hour of the world it was born (NOT_KIT for a cat grown when tamed)
var hp := HP_MAX
var breath := BREATH_MAX   ## (up to breath_top(), once trained)
var winded := false
var ridden := false
var bare := false          ## a friend's kit, drawn without a saddle
var puppet := false        ## a friend's cat, drawn under them: it only moves its legs
var _last := Vector3.ZERO
var _going := Vector3.ZERO  ## where it trots to when called (or a stray wanders to)
var _call := false
var _t := 0.0
var _speed := 0.0
var _body: Node3D
var _head: Emoji3D
var _bard: Node3D
var _label: Label3D
var _rest := 0.0           ## hurt out, it sulks a while before it can be ridden again
var at_basket := false     ## lying at a Cat Basket (0.50): it mends, and its breath and its sulk pass twice as fast
var _basket_t := 0.0
const BASKET_MEND := 2.0   ## health a second at its basket
## The Cat Wheel: run in it, a fed cat's breath grows deeper for good, FIT_PER_H an hour of the world's running
## up to FIT_MAX (half again its breath). In the wheel it runs until winded, then rests until its breath is full.
const FIT_MAX := 50.0
const FIT_PER_H := 2.5
const WHEEL_DRAIN := 4.0   ## breath a second, running in the wheel (a sprint under a rider is 7)
var fit := 0.0             ## breath it has trained, over BREATH_MAX (saved)
## Left out of the wheel FIT_KEEP_H hours of the world, its trained breath fades at FIT_FADE_H an hour, back to BREATH_MAX
const FIT_KEEP_H := 48.0
const FIT_FADE_H := 2.5
var ran_at := 0.0          ## the hour of the world it last ran in a wheel (saved)
var fit_ran := 0.0         ## its trained breath then: the fade counts down from it (saved)
var wheel_pid := -1        ## the wheel it was set in (-1: none; LOOK_WHEEL: loaded in one, still to find it); it stays in until whistled, ridden or the wheel is gone
const LOOK_WHEEL := -2
var _look_t := 0.0
var wheel_run := false     ## running now (else resting, or too hungry to run)
var _wheel_ok_t := 0.0
var _shy := 0.0
var _sprint_t := 0.0       ## time since the last sprint step; breath only returns once it runs out
## A friend's cat running in a wheel, as their news says: its pace (-1: not in one), and the drum it turns here
var puppet_wheel := -1.0
var puppet_drum: Node3D = null
## Walking on its own it goes round walls and built things (WSteer), as folk do: the way it goes now, and when it
## looks ahead next. REACH: how far ahead it looks (its body is long).
var _heading := Vector3.ZERO
var _probe_t := 0.0
var _settle_t := 0.0  ## until it next looks for the floor it stands on, standing still
var lift_t := 0.0     ## (set on loading) seconds it may still be lifted onto a floor the camp sets down under it
var _round_t := 0.0
const REACH := 1.6
const BODY_HALF := 0.45    ## half its width


func setup(lvl, f: String, is_wild: bool) -> WCat:
	w = lvl
	face = f
	wild = is_wild
	return self


func _ready() -> void:
	collision_layer = 0 if puppet else 1
	collision_mask = 0
	monitoring = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.9, 1.1, 1.8)
	cs.shape = sh
	cs.position.y = 0.75
	add_child(cs)
	# A solid body foes run into (and not through); the rider's own step ignores it
	var solid := AnimatableBody3D.new()
	solid.sync_to_physics = false   # on, a body moved outside the physics step lags behind it and foes pass through
	solid.collision_layer = SOLID_LAYER
	solid.collision_mask = 0
	var scs := CollisionShape3D.new()
	scs.shape = sh
	scs.position.y = 0.75
	solid.add_child(scs)
	add_child(solid)
	_build()
	_label = Label3D.new()
	_label.font_size = 40
	_label.pixel_size = 0.005
	_label.outline_size = 8
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 2.15
	add_child(_label)
	_refresh()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


## A great sphynx cat (Animal Animator's model, made big enough to ride), in the colours of its face;
## its own head is drawn small inside a Speeb's, alive, which rides where the head should be.
const MODEL := "res://assets/models/mounts/sphynx_cat.glb"
const MODEL_SCALE := 2.7
const SADDLE := "res://assets/models/mounts/saddle.glb"   ## YaredGmGm's saddle (CC-BY), over the cat's back
const HEAD_BONE := "head_12"
const GAITS := ["Cat_Idle", "Cat_Walk", "Cat_Trot", "Cat_Gallop_Run"]

var _skel: Skeleton3D
var _anim: AnimationPlayer
var _head_bone := -1
var _gait := ""
var _idle_t := 0.0
var _last_yaw := 0.0
var _last_speed := 0.0
const IDLE_WASH := 9.0   ## seconds at rest, left to itself, before it washes a paw
## each gait's clip quickened or slowed to the ground it covers, within these (past them its feet would slide)
const GAIT_SCALE := {"Cat_Walk": Vector2(0.6, 1.6), "Cat_Trot": Vector2(0.7, 2.05), "Cat_Gallop_Run": Vector2(0.72, 1.85)}


func _build() -> void:
	var tex: Texture2D = load("res://assets/emoji/%s.png" % face)
	var coat: Color = Emoji3D._fur(face, tex) if tex else Color(0.7, 0.6, 0.5)
	_body = Node3D.new()
	add_child(_body)
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.scale = Vector3.ONE * MODEL_SCALE
	_body.add_child(model)
	_skel = model.find_children("*", "Skeleton3D", true, false)[0]
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	_head_bone = _skel.find_bone(HEAD_BONE)
	# Its own head (and eyes) shrink away inside the Speeb's, in every gait
	var head_path := "%s:%s" % [str(_anim.get_parent().get_path_to(_skel)), HEAD_BONE]
	for a in _anim.get_animation_list():
		var an := _anim.get_animation(a)
		for t in range(an.get_track_count() - 1, -1, -1):
			if an.track_get_type(t) == Animation.TYPE_SCALE_3D and str(an.track_get_path(t)) == head_path:
				an.remove_track(t)
		if a in GAITS:
			an.loop_mode = Animation.LOOP_LINEAR
	_skel.set_bone_pose_scale(_head_bone, Vector3.ONE * 0.08)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# The bare skin takes the face's colour, a little, so each cat is its own
		var sm: Material = m.mesh.surface_get_material(0) if m.mesh else null
		if sm is StandardMaterial3D and str(sm.resource_name).begins_with("Sphinx"):
			var tinted := (sm as StandardMaterial3D).duplicate() as StandardMaterial3D
			tinted.albedo_color = Color.WHITE.lerp(coat.lightened(0.25), 0.55)
			m.material_override = tinted
	_set_gait("Cat_Idle")
	_head = Emoji3D.new().setup(face, 0.85)
	_head.glow = 0.05
	_body.add_child(_head)
	_place_head()
	# The saddle, once it is yours
	_bard = Node3D.new()
	_body.add_child(_bard)
	# (each gait's pace and footfalls measured now, while its body stands level: its lean and pitch come later)
	for g in GAITS:
		if g != "Cat_Idle":
			Stride.of(_skel, _anim, g)
			Footfall.plants(_skel, _anim, g)
	_set_gait("Cat_Idle")


func _set_gait(g: String) -> void:
	if g != _gait:
		# (into a gallop quicker than out of it; a wash eased in and out slowly)
		var blend := 0.4 if g == "Cat_Lick_Paw" or _gait == "Cat_Lick_Paw" else (0.18 if g == "Cat_Gallop_Run" else 0.3)
		_gait = g
		_anim.play(g, blend)


## The Speeb's head sits where the cat's own would be, a little forward of the shrunk one.
func _place_head() -> void:
	var at: Vector3 = (_skel.global_transform * _skel.get_bone_global_pose(_head_bone)).origin
	_head.position = _body.to_local(at) + Vector3(0, 0.12, 0.18)


## Saddle and barding as worn now.
func _refresh() -> void:
	for c in _bard.get_children():
		c.queue_free()
	if not wild and not young() and not bare:
		var saddle: Node3D = (load(SADDLE) as PackedScene).instantiate()
		saddle.scale = Vector3.ONE * 0.78
		saddle.position = Vector3(0, 1.0, 0.12)   # under the rider's seat
		saddle.rotation.y = PI                    # the pommel to the cat's head
		for mi in saddle.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_bard.add_child(saddle)
		match barding:
			"hide_barding":
				_box(Vector3(0.7, 0.4, 0.9), Vector3(0, 1.0, 0.05), _mat(Color(0.45, 0.36, 0.26)), _bard)
			"bone_barding":
				var bone := _mat(Color(0.86, 0.82, 0.72))
				for i in 4:
					_box(Vector3(0.7, 0.36, 0.12), Vector3(0, 1.0, 0.45 - i * 0.26), bone, _bard)
			"iron_barding":
				var iron := _mat(Color(0.42, 0.4, 0.38))
				iron.metallic = 0.6
				_box(Vector3(0.72, 0.5, 1.2), Vector3(0, 0.98, 0.05), iron, _bard)
				_box(Vector3(0.6, 0.2, 0.3), Vector3(0, 1.62, 0.95), iron, _bard)
			"far_barding":
				var horn := _mat(Color(0.9, 0.86, 0.72))
				var ice := _mat(Color(0.62, 0.78, 0.9))
				_box(Vector3(0.72, 0.46, 1.15), Vector3(0, 0.98, 0.05), ice, _bard)
				for i in 3:
					_box(Vector3(0.78, 0.12, 0.14), Vector3(0, 1.22, 0.4 - i * 0.35), horn, _bard)
			"renown_barding":
				_box(Vector3(0.74, 0.44, 1.0), Vector3(0, 1.0, 0.05), _mat(Color(0.5, 0.12, 0.1)), _bard)
				_box(Vector3(0.76, 0.06, 1.02), Vector3(0, 0.8, 0.05), _mat(Color(0.9, 0.72, 0.3)), _bard)
	_label.text = cat_name if not wild else ("A stray cat" + (" (fed %d of 3)" % fed if fed > 0 else ""))
	if young():
		_label.text = _kit_text()
	_label.modulate = Color(0.95, 0.85, 0.55) if not wild else Color(0.85, 0.82, 0.75)
	_label.visible = not ridden
	if puppet:
		set_meta("prompt", "")
		return
	set_meta("prompt", "" if ridden else ("Ride %s" % cat_name if not wild else "Feed the stray cat"))
	if young():
		set_meta("prompt", "Pet %s" % cat_name)
	set_meta("hold", 0.0)
	set_meta("on_interact", func(): w.cat_used(self))
	set_meta("hold_prompt", "")
	if not wild and not ridden:
		set_meta("on_hold", func(): w.cat_menu(self))
		set_meta("hold_prompt", "Name and gear")
	elif has_meta("on_hold"):
		remove_meta("on_hold")


## The pace it carries its rider at, this moment; a sprint spends its breath.
func pace(sprint: bool, delta: float) -> float:
	var base: float = w.player.walk_speed
	if sprint and not winded and breath > 0.0:
		_sprint_t = 0.6
		var torc: bool = w.skills != null and w.skills.has_reward("cat_torc")   # a renown reward (WSkills)
		breath = maxf(0.0, breath - delta * 7.0 * (1.0 - w.power_k("horn")) * (WSkills.TORC_BREATH if torc else 1.0))
		if breath <= 0.0:
			winded = true
		return base * SPRINT * (WSkills.TORC_PACE if torc else 1.0)
	return base * WALK


## A kit's name and the days left until it can be ridden.
func _kit_text() -> String:
	return "%s (a kit: rideable in %d days)" % [cat_name, maxi(1, ceili((KIT_GROW_H - (w.world_hours() - born)) / 24.0))]


## A kit, still too small to ride.
func young() -> bool:
	return is_kit() and w != null and w.world_hours() - born < KIT_GROW_H


## Born a kit (rather than tamed grown).
func is_kit() -> bool:
	return born > NOT_KIT * 0.5


## How grown a kit is, 0 to 1 (a cat tamed grown is 1).
func grown_k() -> float:
	return 1.0 if not is_kit() else clampf((w.world_hours() - born) / KIT_GROW_H, 0.0, 1.0)


## Fed meat: kept fed a day more, up to three.
func feed() -> void:
	var now: float = w.world_hours()
	fed_to = minf(maxf(fed_to, now) + FEED_H, now + FEED_CAP)


func fed_left() -> float:
	return maxf(0.0, fed_to - w.world_hours())


var _was_young := false

func _process(delta: float) -> void:
	_t += delta
	if is_kit() and _body:
		_body.scale = Vector3.ONE * lerpf(KIT_SMALL, 1.0, grown_k())
		if _was_young and not young():
			_refresh()   # grown: saddled, and it will carry you
		elif young() and _rest <= 0.0 and _label:
			_label.text = _kit_text()   # (the days left count down as they pass, not only when it was last set)
		_was_young = young()
	_shy = maxf(0.0, _shy - delta)
	_basket_t -= delta
	if _basket_t <= 0.0:
		_basket_t = 1.0
		at_basket = not wild and not ridden and not puppet and w != null and w.builder != null \
				and w.builder.near_kind(global_position, "cat_basket", WBuilder.BASKET_NEAR)
		_fade()
	if at_basket:
		hp = minf(HP_MAX, hp + delta * BASKET_MEND)
		if _sprint_t <= 0.0:
			breath = minf(breath_top(), breath + delta * 14.0)   # (twice: the usual comes below)
	if _rest > 0.0:
		_rest = maxf(0.0, _rest - delta * (2.0 if at_basket else 1.0))
		if not puppet and not wild and _label:
			_label.text = "%s (hurt: rests %ds, or feed it meat)" % [cat_name, ceili(_rest)]
			if _rest <= 0.0:
				_refresh()
	if puppet:
		pass
	elif _sprint_t > 0.0:
		_sprint_t = maxf(0.0, _sprint_t - delta)   # a sprint just now: no breath comes back yet
	elif not wheel_run:
		breath = minf(breath_top(), breath + delta * 14.0)
		if winded and breath >= 25.0:
			winded = false
	if puppet and puppet_wheel >= 0.0:
		# A friend's cat in a wheel: it stays put, so its pace comes from their news, and it turns the drum here too
		_speed = lerpf(_speed, puppet_wheel, minf(1.0, delta * 3.0))
		_last = global_position
		if is_instance_valid(puppet_drum):
			puppet_drum.rotation.x = fmod(puppet_drum.rotation.x + delta * _speed / WBuilder.WHEEL_R, TAU)
	elif puppet:
		_speed = lerpf(_speed, (global_position - _last).length() / maxf(delta, 0.001), minf(1.0, delta * 6.0))
		_last = global_position
	elif ridden:
		var p: Player = w.player
		global_position = p.global_position
		rotation.y = p.yaw + PI
		_speed = p.cur_speed
	elif wheel_pid != -1:
		_wheel(delta)
	else:
		_walk(delta)
	if puppet or ridden:
		_head.face_target = null
		_head.rotation.y = lerp_angle(_head.rotation.y, 0.0, minf(1.0, delta * 3.0))   # eyes on the road
	# The gait: idle, walk, trot or gallop by the pace, the steps quickened to the ground it covers (each gait's own
	# pace measured from its clip, see Stride). A gait is taken up at its edge and left only a little under it, so a
	# pace that wavers about an edge does not flick the clip back and forth; and the gallop is not begun so slow
	# that it plays in slow motion (the trot carries it to three quarters of the gallop's own pace).
	var g := "Cat_Idle"
	var hold := 0.88 if _gait in ["Cat_Trot", "Cat_Gallop_Run"] else 1.0
	if _speed > _gait_edge("Cat_Gallop_Run") * (hold if _gait == "Cat_Gallop_Run" else 1.0):
		g = "Cat_Gallop_Run"
	elif _speed > _gait_edge("Cat_Trot") * (hold if _gait != "Cat_Walk" and _gait != "Cat_Idle" else 1.0):
		g = "Cat_Trot"
	elif _speed > (0.18 if _gait == "Cat_Walk" else 0.3):
		g = "Cat_Walk"
	# at rest and left to itself a while, it washes a paw, then stands again
	if g == "Cat_Idle" and not ridden and not puppet and wheel_pid == -1:
		_idle_t += delta
		if _idle_t > IDLE_WASH and _anim.has_animation("Cat_Lick_Paw"):
			if _idle_t < IDLE_WASH + _anim.get_animation("Cat_Lick_Paw").length:
				g = "Cat_Lick_Paw"
			else:
				_idle_t = randf_range(-6.0, 0.0)
	else:
		_idle_t = 0.0
	_set_gait(g)
	var lim: Vector2 = GAIT_SCALE.get(g, Vector2(0.6, 1.6))
	_anim.speed_scale = Stride.scale_for(_skel, _anim, g, _speed, lim.x, lim.y) if g in GAIT_SCALE else 1.0
	_sway(delta)
	_paws(delta, g)
	_place_head()


## The pace at which a gait begins (going up): a walk to half again its own pace, then a trot until three quarters
## of the gallop's own pace (and at least 1.6 times the trot's).
func _gait_edge(g: String) -> float:
	var walk := Stride.of(_skel, _anim, "Cat_Walk")
	var trot := Stride.of(_skel, _anim, "Cat_Trot")
	var gallop := Stride.of(_skel, _anim, "Cat_Gallop_Run")
	match g:
		"Cat_Gallop_Run":
			return maxf(trot * 1.6, gallop * 0.75) if trot > 0.0 else 6.5
		"Cat_Trot":
			return walk * 1.5 if walk > 0.0 else 3.0
	return 0.25


## Its body over its legs: it leans into a turn by how fast it turns and goes, pitches with the ground under it
## (nose up a rise), and sits back as it slows and reaches forward as it speeds up. Eased, and only its body: the
## clip moves the legs.
func _sway(delta: float) -> void:
	if _body == null:
		return
	var yaw_rate := angle_difference(_last_yaw, rotation.y) / maxf(delta, 1e-4)
	_last_yaw = rotation.y
	var accel := (_speed - _last_speed) / maxf(delta, 1e-4)
	_last_speed = _speed
	var roll := clampf(-yaw_rate * _speed * 0.018, -0.22, 0.22)
	var pitch := clampf(-accel * 0.012, -0.08, 0.08)
	if w != null and w.get("terrain") and is_inside_tree():
		var fwd := global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var ahead: Vector3 = global_position + fwd * 0.8
		var back: Vector3 = global_position - fwd * 0.8
		pitch += clampf(atan2(w.terrain.height_at(back.x, back.z) - w.terrain.height_at(ahead.x, ahead.z), 1.6), -0.3, 0.3)
	var k := minf(1.0, delta * 5.0)
	_body.rotation.z = lerpf(_body.rotation.z, roll, k)
	_body.rotation.x = lerpf(_body.rotation.x, pitch, k)


## Out of the wheel too long: its trained breath fades, FIT_FADE_H an hour of the world after FIT_KEEP_H, back
## to what it was born with (counted from when it last ran, so a night's sleep counts in full).
func _fade() -> void:
	if fit <= 0.0 or wheel_run or puppet or w == null:
		return
	var over: float = w.world_hours() - ran_at - FIT_KEEP_H
	if over > 0.0:
		fit = minf(fit, maxf(0.0, fit_ran - FIT_FADE_H * over))
		breath = minf(breath, breath_top())


## Hours of the world before its trained breath starts to fade (0: fading now, or nothing to fade).
func fit_keeps() -> float:
	return maxf(0.0, ran_at + FIT_KEEP_H - w.world_hours()) if fit > 0.0 and w != null else 0.0


## Its whole breath: what it was born with and what the wheel has given it.
func breath_top() -> float:
	return BREATH_MAX + fit


## In its wheel: fed, it runs until winded and the drum turns under it, then rests until its breath is full
## again. Each hour of the world it runs adds to its breath for good (FIT_PER_H, to FIT_MAX).
func _wheel(delta: float) -> void:
	_wheel_ok_t -= delta
	if _wheel_ok_t <= 0.0:
		_wheel_ok_t = 0.5
		if wheel_pid == LOOK_WHEEL:
			# Loaded in a wheel: the one it stands in (the camp may still be being set down)
			_look_t += 0.5
			for id in w.pieces:
				var q: Dictionary = w.pieces[id]
				if q.kind == "cat_wheel" and Vector2(q.pos.x - global_position.x, q.pos.z - global_position.z).length() < WBuilder.WHEEL_NEAR:
					wheel_pid = id
					global_position = q.pos + Vector3(0, WBuilder.WHEEL_AXLE - WBuilder.WHEEL_R + 0.04, 0)   # (in the drum, on its floor)
			if wheel_pid == LOOK_WHEEL:
				if _look_t > 20.0:
					out_of_wheel()
				return
		var pc: Dictionary = w.pieces.get(wheel_pid, {})
		if pc.is_empty() or pc.kind != "cat_wheel" or Vector2(pc.pos.x - global_position.x, pc.pos.z - global_position.z).length() > WBuilder.WHEEL_NEAR:
			out_of_wheel()   # the wheel broken or taken down
			return
	var pc: Dictionary = w.pieces.get(wheel_pid, {})
	if pc.is_empty():
		out_of_wheel()
		return
	if wheel_run:
		if fed_left() <= 0.0 or breath <= 0.0:
			wheel_run = false   # winded (or hungry): it lies down in the drum
			winded = true
		else:
			breath = maxf(0.0, breath - delta * WHEEL_DRAIN)
			fit = minf(FIT_MAX, fit + delta * 24.0 / w.DAY_SECONDS * FIT_PER_H)
			ran_at = w.world_hours()
			fit_ran = fit
	elif fed_left() > 0.0 and breath >= breath_top() - 0.5:
		wheel_run = true
		winded = false
	var pace: float = w.player.walk_speed * SPRINT if wheel_run and w.player else 0.0
	_speed = lerpf(_speed, pace, minf(1.0, delta * 3.0))
	if is_instance_valid(pc.node) and pc.node.has_meta("wheel"):
		var drum: Node3D = pc.node.get_meta("wheel")
		drum.rotation.x = fmod(drum.rotation.x + delta * _speed / WBuilder.WHEEL_R, TAU)
	_head.face_target = null
	_head.rotation.y = lerp_angle(_head.rotation.y, 0.0, minf(1.0, delta * 3.0))
	_label.text = cat_name + (" (running: breath %d)" % roundi(breath_top()) if wheel_run else
		(" (resting in the wheel)" if fed_left() > 0.0 else " (hungry: feed it meat to run)"))


## Its pace in its wheel, for friends to see it run (-1: not in a wheel).
func wheel_pace() -> float:
	return _speed if wheel_pid != -1 else -1.0


## Out of its wheel (whistled, ridden, or the wheel gone): it stops running and stands.
func out_of_wheel() -> void:
	if wheel_pid == -1:
		return
	wheel_pid = -1
	wheel_run = false
	_speed = 0.0
	if _label:
		_refresh()


## On its own: a stray wanders and shies away; your cat waits, or trots to you when called.
func _walk(delta: float) -> void:
	var p: Player = w.player
	var to_p := p.global_position - global_position
	to_p.y = 0.0
	var want := Vector3.ZERO
	if wild:
		# Shy of running feet; it keeps its distance unless you come softly or have fed it
		if to_p.length() < 9.0 and p.cur_speed > p.walk_speed * 1.1 and fed == 0:
			_shy = 3.0
		if _shy > 0.0:
			want = -to_p.normalized() * 5.0
		elif _going.distance_to(global_position) < 1.0 or randf() < delta * 0.05:
			# Somewhere new to wander to, only where the way there is open (not into a house or through a wall)
			var to := global_position + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10))
			_going = to if WSteer.way_clear(w, global_position, to, _skip()) else global_position
		else:
			want = (_going - global_position) * Vector3(1, 0, 1)
			want = want.normalized() * 1.2
	elif young():
		# A kit keeps close at your heel; left far behind, it comes running from just out of sight
		if to_p.length() > 90.0:
			call_to(p)
		elif to_p.length() > 4.0:
			want = to_p.normalized() * (7.5 if to_p.length() > 12.0 else 3.0)
	elif _call:
		if to_p.length() < 4.0:
			_call = false
		else:
			want = to_p.normalized() * (7.5 if to_p.length() > 12.0 else 3.5)
	want = _steer(want, delta)
	_speed = lerpf(_speed, want.length(), minf(1.0, delta * 4.0))
	if want.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(want.x, want.z), minf(1.0, delta * 5.0))
		var step := want.normalized() * _speed * delta
		var at := global_position + step
		global_position = Vector3(at.x, WSteer.stand_y(w, at, _skip()), at.z)   # (on a base's floor, not under it)
	else:
		# Standing: still on what is under it (a floor built there, or one the camp sets down once loaded)
		_settle_t -= delta
		lift_t = maxf(0.0, lift_t - delta)
		if _settle_t <= 0.0:
			_settle_t = 0.5
			global_position.y = WSteer.stand_y(w, global_position, _skip(), 3.0 if lift_t > 0.0 else WSteer.FLOOR_UP)
	# It turns its head toward you when you are near and still, as far as a neck goes, and looks
	# ahead again otherwise (the turn is the body's own: before, it was taken as the world's, so the
	# head spun right round or stayed staring off one way)
	_head.face_target = null
	var look := 0.0
	if want.length() <= 0.1 and to_p.length() < 6.0 and not wild:
		var lp: Vector3 = _body.global_transform.affine_inverse() * p.global_position
		look = clampf(atan2(lp.x, lp.z), -1.1, 1.1)
	_head.rotation.y = lerp_angle(_head.rotation.y, look, minf(1.0, delta * 3.0))


## The way it walks, round what stands in it: straight on while the way ahead is clear, else the nearest clear
## heading (WSteer.detour), kept a moment so it does not turn back into the wall; every way shut, it waits.
func _steer(want: Vector3, delta: float) -> Vector3:
	if want.length() <= 0.1:
		_heading = Vector3.ZERO
		return want
	_probe_t -= delta
	_round_t -= delta
	if _probe_t <= 0.0 or _heading == Vector3.ZERO:
		_probe_t = WSteer.PROBE_EVERY
		var d := want.normalized()
		if _round_t <= 0.0 and _clear(d, REACH):
			_heading = d
		elif _heading == Vector3.ZERO or not _clear(_heading, REACH):
			_heading = Vector3.ZERO
			for off in WSteer.DETOURS:
				var h := d.rotated(Vector3.UP, off)
				if _clear(h, REACH * 2.0):
					_heading = h
					break
			_round_t = 1.0
	return _heading * want.length()


## The way ahead clear for its whole body: along its middle and both its flanks (a corner is not cut).
func _clear(dir: Vector3, reach: float) -> bool:
	var side := Vector3(dir.z, 0, -dir.x).normalized() * BODY_HALF
	var skip := _skip()
	return WSteer.ahead_clear(w, global_position, dir, skip, reach) and WSteer.ahead_clear(w, global_position + side, dir, skip, reach) \
			and WSteer.ahead_clear(w, global_position - side, dir, skip, reach)


## What its looks ahead pass through: you (it walks up to you, not round you).
func _skip() -> Array:
	return [w.player.get_rid()] if w != null and is_instance_valid(w.player) else []


## Whistled for: far off, it comes running from just out of sight; near, it trots to you.
func call_to(p: Node3D) -> void:
	if wild or _rest > 0.0:
		return
	out_of_wheel()
	var d := global_position.distance_to(p.global_position)
	if d > 90.0:
		var back := p.global_transform.basis.z
		back.y = 0.0
		var at: Vector3 = p.global_position + back.normalized() * 30.0
		if not WSteer.open_spot(w, at, _skip()):
			at = p.global_position + back.normalized() * 3.0   # (not inside a house: just behind you)
		global_position = w.gpos(Vector2(at.x, at.z))
		global_position.y = WSteer.stand_y(w, Vector3(at.x, p.global_position.y, at.z), _skip())   # (behind you on a floor: on it)
	_call = true


## Harm that reaches it while ridden: its barding turns part. Hurt out, it throws you and runs off a while.
func take(amount: float) -> bool:
	hp -= amount * (1.0 - float(BARDING.get(barding, {}).get("guard", 0.0)))
	if hp <= 0.0:
		hp = HP_MAX * 0.5
		_rest = REST_HURT
		return true
	return false


func can_ride() -> bool:
	return not wild and _rest <= 0.0 and not young()


func to_data() -> Dictionary:
	return {"face": face, "name": cat_name, "barding": barding, "hp": hp, "pos": [Game.world_pos(self).x, Game.world_pos(self).z],
		"fed_to": fed_to, "home": home, "born": born, "fit": fit, "fit_ran": fit_ran, "ran_at": ran_at, "wheel": wheel_pid != -1}


var _paw_n := 0
var _paw_clip := ""       ## the clip whose feet were last looked at, and how far through it (0..1) it was then
var _paw_ph := 0.0
var _paw_at := Vector3.ZERO   ## (testing aid) where the last paw came down, and its bone
var _paw_bone := -1
## How loud its paws are, over the walk/trot/gallop levels below. The sound is placed at the cat, and
## so close to the rider it is heard at full strength (+3 dB past its level), where the player's own
## steps are a flat -12..-15: this sets the paws under the rider's own feet and the guns (was 0, too loud).
## How far they carry is in Level._reach ("step_": fading from 15 m, gone by 35 m).
const PAW_DB := -10.0

## Its paws on the ground: each heard as that paw of the body shown comes down (read from its clip, see Footfall),
## so they keep time with the legs at every gait and pace. Heard by all, and by the rider most; a friend's cat
## under them steps by its own clip here, and so is heard in time too.
func _paws(_delta: float, g: String) -> void:
	if g == "Cat_Idle" or g == "Cat_Lick_Paw" or not is_inside_tree() or _anim.current_animation == "":
		_paw_clip = ""
		return
	var clip := _anim.current_animation
	var an := _anim.get_animation(clip)
	var ph := fposmod(_anim.current_animation_position / maxf(an.length, 1e-4), 1.0)
	if clip != _paw_clip:
		_paw_clip = clip   # (a new gait: its feet are counted from here)
		_paw_ph = ph
		return
	for f in Footfall.crossed(Footfall.plants(_skel, _anim, clip), _paw_ph, ph):
		_paw_bone = f[0]
		paw_down(f[1], (_skel.global_transform * _skel.get_bone_global_pose(f[0])).origin)
	_paw_ph = ph


## One paw set down (hind or fore), heard where it lands. A body that steps its own legs (one drawn in code)
## calls this as each foot meets the ground instead of the clip being read.
func paw_down(hind := false, at := Vector3.INF) -> void:
	# (a friend's cat has no world of its own given it: it is heard through the level it stands in)
	var lv = w if w != null else (Game.main.level if Game.main else null)
	if not is_inside_tree() or lv == null:
		return
	_paw_n += 1
	_paw_at = global_position if at == Vector3.INF else at
	var mine := ridden and not puppet   # under you: heard most
	var ground := "sand"
	if mine and lv.player and lv.player.has_method("_ground"):
		ground = lv.player._ground()
	# (each paw is its own sound now, four to a stride where there was one to a metre: a little softer each)
	var loud := -17.0 if _gait == "Cat_Walk" else (-14.0 if _gait == "Cat_Trot" else -10.0)
	if mine:
		loud += 2.0
	if not hind:
		loud -= 1.5   # the fore paws come down lighter than the hind, which push
	loud += PAW_DB
	lv.sfx("step_" + ground, loud, _paw_at, randf_range(0.66, 0.72) if hind else randf_range(0.7, 0.76))
