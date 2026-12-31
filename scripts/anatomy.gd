class_name Anatomy
extends RefCounted
## What is inside a body, and what a wound does to it (bible, Foes "Anatomy" and Gameplay 16). A shot is a line
## through a body: from where it went in to where it stopped or came out. What that line meets decides the rest.
## Three systems carry a body: its nerves (brain, spine), its blood (heart, great vessels, liver, limb arteries)
## and its breath (lungs, windpipe). Nothing here is a collider: organs are balls and rods in the body's own
## measure, reckoned with only when it is struck.
##
## A foe dies when its brain stops, when it has lost too much blood or breath, or when its trunk is
## torn beyond use (hp: that is all hp still means). A severed upper spine, or a great artery of the neck or along the
## spine, disables it: it lives a little, and can do nothing. A wound in a limb tears only the limb: it cripples, and kills
## only by the artery in it.

const DOWN_BLOOD := 0.6     ## with less of its blood left than this it falls senseless
const DEAD_BLOOD := 0.5
const DOWN_AIR := 0.25
const WEAK_BLOOD := 0.7     ## below this it slows, staggers and aims worse
const WILD_BLOOD := 0.85    ## below this it breathes hard, and is quicker and more reckless
const LIMB_FLOOR := 0.72    ## torn muscle in a limb, however often, bleeds a body no lower than this
const LIMB_LAMED := 0.16    ## of a limb's worth of harm (shares of the whole body's): it limps
const LIMB_GONE := 0.5      ## and it will bear nothing
const HARDY := 500.0        ## a foe of this much and more (a herald, a keeper) is not felled by one wound

## How fast each wound bleeds (the share of the body's blood a second), how long until it clots (0: never), the
## breath it takes (a second), and the colour it runs: hunters tell the wound by it.
const ORGANS := {
	"heart": {"bleed": 0.036, "tone": "bright"},          # 11 s of full action, then down
	"vessel": {"bleed": 0.03, "tone": "bright"},
	"neck": {"bleed": 0.03, "tone": "bright"},            # the carotids: down in REEL seconds, dead in some 17
	"artery": {"bleed": 0.013, "tone": "bright"},         # a limb's: 30 s
	"lung": {"bleed": 0.0022, "air": 0.0085, "tone": "froth"},   # one: a minute and a half; both: 44 s
	"windpipe": {"bleed": 0.001, "air": 0.026, "tone": "froth"},
	"liver": {"bleed": 0.0033, "tone": "dark"},           # two minutes
	"kidney": {"bleed": 0.003, "tone": "dark"},
	"gut": {"bleed": 0.0006, "tone": "gut"},              # ten minutes and more
	"flesh": {"bleed": 0.0012, "clot": 35.0, "tone": "dark"},
}

## How long one struck in a great artery stays on its feet, for want of blood to the brain: it clutches at the wound and
## does nothing else, and then it is down for good.
const REEL := {"neck": 2.5, "vessel": 4.0}
const APNOEA := 0.03   ## the breath it loses a second with its upper spine cut: nothing works its chest

## The most one round tears of a living trunk, of all it can take: what kills at once is what it meets, never its size.
const TORN_ONE := 0.3
## A round this hard (its harm, of the whole body's) to the belly knocks one down senseless for some seconds.
const SHOCK := 0.45

## Told of every blow to a body that has wounds, on the machine that decides them (the host's): call(who, report), who a
## LesserSpeeb or a WBeast. The report (Body.report) holds "ways", one for each round or shard that went in: "organs" by
## name, "limb" (-1: none), "bone", "artery", "head", "deep" (m) and "harm"; what the blow tore of the trunk ("torn", and
## "trunk", the share left); and the body after it: "bleeds" (share of its blood a second), "blood" and "air" (0 to 1),
## "limbs" (each hurt one, 0 to 1), "back" (its legs gone), "arms" (and its arms), "out_t" (seconds stunned), "nerve" (its brain stopped), "cut" (its upper spine severed), "reel" (seconds until an artery fells it), "dead". For the range.
static var on_wound := Callable()

## How thick the spine is to a round: the cord and the bone right about it, a finger's breadth, and the same up the neck
## (Stefan, 27 December: pistol rounds from the front met it far too often). A load that opens widens the wound, but
## cuts no cord it passes beside, so no more than SPINE_WIDE (m) of that counts here.
const CORD_R := 0.012
const SPINE_WIDE := 0.002
const YOKE_R := 0.072   ## of the forms whose spine is all there is to strike (the hauler's yoke, the Unseen's cord)

## The body of a person, which most forms still have. Each organ: [name, from, to, radius], in lengths of the trunk
## (hips to neck): x to its left, y from the hips (0) to the neck (1), z toward its belly.
const HUMAN := [
	["heart", Vector3(.05, .66, .06), Vector3(.03, .76, .05), .085],
	["vessel", Vector3(0, .2, -.06), Vector3(0, .72, -.05), .03],
	["lung", Vector3(.2, .55, 0), Vector3(.13, .9, -.02), .12],
	["lung", Vector3(-.2, .55, 0), Vector3(-.13, .9, -.02), .12],
	["liver", Vector3(-.17, .42, .05), Vector3(.03, .46, .08), .1],
	["kidney", Vector3(.15, .36, -.08), Vector3(.17, .46, -.05), .06],
	["kidney", Vector3(-.15, .34, -.08), Vector3(-.15, .42, -.08), .055],
	["gut", Vector3(0, .08, .05), Vector3(0, .3, .06), .15],
	["cord", Vector3(0, .02, -.14), Vector3(0, .7, -.14), CORD_R],      # the spine of the trunk: the legs go, the arms are spared
	["cord", Vector3(0, .7, -.14), Vector3(0, .99, -.08), CORD_R],
]
## The Bone Hauler's yoke, across the top of its spine
const YOKE := ["upper cord", Vector3(0, .72, -.13), Vector3(0, 1.0, -.08), YOKE_R]
## What runs between the neck and the head: [name, radius, toward the front, to its left, from and to (shares of the way up)].
## The arms' nerves leave the cord at the neck's base. Cut at its lowest bone (C7), the legs go and the arms are all but
## useless; above it, everything below the head does.
const C7 := 0.2
const THROAT := [["windpipe", .035, .055, .0, .0, 1.0], ["neck", .024, .015, .055, .0, 1.0], ["neck", .024, .015, -.055, .0, 1.0],
	["upper cord", CORD_R, -.06, .0, C7, 1.0], ["neck cord", CORD_R, -.06, .0, .0, C7]]

## The brain within the skull, in the skull's own radii: how far above its middle, and its own radius. A person's fills
## the skull from the brow up; below it are the face, the jaw and the throat.
const BRAIN_UP := 0.25
const BRAIN_R := 0.7

## How each kind's inside differs from a person's.
##  brain    a hit there drops it at once      blood  how fast it bleeds, against the living (0: it does not)
##  breath   it breathes                       spark  no body: anything that hits puts it out
##  only     the organs it has (all, if left out)      own    organs of its own, as in HUMAN, or at the throat
##  hearts   how many must stop
const PLANS := {
	"": {"brain": true, "blood": 1.0, "breath": true},
	"hollow": {"brain": true, "blood": 0.33, "breath": false},
	"rusher": {"brain": true, "blood": 1.0, "breath": true, "lungs": 1.25},
	"spitter": {"brain": true, "blood": 1.0, "breath": false, "throat": "sac"},
	"swarm": {"spark": true}, "wisp": {"spark": true}, "mite": {"spark": true},
	"elite": {"brain": true, "blood": 1.0, "breath": true, "throat": "gland"},
	"saucer": {"brain": false, "blood": 0.0, "breath": false, "only": [], "eye": 0.42},
	"spider": {"brain": false, "blood": 0.3, "breath": false, "only": [], "knots": true},
	"unseen": {"brain": false, "blood": 0.1, "breath": false, "only": ["upper cord", "neck cord", "cord"], "cord": true},
	"brute": {"brain": false, "blood": 0.0, "breath": false, "only": ["upper cord"], "yoke": true},
	"howler": {"brain": true, "blood": 1.0, "breath": true, "throat": "bell"},
	"bloater": {"brain": false, "blood": 0.0, "breath": false, "only": [], "spark": true},
	"saltbone": {"brain": true, "blood": 0.0, "breath": false, "only": ["upper cord", "neck cord", "cord"]},
	"saltrifle": {"brain": true, "blood": 0.0, "breath": false, "only": ["upper cord", "neck cord", "cord"]},
	"vigil": {"brain": false, "blood": 0.0, "breath": false, "only": [], "limbless": true},
	"drowned": {"brain": true, "blood": 0.4, "breath": false},
	"colossus": {"brain": false, "blood": 1.0, "breath": true, "hearts": 4},
	"knight": {"brain": false, "blood": 0.0, "breath": false, "only": ["heart"], "ember": true},
	"serpent": {"brain": true, "blood": 0.25, "breath": true, "limbless": true},
	"lampeater": {"brain": true, "blood": 0.15, "breath": true, "limbless": true},
}
## The Hollow Colossus's other hearts, beside the one where a person's is: deeper, and lower
const MORE_HEARTS := [[Vector3(-.16, .6, .0), .08], [Vector3(.14, .4, -.03), .08], [Vector3(-.08, .24, .02), .08]]

static var struck := {}     ## (for the tests) organs hit, by name
static var limbs_hit := 0


static func plan_of(kind: String) -> Dictionary:
	return PLANS.get(kind, PLANS[""])


# ---------------------------------------------------------------- where a body's parts are

## Where a body's parts are now, in the world: hips, neck, head (its middle), up (hips to neck), left, front (its
## belly's way), long (hips to neck), head_r, and limbs: [{at: [joint, joint, end], r, leg}].
static func frame_of(b: Node3D) -> Dictionary:
	var f: SculptForm = b.get("_sculpt") if b.get("_sculpt") else (b.get("_form") if b.get("_form") else null)
	var fb = b.get("_fb")
	if f == null and fb and fb.get("form"):
		f = fb.form
	var fr := {}
	if b.has_method("great_frame"):
		fr = b.great_frame()   # (0.52) a great one's scanned body, from its hit capsules
	if not fr.is_empty():
		pass
	elif f and is_instance_valid(f):
		fr = _of_form(f)
	if fr.is_empty() and b.has_method("anat_frame"):
		fr = b.anat_frame()   # (a foe's is {} unless it has one of its own: the Box Cat)
	if fr.is_empty() and b.has_method("_bones"):
		fr = _of_rig(b)
	if fr.is_empty():
		fr = _of_box(b)
	if b.has_method("weak_point"):
		# (where a shot counts as one to the head, which is wider than the skull: only a body with no drawn skull goes by it)
		var wp: Array = b.weak_point()
		if not wp.is_empty() and not fr.has("skull"):
			fr.head = wp[0]
			fr.head_r = minf(wp[1], 0.24 * float(fr.long))
	return fr


static func _frame(hips: Vector3, neck: Vector3, head: Vector3, fwd: Vector3, limbs: Array) -> Dictionary:
	var up := neck - hips
	var long := maxf(up.length(), 0.05)
	up /= long
	# Its belly is before it when it stands, and under it when it goes on all fours
	var front := fwd * absf(up.y) + Vector3.DOWN * (1.0 - absf(up.y))
	front = front - up * front.dot(up)
	front = front.normalized() if front.length() > 0.01 else fwd
	return {"hips": hips, "neck": neck, "head": head, "head_r": 0.22 * long, "up": up, "front": front,
		"left": up.cross(front).normalized(), "long": long, "limbs": limbs}


static func _of_form(f: SculptForm) -> Dictionary:
	var names: Array = f._d.names
	var posed: bool = f._glob.size() == names.size()
	var at := func(i: int) -> Vector3:
		return f.global_transform * ((f._glob[i] as Transform3D).origin if posed else f._d.rest_g[i] as Vector3)
	var i_head: int = names.find("head")
	var i_neck: int = names.find("neck")
	var i_hips: int = names.find("pelvis")
	var many := names.find("abdomen") >= 0
	if i_head < 0:
		return {}
	if i_hips < 0:
		i_hips = names.find("abdomen") if many else 0
	var limbs := []
	var k := f.global_transform.basis.get_scale().x
	for set_of in [[f._d.legs, true], [f._d.get("arms", []), false]]:
		for l in set_of[0]:
			var idx: Array = l.idx
			var n := idx.size()
			var end: Vector3 = f.global_transform * ((f._glob[idx[n - 1]] as Transform3D) * ((l.end as Vector3) - (f._d.rest_g[idx[n - 1]] as Vector3)) if posed else l.end as Vector3)
			limbs.append({"at": [at.call(idx[0]), at.call(idx[1]), at.call(idx[mini(2, n - 1)]), end], "r": 0.075 * k, "leg": set_of[1]})
	var fwd: Vector3 = f.global_transform.basis.z.normalized()
	var head: Vector3 = f.head_at()
	var fr := _frame(at.call(i_hips), at.call(i_neck) if i_neck >= 0 else head, head, fwd, limbs)
	var sk := _skull(f._d)
	if not sk.is_empty():
		var t: Transform3D = f.global_transform * ((f._glob[i_head] as Transform3D) if posed else Transform3D(Basis.IDENTITY, f._d.rest_g[i_head]))
		var o: Vector3 = f._d.rest_g[i_head]
		fr.skull = [t * ((sk[0] as Vector3) - o), t * ((sk[1] as Vector3) - o)]
		fr.head = fr.skull[0]
		fr.head_r = float(sk[2]) * k
		fr.head_up = t.basis.y.normalized()
	return fr


## The skull a form is drawn with, at rest: [its back, its front, radius], the biggest of its head's soft parts (hats,
## masks and helms are rigid), or [] when it has no head.
static func _skull(d: Dictionary) -> Array:
	if d.has("skull"):
		return d.skull
	var best: Array = []
	for soft in [true, false]:
		for c in d.caps:
			if c[0] == "head" and (not soft or not c[6]) and (best.is_empty() or maxf(c[3], c[4]) > maxf(best[3], best[4])):
				best = c
		if not best.is_empty():
			break
	d["skull"] = [] if best.is_empty() else [best[1], best[2], maxf(best[3], best[4])]
	return d.skull


## Where the brain is: [from, to, radius].
static func brain_of(fr: Dictionary) -> Array:
	var r := float(fr.head_r)
	var a: Vector3 = fr.head
	var b: Vector3 = a.lerp(fr.skull[1], 0.4) if fr.has("skull") else a
	# with no drawn skull its head stands on its neck, or before it on a beast
	var up: Vector3 = fr.head_up if fr.has("head_up") else (Vector3.UP if absf((fr.up as Vector3).y) < 0.5 else fr.up)
	var off := up * BRAIN_UP * r
	return [a + off, b + off, r * BRAIN_R]


static func _of_rig(b: Node3D) -> Dictionary:
	var s: Skeleton3D = b._bones()
	if s == null or not is_instance_valid(s):
		return {}
	var r := Slump.roles_of(s)
	if r.is_empty():
		return {}
	var at := func(k: String) -> Vector3: return (s.global_transform * s.get_bone_global_pose(int(r[k]))).origin
	var hips: Vector3 = at.call("hips")
	var head: Vector3 = at.call("head")
	var neck := hips.lerp(head, 0.85)
	var size := hips.distance_to(head)
	var limbs := []
	for sd in ["l", "r"]:
		var hip: Vector3 = at.call("thigh_" + sd)
		var knee: Vector3 = at.call("shin_" + sd)
		var foot := knee + (knee - hip).normalized().lerp(Vector3.DOWN, 0.6).normalized() * hip.distance_to(knee)
		limbs.append({"at": [hip, knee, foot, foot], "r": 0.13 * size, "leg": true})
		if r.has("arm_" + sd) and r.has("fore_" + sd):
			var sh: Vector3 = at.call("arm_" + sd)
			var el: Vector3 = at.call("fore_" + sd)
			var hand := el + (el - sh)
			limbs.append({"at": [sh, el, hand, hand], "r": 0.1 * size, "leg": false})
	return _frame(hips, neck, head, b.global_transform.basis.z.normalized(), limbs)


## A body with no bones to go by: a person's proportions in the space it takes up.
static func _of_box(b: Node3D) -> Dictionary:
	var spec: Dictionary = b.spec
	var size := float(spec.get("size", 1.0))
	var feet := b.global_position - Vector3(0, float(spec.get("radius", 0.45)), 0)
	var tall := 1.6 * size
	var fwd := b.global_transform.basis.z.normalized()
	var left := Vector3.UP.cross(fwd).normalized()
	var limbs := []
	for s in [-1.0, 1.0]:
		var hip: Vector3 = feet + Vector3(0, 0.5 * tall, 0) + left * s * 0.06 * tall
		var foot: Vector3 = feet + left * s * 0.07 * tall
		limbs.append({"at": [hip, hip.lerp(foot, 0.5), foot, foot], "r": 0.05 * tall, "leg": true})
	return _frame(feet + Vector3(0, 0.52 * tall, 0), feet + Vector3(0, 0.83 * tall, 0), feet + Vector3(0, 0.92 * tall, 0), fwd, limbs)


# ---------------------------------------------------------------- a shot's way through

static func _place(fr: Dictionary, p: Vector3) -> Vector3:
	return (fr.hips as Vector3) + ((fr.left as Vector3) * p.x + (fr.up as Vector3) * p.y + (fr.front as Vector3) * p.z) * float(fr.long)


static func _spine_r(plan: Dictionary) -> float:
	return YOKE_R if plan.get("yoke", false) or plan.get("cord", false) else CORD_R


## How near two lines come, and how far along the first: [distance, share].
static func near(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Array:
	var q := Geometry3D.get_closest_points_between_segments(a, b, c, d)
	return [q[0].distance_to(q[1]), a.distance_to(q[0]) / maxf(a.distance_to(b), 1e-5)]


## What a shot meets on its way from `at` along `dir` for `deep` metres of flesh: {"organs": [names], "limb": its
## place in the frame's limbs or -1, "bone": bool, "artery": bool, "head": bool}. wide: the half width of what it
## tears (metres). tough: how thick a skull is against a person's.
static func path(fr: Dictionary, plan: Dictionary, at: Vector3, dir: Vector3, deep: float, wide: float, tough := 1.0) -> Dictionary:
	var out := {"organs": [], "limb": -1, "bone": false, "artery": false, "head": false, "neck": false, "through": false}
	var long := float(fr.long)
	var to := at + dir * maxf(deep, 0.02)
	var hit := func(n: String) -> void:
		out.organs.append(n)
		struck[n] = int(struck.get(n, 0)) + 1
	# the head: past the skull is the brain, high in it; under that the face, and a round goes on through it to the neck
	var hr := float(fr.head_r)
	var br := brain_of(fr)
	var far := at + dir * (deep + 0.5)
	if near(at, far, fr.head, fr.skull[1] if fr.has("skull") else fr.head)[0] < hr * 1.05:
		out.head = true
		if not plan.get("brain", false):
			return out
		var bd: Array = near(at, far, br[0], br[1])
		if bd[0] < float(br[2]) + wide:
			var need := 0.13 * tough + maxf(at.distance_to(fr.head) - hr * 1.4, 0.0) * 0.5
			hit.call("brain" if deep >= need else "skull")
			return out
		# past it: above or beside, it cracks the skull; below, it is the face
		var q := Geometry3D.get_closest_points_between_segments(at, far, br[0], br[1])
		var up: Vector3 = ((br[0] as Vector3) - (fr.head as Vector3)).normalized()
		if ((q[0] as Vector3) - (q[1] as Vector3)).dot(up) > -0.5 * float(br[2]):
			hit.call("skull")
			return out
		hit.call("face")
	# the throat, between the neck and the head
	var th: Array = near(at, to, fr.neck, fr.head)
	var tw := 0.13 * long
	if th[0] < tw and (fr.neck as Vector3).distance_to(fr.head) > 0.02:
		if plan.has("throat"):
			hit.call(plan.throat)
		for o in THROAT:
			if (plan.has("only") and not o[0] in plan.only) or (o[0] == "windpipe" and not plan.get("breath", false)):
				continue
			var off: Vector3 = ((fr.front as Vector3) * float(o[2]) + (fr.left as Vector3) * float(o[3])) * long
			var spine: bool = o[0] in ["upper cord", "neck cord"]
			var low := (fr.neck as Vector3).lerp(fr.head, o[4]) + off
			var high := (fr.neck as Vector3).lerp(fr.head, o[5]) + off
			if near(at, to, low, high)[0] < (_spine_r(plan) if spine else float(o[1])) * long + (minf(wide, SPINE_WIDE) if spine else wide):
				if not o[0] in out.organs and not (o[0] == "neck cord" and "upper cord" in out.organs):
					hit.call(o[0])
		out.neck = true
	if out.head:
		return out
	# a limb, when the line passes nearer to one than to the trunk
	var trunk: Array = near(at, to, fr.hips, fr.neck)
	var best := 1.0
	for i in fr.limbs.size():
		var l: Dictionary = fr.limbs[i]
		for j in 3:
			var a: Vector3 = l.at[j]
			var b: Vector3 = l.at[j + 1]
			if a.distance_squared_to(b) < 1e-6:
				continue
			var nd: Array = near(at, to, a, b)
			var r := float(l.r) * (1.0 if j == 0 else 0.75)
			if nd[0] / (r * 1.25 + wide) < best and nd[0] / (r * 1.25) < trunk[0] / (0.24 * long):
				best = nd[0] / (r * 1.25 + wide)
				out.limb = i
				out.bone = nd[0] < r * 0.24 + wide
				# the artery runs down the inner side of the upper limb, and behind the joint
				var way := (b - a).normalized()
				var inner := (fr.hips as Vector3) - a if l.leg else (fr.neck as Vector3) - a
				inner = (inner - way * inner.dot(way)).normalized() * r * 0.5
				out.artery = j < 2 and near(at, to, a + inner, b + inner)[0] < r * 0.17 + wide
	if out.limb >= 0:
		limbs_hit += 1
		# An arm held before the chest is no shield: a round with the depth for it goes on into the trunk behind
		out.through = deep > 0.3 * long and trunk[0] < 0.2 * long
		if not out.through:
			return out
	# the trunk's organs
	for o in HUMAN + ([YOKE] if plan.get("yoke", false) else []):
		if plan.has("only") and not o[0] in plan.only:
			continue
		if o[0] == "lung" and not plan.get("breath", false):
			continue
		var spine: bool = o[0] in ["cord", "upper cord"]
		var rad := _spine_r(plan) if spine else float(o[3]) * (float(plan.get("lungs", 1.0)) if o[0] == "lung" else 1.0)
		if near(at, to, _place(fr, o[1]), _place(fr, o[2]))[0] < rad * long + (minf(wide, SPINE_WIDE) if spine else wide):
			if spine and out.organs.any(func(n): return n in ["cord", "neck cord", "upper cord"]):
				continue   # (one wound to it, the highest)
			hit.call(o[0])
	if int(plan.get("hearts", 1)) > 1:
		for o in MORE_HEARTS:
			var p := _place(fr, o[0])
			if near(at, to, p, p)[0] < float(o[1]) * long + wide:
				hit.call("heart")
	return out


## A leg in a shot's way. Legs have no shapes of their own (SculptForm.hits), so a round passing close by a foe is
## measured against them: {"collider", "position", "normal", "leg": true} of the nearest, as a ray's answer, or {}.
static func leg_ray(foes: Array, from: Vector3, to: Vector3, but: Array) -> Dictionary:
	var best := {}
	var near_t := 2.0
	for f in foes:
		if not is_instance_valid(f) or f in but or not f.is_alive() or f.get("hidden") == true:
			continue
		var reach := 1.3 * float(f.spec.get("size", 1.0)) + 0.4
		var c: Vector3 = f.global_position
		if Geometry3D.get_closest_point_to_segment(c, from, to).distance_squared_to(c) > reach * reach:
			continue
		if plan_of(str(f.get("kind"))).get("limbless", false) or plan_of(str(f.get("kind"))).get("spark", false):
			continue
		for l in frame_of(f).limbs:
			for j in 3:
				var a: Vector3 = l.at[j]
				var b: Vector3 = l.at[j + 1]
				if a.distance_squared_to(b) < 1e-6:
					continue
				var nd := near(from, to, a, b)
				if nd[0] < float(l.r) * (0.9 if j == 0 else 0.65) and nd[1] < near_t:
					near_t = nd[1]
					var p := from.lerp(to, nd[1])
					best = {"collider": f, "position": p, "normal": (from - to).normalized(), "leg": true}
	return best


# ---------------------------------------------------------------- one body's wounds

class Body:
	var met := []   ## the ways of the blow being dealt (report)
	var plan: Dictionary
	var blood := 1.0
	var air := 1.0
	var bleeds: Array = []      ## [rate, seconds until it clots (0: never), tone, a limb's muscle only]
	var lungs := 0
	var windpipe := false
	var hearts := 0
	var limbs := {}             ## limb -> how much it is torn
	var legs := 2               ## how many it stands on
	var back := false           ## the spine is cut below its arms: its legs are gone
	var arms := false           ## cut at the base of the neck: its arms are all but gone too
	var silent := false         ## the throat: no bile, no fire, no cry
	var yoke := false
	var out_t := 0.0            ## knocked out, for this long yet
	var faint := false          ## down for want of blood or breath
	var dead := false
	var nerve := false          ## it died by its nerves
	var tainted := false        ## the gut was opened
	var tone := "dark"          ## what runs now
	var cut := false       ## its upper spine is severed: it lies where it fell, alive a while
	var reel := 0.0        ## a great artery is open: seconds until it falls
	var felled := false    ## and it has fallen, for good
	var hardy := false
	var _leg_n := 0

	func _init(kind: String) -> void:
		plan = Anatomy.plan_of(kind)

	func open(organ: String, k := 1.0, in_limb := false) -> void:
		var o: Dictionary = Anatomy.ORGANS[organ]
		var rate := float(o.bleed) * float(plan.get("blood", 1.0)) * k * (0.3 if hardy else 1.0)
		if rate > 0.0:
			if Anatomy.REEL.has(organ) and k >= 0.5 and not hardy:
				reel = minf(reel, Anatomy.REEL[organ]) if reel > 0.0 else float(Anatomy.REEL[organ])
			bleeds.append([rate, float(o.get("clot", 0.0)), str(o.tone), in_limb, organ])
			if bleeds.size() > 12:   # many small ones are one
				bleeds.sort_custom(func(a, b): return a[0] > b[0])
				for i in range(10, -1, -1):
					if bleeds[i][3] == bleeds[11][3] and bleeds[i][1] > 0.0:
						bleeds[i][0] += bleeds[11][0]
						break
				bleeds.resize(11)
			tone = str(bleeds.reduce(func(a, b): return b if b[0] > a[0] else a)[2])

	## What the last blow did (Anatomy.on_wound), and forgets the ways it told of.
	func report(kind: String, harm: float, torn: float, trunk: float) -> Dictionary:
		var out := {"kind": kind, "harm": harm, "torn": torn, "trunk": maxf(trunk, 0.0), "ways": met, "bleeds": rate(),
			"tone": tone, "blood": blood, "air": air, "back": back, "limbs": limbs.duplicate(), "out_t": out_t, "faint": faint,
			"nerve": nerve, "cut": cut, "reel": reel, "dead": dead or trunk <= 0.0, "arms": arms}
		met = []
		return out

	var artery_leg := true    ## the artery that was opened is a leg's
	var sealed := false       ## its chest is closed: its breath fails no further
	var slow := 1.0           ## how fast a downed one loses what it has left (one who may yet be bound: LesserSpeeb)

	func bleeds_from(organ: String) -> bool:
		return bleeds.any(func(b): return b[4] == organ)

	## Tied off, or closed.
	func close(organ: String) -> void:
		bleeds = bleeds.filter(func(b): return b[4] != organ)

	## Something a dressing pressed to the body helps, and has not yet had.
	func wants_dressing() -> bool:
		return (lungs > 0 and not sealed) or bleeds.any(func(b): return b[4] in ["liver", "kidney"])

	## Pressed to one's own body: a hole in the chest is closed; what bleeds deep inside bleeds slower.
	func dress() -> void:
		sealed = true
		for b in bleeds:
			if b[4] in ["liver", "kidney"]:
				b[0] *= 0.4
				b[4] = "dressed"

	## Whether anyone could still do anything for it.
	func can_be_saved() -> bool:
		return faint and not dead and not cut and not felled and not windpipe and hearts == 0

	## Bound by another: it bleeds no more, breathes, and comes round, weak.
	func save() -> void:
		bleeds.clear()
		sealed = true
		slow = 1.0
		out_t = 0.0
		blood = maxf(blood, 0.66)
		air = maxf(air, 0.45)

	func rate() -> float:
		var r := 0.0
		for b in bleeds:
			r += b[0]
		return r

	## A shot's way (Anatomy.path) takes its toll. share: its harm, of the whole body's. wide_k: how much a load
	## widens the wound. Returns true when only a limb was struck.
	func take(p: Dictionary, share: float, wide_k: float, is_leg: Callable) -> bool:
		if plan.get("spark", false):
			dead = true
			return false
		if int(p.limb) >= 0:
			var i := int(p.limb)
			limbs[i] = float(limbs.get(i, 0.0)) + share * (2.2 if p.bone else 1.0)
			if p.bone:
				limbs[i] = maxf(limbs[i], Anatomy.LIMB_LAMED * (2.0 if share > 0.2 else 1.2))
			if p.artery:
				open("artery", wide_k)
				artery_leg = bool(is_leg.call(i))
			else:
				open("flesh", wide_k, true)
			if plan.get("knots", false) and is_leg.call(i):
				_leg_n = limbs.values().filter(func(v): return v >= Anatomy.LIMB_LAMED).size()
				if _leg_n >= legs:
					dead = true
			if not p.through:
				return true
		open("flesh", wide_k)
		for o in p.organs:
			match o:
				"upper cord" when not plan.get("yoke", false) and not plan.get("cord", false):
					if hardy:
						out_t = maxf(out_t, 2.0)
					else:
						cut = true
				"face":
					silent = true
					open("flesh", 2.0 * wide_k)
				"brain", "upper cord":
					if plan.get("yoke", false):
						yoke = true
					elif hardy:
						out_t = maxf(out_t, 2.0)
					else:
						dead = true
						nerve = true
				"skull":
					out_t = maxf(out_t, 0.0 if hardy else randf_range(2.0, 6.0))
				"cord", "neck cord":
					if plan.get("cord", false):
						dead = true
					elif not hardy:
						if not back:
							out_t = maxf(out_t, randf_range(1.6, 2.4))   # its legs go from under it: it drops, then hauls itself on
						back = true
						arms = arms or o == "neck cord"
				"heart":
					if plan.get("ember", false):
						dead = true
					hearts += 1
					if hearts >= int(plan.get("hearts", 1)):
						open("heart")
					else:
						open("liver", wide_k)
				"lung":
					lungs += 1
					sealed = false
					open("lung", wide_k)
				"windpipe":
					windpipe = true
					open("windpipe")
				"sac", "gland", "bell":
					silent = true
					open("neck", 0.4)
				"gut":
					tainted = true
					open("gut", wide_k)
				_:
					open(o, wide_k)
		if share >= Anatomy.SHOCK and not hardy and plan.get("brain", false) and p.organs.any(func(o): return o in ["gut", "liver", "kidney"]):
			out_t = maxf(out_t, randf_range(2.5, 5.0) * clampf(share, 0.6, 1.6))
		return false

	## What a round tears of its trunk, of all it can take (share: its harm, likewise). One with no organs to stop,
	## or too great for that, is worn down by all of it.
	func torn(share: float) -> float:
		return share if hardy or not plan.get("brain", false) or float(plan.get("blood", 1.0)) <= 0.0 else minf(share, Anatomy.TORN_ONE)

	## Time passes. running: a wound will not clot while it runs.
	func tick(delta: float, running: bool) -> void:
		var loss := 0.0
		for i in range(bleeds.size() - 1, -1, -1):
			var b: Array = bleeds[i]
			if not b[3] or blood > Anatomy.LIMB_FLOOR:
				loss += b[0]
			if b[1] > 0.0:
				b[1] -= delta * (0.4 if running else 1.0)
				if b[1] <= 0.0:
					bleeds.remove_at(i)
		var k := slow if can_be_saved() else 1.0
		blood = maxf(0.0, blood - loss * delta * k)
		if plan.get("breath", false) and ((lungs > 0 and not sealed) or windpipe):
			var going := (0.0 if sealed else float(Anatomy.ORGANS.lung.air) * minf(lungs, 2.0)) + (float(Anatomy.ORGANS.windpipe.air) if windpipe else 0.0)
			air = maxf(0.0, air - going * delta * (1.0 if running else 0.6) * (0.3 if hardy else 1.0) * k)
		if cut and plan.get("breath", false):
			air = maxf(0.0, air - APNOEA * delta)
		if reel > 0.0:
			reel -= delta
			if reel <= 0.0:
				felled = true
		out_t = maxf(0.0, out_t - delta)
		faint = cut or felled or blood < Anatomy.DOWN_BLOOD or (plan.get("breath", false) and air < Anatomy.DOWN_AIR)
		if blood < Anatomy.DEAD_BLOOD or (plan.get("breath", false) and air <= 0.0):
			dead = true

	## A foe that closes its wounds with what it takes (the Pale Deacon).
	func mend(share: float) -> void:
		if not bleeds.is_empty():
			bleeds.pop_back()
		blood = minf(1.0, blood + share * 0.4)
		air = minf(1.0, air + share)

	func wounded() -> bool:
		return not bleeds.is_empty() or not limbs.is_empty() or back or cut or felled or blood < 1.0 or air < 1.0 or out_t > 0.0

	func _limb(leg: bool, is_leg: Callable) -> float:
		var worst := 0.0
		for i in limbs:
			if is_leg.call(i) == leg:
				worst = maxf(worst, limbs[i])
		return worst

	## How a body carries it: [leg, back, arm, weak], each 0 to 1 (LesserSpeeb.wound_pose).
	func pose(is_leg: Callable) -> Array:
		# Down on its arms only with its legs gone: both bearing nothing. Two legs merely lamed (a graze in each) is a
		# limp, not a crawl (Stefan, 27 December: an Unlit gunman went down crawling for one light round in each leg)
		var bad := 0
		for i in limbs:
			if is_leg.call(i) and limbs[i] >= Anatomy.LIMB_GONE:
				bad += 1
		var lg := _limb(true, is_leg)
		var ar := _limb(false, is_leg)
		var weak := clampf((Anatomy.WILD_BLOOD - blood) / (Anatomy.WILD_BLOOD - Anatomy.DOWN_BLOOD), 0.0, 1.0)
		if plan.get("breath", false):
			weak = maxf(weak, clampf((0.9 - air) / 0.6, 0.0, 1.0))
		if reel > 0.0:
			weak = 1.0
		return [snappedf(clampf(lg / Anatomy.LIMB_GONE, 0.0, 1.0) if lg >= Anatomy.LIMB_LAMED else 0.0, 0.1),
			1.0 if back or (legs <= 2 and bad >= 2) else 0.0,
			1.0 if arms else snappedf(clampf(ar / Anatomy.LIMB_GONE, 0.0, 1.0) if ar >= Anatomy.LIMB_LAMED else 0.0, 0.1), snappedf(weak, 0.1)]

	## How fast it still goes, against a sound body.
	func pace(ps: Array, is_leg: Callable) -> float:
		if float(ps[1]) > 0.0:
			return 0.08 if arms else 0.22
		var k := 1.0
		if float(ps[0]) > 0.0:
			if legs > 2:
				var lost := 0.0
				for i in limbs:
					if is_leg.call(i):
						lost += clampf(limbs[i] / Anatomy.LIMB_GONE, 0.0, 1.0)
				k = maxf(0.25, 1.0 - lost / legs * 1.4)
			else:
				k = lerpf(0.65, 0.35, ps[0])
		if blood < Anatomy.WEAK_BLOOD:
			k *= 0.6
		elif blood < Anatomy.WILD_BLOOD:
			k *= 1.1
		if plan.get("breath", false):
			k *= lerpf(0.45, 1.0, clampf((air - 0.2) / 0.6, 0.0, 1.0))
		return k


# ---------------------------------------------------------------- what is seen

## The colour of what runs, by the wound: base is what the kind bleeds (LesserSpeeb.BLOOD). Only red blood tells.
static func colour(base: Color, tone: String) -> Color:
	if base.r > 0.5 or base.g > base.r * 0.5:
		return base   # ichor, embers, bile, tar
	match tone:
		"bright": return Color(0.5, 0.02, 0.015)
		"froth": return Color(0.62, 0.16, 0.15)
		"gut": return Color(0.2, 0.13, 0.03)
	return Color(0.27, 0.012, 0.01)
