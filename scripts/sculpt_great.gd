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

##   ddraugr  The Draugr: a barrow's warrior risen, broad and swollen in rusted mail, sword in hand, who heaves onto
##            his good leg and drags the broken one (see draugr()).

##   hnykur   The Nykur, and hwild, the wild horse: horses on bones of their own (see horse()).
##   kkulsh   The Kulshedra: six limbs, four splayed as a lizard's and two great wings; she weaves as she stalks
##            and glides in over open ground (see kulshedra()).
##   esack    The Ember Sack: an oil-taster swollen to a bag of fire, on three stubby legs (see sack()).
##   swyrm, seel, slamp, sbell  The sea's things, legless, each swimming its own way (see sea()).
##   gmatron  The Cinder Matron, the Ash Plains' great one: a cauldron grown into her back (see matron()).
##   gchoir   The Sand Choir, the Rust Dunes': a reared worm whose mouth is ringed by three singing faces (see sand_choir()).
##   gbasalt  The Basalt Idol, the Basalt Heights': a colossus of stacked columns, his gilded face turned away (see basalt_idol()).
##   gwatch   The Long Watcher, the Dead Forest's: the first of the Unseen, in a sister's rags, a vigil candle in her hand
##            and her graveside stool on her back, her eyes never shut (see watcher()).
##   gtar     The Tar Mother, the Tar Marsh's: Agathe risen from a spider's body of tar, a child held to her breast
##            and the rest of her brood sunk in the mound on her back, their heads and hands up out of it (see tar_mother()).

const KEYS := ["gmatron", "gchoir", "gbasalt", "gwatch", "gtar", "aweaver", "gharrow", "uunseen", "ggaunt", "ddraugr", "hnykur", "hwild", "kkulsh", "esack", "swyrm", "seel", "slamp", "sbell"]


static func has(k: String) -> bool:
	return k in KEYS


static func data(k: String) -> Dictionary:
	match k:
		"aweaver": return weaver()
		"gharrow": return harrow()
		"uunseen": return unseen()
		"ggaunt": return gaunt()
		"ddraugr": return draugr()
		"hnykur", "hwild": return horse(k)
		"kkulsh": return kulshedra()
		"esack": return sack()
		"gmatron": return matron()
		"gchoir": return sand_choir()
		"gbasalt": return basalt_idol()
		"gwatch": return watcher()
		"gtar": return tar_mother()
		"swyrm", "seel", "slamp", "sbell": return sea(k)
	return {}


static func pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	match str(d.key):
		"aweaver": return weaver_pose(ph_, g, rot, add)
		"gharrow": return harrow_pose(ph_, g, rot, add)
		"uunseen": return unseen_pose(ph_, g, rot, add)
		"ggaunt": return gaunt_pose(ph_, g, rot, add)
		"ddraugr": return draugr_pose(ph_, g, rot, add, hands)
		"hnykur", "hwild": return horse_pose(d, ph_, g, rot, add)
		"kkulsh": return kulsh_pose(ph_, g, rot, add)
		"esack": return sack_pose(ph_, g, rot, add)
		"gmatron": return matron_pose(ph_, g, rot, add)
		"gchoir": return sand_choir_pose(ph_, g, rot, add)
		"gbasalt": return basalt_idol_pose(ph_, g, rot, add, hands)
		"gwatch": return watcher_pose(ph_, g, rot, add)
		"gtar": return tar_mother_pose(ph_, g, rot, add)
		"swyrm", "seel", "slamp", "sbell": return sea_pose(d, ph_, g, rot, add)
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


## The Draugr (shipped: "A dead man of the north who would not lie in his mound. Heavy and slow. Burn him"): a
## barrow's warrior risen, broad and swollen, his skin gone the grave's blue, his mail rusted to his chest and a
## cloak of rotted wool with a fur collar on his shoulders. An iron helm with a nose-guard, a long matted beard
## white with rime, and two pale sea-green lights for eyes (the Grey Sea isles' warning hue). His mound's gold is
## still on him: rings on his arms, a brooch at his throat. A split round shield slung on his back, an old broad
## sword in his right hand. His left leg was broken in the mound and never knit: he heaves his weight onto the
## right and drags the left after it, the foot turned out and scraping. To strike he lifts the sword over his
## head in both hands, holds it there, and brings it down like an axe on a log, then wrenches it free.
static func draugr() -> Dictionary:
	var W := 1.3   # his girth: broad, and swollen with it
	var B := [["body", "", Vector3(0, .98, 0)], ["pelvis", "body", Vector3(0, .98, 0)], ["spine", "pelvis", Vector3(0, 1.16, -.01)],
		["chest", "spine", Vector3(0, 1.36, 0)], ["neck", "chest", Vector3(0, 1.54, .02)], ["head", "neck", Vector3(0, 1.62, .05)],
		["jaw", "head", Vector3(0, 1.57, .09)], ["gun", "chest", SculptFolk.GRIP]]
	var C := []
	var S := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var tcap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:   # the trunk, broad
		C.append([b, a * Vector3(W, 1, W), e * Vector3(W, 1, W), r1 * W, r2 * W, m, rigid])
	var slab := func(b: String, a: Vector3, e: Vector3, side: Vector3, w: float, t: float, taper: float, m: int) -> void:
		S.append([b, a, e, side, w, t, taper, m])
	# the trunk: a swollen belly and a deep chest under the mail
	tcap.call("pelvis", Vector3(-.05, .95, 0), Vector3(.05, .95, 0), .12, .12, 6)
	tcap.call("spine", Vector3(0, 1.08, .02), Vector3(0, 1.2, .03), .135, .13, 6)   # the belly, bloated
	tcap.call("chest", Vector3(-.04, 1.3, .0), Vector3(.04, 1.3, .0), .14, .14, 6)
	tcap.call("chest", Vector3(-.15, 1.44, -.01), Vector3(.15, 1.44, -.01), .08, .08, 6)   # the shoulders, hunched up
	# the mail's hem, uneven, rusted through in places; rings showing at the edge
	for i in 9:
		var ang := -PI + i * TAU / 9.0
		var p := Vector3(sin(ang) * .13, .86 - .03 * fposmod(i * .37, 1.0), cos(ang) * .11)
		tcap.call("pelvis", Vector3(p.x * .9, .95, p.z * .9), p, .045, .035, 6)
	for i in 6:   # the rings of its links, standing proud across the chest and belly
		for j in 3:
			var x := -.1 + i * .04
			tcap.call("chest" if j < 1 else "spine", Vector3(x, 1.34 - j * .1, .15 - absf(x) * .25), Vector3(x + .015, 1.34 - j * .1, .15 - absf(x) * .25), .008, .008, 6, true)
	# where the mail has rotted away: blue skin and the ribs under it, on his left side
	cap.call("chest", Vector3(-.17, 1.28, .08), Vector3(-.15, 1.18, .1), .05, .045, 0)
	for i in 3:
		cap.call("chest", Vector3(-.13, 1.3 - i * .04, .14), Vector3(-.2, 1.29 - i * .04, .09), .011, .01, 1)
	# a belt of black leather, a gold buckle; a knife's empty sheath
	tcap.call("pelvis", Vector3(0, .98, 0), Vector3(0, 1.02, 0), .14, .14, 10)
	cap.call("pelvis", Vector3(0, 1.0, .19), Vector3(0, 1.0, .2), .03, .03, 8, true)
	cap.call("pelvis", Vector3(-.17, .98, .08), Vector3(-.18, .8, .1), .025, .018, 10)
	# the cloak: rotted wool from the shoulders to the calves behind, torn to strips; a fur collar over it
	for i in 5:   # broad strips, hanging flat
		var x := -.2 + i * .1
		var hem := .3 + .2 * fposmod(i * .53, 1.0)
		var top := Vector3(x, 1.47, -.16 - .04 * (1.0 - absf(x) * 3.0))
		var bot := Vector3(x * 1.3, hem, -.26 - .05 * fposmod(i * .71, 1.0))
		slab.call("chest", top, top.lerp(bot, .4), Vector3(1, 0, 0), .13, .02, .95, 9)
		slab.call("spine" if i % 2 else "pelvis", top.lerp(bot, .38), bot, Vector3(1, 0, -.15 * signf(x)), .12, .016, .6 - .2 * fposmod(i * .37, 1.0), 9)
	for i in 9:
		var ang := -1.4 + i * .35
		var p := Vector3(sin(ang) * .22, 1.52, cos(ang) * .1 - .03)
		cap.call("chest", p, p + Vector3(0, .02, -.02), .06, .05, 9)   # a wool collar, bunched
	cap.call("chest", Vector3(-.1, 1.47, .13), Vector3(-.1, 1.47, .14), .03, .03, 8, true)   # the brooch, gold
	cap.call("chest", Vector3(-.1, 1.47, .15), Vector3(-.1, 1.47, .15), .012, .012, 3, true)   # a stone in it, lit as his eyes
	# the shield slung on his back: round, split, its boss rusted, the rim's iron hanging loose
	for i in 4:   # its boards, cut to the round
		var x := -.1875 + i * .125
		var hh := sqrt(maxf(.0, .25 * .25 - pow(absf(x) + .03, 2.0))) + .02
		var lean := -.29 - .012 * fposmod(i * .7, 1.0)
		slab.call("chest", Vector3(x, 1.32 - hh, lean), Vector3(x, 1.32 + hh * (.75 if i == 1 else 1.0), lean), Vector3(1, 0, 0), .118, .025, 1.0, 5)
	cap.call("chest", Vector3(0, 1.32, -.32), Vector3(0, 1.32, -.34), .07, .05, 6, true)   # the boss
	for i in 10:
		if i == 3:
			continue   # where the rim is gone
		var a0 := i * TAU / 10.0
		var a1 := (i + 1) * TAU / 10.0
		cap.call("chest", Vector3(.25 * cos(a0), 1.32 + .25 * sin(a0), -.3), Vector3(.25 * cos(a1), 1.32 + .25 * sin(a1), -.3), .014, .014, 6, true)
	cap.call("chest", Vector3(.05, 1.4, -.31), Vector3(-.08, 1.08, -.3), .008, .008, 2, true)   # the split, black
	cap.call("chest", Vector3(.2, 1.5, -.12), Vector3(-.18, 1.1, -.26), .014, .014, 10)   # its strap across his back
	# the neck, thick; the head: swollen, the helm down to the brows, a nose-guard, a beard of rime
	cap.call("neck", Vector3(0, 1.48, .0), Vector3(0, 1.58, .04), .075, .07, 0)
	cap.call("head", Vector3(0, 1.64, .05), Vector3(0, 1.64, .08), .1, .1, 0)
	cap.call("head", Vector3(0, 1.69, .04), Vector3(0, 1.7, .06), .11, .105, 6, true)   # the helm, rusted
	cap.call("head", Vector3(-.105, 1.665, .06), Vector3(.105, 1.665, .06), .022, .022, 6, true)   # its brow band
	cap.call("head", Vector3(0, 1.68, .155), Vector3(0, 1.59, .17), .014, .01, 6, true)   # the nose-guard
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .04, 1.63, .14), Vector3(s * .04, 1.63, .14), .026, .026, 2, true)   # sockets, sunk
		cap.call("head", Vector3(s * .04, 1.63, .156), Vector3(s * .04, 1.63, .156), .012, .012, 3, true)   # the lights in them
		cap.call("head", Vector3(s * .075, 1.6, .11), Vector3(s * .06, 1.58, .13), .03, .026, 0)   # swollen cheeks
		cap.call("head", Vector3(s * .095, 1.65, .02), Vector3(s * .1, 1.6, .0), .02, .015, 6, true)   # the helm's cheek-flaps
	cap.call("jaw", Vector3(0, 1.56, .1), Vector3(0, 1.53, .14), .055, .045, 0)
	cap.call("jaw", Vector3(0, 1.54, .13), Vector3(0, 1.45, .16), .05, .03, 1)   # the beard, matted, white with rime
	for t in 7:   # and its strands, twisted to the chest
		var x := -.045 + t * .015
		var l := .15 + .12 * fposmod(t * .61, 1.0)
		cap.call("jaw", Vector3(x, 1.5, .15), Vector3(x * 1.4, 1.5 - l, .18 + .02 * fposmod(t * .3, 1.0)), .013, .004, 1)
	for t in 4:
		cap.call("jaw", Vector3(-.03 + t * .02, 1.545, .165), Vector3(-.03 + t * .02, 1.53, .168), .005, .003, 7, true)   # broken teeth
	# the legs: heavy, wrapped to the knee in rotted leather; the left one bent wrong and dragged
	var legs := []
	var arms := []
	for s in [-1.0, 1.0]:
		var L := "L" if s < 0 else "R"
		var hip := Vector3(s * .12, .94, 0)
		var knee := Vector3(s * .13, .5, .04)
		var ankle := Vector3(s * .13, .1, -.02)
		var toe := Vector3(s * (.13 + (.05 if s < 0 else 0.0)), .02, .16)   # (the left foot turned out)
		B.append(["thigh" + L, "pelvis", hip])
		B.append(["shin" + L, "thigh" + L, knee])
		B.append(["foot" + L, "shin" + L, ankle])
		cap.call("thigh" + L, hip, knee, .09, .07, 9)
		cap.call("shin" + L, knee, knee, .065, .065, 0)
		cap.call("shin" + L, knee, ankle, .065, .05, 10)
		for i in 4:   # the wrappings, bound round
			var y := .44 - i * .09
			cap.call("shin" + L, Vector3(s * .13, y, .03), Vector3(s * .13, y - .03, .03), .07 - i * .004, .07 - i * .004, 4, true)
		cap.call("foot" + L, ankle, ankle + Vector3(0, -.04, .06), .055, .05, 10)
		cap.call("foot" + L, ankle + Vector3(0, -.05, .04), toe + Vector3(0, .01, 0), .05, .04, 10)
		legs.append({"chain": ["thigh" + L, "shin" + L, "foot" + L], "home": Vector2(toe.x, toe.z - .03), "up": ankle - toe,
			"pole": Vector3(s * .25 if s < 0 else 0.0, 0, 1), "lift": .02 if s < 0 else .16, "end": toe})
		# the arms: thick as a man's thigh; gold rings above the elbow, the hands swollen and blue
		var sh := Vector3(s * .25, 1.44, -.01)
		var el := Vector3(s * .3, 1.12, -.04)
		var wr := Vector3(s * .32, .84, 0)
		var tip := Vector3(s * .325, .72, .03)
		B.append(["arm" + L, "chest", sh])
		B.append(["fore" + L, "arm" + L, el])
		B.append(["hand" + L, "fore" + L, wr])
		cap.call("arm" + L, sh, sh, .085, .085, 6)   # the mail over the shoulder
		cap.call("arm" + L, sh, el, .07, .06, 6 if s > 0 else 0)   # (the left sleeve rotted away)
		for i in 2:
			var y := el.y + .08 + i * .045
			cap.call("arm" + L, Vector3(el.x, y, el.z), Vector3(el.x, y + .02, el.z), .068, .068, 8, true)   # arm rings
		cap.call("fore" + L, el, el, .058, .058, 0)
		cap.call("fore" + L, el, wr, .055, .045, 0)
		cap.call("fore" + L, el.lerp(wr, .5), wr, .052, .05, 10)   # a leather bracer
		var palm := wr.lerp(tip, .4)
		cap.call("hand" + L, wr, palm, .045, .042, 0)
		for d in [-1.5, -.5, .5, 1.5]:
			var f0 := palm + Vector3(d * .02 * s, 0, 0)
			var f1 := tip + Vector3(d * .022 * s, -.01, .02)
			cap.call("hand" + L, f0, f1, .016, .013, 0)
			cap.call("hand" + L, f1, f1 + (f1 - f0).normalized() * .025, .011, .005, 7, true)   # black nails
		arms.append({"chain": ["arm" + L, "fore" + L, "hand" + L], "end": tip})
	# the sword: an old broad blade, notched, its grip bound in rotted leather (made about where it is held)
	var G := SculptFolk.GRIP
	slab.call("gun", G + Vector3(0, 0, -.13), G + Vector3(0, 0, .04), Vector3(1, 0, 0), .035, .035, 1.0, 10)   # the grip
	cap.call("gun", G + Vector3(0, 0, -.16), G + Vector3(0, 0, -.14), .035, .03, 8, true)   # the pommel, gold gone dull
	slab.call("gun", G + Vector3(-.11, 0, .05), G + Vector3(.11, 0, .05), Vector3(0, 0, 1), .035, .03, 1.0, 6)   # the cross
	slab.call("gun", G + Vector3(0, 0, .07), G + Vector3(0, 0, .78), Vector3(1, 0, 0), .062, .012, .8, 6)   # the blade
	slab.call("gun", G + Vector3(0, 0, .78), G + Vector3(0, 0, .86), Vector3(1, 0, 0), .05, .01, .2, 6)   # its point
	cap.call("gun", G + Vector3(0, 0, .1), G + Vector3(0, 0, .66), .006, .004, 2, true)   # the fuller, black
	for z in [.25, .45, .6]:
		cap.call("gun", G + Vector3(.031, 0, z), G + Vector3(.038, 0, z + .03), .012, .012, 2, true)   # notches
	return {"key": "ddraugr", "warn": Color("3fc4b0"), "hide": Color(1.9, 2.25, 2.6), "cloth": Color(.62, .66, .7), "dye_from": 0.0,
		"size": 1.18, "grain": 1.2, "cell": .016, "k": .03, "sigma": .022, "bones": B, "caps": C, "slabs": S, "legs": legs, "arms": arms,
		"muzzle": Vector3.ZERO, "weapon": "sword", "tall": 1.75, "heat": 0.0,
		"run_at": 2.2, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 4.0, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.0, "f": .55, "duty": .7, "off": [0, .58]},
			"run": {"v": 2.6, "f": .95, "duty": .55, "off": [0, .58]},
			"strike": {"v": 0.0, "f": 1.0 / 1.4, "duty": 1.0, "off": [0, 0]}}}


## He heaves onto his good right leg and drags the left after, the sword hanging from his fist, its point low.
static func draugr_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	var a := ph_ * TAU
	var sm := SculptForm._sm
	var at := SculptFolk._at
	var sw := sin(a)
	var gun := Transform3D()
	match g:
		"stand":
			add["body"] = Vector3(0, -.03 + .01 * sin(a * 2.0), 0)
			rot["body"] = Vector3(0, 0, -.05)   # his weight on the right
			rot["spine"] = Vector3(.12, 0, .03)
			rot["chest"] = Vector3(.05 + .02 * sin(a * 2.0), 0, 0)   # a slow heave, as if he still breathed
			rot["neck"] = Vector3(-.1, 0, 0)
			rot["head"] = Vector3(.15, .25 * sin(a), .06)
			rot["jaw"] = Vector3(.12, 0, 0)
			gun = at.call(Vector3(.32, .82, .12), Vector3(.9, .1, .05))   # hanging from his fist, the point down by his foot
			hands.append([0, Vector3(-.33, .84, .03), Vector3(-1, 0, -.5), false])
		"walk", "run":
			var k := 1.0 if g == "walk" else 1.6
			# the right leg takes him; the left comes after as a weight. He rises onto the right and sinks onto the left.
			var heave := sin(a + .4)
			add["body"] = Vector3(0, -.04 + .04 * heave * k - (.04 if g == "run" else 0.0), 0)
			rot["body"] = Vector3(0, .1 * sw * k, -.09 * heave * k - .03)
			rot["spine"] = Vector3(.18 + .08 * (k - 1.0), -.05 * sw, .05 * heave)
			rot["chest"] = Vector3(.04, -.08 * sw * k, 0)
			rot["neck"] = Vector3(-.2, 0, 0)
			rot["head"] = Vector3(.1, .06 * sw, .05 * heave)
			rot["jaw"] = Vector3(.15 + .05 * sin(a * 2.0), 0, 0)
			gun = at.call(Vector3(.33, .86 + .03 * heave, .14 - .12 * sw * k), Vector3(.7 + .2 * sw * k, .1, 0))
			hands.append([0, Vector3(-.33, .88, .05 + .16 * sw * k), Vector3(-1, 0, -.5), false])
		"strike":
			# up over his head in both hands, held there a breath, then down like an axe into a log; wrenched free
			gun = SculptFolk._key([[0.0, Vector3(.32, .86, .14), Vector3(.7, .1, 0)], [.35, Vector3(.05, 1.95, -.05), Vector3(-2.4, 0, 0)],
				[.5, Vector3(.05, 2.0, -.08), Vector3(-2.5, 0, 0)], [.62, Vector3(.03, 1.0, .55), Vector3(.75, 0, 0)],
				[.8, Vector3(.03, .85, .55), Vector3(.95, 0, 0)], [1.0, Vector3(.32, .86, .14), Vector3(.7, .1, 0)]], ph_)
			var up: float = sm.call(0.0, .35, ph_) * (1.0 - sm.call(.5, .62, ph_))
			var down: float = sm.call(.5, .62, ph_) * (1.0 - sm.call(.8, 1.0, ph_))
			var wrench: float = sm.call(.78, .88, ph_) * (1.0 - sm.call(.88, 1.0, ph_))
			add["body"] = Vector3(0, .03 * up - .12 * down, .05 * down)
			rot["spine"] = Vector3(.12 - .3 * up + .5 * down, .15 * wrench, 0)
			rot["chest"] = Vector3(-.1 * up + .1 * down, 0, 0)
			rot["neck"] = Vector3(-.15 * up - .2 * down, 0, 0)
			rot["head"] = Vector3(.1 + .1 * up, 0, 0)
			rot["jaw"] = Vector3(.15 + .35 * up, 0, 0)
			hands.append([0, Vector3(0, 0, -.1), Vector3(-1, -.5, -.4), true])   # both hands on the grip
	hands.append([1, Vector3(0, 0, -.02), Vector3(1, -.5, -.4), true])
	add["@gun"] = gun
	return []


## Horses, on bones of their own (not the cats'): a deep barrel, a long neck carried high, a long head angled
## down to a soft muzzle, hocks behind and knees before, a mane and a tail of hair.
##   hnykur  The Nykur (shipped: "A grey horse by the water, its hooves turned backward. Its bite drags at your
##           legs"): dapple grey and soaked, black weed wound in its mane and tail and trailing from its jaw, the sea
##           isles' pale green in its eyes. Its hooves are set on backwards, so every print it leaves walks away
##           from where it went. It waits with its head low as if drinking, still as a horse carved in stone; then it
##           comes at a gallop with its neck stretched out, and to strike it rears and comes down on you with its
##           forehooves, and its long teeth go for your legs.
##   hwild   The wild horse of the steppe: a bay, dark in the mane, legs and tail, its hooves the right way round.
##           It grazes, nods its head as it walks and gallops away; cornered, it rears and strikes.
const HORSES := {
	"hnykur": {"hide": Color(.66, .68, .7), "dark": Color(.36, .38, .4), "pale": Color(.9, .91, .92), "spots": .55, "eye": Color("3fc4b0"),
		"back": true, "weed": true, "size": 1.0},
	"hwild": {"hide": Color(.56, .38, .24), "dark": Color(.16, .11, .08), "pale": Color(.72, .56, .4), "spots": 0.0, "eye": Color("1a120c"), "mane": Color(.3, .24, .2),
		"back": false, "weed": false, "size": 1.0},
}


static func horse(k: String) -> Dictionary:
	var L: Dictionary = HORSES[k]
	var back: bool = L.back
	var B := [["body", "", Vector3(0, 1.15, 0)], ["pelvis", "body", Vector3(0, 1.2, -.42)], ["spine", "body", Vector3(0, 1.2, .05)],
		["chest", "spine", Vector3(0, 1.22, .42)], ["neck", "chest", Vector3(0, 1.32, .58)], ["head", "neck", Vector3(0, 1.72, .9)],
		["jaw", "head", Vector3(0, 1.5, 1.02)], ["tail1", "pelvis", Vector3(0, 1.32, -.74)], ["tail2", "tail1", Vector3(0, 1.18, -.82)],
		["tail3", "tail2", Vector3(0, .9, -.86)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 12, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var hair := 2 if L.weed else 9   # the Nykur's mane is wet black weed; a bay's coarse black hair
	# the barrel, the chest deep before it, the quarters round behind; the withers standing over the shoulders
	cap.call("spine", Vector3(0, 1.14, -.2), Vector3(0, 1.13, .3), .33, .34)
	cap.call("body", Vector3(0, 1.0, -.05), Vector3(0, 1.02, .25), .22, .24)   # the belly's round
	cap.call("chest", Vector3(0, 1.12, .38), Vector3(0, 1.06, .56), .31, .25)
	cap.call("chest", Vector3(0, 1.38, .26), Vector3(0, 1.43, .4), .1, .09)   # the withers
	for s in [-1.0, 1.0]:
		cap.call("pelvis", Vector3(s * .11, 1.2, -.32), Vector3(s * .12, 1.18, -.6), .25, .22)   # the quarters
		cap.call("chest", Vector3(s * .14, 1.2, .5), Vector3(s * .16, .98, .5), .13, .11)   # the shoulder's muscle
	cap.call("pelvis", Vector3(0, 1.32, -.4), Vector3(0, 1.3, -.66), .12, .11)   # the croup
	# the neck: thick at its root, rising and arching to the poll; the crest along its top
	cap.call("neck", Vector3(0, 1.28, .55), Vector3(0, 1.52, .74), .22, .15)
	cap.call("neck", Vector3(0, 1.5, .73), Vector3(0, 1.7, .87), .15, .1)
	cap.call("neck", Vector3(0, 1.48, .66), Vector3(0, 1.72, .84), .09, .07)   # the crest
	# the head: a broad flat brow, the long face sloping to a soft muzzle, deep round cheeks, the nostrils wide
	cap.call("head", Vector3(0, 1.74, .9), Vector3(0, 1.7, .96), .1, .1)   # the poll and brow
	cap.call("head", Vector3(0, 1.7, .97), Vector3(0, 1.43, 1.18), .085, .06)   # the long face
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .05, 1.6, .94), Vector3(s * .045, 1.55, .99), .075, .06)   # the cheek, round
		cap.call("head", Vector3(s * .085, 1.68, 1.0), Vector3(s * .085, 1.68, 1.0), .03, .03, 2, true)   # the eye in its socket
		cap.call("head", Vector3(s * .098, 1.68, 1.012), Vector3(s * .098, 1.68, 1.012), .021, .021, 3, true)   # its light
		cap.call("head", Vector3(s * .045, 1.8, .88), Vector3(s * .05, 1.9, .86), .03, .008)   # the ears, up and pointed
		cap.call("head", Vector3(s * .035, 1.42, 1.22), Vector3(s * .035, 1.42, 1.22), .022, .022, 2, true)   # the nostrils
	cap.call("head", Vector3(0, 1.43, 1.17), Vector3(0, 1.4, 1.2), .07, .065)   # the muzzle, soft
	cap.call("jaw", Vector3(0, 1.48, 1.04), Vector3(0, 1.37, 1.15), .06, .05)   # the lower jaw and lip
	if back:
		for t in 5:   # long teeth, too many, bared at the side of the mouth
			cap.call("jaw", Vector3(-.03 + t * .015, 1.39, 1.18 - absf(t - 2.0) * .015), Vector3(-.03 + t * .015, 1.415, 1.185 - absf(t - 2.0) * .015), .007, .004, 7, true)
	# the mane: locks along the crest, falling to one side; the forelock between the ears
	for i in 8:
		var p := Vector3(0, 1.46, .64).lerp(Vector3(0, 1.74, .86), i / 7.0)
		var ln := .14 + .08 * fposmod(i * .53, 1.0) + (.08 if L.weed else 0.0)
		cap.call("neck", p + Vector3(0, .05, -.02), p + Vector3(.05, .03, -.04), .06, .05, hair)   # standing on the crest
		cap.call("neck", p + Vector3(.04, .03, -.03), p + Vector3(.13, .03 - ln, -.06), .05, .018, hair)   # and falling to the right
	cap.call("head", Vector3(0, 1.8, .9), Vector3(0, 1.66, 1.0), .03, .008, hair)
	if L.weed:
		for i in 3:   # weed trailing from its mouth, wet
			cap.call("jaw", Vector3(.04 - i * .04, 1.4, 1.15), Vector3(.06 - i * .05, 1.22 - i * .04, 1.16), .012, .004, 2)
		for i in 6:   # its ribs, showing through the wet coat
			for sg in [-1.0, 1.0]:
				var z := .3 - i * .1
				cap.call("spine", Vector3(sg * .3, 1.22 - .02 * fposmod(i * .7, 1.0), z), Vector3(sg * .31, 1.0, z + .04), .032, .02)
		for p in [Vector3(.2, 1.15, .1), Vector3(-.22, 1.0, -.25), Vector3(.18, 1.25, -.5)]:   # and clinging to its flanks
			cap.call("spine" if p.z > -.3 else "pelvis", p, p + Vector3(signf(p.x) * .03, -.18, -.04), .018, .006, 2)
	# the tail: a short dock, then the hair, long, to the hocks
	cap.call("tail1", Vector3(0, 1.33, -.7), Vector3(0, 1.2, -.8), .06, .045)
	for t in 5:
		var x := (t - 2.0) * .02
		cap.call("tail2", Vector3(x, 1.2, -.8), Vector3(x * 1.5, .92, -.85), .05, .045, hair)
		cap.call("tail3", Vector3(x * 1.5, .92, -.85), Vector3(x * 2.5, .5 - .08 * fposmod(t * .6, 1.0), -.86), .045, .015, hair)
	# the legs: long cannons, hocks behind, knees before; hooves (the Nykur's set on backwards)
	var legs := []
	var hz := -1.0 if back else 1.0   # which way the hoof's toe points
	for s in [-1.0, 1.0]:
		var Sd := "L" if s < 0 else "R"
		var hip := Vector3(s * .15, 1.18, -.48)
		var stifle := Vector3(s * .2, .86, -.3)
		var hock := Vector3(s * .16, .52, -.62)
		var htoe := Vector3(s * .16, .02, -.56 + hz * .06)
		B.append(["thigh" + Sd, "pelvis", hip])
		B.append(["shin" + Sd, "thigh" + Sd, stifle])
		B.append(["meta" + Sd, "shin" + Sd, hock])
		cap.call("thigh" + Sd, hip, stifle, .19, .13)
		cap.call("shin" + Sd, stifle, hock, .12, .065)   # the gaskin, down to the hock
		cap.call("shin" + Sd, hock + Vector3(0, .02, -.02), hock + Vector3(0, .02, -.02), .055, .055)   # the hock's point
		var fet := Vector3(s * .16, .12, -.58)
		cap.call("meta" + Sd, hock, fet, .052, .046)   # the cannon
		cap.call("meta" + Sd, fet, fet, .048, .048)   # the fetlock
		cap.call("meta" + Sd, fet, fet + Vector3(0, -.06, hz * .04), .038, .036)   # the pastern
		cap.call("meta" + Sd, fet + Vector3(0, -.06, hz * .04), Vector3(fet.x, .012, fet.z + hz * .08), .055, .062, 10, true)   # the hoof
		cap.call("meta" + Sd, fet + Vector3(0, .02, -hz * .03), fet + Vector3(0, -.06, -hz * .05), .04, .02, hair)   # feathers at the fetlock
		legs.append({"chain": ["thigh" + Sd, "shin" + Sd, "meta" + Sd], "home": Vector2(htoe.x, htoe.z), "up": hock - htoe,
			"pole": Vector3(0, 0, 1), "lift": .2, "end": htoe})
		var sh := Vector3(s * .16, 1.22, .55)
		var el := Vector3(s * .19, .88, .42)
		var kn := Vector3(s * .16, .5, .5)
		var ftoe := Vector3(s * .16, .02, .54 + hz * .06)
		B.append(["arm" + Sd, "chest", sh])
		B.append(["fore" + Sd, "arm" + Sd, el])
		B.append(["hand" + Sd, "fore" + Sd, kn])
		cap.call("arm" + Sd, sh, el, .14, .1)
		cap.call("fore" + Sd, el, kn, .095, .058)   # the forearm
		cap.call("fore" + Sd, kn, kn, .05, .05)   # the knee
		var ff := Vector3(s * .16, .12, .5)
		cap.call("hand" + Sd, kn, ff, .05, .044)
		cap.call("hand" + Sd, ff, ff, .046, .046)
		cap.call("hand" + Sd, ff, ff + Vector3(0, -.06, hz * .04), .036, .034)
		cap.call("hand" + Sd, ff + Vector3(0, -.06, hz * .04), Vector3(ff.x, .012, ff.z + hz * .08), .055, .062, 10, true)
		cap.call("hand" + Sd, ff + Vector3(0, .02, -hz * .03), ff + Vector3(0, -.06, -hz * .05), .04, .02, hair)
		legs.append({"chain": ["arm" + Sd, "fore" + Sd, "hand" + Sd], "home": Vector2(ftoe.x, ftoe.z), "up": kn - ftoe,
			"pole": Vector3(0, -.2, -1), "lift": .22, "end": ftoe})
	return {"key": k, "graze": not back, "warn": L.eye, "hide": L.hide, "cloth": L.get("mane", Color(1, 1, 1)), "fur": {"dark": L.dark, "pale": L.pale, "spots": L.spots, "rings": 0.0, "tail_z": -.8},
		"size": L.size, "grain": .9, "cell": .02, "k": .038, "sigma": .028, "bones": B, "caps": C, "legs": legs,
		"tall": 1.9, "run_at": 3.6 if back else 4.5,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 4.0, "duty": .6, "off": [0, .5, .25, .75]},
			"walk": {"v": 1.7, "f": .85, "duty": .65, "off": [0, .25, .5, .75]},   # four beats: hind, fore, hind, fore
			"run": {"v": 9.0, "f": 1.7, "duty": .38, "off": [0, .12, .5, .62]},   # the gallop
			"strike": {"v": 0.0, "f": 1.0 / 1.2, "duty": 1.0, "off": [0, 0, 0, 0]}}}


## The horse's head nods with each step and pumps at the gallop; the tail swings. The Nykur stands with its head
## down as if drinking, and does not move; to strike it rears and comes down with its forehooves, teeth bared.
static func horse_pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var sm := SculptForm._sm
	var back: bool = d.key == "hnykur"
	var feet := []
	match g:
		"stand" when back:
			# head down to the water, still as a carving; only the water running off it, and its ears
			add["chest"] = Vector3(0, .004 * sin(a * 2.0), 0)
			rot["neck"] = Vector3(.95, 0, 0)
			rot["head"] = Vector3(.25 + .03 * sin(a * 9.0) * sm.call(.6, .65, ph_) * (1.0 - sm.call(.65, .7, ph_)), 0, 0)
			rot["jaw"] = Vector3(.05, 0, 0)
		"stand" when d.get("graze", false):
			var dn: float = sm.call(.05, .2, ph_) * (1.0 - sm.call(.55, .7, ph_))
			add["chest"] = Vector3(0, .006 * sin(a * 2.0) - .03 * dn, 0)
			rot["neck"] = Vector3(.15 + 1.05 * dn, .2 * sin(a) * (1.0 - dn), 0)
			rot["head"] = Vector3(.3 * dn, .1 * sin(a + .6) * (1.0 - dn), 0)
			rot["jaw"] = Vector3(.04 + .05 * sin(a * 12.0) * dn, 0, .04 * sin(a * 6.0) * dn)   # cropping the grass
		"walk":
			add["body"] = Vector3(0, -.015 * cos(a * 4.0) - .01, 0)
			rot["body"] = Vector3(0, 0, .02 * sin(a))
			rot["chest"] = Vector3(0, .05 * sin(a), 0)
			rot["pelvis"] = Vector3(0, -.05 * sin(a), 0)
			rot["neck"] = Vector3(.12 + .08 * sin(a * 2.0), .04 * sin(a), 0)   # the nod with each step
			rot["head"] = Vector3(-.05 * sin(a * 2.0), 0, 0)
		"run":
			# the gallop: the back gathering and stretching, the neck pumping out and down with each stride
			var fl := sin(a + .4)
			add["body"] = Vector3(0, .06 * sin(a + 1.0) - .03, 0)
			rot["spine"] = Vector3(.08 * fl, 0, 0)
			rot["chest"] = Vector3(-.06 * fl, 0, 0)
			rot["pelvis"] = Vector3(-.1 * fl, 0, 0)
			rot["neck"] = Vector3((.5 if back else .35) + .18 * fl, 0, 0)   # (the Nykur's stretched out low before it)
			rot["head"] = Vector3(-.2 - .1 * fl, 0, 0)
			rot["jaw"] = Vector3(.25 if back else .03, 0, 0)
		"strike":
			# it rears, its forehooves striking the air, and comes down with them; the Nykur's teeth go for the legs
			var up: float = sm.call(0.0, .35, ph_) * (1.0 - sm.call(.5, .65, ph_))
			var bite: float = sm.call(.6, .72, ph_) * (1.0 - sm.call(.85, 1.0, ph_)) * (1.0 if back else 0.0)
			rot["body"] = Vector3(-.75 * up + .12 * bite, 0, 0)
			add["body"] = Vector3(0, .32 * up - .05 * bite, -.15 * up + .15 * bite)
			rot["neck"] = Vector3(-.3 * up + .9 * bite, 0, 0)
			rot["head"] = Vector3(.2 * up + .2 * bite, 0, 0)
			rot["jaw"] = Vector3(.05 + .3 * up + .45 * bite, 0, 0)
			var paw := sin(ph_ * TAU * 3.0)
			var lf := up * (.75 + .12 * paw)
			var lr := up * (.75 - .12 * paw)
			feet = [[0, 0], [-.2 * up + .1 * paw * up, lf], [0, 0], [-.2 * up - .1 * paw * up, lr]]
	var sway := .08 if g == "run" else (.35 if g == "stand" and not back else .15)
	var lift := (.5 if g == "run" else (.15 if g == "walk" else 0.0))
	for t in 3:
		var tn: String = ["tail1", "tail2", "tail3"][t]
		rot[tn] = Vector3(-lift * (1.0 if t == 0 else .3) + .04 * sin(a * 2.0 - t), sway * sin(a * (3.0 if g == "stand" else 1.0) - t * .9), 0)
	return feet


## The Kulshedra (shipped: "The she-dragon of the south. She breathes fire in a fan. Get behind stone"): six
## limbs, four to walk on and two to fly. Long and low like a lizard, her legs splayed out to the sides, a neck as
## long as her body, a tail longer, all of it plated in charred scale with the sea isles' green burning in the
## seams. A coarse black mane of hair down her neck (the old tales make her hairy), horns swept back over it, a
## long jaw of teeth, a ridge of plates down her spine, cream belly bands. Great leather wings folded down her
## flanks. She stalks with her head low and level while her body swings side to side over her legs, the tail
## swinging after; she crosses open ground in a long low glide, wings spread; to strike she draws her neck back
## high, wings mantled over her, and sweeps her head across before her: the fire's fan.
static func kulshedra() -> Dictionary:
	var B := [["body", "", Vector3(0, .74, 0)], ["pelvis", "body", Vector3(0, .72, -.42)], ["spine", "body", Vector3(0, .76, .05)],
		["chest", "spine", Vector3(0, .8, .42)], ["neck", "chest", Vector3(0, .86, .68)], ["neck2", "neck", Vector3(0, 1.0, .98)],
		["head", "neck2", Vector3(0, 1.1, 1.3)], ["jaw", "head", Vector3(0, 1.06, 1.36)],
		["tail1", "pelvis", Vector3(0, .7, -.72)], ["tail2", "tail1", Vector3(0, .6, -1.15)], ["tail3", "tail2", Vector3(0, .45, -1.6)],
		["tail4", "tail3", Vector3(0, .3, -2.05)]]
	var C := []
	var S := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var slab := func(b: String, a: Vector3, e: Vector3, side: Vector3, w: float, t: float, taper: float, m: int) -> void:
		S.append([b, a, e, side, w, t, taper, m])
	# the trunk: long, deep at the chest, the belly hung low between the legs
	cap.call("spine", Vector3(0, .74, -.25), Vector3(0, .78, .3), .27, .29)
	cap.call("chest", Vector3(0, .8, .3), Vector3(0, .82, .6), .27, .2)
	cap.call("pelvis", Vector3(0, .72, -.25), Vector3(0, .7, -.65), .26, .17)
	for s in [-1.0, 1.0]:
		cap.call("chest", Vector3(s * .17, .8, .45), Vector3(s * .24, .72, .45), .14, .12)   # the shoulders' bulk
		cap.call("pelvis", Vector3(s * .16, .74, -.45), Vector3(s * .22, .68, -.45), .15, .12)   # the haunches
	for i in 9:   # the belly's bands, pale
		var z := .55 - i * .13
		cap.call("chest" if z > .3 else ("spine" if z > -.25 else "pelvis"), Vector3(-.12, .6 - absf(z) * .04, z), Vector3(.12, .6 - absf(z) * .04, z), .05, .05, 1)
	# the ridge of plates down her back, tall over the shoulders and falling away down the tail
	var ridge := [[Vector3(0, 1.04, .45), .16], [Vector3(0, 1.04, .28), .18], [Vector3(0, 1.03, .1), .17], [Vector3(0, 1.02, -.08), .16],
		[Vector3(0, 1.0, -.26), .14], [Vector3(0, .97, -.44), .13], [Vector3(0, .92, -.6), .11]]
	for r in ridge:
		var p: Vector3 = r[0]
		var h: float = r[1]
		var bn := "chest" if p.z > .3 else ("spine" if p.z > -.25 else "pelvis")
		slab.call(bn, p - Vector3(0, .1, 0), p + Vector3(0, h * .6, -.06), Vector3(0, 0, 1), .14, .025, .15, 1)
	# the neck: long, rising in a curve, plated beneath; the mane, coarse black hair, down its top
	cap.call("neck", Vector3(0, .84, .62), Vector3(0, .98, .98), .16, .12)
	cap.call("neck2", Vector3(0, .98, .96), Vector3(0, 1.08, 1.28), .12, .1)
	for i in 6:
		var p := Vector3(0, .88, .66).lerp(Vector3(0, 1.08, 1.24), i / 5.0)
		cap.call("neck" if i < 3 else "neck2", p + Vector3(0, -.12, .02), p + Vector3(0, -.12, .06), .06, .06, 1)   # throat plates
		for s in [-1.0, 1.0]:
			cap.call("neck" if i < 3 else "neck2", p + Vector3(s * .03, .1, 0), p + Vector3(s * .12, .02 - .05 * fposmod(i * .7, 1.0), -.12), .045, .012, 9)   # the mane
	# the head: long and wedge-shaped, a heavy brow, horns swept back, nostrils smoking, a jaw of teeth
	cap.call("head", Vector3(0, 1.12, 1.26), Vector3(0, 1.08, 1.56), .1, .06)
	cap.call("head", Vector3(0, 1.16, 1.3), Vector3(0, 1.14, 1.4), .09, .07)   # the brow
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .06, 1.17, 1.38), Vector3(s * .06, 1.17, 1.38), .03, .03, 2, true)   # the eyes, deep set
		cap.call("head", Vector3(s * .072, 1.17, 1.39), Vector3(s * .072, 1.17, 1.39), .018, .018, 3, true)
		cap.call("head", Vector3(s * .06, 1.2, 1.32), Vector3(s * .16, 1.3, 1.08), .035, .01, 1)   # horns, swept back
		cap.call("head", Vector3(s * .16, 1.3, 1.08), Vector3(s * .19, 1.26, .94), .012, .004, 1)
		cap.call("head", Vector3(s * .08, 1.12, 1.3), Vector3(s * .14, 1.1, 1.18), .022, .006, 1)   # lesser horns at the jaw's hinge
		cap.call("head", Vector3(s * .03, 1.1, 1.58), Vector3(s * .03, 1.1, 1.58), .016, .016, 3, true)   # nostrils, the fire in them
		for t in 6:   # teeth, upper
			var z := 1.34 + t * .04
			cap.call("head", Vector3(s * (.055 - t * .005), 1.04, z), Vector3(s * (.055 - t * .005), 1.0, z + .005), .008, .002, 7, true)
	cap.call("jaw", Vector3(0, 1.03, 1.32), Vector3(0, 1.0, 1.56), .07, .045)
	for s in [-1.0, 1.0]:
		for t in 5:
			var z := 1.36 + t * .04
			cap.call("jaw", Vector3(s * (.045 - t * .004), 1.03, z), Vector3(s * (.045 - t * .004), 1.07, z + .005), .007, .002, 7, true)
	# the tail: long, tapering, spines along it, a spade at its end
	cap.call("tail1", Vector3(0, .7, -.68), Vector3(0, .6, -1.15), .15, .11)
	cap.call("tail2", Vector3(0, .6, -1.15), Vector3(0, .45, -1.6), .11, .075)
	cap.call("tail3", Vector3(0, .45, -1.6), Vector3(0, .3, -2.05), .075, .045)
	cap.call("tail4", Vector3(0, .3, -2.05), Vector3(0, .22, -2.4), .045, .02)
	slab.call("tail4", Vector3(0, .24, -2.3), Vector3(0, .2, -2.6), Vector3(1, 0, 0), .2, .02, .1, 1)   # the spade
	for i in 8:
		var z := -.8 - i * .2
		var y := .7 - (z + .8) * -.27 + .1
		var tb := "tail1" if z > -1.15 else ("tail2" if z > -1.6 else "tail3")
		slab.call(tb, Vector3(0, y - .06, z), Vector3(0, y + .07 - i * .006, z - .05), Vector3(0, 0, 1), .08 - i * .005, .02, .1, 1)
	# four legs splayed to the sides as a lizard's, thick, scaled, ending in clawed feet
	var legs := []
	for s in [-1.0, 1.0]:
		var Sd := "L" if s < 0 else "R"
		for fr in [false, true]:
			var nm: Array = ["arm" + Sd, "fore" + Sd, "hand" + Sd] if fr else ["thigh" + Sd, "shin" + Sd, "foot" + Sd]
			var z0 := .45 if fr else -.45
			var root := Vector3(s * .2, .74, z0)
			var knee := Vector3(s * .62, .72, z0 + (-.1 if fr else .08))
			var ank := Vector3(s * .66, .14, z0 + (.08 if fr else -.06))
			var toe := Vector3(s * .68, .02, z0 + (.2 if fr else .08))
			B.append([nm[0], "chest" if fr else "pelvis", root])
			B.append([nm[1], nm[0], knee])
			B.append([nm[2], nm[1], ank])
			cap.call(nm[0], root, knee, .16 if not fr else .14, .1)
			cap.call(nm[1], knee, knee, .09, .09)
			cap.call(nm[1], knee, ank, .095, .065)
			cap.call(nm[2], ank, ank + Vector3(0, -.06, .06), .07, .06)
			for t in 4:   # the toes, splayed, each a hooked claw
				var d := (t - 1.5) * .045
				var tp := toe + Vector3(s * d, 0, .06 + .03 * (1.5 - absf(t - 1.5)))
				cap.call(nm[2], ank + Vector3(s * d * .5, -.08, .07), tp, .03, .022)
				cap.call(nm[2], tp, tp + Vector3(s * d * .3, -.01, .07), .02, .004, 7, true)
			legs.append({"chain": nm, "home": Vector2(toe.x, toe.z), "up": ank - toe, "pole": Vector3(s, .6, 0), "lift": .18, "end": toe})
		# the wings: from the top of the shoulders, three bones and a fan of fingers with leather between; laid
		# out here spread (the glide), folded down her flanks by the pose
		var w0 := Vector3(s * .16, 1.0, .38)
		var w1 := Vector3(s * .7, 1.2, .3)
		var w2 := Vector3(s * 1.35, 1.18, .05)
		B.append(["wing1" + Sd, "chest", w0])
		B.append(["wing2" + Sd, "wing1" + Sd, w1])
		B.append(["wing3" + Sd, "wing2" + Sd, w2])
		cap.call("wing1" + Sd, w0, w1, .07, .045)
		cap.call("wing2" + Sd, w1, w2, .045, .03)
		cap.call("wing2" + Sd, w1, w1, .05, .05)
		cap.call("wing3" + Sd, w2, w2 + Vector3(s * .05, .06, .06), .025, .006, 7, true)   # the thumb's claw
		var fingers := [Vector3(s * 2.1, 1.12, -.1), Vector3(s * 1.95, 1.08, -.5), Vector3(s * 1.6, 1.0, -.85), Vector3(s * 1.15, .94, -.95)]
		for fi in fingers.size():
			var tip: Vector3 = fingers[fi]
			cap.call("wing3" + Sd, w2, tip, .025, .008)
			if fi + 1 < fingers.size():
				# the leather between this finger and the next: a sheet from the wrist out to them, as wide there
				var nxt: Vector3 = fingers[fi + 1]
				var trail := (tip + nxt) * .5 + Vector3(0, 0, .03 * (1.0 - fi))   # (its edge a little slack)
				slab.call("wing3" + Sd, trail, w2, (nxt - tip).normalized(), tip.distance_to(nxt) * 1.04, .012, .03, 10)
		# and from the arm, forearm and last finger back to her flank
		var fl := Vector3(s * .62, .96, -.6)
		slab.call("wing3" + Sd, (fingers[3] + fl) * .5, w2, (fl - fingers[3]).normalized(), fingers[3].distance_to(fl) * 1.02, .012, .03, 10)
		slab.call("wing2" + Sd, w1.lerp(w2, .5), fl, (w2 - w1).normalized(), w1.distance_to(w2) * 1.02, .012, .3, 10)
		slab.call("wing1" + Sd, w0.lerp(w1, .5), Vector3(s * .3, .94, -.42), (w1 - w0).normalized(), w0.distance_to(w1), .012, .3, 10)
	return {"key": "kkulsh", "warn": Color("3fc4b0"), "hide": Color(1.05, .78, .62), "cloth": Color(.22, .2, .19), "grain": .7, "cell": .022, "k": .04, "sigma": .03,
		"bones": B, "caps": C, "slabs": S, "legs": legs, "tall": 1.4, "run_at": 3.4,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 4.5, "duty": .6, "off": [0, .5, .5, 0]},
			"walk": {"v": 1.5, "f": .7, "duty": .66, "off": [0, .5, .5, 0]},   # diagonal pairs, as a lizard goes
			"run": {"v": 4.5, "f": 1.25, "duty": .5, "off": [0, .5, .5, 0]},
			"glide": {"v": 0.0, "f": .35, "duty": 1.0, "off": [0, 0, 0, 0]},
			"strike": {"v": 0.0, "f": 1.0 / 1.4, "duty": 1.0, "off": [0, 0, 0, 0]}}}


## Her body swings side to side over her legs as a lizard's does, the head held level and the tail swinging
## after; the wings fold down her flanks. Aloft, they spread and the legs trail.
static func kulsh_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var sm := SculptForm._sm
	var feet := []
	var fold := 1.0   # the wings: 1 folded down her flanks, 0 spread
	var lift := 0.0   # and raised over her
	var sw := sin(a)
	match g:
		"stand":
			add["body"] = Vector3(0, .01 * sin(a * 2.0), 0)
			rot["neck"] = Vector3(.15, .3 * sin(a), 0)   # her head low, swaying as a snake's
			rot["neck2"] = Vector3(-.1, .25 * sin(a - .7), 0)
			rot["head"] = Vector3(-.05, .15 * sin(a - 1.4), 0)
			rot["jaw"] = Vector3(.05 + .05 * sm.call(.4, .45, ph_) * (1.0 - sm.call(.5, .6, ph_)), 0, 0)
			lift = .08 * sm.call(.7, .75, ph_) * (1.0 - sm.call(.8, .9, ph_))   # a twitch of the wings
		"walk", "run":
			var k := 1.0 if g == "walk" else 1.5
			# the swing: the spine bends side to side, so the head keeps the way while the body weaves
			rot["pelvis"] = Vector3(0, .22 * sw * k, 0)
			rot["chest"] = Vector3(0, -.2 * sw * k, 0)
			rot["spine"] = Vector3(0, 0, .04 * sw)
			rot["neck"] = Vector3(.12, .18 * sw * k, 0)
			rot["neck2"] = Vector3(-.05, .08 * sw * k, 0)
			rot["head"] = Vector3(-.05, -.12 * sw * k, 0)
			add["body"] = Vector3(0, -.02 * cos(a * 2.0) - (.04 if g == "run" else .0), 0)
			rot["jaw"] = Vector3(.06 if g == "walk" else .2, 0, 0)
		"glide":
			fold = 0.0
			lift = .1 * sin(a)
			rot["body"] = Vector3(.1, 0, .06 * sin(a * .5))
			rot["neck"] = Vector3(.2, 0, 0)
			rot["neck2"] = Vector3(.1, 0, 0)
			rot["head"] = Vector3(.1, 0, 0)
			feet = [[-.25, .35], [-.35, .3], [-.25, .35], [-.35, .3]]   # the legs drawn up and back
		"strike":
			# the neck drawn back high, wings mantled over her; then the head sweeps across before her
			var back: float = sm.call(0.0, .3, ph_) * (1.0 - sm.call(.35, .45, ph_))
			var fan: float = sm.call(.35, .45, ph_) * (1.0 - sm.call(.85, 1.0, ph_))
			var across: float = clampf((ph_ - .4) / .4, 0.0, 1.0)
			fold = 1.0 - .7 * (back + fan)
			lift = .5 * back + .35 * fan
			add["body"] = Vector3(0, .05 * back - .04 * fan, -.08 * back + .05 * fan)
			rot["body"] = Vector3(-.15 * back + .05 * fan, 0, 0)
			rot["neck"] = Vector3(-.7 * back + .25 * fan, (-.6 + 1.2 * across) * fan, 0)
			rot["neck2"] = Vector3(.4 * back - .1 * fan, (-.3 + .6 * across) * fan, 0)
			rot["head"] = Vector3(.5 * back - .1 * fan, 0, 0)
			rot["jaw"] = Vector3(.1 + .2 * back + .55 * fan, 0, 0)
	for s in [-1.0, 1.0]:
		var Sd := "L" if s < 0 else "R"
		# folded: the arm swept back and down to her side, the forearm forward along it, the fingers back
		rot["wing1" + Sd] = Vector3(0, s * 1.35 * fold, -s * (.3 * fold - .9 * lift))
		rot["wing2" + Sd] = Vector3(0, -s * 2.65 * fold, 0)
		rot["wing3" + Sd] = Vector3(0, s * 2.6 * fold, -s * .15 * fold)
	var tw := ["tail1", "tail2", "tail3", "tail4"]
	var tk := .05 if g == "glide" else (.25 if g in ["walk", "run"] else .12)
	for t in 4:
		rot[tw[t]] = Vector3((.12 if g == "glide" else .02) * (1.0 if t == 0 else .3), tk * sin(a - t * 1.1 - .8), 0)
	return feet


## The Ember Sack (bible: "A swollen bag of fire that bursts when it reaches you or dies ... The beacons'
## oil-tasters, who drank a drop of every batch to prove it pure. They drank of the last batch, which was
## poisoned ... Tell: it sloshes"): what was a man swollen to a bag of burning oil, the skin stretched thin and
## split, the fire showing through every crack and through the thinnest places as through a lantern's horn. What
## is left of him sits on top: a small head sunk into the swell, mouth slack and running with oil, and two
## withered arms; the taster's cup still hangs on its cord at his throat, his apron stretched over the belly. It
## goes on three stubby legs, one and then the next, rolling over each in turn, the oil sloshing after.
static func sack() -> Dictionary:
	var B := [["body", "", Vector3(0, .4, 0)], ["sack", "body", Vector3(0, .5, 0)], ["neck", "sack", Vector3(0, 1.05, .18)],
		["head", "neck", Vector3(0, 1.13, .22)], ["jaw", "head", Vector3(0, 1.08, .28)]]
	var C := []
	var S := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var slab := func(b: String, a: Vector3, e: Vector3, side: Vector3, w: float, t: float, taper: float, m: int) -> void:
		S.append([b, a, e, side, w, t, taper, m])
	# the swell: a great round belly, heavier at the bottom, lumped where the oil has pooled
	cap.call("sack", Vector3(0, .58, 0), Vector3(0, .72, .02), .42, .38)
	for p in [[Vector3(.2, .5, .15), .2], [Vector3(-.22, .55, -.1), .22], [Vector3(.05, .45, -.25), .2], [Vector3(-.12, .78, .2), .17], [Vector3(.18, .8, -.12), .16]]:
		cap.call("sack", p[0], p[0], p[1], p[1])
	# where the skin is thinnest, the fire shows through: patches of light under the hide
	for p in [Vector3(.3, .62, .22), Vector3(-.36, .5, .05), Vector3(.1, .42, .36), Vector3(-.15, .74, -.3), Vector3(.33, .75, -.12), Vector3(-.05, .35, -.34)]:
		cap.call("sack", p, p * 1.02, .07, .06, 3, true)
	# the apron, stretched across the belly, its strings cutting in
	for i in 5:   # (laid over the swell's front as cloth would lie)
		var x := -.16 + i * .08
		var zt := sqrt(maxf(0.0, .44 * .44 - x * x - .2 * .2)) - .04
		var zb := sqrt(maxf(0.0, .46 * .46 - x * x * 1.1 - .12 * .12)) - .02
		cap.call("sack", Vector3(x * .9, .86, zt), Vector3(x, .52 - .03 * fposmod(i * .7, 1.0), zb), .05, .045, 9)
	cap.call("sack", Vector3(-.36, .86, .1), Vector3(.36, .86, .1), .016, .016, 4, true)
	# what is left on top: shoulders sunk into the swell, a small head, the mouth running with oil
	cap.call("sack", Vector3(-.18, .95, .05), Vector3(.18, .95, .05), .1, .1)
	cap.call("neck", Vector3(0, 1.0, 0.16), Vector3(0, 1.1, 0.2), .07, .06)
	cap.call("head", Vector3(0, 1.15, 0.21), Vector3(0, 1.17, 0.24), .1, .095)
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .032, 1.17, 0.322), Vector3(s * .032, 1.17, 0.322), .02, .02, 2, true)
		cap.call("head", Vector3(s * .032, 1.17, 0.336), Vector3(s * .032, 1.17, 0.336), .011, .011, 3, true)   # the fire behind its eyes
	cap.call("jaw", Vector3(0, 1.1, 0.27), Vector3(0, 1.07, 0.3), .045, .035)
	cap.call("jaw", Vector3(0, 1.095, 0.322), Vector3(0, 1.09, 0.325), .022, .018, 3, true)   # its mouth, lit from within
	for i in 3:   # oil running from it
		var x := -.02 + i * .02
		cap.call("jaw", Vector3(x, 1.07, 0.31), Vector3(x * 1.5, .9 - i * .04, .3 + i * .01), .012, .005, 2)
	# the taster's cup on its cord
	cap.call("neck", Vector3(-.06, 1.05, 0.24), Vector3(0, 0.93, 0.42), .006, .006, 4, true)
	cap.call("neck", Vector3(.06, 1.05, 0.24), Vector3(0, 0.93, 0.42), .006, .006, 4, true)
	cap.call("neck", Vector3(0, 0.92, 0.43), Vector3(0, 0.87, 0.44), .04, .03, 8, true)
	# two withered arms, too small for the body now, hands curled before it
	for s in [-1.0, 1.0]:
		var Sd := "L" if s < 0 else "R"
		var sh := Vector3(s * .26, .92, .08)
		B.append(["arm" + Sd, "sack", sh])
		cap.call("arm" + Sd, sh, sh + Vector3(s * .12, -.22, .12), .045, .035)
		cap.call("arm" + Sd, sh + Vector3(s * .12, -.22, .12), sh + Vector3(s * .06, -.32, .3), .035, .025)
		for t in 3:
			var h := sh + Vector3(s * .06, -.32, .3)
			cap.call("arm" + Sd, h, h + Vector3(s * (t - 1) * .015, -.04, .04), .01, .006, 0)
	# three stubby legs: two before and one behind, thick and short, swollen at the knee, black at the feet
	var legs := []
	var off := []
	var at3 := [Vector3(-.24, 0, .16), Vector3(.24, 0, .16), Vector3(0, 0, -.28)]
	for li in 3:
		var p: Vector3 = at3[li]
		var Sd: String = ["L", "R", "B"][li]
		var dirv := Vector3(p.x, 0, p.z).normalized()
		var hip := Vector3(p.x * .55, .36, p.z * .55)
		var knee := hip.lerp(p, .6) + Vector3(0, .02, 0) + dirv * .06
		var ank := Vector3(p.x, .08, p.z)
		var toe := Vector3(p.x, .02, p.z) + dirv * .07
		B.append(["thigh" + Sd, "body", hip])
		B.append(["shin" + Sd, "thigh" + Sd, knee])
		B.append(["foot" + Sd, "shin" + Sd, ank])
		cap.call("thigh" + Sd, hip, knee, .11, .09)
		cap.call("shin" + Sd, knee, knee, .085, .085)
		cap.call("shin" + Sd, knee, ank, .08, .06)
		cap.call("foot" + Sd, ank, toe, .065, .05, 2)   # the feet black with oil
		legs.append({"chain": ["thigh" + Sd, "shin" + Sd, "foot" + Sd], "home": Vector2(toe.x, toe.z), "up": ank - toe,
			"pole": dirv + Vector3(0, .5, 0), "lift": .1, "end": toe})
	var tri := [0.0, 1.0 / 3.0, 2.0 / 3.0]   # one leg and then the next
	return {"key": "esack", "warn": Color("e0762e"), "hide": Color(1.6, 1.15, .85), "heat": .5, "cloth": Color(.7, .6, .5), "grain": 1.0,
		"cell": .018, "k": .035, "sigma": .025, "bones": B, "caps": C, "slabs": S, "legs": legs, "tall": 1.2, "run_at": 9.0,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .7, "off": tri},
			"walk": {"v": 1.0, "f": 1.1, "duty": .7, "off": tri},
			"run": {"v": 2.4, "f": 1.6, "duty": .6, "off": tri},
			"strike": {"v": 0.0, "f": 1.0, "duty": 1.0, "off": [0, 0, 0]}}}


## It rolls over each leg in turn, and the oil in it sloshes after: the swell lags behind the body and swings on.
static func sack_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var sm := SculptForm._sm
	match g:
		"stand":
			# a slow heave; now and then the oil turns over in it (the tell: it sloshes)
			var slosh: float = sm.call(.55, .62, ph_) * (1.0 - sm.call(.62, .95, ph_))
			add["body"] = Vector3(0, .008 * sin(a * 2.0), 0)
			rot["sack"] = Vector3(.06 * slosh * sin(ph_ * 40.0), 0, .1 * slosh * sin(ph_ * 31.0))
			add["sack"] = Vector3(0, .015 * sin(a * 2.0), 0)
			rot["head"] = Vector3(.1, .3 * sin(a), .1)
		"walk", "run":
			var k := 1.0 if g == "walk" else 1.5
			# three beats a stride: it rolls toward the leg that is down, and the swell swings on after
			var r := Vector2(cos(a), sin(a))   # where its weight lies, going round the three feet
			add["body"] = Vector3(0, -.02 * absf(sin(a * 1.5)) * k, 0)
			rot["body"] = Vector3(.06 * r.x * k, 0, .08 * r.y * k)
			rot["sack"] = Vector3(.1 * cos(a - 1.1) * k, .06 * sin(a) * k, .14 * sin(a - 1.1) * k)
			add["sack"] = Vector3(0, .03 * sin(a * 3.0 - 1.0) * k, 0)
			rot["head"] = Vector3(.15, -.15 * sin(a) * k, -.1 * sin(a) * k)
		"strike":
			# it swells up on its legs and leans into you
			var up: float = sm.call(0.0, .5, ph_) * (1.0 - sm.call(.8, 1.0, ph_))
			add["body"] = Vector3(0, .06 * up, .05 * up)
			rot["sack"] = Vector3(.25 * up, 0, .05 * sin(ph_ * 50.0) * up)
			rot["head"] = Vector3(-.3 * up, 0, 0)
			rot["jaw"] = Vector3(.5 * up, 0, 0)
	for s in ["L", "R"]:
		rot["arm" + s] = Vector3(.1 * sin(a + (0.0 if s == "L" else 1.5)), 0, 0)
	return []


## The sea's things, long and legless, on one chain of bones from the jaw to the tail's end; their spine lies
## just under the water (the form's floor), so the back and the humps ride above the swell. Each moves its own way:
##   swyrm  The Grey Wyrm (bible, Isles: "rises beside them like a grey wall ... the Wyrm is what the Mouth made of
##          the sea's drowned. It is the only form that was never a single soul. It is a crowd"): grey, finned, and
##          in its flanks the half-sunk faces and reaching hands of the drowned it was made of. It swims in great
##          humps that roll back along it; to strike it rears its front up out of the sea like a wall and falls.
##   seel   The Weed Eel ("Long and thin, wound in kelp"): a thin green eel wound and trailing with kelp, a fin
##          from head to tail; it lashes side to side, fast.
##   slamp  The Lamp-Eater (bible: "a huge pale thing that rises under any boat carrying a lit lamp"): vast, pale
##          and blind, lights along its flanks like a deep fish, a round mouth ringed with teeth and feelers, its
##          gullet lit by what it has swallowed. It barely moves the water; to strike it rises straight up under
##          you with its mouth opening.
##   sbell  The Bell-Wound (bible: "something very large is wound around a sunken tower"): dark, barnacled, a rusted
##          chain about it and old harpoons in it, a great wound in its side running with ichor (the Deep Oil). It
##          lies in a coil that slowly turns; to strike it uncoils and lunges.
const SEA := {
	"swyrm": {"G": .9, "hide": Color(1.35, 1.42, 1.45), "warn": Color("3fc4b0"), "len": 1.0},
	"seel": {"G": .42, "hide": Color(.95, 1.35, .85), "warn": Color("3fc4b0"), "len": 1.0, "cloth": Color(.42, .62, .3)},
	"slamp": {"G": 1.15, "hide": Color(2.5, 2.4, 2.2), "warn": Color("3fc4b0"), "len": 1.0},
	"sbell": {"G": 1.2, "hide": Color(1.25, 1.05, 1.35), "warn": Color("3fc4b0"), "len": 1.0},
}
const SEA_Z := [.1, -.25, -.6, -.95, -1.3, -1.65, -2.0, -2.35]   ## the back's joints, head to tail


static func sea(k: String) -> Dictionary:
	var L: Dictionary = SEA[k]
	var G: float = L.G
	var y0 := -.15
	var B := [["body", "", Vector3(0, y0, .5)], ["neck", "body", Vector3(0, y0 + .03, 1.0)], ["head", "neck", Vector3(0, y0 + .2, 1.45)],
		["jaw", "head", Vector3(0, y0 + .14, 1.55)]]
	var prev := "body"
	for i in SEA_Z.size():
		B.append(["s%d" % i, prev, Vector3(0, y0, SEA_Z[i])])
		prev = "s%d" % i
	var C := []
	var S := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var slab := func(b: String, a: Vector3, e: Vector3, side: Vector3, w: float, t: float, taper: float, m: int) -> void:
		S.append([b, a, e, side, w, t, taper, m])
	var R := func(z: float) -> float:   # its girth along it: full behind the head, tapering to the tail
		return G * .3 * clampf(1.0 - maxf(0.0, -z - .2) / 2.9, .12, 1.0) * (1.0 if z < 1.0 else .85)
	# the back, joint to joint
	cap.call("body", Vector3(0, y0, 1.0), Vector3(0, y0, .1), R.call(1.0), R.call(.1))
	cap.call("neck", Vector3(0, y0 + .03, 1.0), Vector3(0, y0 + .15, 1.42), R.call(1.0), R.call(1.0) * .9)
	for i in SEA_Z.size():
		var z0: float = SEA_Z[i]
		var z1: float = SEA_Z[i + 1] if i + 1 < SEA_Z.size() else -2.65
		cap.call("s%d" % i, Vector3(0, y0, z0), Vector3(0, y0, z1), R.call(z0), R.call(z1) * (1.0 if i + 1 < SEA_Z.size() else .4))
	var bn := func(z: float) -> String:   # the bone a place along it hangs from
		if z > 1.0:
			return "neck"
		if z > .1:
			return "body"
		for i in SEA_Z.size():
			if z > SEA_Z[i] - .35:
				return "s%d" % i
		return "s%d" % (SEA_Z.size() - 1)
	match k:
		"swyrm":
			# a fin along its back, ragged; and in its flanks the drowned it was made of, faces up and hands reaching
			for i in 14:
				var z := .95 - i * .24
				var r: float = R.call(z)
				slab.call(bn.call(z), Vector3(0, y0 + r * .7, z), Vector3(0, y0 + r + .14 * G * (1.0 - i / 16.0), z - .1), Vector3(0, 0, 1), .2 * G, .02, .25, 10)
			for f in [[.6, 1.0], [.15, -1.0], [-.35, 1.0], [-.75, -1.0], [-1.15, 1.0], [-1.55, -1.0]]:
				var z: float = f[0]
				var s: float = f[1]
				var r: float = R.call(z)
				var c := Vector3(s * r * .75, y0 + r * .62, z)
				var fr := .12 * G
				cap.call(bn.call(z), c, c + Vector3(s * .02, 0, 0), fr, fr * .9, 0)   # a face, pressed out of it
				for e in [-1.0, 1.0]:
					cap.call(bn.call(z), c + Vector3(s * fr * .95, fr * .2, e * fr * .4), c + Vector3(s * fr * .95, fr * .2, e * fr * .4), fr * .25, fr * .25, 2, true)
					cap.call(bn.call(z), c + Vector3(s * fr * 1.12, fr * .2, e * fr * .4), c + Vector3(s * fr * 1.12, fr * .2, e * fr * .4), fr * .1, fr * .1, 3, true)
				cap.call(bn.call(z), c + Vector3(s * fr * .95, -fr * .4, 0), c + Vector3(s * fr * .95, -fr * .45, 0), fr * .22, fr * .18, 2, true)   # its mouth open
				var h := c + Vector3(0, -r * .2, -.16)   # and a hand beside it, reaching out of the hide
				cap.call(bn.call(z), h, h + Vector3(s * .1, .06, -.02) * G, .035 * G, .03 * G, 0)
				for t in 4:
					cap.call(bn.call(z), h + Vector3(s * .1, .06, -.02) * G, h + Vector3(s * .16, .1 + (t - 1.5) * .02, -.02 + (t - 1.5) * .03) * G, .011 * G, .006 * G, 0)
		"seel":
			# a fin from head to tail; kelp wound about it, and trailing
			for i in 18:
				var z := 1.2 - i * .2
				var r: float = R.call(z)
				slab.call(bn.call(z), Vector3(0, y0 + r * .6, z), Vector3(0, y0 + r + .06, z - .1), Vector3(0, 0, 1), .19, .012, .8, 10)
				slab.call(bn.call(z), Vector3(0, y0 - r * .6, z), Vector3(0, y0 - r - .04, z - .1), Vector3(0, 0, 1), .19, .012, .8, 10)
			for i in 9:
				var z := .9 - i * .36
				var r: float = R.call(z) * 1.05
				for q in 4:
					var a0 := q * TAU / 4.0 + i * .9
					var a1 := a0 + TAU / 4.0
					cap.call(bn.call(z), Vector3(cos(a0) * r, y0 + sin(a0) * r, z + q * .03), Vector3(cos(a1) * r, y0 + sin(a1) * r, z + (q + 1) * .03), .018, .018, 9)
				cap.call(bn.call(z), Vector3(r * .7, y0 - r * .5, z), Vector3(r * 1.4, y0 - r * 1.3, z - .3), .03, .008, 9)   # a strand trailing
		"slamp":
			# blind; lights down its flanks; the round mouth ringed with teeth and feelers; its gullet lit
			for i in 11:
				var z := .9 - i * .28
				var r: float = R.call(z)
				for s in [-1.0, 1.0]:
					var p := Vector3(s * r * .9, y0 + r * .3, z)
					cap.call(bn.call(z), p, p, .04 * G, .04 * G, 3, true)
			var mc := Vector3(0, y0 + .21, 1.62)
			cap.call("head", Vector3(0, y0 + .19, 1.3), mc - Vector3(0, 0, R.call(1.0) * 1.0), R.call(1.0) * .95, R.call(1.0) * 1.05)   # the head: all mouth
			cap.call("head", mc - Vector3(0, 0, R.call(1.0) * .55), mc - Vector3(0, 0, R.call(1.0) * .55), R.call(1.0) * .62, R.call(1.0) * .62, 2, true)   # its pit, wet
			cap.call("head", mc - Vector3(0, 0, R.call(1.0) * .3), mc - Vector3(0, 0, R.call(1.0) * .3), R.call(1.0) * .34, R.call(1.0) * .34, 3, true)   # the light down its throat
			for ring in 3:
				var rr: float = R.call(1.0) * (.85 - ring * .17)
				for t in 14:
					var a := t * TAU / 14.0 + ring * .2
					var p := mc + Vector3(cos(a) * rr, sin(a) * rr, .03 - ring * .03)
					cap.call("head" if sin(a) > -.2 else "jaw", p, p + (mc + Vector3(0, 0, -.1) - p).normalized() * .05 * G, .014 * G, .003, 7, true)
			for t in 8:   # the feelers about it
				var a := t * TAU / 8.0 + .2
				var p: Vector3 = mc + Vector3(cos(a), sin(a), 0) * float(R.call(1.0)) * 1.05
				cap.call("head" if sin(a) > -.2 else "jaw", p, p + Vector3(cos(a) * .2, sin(a) * .2 - .25, .2) * G, .02 * G, .004, 0)
		"sbell":
			# barnacles in crusts; a rusted chain wound about it; old harpoons in it; the wound in its side
			for i in 22:
				var z := 1.0 - i * .16
				var r: float = R.call(z)
				var a := i * 2.4
				var p := Vector3(cos(a) * r * .95, y0 + absf(sin(a)) * r * .95, z)
				cap.call(bn.call(z), p, p + (p - Vector3(0, y0, z)).normalized() * .03, .03 * G, .022 * G, 1, true)
			for i in 26:   # the chain, a link at a time, wound round it
				var z := .8 - i * .09
				var r: float = R.call(z) * 1.06
				var a := i * .7
				var p := Vector3(cos(a) * r, y0 + sin(a) * r, z)
				var q := Vector3(cos(a + .5) * r, y0 + sin(a + .5) * r, z - .09)
				cap.call(bn.call(z), p, q, .02 * G, .02 * G, 6, true)
			for h in [[.3, 1.0, .5], [-.5, -1.0, .7], [-1.1, 1.0, .9]]:
				var z: float = h[0]
				var s: float = h[1]
				var r: float = R.call(z)
				var p := Vector3(s * r * .7, y0 + r * .7, z)
				var d := Vector3(s * .5, .8, -.3).normalized()
				cap.call(bn.call(z), p - d * .1, p + d * .55 * G, .018 * G, .015 * G, 5, true)   # the shaft
				cap.call(bn.call(z), p - d * .12, p - d * .05, .03 * G, .01, 6, true)
			var wc := Vector3(-R.call(-.15) * .7, y0 + R.call(-.15) * .62, -.15)
			cap.call(bn.call(-.15), wc, wc + Vector3(-.01, 0, -.25), .13 * G, .1 * G, 2, true)   # the wound, black and wet
			cap.call(bn.call(-.15), wc + Vector3(-.03, 0, -.02), wc + Vector3(-.03, 0, -.2), .08 * G, .06 * G, 3, true)   # the ichor's light in it
			for t in 3:
				cap.call(bn.call(-.15), wc + Vector3(-.04, -.05, -.05 - t * .07), wc + Vector3(-.06, -.25 - t * .05, -.08 - t * .07), .02 * G, .006, 3, true)
	if k != "slamp":
		# the head: long, a heavy jaw; eyes small and pale
		var hr: float = R.call(1.0)
		cap.call("head", Vector3(0, y0 + .2, 1.4), Vector3(0, y0 + .18, 1.75), hr * .95, hr * .55)
		cap.call("jaw", Vector3(0, y0 + .1, 1.45), Vector3(0, y0 + .08, 1.72), hr * .6, hr * .4)
		for s in [-1.0, 1.0]:
			cap.call("head", Vector3(s * hr * .62, y0 + .27, 1.55), Vector3(s * hr * .62, y0 + .27, 1.55), hr * .2, hr * .2, 2, true)
			cap.call("head", Vector3(s * hr * .72, y0 + .27, 1.56), Vector3(s * hr * .72, y0 + .27, 1.56), hr * .11, hr * .11, 3, true)
			for t in 6:
				var z := 1.5 + t * .04
				cap.call("head", Vector3(s * hr * (.5 - t * .04), y0 + .12, z), Vector3(s * hr * (.5 - t * .04), y0 + .07, z), .012 * G, .003, 7, true)
	return {"key": k, "warn": L.warn, "hide": L.hide, "cloth": L.get("cloth", Color(1, 1, 1)), "grain": .6, "cell": .022 * maxf(G, .6),
		"k": .04 * maxf(G, .6), "sigma": .03 * maxf(G, .6), "bones": B, "caps": C, "slabs": S, "legs": [], "tall": 1.0, "run_at": 3.0,
		"gaits": {"stand": {"v": 0.0, "f": .25 if k != "seel" else .6, "duty": 1.0, "off": []},
			"walk": {"v": 2.0, "f": .45 if k != "seel" else 1.3, "duty": 1.0, "off": []},
			"run": {"v": 5.0, "f": .7 if k != "seel" else 2.0, "duty": 1.0, "off": []},
			"strike": {"v": 0.0, "f": 1.0 / 1.5, "duty": 1.0, "off": []}}}


## Each swims its own way: the Wyrm in humps rolling back along it, the eel lashing side to side, the Lamp-Eater
## barely stirring, the Bell-Wound turning in its coil.
static func sea_pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var sm := SculptForm._sm
	var k: String = d.key
	var n := SEA_Z.size()
	var mv := 0.0 if g == "stand" else (1.0 if g == "walk" else 1.5)
	var st := 0.0 if g != "strike" else 1.0
	match k:
		"swyrm":
			for i in n:   # the humps: a wave going back along it, up and down
				rot["s%d" % i] = Vector3((.2 + .14 * mv) * sin(a - i * .9), .04 * sin(a * .5 - i * .6), 0)
			rot["neck"] = Vector3(-.15 - .1 * sin(a), .2 * sin(a * .5), 0)
			rot["head"] = Vector3(.1 + .05 * sin(a + 1.0), .15 * sin(a * .5 + .5), 0)
			rot["jaw"] = Vector3(.06 + .1 * mv, 0, 0)
		"seel":
			for i in n:   # it lashes side to side, more toward the tail
				rot["s%d" % i] = Vector3(0, (.2 + .15 * mv) * sin(a - i * 1.0) * (.6 + i * .08), 0)
			rot["body"] = Vector3(0, .1 * sin(a + .8), 0)
			rot["neck"] = Vector3(-.1, -.15 * sin(a + .8), 0)
			rot["jaw"] = Vector3(.1 + .1 * sin(a * 2.0), 0, 0)
		"slamp":
			for i in n:   # it barely stirs the water
				rot["s%d" % i] = Vector3(.05 * sin(a - i * .5), .05 * (1.0 + mv) * sin(a * .7 - i * .5), 0)
			rot["neck"] = Vector3(-.05 + .04 * sin(a), 0, 0)
			rot["jaw"] = Vector3(.08 + .06 * sin(a * .5), 0, 0)
		"sbell":
			for i in n:   # wound in a coil that slowly turns
				rot["s%d" % i] = Vector3(.04 * sin(a - i * .8), .62 + .06 * sin(a - i * .7) - .15 * mv, .03 * sin(a))
			rot["body"] = Vector3(0, .2, 0)
			rot["neck"] = Vector3(-.2, -.4 + .15 * sin(a), 0)
			rot["head"] = Vector3(.1, -.2 * sin(a), 0)
			rot["jaw"] = Vector3(.1, 0, 0)
	if st > 0.0:
		var up: float = sm.call(0.0, .4, ph_) * (1.0 - sm.call(.6, .8, ph_))
		var fall: float = sm.call(.55, .75, ph_) * (1.0 - sm.call(.85, 1.0, ph_))
		match k:
			"swyrm":
				# it rears its front up out of the sea like a wall, and falls on you
				rot["body"] = Vector3(-1.0 * up + .3 * fall, 0, 0)
				rot["s0"] = Vector3(.5 * up, 0, 0)
				rot["s1"] = Vector3(.4 * up, 0, 0)
				rot["neck"] = Vector3(.4 * up + .5 * fall, 0, 0)
				rot["jaw"] = Vector3(.15 + .5 * up, 0, 0)
			"slamp":
				# it rises straight up under you, its mouth opening
				add["body"] = Vector3(0, .5 * up, 0)
				rot["body"] = Vector3(-1.2 * up, 0, 0)
				rot["s0"] = Vector3(.6 * up, 0, 0)
				rot["neck"] = Vector3(-.3 * up, 0, 0)
				rot["jaw"] = Vector3(.6 * up, 0, 0)
			_:
				# it uncoils and lunges
				rot["body"] = Vector3(-.4 * up, 0, 0)
				rot["neck"] = Vector3(-.3 * up + .6 * fall, 0, 0)
				rot["head"] = Vector3(.2 * fall, 0, 0)
				rot["jaw"] = Vector3(.1 + .7 * up * (1.0 - fall), 0, 0)
				for i in n:
					var r: Vector3 = rot.get("s%d" % i, Vector3.ZERO)
					rot["s%d" % i] = r * (1.0 - .7 * up)
	return []


# ---------------------------------------------------------------- the great ones of the six lands

## The Cinder Matron: Warden Hilde Ashvale, who kept the Beacon of Bounty and fed anyone who came to her fire,
## and kept the pot on when the oil carts stopped (bible, Foes: the great ones in full). The art bible's one
## huge idea is her pot: an iron cauldron grown into her back, its coals still lit. The human tell is the cook
## she was: a kerchief over a woman's long face, a burnt apron hanging under her chest, a ladle in her right
## fist. She goes on her knuckles and her hind legs like a great ape of cinder, heavy in front. Her back is a
## crust of cinder plates (the shell that turns rounds); her belly hangs low and glows through its cracks (the
## gap to shoot into). To slam she rears on her hind legs and brings both fists down.
static func matron() -> Dictionary:
	var B := [["body", "", Vector3(0, .9, 0)], ["pelvis", "body", Vector3(0, .9, -.5)], ["spine", "body", Vector3(0, .94, -.1)],
		["chest", "spine", Vector3(0, .98, .3)], ["pot", "spine", Vector3(0, 1.22, -.12)], ["belly", "spine", Vector3(0, .62, -.12)], ["neck", "chest", Vector3(0, 1.0, .6)],
		["head", "neck", Vector3(0, 1.08, .8)], ["jaw", "head", Vector3(0, 1.0, .86)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	# the body: a deep chest and heavy shoulders, the belly hung low, narrower haunches
	cap.call("chest", Vector3(0, 1.02, .4), Vector3(0, .96, .06), .34, .36)
	cap.call("spine", Vector3(0, 1.0, .0), Vector3(0, .98, -.34), .28, .26)
	# the belly, hanging: a bone of its own, so it is struck as her low, soft part (the gap in her shell)
	cap.call("belly", Vector3(0, .8, .04), Vector3(0, .78, -.34), .35, .32)
	cap.call("pelvis", Vector3(0, .92, -.36), Vector3(0, .9, -.62), .28, .25)
	for s in [-1.0, 1.0]:
		cap.call("chest", Vector3(s * .22, 1.1, .38), Vector3(s * .3, 1.0, .3), .18, .16)   # the shoulders' hump
	# the belly glowing through its cracks: embers just under the hide, showing where it has split
	for x in [-.15, 0.0, .15]:
		for z in [.08, -.1, -.28]:
			cap.call("belly", Vector3(x, .49 + .02 * sin(z * 9.0 + x * 7.0), z), Vector3(x * 1.1, .5, z - .06), .085, .07, 3)
	# the crust: plates of cinder over her shoulders, back and haunches, proud of the hide
	for p in [[.2, 1.27, .42, .3, 1.2, .2, .11], [.34, 1.12, .44, .4, 1.0, .3, .08], [.26, 1.2, .06, .32, 1.12, -.12, .09],
			[.2, 1.18, -.4, .28, 1.1, -.58, .09], [.12, 1.24, -.5, .16, 1.18, -.66, .07], [.3, 1.02, -.3, .34, .94, -.5, .07]]:
		for s in [-1.0, 1.0]:
			cap.call("chest" if p[2] > .1 else ("spine" if p[2] > -.35 else "pelvis"), Vector3(s * p[0], p[1], p[2]), Vector3(s * p[3], p[4], p[5]), p[6], p[6] * .8, 1)
	# the pot: an iron cauldron grown into her back, a rim and two handles, its coals still lit
	cap.call("pot", Vector3(0, 1.2, -.12), Vector3(0, 1.24, -.12), .32, .32, 6, true)
	for i in 16:
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		cap.call("pot", Vector3(cos(a0) * .24, 1.47, -.12 + sin(a0) * .24), Vector3(cos(a1) * .24, 1.47, -.12 + sin(a1) * .24), .04, .04, 6, true)
	for c in [[0, 0, .09], [.11, .05, .07], [-.1, .06, .075], [.04, -.12, .07], [-.08, -.08, .065], [.12, -.08, .06], [-.02, .13, .06]]:
		cap.call("pot", Vector3(c[0], 1.49, -.12 + c[1]), Vector3(c[0], 1.5, -.12 + c[1]), c[2], c[2], 3, true)
	for s in [-1.0, 1.0]:
		for i in 4:   # a handle either side, a ring of iron
			var a0 := PI * i / 4.0
			var a1 := PI * (i + 1) / 4.0
			cap.call("pot", Vector3(s * (.33 + sin(a0) * .08), 1.32 + cos(a0) * .08, -.12), Vector3(s * (.33 + sin(a1) * .08), 1.32 + cos(a1) * .08, -.12), .018, .018, 6, true)
	# the neck and head: a woman's long face under a kerchief, eyes of the Ash Plains' warning hue, mouth open
	cap.call("neck", Vector3(0, 1.0, .5), Vector3(0, 1.05, .72), .2, .15)
	cap.call("head", Vector3(0, 1.09, .8), Vector3(0, 1.0, .97), .14, .11, 11)   # the face
	cap.call("head", Vector3(0, 1.17, .76), Vector3(0, 1.14, .9), .16, .125, 9)   # the kerchief over her head
	cap.call("head", Vector3(0, 1.1, .64), Vector3(0, 1.08, .64), .07, .07, 9)   # its knot
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .04, 1.08, .62), Vector3(s * .09, .9, .54), .04, .025, 9)   # its ends
		cap.call("head", Vector3(s * .05, 1.1, 1.0), Vector3(s * .05, 1.1, 1.0), .032, .032, 2, true)   # deep sockets
		cap.call("head", Vector3(s * .05, 1.1, 1.024), Vector3(s * .05, 1.1, 1.024), .018, .018, 3, true)
		cap.call("head", Vector3(s * .02, 1.145, 1.0), Vector3(s * .085, 1.14, .98), .025, .02, 11)   # her brows, drawn together
		cap.call("head", Vector3(s * .085, 1.03, .97), Vector3(s * .075, .99, 1.0), .035, .03, 11)   # sunken cheeks
	cap.call("head", Vector3(0, 1.1, 1.03), Vector3(0, 1.05, 1.08), .022, .026, 11)   # the nose
	cap.call("jaw", Vector3(0, .98, .86), Vector3(0, .95, .98), .08, .06, 11)
	cap.call("jaw", Vector3(0, 1.0, .92), Vector3(0, 1.0, .92), .04, .04, 3, true)   # the fire in her throat
	for t in 4:
		var tx := -.03 + t * .02
		cap.call("jaw", Vector3(tx, .985, 1.03), Vector3(tx, 1.015, 1.03), .008, .002, 7, true)
	# her apron, burnt and hanging from under her chest between her arms
	for x in [-.14, 0.0, .14]:
		cap.call("chest", Vector3(x, .82, .6), Vector3(x * 1.15, .5, .5), .07, .08, 9)
	var legs := []
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		# the hind legs: short, thick, bowed
		B.append(["thigh" + S, "pelvis", Vector3(s * .25, .95, -.55)])
		B.append(["shin" + S, "thigh" + S, Vector3(s * .3, .52, -.38)])
		B.append(["meta" + S, "shin" + S, Vector3(s * .3, .2, -.62)])
		cap.call("thigh" + S, Vector3(s * .24, .98, -.55), Vector3(s * .3, .52, -.38), .24, .14)
		cap.call("shin" + S, Vector3(s * .3, .52, -.38), Vector3(s * .3, .52, -.38), .1, .1, 1)
		cap.call("shin" + S, Vector3(s * .3, .52, -.38), Vector3(s * .3, .2, -.62), .11, .08)
		cap.call("meta" + S, Vector3(s * .3, .2, -.62), Vector3(s * .3, .05, -.52), .09, .1)
		cap.call("meta" + S, Vector3(s * .3, .06, -.52), Vector3(s * .3, .05, -.42), .12, .1)
		for d in [-1.0, -.33, .33, 1.0]:
			cap.call("meta" + S, Vector3(s * .3 + d * .06, .03, -.38), Vector3(s * .3 + d * .065, .0, -.33), .024, .004, 7, true)
		legs.append({"chain": ["thigh" + S, "shin" + S, "meta" + S], "home": Vector2(s * .3, -.46), "up": Vector3(0, .2, -.12),
			"pole": Vector3(0, 0, 1), "lift": .16, "end": Vector3(s * .3, 0, -.42)})
		# the arms: long, a woman's arms grown great, going on the knuckles
		B.append(["arm" + S, "chest", Vector3(s * .34, 1.05, .4)])
		B.append(["fore" + S, "arm" + S, Vector3(s * .46, .6, .28)])
		B.append(["hand" + S, "fore" + S, Vector3(s * .4, .16, .52)])
		cap.call("arm" + S, Vector3(s * .33, 1.06, .4), Vector3(s * .46, .6, .28), .17, .11)
		cap.call("fore" + S, Vector3(s * .46, .6, .28), Vector3(s * .46, .6, .28), .1, .1, 1)   # the elbow's crust
		cap.call("fore" + S, Vector3(s * .46, .6, .28), Vector3(s * .4, .16, .52), .12, .09)
		cap.call("hand" + S, Vector3(s * .4, .14, .54), Vector3(s * .4, .07, .64), .11, .1)
		for d in [-1.0, -.33, .33, 1.0]:   # the fingers curled under, the knuckles down
			cap.call("hand" + S, Vector3(s * .4 + d * .055, .06, .66), Vector3(s * .4 + d * .058, .02, .7), .035, .028)
			cap.call("hand" + S, Vector3(s * .4 + d * .058, .02, .7), Vector3(s * .4 + d * .058, .0, .66), .02, .004, 7, true)
		legs.append({"chain": ["arm" + S, "fore" + S, "hand" + S], "home": Vector2(s * .4, .62), "up": Vector3(0, .16, -.08),
			"pole": Vector3(s * .5, 0, -1), "lift": .18, "end": Vector3(s * .4, 0, .62)})
	# the ladle in her right fist: its handle along her forearm, its bowl past her knuckles
	cap.call("handR", Vector3(.43, .55, .33), Vector3(.41, .1, .7), .02, .02, 6, true)
	cap.call("handR", Vector3(.41, .09, .78), Vector3(.41, .09, .78), .065, .065, 6, true)
	return {"key": "gmatron", "warn": Color("e0762e"), "heat": .12, "flesh": Color(.62, .56, .52), "cell": .026, "k": .05, "sigma": .035, "bones": B, "caps": C, "legs": legs,
		# legs: hind L, fore L, hind R, fore R
		"run_at": 4.0, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 4.0, "duty": .6, "off": [0, .5, .25, .75]},
			"walk": {"v": 1.6, "f": .7, "duty": .68, "off": [0, .25, .5, .75]},
			"run": {"v": 4.5, "f": 1.4, "duty": .45, "off": [0, .5, .1, .6]},
			"strike": {"v": 0.0, "f": 1.0 / 1.6, "duty": 1.0, "off": [0, 0, 0, 0]}, "fall": {"v": 0.0, "f": 1.0 / 2.4, "duty": 1.0, "off": [0, 0, 0, 0]}}}


## Her gait: heavy in front, rolling from fist to fist, the pot swaying on her back; standing, she breathes
## slowly and stirs the air with the ladle. Her slam: she rears back onto her haunches, both fists high, and
## brings them down together.
static func matron_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var sm := SculptForm._sm
	var a := ph_ * TAU
	var feet := []
	match g:
		"stand":
			add["chest"] = Vector3(0, .015 * sin(a * 2.0), 0)
			rot["neck"] = Vector3(.08, .18 * sin(a), 0)
			rot["head"] = Vector3(.04 * sin(a * 2.0), .12 * sin(a + .6), .06 * sin(a))
			rot["jaw"] = Vector3(.12 + .06 * sin(a * 2.0), 0, 0)
			rot["pot"] = Vector3(.03 * sin(a * 2.0), 0, .03 * sin(a))
			add["belly"] = Vector3(0, -.012 * sin(a * 2.0), 0)   # her belly heaves with each breath
		"walk":
			add["body"] = Vector3(0, -.025 * cos(a * 4.0) - .03, 0)
			rot["body"] = Vector3(0, 0, .05 * sin(a))   # she rolls from side to side
			rot["chest"] = Vector3(0, .08 * sin(a), -.04 * sin(a))
			rot["pelvis"] = Vector3(0, -.06 * sin(a), 0)
			rot["pot"] = Vector3(.04 * sin(a * 2.0), 0, -.07 * sin(a))
			rot["belly"] = Vector3(0, 0, -.06 * sin(a))   # swinging under her
			rot["neck"] = Vector3(.12, -.06 * sin(a), 0)
			rot["jaw"] = Vector3(.1, 0, 0)
		"run":
			add["body"] = Vector3(0, .05 * sin(a + 1.0) - .06, 0)
			rot["spine"] = Vector3(.1 * sin(a + .4), 0, 0)
			rot["chest"] = Vector3(-.08 * sin(a + .4), 0, 0)
			rot["pelvis"] = Vector3(-.08 * sin(a + .4), 0, 0)
			rot["pot"] = Vector3(-.1 * sin(a + .4), 0, 0)
			rot["neck"] = Vector3(-.05, 0, 0)
			rot["jaw"] = Vector3(.35, 0, 0)
		"strike":
			# up on her haunches, fists high; then down with all her weight
			var rear: float = sm.call(0.0, .45, ph_) * (1.0 - sm.call(.5, .62, ph_))
			var down: float = sm.call(.5, .62, ph_) * (1.0 - sm.call(.8, 1.0, ph_))
			add["body"] = Vector3(0, .32 * rear - .08 * down, -.22 * rear + .1 * down)
			rot["body"] = Vector3(-.75 * rear + .12 * down, 0, 0)
			rot["neck"] = Vector3(.35 * rear - .15 * down, 0, 0)
			rot["head"] = Vector3(.15 * rear, 0, 0)
			rot["jaw"] = Vector3(.2 + .45 * rear, 0, 0)
			rot["pot"] = Vector3(.15 * rear - .1 * down, 0, 0)
			var lift := Vector2(-.1 * rear + .08 * down, 1.05 * rear)   # the fists, raised and brought down ahead
			feet = [[0.0, 0.0], [lift.x, lift.y], [0.0, 0.0], [lift.x, lift.y]]
		"fall":
			# her own fall: down onto her belly, then over on her side, the pot tipping, one hand reaching on ahead
			# ("Has everyone eaten?")
			var e: float = sm.call(0.0, .5, ph_)
			var over: float = sm.call(.4, 1.0, ph_)
			add["body"] = Vector3(0, -.42 * e - .1 * over, .08 * e)
			rot["body"] = Vector3(.1 * e, 0, .32 * over)
			rot["neck"] = Vector3(.4 * e, .22 * over, 0)
			rot["head"] = Vector3(.2 * e, 0, .25 * over)
			rot["jaw"] = Vector3(.1 + .3 * e, 0, 0)
			rot["pot"] = Vector3(.1 * e, 0, .3 * over)
			feet = [[-.1 * e, 0.0], [.35 * over, 0.0], [.1 * e, 0.0], [-.05 * e, 0.0]]
	return feet


## The Sand Choir: the cantors Ivo, Osk and Sunniva of the Beacon of the Swift Cast, who finished the verse in the
## dark when the beacon was thrown down, and started it again, and have sung it for forty years (bible, Foes: the
## great ones in full). A great worm of sand-scoured plate, its fore third reared up tall as a singer stands, the
## rest laid along the dunes. Its one idea is the mouth: round, always open, singing, and about its rim the three
## cantors' faces, hooded, their own mouths open on the same note. The faces open outward with the verse; the
## throat behind them burns with the Rust Dunes' warning hue (the gap: shoot into the mouth). Its rings are plate.
const CHOIR_SPINE := [Vector3(0, .14, -3.3), Vector3(0, .18, -2.7), Vector3(0, .22, -2.1), Vector3(0, .28, -1.5), Vector3(0, .34, -.9),
	Vector3(0, .42, -.4), Vector3(0, .7, 0), Vector3(0, 1.25, .22), Vector3(0, 1.8, .34), Vector3(0, 2.22, .42)]
const CHOIR_R := [.12, .2, .27, .33, .38, .42, .44, .44, .43, .44]
const CHOIR_BONES := ["t4", "t3", "t2", "t1", "t0", "body", "n0", "n1", "n2", "head"]


static func sand_choir() -> Dictionary:
	var B := [["body", "", CHOIR_SPINE[5]]]
	for i in range(6, 10):   # up the reared neck to the head
		B.append([CHOIR_BONES[i], CHOIR_BONES[i - 1], CHOIR_SPINE[i]])
	for i in range(4, -1, -1):   # back along the tail
		B.append([CHOIR_BONES[i], CHOIR_BONES[i + 1], CHOIR_SPINE[i]])
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	# the body, joint to joint, and a ring of plate at each
	for i in 9:   # (each stretch hangs from the bone at its end nearer the body: the tail's from the tail, the neck's from the neck)
		var hb: String = CHOIR_BONES[i] if i < 5 else CHOIR_BONES[i + 1]
		cap.call(hb, CHOIR_SPINE[i], CHOIR_SPINE[i + 1], CHOIR_R[i], CHOIR_R[i + 1])
	cap.call("t4", CHOIR_SPINE[0], CHOIR_SPINE[0] + Vector3(0, -.03, -.4), CHOIR_R[0], .02)   # the tail's end
	for i in 10:
		var c: Vector3 = CHOIR_SPINE[i]
		var d: Vector3 = ((CHOIR_SPINE[mini(i + 1, 9)] as Vector3) - (CHOIR_SPINE[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := Vector3.RIGHT
		var up := d.cross(side).normalized()
		var r: float = CHOIR_R[i] * 1.02
		var nseg := 12
		for q in nseg:
			var a0 := TAU * q / nseg
			var a1 := TAU * (q + 1) / nseg
			var p0 := c + (side * cos(a0) + up * sin(a0)) * r
			var p1 := c + (side * cos(a1) + up * sin(a1)) * r
			if p0.y < .04 and p1.y < .04:
				continue
			cap.call(CHOIR_BONES[i], p0, p1, .05 * (r / .44) + .02, .05 * (r / .44) + .02, 1)
	# the mouth: round, open, facing ahead and a little up
	var H: Vector3 = CHOIR_SPINE[9]
	var fw := Vector3(0, .5, .87)
	var upm := Vector3(0, .87, -.5)
	var M := H + fw * .4
	# (a ring of parts, not one round head: melted into a solid, the mouth was shut)
	cap.call("head", H - fw * .32, H - fw * .32, .34, .34)   # the back of the head, where the neck meets it
	for q in 14:   # the lip of the mouth all round, thick, the throat's fire behind it
		var a0 := TAU * q / 14.0
		var a1 := TAU * (q + 1) / 14.0
		var r0 := Vector3.RIGHT * cos(a0) + upm * sin(a0)
		var r1 := Vector3.RIGHT * cos(a1) + upm * sin(a1)
		cap.call("head", H - fw * .2 + r0 * .3, M + r0 * .3, .14, .12)
		cap.call("head", M + r0 * .3, M + r1 * .3, .11, .11)
	cap.call("head", M - fw * .1, M - fw * .1, .2, .2, 3, true)   # the throat, burning, filling the ring
	for q in 16:   # teeth round the rim, pointing in
		var a := TAU * q / 16.0
		var rad := Vector3.RIGHT * cos(a) + upm * sin(a)
		cap.call("head", M + rad * .24 + fw * .02, M + rad * .13 + fw * .06, .028, .005, 7, true)
	for i in 3:
		var a := PI / 2.0 + TAU * i / 3.0
		var rad := Vector3.RIGHT * cos(a) + upm * sin(a)
		var tan := -Vector3.RIGHT * sin(a) + upm * cos(a)
		var L := "lip%d" % i
		B.append([L, "head", M + rad * .32 - fw * .05])
		# a lip of the mouth, and on it a cantor's face looking out ahead, hooded, singing
		var F := M + rad * .5 - fw * .06
		cap.call(L, M + rad * .34 - fw * .12, F - fw * .04, .14, .12)
		cap.call(L, F - fw * .02, F + fw * .14, .11, .1, 11)   # the face, standing out of its hood
		cap.call(L, F + rad * .1 - fw * .16, F + rad * .1 - fw * .05, .1, .09, 9)   # the hood, over and behind it
		for e in [-1.0, 1.0]:
			var E: Vector3 = F + fw * .22 + tan * float(e) * .045 + rad * .025
			cap.call(L, E, E, .026, .026, 2, true)
			cap.call(L, E + fw * .018, E + fw * .018, .014, .014, 3, true)
		var Mo := F + fw * .22 - rad * .05
		cap.call(L, Mo, Mo - rad * .02, .032, .028, 2, true)   # its mouth, open on the note
	return {"key": "gchoir", "warn": Color("f2c230"), "pupil": 0.0, "hide": Color(2.2, 1.55, 1.1), "cloth": Color(.8, .7, .58), "flesh": Color(1.0, .86, .72),
		"grain": .7, "cell": .03, "k": .055, "sigma": .04, "bones": B, "caps": C, "legs": [], "run_at": 3.0,
		"gaits": {"stand": {"v": 0.0, "f": .3, "duty": 1.0, "off": []}, "walk": {"v": 2.0, "f": .5, "duty": 1.0, "off": []},
			"run": {"v": 5.0, "f": .8, "duty": 1.0, "off": []}, "strike": {"v": 0.0, "f": 1.0 / 1.5, "duty": 1.0, "off": []}, "fall": {"v": 0.0, "f": 1.0 / 2.6, "duty": 1.0, "off": []}}}


## It sways as it sings, the lips opening on each beat of the verse; going, a wave runs back along the tail over
## the sand; to loose its bolts it draws back and throws its mouth forward, wide.
static func sand_choir_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var sm := SculptForm._sm
	var a := ph_ * TAU
	var mv := 0.0 if g == "stand" or g == "strike" else (1.0 if g == "walk" else 1.6)
	var sing := .5 + .5 * sin(a * 3.0)   # three beats to the cycle: the verse
	var wide := 0.0
	var back := 0.0
	if g == "strike":
		back = sm.call(0.0, .45, ph_) * (1.0 - sm.call(.5, .62, ph_))
		wide = sm.call(.35, .55, ph_) * (1.0 - sm.call(.85, 1.0, ph_))
	if g == "fall":
		# its own fall: the verse stops; the reared front sways, then comes down along the sand, the mouth shutting
		var e: float = sm.call(.1, .75, ph_)
		var sway: float = sin(minf(ph_ / .3, 1.0) * PI)
		rot["n0"] = Vector3(.55 * e, .12 * sway, 0)
		rot["n1"] = Vector3(.5 * e, .1 * sway, .1 * e)
		rot["n2"] = Vector3(.35 * e, 0, 0)
		rot["head"] = Vector3(.25 * e, 0, .2 * e)
		for i in 5:
			rot[CHOIR_BONES[i]] = Vector3(0, .12 * (1.0 - e) * sin(PI * ph_ * 2.0 - i), 0)
		for i in 3:
			var an := PI / 2.0 + TAU * i / 3.0
			var tan := -Vector3.RIGHT * sin(an) + Vector3(0, .87, -.5) * cos(an)
			rot["lip%d" % i] = Basis(tan.normalized(), -.3 * (1.0 - e)).get_euler(EULER_ORDER_XYZ)
		return []
	for i in 5:   # the tail: a wave going back along it, side to side
		rot[CHOIR_BONES[i]] = Vector3(0, (.08 + .14 * mv) * sin(a * (1.0 + mv * .5) - (5 - i) * .9), 0)
	rot["body"] = Vector3(0, .06 * sin(a), 0)
	rot["n0"] = Vector3(.1 * back, .08 * sin(a + .5) + .05 * mv * sin(a * 1.5), .04 * sin(a))
	rot["n1"] = Vector3(.15 * back - .1 * wide, .06 * sin(a + 1.0), 0)
	rot["n2"] = Vector3(.2 * back - .25 * wide, .05 * sin(a + 1.5), 0)
	rot["head"] = Vector3(-.1 * back + .15 * wide, 0, .05 * sin(a + 2.0))
	var fw := Vector3(0, .5, .87)
	var upm := Vector3(0, .87, -.5)
	for i in 3:
		var an := PI / 2.0 + TAU * i / 3.0
		var tan := -Vector3.RIGHT * sin(an) + upm * cos(an)
		var open := .12 + .2 * sing + .45 * wide
		rot["lip%d" % i] = Basis(tan.normalized(), -open).get_euler(EULER_ORDER_XYZ)
	return []


## The Basalt Idol: High Warden Ottokar, the proudest man in the Order, who had his face gilded to shine back the
## fire of the Beacon of the Oath, and who turned his face to the wall rather than be seen afraid when the fire was
## put out; he has never turned round (bible, Foes: the great ones in full). The Gilt Idol's shape grown to a
## colossus: a hunched giant of basalt, its bulk stacked in columns of stone over the shoulders, back and thighs (the
## shell that turns rounds), its joints bare and wet and dark between them (the gap). His gilded face is the one
## idea: turned away over his shoulder, a hand half raised before it; he never looks at you (no_look), even as he
## strikes.
static func basalt_idol() -> Dictionary:
	var B := [["body", "", Vector3(0, 1.0, 0)], ["pelvis", "body", Vector3(0, 1.0, 0)], ["spine", "pelvis", Vector3(0, 1.3, .0)],
		["chest", "spine", Vector3(0, 1.6, .06)], ["neck", "chest", Vector3(0, 1.86, .16)], ["head", "neck", Vector3(0, 1.98, .22)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 0, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("pelvis", Vector3(-.17, 1.0, 0), Vector3(.17, 1.0, 0), .19, .19)
	cap.call("pelvis", Vector3(0, 1.02, 0), Vector3(0, 1.34, .02), .22, .24)
	cap.call("chest", Vector3(0, 1.4, .05), Vector3(0, 1.68, .08), .3, .32)
	cap.call("chest", Vector3(0, 1.72, -.1), Vector3(0, 1.7, -.1), .28, .28)   # the hunch
	for s in [-1.0, 1.0]:
		cap.call("chest", Vector3(s * .34, 1.74, .04), Vector3(s * .34, 1.72, .04), .2, .2)
	# the columns: stone stacked in six-sided posts over the shoulders and down the back, each its own height
	var cols := []
	for i in 7:
		cols.append([-.3 + i * .1, -.24 - .04 * absf(i - 3.0), 1.38 + .06 * sin(i * 2.3), 1.96 - .07 * absf(i - 3.0) + .05 * cos(i * 1.7), .065])
	for s in [-1.0, 1.0]:
		for i in 3:   # over each shoulder, leaning out
			cols.append([s * (.3 + i * .07), .05 - i * .08, 1.66, 2.0 - i * .07, .06])
	for c in cols:
		var x: float = c[0]
		var z: float = c[1]
		var b0 := "chest" if c[2] > 1.5 else "spine"
		cap.call(b0, Vector3(x, c[2], z), Vector3(x * 1.04, c[3], z - .03), c[4], c[4] * .92, 0, true)   # set whole, not melted, so each post reads
		cap.call(b0, Vector3(x * 1.04, c[3] - .02, z - .03), Vector3(x * 1.04, c[3] + .015, z - .03), c[4] * .8, c[4] * .5, 1, true)   # its weathered top, pale
	cap.call("neck", Vector3(0, 1.78, .1), Vector3(0, 1.94, .18), .13, .12)
	cap.call("head", Vector3(0, 2.02, .2), Vector3(0, 2.02, .24), .16, .155)
	# the gilded face, set on the stone whole (gold is never melted into it): proud, still, the eyes lit
	cap.call("head", Vector3(0, 2.05, .31), Vector3(0, 1.98, .32), .13, .115, 8, true)
	cap.call("head", Vector3(0, 2.07, .44), Vector3(0, 1.98, .455), .026, .034, 8, true)   # the nose
	cap.call("head", Vector3(-.08, 2.1, .41), Vector3(.08, 2.1, .41), .026, .026, 8, true)   # the brow
	cap.call("head", Vector3(-.04, 1.925, .43), Vector3(.04, 1.925, .43), .017, .017, 8, true)   # the lips, pressed shut
	cap.call("head", Vector3(0, 1.88, .38), Vector3(0, 1.86, .34), .05, .05, 8, true)   # the chin, raised
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .05, 2.055, .425), Vector3(s * .05, 2.055, .425), .018, .018, 3, true)
	var legs := []
	var arms := []
	SculptForm._biped_limbs(B, cap, legs, arms, {"hip": Vector3(.2, .98, 0), "knee": Vector3(.23, .56, .07), "ankle": Vector3(.23, .1, -.03),
		"toe": Vector3(.23, .02, .2), "r": [.19, .13, .11, .12, .09, .1], "m": [0, 0, 0, 0], "knob": 2, "lift": .1,
		"shoulder": Vector3(.42, 1.7, .04), "elbow": Vector3(.52, 1.26, .1), "wrist": Vector3(.54, .86, .2),
		"fingers": Vector3(.55, .7, .26), "a": [.15, .12, .12, .095], "bone": 0})
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		# stone laid over the bulk of each limb, the joints left bare between
		cap.call("thigh" + S, Vector3(s * .2, .94, .06), Vector3(s * .23, .66, .12), .15, .13)
		cap.call("arm" + S, Vector3(s * .45, 1.62, .06), Vector3(s * .5, 1.36, .1), .14, .12)
		cap.call("fore" + S, Vector3(s * .525, 1.16, .13), Vector3(s * .54, .94, .19), .13, .12)
		cap.call("fore" + S, Vector3(s * .52, 1.08, .14), Vector3(s * .53, .98, .17), .125, .12, 8, true)   # a gold band
	return {"key": "gbasalt", "warn": Color("e0762e"), "hide": Color(.68, .68, .8), "no_look": true, "cell": .026, "k": .05, "sigma": .034,
		"bones": B, "caps": C, "legs": legs, "arms": arms, "run_at": 4.0,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 5.0, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.6, "f": .62, "duty": .7, "off": [0, .5]},
			"run": {"v": 3.4, "f": 1.1, "duty": .45, "off": [0, .5]},
			"strike": {"v": 0.0, "f": 1.0 / 1.2, "duty": 1.0, "off": [0, 0]}, "fall": {"v": 0.0, "f": 1.0 / 2.4, "duty": 1.0, "off": [0, 0]}}}


## He goes slowly, rolling, his face kept turned aside over his left shoulder and his left hand before it. His slam:
## both fists raised over his head and brought down; even then his face stays turned away.
static func basalt_idol_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	var sm := SculptForm._sm
	var a := ph_ * TAU
	var away := Vector3(.12, -1.15, .1)   # the face turned to the wall
	match g:
		"stand":
			add["chest"] = Vector3(0, .012 * sin(a * 2.0), 0)
			rot["spine"] = Vector3(.12, -.12, 0)
			rot["neck"] = Vector3(0, -.2, 0)
			rot["head"] = away + Vector3(.03 * sin(a), .05 * sin(a * .5), 0)
			hands.append_array([[0, Vector3(-.36, 1.7 + .02 * sin(a), .42), Vector3(-1, -.3, -.5)], [1, Vector3(.58, .92, .22), Vector3(1, 0, -.5)]])
		"walk":
			add["body"] = Vector3(0, -.035 * cos(a * 2.0) - .04, 0)
			rot["body"] = Vector3(0, .05 * sin(a), .07 * sin(a))
			rot["spine"] = Vector3(.14, -.12, 0)
			rot["chest"] = Vector3(0, -.08 * sin(a), 0)
			rot["neck"] = Vector3(0, -.2, 0)
			rot["head"] = away
			hands.append_array([[0, Vector3(-.36, 1.66, .42), Vector3(-1, -.3, -.5)], [1, Vector3(.58, .94, .22 + .16 * sin(a)), Vector3(1, 0, -.5)]])
		"run":
			add["body"] = Vector3(0, -.05 * cos(a * 2.0) - .08, 0)
			rot["body"] = Vector3(0, .08 * sin(a), .08 * sin(a))
			rot["spine"] = Vector3(.26, -.1, 0)
			rot["neck"] = Vector3(0, -.2, 0)
			rot["head"] = away + Vector3(-.15, 0, 0)
			hands.append_array([[0, Vector3(-.4, 1.5, .4), Vector3(-1, -.3, -.5)], [1, Vector3(.58, 1.0, .22 + .32 * sin(a)), Vector3(1, 0, -1)]])
		"strike":
			var up: float = sm.call(0.0, .45, ph_) * (1.0 - sm.call(.5, .6, ph_))
			var down: float = sm.call(.5, .6, ph_) * (1.0 - sm.call(.85, 1.0, ph_))
			add["body"] = Vector3(0, .06 * up - .16 * down, 0)
			rot["spine"] = Vector3(.12 - .3 * up + .45 * down, -.12, 0)
			rot["neck"] = Vector3(0, -.2, 0)
			rot["head"] = away
			var over := Vector3(0, 2.6, .2)
			var ground := Vector3(0, .5, .9)
			for i in 2:
				var s := -1.0 if i == 0 else 1.0
				var rest := Vector3(s * .58, .92, .22)
				var at := rest.lerp(over + Vector3(s * .22, 0, 0), up).lerp(ground + Vector3(s * .25, 0, 0), down)
				hands.append([i, at, Vector3(s, 0, -.5)])
		"fall":
			# his own fall: to his knees, then forward onto his right hand; the left stays before his face, and the
			# face stays turned to the wall ("Do not look at me like that")
			var kneel: float = sm.call(0.0, .45, ph_)
			var fwd: float = sm.call(.4, .9, ph_)
			add["body"] = Vector3(0, -.5 * kneel - .08 * fwd, .12 * kneel + .1 * fwd)
			rot["body"] = Vector3(.15 * kneel + .35 * fwd, 0, 0)
			rot["spine"] = Vector3(.12 + .2 * fwd, -.12, 0)
			rot["neck"] = Vector3(.2 * fwd, -.2, 0)
			rot["head"] = away + Vector3(.2 * fwd, 0, 0)
			hands.append([0, Vector3(-.36, 1.7 - .6 * kneel - .25 * fwd, .42 + .2 * kneel + .25 * fwd), Vector3(-1, -.3, -.5)])
			hands.append([1, Vector3(.58, .92, .22).lerp(Vector3(.45, .12 + .35 * (1.0 - fwd), .9), kneel), Vector3(1, 0, -.5)])
	return []


## The Long Watcher: Sister Maelis, who sat one night by every new grave so no one was buried unwatched, and stopped
## sleeping when the dead came faster than she could watch them. The first of the Unseen, and the tallest: starved
## thin under a sister's habit gone to rags, a veil down her back, a wimple round a face whose eyes never close, lit
## in the Unseen's violet. A stub of vigil candle still burns in her right hand; her graveside stool is roped to her
## back (the bible's lair: "open graves, each with a stool beside it"); prayer beads hang from her long left hand.
static func watcher() -> Dictionary:
	var B := []
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 11, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var k := 1.25
	var h := 1.15
	var lean := .5
	var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * k, h + y * k, z * k)
	_starved(B, cap, h, k, 1.35, lean)
	# the face: long and pale inside the wimple, the eyes wide and lidless, the mouth a thin line
	var HC: Vector3 = P.call(0, .86, lean * .28 + .016)
	cap.call("head", HC + Vector3(0, .06, -.03), HC + Vector3(0, -.08, .03), .1, .085)
	cap.call("head", HC + Vector3(0, -.12, .04), HC + Vector3(0, -.15, .05), .058, .044)   # the long chin
	for sd in [-1.0, 1.0]:
		cap.call("head", HC + Vector3(sd * .042, .005, .078), HC + Vector3(sd * .042, .005, .078), .03, .03, 2, true)   # the sockets, sunk
		cap.call("head", HC + Vector3(sd * .042, .005, .095), HC + Vector3(sd * .042, .005, .095), .019, .019, 3, true)   # the eyes, never shut
		cap.call("head", HC + Vector3(sd * .07, -.05, .07), HC + Vector3(sd * .06, -.1, .06), .022, .016)   # the cheekbones
	cap.call("jaw", HC + Vector3(-.025, -.1, .09), HC + Vector3(.025, -.1, .09), .006, .006, 2, true)   # the mouth, pressed thin
	# the wimple close round the face, linen gone yellow; the veil over it and down her back
	cap.call("head", HC + Vector3(0, .115, -.02), HC + Vector3(0, .1, -.1), .1, .11, 9)
	for sd in [-1.0, 1.0]:
		cap.call("head", HC + Vector3(sd * .1, .06, .02), HC + Vector3(sd * .085, -.14, .0), .032, .04, 1)
		cap.call("head", HC + Vector3(sd * .12, .08, -.05), HC + Vector3(sd * .13, -.16, -.1), .04, .045, 9)   # the veil's fall
	cap.call("neck", HC + Vector3(0, -.19, .02), HC + Vector3(0, -.2, -.06), .07, .08, 1)   # the wimple under the chin
	for i in 5:   # the veil down her back, in strips
		var x := (i - 2.0) * .06
		cap.call("chest", P.call(x, .64, lean * .2 - .14), P.call(x * 1.3, .26 + .04 * sin(i * 2.1), lean * .06 - .19), .045, .03, 9)
	# the habit: a narrow bodice, the skirt in long torn strips to the shins, a cord at the waist
	cap.call("chest", P.call(0, .4, lean * .1 + .01), P.call(0, .58, lean * .17), .13 * k + .025, .12 * k + .025, 9)
	cap.call("spine", P.call(0, .16, lean * .03), P.call(0, .34, lean * .09), .1 * k + .02, .1 * k + .025, 9)
	cap.call("spine", P.call(-.12, .2, .07), P.call(.12, .2, .07), .018, .018, 4)   # the cord
	cap.call("spine", P.call(.1, .2, .09), P.call(.12, -.15, .1), .012, .008, 4)   # its end, hanging
	for i in 14:   # overlapping, so it reads as one skirt torn at the hem
		var t := i / 14.0 * TAU
		var dir := Vector3(sin(t), 0, cos(t) * .85)
		var hem := -.5 - .14 * absf(sin(t * 2.5 + 1.0))
		cap.call("body", P.call(0, .06, 0) + dir * .12 * k, P.call(0, hem, 0) + dir * .19 * k, .06, .05, 9)
	# the sleeves, wide and torn at the elbow
	for sd in [-1.0, 1.0]:
		var Sd := "L" if sd < 0 else "R"
		var sh: Vector3 = P.call(sd * .2, .58, lean * .17)
		var el: Vector3 = sh + Vector3(sd * .04, -1.35 * .42, .04) * k
		cap.call("arm" + Sd, sh, el, .07, .085, 9)
	var wrR: Vector3 = P.call(.2, .58, lean * .17) + Vector3(.04, -1.35 * .82, .1) * k
	var wrL: Vector3 = P.call(-.2, .58, lean * .17) + Vector3(-.04, -1.35 * .82, .1) * k
	# the vigil candle, a stub in her right fist, still lit
	cap.call("hand" + "R", wrR + Vector3(0, -.1, .07), wrR + Vector3(0, .04, .07), .042, .04, 1, true)
	cap.call("hand" + "R", wrR + Vector3(0, .05, .07), wrR + Vector3(0, .05, .07), .03, .03, 1, true)   # the wax run down
	cap.call("hand" + "R", wrR + Vector3(0, .09, .07), wrR + Vector3(0, .2, .07), .024, .003, 3, true)   # the flame
	# the beads, hanging from her left hand
	for i in 7:
		var bp: Vector3 = wrL + Vector3(0, -.12 - i * .035, .03 + .01 * sin(i * 1.3))
		cap.call("hand" + "L", bp, bp, .012, .012, 5, true)
	cap.call("hand" + "L", wrL + Vector3(0, -.38, .03), wrL + Vector3(0, -.42, .03), .014, .014, 6, true)   # its little iron sign
	# her stool, roped to her back: a round seat, three legs standing up past her shoulders
	var st: Vector3 = P.call(0, .42, lean * .1 - .24)
	cap.call("chest", st + Vector3(0, -.05, -.02), st + Vector3(0, .05, -.02), .13, .13, 5, true)
	for i in 3:
		var t := i / 3.0 * TAU + .5
		var f := st + Vector3(sin(t) * .09, .04, -.02 + cos(t) * .03)
		cap.call("chest", f, f + Vector3(sin(t) * .06, .36, -.06 + cos(t) * .02), .02, .016, 5, true)
	for sd in [-1.0, 1.0]:   # the rope over each shoulder
		cap.call("chest", P.call(sd * .14, .6, lean * .17 - .08), P.call(sd * .1, .4, lean * .1 + .12), .012, .012, 4)
	# long legs on bare feet, under the rags
	var legs := []
	for sd in [-1.0, 1.0]:
		var Sd := "L" if sd < 0 else "R"
		var hip := Vector3(sd * .12, h, 0)
		var knee := Vector3(sd * .13, h * .5, .05)
		var ank := Vector3(sd * .13, .08, -.03)
		B.append(["thigh" + Sd, "body", hip])
		B.append(["shin" + Sd, "thigh" + Sd, knee])
		B.append(["foot" + Sd, "shin" + Sd, ank])
		cap.call("thigh" + Sd, hip, knee, .075, .05)
		cap.call("shin" + Sd, knee, knee, .052, .052)
		cap.call("shin" + Sd, knee, ank, .045, .03)
		cap.call("foot" + Sd, ank, Vector3(sd * .13, .025, .17), .037, .031)
		for t in 4:
			cap.call("foot" + Sd, Vector3(sd * (.11 + t * .014), .02, .16), Vector3(sd * (.11 + t * .014), .015, .22), .012, .009)
		legs.append({"chain": ["thigh" + Sd, "shin" + Sd, "foot" + Sd], "home": Vector2(sd * .13, .04), "up": Vector3(0, .06, -.12),
			"pole": Vector3(0, 0, 1), "lift": .12, "end": Vector3(sd * .13, 0, .19)})
	return {"key": "gwatch", "warn": Color("9a5cc8"), "pupil": 0.0, "grain": .9, "cell": .018, "k": .035, "sigma": .024,
		"flesh": Color(.9, .9, .96), "cloth": Color(.34, .32, .33),
		"bones": B, "caps": C, "legs": legs, "tall": 2.6, "run_at": 3.6,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 6.0, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.5, "f": .55, "duty": .62, "off": [0, .5]},
			"run": {"v": 5.5, "f": 1.05, "duty": .4, "off": [0, .5]},
			"strike": {"v": 0.0, "f": 1.0 / 1.1, "duty": 1.0, "off": [0, 0]}, "fall": {"v": 0.0, "f": 1.0 / 2.4, "duty": 1.0, "off": [0, 0]}}}


## Idle she stands bowed as at the foot of a grave, the candle held up before her. She walks in long slow strides,
## the candle kept level, the beads swinging. Her strike: her head comes up and straightens (she is watching you now),
## the long left arm rises over the first half, and lands at the half-way mark as she lunges and the hand closes.
static func watcher_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var sm := SculptForm._sm
	# the candle arm: the elbow in, the fist brought up before her breast, held level whatever she does
	rot["armR"] = Vector3(-.55, 0, .15)
	rot["foreR"] = Vector3(-1.65, 0, .4)
	rot["handR"] = Vector3(-.5, 0, 0)
	rot["armL"] = Vector3(0, 0, -.06)
	rot["foreL"] = Vector3(-.15, 0, 0)
	rot["handL"] = Vector3(.15, 0, 0)
	match g:
		"stand":
			rot["chest"] = Vector3(.14, 0, 0)
			rot["neck"] = Vector3(.2, 0, 0)
			rot["head"] = Vector3(.3 + .03 * sin(a), .04 * sin(a * .5), .12)   # bowed over the grave
			add["chest"] = Vector3(0, .008 * sin(a * 2.0), 0)
		"walk", "run":
			var r := 1.0 if g == "run" else .5
			add["body"] = Vector3(0, -.03 * r + .02 * cos(a * 2.0), 0)
			rot["body"] = Vector3(.04 + .06 * r, .07 * sin(a), 0)
			rot["chest"] = Vector3(.1 * r, -.07 * sin(a), 0)
			rot["head"] = Vector3(.18, .05 * sin(a), .3)   # laid over, as all her kind
			rot["armL"] = Vector3(.15 * r + .12 * sin(a + PI), 0, -.06)
			rot["handL"] = Vector3(.15 + .15 * sin(a * 2.0), 0, 0)
		"strike":
			var up: float = sm.call(0.0, .42, ph_) * (1.0 - sm.call(.8, 1.0, ph_))
			var go: float = sm.call(.42, .52, ph_) * (1.0 - sm.call(.8, 1.0, ph_))
			add["body"] = Vector3(0, -.04 * go, .35 * go)
			rot["body"] = Vector3(.12 * go, 0, 0)
			rot["chest"] = Vector3(-.08 * up + .35 * go, 0, 0)
			rot["head"] = Vector3(.3 * (1.0 - up) - .1 * go, 0, .12 * (1.0 - up))   # up and straight: she looks at you
			rot["armL"] = Vector3(-2.2 * up + .9 * go, 0, -.06 - .25 * up)
			rot["foreL"] = Vector3(-.15 - .4 * up + .2 * go, 0, 0)
			rot["handL"] = Vector3(.15 + .9 * go, 0, 0)
		"fall":
			# her own fall: she sinks to her knees as at a graveside and bows over the candle, still held
			# ("I only looked away once")
			var kneel: float = sm.call(0.0, .5, ph_)
			var bow: float = sm.call(.35, 1.0, ph_)
			add["body"] = Vector3(0, -.62 * kneel, .1 * kneel)
			rot["body"] = Vector3(.1 * kneel + .25 * bow, 0, 0)
			rot["chest"] = Vector3(.2 * bow, 0, 0)
			rot["neck"] = Vector3(.3 * bow, 0, 0)
			rot["head"] = Vector3(.3 + .4 * bow, 0, .12 + .2 * bow)
			rot["armL"] = Vector3(.1 * bow, 0, -.1)
			rot["foreR"] = Vector3(-1.65 + .35 * bow, 0, .4)
	return []


## The Tar Mother: Agathe, who led the last children out of the marsh, counted them, found three short, and went back.
## She found them. She is carrying them still. A spider's body of wet tar on eight long legs, and out of its front a
## woman's body risen to the waist, thin, grey with the tar, her hair run together into it, her mouth open (she sang,
## and counts). She holds one child to her breast in both arms; the rest of her brood are sunk in the mound of tar on
## her back, their small heads and hands up out of it, held, never dropped. Its eyes are the marsh's warning green.
static func tar_mother() -> Dictionary:
	var B := [["body", "", Vector3(0, 1.0, .15)], ["abdomen", "body", Vector3(0, 1.08, -.3)], ["spine", "body", Vector3(0, 1.15, .42)],
		["chest", "spine", Vector3(0, 1.45, .56)], ["neck", "chest", Vector3(0, 1.68, .62)], ["head", "neck", Vector3(0, 1.78, .66)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 2, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	# the fore body: a low hump of tar she rises from
	cap.call("body", Vector3(0, 1.0, .4), Vector3(0, 1.02, -.05), .27, .29)
	cap.call("body", Vector3(0, .86, .3), Vector3(0, .86, 0), .17, .18)
	# the mound on her back, wet and heaped, hung low behind; tar drips from under it
	cap.call("abdomen", Vector3(0, 1.02, -.12), Vector3(0, 1.05, -.24), .12, .16)
	cap.call("abdomen", Vector3(0, 1.15, -.38), Vector3(0, 1.1, -1.0), .5, .38)
	cap.call("abdomen", Vector3(0, 1.05, -1.05), Vector3(0, .95, -1.2), .28, .1)
	for sd in [-1.0, 1.0]:
		cap.call("abdomen", Vector3(sd * .2, 1.25, -.5), Vector3(sd * .15, 1.2, -.9), .22, .15)
	for i in 9:
		var an := i * 2.39996
		var p := Vector3(cos(an) * .28, .72, -.4 - .07 * i)
		cap.call("abdomen", p + Vector3(0, .06, 0), p + Vector3(0, -.08 - .06 * absf(sin(an * 3.0)), 0), .03, .008)
	# her brood, sunk in the mound: a small head here, a hand up there, all still held
	var kids := [[-.18, -.5, 1.0, true], [.2, -.62, .95, false], [0.0, -.8, 1.0, true], [-.24, -.92, .8, true], [.22, -.98, .85, false], [.05, -.42, .9, false]]
	for kd in kids:
		var x: float = kd[0]
		var z: float = kd[1]
		var up := Vector3(x * .9, .9, z * .25 + .1).normalized()
		var on := Vector3(x, 1.12 + .42 * sqrt(maxf(0.0, 1.0 - pow(x / .55, 2.0) - pow((z + .7) / .6, 2.0))), z)
		var hk: float = .1 * float(kd[2])
		cap.call("abdomen", on - up * .02, on + up * hk * .9, hk, hk * 1.05, 11)   # a head, half under
		for sd in [-1.0, 1.0]:
			cap.call("abdomen", on + up * hk + Vector3(sd * hk * .4, 0, hk * .8), on + up * hk + Vector3(sd * hk * .4, 0, hk * .8), hk * .2, hk * .2, 2, true)
			cap.call("abdomen", on + up * hk + Vector3(sd * hk * .4, 0, hk * .93), on + up * hk + Vector3(sd * hk * .4, 0, hk * .93), hk * .07, hk * .07, 3, true)
		if kd[3]:   # a small arm up out of the tar, the hand open
			var side := Vector3(1.0 if x >= 0.0 else -1.0, 0, 0)
			var sh := on + side * hk * 1.4
			var hand := sh + up * .22 + side * .05 + Vector3(0, 0, .04)
			cap.call("abdomen", sh, hand, .025, .018, 11)
			cap.call("abdomen", hand, hand + up * .05, .026, .02, 11)
	# Agathe: thin and grey, risen to the waist, a dark dress gone to tar on her, her hair run down into her back
	cap.call("spine", Vector3(0, 1.1, .4), Vector3(0, 1.36, .52), .15, .12, 11)
	cap.call("spine", Vector3(0, 1.06, .38), Vector3(0, 1.3, .5), .18, .14)   # where the tar takes her
	cap.call("chest", Vector3(0, 1.38, .54), Vector3(0, 1.58, .6), .14, .15, 9)
	for sd in [-1.0, 1.0]:
		cap.call("chest", Vector3(sd * .05, 1.62, .62), Vector3(sd * .17, 1.6, .58), .04, .05, 11)   # the collarbones
	cap.call("neck", Vector3(0, 1.6, .6), Vector3(0, 1.74, .65), .05, .045, 11)
	var HC := Vector3(0, 1.82, .68)
	cap.call("head", HC + Vector3(0, .04, -.02), HC + Vector3(0, -.05, .02), .095, .08, 11)
	cap.call("head", HC + Vector3(0, -.08, .04), HC + Vector3(0, -.1, .05), .05, .04, 11)   # the chin, the jaw hung open
	for sd in [-1.0, 1.0]:
		cap.call("head", HC + Vector3(sd * .036, .005, .075), HC + Vector3(sd * .036, .005, .075), .024, .022, 2, true)   # the sockets
		cap.call("head", HC + Vector3(sd * .036, .005, .09), HC + Vector3(sd * .036, .005, .09), .007, .007, 3, true)
		cap.call("head", HC + Vector3(sd * .06, -.04, .06), HC + Vector3(sd * .05, -.08, .06), .02, .016, 11)   # cheekbones
	cap.call("head", HC + Vector3(0, -.06, .085), HC + Vector3(0, -.075, .08), .022, .018, 2, true)   # the mouth, open: she sang
	cap.call("head", HC + Vector3(0, .06, -.04), HC + Vector3(0, .02, -.1), .1, .09)   # the hair, tar
	for i in 5:
		var x := (i - 2.0) * .045
		cap.call("head", HC + Vector3(x, .02, -.08), HC + Vector3(x * 1.6, -.2, -.14), .04, .03)
		cap.call("chest", Vector3(x * 1.6, 1.62, .46), Vector3(x * 2.2, 1.2, .2), .035, .06)   # run down her back into the mound
	# her arms round the child at her breast
	var held := Vector3(0, 1.44, .78)
	for sd in [-1.0, 1.0]:
		var Sd := "L" if sd < 0 else "R"
		var sh := Vector3(sd * .18, 1.6, .57)
		var el := Vector3(sd * .22, 1.36, .7)
		var wr := Vector3(-sd * .08, 1.42, .88)
		B.append(["arm" + Sd, "chest", sh])
		B.append(["fore" + Sd, "arm" + Sd, el])
		B.append(["hand" + Sd, "fore" + Sd, wr])
		cap.call("arm" + Sd, sh, el, .045, .035, 11)
		cap.call("fore" + Sd, el, wr, .034, .027, 11)
		cap.call("hand" + Sd, wr, wr + Vector3(-sd * .07, .01, -.02), .03, .022, 11)
	cap.call("chest", held + Vector3(0, -.06, -.02), held + Vector3(0, .06, .0), .09, .085, 2)   # the child, wrapped in tar
	cap.call("chest", held + Vector3(.02, .13, -.01), held + Vector3(.02, .13, -.01), .06, .06, 11)   # its head, on her shoulder
	# eight legs of tar, long and high-kneed, bone showing at the knees where the tar has run off
	var legs := []
	var walk_off := []
	var run_off := []
	var reach := [1.2, 1.0, .95, 1.1]
	var ang := [.75, .28, -.22, -.7]
	for i in 4:
		for sd in [-1.0, 1.0]:
			var S := ("L" if sd < 0 else "R") + str(i)
			var dir := Vector3(sd * cos(ang[i]), 0, sin(ang[i]))
			var hip := Vector3(sd * .22, .98, .32 - i * .12)
			var knee: Vector3 = hip + dir * (.6 * reach[i]) + Vector3(0, .42, 0)
			var tip: Vector3 = hip + dir * (1.45 * reach[i])
			tip.y = 0.0
			B.append(["fem" + S, "body", hip])
			B.append(["tib" + S, "fem" + S, knee])
			B.append(["tip" + S, "tib" + S, tip])
			cap.call("fem" + S, hip, hip, .09, .09)
			cap.call("fem" + S, hip, knee, .09, .06)
			cap.call("tib" + S, knee, knee, .06, .06)   # the knee
			cap.call("tib" + S, knee + Vector3(0, .04, 0), knee + Vector3(0, .04, 0), .025, .025, 1)   # bone, where the tar has run off
			var mid: Vector3 = knee.lerp(tip, .5)
			cap.call("tib" + S, knee, mid, .058, .042)
			cap.call("tib" + S, mid, tip, .036, .012)
			cap.call("tib" + S, mid + Vector3(0, -.01, 0), mid + Vector3(0, -.09, 0), .018, .004)   # a drip hanging
			legs.append({"chain": ["fem" + S, "tib" + S, "tip" + S], "home": Vector2(tip.x, tip.z), "up": Vector3.ZERO,
				"pole": Vector3(0, 1, 0) + dir * .3, "lift": .34, "end": tip, "nofoot": true})
			walk_off.append(fposmod((3 - i) * .25 + (0.5 if sd > 0 else 0.0), 1.0))
			run_off.append(((i + (1 if sd > 0 else 0)) % 2) * .5)
	# she is the great one's heart, not a rider on it: her body risen half as large again over the tar
	var O := Vector3(0, 1.05, .38)
	var hers := ["spine", "chest", "neck", "head", "armL", "foreL", "handL", "armR", "foreR", "handR"]
	for bn in B:
		if hers.has(bn[0]):
			bn[2] = O + (bn[2] - O) * 1.45
	for c in C:
		if hers.has(c[0]):
			c[1] = O + (c[1] - O) * 1.45
			c[2] = O + (c[2] - O) * 1.45
			c[3] *= 1.45
			c[4] *= 1.45
	var still := []
	for o in walk_off:
		still.append(0)
	return {"key": "gtar", "warn": Color("8fcb3a"), "flesh": Color(.55, .6, .62), "cloth": Color(.3, .28, .26), "pupil": 0.0, "grain": .7,
		"cell": .026, "k": .05, "sigma": .034, "bones": B, "caps": C, "legs": legs, "tall": 2.4, "run_at": 3.2,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.5, "duty": .75, "off": walk_off},
			"walk": {"v": 1.6, "f": 1.0, "duty": .75, "off": walk_off},
			"run": {"v": 6.0, "f": 2.2, "duty": .5, "off": run_off},
			"strike": {"v": 0.0, "f": 1.0 / 1.3, "duty": 1.0, "off": still},
			"fall": {"v": 0.0, "f": 1.0 / 2.6, "duty": 1.0, "off": still}}}


## Idle she turns to look back over the brood on her back, one by one (she is counting them). She goes in a spider's
## wave, her own body kept upright over it, swaying. Her strike: she rears on her hind legs over the first 40%, the
## fore legs raised, curling over the child she holds, and drives them down at the half-way mark.
static func tar_mother_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var feet := []
	var sm := SculptForm._sm
	rot["abdomen"] = Vector3(.04 * sin(a * 2.0), 0, 0)
	match g:
		"stand":
			add["body"] = Vector3(0, .02 * sin(a * 2.0), 0)
			# counting: her head goes back over her shoulder, child by child, and round again
			var look := sin(a) * .9
			rot["spine"] = Vector3(-.05, look * .35, 0)
			rot["neck"] = Vector3(.1, look * .4, 0)
			rot["head"] = Vector3(.2 + .1 * absf(sin(a)), look * .4, 0)
		"walk":
			add["body"] = Vector3(0, .02 * cos(a * 8.0), 0)
			rot["abdomen"] = Vector3(.04 * sin(a * 2.0), .06 * sin(a), 0)
			rot["spine"] = Vector3(0, .05 * sin(a * 2.0), .06 * sin(a))
			rot["head"] = Vector3(.05, -.05 * sin(a * 2.0), -.06 * sin(a))
		"run":
			add["body"] = Vector3(0, .05 * cos(a * 4.0) - .08, 0)
			rot["body"] = Vector3(.05, 0, .04 * sin(a * 2.0))
			rot["abdomen"] = Vector3(.1 + .06 * sin(a * 2.0), .1 * sin(a), 0)
			rot["spine"] = Vector3(.25, 0, 0)   # bent over the child as she runs
			rot["head"] = Vector3(.1, 0, 0)
		"strike":
			var rear: float = sm.call(0.0, .4, ph_) * (1.0 - sm.call(.8, 1.0, ph_))
			var drive: float = sm.call(.45, .55, ph_) * (1.0 - sm.call(.65, .9, ph_))
			rot["body"] = Vector3(-.5 * rear + .3 * drive, 0, 0)
			add["body"] = Vector3(0, .25 * rear - .1 * drive, -.15 * rear + .35 * drive)
			rot["abdomen"] = Vector3(.45 * rear, 0, 0)
			rot["spine"] = Vector3(.35 * rear + .15 * drive, 0, 0)   # curled over the child
			rot["head"] = Vector3(-.3 * rear, 0, 0)
			for i in 8:
				if i < 2:
					feet.append([.2 * rear + .7 * drive, 1.3 * rear - 1.25 * drive])
				elif i < 4:
					feet.append([.1 * rear, .3 * rear * (1.0 - drive)])
				else:
					feet.append([0, 0])
		"fall":
			# her own fall: her legs give and fold in under her, the mound settles in the mud, and she curls over the
			# child she holds; she never lets it go ("I counted them. I counted them all.")
			var give: float = sm.call(0.0, .45, ph_)
			var curl: float = sm.call(.35, 1.0, ph_)
			add["body"] = Vector3(0, -.62 * give, 0)
			rot["abdomen"] = Vector3(-.12 * give, 0, 0)
			rot["body"] = Vector3(.06 * give, 0, .08 * curl)
			rot["spine"] = Vector3(.45 * curl, 0, 0)
			rot["neck"] = Vector3(.3 * curl, 0, 0)
			rot["head"] = Vector3(.35 * curl, 0, .15 * curl)
			var ang := [.75, .28, -.22, -.7]
			for i in 8:
				feet.append([-sin(ang[i / 2]) * .35 * curl, .28 * curl])
	return feet
