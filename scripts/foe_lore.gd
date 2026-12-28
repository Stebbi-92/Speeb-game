class_name FoeLore
## What a pilgrim learns of a form's insides by striking them: a line for each part, written on its bestiary page the
## first time a blow of theirs meets it (LesserSpeeb._inside tells Wasteland.learn_parts). The parts are the ones the
## body really has (Anatomy.PLANS), and what is said of them follows the bible, Foes, "Anatomy".

## Said of any body like a person's
const PARTS := {
	"brain": "The brain, from the brow up: it drops at once.",
	"upper cord": "The spine in the neck: it falls where it stands, and does not get up.",
	"neck cord": "The base of the neck: its legs go, and most of its arms.",
	"cord": "The spine below the neck: its legs go. It hauls itself on by its arms.",
	"neck": "The great arteries of the neck: down in seconds.",
	"vessel": "The great vessel along the spine: down in seconds.",
	"windpipe": "The windpipe: it chokes, and falls inside a minute.",
	"heart": "The heart: ten seconds or so are left to it, and it uses them.",
	"lung": "A lung: its breath fails, and it slows and falls in a minute or two.",
	"liver": "The liver: it bleeds dark, and lasts some minutes.",
	"kidney": "A kidney: it bleeds dark, and lasts some minutes.",
	"gut": "The gut: slow to kill. It stays dangerous.",
	"artery": "The artery of a limb: it bleeds out in half a minute or so.",
	"leg": "A leg: it limps, and with both gone it crawls.",
	"arm": "An arm: it strikes weaker, and shoots worse or not at all.",
}
## Of those whose insides are not a person's
const OWN := {
	"hollow": {"heart": "The heart: its blood is old and thick, and runs slowly. It walks on for half a minute.",
		"artery": "The artery of a limb: old, thick blood, slow to run."},
	"rusher": {"brain": "The brain: dead at once, though a runner's legs may carry it two or three strides.",
		"heart": "The heart: ash bursts out of it in a grey plume.", "lung": "A runner's great lungs: struck, its sprint is over."},
	"spitter": {"sac": "The bile sac in its throat: burst, it cannot spit, and the bile burns it."},
	"idol": {"heart": "The heart, behind the gold: reach it from the side or the back."},
	"elite": {"gland": "The fire gland under its jaw: struck, it breathes no fire."},
	"howler": {"bell": "The throat that is its bell: struck, it cries no more."},
	"saucer": {"eye": "The eye at its middle: put out, it falls."},
	"spider": {"leg": "A knot in every limb: lame enough of them and it dies."},
	"unseen": {"cord": "The pale cord down its back: cut, it is gone."},
	"brute": {"yoke": "The yoke of bones across its shoulders: broken, it cannot charge."},
	"saltbone": {"upper cord": "The spine in the neck: the salt lets go, and it falls."},
	"saltrifle": {"upper cord": "The spine in the neck: the salt lets go, and it falls."},
	"lurker": {"lung": "The lungs, full of sand: struck, its breath fails. Wait for it to rise."},
	"warden": {"heart": "The heart: stop it before it raises more."},
	"deacon": {"liver": "The liver: a slow bleed, and every blow it lands closes it.",
		"gut": "The gut: a slow bleed, and every blow it lands closes it."},
	"drowned": {"heart": "The heart: tar runs out of it slowly. It walks on for half a minute."},
	"colossus": {"heart": "One heart of four. Every one of them must stop. Piercing rounds reach the inner ones."},
	"knight": {"heart": "The ember behind its plate: put out, there is nothing left."},
}
## What a page lists, in this order
const ORDER := ["brain", "eye", "upper cord", "yoke", "neck cord", "cord", "neck", "sac", "gland", "bell", "windpipe", "heart",
	"vessel", "lung", "liver", "kidney", "gut", "artery", "leg", "arm"]


## The parts a kind has that can be learned.
static func parts_of(kind: String) -> Array:
	var plan := Anatomy.plan_of(kind)
	if plan.get("spark", false):
		return []
	var out: Array = []
	if plan.get("brain", false):
		out.append("brain")
	if plan.has("eye"):
		out.append("eye")
	if plan.get("yoke", false):
		out.append("yoke")
	if plan.get("cord", false):
		out.append("cord")   # (its cord is one thing, wherever it is cut)
	if plan.has("throat"):
		out.append(plan.throat)
	for o in ["upper cord", "neck cord", "cord", "neck", "vessel", "windpipe", "heart", "lung", "liver", "kidney", "gut"]:
		if o in out or (plan.has("only") and not o in plan.only) or plan.get("yoke", false) or plan.get("cord", false):
			continue
		if o in ["windpipe", "lung"] and not plan.get("breath", false):
			continue
		out.append(o)
	if float(plan.get("blood", 1.0)) > 0.0 and not plan.get("limbless", false) and not plan.get("cord", false):
		out.append("artery")
	if not plan.get("limbless", false) and not plan.has("eye"):
		out.append("leg")
		if not plan.get("knots", false):
			out.append("arm")
	out.sort_custom(func(a, b): return ORDER.find(a) < ORDER.find(b))
	return out


## A part as the pages name it, from what a blow met ("" when there is nothing to learn from it).
static func part(kind: String, organ: String) -> String:
	var plan := Anatomy.plan_of(kind)
	if organ in ["upper cord", "neck cord", "cord"]:
		if plan.get("yoke", false):
			return "yoke"
		if plan.get("cord", false):
			return "cord"
	return organ if organ in parts_of(kind) else ""


static func line(kind: String, p: String) -> String:
	return str(OWN.get(kind, {}).get(p, PARTS.get(p, "")))


## The page's form: its spec with its base's under it, and its own kind ({} for none known).
static func form_of(key: String) -> Dictionary:
	if LesserSpeeb.KINDS.has(key):
		var k: Dictionary = LesserSpeeb.KINDS[key].duplicate()
		k["kind"] = key
		return k
	if LesserSpeeb.VARIANTS.has(key):
		var v: Dictionary = LesserSpeeb.VARIANTS[key]
		var base := str(v.get("base", ""))
		var out: Dictionary = (LesserSpeeb.KINDS.get(base, {}) as Dictionary).duplicate()
		out.merge(v, true)
		out["kind"] = base
		return out
	return {}
