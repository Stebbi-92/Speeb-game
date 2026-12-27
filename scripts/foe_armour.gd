class_name FoeArmour
## Soft armour worn by people of the waste (the Hearthless, bible "Peoples and factions": "Patched vests of
## old-world weave and helmets taken from the dead. Pistol rounds barely get through, but their legs and faces are
## bare"). Unlike the Unlit's iron plate (LesserSpeeb.plate), which turns a blow anywhere below the head, the weave
## covers only what a real vest covers, and a shot is weighed by where it went in:
##   - the vest wraps the chest and the back from the breastbone's top to the lowest ribs. Open are the neck above
##     it, the shoulders and armpits (the vest is cut away under the arms so they can move), the belly below the ribs,
##     the arms and the legs;
##   - the helmet covers the crown, the sides and the back of the head down to the ears. The face and the nape are
##     open.
## What it stops: handgun rounds, buckshot and most of a blade's cut (NIJ IIIA soft armour: 9 mm, .44 and buckshot
## stopped, rifle rounds through). A stopped round still bruises (TRAUMA of the harm). A rifle round goes through
## with most of its harm (RIFLE_THROUGH). Each round stopped wears the weave (WEAR) until it gives (no points left),
## and from then on it stops nothing. Hardened (piercing) loads go through more.
## Where the parts are comes from the body itself (Anatomy.frame_of): hips, neck, its up, its front and its left.

const COVERS := ["bullet", "shot", "blade", "blunt"]
## Along the spine, hips (0) to neck (1): the vest from its lower edge (the lowest ribs) to its top (the breastbone's
## top; above it the neck is open).
const VEST_LOW := 0.34
const VEST_TOP := 0.86
const VEST_WIDE := 0.30       ## its half width, as a share of the hips-to-neck length (past this: the arm)
const PIT_FROM := 0.58        ## above this along the spine the vest is cut away under the arms...
const PIT_WIDE := 0.19        ## ...from this far out to the side
const TRAUMA := 0.12          ## of a stopped round's harm, what still bruises through
const BLADE_THROUGH := 0.35   ## of a cut, what the weave lets through
const BLUNT_THROUGH := 0.8
const RIFLE_THROUGH := 0.8
const RIFLE_V := 600.0        ## a round leaving the muzzle faster than this (m/s) is a rifle's, and goes through
const WEAR := 8.0             ## points of weave a stopped round wears away

static var last_where := ""   ## (testing aid) what the last blow met: "vest", "helmet", "open" or ""


## Whether a foe wears any weave still whole.
static func worn(foe: Node) -> bool:
	return float(foe.get("vest")) > 0.0 or float(foe.get("helmet")) > 0.0


## What the blow now being dealt (LesserSpeeb.harm_*) meets first on this foe: "vest", "helmet", or "" (flesh).
## `ways` are the ways the shot goes in ([[where, which way, how deep, share], ...]); with none (a blade's sweep, a
## blunt blow) the vest is met as often as the chest is the likeliest place to be struck: half the time.
static func meets(foe: Node3D, ways: Array, from_dir: Vector3, head: bool) -> String:
	var fr := Anatomy.frame_of(foe)
	if fr.is_empty():
		return ""
	if ways.is_empty():
		if head:
			return "helmet" if float(foe.get("helmet")) > 0.0 and randf() < 0.6 else ""
		return "vest" if float(foe.get("vest")) > 0.0 and randf() < 0.5 else ""
	var at: Vector3 = ways[0][0]
	var going: Vector3 = ways[0][1]
	return where(fr, at, going if going != Vector3.ZERO else from_dir, head, float(foe.get("vest")) > 0.0, float(foe.get("helmet")) > 0.0)


## The part a round meets, going in at `at` on its way `going`, on a body whose parts are in frame fr.
static func where(fr: Dictionary, at: Vector3, going: Vector3, head: bool, vest: bool, helmet: bool) -> String:
	var up: Vector3 = fr.up
	var long := float(fr.long)
	if head or at.distance_to(fr.head) < float(fr.head_r) * 1.25:
		if not helmet:
			return ""
		var rel: Vector3 = at - fr.head
		var hr := float(fr.head_r)
		var high := rel.dot(up) / maxf(hr, 0.01)
		# Into the face: from before it, below the brow. Under the helmet's rim at the back: the nape.
		var from_front: bool = going.normalized().dot(fr.front) < -0.3
		if high > 0.3:
			return "helmet"     # the crown
		if from_front:
			return ""           # the face
		return "helmet" if high > -0.35 else ""   # the sides and the back, down to the ears
	if not vest:
		return ""
	var rel2: Vector3 = at - fr.hips
	var t := rel2.dot(up) / maxf(long, 0.01)
	var side := absf(rel2.dot(fr.left)) / maxf(long, 0.01)
	if t < VEST_LOW or t > VEST_TOP:
		return ""            # the belly below the ribs, or the neck
	if side > VEST_WIDE:
		return ""            # the arm
	if t > PIT_FROM and side > PIT_WIDE:
		return ""            # the shoulder and the armpit
	return "vest"


## The harm that gets through the weave at `part` ("vest" or "helmet"), and the weave worn by it. Returns
## [harm through, stopped]; stopped is true when the round did not go through (no wound opens).
static func soak(foe: Node3D, part: String, amount: float) -> Array:
	var kind := LesserSpeeb.harm_kind
	var pierce := LesserSpeeb.harm_pierce
	var through := TRAUMA
	var stopped := true
	match kind:
		"blade":
			through = BLADE_THROUGH
		"blunt":
			through = BLUNT_THROUGH
		_:
			var v := 0.0
			if Calibres.has(LesserSpeeb.harm_arm):
				v = float(Calibres.row(LesserSpeeb.harm_arm).get("v_ref_ms", 0.0))
			if v > RIFLE_V or pierce >= 1.8:
				through = RIFLE_THROUGH
				stopped = false
			else:
				through = clampf(TRAUMA * pierce * pierce, 0.05, 0.4)
	var key := "vest" if part == "vest" else "helmet"
	var left := float(foe.get(key)) - (WEAR if stopped else WEAR * 0.4)
	foe.set(key, maxf(left, 0.0))
	if left <= 0.0 and foe.has_method("_weave_gave"):
		foe._weave_gave(key)
	return [amount * through, stopped]
