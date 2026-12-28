class_name SculptFolk
## People drawn in code (SculptForm), starting with the Unlit (bible, Peoples: "Narrow, still and hooded, faces
## turned away. An eye drawn closed on their gear. Salt carried and never used."; art bible: "Narrow and still,
## hoods pulled forward, faces turned down and away"). One body for the five who meet you on the road, each with
## its own cloth, gear and weapon:
##   ugun   Unlit Gunman: former guards and caravan hands; a rust-dyed coat and a carbine
##   ublade Unlit Blade: duellists, often former wardens; an ochre coat, a warden's pauldron and a straight sword
##   ubrute Unlit Breaker: former smiths and quarrymen; undyed, under thick plate, with a great maul
##   umark  Unlit Marksman: former watchmen of the walls; a long slate cloak and a long rifle with a glass
##   uflame Unlit Firebrand: former lamp-trimmers; a soot-black coat, singed, and a lit blade
## What is held hangs on its own bone (gun), set each frame where the pose wants it; the hands reach for it.
## Its parts that must be crisp (the stock, the blade, the plate) are slabs: flat boxes merged into the skin
## whole on their bone (tools/make_forms.gd).
## mat: 9 cloth (dyed by the kind's cloth), 10 leather, 11 skin; the rest as the forms'.

const GRIP := Vector3(.16, 1.0, .25)   ## where what is held sits at rest (the gun bone)
## Pieces a person may or may not wear, drawn into every one of its kind and shown or hidden one by one
## (form_paint.gdshaderinc, "own"), so no two of a band look alike (art bible, Modular clothes: "Seeded mixes
## give every townsperson a look of their own"). Each is tagged in its material as material + 16 * piece.
const P_HELMET := 1    ## a helmet taken from the dead (the Hearthless); FoeArmour's helmet goes with it
const P_CAP := 2       ## a knitted cap, rolled at the brim
const P_HAT := 3       ## a leather hat, its brim down at the front
const P_SCARF := 4     ## a rag drawn up over the mouth and nose against the dust
const P_ROLL := 5      ## a bedroll strapped across the small of the back
const P_GOGGLES := 6   ## old-world goggles pushed up on the brow
const P_SATCHEL := 7   ## a satchel at the back of the hip
const KEYS := ["ugun", "ublade", "ubrute", "umark", "uflame"]
## The Unlit met in bands, each one a little unlike the next (the singular ones, the deacon and the warden, the
## knight and the man in the coat, stay as they are)
const UNLIT_BANDS := ["ugun", "ublade", "ubrute", "umark", "uflame", "utunnel"]
## kind: [cloth dye, weapon, broad, warn]
const LOOK := {
	"ugun": [Color(1.12, .72, .56), "rifle", 1.0],
	"ublade": [Color(1.15, .98, .62), "sword", 1.0],
	"ubrute": [Color(1.05, 1.0, .9), "maul", 1.28],
	"umark": [Color(.62, .72, .85), "long", 1.0],
	"uflame": [Color(.42, .38, .36), "flame", 1.0],
	# not the Unlit: the Order's own, gone wrong (bible, Foes)
	"udeacon": [Color(.88, .86, .8), "", .95, {"hem": .06, "emblem": false, "belt": false, "head": "deacon", "warn": Color("9a5cc8")}],
	"uwarden": [Color(.5, .47, .44), "spade", 1.1, {"hem": .3, "emblem": false, "head": "hat", "size": 1.3, "warn": Color("9a5cc8")}],
	# the Unlit of the Undernet, who went down to hide from the light: wound in strips to the eyes, the eyes behind
	# smoked glass (bible, Deep lore: "they cannot bear to be looked at from the front")
	"utunnel": [Color(.4, .33, .25), "rifle", .95, {"head": "wraps", "emblem": false}],
	# the man in the coat: a long coat that is never warm, a broad hat, a smoke, a sawn-off shotgun under the coat
	"ucoat": [Color(.3, .28, .27), "shotgun", 1.0, {"hem": .3, "emblem": false, "head": "coat", "warn": Color("ffb070"), "stow_far": true}],
	"uvigil": [Color(.7, .74, .78), "lantern", .95, {"hem": .1, "emblem": false, "belt": false, "warn": Color(.62, .8, 1.0), "ghost": true, "float": true}],
	# the Hearthless (bible, Peoples and factions): as road raiders, but grey, with no band colour, a town badge torn off
	"xrifle": [Color(.66, .66, .64), "rifle", 1.0, {"hem": .82, "emblem": false, "head": "helmet", "vest": true, "badge": true, "looks": true}],
	"xpistol": [Color(.58, .58, .57), "pistol", .96, {"hem": .86, "emblem": false, "head": "bare", "vest": true, "badge": true, "looks": true}],
	"xshot": [Color(.52, .53, .52), "shotgun", 1.06, {"hem": .8, "emblem": false, "head": "helmet", "vest": true, "badge": true, "looks": true}],
	"xbow": [Color(.6, .6, .58), "bow", .95, {"hem": .86, "emblem": false, "head": "bare", "vest": true, "badge": true, "quiver": true, "looks": true}],
	"xknife": [Color(.62, .6, .58), "knife", .94, {"hem": .86, "emblem": false, "head": "bare", "badge": true, "looks": true}],
	"xspear": [Color(.6, .6, .56), "spear", 1.0, {"hem": .84, "emblem": false, "head": "bare", "badge": true, "looks": true}],
	# the townsfolk (the pilot of their sculpted bodies, behind Game.sculpt_town): a townsman about his day, his
	# coat undyed linen and worn, his face up and bare to the world, no weapon; his cap or hat and satchel his own
	"tman": [Color(.74, .66, .54), "", 1.0, {"hem": .78, "emblem": false, "head": "bare", "looks": true, "town": true, "head_up": true}],
	"uknight": [Color(.55, .2, .16), "great", 1.22, {"hem": .5, "emblem": false, "head": "helm", "plate": true, "size": 1.2, "warn": Color("e2402a"), "heat": .6}],
}


static func unlit(k: String) -> Dictionary:
	var look: Array = LOOK[k]
	var wb: String = look[1]
	var W: float = look[2]   # how broad: the Breaker is a smith under plate
	var O: Dictionary = (look[3] if look.size() > 3 else {}).duplicate()
	if k in UNLIT_BANDS:
		O["extras"] = true   # (the Unlit of the road: a bedroll or a satchel on some)
	var B := [["body", "", Vector3(0, .98, 0)], ["pelvis", "body", Vector3(0, .98, 0)], ["spine", "pelvis", Vector3(0, 1.16, -.01)],
		["chest", "spine", Vector3(0, 1.36, 0)], ["neck", "chest", Vector3(0, 1.52, .01)], ["head", "neck", Vector3(0, 1.62, .03)],
		["gun", "chest", GRIP]]
	var C := []
	var S := []   # slabs: [bone, a, b, side, width, thickness, taper, material]
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 9, rigid := false) -> void:
		C.append([b, a * Vector3(W, 1, W) if b != "gun" else a, e * Vector3(W, 1, W) if b != "gun" else e, r1 * (W if b != "gun" else 1.0), r2 * (W if b != "gun" else 1.0), m, rigid])
	var slab := func(b: String, a: Vector3, e: Vector3, side: Vector3, w: float, t: float, taper: float, m: int) -> void:
		S.append([b, a, e, side, w, t, taper, m])
	# the trunk: narrow, a coat over it, belted; wider than it is deep
	for s in [-1.0, 1.0]:
		cap.call("pelvis", Vector3(s * .05, .94, -.005), Vector3(s * .05, 1.1, -.01), .1, .1)
		cap.call("spine", Vector3(s * .05, 1.1, -.01), Vector3(s * .055, 1.28, .0), .1, .11)
		cap.call("chest", Vector3(s * .055, 1.27, .0), Vector3(s * .06, 1.41, -.01), .11, .1)
	cap.call("chest", Vector3(-.15, 1.43, -.01), Vector3(.15, 1.43, -.01), .06, .06)   # the shoulders, sloped
	if O.get("belt", true):
		cap.call("pelvis", Vector3(0, .975, 0), Vector3(0, 1.015, 0), .14, .14, 10)   # the belt
		for s in [-1.0, 1.0]:
			cap.call("pelvis", Vector3(s * .12, .97, .06), Vector3(s * .13, .93, .07), .04, .036, 10)   # pouches (the salt, never used)
		cap.call("pelvis", Vector3(-.03, .99, .14), Vector3(.03, .99, .14), .022, .022, 6, true)   # the buckle
	else:
		cap.call("pelvis", Vector3(0, .98, 0), Vector3(0, 1.0, 0), .13, .13, 4)   # a cord
		for s in [-1.0, 1.0]:
			cap.call("pelvis", Vector3(s * .04, .98, .125), Vector3(s * .05, .82, .135), .012, .01, 4, true)   # its ends, hanging
	# the coat's skirts, split: the front halves go with the legs, the back hangs from the hips
	var hem: float = O.get("hem", .62 if wb != "long" else .4)
	for s in [-1.0, 1.0]:
		var L := "L" if s < 0 else "R"
		# in pleats, flaring to the hem: the front ones go with the leg, the back hang from the hips
		for i in 3:
			var ang := -0.35 + i * 0.9   # round the hip from the front to the side
			var top := Vector3(s * (.035 + .09 * sin(ang + .35)), .93, .1 * cos(ang + .35) - .02)
			var bot := Vector3(s * (.05 + .14 * sin(ang + .35)), hem, .15 * cos(ang + .35) - .01)
			cap.call("thigh" + L if i < 2 else "pelvis", top, bot, .05, .04)
		for i in 2:
			var top := Vector3(s * (.03 + .06 * i), .93, -.08)
			var bot := Vector3(s * (.04 + .1 * i), hem + .02, -.15)
			cap.call("pelvis", top, bot, .055, .042)
	if wb == "long":
		# the marksman's cloak, from the shoulders to the shins
		cap.call("chest", Vector3(0, 1.42, -.06), Vector3(0, 1.1, -.13), .13, .15)
		cap.call("pelvis", Vector3(0, 1.0, -.1), Vector3(0, .42, -.16), .14, .16)
	var hd: String = O.get("head", "hood")
	if hd in ["hood", "wraps"]:
		# the neck in a scarf, the head deep in its hood, turned down
		cap.call("neck", Vector3(0, 1.48, 0), Vector3(0, 1.56, .02), .07, .066)
		cap.call("head", Vector3(0, 1.64, .0), Vector3(0, 1.68, -.03), .098, .095)   # the hood's crown
		cap.call("head", Vector3(0, 1.7, -.07), Vector3(0, 1.62, -.18), .06, .015)   # its tip, hanging behind
		cap.call("head", Vector3(0, 1.72, .04), Vector3(0, 1.685, .19), .068, .034)   # pulled well forward over the brow, to a peak
		for s in [-1.0, 1.0]:
			cap.call("head", Vector3(s * .08, 1.69, .1), Vector3(s * .078, 1.54, .1), .032, .03)   # its edge, close round the face and deep
			cap.call("neck", Vector3(s * .07, 1.6, .0), Vector3(s * .13, 1.45, -.02), .055, .06)   # falling to the shoulders
			cap.call("chest", Vector3(s * .04, 1.5, -.02), Vector3(s * .17, 1.42, -.03), .075, .06)   # the mantle on the shoulders
		cap.call("chest", Vector3(0, 1.5, -.08), Vector3(0, 1.3, -.13), .09, .07)   # and down the back
		if hd == "hood":
			cap.call("head", Vector3(0, 1.6, .04), Vector3(0, 1.6, .04), .085, .085, 11, true)   # the face, deep in the hood
			cap.call("head", Vector3(0, 1.565, .085), Vector3(0, 1.575, .07), .05, .05, 9, true)   # a scarf over its mouth
			cap.call("head", Vector3(-.035, 1.627, .107), Vector3(.035, 1.627, .107), .015, .015, 11, true)   # a heavy brow
			for s in [-1.0, 1.0]:
				cap.call("head", Vector3(s * .036, 1.613, .114), Vector3(s * .014, 1.61, .119), .009, .008, 2, true)   # the eyes sunk and shut
				cap.call("head", Vector3(s * .05, 1.594, .098), Vector3(s * .05, 1.594, .098), .018, .018, 11, true)   # a cheekbone, the face gone thin
			cap.call("head", Vector3(0, 1.596, .122), Vector3(0, 1.58, .128), .012, .01, 11, true)   # the nose
		else:
			# the face wound round in strips of old cloth, each a little askew, and goggles of smoked glass
			var fc := Vector3(0, 1.6, .05)
			cap.call("head", fc, fc, .086, .086, 10, true)
			for i in 5:
				var dy := -.06 + i * .027
				var R := sqrt(maxf(.086 * .086 - dy * dy, .0)) + .006
				var prev := Vector3.INF
				for j in 7:
					var th := -1.3 + j * 2.6 / 6.0
					var p := fc + Vector3(sin(th) * R, dy + .007 * sin(i * 2.3 + th), cos(th) * R)
					if prev != Vector3.INF and not (i == 3 and abs(th) < .7):   # (a gap left for the eyes)
						cap.call("head", prev, p, .011, .011, 4, true)
					prev = p
			for s in [-1.0, 1.0]:
				cap.call("head", Vector3(s * .034, 1.621, .124), Vector3(s * .034, 1.621, .138), .019, .018, 6, true)   # a goggle's rim
				cap.call("head", Vector3(s * .034, 1.621, .148), Vector3(s * .034, 1.621, .149), .013, .013, 3, true)   # its glass, a dull glow
			cap.call("head", Vector3(-.012, 1.623, .136), Vector3(.012, 1.623, .136), .005, .005, 6, true)   # the bridge
			cap.call("head", Vector3(-.075, 1.625, .09), Vector3(-.09, 1.63, .0), .008, .008, 10, true)   # the strap
			cap.call("head", Vector3(.075, 1.625, .09), Vector3(.09, 1.63, .0), .008, .008, 10, true)
			cap.call("pelvis", Vector3(-.1, .95, .12), Vector3(-.14, .7, .08), .012, .01, 4, true)   # a loose end of the wrappings
	elif hd == "coat":
		# the turned-up collar, a lean face, unshaven, a smoke in the corner of the mouth and a broad hat low
		cap.call("neck", Vector3(0, 1.48, 0), Vector3(0, 1.56, .02), .055, .05, 11)
		cap.call("head", Vector3(0, 1.61, .03), Vector3(0, 1.66, .01), .08, .082, 11)   # the head
		cap.call("head", Vector3(0, 1.55, .05), Vector3(0, 1.57, .07), .055, .045, 11)   # the jaw, long
		for s in [-1.0, 1.0]:
			cap.call("head", Vector3(s * .03, 1.625, .098), Vector3(s * .03, 1.625, .098), .011, .009, 2, true)
			cap.call("head", Vector3(s * .03, 1.625, .106), Vector3(s * .03, 1.625, .106), .004, .004, 3, true)   # a glint
			cap.call("head", Vector3(s * .045, 1.643, .1), Vector3(s * .015, 1.648, .104), .006, .006, 2, true)   # the brows, drawn down
			# the collar, turned up to the ears
			cap.call("chest", Vector3(s * .07, 1.45, .05), Vector3(s * .085, 1.6, .03), .025, .035, 9)
			cap.call("chest", Vector3(s * .06, 1.45, -.05), Vector3(s * .07, 1.62, -.06), .03, .04, 9)
		cap.call("head", Vector3(0, 1.607, .104), Vector3(0, 1.59, .113), .01, .008, 11, true)   # the nose
		cap.call("head", Vector3(-.02, 1.567, .1), Vector3(.01, 1.566, .104), .005, .005, 2, true)   # the mouth, set
		cap.call("head", Vector3(.022, 1.566, .1), Vector3(.045, 1.558, .13), .003, .003, 1, true)   # the smoke
		cap.call("head", Vector3(.045, 1.558, .13), Vector3(.047, 1.557, .133), .0035, .0035, 3, true)   # its ember
		_brim(S, Vector3(0, 1.7, .02), .2, 0.0)
		cap.call("head", Vector3(0, 1.7, .015), Vector3(0, 1.76, .01), .09, .078, 10, true)   # the crown
		cap.call("head", Vector3(0, 1.772, .01), Vector3(0, 1.772, .01), .072, .06, 10, true)   # pinched
		cap.call("head", Vector3(0, 1.712, .015), Vector3(0, 1.716, .015), .093, .093, 4, true)   # the band
	elif hd in ["bare", "helmet"]:
		# the Hearthless: a bare head, the hair matted and cut with a knife, a face burnt by the road, unshaven, a
		# rag knotted at the throat; some wear a helmet taken from the dead, open over the face
		cap.call("neck", Vector3(0, 1.48, 0), Vector3(0, 1.56, .02), .056, .052, 11)
		cap.call("chest", Vector3(0, 1.47, .02), Vector3(0, 1.5, .05), .075, .06, 9)   # the rag at the throat
		cap.call("head", Vector3(0, 1.6, .025), Vector3(0, 1.665, .005), .084, .082, 11)   # the head
		cap.call("head", Vector3(0, 1.55, .045), Vector3(0, 1.57, .07), .056, .046, 11)   # the jaw, unshaven
		cap.call("head", Vector3(0, 1.552, .09), Vector3(0, 1.556, .1), .03, .026, 2, true)   # the stubble on the chin
		for s in [-1.0, 1.0]:
			cap.call("head", Vector3(s * .03, 1.623, .1), Vector3(s * .03, 1.623, .1), .011, .009, 2, true)   # the eyes, narrowed
			cap.call("head", Vector3(s * .045, 1.642, .1), Vector3(s * .014, 1.645, .104), .006, .006, 2, true)   # the brows
			cap.call("head", Vector3(s * .05, 1.592, .088), Vector3(s * .05, 1.592, .088), .018, .018, 11, true)   # a cheekbone
		cap.call("head", Vector3(0, 1.607, .104), Vector3(0, 1.588, .113), .011, .009, 11, true)   # the nose, broken once
		cap.call("head", Vector3(-.018, 1.566, .1), Vector3(.018, 1.567, .1), .005, .005, 2, true)   # the mouth, set hard
		var looks: bool = O.get("looks", false)
		if hd == "helmet" or looks:
			var t := P_HELMET * 16 if looks else 0   # (with looks, drawn as a piece: worn by some)
			cap.call("head", Vector3(0, 1.685, -.012), Vector3(0, 1.7, -.02), .112, .104, 6 + t, true)   # the shell, dented
			S.append(["head", Vector3(-.1, 1.645, .088), Vector3(.1, 1.645, .088), Vector3(0, 1, -.4), .025, .01, 1.0, 6 + t])   # its brim over the brow
			for s in [-1.0, 1.0]:
				cap.call("head", Vector3(s * .095, 1.635, .0), Vector3(s * .06, 1.535, .055), .007, .007, 10 + t, true)   # the chin strap
			cap.call("head", Vector3(.035, 1.75, .03), Vector3(.05, 1.735, .07), .012, .01, 2 + t, true)   # a scar across it, a round that glanced
		if looks:
			# the hair under whatever is worn, or under nothing
			cap.call("head", Vector3(0, 1.672, -.008), Vector3(0, 1.692, -.045), .091, .078, 2)   # the hair, matted
			cap.call("head", Vector3(0, 1.62, -.06), Vector3(0, 1.57, -.07), .06, .05, 2)   # long at the back, uncut
			for i in 4:
				cap.call("head", Vector3(-.05 + i * .033, 1.69, .04), Vector3(-.06 + i * .036, 1.66, .075), .016, .01, 2, true)   # hacked short over the brow
			# a knitted cap, pulled down, its brim rolled, a knot of yarn on top
			var t := P_CAP * 16
			cap.call("head", Vector3(0, 1.705, -.02), Vector3(0, 1.725, -.03), .104, .096, 9 + t, true)
			_ring(cap, "head", Vector3(0, 1.668, -.012), .097, .019, 9 + t)
			cap.call("head", Vector3(0, 1.825, -.03), Vector3(0, 1.825, -.03), .022, .022, 9 + t, true)
			# a leather hat, sweat-dark at the band, its brim pulled down at the front
			t = P_HAT * 16
			_brim(S, Vector3(0, 1.728, .012), .148, .03, 10 + t)
			cap.call("head", Vector3(0, 1.72, -.005), Vector3(0, 1.775, -.012), .094, .088, 10 + t, true)   # the crown, low
			cap.call("head", Vector3(0, 1.738, -.005), Vector3(0, 1.752, -.006), .097, .095, 4 + t, true)   # the band
			# a rag drawn up over the mouth and nose, knotted behind
			t = P_SCARF * 16
			cap.call("head", Vector3(-.035, 1.56, .08), Vector3(.035, 1.56, .08), .056, .056, 9 + t, true)
			cap.call("head", Vector3(0, 1.585, .082), Vector3(0, 1.585, .082), .042, .042, 9 + t, true)   # up over the nose, under the eyes
			cap.call("head", Vector3(0, 1.575, -.075), Vector3(.01, 1.52, -.105), .02, .012, 9 + t, true)   # the knot's ends
			# goggles of the old world, pushed up on the brow, their strap round the head
			t = P_GOGGLES * 16
			for s in [-1.0, 1.0]:
				cap.call("head", Vector3(s * .033, 1.688, .082), Vector3(s * .033, 1.694, .094), .021, .021, 10 + t, true)   # the cup
				cap.call("head", Vector3(s * .033, 1.694, .1), Vector3(s * .033, 1.695, .102), .016, .016, 6 + t, true)   # its glass, dull
			cap.call("head", Vector3(-.012, 1.69, .1), Vector3(.012, 1.69, .1), .006, .006, 10 + t, true)   # the bridge
			_ring(cap, "head", Vector3(0, 1.69, -.01), .093, .007, 10 + t)
		elif hd == "helmet":
			pass
		else:
			cap.call("head", Vector3(0, 1.672, -.008), Vector3(0, 1.692, -.045), .091, .078, 2)   # the hair, matted
			cap.call("head", Vector3(0, 1.62, -.06), Vector3(0, 1.57, -.07), .06, .05, 2)   # long at the back, uncut
			for i in 4:
				cap.call("head", Vector3(-.05 + i * .033, 1.69, .04), Vector3(-.06 + i * .036, 1.66, .075), .016, .01, 2, true)   # hacked short over the brow
	elif hd == "deacon":
		# the confessor's cowl, close and pale, the face long and grey, the lips thin
		cap.call("neck", Vector3(0, 1.48, 0), Vector3(0, 1.56, .02), .06, .055)
		cap.call("head", Vector3(0, 1.66, -.01), Vector3(0, 1.74, -.05), .1, .07)   # the cowl, tall at the back
		for s in [-1.0, 1.0]:
			cap.call("head", Vector3(s * .08, 1.64, .04), Vector3(s * .08, 1.5, .06), .03, .035)
			cap.call("chest", Vector3(s * .04, 1.5, -.02), Vector3(s * .16, 1.43, -.03), .07, .05)
			S.append(["chest", Vector3(s * .055, 1.46, .125), Vector3(s * .065, .55, .15), Vector3(1, 0, 0), .05, .008, .9, 8])   # the stole, its gold worn
		cap.call("head", Vector3(0, 1.62, .06), Vector3(0, 1.56, .08), .07, .05, 11, true)   # the face, long and grey
		for s in [-1.0, 1.0]:
			cap.call("head", Vector3(s * .028, 1.632, .11), Vector3(s * .028, 1.632, .11), .015, .012, 2, true)   # sunken
			cap.call("head", Vector3(s * .028, 1.632, .121), Vector3(s * .028, 1.632, .121), .0045, .0045, 3, true)
		cap.call("head", Vector3(-.02, 1.565, .122), Vector3(.02, 1.565, .122), .006, .006, 2, true)   # thin lips
	elif hd == "hat":
		# the gravedigger's broad hat, a scarf over the mouth, the eyes in shadow
		cap.call("neck", Vector3(0, 1.48, 0), Vector3(0, 1.56, .02), .07, .066)
		cap.call("head", Vector3(0, 1.62, .04), Vector3(0, 1.64, .03), .085, .085, 0)
		cap.call("head", Vector3(0, 1.58, .08), Vector3(0, 1.57, .1), .065, .06, 9)   # the scarf
		for s in [-1.0, 1.0]:
			cap.call("head", Vector3(s * .03, 1.64, .115), Vector3(s * .03, 1.64, .115), .012, .012, 3, true)
		_brim(S, Vector3(0, 1.71, .03), .22, 0.0)
		cap.call("head", Vector3(0, 1.72, .03), Vector3(0, 1.82, .02), .085, .075, 10, true)   # the crown
	else:
		# a great helm, its visor a slit, ash glowing through it
		cap.call("neck", Vector3(0, 1.48, 0), Vector3(0, 1.56, .02), .07, .066, 0)
		cap.call("head", Vector3(0, 1.6, .025), Vector3(0, 1.7, .015), .105, .1, 6, true)
		cap.call("head", Vector3(0, 1.625, .065), Vector3(0, 1.585, .085), .06, .045, 6, true)   # the face-plate, coming to a point
		cap.call("head", Vector3(0, 1.74, -.04), Vector3(0, 1.79, .06), .02, .02, 6, true)   # its crest
		S.append(["head", Vector3(-.07, 1.665, .13), Vector3(.07, 1.665, .13), Vector3(0, 1, 0), .02, .016, 1.0, 3])   # the slit, burning
		for i in 3:
			S.append(["head", Vector3(-.025 + i * .025, 1.61, .133), Vector3(-.025 + i * .025, 1.585, .14), Vector3(1, 0, 0), .007, .012, 1.0, 3])   # breaths
		cap.call("chest", Vector3(-.12, 1.47, 0), Vector3(.12, 1.47, 0), .075, .075, 6, true)   # the gorget
	# an eye drawn closed: a lid's curve and its lashes, painted pale on the chest and on the hood's back
	for at in ([[Vector3(-.0, 1.34, .148), 1.0, "chest"], [Vector3(0, 1.67, -.1), -1.0, "head"]] if O.get("emblem", true) else []):
		var o: Vector3 = at[0]
		var f: float = at[1]
		var prev := Vector3.INF
		for i in 7:
			var t := -1.0 + i / 3.0
			var p := o + Vector3(t * .045 * f, -(1.0 - t * t) * .018, 0)
			if prev != Vector3.INF:
				cap.call(at[2], prev, p, .0055, .0055, 1, true)
			if i in [1, 3, 5]:
				cap.call(at[2], p, p + Vector3(t * .008 * f, -.014, 0), .004, .003, 1, true)
			prev = p
	# the legs: trousers, then boots to the shin
	var legs := []
	var arms := []
	for s in [-1.0, 1.0]:
		var L := "L" if s < 0 else "R"
		var hip := Vector3(s * .095, .94, 0) * Vector3(W, 1, W)
		var knee := Vector3(s * .1, .5, .03) * Vector3(W, 1, W)
		var ankle := Vector3(s * .1, .09, -.02) * Vector3(W, 1, W)
		var toe := Vector3(s * .1 * W, .02, .15)
		B.append(["thigh" + L, "pelvis", hip])
		B.append(["shin" + L, "thigh" + L, knee])
		B.append(["foot" + L, "shin" + L, ankle])
		cap.call("thigh" + L, hip / Vector3(W, 1, W), knee / Vector3(W, 1, W), .072, .05)
		# The trouser leg, then the boot with its top just below; one join and no more, as every overlap of the pieces
		# melts into a swelling, and a ball for the boot's top read as a second knee
		cap.call("shin" + L, knee / Vector3(W, 1, W), Vector3(s * .1, .37, .006), .049, .047)
		cap.call("shin" + L, Vector3(s * .1, .35, .004), Vector3(s * .1, .1, -.015), .051, .048, 10)   # the boot
		cap.call("foot" + L, Vector3(s * .1, .07, -.03), Vector3(s * .1, .045, .12), .052, .042, 10)
		cap.call("foot" + L, Vector3(s * .1, .015, -.05), Vector3(s * .1, .015, .15), .04, .038, 2, true)   # the sole
		legs.append({"chain": ["thigh" + L, "shin" + L, "foot" + L], "home": Vector2(toe.x, toe.z - .03), "up": ankle - toe,
			"pole": Vector3(0, 0, 1), "lift": .11, "end": toe})
		# the arms in sleeves, gloved
		var sh := Vector3(s * .19, 1.44, -.01)
		var el := Vector3(s * .22, 1.16, -.04)
		var wr := Vector3(s * .23, .9, -.01)
		var tip := Vector3(s * .235, .8, .02)
		B.append(["arm" + L, "chest", sh * Vector3(W, 1, W)])
		B.append(["fore" + L, "arm" + L, el * Vector3(W, 1, W)])
		B.append(["hand" + L, "fore" + L, wr * Vector3(W, 1, W)])
		cap.call("arm" + L, sh, el, .056, .047)
		cap.call("fore" + L, el, el.lerp(wr, .8), .047, .042)
		cap.call("fore" + L, el.lerp(wr, .78), wr, .044, .04, 10)   # the glove's cuff
		cap.call("hand" + L, wr, wr.lerp(tip, .7), .033, .03, 10)   # the gloved hand, closed
		cap.call("hand" + L, wr.lerp(tip, .45) + Vector3(-s * .025, 0, .02), wr.lerp(tip, .75) + Vector3(-s * .03, 0, .025), .016, .014, 10)
		arms.append({"chain": ["arm" + L, "fore" + L, "hand" + L], "end": tip * Vector3(W, 1, W)})
	# a strap from the left shoulder to the right hip: the bandolier, the cloak's cord, the maul's sling
	for i in 6:
		var a := Vector3(-.13, 1.44, .06).lerp(Vector3(.12, 1.02, .11), i / 6.0)
		var e := Vector3(-.13, 1.44, .06).lerp(Vector3(.12, 1.02, .11), (i + 1) / 6.0)
		var zf := .118 - absf(i - 2.5) * .004
		cap.call("chest" if i < 4 else "pelvis", Vector3(a.x, a.y, zf), Vector3(e.x, e.y, zf), .013, .013, 10, true)
		if not O.get("belt", true):
			break
		if wb in ["rifle", "long"] and i in [1, 2, 3, 4]:
			cap.call("chest" if i < 4 else "pelvis", Vector3(e.x, e.y + .02, zf + .006), Vector3(e.x, e.y - .02, zf + .006), .009, .009, 6, true)   # rounds
	if O.get("vest", false):
		# a vest of old-world weave, patched with leather and cord: front and back panels from the breastbone to the
		# lowest ribs, cut away under the arms; the neck, the shoulders and armpits and the belly bare of it (FoeArmour
		# covers just what is drawn here)
		for z in [1.0, -1.0]:
			slab.call("chest", Vector3(0, 1.245, .128 * z), Vector3(0, 1.43, .118 * z), Vector3(1, 0, 0), .23, .032, .95, 10)
			slab.call("spine", Vector3(0, 1.15, .125 * z), Vector3(0, 1.26, .128 * z), Vector3(1, 0, 0), .26, .032, 1.0, 10)
		for s in [-1.0, 1.0]:
			cap.call("chest", Vector3(s * .085, 1.43, .115), Vector3(s * .085, 1.455, -.105), .022, .022, 10, true)   # the shoulder straps
			cap.call("spine", Vector3(s * .14, 1.16, .07), Vector3(s * .145, 1.27, .0), .045, .045, 10)   # the side, low under the arm
			cap.call("spine", Vector3(s * .14, 1.165, -.07), Vector3(s * .145, 1.165, .07), .02, .02, 4, true)   # its strap
		S.append(["chest", Vector3(.07, 1.3, .149), Vector3(.07, 1.37, .147), Vector3(1, 0, 0), .07, .008, 1.0, 9])   # a patch, of coat cloth
		for i in 4:
			cap.call("chest", Vector3(.035, 1.3 + i * .022, .152), Vector3(.105, 1.3 + i * .022, .151), .003, .003, 4, true)   # stitched on
		S.append(["spine", Vector3(-.08, 1.17, .147), Vector3(-.08, 1.22, .148), Vector3(1, 0, 0), .06, .008, 1.0, 1])   # another, of pale hide
	if O.get("quiver", false):
		# a quiver of hide across the back, the arrows' grey feathers over the right shoulder
		cap.call("chest", Vector3(-.1, 1.12, -.17), Vector3(.1, 1.5, -.15), .045, .05, 10)
		for i in 4:
			var fx := .085 + i * .012
			cap.call("chest", Vector3(fx, 1.5, -.15 + i * .006), Vector3(fx + .02, 1.6, -.15 + i * .006), .01, .004, 1, true)
	if O.get("badge", false):
		# where a town's badge was sewn on the left sleeve: torn off, the stitches left, a frayed edge of it still there
		var bc := Vector3(-.215, 1.33, .02)
		for e in [[Vector3(0, .03, -.03), Vector3(0, -.03, -.03)], [Vector3(0, -.03, -.03), Vector3(0, -.03, .03)], [Vector3(0, -.03, .03), Vector3(0, .015, .03)]]:
			cap.call("armL", bc + e[0] + Vector3(-.006, 0, 0), bc + e[1] + Vector3(-.006, 0, 0), .003, .003, 4, true)
		S.append(["armL", bc + Vector3(-.006, .03, -.03), bc + Vector3(-.006, .022, .0), Vector3(0, 0, 1), .02, .004, .4, 1])   # a scrap of it
	if O.get("looks", false) or O.get("extras", false):
		# a bedroll strapped across the small of the back (not under a quiver or a cloak)
		var t := P_ROLL * 16
		if not O.get("quiver", false) and wb != "long":
			cap.call("spine", Vector3(-.15, 1.12, -.175), Vector3(.15, 1.12, -.175), .052, .052, 9 + t, true)
			for s in [-1.0, 1.0]:
				cap.call("spine", Vector3(s * .155, 1.12, -.175), Vector3(s * .158, 1.12, -.175), .04, .04, 9 + t, true)   # its rolled ends
				cap.call("spine", Vector3(s * .08, 1.18, -.175), Vector3(s * .08, 1.06, -.172), .056, .056, 10 + t, true)   # its straps
		# a satchel of hide at the back of the left hip, on its own strap
		t = P_SATCHEL * 16
		cap.call("pelvis", Vector3(-.15, .93, -.09), Vector3(-.155, .84, -.1), .055, .05, 10 + t, true)
		cap.call("pelvis", Vector3(-.15, .94, -.08), Vector3(-.16, .92, -.03), .03, .02, 10 + t, true)   # its flap
		cap.call("pelvis", Vector3(-.152, .955, -.11), Vector3(-.152, .99, -.12), .01, .01, 10 + t, true)   # its strap
	if O.get("plate", false):
		# old iron worn over ash: a cuirass, pauldrons in lames, couters, greaves, sabatons and a skirt of plate;
		# the ash glows where the plates part
		cap.call("chest", Vector3(0, 1.25, .035), Vector3(0, 1.38, .02), .175, .17, 6, true)   # the cuirass
		cap.call("chest", Vector3(0, 1.3, .17), Vector3(0, 1.3, .17), .045, .045, 6, true)   # its ridge
		cap.call("spine", Vector3(0, 1.1, .02), Vector3(0, 1.2, .03), .15, .16, 6, true)   # the plackart
		for i in 4:
			S.append(["pelvis", Vector3(0, .98 - i * .055, .1 + i * .012), Vector3(0, .93 - i * .055, .12 + i * .012), Vector3(1, 0, 0), .34 + i * .02, .02, 1.0, 6])   # the faulds
			S.append(["pelvis", Vector3(0, .98 - i * .055, -.1 - i * .012), Vector3(0, .93 - i * .055, -.12 - i * .012), Vector3(1, 0, 0), .32 + i * .02, .02, 1.0, 6])
		for s in [-1.0, 1.0]:
			var L := "L" if s < 0 else "R"
			cap.call("arm" + L, Vector3(s * .2, 1.47, 0), Vector3(s * .22, 1.43, 0), .095, .09, 6, true)   # the pauldron's dome
			for i in 3:
				S.append(["arm" + L, Vector3(s * (.24 + i * .01), 1.4 - i * .045, -.085), Vector3(s * (.24 + i * .01), 1.4 - i * .045, .085), Vector3(1, -.9 * s, 0), .13, .02, 1.0, 6])
			cap.call("fore" + L, Vector3(s * .27, 1.15, -.06), Vector3(s * .27, 1.15, -.06), .05, .05, 6, true)   # the couter
			cap.call("fore" + L, Vector3(s * .275, 1.0, -.03), Vector3(s * .28, .9, -.01), .052, .056, 6, true)   # the vambrace
			cap.call("shin" + L, Vector3(s * .11, .5, .03), Vector3(s * .1, .14, .02), .07, .062, 6, true)   # the greave
			cap.call("shin" + L, Vector3(s * .11, .52, .07), Vector3(s * .11, .52, .07), .055, .055, 6, true)   # the poleyn
			cap.call("thigh" + L, Vector3(s * .11, .86, .04), Vector3(s * .11, .6, .04), .09, .08, 6, true)   # the cuisse
			# ash between the plates, smouldering
			cap.call("thigh" + L, Vector3(s * .11, .58, .04), Vector3(s * .11, .56, .05), .07, .07, 3, true)
		cap.call("spine", Vector3(0, 1.205, .02), Vector3(0, 1.215, .02), .158, .162, 3, true)
	match ("" if O.get("plate", false) else wb):
		"sword", "flame":
			# a warden's pauldron of iron over the left shoulder, laid in three lames
			for i in 3:
				slab.call("armL", Vector3(-.2, 1.5 - i * .05, -.06), Vector3(-.2, 1.5 - i * .05, .06), Vector3(1, -.6, 0), .16 - i * .02, .025, 1.0, 6)
		"maul":
			# thick plate: a breastplate, a backplate, and great pauldrons
			slab.call("chest", Vector3(0, 1.16, .19), Vector3(0, 1.44, .17), Vector3(1, 0, 0), .34, .04, .9, 6)
			slab.call("chest", Vector3(0, 1.2, -.18), Vector3(0, 1.44, -.17), Vector3(1, 0, 0), .34, .04, .9, 6)
			for s in [-1.0, 1.0]:
				var L := "L" if s < 0 else "R"
				for i in 3:
					slab.call("arm" + L, Vector3(s * .25, 1.54 - i * .06, -.09), Vector3(s * .25, 1.54 - i * .06, .09), Vector3(1, -.5 * s, 0), .2 - i * .02, .03, 1.0, 6)
				slab.call("shin" + L, Vector3(s * .128, .44, .07), Vector3(s * .128, .2, .06), Vector3(1, 0, 0), .09, .02, .85, 6)   # greaves
				slab.call("thigh" + L, Vector3(s * .124, .8, .1), Vector3(s * .126, .56, .09), Vector3(1, 0, 0), .11, .02, .9, 6)
			slab.call("pelvis", Vector3(0, .96, .17), Vector3(0, .78, .18), Vector3(1, 0, 0), .26, .02, .8, 6)   # a skirt of plate
	# what it holds, on its own bone (gun): the grip at the bone, +z the way it points, +y its top
	var muzzle := _arm(wb, cap, slab)
	var tall := 1.78
	return {"key": k, "folk": true, "weapon": wb, "warn": O.get("warn", Color("e0762e") if wb != "long" else Color("fff0b0")), "cloth": look[0],
		"size": O.get("size", 1.0), "ghost": O.get("ghost", false), "float": O.get("float", false), "stow_far": O.get("stow_far", false), "head_up": hd == "coat" or O.get("head_up", false),
		"cell": .016, "k": .03, "sigma": .025, "bones": B, "caps": C, "slabs": S, "legs": legs, "arms": arms,
		"vary": 1.0 if O.get("looks", false) else (.55 if O.get("extras", false) else 0.0), "pieces": _pieces(O, hd, wb),
		"muzzle": muzzle, "dye_from": hem - .06 if O.get("emblem", true) or O.get("looks", false) else 0.0, "tall": tall * (1.2 if wb == "maul" else 1.0), "heat": O.get("heat", 0.0),
		"run_at": 2.6, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.5, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.5, "f": .9, "duty": .62, "off": [0, .5]},
			"run": {"v": 4.6, "f": 1.4, "duty": .38, "off": [0, .5]},
			"aim": {"v": 0.0, "f": 1.0 / 4.0, "duty": .6, "off": [0, .5]},
			"strike": {"v": 0.0, "f": 1.0, "duty": 1.0, "off": [0, 0]}}}


## A hat's brim, round (twelve-sided): six flat boards crossed at c on the head, radius r, each tipped down
## at the front by droop (worn low over the eyes).
static func _brim(S: Array, c: Vector3, r: float, droop: float, m := 10) -> void:
	for i in 6:
		var a := i * PI / 6.0
		var dir := Vector3(sin(a), 0, cos(a))
		var dip := Vector3(0, droop * cos(a), 0)
		S.append(["head", c - dir * r + dip, c + dir * r - dip, Vector3(cos(a), 0, -sin(a)), r * .54, .01, 1.0, m])


## What a person of this look may wear of the pieces drawn on it: one head piece by weight (0 bare), and each
## extra by its chance; some never with others. Empty for one who always looks the same.
static func _pieces(O: Dictionary, hd: String, wb: String) -> Dictionary:
	var extras := {}
	if O.get("looks", false) or O.get("extras", false):
		if not O.get("quiver", false) and wb != "long":
			extras[P_ROLL] = .3
		extras[P_SATCHEL] = .35
	if not O.get("looks", false):
		return {} if extras.is_empty() else {"heads": {0: 1.0}, "extras": extras, "default": 0}
	extras[P_SCARF] = .35
	extras[P_GOGGLES] = .2
	var heads := {P_HELMET: .55, P_CAP: .15, P_HAT: .15, 0: .15} if hd == "helmet" else {0: .4, P_CAP: .22, P_HAT: .22, P_HELMET: .16}
	if O.get("town", false):
		heads = {0: .45, P_CAP: .28, P_HAT: .27}   # (a townsman wears no helmet taken from the dead)
		extras[P_SCARF] = .12
		extras[P_GOGGLES] = .05
	return {"heads": heads, "extras": extras, "default": (1 << P_HELMET) if hd == "helmet" else 0,
		"never": {P_GOGGLES: [P_HELMET]}}


## A dye of a person's own for the paint (form_paint's own_cloth, in own.w): the colour as a multiplier of the
## linen's grey, 0 to 2 a channel in 5 bits each, plus 1 (0 is the kind's own cloth).
static func pack_dye(c: Color) -> float:
	var q := func(x: float) -> int: return clampi(int(round(clampf(x, 0.0, 2.0) / 2.0 * 31.0)), 0, 31)
	return 1.0 + float(int(q.call(c.r)) | (int(q.call(c.g)) << 5) | (int(q.call(c.b)) << 10))


## One look of these pieces, rolled with r: [the head piece worn (0 bare), the mask of every piece shown].
static func roll_look(pc: Dictionary, r: RandomNumberGenerator) -> Array:
	var heads: Dictionary = pc.heads
	var tot := 0.0
	for h in heads:
		tot += float(heads[h])
	var x := r.randf() * tot
	var head := 0
	for h in heads:
		x -= float(heads[h])
		if x <= 0.0:
			head = int(h)
			break
	var mask := (1 << head) if head > 0 else 0
	var never: Dictionary = pc.get("never", {})
	for e in pc.extras:
		if r.randf() < float(pc.extras[e]) and not (never.has(e) and head in never[e]):
			mask |= 1 << int(e)
	return [head, mask]


## Gives form f (a person of kind data d) a look of its own, rolled with r: its seed (the paint's own shades), a
## little taller or shorter (about 4 cm either way), broader or slighter, and its pieces. Returns [the head piece
## worn (-1 where the kind has no pieces), the mask of its pieces].
static func own_look(f: SculptForm, d: Dictionary, r: RandomNumberGenerator) -> Array:
	var seed := r.randf()
	var girth := clampf(r.randfn(0.0, 0.5), -1.0, 1.0)
	f.scale *= 1.0 + clampf(r.randfn(0.0, 0.025), -0.055, 0.055) * float(d.get("vary", 0.0))
	var lk := [-1, 0]
	var pc: Dictionary = d.get("pieces", {})
	if not pc.is_empty():
		lk = roll_look(pc, r)
	f.own = Vector4(seed, float(int(lk[1]) + 1) if int(lk[0]) >= 0 else 0.0, girth, 0.0)
	return lk


## A ring round c (level), radius R, of so thick a cord: a rolled brim, a strap round the head.
static func _ring(cap: Callable, b: String, c: Vector3, R: float, r: float, m: int) -> void:
	for i in 12:
		var a0 := i * TAU / 12.0
		var a1 := (i + 1) * TAU / 12.0
		cap.call(b, c + Vector3(sin(a0), 0, cos(a0)) * R, c + Vector3(sin(a1), 0, cos(a1)) * R, r, r, m, true)


## What a person holds, made about its grip at G on the gun bone: +z the way it points. Returns where its muzzle is.
static func _arm(wb: String, cap: Callable, slab: Callable) -> Vector3:
	var G := GRIP
	var muzzle := Vector3.ZERO
	match wb:
		"rifle", "long":
			var lg := 1.0 if wb == "rifle" else 1.35
			slab.call("gun", G + Vector3(0, -.04, -.33), G + Vector3(0, .0, -.04), Vector3(1, 0, 0), .036, .1, .6, 5)   # the stock
			slab.call("gun", G + Vector3(0, .0, -.05), G + Vector3(0, .008, .17), Vector3(1, 0, 0), .03, .045, 1.0, 6)   # the receiver
			slab.call("gun", G + Vector3(0, -.03, .02), G + Vector3(0, -.1, .0), Vector3(1, 0, 0), .028, .03, .9, 6)   # the magazine
			slab.call("gun", G + Vector3(0, -.012, .12), G + Vector3(0, -.006, .2 + .16 * lg), Vector3(1, 0, 0), .032, .036, .9, 5)   # the fore-end
			cap.call("gun", G + Vector3(0, .012, .18), G + Vector3(0, .012, .25 + .3 * lg), .009, .008, 6, true)   # the barrel
			cap.call("gun", G + Vector3(0, .012, .23 + .3 * lg), G + Vector3(0, .012, .27 + .3 * lg), .013, .013, 6, true)   # its muzzle
			muzzle = Vector3(0, .012, .28 + .3 * lg)
			if wb == "long":
				cap.call("gun", G + Vector3(0, .055, -.03), G + Vector3(0, .055, .2), .018, .02, 6, true)   # the glass
				cap.call("gun", G + Vector3(0, .055, .205), G + Vector3(0, .055, .21), .016, .016, 3, true)   # its lens: the glint
				for z in [.02, .14]:
					cap.call("gun", G + Vector3(0, .015, z), G + Vector3(0, .05, z), .008, .008, 6, true)
		"shotgun":
			# sawn off, both barrels: a stock cut down to a grip, worn smooth, and two short barrels side by side
			slab.call("gun", G + Vector3(0, -.05, -.2), G + Vector3(0, .0, -.03), Vector3(1, 0, 0), .034, .07, .7, 5)   # the cut-down stock
			slab.call("gun", G + Vector3(0, .0, -.04), G + Vector3(0, .005, .08), Vector3(1, 0, 0), .04, .05, 1.0, 6)   # the action
			slab.call("gun", G + Vector3(0, -.02, .08), G + Vector3(0, -.015, .24), Vector3(1, 0, 0), .036, .03, .9, 5)   # the fore-end
			for x in [-.0105, .0105]:
				cap.call("gun", G + Vector3(x, .012, .06), G + Vector3(x, .012, .38), .011, .011, 6, true)
			cap.call("gun", G + Vector3(0, -.015, -.005), G + Vector3(0, -.03, .0), .006, .006, 6, true)   # the triggers' guard
			muzzle = Vector3(0, .012, .39)
		"sword", "flame":
			slab.call("gun", G + Vector3(0, 0, -.12), G + Vector3(0, 0, .04), Vector3(1, 0, 0), .03, .03, 1.0, 10)   # the grip, wrapped
			cap.call("gun", G + Vector3(0, 0, -.14), G + Vector3(0, 0, -.14), .022, .022, 6, true)   # the pommel
			slab.call("gun", G + Vector3(-.09, 0, .05), G + Vector3(.09, 0, .05), Vector3(0, 0, 1), .03, .025, 1.0, 6)   # the cross
			slab.call("gun", G + Vector3(0, 0, .06), G + Vector3(0, 0, .8), Vector3(1, 0, 0), .058, .012, .7, 6 if wb == "sword" else 2)   # the blade (the firebrand's black with oil)
			slab.call("gun", G + Vector3(0, 0, .8), G + Vector3(0, 0, .9), Vector3(1, 0, 0), .04, .01, .05, 6 if wb == "sword" else 2)   # its point
			if wb == "flame":
				for z in [.2, .45, .7]:
					cap.call("gun", G + Vector3(0, 0, z), G + Vector3(0, 0, z + .05), .007, .007, 3, true)   # embers in the oil
		"maul":
			slab.call("gun", G + Vector3(0, 0, -.2), G + Vector3(0, 0, .92), Vector3(1, 0, 0), .05, .05, .85, 5)   # the haft
			slab.call("gun", G + Vector3(0, -.13, .98), G + Vector3(0, .13, .98), Vector3(1, 0, 0), .2, .14, .92, 6)   # the head, an anvil's horn
			slab.call("gun", G + Vector3(0, -.02, .91), G + Vector3(0, .02, .91), Vector3(1, 0, 0), .07, .06, 1.0, 10)   # bound to the haft
			cap.call("gun", G + Vector3(0, 0, -.22), G + Vector3(0, 0, -.22), .028, .028, 6, true)
		"lantern":
			# a keeper's lantern, hung from its ring: a cage of iron about a flame long out, that glows anyway
			cap.call("gun", G + Vector3(0, -.01, 0), G + Vector3(0, -.01, 0), .018, .018, 6, true)   # the ring
			cap.call("gun", G + Vector3(0, -.06, 0), G + Vector3(0, -.09, 0), .05, .06, 6, true)   # its cap
			for i in 4:
				var a := i * TAU / 4.0 + TAU / 8.0
				var r := Vector3(cos(a), 0, sin(a)) * .055
				cap.call("gun", G + Vector3(0, -.1, 0) + r, G + Vector3(0, -.25, 0) + r, .008, .008, 6, true)   # its bars
			cap.call("gun", G + Vector3(0, -.13, 0), G + Vector3(0, -.22, 0), .04, .04, 3, true)   # the light in it
			cap.call("gun", G + Vector3(0, -.26, 0), G + Vector3(0, -.27, 0), .065, .06, 6, true)   # its base
			return Vector3.ZERO
		"spade":
			# the gravedigger's spade, its blade worn bright at the edge
			slab.call("gun", G + Vector3(0, 0, -.32), G + Vector3(0, 0, .6), Vector3(1, 0, 0), .04, .04, .9, 5)
			slab.call("gun", G + Vector3(-.08, 0, -.34), G + Vector3(.08, 0, -.34), Vector3(0, 0, 1), .035, .035, 1.0, 5)   # the T of its grip
			slab.call("gun", G + Vector3(0, 0, .56), G + Vector3(0, 0, .64), Vector3(1, 0, 0), .07, .03, .9, 6)   # the socket
			slab.call("gun", G + Vector3(0, -.01, .62), G + Vector3(0, -.02, .92), Vector3(1, 0, 0), .26, .014, .8, 6)   # the blade, dished
			slab.call("gun", G + Vector3(0, .0, .62), G + Vector3(0, .0, .66), Vector3(1, 0, 0), .27, .03, 1.0, 6)   # where the boot goes
		"great":
			# the knight's own flamberge, longer than a man's arm and leg together, its blade waved
			slab.call("gun", G + Vector3(0, 0, -.42), G + Vector3(0, 0, .05), Vector3(1, 0, 0), .035, .035, 1.0, 10)
			cap.call("gun", G + Vector3(0, 0, -.45), G + Vector3(0, 0, -.45), .03, .03, 6, true)
			slab.call("gun", G + Vector3(-.16, 0, .06), G + Vector3(.16, 0, .06), Vector3(0, 0, 1), .035, .03, 1.0, 6)
			for i in 8:
				var z0 := .08 + i * .13
				var x0 := .012 * sin(i * 1.6)
				slab.call("gun", G + Vector3(x0, 0, z0), G + Vector3(.012 * sin((i + 1) * 1.6), 0, z0 + .14), Vector3(1, 0, 0), .07 - i * .004, .014, .95, 6)
			slab.call("gun", G + Vector3(0, 0, 1.12), G + Vector3(0, 0, 1.24), Vector3(1, 0, 0), .04, .012, .05, 6)
		"pistol":
			# an old pistol from before the fall, its finish worn to the iron
			slab.call("gun", G + Vector3(0, -.08, -.03), G + Vector3(0, .0, .0), Vector3(1, 0, 0), .026, .045, .9, 5)   # the grip
			slab.call("gun", G + Vector3(0, .02, -.04), G + Vector3(0, .025, .15), Vector3(1, 0, 0), .026, .034, 1.0, 6)   # the slide
			cap.call("gun", G + Vector3(0, -.015, .0), G + Vector3(0, -.02, .04), .006, .006, 6, true)   # the guard
			muzzle = Vector3(0, .025, .16)
		"bow":
			# a hunting bow of horn and old spring steel, laid in its limbs, the string of gut; a quiver rides the back
			slab.call("gun", G + Vector3(0, -.06, 0), G + Vector3(0, .06, 0), Vector3(1, 0, 0), .03, .035, 1.0, 10)   # the grip, bound
			for s in [1.0, -1.0]:
				slab.call("gun", G + Vector3(0, .06 * s, 0), G + Vector3(0, .32 * s, -.05), Vector3(1, 0, 0), .028, .018, .8, 1)   # the horn
				slab.call("gun", G + Vector3(0, .32 * s, -.05), G + Vector3(0, .55 * s, -.15), Vector3(1, 0, 0), .022, .012, .5, 6)   # the steel, recurved
			cap.call("gun", G + Vector3(0, .55, -.15), G + Vector3(0, -.55, -.15), .004, .004, 4, true)   # the string
			muzzle = Vector3(0, .02, .05)
		"knife":
			# a long knife, its grip wound in cord
			slab.call("gun", G + Vector3(0, 0, -.06), G + Vector3(0, 0, .05), Vector3(1, 0, 0), .028, .028, 1.0, 4)
			slab.call("gun", G + Vector3(0, 0, .05), G + Vector3(0, 0, .3), Vector3(1, 0, 0), .04, .008, .35, 6)
		"spear":
			# an ash haft, an iron head bound on with cord
			slab.call("gun", G + Vector3(0, 0, -.75), G + Vector3(0, 0, .95), Vector3(1, 0, 0), .032, .032, .95, 5)
			cap.call("gun", G + Vector3(0, 0, .9), G + Vector3(0, 0, .98), .022, .022, 4, true)
			slab.call("gun", G + Vector3(0, 0, .96), G + Vector3(0, 0, 1.2), Vector3(1, 0, 0), .06, .012, .1, 6)
		"pick":
			# a salt-digger's pick, the haft worn pale where it was held
			slab.call("gun", G + Vector3(0, 0, -.12), G + Vector3(0, 0, .62), Vector3(1, 0, 0), .036, .036, .9, 5)
			slab.call("gun", G + Vector3(0, -.2, .6), G + Vector3(0, .02, .64), Vector3(1, 0, 0), .032, .03, .2, 6)   # its point, down
			slab.call("gun", G + Vector3(0, .02, .64), G + Vector3(0, .14, .6), Vector3(1, 0, 0), .04, .03, .7, 6)   # its flat
			cap.call("gun", G + Vector3(0, .0, .6), G + Vector3(0, .0, .66), .028, .028, 6, true)
	return muzzle


## A transform through keys [[t, place, turn (euler)], ...], eased between them.
static func _key(keys: Array, t: float) -> Transform3D:
	var i := 0
	while i < keys.size() - 2 and t > float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[mini(i + 1, keys.size() - 1)]
	var u := clampf((t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1e-4), 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var qa := Basis.from_euler(a[2]).get_rotation_quaternion()
	var qb := Basis.from_euler(b[2]).get_rotation_quaternion()
	return Transform3D(Basis(qa.slerp(qb, u)), (a[1] as Vector3).lerp(b[1], u))


## Held at p, pointing along dir, its top kept up as near as it can be.
static func _along(p: Vector3, dir: Vector3) -> Transform3D:
	var z := dir.normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), p)


static func _at(p: Vector3, e: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(e), p)


## The pose: rot and add as the forms', add["@gun"] where what it holds goes (in its own space), and hands
## [arm, where, elbow's way, on the gun?].
static func unlit_pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	var a := ph_ * TAU
	var wb: String = d.weapon
	var W: float = 1.28 if wb == "maul" else 1.0
	var stow: bool = add.get("@stow", false) and wb == "shotgun"   # (the man in the coat, his gun not drawn)
	var two := wb in ["rifle", "long", "maul", "spade", "great", "shotgun", "pistol", "spear", "bow"] and not stow
	var sw := sin(a)
	match g:
		"stand", "aim":
			add["chest"] = Vector3(0, .006 * sin(a * 2.0), 0)
			rot["spine"] = Vector3(.06, 0, 0)
			rot["head"] = Vector3(.32, .1 * sin(a), 0)   # face turned down, as ever
		"walk":
			add["body"] = Vector3(0, -.022 * cos(a * 2.0) - .015, 0)
			rot["body"] = Vector3(0, .07 * sw, .025 * sw)
			rot["spine"] = Vector3(.08, -.04 * sw, 0)
			rot["chest"] = Vector3(0, -.06 * sw, 0)
			rot["head"] = Vector3(.34, .05 * sw, 0)
		"run":
			add["body"] = Vector3(0, -.04 * cos(a * 2.0) - .05, 0)
			rot["body"] = Vector3(0, .1 * sw, .03 * sw)
			rot["spine"] = Vector3(.2, -.06 * sw, 0)
			rot["chest"] = Vector3(.04, -.1 * sw, 0)
			rot["head"] = Vector3(.18, .06 * sw, 0)
		"strike":
			rot["head"] = Vector3(.25, 0, 0)
	if d.get("head_up", false):
		rot["head"] = Vector3(.06 if g != "run" else .02, (rot.get("head", Vector3.ZERO) as Vector3).y, 0)   # he looks at you
	var rot0 := rot.duplicate()
	var add0 := add.duplicate()
	var gun := Transform3D()
	match ("stow" if stow else wb):
		"stow":
			# the gun hangs under the coat, down his back; a hand in a pocket, the other bringing the smoke to his mouth
			gun = _at(Vector3(0, 1.18, -.04), Vector3(PI * .5, 0, 0))
			match g:
				"walk", "run":
					var k := 1.0 if g == "walk" else 1.7
					hands.append([0, Vector3(-.18, .96, .08), Vector3(-1, 0, -.5), false])
					hands.append([1, Vector3(.23, .92, .04 - .12 * sw * k), Vector3(1, 0, -.5), false])
				_:
					var puff := _sm(.1, .25, ph_) * (1.0 - _sm(.45, .6, ph_))
					hands.append([0, Vector3(-.18, .96, .08), Vector3(-1, 0, -.5), false])
					hands.append([1, Vector3(.18, .96, .08).lerp(Vector3(.07, 1.55, .17), puff), Vector3(1, -.4, -.4), false])
					rot["head"] = (rot.get("head", Vector3.ZERO) as Vector3) + Vector3(-.12 * puff, 0, 0)
		"shotgun":
			match g:
				"aim", "strike":
					var kick := (sin(minf(ph_ / .2, 1.0) * PI) if g == "strike" else 0.0)
					gun = _at(Vector3(.12, 1.3 + .04 * kick, .3 - .06 * kick), Vector3(-.4 * kick, -.05, 0))   # from the hip-high shoulder, as close men shoot
					rot["spine"] = Vector3(.06, .25, 0)
					rot["chest"] = Vector3(0, -.18, 0)
				"run":
					gun = _at(Vector3(.05, 1.15, .22), Vector3(-.4, -1.1, .3))
				_:
					gun = _at(Vector3(.14, 1.04, .26), Vector3(.5, -.3, 0))
			hands.append([1, Vector3(0, -.035, 0), Vector3(1, -.6, -.4), true])
			hands.append([0, Vector3(0, -.03, .17), Vector3(-1, -.8, 0), true])
		"rifle", "long":
			match g:
				"aim", "strike":
					# to the shoulder, cheek down to the stock; a shot kicks it up and back
					# (the butt in the pocket of the shoulder, not sunk in the chest; the trunk turned side-on so the
					# far hand reaches the fore-end; the head bent over to the stock)
					var kick := (sin(minf(ph_ / .25, 1.0) * PI) if g == "strike" else 0.0)
					gun = _at(Vector3(.07, 1.46 + .02 * kick, .4 - .05 * kick), Vector3(-.25 * kick, 0, 0))
					rot["spine"] = Vector3(.04, .3, 0)
					rot["chest"] = Vector3(0, .05, 0)
					rot["head"] = Vector3(.15, -.05, -.22)
				"run":
					gun = _at(Vector3(.0, 1.2, .2), Vector3(-.5, -1.25, .3))   # across the chest
				_:
					gun = _at(Vector3(.12, 1.06 + .01 * sin(a * 2.0), .24), Vector3(.55, -.35, 0))   # at the low ready
			hands.append([1, Vector3(0, -.035, 0), Vector3(1, -.6, -.4), true])
			hands.append([0, Vector3(0, -.03, (.2 if wb == "rifle" else .26) if g in ["aim", "strike"] else (.28 if wb == "rifle" else .34)), Vector3(-1, -.8, 0), true])
		"bow":
			match g:
				"aim", "strike":
					# held out at arm's length in the left hand, the string drawn back to the cheek; loosed, the hand flies back
					var loose := (sin(minf(ph_ / .25, 1.0) * PI) if g == "strike" else 0.0)
					gun = _at(Vector3(-.12, 1.44, .5), Vector3(0, .1, -.08))
					rot["spine"] = Vector3(.02, .45, 0)
					rot["chest"] = Vector3(0, -.3, 0)
					rot["head"] = Vector3(.1, -.3, 0)
					hands.append([0, Vector3(0, 0, 0), Vector3(-1, 0, 0), true])
					hands.append([1, Vector3(.02, 0, -.5 - .06 * loose), Vector3(1, 0, 0), true])
				"run":
					gun = _at(Vector3(-.24, 1.0, .12), Vector3(.3, 0, .2))
					hands.append([0, Vector3(0, 0, 0), Vector3(-1, 0, 0), true])
					hands.append([1, Vector3(.24, .98 - .04 * sw, .1 - .3 * sw), Vector3(1, 0, -1), false])
				_:
					gun = _at(Vector3(-.24, .98, .1), Vector3(.15, 0, .15))   # down at its side in the left hand
					hands.append([0, Vector3(0, 0, 0), Vector3(-1, 0, 0), true])
					hands.append([1, Vector3(.23, .93, .04), Vector3(1, 0, -.5), false])
		"pistol":
			match g:
				"aim", "strike":
					# out before it at the eye in both hands; a shot kicks the muzzle up
					var kick := (sin(minf(ph_ / .2, 1.0) * PI) if g == "strike" else 0.0)
					gun = _at(Vector3(.04, 1.42 + .02 * kick, .42 - .04 * kick), Vector3(-.5 * kick, 0, 0))
					rot["spine"] = Vector3(.04, .12, 0)
					rot["head"] = Vector3(.12, -.05, 0)
				"run":
					gun = _at(Vector3(.2, 1.08, .2), Vector3(.9, 0, 0))
				_:
					gun = _at(Vector3(.1, 1.12, .3), Vector3(.75, -.1, 0))   # low, at the ready
			hands.append([1, Vector3(0, -.05, 0), Vector3(1, -.6, -.4), true])
			hands.append([0, Vector3(-.02, -.06, .01), Vector3(-1, -.8, 0), true])
		"sword", "flame", "knife":
			match g:
				"strike":
					# drawn back over the right shoulder, then cut down and across
					gun = _key([[0.0, Vector3(.2, 1.25, .3), Vector3(-1.0, 0, 0)], [.35, Vector3(.3, 1.6, -.05), Vector3(-2.3, .4, .5)],
						[.55, Vector3(-.15, 1.05, .45), Vector3(.3, -.9, -.4)], [.75, Vector3(-.25, .95, .3), Vector3(.7, -1.2, -.4)],
						[1.0, Vector3(.2, 1.25, .3), Vector3(-1.0, 0, 0)]], ph_)
					var tw := sin(clampf((ph_ - .2) / .5, 0.0, 1.0) * PI)
					rot["spine"] = Vector3(.1, .35 - .8 * clampf((ph_ - .35) / .3, 0.0, 1.0) + .45 * clampf((ph_ - .75) / .25, 0.0, 1.0), 0)
					rot["chest"] = Vector3(.1 * tw, 0, 0)
					hands.append([0, Vector3(-.26, 1.1, .2), Vector3(-1, 0, -.5), false])
				"run":
					gun = _at(Vector3(.26, .95 + .04 * sw, .1 - .25 * sw), Vector3(.9 + .3 * sw, .1, 0))
					hands.append([0, Vector3(-.24, 1.0 - .04 * sw, .1 + .3 * sw), Vector3(-1, 0, -1), false])
				"walk":
					gun = _at(Vector3(.25, .95, .12 - .1 * sw), Vector3(.35, .12, 0))   # carried low, the point ahead
					hands.append([0, Vector3(-.24, .9, .02 + .14 * sw), Vector3(-1, 0, -.5), false])
				_:
					# on guard: the blade up before it, the free hand back
					gun = _at(Vector3(.14, 1.18, .3), Vector3(-1.05, -.15, .1))
					rot["spine"] = Vector3(.08, .3, 0)
					rot["chest"] = Vector3(0, .1, 0)
					hands.append([0, Vector3(-.22, 1.05, -.05), Vector3(-1, 0, -.3), false])
			hands.append([1, Vector3(0, 0, -.04), Vector3(1, -.5, -.4), true])
		"maul", "spade", "great", "spear":
			match g:
				"strike" when wb == "spear":
					# drawn back, then driven in at the chest, and back
					gun = _key([[0.0, Vector3(.12, 1.25, .1), Vector3(-.1, 0, 0)], [.35, Vector3(.16, 1.3, -.2), Vector3(-.15, 0, 0)],
						[.55, Vector3(.08, 1.3, .55), Vector3(-.05, 0, 0)], [1.0, Vector3(.12, 1.25, .1), Vector3(-.1, 0, 0)]], ph_)
					rot["spine"] = Vector3(.12, .2, 0)
				"strike":
					# up behind the head, then down on what is before it, and up again slowly
					gun = _key([[0.0, Vector3(.18, 1.0, .3) * Vector3(W, 1, 1), Vector3(.9, -.3, 0)], [.45, Vector3(.24, 1.7, -.1), Vector3(-2.6, .15, 0)],
						[.6, Vector3(.02, 1.1, .5), Vector3(1.2, 0, 0)], [.8, Vector3(.02, .9, .5), Vector3(1.3, 0, 0)],
						[1.0, Vector3(.18 * W, 1.0, .3), Vector3(.9, -.3, 0)]], ph_)
					var up := clampf(ph_ / .45, 0.0, 1.0) * (1.0 - clampf((ph_ - .45) / .15, 0.0, 1.0))
					var down := clampf((ph_ - .45) / .15, 0.0, 1.0) * (1.0 - clampf((ph_ - .8) / .2, 0.0, 1.0))
					rot["spine"] = Vector3(-.2 * up + .4 * down, 0, 0)
					add["body"] = Vector3(0, -.08 * down, 0)
				"run":
					gun = _at(Vector3(.05, 1.25, .2), Vector3(-.6, -1.2, .4))
				"walk":
					gun = _along(Vector3(.17 * W, 1.12 + .01 * sin(a * 2.0), .22), Vector3(.13, .68, -.55))   # over the right shoulder, the head behind it, clear of the hood
				_:
					gun = _at(Vector3(.18 * W, 1.0, .3), Vector3(.9, -.3, 0))   # its head down by its feet, both hands on the haft
			var grips: Array = {"maul": [0.0, .3], "spade": [-.28, .2], "great": [-.02, -.26], "spear": [-.15, .3]}[wb]
			hands.append([1, Vector3(0, 0, grips[0]), Vector3(1, -.5, -.3), true])
			hands.append([0, Vector3(0, 0, grips[1]), Vector3(-1, -.6, -.2), true])
		"lantern":
			# the lantern held out before it, as if to find the way; the other hand reaches for warmth to take
			var sway := .03 * sin(a)
			match g:
				"strike":
					var reach := _sm(.2, .5, ph_) * (1.0 - _sm(.7, 1.0, ph_))
					gun = _at(Vector3(.26, 1.1 - .1 * reach, .2), Vector3(0, 0, sway))
					rot["spine"] = Vector3(.15 + .3 * reach, .25 * reach, 0)
					hands.append([0, Vector3(-.22, 1.0, .1).lerp(Vector3(-.05, 1.3, .7), reach), Vector3(-1, 0, -.5), false])
				_:
					gun = _at(Vector3(.24, 1.22, .38), Vector3(sway, 0, sway))
					rot["head"] = Vector3(.25, 0, 0)
					hands.append([0, Vector3(-.2, .95, .12 + .05 * sin(a)), Vector3(-1, 0, -.5), false])
			hands.append([1, Vector3(0, 0, 0), Vector3(1, -.3, -.6), true])
		"":
			# empty-handed: the hands hang, or swing with the stride; it bows its head, then rakes with its right
			match g:
				"strike":
					var bow := _sm(0, .3, ph_) * (1.0 - _sm(.4, .55, ph_))
					var rake := _sm(.35, .6, ph_) * (1.0 - _sm(.75, 1.0, ph_))
					rot["head"] = Vector3(.35 + .6 * bow, 0, 0)
					rot["spine"] = Vector3(.1 + .25 * bow + .2 * rake, -.3 * rake, 0)
					hands.append([1, Vector3(.24, .95, .1).lerp(Vector3(.3, 1.55, -.05), bow).lerp(Vector3(-.1, 1.0, .55), rake), Vector3(1, 0, -.5), false])
					hands.append([0, Vector3(-.24, .95, .1), Vector3(-1, 0, -.5), false])
				"walk", "run":
					var k := 1.0 if g == "walk" else 1.8
					hands.append([0, Vector3(-.23, .92, .04 + .12 * sw * k), Vector3(-1, 0, -.5), false])
					hands.append([1, Vector3(.23, .92, .04 - .12 * sw * k), Vector3(1, 0, -.5), false])
				_:
					hands.append([0, Vector3(-.12, 1.02, .16), Vector3(-1, 0, -.5), false])   # its hands folded before it
					hands.append([1, Vector3(.12, 1.02, .16), Vector3(1, 0, -.5), false])
	# the free swing of an empty hand
	if not two and g in ["stand", "aim"] and hands.size() < 2:
		hands.append([0, Vector3(-.24, .9, .05), Vector3(-1, 0, -.5), false])
	_right_handed(rot, add, rot0, add0, hands, gun)
	return []


## The holds above were made with what is held on the +x side, the bones named R. But a form faces +z, so +x is
## its left: every Unlit and Hearthless held his gun and blade left-handed, the rifle at the left shoulder
## (Stefan, 27 December: "they hold their guns strangely"). Mirrored here, across the body's middle, so what is
## held is in the right hand: the hold and the turns of the trunk it asked for (not the gait's own sway, which
## keeps time with the legs), each hand on its own side's arm.
static func _right_handed(rot: Dictionary, add: Dictionary, rot0: Dictionary, add0: Dictionary, hands: Array, gun: Transform3D) -> void:
	for k in rot:
		if not rot0.has(k) or rot0[k] != rot[k]:
			var v: Vector3 = rot[k]
			rot[k] = Vector3(v.x, -v.y, -v.z)
	for k in add:
		if not add0.has(k) or add0[k] != add[k]:
			var v: Vector3 = add[k]
			add[k] = Vector3(-v.x, v.y, v.z)
	var m := Basis.from_scale(Vector3(-1, 1, 1))
	add["@gun"] = Transform3D(m * gun.basis * m, Vector3(-gun.origin.x, gun.origin.y, gun.origin.z))
	for h in hands:
		h[0] = 1 - int(h[0])
		h[1] = Vector3(-h[1].x, h[1].y, h[1].z)   # (on the gun, in its own space: the mirrored gun's own mirror)
		h[2] = Vector3(-h[2].x, h[2].y, h[2].z)


# ---------------------------------------------------------------- the Hollowed

## The Hollowed and their kin (bible, Foes: "Pilgrims the night took. Slow, and never alone ... still walking the
## road"), drawn in code:
##   hhollow   The Hollowed: a withered pilgrim, stooped, its hood fallen back, its robe rotted to rags, a satchel
##             and a pilgrim's lantern, long unlit, at its belt; it reaches for what it walks toward
##   hdrowned  Tar-Drowned: the marsh folk who would not leave, risen still dripping, tar to the chest and reeds
##             wound round them; it reaches low, for the legs ("never your face")
##   hcolossus Hollow Colossus: a pilgrim band grown into one walker, three metres of fused bodies and rags, faces
##             in its body all looking the same way, and withered arms that were other people's
## Their skin is the forms' ash hide, grey and dead; their eyes the land's warning hue.
const DEAD := {
	"hhollow": {"girth": 1.0, "warn": Color("e0762e"), "hide": Color(1.35, 1.35, 1.25), "cloth": Color(1.35, 1.3, 1.18), "size": 1.0},
	"hdrowned": {"girth": 1.05, "warn": Color("8fcb3a"), "hide": Color(.9, .95, .85), "cloth": Color(.5, .48, .42), "size": 1.0},
	"hcolossus": {"girth": 1.5, "warn": Color("9a5cc8"), "hide": Color(1.2, 1.2, 1.1), "cloth": Color(1.25, 1.2, 1.1), "size": 1.62},
}


static func dead(k: String) -> Dictionary:
	var L0: Dictionary = DEAD[k]
	var W: float = L0.girth
	var tar := k == "hdrowned"
	var big := k == "hcolossus"
	var B := [["body", "", Vector3(0, .96, 0)], ["pelvis", "body", Vector3(0, .96, 0)], ["spine", "pelvis", Vector3(0, 1.14, .0)],
		["chest", "spine", Vector3(0, 1.32, .04)], ["neck", "chest", Vector3(0, 1.48, .08)], ["head", "neck", Vector3(0, 1.56, .12)],
		["jaw", "head", Vector3(0, 1.52, .16)]]
	var C := []
	var S := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 9, rigid := false) -> void:
		C.append([b, a * Vector3(W, 1, W), e * Vector3(W, 1, W), r1 * W, r2 * W, m, rigid])
	var robe := 2 if tar else 9   # the drowned's robe is tar from the chest down
	# the trunk: wasted under the robe, the ribs showing where it is torn
	for s in [-1.0, 1.0]:
		cap.call("pelvis", Vector3(s * .045, .93, 0), Vector3(s * .05, 1.1, .0), .095, .09, robe)
		cap.call("spine", Vector3(s * .05, 1.1, .0), Vector3(s * .055, 1.26, .03), .09, .1, robe if not tar else 9)
		cap.call("chest", Vector3(s * .055, 1.25, .03), Vector3(s * .06, 1.38, .05), .1, .09, 9)
		for i in 3:   # ribs through a tear on the left
			if s < 0:
				cap.call("chest", Vector3(-.03, 1.33 - i * .045, .12), Vector3(-.12, 1.31 - i * .045, .07), .016, .014, 1)
	cap.call("chest", Vector3(-.15, 1.4, .03), Vector3(.15, 1.4, .03), .055, .055, 0)   # bony shoulders, bare
	cap.call("pelvis", Vector3(0, .95, 0), Vector3(0, .99, 0), .125, .125, 4)   # a rope for a belt
	# the robe's rags, uneven, hanging to the shins
	for s in [-1.0, 1.0]:
		var Lr := "L" if s < 0 else "R"
		for i in 3:
			var ang := -0.35 + i * 0.9
			var hem := .4 + .14 * fposmod(i * .37 + s * .21, 1.0)
			var top := Vector3(s * (.035 + .08 * sin(ang + .35)), .92, .09 * cos(ang + .35) - .02)
			var bot := Vector3(s * (.05 + .13 * sin(ang + .35)), hem, .13 * cos(ang + .35) - .01)
			cap.call("thigh" + Lr if i < 2 else "pelvis", top, bot, .045, .03, robe)
		for i in 2:
			cap.call("pelvis", Vector3(s * (.03 + .06 * i), .92, -.07), Vector3(s * (.04 + .1 * i), .34 + .08 * i, -.14), .05, .032, robe)
	# the hood fallen back, bunched on the shoulders
	cap.call("chest", Vector3(-.1, 1.44, -.06), Vector3(.1, 1.44, -.06), .07, .07, 9)
	cap.call("chest", Vector3(0, 1.45, -.1), Vector3(0, 1.36, -.16), .07, .03, 9)
	# the head: withered, the skin drawn tight on the skull, the jaw hanging
	cap.call("neck", Vector3(0, 1.43, .05), Vector3(0, 1.54, .11), .045, .04, 0)
	cap.call("head", Vector3(0, 1.6, .1), Vector3(0, 1.6, .14), .085, .08, 0)
	cap.call("head", Vector3(0, 1.575, .18), Vector3(0, 1.545, .2), .05, .04, 0)
	cap.call("jaw", Vector3(0, 1.515, .15), Vector3(0, 1.48, .2), .04, .03, 0)
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .036, 1.595, .2), Vector3(s * .036, 1.595, .2), .026, .026, 2, true)   # sunken
		cap.call("head", Vector3(s * .036, 1.595, .214), Vector3(s * .036, 1.595, .214), .011, .011, 3, true)   # a dull light in each
		cap.call("head", Vector3(s * .06, 1.565, .17), Vector3(s * .05, 1.55, .19), .02, .016, 1)   # cheekbones through
		for t in 3:
			var tx: float = s * (.01 + t * .014)
			cap.call("jaw", Vector3(tx, 1.495, .205 - t * .008), Vector3(tx, 1.478, .208 - t * .008), .007, .004, 7, true)
	if not tar:
		cap.call("head", Vector3(0, 1.66, .08), Vector3(0, 1.62, .0), .03, .02, 1)   # a few strands... the crown bare
	# the legs: bare and wasted, feet wrapped in rags
	var legs := []
	var arms := []
	for s in [-1.0, 1.0]:
		var Lr := "L" if s < 0 else "R"
		var hip := Vector3(s * .09, .92, 0)
		var knee := Vector3(s * .1, .5, .05)
		var ankle := Vector3(s * .1, .09, -.02)
		var toe := Vector3(s * .1, .02, .15)
		B.append(["thigh" + Lr, "pelvis", hip * Vector3(W, 1, W)])
		B.append(["shin" + Lr, "thigh" + Lr, knee * Vector3(W, 1, W)])
		B.append(["foot" + Lr, "shin" + Lr, ankle * Vector3(W, 1, W)])
		cap.call("thigh" + Lr, hip, knee, .06, .045, 0)
		cap.call("shin" + Lr, knee, knee, .048, .048, 1)
		cap.call("shin" + Lr, knee, ankle, .04, .034, 0 if not tar else 2)
		cap.call("shin" + Lr, Vector3(s * .1, .2, -.01), Vector3(s * .1, .09, -.02), .045, .045, 9 if not tar else 2)   # rag wrappings
		cap.call("foot" + Lr, Vector3(s * .1, .06, -.03), Vector3(s * .1, .04, .13), .045, .038, 9 if not tar else 2)
		legs.append({"chain": ["thigh" + Lr, "shin" + Lr, "foot" + Lr], "home": Vector2(toe.x * W, toe.z * W - .03),
			"up": (ankle - toe) * Vector3(W, 1, W), "pole": Vector3(0, 0, 1), "lift": .07 if s < 0 else .12, "end": toe * Vector3(W, 1, W)})
		# the arms: long and thin, the sleeves rotted to the elbow, the hands bony with long fingers
		var sh := Vector3(s * .18, 1.4, .03)
		var el := Vector3(s * .22, 1.1, .0)
		var wr := Vector3(s * .24, .82, .03)
		var tip := Vector3(s * .25, .68, .07)
		B.append(["arm" + Lr, "chest", sh * Vector3(W, 1, W)])
		B.append(["fore" + Lr, "arm" + Lr, el * Vector3(W, 1, W)])
		B.append(["hand" + Lr, "fore" + Lr, wr * Vector3(W, 1, W)])
		cap.call("arm" + Lr, sh, el, .05, .042, 9)
		cap.call("fore" + Lr, el, el, .036, .036, 1)
		cap.call("fore" + Lr, el, wr, .032, .026, 0 if not tar else 2)
		var palm := wr.lerp(tip, .4)
		cap.call("hand" + Lr, wr, palm, .028, .026, 0)
		for d in [-1.5, -.5, .5, 1.5]:
			var f0 := palm + Vector3(d * .012 * s, 0, 0)
			var f1 := tip + Vector3(d * .016 * s, -.01, .015)
			cap.call("hand" + Lr, f0, f1, .009, .006, 0)
			cap.call("hand" + Lr, f1, f1 + (f1 - f0).normalized() * .025, .006, .002, 7, true)
		arms.append({"chain": ["arm" + Lr, "fore" + Lr, "hand" + Lr], "end": tip * Vector3(W, 1, W)})
	if tar:
		# tar to the chest, dripping; reeds wound round
		for i in 7:
			var x := -.12 + i * .04
			cap.call("pelvis", Vector3(x, 1.12, .1 - absf(x) * .3), Vector3(x * 1.1, .98 - fposmod(i * .41, 1.0) * .2, .12 - absf(x) * .3), .02, .012, 2)
		for i in 5:
			var a := Vector3(-.13 + i * .06, 1.25 - i * .07, .11)
			cap.call("chest" if i < 2 else "pelvis", a, a + Vector3(.05, -.12, .02), .006, .004, 4, true)
		cap.call("head", Vector3(-.06, 1.66, .1), Vector3(.1, 1.62, -.02), .01, .008, 4, true)
	else:
		# the satchel, and the lantern that will not light again
		cap.call("pelvis", Vector3(.14, .9, -.04), Vector3(.15, .82, -.03), .06, .055, 10)
		cap.call("pelvis", Vector3(-.13, .93, .06), Vector3(-.13, .9, .06), .008, .008, 6, true)
		S.append(["pelvis", Vector3(-.13 * W, .89, .06 * W), Vector3(-.13 * W, .79, .06 * W), Vector3(1, 0, 0), .05, .05, .85, 6])
		C.append(["pelvis", Vector3(-.13 * W, .84, .06 * W), Vector3(-.13 * W, .84, .06 * W), .02, .02, 1, true])   # its glass, gone cloudy
	if big:
		# the colossus: the others it grew from. Faces in its body, all looking ahead
		for f in [[Vector3(.07, 1.3, .13), .055], [Vector3(-.08, 1.15, .11), .05], [Vector3(.06, 1.02, .11), .045], [Vector3(-.12, 1.38, .1), .04], [Vector3(.14, 1.18, .07), .04]]:
			var c: Vector3 = f[0]
			var r: float = f[1]
			var bn := "chest" if c.y > 1.2 else ("spine" if c.y > 1.08 else "pelvis")
			cap.call(bn, c, c + Vector3(0, 0, .02), r, r * .9, 0)
			for s in [-1.0, 1.0]:
				cap.call(bn, c + Vector3(s * r * .4, r * .15, r * .95), c + Vector3(s * r * .4, r * .15, r * .95), r * .28, r * .28, 2, true)
				cap.call(bn, c + Vector3(s * r * .4, r * .15, r * 1.12), c + Vector3(s * r * .4, r * .15, r * 1.12), r * .11, r * .11, 3, true)
			cap.call(bn, c + Vector3(0, -r * .45, r * .9), c + Vector3(0, -r * .5, r * .9), r * .22, r * .18, 2, true)   # mouths open
		# withered arms that were others', growing from its back and sides
		for x in [[-1.0, "xarmL"], [1.0, "xarmR"]]:
			var s: float = x[0]
			B.append([x[1], "chest", Vector3(s * .12, 1.32, -.1) * Vector3(W, 1, W)])
			cap.call(x[1], Vector3(s * .12, 1.32, -.1), Vector3(s * .3, 1.12, -.12), .035, .028, 0)
			cap.call(x[1], Vector3(s * .3, 1.12, -.12), Vector3(s * .36, .92, -.05), .028, .022, 0)
			for d in [-1.0, 0.0, 1.0]:
				cap.call(x[1], Vector3(s * .36, .92, -.05), Vector3(s * (.37 + d * .01), .84, -.03 + d * .015), .008, .005, 0)
		# rags of many robes bound round it
		for i in 4:
			cap.call("chest" if i < 2 else "spine", Vector3(-.16, 1.4 - i * .09, .08), Vector3(.16, 1.33 - i * .09, .1), .025, .025, 9)
	var size: float = L0.size
	return {"key": k, "folk": true, "dead": true, "warn": L0.warn, "hide": L0.hide, "cloth": L0.cloth, "dye_from": 0.0, "size": size,
		"cell": .016 if not big else .02, "k": .03, "sigma": .025, "bones": B, "caps": C, "slabs": S, "legs": legs, "arms": arms,
		"muzzle": Vector3.ZERO, "tall": 1.66, "heat": 0.0, "weapon": "",
		"run_at": 2.2, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 4.0, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.1, "f": .7, "duty": .66, "off": [0, .55]},
			"run": {"v": 2.8, "f": 1.1, "duty": .45, "off": [0, .55]},
			"strike": {"v": 0.0, "f": 1.0, "duty": 1.0, "off": [0, 0]}}}


## The Hollowed shamble: stooped, lurching onto the leg that does not drag, arms out before them.
static func dead_pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	var a := ph_ * TAU
	var sw := sin(a)
	var W: float = DEAD[d.key].girth
	var low: bool = d.key == "hdrowned"
	var big: bool = d.key == "hcolossus"
	var reach := 0.0   # how far its arms are out before it
	match g:
		"stand":
			add["body"] = Vector3(0, -.03, 0)
			rot["spine"] = Vector3(.25, .05 * sin(a), 0)
			rot["chest"] = Vector3(.08, 0, .05)
			rot["neck"] = Vector3(-.2, 0, .15 * sin(a * .5))
			rot["head"] = Vector3(.1, .2 * sin(a), .25)   # its head lolls
			rot["jaw"] = Vector3(.25, 0, 0)
			reach = .15
		"walk":
			add["body"] = Vector3(0, -.03 * cos(a * 2.0) - .05, 0)
			rot["body"] = Vector3(0, .06 * sw, .09 * sw)   # it lurches
			rot["spine"] = Vector3(.3, 0, -.05 * sw)
			rot["chest"] = Vector3(.06, -.06 * sw, .04)
			rot["neck"] = Vector3(-.25, 0, 0)
			rot["head"] = Vector3(.05, .08 * sw, .2)
			rot["jaw"] = Vector3(.3 + .1 * sin(a * 2.0), 0, 0)
			reach = .8
		"run":
			add["body"] = Vector3(0, -.05 * cos(a * 2.0) - .08, 0)
			rot["body"] = Vector3(0, .08 * sw, .12 * sw)
			rot["spine"] = Vector3(.45, 0, -.06 * sw)
			rot["neck"] = Vector3(-.4, 0, 0)
			rot["head"] = Vector3(-.05, .1 * sw, .1)
			rot["jaw"] = Vector3(.45, 0, 0)
			reach = 1.0
		"strike":
			# it falls on what is before it, both hands out to seize (the drowned's go low, for the legs)
			var up := _sm(0, .4, ph_) * (1.0 - _sm(.55, .7, ph_))
			var grab := _sm(.4, .6, ph_) * (1.0 - _sm(.8, 1.0, ph_))
			add["body"] = Vector3(0, -.05 - .1 * grab, 0)
			rot["spine"] = Vector3(.25 - .15 * up + (.7 if low else .35) * grab, 0, 0)
			rot["neck"] = Vector3(-.2 - .2 * grab, 0, 0)
			rot["jaw"] = Vector3(.3 + .35 * grab, 0, 0)
			var hy := (1.15 + .45 * up - (.65 if low else .2) * grab) * (1.0 if not big else 1.0)
			var hz := .25 + .05 * up + .45 * grab
			if big:
				hy = 1.1 + .7 * up - .5 * grab   # the colossus brings both fists down
			hands.append([0, Vector3(-.16 * W, hy, hz), Vector3(-1, -.3, -.5)])
			hands.append([1, Vector3(.16 * W, hy, hz), Vector3(1, -.3, -.5)])
	if big:
		rot["xarmL"] = Vector3(.3 * sin(a + 1.0), 0, -.2 + .15 * sin(a * 1.3))
		rot["xarmR"] = Vector3(.3 * sin(a + 2.5), 0, .2 - .15 * sin(a * 1.1))
	if hands.is_empty():
		for s in [-1.0, 1.0]:
			var arm := 0 if s < 0 else 1
			var sway := .06 * sin(a + (0.0 if s < 0 else PI))
			var y := lerpf(.86, 1.22 if not low else 1.0, reach) + sway * .5
			var z := lerpf(.08, .5, reach) + sway
			hands.append([arm, Vector3(s * lerpf(.24, .17, reach) * W, y, z * W), Vector3(s, -.4, -.4)])
	return []


static func _sm(a_: float, b: float, x: float) -> float:
	var t := clampf((x - a_) / (b - a_), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# ---------------------------------------------------------------- the Salt-Bones

## Salt-Bones (bible: "Skeletons the salt preserved. Quick, and bullets slip through them ... salt diggers buried
## by pan collapses"; tell: "they rattle when they stop moving"): a digger's bones crusted white with salt, a
## rag of a shirt and the strap of a salt sack still on them, a digger's pick. The Salt Rifleman: a soldier the
## salt kept, still holding its rifle. The bones are rigid on their own bones, the skull, ribs and pelvis
## melted; salt crystals grow in the joints. Its eyes are the Dunes' warning hue.
static func bones(k: String) -> Dictionary:
	var wb := "rifle" if k == "srifle" else "pick"
	var B := [["body", "", Vector3(0, .98, 0)], ["pelvis", "body", Vector3(0, .98, 0)], ["spine", "pelvis", Vector3(0, 1.16, -.01)],
		["chest", "spine", Vector3(0, 1.36, 0)], ["neck", "chest", Vector3(0, 1.52, .01)], ["head", "neck", Vector3(0, 1.62, .03)],
		["jaw", "head", Vector3(0, 1.58, .07)], ["gun", "chest", GRIP]]
	var C := []
	var S := []
	var cap := func(b: String, a: Vector3, e: Vector3, r1: float, r2: float, m := 1, rigid := false) -> void:
		C.append([b, a, e, r1, r2, m, rigid])
	var slab := func(b: String, a: Vector3, e: Vector3, side: Vector3, w: float, t: float, taper: float, m: int) -> void:
		S.append([b, a, e, side, w, t, taper, m])
	var salt := func(b: String, at: Vector3, r: float) -> void:   # a cluster of salt crystals
		for i in 3:
			var d := Vector3(sin(i * 2.1 + at.x * 40.0), .7 + .3 * cos(i * 1.7), cos(i * 2.1 + at.z * 30.0)).normalized()
			C.append([b, at, at + d * r * 2.2, r * .7, r * .15, 7, true])
	# the pelvis and the spine's knuckles, melted; the skull
	cap.call("pelvis", Vector3(-.09, .97, -.01), Vector3(.09, .97, -.01), .045, .045)
	for s in [-1.0, 1.0]:
		cap.call("pelvis", Vector3(s * .04, 1.02, -.03), Vector3(s * .12, .99, .02), .03, .035)
	var y := .98
	while y < 1.5:
		cap.call("pelvis" if y < 1.08 else ("spine" if y < 1.28 else "chest"), Vector3(0, y, -.06 + (y - .98) * .05), Vector3(0, y + .025, -.06 + (y - .98) * .05), .022, .02)
		y += .045
	# the cage of ribs
	for i in 6:
		var ry := 1.44 - i * .045
		for s in [-1.0, 1.0]:
			cap.call("chest", Vector3(s * .02, ry, -.04), Vector3(s * .12, ry - .02, .0), .012, .011)
			cap.call("chest", Vector3(s * .12, ry - .02, .0), Vector3(s * .05, ry - .05 - i * .004, .09), .011, .009)
	cap.call("chest", Vector3(0, 1.43, .09), Vector3(0, 1.26, .1), .016, .013)   # the breastbone
	for s in [-1.0, 1.0]:
		cap.call("chest", Vector3(s * .03, 1.47, .05), Vector3(s * .17, 1.47, .0), .014, .012)   # collarbones
		cap.call("chest", Vector3(s * .16, 1.46, -.05), Vector3(s * .12, 1.36, -.07), .03, .02)   # shoulder blades
	cap.call("neck", Vector3(0, 1.48, -.02), Vector3(0, 1.58, .01), .02, .018)
	cap.call("head", Vector3(0, 1.66, .02), Vector3(0, 1.67, .04), .085, .082)
	cap.call("head", Vector3(0, 1.62, .1), Vector3(0, 1.6, .12), .05, .04)
	for s in [-1.0, 1.0]:
		cap.call("head", Vector3(s * .034, 1.645, .11), Vector3(s * .034, 1.645, .11), .025, .025, 2, true)   # the sockets
		cap.call("head", Vector3(s * .034, 1.645, .124), Vector3(s * .034, 1.645, .124), .009, .009, 3, true)   # a light far back in each
		cap.call("head", Vector3(s * .06, 1.61, .09), Vector3(s * .05, 1.6, .11), .018, .014)
	cap.call("head", Vector3(0, 1.618, .135), Vector3(0, 1.605, .138), .011, .008, 2, true)   # the nose's hollow
	cap.call("jaw", Vector3(-.05, 1.57, .06), Vector3(0, 1.555, .12), .016, .014)
	cap.call("jaw", Vector3(.05, 1.57, .06), Vector3(0, 1.555, .12), .016, .014)
	for t in 5:
		var tx := -.026 + t * .013
		cap.call("head", Vector3(tx, 1.588, .125 - absf(tx) * .4), Vector3(tx, 1.575, .127 - absf(tx) * .4), .006, .004, 7, true)
	# what is left of a shirt, and the salt sack's strap; a soldier's belt and helmet for the rifleman
	cap.call("chest", Vector3(.1, 1.42, -.02), Vector3(-.06, 1.22, .02), .05, .035, 9)
	if wb == "pick":
		for i in 5:
			var a := Vector3(-.12, 1.46, .02).lerp(Vector3(.12, 1.0, .06), i / 5.0)
			var e := Vector3(-.12, 1.46, .02).lerp(Vector3(.12, 1.0, .06), (i + 1) / 5.0)
			cap.call("chest" if i < 3 else "pelvis", a + Vector3(0, 0, .07), e + Vector3(0, 0, .07), .011, .011, 10, true)
		cap.call("pelvis", Vector3(.14, .95, -.02), Vector3(.15, .86, -.02), .06, .055, 9, true)   # the sack, salt in its weave
	else:
		cap.call("head", Vector3(0, 1.71, .02), Vector3(0, 1.71, .03), .1, .095, 6, true)   # a helmet, rusted
		cap.call("head", Vector3(-.11, 1.685, .03), Vector3(.11, 1.685, .03), .02, .02, 6, true)
		cap.call("pelvis", Vector3(0, .98, 0), Vector3(0, 1.0, 0), .08, .08, 10, true)
		for x in [-.06, -.02, .02, .06]:
			cap.call("pelvis", Vector3(x, .99, .075), Vector3(x, .99, .075), .018, .018, 10, true)   # pouches
	for at in [[Vector3(-.07, 1.0, .03), "pelvis"], [Vector3(.06, 1.38, .08), "chest"], [Vector3(-.1, 1.4, -.03), "chest"], [Vector3(.02, 1.7, .05), "head"], [Vector3(0, 1.2, -.05), "spine"]]:
		salt.call(at[1], at[0], .016)
	var legs := []
	var arms := []
	for s in [-1.0, 1.0]:
		var L := "L" if s < 0 else "R"
		var hip := Vector3(s * .095, .94, 0)
		var knee := Vector3(s * .1, .5, .03)
		var ankle := Vector3(s * .1, .09, -.02)
		var toe := Vector3(s * .1, .02, .14)
		B.append(["thigh" + L, "pelvis", hip])
		B.append(["shin" + L, "thigh" + L, knee])
		B.append(["foot" + L, "shin" + L, ankle])
		cap.call("thigh" + L, hip, knee, .022, .018, 1, true)
		cap.call("thigh" + L, knee + Vector3(0, .02, 0), knee + Vector3(0, .02, 0), .032, .032, 1, true)   # the knee
		cap.call("shin" + L, knee, ankle, .018, .014, 1, true)
		cap.call("shin" + L, knee + Vector3(s * .02, -.02, -.01), ankle + Vector3(s * .02, .03, -.01), .01, .008, 1, true)
		cap.call("foot" + L, ankle, ankle + Vector3(0, -.03, .05), .025, .02, 1, true)
		for d in [-1.0, 0.0, 1.0]:
			cap.call("foot" + L, ankle + Vector3(d * .015, -.04, .04), toe + Vector3(d * .02, 0, 0), .009, .006, 1, true)
		salt.call("shin" + L, knee + Vector3(0, -.03, .02), .012)
		legs.append({"chain": ["thigh" + L, "shin" + L, "foot" + L], "home": Vector2(toe.x, toe.z - .03), "up": ankle - toe,
			"pole": Vector3(0, 0, 1), "lift": .12, "end": toe})
		var sh := Vector3(s * .19, 1.45, -.02)
		var el := Vector3(s * .22, 1.17, -.04)
		var wr := Vector3(s * .23, .92, -.01)
		var tip := Vector3(s * .235, .82, .02)
		B.append(["arm" + L, "chest", sh])
		B.append(["fore" + L, "arm" + L, el])
		B.append(["hand" + L, "fore" + L, wr])
		cap.call("arm" + L, sh, sh, .03, .03, 1, true)
		cap.call("arm" + L, sh, el, .018, .015, 1, true)
		cap.call("fore" + L, el, el, .022, .022, 1, true)
		cap.call("fore" + L, el, wr, .013, .011, 1, true)
		cap.call("fore" + L, el + Vector3(s * .015, 0, .01), wr + Vector3(s * .015, 0, .01), .009, .008, 1, true)
		cap.call("hand" + L, wr, wr.lerp(tip, .45), .018, .014, 1, true)
		for d in [-1.5, -.5, .5, 1.5]:
			cap.call("hand" + L, wr.lerp(tip, .45) + Vector3(d * .008 * s, 0, 0), tip + Vector3(d * .01 * s, -.01, .015), .006, .004, 1, true)
		arms.append({"chain": ["arm" + L, "fore" + L, "hand" + L], "end": tip})
	var muzzle := _arm(wb, cap, slab)
	return {"key": k, "folk": true, "weapon": wb, "warn": Color("f2c230"), "cloth": Color(.95, .9, .8), "dye_from": 0.0,
		"cell": .012, "k": .02, "sigma": .02, "bones": B, "caps": C, "slabs": S, "legs": legs, "arms": arms,
		"muzzle": muzzle, "tall": 1.75, "heat": 0.0, "grain": 1.4,
		"run_at": 3.0, "gaits": {"stand": {"v": 0.0, "f": 1.0 / 3.0, "duty": .6, "off": [0, .5]},
			"walk": {"v": 1.8, "f": 1.1, "duty": .6, "off": [0, .5]},
			"run": {"v": 6.0, "f": 1.8, "duty": .36, "off": [0, .5]},
			"aim": {"v": 0.0, "f": 1.0 / 4.0, "duty": .6, "off": [0, .5]},
			"strike": {"v": 0.0, "f": 1.0, "duty": 1.0, "off": [0, 0]}}}


## Bones move as the living do, quicker; the skull up, and a rattle when they stand still.
static func bones_pose(d: Dictionary, ph_: float, g: String, rot: Dictionary, add: Dictionary, hands: Array) -> Array:
	var w2 := {"weapon": "sword" if d.weapon == "pick" else "rifle"}
	unlit_pose(w2, ph_, g, rot, add, hands)
	var hr: Vector3 = rot.get("head", Vector3.ZERO)
	rot["head"] = Vector3(hr.x * .3, hr.y, hr.z)
	if g == "stand":
		var t := ph_ * TAU * 9.0
		rot["jaw"] = Vector3(.12 + .08 * sin(t * 1.7), 0, 0)
		rot["chest"] = Vector3(.015 * sin(t), .02 * sin(t * 1.3), .015 * sin(t * .7))   # the rattle
		rot["head"] = Vector3(.03 * sin(t * 1.1), .15 * sin(ph_ * TAU), .03 * sin(t * .9))
	else:
		rot["jaw"] = Vector3(.1, 0, 0)
	return []
