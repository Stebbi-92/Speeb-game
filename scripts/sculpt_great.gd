class_name SculptGreat
## The greater forms and the sea's things, drawn in code like the rest (SculptForm). Each is built to differ
## from the rest in its limbs and in how it moves, as well as in its look:
##   aweaver  Ash Weaver: a spider the size of a cart (bible, Foes: "It climbs what you build. Fire still undoes
##            it"). Not the Tar Crawler's low wet crouch: its body hangs high between eight stilt legs whose knees
##            stand over it, ash-furred and banded, with fangs and feelers before it. It walks in a wave, each side's
##            legs going back to front, and runs on alternating fours; to strike it rears on its hind six and
##            drives its fore pair down like stakes.

##   gharrow  The Harrow (bible, Foes: "A man with a spider's legs on his back. It comes only when you look away"):
##            a starved man hung in the air from six black legs that grow from his back and arch over him to the
##            ground. They carry him; his own legs dangle, toes trailing. He moves as if filmed a frame at a time.
##   uunseen  The Unseen (bible, Foes: "A tall pale figure that only moves when it is not being watched"): over
##            two metres and starved thin, arms hanging past its knees, a face with no features but two hollows.
##            Seen, it is held still where it stands; unseen, it walks with long slow strides, arms trailing, its
##            head laid over on one shoulder. Far off it is only a bending of the air, plain when near or struck.

##   ggaunt   The Gaunt (bible, Foes: "Thin as a rake and taller than a man. It waits under the ash and stands up at
##            your feet"): four rake-thin limbs, twice a man's length, the body slung low between them like a
##            stick insect's. It goes on its knuckles and its long feet, the joints standing above its back; to strike
##            it stands up its whole height on its hind legs and rakes down with both hands.

const KEYS := ["aweaver", "gharrow", "uunseen", "ggaunt"]


static func has(k: String) -> bool:
	return k in KEYS


static func data(k: String) -> Dictionary:
	match k:
		"aweaver": return weaver()
		"gharrow": return harrow()
		"uunseen": return unseen()
		"ggaunt": return gaunt()
	return {}


static func pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	match str(d.key):
		"aweaver": return weaver_pose(ph_, g, rot, add)
		"gharrow": return harrow_pose(ph_, g, rot, add)
		"uunseen": return unseen_pose(ph_, g, rot, add)
		"ggaunt": return gaunt_pose(ph_, g, rot, add)
	return []


static func weaver() -> Dictionary:
	var B := [["body", "", Vector3(0, 1.0, .15)], ["abdomen", "body", Vector3(0, 1.08, -.3)], ["head", "body", Vector3(0, 1.0, .5)],
		["fangL", "head", Vector3(-.07, .9, .66)], ["fangR", "head", Vector3(.07, .9, .66)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 12, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	# the fore body (cephalothorax): a low shield, a groove down it, furred at its edges
	cap.call("body", Vector3(0, 1.0, .42), Vector3(0, 1.02, -.02), .25, .27)
	cap.call("body", Vector3(0, 1.13, .3), Vector3(0, 1.14, .02), .1, .1, 10)   # the shield's bare plate
	cap.call("body", Vector3(0, .86, .3), Vector3(0, .86, .02), .16, .17, 10)   # the breast plate beneath
	# the waist, then the great abdomen, hung low behind and patterned
	cap.call("abdomen", Vector3(0, 1.02, -.12), Vector3(0, 1.04, -.22), .09, .12)
	cap.call("abdomen", Vector3(0, 1.12, -.36), Vector3(0, 1.08, -.95), .46, .34)
	cap.call("abdomen", Vector3(0, 1.05, -1.0), Vector3(0, .98, -1.16), .26, .1)
	for s in [-1.0, 1.0]:
		cap.call("abdomen", Vector3(s * .16, 1.22, -.5), Vector3(s * .12, 1.18, -.85), .2, .14)   # its flanks, swollen
	for i in 36:   # bristles standing off the abdomen, ash-grey
		var u := i / 36.0
		var an := i * 2.39996
		var z := -.35 - .65 * u
		var rr := .42 * sin(PI * (.15 + .8 * u))
		var p := Vector3(cos(an) * rr * .95, 1.1 + sin(an) * rr * .8, z)
		if p.y < .85:
			continue
		var o := (p - Vector3(0, 1.1, z)).normalized()
		cap.call("abdomen", p, p + o * .07 + Vector3(0, 0, -.03), .008, .002, 7, true)
	for i in 4:   # the marks on its back: pale chevrons over the dark, as of ash fallen and lain
		var z := -.45 - i * .15
		for sd in [-1.0, 1.0]:
			cap.call("abdomen", Vector3(sd * .03, 1.5 - i * .03, z), Vector3(sd * (.2 - i * .02), 1.4 - i * .04, z + .1), .03, .02, 1)
	for i in 3:   # the spinnerets, and a little of the ash-silk still on them
		var x := (i - 1) * .04
		cap.call("abdomen", Vector3(x, .96, -1.13), Vector3(x * 1.4, .9, -1.22), .035, .015, 10)
	cap.call("abdomen", Vector3(0, .9, -1.22), Vector3(0, .05, -1.6), .006, .004, 1, true)   # a thread let down
	# the head: eight eyes in two rows, the great pair ahead
	cap.call("head", Vector3(0, 1.02, .5), Vector3(0, 1.0, .62), .17, .14)
	for e in [[.05, 1.1, .7, .045], [.12, 1.08, .66, .032], [.04, 1.15, .64, .024], [.1, 1.14, .6, .022]]:
		for s in [-1.0, 1.0]:
			var p := Vector3(s * e[0], e[1], e[2])
			cap.call("head", p, p, e[3], e[3], 2, true)
			cap.call("head", p + Vector3(0, .004, e[3] * .55), p + Vector3(0, .004, e[3] * .55), e[3] * .32, e[3] * .32, 3, true)
	# the jaws (chelicerae): furred stumps, each with a curved fang of horn folded under
	for s in [-1.0, 1.0]:
		var F := "fang" + ("L" if s < 0 else "R")
		cap.call(F, Vector3(s * .07, .96, .62), Vector3(s * .07, .82, .72), .07, .055)
		cap.call(F, Vector3(s * .07, .8, .72), Vector3(s * .04, .72, .68), .03, .006, 7, true)
		# the feelers (pedipalps): short legs held up before the face
		var P := "palp" + ("L" if s < 0 else "R")
		B.append([P, "head", Vector3(s * .12, .95, .62)])
		cap.call(P, Vector3(s * .12, .95, .62), Vector3(s * .22, 1.08, .82), .04, .035)
		cap.call(P, Vector3(s * .22, 1.08, .82), Vector3(s * .2, .92, .98), .035, .045)
		cap.call(P, Vector3(s * .2, .92, .98), Vector3(s * .2, .9, 1.0), .05, .04, 10)   # its club
	# eight legs, long and high-kneed: the fore pair longest, reaching ahead, the hind pair back
	var legs := []
	var walk_off := []
	var run_off := []
	var reach := [1.15, .95, .9, 1.05]
	var ang := [.75, .28, -.22, -.7]   # each pair's angle from the side, ahead (+) or behind (-)
	for i in 4:
		for s in [-1.0, 1.0]:
			var S := ("L" if s < 0 else "R") + str(i)
			var dir := Vector3(s * cos(ang[i]), 0, sin(ang[i]))
			var hip := Vector3(s * .2, 1.0, .36 - i * .12)
			var knee: Vector3 = hip + dir * (.55 * reach[i]) + Vector3(0, .72, 0)
			var tip: Vector3 = hip + dir * (1.45 * reach[i])
			tip.y = 0.0
			B.append(["fem" + S, "body", hip])
			B.append(["tib" + S, "fem" + S, knee])
			B.append(["tip" + S, "tib" + S, tip])
			cap.call("fem" + S, hip, hip, .08, .08)   # the coxa
			cap.call("fem" + S, hip, knee, .07, .05)
			cap.call("tib" + S, knee, knee, .06, .06, 10)   # the knee, bare and dark
			var mid: Vector3 = knee.lerp(tip, .55)
			cap.call("tib" + S, knee, mid, .05, .036)
			cap.call("tib" + S, mid, mid, .04, .04, 10)   # a band of dark
			cap.call("tib" + S, mid, tip, .034, .014)
			# bristles standing off the leg
			for j in 4:
				var q: Vector3 = knee.lerp(tip, .15 + j * .2)
				var o := Vector3(0, .07, 0) + dir * .02
				cap.call("tib" + S, q, q + o, .007, .002, 7, true)
			cap.call("tip" + S, tip, tip + dir * .05 + Vector3(0, .015, 0), .016, .006, 7, true)   # the claw
			legs.append({"chain": ["fem" + S, "tib" + S, "tip" + S], "home": Vector2(tip.x, tip.z), "up": Vector3.ZERO,
				"pole": Vector3(0, 1, 0) + dir * .3, "lift": .32, "end": tip, "nofoot": true})
			# a wave: each side back to front, the sides half a stride apart; at the run, alternating fours
			walk_off.append(fposmod((3 - i) * .25 + (0.5 if s > 0 else 0.0), 1.0))
			run_off.append(((i + (1 if s > 0 else 0)) % 2) * .5)
	var still := []
	for o in walk_off:
		still.append(0)
	return {"key": "aweaver", "warn": Color("e0762e"), "hide": Color(.5, .47, .43), "grain": .7,
		"fur": {"dark": Color(.12, .11, .1), "pale": Color(.7, .68, .64), "spots": .55, "rings": 0.0, "tail_z": -9.0},
		"cell": .03, "k": .06, "sigma": .04, "bones": B, "caps": C, "legs": legs, "tall": 1.7, "run_at": 3.0,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .75, "off": walk_off},
			"walk": {"v": 1.4, "f": 1.1, "duty": .75, "off": walk_off},
			"run": {"v": 5.0, "f": 2.4, "duty": .5, "off": run_off},
			"strike": {"v": 0.0, "f": 1.0 / 1.4, "duty": 1.0, "off": still}}}


static func weaver_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var feet := []
	var sm := SculptForm._sm
	rot["abdomen"] = Vector3(.05 * sin(a * 2.0), 0, 0)
	for s in ["L", "R"]:
		rot["palp" + s] = Vector3(.15 * sin(a * 3.0 + (0.0 if s == "L" else 1.7)), 0, 0)   # the feelers ever testing
	match g:
		"stand":
			add["body"] = Vector3(0, .02 * sin(a * 2.0), 0)
			rot["head"] = Vector3(0, .12 * sin(a), 0)
			rot["fangL"] = Vector3(.1 * maxf(0.0, sin(a * 4.0)), 0, 0)
			rot["fangR"] = Vector3(.1 * maxf(0.0, sin(a * 4.0 + .5)), 0, 0)
		"walk":
			add["body"] = Vector3(0, .02 * cos(a * 8.0), 0)   # (a wave keeps it level: a small shudder with each step)
			rot["abdomen"] = Vector3(.04 * sin(a * 2.0), .06 * sin(a), 0)
		"run":
			add["body"] = Vector3(0, .05 * cos(a * 4.0) - .08, 0)   # lower, quicker
			rot["body"] = Vector3(.05, 0, .04 * sin(a * 2.0))
			rot["abdomen"] = Vector3(.1 + .06 * sin(a * 2.0), .1 * sin(a), 0)
		"strike":
			# it rears on its hind legs, the fore pair raised over you, then drives them down like stakes
			var rear: float = sm.call(0.0, .35, ph_) * (1.0 - sm.call(.8, 1.0, ph_))
			var drive: float = sm.call(.45, .55, ph_) * (1.0 - sm.call(.65, .9, ph_))
			rot["body"] = Vector3(-.55 * rear + .3 * drive, 0, 0)
			add["body"] = Vector3(0, .25 * rear - .1 * drive, -.15 * rear + .35 * drive)
			rot["abdomen"] = Vector3(.45 * rear, 0, 0)
			rot["fangL"] = Vector3(.6 * rear - .5 * drive, 0, 0)
			rot["fangR"] = Vector3(.6 * rear - .5 * drive, 0, 0)
			for i in 8:
				if i < 2:
					feet.append([.2 * rear + .7 * drive, 1.3 * rear - 1.25 * drive])
				elif i < 4:
					feet.append([.1 * rear, .3 * rear * (1.0 - drive)])
				else:
					feet.append([0, 0])
	return feet


## A starved body (the Harrow's man, the Unseen): its trunk, neck and head and its arms, on bones from its
## hips (h: their height), at its own measure (k). Its arms are laid down its sides to reach (to the hand).
static func _starved(B: Array, cap: Callable, h: float, k: float, reach: float, lean: float) -> void:
	var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * k, h + y * k, z * k)
	B.append(["body", "", P.call(0, 0, 0)])
	B.append(["spine", "body", P.call(0, .22, lean * .05)])
	B.append(["chest", "spine", P.call(0, .42, lean * .12)])
	B.append(["neck", "chest", P.call(0, .62, lean * .22)])
	B.append(["head", "neck", P.call(0, .72, lean * .28)])
	B.append(["jaw", "head", P.call(0, .7, lean * .28 + .06)])
	cap.call("body", P.call(0, .02, 0), P.call(0, .16, lean * .03), .13 * k, .1 * k, 11)   # the hips, bone under skin
	for s in [-1.0, 1.0]:
		cap.call("body", P.call(s * .1, .04, .02), P.call(s * .13, .06, .03), .05 * k, .04 * k, 11)   # hip bones
	cap.call("spine", P.call(0, .16, lean * .03), P.call(0, .34, lean * .09), .085 * k, .1 * k, 11)   # the waist, sunk
	cap.call("chest", P.call(0, .36, lean * .1), P.call(0, .56, lean * .18), .13 * k, .12 * k, 11)
	for i in 5:   # ribs standing out of the skin
		var y := .38 + i * .04
		for s in [-1.0, 1.0]:
			cap.call("chest", P.call(s * .05, y, lean * .1 + .1), P.call(s * .14, y - .03, lean * .1 + .02), .016 * k, .014 * k, 11)
	for i in 8:   # the spine, knob by knob down the back
		var y := .12 + i * .065
		cap.call("chest" if i > 3 else "spine", P.call(0, y, lean * y * .25 - .1), P.call(0, y, lean * y * .25 - .1), .022 * k, .022 * k, 11)
	cap.call("neck", P.call(0, .56, lean * .18), P.call(0, .7, lean * .26), .05 * k, .045 * k, 11)
	for s in [-1.0, 1.0]:
		cap.call("chest", P.call(s * .05, .6, lean * .2 + .02), P.call(s * .2, .58, lean * .17), .035 * k, .045 * k, 11)   # the collarbones
		var Sd := "L" if s < 0 else "R"
		var sh: Vector3 = P.call(s * .2, .58, lean * .17)
		var el: Vector3 = sh + Vector3(s * .04, -reach * .42, .04) * k
		var wr: Vector3 = el + Vector3(0, -reach * .4, .06) * k
		B.append(["arm" + Sd, "chest", sh])
		B.append(["fore" + Sd, "arm" + Sd, el])
		B.append(["hand" + Sd, "fore" + Sd, wr])
		cap.call("arm" + Sd, sh, el, .05 * k, .035 * k, 11)
		cap.call("fore" + Sd, el, el, .035 * k, .035 * k, 11)   # the elbow, a knob
		cap.call("fore" + Sd, el, wr, .033 * k, .025 * k, 11)
		cap.call("hand" + Sd, wr, wr + Vector3(0, -.08, .02) * k, .03 * k, .028 * k, 11)
		for f in 4:   # long fingers
			var fx := (f - 1.5) * .014
			var b0: Vector3 = wr + Vector3(s * fx, -.08, .02) * k
			cap.call("hand" + Sd, b0, b0 + Vector3(s * fx * .6, -reach * .16, .03) * k, .011 * k, .007 * k, 11)
	cap.call("arm" + "L", P.call(-.2, .58, lean * .17), P.call(-.2, .58, lean * .17), .055 * k, .055 * k, 11)
	cap.call("arm" + "R", P.call(.2, .58, lean * .17), P.call(.2, .58, lean * .17), .055 * k, .055 * k, 11)


static func harrow() -> Dictionary:
	var B := []
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 11, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var h := 1.28   # (his hips hang this high: his feet clear of the ground)
	_starved(B, cap, h, 1.0, .95, 1.4)
	# the head hangs: bald, the skin drawn over the skull, the mouth slack and dark, the eyes the forest's violet
	var HC := Vector3(0, h + .78, .42)
	cap.call("head", HC + Vector3(0, .02, -.04), HC + Vector3(0, -.02, .04), .1, .085)
	cap.call("head", HC + Vector3(0, -.08, .06), HC + Vector3(0, -.1, .08), .05, .045)   # the cheekbones and chin
	for s in [-1.0, 1.0]:
		cap.call("head", HC + Vector3(s * .045, .01, .085), HC + Vector3(s * .045, .01, .085), .022, .022, 2, true)   # the sockets
		cap.call("head", HC + Vector3(s * .045, .01, .097), HC + Vector3(s * .045, .01, .097), .01, .01, 3, true)
		cap.call("head", HC + Vector3(s * .095, -.01, 0), HC + Vector3(s * .1, .0, -.02), .02, .015)   # ears
	cap.call("jaw", HC + Vector3(0, -.11, .05), HC + Vector3(0, -.13, .08), .04, .035)
	cap.call("jaw", HC + Vector3(0, -.08, .095), HC + Vector3(0, -.11, .095), .018, .02, 2, true)   # the open mouth
	# what is left of a shirt, and a rope belt
	cap.call("spine", Vector3(0, h + .18, .02), Vector3(0, h + .34, .06), .1, .11, 9)
	cap.call("body", Vector3(0, h + .03, 0), Vector3(0, h - .08, .01), .14, .1, 9)   # a loincloth
	for i in 6:
		var an := i * TAU / 6.0
		var at := Vector3(sin(an) * .12, h + .1, cos(an) * .11)
		cap.call("body", at, at, .018, .018, 4, true)
	# his legs, dangling: the toes trailing
	for s in [-1.0, 1.0]:
		var Sd := "L" if s < 0 else "R"
		B.append(["thigh" + Sd, "body", Vector3(s * .1, h - .02, 0)])
		B.append(["shin" + Sd, "thigh" + Sd, Vector3(s * .11, h - .46, .06)])
		B.append(["foot" + Sd, "shin" + Sd, Vector3(s * .1, h - .88, -.02)])
		cap.call("thigh" + Sd, Vector3(s * .1, h - .02, 0), Vector3(s * .11, h - .46, .06), .065, .045)
		cap.call("shin" + Sd, Vector3(s * .11, h - .46, .06), Vector3(s * .11, h - .46, .06), .045, .045)
		cap.call("shin" + Sd, Vector3(s * .11, h - .46, .06), Vector3(s * .1, h - .88, -.02), .04, .03)
		cap.call("foot" + Sd, Vector3(s * .1, h - .88, -.02), Vector3(s * .1, h - 1.0, .06), .035, .025)   # pointed down
		for t in 4:
			cap.call("foot" + Sd, Vector3(s * (.08 + t * .012), h - .99, .06), Vector3(s * (.08 + t * .012), h - 1.04, .07), .01, .008)
	# six legs from his back: black and glossed, knotted with the forest's violet at the joints, arching high
	var legs := []
	var off := []
	var ang := [.75, 0.0, -.75]
	for i in 3:
		for s in [-1.0, 1.0]:
			var S := ("L" if s < 0 else "R") + str(i)
			var dir := Vector3(s * cos(ang[i]), 0, sin(ang[i]))
			var hip := Vector3(s * .08, h + .52 - i * .07, -.14 - i * .02)
			var knee: Vector3 = hip + dir * .55 + Vector3(0, .95 - i * .1, 0)
			var tip: Vector3 = hip + dir * 1.35
			tip.y = 0.0
			B.append(["leg" + S, "chest", hip])
			B.append(["shank" + S, "leg" + S, knee])
			B.append(["claw" + S, "shank" + S, tip])
			cap.call("leg" + S, hip, hip, .06, .06, 0)   # the root, split out of the skin
			cap.call("leg" + S, hip, knee, .045, .035, 2)
			cap.call("shank" + S, knee, knee, .045, .045, 0)   # the joint
			var mid: Vector3 = knee.lerp(tip, .5)
			cap.call("shank" + S, knee, mid, .033, .026, 2)
			cap.call("shank" + S, mid, mid, .03, .03, 0)
			cap.call("shank" + S, mid, tip, .024, .008, 2)
			legs.append({"chain": ["leg" + S, "shank" + S, "claw" + S], "home": Vector2(tip.x, tip.z), "up": Vector3.ZERO,
				"pole": Vector3(0, 1, 0) + dir * .2, "lift": .38, "end": tip, "nofoot": true})
			off.append(((i + (1 if s > 0 else 0)) % 2) * .5)   # in threes, as a spider runs
	var still := []
	for o in off:
		still.append(0)
	return {"key": "gharrow", "warn": Color("9a5cc8"), "grain": .9, "cell": .018, "k": .035, "sigma": .024, "bones": B, "caps": C,
		"legs": legs, "tall": 2.3, "run_at": 2.6, "jerk": 9.0,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .7, "off": off},
			"walk": {"v": 1.5, "f": 1.3, "duty": .6, "off": off},
			"run": {"v": 6.0, "f": 2.8, "duty": .5, "off": off},
			"strike": {"v": 0.0, "f": 1.0 / 1.2, "duty": 1.0, "off": still}}}


static func harrow_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var sm := SculptForm._sm
	var feet := []
	# his own legs swing, dead, under him; his arms hang; his head lolls
	var sw := .12 if g == "stand" else (.3 if g == "walk" else .5)
	for s in ["L", "R"]:
		var o := 0.0 if s == "L" else PI
		rot["thigh" + s] = Vector3(-.15 * sw * sin(a + o) - sw * .4, 0, 0)
		rot["shin" + s] = Vector3(.3 + .2 * sw * sin(a + o + .8), 0, 0)
		rot["foot" + s] = Vector3(.3, 0, 0)
		rot["arm" + s] = Vector3(-.1 * sw * sin(a + o + 1.0), 0, (.08 if s == "R" else -.08))
		rot["fore" + s] = Vector3(-.2 - .1 * sw * sin(a + o), 0, 0)
	rot["head"] = Vector3(.35 + .05 * sin(a * 2.0), .2 * sin(a * .5), .25 * sin(a * .5 + 1.0))
	rot["jaw"] = Vector3(.25 + .1 * sin(a * 3.0), 0, 0)
	match g:
		"stand":
			add["body"] = Vector3(0, .03 * sin(a * 2.0), 0)
			rot["chest"] = Vector3(.1, .1 * sin(a), 0)
		"walk", "run":
			var r := 1.0 if g == "run" else .5
			add["body"] = Vector3(0, .04 * r * cos(a * 4.0), 0)
			rot["body"] = Vector3(.15 * r, 0, .05 * sin(a * 2.0))
			rot["chest"] = Vector3(.15 * r, 0, -.05 * sin(a * 2.0))
		"strike":
			# the legs over him draw back, then he is flung at you, arms out
			var draw: float = sm.call(0.0, .35, ph_) * (1.0 - sm.call(.4, .55, ph_))
			var fling: float = sm.call(.4, .55, ph_) * (1.0 - sm.call(.7, 1.0, ph_))
			add["body"] = Vector3(0, .15 * draw - .1 * fling, -.25 * draw + .5 * fling)
			rot["chest"] = Vector3(-.3 * draw + .4 * fling, 0, 0)
			for s in ["L", "R"]:
				rot["arm" + s] = Vector3(-1.4 * fling - .3 * draw, 0, 0)
				rot["fore" + s] = Vector3(-.4 * fling, 0, 0)
			rot["jaw"] = Vector3(.25 + .5 * fling, 0, 0)
			for i in 6:
				feet.append([.3 * fling if i < 2 else 0.0, .5 * fling if i < 2 else 0.0])
	return feet


static func unseen() -> Dictionary:
	var B := []
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 11, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var k := 1.2   # (built at a tall man's measure, and more)
	var h := 1.1
	_starved(B, cap, h, k, 1.45, .6)
	# a long head with no face: two hollows where its eyes should be, a seam for a mouth
	var HC := Vector3(0, h + .86 * k, .6 * .28 * k + .02)
	cap.call("head", HC + Vector3(0, .06, -.03), HC + Vector3(0, -.08, .03), .1, .08)
	cap.call("head", HC + Vector3(0, -.12, .04), HC + Vector3(0, -.15, .05), .06, .045)   # the long chin
	for s in [-1.0, 1.0]:
		cap.call("head", HC + Vector3(s * .04, .0, .085), HC + Vector3(s * .04, -.02, .085), .024, .02, 2, true)   # the hollows
		cap.call("head", HC + Vector3(s * .04, -.01, .095), HC + Vector3(s * .04, -.01, .095), .006, .006, 3, true)   # a point of light far in
	cap.call("jaw", HC + Vector3(0, -.115, .085), HC + Vector3(0, -.115, .085), .012, .012, 2, true)
	# long legs on bare feet
	var legs := []
	for s in [-1.0, 1.0]:
		var Sd := "L" if s < 0 else "R"
		var hip := Vector3(s * .11, h, 0)
		var knee := Vector3(s * .12, h * .5, .05)
		var ank := Vector3(s * .12, .08, -.03)
		B.append(["thigh" + Sd, "body", hip])
		B.append(["shin" + Sd, "thigh" + Sd, knee])
		B.append(["foot" + Sd, "shin" + Sd, ank])
		cap.call("thigh" + Sd, hip, knee, .07, .045)
		cap.call("shin" + Sd, knee, knee, .048, .048)   # knees, knobbed
		cap.call("shin" + Sd, knee, ank, .042, .028)
		cap.call("foot" + Sd, ank, Vector3(s * .12, .025, .16), .035, .03)
		for t in 4:
			cap.call("foot" + Sd, Vector3(s * (.1 + t * .014), .02, .15), Vector3(s * (.1 + t * .014), .015, .2), .011, .009)
		legs.append({"chain": ["thigh" + Sd, "shin" + Sd, "foot" + Sd], "home": Vector2(s * .12, .04), "up": Vector3(0, .06, -.12),
			"pole": Vector3(0, 0, 1), "lift": .1, "end": Vector3(s * .12, 0, .18)})
	return {"key": "uunseen", "warn": Color("9a5cc8"), "ghost": true, "grain": .9, "cell": .018, "k": .035, "sigma": .024,
		"bones": B, "caps": C, "legs": legs, "tall": 2.3, "run_at": 4.0,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 5.0, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.3, "f": .55, "duty": .62, "off": [0, .5]},   # (long slow strides)
			"run": {"v": 5.0, "f": 1.1, "duty": .45, "off": [0, .5]},
			"strike": {"v": 0.0, "f": 1.0 / 1.2, "duty": 1.0, "off": [0, 0]}}}


static func unseen_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var sm := SculptForm._sm
	rot["head"] = Vector3(.15, 0, .45 + .04 * sin(a * 2.0))   # laid over on one shoulder
	for s in ["L", "R"]:
		var o := 0.0 if s == "L" else PI
		rot["arm" + s] = Vector3(.1 if g != "stand" else 0.0, 0, (.06 if s == "R" else -.06))   # hanging, trailing as it goes
		rot["fore" + s] = Vector3(.05 * sin(a + o), 0, 0)
		rot["hand" + s] = Vector3(.1, 0, 0)
	match g:
		"stand":
			rot["chest"] = Vector3(.08, 0, 0)
			rot["neck"] = Vector3(.1, .15 * sin(a), 0)
		"walk", "run":
			var r := 1.0 if g == "run" else .5
			add["body"] = Vector3(0, -.03 * r + .02 * cos(a * 4.0), 0)
			rot["body"] = Vector3(.05, .08 * sin(a), 0)
			rot["chest"] = Vector3(.12 * r, -.08 * sin(a), 0)
		"strike":
			# it is upon you: the arms come up and the long hands close
			var up: float = sm.call(0.0, .3, ph_) * (1.0 - sm.call(.75, 1.0, ph_))
			var close: float = sm.call(.4, .55, ph_) * (1.0 - sm.call(.75, 1.0, ph_))
			add["body"] = Vector3(0, 0, .3 * close)
			rot["chest"] = Vector3(.3 * close, 0, 0)
			rot["head"] = Vector3(.15 - .2 * up, 0, .45 * (1.0 - up))
			for s in ["L", "R"]:
				rot["arm" + s] = Vector3(-1.5 * up, 0, (.4 if s == "R" else -.4) * (1.0 - close))
				rot["fore" + s] = Vector3(-.3 * up - .5 * close, 0, 0)
				rot["hand" + s] = Vector3(.8 * close, 0, 0)
	return []


static func gaunt() -> Dictionary:
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var hip := Vector3(0, 1.05, -.35)
	var sh := Vector3(0, 1.25, .45)
	var B := [["body", "", hip], ["spine", "body", Vector3(0, 1.12, 0)], ["chest", "spine", sh], ["neck", "chest", Vector3(0, 1.22, .62)],
		["head", "neck", Vector3(0, 1.08, .82)], ["jaw", "head", Vector3(0, 1.0, .9)]]
	# the body: a pelvis, a rope of a waist, a narrow chest, every bone under the scoured skin
	cap.call("body", hip + Vector3(0, .02, -.04), hip + Vector3(0, 0, .12), .1, .085)
	for s in [-1.0, 1.0]:
		cap.call("body", hip + Vector3(s * .09, .04, -.02), hip + Vector3(s * .11, .02, .06), .04, .03)
	cap.call("spine", hip + Vector3(0, .02, .12), sh + Vector3(0, -.05, -.32), .065, .06)
	for i in 9:   # the spine, standing in a ridge along the back
		var p: Vector3 = (hip + Vector3(0, .09, 0)).lerp(sh + Vector3(0, .08, -.05), i / 8.0)
		cap.call("spine" if i < 5 else "chest", p, p + Vector3(0, .03, 0), .024, .012)
	cap.call("chest", sh + Vector3(0, -.03, -.22), sh + Vector3(0, -.02, .05), .11, .1)
	for i in 5:   # ribs, hooping under
		var z := sh.z - .22 + i * .055
		for s in [-1.0, 1.0]:
			cap.call("chest", Vector3(s * .04, sh.y + .07, z), Vector3(s * .11, sh.y - .08, z + .01), .014, .012)
	# a long neck hung down before it, and a long narrow head: no eyes but slits of the dunes' hot yellow, and a
	# jaw that hangs open on long teeth
	cap.call("neck", sh + Vector3(0, .02, .08), Vector3(0, 1.12, .8), .045, .04)
	cap.call("head", Vector3(0, 1.1, .78), Vector3(0, 1.0, 1.02), .07, .045)
	cap.call("head", Vector3(0, 1.14, .8), Vector3(0, 1.12, .88), .065, .05)   # the skull's crown
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .045, 1.1, .9), Vector3(s * .035, 1.08, .96), .012, .008, 3, true)   # slit eyes
		for t in 4:
			var z := .93 + t * .025
			cap.call("head", Vector3(s * .028, 1.0, z), Vector3(s * .026, .955, z + .005), .006, .002, 7, true)
	cap.call("jaw", Vector3(0, .98, .86), Vector3(0, .92, 1.0), .04, .025)
	# four rake-thin limbs, long as a man is tall: the hind legs folding up past its hips, the arms past its
	# shoulders, so that every joint stands above its back
	var legs := []
	var off := []
	for s in [-1.0, 1.0]:
		var Sd := "L" if s < 0 else "R"
		var h0 := hip + Vector3(s * .1, 0, 0)
		var knee := Vector3(s * .42, 1.55, -.2)
		var ank := Vector3(s * .48, .02, -.75)
		B.append(["thigh" + Sd, "body", h0])
		B.append(["shin" + Sd, "thigh" + Sd, knee])
		B.append(["foot" + Sd, "shin" + Sd, ank])
		cap.call("thigh" + Sd, h0, knee, .05, .03)
		cap.call("shin" + Sd, knee, knee, .04, .04)   # the knee, a knot
		cap.call("shin" + Sd, knee, ank, .03, .022)
		cap.call("foot" + Sd, ank, ank + Vector3(0, -.01, .16), .025, .014)
		for t in 3:
			cap.call("foot" + Sd, ank + Vector3(s * (t - 1) * .02, -.01, .14), ank + Vector3(s * (t - 1) * .03, -.015, .22), .007, .003, 7, true)
		legs.append({"chain": ["thigh" + Sd, "shin" + Sd, "foot" + Sd], "home": Vector2(ank.x, ank.z), "up": Vector3.ZERO,
			"pole": Vector3(s * .3, 1, .2), "lift": .3, "end": ank, "nofoot": true})
		var s0 := sh + Vector3(s * .12, 0, 0)
		var el := Vector3(s * .45, 1.75, .75)
		var wr := Vector3(s * .5, .03, 1.25)
		B.append(["arm" + Sd, "chest", s0])
		B.append(["fore" + Sd, "arm" + Sd, el])
		B.append(["hand" + Sd, "fore" + Sd, wr])
		cap.call("arm" + Sd, s0, s0, .05, .05)   # the shoulder, a knob
		cap.call("arm" + Sd, s0, el, .045, .028)
		cap.call("fore" + Sd, el, el, .035, .035)
		cap.call("fore" + Sd, el, wr, .028, .02)
		cap.call("hand" + Sd, wr, wr + Vector3(0, .0, .06), .028, .025)   # on its knuckles
		for t in 4:   # long fingers curled under, their nails dragging
			var fx := (t - 1.5) * .018
			cap.call("hand" + Sd, wr + Vector3(s * fx, .0, .05), wr + Vector3(s * fx * 1.4, -.01, .16), .009, .005, 7, true)
		legs.append({"chain": ["arm" + Sd, "fore" + Sd, "hand" + Sd], "home": Vector2(wr.x, wr.z), "up": Vector3.ZERO,
			"pole": Vector3(s * .3, 1, -.2), "lift": .35, "end": wr, "nofoot": true})
	# a slow walk: one limb at a time, as a thing feeling its way (hind, fore, other hind, other fore)
	var walk_off := [0.0, .25, .5, .75]
	var run_off := [0.0, .5, .5, 0.0]   # (and at the run, diagonal pairs)
	return {"key": "ggaunt", "warn": Color("f2c230"), "hide": Color(1.55, 1.25, .95), "grain": .8, "cell": .016, "k": .03, "sigma": .02,
		"bones": B, "caps": C, "legs": legs, "tall": 2.4, "run_at": 3.2,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 4.0, "duty": .7, "off": walk_off},
			"walk": {"v": 1.6, "f": .9, "duty": .75, "off": walk_off},
			"run": {"v": 6.4, "f": 2.2, "duty": .45, "off": run_off},
			"strike": {"v": 0.0, "f": 1.0 / 1.3, "duty": 1.0, "off": [0, 0, 0, 0]}}}


static func gaunt_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var sm := SculptForm._sm
	var feet := []
	rot["jaw"] = Vector3(.3 + .1 * sin(a * 2.0), 0, 0)
	match g:
		"stand":
			add["body"] = Vector3(0, .02 * sin(a * 2.0), 0)
			rot["neck"] = Vector3(.1, .4 * sin(a), 0)   # its head turning slowly, low
			rot["head"] = Vector3(0, .2 * sin(a * 1.3), .2 * sin(a * .7))
		"walk":
			add["body"] = Vector3(0, .03 * cos(a * 4.0), 0)
			rot["spine"] = Vector3(0, .08 * sin(a), 0)
			rot["chest"] = Vector3(0, -.1 * sin(a), 0)
			rot["neck"] = Vector3(.1, .15 * sin(a * 2.0), 0)
		"run":
			var fl := sin(a)
			add["body"] = Vector3(0, .06 * sin(a * 2.0) - .1, 0)
			rot["spine"] = Vector3(.1 * fl, 0, 0)
			rot["chest"] = Vector3(-.08 * fl, 0, 0)
			rot["neck"] = Vector3(-.1, 0, 0)
			rot["jaw"] = Vector3(.5, 0, 0)
		"strike":
			# it stands up its whole height on its hind legs, arms over you, and rakes down with both hands
			var up: float = sm.call(0.0, .35, ph_) * (1.0 - sm.call(.8, 1.0, ph_))
			var rake: float = sm.call(.45, .6, ph_) * (1.0 - sm.call(.7, .95, ph_))
			rot["body"] = Vector3(-1.05 * up + .35 * rake, 0, 0)
			add["body"] = Vector3(0, .5 * up, -.1 * up + .3 * rake)
			rot["neck"] = Vector3(.6 * up, 0, 0)
			rot["head"] = Vector3(.3 * up, 0, 0)
			rot["jaw"] = Vector3(.3 + .6 * up, 0, 0)
			feet = [[0, 0], [.4 * up + .3 * rake, 2.0 * up - 1.6 * rake], [0, 0], [.4 * up + .3 * rake, 2.0 * up - 1.6 * rake]]
	return feet
