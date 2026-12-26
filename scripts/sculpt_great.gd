class_name SculptGreat
## The greater forms and the sea's things, drawn in code like the rest (SculptForm). Each is built to differ
## from the rest in its limbs and in how it moves, as well as in its look:
##   aweaver  Ash Weaver: a spider the size of a cart (bible, Foes: "It climbs what you build. Fire still undoes
##            it"). Not the Tar Crawler's low wet crouch: its body hangs high between eight stilt legs whose knees
##            stand over it, ash-furred and banded, with fangs and feelers before it. It walks in a wave, each side's
##            legs going back to front, and runs on alternating fours; to strike it rears on its hind six and
##            drives its fore pair down like stakes.

const KEYS := ["aweaver"]


static func has(k: String) -> bool:
	return k in KEYS


static func data(k: String) -> Dictionary:
	match k:
		"aweaver": return weaver()
	return {}


static func pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	match str(d.key):
		"aweaver": return weaver_pose(ph_, g, rot, add)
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
