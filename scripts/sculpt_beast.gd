class_name SculptBeast
## The far lands' beasts, drawn in code like the foes (SculptForm): bones made in code, a skin melted over them, a
## coat painted by the forms' shader (material 12, fur: locks that lie back along the body, dark on the back and
## pale beneath, spots and rings where a kind has them). They are animals, older than the Order (bible, Deep lore:
## "The far beasts are older than the Order"), so they carry no warning hue and no ash; only their eyes catch light.
##
## Parts are laid out on one great cat at the Ash Lion's measure and scaled to each kind (S: width, height,
## length; R: girth), so the cats share their bones and gaits and differ in build, ears, tail and coat:
##   klynx  Rime Lynx (the Frostmark's lava): stocky, long-legged behind, great furred paws for the snow, tall ears
##          ending in black tufts, a ruff of fur round the cheeks, a bobbed tail; pale grey, faintly spotted
##   kdune  Dune Cat (the Sunward canyons): small and slight, very large ears, a long thin tail ringed dark;
##          the canyons' sand
##   klens  Lens-Eyed Stalker (Quietglass): long and lean, a long neck, small swept-back ears and great eyes like
##          lenses with two lesser ones above, pale as the fog it hunts in (bible, Gameplay 0.35)

const CATS := {
	"klynx": {"S": Vector3(.52, .5, .46), "girth": 1.35, "limb": 1.2, "ears": "tuft", "tail": .35, "ruff": true, "paws": 1.3, "eyes": 2,
		"hide": Color(.66, .66, .66), "dark": Color(.34, .34, .36), "pale": Color(.93, .93, .94), "spots": .45, "rings": 0.0,
		"eye": Color("e8c860")},
	"kdune": {"S": Vector3(.36, .36, .36), "girth": 1.05, "limb": .9, "ears": "big", "tail": 1.1, "ruff": false, "paws": 1.0, "eyes": 2,
		"hide": Color(.74, .56, .36), "dark": Color(.4, .27, .16), "pale": Color(.92, .82, .64), "spots": .0, "rings": 5.0,
		"eye": Color("e0a040")},
	"klens": {"S": Vector3(.46, .5, .56), "girth": 1.05, "limb": 1.0, "ears": "back", "tail": 1.0, "ruff": false, "paws": 1.05, "eyes": 4,
		"hide": Color(.76, .8, .83), "dark": Color(.42, .47, .52), "pale": Color(.95, .97, .98), "spots": .15, "rings": 0.0,
		"eye": Color("a8d8ff")},
	# the dogs, on the cats' bones: a long muzzle, ears up, a brush of a tail
	"kfox": {"S": Vector3(.3, .32, .34), "girth": 1.1, "limb": .85, "ears": "fox", "tail": 1.0, "ruff": false, "paws": .9, "eyes": 2,
		"head": "dog", "brush": 1.5, "hide": Color(.9, .9, .92), "dark": Color(.66, .68, .72), "pale": Color(.98, .98, 1.0),
		"spots": 0.0, "rings": 0.0, "eye": Color("e0b050")},
	"kwolf": {"S": Vector3(.5, .52, .5), "girth": 1.15, "limb": 1.0, "ears": "wolf", "tail": .95, "ruff": true, "paws": 1.05, "eyes": 2,
		"head": "dog", "brush": 1.2, "hide": Color(.5, .48, .44), "dark": Color(.22, .21, .2), "pale": Color(.78, .74, .66),
		"spots": 0.0, "rings": 0.0, "eye": Color("d8b040")},
	"kdog": {"S": Vector3(.42, .42, .42), "girth": 1.1, "limb": .95, "ears": "dog", "tail": .85, "ruff": false, "paws": 1.0, "eyes": 2,
		"head": "dog", "brush": 1.0, "hide": Color(.5, .4, .3), "dark": Color(.22, .17, .13), "pale": Color(.76, .66, .52),
		"spots": .25, "rings": 0.0, "eye": Color("c89040")},
}


static func cat(k: String) -> Dictionary:
	var L: Dictionary = CATS[k]
	var S: Vector3 = L.S
	var R: float = S.y   # radii go with its height; its build by girth (the trunk) and limb (the legs)
	var G: float = L.girth
	var LB: float = L.limb
	var V := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * S.x, y * S.y, z * S.z)
	var B := [["body", "", V.call(0, .9, 0)], ["pelvis", "body", V.call(0, .86, -.55)], ["spine", "body", V.call(0, .92, -.1)],
		["chest", "spine", V.call(0, .95, .35)], ["neck", "chest", V.call(0, 1.02, .62)], ["head", "neck", V.call(0, 1.12, .86)],
		["jaw", "head", V.call(0, 1.02, .92)], ["tail1", "pelvis", V.call(0, .9, -.72)], ["tail2", "tail1", V.call(0, .9 - .2 * L.tail, -.72 - .4 * L.tail)],
		["tail3", "tail2", V.call(0, .9 - .4 * L.tail, -.72 - .8 * L.tail)]]
	var C := []
	# every part laid out at the lion's measure: places through V, radii by R
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 12, rigid := false) -> void:
		C.append([b, Vector3(a.x * S.x, a.y * S.y, a.z * S.z), Vector3(e.x * S.x, e.y * S.y, e.z * S.z), r1 * R, r2 * R, m, rigid])
	# the head's parts keep their shape: placed about the head's own centre at one scale (its height's)
	var HC := Vector3(0, 1.14, .9)
	var hcap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 12, rigid := false) -> void:
		var c := Vector3(HC.x * S.x, HC.y * S.y, HC.z * S.z)
		C.append([b, c + (a - HC) * R, c + (e - HC) * R, r1 * R, r2 * R, m, rigid])
	var lean: float = G
	# the body: a deep chest, a waist drawn in, the haunches
	cap.call("chest", Vector3(0, .98, .42), Vector3(0, .93, .12), .27 * lean, .24 * lean)
	cap.call("chest", Vector3(0, .8, .36), Vector3(0, .78, .16), .18 * lean, .16 * lean)   # the brisket
	cap.call("spine", Vector3(0, .94, .12), Vector3(0, .9, -.34), .19 * lean, .16 * lean)
	cap.call("spine", Vector3(0, .8, .0), Vector3(0, .82, -.3), .14 * lean, .12 * lean)   # the belly, drawn up
	cap.call("pelvis", Vector3(0, .91, -.36), Vector3(0, .9, -.64), .2 * lean, .19 * lean)
	for s in [-1.0, 1.0]:
		cap.call("chest", Vector3(s * .13, 1.03, .4), Vector3(s * .11, .96, .26), .1, .08)   # the shoulder blades, standing as it walks
	# the neck and head: a cat's round skull, short muzzle, eyes ahead
	var nk := 1.25 if k == "klens" else 1.0
	cap.call("neck", Vector3(0, .98, .5), Vector3(0, 1.08, .78), .17 * G, .14 * G)
	if k == "klens":
		cap.call("neck", Vector3(0, 1.06, .74), Vector3(0, 1.12, .86), .13, .12)
	var dog: bool = L.get("head", "cat") == "dog"
	if not dog:
		hcap.call("head", Vector3(0, 1.17, .88), Vector3(0, 1.16, .97), .16, .15)   # the cranium
		hcap.call("head", Vector3(0, 1.09, 1.03), Vector3(0, 1.07, 1.12), .1, .085)   # the muzzle, short
		for s in [-1.0, 1.0]:
			hcap.call("head", Vector3(s * .045, 1.06, 1.1), Vector3(s * .05, 1.05, 1.13), .055, .05)   # the whisker pads
			hcap.call("head", Vector3(s * .1, 1.08, .95), Vector3(s * .12, 1.06, .99), .08, .07)   # the cheeks
		hcap.call("head", Vector3(0, 1.135, 1.17), Vector3(0, 1.125, 1.18), .022, .02, 10, true)   # the nose, leather
		hcap.call("jaw", Vector3(0, 1.0, .93), Vector3(0, 1.0, 1.1), .08, .06)
		hcap.call("jaw", Vector3(0, 1.025, 1.0), Vector3(0, 1.025, 1.0), .05, .05, 2, true)   # the mouth's dark
		for s in [-1.0, 1.0]:
			hcap.call("head", Vector3(s * .035, 1.05, 1.15), Vector3(s * .035, .99, 1.15), .014, .004, 7, true)   # fangs
			hcap.call("jaw", Vector3(s * .03, 1.0, 1.1), Vector3(s * .03, 1.04, 1.1), .011, .003, 7, true)
	else:
		# a dog's skull: a flat brow, a long muzzle tapering to a wet nose, the jaw long under it
		hcap.call("head", Vector3(0, 1.17, .86), Vector3(0, 1.17, .95), .15, .14)
		hcap.call("head", Vector3(0, 1.13, 1.0), Vector3(0, 1.07, 1.26), .095, .055)   # the muzzle
		hcap.call("head", Vector3(0, 1.165, 1.0), Vector3(0, 1.12, 1.12), .06, .04)   # the stop, up to the brow
		for s in [-1.0, 1.0]:
			hcap.call("head", Vector3(s * .1, 1.12, .93), Vector3(s * .09, 1.08, 1.02), .075, .055)   # the cheeks
		hcap.call("head", Vector3(0, 1.09, 1.29), Vector3(0, 1.085, 1.3), .03, .028, 10, true)   # the nose
		hcap.call("jaw", Vector3(0, 1.0, .93), Vector3(0, .99, 1.22), .075, .042)
		hcap.call("jaw", Vector3(0, 1.025, 1.05), Vector3(0, 1.02, 1.18), .04, .03, 2, true)   # the mouth's dark
		for s in [-1.0, 1.0]:
			hcap.call("head", Vector3(s * .035, 1.04, 1.22), Vector3(s * .035, .99, 1.22), .013, .004, 7, true)   # fangs
			hcap.call("jaw", Vector3(s * .03, .99, 1.18), Vector3(s * .03, 1.03, 1.18), .011, .003, 7, true)
			hcap.call("jaw", Vector3(s * .045, 1.015, 1.1), Vector3(s * .02, 1.01, 1.24), .006, .006, 10, true)   # the lips' dark line
	# the eyes: almond-shaped under a brow of fur, the iris filling them (its own hue, eye), a slit of a pupil
	var eyes: Array = [[Vector3(.074, 1.2, 1.088), .032]] if L.get("head", "cat") != "dog" else [[Vector3(.075, 1.205, 1.07), .028]]
	if L.eyes == 4:
		eyes = [[Vector3(.078, 1.195, 1.07), .042], [Vector3(.045, 1.265, 1.035), .02]]   # lenses, and two lesser above
	for e in eyes:
		for s in [-1.0, 1.0]:
			var at: Vector3 = (e[0] as Vector3) * Vector3(s, 1, 1)
			var r: float = e[1]
			hcap.call("head", at, at, r, r, 2, true)
			# a dark, wet eye with its light deep in it (the shine at the back of a cat's eye)
			hcap.call("head", at + Vector3(0, 0, r * .62), at + Vector3(0, 0, r * .62), r * .42, r * .42, 3, true)
			if L.eyes != 4:
				hcap.call("head", at + Vector3(-s * r * .8, r * 1.25, -r * .6), at + Vector3(s * r * .6, r * 1.35, -r * .4), r * .35, r * .3)   # the brow over it
			else:
				hcap.call("head", at + Vector3(0, 0, r * .1), at + Vector3(0, 0, r * .1), r * 1.1, r * 1.1, 7, true)   # its rim, like horn
	# the ears
	for s in [-1.0, 1.0]:
		match L.ears:
			"tuft":
				hcap.call("head", Vector3(s * .09, 1.27, .86), Vector3(s * .12, 1.47, .84), .06, .012)
				hcap.call("head", Vector3(s * .088, 1.27, .875), Vector3(s * .115, 1.42, .86), .04, .008, 11, true)   # inside, bare
				hcap.call("head", Vector3(s * .117, 1.42, .842), Vector3(s * .13, 1.58, .83), .014, .004, 10, true)   # the black tuft
			"big":
				hcap.call("head", Vector3(s * .1, 1.25, .86), Vector3(s * .2, 1.55, .82), .1, .016)
				hcap.call("head", Vector3(s * .1, 1.26, .885), Vector3(s * .18, 1.5, .85), .07, .012, 11, true)
			"fox":
				hcap.call("head", Vector3(s * .085, 1.27, .86), Vector3(s * .15, 1.5, .86), .085, .012)   # tall, pointed
				hcap.call("head", Vector3(s * .085, 1.28, .885), Vector3(s * .14, 1.46, .88), .055, .01, 11, true)
			"wolf":
				hcap.call("head", Vector3(s * .085, 1.27, .84), Vector3(s * .13, 1.44, .82), .07, .012)
				hcap.call("head", Vector3(s * .085, 1.28, .865), Vector3(s * .125, 1.41, .845), .045, .01, 11, true)
			"dog":
				hcap.call("head", Vector3(s * .09, 1.27, .86), Vector3(s * .13, 1.36, .88), .06, .045)   # up at the root,
				hcap.call("head", Vector3(s * .13, 1.36, .88), Vector3(s * .15, 1.29, .97), .045, .012)   # and tipped over
			_:
				hcap.call("head", Vector3(s * .09, 1.26, .84), Vector3(s * .14, 1.36, .7), .055, .01)   # laid back
	if L.ruff:
		for i in 5:   # the ruff: fur hanging from the cheeks
			var y := 1.1 - i * .04
			for s in [-1.0, 1.0]:
				hcap.call("head", Vector3(s * .12, y, .94 - i * .015), Vector3(s * (.2 + .02 * i), y - .1, .86 - i * .02), .05, .01)
	# the tail
	var tl: float = L.tail
	cap.call("tail1", Vector3(0, .9, -.68), Vector3(0, .9 - .2 * tl, -.72 - .4 * tl), .08 * LB, .07 * LB)
	var br: float = L.get("brush", 0.0)
	if br > 0.0:
		# a brush: thick with fur from root to tip, hanging
		cap.call("tail2", Vector3(0, .9 - .2 * tl, -.72 - .4 * tl), Vector3(0, .9 - .4 * tl, -.72 - .8 * tl), .09 * br, .1 * br)
		cap.call("tail3", Vector3(0, .9 - .4 * tl, -.72 - .8 * tl), Vector3(0, .85 - .5 * tl, -.72 - 1.15 * tl), .1 * br, .03)
	elif tl > .5:
		cap.call("tail2", Vector3(0, .9 - .2 * tl, -.72 - .4 * tl), Vector3(0, .9 - .4 * tl, -.72 - .8 * tl), .065, .055)
		cap.call("tail3", Vector3(0, .9 - .4 * tl, -.72 - .8 * tl), Vector3(0, .85 - .5 * tl, -.72 - 1.15 * tl), .055, .04)
	else:
		cap.call("tail1", Vector3(0, .86, -.85), Vector3(0, .84, -.9), .06, .05, 10, true)   # its black tip
	# the legs: haunches and long hind legs, the forelegs straight under the shoulders, round paws
	var legs := []
	var pw: float = L.paws
	for s in [-1.0, 1.0]:
		var Sd := "L" if s < 0 else "R"
		B.append(["thigh" + Sd, "pelvis", V.call(s * .18, .86, -.58)])
		B.append(["shin" + Sd, "thigh" + Sd, V.call(s * .2, .5, -.42)])
		B.append(["meta" + Sd, "shin" + Sd, V.call(s * .2, .24, -.72)])
		cap.call("thigh" + Sd, Vector3(s * .16, .9, -.56), Vector3(s * .2, .52, -.42), .19 * G, .1 * LB)
		cap.call("shin" + Sd, Vector3(s * .2, .5, -.42), Vector3(s * .2, .24, -.72), .08 * LB, .06 * LB)
		cap.call("meta" + Sd, Vector3(s * .2, .24, -.72), Vector3(s * .2, .06, -.64), .06 * LB, .058 * LB)
		cap.call("meta" + Sd, Vector3(s * .2, .06, -.64), Vector3(s * .2, .055, -.55), .075 * pw, .07 * pw)   # the paw
		cap.call("meta" + Sd, Vector3(s * .2, .015, -.62), Vector3(s * .2, .012, -.53), .05 * pw, .045 * pw, 10, true)   # its pads
		legs.append({"chain": ["thigh" + Sd, "shin" + Sd, "meta" + Sd], "home": Vector2(s * .2 * S.x, -.56 * S.z),
			"up": Vector3(0, .18 * S.y, -.08 * S.z), "pole": Vector3(0, 0, 1), "lift": .16 * S.y, "end": V.call(s * .2, 0, -.54)})
		B.append(["arm" + Sd, "chest", V.call(s * .19, .92, .4)])
		B.append(["fore" + Sd, "arm" + Sd, V.call(s * .22, .52, .36)])
		B.append(["hand" + Sd, "fore" + Sd, V.call(s * .22, .12, .44)])
		cap.call("arm" + Sd, Vector3(s * .18, .97, .44), Vector3(s * .22, .52, .36), .17 * G, .09 * LB)
		cap.call("fore" + Sd, Vector3(s * .22, .52, .36), Vector3(s * .22, .12, .44), .08 * LB, .065 * LB)
		cap.call("hand" + Sd, Vector3(s * .22, .1, .46), Vector3(s * .22, .06, .56), .08 * pw, .078 * pw)   # the paw
		cap.call("hand" + Sd, Vector3(s * .22, .015, .48), Vector3(s * .22, .012, .58), .05 * pw, .048 * pw, 10, true)
		legs.append({"chain": ["arm" + Sd, "fore" + Sd, "hand" + Sd], "home": Vector2(s * .22 * S.x, .56 * S.z),
			"up": Vector3(0, .12 * S.y, -.1 * S.z), "pole": Vector3(0, -.2, -1), "lift": .14 * S.y, "end": V.call(s * .22, 0, .58)})
	var cell := .022 * minf(S.x, S.y) / .5
	return {"key": k, "warn": L.eye, "hide": L.hide, "fur": {"dark": L.dark, "pale": L.pale, "spots": L.spots, "rings": L.rings, "tail_z": -.74 * S.z},
		"grain": .5 / S.y, "cell": cell, "k": cell * 1.9, "sigma": cell * 1.35, "bones": B, "caps": C, "legs": legs,
		"tall": 1.3 * S.y, "run_at": 4.8 * S.y,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.5, "duty": .6, "off": [0, .5, .25, .75]},
			"walk": {"v": 2.4 * S.y, "f": 1.0, "duty": .64, "off": [0, .25, .5, .75]},   # (strides as long as it is tall)
			"run": {"v": 12.0 * S.y, "f": 2.4, "duty": .36, "off": [0, .1, .55, .65]},
			"strike": {"v": 0.0, "f": 1.0, "duty": 1.0, "off": [0, 0, 0, 0]}}}


## A cat's own movement over its feet: it carries its head low and level as it walks, flexes its back at the run
## (the bound), and its tail swings; to strike it crouches, then springs at the throat with its jaw open.
static func cat_pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var S: float = d.tall / 1.3
	match g:
		"stand":
			add["chest"] = Vector3(0, .006 * sin(a * 2.0), 0)
			rot["neck"] = Vector3(-.05, .25 * sin(a), 0)   # it looks about
			rot["head"] = Vector3(.05 * sin(a * 2.0), .2 * sin(a + .6), .05 * sin(a * .5))
			rot["jaw"] = Vector3(.02, 0, 0)
		"walk":
			add["body"] = Vector3(0, (-.012 * cos(a * 4.0) - .02) * S, 0)
			rot["body"] = Vector3(0, 0, .03 * sin(a))
			rot["chest"] = Vector3(0, .07 * sin(a), 0)
			rot["pelvis"] = Vector3(0, -.07 * sin(a), 0)
			rot["neck"] = Vector3(.2, 0, 0)   # head low, level with the back, as a cat goes
			rot["head"] = Vector3(-.15, .04 * sin(a), 0)
		"run":
			# the bound: the back gathers and stretches with each stride
			var fl := sin(a + .4)
			add["body"] = Vector3(0, (.05 * sin(a + 1.0) - .05) * S, 0)
			rot["spine"] = Vector3(.16 * fl, 0, 0)
			rot["chest"] = Vector3(-.1 * fl, 0, 0)
			rot["pelvis"] = Vector3(-.14 * fl, 0, 0)
			rot["neck"] = Vector3(.1 - .05 * fl, 0, 0)
			rot["head"] = Vector3(-.1 + .05 * fl, 0, 0)
		"strike":
			var crouch := SculptForm._sm(0, .35, ph_) * (1.0 - SculptForm._sm(.4, .5, ph_))
			var leap := SculptForm._sm(.38, .55, ph_) * (1.0 - SculptForm._sm(.75, 1.0, ph_))
			add["body"] = Vector3(0, (-.12 * crouch + .06 * leap) * S, (-.08 * crouch + .3 * leap) * S)
			rot["body"] = Vector3(.1 * crouch - .2 * leap, 0, 0)
			rot["neck"] = Vector3(.3 * crouch - .3 * leap, 0, 0)
			rot["head"] = Vector3(-.1 * crouch - .1 * leap, 0, 0)
			rot["jaw"] = Vector3(.02 + .7 * leap, 0, 0)
	var sway := .1 if g == "run" else .3
	var lift := (.1 if g == "run" else (.35 if g == "walk" else -.05))
	var tails := ["tail1", "tail2", "tail3"]
	for t in 3:
		rot[tails[t]] = Vector3(lift * (1.0 if t == 0 else .4) + .05 * sin(a * 2.0 - t), sway * sin(a * (2.0 if g == "stand" else 1.0) - t * .9), 0)
	return []
