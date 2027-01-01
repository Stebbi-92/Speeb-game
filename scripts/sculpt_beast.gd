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
		"head": "dog", "brush": 1.0, "collar": true, "hide": Color(.5, .4, .3), "dark": Color(.22, .17, .13), "pale": Color(.76, .66, .52),
		"spots": .25, "rings": 0.0, "eye": Color("c89040")},
	# the grazers, on the same bones: hooves, a head carried high on a rising neck, horns of ridged bone
	"kgoat": {"hs": 1.35, "S": Vector3(.55, .72, .7), "girth": .95, "limb": .7, "ears": "goat", "tail": .2, "tail_up": true, "ruff": false, "paws": .9,
		"eyes": 2, "head": "goat", "hoof": true, "neck_up": .22, "horns": "sweep", "horn": .9, "ridges": 2, "beard": 1.0,
		"hide": Color(.62, .5, .36), "dark": Color(.34, .26, .18), "pale": Color(.86, .78, .64), "spots": 0.0, "rings": 0.0, "eye": Color("c8a040")},
	"kkid": {"hs": 1.5, "S": Vector3(.55, .72, .7), "girth": .9, "limb": .75, "ears": "goat", "tail": .2, "tail_up": true, "ruff": false, "paws": .95,
		"eyes": 2, "head": "goat", "hoof": true, "neck_up": .2, "horns": "buds", "beard": 0.0,
		"hide": Color(.72, .62, .48), "dark": Color(.44, .36, .26), "pale": Color(.92, .86, .74), "spots": 0.0, "rings": 0.0, "eye": Color("c8a040")},
	"kmusk": {"hs": 1.3, "S": Vector3(.6, .78, .72), "girth": 1.2, "limb": .85, "ears": "goat", "tail": .2, "tail_up": true, "ruff": false, "paws": 1.1,
		"eyes": 2, "head": "goat", "hoof": true, "neck_up": .05, "horns": "musk", "shag": 1.0, "beard": 0.0,
		"hide": Color(.3, .24, .2), "dark": Color(.16, .13, .11), "pale": Color(.56, .48, .4), "spots": 0.0, "rings": 0.0, "eye": Color("a08040")},
	"kibex": {"hs": 1.3, "S": Vector3(.55, .76, .72), "girth": .95, "limb": .72, "ears": "goat", "tail": .2, "tail_up": true, "ruff": false, "paws": .9,
		"eyes": 2, "head": "goat", "hoof": true, "neck_up": .24, "horns": "sweep", "horn": 1.5, "ridges": 3, "beard": .6,
		"hide": Color(.72, .42, .28), "dark": Color(.3, .18, .12), "pale": Color(.92, .84, .7), "spots": 0.0, "rings": 0.0, "eye": Color("d0a040")},
	"ksaiga": {"hs": 1.35, "S": Vector3(.45, .58, .62), "girth": .95, "limb": .62, "ears": "goat", "tail": .2, "tail_up": true, "ruff": false, "paws": .85,
		"eyes": 2, "head": "goat", "nose": "saiga", "hoof": true, "neck_up": .1, "horns": "lyre", "horn": 1.0, "ridges": 4, "beard": 0.0,
		"hide": Color(.82, .72, .54), "dark": Color(.56, .46, .32), "pale": Color(.96, .93, .86), "spots": 0.0, "rings": 0.0, "eye": Color("c09040")},
	"kshgoat": {"hs": 1.35, "S": Vector3(.55, .72, .7), "girth": 1.0, "limb": .72, "ears": "lop", "tail": .2, "tail_up": true, "ruff": false, "paws": .95,
		"eyes": 2, "head": "goat", "hoof": true, "neck_up": .2, "horns": "sweep", "horn": .65, "ridges": 0, "beard": .8, "collar": true,
		"hide": Color(.46, .44, .4), "dark": Color(.22, .21, .2), "pale": Color(.8, .78, .74), "spots": .3, "rings": 0.0, "eye": Color("b89040")},
	# the first lands' own (bible, Foes: "Tuskers: wild pigs grown big on ash-tubers. Dangerous when cornered", with "a
	# shield of gristle over the shoulder that turns soft rounds"): heavy before and light behind, a crest of bristles
	# down the back, a wedge of a head ending in a snout's disc, tusks curling up out of the lower jaw, cloven hooves
	"ktusk": {"hs": 1.45, "S": Vector3(.6, .62, .9), "girth": 1.8, "limb": 1.45, "ears": "boar", "tail": .3, "ruff": false, "paws": .8,
		"eyes": 2, "head": "boar", "hoof": true, "crest": 1.0, "shield": 1.0, "haunch": .9,
		"hide": Color(.22, .19, .17), "dark": Color(.1, .085, .08), "pale": Color(.38, .33, .28), "spots": 0.0, "rings": 0.0, "eye": Color("6a4428")},
	# the hares: a round head with great eyes on its sides, ears longer than the head, a hunched back over big
	# haunches and long hind feet, a white scut; they go by bounds even slowly, the forefeet down and the hind ones
	# swung past them (the Ash Hare grey-brown; the Sunward's sand-gold; Quietglass's pale, its ears tipped dark)
	"khare": {"hs": 1.7, "S": Vector3(.3, .27, .32), "girth": 1.5, "limb": .95, "ears": "hare", "tail": .2, "tail_up": true, "ruff": false,
		"paws": .8, "eyes": 2, "head": "hare", "haunch": 1.3, "hind_foot": 1.0, "bound": true,
		"hide": Color(.5, .45, .38), "dark": Color(.3, .26, .2), "pale": Color(.86, .82, .74), "spots": 0.0, "rings": 0.0, "eye": Color("4a2e18")},
	"ksand": {"hs": 1.7, "S": Vector3(.28, .27, .32), "girth": 1.35, "limb": .9, "ears": "hare", "tail": .2, "tail_up": true, "ruff": false,
		"paws": .8, "eyes": 2, "head": "hare", "haunch": 1.25, "hind_foot": 1.05, "bound": true,
		"hide": Color(.8, .62, .4), "dark": Color(.52, .36, .2), "pale": Color(.95, .88, .72), "spots": 0.0, "rings": 0.0, "eye": Color("5a3418")},
	"kpale": {"hs": 1.7, "S": Vector3(.3, .27, .32), "girth": 1.5, "limb": .95, "ears": "hare", "ear_tips": true, "tail": .2, "tail_up": true,
		"ruff": false, "paws": .8, "eyes": 2, "head": "hare", "haunch": 1.3, "hind_foot": 1.0, "bound": true,
		"hide": Color(.88, .9, .92), "dark": Color(.62, .66, .7), "pale": Color(.98, .98, 1.0), "spots": 0.0, "rings": 0.0, "eye": Color("3a3030")},
}


static func cat(k: String) -> Dictionary:
	var L: Dictionary = CATS[k]
	var S: Vector3 = L.S
	var R: float = S.y   # radii go with its height; its build by girth (the trunk) and limb (the legs)
	var G: float = L.girth
	var LB: float = L.limb
	var V := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * S.x, y * S.y, z * S.z)
	var nu: float = L.get("neck_up", 0.0)   # a grazer carries its head high on a neck that rises from the shoulders
	var NU := Vector3(0, nu, -.3 * nu)
	var B := [["body", "", V.call(0, .9, 0)], ["pelvis", "body", V.call(0, .86, -.55)], ["spine", "body", V.call(0, .92, -.1)],
		["chest", "spine", V.call(0, .95, .35)], ["neck", "chest", V.call(0, 1.02, .62)], ["head", "neck", V.call(0, 1.12 + nu, .86 - .3 * nu)],
		["jaw", "head", V.call(0, 1.02 + nu, .92 - .3 * nu)], ["tail1", "pelvis", V.call(0, .9, -.72)], ["tail2", "tail1", V.call(0, .9 - .2 * L.tail, -.72 - .4 * L.tail)],
		["tail3", "tail2", V.call(0, .9 - .4 * L.tail, -.72 - .8 * L.tail)]]
	var C := []
	# every part laid out at the lion's measure: places through V, radii by R
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 12, rigid := false) -> void:
		C.append([b, Vector3(a.x * S.x, a.y * S.y, a.z * S.z), Vector3(e.x * S.x, e.y * S.y, e.z * S.z), r1 * R, r2 * R, m, rigid])
	# the head's parts keep their shape: placed about the head's own centre at one scale (its height's)
	var HC := Vector3(0, 1.14, .9)
	var HS: float = L.get("hs", 1.0)   # (a grazer's head is longer for its height than a hunter's)
	var hcap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 12, rigid := false) -> void:
		var c := Vector3(HC.x * S.x, (HC.y + nu) * S.y, (HC.z - .3 * nu) * S.z)
		C.append([b, c + (a - HC) * R * HS, c + (e - HC) * R * HS, r1 * R * HS, r2 * R * HS, m, rigid])
	var lean: float = G
	# the body: a deep chest, a waist drawn in, the haunches
	cap.call("chest", Vector3(0, .98, .42), Vector3(0, .93, .12), .27 * lean, .24 * lean)
	cap.call("chest", Vector3(0, .8, .36), Vector3(0, .78, .16), .18 * lean, .16 * lean)   # the brisket
	cap.call("spine", Vector3(0, .94, .12), Vector3(0, .9, -.34), .19 * lean, .16 * lean)
	cap.call("spine", Vector3(0, .8, .0), Vector3(0, .82, -.3), .14 * lean, .12 * lean)   # the belly, drawn up
	var hn: float = L.get("haunch", 1.0)
	cap.call("pelvis", Vector3(0, .91, -.36), Vector3(0, .9, -.64), .2 * lean * hn, .19 * lean * hn)
	if L.get("bound", false):
		# a hare is one round hunch from shoulders to haunches: no waist (drawn in, it read as an ant's three parts)
		cap.call("spine", Vector3(0, .93, .3), Vector3(0, .95, -.42), .22 * lean, .21 * lean * hn)
		cap.call("spine", Vector3(0, .84, .16), Vector3(0, .84, -.38), .17 * lean, .18 * lean * hn)
	if L.get("shield", 0.0) > 0.0:
		# the tusker's shield: gristle grown thick over the shoulders, the forequarters humped and deep under it
		cap.call("chest", Vector3(0, 1.08, .42), Vector3(0, 1.04, .12), .25, .2)
		for s in [-1.0, 1.0]:
			cap.call("chest", Vector3(s * .16, 1.0, .4), Vector3(s * .17, .9, .2), .17, .14)
	var crest_from := C.size()
	if L.get("crest", 0.0) > 0.0:
		# the crest: bristles standing in a ridge from the poll to the rump, tallest over the shoulders
		for i in 13:
			var t := i / 12.0
			var z := lerpf(.72, -.6, t)
			var y: float = lerpf(1.12, .98, t) + (.1 if L.has("shield") else 0.0) * (1.0 - absf(t - .25) * 2.0)
			var hgt: float = .2 * (1.0 - t * .6) * float(L.crest)
			var bn := "neck" if t < .12 else ("chest" if t < .45 else ("spine" if t < .75 else "pelvis"))
			cap.call(bn, Vector3(0, y - .02, z), Vector3(0, y + hgt, z - .07), .05, .012)
			for sd in [-1.0, 1.0]:   # (and either side of the ridge, shorter, laid back)
				cap.call(bn, Vector3(sd * .03, y - .03, z - .03), Vector3(sd * .045, y + hgt * .7, z - .1), .035, .01, 12, true)
	var crest_to := C.size()
	for s in [-1.0, 1.0]:
		cap.call("chest", Vector3(s * .13, 1.03, .4), Vector3(s * .11, .96, .26), .1, .08)   # the shoulder blades, standing as it walks
	# the neck and head: a cat's round skull, short muzzle, eyes ahead
	var nk := 1.25 if k == "klens" else 1.0
	cap.call("neck", Vector3(0, .98, .5), Vector3(0, 1.08, .78), .17 * G, .14 * G)
	if k == "klens":
		cap.call("neck", Vector3(0, 1.06, .74), Vector3(0, 1.12, .86), .13, .12)
	if nu > 0.0:
		cap.call("neck", Vector3(0, 1.04, .7), Vector3(0, 1.1 + nu, .84 - .3 * nu), .13 * G, .11 * G)
	var dog: bool = L.get("head", "cat") == "dog"
	var goat: bool = L.get("head", "cat") == "goat"
	var boar: bool = L.get("head", "cat") == "boar"
	var hare: bool = L.get("head", "cat") == "hare"
	if goat:
		_goat_head(L, hcap)
	elif boar:
		_boar_head(hcap)
	elif hare:
		_hare_head(hcap)
	elif not dog:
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
	var eyes: Array = [[Vector3(.074, 1.2, 1.088), .032]] if L.get("head", "cat") == "cat" else [[Vector3(.075, 1.205, 1.07), .028]]
	if goat:
		eyes = [[Vector3(.092, 1.19, .99), .028]]   # set wide on the sides of the head, to see all round
	elif boar:
		eyes = [[Vector3(.128, 1.2, .945), .026]]   # small for its head, set back under the brow, ringed with bare skin
	elif hare:
		eyes = [[Vector3(.112, 1.2, .97), .038]]   # great and dark, on the sides: it sees behind itself
	if L.eyes == 4:
		eyes = [[Vector3(.078, 1.195, 1.07), .042], [Vector3(.045, 1.265, 1.035), .02]]   # lenses, and two lesser above
	for e in eyes:
		for s in [-1.0, 1.0]:
			var at: Vector3 = (e[0] as Vector3) * Vector3(s, 1, 1)
			var r: float = e[1]
			hcap.call("head", at, at, r, r, 2, true)
			# a dark, wet eye with its light deep in it (the shine at the back of a cat's eye)
			hcap.call("head", at + Vector3(0, 0, r * .62), at + Vector3(0, 0, r * .62), r * .42, r * .42, 3, true)
			if L.get("head", "cat") == "boar":
				hcap.call("head", at - Vector3(s * r * .35, 0, r * .1), at - Vector3(s * r * .35, 0, r * .1), r * 1.12, r * 1.12, 11, true)   # the bare lids
			if L.eyes != 4:
				hcap.call("head", at + Vector3(-s * r * .8, r * 1.25, -r * .6), at + Vector3(s * r * .6, r * 1.35, -r * .4), r * .35, r * .3)   # the brow over it
			else:
				hcap.call("head", at + Vector3(0, 0, r * .1), at + Vector3(0, 0, r * .1), r * 1.1, r * 1.1, 7, true)   # its rim, like horn
	# the ears (no hit part about them: a shot through a hare's ear is no shot to its head)
	var no_hit := {}
	for i in range(crest_from, crest_to):
		no_hit[i] = true   # (nor about the bristles standing over its back)
	var ears_from := C.size()
	for s in [-1.0, 1.0]:
		match L.ears:
			"tuft":
				# broad at the root and tapering to a point, as a lynx's are (thin, they read as horns), the tuft short
				# (the melt rounds a tip away, so the ear is drawn past where it shows and the tuft starts inside it)
				hcap.call("head", Vector3(s * .09, 1.25, .86), Vector3(s * .13, 1.5, .845), .095, .024)
				hcap.call("head", Vector3(s * .092, 1.28, .895), Vector3(s * .122, 1.43, .878), .06, .014, 11, true)   # inside, bare
				hcap.call("head", Vector3(s * .126, 1.45, .845), Vector3(s * .134, 1.55, .838), .02, .004, 10, true)   # the black tuft
			"big":
				hcap.call("head", Vector3(s * .1, 1.25, .86), Vector3(s * .2, 1.55, .82), .1, .016)
				hcap.call("head", Vector3(s * .1, 1.26, .885), Vector3(s * .18, 1.5, .85), .07, .012, 11, true)
			"fox":
				hcap.call("head", Vector3(s * .085, 1.27, .86), Vector3(s * .15, 1.5, .86), .085, .012)   # tall, pointed
				hcap.call("head", Vector3(s * .085, 1.28, .885), Vector3(s * .14, 1.46, .88), .055, .01, 11, true)
			"wolf":
				hcap.call("head", Vector3(s * .085, 1.27, .84), Vector3(s * .13, 1.44, .82), .07, .012)
				hcap.call("head", Vector3(s * .085, 1.28, .865), Vector3(s * .125, 1.41, .845), .045, .01, 11, true)
			"goat":
				hcap.call("head", Vector3(s * .08, 1.22, .87), Vector3(s * .22, 1.2, .84), .04, .02)   # out to the side, flat
				hcap.call("head", Vector3(s * .09, 1.215, .88), Vector3(s * .2, 1.2, .855), .025, .012, 11, true)
			"lop":
				hcap.call("head", Vector3(s * .085, 1.22, .87), Vector3(s * .17, 1.16, .88), .045, .04)   # out,
				hcap.call("head", Vector3(s * .17, 1.16, .88), Vector3(s * .19, 1.0, .9), .04, .022)   # and hanging
			"boar":
				hcap.call("head", Vector3(s * .075, 1.27, .84), Vector3(s * .12, 1.39, .79), .05, .01)   # small, pricked, fringed
				hcap.call("head", Vector3(s * .074, 1.275, .855), Vector3(s * .113, 1.36, .815), .03, .007, 11, true)
			"hare":
				# longer than the head, up and laid a little back, a little apart
				hcap.call("head", Vector3(s * .05, 1.29, .85), Vector3(s * .1, 1.78, .66), .055, .035)
				hcap.call("head", Vector3(s * .052, 1.31, .875), Vector3(s * .098, 1.72, .69), .036, .02, 11, true)
				if L.get("ear_tips", false):
					hcap.call("head", Vector3(s * .095, 1.7, .685), Vector3(s * .102, 1.8, .655), .034, .02, 10, true)
			"dog":
				hcap.call("head", Vector3(s * .09, 1.27, .86), Vector3(s * .13, 1.36, .88), .06, .045)   # up at the root,
				hcap.call("head", Vector3(s * .13, 1.36, .88), Vector3(s * .15, 1.29, .97), .045, .012)   # and tipped over
			_:
				hcap.call("head", Vector3(s * .09, 1.26, .84), Vector3(s * .14, 1.36, .7), .055, .01)   # laid back
	for i in range(ears_from, C.size()):
		no_hit[i] = true
	if L.ruff:
		for i in 5:   # the ruff: fur hanging from the cheeks
			var y := 1.1 - i * .04
			for s in [-1.0, 1.0]:
				hcap.call("head", Vector3(s * .12, y, .94 - i * .015), Vector3(s * (.2 + .02 * i), y - .1, .86 - i * .02), .05, .01)
	if L.has("horns"):
		_horns(L, hcap)
	if L.get("beard", 0.0) > 0.0:
		var bd: float = L.beard
		hcap.call("jaw", Vector3(0, 1.0, 1.08), Vector3(0, 1.0 - .15 * bd, 1.05), .04, .014)   # the beard, from the chin
		hcap.call("jaw", Vector3(0, .99, 1.02), Vector3(0, .99 - .11 * bd, 1.0), .035, .012)
	if L.get("shag", 0.0) > 0.0:
		# the musk goat's skirt: long hair hanging from its back to below its belly, the shoulders humped under it
		var sh: float = L.shag
		cap.call("chest", Vector3(0, 1.12, .4), Vector3(0, 1.06, .1), .2, .18)   # the hump
		for i in 11:
			var z := .5 - i * .115
			for sd in [-1.0, 1.0]:
				cap.call("spine" if i > 2 and i < 7 else ("chest" if i <= 2 else "pelvis"), Vector3(sd * .16, .98, z),
					Vector3(sd * .23, .98 - .55 * sh, z - .03), .14, .09)
		cap.call("neck", Vector3(0, .96, .62), Vector3(0, .7, .7), .12, .05)   # and from its throat
	if L.get("collar", false):
		# a shelter's collar, iron, and the tag on it
		for i in 8:
			var an := i * TAU / 8.0
			var at := Vector3(.0, 1.05, .67) + Vector3(sin(an) * .15, cos(an) * .13, -cos(an) * .04)
			cap.call("neck", at, at, .03, .03, 6, true)
		cap.call("neck", Vector3(0, .9, .73), Vector3(0, .86, .74), .035, .035, 6, true)
	# the tail
	var tl: float = L.tail
	cap.call("tail1", Vector3(0, .9, -.68), Vector3(0, .9 - .2 * tl, -.72 - .4 * tl), .08 * LB, .07 * LB)
	var br: float = L.get("brush", 0.0)
	if br > 0.0:
		# a brush: thick with fur from root to tip, hanging
		cap.call("tail2", Vector3(0, .9 - .2 * tl, -.72 - .4 * tl), Vector3(0, .9 - .4 * tl, -.72 - .8 * tl), .09 * br, .1 * br)
		cap.call("tail3", Vector3(0, .9 - .4 * tl, -.72 - .8 * tl), Vector3(0, .85 - .5 * tl, -.72 - 1.15 * tl), .1 * br, .03)
	elif L.get("tail_up", false):
		cap.call("tail1", Vector3(0, .94, -.7), Vector3(0, 1.02, -.8), .06, .03)   # a goat's flag, up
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
		cap.call("thigh" + Sd, Vector3(s * .16, .9, -.56), Vector3(s * .2, .52, -.42), .19 * G * hn, .1 * LB * hn)
		cap.call("shin" + Sd, Vector3(s * .2, .5, -.42), Vector3(s * .2, .24, -.72), .08 * LB, .06 * LB)
		cap.call("meta" + Sd, Vector3(s * .2, .24, -.72), Vector3(s * .2, .06, -.64), .06 * LB, .058 * LB)
		if L.get("hoof", false):
			cap.call("meta" + Sd, Vector3(s * .2, .09, -.66), Vector3(s * .2, .05, -.64), .05 * LB, .05 * LB)   # the pastern
			cap.call("meta" + Sd, Vector3(s * .2, .05, -.65), Vector3(s * .2, .016, -.6), .05 * pw, .06 * pw, 10, true)   # the hoof
			cap.call("meta" + Sd, Vector3(s * .2, .11, -.69), Vector3(s * .2, .1, -.7), .02, .02, 10, true)   # the dewclaws
		elif L.get("hind_foot", 0.0) > 0.0:
			# a hare's hind foot: long, furred beneath, lying along the ground
			var hf: float = L.hind_foot
			cap.call("meta" + Sd, Vector3(s * .2, .06, -.66), Vector3(s * .2, .045, -.66 + .32 * hf), .07 * pw, .06 * pw)
			cap.call("meta" + Sd, Vector3(s * .2, .015, -.62), Vector3(s * .2, .014, -.66 + .32 * hf), .045 * pw, .04 * pw, 10, true)
		else:
			cap.call("meta" + Sd, Vector3(s * .2, .06, -.64), Vector3(s * .2, .055, -.55), .075 * pw, .07 * pw)   # the paw
			cap.call("meta" + Sd, Vector3(s * .2, .015, -.62), Vector3(s * .2, .012, -.53), .05 * pw, .045 * pw, 10, true)   # its pads
		legs.append({"chain": ["thigh" + Sd, "shin" + Sd, "meta" + Sd], "home": Vector2(s * .2 * S.x, -.56 * S.z),
			"up": Vector3(0, .18 * S.y, -.08 * S.z), "pole": Vector3(0, 0, 1), "lift": .16 * S.y, "end": V.call(s * .2, 0, -.54)})
		B.append(["arm" + Sd, "chest", V.call(s * .19, .92, .4)])
		B.append(["fore" + Sd, "arm" + Sd, V.call(s * .22, .52, .36)])
		B.append(["hand" + Sd, "fore" + Sd, V.call(s * .22, .12, .44)])
		cap.call("arm" + Sd, Vector3(s * .18, .97, .44), Vector3(s * .22, .52, .36), .17 * G, .09 * LB)
		cap.call("fore" + Sd, Vector3(s * .22, .52, .36), Vector3(s * .22, .12, .44), .08 * LB, .065 * LB)
		if L.get("hoof", false):
			cap.call("hand" + Sd, Vector3(s * .22, .12, .44), Vector3(s * .22, .05, .46), .05 * LB, .05 * LB)
			cap.call("hand" + Sd, Vector3(s * .22, .05, .46), Vector3(s * .22, .016, .5), .05 * pw, .06 * pw, 10, true)
			cap.call("hand" + Sd, Vector3(s * .22, .1, .42), Vector3(s * .22, .09, .41), .02, .02, 10, true)
		else:
			cap.call("hand" + Sd, Vector3(s * .22, .1, .46), Vector3(s * .22, .06, .56), .08 * pw, .078 * pw)   # the paw
			cap.call("hand" + Sd, Vector3(s * .22, .015, .48), Vector3(s * .22, .012, .58), .05 * pw, .048 * pw, 10, true)
		legs.append({"chain": ["arm" + Sd, "fore" + Sd, "hand" + Sd], "home": Vector2(s * .22 * S.x, .56 * S.z),
			"up": Vector3(0, .12 * S.y, -.1 * S.z), "pole": Vector3(0, -.2, -1), "lift": .14 * S.y, "end": V.call(s * .22, 0, .58)})
	var cell := .022 * minf(S.x, S.y) / .5
	var run_off := [0, .1, .55, .65]
	var walk_off := [0, .25, .5, .75]
	if L.get("bound", false):
		# (the legs go hind, fore, hind, fore: both forefeet down a little apart, then both hind ones past them)
		run_off = [0, .5, .06, .58]
		walk_off = [0, .5, .08, .6]
	return {"key": k, "graze": goat or boar or hare, "boar": boar, "hare": hare, "warn": L.eye, "hide": L.hide, "fur": {"dark": L.dark, "pale": L.pale, "spots": L.spots, "rings": L.rings, "tail_z": -.74 * S.z},
		"no_hit": no_hit, "hit_clear": .03 if L.get("bound", false) else .12, "grain": .5 / S.y, "cell": cell, "k": cell * 1.9, "sigma": cell * 1.35, "bones": B, "caps": C, "legs": legs,
		"tall": 1.3 * S.y, "run_at": 4.8 * S.y,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.5, "duty": .6, "off": [0, .5, .25, .75]},
			"walk": {"v": 2.4 * S.y, "f": 1.0, "duty": .5 if L.get("bound", false) else .64, "off": walk_off},   # (strides as long as it is tall)
			"run": {"v": 12.0 * S.y, "f": 2.4, "duty": .36, "off": run_off},
			"strike": {"v": 0.0, "f": 1.0, "duty": 1.0, "off": [0, 0, 0, 0]}}}


## A cat's own movement over its feet: it carries its head low and level as it walks, flexes its back at the run
## (the bound), and its tail swings; to strike it crouches, then springs at the throat with its jaw open.
static func cat_pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	var S: float = d.tall / 1.3
	match g:
		"stand" when d.get("graze", false):
			# it grazes: down to the ground a while, then up to chew and look about
			var dn := SculptForm._sm(.05, .18, ph_) * (1.0 - SculptForm._sm(.5, .62, ph_))
			add["chest"] = Vector3(0, .006 * sin(a * 2.0) - .03 * dn * S, 0)
			rot["chest"] = Vector3(.12 * dn, 0, 0)
			rot["neck"] = Vector3(1.05 * dn - .05, .2 * sin(a) * (1.0 - dn) + .1 * sin(a * 6.0) * dn, 0)
			rot["head"] = Vector3(.35 * dn, .15 * sin(a + .6) * (1.0 - dn), 0)
			rot["jaw"] = Vector3(.05 + .05 * sin(a * 14.0), 0, .04 * sin(a * 7.0))   # chewing, side to side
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
			if d.get("graze", false):
				rot["neck"] = Vector3(.05 * sin(a * 2.0), 0, 0)   # head up, nodding with each step
				rot["head"] = Vector3(-.05 * sin(a * 2.0), .05 * sin(a), 0)
			else:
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
		"strike" when d.get("boar", false):
			# it gores: head down and driving in, then the head tossed up and aside to rip with the tusks
			var low := SculptForm._sm(0, .3, ph_) * (1.0 - SculptForm._sm(.55, .7, ph_))
			var drive := SculptForm._sm(.25, .5, ph_) * (1.0 - SculptForm._sm(.7, 1.0, ph_))
			var toss := SculptForm._sm(.45, .6, ph_) * (1.0 - SculptForm._sm(.75, 1.0, ph_))
			add["body"] = Vector3(0, -.04 * low * S, .25 * drive * S)
			rot["body"] = Vector3(.06 * low, 0, 0)
			rot["neck"] = Vector3(.45 * low - .5 * toss, .25 * toss, 0)
			rot["head"] = Vector3(.2 * low - .3 * toss, .2 * toss, .25 * toss)
			rot["jaw"] = Vector3(.05 + .15 * toss, 0, 0)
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


## A goat's head: long and narrow, the face sloping down to a soft muzzle; the saiga's nose hangs over its mouth.
static func _goat_head(L: Dictionary, hcap: Callable) -> void:
	hcap.call("head", Vector3(0, 1.2, .86), Vector3(0, 1.19, .93), .11, .105)   # the poll
	for s in [-1.0, 1.0]:
		hcap.call("head", Vector3(s * .06, 1.225, .95), Vector3(s * .05, 1.2, 1.02), .035, .025)   # the brow ridge, over the eye
	hcap.call("head", Vector3(0, 1.18, .96), Vector3(0, 1.07, 1.17), .095, .055)   # the face, sloping down
	for s in [-1.0, 1.0]:
		hcap.call("head", Vector3(s * .06, 1.13, .93), Vector3(s * .045, 1.08, 1.04), .06, .04)   # the cheeks
	if L.get("nose", "") == "saiga":
		# the saiga's nose: a soft trunk, swollen and hanging over the mouth, to warm the steppe's dust out of its breath
		hcap.call("head", Vector3(0, 1.1, 1.1), Vector3(0, 1.06, 1.22), .07, .075)
		hcap.call("head", Vector3(0, 1.06, 1.22), Vector3(0, 1.0, 1.25), .075, .05)
		for s in [-1.0, 1.0]:
			hcap.call("head", Vector3(s * .028, 1.0, 1.265), Vector3(s * .028, .995, 1.27), .016, .016, 2, true)   # nostrils
	else:
		hcap.call("head", Vector3(0, 1.07, 1.16), Vector3(0, 1.055, 1.19), .052, .046)   # the muzzle, soft
		hcap.call("head", Vector3(0, 1.062, 1.205), Vector3(0, 1.06, 1.207), .03, .03, 10, true)   # the nose, bare
		for s in [-1.0, 1.0]:
			hcap.call("head", Vector3(s * .02, 1.06, 1.232), Vector3(s * .028, 1.068, 1.226), .008, .008, 2, true)
	hcap.call("jaw", Vector3(0, 1.04, .95), Vector3(0, 1.02, 1.16), .065, .04)
	hcap.call("jaw", Vector3(0, 1.035, 1.17), Vector3(0, 1.03, 1.19), .03, .02, 10, true)   # the lip


## Horns, ridged, of bone: swept up and back (the goat's and the ibex's, his great and knotted), down and out
## (the musk goat's, a boss over the brow), straight up and ringed (the saiga's), or buds (a kid's).
static func _horns(L: Dictionary, hcap: Callable) -> void:
	var hk: String = L.horns
	var hs: float = L.get("horn", 1.0)
	for s in [-1.0, 1.0]:
		var pts: Array = []
		var r0 := .03
		match hk:
			"sweep":   # up from the brow, then back in an arc
				for i in 7:
					var t := i / 6.0
					var an := t * 1.7 * minf(hs, 1.2)
					pts.append(Vector3(s * (.05 + .05 * t * hs), 1.27, .9) + Vector3(0, sin(an), -(1.0 - cos(an))) * .3 * hs)
				r0 = .032 * clampf(hs, .7, 1.4)
			"musk":   # a boss over the brow, down beside the face, then out and up at the tips
				hcap.call("head", Vector3(s * .02, 1.29, .86), Vector3(s * .1, 1.28, .85), .05, .045, 1, true)
				for i in 8:
					var t := i / 7.0
					pts.append(Vector3(s * (.1 + .13 * t + .03 * sin(t * PI)), 1.28 - .22 * sin(t * PI * .8), .85 + .15 * t))
				r0 = .045
			"lyre":   # straight up, a little out and forward at the tips, ringed; the colour of old wax
				for i in 6:
					var t := i / 5.0
					pts.append(Vector3(s * (.045 + .04 * t), 1.26 + .26 * t * hs, .9 - .03 * t + .06 * t * t))
				r0 = .022
			_:   # buds
				hcap.call("head", Vector3(s * .045, 1.26, .87), Vector3(s * .05, 1.285, .86), .016, .01, 1, true)
				continue
		for i in pts.size() - 1:
			var t := i / float(pts.size() - 1)
			var r1 := r0 * (1.0 - t * .78)
			var r2 := r0 * (1.0 - (i + 1) / float(pts.size() - 1) * .78)
			hcap.call("head", pts[i], pts[i + 1], r1, r2, 1, true)
			if hk != "musk" and L.get("ridges", 0) > 0:   # the knots, ridges standing across the front of each horn
				for j in L.ridges:
					var q: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], (j + .5) / float(L.ridges))
					var rr := lerpf(r1, r2, (j + .5) / float(L.ridges))
					hcap.call("head", q, q, rr * 1.18, rr * 1.18, 1, true)


## A tusker's head: a long wedge from a broad brow down to the snout's flat disc, the cheeks heavy, a small mouth,
## and the tusks: the lower curling up and out past the lip, worn sharp against the smaller upper ones.
static func _boar_head(hcap: Callable) -> void:
	hcap.call("head", Vector3(0, 1.2, .83), Vector3(0, 1.17, .93), .14, .13)   # the poll and brow
	hcap.call("head", Vector3(0, 1.16, .94), Vector3(0, 1.05, 1.22), .11, .06)   # the face, a wedge
	for s in [-1.0, 1.0]:
		hcap.call("head", Vector3(s * .075, 1.09, .9), Vector3(s * .06, 1.04, 1.04), .085, .05)   # the heavy cheeks
		hcap.call("head", Vector3(s * .05, 1.2, .96), Vector3(s * .04, 1.17, 1.02), .03, .02)   # the brow over the eye
	hcap.call("head", Vector3(0, 1.047, 1.235), Vector3(0, 1.045, 1.245), .05, .05, 10, true)   # the snout's disc
	for s in [-1.0, 1.0]:
		hcap.call("head", Vector3(s * .018, 1.045, 1.282), Vector3(s * .018, 1.045, 1.284), .008, .013, 2, true)   # nostrils
	hcap.call("jaw", Vector3(0, .99, .9), Vector3(0, .985, 1.16), .07, .04)
	hcap.call("jaw", Vector3(0, 1.005, 1.05), Vector3(0, 1.0, 1.15), .03, .025, 2, true)   # the mouth's dark
	for s in [-1.0, 1.0]:
		var pts := [Vector3(s * .04, 1.0, 1.12), Vector3(s * .065, 1.035, 1.135), Vector3(s * .085, 1.075, 1.12), Vector3(s * .09, 1.11, 1.09)]
		for i in pts.size() - 1:
			hcap.call("jaw", pts[i], pts[i + 1], .017 - i * .004, .013 - i * .0045, 7, true)   # the tusk, ivory
		hcap.call("head", Vector3(s * .045, 1.04, 1.13), Vector3(s * .062, 1.06, 1.12), .011, .005, 7, true)   # the upper, worn


## A hare's head: round, the muzzle blunt and soft over a cleft lip, whiskered, the eyes great on its sides.
static func _hare_head(hcap: Callable) -> void:
	hcap.call("head", Vector3(0, 1.18, .87), Vector3(0, 1.16, .96), .145, .135)   # the skull
	hcap.call("head", Vector3(0, 1.11, 1.0), Vector3(0, 1.09, 1.09), .1, .085)   # the muzzle
	for s in [-1.0, 1.0]:
		hcap.call("head", Vector3(s * .035, 1.08, 1.1), Vector3(s * .035, 1.07, 1.12), .045, .04)   # the whisker pads
		hcap.call("head", Vector3(s * .09, 1.12, .95), Vector3(s * .09, 1.1, 1.0), .08, .065)   # the cheeks
	hcap.call("head", Vector3(0, 1.115, 1.14), Vector3(0, 1.105, 1.15), .022, .02, 10, true)   # the nose, bare
	hcap.call("jaw", Vector3(0, 1.03, .96), Vector3(0, 1.035, 1.08), .06, .045)
	for s in [-1.0, 1.0]:
		hcap.call("head", Vector3(s * .008, 1.075, 1.135), Vector3(s * .008, 1.055, 1.13), .008, .006, 7, true)   # the long teeth
		for j in 3:   # whiskers, fine and pale
			hcap.call("head", Vector3(s * .06, 1.085 - j * .012, 1.1), Vector3(s * .17, 1.1 - j * .03, 1.07), .0016, .0008, 7, true)


# ---------------------------------------------------------------- the shore's and the glass's small beasts

## The Grey Crab of the Domes coast (bible, Gameplay 0.35: "grey crabs ... on the bunker coast", their shells wanted
## by the far errands): a flat grey shell rough with knobs and wider than long, two claws held up before it, the
## right the heavier, eyes on stalks, four legs a side. Drawn facing +X, so that as the beast goes ahead (+Z) the
## crab goes as crabs go, sideways; to strike it turns to face what it pinches.
static func crab() -> Dictionary:
	var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(z, y, -x)   # (its own front, +Z, laid along +X)
	var B := [["body", "", P.call(0, .17, 0)], ["head", "body", P.call(0, .19, .12)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 11, rigid := false) -> void:
		C.append([b, P.call(a.x, a.y, a.z), P.call(e.x, e.y, e.z), r1, r2, m, rigid])
	# the shell: flat, broad before and drawn in behind, a rim along its front edge
	cap.call("body", Vector3(-.14, .18, .02), Vector3(.14, .18, .02), .085, .085)
	cap.call("body", Vector3(-.07, .17, -.06), Vector3(.07, .17, -.06), .075, .075)
	cap.call("body", Vector3(-.18, .185, .065), Vector3(.18, .185, .065), .045, .04)
	cap.call("body", Vector3(0, .13, .0), Vector3(0, .13, -.05), .08, .07)   # the belly under it
	for i in 9:   # knobs and ridges on its back, barnacled
		var p := Vector3(sin(i * 2.1) * .11, .255 - absf(sin(i * 2.1)) * .03, .06 - (i % 4) * .04)
		cap.call("body", p, p, .012 + (i % 3) * .005, .012, 1, true)
	# eyes on stalks, and the small mouthparts under them
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .035, .21, .1), Vector3(s * .045, .29, .12), .009, .007, 2, true)
		cap.call("head", Vector3(s * .046, .298, .122), Vector3(s * .046, .298, .122), .014, .014, 2, true)
		cap.call("head", Vector3(s * .02, .15, .11), Vector3(s * .015, .13, .13), .012, .008, 2, true)
	# the claws: an arm of two joints, then the pincer, its moving finger over the fixed one (the right is the bigger)
	for s in [-1.0, 1.0]:
		var S := "L" if s < 0 else "R"
		var big := 1.25 if s > 0 else 1.0
		var sh := Vector3(s * .12, .16, .09)
		var el := Vector3(s * .19, .21, .17)
		var wr := Vector3(s * .12, .24, .25)
		B.append(["arm" + S, "body", P.call(sh.x, sh.y, sh.z)])
		B.append(["claw" + S, "arm" + S, P.call(el.x, el.y, el.z)])
		B.append(["pinch" + S, "claw" + S, P.call(wr.x, wr.y, wr.z)])
		cap.call("arm" + S, sh, el, .028, .026)
		cap.call("claw" + S, el, wr, .03 * big, .036 * big)
		cap.call("pinch" + S, wr, wr + Vector3(-s * .015, -.01, .09 * big), .045 * big, .02 * big)   # the hand and its fixed finger
		cap.call("pinch" + S, wr + Vector3(-s * .01, -.01, .08 * big), wr + Vector3(-s * .025, -.015, .13 * big), .014 * big, .004, 2, true)
		cap.call("pinch" + S, wr + Vector3(0, .03 * big, .02), wr + Vector3(-s * .02, .025 * big, .12 * big), .018 * big, .006, 2, true)   # the moving finger, dark-tipped
	var legs := []
	var off := []
	for i in 4:
		for s in [-1.0, 1.0]:
			var S := ("L" if s < 0 else "R") + str(i)
			var z := .06 - i * .055
			var hip := Vector3(s * .17, .16, z)
			var knee := Vector3(s * .25, .19, z * 1.3)
			var tip := Vector3(s * .3, 0, z * 1.5 - .01)
			B.append(["fem" + S, "body", P.call(hip.x, hip.y, hip.z)])
			B.append(["tib" + S, "fem" + S, P.call(knee.x, knee.y, knee.z)])
			B.append(["tip" + S, "tib" + S, P.call(tip.x, tip.y, tip.z)])
			cap.call("fem" + S, hip, knee, .016, .012)
			cap.call("tib" + S, knee, knee, .013, .013)
			cap.call("tib" + S, knee, tip + Vector3(0, .03, 0), .012, .007)
			cap.call("tip" + S, tip + Vector3(0, .03, 0), tip, .007, .002, 2, true)
			var tp: Vector3 = P.call(tip.x, tip.y, tip.z)
			legs.append({"chain": ["fem" + S, "tib" + S, "tip" + S], "home": Vector2(tp.x, tp.z), "up": Vector3.ZERO,
				"pole": P.call(s * .4, 1, 0), "lift": .06, "end": tp, "nofoot": true})
			off.append(((i + (1 if s > 0 else 0)) % 2) * .5 + i * .06)
	var still := []
	for o in off:
		still.append(0)
	return {"key": "kcrab", "crab": true, "hit_clear": .02, "warn": Color(.1, .1, .1), "flesh": Color(.62, .66, .72), "dust_k": .25, "pupil": 0.0, "grain": 2.5,
		"cell": .008, "k": .016, "sigma": .011, "bones": B, "caps": C, "legs": legs, "tall": .3, "run_at": 1.5,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .6, "off": off},
			"walk": {"v": .5, "f": 2.0, "duty": .6, "off": off},
			"run": {"v": 1.6, "f": 4.0, "duty": .5, "off": off},
			"strike": {"v": 0.0, "f": 1.0 / 1.2, "duty": 1.0, "off": still}}}


## A crab's movement: its claws held up and working at the stand; to strike it turns to face, rears and pinches.
static func crab_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	for S in ["L", "R"]:
		var s := -1.0 if S == "L" else 1.0
		rot["arm" + S] = Vector3(0, 0, .1 * sin(a * 2.0 + s))
		rot["pinch" + S] = Vector3(0, .15 * maxf(0.0, sin(a * 3.0 + s)), 0)
	match g:
		"stand":
			add["body"] = Vector3(0, .004 * sin(a * 2.0), 0)
			rot["head"] = Vector3(0, .1 * sin(a), 0)
		"walk", "run":
			add["body"] = Vector3(0, .005 * cos(a * 4.0), 0)
			rot["body"] = Vector3(.04 * sin(a * 2.0), 0, 0)
		"strike":
			var turn := SculptForm._sm(0, .25, ph_) * (1.0 - SculptForm._sm(.8, 1.0, ph_))
			var snap := SculptForm._sm(.45, .55, ph_) * (1.0 - SculptForm._sm(.6, .85, ph_))
			rot["body"] = Vector3(0, -PI * .5 * turn, -.25 * turn)   # faces it, and rears
			add["body"] = Vector3(0, .03 * turn, 0)
			for S in ["L", "R"]:
				rot["claw" + S] = Vector3(0, 0, .6 * snap * (-1.0 if S == "L" else 1.0))
				rot["pinch" + S] = Vector3(0, .5 * (1.0 - snap) * turn, 0)
	return []


## The Glass-Back Beetle of Quietglass (bible, Deep lore: "the beetles grew backs of glass from what they ate"): a
## low dark body, wet-shining, under a high dome (drawn as the beast's own glass over it, near); a small head with
## jaws and long feelers; six short legs. The skin's dome is dark: far off, and under the glass, it is its shape.
static func beetle() -> Dictionary:
	var B := [["body", "", Vector3(0, .12, 0)], ["head", "body", Vector3(0, .12, .23)]]
	var C := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 2, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	cap.call("body", Vector3(0, .11, .15), Vector3(0, .1, -.2), .085, .07)   # the underbody
	cap.call("body", Vector3(0, .15, .1), Vector3(0, .14, .18), .07, .06)   # the shield behind the head
	cap.call("body", Vector3(0, .18, .04), Vector3(0, .18, -.1), .15, .14)   # the dome, under its glass
	cap.call("head", Vector3(0, .12, .2), Vector3(0, .11, .27), .05, .04)
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .035, .14, .26), Vector3(s * .035, .14, .26), .012, .012, 2, true)   # eyes
		cap.call("head", Vector3(s * .02, .09, .29), Vector3(s * .005, .085, .33), .009, .002, 10, true)   # jaws
		cap.call("head", Vector3(s * .025, .14, .28), Vector3(s * .07, .2, .38), .005, .003, 2, true)   # feelers
		cap.call("head", Vector3(s * .07, .2, .38), Vector3(s * .1, .19, .45), .003, .002, 2, true)
	var legs := []
	var off := []
	for i in 3:
		for s in [-1.0, 1.0]:
			var S := ("L" if s < 0 else "R") + str(i)
			var z := .12 - i * .12
			var hip := Vector3(s * .08, .1, z)
			var knee := Vector3(s * .19, .17, z * 1.2)
			var tip := Vector3(s * .26, 0, z * 1.4)
			B.append(["fem" + S, "body", hip])
			B.append(["tib" + S, "fem" + S, knee])
			B.append(["tip" + S, "tib" + S, tip])
			cap.call("fem" + S, hip, knee, .02, .016)
			cap.call("tib" + S, knee, tip + Vector3(0, .02, 0), .015, .008)
			cap.call("tip" + S, tip + Vector3(0, .02, 0), tip, .008, .003, 7, true)
			legs.append({"chain": ["fem" + S, "tib" + S, "tip" + S], "home": Vector2(tip.x, tip.z), "up": Vector3.ZERO,
				"pole": Vector3(s * .4, 1, 0), "lift": .05, "end": tip, "nofoot": true})
			off.append(((i + (1 if s > 0 else 0)) % 2) * .5)   # (the tripod: three feet down while three swing)
	var still := []
	for o in off:
		still.append(0)
	return {"key": "kbeetle", "beetle": true, "hit_clear": .02, "warn": Color(.1, .1, .1), "pupil": 0.0, "grain": 2.5,
		"cell": .008, "k": .016, "sigma": .011, "bones": B, "caps": C, "legs": legs, "tall": .35, "run_at": 1.2,
		"gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .6, "off": off},
			"walk": {"v": .4, "f": 2.0, "duty": .55, "off": off},
			"run": {"v": 1.2, "f": 4.0, "duty": .5, "off": off},
			"strike": {"v": 0.0, "f": 1.0 / 1.2, "duty": 1.0, "off": still}}}


## The beetle's back of grown glass over its drawn body, riding on its body's bone (glass: the beast's glass, with
## the fog's light in it).
static func glass_dome(f: SculptForm, glass: Material) -> void:
	if f.skel == null or f.skel.find_bone("body") < 0:
		return
	var at := BoneAttachment3D.new()
	at.bone_name = "body"
	f.skel.add_child(at)
	var shell := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.2
	sm.is_hemisphere = true
	shell.mesh = sm
	shell.material_override = glass
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.scale = Vector3(1.0, 1.15, 1.25)
	shell.position = Vector3(0, 0.02, -0.03)   # (from the body's bone, at 0.12: over the dark dome under it)
	shell.name = "Glass"
	at.add_child(shell)


static func beetle_pose(ph_: float, g: String, rot: Dictionary, add: Dictionary) -> Array:
	var a := ph_ * TAU
	match g:
		"stand":
			rot["head"] = Vector3(.05 * sin(a * 2.0), .15 * sin(a), 0)
		"walk", "run":
			add["body"] = Vector3(0, .003 * cos(a * 4.0), 0)
			rot["body"] = Vector3(0, .03 * sin(a * 2.0), 0)
		"strike":
			var rear := SculptForm._sm(0, .35, ph_) * (1.0 - SculptForm._sm(.75, 1.0, ph_))
			var bite := SculptForm._sm(.45, .55, ph_) * (1.0 - SculptForm._sm(.6, .8, ph_))
			rot["body"] = Vector3(-.25 * rear, 0, 0)
			add["body"] = Vector3(0, .03 * rear, .06 * bite)
			rot["head"] = Vector3(.3 * bite - .2 * rear, 0, 0)
	return []
