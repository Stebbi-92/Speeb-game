class_name SculptForm
extends Node3D
## A form drawn wholly in code (Stefan, 25 December: "B near, C far"): bones made in code, one skin melted
## from rounded parts over them and weighted to them, and a shader that paints it (scripts/form_paint.gdshaderinc).
## Near, it is posed every frame here: gait cycles with its feet set down on the ground and held there while
## the body goes on, each leg reaching its foot by two bones. Far, it is hidden and FormCrowd draws it instead,
## every far form of a kind in one MultiMesh, playing the same moves baked into a texture.
## The skins and the baked moves are made by tools/make_forms.gd into assets/models/foes/sculpt/, from the
## parts below, so the form, its skin and its crowd never drift apart. The first is the Ash Stalker.

const DIR := "res://assets/models/foes/sculpt/"
const FRAMES := 20                       ## baked frames per gait cycle
const GAITS := ["stand", "walk", "run"]  ## baked for the crowd, in this order
static var on := true                    ## forms=old on the command line brings back the old bodies
static var near_m := 32.0                ## nearer than this a form is posed here; further, the crowd draws it
static var _kinds := {}

var kind := "stalker"
var gait := "stand"
var ph := 0.0                ## its gait's phase, 0..1
var pace := 0.0              ## metres a second, from its owner
var strike := -1.0           ## 0..1 through a pounce, or -1
var dead := false            ## fallen: it holds its last pose and is drawn as itself, near or far
var climb := false           ## on a wall: its feet go where its gait puts them, with no ground to find
var far := false
var skel: Skeleton3D
var mesh: MeshInstance3D
var _d: Dictionary           ## the kind's data (see data())
var _loc: Array = []         ## each bone's local pose this frame
var _glob: Array = []        ## and in the form's own space
var _off := 0.0              ## its own place in the stride, so a pack does not step together
var toes := []               ## (testing aid) each foot this frame, in its own space: [place, down]
var ground_at := Callable()  ## (x, z) -> the ground's height in the world there; unset, level with where it stands
var _was_at := Vector3.INF
var _way := Vector2(0, 1)    ## the way it goes, in its own space
var _feet := []              ## per leg: [where it is held in the world (or null), where it left the ground (own space, or null)]


# ---------------------------------------------------------------- the forms

## Ash Stalker: the Order's runners, still carrying a message no one will read. A lean, low runner of ash and
## bone, the ribs and spine standing out of a charred hide, long arms with flat hands and elbows behind (a
## person's arms gone wrong), a cat's lean skull. Its eyes are the Ash Plains' warning hue.
## bones: [name, parent, rest place]; caps: [bone, a, b, r1, r2, material, rigid]; legs: chain, home (x, z),
## ankle above the toe, which way the knee bows, lift, toe at rest.
static func stalker() -> Dictionary:
	var B := [["body", "", Vector3(0, .6, 0)], ["pelvis", "body", Vector3(0, .6, -.4)], ["spine", "body", Vector3(0, .64, -.05)],
		["chest", "spine", Vector3(0, .63, .3)], ["neck", "chest", Vector3(0, .68, .5)], ["head", "neck", Vector3(0, .78, .66)],
		["jaw", "head", Vector3(0, .73, .7)], ["tail1", "pelvis", Vector3(0, .64, -.56)], ["tail2", "tail1", Vector3(0, .6, -.86)],
		["tail3", "tail2", Vector3(0, .53, -1.14)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("chest", Vector3(0, .65, .34), Vector3(0, .62, .08), .12, .1)
	cap.call("spine", Vector3(0, .62, .1), Vector3(0, .61, -.28), .085, .08)
	cap.call("pelvis", Vector3(0, .62, -.28), Vector3(0, .62, -.5), .095, .1)
	for i in 5:   # the starved ribs stand out of the hide
		var z := .4 - i * .07
		var y := .66 - i * .005
		for s in [-1.0, 1.0]:
			cap.call("chest", Vector3(s * .03, y + .1, z - .02), Vector3(s * .145, y - .01, z), .02, .018, 1)
			cap.call("chest", Vector3(s * .145, y - .01, z), Vector3(s * .09, y - .12, z + .04), .018, .014, 1)
	var z := .42
	while z > -.6:
		var y := .73 + .02 * cos(z * 3.0)
		cap.call("chest" if z > .1 else ("spine" if z > -.3 else "pelvis"), Vector3(0, y, z), Vector3(0, y, z), .032, .032, 1)
		z -= .11
	cap.call("neck", Vector3(0, .66, .44), Vector3(0, .76, .64), .07, .055)
	cap.call("head", Vector3(0, .8, .64), Vector3(0, .78, .82), .095, .06, 1)
	cap.call("head", Vector3(0, .76, .8), Vector3(0, .74, .9), .045, .03, 1)
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .055, .85, .66), Vector3(s * .09, .97, .62), .035, .006)   # ears
		cap.call("head", Vector3(s * .045, .815, .78), Vector3(s * .045, .815, .78), .021, .021, 3, true)   # eyes
		for t in 2:
			var tx: float = s * (.022 + t * .012)
			cap.call("jaw", Vector3(tx, .715, .86 - t * .04), Vector3(tx, .685, .865 - t * .04), .008, .002, 7, true)
	cap.call("jaw", Vector3(0, .71, .7), Vector3(0, .705, .86), .04, .028, 1)
	cap.call("tail1", Vector3(0, .64, -.55), Vector3(0, .6, -.86), .045, .035)
	cap.call("tail2", Vector3(0, .6, -.86), Vector3(0, .53, -1.14), .035, .022)
	cap.call("tail3", Vector3(0, .53, -1.14), Vector3(0, .47, -1.38), .022, .008)
	var legs := []
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		B.append(["thigh" + S, "pelvis", Vector3(s * .12, .6, -.45)])
		B.append(["shin" + S, "thigh" + S, Vector3(s * .15, .34, -.3)])
		B.append(["meta" + S, "shin" + S, Vector3(s * .15, .15, -.53)])
		cap.call("thigh" + S, Vector3(s * .12, .6, -.43), Vector3(s * .15, .36, -.31), .085, .05)
		cap.call("shin" + S, Vector3(s * .15, .34, -.3), Vector3(s * .15, .15, -.53), .042, .03)
		cap.call("shin" + S, Vector3(s * .15, .34, -.3), Vector3(s * .15, .34, -.3), .038, .038, 1)
		cap.call("meta" + S, Vector3(s * .15, .15, -.53), Vector3(s * .15, .02, -.46), .03, .035)
		cap.call("meta" + S, Vector3(s * .15, .02, -.46), Vector3(s * .15, .02, -.43), .04, .036)
		for d in [-1.0, 0.0, 1.0]:
			cap.call("meta" + S, Vector3(s * .15 + d * .025, .02, -.41), Vector3(s * .15 + d * .03, .0, -.36), .011, .002, 7, true)
		legs.append({"chain": ["thigh" + S, "shin" + S, "meta" + S], "home": Vector2(s * .15, -.44), "up": Vector3(0, .15, -.07),
			"pole": Vector3(0, 0, 1), "lift": .12, "end": Vector3(s * .15, 0, -.43)})
		B.append(["arm" + S, "chest", Vector3(s * .14, .6, .34)])
		B.append(["fore" + S, "arm" + S, Vector3(s * .17, .34, .25)])
		B.append(["hand" + S, "fore" + S, Vector3(s * .16, .08, .34)])
		cap.call("arm" + S, Vector3(s * .13, .62, .36), Vector3(s * .17, .34, .25), .075, .042)
		cap.call("fore" + S, Vector3(s * .17, .34, .25), Vector3(s * .16, .08, .34), .038, .028)
		cap.call("fore" + S, Vector3(s * .17, .34, .25), Vector3(s * .17, .34, .25), .036, .036, 1)
		cap.call("hand" + S, Vector3(s * .16, .08, .34), Vector3(s * .16, .02, .4), .028, .034)
		for d in [-1.0, 0.0, 1.0]:
			cap.call("hand" + S, Vector3(s * .16, .02, .4), Vector3(s * .16 + d * .04, .012, .47), .014, .01, 1)
			cap.call("hand" + S, Vector3(s * .16 + d * .04, .012, .47), Vector3(s * .16 + d * .046, .0, .5), .008, .002, 7, true)
		legs.append({"chain": ["arm" + S, "fore" + S, "hand" + S], "home": Vector2(s * .16, .42), "up": Vector3(0, .08, -.06),
			"pole": Vector3(0, -.2, -1), "lift": .1, "end": Vector3(s * .16, 0, .42)})
	return {"key": "stalker", "warn": Color("e0762e"), "cell": .016, "k": .035, "sigma": .022, "bones": B, "caps": C, "legs": legs,
		# v: the pace a gait is drawn for (m/s), f: strides a second, duty: how long each foot is down, off: each leg's place
		# (hind L, fore L, hind R, fore R: a cat's walk; a bound when it runs)
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .6, "off": [0, .5, .25, .75]},
			"walk": {"v": 1.05, "f": 1.0, "duty": .64, "off": [0, .25, .5, .75]},
			"run": {"v": 5.2, "f": 2.6, "duty": .36, "off": [0, .52, .1, .62]},
			"strike": {"v": 0.0, "f": 1.0 / 1.6, "duty": 1.0, "off": [0, 0, 0, 0]}}}


## Bone Hauler: the oil carters, who hauled the Lantern Well's barrels up to the beacons and kept hauling when
## the carts were stopped. A massive figure of bones bound with ash, leaning into its load: great shoulder plates,
## a cage of ribs, a heavy skull low on its neck, and long arms of paired bones. It drags its sledge of barrels
## (SculptForm.load_mesh) by a rope over its shoulder, and sets it down before it charges.
## arms: chains the pose reaches with its hands (not walked on).
static func hauler() -> Dictionary:
	var B := [["body", "", Vector3(0, 1.12, 0)], ["pelvis", "body", Vector3(0, 1.12, 0)], ["spine", "pelvis", Vector3(0, 1.4, .06)],
		["chest", "spine", Vector3(0, 1.72, .22)], ["neck", "chest", Vector3(0, 1.92, .42)], ["head", "neck", Vector3(0, 2.0, .56)],
		["jaw", "head", Vector3(0, 1.92, .62)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("pelvis", Vector3(-.17, 1.13, 0), Vector3(.17, 1.13, 0), .13, .13, 1)
	cap.call("pelvis", Vector3(0, 1.1, -.05), Vector3(0, 1.4, .05), .13, .11)
	cap.call("spine", Vector3(0, 1.38, .04), Vector3(0, 1.7, .2), .11, .14)
	var y := 1.2
	while y < 1.85:   # the spine's knuckles stand out of the back
		var bz := -.08 + (y - 1.2) * .35
		cap.call("pelvis" if y < 1.42 else ("spine" if y < 1.68 else "chest"), Vector3(0, y, bz), Vector3(0, y, bz), .055, .055, 1)
		y += .09
	cap.call("chest", Vector3(0, 1.6, .25), Vector3(0, 1.82, .3), .24, .26)
	for i in 6:   # the cage of ribs
		var ry := 1.92 - i * .085
		for s in [-1.0, 1.0]:
			cap.call("chest", Vector3(s * .06, ry + .04, .02), Vector3(s * .33, ry, .22), .035, .032, 1)
			cap.call("chest", Vector3(s * .33, ry, .22), Vector3(s * .12, ry - .07, .52), .032, .026, 1)
	cap.call("neck", Vector3(0, 1.85, .34), Vector3(0, 1.98, .54), .085, .075)
	cap.call("head", Vector3(0, 2.03, .54), Vector3(0, 2.02, .62), .14, .12, 1)
	cap.call("head", Vector3(0, 1.97, .63), Vector3(0, 1.93, .7), .08, .06, 1)
	cap.call("jaw", Vector3(0, 1.9, .58), Vector3(0, 1.86, .7), .075, .055, 1)
	cap.call("head", Vector3(-.085, 2.075, .7), Vector3(.085, 2.075, .7), .032, .032, 1)   # the brow
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .056, 2.02, .715), Vector3(s * .056, 2.02, .715), .042, .042, 2)   # the sockets, black
		cap.call("head", Vector3(s * .056, 2.02, .74), Vector3(s * .056, 2.02, .74), .024, .024, 3, true)   # eyes
		cap.call("head", Vector3(s * .1, 1.95, .66), Vector3(s * .08, 1.93, .71), .03, .022, 1)   # cheekbones
		for t in 3:
			var tx: float = s * (.015 + t * .02)
			cap.call("jaw", Vector3(tx, 1.89, .72 - t * .015), Vector3(tx, 1.86, .725 - t * .015), .011, .004, 7, true)
	var legs := []
	var arms := []
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		B.append(["thigh" + S, "pelvis", Vector3(s * .2, 1.1, 0)])
		B.append(["shin" + S, "thigh" + S, Vector3(s * .24, .6, .1)])
		B.append(["foot" + S, "shin" + S, Vector3(s * .25, .12, -.02)])
		cap.call("thigh" + S, Vector3(s * .2, 1.1, 0), Vector3(s * .24, .62, .1), .075, .06, 1)
		cap.call("thigh" + S, Vector3(s * .2, 1.06, -.06), Vector3(s * .23, .7, 0), .13, .085)
		cap.call("thigh" + S, Vector3(s * .212, .95, -.04), Vector3(s * .216, .89, -.03), .155, .15, 4, true)   # bound with rope (never melted in: between ash and rope the paint would pass through bone, tar and eye)
		cap.call("shin" + S, Vector3(s * .24, .6, .1), Vector3(s * .24, .6, .1), .085, .085, 1)
		cap.call("shin" + S, Vector3(s * .248, .4, .01), Vector3(s * .25, .35, 0), .08, .078, 4, true)
		cap.call("shin" + S, Vector3(s * .225, .58, .08), Vector3(s * .235, .14, -.02), .04, .035, 1)
		cap.call("shin" + S, Vector3(s * .265, .58, .08), Vector3(s * .27, .14, -.02), .035, .03, 1)
		cap.call("shin" + S, Vector3(s * .25, .52, .03), Vector3(s * .25, .22, -.04), .07, .045)
		cap.call("foot" + S, Vector3(s * .25, .12, -.04), Vector3(s * .25, .04, .18), .075, .06, 1)
		for d in [-1.0, 0.0, 1.0]:
			cap.call("foot" + S, Vector3(s * .25 + d * .045, .04, .2), Vector3(s * .25 + d * .05, .02, .3), .028, .016, 1, true)
		legs.append({"chain": ["thigh" + S, "shin" + S, "foot" + S], "home": Vector2(s * .25, .2), "up": Vector3(0, .1, -.22),
			"pole": Vector3(0, 0, 1), "lift": .14, "end": Vector3(s * .25, .02, .2)})
		B.append(["arm" + S, "chest", Vector3(s * .4, 1.84, .24)])
		B.append(["fore" + S, "arm" + S, Vector3(s * .52, 1.42, .3)])
		B.append(["hand" + S, "fore" + S, Vector3(s * .54, 1.02, .36)])
		cap.call("arm" + S, Vector3(s * .38, 1.86, .2), Vector3(s * .4, 1.86, .2), .13, .12, 1)   # great shoulder plates of bone
		cap.call("arm" + S, Vector3(s * .4, 1.84, .24), Vector3(s * .52, 1.42, .3), .085, .065, 1)
		cap.call("arm" + S, Vector3(s * .42, 1.78, .2), Vector3(s * .5, 1.5, .26), .11, .07)
		cap.call("arm" + S, Vector3(s * .45, 1.66, .23), Vector3(s * .47, 1.6, .245), .125, .12, 4, true)
		cap.call("fore" + S, Vector3(s * .5, 1.42, .3), Vector3(s * .52, 1.04, .36), .04, .035, 1)
		cap.call("fore" + S, Vector3(s * .535, 1.2, .33), Vector3(s * .54, 1.15, .34), .062, .062, 4, true)
		cap.call("fore" + S, Vector3(s * .55, 1.42, .3), Vector3(s * .57, 1.04, .36), .035, .03, 1)
		cap.call("fore" + S, Vector3(s * .52, 1.42, .3), Vector3(s * .52, 1.42, .3), .07, .07, 1)
		cap.call("hand" + S, Vector3(s * .54, 1.02, .36), Vector3(s * .55, .9, .4), .07, .055, 1)
		for d in [-1.0, 0.0, 1.0]:
			cap.call("hand" + S, Vector3(s * .55 + d * .035, .9, .4), Vector3(s * .56 + d * .04, .78, .44), .02, .012, 1, true)
		arms.append({"chain": ["arm" + S, "fore" + S, "hand" + S], "end": Vector3(s * .56, .78, .44)})
	return {"key": "hauler", "warn": Color("e2402a"), "cell": .028, "k": .05, "sigma": .035, "bones": B, "caps": C, "legs": legs, "arms": arms,
		# (its plod is drawn for the game's 2.8 m/s at its size; it runs only when it charges)
		"run_at": 5.0, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.8, "f": .9, "duty": .66, "off": [0, .5]},
			"run": {"v": 6.0, "f": 2.0, "duty": .35, "off": [0, .5]},
			"strike": {"v": 0.0, "f": 1.0 / 1.8, "duty": 1.0, "off": [0, 0]}}}


static func hauler_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	var a := ph_ * TAU
	match g:
		"stand":
			add["body"] = Vector3(0, -.06, 0)
			add["chest"] = Vector3(0, .015 * sin(a * 2.0), 0)
			rot["head"] = Vector3(0, .25 * sin(a), 0)
			rot["spine"] = Vector3(.12, 0, 0)
			hands.append_array([[0, Vector3(-.5, .95, .5), Vector3(-1, 0, -.5)], [1, Vector3(.5, .95, .5), Vector3(1, 0, -.5)]])
		"walk":
			add["body"] = Vector3(0, -.035 * cos(a * 2.0) - .08, 0)
			rot["body"] = Vector3(0, 0, .05 * sin(a))
			rot["spine"] = Vector3(.14, 0, 0)   # leaning into the load
			rot["chest"] = Vector3(.04, .08 * sin(a), 0)
			rot["head"] = Vector3(-.12, 0, 0)
			# the rope over the right shoulder, the left hand on it below
			hands.append_array([[1, Vector3(.34, 1.62, .5), Vector3(1, -.6, -.3)], [0, Vector3(.16, 1.36, .62), Vector3(-1, -.6, 0)]])
		"run":
			add["body"] = Vector3(0, -.06 * cos(a * 2.0) - .14, 0)
			rot["body"] = Vector3(0, 0, .06 * sin(a))
			rot["spine"] = Vector3(.28, 0, 0)
			rot["chest"] = Vector3(.08, .14 * sin(a), 0)
			rot["head"] = Vector3(-.3, 0, 0)
			hands.append_array([[0, Vector3(-.5, 1.1 + .15 * sin(a), .5 + .45 * sin(a)), Vector3(-1, 0, -1)],
				[1, Vector3(.5, 1.1 - .15 * sin(a), .5 - .45 * sin(a)), Vector3(1, 0, -1)]])
		"strike":
			# both fists up over the skull, then down on what is before it
			var up := _sm(0, .45, ph_) * (1.0 - _sm(.5, .6, ph_))
			var down := _sm(.5, .6, ph_) * (1.0 - _sm(.75, 1.0, ph_))
			add["body"] = Vector3(0, -.1 * up - .25 * down, 0)
			rot["spine"] = Vector3(-.25 * up + .6 * down, 0, 0)
			rot["head"] = Vector3(.2 * up - .4 * down, 0, 0)
			var hy := 1.0 + 1.6 * up - .6 * down
			var hz := .4 + .1 * up + .9 * down
			hands.append_array([[0, Vector3(-.12, hy, hz), Vector3(-1, 0, -.4)], [1, Vector3(.12, hy, hz), Vector3(1, 0, -.4)]])
	return []


## Tar Crawler: the marsh children Agathe could not reach, still climbing up out of the tar. A low body of wet,
## shining tar that drips from the belly, lumps of it on the back, six small eyes, and eight long legs, each
## ending in small fingers. Its eyes are the marsh's warning hue.
## A leg with no foot (nofoot) reaches its tip to the ground itself.
static func crawler() -> Dictionary:
	var B := [["body", "", Vector3(0, .42, 0)], ["abdomen", "body", Vector3(0, .46, -.3)], ["head", "body", Vector3(0, .4, .34)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 2, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("body", Vector3(0, .42, .28), Vector3(0, .44, -.05), .17, .2)
	cap.call("abdomen", Vector3(0, .48, -.12), Vector3(0, .47, -.6), .27, .17)
	cap.call("head", Vector3(0, .41, .3), Vector3(0, .38, .48), .12, .08)
	for i in 6:   # drips under the belly
		var x := (1.0 if i % 2 else -1.0) * (.04 + i * .02)
		var z := .1 - i * .11
		cap.call("body" if i < 3 else "abdomen", Vector3(x, .3, z), Vector3(x * 1.2, .14 + i * .01, z - .02), .04, .012)
	for i in 5:   # lumps on the back
		var p := Vector3(sin(i * 2.3) * .12, .7 - i * .02, -.2 - i * .08)
		cap.call("abdomen", p, p, .05 + (i % 2) * .02, .05)
	for e in [[-.05, .46, .48, .024], [.05, .46, .48, .024], [-.09, .44, .44, .017], [.09, .44, .44, .017], [-.03, .5, .45, .014], [.03, .5, .45, .014]]:
		var p := Vector3(e[0], e[1], e[2])
		cap.call("head", p, p, e[3], e[3], 3, true)
	var legs := []
	var off := []
	for i in 4:
		for s in [-1.0, 1.0]:
			var S := ("L" if s < 0 else "R") + str(i)
			var z := .22 - i * .16
			var hip := Vector3(s * .17, .46, z)
			var knee := Vector3(s * .55, .78, z * 1.5 + .02)
			var tip := Vector3(s * .86, 0, z * 1.9 + .05)
			B.append(["fem" + S, "body" if i < 3 else "abdomen", hip])
			B.append(["tib" + S, "fem" + S, knee])
			B.append(["tip" + S, "tib" + S, tip])
			cap.call("fem" + S, hip, knee, .06, .042)
			cap.call("tib" + S, knee, knee, .052, .052)
			cap.call("tib" + S, knee, tip, .04, .014)
			for d in [-1.0, 0.0, 1.0]:   # small fingers
				cap.call("tip" + S, tip, Vector3(tip.x + s * .02, 0, tip.z + d * .035 + .02), .01, .004, 2, true)
			legs.append({"chain": ["fem" + S, "tib" + S, "tip" + S], "home": Vector2(tip.x, tip.z), "up": Vector3.ZERO,
				"pole": Vector3(s * .4, 1, 0), "lift": .16, "end": tip, "nofoot": true})
			off.append(((i + (1 if s > 0 else 0)) % 2) * .5 + i * .04)
	var still := []
	for o in off:
		still.append(0)
	return {"key": "crawler", "warn": Color("8fcb3a"), "cell": .021, "k": .045, "sigma": .03, "bones": B, "caps": C, "legs": legs,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .6, "off": off},
			"walk": {"v": 1.1, "f": 1.5, "duty": .58, "off": off},
			"run": {"v": 3.2, "f": 3.0, "duty": .5, "off": off},
			"strike": {"v": 0.0, "f": 1.0 / 1.6, "duty": 1.0, "off": still}}}


static func crawler_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var feet := []
	rot["abdomen"] = Vector3(.04 * sin(a * 2.0), 0, 0)
	match g:
		"stand":
			add["body"] = Vector3(0, .015 * sin(a * 2.0), 0)
			rot["head"] = Vector3(0, .3 * sin(a), 0)
		"walk", "run":
			add["body"] = Vector3(0, .012 * cos(a * 4.0), 0)
			rot["body"] = Vector3(0, 0, .03 * sin(a * 2.0))
			rot["abdomen"] = Vector3(.04 * sin(a * 2.0), .08 * sin(a), 0)
		"strike":
			# it rears, the fore legs up, and lashes down with them
			var rear := _sm(0, .3, ph_) * (1.0 - _sm(.75, 1.0, ph_))
			var lash := _sm(.4, .5, ph_) * (1.0 - _sm(.55, .8, ph_))
			rot["body"] = Vector3(-.5 * rear + .25 * lash, 0, 0)
			add["body"] = Vector3(0, .12 * rear, .2 * lash)
			for i in 8:
				feet.append([.1 * rear + .35 * lash, .55 * rear - .4 * lash] if i < 2 else [0, 0])
	return feet


static func _sm(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## The body's own movement in a gait, on top of the feet: bob, sway, the spine's flex, the tail.
## rot and add: per bone, a turn (radians about x, y, z) and a shift. Returns the feet's shift and lift (or []).
static func stalker_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var feet := []
	match g:
		"stand":
			add["chest"] = Vector3(0, .008 * sin(a * 2.0), 0)
			rot["head"] = Vector3(.1 * sin(a), .5 * _sm(.2, .3, ph_) - .8 * _sm(.55, .65, ph_) + .3 * _sm(.85, .95, ph_), 0)
		"walk":
			add["body"] = Vector3(0, -.01 * cos(a * 4.0) - .03, 0)
			rot["body"] = Vector3(0, 0, .03 * sin(a))
			rot["chest"] = Vector3(0, .05 * sin(a), 0)
			rot["pelvis"] = Vector3(0, -.05 * sin(a), 0)
			rot["head"] = Vector3(.05 * sin(a * 2.0), 0, 0)
		"run":
			add["body"] = Vector3(0, .05 * sin(a + 1.0) - .06, 0)
			rot["spine"] = Vector3(.16 * sin(a + .4), 0, 0)
			rot["chest"] = Vector3(-.1 * sin(a + .4), 0, 0)
			rot["pelvis"] = Vector3(-.12 * sin(a + .4), 0, 0)
			rot["neck"] = Vector3(-.06 * sin(a), 0, 0)
			rot["head"] = Vector3(-.06 * sin(a + .4), 0, 0)
		"strike":
			var crouch := _sm(0, .35, ph_) * (1.0 - _sm(.42, .5, ph_))
			var leap := _sm(.4, .52, ph_) * (1.0 - _sm(.62, .95, ph_))
			add["body"] = Vector3(0, -.14 * crouch + .16 * leap, -.06 * crouch + .45 * leap)
			rot["body"] = Vector3(.12 * crouch - .2 * leap, 0, 0)
			rot["head"] = Vector3(.25 * crouch - .1 * leap, 0, 0)
			rot["jaw"] = Vector3(.6 * leap, 0, 0)
			feet = [[0, 0], [.45 * leap, .25 * leap], [0, 0], [.45 * leap, .25 * leap]]
	var sway := .1 if g == "run" else .3
	var tails := ["tail1", "tail2", "tail3"]
	for i in 3:
		rot[tails[i]] = Vector3((-.15 if g == "run" else .12) + .05 * sin(a * 2.0 - i), sway * sin(a * (2.0 if g == "stand" else 1.0) - i * .9), 0)
	return feet


# ---------------------------------------------------------------- data and the rig

## A kind's data: its parts, bones (indices, rest places, which way each points), legs and, once made, its skins.
static func data(k: String) -> Dictionary:
	if _kinds.has(k):
		return _kinds[k]
	var d: Dictionary = hauler() if k == "hauler" else (crawler() if k == "crawler" else stalker())
	var names := []
	var parent := []
	var rest_g := []
	for b in d.bones:
		names.append(b[0])
	for b in d.bones:
		parent.append(names.find(b[1]))
		rest_g.append(b[2])
	var rest_l := []
	for i in names.size():
		rest_l.append(rest_g[i] - (rest_g[parent[i]] if parent[i] >= 0 else Vector3.ZERO))
	var axis := []
	axis.resize(names.size())
	for l in d.legs:
		var ch: Array = l.chain
		var idx := []
		for n in ch:
			idx.append(names.find(n))
		l["idx"] = idx
		for i in idx.size():
			var to: Vector3 = rest_g[idx[i + 1]] if i + 1 < idx.size() else l.end
			axis[idx[i]] = (to - rest_g[idx[i]]).normalized()
		if l.get("nofoot", false):
			axis[idx[2]] = axis[idx[1]]   # its tip goes on the way the leg points
		l["len"] = [rest_g[idx[1]].distance_to(rest_g[idx[0]]), rest_g[idx[2]].distance_to(rest_g[idx[1]])]
	for l in d.get("arms", []):
		var idx := []
		for n in l.chain:
			idx.append(names.find(n))
		l["idx"] = idx
		for i in idx.size():
			var to: Vector3 = rest_g[idx[i + 1]] if i + 1 < idx.size() else l.end
			axis[idx[i]] = (to - rest_g[idx[i]]).normalized()
	for i in names.size():
		if axis[i] == null:
			var kid := parent.find(i)
			axis[i] = (rest_g[kid] - rest_g[i]).normalized() if kid >= 0 else Vector3.UP
	d["names"] = names
	d["parent"] = parent
	d["rest_g"] = rest_g
	d["rest_l"] = rest_l
	d["axis"] = axis
	for suffix in ["", "_low"]:
		var p: String = DIR + k + suffix + ".res"
		if ResourceLoader.exists(p):
			d["mesh" + suffix] = load(p)
	if ResourceLoader.exists(DIR + k + "_moves.res"):
		d["moves"] = load(DIR + k + "_moves.res")
	_kinds[k] = d
	return d


## Poses the bones for a phase of a gait: loc (local) and glob (in the form's own space), as Transform3D arrays.
## fix (near forms only): (leg, toe, down, how far through its swing) -> where the toe is really to go, so a
## foot that is down holds its place in the world while the form turns, and every foot finds the ground.
## way: the way it goes, in its own space (x, z), so a stride runs along it whether it goes ahead, aside or back.
static func pose_into(d: Dictionary, ph_: float, g: String, loc: Array, glob: Array, toes = null, fix := Callable(), way := Vector2(0, 1)) -> void:
	var names: Array = d.names
	var parent: Array = d.parent
	var n := names.size()
	loc.resize(n)
	glob.resize(n)
	var rot := {}
	var add := {}
	var hands := []   # [arm, where its hand goes, which way its elbow bows], in its own space
	var feet: Array
	match str(d.key):
		"hauler": feet = hauler_pose(ph_, g, rot, add, hands)
		"crawler": feet = crawler_pose(ph_, g, rot, add)
		_: feet = stalker_pose(ph_, g, rot, add)
	for i in n:
		var nm: String = names[i]
		var t := Transform3D(Basis.IDENTITY, d.rest_l[i] + add.get(nm, Vector3.ZERO))
		if rot.has(nm):
			t.basis = Basis.from_euler(rot[nm], EULER_ORDER_XYZ)
		loc[i] = t
		glob[i] = (glob[parent[i]] * t) if parent[i] >= 0 else t
	var gt: Dictionary = d.gaits[g]
	var S: float = float(gt.v) * float(gt.duty) / float(gt.f)
	var li := 0
	for l in d.legs:
		var p := fposmod(ph_ + float(gt.off[li]), 1.0)
		var st := 0.0      # how far ahead (along way) the foot is of its home
		var y := 0.0
		var q := 0.0
		if S > 0.0:
			if p < gt.duty:
				st = S / 2.0 - (p / gt.duty) * S
			else:
				q = (p - float(gt.duty)) / (1.0 - float(gt.duty))
				st = -S / 2.0 + q * q * (3.0 - 2.0 * q) * S
				y = float(l.lift) * minf(1.0, S * 2.0) * sin(PI * q)
		var zz: float = l.home.y + way.y * st
		var xx: float = l.home.x + way.x * st
		if feet.size() > li:
			zz += feet[li][0]
			y += feet[li][1]
		var toe := Vector3(xx, l.end.y + y, zz)
		var down: bool = S <= 0.0 or p < gt.duty
		if fix.is_valid():
			toe = fix.call(li, toe, down and (feet.size() <= li or feet[li][1] <= 0.0), q)
		if toes != null:
			toes.append([toe, S > 0.0 and p < gt.duty])
		if l.get("nofoot", false):
			_reach(d, l.idx, toe, l.pole, Vector3.INF, loc, glob)
		else:
			var curl := minf(1.0, y * 6.0)
			var ankle: Vector3 = toe + l.up + Vector3(0, .03 * curl, .05 * curl)
			_reach(d, l.idx, ankle, l.pole, toe, loc, glob)
		li += 1
	for h in hands:
		var arm: Dictionary = d.arms[h[0]]
		_reach(d, arm.idx, h[1], h[2], Vector3.INF, loc, glob)


## A chain of three bones reaches: the first two set the ankle where it is asked (the knee bowed toward pole),
## the third points at the toe (or, given none, goes on the way the second points). Then the chain's kin below follow.
static func _reach(d: Dictionary, idx: Array, target: Vector3, pole: Vector3, toe: Vector3, loc: Array, glob: Array) -> void:
	var H: Vector3 = glob[idx[0]].origin
	var L1: float = d.rest_g[idx[1]].distance_to(d.rest_g[idx[0]])
	var L2: float = d.rest_g[idx[2]].distance_to(d.rest_g[idx[1]])
	var d0 := target - H
	var dist := clampf(d0.length(), 1e-3, (L1 + L2) * .999)
	var u := d0.normalized()
	var a := (L1 * L1 - L2 * L2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(0.0, L1 * L1 - a * a))
	var v := (pole - u * pole.dot(u)).normalized()
	var K := H + u * a + v * h
	var E := H + u * dist
	_aim(d, idx[0], K - H, loc, glob)
	_aim(d, idx[1], E - K, loc, glob)
	_aim(d, idx[2], (toe - E) if toe != Vector3.INF else (E - K), loc, glob)   # (no toe: the end goes on straight)


static func _aim(d: Dictionary, i: int, dir: Vector3, loc: Array, glob: Array) -> void:
	var pi_: int = d.parent[i]
	var pq: Quaternion = glob[pi_].basis.get_rotation_quaternion() if pi_ >= 0 else Quaternion.IDENTITY
	var q := Quaternion(d.axis[i] as Vector3, dir.normalized())
	loc[i].basis = Basis(pq.inverse() * q)
	glob[i] = (glob[pi_] * loc[i]) if pi_ >= 0 else loc[i]


# ---------------------------------------------------------------- the node

static var _args_read := false


static func ready_for(k: String) -> bool:
	if not _args_read:
		_args_read = true
		if "forms=old" in OS.get_cmdline_user_args():
			on = false
	return on and data(k).has("mesh")


func setup(k: String, size: float) -> SculptForm:
	kind = k
	_d = data(k)
	_off = randf()
	scale = Vector3.ONE * size
	skel = Skeleton3D.new()
	add_child(skel)
	var skin := Skin.new()
	for i in _d.names.size():
		skel.add_bone(_d.names[i])
		if _d.parent[i] >= 0:
			skel.set_bone_parent(i, _d.parent[i])
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, _d.rest_l[i]))
		skin.add_bind(i, Transform3D(Basis.IDENTITY, -(_d.rest_g[i] as Vector3)))
	mesh = MeshInstance3D.new()
	mesh.mesh = _d.mesh
	mesh.skin = skin
	skel.add_child(mesh)
	mesh.skeleton = NodePath("..")
	mesh.material_override = FormCrowd.skin_material(k)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tick(0.0)
	return self


## Its gait by its pace (or a pounce), posed near; hidden and handed to the crowd far.
func tick(delta: float) -> void:
	if dead:
		far = false
		visible = true
		return
	# its pace as it really goes over the ground, whatever its owner says (it may be shoved, or slide)
	if is_inside_tree() and delta > 0.0:
		var at := global_position
		if _was_at != Vector3.INF:
			var mv := Vector3(at.x - _was_at.x, 0, at.z - _was_at.z)
			var seen := mv.length() / delta
			pace = maxf(pace, minf(seen, 14.0))
			if seen > 0.2:
				var lm := global_transform.basis.inverse() * mv
				_way = _way.lerp(Vector2(lm.x, lm.z).normalized(), minf(1.0, delta * 10.0)).normalized()
		_was_at = at
	var g := "stand"
	if strike >= 0.0:
		g = "strike"
	elif pace > float(_d.get("run_at", 2.4)):
		g = "run"
	elif pace > 0.25:
		g = "walk"
	if g != gait:
		gait = g
	var gt: Dictionary = _d.gaits[gait]
	# the stride keeps time with the ground: so many strides a second as its pace asks of this gait
	var f: float = gt.f
	if float(gt.v) > 0.0:
		f *= clampf(pace / (float(gt.v) * scale.x), 0.45, 2.2)
	ph = fposmod(ph + delta * f, 1.0)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	far = cam != null and cam.global_position.distance_to(global_position) > near_m
	visible = not far
	if far:
		return
	toes.clear()
	if _feet.size() != _d.legs.size():
		_feet.clear()
		for l in _d.legs:
			_feet.append([null, null])
	pose_into(_d, strike if gait == "strike" else fposmod(ph + _off, 1.0), gait, _loc, _glob, toes, _fix, _way if gait != "stand" else Vector2(0, 1))
	for i in _loc.size():
		skel.set_bone_pose_position(i, _loc[i].origin)
		skel.set_bone_pose_rotation(i, _loc[i].basis.get_rotation_quaternion())


## A foot held where it was set while it is down (let go if the body has gone too far from it), carried
## from where it lifted to its new mark while it swings, and set on the ground under it either way.
func _fix(li: int, toe: Vector3, down: bool, q: float) -> Vector3:
	if not is_inside_tree() or climb:
		_feet[li] = [null, null]
		return toe
	var st: Array = _feet[li]
	var at := toe + Vector3(0, _ground(toe), 0)
	if down:
		if st[0] == null:
			st[0] = global_transform * at
		var own: Vector3 = global_transform.affine_inverse() * (st[0] as Vector3)
		if Vector2(own.x - toe.x, own.z - toe.z).length() > 0.22:
			st[0] = global_transform * at   # stretched too far: set down again under it
			own = at
		own.y = toe.y + _ground(own)   # the ground where it is held, not where the stride would have put it
		st[1] = own
		return own
	st[0] = null
	if st[1] == null:
		return at
	var e := q * q * (3.0 - 2.0 * q)
	var from: Vector3 = st[1]
	return Vector3(lerpf(from.x, at.x, e), at.y, lerpf(from.z, at.z, e))


## How far the ground under a toe (in its own space) lies above or below the plane it stands on.
func _ground(toe: Vector3) -> float:
	if not ground_at.is_valid() or not is_inside_tree():
		return 0.0
	var w := global_transform * Vector3(toe.x, 0, toe.z)
	var gy: float = ground_at.call(w.x, w.z)
	return clampf((gy - global_position.y) / maxf(scale.x, 0.01), -0.3, 0.3)


## Far, it hands itself to its kind's crowd each frame (the crowd draws after every form has).
func _process(_delta: float) -> void:
	if far and not dead and is_visible_in_tree() == false and get_parent() and get_parent().is_visible_in_tree():
		FormCrowd.add(kind, global_transform, fposmod(ph + _off, 1.0) if gait != "strike" else 0.0, GAITS.find(gait if gait != "strike" else "stand"))


## Where its head is, in the world (for its owner's head-shots and its face).
func head_at() -> Vector3:
	var i: int = _d.names.find("head")
	if _glob.size() <= i:
		return global_position
	return global_transform * (_glob[i] as Transform3D) * Vector3(0, .02, .1)


## Where one of its arms' hands is, in the world (the Bone Hauler's rope hangs from its right, arm 1).
func hand_at(arm: int) -> Vector3:
	var a: Array = _d.get("arms", [])
	if arm >= a.size() or _glob.size() < _d.names.size():
		return global_transform * Vector3(0, 1.6, .3)
	var i: int = a[arm].idx[2]
	return global_transform * (_glob[i] as Transform3D) * Vector3(0, -.1, 0)


static var _load: ArrayMesh

## The Bone Hauler's load: a sledge of the Lantern Well's barrels on two runners, its front at +z, painted like
## the forms (wood, iron hoops). Made once, from plain shapes.
static func load_mesh() -> ArrayMesh:
	if _load:
		return _load
	var st := []   # [mesh, material, place]
	for sx in [-1.0, 1.0]:
		var r := BoxMesh.new()
		r.size = Vector3(.1, .12, 1.7)
		st.append([r, 5, Transform3D(Basis.IDENTITY, Vector3(sx * .42, .06, 0))])
		var tip := BoxMesh.new()   # the runners turn up at the front
		tip.size = Vector3(.1, .1, .3)
		st.append([tip, 5, Transform3D(Basis.from_euler(Vector3(-.6, 0, 0)), Vector3(sx * .42, .13, .92))])
	var deck := BoxMesh.new()
	deck.size = Vector3(1.0, .07, 1.5)
	st.append([deck, 5, Transform3D(Basis.IDENTITY, Vector3(0, .15, 0))])
	for b in [[-.25, -.38], [.25, -.38], [0.0, .3]]:
		var c := CylinderMesh.new()
		c.top_radius = .24
		c.bottom_radius = .24
		c.height = .62
		c.radial_segments = 18
		st.append([c, 5, Transform3D(Basis.IDENTITY, Vector3(b[0], .5, b[1]))])
		for hy in [.3, .7]:
			var h := CylinderMesh.new()
			h.top_radius = .252
			h.bottom_radius = .252
			h.height = .05
			h.radial_segments = 18
			st.append([h, 6, Transform3D(Basis.IDENTITY, Vector3(b[0], hy, b[1]))])
	var lie := CylinderMesh.new()   # one fallen on its side
	lie.top_radius = .22
	lie.bottom_radius = .22
	lie.height = .6
	lie.radial_segments = 18
	st.append([lie, 5, Transform3D(Basis.from_euler(Vector3(PI / 2, 0, 1.2)), Vector3(-.05, .43, -.45))])
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	for e in st:
		var a: Array = (e[0] as PrimitiveMesh).get_mesh_arrays()
		var t: Transform3D = e[2]
		var base := pos.size()
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for v in vs.size():
			var p := t * vs[v]
			var n := (t.basis * ns[v]).normalized()
			pos.append(p)
			nrm.append(n)
			c0.append_array([p.x, p.y, p.z, float(e[1])])
			c1.append_array([n.x, n.y, n.z, clampf(.55 + p.y * .8, .55, 1.0)])   # darker low down, between the barrels
		for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			idx.append(base + i)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	_load = ArrayMesh.new()
	_load.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return _load


static var _rope: ArrayMesh

## A length of rope a metre long, from its foot (y 0) up, to be stretched between two points.
static func rope_mesh() -> ArrayMesh:
	if _rope:
		return _rope
	var c := CylinderMesh.new()
	c.top_radius = .025
	c.bottom_radius = .025
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 1
	var a: Array = c.get_mesh_arrays()
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	for v in vs.size():
		vs[v].y += .5
		c0.append_array([vs[v].x, vs[v].y * 3.0, vs[v].z, 4.0])
		c1.append_array([ns[v].x, ns[v].y, ns[v].z, 1.0])
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_CUSTOM0] = c0
	a[Mesh.ARRAY_CUSTOM1] = c1
	a[Mesh.ARRAY_TANGENT] = null
	a[Mesh.ARRAY_TEX_UV] = null
	_rope = ArrayMesh.new()
	_rope.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return _rope
