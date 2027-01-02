class_name WBeast
extends CharacterBody3D
## The beasts of the waste: lean things that graze the ash and run from the living. Hunted, they feed you.
## The host moves them and decides what they do; everyone else sees them where the host says.

const KINDS := {
	"hare": {"name": "Ash Hare", "hp": 14.0, "speed": 9.5, "walk": 1.6, "flee": 16.0, "size": 0.45,
		"color": Color(0.5, 0.45, 0.38), "drops": [["raw_meat", 1, 1], ["hide", 0, 1]],
		"lands": ["ash", "dunes", "salt"]},
	"goat": {"name": "Dune Goat", "hp": 45.0, "speed": 7.5, "walk": 1.3, "flee": 24.0, "size": 0.9,
		"color": Color(0.62, 0.5, 0.36), "drops": [["raw_meat", 2, 3], ["hide", 1, 2], ["bone", 0, 1]],
		"lands": ["dunes", "basalt", "forest", "ash"]},
	"tusker": {"name": "Ash Tusker", "hp": 90.0, "speed": 7.0, "walk": 1.2, "flee": 0.0, "size": 1.0,
		"color": Color(0.28, 0.24, 0.22), "drops": [["raw_meat", 3, 5], ["hide", 2, 3], ["bone", 1, 2]],
		"lands": ["forest", "marsh", "ash"], "bite": 16.0},
	# Wild ash-fowl: rare, skittish, and caught (not shot) by coming in low with grain
	"fowl": {"name": "Ash-fowl", "hp": 8.0, "speed": 6.0, "walk": 0.7, "flee": 11.0, "size": 0.4,
		"color": Color(0.5, 0.4, 0.3), "drops": [["raw_meat", 1, 1], ["feather", 1, 2]],
		"lands": ["ash", "steppe", "forest"], "rare": 0.25, "wary": 2.0},
	# A goat's kid, born to the herds in the Thaw: never met alone, it keeps at its mother's side
	"kid": {"name": "Goat Kid", "hp": 14.0, "speed": 7.0, "walk": 1.3, "flee": 24.0, "size": 0.5,
		"color": Color(0.7, 0.6, 0.46), "drops": [["raw_meat", 1, 1]], "lands": []},
	# The Far Shores' own: a herd or two to hunt on each, and one thing that hunts them (and you). "like": the kind
	# whose body, shot-shapes and stepping it shares; "herd": how many are met together; "hunt": how near a
	# hunter comes before it runs at you
	"musk_goat": {"name": "Musk Goat", "hp": 70.0, "speed": 6.5, "walk": 1.1, "flee": 20.0, "size": 1.0, "like": "goat",
		"color": Color(0.3, 0.24, 0.2), "drops": [["raw_meat", 3, 4], ["hide", 2, 3], ["bone", 0, 1]], "lands": ["frost"], "herd": [2, 4]},
	"white_fox": {"name": "White Fox", "hp": 18.0, "speed": 10.0, "walk": 1.5, "flee": 18.0, "size": 0.5,
		"color": Color(0.92, 0.93, 0.95), "drops": [["raw_meat", 1, 1], ["white_pelt", 1, 1]], "lands": ["frost"], "herd": [1, 2], "wary": 9.0},
	"rime_lynx": {"name": "Rime Lynx", "hp": 80.0, "speed": 8.5, "walk": 1.2, "flee": 0.0, "size": 0.85, "bite": 14.0, "hunt": 14.0,
		"color": Color(0.8, 0.82, 0.86), "drops": [["raw_meat", 1, 2], ["hide", 1, 2], ["white_pelt", 1, 2]], "lands": ["frost"], "herd": [1, 1]},
	"sand_hare": {"name": "Sand Hare", "hp": 14.0, "speed": 10.0, "walk": 1.6, "flee": 16.0, "size": 0.45, "like": "hare",
		"color": Color(0.82, 0.62, 0.4), "drops": [["raw_meat", 1, 1], ["hide", 0, 1]], "lands": ["sun"], "herd": [1, 3]},
	"red_ibex": {"name": "Red Ibex", "hp": 50.0, "speed": 8.0, "walk": 1.3, "flee": 24.0, "size": 0.95, "like": "goat",
		"color": Color(0.72, 0.42, 0.28), "drops": [["raw_meat", 2, 3], ["hide", 1, 2], ["bone", 0, 1]], "lands": ["sun"], "herd": [1, 3]},
	"dune_cat": {"name": "Dune Cat", "hp": 60.0, "speed": 9.0, "walk": 1.2, "flee": 0.0, "size": 0.7, "bite": 12.0, "hunt": 12.0,
		"color": Color(0.8, 0.62, 0.4), "drops": [["raw_meat", 1, 1], ["hide", 1, 1], ["dune_pelt", 1, 2]], "lands": ["sun"], "herd": [1, 1]},
	"wild_horse": {"name": "Wild Horse", "hp": 110.0, "speed": 11.0, "walk": 1.6, "flee": 30.0, "size": 1.0,
		"color": Color(0.62, 0.48, 0.32), "drops": [["raw_meat", 3, 5], ["hide", 2, 3], ["bone", 1, 2]], "lands": ["steppe"], "herd": [2, 4]},
	"saiga": {"name": "Saiga", "hp": 30.0, "speed": 10.5, "walk": 1.4, "flee": 26.0, "size": 0.7, "like": "goat",
		"color": Color(0.82, 0.74, 0.56), "drops": [["raw_meat", 1, 2], ["hide", 1, 1], ["steppe_horn", 0, 1]], "lands": ["steppe"], "herd": [2, 4]},
	"steppe_wolf": {"name": "Steppe Wolf", "hp": 55.0, "speed": 9.5, "walk": 1.4, "flee": 0.0, "size": 0.85, "bite": 12.0, "hunt": 16.0,
		"color": Color(0.5, 0.48, 0.44), "drops": [["raw_meat", 1, 1], ["hide", 1, 1], ["wolf_pelt", 1, 1]], "lands": ["steppe"], "herd": [2, 3]},
	# Quietglass's own: pale hares in the fog between the towers, beetles that grow their backs from the lens glass
	# they graze, and the stalker that hunts them with eyes like lenses
	"pale_hare": {"name": "Pale Hare", "hp": 14.0, "speed": 10.0, "walk": 1.6, "flee": 18.0, "size": 0.45, "like": "hare",
		"color": Color(0.9, 0.92, 0.94), "drops": [["raw_meat", 1, 1], ["pale_pelt", 0, 1]], "lands": ["quiet"], "herd": [1, 3], "wary": 6.0},
	"glass_beetle": {"name": "Glass-Back Beetle", "hp": 34.0, "speed": 4.5, "walk": 0.8, "flee": 9.0, "size": 0.6,
		"color": Color(0.32, 0.36, 0.4), "drops": [["raw_meat", 1, 2], ["lens_glass", 0, 1]], "lands": ["quiet"], "herd": [2, 4]},
	"lens_stalker": {"name": "Lens-Eyed Stalker", "hp": 85.0, "speed": 9.0, "walk": 1.2, "flee": 0.0, "size": 0.8, "bite": 14.0, "hunt": 15.0,
		"color": Color(0.82, 0.88, 0.92), "drops": [["raw_meat", 1, 1], ["pale_pelt", 1, 2], ["lens_glass", 1, 1]], "lands": ["quiet"], "herd": [1, 1]},
	# The Thousand Domes' own: the shelters' goats and dogs, gone wild when the hatches opened, and grey crabs on
	# the shore under the guns
	"shelter_goat": {"name": "Shelter Goat", "hp": 50.0, "speed": 7.5, "walk": 1.3, "flee": 22.0, "size": 0.9, "like": "goat",
		"color": Color(0.44, 0.42, 0.38), "drops": [["raw_meat", 2, 3], ["hide", 1, 2], ["bone", 0, 1]], "lands": ["domes"], "herd": [2, 4]},
	"grey_crab": {"name": "Grey Crab", "hp": 30.0, "speed": 5.5, "walk": 0.7, "flee": 9.0, "size": 0.6,
		"color": Color(0.46, 0.5, 0.48), "drops": [["raw_meat", 1, 1], ["crab_shell", 1, 2]], "lands": ["domes"], "herd": [2, 4]},
	"shelter_dog": {"name": "Shelter Dog", "hp": 50.0, "speed": 10.0, "walk": 1.4, "flee": 0.0, "size": 0.7, "bite": 11.0, "hunt": 18.0,
		"color": Color(0.46, 0.38, 0.3), "drops": [["raw_meat", 1, 1], ["hide", 1, 2], ["dome_tag", 0, 1]], "lands": ["domes"], "herd": [2, 3]},
}
## The kinds of each Far Shore (the worlddump and the far checks read it).
const FAR_FAUNA := {"frost": ["musk_goat", "white_fox", "rime_lynx"], "sun": ["sand_hare", "red_ibex", "dune_cat"],
	"steppe": ["wild_horse", "saiga", "steppe_wolf"], "quiet": ["pale_hare", "glass_beetle", "lens_stalker"],
	"domes": ["shelter_goat", "grey_crab", "shelter_dog"]}
const KID_CHANCE := 0.25        ## of a goat herd having a kid with it
const KID_THAW := 0.6           ## in the Thaw, when the herds give birth

var id := 0
var kind := "hare"
var spec: Dictionary
var hp := 10.0
var w   ## the wasteland
var _alive := true
var _flee := 0.0          ## seconds left running away
var _rage := 0.0          ## a tusker's charge, seconds left
var _wander := Vector3.ZERO
var _wander_t := 0.0
var _bite_cd := 0.0
var _body: Node3D
var _legs: Array = []
var _step := 0.0
var _net_to := Vector3.ZERO
var _net_yaw := 0.0
var _label: Label3D
var cns_drop := false     ## its nerves stopped (a brain hit): it drops limp at once (Limp). Set before die()
var _limp: Limp
var _flash_tw: Tween
var _wound := Vector4.ZERO   ## how it carries its wounds (wound_pose)
var _walked := 0.0
## Its wounds (Anatomy: a beast has the real animal's organs). The host reckons them and tells the rest (told).
var body: Anatomy.Body
var clean := false        ## a heart, a lung or its brain was struck, by the first shot or the second: the best meat and hide
var _hit_k := 1.0
var _shots := 0
var _told := []           ## [leg, weak, back, arm, how fast it bleeds, its tone]
var _pace_k := 1.0
var _wound_t := 0.0
var _drip := 0.0
var _limbs := []
var _wsnd: WoundSounds   ## what its wounds are heard to do
var mother: WBeast        ## (host) a kid's mother, whom it keeps beside


func setup(lvl, bid: int, k: String) -> WBeast:
	w = lvl
	id = bid
	kind = k
	spec = KINDS[k]
	hp = float(spec.hp)
	return self


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	_net_to = global_position
	var s: float = spec.size
	if HITS.has(_hk()):
		_fit_hits(s / float(BASE[_hk()]))
	else:
		var cs := CollisionShape3D.new()
		var sh := CapsuleShape3D.new()
		sh.radius = 0.32 * s
		sh.height = 1.2 * s
		cs.shape = sh
		cs.rotation.x = PI / 2
		cs.position.y = 0.55 * s
		add_child(cs)
	_foot()
	_build()
	if kind == "fowl":
		var a := Area3D.new()
		a.collision_layer = 16
		a.collision_mask = 0
		var acs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 0.6
		acs.shape = sp
		acs.position.y = 0.3
		a.add_child(acs)
		add_child(a)
		w.personal_interactable(a, "Catch the ash-fowl", func(): w.catch_fowl(self), 0.8)
	_label = Label3D.new()
	_label.text = spec.name
	_label.font_size = 36
	_label.pixel_size = 0.005
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 1.3 * s + 0.3
	_label.outline_size = 6
	_label.modulate = Color(0.9, 0.88, 0.8, 0.0)
	_label.no_depth_test = false
	add_child(_label)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	return m


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	(parent if parent else _body).add_child(mi)
	return mi


## Real bodies (CC-BY 4.0, see CREDITS.md): [file, size in metres, measured "long" or "tall"], at the kind's own size.
const MODELS := {
	# The far beasts wear bodies already here, resized and recoated (CC-BY 4.0, see CREDITS.md). The last entry:
	# {horse_coat: [material, colour] (its hair's lie kept), hide: nodes not
	# drawn (the Nykur's tack), die: its own fall, steps: legs by Stepper}
}
## [file, size, measured "long" or "tall", turn to face ahead, clips {idle, walk, trot, run}, a coat made for it]
static var _bounds := {}
static var _kept := {}               ## model path -> its scene, once met


## Starts reading every wild beast's model on background threads, so the first of a kind met costs no load.
static func prefetch_all() -> void:
	for k in MODELS:
		var p: String = MODELS[k][0]
		if not _kept.has(p) and ResourceLoader.exists(p) and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(p)
const BASE := {"hare": 0.45, "goat": 0.9, "kid": 0.9, "tusker": 1.0, "musk_goat": 1.0, "red_ibex": 0.95, "saiga": 0.7,
	"sand_hare": 0.45, "white_fox": 0.5, "steppe_wolf": 0.85, "rime_lynx": 0.85, "dune_cat": 0.7, "wild_horse": 1.15,
	"pale_hare": 0.45, "lens_stalker": 0.8, "shelter_goat": 0.9, "shelter_dog": 0.7, "grey_crab": 0.6, "glass_beetle": 0.6}   ## the kind's size its body's metres are measured at
## Where shots land on a real body, measured from its skinned rest pose (tools/probe_beastfit.gd), in metres at
## the kind's base size, head ahead (+Z): ["capsule", radius, length, centre] lies along the body;
## ["sphere", radius, centre]; ["box", size, centre]. Kept clear of the ground so it doesn't catch on it.
const HITS := {
	"goat": [["capsule", 0.31, 1.22, Vector3(0, 0.77, -0.17)], ["sphere", 0.22, Vector3(0, 0.98, 0.66)],
		["box", Vector3(0.4, 0.32, 0.95), Vector3(0, 0.28, -0.17)]],
}


## Its shapes are kept clear of the ground (they would catch on it), so alone they would let it down only as far
## as its belly, its legs sunk to the knee: a small round under its middle stands it on its feet instead.
func _foot() -> void:
	var low := INF
	for c in get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape:
			var ab: AABB = (c as CollisionShape3D).transform * (c as CollisionShape3D).shape.get_debug_mesh().get_aabb()
			low = minf(low, ab.position.y)
	if low == INF or low < 0.02:
		return
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = low * 0.5 + 0.005
	cs.shape = sp
	cs.position.y = sp.radius
	cs.name = "Foot"
	add_child(cs)


## The kind whose shot-shapes it takes (a kid is a small goat).
func _hk() -> String:
	return "goat" if kind == "kid" else str(spec.get("like", kind))


func _fit_hits(k: float) -> void:
	_hit_k = k
	for h in HITS[_hk()]:
		var cs := CollisionShape3D.new()
		match h[0]:
			"capsule":
				var c := CapsuleShape3D.new()
				c.radius = float(h[1]) * k
				c.height = float(h[2]) * k
				cs.shape = c
				cs.rotation.x = PI / 2
				cs.position = h[3] * k
			"sphere":
				var sp := SphereShape3D.new()
				sp.radius = float(h[1]) * k
				cs.shape = sp
				cs.position = h[2] * k
			"box":
				var bx := BoxShape3D.new()
				bx.size = h[1] * k
				cs.shape = bx
				cs.position = h[2] * k
		add_child(cs)
var _anim: AnimationPlayer
var _clips := {}    ## the body's own gaits by name, when it has more than one
var _gait := ""
var _bob := 0.0
var _skel: Skeleton3D
var _stepper: Stepper   ## the legs of a body whose clip has no walk, stepping to its pace (opt "steps")
## The beasts drawn in code (SculptBeast), by kind: [form, its size at the kind's BASE size]
const FORMS := {"rime_lynx": "klynx", "dune_cat": "kdune", "lens_stalker": "klens", "white_fox": "kfox", "steppe_wolf": "kwolf",
	"shelter_dog": "kdog", "goat": "kgoat", "kid": "kkid", "musk_goat": "kmusk", "red_ibex": "kibex", "saiga": "ksaiga",
	"shelter_goat": "kshgoat", "wild_horse": "hwild", "tusker": "ktusk", "hare": "khare", "sand_hare": "ksand", "pale_hare": "kpale",
	"grey_crab": "kcrab", "glass_beetle": "kbeetle"}
var _form: SculptForm
var _bite_t := 0.0


## A real body where there is one: sized, set on its feet, a little greyed by the waste, its gait by its pace.
func _build_real() -> bool:
	if not MODELS.has(kind) or not ResourceLoader.exists(MODELS[kind][0]):
		return false
	var spec_m: Array = MODELS[kind]
	if not _kept.has(spec_m[0]):
		# Kept for the session: load() alone let a kind's model go with its last beast, and every new herd
		# of it read the model from disk again (70-235 ms a herd). Read ahead by prefetch_all when it can be.
		var r: Resource = null
		if ResourceLoader.load_threaded_get_status(spec_m[0]) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			r = ResourceLoader.load_threaded_get(spec_m[0])
		_kept[spec_m[0]] = r if r else load(spec_m[0])
	var m: Node3D = (_kept[spec_m[0]] as PackedScene).instantiate()
	if not _bounds.has(kind):
		var skinned := not m.find_children("*", "Skeleton3D", true, false).is_empty()
		var bb := AABB()
		if skinned:
			bb = LesserSpeeb._skinned_bounds(m)
		else:
			var first := true
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				var a: AABB = WTrees._chain(mi, m) * (mi as MeshInstance3D).get_aabb()
				bb = a if first else bb.merge(a)
				first = false
		_bounds[kind] = bb
	var turn := Basis(Vector3.UP, float(spec_m[3]) if spec_m.size() > 3 else 0.0)
	var b: AABB = Transform3D(turn, Vector3.ZERO) * (_bounds[kind] as AABB)
	var want: float = float(spec_m[1]) * (float(spec.size) / float(BASE[kind]))
	var k := want / maxf(b.size.z if spec_m[2] == "long" else b.size.y, 0.001)
	var c := b.get_center()
	m.transform = Transform3D(turn.scaled(Vector3.ONE * k), Vector3(-c.x * k, -b.position.y * k, -c.z * k))
	_clips = spec_m[4] if spec_m.size() > 4 else {}
	var opt: Dictionary = spec_m[6] if spec_m.size() > 6 else {}
	_body.add_child(m)
	for h in opt.get("hide", []):
		for hn in m.find_children(str(h), "Node3D", true, false):
			hn.queue_free()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mm.mesh == null:
			continue
		for si in mm.mesh.get_surface_count():
			var sm := mm.mesh.surface_get_material(si)
			if spec_m.size() > 5 and spec_m[5] == "fur":
				mm.set_surface_override_material(si, _fur_mat())
				continue
			if opt.has("horse_coat") and sm is StandardMaterial3D and sm.resource_name == str(opt.horse_coat[0]):
				# A coat of its own colour in place of the model's markings, keeping the hair's lie
				var hc := (sm as StandardMaterial3D).duplicate() as StandardMaterial3D
				hc.albedo_texture = null
				hc.albedo_color = opt.horse_coat[1]
				mm.set_surface_override_material(si, hc)
				continue
			if sm is StandardMaterial3D:
				var t := (sm as StandardMaterial3D).duplicate() as StandardMaterial3D
				t.albedo_color = t.albedo_color * Color(1, 1, 1).lerp(Color(spec.color).lightened(0.35), 0.35)
				mm.set_surface_override_material(si, t)
	var aps := m.find_children("*", "AnimationPlayer", true, false)
	_die_clip = str(opt.get("die", ""))
	if not aps.is_empty():
		_anim = aps[0]
		var names := _anim.get_animation_list()
		for cn in _clips.values():
			if _anim.has_animation(cn):
				_anim.get_animation(cn).loop_mode = Animation.LOOP_LINEAR
		var first: String = str(_clips.get("idle", names[0] if not names.is_empty() else ""))
		if first != "" and _anim.has_animation(first):
			_anim.get_animation(first).loop_mode = Animation.LOOP_LINEAR
			_anim.play(first)
			_gait = first
			_anim.seek(randf(), true)
	var sks := m.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		_skel = sks[0]
		if opt.get("steps", false):
			_stepper = Stepper.new()
			_skel.add_child(_stepper)
			_stepper.face = self   # it faces +Z, as the beast does (its turn is none)
			if not _stepper.find_legs():
				_stepper.queue_free()
				_stepper = null
	return true


static var _fur: ShaderMaterial
var _die_clip := ""                 ## a body with its own fall (the horse's)


static var _glass: StandardMaterial3D

## The glass-back beetle's shell: clear glass with a little of the fog's light held in it.
static func _glass_mat() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.78, 0.9, 0.98, 0.55)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.metallic = 0.3
		_glass.roughness = 0.06
		_glass.emission_enabled = true
		_glass.emission = Color(0.55, 0.75, 0.9)
		_glass.emission_energy_multiplier = 0.25
	return _glass


## A coat for a body that came without one (see boar_fur.gdshader).
static func _fur_mat() -> ShaderMaterial:
	if _fur == null:
		_fur = ShaderMaterial.new()
		_fur.shader = load("res://world/boar_fur.gdshader")
		for k in [["bristle", 0.35, FastNoiseLite.TYPE_CELLULAR], ["patch", 0.02, FastNoiseLite.TYPE_SIMPLEX_SMOOTH]]:
			var nt := NoiseTexture2D.new()
			var fn := FastNoiseLite.new()
			fn.noise_type = k[2]
			fn.frequency = k[1]
			nt.noise = fn
			nt.seamless = true
			nt.width = 256
			nt.height = 256
			nt.generate_mipmaps = true
			_fur.set_shader_parameter(k[0], nt)
	return _fur


## Plain shapes: a body, a head, legs, and what marks the kind.
func _build() -> void:
	var s: float = spec.size
	var fur := _mat(spec.color)
	var dark := _mat(Color(spec.color).darkened(0.5))
	_body = Node3D.new()
	add_child(_body)
	if FORMS.has(kind) and SculptForm.ready_for(FORMS[kind]):
		# drawn in code: its own bones, skin and coat; its feet find the ground
		_form = SculptForm.new()
		_body.add_child(_form)
		_form.setup(FORMS[kind], s / float(BASE[kind]))
		_form.ground_at = func(x: float, z: float) -> float:
			var tr = w.get("terrain") if w else null
			var gy: float = float(tr.height_at(x, z)) if tr != null and tr.has_method("height_at") else global_position.y
			return gy if absf(gy - global_position.y) < 20.0 else global_position.y
		if kind == "glass_beetle":
			SculptBeast.glass_dome(_form, _glass_mat())
		if not HITS.has(_hk()):
			SculptForm.fit_hits(self, _form)   # shots land on its head and trunk, not only the post through its middle
		return
	if _build_real():
		return
	match kind:
		"fowl":
			if w.flock:
				_body.add_child(w.flock.make_bird("hen", id))
		"hare":
			_box(Vector3(0.32, 0.3, 0.55), Vector3(0, 0.32, 0), fur)
			_box(Vector3(0.22, 0.22, 0.24), Vector3(0, 0.46, 0.32), fur)
			for x in [-0.05, 0.05]:
				var ear := _box(Vector3(0.05, 0.28, 0.08), Vector3(x, 0.68, 0.28), fur)
				ear.rotation.x = -0.3
			_box(Vector3(0.1, 0.1, 0.1), Vector3(0, 0.36, -0.3), _mat(Color(0.85, 0.82, 0.76)))
			for z in [0.18, -0.18]:
				for x in [-0.1, 0.1]:
					_legs.append(_box(Vector3(0.07, 0.2, 0.09), Vector3(x, 0.1, z), dark))
		"goat", "kid":
			_box(Vector3(0.5, 0.45, 1.0) * s, Vector3(0, 0.85, 0) * s, fur)
			var head := _box(Vector3(0.28, 0.3, 0.42) * s, Vector3(0, 1.18, 0.58) * s, fur)
			head.rotation.x = 0.4
			for x in [-0.1, 0.1]:
				var horn := _box(Vector3(0.06, 0.06, 0.4) * s, Vector3(x, 1.42, 0.42) * s, _mat(Color(0.82, 0.78, 0.68)))
				horn.rotation.x = 0.9
			for z in [0.36, -0.36]:
				for x in [-0.18, 0.18]:
					_legs.append(_box(Vector3(0.1, 0.62, 0.1) * s, Vector3(x, 0.31, z) * s, dark))
		"glass_beetle":
			# A low dark body under a dome of grown glass, with the fog's light in it; six short legs
			_box(Vector3(0.5, 0.16, 0.72) * s, Vector3(0, 0.2, 0) * s, dark)
			var shell := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.36 * s
			sm.height = 0.36 * s
			sm.is_hemisphere = true
			shell.mesh = sm
			shell.material_override = _glass_mat()
			shell.scale = Vector3(1.0, 1.1, 1.3)
			shell.position = Vector3(0, 0.25, -0.02) * s
			_body.add_child(shell)
			_box(Vector3(0.24, 0.13, 0.16) * s, Vector3(0, 0.21, 0.44) * s, dark)
			for x in [-0.07, 0.07]:
				var ant := _box(Vector3(0.02, 0.02, 0.22) * s, Vector3(x, 0.26, 0.58) * s, dark)
				ant.rotation.x = -0.5
			for z in [0.22, 0.0, -0.22]:
				for x in [-0.3, 0.3]:
					_legs.append(_box(Vector3(0.05, 0.2, 0.05) * s, Vector3(x, 0.1, z) * s, dark))
		"grey_crab":
			# A flat grey shell, two claws held up before it, eyes on stalks, four legs a side
			var shellc := _mat(Color(spec.color))
			_box(Vector3(0.72, 0.2, 0.52) * s, Vector3(0, 0.28, 0) * s, shellc)
			_box(Vector3(0.56, 0.08, 0.4) * s, Vector3(0, 0.41, 0) * s, _mat(Color(spec.color).lightened(0.15)))
			var claw_m := _mat(Color(0.62, 0.4, 0.32))
			for x in [-0.32, 0.32]:
				var arm := _box(Vector3(0.08, 0.08, 0.2) * s, Vector3(x, 0.3, 0.3) * s, shellc)
				arm.rotation.y = -signf(x) * 0.4
				_box(Vector3(0.16, 0.12, 0.22) * s, Vector3(x * 1.15, 0.34, 0.44) * s, claw_m)
				_box(Vector3(0.03, 0.12, 0.03) * s, Vector3(x * 0.3, 0.46, 0.22) * s, dark)
				_box(Vector3(0.05, 0.05, 0.05) * s, Vector3(x * 0.3, 0.54, 0.22) * s, _mat(Color(0.08, 0.08, 0.08)))
			for z in [0.14, 0.04, -0.06, -0.16]:
				for x in [-0.42, 0.42]:
					var lg := _box(Vector3(0.22, 0.04, 0.04) * s, Vector3(x, 0.2, z) * s, shellc)
					lg.rotation.z = signf(x) * -0.6
					_legs.append(lg)
		"tusker":
			_box(Vector3(0.75, 0.7, 1.3) * s, Vector3(0, 0.75, 0) * s, fur)
			_box(Vector3(0.5, 0.45, 0.45) * s, Vector3(0, 0.75, 0.82) * s, fur)
			_box(Vector3(0.28, 0.22, 0.12) * s, Vector3(0, 0.66, 1.08) * s, dark)
			for x in [-0.18, 0.18]:
				var tusk := _box(Vector3(0.05, 0.05, 0.3) * s, Vector3(x, 0.62, 1.12) * s, _mat(Color(0.9, 0.88, 0.8)))
				tusk.rotation.x = -0.6
			_box(Vector3(0.12, 0.25, 0.9) * s, Vector3(0, 1.15, 0.05) * s, dark)
			for z in [0.45, -0.45]:
				for x in [-0.25, 0.25]:
					_legs.append(_box(Vector3(0.14, 0.42, 0.14) * s, Vector3(x, 0.21, z) * s, dark))


func is_alive() -> bool:
	return _alive


## Struck by a pilgrim. Here only the host's beast takes the harm; others ask the host.
func hurt(amount: float, dir: Vector3) -> bool:
	if not _alive:
		return false
	var ways: Array = LesserSpeeb.harm_ways.get(self, [])
	if not Net.dedicated:
		for wy in ways.slice(0, 2):
			Stain.wound(self, wy[0], -(wy[1] as Vector3), Color(0.27, 0.012, 0.01), 0.3)
		if _form:
			# the part the round met jerks the way it went (WoundPose.struck)
			var k := clampf(amount / (20.0 + float(spec.hp) * 0.15), 0.15, 1.0)
			for wy in ways.slice(0, 3):
				WoundPose.struck(_form, wy[0], wy[1], k)
			if ways.is_empty() and dir.length() > 0.01:
				WoundPose.struck(_form, global_position + Vector3.UP * float(spec.size) * 0.5 - dir.normalized() * 0.2, dir.normalized(), k)
	if not Net.authority():
		w.shared("_rq_beast_hit", [id, amount, Net.me(), LesserSpeeb.ways_to(self, ways), LesserSpeeb.harm_pierce])
		_flash()
		return true
	take(amount, Net.me(), ways, LesserSpeeb.harm_pierce)
	return true


func take(amount: float, by: int, ways: Array = [], pierce := 1.0) -> void:
	if not _alive:
		return
	_hunter = by
	var torn := _inside(ways, amount, pierce)
	hp -= torn
	if body and Anatomy.on_wound.is_valid():
		Anatomy.on_wound.call(self, body.report(LesserSpeeb.harm_kind, amount, torn, hp / maxf(float(spec.hp), 1.0)))
	if body and body.dead:
		hp = 0.0
		cns_drop = body.nerve
	_flash()
	if spec.has("bite"):
		_rage = 8.0
	else:
		if _flee <= 0.0 and w:
			var shooter: Node3D = w.nearest_target(global_position)
			if shooter:
				_call_herd(shooter.global_position)   # the shot sends its herd running too
		_flee = 8.0
		_away_from = Vector3.INF
	if hp <= 0.0:
		w.beast_died(self, by)


var _hunter := 0   ## who struck it last: the kill is theirs, however far it runs


## What the shots' ways through it meet (as LesserSpeeb._inside). What tears its trunk is handed back.
func _inside(ways: Array, amount: float, pierce: float) -> float:
	if ways.is_empty():
		return amount
	if body == null:
		body = Anatomy.Body.new("")
	_shots += 1
	var fr := Anatomy.frame_of(self)
	_limbs = fr.limbs.map(func(l): return l.leg)
	body.legs = maxi(1, _limbs.count(true))
	var all := 0.0
	for wy in ways:
		all += float(wy[3])
	var left := 0.0
	for wy in ways:
		var part := amount * float(wy[3]) / maxf(all, 0.001)
		var deep := float(wy[2])
		var open: bool = pierce < 0.8 and randf() < 0.65
		if kind == "tusker" and pierce < 0.8:
			deep *= 0.35   # the shield of gristle over its shoulders turns a soft round
		var p := Anatomy.path(fr, body.plan, wy[0], wy[1], deep, (0.016 if open else 0.006) * clampf(float(spec.size), 0.4, 1.0), clampf(float(spec.size), 0.3, 2.0))
		p.deep = deep
		p.harm = part
		body.met.append(p)
		_wound_sounds().struck(p, wy[0])
		if not body.take(p, part / maxf(float(spec.hp), 1.0), 2.0 if open else 1.0, _is_leg) and not p.head and not p.neck:
			var whole := maxf(float(spec.hp), 1.0)
			left += part if float(spec.size) < 0.4 else body.torn(part / whole) * whole   # (a hare is torn apart by any)
		if _shots <= 2 and p.organs.any(func(o): return o in ["heart", "lung", "brain", "upper cord", "vessel"]):
			clean = true
	_tell()
	return left


func _is_leg(i: int) -> bool:
	return i < _limbs.size() and bool(_limbs[i])


## Where its parts are, when it has no drawn form to ask (Anatomy.frame_of): by its shot-shapes, the trunk first.
func anat_frame() -> Dictionary:
	var trunk := []
	var head := Vector3.ZERO
	for h in HITS.get(_hk(), []):
		if h[0] == "capsule" and trunk.is_empty():
			trunk = h
		elif h[0] == "sphere" and head == Vector3.ZERO:
			head = h[2]
	var k := _hit_k
	if trunk.is_empty():
		trunk = ["capsule", 0.26, 1.1, Vector3(0, 0.66, 0)]
		head = Vector3(0, 0.86, 0.74)
		k = float(spec.size)
	var half := maxf(float(trunk[2]) * 0.5 - float(trunk[1]) * 0.6, 0.05)
	var c: Vector3 = trunk[3]
	if head == Vector3.ZERO:
		head = c + Vector3(0, float(trunk[1]) * 0.8, half + float(trunk[1]))
	var t := global_transform * Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO)
	var limbs := []
	for z in [half * 0.9, -half * 0.9]:
		for x in [-1.0, 1.0]:
			var a: Vector3 = t * (c + Vector3(x * float(trunk[1]) * 0.55, -float(trunk[1]) * 0.5, z))
			var foot := Vector3(a.x, global_position.y, a.z)
			limbs.append({"at": [a, a.lerp(foot, 0.5), foot, foot], "r": float(trunk[1]) * 0.28 * k, "leg": true})
	return Anatomy._frame(t * (c - Vector3(0, 0, half)), t * (c + Vector3(0, 0, half)), t * head, global_basis.z.normalized(), limbs)


func _wound_sounds() -> WoundSounds:
	if _wsnd == null:
		_wsnd = WoundSounds.new(self, w, Anatomy.plan_of(""), float(spec.size), false)
	return _wsnd


## [leg, back, arm, weak, down, how fast it bleeds, its tone] of what it is told as, for WoundSounds.
func _heard_as(t: Array) -> Array:
	return [t[0], t[2], t[3], t[1], false, t[4], t[5]] if t.size() >= 6 else []


## How it carries its wounds, reckoned again when they change, and told to the rest (net_told).
func _tell() -> void:
	_wound_t = 0.5
	var c: Array = body.pose(_is_leg)
	_pace_k = body.pace(c, _is_leg)
	net_told([c[0], c[3], c[1], c[2], snappedf(body.rate(), 0.0005), body.tone])


func net_told(t: Array) -> void:
	if t.size() < 6 or t == _told:
		return
	if _told.is_empty() or t.slice(0, 4) != _told.slice(0, 4):
		wound_pose(float(t[0]), float(t[1]), float(t[2]), float(t[3]))
	if not Net.authority():
		_wound_sounds().told(_heard_as(_told), _heard_as(t))
	_told = t


## Its wounds go on, and it leaves its trail. It runs while it can, and lies down where it can no more.
func _wounds_tick(delta: float, moving: float) -> void:
	if Net.authority() and body != null and body.wounded():
		body.tick(delta, moving > 2.0)
		_wound_t -= delta
		if _wound_t <= 0.0:
			_tell()
		if body.dead or body.faint:
			hp = 0.0
			w.beast_died(self, _hunter)
			return
		if body.rate() > 0.002 and not spec.has("bite"):
			_flee = maxf(_flee, 2.0)   # hurt within, it goes on running
	if _told.is_empty() or float(_told[4]) <= 0.0 or Net.dedicated or w.player == null or global_position.distance_squared_to(w.player.global_position) > 14400.0:
		return
	_wound_sounds().tick(delta, _heard_as(_told))
	_drip -= delta
	if _drip <= 0.0:
		var rate := float(_told[4])
		_drip = clampf(0.0012 / rate, 0.1, 1.6) * randf_range(0.7, 1.3)
		Stain.drip(w, global_position + Vector3(randf_range(-0.1, 0.1), 0.2, randf_range(-0.1, 0.1)), Anatomy.colour(Color(0.27, 0.012, 0.01), str(_told[5])), clampf(0.06 + rate * 7.0, 0.07, 0.3))


func _flash() -> void:
	_label.modulate.a = 1.0
	if _flash_tw:
		_flash_tw.kill()
	var tw := create_tween()
	_flash_tw = tw
	tw.tween_property(_body, "scale", Vector3(1.15, 0.85, 1.15), 0.06)
	tw.tween_property(_body, "scale", Vector3.ONE, 0.12)


func die() -> void:
	_alive = false
	collision_layer = 0
	if _form:
		_form.dead = true   # it holds its last pose as it rolls over, drawn as itself near or far
	if not Net.dedicated and (cns_drop or _form or _skel):
		if cns_drop and not Net.authority():
			w.sfx("skull_hit", 0, global_position)
		WoundSounds.drop(w, self, float(spec.size))
		_drop_limp()
		return
	# A body made with its own fall (the tusker's, to one side or the other) plays it; the rest stop where they
	# were, buckle and roll onto their side, a last kick, and lie still to be butchered
	var side := 1.0 if randf() < 0.5 else -1.0
	var own := ""
	if _anim:
		for c in ([_die_clip] if _die_clip != "" else []) + (["Arm_Boar|Death_L", "Arm_Boar|Death_R"] if side > 0.0 else ["Arm_Boar|Death_R", "Arm_Boar|Death_L"]):
			if _anim.has_animation(c):
				own = c
				break
	if own != "":
		_anim.get_animation(own).loop_mode = Animation.LOOP_NONE
		_anim.speed_scale = 1.0
		_anim.play(own, 0.12)
		var tw0 := create_tween()
		tw0.tween_interval(20.0)
		tw0.tween_callback(queue_free)
		return
	if _anim:
		_anim.pause()
	if _stepper:
		_stepper.active = false
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 0.08, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:z", side * PI / 2, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:z", side * PI * 0.47, 0.12).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "rotation:z", side * PI / 2, 0.2).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(20.0)
	tw.tween_callback(queue_free)


## Slain: it goes down as it stands, by its joints, at gravity's pace. One with no bones, or one
## of too many falling, or far off, rolls onto its side in the time gravity takes.
func _drop_limp() -> void:
	if _flash_tw:
		_flash_tw.kill()
		_body.scale = Vector3.ONE
	if _anim:
		_anim.pause()
	if _stepper:
		_stepper.active = false
	var g := _ground_fn()
	_limp = Limp.start(_form.skel if _form else _skel, {"form": _form, "ground": g, "vel": velocity if Net.authority() else (_net_to - global_position).limit_length(4.0)})
	var tw := create_tween()
	if _limp == null:
		var tall := 0.9 * float(spec.size)
		var secs := sqrt(2.0 * tall / Limp.G)
		var side := 1.0 if id % 2 == 0 else -1.0
		var over := global_position - global_basis.x * side * tall
		var lean := atan2(float(g.call(over.x, over.z)) - float(g.call(global_position.x, global_position.z)), tall)
		tw.tween_property(self, "rotation:z", side * (PI * 0.5 - lean), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(self, "position:y", position.y + 0.14 * float(spec.size), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(20.0)
	tw.tween_callback(queue_free)


## (x, z) -> the land's height there, or the plane it stands on where the land is far off.
func _ground_fn() -> Callable:
	var tr = w.get("terrain") if w else null
	var y := global_position.y
	if tr != null and tr.has_method("height_at") and absf(float(tr.height_at(global_position.x, global_position.z)) - y) < 1.0:
		return tr.height_at
	return func(_x: float, _z: float) -> float: return y


## How it carries its wounds, each 0..1: leg, a limp (1: the leg dragged); weak, its head low, swaying; back, its
## hindquarters gone; arm, a foreleg's limp. The pose only.
func wound_pose(leg: float, weak: float, back := 0.0, arm := 0.0) -> void:
	_wound = Vector4(clampf(leg, 0.0, 1.0), clampf(back, 0.0, 1.0), clampf(arm, 0.0, 1.0), clampf(weak, 0.0, 1.0))
	var side := -1.0 if id % 2 == 0 else 1.0
	if _form:
		_form.wound = _wound
		_form.wound_side = side
	elif _alive:
		WoundPose.carry(_body, Transform3D.IDENTITY, _wound, side, float(spec.size), _walked)


## Where the host last saw it; others glide toward it.
func net_set(p: Vector3, yaw: float) -> void:
	_net_to = p
	_net_yaw = yaw


## Far from every pilgrim and at its ease, a beast thinks, moves and is posed every third step (on as far
## each time, so it goes no slower): nobody sees a hare forty metres off think less often.
const FAR_LOD := 40.0
var _lod_n := 0
var _lod_dt := 0.0
var _lod_k := 1.0   ## how many steps this one stands for, for its slide


func _lod_every() -> int:
	if not _alive or _flee > 0.0 or _rage > 0.0 or not Net.authority() or w.player == null:
		return 1
	var p: Node3D = w.nearest_target(global_position)
	if p and global_position.distance_squared_to(p.global_position) < FAR_LOD * FAR_LOD:
		return 1
	return 3


func _physics_process(delta: float) -> void:
	_lod_n += 1
	_lod_dt += delta
	if _lod_n < (3 if _lod_far else 1):
		return
	var dt := _lod_dt
	_lod_k = float(_lod_n)
	_lod_n = 0
	_lod_dt = 0.0
	if WPerf.on:
		var t0 := Time.get_ticks_usec()
		_physics_tick(dt)
		WPerf.took_over("beast:" + str(kind), t0)
	else:
		_physics_tick(dt)
	var far := _lod_every() > 1
	if far != _lod_far:
		_lod_far = far
		if _anim:
			_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if far else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if _lod_far and _anim:
		_anim.advance(dt)


var _lod_far := false


func _physics_tick(delta: float) -> void:
	if not _alive:
		return
	var moving := 0.0
	if not Net.authority():
		var before := global_position
		global_position = global_position.lerp(_net_to, minf(1.0, delta * 6.0))
		rotation.y = lerp_angle(rotation.y, _net_yaw, minf(1.0, delta * 8.0))
		moving = (global_position - before).length() / maxf(delta, 0.001)
	else:
		moving = _think(delta)
	_wounds_tick(delta, moving)
	if not _alive:
		return
	# Legs stride with the pace
	_step += delta * clampf(moving, 0.0, 10.0) * 2.2
	if _form:
		_bite_t -= delta
		_form.pace = moving
		# (the bite is dealt as it begins: its strike is played from just before the blow, so the jaws close on the
		# wound and do not gather after it; the spring in is its gathering)
		_form.strike = lerpf(0.4, 0.999, clampf(1.0 - _bite_t / 0.6, 0.0, 1.0)) if _bite_t > 0.0 else -1.0
		_form.tick(delta)
	if _anim and not _clips.is_empty():
		# Its own gaits: standing, walking, trotting and running, each at the pace it was made for
		var g: String = _clips.idle if moving < 0.3 else (_clips.walk if moving < 2.5 else (_clips.trot if moving < 5.5 else _clips.run))
		if g != _gait and _anim.has_animation(g):
			_gait = g
			_anim.play(g, 0.25)
		# (each played as fast as its own steps go over the ground, measured from the clip: see Stride)
		_anim.speed_scale = 1.0 if moving < 0.3 else Stride.scale_for(_skel, _anim, g, moving, 0.6, 1.6)
	elif _stepper:
		# Its clip is a stand: its legs step by the Stepper, and the clip goes on at its own pace
		_stepper.pace = moving
		_anim.speed_scale = 1.0
	elif _anim:
		# Its own gait (the hare's hop) as fast as its steps go over the ground; all but still when it stands
		var own := Stride.of(_skel, _anim, _gait)
		_anim.speed_scale = clampf(moving / maxf(own if own > 0.05 else float(spec.walk), 0.1), 0.05, 3.0)
	elif MODELS.has(kind) and _body.get_child_count() == 1:
		# A body without bones bobs with its stride
		_bob += delta * clampf(moving, 0.0, 10.0) * 3.0
		_body.position.y = absf(sin(_bob)) * clampf(moving * 0.02, 0.0, 0.08)
		_body.rotation.x = sin(_bob * 2.0) * clampf(moving * 0.01, 0.0, 0.05)
	if _wound != Vector4.ZERO and _form == null:
		_walked += moving * delta
		WoundPose.carry(_body, Transform3D.IDENTITY, _wound, -1.0 if id % 2 == 0 else 1.0, float(spec.size), _walked)
	for i in _legs.size():
		var lg: MeshInstance3D = _legs[i]
		lg.rotation.x = sin(_step + (PI if i % 2 == 0 else 0.0) + (PI * 0.5 if i >= 2 else 0.0)) * clampf(moving * 0.12, 0.0, 0.7)
	if w.player:
		var near: bool = global_position.distance_to(w.player.global_position) < 14.0
		_label.modulate.a = move_toward(_label.modulate.a, 0.85 if near else 0.0, delta * 2.0)


## Whether a pilgrim comes in low (crouched): a wary bird lets them much nearer.
static func _low(p: Node) -> bool:
	var c = p.get("crouch_k")
	return c != null and float(c) > 0.5


## How a beast goes about it, by its nature (the overhaul's "beasts hunt or flee by nature"):
##   - one that hunts (a lynx, a dune cat, a wolf: "hunt") creeps in at a walk once it has you in reach of a
##     spring, springs, and after a bite breaks off and circles before it comes again; badly hurt, it runs;
##   - a tusker stands its ground and runs down what wounds it, as ever;
##   - one that is hunted runs from you, and its herd runs with it; the small ones jink as they go;
##   - and all of them go round what stands in their way when they run (WSteer: a look ahead a few times a second).
const STALK_K := 2.2      ## a hunter creeps in from this many times its spring's reach
const CIRCLE_FOR := [0.8, 1.7]   ## seconds a hunter keeps off after it bites
const HERD_CALL := 18.0   ## a beast that bolts sets those of its kind this near running with it
const STEER_EVERY := 0.3
## Phase 3 ("smarter foes and beasts"): hunters that come in a pack (the steppe wolves, the shelter dogs) hunt as
## one, and the hunted bolt at what they fear.
##   - a pack shares its prey: one that has you in reach calls the others near it on, and each takes its own side of
##     you as they creep in (the ring, as the forms share theirs: FoeTactics), so they come from all round;
##   - they take turns: while one springs, the others hold off at the edge of a spring and wait, unless they stand
##     behind you, where they spring as well; the last of a pack, hurt, gives the hunt up;
##   - a grazer bolts at a gunshot it hears (WBeast.startle, from Wasteland.noise: the shot's own reach, less by
##     half), and from a hunter that comes near it, and its herd bolts with it, all one way, fast at first.
const PACK_NEAR := 28.0      ## those of one kind of hunter this near each other hunt as one pack
const PACK_EVERY := 0.5      ## seconds between a hunter's looks at its pack
const HOLD_AT := 0.65        ## a packmate waiting its turn keeps off at this share of its spring's reach
const BOLT_K := 1.3          ## a grazer bolts this much faster than it runs, for its first BOLT_FOR seconds
const BOLT_FOR := 1.2
const HEARD_K := 0.5         ## a grazer bolts at a shot within this share of the reach the foes hear it at
const FEAR_EVERY := 0.6      ## seconds between a grazer's looks for a hunter near it
var _pack: Array = []        ## the others of its pack (hunters of its kind near it), looked at now and then
var _pack_t := 0.0
var _fear_t := 0.0
var _bolt := 0.0             ## seconds left of a bolt's first burst
var springing := false       ## (a hunter) running in to bite just now: its packmates wait their turn
var holding := false         ## (for the tests) a hunter of a pack waiting its turn at the edge
var _back_off := 0.0
var _away_from := Vector3.INF   ## where the herd's fright came from
var _zig_t := 0.0
var _zig := 1.0
var _steer_t := 0.0
var _steer := Vector3.ZERO
var stalking := false     ## (for the tests, and the pilgrim's ear: it makes no sound as it creeps)


func _think(delta: float) -> float:
	_flee -= delta
	_rage -= delta
	_bite_cd -= delta
	_back_off -= delta
	_bolt -= delta
	var p: Node3D = w.nearest_target(global_position)
	var want := Vector3.ZERO
	var speed: float = float(spec.speed) * _pace_k * (BOLT_K if _bolt > 0.0 else 1.0)
	stalking = false
	springing = false
	holding = false
	var hunter := spec.has("hunt")
	if hunter:
		_pack_tick(delta)
	elif float(spec.flee) > 0.0:
		_fear_tick(delta)
	if p:
		var to := p.global_position - global_position
		to.y = 0
		var d := to.length()
		var tn := to / maxf(d, 0.01)
		var reach := float(spec.get("hunt", 5.0))
		var placed := _pack_place(p) if hunter and not _pack.is_empty() else NAN
		if hunter and (hp < float(spec.hp) * 0.3 or (_pack_was > 0 and _pack.is_empty() and hp < float(spec.hp) * 0.6)):
			# Badly hurt, a hunter gives up the hunt and runs; so does the last of a pack, hurt, its pack fallen
			want = -tn * speed
			_rage = 0.0
		elif spec.has("bite") and _back_off > 0.0:
			# It has bitten: it breaks off and circles out of reach, then comes again (one of a pack circles back
			# round toward its own side of the prey)
			var round_v := tn.cross(Vector3.UP) * _zig
			if not is_nan(placed):
				var off := global_position - p.global_position
				var cur := atan2(off.z, off.x)
				round_v = Vector3(-sin(cur), 0, cos(cur)) * signf(angle_difference(cur, placed))
			want = (-tn * 0.55 + round_v).normalized() * speed * 0.75
		elif hunter and d < reach and d > 1.6 * spec.size + 1.2 and _rage <= 0.0 and _wait_turn(p, tn):
			# One of a pack, its turn not come: it keeps off at the edge of a spring, on its own side, and waits
			holding = true
			var off := global_position - p.global_position
			var cur := atan2(off.z, off.x)
			var ang := cur if is_nan(placed) else cur + clampf(angle_difference(cur, placed), -0.6, 0.6)
			var at := p.global_position + Vector3(cos(ang), 0, sin(ang)) * reach * HOLD_AT
			var to_at := at - global_position
			to_at.y = 0.0
			want = to_at.limit_length(1.0) * speed * 0.6 if to_at.length() > 0.5 else Vector3.ZERO
		elif spec.has("bite") and (_rage > 0.0 or d < reach):
			# A tusker stands its ground, and runs down what wounds it; a hunter springs
			want = tn * speed * 1.2
			springing = hunter
			if hunter and not _pack.is_empty():
				_call_pack(p)
			if d < 1.6 * spec.size + 0.4 and _bite_cd <= 0.0:
				_bite_cd = 1.4
				_bite_t = 0.6
				w.hurt_target(p, float(spec.bite), global_position, "bite")
				if hunter:
					_back_off = randf_range(CIRCLE_FOR[0], CIRCLE_FOR[1])
					_zig = 1.0 if randf() < 0.5 else -1.0
		elif hunter and (d < reach * STALK_K or _called > 0.0):
			# It has seen you: it creeps in, low and slow, until it is near enough to spring; one of a pack creeps
			# round to its own side of you as it comes, and calls the others on
			want = tn * float(spec.walk) * 1.4
			if not is_nan(placed):
				var off := global_position - p.global_position
				var cur := atan2(off.z, off.x)
				var ang := cur + clampf(angle_difference(cur, placed), -0.5, 0.5)
				var at := p.global_position + Vector3(cos(ang), 0, sin(ang)) * maxf(reach * 0.8, d - 2.0)
				var to_at := at - global_position
				to_at.y = 0.0
				want = to_at.normalized() * float(spec.walk) * (1.4 if absf(angle_difference(cur, placed)) < 0.5 else 2.6)
			stalking = true
			if d < reach * STALK_K and not _pack.is_empty():
				_call_pack(p)
		elif float(spec.flee) > 0.0 and (d < (float(spec.wary) if spec.has("wary") and _low(p) else float(spec.flee)) or _flee > 0.0):
			var from: Vector3 = _away_from if _flee > 0.0 and _away_from != Vector3.INF else p.global_position
			var off := global_position - from
			off.y = 0.0
			var away := off.normalized() if off.length() > 0.1 else -tn
			if float(spec.size) < 0.6:
				# The small ones jink as they run
				_zig_t -= delta
				if _zig_t <= 0.0:
					_zig_t = randf_range(0.35, 0.8)
					_zig = -_zig
				away = (away + away.cross(Vector3.UP) * _zig * 0.6).normalized()
			want = away * speed
			if _flee <= 0.0:
				_flee = 3.0
				_bolt = BOLT_FOR
				_away_from = p.global_position
				_call_herd(p.global_position)
	if want == Vector3.ZERO and _flee > 0.0 and _away_from != Vector3.INF and float(spec.flee) > 0.0:
		# Bolting from a shot or a hunter with no pilgrim near: away from where the fright came from
		var off := global_position - _away_from
		off.y = 0.0
		if off.length() > 0.1:
			want = off.normalized() * speed
	if want == Vector3.ZERO and is_instance_valid(mother) and mother.is_alive():
		# A kid trots after its mother when she strays more than a few steps
		var tm := mother.global_position - global_position
		tm.y = 0
		if tm.length() > 3.0:
			want = tm.normalized() * minf(speed, float(spec.walk) + tm.length() * 0.5)
	if want == Vector3.ZERO:
		_wander_t -= delta
		if _wander_t <= 0.0:
			_wander_t = randf_range(2.0, 6.0)
			_wander = Vector3.ZERO if randf() < 0.4 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * float(spec.walk)
		want = _wander
	want = _go_round(want, delta)
	velocity.x = lerpf(velocity.x, want.x, minf(1.0, delta * 6.0))
	velocity.z = lerpf(velocity.z, want.z, minf(1.0, delta * 6.0))
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5
	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.z), minf(1.0, delta * 8.0))
	velocity *= _lod_k   # standing for several steps, it goes as far as they would have
	if WPerf.on:
		var t0 := Time.get_ticks_usec()
		move_and_slide()
		WPerf.took_over("beast_slide", t0, 10.0)
	else:
		move_and_slide()
	velocity /= _lod_k
	return flat.length()


## A loud thing heard (a shot, a blast): a grazer near enough bolts from it, and its herd with it. A hunter or a
## tusker pays it no mind. Called on the host for every beast (Wasteland.noise).
func startle(at: Vector3, radius: float) -> void:
	if not _alive or spec.has("bite") or float(spec.flee) <= 0.0:
		return
	if global_position.distance_to(at) > radius * HEARD_K:
		return
	if _flee <= 0.0:
		_bolt = BOLT_FOR
		_call_herd(at)
	_flee = maxf(_flee, 4.0)
	_away_from = at


## A grazer looks about it now and then for a hunter coming near (a wolf, a lynx, a dog: not a pilgrim, which it
## meets by its own "flee" reach), and bolts from it with its herd.
func _fear_tick(delta: float) -> void:
	_fear_t -= delta
	if _fear_t > 0.0:
		return
	_fear_t = FEAR_EVERY * randf_range(0.8, 1.2)
	var reach := float(spec.flee)
	for b in w.beasts.values():
		if b == self or not is_instance_valid(b) or not b.is_alive() or not b.spec.has("hunt"):
			continue
		if b.global_position.distance_to(global_position) < reach:
			if _flee <= 0.0:
				_bolt = BOLT_FOR
				_call_herd(b.global_position)
			_flee = maxf(_flee, 3.0)
			_away_from = b.global_position
			return


var _called := 0.0     ## seconds left of a packmate's call to the hunt
var _pack_was := 0     ## how many its pack was at most (so the last of one knows it)

## Its pack: the living hunters of its own kind near it, looked at now and then.
func _pack_tick(delta: float) -> void:
	_called -= delta
	_pack_t -= delta
	if _pack_t > 0.0:
		_pack = _pack.filter(func(b): return is_instance_valid(b) and b.is_alive())
		return
	_pack_t = PACK_EVERY * randf_range(0.8, 1.2)
	_pack.clear()
	for b in w.beasts.values():
		if b != self and is_instance_valid(b) and b.is_alive() and b.kind == kind and b.global_position.distance_to(global_position) < PACK_NEAR:
			_pack.append(b)
	_pack_was = maxi(_pack_was, _pack.size())


## One of a pack has its prey in reach: those near it that are not yet on the hunt come on.
func _call_pack(p: Node3D) -> void:
	for b in _pack:
		if is_instance_valid(b) and b._called <= 0.0 and b.global_position.distance_to(p.global_position) > float(b.spec.get("hunt", 5.0)) * STALK_K:
			b._called = 6.0


## Its own side of its prey: its pack and itself, in the order they stand about the prey, evenly round (as the forms
## share their ring, FoeTactics._share_ring), the ring turned to sit nearest where they stand. NAN when alone.
func _pack_place(p: Node3D) -> float:
	var all := [self]
	all.append_array(_pack)
	var angs := []
	for b in all:
		if not is_instance_valid(b):
			continue
		var off: Vector3 = b.global_position - p.global_position
		angs.append([atan2(off.z, off.x), b])
	var n := angs.size()
	if n < 2:
		return NAN
	angs.sort_custom(func(a, b): return a[0] < b[0])
	var step := TAU / n
	var sx := 0.0
	var sz := 0.0
	var mine := 0
	for i in n:
		var a: float = angs[i][0] - i * step
		sx += cos(a)
		sz += sin(a)
		if angs[i][1] == self:
			mine = i
	return wrapf(atan2(sz, sx) + mine * step, -PI, PI)


## Whether one of a pack, in reach of a spring, waits its turn: another of its pack is springing just now, and this
## one stands where its prey can see it (a packmate behind its prey springs as well).
func _wait_turn(p: Node3D, tn: Vector3) -> bool:
	if _pack.is_empty():
		return false
	var other := false
	for b in _pack:
		if is_instance_valid(b) and b.springing and b.global_position.distance_to(p.global_position) < float(b.spec.get("hunt", 5.0)):
			other = true
			break
	if not other:
		return false
	return FoeTactics.facing(p).dot(-tn) > -0.2


## Its herd bolts with it: those of its own kind (or its kind's like) near it run from the same fright.
func _call_herd(from: Vector3) -> void:
	var mine: String = str(spec.get("like", kind))
	for b in w.beasts.values():
		if b == self or not is_instance_valid(b) or not b.is_alive() or b.spec.has("bite"):
			continue
		if str(b.spec.get("like", b.kind)) != mine and not (b.kind == "kid" and mine == "goat"):
			continue
		if b.global_position.distance_to(global_position) < HERD_CALL and b._flee <= 0.0:
			b._flee = 3.0
			b._bolt = BOLT_FOR
			b._away_from = from


## Round what stands ahead when it moves quickly (a wall, a wreck, a rock): the clear heading nearest the one
## it wants, found a few times a second and kept between looks (WSteer).
func _go_round(want: Vector3, delta: float) -> Vector3:
	var sp := Vector2(want.x, want.z).length()
	if sp < float(spec.walk) * 1.5 or w == null or w.get("terrain") == null:
		_steer = Vector3.ZERO
		return want
	_steer_t -= delta
	if _steer_t <= 0.0:
		_steer_t = STEER_EVERY
		var skip := [get_rid()]
		_steer = Vector3.ZERO
		if not WSteer.ahead_clear(w, global_position, want, skip):
			_steer = WSteer.detour(w, global_position, want, skip)
	if _steer != Vector3.ZERO:
		return _steer * sp
	return want
