class_name Figure
extends Node3D
## A human figure built from plain shapes, dressed by a "look": build, skin, face, hair, headwear,
## coat, dye, what is carried on the back and what hangs at the belt. Faces +Z. Used for the
## pilgrims of a fellowship, the people of the waste, and the appearance screen.

const OPTIONS := {
	"build": ["Slight", "Middling", "Broad"],
	"skin": ["Pale", "Fair", "Olive", "Tan", "Brown", "Deep brown"],
	"face": ["Clean-shaven", "Stubble", "Full beard", "Long beard", "Scarred", "Weathered"],
	"hair": ["Shorn", "Short", "Long", "Grey", "Bald"],
	"head": ["Bare", "Hood", "Wide-brim hat", "Wrapped cloth", "Iron helm", "Gas mask"],
	"coat": ["Pilgrim's robe", "Long coat", "Field jacket", "Duster", "Ragged cloak"],
	"dye": ["Ash grey", "Oxblood", "Moss", "Ochre", "Slate", "Umber", "Bone", "Black"],
	"pack": ["Nothing", "Satchel", "Pack frame", "Bedroll"],
	"trinket": ["Nothing", "Bandolier", "Prayer beads", "Lantern at the belt", "Bone charms"],
}
const LABELS := {"build": "Build", "skin": "Skin", "face": "Face", "hair": "Hair", "head": "Head", "coat": "Coat",
	"dye": "Dye", "pack": "On the back", "trinket": "At the belt"}
const ORDER := ["build", "skin", "face", "hair", "head", "coat", "dye", "pack", "trinket"]

const SKINS := [Color(0.93, 0.8, 0.72), Color(0.87, 0.7, 0.58), Color(0.74, 0.58, 0.44), Color(0.66, 0.48, 0.34), Color(0.48, 0.33, 0.23), Color(0.32, 0.22, 0.16)]
const DYES := [Color(0.36, 0.35, 0.34), Color(0.36, 0.12, 0.1), Color(0.22, 0.28, 0.18), Color(0.55, 0.42, 0.2), Color(0.26, 0.3, 0.34), Color(0.32, 0.23, 0.16), Color(0.72, 0.68, 0.6), Color(0.09, 0.09, 0.1)]
const HAIRS := [Color(0.12, 0.09, 0.07), Color(0.25, 0.17, 0.1), Color(0.42, 0.3, 0.18), Color(0.62, 0.6, 0.57)]

## What a piece is made of, for the code-drawn textures (scripts/figure.gdshader): carried in its mesh
const K_PLAIN := 0
const K_SKIN := 1
const K_CLOTH := 2
const K_LEATHER := 3
const K_HAIR := 4
const K_EYE := 5
const K_METAL := 6
const K_FELT := 7

const DEFAULT := {"build": 1, "skin": 1, "face": 1, "hair": 1, "head": 1, "coat": 0, "dye": 0, "pack": 1, "trinket": 0}

var look := DEFAULT.duplicate()
var walk := 0.0            ## the stride's phase; the owner advances it
const WALK_PER_M := 5.5      ## the stride's phase per metre walked, a step of about 0.57 m (the townsfolk's; 1.4 was a slow-motion glide)
## How far each leg swings (radians) so that the foot on the ground goes back under the body just as fast as the body
## goes on, and does not skate: over half a stride (PI of walk, PI / WALK_PER_M metres) it sweeps from SWING ahead to
## SWING behind, 2 HIP_Y sin(SWING). (It swung 0.55 before, and the feet slid back two thirds as far again as they
## were carried: a treadmill.)
const SWING := 0.3156   ## asin(PI / WALK_PER_M / (2 HIP_Y))
var stride := 0.0          ## 0 standing, 1 walking
var seated := false        ## astride a riding cat, legs either side of it
var sit := 0.0             ## 0 standing, 1 sat on the ground (a smoke break): the owner lowers the body by SIT_DROP
var arms_forward := true   ## holding something before them
var hold := false          ## both hands on a gun, at GRIP and FORE
var aim := 0.0             ## how far the gun is raised or lowered, in radians
var hands_at := []         ## where both hands go instead, in the figure's own frame ([left, right]): to a wound (see tend)
var _hands_k := 0.0
var _hands_was := []
var bends := false         ## legs that bend at the knee and ankle, so it may crouch (set before it is built: a friend's)
var crouch := 0.0          ## 0 standing, 1 crouched: the owner lowers and leans the body; the legs bend to keep the feet down
var ground: Node3D         ## crouched, the node whose level (y = 0) is the ground under the feet
var trod := 0.0            ## metres walked, for the crouched step (the owner adds to it)
var going := Vector2(0, 1) ## the way they walk, in their own frame (x to the side, y forward)
const CROUCH_DROP := 0.48  ## how far the hips come down crouched
const CROUCH_LEAN := 0.42  ## and how far the body leans forward over them, about the hips
## Sat on the ground: knees up, the thighs rising a little before the hips and the shins down to the feet, the
## hips this far down (legs that bend); legs that do not bend are put straight out ahead, the hips lower still
const SIT_DROP := 0.62
const SIT_DROP_STRAIGHT := 0.8
const SIT_THIGH := -2.0
const SIT_KNEE := 2.5
const HIP_Y := 0.92
const THIGH := 0.44        ## hip to knee
const SHIN := 0.38         ## knee to ankle; the ankle is 0.1 off the ground
const STEP := 0.42         ## a crouched step, heel to heel
const SHOULDER_Y := 1.45
const GRIP := Vector3(0.17, 1.2, 0.44)   ## where the near hand holds a gun, with the gun level
const FORE := Vector3(0.1, 1.19, 0.52)   ## where the far hand steadies it
var grip_at := GRIP   ## where the near hand holds the gun now held (set from the gun, see Companion)
var fore_at := FORE   ## and where the far hand goes on it
var hand_r: Node3D         ## where a held thing goes
var talk_t := 0.0          ## seconds left of moving the mouth, while words are spoken
var act := ""              ## what they are doing where they stand (an id of WDayBook.ACTS), or "" for nothing
var act_t := 0.0           ## how long they have been at it
var head_node: Node3D      ## the head: where a voice comes from (WVoices)
var _mouth: MeshInstance3D
var _talk_ph := 0.0
var _legs: Array = []
var _knees: Array = []
var _skirt: Node3D   ## (legs that bend) what hangs from the hips, coat tails and cloak, so it can gather up crouched
var _ankles: Array = []
var _arms: Array = []


## Gear of the waste worn over the look: goggles, a mask, a veil or scarf, a cloak, gloves (0 = none).
## Armour worn over the coat, each its own to see from 20 m (WArms.WEAR "look"): armour 1 bone mail, 2 scrap plate,
## 3 salt-crust plate, 4 obsidian plate, 5 far plate, 6 a weave vest, 7 a plated weave vest; helm 1 a weave helmet;
## hands 2 iron vambraces; shins 1 iron greaves.
const GEAR := {"eyes": 2, "ears": 5, "mask": 2, "neck": 3, "cloak": 3, "hands": 3, "armour": 8, "helm": 2, "shins": 2}


## The townsfolk's own dress, over the same look: a second colour at the cuffs, belt and collar,
## an apron or tabard for their work, and something of their trade in the hand (a kit model).
const TRIMS := [Color(0.0, 0.0, 0.0, 0.0), Color(0.62, 0.48, 0.22), Color(0.5, 0.16, 0.12), Color(0.25, 0.36, 0.3),
	Color(0.7, 0.66, 0.58), Color(0.3, 0.34, 0.45), Color(0.45, 0.3, 0.42), Color(0.75, 0.55, 0.3)]
const APRONS := 4   ## none, leather apron, cloth apron, tabard
const HELD := [[], ["grave", "lantern-candle", 1.3], ["food", "bag", 1.3], ["food", "mug", 0.9], ["food", "fish", 1.3],
	["food", "loaf", 0.9], ["furn", "books", 0.25], ["food", "bottle-oil", 1.1], ["grave", "shovel-dirt", 1.4],
	["food", "pot", 0.9], ["grave", "candle", 1.6], ["food", "bowl", 0.9], ["grave", "lantern-glass", 1.3], ["food", "frying-pan", 0.7]]
const DRESS := {"trim": 8, "apron": 4, "held": 14}
## When each of HELD is in the hand, and put away otherwise (Stefan: nothing held that is not being used):
## carry, on the way somewhere or at the carry act (a bag, a loaf, books, the shovel); light, after dark (a lantern,
## a candle); work, only at the carry act (the kitchen's mug, pot, bowl and pan, taken to the pans or the table).
const HELD_USE := ["", "light", "carry", "work", "carry", "carry", "carry", "carry", "carry", "work", "light", "work", "light", "work"]
static var dark := false   ## after dusk, before dawn: a lantern is wanted (the world sets it each frame)

## What each town's people work with: [aprons], [held things], [dyes]; a town's people favour its own.
const TOWN_DRESS := {
	"cinderwick": [[0, 0, 1, 2], [2, 8, 3], [0, 3, 5]],
	"lanternwell": [[0, 2], [1, 7, 12], [3, 5, 7]],
	"hesk": [[0, 2, 2], [2, 5, 3, 4], [1, 3, 6]],
	"kiln": [[1, 1, 0], [9, 11, 8], [5, 0, 7]],
	"mourners": [[0, 3], [10, 1, 6], [7, 0, 4]],
	"gallowmere": [[0, 2], [4, 1, 3], [4, 2, 0]],
	"saltreach": [[0, 2], [2, 4, 3], [6, 4, 0]],
	"emberhollow": [[1, 0], [8, 1, 9], [5, 7, 1]],
	"lastlight": [[3, 0], [12, 6, 1], [4, 6, 2]],
}


## Each town's own dress beyond the above (art bible, People: a clothing kit in the town's colours): the
## dust its folk carry low on them (0 ash, 1 salt, 2 mud), the trims and the head pieces it favours
const TOWN_KIT := {
	"cinderwick": {"dust": 1, "trims": [2, 2, 4, 0], "heads": [0, 0, 1, 1, 3], "dyes": [0, 5, 0, 1, 3]},
	"saltreach": {"dust": 1},
	"gallowmere": {"dust": 2},
	"stillwater": {"dust": 2},
}

## The one piece each named person wears that no one else has (art bible, People)
const SIGS := ["maud", "tobin", "wren"]


static func clean(l) -> Dictionary:
	var out := DEFAULT.duplicate()
	if l is Dictionary:
		for k in OPTIONS:
			if l.has(k):
				out[k] = clampi(int(l[k]), 0, OPTIONS[k].size() - 1)
		for k in GEAR:
			if l.has(k):
				out[k] = clampi(int(l[k]), 0, int(GEAR[k]) - 1)
		for k in DRESS:
			if l.has(k):
				out[k] = clampi(int(l[k]), 0, int(DRESS[k]) - 1)
		if l.has("dust"):
			out.dust = clampi(int(l.dust), 0, 2)
		if str(l.get("sig", "")) in SIGS:
			out.sig = str(l.sig)
	return out


## A look for one of a town's people: the waste's own look, with the town's colours and trade,
## a trim, and some of the gear of the waste (goggles, a scarf, a cloak, gloves) now and then.
static func townsman(seed: int, town := "") -> Dictionary:
	var l := seeded(seed)
	var r := RandomNumberGenerator.new()
	r.seed = seed + 991
	var td: Array = TOWN_DRESS.get(town, [[0, 2], [0, 2, 3, 5], []])
	if not (td[2] as Array).is_empty() and r.randf() < 0.6:
		l.dye = td[2][r.randi() % td[2].size()]
	l.trim = r.randi_range(0, TRIMS.size() - 1) if r.randf() < 0.7 else 0
	l.apron = td[0][r.randi() % td[0].size()]
	l.held = td[1][r.randi() % td[1].size()] if r.randf() < 0.75 else 0
	l.eyes = 1 if r.randf() < 0.12 else 0
	l.neck = r.randi_range(1, 2) if r.randf() < 0.4 else 0
	l.cloak = r.randi_range(1, 2) if r.randf() < 0.25 else 0
	l.hands = 1 if r.randf() < 0.35 else 0
	var kit: Dictionary = TOWN_KIT.get(town, {})
	l.dust = int(kit.get("dust", 0))
	if kit.has("trims") and r.randf() < 0.8:
		l.trim = kit.trims[r.randi() % kit.trims.size()]
	if kit.has("heads") and r.randf() < 0.7:
		l.head = kit.heads[r.randi() % kit.heads.size()]
	if kit.has("dyes") and r.randf() < 0.7:
		l.dye = kit.dyes[r.randi() % kit.dyes.size()]
	return l


## A named person's look: a townsman's of their town, with their own piece (SIGS) and what goes with it.
static func named(pid: String, town: String) -> Dictionary:
	var l := townsman(pid.hash(), town)
	if pid in SIGS:
		l.sig = pid
	l.eyes = 0
	l.mask = 0
	match pid:
		"maud":
			l.neck = 0
			l.cloak = 0
			l.head = 0
			l.face = 5
			l.hair = 3
		"tobin":
			l.apron = 1
			l.trim = 0
			l.head = 0
			l.coat = 1
		"wren":
			l.face = 0
			l.hair = 1
			l.head = 0
			l.held = 0
			l.cloak = 0
			l.pack = 0
			l.trinket = 0
	return l


## A look chosen by a seed, for the people of the waste.
static func seeded(seed: int, dye := -1) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var l := {}
	for k in OPTIONS:
		l[k] = r.randi_range(0, OPTIONS[k].size() - 1)
	l.head = [0, 1, 1, 2, 3][r.randi_range(0, 4)]
	if dye >= 0:
		l.dye = dye
	return l


func setup(l) -> Figure:
	look = clean(l)
	return self


## Figures already made, put by when their owner went (a passer-by of Saint Hesk's walking back out of reach): the
## same person coming near again takes theirs back instead of being made anew (a few ms each, the crowd's dearest
## part). Keyed by the whole look; the oldest let go past POOL_MAX.
const POOL_MAX := 48
static var _pool := {}            ## look (as text) -> [Figure]
static var _pool_order: Array = []   ## [key, Figure], oldest first


## A figure of this look: one put by, made ready again, or a new one.
static func reused(l) -> Figure:
	var key := str(clean(l))
	var got: Array = _pool.get(key, [])
	while not got.is_empty():
		var f: Figure = got.pop_back()
		for i in _pool_order.size():
			if is_same(_pool_order[i][1], f):
				_pool_order.remove_at(i)
				break
		if is_instance_valid(f):
			if got.is_empty():
				_pool.erase(key)
			f._made_ready()
			return f
	_pool.erase(key)
	return Figure.new().setup(l)


## Takes f from its owner and keeps it for reused (made figures only, at most POOL_MAX).
static func put_by(f: Figure) -> void:
	if not is_instance_valid(f) or f._legs.size() < 2:
		return
	if f.get_parent():
		f.get_parent().remove_child(f)
	var key := str(f.look)
	if not _pool.has(key):
		_pool[key] = []
	_pool[key].append(f)
	_pool_order.append([key, f])
	while _pool_order.size() > POOL_MAX:
		var old: Array = _pool_order.pop_front()
		(_pool.get(old[0], []) as Array).erase(old[1])
		if (_pool.get(old[0], [1]) as Array).is_empty():
			_pool.erase(old[0])
		if is_instance_valid(old[1]):
			(old[1] as Figure).free()


## Back as it was made: standing, at nothing, facing ahead.
func _made_ready() -> void:
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	visible = true
	stride = 0.0
	walk = 0.0
	sit = 0.0
	crouch = 0.0
	act = ""
	act_t = 0.0
	talk_t = 0.0
	hands_at = []
	_hands_k = 0.0
	arms_forward = true
	_prop_act = "-"   # (the hand made ready again on the first pose)
	_held_shown = -1


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_legs.clear()
	_skirt = null
	_knees.clear()
	_ankles.clear()
	_arms.clear()
	_held_node = null
	_held_shown = -1
	_held_use = ""
	_props.clear()
	_prop_act = ""
	var L := look
	var w: float = [0.88, 1.0, 1.14][L.build]
	_seed = float(posmod(hash(str(L)), 997)) / 997.0
	_dust = float(L.get("dust", 0))
	var skin := _mat(SKINS[L.skin], 0.0, 0.75, K_SKIN)
	var dye: Color = DYES[L.dye]
	var cloth := _mat(dye, 0.0, 0.95, K_CLOTH)
	var cloth2 := _mat(dye.darkened(0.35), 0.0, 0.95, K_CLOTH)
	var leather := _mat(Color(0.2, 0.13, 0.08), 0.0, 0.8, K_LEATHER)
	var sole := _mat(Color(0.1, 0.08, 0.06), 0.0, 0.9, K_LEATHER)
	var dark := _mat(Color(0.06, 0.06, 0.06), 0.0, 0.8)
	var hair_c: Color = HAIRS[mini(L.hair, 3)]
	var hair := _mat(hair_c, 0.0, 0.9, K_HAIR)
	var trousers := _mat(Color(0.17, 0.16, 0.14), 0.0, 0.95, K_CLOTH)
	var brass := _mat(Color(0.72, 0.58, 0.3), 0.0, 0.4, K_METAL)
	# Legs, from the hip: each a pivot so they may swing. Those that bend have a knee and an ankle too;
	# straight, they are the same one leg from hip to sole (two more parts each, so only where needed).
	for side in [-1, 1]:
		var hip := Node3D.new()
		hip.position = Vector3(0.1 * side * w, HIP_Y, 0)
		add_child(hip)
		_legs.append(hip)
		if not bends:
			_box(hip, Vector3(0.13 * w, 0.84, 0.14), Vector3(0, -0.44, 0), trousers)
			_box(hip, Vector3(0.14 * w, 0.1, 0.24), Vector3(0, -0.87, 0.04), leather)
			_box(hip, Vector3(0.148 * w, 0.028, 0.255), Vector3(0, -0.906, 0.042), sole)
			continue
		_box(hip, Vector3(0.13 * w, 0.47, 0.14), Vector3(0, -0.255, 0), trousers)
		var knee := Node3D.new()
		knee.position = Vector3(0, -THIGH, 0)
		hip.add_child(knee)
		_knees.append(knee)
		_box(knee, Vector3(0.128 * w, 0.42, 0.138), Vector3(0, -0.21, 0), trousers)
		var ankle := Node3D.new()
		ankle.position = Vector3(0, -SHIN, 0)
		knee.add_child(ankle)
		_ankles.append(ankle)
		_box(ankle, Vector3(0.14 * w, 0.1, 0.24), Vector3(0, -0.05, 0.04), leather)
		_box(ankle, Vector3(0.148 * w, 0.028, 0.255), Vector3(0, -0.086, 0.042), sole)
	# Torso, neck and head
	_box(self, Vector3(0.4 * w, 0.58, 0.22), Vector3(0, 1.22, 0), cloth)
	_box(self, Vector3(0.36 * w, 0.12, 0.2), Vector3(0, 0.95, 0), leather)
	_cyl(self, 0.055, 0.1, Vector3(0, 1.55, 0), skin, Vector3.ZERO)
	var head := Node3D.new()
	head.position = Vector3(0, 1.7, 0)
	add_child(head)
	head_node = head
	var skull := _sphere(head, 0.115, Vector3.ZERO, skin)
	skull.scale = Vector3(0.92, 1.05, 1.0)
	# The eyes blink now and then (the lid is the skin's colour: see the shader), under brows of the hair's
	var eye := _mat(SKINS[L.skin], 0.0, 0.8, K_EYE)
	for side in [-1, 1]:
		_sphere(head, 0.016, Vector3(0.042 * side, 0.02, 0.1), eye)
	if L.head != 5:
		var brow := _mat(hair_c.darkened(0.15) if L.hair != 4 else SKINS[L.skin].darkened(0.35), 0.0, 0.9, K_HAIR)
		for side in [-1, 1]:
			_box(head, Vector3(0.042, 0.011, 0.014), Vector3(0.043 * side, 0.047, 0.106), brow, Vector3(0, 0, -0.12 * side))
		if not (L.head in [1, 3, 4]) and int(L.get("ears", 0)) < 3:
			for side in [-1, 1]:
				_sphere(head, 0.026, Vector3(0.108 * side, 0.0, -0.005), skin).scale = Vector3(0.45, 1.0, 0.75)
	_box(head, Vector3(0.03, 0.05, 0.04), Vector3(0, -0.01, 0.115), skin)
	_mouth = _box(head, Vector3(0.05, 0.008, 0.01), Vector3(0, -0.058, 0.108), _mat(SKINS[L.skin].darkened(0.55)))   # (before a beard's face)
	match L.face:
		1:
			_box(head, Vector3(0.17, 0.08, 0.1), Vector3(0, -0.07, 0.05), _mat(hair_c.lerp(SKINS[L.skin], 0.5), 0.0, 1.0, K_HAIR))
		2:
			_box(head, Vector3(0.18, 0.11, 0.1), Vector3(0, -0.08, 0.06), hair)
		3:
			_box(head, Vector3(0.17, 0.22, 0.09), Vector3(0, -0.13, 0.07), hair)
		4:
			_box(head, Vector3(0.012, 0.09, 0.01), Vector3(0.05, 0.0, 0.112), _mat(SKINS[L.skin].lerp(Color(0.55, 0.3, 0.28), 0.85), 0.0, 0.7, K_SKIN), Vector3(0, 0, 0.4))
		5:
			_box(head, Vector3(0.1, 0.006, 0.01), Vector3(0, 0.058, 0.111), _mat(SKINS[L.skin].darkened(0.3)))
	var bare: bool = L.head == 0
	if L.hair != 4 and (bare or L.head == 2):
		var hc := _sphere(head, 0.122, Vector3(0, 0.03, -0.012), hair)
		hc.scale = Vector3(0.95, 0.9 if L.hair == 0 else 1.0, 1.0)
		if L.hair == 2 or L.hair == 3:
			_box(head, Vector3(0.2, 0.22, 0.06), Vector3(0, -0.07, -0.09), hair)
	match L.head:
		1:
			# (sat back off the brow, so the face shows framed in it: the hood came down over the eyes before)
			var hood := _sphere(head, 0.15, Vector3(0, 0.03, -0.07), cloth2)
			hood.scale = Vector3(1.0, 1.1, 1.0)
			_box(head, Vector3(0.32, 0.16, 0.24), Vector3(0, -0.14, -0.05), cloth2)
		2:
			var felt := _mat(Color(0.2, 0.13, 0.08), 0.0, 0.95, K_FELT)
			_cyl(head, 0.24, 0.02, Vector3(0, 0.08, 0), felt, Vector3.ZERO)
			_cyl(head, 0.11, 0.12, Vector3(0, 0.14, 0), felt, Vector3.ZERO)
			_cyl(head, 0.113, 0.025, Vector3(0, 0.1, 0), _mat(Color(0.12, 0.08, 0.05), 0.0, 0.9, K_LEATHER), Vector3.ZERO)
		3:
			var wcl := _mat(Color(0.6, 0.56, 0.48), 0.0, 1.0, K_CLOTH)
			# (wound about the crown above the brows, the eyes clear)
			var wrap := _sphere(head, 0.125, Vector3(0, 0.07, -0.03), wcl)
			wrap.scale = Vector3(1.0, 0.7, 1.0)
			_box(head, Vector3(0.2, 0.07, 0.04), Vector3(0, -0.075, 0.1), wcl)
		4:
			var helm := _sphere(head, 0.135, Vector3(0, 0.035, 0), _mat(Color(0.3, 0.3, 0.31), 0.7, 0.45))
			helm.scale = Vector3(1, 0.8, 1.05)
			_box(head, Vector3(0.025, 0.12, 0.03), Vector3(0, -0.02, 0.125), _mat(Color(0.3, 0.3, 0.31), 0.7, 0.45))
		5:
			_box(head, Vector3(0.17, 0.12, 0.08), Vector3(0, 0.0, 0.09), dark)
			for side in [-1, 1]:
				_cyl(head, 0.03, 0.02, Vector3(0.045 * side, 0.02, 0.135), _mat(Color(0.5, 0.55, 0.5), 0.6, 0.2))
			_cyl(head, 0.04, 0.07, Vector3(0, -0.06, 0.14), dark)
			_sphere(head, 0.12, Vector3(0, 0.03, -0.01), dark).scale = Vector3(1, 0.95, 0.95)
	# Gear of the waste over the face
	if int(L.get("eyes", 0)) == 1:
		var glass := _mat(Color(0.75, 0.55, 0.3), 0.5, 0.15)
		for side in [-1, 1]:
			_cyl(head, 0.03, 0.03, Vector3(0.045 * side, 0.025, 0.115), glass, Vector3(PI / 2, 0, 0))
		var strap := _cyl(head, 0.125, 0.025, Vector3(0, 0.025, 0), leather, Vector3.ZERO)
		strap.scale = Vector3(0.95, 1, 1.0)
	# Over the ears: 1 cotton, 2 waxed plugs, 3 muffs, 4 electronic muffs (a listening stub on the left cup)
	var ears := int(L.get("ears", 0))
	if ears in [1, 2]:
		var plug := _mat(Color(0.93, 0.92, 0.88) if ears == 1 else Color(0.78, 0.62, 0.3), 0.0, 0.9)
		for side in [-1, 1]:
			_sphere(head, 0.018, Vector3(0.118 * side, 0.01, 0.0), plug)
	elif ears >= 3:
		var cup := _mat(Color(0.18, 0.18, 0.17) if ears == 3 else Color(0.33, 0.36, 0.24), 0.1, 0.7)
		var band := _mat(Color(0.32, 0.32, 0.33), 0.7, 0.4)
		for side in [-1, 1]:
			_cyl(head, 0.045, 0.04, Vector3(0.13 * side, 0.005, 0.0), cup, Vector3(0, 0, PI / 2))
			_box(head, Vector3(0.012, 0.13, 0.02), Vector3(0.138 * side, 0.09, 0.0), band, Vector3(0, 0, -0.35 * side))
		_box(head, Vector3(0.2, 0.012, 0.02), Vector3(0, 0.15, 0.0), band)
		if ears == 4:
			_cyl(head, 0.008, 0.05, Vector3(-0.15, -0.01, 0.04), _mat(Color(0.1, 0.1, 0.1), 0.2, 0.6), Vector3(PI / 2, 0, 0))
	if int(L.get("mask", 0)) == 1:
		_box(head, Vector3(0.15, 0.08, 0.06), Vector3(0, -0.05, 0.1), _mat(Color(0.42, 0.46, 0.34), 0.0, 0.9, K_CLOTH))
		_cyl(head, 0.035, 0.05, Vector3(0, -0.06, 0.14), _mat(Color(0.25, 0.25, 0.22), 0.4, 0.5), Vector3(PI / 2, 0, 0))
	match int(L.get("neck", 0)):
		1:
			var scarf := _mat(Color(0.72, 0.6, 0.45), 0.0, 1.0, K_CLOTH)
			_cyl(self, 0.09, 0.08, Vector3(0, 1.56, 0), scarf, Vector3.ZERO)
			_box(head, Vector3(0.2, 0.1, 0.05), Vector3(0, -0.065, 0.1), scarf)
		2:
			_cyl(self, 0.1, 0.1, Vector3(0, 1.55, 0), cloth2, Vector3.ZERO)
			_box(self, Vector3(0.07, 0.3, 0.02), Vector3(0.07, 1.36, 0.136), cloth2)
	# What hangs below the hips: on legs that bend, from a node of its own at the hips
	var lo: Node3D = self
	var lo_y := 0.0
	if bends:
		_skirt = Node3D.new()
		_skirt.position = Vector3(0, HIP_Y, 0)
		add_child(_skirt)
		lo = _skirt
		lo_y = HIP_Y
	match int(L.get("cloak", 0)):
		1, 2:
			var cc := _mat(Color(0.45, 0.14, 0.1), 0.0, 0.9, K_CLOTH) if int(L.cloak) == 1 else _mat(dye.darkened(0.5), 0.0, 0.95, K_CLOTH)
			var cl := _box(lo, Vector3(0.58 * w, 1.2, 0.04), Vector3(0, 0.88 - lo_y, -0.17), cc)
			cl.rotation.x = 0.07
			_box(self, Vector3(0.5 * w, 0.1, 0.3), Vector3(0, 1.5, -0.01), cc)
	# The coat over all
	_splay = 0.2 if L.coat == 0 else (0.1 if L.coat in [1, 3] else 0.0)
	match L.coat:
		0:
			_cyl(lo, 0.2 * w, 1.15, Vector3(0, 0.62 - lo_y, 0), cloth, Vector3.ZERO, 0.42 * w)
			_box(self, Vector3(0.44 * w, 0.5, 0.25), Vector3(0, 1.25, 0), cloth)
		1:
			_box(self, Vector3(0.44 * w, 0.62, 0.26), Vector3(0, 1.22, 0), cloth)
			_box(lo, Vector3(0.46 * w, 0.5, 0.27), Vector3(0, 0.68 - lo_y, 0), cloth)
			_box(self, Vector3(0.03, 0.9, 0.01), Vector3(0, 1.0, 0.143), cloth2)
			_collar(cloth2, w)
		2:
			_box(self, Vector3(0.45 * w, 0.6, 0.27), Vector3(0, 1.2, 0), cloth)
			for side in [-1, 1]:
				_box(self, Vector3(0.1, 0.08, 0.02), Vector3(0.1 * side, 1.12, 0.138), cloth2)
				_box(self, Vector3(0.012, 0.012, 0.01), Vector3(0.1 * side, 1.15, 0.152), brass)
			_collar(cloth2, w)
		3:
			_box(self, Vector3(0.44 * w, 0.62, 0.26), Vector3(0, 1.22, 0), cloth)
			_box(lo, Vector3(0.5 * w, 0.85, 0.27), Vector3(0, 0.52 - lo_y, 0), cloth)
			_box(self, Vector3(0.52 * w, 0.22, 0.3), Vector3(0, 1.43, 0), cloth2)
		4:
			_box(self, Vector3(0.42 * w, 0.6, 0.24), Vector3(0, 1.22, 0), cloth2)
			var cape := _box(lo, Vector3(0.56 * w, 1.15, 0.04), Vector3(0, 0.88 - lo_y, -0.16), cloth)
			cape.rotation.x = 0.06
			for i in 4:
				_box(lo, Vector3(0.1, 0.12, 0.04), Vector3((i - 1.5) * 0.13 * w, 0.27 - lo_y, -0.19), cloth)
	# Arms, from the shoulder, holding forward
	for side in [-1, 1]:
		var sh := Node3D.new()
		sh.position = Vector3(0.25 * side * w, 1.45, 0)
		add_child(sh)
		_arms.append(sh)
		_box(sh, Vector3(0.11, 0.56, 0.12), Vector3(0, -0.27, 0), cloth if L.coat != 4 else cloth2)
		_sphere(sh, 0.05 if int(L.get("hands", 0)) == 0 else 0.056, Vector3(0, -0.58, 0.0), skin if int(L.get("hands", 0)) == 0 else leather)
	_armour(L, w, head, leather, brass)
	# A cuff at each wrist and a belt with its buckle, where the trim does not already band them
	var tc: Color = TRIMS[int(L.get("trim", 0))]
	if tc.a == 0.0:
		for sh in _arms:
			_box(sh, Vector3(0.122, 0.05, 0.132), Vector3(0, -0.52, 0), cloth2)
		if L.coat == 0:
			_cyl(self, 0.235 * w, 0.045, Vector3(0, 0.99, 0), cloth2, Vector3.ZERO, 0.24 * w)
		elif int(L.get("apron", 0)) != 3:
			var bd := 0.29 if L.coat in [1, 3] else 0.275
			_box(self, Vector3(0.465 * w, 0.06, bd), Vector3(0, 0.95, 0), leather)
			_box(self, Vector3(0.05, 0.05, 0.012), Vector3(0, 0.95, bd * 0.5 + 0.007), brass)
	hand_r = Node3D.new()
	_arms[1].add_child(hand_r)
	hand_r.position = Vector3(0, -0.58, 0.05)
	# The townsfolk's dress: trim, apron or tabard, and what they carry
	if tc.a > 0.0:
		var trim := _mat(tc, 0.0, 0.85, K_CLOTH)
		_box(self, Vector3(0.47 * w, 0.06, 0.29), Vector3(0, 0.96, 0), trim)
		_box(self, Vector3(0.3 * w, 0.05, 0.28), Vector3(0, 1.525, 0.006), trim)   # (its faces clear of the coat's, which flickered through it)
		for sh in _arms:
			_box(sh, Vector3(0.125, 0.06, 0.135), Vector3(0, -0.5, 0), trim)
	# (no apron over a robe: its flare stood out through the flat cloth, only the corners showing)
	match int(L.get("apron", 0)) if L.coat != 0 else 0:
		1:
			var la := _mat(Color(0.3, 0.19, 0.11), 0.0, 0.7, K_LEATHER)
			_box(self, Vector3(0.36 * w, 0.75, 0.02), Vector3(0, 0.82, 0.155), la)
			_box(self, Vector3(0.02, 0.32, 0.02), Vector3(0.1, 1.38, 0.15), la)
			_box(self, Vector3(0.02, 0.32, 0.02), Vector3(-0.1, 1.38, 0.15), la)
		2:
			# unbleached linen, not the white it read as beside the dyes, tied at the waist with a band of its own
			var lin := Color(0.6, 0.55, 0.46)
			_box(self, Vector3(0.34 * w, 0.55, 0.02), Vector3(0, 0.7, 0.155), _mat(lin, 0.0, 1.0, K_CLOTH))
			_box(self, Vector3(0.38 * w, 0.035, 0.012), Vector3(0, 0.96, 0.168), _mat(lin.darkened(0.3), 0.0, 1.0, K_CLOTH))
		3:
			var tb := _mat(tc if tc.a > 0.0 else dye.lightened(0.25), 0.0, 0.9, K_CLOTH)
			_box(self, Vector3(0.3 * w, 0.95, 0.02), Vector3(0, 1.02, 0.16), tb)
			_box(self, Vector3(0.3 * w, 0.95, 0.02), Vector3(0, 1.02, -0.16), tb)
			_sphere(self, 0.05, Vector3(0, 1.22, 0.175), _mat(Color(0.85, 0.75, 0.45), 0.6, 0.4)).scale = Vector3(1, 1, 0.3)
	_hold_item(L)
	# What is carried
	match L.pack:
		1:
			_box(self, Vector3(0.18, 0.2, 0.08), Vector3((-0.31 if L.coat == 0 else -0.24) * w, 0.92, 0.0), leather)   # (out over a robe's flare)
			_box(self, Vector3(0.03, 0.6, 0.02), Vector3(0, 1.22, 0.143), leather, Vector3(0, 0, 0.6))
		2:
			_box(self, Vector3(0.34, 0.5, 0.2), Vector3(0, 1.22, -0.23), _mat(Color(0.3, 0.27, 0.2), 0.0, 0.9, K_CLOTH))
			_box(self, Vector3(0.03, 0.72, 0.03), Vector3(0.18, 1.2, -0.34), leather)
			_box(self, Vector3(0.03, 0.72, 0.03), Vector3(-0.18, 1.2, -0.34), leather)
		3:
			var roll := _cyl(self, 0.09, 0.5, Vector3(0, 1.52, -0.18), _mat(Color(0.4, 0.36, 0.28), 0.0, 1.0, K_FELT), Vector3(0, 0, PI / 2))
			roll.scale = Vector3(1, 1, 1)
	_signature(L, w, leather)
	match L.trinket:
		1:
			_box(self, Vector3(0.05, 0.7, 0.03), Vector3(0, 1.22, 0.14), leather, Vector3(0, 0, -0.6))
			for i in 6:
				_box(self, Vector3(0.02, 0.05, 0.02), Vector3(-0.15 + i * 0.06, 1.0 + i * 0.08, 0.16), _mat(Color(0.7, 0.55, 0.3), 0.8, 0.3))
		2:
			for i in 9:
				var a := -0.9 + i * 0.22
				_sphere(self, 0.016, Vector3(sin(a) * 0.12, 1.5 - cos(a) * 0.14, 0.135), _mat(Color(0.25, 0.15, 0.1)))
		3:
			_box(self, Vector3(0.07, 0.11, 0.07), Vector3(0.22 * w, 0.85, 0.05), _mat(Color(0.15, 0.13, 0.1), 0.6, 0.5))
			var glow := _mat(Color(1.0, 0.8, 0.5), 0.0, 0.7, K_PLAIN, true)
			glow.emission_enabled = true
			glow.emission = Color(1.0, 0.75, 0.4)
			glow.emission_energy_multiplier = 1.5
			_box(self, Vector3(0.05, 0.06, 0.05), Vector3(0.22 * w, 0.85, 0.05), glow)
		4:
			for i in 3:
				_box(self, Vector3(0.025, 0.07, 0.015), Vector3(-0.1 + i * 0.1, 0.86, 0.14), _mat(Color(0.85, 0.82, 0.74)))
	# Each part that moves as one (the body, the head, each leg and arm) is joined into one mesh, so
	# a figure is drawn in a handful of calls instead of thirty: a town full of folk stays light.
	for part in [self, head] + _legs + _knees + _ankles + _arms + ([_skirt] if _skirt else []):
		_join(part)
	for c in find_children("*", "MeshInstance3D", true, false):
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


static var _matte: ShaderMaterial
var _splay := 0.0   ## how far the hanging arms stand off the sides: clear of a robe's flare, or a long coat's skirt,
                    ## so the hands and what they carry are not inside it
var _seed := 0.0   ## a number of the figure's own, so the textures of no two lie alike
var _dust := 0.0   ## the dust of the figure's land, low on it (Figure.TOWN_KIT): 0 ash, 1 salt, 2 mud
static var no_join := false   ## testing aid: leave the pieces apart


static var _prims := {}   ## a piece's shape made once (its kind and measures -> its arrays): a figure has the same few


static func _prim_arrays(m: PrimitiveMesh) -> Array:
	var key := _prim_key(m)
	if key == "":
		return m.surface_get_arrays(0)
	var got = _prims.get(key)
	if got == null:
		got = m.surface_get_arrays(0)
		if _prims.size() < 4000:
			_prims[key] = got
	return got


static func _prim_key(m: PrimitiveMesh) -> String:
	var key := ""
	if m is BoxMesh:
		var bx := m as BoxMesh
		key = "b%s,%d,%d,%d" % [bx.size, bx.subdivide_width, bx.subdivide_height, bx.subdivide_depth]
	elif m is SphereMesh:
		var sm := m as SphereMesh
		key = "s%s,%s,%d,%d,%s" % [sm.radius, sm.height, sm.radial_segments, sm.rings, sm.is_hemisphere]
	elif m is CylinderMesh:
		var cm := m as CylinderMesh
		key = "c%s,%s,%s,%d,%d,%s,%s" % [cm.top_radius, cm.bottom_radius, cm.height, cm.radial_segments, cm.rings, cm.cap_top, cm.cap_bottom]
	if key == "" or (m.get_class() != "BoxMesh" and m.get_class() != "SphereMesh" and m.get_class() != "CylinderMesh"):
		return ""
	return key


static var _placed := {}   ## (0.53) a piece's shape where it sits on a figure (shape, place, part's place, dust ->
                           ## [vertices, normals, heights], as _join lays them): most figures' pieces sit where
                           ## another's did, and working them out again was most of making one (a townsperson
                           ## coming near in Saint Hesk's, ~3 ms)
const PLACED_MAX := 3000


## The plain-coloured pieces right under `p` become one mesh, each keeping its colour in the mesh.
## Shining, glowing and moving pieces (metal, a lamp, the mouth) stay as they are.
func _join(p: Node3D) -> void:
	if no_join:
		return
	var parts: Array = []
	for c in p.get_children():
		if c is MeshInstance3D and c != _mouth and c.get_child_count() == 0 and c.mesh is PrimitiveMesh:
			var m = (c as MeshInstance3D).material_override
			if m is StandardMaterial3D and m.metallic == 0.0 and not m.emission_enabled:
				parts.append(c)
	if parts.size() < 2:
		return
	if _matte == null:
		_matte = ShaderMaterial.new()
		_matte.shader = preload("res://scripts/figure.gdshader")
	# Where this part stands on the figure at rest, so each vertex knows its height (dust gathers low)
	var to_fig := Transform3D()
	var q: Node = p
	while q != self and q is Node3D:
		to_fig = (q as Node3D).transform * to_fig
		q = q.get_parent()
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	for c in parts:
		var mi := c as MeshInstance3D
		var pm := mi.mesh as PrimitiveMesh
		var a: Array = _prim_arrays(pm)
		var t: Transform3D = mi.transform
		var col: Color = (mi.material_override as StandardMaterial3D).albedo_color
		var kind := Vector2(float(mi.material_override.get_meta("kind", K_PLAIN)), _seed)
		var base := verts.size()
		var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n := vv.size()
		var pk := _prim_key(pm)
		var key := "%s|%s|%s|%s" % [pk, t, to_fig, _dust] if pk != "" else ""
		var laid: Array = _placed.get(key, []) if key != "" else []
		if laid.is_empty():
			# (whole arrays at a time where the engine can: a figure is built when someone walks near, and this was
			# most of its making)
			var nb: Basis = t.basis.inverse().transposed()
			var tn := Transform3D(nb, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
			if not t.basis.is_conformal():
				for i in n:
					tn[i] = tn[i].normalized()
			var fv: PackedVector3Array = (to_fig * t) * vv
			var hu := PackedVector2Array()
			hu.resize(n)
			for i in n:
				hu[i] = Vector2(fv[i].y, _dust)
			laid = [t * vv, tn, hu]
			if key != "" and _placed.size() < PLACED_MAX:
				_placed[key] = laid
		verts.append_array(laid[0])
		norms.append_array(laid[1])
		uv2s.append_array(laid[2])
		var pc := PackedColorArray()
		pc.resize(n)
		pc.fill(col)
		cols.append_array(pc)
		var pu := PackedVector2Array()
		pu.resize(n)
		pu.fill(kind)
		uvs.append_array(pu)
		var ii = a[Mesh.ARRAY_INDEX]
		if ii == null or (ii as PackedInt32Array).is_empty():
			for i in vv.size():
				idx.append(base + i)
		else:
			for i in (ii as PackedInt32Array):
				idx.append(base + i)
		p.remove_child(mi)
		mi.free()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var out := MeshInstance3D.new()
	out.mesh = am
	out.material_override = _matte
	p.add_child(out)


## What the look carries in the hand, hung from it.
func _hold_item(L: Dictionary) -> void:
	var held: Array = HELD[int(L.get("held", 0))]
	if not held.is_empty() and hand_r:
		var k := float(held[2])
		var it := WIsleLife.put(hand_r, held[0], held[1], Vector3(0, -0.04, 0.02), 0.0, k, false, Vector3.ZERO, null, 80.0)
		var bb := WIsleLife.bounds(held[0] + "/" + held[1], it)
		it.position -= Vector3(bb.get_center().x, bb.end.y, bb.get_center().z) * k - Vector3(0, 0.06, 0)
		_held_node = it
		_held_use = HELD_USE[int(L.get("held", 0))]


var _held_use := ""      ## when what the look carries is in the hand (HELD_USE)
var _held_shown := -1    ## (whether it is, last set: -1 not yet)
var _held_node: Node3D   ## what the look carries in the hand (put away while they work at something else)
var _props := {}         ## the tools of their acts, made the first time each is wanted: act -> Node3D
var _prop_act := ""      ## the act whose tool is in the hand now
var _glanced := false    ## turned a little on its own, glancing about at a standing act

## What each act has in the hand (WDayBook.ACTS): its own tool, drawn here, or "keep" for what the look carries
## (a load to carry, a lantern to watch by), or nothing. Whatever else they carry is put away while they work.
const ACT_TOOLS := {"hammer": "hammer", "sweep": "broom", "stir": "ladle", "serve": "rag", "drink": "cup",
	"dig": "pick", "carry": "keep", "watch": "keep", "talk": "keep"}


## The hand made ready for an act: the look's own thing shown or put away, and the act's tool taken up.
func _ready_hand(a: String) -> void:
	_prop_act = a
	var tool: String = ACT_TOOLS.get(a, "") if a != "" else "keep"
	if is_instance_valid(_held_node):
		_held_node.visible = tool == "keep"
	for k in _props:
		if is_instance_valid(_props[k]):
			_props[k].visible = k == tool
	if tool in ["", "keep"] or hand_r == null or _props.has(tool):
		return
	var t := Node3D.new()
	hand_r.add_child(t)
	_props[tool] = t
	var wood := _mat(Color(0.42, 0.3, 0.19), 0.0, 0.8, K_LEATHER)
	var iron := _mat(Color(0.2, 0.2, 0.21), 0.7, 0.45, K_METAL)
	# (the hand's frame: the arm hangs along -Y; +Z is forward of the hand)
	match tool:
		"hammer":
			_box(t, Vector3(0.035, 0.035, 0.34), Vector3(0, -0.02, 0.13), wood)
			_box(t, Vector3(0.06, 0.13, 0.07), Vector3(0, -0.02, 0.3), iron)
		"pick":
			_box(t, Vector3(0.035, 0.035, 0.6), Vector3(0, -0.02, 0.22), wood)
			_box(t, Vector3(0.04, 0.42, 0.05), Vector3(0, -0.02, 0.5), iron)
		"broom":
			_box(t, Vector3(0.035, 1.15, 0.035), Vector3(0, -0.3, 0.06), wood)
			_box(t, Vector3(0.2, 0.22, 0.08), Vector3(0, -0.95, 0.06), _mat(Color(0.62, 0.52, 0.3), 0.0, 1.0, K_FELT))
		"ladle":
			_box(t, Vector3(0.03, 0.03, 0.38), Vector3(0, -0.03, 0.15), wood)
			_cyl(t, 0.06, 0.06, Vector3(0, -0.07, 0.34), wood, Vector3.ZERO)
		"rag":
			_box(t, Vector3(0.14, 0.02, 0.12), Vector3(0, -0.07, 0.03), _mat(Color(0.78, 0.74, 0.64), 0.0, 1.0, K_CLOTH))
		"cup":
			_cyl(t, 0.045, 0.1, Vector3(0, -0.04, 0.06), _mat(Color(0.5, 0.36, 0.24), 0.0, 0.8, K_PLAIN), Vector3.ZERO)


func _process(delta: float) -> void:
	if _legs.size() < 2:
		return
	if not is_visible_in_tree():
		talk_t = maxf(0.0, talk_t - delta)
		return
	if _mouth:
		# The mouth opens and closes with the murmur of the words, then rests shut
		if talk_t > 0.0:
			talk_t -= delta
			_talk_ph += delta
			var open := absf(sin(_talk_ph * 13.0)) * (0.6 + 0.4 * sin(_talk_ph * 4.3))
			_mouth.scale.y = 1.0 + maxf(open, 0.0) * 3.2
			_mouth.position.y = -0.058 - _mouth.scale.y * 0.002
		elif _mouth.scale.y != 1.0:
			_mouth.scale.y = move_toward(_mouth.scale.y, 1.0, delta * 20.0)
			_mouth.position.y = -0.058 - _mouth.scale.y * 0.002
	var s := sin(walk) * SWING * stride
	if sit > 0.001 and not seated:
		# Sat down: the legs fold up before them (see SIT_THIGH), the arms come down onto the knees
		var k := smoothstep(0.0, 1.0, sit)
		for i in _legs.size():
			var leg: Node3D = _legs[i]
			leg.rotation = Vector3((SIT_THIGH if bends else -1.5) * k, 0, signf(leg.position.x) * 0.12 * k)
			if bends and i < _knees.size():
				_knees[i].rotation = Vector3(SIT_KNEE * k, 0, 0)
				_ankles[i].basis = Basis(Vector3.RIGHT, (-SIT_THIGH - SIT_KNEE) * k)   # the foot flat on the ground
		if _skirt:
			_skirt.basis = Basis.from_scale(Vector3(1, lerpf(1.0, 0.35, k), 1))
		if not hold:
			for i in _arms.size():
				_arms[i].rotation = Vector3(-0.75 * k, 0, (0.18 if i == 0 else -0.18) * k)
			_reach_hands(delta)
		return
	if seated:
		s = 0.0
		for leg in _legs:
			leg.rotation = Vector3(-0.45, 0, signf(leg.position.x) * 0.55)
	else:
		_legs[0].rotation = Vector3(s, 0, 0)
		_legs[1].rotation = Vector3(-s, 0, 0)
		if crouch > 0.001 and ground and _knees.size() == 2:
			_crouch_legs()
		elif _knees.size() == 2 and _knees[0].rotation.x != 0.0:
			for i in 2:
				_knees[i].rotation = Vector3.ZERO
				_ankles[i].basis = Basis()
			if _skirt:
				_skirt.basis = Basis()
	if hold:
		_hands_k = 0.0
		var pts := [fore_at, grip_at]
		for i in 2:
			var sh: Node3D = _arms[i]
			var t: Vector3 = pts[i] - Vector3(0, SHOULDER_Y, 0)
			t = t.rotated(Vector3.RIGHT, aim) + Vector3(0, SHOULDER_Y, 0)
			# The arm reaches just as far as the hold (0.58 is its length to the middle of the hand)
			var k := clampf((t - sh.position).length() / 0.58, 0.6, 1.25)
			sh.basis = Basis(Quaternion(Vector3.DOWN, (t - sh.position).normalized())) * Basis.from_scale(Vector3(1, k, 1))
		return
	for sh in _arms:
		if (sh as Node3D).scale != Vector3.ONE:
			(sh as Node3D).scale = Vector3.ONE
	if not hands_at.is_empty() or _hands_k > 0.0:
		for sh in _arms:
			(sh as Node3D).rotation = Vector3.ZERO
		_reach_hands(delta)
		return
	# At their work (WDayBook.ACTS): the arms play the act while they stand, and give it up to walk or talk
	var doing := act if stride < 0.3 and talk_t <= 0.0 else ("talk" if stride < 0.3 and talk_t > 0.0 and act in ["", "talk", "watch", "warm", "browse"] else "")
	if doing != _prop_act:
		_ready_hand(doing)
	if is_instance_valid(_held_node):
		var want := _held_wanted(doing)
		if int(want) != _held_shown:
			_held_shown = int(want)
			_held_node.visible = want
	if doing == "" and _glanced:
		# (turned back square to their owner; a figure turned by its owner, as on the character page, is left be)
		rotation.y = lerp_angle(rotation.y, 0.0, minf(1.0, delta * 4.0))
		_glanced = absf(rotation.y) > 0.001
		if not _glanced:
			rotation.y = 0.0
	if doing != "":
		act_t += delta
		var a := WDayBook.arms(act, act_t, _seed * 7.0)
		var gl := WDayBook.glance(act, act_t, _seed)
		if gl != 0.0 or _glanced:
			rotation.y = lerp_angle(rotation.y, gl, minf(1.0, delta * 3.0))
			_glanced = true
		if not a.is_empty():
			var kk := minf(1.0, delta * 8.0)
			for i in 2:
				_arms[i].rotation = (_arms[i].rotation as Vector3).lerp(a[i], kk)
			return
	var fwd := -1.15 if arms_forward else 0.0
	_arms[0].rotation.x = fwd * 0.85 - s * (0.2 if arms_forward else 0.6)
	_arms[1].rotation.x = fwd + s * (0.15 if arms_forward else 0.6)
	_arms[0].rotation.z = -0.35 if arms_forward else 0.05 - _splay
	_arms[1].rotation.z = 0.15 if arms_forward else -0.05 + _splay


## Whether what the look carries is in the hand now: only while it is of use (HELD_USE), else put away.
func _held_wanted(doing: String) -> bool:
	if doing != "":
		if ACT_TOOLS.get(doing, "") != "keep":
			return false   # (the act's own tool, or both hands at the work)
		if doing == "carry":
			return true
		return _held_use == "light" and dark   # (watching, talking: a lantern after dark, and nothing else)
	match _held_use:
		"carry":
			return stride >= 0.3   # on the way somewhere with it; stood about, it is put down
		"light":
			return dark
	return false


## Both hands to hands_at, eased there and back from wherever the arms are now.
func _reach_hands(delta: float) -> void:
	if not hands_at.is_empty():
		_hands_was = hands_at
	_hands_k = move_toward(_hands_k, 0.0 if hands_at.is_empty() else 1.0, delta * 4.0)
	if _hands_k <= 0.0 or _hands_was.size() < 2:
		return
	if is_instance_valid(_held_node):
		_held_node.visible = hands_at.is_empty()   # (what they carried is let go of, for that)
	for i in mini(2, _arms.size()):
		var sh: Node3D = _arms[i]
		var to: Vector3 = _hands_was[i] - sh.position
		var q := Quaternion(Vector3.DOWN, to.normalized())
		var e := smoothstep(0.0, 1.0, _hands_k)
		sh.basis = Basis(sh.basis.get_rotation_quaternion().slerp(q, e)) * Basis.from_scale(Vector3(1, lerpf(1.0, clampf(to.length() / 0.58, 0.6, 1.25), e), 1))


## Where the hands go for a wound: to a leg, an arm, the belly, the chest, the head, or someone "other" before them. low:
## the legs are drawn up under them (sat or crouched), so a leg's wound is nearer. t moves them, tending.
static func hands_for(what: String, low: bool, t := 0.0) -> Array:
	var m := Vector3(0.035 * cos(t), 0.03 * sin(t), 0.0) if t > 0.0 else Vector3.ZERO
	match what:
		"leg":
			var p := Vector3(0.12, 1.02, 0.36) if low else Vector3(0.12, 0.9, 0.2)
			return [p + Vector3(-0.07, 0.03, 0.0) - m, p + Vector3(0.04, -0.03, 0.03) + m]
		"arm":
			return [Vector3(0.2, 1.24, 0.16) + m, Vector3(0.27, 0.95, 0.12)]   # the one hand to the other arm, which hangs
		"chest":
			return [Vector3(-0.03, 1.27, 0.2) - m, Vector3(0.06, 1.23, 0.21) + m]
		"head":
			return [Vector3(-0.1, 1.6, 0.14) - m, Vector3(0.12, 1.66, 0.1) + m]
		"other":
			return [Vector3(-0.09, 1.0, 0.44) - m, Vector3(0.09, 1.0, 0.44) + m]
	return [Vector3(-0.06, 1.04, 0.2) - m, Vector3(0.06, 1.0, 0.21) + m]   # the belly


## The legs crouched: each ankle is put where its foot stands (or steps, walking), and the hip and
## knee bend to reach it, the knee forward; the foot is kept flat. A stance foot goes back exactly as
## fast as the body goes on, so it stays put on the ground.
func _crouch_legs() -> void:
	var gt := global_transform.affine_inverse() * ground.global_transform   # the ground's frame, here
	var gi := gt.affine_inverse()
	var up := gt.basis.y.normalized()
	var fwd := (Vector3.BACK - up * up.dot(Vector3.BACK)).normalized()
	var flat := Basis(up.cross(fwd), up, fwd)
	if _skirt:
		# Coat tails and cloak hang straight down from the hips and gather on the ground
		var hy: float = (gi * _skirt.position).y
		_skirt.basis = Basis(flat.x, flat.y * clampf(hy / HIP_Y, 0.3, 1.0), flat.z)
	var go := Vector3(going.x, 0.0, going.y)
	var amp := clampf(stride * 6.0, 0.0, 1.0)   # full steps from half a metre a second (stride is pace / 3)
	var w := smoothstep(0.0, 0.35, crouch)
	for i in 2:
		var hip: Node3D = _legs[i]
		var hg: Vector3 = gi * hip.position
		var f := fposmod(trod / (STEP * 2.0) + 0.5 * i, 1.0)
		var off := 0.0
		var lift := 0.0
		if f < 0.5:
			off = lerpf(STEP * 0.5, -STEP * 0.5, f / 0.5)   # on the ground, going back under the body
		else:
			var u := (f - 0.5) / 0.5
			off = lerpf(-STEP * 0.5, STEP * 0.5, smoothstep(0.0, 1.0, u))   # lifted and brought through
			lift = sin(u * PI) * 0.08
		var foot := Vector3(hg.x * 1.2, 0.1 + lift * amp, hg.z + (0.12 if i == 0 else -0.04)) + go * off * amp
		var to: Vector3 = gt * foot - hip.position
		var d := clampf(to.length(), 0.08, THIGH + SHIN - 0.002)
		var dn := to.normalized()
		var sd := (Vector3.RIGHT - dn * dn.dot(Vector3.RIGHT)).normalized()
		var a := acos(clampf((THIGH * THIGH + d * d - SHIN * SHIN) / (2.0 * THIGH * d), -1.0, 1.0))
		var bend := PI - acos(clampf((THIGH * THIGH + SHIN * SHIN - d * d) / (2.0 * THIGH * SHIN), -1.0, 1.0))
		var hb := Basis(sd, -dn, sd.cross(-dn)) * Basis(Vector3.RIGHT, -a)
		var kb := Basis(Vector3.RIGHT, bend)
		hip.basis = Basis(hip.basis.get_rotation_quaternion().slerp(hb.get_rotation_quaternion(), w))
		_knees[i].basis = Basis(Vector3.RIGHT, bend * w)
		var ab := (hb * kb).inverse() * flat
		_ankles[i].basis = Basis(Quaternion.IDENTITY.slerp(ab.get_rotation_quaternion(), w))


## A piece's material: one of each colour and kind shared by every figure (a figure asked for ninety new ones before,
## most of its making when it was built near someone). fresh: one of its own, to be changed after (a lamp's glow).
static var _mats := {}

func _mat(c: Color, metal := 0.0, rough := 0.7, kind := K_PLAIN, fresh := false) -> StandardMaterial3D:
	var key := Vector4i(c.to_rgba32(), int(metal * 1000.0), int(rough * 1000.0), kind)
	if not fresh:
		var got = _mats.get(key)
		if got != null:
			return got
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if kind != K_PLAIN:
		m.set_meta("kind", kind)
	if not fresh and _mats.size() < 20000:
		_mats[key] = m
	return m


## Armour over the coat (GEAR: armour, helm, hands, shins). The plates are drawn as metal in the figure's own paint
## (K_METAL, not shining), so they join the rest and cost no more to draw.
func _armour(L: Dictionary, w: float, head: Node3D, leather: Material, brass: Material) -> void:
	var a := int(L.get("armour", 0))
	var lo: Node3D = _skirt if _skirt else self
	var lo_y := HIP_Y if _skirt else 0.0
	var strap := _mat(Color(0.16, 0.11, 0.07), 0.0, 0.8, K_LEATHER)
	match a:
		1:
			# bone mail: rows of bone plates sewn on leather, front and back, bone caps on the shoulders
			var bone := _mat(Color(0.84, 0.8, 0.7), 0.0, 0.6, K_PLAIN)
			_box(self, Vector3(0.43 * w, 0.48, 0.28), Vector3(0, 1.2, 0), strap)
			for z in [1.0, -1.0]:
				for row in 5:
					for col in 3:
						var x := (col - 1) * 0.125 * w + (0.03 if row % 2 == 1 else 0.0)
						_box(self, Vector3(0.11 * w, 0.075, 0.02), Vector3(x, 1.02 + row * 0.085, 0.148 * z), bone, Vector3(0.12 * z, 0, 0))
			for sh in _arms:
				_sphere(sh, 0.075, Vector3(0, -0.02, 0), bone).scale = Vector3(1.05, 0.8, 1.05)
				_box(sh, Vector3(0.13, 0.07, 0.14), Vector3(0, -0.1, 0), bone)
		2:
			# scrap plate: iron from before the fall hammered to fit, no two plates alike, riveted on straps
			var rust := _mat(Color(0.45, 0.3, 0.2), 0.0, 0.75, K_METAL)
			var grey := _mat(Color(0.34, 0.34, 0.35), 0.0, 0.6, K_METAL)
			_box(self, Vector3(0.44 * w, 0.34, 0.05), Vector3(0, 1.3, 0.14), rust, Vector3(0.05, 0, 0.03))
			_box(self, Vector3(0.38 * w, 0.17, 0.045), Vector3(0.02, 1.06, 0.145), grey, Vector3(-0.04, 0, -0.06))
			_box(self, Vector3(0.44 * w, 0.48, 0.045), Vector3(0, 1.22, -0.14), grey)
			for i in 4:
				_box(self, Vector3(0.022, 0.022, 0.012), Vector3((-0.15 + i * 0.1) * w, 1.44, 0.168), brass)
			for side in [-1, 1]:
				_box(self, Vector3(0.03, 0.5, 0.29), Vector3(0.2 * side * w, 1.2, 0), strap)
			for sh in _arms:
				_box(sh, Vector3(0.17, 0.09, 0.18), Vector3(0, 0.0, 0), rust, Vector3(0, 0, 0.25 * (1 if sh == _arms[1] else -1)))
		3:
			# salt-crust plate: iron cured white, a ridged breastplate, two lames at each shoulder, tassets over the hips
			var salt := _mat(Color(0.74, 0.73, 0.7), 0.0, 0.55, K_METAL)
			var crust := _mat(Color(0.92, 0.91, 0.87), 0.0, 0.95, K_PLAIN)
			_box(self, Vector3(0.45 * w, 0.42, 0.05), Vector3(0, 1.25, 0.145), salt)
			_box(self, Vector3(0.04, 0.4, 0.03), Vector3(0, 1.25, 0.175), salt)   # its ridge
			_box(self, Vector3(0.45 * w, 0.5, 0.05), Vector3(0, 1.22, -0.145), salt)
			for i in 5:
				_box(self, Vector3(0.05, 0.03, 0.01), Vector3((-0.16 + i * 0.08) * w, 1.1 + float(i % 3) * 0.11, 0.172), crust)
			for side in [-1, 1]:
				_box(lo, Vector3(0.18 * w, 0.2, 0.04), Vector3(0.11 * side * w, 0.84 - lo_y, 0.15), salt, Vector3(-0.08, 0, 0.1 * side))
			for sh in _arms:
				var s := 1.0 if sh == _arms[1] else -1.0
				_box(sh, Vector3(0.18, 0.08, 0.19), Vector3(0, 0.01, 0), salt, Vector3(0, 0, 0.3 * s))
				_box(sh, Vector3(0.16, 0.07, 0.17), Vector3(0.015 * s, -0.07, 0), salt, Vector3(0, 0, 0.2 * s))
		4:
			# obsidian plate: black glass set in an iron frame, front and back, black pauldrons
			var iron := _mat(Color(0.2, 0.2, 0.21), 0.0, 0.6, K_METAL)
			var glass := _mat(Color(0.05, 0.05, 0.07), 0.0, 0.12, K_PLAIN)
			_box(self, Vector3(0.45 * w, 0.46, 0.05), Vector3(0, 1.23, 0.145), iron)
			_box(self, Vector3(0.45 * w, 0.48, 0.05), Vector3(0, 1.22, -0.145), iron)
			for row in 3:
				for col in 2:
					_box(self, Vector3(0.15 * w, 0.12, 0.02), Vector3((col - 0.5) * 0.18 * w, 1.08 + row * 0.14, 0.175), glass, Vector3(0, 0, 0.06 * (col * 2 - 1)))
			for sh in _arms:
				var s := 1.0 if sh == _arms[1] else -1.0
				_box(sh, Vector3(0.18, 0.1, 0.19), Vector3(0, 0.0, 0), iron, Vector3(0, 0, 0.3 * s))
				_box(sh, Vector3(0.12, 0.05, 0.15), Vector3(0.02 * s, 0.05, 0), glass, Vector3(0, 0, 0.3 * s))
		5:
			# far plate: ice iron on a frame of steppe horn, a fur collar against the cold
			var ice := _mat(Color(0.56, 0.63, 0.7), 0.0, 0.5, K_METAL)
			var horn := _mat(Color(0.88, 0.83, 0.68), 0.0, 0.5, K_PLAIN)
			var fur := _mat(Color(0.62, 0.56, 0.48), 0.0, 1.0, K_FELT)
			_box(self, Vector3(0.45 * w, 0.44, 0.05), Vector3(0, 1.24, 0.145), ice)
			_box(self, Vector3(0.45 * w, 0.48, 0.05), Vector3(0, 1.22, -0.145), ice)
			for i in 3:
				_box(self, Vector3(0.43 * w, 0.025, 0.02), Vector3(0, 1.1 + i * 0.12, 0.175), horn)
			_cyl(self, 0.15 * w, 0.09, Vector3(0, 1.52, 0), fur, Vector3.ZERO, 0.19 * w)
			for sh in _arms:
				var s := 1.0 if sh == _arms[1] else -1.0
				_box(sh, Vector3(0.19, 0.09, 0.2), Vector3(0, 0.0, 0), ice, Vector3(0, 0, 0.3 * s))
				_box(sh, Vector3(0.2, 0.03, 0.21), Vector3(0.0, -0.05, 0), horn, Vector3(0, 0, 0.3 * s))
		6, 7:
			# a weave vest: front and back panels in a drab cover, cut away at the shoulders and under the arms,
			# its straps over the shoulders and round the sides, pouches low on the front; plated, thicker, with
			# the plate's square showing through its pocket, front and back
			var drab := _mat(Color(0.4, 0.39, 0.28), 0.0, 0.95, K_CLOTH)
			var drab2 := _mat(Color(0.31, 0.3, 0.22), 0.0, 0.95, K_CLOTH)
			var t := 0.06 if a == 6 else 0.08
			for z in [1.0, -1.0]:
				_box(self, Vector3(0.36 * w, 0.36, t), Vector3(0, 1.25, (0.13 + t * 0.5) * z), drab)
				if a == 7:
					_box(self, Vector3(0.26 * w, 0.26, 0.02), Vector3(0, 1.29, (0.135 + t) * z), drab2)
			for side in [-1, 1]:
				_box(self, Vector3(0.06, 0.04, 0.3), Vector3(0.08 * side * w, 1.46, 0), drab2)   # over the shoulder
				_box(self, Vector3(0.05, 0.1, 0.3), Vector3(0.19 * side * w, 1.13, 0), drab2)    # round the side, low
			for i in 3:
				_box(self, Vector3(0.085, 0.1, 0.05), Vector3((i - 1) * 0.1 * w, 1.1, 0.13 + t + 0.02), drab2)   # pouches
			_box(self, Vector3(0.09, 0.05, 0.012), Vector3(-0.08 * w, 1.37, 0.13 + t + 0.004), _mat(Color(0.55, 0.52, 0.42), 0.0, 1.0, K_CLOTH))   # a patch, sewn on
	# A weave helmet over a bare head: its shell in a drab cover, a lip at the brow, the chin strap
	if int(L.get("helm", 0)) == 1:
		var cover := _mat(Color(0.37, 0.37, 0.27), 0.0, 0.95, K_CLOTH)
		var shell := _sphere(head, 0.148, Vector3(0, 0.04, -0.008), cover)
		shell.scale = Vector3(1.0, 0.92, 1.06)
		_box(head, Vector3(0.2, 0.05, 0.03), Vector3(0, 0.07, 0.14), _mat(Color(0.28, 0.28, 0.2), 0.0, 0.95, K_CLOTH))   # its band, for leaves and rag
		_box(head, Vector3(0.24, 0.02, 0.05), Vector3(0, 0.035, 0.13), cover, Vector3(0.25, 0, 0))
		for side in [-1, 1]:
			_box(head, Vector3(0.012, 0.13, 0.015), Vector3(0.115 * side, -0.05, 0.035), strap, Vector3(-0.3, 0, 0))
	# Iron vambraces over the forearms
	if int(L.get("hands", 0)) == 2:
		var iron := _mat(Color(0.36, 0.36, 0.37), 0.0, 0.55, K_METAL)
		for sh in _arms:
			_box(sh, Vector3(0.125, 0.2, 0.135), Vector3(0, -0.43, 0), iron)
			_box(sh, Vector3(0.13, 0.03, 0.14), Vector3(0, -0.34, 0), strap)
	# Iron greaves over the shins
	if int(L.get("shins", 0)) == 1:
		var iron := _mat(Color(0.36, 0.36, 0.37), 0.0, 0.55, K_METAL)
		if bends:
			for k in _knees:
				_box(k, Vector3(0.12 * w, 0.3, 0.05), Vector3(0, -0.2, 0.075), iron)
				_box(k, Vector3(0.1 * w, 0.07, 0.05), Vector3(0, 0.0, 0.085), iron)   # over the knee
		else:
			for hp in _legs:
				_box(hp, Vector3(0.12 * w, 0.3, 0.05), Vector3(0, -0.64, 0.075), iron)
				_box(hp, Vector3(0.1 * w, 0.07, 0.05), Vector3(0, -0.44, 0.085), iron)


## A named person's own piece (SIGS): Maud's salt-key on its cord and her grey shawl with the red border,
## Tobin's digger's apron crusted white and the pinch of salt in his fingers, Wren's long rifle on her back
## and the bracer she cuts her tally into.
func _signature(L: Dictionary, w: float, leather: Material) -> void:
	match str(L.get("sig", "")):
		"maud":
			var shawl := _mat(Color(0.47, 0.46, 0.43), 0.0, 1.0, K_FELT)
			var red := _mat(Color(0.62, 0.2, 0.14), 0.0, 0.95, K_CLOTH)
			_box(self, Vector3(0.54 * w, 0.16, 0.32), Vector3(0, 1.45, -0.005), shawl)
			_box(self, Vector3(0.56 * w, 0.035, 0.335), Vector3(0, 1.37, -0.005), red)
			for side in [-1, 1]:
				_box(self, Vector3(0.12, 0.34, 0.03), Vector3(0.09 * side, 1.27, 0.15), shawl, Vector3(0, 0, -0.18 * side))
				_box(self, Vector3(0.125, 0.03, 0.035), Vector3(0.12 * side, 1.1, 0.151), red, Vector3(0, 0, -0.18 * side))
			_box(self, Vector3(0.008, 0.22, 0.008), Vector3(0, 1.43, 0.163), _mat(Color(0.18, 0.13, 0.09), 0.0, 0.9, K_LEATHER))
			var brass := _mat(Color(0.74, 0.6, 0.32), 0.0, 0.4, K_METAL)
			_cyl(self, 0.018, 0.008, Vector3(0, 1.31, 0.167), brass)
			_box(self, Vector3(0.012, 0.075, 0.008), Vector3(0, 1.26, 0.167), brass)
			_box(self, Vector3(0.03, 0.012, 0.008), Vector3(0.012, 1.23, 0.167), brass)
		"tobin":
			var crust := _mat(Color(0.92, 0.91, 0.87), 0.0, 1.0, K_FELT)
			_box(self, Vector3(0.34 * w, 0.07, 0.006), Vector3(0, 0.49, 0.168), crust)
			_box(self, Vector3(0.12, 0.05, 0.006), Vector3(-0.06 * w, 0.62, 0.168), crust)
			_box(self, Vector3(0.08, 0.04, 0.006), Vector3(0.09 * w, 0.75, 0.168), crust)
			if _arms.size() > 1:
				_sphere(_arms[1], 0.018, Vector3(0.0, -0.6, 0.045), crust)
		"wren":
			var steel := _mat(Color(0.16, 0.16, 0.17), 0.0, 0.45, K_METAL)
			var wood := _mat(Color(0.36, 0.22, 0.12), 0.0, 0.6, K_LEATHER)
			var back := Node3D.new()
			back.position = Vector3(0, 1.15, -0.19)
			back.rotation.z = 0.75
			add_child(back)
			_cyl(back, 0.014, 0.75, Vector3(0, 0.38, 0), steel, Vector3.ZERO)
			_box(back, Vector3(0.05, 0.42, 0.06), Vector3(0, -0.18, 0), wood)
			_box(back, Vector3(0.045, 0.18, 0.08), Vector3(0, -0.45, 0), wood)
			_box(self, Vector3(0.03, 0.62, 0.015), Vector3(0, 1.2, 0.135), leather, Vector3(0, 0, -0.75))
			# (laid on the body itself, so the rifle joins the body's one mesh)
			for c in back.get_children():
				var t: Transform3D = back.transform * (c as Node3D).transform
				back.remove_child(c)
				add_child(c)
				(c as Node3D).transform = t
			remove_child(back)
			back.free()
			if not _arms.is_empty():
				_box(_arms[0], Vector3(0.126, 0.17, 0.136), Vector3(0, -0.42, 0), leather)
				var cut := _mat(Color(0.62, 0.5, 0.36), 0.0, 0.9, K_LEATHER)
				for i in 5:
					_box(_arms[0], Vector3(0.004, 0.035, 0.004), Vector3(-0.03 + i * 0.015, -0.42, 0.069), cut)


## A turned-down collar at the neck of a coat
func _collar(m: Material, w: float) -> void:
	for side in [-1, 1]:
		_box(self, Vector3(0.1 * w, 0.1, 0.025), Vector3(0.065 * side, 1.5, 0.14), m, Vector3(0, 0, 0.5 * side))   # (clear of the trim's yoke: they flickered as one)


func _box(p: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi


func _sphere(p: Node3D, r: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	p.add_child(mi)
	return mi


func _cyl(p: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3(PI / 2, 0, 0), r_bottom := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r if r_bottom < 0.0 else r_bottom
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi


# ------------------------------------------------------------------ the figure baked, for a crowd seen from afar

## The body of this look as one mesh, for the middle of a crowd (WCityCrowd, 40 to 150 m): the same pieces, the
## same colours and the same proportions as the figure itself, with rounder pieces drawn more coarsely and the
## smallest (eyes, brows, buttons, the mouth) left off, as they are lost at that range anyway. What the look
## carries in the hand is left off too. Each vertex keeps which part it moves with (UV.x: 0 the body and head,
## 1 and 2 the legs, 3 and 4 the arms), what it is made of (UV.y, a K_* kind) and, as the figure's own mesh, its
## height at rest and its land's dust (UV2), so scripts/folk_far.gdshader can swing the limbs and dust the hems.
static var _baked := {}


static func baked(l) -> ArrayMesh:
	var L := clean(l)
	L.held = 0
	var key := str(L)
	if _baked.has(key):
		return _baked[key]
	var f := Figure.new()
	f.look = L
	no_join = true
	f.rebuild()
	no_join = false
	var bones := {f: 0, f.head_node: 0}
	for i in f._legs.size():
		bones[f._legs[i]] = 1 + i
	for i in f._arms.size():
		bones[f._arms[i]] = 3 + i
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	var dust := float(L.get("dust", 0))
	for c in f.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not (mi.mesh is PrimitiveMesh) or not (mi.material_override is StandardMaterial3D) or mi == f._mouth:
			continue
		var pm := mi.mesh as PrimitiveMesh
		var ab := pm.get_aabb()
		if ab.size[ab.get_longest_axis_index()] < 0.035:
			continue   # an eye, a brow, a button: nothing at forty metres
		# The part it moves with, and where it stands on the figure at rest
		var bone := 0
		var q: Node = mi.get_parent()
		while q != null and q != f and not bones.has(q):
			q = q.get_parent()
		if bones.has(q):
			bone = int(bones[q])
		var to_fig := Transform3D()
		var p: Node = mi
		while p != f and p is Node3D:
			to_fig = (p as Node3D).transform * to_fig
			p = p.get_parent()
		var low := pm
		if pm is SphereMesh:
			low = pm.duplicate()
			(low as SphereMesh).radial_segments = 8
			(low as SphereMesh).rings = 4
		elif pm is CylinderMesh:
			low = pm.duplicate()
			(low as CylinderMesh).radial_segments = 8
		var a: Array = low.get_mesh_arrays()
		var m := mi.material_override as StandardMaterial3D
		var col: Color = m.albedo_color
		if m.emission_enabled:
			col = m.emission   # a lamp at the belt still glows a little, as a bright patch
		var kind := float(m.get_meta("kind", K_METAL if m.metallic > 0.0 else K_PLAIN))
		var nb: Basis = to_fig.basis.inverse().transposed()
		var base := verts.size()
		# (0.53: whole arrays at once where the engine can do it, where each vertex was five appends; a baked body
		# was ~2 ms, two a frame on coming into the city, the towns bench's worst few seconds)
		var vv: PackedVector3Array = to_fig * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var nn: PackedVector3Array = Transform3D(nb, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		var nv := vv.size()
		var u2 := PackedVector2Array()
		u2.resize(nv)
		for i in nv:
			nn[i] = nn[i].normalized()
			u2[i] = Vector2(vv[i].y, dust)
		verts.append_array(vv)
		norms.append_array(nn)
		uv2s.append_array(u2)
		var cc := PackedColorArray()
		cc.resize(nv)
		cc.fill(col)
		cols.append_array(cc)
		var uu := PackedVector2Array()
		uu.resize(nv)
		uu.fill(Vector2(bone, kind))
		uvs.append_array(uu)
		var ii = a[Mesh.ARRAY_INDEX]
		var ix := PackedInt32Array()
		if ii == null or (ii as PackedInt32Array).is_empty():
			ix.resize(nv)
			for i in nv:
				ix[i] = base + i
		else:
			ix = (ii as PackedInt32Array).duplicate()
			if base > 0:
				for i in ix.size():
					ix[i] += base
		idx.append_array(ix)
	f.free()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_baked[key] = am
	return am
