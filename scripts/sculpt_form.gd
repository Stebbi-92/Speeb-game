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
## With many near, only the nearest are posed and skinned one by one; those past them walk with the crowd until they
## come close, strike, take aim, are hurt, or are aimed at. (The raid bench, 27 December: each one posed cost a fifth of
## a millisecond a frame and as much again to skin and draw, and forty of them were half the frame.)
const POSED_MOST := 14
const EACH_FRAME := 8                    ## how many of the nearest are posed for every frame then,
const HALF_THE_FRAMES := 20             ## and how many for every other; the rest for every third
const POSED_LEAST_M := 11.0             ## but never any nearer than this
static var near_now := 32.0             ## how near one must be just now
static var each_within := INF
const LIGHT_PAST := 6.0                 ## (m) no nearer than this in the lighter skin
var _aimed := false                     ## whether the sights are on it: posed as itself, its hit parts with it
var light := false                      ## whether it wears it
static var half_within := INF
static var hits_moved := 0              ## (for the checks) how often hit parts have been set after their bones
static var thrifty := true
static var _seen_at := {}               ## how far each stood when it was last asked, since the last reckoning
static var _seen_t := 0
static var aim_from := Vector3.INF      ## the eye, and the way it looks, while a pilgrim here looks down the sights
static var aim_dir := Vector3.FORWARD
static var _kinds := {}

var kind := "stalker"
var gait := "stand"
var ph := 0.0                ## its gait's phase, 0..1
var pace := 0.0              ## metres a second, from its owner
var strike := -1.0           ## 0..1 through a pounce, or -1
var dead := false            ## fallen: it holds its last pose and is drawn as itself, near or far
var limp := false            ## its bones are Limp's for now (knocked out, or falling): not posed here, nor the crowd's
var wound := Vector4.ZERO    ## how it carries its wounds: leg, back, arm, weak, each 0..1 (WoundPose)
var wound_side := 1.0        ## the hurt side: -1 its left, 1 its right
var care := 0                ## (people) what it does for a wound: 0 nothing, or one of WoundPose's TIE_LEG ... DRAG
var disarmed := false        ## (people) it has let go of what it carried, for good
var care_now := 0            ## the last of them, while it straightens up again
var care_k := 0.0            ## how far it is into it, 0..1
var reel := 0.0              ## reeling from a heavy blow or a rung skull, 0..1, its owner easing it in and out (WoundPose.react)
var jolt_ms := 0             ## when a round last went home (WoundPose.struck), or 0: its jolt is done
var jolt_bone := -1          ## and the bone it met,
var jolt_at := Vector3.ZERO  ## where (its own space),
var jolt_way := Vector3.ZERO ## the way it went,
var jolt_k := 0.0            ## and how hard, 0..1
var posed := 0               ## (testing aid) how many times it has been posed
var _turn := 0
var stride_of := 1           ## how many physics steps this call of tick stands for (its owner thinks only so often)
var fall_t := -1.0           ## (a great one's own fall, its "fall" gait) how far through it, 0..1; -1 when not falling
var unseen_yet := false      ## its last pose is not drawn yet (more than one physics step to a frame): it is posed no further until it is
var _due := false            ## a pose that fell due meanwhile
var aiming := false          ## (people) its weapon raised to fire, standing
var stowed := false          ## (people) its weapon put away (the man in the coat, his gun under his coat)
var _hit_turn := 0
var _hit_shapes := []        ## [hit part (a body on HIT_LAYER), bone, from, to] in its own rest space: where shots land, following the pose
var _hit_body: Node3D
var held := false            ## held where it stands, posed no further (the Unseen, watched)
var _jerk_t := 0.0           ## (a form that moves a frame at a time, its data's "jerk" a second: the Harrow) time to its next
var climb := false           ## on a wall: its feet go where its gait puts them, with no ground to find
var aloft := false           ## in the air (a winged one gliding): its glide, where it has one, its feet finding no ground
var far := false
var keep_near := false       ## drawn near whatever the distance, its owner hiding it when it would be far (a townsman)
## (people) its own look: x its seed, y the mask of the pieces it wears + 1 (0: its kind's own), z its girth
## (-1..1); see SculptFolk.roll_look and form_paint.gdshaderinc. Set by FoeBody.
var own := Vector4.ZERO:
	set(v):
		own = v
		if mesh:
			mesh.set_instance_shader_parameter("own", v)
var skel: Skeleton3D
var mesh: MeshInstance3D
var _d: Dictionary           ## the kind's data (see data())
var _loc: Array = []         ## each bone's local pose this frame
var _glob: Array = []        ## and in the form's own space
var _off := 0.0              ## its own place in the stride, so a pack does not step together
var toes := []               ## (testing aid) each foot this frame, in its own space: [place, down]
var ground_at := Callable()  ## (x, z) -> the ground's height in the world there; unset, level with where it stands
var _was_at := Vector3.INF
var _gt := Transform3D()       ## where it stands as it is posed, and the way back into its own space (asked for once a pose)
var _gi := Transform3D()
var _way := Vector2(0, 1)    ## the way it goes, in its own space
## Where it looks, in the world (its prey's head), or INF: its head turns after it within a neck's reach, so a form
## whose body goes one way still watches the pilgrim, and one below or above lifts or drops its gaze
var look_to := Vector3.INF
var _look := Vector2.ZERO    ## the head's turn now (yaw, pitch), eased toward the wanted
const LOOK_YAW := 0.75       ## the furthest its head turns aside (radians),
const LOOK_PITCH := 0.4      ## and up or down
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
		# the spine's knuckles through the hide: each a blade of bone leaning back over the next, not a bead
		var y := .72 + .02 * cos(z * 3.0)
		cap.call("chest" if z > .1 else ("spine" if z > -.3 else "pelvis"), Vector3(0, y - .02, z + .02), Vector3(0, y + .035, z - .05), .03, .012, 1)
		z -= .09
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
		for t in 4:   # teeth, long and uneven, up from the jaw and down from the skull
			var tx: float = s * (.012 + t * .022)
			var tl := .045 if t == 2 else .03
			cap.call("jaw", Vector3(tx, 1.885, .725 - t * .02), Vector3(tx, 1.885 + tl, .73 - t * .02), .011, .003, 7, true)
			cap.call("head", Vector3(tx + s * .01, 1.945, .715 - t * .02), Vector3(tx + s * .01, 1.945 - tl * .8, .72 - t * .02), .01, .003, 7, true)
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
		for d in [-1.0, 0.0, 1.0]:   # three great fingers of bone, each in two joints, and a black hooked claw
			var f0 := Vector3(s * .55 + d * .04, .92, .4)
			var fk := Vector3(s * .56 + d * .05, .82, .45)
			var f1 := Vector3(s * .565 + d * .055, .74, .45)
			cap.call("hand" + S, f0, f0, .03, .03, 1, true)
			cap.call("hand" + S, f0, fk, .025, .021, 1, true)
			cap.call("hand" + S, fk, fk, .023, .023, 1, true)
			cap.call("hand" + S, fk, f1, .02, .015, 1, true)
			cap.call("hand" + S, f1, f1 + Vector3(d * .006, -.06, -.025), .015, .002, 7, true)
		cap.call("hand" + S, Vector3(s * .5, .98, .42), Vector3(s * .48, .88, .47), .022, .016, 1, true)   # the thumb
		cap.call("hand" + S, Vector3(s * .48, .88, .47), Vector3(s * .475, .83, .46), .015, .002, 7, true)
		cap.call("fore" + S, Vector3(s * .56, 1.36, .27), Vector3(s * .63, 1.42, .2), .03, .004, 1, true)   # a spur of bone at the elbow
		arms.append({"chain": ["arm" + S, "fore" + S, "hand" + S], "end": Vector3(s * .565, .74, .45)})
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
## shining tar that drips from the belly and strings to the ground, blisters welling on the back, a child's face
## pressed up through it with its mouth open and a small hand reaching up beside it, fangs, eight eyes, and eight
## long spined legs, each ending in a child's small hand. Its eyes are the marsh's warning hue.
## A leg with no foot (nofoot) reaches its tip to the ground itself.
static func crawler() -> Dictionary:
	var B := [["body", "", Vector3(0, .42, 0)], ["abdomen", "body", Vector3(0, .46, -.3)], ["head", "body", Vector3(0, .4, .34)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 2, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("body", Vector3(0, .42, .28), Vector3(0, .44, -.05), .17, .2)
	cap.call("abdomen", Vector3(0, .48, -.12), Vector3(0, .47, -.6), .27, .17)
	cap.call("abdomen", Vector3(0, .5, -.58), Vector3(0, .42, -.74), .12, .05)   # drawn out behind to a dripping point
	cap.call("head", Vector3(0, .41, .3), Vector3(0, .38, .48), .12, .08)
	cap.call("head", Vector3(0, .47, .36), Vector3(0, .47, .46), .07, .05)   # a brow over the eyes
	for i in 9:   # drips under the belly, and strings of it to the ground
		var x := (1.0 if i % 2 else -1.0) * (.03 + (i % 5) * .025)
		var z := .14 - i * .085
		cap.call("body" if i < 4 else "abdomen", Vector3(x, .3, z), Vector3(x * 1.2, .12 + (i % 3) * .03, z - .02), .045, .012)
	for i in 11:   # lumps and blisters all over the back, the tar welling up
		var p := Vector3(sin(i * 2.3) * .15, .7 - i * .018 - absf(sin(i * 2.3)) * .07, -.06 - i * .055)
		cap.call("abdomen" if p.z < -.12 else "body", p, p + Vector3(0, .01, 0), .035 + (i % 3) * .017, .03)
	# a child's face, pressed up out of the tar of its back, the mouth open; another half under, and a small hand
	# reaching up between them, as if still climbing out
	for f in [[Vector3(.07, .79, -.3), .068, -.25], [Vector3(-.11, .72, -.5), .055, .35]]:
		var c: Vector3 = f[0]
		var r: float = f[1]
		var up := Vector3(sin(f[2]) * .3, 1, .25).normalized()
		var fw := Vector3(0, .2, 1).normalized().slerp(up, .7)
		var sd := up.cross(fw).normalized()
		cap.call("abdomen", c, c, r, r, 11, true)
		cap.call("abdomen", c + fw * r * .5 + up * r * .45, c + fw * r * .5 + up * r * .45, r * .55, r * .55, 11, true)   # the brow
		for s in [-1.0, 1.0]:
			cap.call("abdomen", c + fw * r * .8 + up * r * .2 + sd * s * r * .38, c + fw * r * .8 + up * r * .2 + sd * s * r * .38, r * .3, r * .3, 2, true)   # sockets
			cap.call("abdomen", c + fw * r * .5 - up * r * .2 + sd * s * r * .55, c + fw * r * .5 - up * r * .2 + sd * s * r * .55, r * .38, r * .38, 11, true)   # cheeks
		cap.call("abdomen", c + fw * r * .92, c + fw * r * .98 - up * r * .12, r * .12, r * .1, 11, true)   # the nose
		cap.call("abdomen", c + fw * r * .8 - up * r * .42, c + fw * r * .78 - up * r * .66, r * .3, r * .24, 2, true)   # the mouth, open
		cap.call("abdomen", c - fw * r * .5 + up * r * .5, c - fw * r * .9, .035, .03)   # tar closing over its crown
	# a small hand clawing up out of it, the fingers hooked, as if to pull itself free
	var hp := Vector3(-.02, .72, -.4)
	cap.call("abdomen", hp, hp + Vector3(.01, .06, .03), .017, .016, 11, true)   # the wrist
	cap.call("abdomen", hp + Vector3(.01, .065, .035), hp + Vector3(.01, .08, .05), .021, .019, 11, true)   # the palm
	for j in 5:
		var th := -1.0 + j * .5
		var f0 := hp + Vector3(.01 + sin(th) * .018, .085, .06 + cos(th) * .004)
		var f1 := f0 + Vector3(sin(th) * .012, .03, .02)
		cap.call("abdomen", f0, f1, .006, .005, 11, true)   # its fingers, hooked over
		cap.call("abdomen", f1, f1 + Vector3(0, -.008, .022), .005, .003, 11, true)
	cap.call("abdomen", hp + Vector3(0, -.02, -.01), hp + Vector3(.015, .04, .01), .032, .02)   # the tar round its wrist
	# eight eyes: two great ones forward, the rest smaller, round the brow
	for e in [[-.045, .45, .49, .03], [.045, .45, .49, .03], [-.1, .45, .45, .019], [.1, .45, .45, .019], [-.03, .51, .47, .015],
			[.03, .51, .47, .015], [-.12, .5, .4, .012], [.12, .5, .4, .012]]:
		var p := Vector3(e[0], e[1], e[2])
		cap.call("head", p, p, e[3], e[3], 3, true)
	for s in [-1.0, 1.0]:   # fangs, hooked down and in under the face
		var f0 := Vector3(s * .045, .34, .48)
		cap.call("head", f0 + Vector3(0, .04, -.02), f0, .032, .026)
		cap.call("head", f0, f0 + Vector3(-s * .01, -.07, .03), .016, .009, 7, true)
		cap.call("head", f0 + Vector3(-s * .01, -.07, .03), f0 + Vector3(-s * .03, -.1, -.0), .009, .002, 7, true)
		cap.call("head", Vector3(s * .1, .33, .42), Vector3(s * .14, .27, .5), .022, .012)   # feelers
		cap.call("head", Vector3(s * .14, .27, .5), Vector3(s * .12, .22, .56), .012, .006)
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
			cap.call("fem" + S, hip, knee, .06, .04)
			cap.call("fem" + S, hip.lerp(knee, .45), hip.lerp(knee, .45), .055, .055)   # a swelling where it bends
			cap.call("tib" + S, knee, knee, .05, .05)
			cap.call("tib" + S, knee + Vector3(0, -.02, 0), knee + Vector3(s * .01, -.15, 0), .03, .006)   # tar hanging from the knee
			cap.call("tib" + S, knee, tip, .036, .012)
			for j in 3:   # hooked spines up the shin
				var sp: Vector3 = knee.lerp(tip, .2 + j * .2)
				cap.call("tib" + S, sp, sp + Vector3(s * .035, .03, -.01), .008, .001, 7, true)
			# a small hand at its end, palm down, the fingers spread on the ground
			var fw := Vector3(s * .7, 0, .7).normalized()
			var sd: Vector3 = Vector3(-fw.z, 0, fw.x) * s
			var palm := tip + Vector3(0, .012, 0)
			cap.call("tip" + S, tip + Vector3(0, .05, 0), palm, .014, .016, 11, true)
			cap.call("tip" + S, palm, palm + fw * .025, .02, .018, 11, true)
			for j in 4:
				var f0: Vector3 = palm + fw * .03 + sd * (j - 1.5) * .011
				cap.call("tip" + S, f0, f0 + fw * .035 + sd * (j - 1.5) * .008 - Vector3(0, .008, 0), .006, .004, 11, true)
			cap.call("tip" + S, palm + sd * .02, palm + sd * .045 + fw * .01, .006, .004, 11, true)   # the thumb
			legs.append({"chain": ["fem" + S, "tib" + S, "tip" + S], "home": Vector2(tip.x, tip.z), "up": Vector3.ZERO,
				"pole": Vector3(s * .4, 1, 0), "lift": .16, "end": tip, "nofoot": true})
			off.append(((i + (1 if s > 0 else 0)) % 2) * .5 + i * .04)
	var still := []
	for o in off:
		still.append(0)
	return {"key": "crawler", "flesh": Color(.55, .6, .62), "warn": Color("8fcb3a"), "cell": .021, "k": .045, "sigma": .03, "bones": B, "caps": C, "legs": legs,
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


## A two-legged form's arms, legs and the parts on them (Howler, Gilt Idol): a helper so each keeps to its own look.
static func _biped_limbs(B: Array, cap: Callable, legs: Array, arms: Array, L: Dictionary) -> void:
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		var hip: Vector3 = L.hip * Vector3(s, 1, 1)
		var knee: Vector3 = L.knee * Vector3(s, 1, 1)
		var ankle: Vector3 = L.ankle * Vector3(s, 1, 1)
		var toe: Vector3 = L.toe * Vector3(s, 1, 1)
		B.append(["thigh" + S, "pelvis", hip])
		B.append(["shin" + S, "thigh" + S, knee])
		B.append(["foot" + S, "shin" + S, ankle])
		var kb: int = L.get("knob", 1)
		var bm: int = L.get("bone", 1)   # what the feet and fingers are (bone, for most; stone for a statue)
		cap.call("thigh" + S, hip, knee, L.r[0], L.r[1], L.m[0])
		# the muscle laid on it: the thigh's front swelling above the knee, the calf behind, a ridge of shin-bone
		# down the front and the knobs of the ankle, so the leg is a leg and not a pipe
		cap.call("thigh" + S, hip.lerp(knee, .35) + Vector3(-s * L.r[0] * .2, 0, L.r[0] * .35), hip.lerp(knee, .8) + Vector3(0, 0, L.r[1] * .45), L.r[0] * .8, L.r[1] * .75, L.m[0])
		cap.call("shin" + S, knee, knee, L.r[2], L.r[2], kb)
		cap.call("shin" + S, knee, ankle, L.r[3], L.r[4], L.m[1])
		cap.call("shin" + S, knee.lerp(ankle, .12) + Vector3(0, 0, -L.r[3] * .45), knee.lerp(ankle, .5) + Vector3(0, 0, -L.r[3] * .35), L.r[3] * 1.05, L.r[4] * .8, L.m[1])
		cap.call("shin" + S, knee.lerp(ankle, .15) + Vector3(0, 0, L.r[3] * .75), knee.lerp(ankle, .85) + Vector3(0, 0, L.r[4] * .7), L.r[3] * .3, L.r[4] * .25, kb)
		for sd in [-1.0, 1.0]:
			cap.call("foot" + S, ankle + Vector3(sd * L.r[4] * .85, .01, 0), ankle + Vector3(sd * L.r[4] * .85, .01, 0), L.r[4] * .38, L.r[4] * .38, kb)
		cap.call("foot" + S, ankle, toe - Vector3(0, 0, .04), L.r[5], L.r[5] * .8, bm)
		for d in [-1.0, 0.0, 1.0]:   # long toes, each with its hooked nail
			var t0: Vector3 = toe + Vector3(d * L.r[5] * .6, .005, -.04)
			var t1: Vector3 = toe + Vector3(d * L.r[5] * .85, 0, .04)
			cap.call("foot" + S, t0, t1, L.r[5] * .38, L.r[5] * .28, bm)
			cap.call("foot" + S, t1, t1 + Vector3(d * .006, -.012, .05), .014, .002, 7, true)
		legs.append({"chain": ["thigh" + S, "shin" + S, "foot" + S], "home": Vector2(toe.x, toe.z - .02), "up": ankle - toe,
			"pole": Vector3(0, 0, 1), "lift": L.lift, "end": toe})
		var sh: Vector3 = L.shoulder * Vector3(s, 1, 1)
		var el: Vector3 = L.elbow * Vector3(s, 1, 1)
		var wr: Vector3 = L.wrist * Vector3(s, 1, 1)
		var tip: Vector3 = L.fingers * Vector3(s, 1, 1)
		B.append(["arm" + S, "chest", sh])
		B.append(["fore" + S, "arm" + S, el])
		B.append(["hand" + S, "fore" + S, wr])
		cap.call("arm" + S, sh, sh, L.a[0] * 1.15, L.a[0] * 1.15, kb)
		cap.call("arm" + S, sh, el, L.a[0], L.a[1], L.m[2])
		cap.call("arm" + S, sh.lerp(el, .25) + Vector3(s * L.a[0] * .3, 0, L.a[0] * .2), sh.lerp(el, .7) + Vector3(0, 0, L.a[1] * .3), L.a[0] * .75, L.a[1] * .7, L.m[2])   # the arm's muscle, wasted
		cap.call("fore" + S, el, el, L.a[1] * 1.1, L.a[1] * 1.1, kb)
		cap.call("fore" + S, el + Vector3(0, .01, -L.a[1] * .6), el + Vector3(s * .005, -.02, -L.a[1] * 1.6), L.a[1] * .5, .004, kb)   # the elbow's point, sharp
		cap.call("fore" + S, el, wr, L.a[2], L.a[3], L.m[3])
		cap.call("fore" + S, el.lerp(wr, .1), el.lerp(wr, .5), L.a[2] * 1.15, L.a[3] * .9, L.m[3])   # the forearm's flesh, near the elbow
		cap.call("fore" + S, el.lerp(wr, .3) + Vector3(0, 0, L.a[2] * .6), wr + Vector3(0, 0, L.a[3] * .55), L.a[2] * .25, L.a[3] * .2, kb)   # a cord standing out to the wrist
		var palm: Vector3 = wr.lerp(tip, .45)
		cap.call("hand" + S, wr, palm, L.a[3] * 1.1, L.a[3], L.m[3])
		for d in [-1.5, -.5, .5, 1.5]:
			# each finger in two joints, the knuckles standing out, and a long hooked nail
			var f0: Vector3 = palm + Vector3(d * L.a[3] * .45 * s, 0, 0)
			var f1: Vector3 = tip + Vector3(d * L.a[3] * .6 * s, 0, .01)
			var fk: Vector3 = f0.lerp(f1, .5) + Vector3(0, 0, .012)
			cap.call("hand" + S, f0, f0, L.a[3] * .4, L.a[3] * .4, kb)
			cap.call("hand" + S, f0, fk, L.a[3] * .32, L.a[3] * .26, bm)
			cap.call("hand" + S, fk, fk, L.a[3] * .3, L.a[3] * .3, kb)
			cap.call("hand" + S, fk, f1, L.a[3] * .25, L.a[3] * .17, bm)
			cap.call("hand" + S, f1, f1 + (f1 - fk).normalized() * .045 + Vector3(0, -.006, .006), L.a[3] * .17, .002, 7, true)
		arms.append({"chain": ["arm" + S, "fore" + S, "hand" + S], "end": tip})


## Howler: the Order's bell-ringers, who rang the hours and now ring them in their throats. A thin thing that
## stands back and screams: too tall and too thin, a stoop, a long neck, a narrow skull over a jaw that drops
## open far too wide, ribs through the hide, arms hanging to its knees with long fingers, and the frayed end of a
## bell rope still knotted round its right wrist. Its eyes are the Ash Plains' warning hue.
static func howler() -> Dictionary:
	var B := [["body", "", Vector3(0, 1.0, 0)], ["pelvis", "body", Vector3(0, 1.0, 0)], ["spine", "pelvis", Vector3(0, 1.25, .02)],
		["chest", "spine", Vector3(0, 1.5, .08)], ["neck", "chest", Vector3(0, 1.66, .16)], ["head", "neck", Vector3(0, 1.84, .26)],
		["jaw", "head", Vector3(0, 1.8, .29)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("pelvis", Vector3(-.1, 1.0, 0), Vector3(.1, 1.0, 0), .075, .075, 1)
	cap.call("pelvis", Vector3(0, .98, -.01), Vector3(0, 1.28, .02), .075, .058)
	cap.call("chest", Vector3(0, 1.36, .06), Vector3(0, 1.56, .1), .11, .13)
	for i in 6:   # ribs through the hide
		var ry := 1.58 - i * .045
		for s in [-1.0, 1.0]:
			cap.call("chest", Vector3(s * .03, ry + .02, -.02), Vector3(s * .13, ry, .07), .016, .015, 1)
			cap.call("chest", Vector3(s * .13, ry, .07), Vector3(s * .05, ry - .04, .19), .015, .012, 1)
	var y := 1.02
	while y < 1.62:
		var bz := -.07 + (y - 1.0) * .1
		cap.call("pelvis" if y < 1.15 else ("spine" if y < 1.4 else "chest"), Vector3(0, y, bz), Vector3(0, y, bz), .028, .028, 1)
		y += .06
	cap.call("neck", Vector3(0, 1.6, .12), Vector3(0, 1.82, .24), .052, .04)
	cap.call("neck", Vector3(0, 1.64, .2), Vector3(0, 1.74, .26), .07, .05)   # the throat, swollen like a bell
	cap.call("head", Vector3(0, 1.89, .23), Vector3(0, 1.87, .33), .08, .055, 1)
	cap.call("head", Vector3(-.05, 1.91, .32), Vector3(.05, 1.91, .32), .02, .02, 1)   # the brow
	cap.call("jaw", Vector3(0, 1.81, .26), Vector3(0, 1.77, .39), .045, .03, 1)
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .034, 1.88, .335), Vector3(s * .034, 1.88, .335), .026, .026, 2)   # sockets
		cap.call("head", Vector3(s * .034, 1.88, .352), Vector3(s * .034, 1.88, .352), .013, .013, 3, true)
		for t in 4:
			var tz := .385 - t * .025
			cap.call("jaw", Vector3(s * (.012 + t * .008), 1.795, tz), Vector3(s * (.012 + t * .008), 1.82, tz), .007, .002, 7, true)
			cap.call("head", Vector3(s * (.012 + t * .008), 1.845, tz - .01), Vector3(s * (.012 + t * .008), 1.82, tz - .01), .006, .002, 7, true)
	var legs := []
	var arms := []
	_biped_limbs(B, cap, legs, arms, {"hip": Vector3(.11, .98, 0), "knee": Vector3(.12, .56, .07), "ankle": Vector3(.12, .1, -.04),
		"toe": Vector3(.12, .02, .14), "r": [.055, .04, .045, .034, .027, .038], "m": [0, 1, 0, 0], "lift": .12,
		"shoulder": Vector3(.19, 1.6, .08), "elbow": Vector3(.25, 1.2, .06), "wrist": Vector3(.26, .82, .12),
		"fingers": Vector3(.27, .6, .17), "a": [.042, .032, .03, .026]})
	# the bell rope, frayed, knotted round its right wrist
	cap.call("foreR", Vector3(.26, .86, .115), Vector3(.26, .9, .115), .036, .036, 4, true)
	cap.call("foreR", Vector3(.27, .86, .1), Vector3(.31, .42, .02), .012, .009, 4, true)
	cap.call("foreR", Vector3(.31, .42, .02), Vector3(.33, .36, .03), .01, .004, 4, true)
	return {"key": "howler", "warn": Color("e0762e"), "cell": .017, "k": .03, "sigma": .022, "bones": B, "caps": C, "legs": legs, "arms": arms,
		"run_at": 3.4, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.3, "f": .85, "duty": .64, "off": [0, .5]},
			"run": {"v": 4.4, "f": 1.7, "duty": .4, "off": [0, .5]},
			"strike": {"v": 0.0, "f": 1.0 / 1.4, "duty": 1.0, "off": [0, 0]}}}


static func howler_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	var a := ph_ * TAU
	match g:
		"stand":
			add["body"] = Vector3(0, -.03 + .01 * sin(a * 2.0), 0)
			rot["spine"] = Vector3(.14, 0, .03 * sin(a))
			rot["neck"] = Vector3(.1, 0, 0)
			rot["head"] = Vector3(.05 * sin(a), .35 * sin(a), .12 * sin(a * .5 + 1.0))   # it listens, head on one side
			hands.append_array([[0, Vector3(-.28, .78, .16), Vector3(-1, 0, -.6)], [1, Vector3(.28, .78 + .02 * sin(a), .16), Vector3(1, 0, -.6)]])
		"walk":
			add["body"] = Vector3(0, -.025 * cos(a * 2.0) - .05, 0)
			rot["body"] = Vector3(0, 0, .05 * sin(a))
			rot["spine"] = Vector3(.2, 0, 0)
			rot["chest"] = Vector3(0, .1 * sin(a), 0)
			rot["head"] = Vector3(-.2, 0, -.05 * sin(a))
			hands.append_array([[0, Vector3(-.28, .8, .14 - .18 * sin(a)), Vector3(-1, 0, -.6)], [1, Vector3(.28, .8, .14 + .18 * sin(a)), Vector3(1, 0, -.6)]])
		"run":
			add["body"] = Vector3(0, -.05 * cos(a * 2.0) - .1, 0)
			rot["spine"] = Vector3(.35, 0, 0)
			rot["chest"] = Vector3(.1, .15 * sin(a), 0)
			rot["head"] = Vector3(-.4, 0, 0)
			hands.append_array([[0, Vector3(-.3, .95, .1 - .4 * sin(a)), Vector3(-1, 0, -1)], [1, Vector3(.3, .95, .1 + .4 * sin(a)), Vector3(1, 0, -1)]])
		"strike":
			# the scream: it draws back, chest out and arms wide, then throws its head forward and the jaw drops
			var draw := _sm(0, .25, ph_) * (1.0 - _sm(.3, .45, ph_))
			var cry := _sm(.28, .45, ph_) * (1.0 - _sm(.82, 1.0, ph_))
			var shake := sin(ph_ * 90.0) * .025 * cry
			rot["spine"] = Vector3(-.2 * draw + .25 * cry, 0, shake)
			rot["chest"] = Vector3(-.15 * draw + .1 * cry, 0, 0)
			rot["neck"] = Vector3(-.5 * draw + .35 * cry, 0, 0)
			rot["head"] = Vector3(-.3 * draw - .25 * cry + shake * 3.0, 0, 0)
			rot["jaw"] = Vector3(.25 * draw + 1.05 * cry, 0, 0)
			var wide := draw * .6 + cry
			hands.append_array([[0, Vector3(-.3 - .35 * wide, .85 + .45 * wide, .1 - .15 * wide), Vector3(-1, -.3, -.6)],
				[1, Vector3(.3 + .35 * wide, .85 + .45 * wide, .1 - .15 * wide), Vector3(1, -.3, -.6)]])
	return []


## Dune Lurker: the dune guides, who led the caravans by feeling the sand with their feet and went under it to
## hide when the night came. Long, low and flat, a swimmer under sand: wide splayed limbs ending in great hands
## and feet with long feeling fingers, a flat wide head with a slit of a mouth and small eyes on top, a ridge of
## fins along the back and a flat tail. Its hide is the dunes' red sand; its eyes the Rust Dunes' warning hue.
static func lurker() -> Dictionary:
	var B := [["body", "", Vector3(0, .32, 0)], ["pelvis", "body", Vector3(0, .3, -.36)], ["spine", "body", Vector3(0, .32, -.02)],
		["chest", "spine", Vector3(0, .33, .3)], ["neck", "chest", Vector3(0, .32, .5)], ["head", "neck", Vector3(0, .31, .64)],
		["jaw", "head", Vector3(0, .27, .66)], ["tail1", "pelvis", Vector3(0, .28, -.56)], ["tail2", "tail1", Vector3(0, .24, -.86)],
		["tail3", "tail2", Vector3(0, .19, -1.14)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	for x in [-.06, .06]:   # side by side, so the body is flat and wide
		cap.call("chest", Vector3(x, .33, .42), Vector3(x, .32, .12), .1, .11)
		cap.call("spine", Vector3(x, .32, .14), Vector3(x, .31, -.3), .1, .095)
		cap.call("pelvis", Vector3(x, .3, -.26), Vector3(x * .7, .29, -.5), .095, .085)
		cap.call("head", Vector3(x * .9, .31, .58), Vector3(x * .75, .3, .8), .07, .045)
	cap.call("neck", Vector3(0, .32, .42), Vector3(0, .31, .6), .09, .08)
	cap.call("jaw", Vector3(0, .265, .62), Vector3(0, .262, .82), .055, .032)
	var z := .5
	var i := 0
	while z > -1.1:   # the fins along its back, bone through the hide
		var yb := .42 - (0.0 if z > -.5 else (-.5 - z) * .32)
		var bb := "chest" if z > .15 else ("spine" if z > -.3 else ("pelvis" if z > -.56 else ("tail1" if z > -.86 else "tail2")))
		var hh := .05 + .03 * sin(i * 1.3) if z > -.7 else .03
		cap.call(bb, Vector3(0, yb - .03, z + .02), Vector3(0, yb + hh, z - .05), .022, .006, 1)
		z -= .1
		i += 1
	cap.call("tail1", Vector3(0, .28, -.5), Vector3(0, .24, -.86), .07, .05)
	cap.call("tail2", Vector3(0, .24, -.86), Vector3(0, .19, -1.14), .05, .03)
	cap.call("tail3", Vector3(0, .19, -1.14), Vector3(0, .15, -1.4), .03, .008)
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .07, .35, .7), Vector3(s * .07, .35, .7), .024, .024, 2, true)
		# (the eye stands clear of its socket of tar: sunk in it, it showed only as a black bead)
		cap.call("head", Vector3(s * .072, .37, .708), Vector3(s * .072, .37, .708), .015, .015, 3, true)
		for t in 6:
			var tz := .81 - t * .035
			var tx: float = s * (.02 + t * .011)
			cap.call("jaw", Vector3(tx, .27, tz), Vector3(tx, .29, tz), .006, .002, 7, true)
	var legs := []
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		for fore in [false, true]:
			var a := ["arm", "fore", "hand"] if fore else ["thigh", "shin", "meta"]
			var zz := .32 if fore else -.4
			var hip := Vector3(s * .13, .31, zz)
			var knee := Vector3(s * .36, .36, zz + (.04 if fore else .02))
			var ank := Vector3(s * .47, .06, zz + (.08 if fore else -.02))
			var toe := Vector3(s * .5, 0, zz + (.18 if fore else .06))
			B.append([a[0] + S, "chest" if fore else "pelvis", hip])
			B.append([a[1] + S, a[0] + S, knee])
			B.append([a[2] + S, a[1] + S, ank])
			cap.call(a[0] + S, hip, knee, .075, .05)
			cap.call(a[1] + S, knee, knee, .045, .045, 1)
			cap.call(a[1] + S, knee, ank, .045, .036)
			cap.call(a[2] + S, ank, ank.lerp(toe, .5), .045, .042)
			var palm := ank.lerp(toe, .5)
			for d in [-1.0, -.33, .33, 1.0]:   # long feeling fingers, fanned
				var f1 := palm + Vector3(s * (.035 + .06 * d * s * s) * (1.0 if fore else .8), -.03, .12 - .03 * absf(d))
				f1.y = .008
				cap.call(a[2] + S, palm, f1, .016, .009)
				cap.call(a[2] + S, f1, f1 + (f1 - palm).normalized() * .03, .008, .002, 7, true)
			legs.append({"chain": [a[0] + S, a[1] + S, a[2] + S], "home": Vector2(toe.x, toe.z - .04), "up": ank - toe,
				"pole": Vector3(s * .6, 1, 0), "lift": .09, "end": toe})
	return {"key": "lurker", "warn": Color("f2c230"), "hide": Color(2.2, 1.55, 1.1), "cell": .016, "k": .03, "sigma": .022,
		"bones": B, "caps": C, "legs": legs,
		# legs: hind L, fore L, hind R, fore R; it trots on the diagonals like a lizard
		"run_at": 3.6, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .6, "off": [0, .5, .25, .75]},
			"walk": {"v": 1.5, "f": 1.6, "duty": .6, "off": [0, .5, .5, 0]},
			"run": {"v": 5.0, "f": 3.0, "duty": .42, "off": [0, .5, .5, 0]},
			"strike": {"v": 0.0, "f": 1.0 / 1.4, "duty": 1.0, "off": [0, 0, 0, 0]}}}


static func lurker_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var feet := []
	var wave := 0.0
	match g:
		"stand":
			add["body"] = Vector3(0, -.01 + .006 * sin(a * 2.0), 0)
			rot["neck"] = Vector3(.12, .25 * sin(a), 0)   # head low, feeling side to side
			rot["head"] = Vector3(.06, .2 * sin(a + .6), 0)
			wave = .05
		"walk":
			wave = .22
			add["body"] = Vector3(0, -.008 * cos(a * 4.0), 0)
		"run":
			wave = .3
			add["body"] = Vector3(0, -.02, 0)
		"strike":
			var crouch := _sm(0, .35, ph_) * (1.0 - _sm(.42, .5, ph_))
			var leap := _sm(.4, .52, ph_) * (1.0 - _sm(.62, .95, ph_))
			add["body"] = Vector3(0, -.1 * crouch + .12 * leap, -.05 * crouch + .5 * leap)
			rot["body"] = Vector3(.08 * crouch - .15 * leap, 0, 0)
			rot["neck"] = Vector3(.2 * crouch - .25 * leap, 0, 0)
			rot["jaw"] = Vector3(.7 * leap, 0, 0)
			feet = [[0, 0], [.5 * leap, .2 * leap], [0, 0], [.5 * leap, .2 * leap]]
	if wave > 0.0:   # the body swims from side to side as it goes
		rot["chest"] = Vector3(0, wave * sin(a), 0)
		rot["spine"] = Vector3(0, -wave * .5 * sin(a), 0)
		rot["pelvis"] = Vector3(0, -wave * .8 * sin(a), 0)
		if not rot.has("neck"):
			rot["neck"] = Vector3(0, -wave * .7 * sin(a), 0)
	var tails := ["tail1", "tail2", "tail3"]
	for t in 3:
		rot[tails[t]] = Vector3(.04, (wave + .08) * 1.2 * sin(a - (t + 1) * .9), 0)
	return feet


## Ash Lion: the beacon-dogs, the great hounds every beacon kept to guard the oil; when the keepers died the
## dogs kept guarding, and the fire got into them. A great, slow beast of cinders: a deep chest and heavy
## shoulders, a mane of cinder spikes, a long heavy head with fire in its throat, thick legs on wide paws and a
## heavy tail. Its hide is cracked all over with embers; its eyes the Ash Plains' warning hue.
static func lion() -> Dictionary:
	var B := [["body", "", Vector3(0, .9, 0)], ["pelvis", "body", Vector3(0, .86, -.55)], ["spine", "body", Vector3(0, .92, -.1)],
		["chest", "spine", Vector3(0, .95, .35)], ["neck", "chest", Vector3(0, 1.02, .62)], ["head", "neck", Vector3(0, 1.12, .86)],
		["jaw", "head", Vector3(0, 1.02, .92)], ["tail1", "pelvis", Vector3(0, .9, -.72)], ["tail2", "tail1", Vector3(0, .82, -1.05)],
		["tail3", "tail2", Vector3(0, .66, -1.32)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("chest", Vector3(0, .96, .46), Vector3(0, .9, .15), .29, .25)
	cap.call("chest", Vector3(0, .8, .38), Vector3(0, .78, .18), .2, .18)   # the deep brisket
	cap.call("spine", Vector3(0, .92, .15), Vector3(0, .88, -.36), .19, .16)
	cap.call("pelvis", Vector3(0, .87, -.34), Vector3(0, .86, -.66), .18, .17)
	var z := .45
	while z > -.7:   # the spine's knuckles under the hide
		var yy := 1.16 - .03 * (z - .45) * (z - .45) - (.0 if z > .1 else (.1 - z) * .12)
		cap.call("chest" if z > .1 else ("spine" if z > -.36 else "pelvis"), Vector3(0, yy, z), Vector3(0, yy, z), .045, .045, 1)
		z -= .12
	for k in 14:   # the mane: spikes of cinder round the neck and shoulders
		var th := -PI * .1 + PI * 1.2 * k / 13.0
		var ring := Vector3(cos(th), sin(th), 0)
		var base := Vector3(0, 1.0, .58) + ring * .16
		var tip := Vector3(0, 1.0, .34) + ring * Vector3(.36, .38, 0) + Vector3(0, .04 * sin(k * 2.1), .04 * cos(k * 1.7))
		cap.call("neck" if k % 2 else "chest", base, tip, .065, .012)
	cap.call("neck", Vector3(0, .98, .52), Vector3(0, 1.08, .8), .17, .14)
	cap.call("head", Vector3(0, 1.15, .84), Vector3(0, 1.13, 1.02), .15, .12)
	cap.call("head", Vector3(0, 1.1, 1.02), Vector3(0, 1.06, 1.2), .095, .075)   # the muzzle
	cap.call("head", Vector3(-.1, 1.21, .98), Vector3(.1, 1.21, .98), .035, .035)   # the brow
	cap.call("jaw", Vector3(0, 1.0, .9), Vector3(0, .99, 1.18), .085, .06)
	cap.call("jaw", Vector3(0, 1.01, 1.0), Vector3(0, 1.01, 1.0), .045, .045, 3, true)   # the fire in its throat, seen when it opens
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .085, 1.18, 1.035), Vector3(s * .085, 1.18, 1.035), .04, .04, 2, true)   # sockets, set in whole
		cap.call("head", Vector3(s * .085, 1.18, 1.065), Vector3(s * .085, 1.18, 1.065), .02, .02, 3, true)
		cap.call("head", Vector3(s * .09, 1.25, .86), Vector3(s * .13, 1.36, .8), .04, .008)   # short ears
		cap.call("jaw", Vector3(s * .045, 1.04, 1.17), Vector3(s * .045, 1.1, 1.17), .014, .003, 7, true)   # fangs
		cap.call("head", Vector3(s * .05, 1.05, 1.19), Vector3(s * .05, .99, 1.19), .016, .003, 7, true)
		for t in 3:
			var tz := 1.12 - t * .05
			cap.call("jaw", Vector3(s * .055, 1.04, tz), Vector3(s * .055, 1.07, tz), .008, .002, 7, true)
	cap.call("tail1", Vector3(0, .9, -.7), Vector3(0, .82, -1.05), .07, .055)
	cap.call("tail2", Vector3(0, .82, -1.05), Vector3(0, .66, -1.32), .055, .04)
	cap.call("tail3", Vector3(0, .66, -1.32), Vector3(0, .52, -1.52), .04, .012)
	for k in 4:   # a brush of cinder at the tail's end
		cap.call("tail3", Vector3(0, .58, -1.45), Vector3(.05 * sin(k * 1.6), .5 + .05 * cos(k * 2.3), -1.62), .03, .006)
	var legs := []
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		B.append(["thigh" + S, "pelvis", Vector3(s * .18, .85, -.6)])
		B.append(["shin" + S, "thigh" + S, Vector3(s * .22, .48, -.42)])
		B.append(["meta" + S, "shin" + S, Vector3(s * .22, .22, -.7)])
		cap.call("thigh" + S, Vector3(s * .17, .88, -.58), Vector3(s * .22, .5, -.42), .17, .1)
		cap.call("shin" + S, Vector3(s * .22, .48, -.42), Vector3(s * .22, .22, -.7), .08, .065)
		cap.call("shin" + S, Vector3(s * .22, .48, -.42), Vector3(s * .22, .48, -.42), .075, .075, 1)
		cap.call("meta" + S, Vector3(s * .22, .22, -.7), Vector3(s * .22, .05, -.62), .065, .07)
		cap.call("meta" + S, Vector3(s * .22, .06, -.62), Vector3(s * .22, .05, -.54), .095, .09)
		for d in [-1.0, -.33, .33, 1.0]:
			cap.call("meta" + S, Vector3(s * .22 + d * .05, .03, -.5), Vector3(s * .22 + d * .055, .0, -.45), .022, .004, 7, true)
		legs.append({"chain": ["thigh" + S, "shin" + S, "meta" + S], "home": Vector2(s * .22, -.56), "up": Vector3(0, .17, -.08),
			"pole": Vector3(0, 0, 1), "lift": .16, "end": Vector3(s * .22, 0, -.54)})
		B.append(["arm" + S, "chest", Vector3(s * .2, .9, .42)])
		B.append(["fore" + S, "arm" + S, Vector3(s * .24, .5, .38)])
		B.append(["hand" + S, "fore" + S, Vector3(s * .24, .12, .48)])
		cap.call("arm" + S, Vector3(s * .19, .96, .46), Vector3(s * .24, .5, .38), .18, .1)
		cap.call("fore" + S, Vector3(s * .24, .5, .38), Vector3(s * .24, .5, .38), .085, .085, 1)
		cap.call("fore" + S, Vector3(s * .24, .5, .38), Vector3(s * .24, .12, .48), .085, .07)
		cap.call("hand" + S, Vector3(s * .24, .1, .5), Vector3(s * .24, .06, .62), .1, .09)
		for d in [-1.0, -.33, .33, 1.0]:
			cap.call("hand" + S, Vector3(s * .24 + d * .055, .03, .68), Vector3(s * .24 + d * .06, .0, .73), .024, .004, 7, true)
		legs.append({"chain": ["arm" + S, "fore" + S, "hand" + S], "home": Vector2(s * .24, .58), "up": Vector3(0, .12, -.1),
			"pole": Vector3(0, -.2, -1), "lift": .14, "end": Vector3(s * .24, 0, .6)})
	return {"key": "lion", "warn": Color("e0762e"), "heat": .25, "cell": .026, "k": .05, "sigma": .035, "bones": B, "caps": C, "legs": legs,
		"run_at": 4.6, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.5, "duty": .6, "off": [0, .5, .25, .75]},
			"walk": {"v": 1.8, "f": .8, "duty": .66, "off": [0, .25, .5, .75]},
			"run": {"v": 5.0, "f": 1.7, "duty": .4, "off": [0, .55, .1, .65]},
			"strike": {"v": 0.0, "f": 1.0 / 1.6, "duty": 1.0, "off": [0, 0, 0, 0]}}}


static func lion_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var feet := []
	match g:
		"stand":
			add["chest"] = Vector3(0, .012 * sin(a * 2.0), 0)   # slow, heavy breaths
			rot["neck"] = Vector3(.05, .2 * sin(a), 0)
			rot["head"] = Vector3(.05 * sin(a * 2.0), .15 * sin(a + .5), 0)
			rot["jaw"] = Vector3(.06 + .04 * sin(a * 2.0), 0, 0)
		"walk":
			add["body"] = Vector3(0, -.02 * cos(a * 4.0) - .03, 0)
			rot["body"] = Vector3(0, 0, .03 * sin(a))
			rot["chest"] = Vector3(0, .06 * sin(a), 0)
			rot["pelvis"] = Vector3(0, -.06 * sin(a), 0)
			rot["neck"] = Vector3(.12, 0, 0)
			rot["head"] = Vector3(-.05 + .04 * sin(a * 2.0), 0, 0)
		"run":
			add["body"] = Vector3(0, .05 * sin(a + 1.0) - .06, 0)
			rot["spine"] = Vector3(.1 * sin(a + .4), 0, 0)
			rot["chest"] = Vector3(-.07 * sin(a + .4), 0, 0)
			rot["pelvis"] = Vector3(-.08 * sin(a + .4), 0, 0)
			rot["neck"] = Vector3(.05, 0, 0)
		"strike":
			# it gathers, head low, and throws its fire forward in a fan, the jaw wide
			var gather := _sm(0, .4, ph_) * (1.0 - _sm(.5, .6, ph_))
			var out := _sm(.45, .6, ph_) * (1.0 - _sm(.85, 1.0, ph_))
			add["body"] = Vector3(0, -.1 * gather - .04 * out, -.06 * gather + .08 * out)
			rot["body"] = Vector3(.06 * gather - .04 * out, 0, 0)
			rot["neck"] = Vector3(.35 * gather - .25 * out, .25 * out * sin(ph_ * 18.0), 0)
			rot["head"] = Vector3(.1 * gather - .2 * out, 0, 0)
			rot["jaw"] = Vector3(.1 * gather + .75 * out, 0, 0)
	var sway := .08 if g == "run" else .22
	var tails := ["tail1", "tail2", "tail3"]
	for t in 3:
		rot[tails[t]] = Vector3((.0 if g == "run" else .2) + .04 * sin(a * 2.0 - t), sway * sin(a * (2.0 if g == "stand" else 1.0) - t * .9), 0)
	return feet


## Gilt Idol: the Order's vain, clerics who kept their own portraits in gold leaf in the beacon halls; their
## faces were the thing they loved, so their faces are what the Mouth left them. A heavy, hunched figure of
## ash, slow and broad, a golden mask for a face and gold plates over its chest (armoured in front), gold
## bands on its forearms. It lifts a hand to its face when struck there. Its eyes the Ash Plains' warning hue.
static func idol() -> Dictionary:
	var B := [["body", "", Vector3(0, .98, 0)], ["pelvis", "body", Vector3(0, .98, 0)], ["spine", "pelvis", Vector3(0, 1.24, .02)],
		["chest", "spine", Vector3(0, 1.48, .06)], ["neck", "chest", Vector3(0, 1.66, .1)], ["head", "neck", Vector3(0, 1.8, .14)],
		["jaw", "head", Vector3(0, 1.76, .2)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("pelvis", Vector3(-.15, .98, 0), Vector3(.15, .98, 0), .15, .15)
	cap.call("pelvis", Vector3(0, .98, .0), Vector3(0, 1.3, .04), .18, .19)
	cap.call("chest", Vector3(0, 1.36, .05), Vector3(0, 1.58, .07), .22, .24)
	cap.call("chest", Vector3(0, 1.56, -.08), Vector3(0, 1.56, -.08), .21, .21)   # the hunch
	for s in [-1.0, 1.0]:
		cap.call("chest", Vector3(s * .25, 1.6, .03), Vector3(s * .25, 1.6, .03), .15, .15)
	var y := 1.0
	while y < 1.74:
		var bz := -.16 - (y - 1.0) * .12
		cap.call("pelvis" if y < 1.15 else ("spine" if y < 1.4 else "chest"), Vector3(0, y, bz), Vector3(0, y, bz), .04, .04, 1)
		y += .08
	cap.call("neck", Vector3(0, 1.62, .08), Vector3(0, 1.76, .12), .1, .09)
	cap.call("head", Vector3(0, 1.84, .1), Vector3(0, 1.84, .14), .14, .135)
	# the golden face, set on the skull whole (gold is never melted into the ash)
	cap.call("head", Vector3(0, 1.86, .2), Vector3(0, 1.8, .21), .115, .1, 8, true)
	cap.call("head", Vector3(0, 1.88, .31), Vector3(0, 1.8, .325), .022, .03, 8, true)   # the nose
	cap.call("head", Vector3(-.07, 1.905, .29), Vector3(.07, 1.905, .29), .022, .022, 8, true)   # the brow
	cap.call("head", Vector3(-.035, 1.755, .3), Vector3(.035, 1.755, .3), .015, .015, 8, true)   # closed lips, smiling
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .045, 1.865, .305), Vector3(s * .045, 1.865, .305), .016, .016, 3, true)
		# the gold plates over its chest, a ridge between
		cap.call("chest", Vector3(s * .11, 1.53, .2), Vector3(s * .12, 1.42, .19), .125, .115, 8, true)
	cap.call("chest", Vector3(0, 1.58, .3), Vector3(0, 1.34, .27), .025, .025, 8, true)
	var legs := []
	var arms := []
	_biped_limbs(B, cap, legs, arms, {"hip": Vector3(.15, .96, 0), "knee": Vector3(.17, .54, .06), "ankle": Vector3(.17, .1, -.03),
		"toe": Vector3(.17, .02, .16), "r": [.14, .1, .095, .085, .07, .075], "m": [0, 0, 0, 0], "knob": 0, "lift": .1,
		"shoulder": Vector3(.3, 1.58, .04), "elbow": Vector3(.38, 1.2, .08), "wrist": Vector3(.4, .86, .16),
		"fingers": Vector3(.41, .72, .21), "a": [.105, .085, .08, .065]})
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		cap.call("fore" + S, Vector3(s * .392, 1.06, .115), Vector3(s * .397, .96, .135), .088, .085, 8, true)   # gold bands
	return {"key": "idol", "warn": Color("e0762e"), "cell": .022, "k": .04, "sigma": .03, "bones": B, "caps": C, "legs": legs, "arms": arms,
		"run_at": 4.0, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 4.0, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.8, "f": .75, "duty": .68, "off": [0, .5]},
			"run": {"v": 3.6, "f": 1.3, "duty": .45, "off": [0, .5]},
			"strike": {"v": 0.0, "f": 1.0 / 0.9, "duty": 1.0, "off": [0, 0]}}}


static func idol_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	var a := ph_ * TAU
	match g:
		"stand":
			add["chest"] = Vector3(0, .01 * sin(a * 2.0), 0)
			rot["spine"] = Vector3(.1, 0, 0)
			rot["head"] = Vector3(-.05, .2 * sin(a), 0)
			hands.append_array([[0, Vector3(-.42, .9, .2), Vector3(-1, 0, -.5)], [1, Vector3(.42, .9, .2), Vector3(1, 0, -.5)]])
		"walk":
			add["body"] = Vector3(0, -.03 * cos(a * 2.0) - .04, 0)
			rot["body"] = Vector3(0, .05 * sin(a), .06 * sin(a))   # a heavy, rolling gait
			rot["spine"] = Vector3(.12, 0, 0)
			rot["chest"] = Vector3(0, -.08 * sin(a), 0)
			rot["head"] = Vector3(-.1, .04 * sin(a), 0)
			hands.append_array([[0, Vector3(-.42, .92, .2 - .14 * sin(a)), Vector3(-1, 0, -.5)], [1, Vector3(.42, .92, .2 + .14 * sin(a)), Vector3(1, 0, -.5)]])
		"run":
			add["body"] = Vector3(0, -.05 * cos(a * 2.0) - .08, 0)
			rot["body"] = Vector3(0, .08 * sin(a), .07 * sin(a))
			rot["spine"] = Vector3(.25, 0, 0)
			rot["head"] = Vector3(-.25, 0, 0)
			hands.append_array([[0, Vector3(-.42, 1.0, .2 - .3 * sin(a)), Vector3(-1, 0, -1)], [1, Vector3(.42, 1.0, .2 + .3 * sin(a)), Vector3(1, 0, -1)]])
		"strike":
			# struck in the face: it turns its head aside and lifts its right hand over the gold, then lowers it
			var up := _sm(0, .25, ph_) * (1.0 - _sm(.7, 1.0, ph_))
			rot["spine"] = Vector3(.1 - .08 * up, -.15 * up, 0)
			rot["head"] = Vector3(.15 * up, .35 * up, 0)
			hands.append_array([[0, Vector3(-.42, .92 + .1 * up, .2), Vector3(-1, 0, -.5)],
				[1, Vector3(.42, .92, .2).lerp(Vector3(.06, 1.84, .42), up), Vector3(1, -.5, -.4)]])
	return []


## Bile Choir: novices of the evening office who lost their voices in the Lesser Silence; the Mouth gave them
## something else to bring up. A hunched thing that hangs in the air and keeps its distance: a bowed back
## under the rags of a novice's hood, a long neck thrust forward, a swollen throat and a jaw that drops to spit,
## withered arms folded at its chest as if in prayer, and no legs, only strips of hide and rag trailing below.
## Its eyes and its burning bile are the Ash Plains' warning hue.
static func choir() -> Dictionary:
	var B := [["body", "", Vector3(0, 0, 0)], ["spine", "body", Vector3(0, .1, 0)], ["chest", "spine", Vector3(0, .3, .02)],
		["neck", "chest", Vector3(0, .44, .12)], ["head", "neck", Vector3(0, .52, .25)], ["jaw", "head", Vector3(0, .47, .29)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("spine", Vector3(0, -.02, 0), Vector3(0, .2, 0), .085, .125)
	cap.call("chest", Vector3(0, .2, 0), Vector3(0, .38, .03), .135, .15)
	cap.call("chest", Vector3(0, .38, -.07), Vector3(0, .36, -.07), .14, .14)   # the bowed back
	var y := .04
	while y < .5:
		var bz := -.1 - .08 * sin(y * 4.0)
		cap.call("spine" if y < .2 else "chest", Vector3(0, y, bz), Vector3(0, y, bz), .026, .026, 1)
		y += .055
	cap.call("neck", Vector3(0, .4, .06), Vector3(0, .5, .21), .058, .046)
	cap.call("neck", Vector3(0, .43, .17), Vector3(0, .42, .23), .068, .058)   # the throat, swollen with bile
	cap.call("head", Vector3(0, .54, .23), Vector3(0, .53, .31), .066, .048, 1)
	cap.call("jaw", Vector3(0, .48, .26), Vector3(0, .45, .35), .04, .028, 1)
	cap.call("jaw", Vector3(0, .475, .3), Vector3(0, .475, .3), .026, .026, 3, true)   # bile in its mouth
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .028, .545, .305), Vector3(s * .028, .545, .305), .022, .022, 2, true)
		cap.call("head", Vector3(s * .028, .545, .325), Vector3(s * .028, .545, .325), .011, .011, 3, true)
		for t in 3:
			var tz := .345 - t * .022
			cap.call("jaw", Vector3(s * (.01 + t * .008), .47, tz), Vector3(s * (.01 + t * .008), .49, tz), .006, .002, 7, true)
	# the hood, ragged, over the back of the skull and the shoulders
	cap.call("head", Vector3(0, .575, .21), Vector3(0, .54, .15), .07, .08, 9, true)
	cap.call("chest", Vector3(0, .44, .0), Vector3(0, .36, -.1), .1, .13, 9, true)
	for k in 5:
		var a := -1.2 + k * .6
		cap.call("chest", Vector3(sin(a) * .15, .38, cos(a) * .1 - .04), Vector3(sin(a) * .2, .22 - .04 * (k % 2), cos(a) * .12 - .06), .05, .02, 9, true)
	# withered arms folded at its chest
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		B.append(["arm" + S, "chest", Vector3(s * .15, .36, .05)])
		B.append(["fore" + S, "arm" + S, Vector3(s * .18, .18, .12)])
		B.append(["hand" + S, "fore" + S, Vector3(s * .05, .24, .2)])
		cap.call("arm" + S, Vector3(s * .15, .36, .05), Vector3(s * .18, .18, .12), .03, .024)
		cap.call("fore" + S, Vector3(s * .18, .18, .12), Vector3(s * .18, .18, .12), .026, .026, 1)
		cap.call("fore" + S, Vector3(s * .18, .18, .12), Vector3(s * .05, .24, .2), .022, .018)
		for d in [-1.0, 0.0, 1.0]:
			cap.call("hand" + S, Vector3(s * .05, .24, .2), Vector3(s * .015, .27 + d * .012, .23), .008, .004, 1)
	# below, no legs: strips of hide and rag trailing
	for i in 5:
		var a := TAU * i / 5.0 + .3
		var top := Vector3(cos(a) * .08, -.02, sin(a) * .07)
		var T := "t%d" % i
		B.append([T + "a", "body", top])
		B.append([T + "b", T + "a", top + Vector3(cos(a) * .03, -.22, sin(a) * .02 - .03)])
		B.append([T + "c", T + "b", top + Vector3(cos(a) * .05, -.46, sin(a) * .03 - .08)])
		var m := 9 if i % 2 else 0
		var pa: Vector3 = B[B.size() - 3][2]
		var pb: Vector3 = B[B.size() - 2][2]
		var pc: Vector3 = B[B.size() - 1][2]
		cap.call(T + "a", pa, pb, .045, .03, m, m == 9)
		cap.call(T + "b", pb, pc, .03, .016, m, m == 9)
		cap.call(T + "c", pc, pc + Vector3(0, -.14, -.03), .016, .004, m, m == 9)
	return {"key": "choir", "warn": Color("e0762e"), "grain": 1.6, "cell": .01, "k": .02, "sigma": .014, "bones": B, "caps": C, "legs": [],
		"run_at": 3.0, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": 1.0, "off": []},
			"walk": {"v": 1.5, "f": .5, "duty": 1.0, "off": []},
			"run": {"v": 4.0, "f": .8, "duty": 1.0, "off": []},
			"strike": {"v": 0.0, "f": 1.0, "duty": 1.0, "off": []}}}


static func choir_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var lean := .0 if g == "stand" else (.2 if g == "walk" else .4)
	add["body"] = Vector3(0, .03 * sin(a), 0)
	rot["body"] = Vector3(lean, 0, .06 * sin(a * .5))
	rot["neck"] = Vector3(.1 * sin(a + 1.0), .15 * sin(a * .5), 0)
	rot["armL"] = Vector3(.05 * sin(a), 0, 0)
	rot["armR"] = Vector3(.05 * sin(a + .5), 0, 0)
	if g == "strike":
		# three notes hummed, the throat working; then the head goes back and lurches forward, the jaw dropped
		var hum := 1.0 - _sm(.6, .7, ph_)
		var back := _sm(.5, .66, ph_) * (1.0 - _sm(.68, .74, ph_))
		var spit := _sm(.68, .76, ph_) * (1.0 - _sm(.88, 1.0, ph_))
		var note := sin(ph_ * TAU * 3.0 / .6) * .5 + .5
		rot["chest"] = Vector3(-.25 * back + .3 * spit, 0, 0)
		rot["neck"] = Vector3(.06 * note * hum - .4 * back + .35 * spit, 0, 0)
		rot["head"] = Vector3(-.2 * back + .1 * spit, 0, 0)
		rot["jaw"] = Vector3(.12 * note * hum + .9 * spit, 0, 0)
	for i in 5:   # the trailing strips sway after it
		var w := sin(a * 2.0 + i * 1.3)
		rot["t%da" % i] = Vector3(lean * .8 + .1 * w, 0, .1 * sin(a + i))
		rot["t%db" % i] = Vector3(lean * .6 + .2 * sin(a * 2.0 + i * 1.3 - .8), 0, .12 * sin(a + i - .8))
		rot["t%dc" % i] = Vector3(lean * .5 + .25 * sin(a * 2.0 + i * 1.3 - 1.6), 0, .15 * sin(a + i - 1.6))
	return []


## Cinder Mote: not people; what is left of the beacon fires, sparks that flew up when the bowls were thrown
## down, drawn to warmth because they remember being fire. Small and quick: a lump of cinder cracked through
## with fire, a ring of teeth round a glowing mouth, spikes of cinder and four flickering flakes of ash for wings.
static func mote() -> Dictionary:
	var B := [["body", "", Vector3(0, 0, 0)], ["jaw", "body", Vector3(0, -.03, .07)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("body", Vector3(0, .01, .02), Vector3(0, 0, -.06), .095, .07)
	cap.call("body", Vector3(0, 0, -.06), Vector3(0, -.01, -.14), .07, .02)   # a tail of ash, like a spark's
	for k in 9:   # spikes of cinder
		var a := k * 2.4
		var dir := Vector3(cos(a) * .9, sin(a * 1.3) * .8 + .3, -.3 - .4 * sin(a * .7)).normalized()
		cap.call("body", dir * .06, dir * .14, .03, .004)
	cap.call("body", Vector3(0, .0, .085), Vector3(0, .0, .085), .03, .03, 3, true)   # the fire in its mouth
	for k in 8:   # a ring of teeth
		var a := k * TAU / 8.0
		var r := Vector3(cos(a) * .045, sin(a) * .04, .09)
		cap.call("jaw" if sin(a) < 0 else "body", r, r * Vector3(.6, .6, 1.0) + Vector3(0, 0, .02), .01, .002, 7, true)
	for s in [-1.0, 1.0]:
		cap.call("body", Vector3(s * .04, .05, .07), Vector3(s * .04, .05, .07), .012, .012, 3, true)
		for w in 2:
			var S := ("L" if s < 0 else "R") + str(w)
			var root := Vector3(s * .05, .05, .01 - w * .05)
			B.append(["wing" + S, "body", root])
			var tip := root + Vector3(s * .13, .07 - w * .02, -.03 - w * .03)
			cap.call("wing" + S, root, tip, .016, .004, 1)
			cap.call("wing" + S, root + Vector3(0, 0, -.015), tip + Vector3(-s * .02, -.03, -.04), .013, .003, 1)
	return {"key": "mote", "pupil": 0.0, "warn": Color("e0762e"), "grain": 3.0, "heat": 1.0, "cell": .006, "k": .015, "sigma": .01, "bones": B, "caps": C, "legs": [],
		"run_at": 4.0, "gaits": {"stand": {"v": 0.0, "f": 6.0, "duty": 1.0, "off": []},
			"walk": {"v": 2.5, "f": 8.0, "duty": 1.0, "off": []},
			"run": {"v": 6.0, "f": 10.0, "duty": 1.0, "off": []},
			"strike": {"v": 0.0, "f": 2.0, "duty": 1.0, "off": []}}}


static func mote_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var beat := sin(a)
	add["body"] = Vector3(.008 * sin(a * 3.0), .012 * cos(a), 0)   # it jitters as it flies
	rot["body"] = Vector3(.1 * sin(a * 2.0) + (.25 if g == "run" else 0.0), .08 * sin(a * 3.0), 0)
	rot["jaw"] = Vector3(.3 + .25 * sin(a * 2.0) if g != "strike" else .2 + .8 * _sm(.3, .5, ph_) * (1.0 - _sm(.6, .9, ph_)), 0, 0)
	for w in 2:
		rot["wingL%d" % w] = Vector3(0, 0, -.9 * beat - .2 + w * .2)
		rot["wingR%d" % w] = Vector3(0, 0, .9 * beat + .2 - w * .2)
	return []


## Ember Wisp (bible, Foes: "A live coal with a will. The motes' elder ... it dims just before it strikes"): a
## coal the size of a head, cracked through with fire, flames licking up from it, a split for a mouth, and three
## lesser cinders that wheel about it like moths. Drawn with heat; the fire itself is particles (FoeBody).
static func wisp() -> Dictionary:
	var B := [["body", "", Vector3(0, .45, 0)], ["jaw", "body", Vector3(0, .41, .1)], ["crown", "body", Vector3(0, .55, 0)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var o := Vector3(0, .45, 0)
	cap.call("body", o + Vector3(0, .01, .02), o + Vector3(0, -.01, -.05), .13, .11)   # the coal
	for k in 11:   # its facets: lumps of cinder, the coal broken and burnt unevenly
		var a := k * 2.39996
		var y := 1.0 - 2.0 * (k + .5) / 11.0
		var r := sqrt(1.0 - y * y)
		var dir := Vector3(cos(a) * r, y * .85, sin(a) * r).normalized()
		cap.call("body", o + dir * .09, o + dir * .13, .055 - .01 * (k % 3), .03)
	cap.call("body", o + Vector3(0, -.08, -.08), o + Vector3(0, -.16, -.2), .06, .01)   # ash falling from it, a tail
	cap.call("jaw", o + Vector3(-.06, -.03, .115), o + Vector3(.06, -.03, .115), .022, .022, 3, true)   # the split mouth, all fire
	for s in [-1.0, 1.0]:
		cap.call("body", o + Vector3(s * .05, .04, .12), o + Vector3(s * .05, .04, .12), .02, .02, 3, true)   # two hotter spots, its eyes
	for k in 6:   # the flames' roots, glowing, that lick up from the top
		var a := k * TAU / 6.0
		var r := Vector3(cos(a) * .06, 0, sin(a) * .06)
		cap.call("crown", o + Vector3(0, .1, 0) + r, o + Vector3(0, .14 + .02 * (k % 2), 0) + r * 1.2, .022, .006, 3, true)
	for i in 3:   # the lesser cinders
		B.append(["o%d" % i, "body", o])
		var at := o + Vector3(.26, .0, 0)
		cap.call("o%d" % i, at, at + Vector3(0, 0, -.03), .028, .018)
		cap.call("o%d" % i, at + Vector3(0, 0, .02), at + Vector3(0, 0, .02), .012, .012, 3, true)
	return {"key": "ewisp", "pupil": 0.0, "warn": Color("ff7a2a"), "grain": 2.0, "heat": .55, "cell": .008, "k": .02, "sigma": .012, "bones": B, "caps": C, "legs": [],
		"float": true, "fire": [Vector3(0, .5, 0), Vector3(.08, .05, .08), 40], "tall": .7,
		"run_at": 4.0, "gaits": {"stand": {"v": 0.0, "f": .7, "duty": 1.0, "off": []},
			"walk": {"v": 2.5, "f": 1.0, "duty": 1.0, "off": []},
			"run": {"v": 6.0, "f": 1.4, "duty": 1.0, "off": []},
			"strike": {"v": 0.0, "f": 1.0, "duty": 1.0, "off": []}}}


static func wisp_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	# it bobs and turns slowly; before it strikes it draws in on itself (it dims), then throws itself forward
	var draw := 0.0
	var lunge := 0.0
	if g == "strike":
		draw = _sm(0, .4, ph_) * (1.0 - _sm(.45, .55, ph_))
		lunge = _sm(.45, .6, ph_) * (1.0 - _sm(.7, 1.0, ph_))
	add["body"] = Vector3(.02 * sin(a * 2.0), .04 * sin(a) - .05 * draw, .45 * lunge - .08 * draw)
	rot["body"] = Vector3(.2 * lunge - .15 * draw + (.25 if g == "run" else 0.0), .3 * sin(a), .1 * sin(a * 2.0))
	rot["jaw"] = Vector3(.2 + .15 * sin(a * 3.0) + .7 * lunge, 0, 0)
	rot["crown"] = Vector3(.15 * sin(a * 2.0), a, 0)
	add["crown"] = Vector3(0, -.06 * draw, 0)
	for i in 3:
		var t := a * (1.0 + .35 * i) + i * 2.1
		rot["o%d" % i] = Vector3(.5 * sin(t * .7 + i), t * (1.0 if i != 1 else -1.0), .3 * cos(t * .5))
	return []


## Mite: nothing; the Watching Discs' fear, given legs, let down to bite and dying with its disc. A small,
## round, pale biting thing: a shell of old bone, a head that is mostly mouth, too many small eyes in the Salt
## Flats' warning hue, six legs that paddle at the air as it drops, and two buzzing scraps of wing.
static func mite() -> Dictionary:
	var B := [["body", "", Vector3(0, 0, 0)], ["head", "body", Vector3(0, 0, .08)], ["jaw", "head", Vector3(0, -.02, .12)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 1, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("body", Vector3(0, .01, -.02), Vector3(0, .0, -.12), .075, .055)
	cap.call("body", Vector3(-.05, .06, -.06), Vector3(.05, .06, -.06), .02, .02)   # ridges across its back
	cap.call("body", Vector3(-.045, .05, -.11), Vector3(.045, .05, -.11), .016, .016)
	cap.call("head", Vector3(0, 0, .06), Vector3(0, -.005, .12), .05, .04, 0)
	cap.call("jaw", Vector3(0, -.025, .1), Vector3(0, -.03, .15), .03, .02, 2)
	for s in [-1.0, 1.0]:
		cap.call("jaw", Vector3(s * .02, -.02, .15), Vector3(s * .008, -.035, .18), .01, .002, 7, true)   # mandibles
		for e in 3:
			var p := Vector3(s * (.015 + e * .014), .035 - e * .006, .12 - e * .012)
			cap.call("head", p, p, .008 - e * .001, .008 - e * .001, 3, true)
		for i in 3:
			var S := ("L" if s < 0 else "R") + str(i)
			var z := .05 - i * .05
			var hip := Vector3(s * .05, -.02, z)
			var knee := Vector3(s * .12, .01, z + .01 - i * .01)
			var tip := Vector3(s * .16, -.09, z + .02 - i * .03)
			B.append(["leg" + S, "body", hip])
			B.append(["shin" + S, "leg" + S, knee])
			cap.call("leg" + S, hip, knee, .014, .01, 2)
			cap.call("shin" + S, knee, tip, .01, .003, 2)
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		B.append(["wing" + S, "body", Vector3(s * .02, .07, -.02)])
		cap.call("wing" + S, Vector3(s * .02, .07, -.02), Vector3(s * .07, .1, -.12), .012, .003, 9, true)
		cap.call("wing" + S, Vector3(s * .02, .07, -.03), Vector3(s * .04, .09, -.14), .01, .002, 9, true)
	return {"key": "mite", "warn": Color("fff0b0"), "grain": 3.0, "cell": .006, "k": .012, "sigma": .009, "bones": B, "caps": C, "legs": [],
		"run_at": 4.0, "gaits": {"stand": {"v": 0.0, "f": 3.0, "duty": 1.0, "off": []},
			"walk": {"v": 2.5, "f": 4.0, "duty": 1.0, "off": []},
			"run": {"v": 6.0, "f": 6.0, "duty": 1.0, "off": []},
			"strike": {"v": 0.0, "f": 2.0, "duty": 1.0, "off": []}}}


static func mite_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	add["body"] = Vector3(0, .01 * sin(a * 2.0), 0)
	rot["body"] = Vector3(.15 if g == "run" else .05, 0, .06 * sin(a))
	rot["jaw"] = Vector3(.15 + .15 * sin(a * 3.0), 0, 0)
	for s in ["L", "R"]:
		var sg := -1.0 if s == "L" else 1.0
		rot["wing" + s] = Vector3(0, 0, sg * (.6 * sin(a * 4.0) + .2))
		for i in 3:
			var p := a + i * 2.1 + (0.0 if s == "L" else PI)
			rot["leg%s%d" % [s, i]] = Vector3(0, .35 * sin(p), sg * (.2 * cos(p) - .1))   # paddling at the air
			rot["shin%s%d" % [s, i]] = Vector3(.25 * sin(p + .8), 0, 0)
	return []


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
	var d: Dictionary
	match k:
		"hauler": d = hauler()
		"crawler": d = crawler()
		"howler": d = howler()
		"lurker": d = lurker()
		"lion": d = lion()
		"idol": d = idol()
		"choir": d = choir()
		"mote": d = mote()
		"ewisp": d = wisp()
		_ when SculptBeast.CATS.has(k): d = SculptBeast.cat(k)
		"kcrab": d = SculptBeast.crab()
		"kbeetle": d = SculptBeast.beetle()
		_ when SculptGreat.has(k): d = SculptGreat.data(k)
		"mite": d = mite()
		"ugun", "ublade", "ubrute", "umark", "uflame", "udeacon", "uwarden", "uknight", "uvigil", "utunnel", "ucoat", "xrifle", "xpistol", "xshot", "xknife", "xspear", "xbow": d = SculptFolk.unlit(k)
		"hhollow", "hdrowned", "hcolossus": d = SculptFolk.dead(k)
		"sbones", "srifle": d = SculptFolk.bones(k)
		_: d = stalker()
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
	d["parent_i"] = PackedInt32Array(parent)
	d["rest_t"] = rest_l.map(func(o): return Transform3D(Basis.IDENTITY, o))
	var at := {}
	for i in names.size():
		at[names[i]] = i
	d["at"] = at
	d["axis"] = axis
	for suffix in ["", "_low"]:
		var p: String = DIR + k + suffix + ".res"
		if ResourceLoader.exists(p):
			d["mesh" + suffix] = load(p)
	if ResourceLoader.exists(DIR + k + "_moves.res"):
		d["moves"] = load(DIR + k + "_moves.res")
	_kinds[k] = d
	return d


## Where shots land on a form: a capsule about each bone's soft parts (the trunk, the head, the upper arms), in
## the form's own space at size 1 with the ground at 0, as [radius, from, to], the largest first. Legs, tails
## and what it carries are left out (thin, and they would catch on the ground and the walls), and every shape is
## kept clear of the ground by `clear`.
static var _hits := {}


static func hits(k: String, clear := .12, most := 10) -> Array:
	if _hits.has(k):
		return _hits[k]
	var d := data(k)
	clear = minf(clear, float(d.get("hit_clear", clear)))   # (a small beast's head is low: a hare's grazes the ground)
	var skip := {}
	for l in d.get("legs", []):
		for n in l.chain:
			skip[n] = true
	var groups := {}
	var no_hit: Dictionary = d.get("no_hit", {})
	for ci in d.caps.size():
		var c: Array = d.caps[ci]
		var b: String = c[0]
		if skip.has(b) or b.begins_with("tail") or b == "gun" or c[6] or no_hit.has(ci):
			continue
		if not groups.has(b):
			groups[b] = []
		groups[b].append(c)
	var out := []
	for b in groups:
		var cs: Array = groups[b]
		# its long axis: the two ends of its parts furthest apart
		var pts := []
		for c in cs:
			pts.append(c[1])
			pts.append(c[2])
		var A: Vector3 = pts[0]
		var E: Vector3 = pts[0]
		var best := -1.0
		for i in pts.size():
			for j in range(i + 1, pts.size()):
				var dd: float = (pts[i] as Vector3).distance_squared_to(pts[j])
				if dd > best:
					best = dd
					A = pts[i]
					E = pts[j]
		# its radius: as far as any part stands from that axis, less a little (a shot grazing fur is no hit)
		var r := 0.0
		for c in cs:
			for q in [[c[1], c[3]], [c[2], c[4]]]:
				var p: Vector3 = q[0]
				var t := clampf((p - A).dot(E - A) / maxf((E - A).length_squared(), 1e-6), 0.0, 1.0)
				r = maxf(r, p.distance_to(A.lerp(E, t)) + float(q[1]) * .9)
		if r < .04:
			continue
		r = minf(r, maxf(.06, (maxf(A.y, E.y) + r - clear) * .5))
		A.y = maxf(A.y, clear + r)
		E.y = maxf(E.y, clear + r)
		out.append([r, A, E, r * r * (A.distance_to(E) + r) + (99.0 if b in ["head", "jaw"] else 0.0), b])   # (the head always)
	out.sort_custom(func(x, y): return x[3] > y[3])
	out.resize(mini(out.size(), most))
	for o in out:
		o.remove_at(3)   # [radius, from, to, its bone]
	_hits[k] = out
	return out


## Where shots land on drawn bodies (0.45.1): the soft parts' capsules are on a moving body of their own on this
## layer, mask nothing, a child of the foe's (or the beast's) body. On the foe's own body they cost every move it
## made (the mover casts every shape it has; the raid bench, 26 December: 54 ms a frame). One body for them all:
## a body each cost as much again in moving them. Shots, slugs and blades look on this layer too, and take the
## foe from its "foe" meta.
const HIT_LAYER := 256
const HIT_NEAR := 20.0


## What a struck collider stands for: a drawn body's hit part is its foe (or beast); anything else is itself.
static func foe_of(c: Object) -> Object:
	if c != null and c.has_meta("foe"):
		var f = c.get_meta("foe")
		if is_instance_valid(f):
			return f
	return c


## Every body a shot must pass over once it has gone through body: the body and its hit parts.
static func rids_of(body: Object) -> Array[RID]:
	var out: Array[RID] = []
	if body is CollisionObject3D:
		out.append((body as CollisionObject3D).get_rid())
		for c in (body as Node).get_children():
			if c is CollisionObject3D and c.has_meta("foe"):
				out.append((c as CollisionObject3D).get_rid())
	return out


## Gives body (the foe's or the beast's own) a hit part about each of form's soft parts (hits), where the form stands.
static func fit_hits(body: Node3D, f: SculptForm) -> void:
	if not body.is_inside_tree() or f == null or not f.is_inside_tree():
		return
	var rel := body.global_transform.affine_inverse() * f.global_transform
	var k := rel.basis.get_scale().x
	var hb := AnimatableBody3D.new()   # (a body that moves: a static one is dear to move, 26 December)
	hb.sync_to_physics = false
	hb.name = "Hits"
	hb.collision_layer = HIT_LAYER
	hb.collision_mask = 0
	hb.set_meta("foe", body)
	body.add_child(hb)
	for h in hits(f.kind):
		var a: Vector3 = rel * (h[1] as Vector3)
		var b: Vector3 = rel * (h[2] as Vector3)
		var cs := CollisionShape3D.new()
		cs.name = "Hit"
		var c := CapsuleShape3D.new()
		c.radius = float(h[0]) * k
		c.height = maxf(a.distance_to(b) + 2.0 * c.radius, 2.0 * c.radius + 0.01)
		cs.shape = c
		cs.transform = _hit_place(a, b)
		hb.add_child(cs)
		f._hit_shapes.append([cs, f._d.names.find(h[3]), h[1], h[2]])
	f._hit_body = body
	if f._glob.size() == f._d.names.size():
		f._follow_hits()   # (to the pose it has now)


## A capsule's place between a and b (its length along its y), right-handed.
static func _hit_place(a: Vector3, b: Vector3) -> Transform3D:
	var up := (b - a).normalized() if a.distance_to(b) > 0.001 else Vector3.UP
	var side := up.cross(Vector3.RIGHT) if absf(up.dot(Vector3.RIGHT)) < 0.9 else up.cross(Vector3.FORWARD)
	return Transform3D(Basis(side.cross(up).normalized(), up, -side.normalized()).orthonormalized(), (a + b) * 0.5)


## The hit parts follow the bones they were made about, as it is posed (a howler's head is struck where it is).
## Each move of them rebuilds their body's shape: past 20 m, where an aim is coarser, every fourth pose.
func _follow_hits(dist := 0.0) -> void:
	if _hit_shapes.is_empty() or not is_instance_valid(_hit_body):
		return
	_hit_turn += 1
	if _hit_turn % 4 != 0 and not _aimed and (dist > HIT_NEAR or not _before_the_eye(dist)):
		return
	hits_moved += 1
	var rel := _hit_body.global_transform.affine_inverse() * global_transform
	for hs in _hit_shapes:
		var bi: int = hs[1]
		if bi < 0 or not is_instance_valid(hs[0]):
			continue
		var g: Transform3D = _glob[bi]
		var rg: Vector3 = _d.rest_g[bi]
		var a: Vector3 = rel * (g * ((hs[2] as Vector3) - rg))
		var b: Vector3 = rel * (g * ((hs[3] as Vector3) - rg))
		# (moving a body is the dear part: a part that has stirred less than a centimetre stays where it is, unless
		# something else has moved or shrunk it since: the Unseen's parts, small while it is not yet there)
		var hn := hs[0] as Node3D
		if hs.size() > 6 and a.distance_squared_to(hs[4]) < 1e-4 and b.distance_squared_to(hs[5]) < 1e-4 and hn.transform == hs[6]:
			continue
		hs.resize(7)
		hs[4] = a
		hs[5] = b
		hn.transform = _hit_place(a, b)
		hs[6] = hn.transform


## Whether a shot, a slug or a blade of the one at this screen could be meant for it now: close by, or within some
## ten degrees of the middle of the view. (Its hit parts are set after its bones at every pose then; one off to the side
## or behind, every fourth, as past 20 m.)
func _before_the_eye(dist: float) -> bool:
	if not thrifty or dist < 3.5:
		return true
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	var to := global_position + Vector3(0, scale.x * 0.8, 0) - cam.global_position
	var on := -to.dot(cam.global_transform.basis.z)
	return on > 0.0 and to.length_squared() - on * on < pow(1.2 * scale.x + on * 0.18, 2.0)


## Poses the bones for a phase of a gait: loc (local) and glob (in the form's own space), as Transform3D arrays.
## fix (near forms only): (leg, toe, down, how far through its swing) -> where the toe is really to go, so a
## foot that is down holds its place in the world while the form turns, and every foot finds the ground.
## way: the way it goes, in its own space (x, z), so a stride runs along it whether it goes ahead, aside or back.
static func pose_into(d: Dictionary, ph_: float, g: String, loc: Array, glob: Array, toes = null, fix := Callable(), way := Vector2(0, 1), stow := false) -> void:
	var names: Array = d.names
	var parent: PackedInt32Array = d.parent_i
	var n := parent.size()
	var rot := {}
	var add := {}
	var hands := []   # [arm, where its hand goes, which way its elbow bows], in its own space
	var feet: Array
	if stow:
		add["@stow"] = true   # (what it carries put away: the man in the coat's gun, under his coat)
	match str(d.key):
		"hauler": feet = hauler_pose(ph_, g, rot, add, hands)
		"crawler": feet = crawler_pose(ph_, g, rot, add)
		"howler": feet = howler_pose(ph_, g, rot, add, hands)
		"lurker": feet = lurker_pose(ph_, g, rot, add)
		"lion": feet = lion_pose(ph_, g, rot, add)
		"idol": feet = idol_pose(ph_, g, rot, add, hands)
		"choir": feet = choir_pose(ph_, g, rot, add)
		"mote": feet = mote_pose(ph_, g, rot, add)
		"ewisp": feet = wisp_pose(ph_, g, rot, add)
		_ when SculptBeast.CATS.has(d.key): feet = SculptBeast.cat_pose(d, ph_, g, rot, add)
		"kcrab": feet = SculptBeast.crab_pose(ph_, g, rot, add)
		"kbeetle": feet = SculptBeast.beetle_pose(ph_, g, rot, add)
		_ when SculptGreat.has(d.key): feet = SculptGreat.pose(d, ph_, g, rot, add, hands)
		"mite": feet = mite_pose(ph_, g, rot, add)
		"ugun", "ublade", "ubrute", "umark", "uflame", "udeacon", "uwarden", "uknight", "uvigil", "utunnel", "ucoat", "xrifle", "xpistol", "xshot", "xknife", "xspear", "xbow": feet = SculptFolk.unlit_pose(d, ph_, g, rot, add, hands)
		"hhollow", "hdrowned", "hcolossus": feet = SculptFolk.dead_pose(d, ph_, g, rot, add, hands)
		"sbones", "srifle": feet = SculptFolk.bones_pose(d, ph_, g, rot, add, hands)
		_: feet = stalker_pose(ph_, g, rot, add)
	# (every bone at its rest, then only those the gait moves: a raid's forms are posed a thousand times a second)
	var at: Dictionary = d.at
	loc.assign(d.rest_t)
	for nm in add:
		var i: int = at.get(nm, -1)
		if i >= 0:
			loc[i].origin += add[nm]
	for nm in rot:
		var i: int = at.get(nm, -1)
		if i >= 0:
			loc[i].basis = Basis.from_euler(rot[nm], EULER_ORDER_XYZ)
	glob.resize(n)
	for i in n:
		var pi_ := parent[i]
		glob[i] = (glob[pi_] * loc[i]) if pi_ >= 0 else loc[i]
	if add.has("@gun"):
		# what it holds, where the pose put it in its own space (its parts were made about its rest place)
		var gi: int = names.find("gun")
		var want: Transform3D = add["@gun"]
		glob[gi] = Transform3D(want.basis, want.origin)
		loc[gi] = glob[parent[gi]].affine_inverse() * glob[gi]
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
		var to: Vector3 = h[1]
		if h.size() > 3 and h[3]:
			to = glob[names.find("gun")] * to   # a grip on what it holds
		_reach(d, arm.idx, to, h[2], Vector3.INF, loc, glob)


## A chain of three bones reaches: the first two set the ankle where it is asked (the knee bowed toward pole),
## the third points at the toe (or, given none, goes on the way the second points). Then the chain's kin below follow.
static func _reach(d: Dictionary, idx: Array, target: Vector3, pole: Vector3, toe: Vector3, loc: Array, glob: Array) -> void:
	var i0: int = idx[0]
	var i1: int = idx[1]
	var i2: int = idx[2]
	var rest_g: Array = d.rest_g
	var axis: Array = d.axis
	var parent: PackedInt32Array = d.parent_i
	var H: Vector3 = glob[i0].origin
	var L1: float = rest_g[i1].distance_to(rest_g[i0])
	var L2: float = rest_g[i2].distance_to(rest_g[i1])
	var d0 := target - H
	var dist := clampf(d0.length(), 1e-3, (L1 + L2) * .999)
	var u := d0.normalized()
	var a := (L1 * L1 - L2 * L2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(0.0, L1 * L1 - a * a))
	var v := (pole - u * pole.dot(u)).normalized()
	var K := H + u * a + v * h
	var E := H + u * dist
	_aim(i0, parent[i0], axis[i0], K - H, loc, glob)
	_aim(i1, parent[i1], axis[i1], E - K, loc, glob)
	_aim(i2, parent[i2], axis[i2], (toe - E) if toe != Vector3.INF else (E - K), loc, glob)   # (no toe: the end goes on straight)


static func _aim(i: int, pi_: int, axis: Vector3, dir: Vector3, loc: Array, glob: Array) -> void:
	var q := Quaternion(axis, dir.normalized())
	if pi_ < 0:
		loc[i].basis = Basis(q)
		glob[i] = loc[i]
		return
	var pt: Transform3D = glob[pi_]
	var t := Transform3D(Basis(Quaternion(pt.basis).inverse() * q), loc[i].origin)   # (pure rotations: no need to orthonormalise)
	loc[i] = t
	glob[i] = pt * t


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
	if dead and fall_t >= 0.0 and not limp and _d.gaits.has("fall"):
		_fall_tick(delta)
		return
	if dead or limp:
		far = false
		visible = true
		_skin_of(false)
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
	if care != 0 or care_k > 0.0:
		care_now = care if care != 0 else care_now
		care_k = move_toward(care_k, 1.0 if care != 0 else 0.0, delta * 2.8)
	if held and posed > 0:   # (held: posed no further, though it is posed once, so it never stands at its rest)
		return
	var g := "stand"
	if strike >= 0.0:
		g = "strike"
	elif aloft and _d.gaits.has("glide"):
		g = "glide"
	elif aiming and pace <= 0.4 and _d.gaits.has("aim"):
		g = "aim"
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
	if wound.x > 0.0:
		f *= WoundPose.beat(self)
	ph = fposmod(ph + delta * f, 1.0)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var dist := cam.global_position.distance_to(global_position) if cam else 0.0
	far = cam != null and dist > _own_within(dist)
	visible = not far
	if far:
		return
	# in a crowd, those behind the nearest few wear the crowd's own lighter skin (a quarter of the triangles, in the
	# picture and in every shadow it throws), whole again as they come to the front or the sights are laid on them
	_skin_of(dist > maxf(each_within, LIGHT_PAST) * (0.85 if light else 1.0) and not _aimed)
	# Posing is the dear part (the raid bench, 25 and 26 December): out of sight it is not posed at all; near,
	# every time within a quarter of the near distance (8 m), then every other time, every third past half of it,
	# and every fourth past three quarters
	var turn0 := _turn
	_turn += stride_of
	if posed > 0 and cam and dist > 4.0 * scale.x and not cam.is_position_in_frustum(global_position + Vector3(0, scale.x * .6, 0)):
		return
	var every := 1 if dist <= near_m * .25 else (2 if dist <= near_m * .5 else (3 if dist <= near_m * .75 else 4))
	if _aimed:
		every = mini(every, 2)
	elif dist > each_within and strike < 0.0:
		every = maxi(every, 2 if dist <= half_within else 3)
	@warning_ignore("integer_division")
	if posed > 0 and not _due and _turn / every == turn0 / every:
		return
	_due = unseen_yet and posed > 0
	if _due:
		return
	if _d.has("jerk") and posed > 0:
		_jerk_t -= delta * every
		if _jerk_t > 0.0:
			return
		_jerk_t += 1.0 / float(_d.jerk) * randf_range(.6, 1.6)   # (unevenly, as a thing filmed by hand)
		_jerk_t = maxf(_jerk_t, 0.0)
	posed += 1
	_gt = global_transform if is_inside_tree() else transform
	_gi = _gt.affine_inverse()
	toes.clear()
	if _feet.size() != _d.legs.size():
		_feet.clear()
		for l in _d.legs:
			_feet.append([null, null])
	pose_into(_d, strike if gait == "strike" else fposmod(ph + _off, 1.0), gait, _loc, _glob, toes, _fix, _way if gait != "stand" else Vector2(0, 1), stowed)
	if wound != Vector4.ZERO or care_k > 0.0 or disarmed:
		WoundPose.pose(self)
	if reel > 0.0 or jolt_ms > 0:
		WoundPose.react(self)
	_look_pose(delta * every)
	for i in _loc.size():
		skel.set_bone_pose_position(i, _loc[i].origin)
		skel.set_bone_pose_rotation(i, Quaternion((_loc[i] as Transform3D).basis))
	if disarmed:
		var gi: int = _d.names.find("gun")
		if gi >= 0:
			skel.set_bone_pose_scale(gi, Vector3.ONE * 0.001)
	_follow_hits(dist)


## Its own fall, played once through and held at its end (the great ones keep their own falls): posed whole each
## frame while it goes, near or far, since it is seen as it goes down.
func _fall_tick(delta: float) -> void:
	far = false
	visible = true
	_skin_of(false)
	if fall_t >= 1.0 and posed > 0:
		return
	var gt: Dictionary = _d.gaits["fall"]
	fall_t = minf(1.0, fall_t + delta * float(gt.f))
	gait = "fall"
	posed += 1
	_gt = global_transform if is_inside_tree() else transform
	_gi = _gt.affine_inverse()
	toes.clear()
	if _feet.size() != _d.legs.size():
		_feet.clear()
		for l in _d.legs:
			_feet.append([null, null])
	pose_into(_d, fall_t, "fall", _loc, _glob, toes, _fix, Vector2(0, 1), stowed)
	for i in _loc.size():
		skel.set_bone_pose_position(i, _loc[i].origin)
		skel.set_bone_pose_rotation(i, Quaternion((_loc[i] as Transform3D).basis))


## Turns its head toward look_to, eased, over the gait's own pose (not while it strikes, lies limp or is held), and
## carries the head's own parts (jaw, eyes, ears) with it. Only the head's bones are posed again: a few sums a pose.
func _look_pose(dt: float) -> void:
	var hi: int = _d.at.get("head", -1)
	if hi < 0 or _glob.size() <= hi:
		return
	var want := Vector2.ZERO
	if look_to != Vector3.INF and gait != "strike" and not held and is_inside_tree() and not _d.get("no_look", false):
		var h: Transform3D = _glob[hi]
		var to := _gi * look_to - h.origin
		# (measured in the form's own space: yaw about its up, pitch from level)
		var flat := Vector2(to.x, to.z).length()
		if flat > 0.05 and to.z > -flat * 0.2:   # (behind it, it does not wring its neck round: the body turns)
			want = Vector2(clampf(atan2(to.x, to.z), -LOOK_YAW, LOOK_YAW), clampf(atan2(to.y, flat), -LOOK_PITCH, LOOK_PITCH))
			var hb := h.basis.z   # where the head points in its pose (its +z): a head the gait has lowered lifts only so far
			want.y -= clampf(atan2(hb.y, Vector2(hb.x, hb.z).length()), -LOOK_PITCH, LOOK_PITCH) * 0.5
	_look = _look.lerp(want, minf(1.0, dt * 6.0))
	if _look.length_squared() < 1e-5:
		return
	# the turn, in the form's space about the head's own place, laid onto the head's local pose
	var parent: PackedInt32Array = _d.parent_i
	var pg: Transform3D = _glob[parent[hi]] if parent[hi] >= 0 else Transform3D()
	var turn := Basis(Vector3.UP, _look.x) * Basis(Vector3.RIGHT, -_look.y)
	var g: Transform3D = _glob[hi]
	g.basis = turn * g.basis
	_glob[hi] = g
	_loc[hi] = pg.affine_inverse() * g
	for i in range(hi + 1, parent.size()):   # (bones come after their parents: the head's own follow it)
		var pi_ := parent[i]
		if pi_ >= hi and _under_head(i, hi, parent):
			_glob[i] = (_glob[pi_] as Transform3D) * (_loc[i] as Transform3D)


static func _under_head(i: int, hi: int, parent: PackedInt32Array) -> bool:
	var j := parent[i]
	while j > hi:
		j = parent[j]
	return j == hi


## How near it must be to be posed on its own (see POSED_MOST). One already posed is let go a little later than it is taken
## up, so none flickers from one to the other.
func _own_within(dist: float) -> float:
	if keep_near:
		return INF   # (its owner says when it is far, and it takes no place among the foes' posed few)
	_seen_at[get_instance_id()] = dist
	var now := Time.get_ticks_msec()
	if now - _seen_t > 250:
		_seen_t = now
		_reckon()
	_aimed = _aimed_at(dist)
	if _aimed:
		return INF
	if near_now >= near_m or strike >= 0.0 or aiming or held or wound != Vector4.ZERO or care_k > 0.0 or disarmed or climb:
		return near_m
	return near_now * (1.0 if far else 1.12)


func _skin_of(l: bool) -> void:
	if l != light and _d.has("mesh_low"):
		light = l
		mesh.mesh = _d.mesh_low if l else _d.mesh


## Works out near_now from how far off each form stood in the last quarter of a second.
static func _reckon() -> void:
	var at := PackedFloat32Array(_seen_at.values())
	_seen_at.clear()
	at.sort()
	each_within = at[EACH_FRAME] if thrifty and at.size() > POSED_MOST else INF
	half_within = at[HALF_THE_FRAMES] if thrifty and at.size() > HALF_THE_FRAMES else INF
	near_now = near_m if at.size() <= POSED_MOST or not thrifty else clampf(at[POSED_MOST], minf(POSED_LEAST_M, near_m), near_m)


## Whether the sights are laid on it, or close by.
func _aimed_at(dist: float) -> bool:
	if aim_from == Vector3.INF or dist > 200.0:
		return false
	var to := global_position + Vector3(0, scale.x * 0.8, 0) - aim_from
	var on := to.dot(aim_dir)
	return on > 0.0 and (to - aim_dir * on).length_squared() < pow(1.0 * scale.x + on * 0.03, 2.0)


## A foot held where it was set while it is down (let go if the body has gone too far from it), carried
## from where it lifted to its new mark while it swings, and set on the ground under it either way.
func _fix(li: int, toe: Vector3, down: bool, q: float) -> Vector3:
	if not is_inside_tree() or climb or aloft:
		_feet[li] = [null, null]
		return toe
	var st: Array = _feet[li]
	if wound != Vector4.ZERO:
		toe = WoundPose.step(self, li, toe)
	if down:
		# (the ground is looked up once a foot a pose: where it is held, not where the stride would have put it)
		var own: Vector3 = _gi * (st[0] as Vector3) if st[0] != null else toe
		if st[0] == null or Vector2(own.x - toe.x, own.z - toe.z).length() > 0.22:
			own = toe   # set down (again, if stretched too far) under it
		own.y = toe.y + _ground(own)
		st[0] = _gt * own
		st[1] = own
		return own
	var at := toe + Vector3(0, _ground(toe), 0)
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
	if dead and fall_t >= 0.0 and fall_t < 1.0:
		tick(_delta)   # (its own fall goes on with no owner to tick it)
		return
	if far and not dead and is_visible_in_tree() == false and get_parent() and get_parent().is_visible_in_tree():
		FormCrowd.add(kind, global_transform, fposmod(ph + _off, 1.0) if gait in GAITS else 0.0, maxi(0, GAITS.find(gait)), own)


## Where its head is, in the world (for its owner's head-shots and its face).
func head_at() -> Vector3:
	var i: int = _d.names.find("head")
	if i < 0:
		i = 0   # (a form with no head, the Cinder Mote: its body)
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


const KINDS := ["stalker", "hauler", "crawler", "howler", "lurker", "lion", "idol", "choir", "mote", "mite", "ugun", "ublade", "ubrute", "umark", "uflame", "hhollow", "hdrowned", "hcolossus", "sbones", "srifle", "udeacon", "uwarden", "uknight", "ewisp", "uvigil", "utunnel", "ucoat", "klynx", "kdune", "klens", "kfox", "kwolf", "kdog", "kgoat", "kkid", "kmusk", "kibex", "ksaiga", "kshgoat", "ktusk", "khare", "ksand", "kpale", "kcrab", "kbeetle", "aweaver", "gharrow", "uunseen", "ggaunt", "ddraugr", "hnykur", "hwild", "kkulsh", "esack", "swyrm", "seel", "slamp", "sbell"]

## Under the opening fade: each kind's skins and baked moves loaded, and its near skin, crowd and load drawn
## once before the eye, so the first one met does not stall the frame while its paint compiles (the raid bench
## showed a 2 s stall as the first stalker came near). Returns what to free after a frame or two.
static func warm(parent: Node, at: Vector3) -> Array:
	var made := []
	var i := 0
	for k in KINDS:
		if not ready_for(k):
			continue
		var f := SculptForm.new()
		parent.add_child(f)
		f.setup(k, .3)
		f.global_position = at + Vector3(i * .4 - 1.2, 0, 0)
		made.append(f)
		FormCrowd.add(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * .3), at + Vector3(i * .4 - 1.2, 0, -.6)), 0.0, 1)
		i += 1
	if ready_for("hauler"):
		var ld := MeshInstance3D.new()
		ld.mesh = load_mesh()
		ld.material_override = FormCrowd.skin_material("hauler")
		parent.add_child(ld)
		ld.global_position = at + Vector3(0, 0, .6)
		ld.scale = Vector3.ONE * .2
		made.append(ld)
	return made
