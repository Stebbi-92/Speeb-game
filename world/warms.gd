class_name WArms
extends RefCounted
## The arms of a survivor in the Ashen Waste. Nothing here is unlocked by rank: guns, blades and
## kit are made at a workbench, fitted with parts, and worked on to make them better.

const START := {
	"owned": ["shotgun", "pistol"], "blades": ["hatchet"], "thrown": ["frag", "incendiary"], "kits": ["bandages"],
	"parts": {}, "mounts": {}, "tier": {}, "grade": {}, "glass": true,
	"primary": "shotgun", "primary2": "", "secondary": "pistol", "melee": "hatchet", "grenade": "frag", "gadget": "bandages",
	"wear": {}, "relics": [], "cond": {}, "fmode": {},
	"ears_last": "",   # the hearing protection worn last: what the hearing protection key puts back on
}

## Relics a survivor can make at a workbench. The lantern and the praying hands are carried from the start.
const RELICS := {
	"claw": {"name": "Claw of Ascent", "cost": {"scrap": 14, "cloth": 4, "oil": 1}, "text": "Cast it at a wall, rock or roof to pull yourself up."},
	"censer": {"name": "Censer", "cost": {"scrap": 8, "salt": 12, "oil": 2}, "text": "Its smoke shows nearby enemies, slows them and draws lurkers out."},
}

## The hearing protection in a pack that the hearing protection key puts on: the one worn last if it is
## there, else the one that stops most of a shot. "" when there is none.
static func ears_pick(a: Dictionary, have: Callable) -> String:
	var last := str(a.get("ears_last", ""))
	if last != "" and int(have.call(last)) > 0:
		return last
	var best := ""
	for id in WEAR:
		if WEAR[id].slot == "ears" and int(have.call(id)) > 0 and (best == "" or float(WEAR[id].ears.protect) > float(WEAR[best].ears.protect)):
			best = id
	return best


## What may be worn: head, body and feet. "guard" is the share of harm it turns aside.
## "speed" changes the stride, "hunger" how fast the belly empties, "weary" how fast the body tires.
const WEAR := {
	"hood": {"name": "Pilgrim's Hood", "slot": "head", "warm": 1.0, "guard": 0.03, "cost": {"cloth": 3}, "look": {"head": 1}, "text": "Keeps the ash out of your eyes."},
	"wide_hat": {"name": "Wide-brim Hat", "slot": "head", "warm": 0.5, "guard": 0.03, "weary": 0.85, "cost": {"cloth": 3, "bone": 1}, "look": {"head": 2}, "text": "Shade from the sun. You tire more slowly."},
	"iron_helm": {"name": "Iron Helm", "slot": "head", "guard": 0.12, "plate": 50, "cost": {"bar_iron": 5, "cloth": 1}, "look": {"head": 4}, "text": "Heavy, and it rings when struck. Dents, and can be beaten out at the bench."},
	"gas_mask": {"name": "Gas Mask", "slot": "face", "guard": 0.06, "hunger": 0.9, "ward": "forest", "cost": {"scrap": 6, "cloth": 2, "oil": 1}, "look": {"head": 5}, "text": "Old rubber and glass. The air tastes of nothing, and the forest's spores stay out."},
	"spore_mask": {"name": "Spore Mask", "slot": "face", "ward": "forest", "cost": {"cloth": 3, "bone": 4, "herb": 3}, "look": {"mask": 1}, "text": "Wear it in the Dead Forest. Keeps out the spores that eat at you."},
	"goggles": {"name": "Salt Goggles", "slot": "eyes", "ward": "salt", "cost": {"red_iron": 4, "heartwood": 2, "cloth": 2}, "look": {"eyes": 1}, "text": "Wear them on the Salt Flats. The white glare no longer burns."},
	"veil": {"name": "Dust Veil", "slot": "neck", "ward": "dunes", "cost": {"cloth": 4, "herb": 2}, "look": {"neck": 1}, "text": "Wear it in the Rust Dunes. Keeps out the heat: your breath comes back as it should."},
	"scarf": {"name": "Wool Scarf", "slot": "neck", "warm": 1.0, "weary": 0.92, "cost": {"cloth": 3}, "look": {"neck": 2}, "text": "Warm at night. You tire a little more slowly."},
	"padded_coat": {"name": "Padded Coat", "slot": "body", "warm": 1.0, "guard": 0.08, "cost": {"cloth": 6}, "look": {"coat": 2}, "text": "Quilted cloth. Turns a claw, now and then."},
	"duster": {"name": "Oilcloth Duster", "slot": "body", "warm": 1.0, "guard": 0.06, "hunger": 0.85, "cost": {"cloth": 8, "oil": 1}, "look": {"coat": 3}, "text": "Long and waxed. Keeps the body's warmth in."},
	"bone_mail": {"name": "Bone Mail", "slot": "body", "guard": 0.15, "speed": 0.97, "plate": 70, "cost": {"bone": 12, "cloth": 4}, "look": {"armour": 1}, "text": "Plates of bone sewn on leather. Clatters as you walk."},
	"scrap_plate": {"name": "Scrap Plate", "slot": "body", "guard": 0.24, "speed": 0.92, "weary": 1.15, "plate": 120, "cost": {"scrap": 18, "cloth": 4, "red_iron": 3}, "look": {"armour": 2}, "text": "Iron from before the fall, hammered to fit. It weighs on you."},
	"salt_plate": {"name": "Salt-crust Plate", "slot": "body", "guard": 0.3, "speed": 0.94, "weary": 1.1, "plate": 200, "cost": {"bar_iron": 12, "stone": 8, "hide": 4, "salt_crystal": 6}, "look": {"armour": 3}, "text": "Iron plates cured in salt until they turn a blade. The best the waste can make."},
	"obsidian_plate": {"name": "Obsidian Plate", "slot": "body", "guard": 0.34, "speed": 0.95, "weary": 1.1, "plate": 260, "cost": {"bar_iron": 13, "obsidian": 8, "salt_crystal": 2, "hide": 4, "tempered": 3}, "look": {"armour": 4}, "text": "Black glass set in iron. Nothing the waste has will make it."},
	"far_plate": {"name": "Far Plate", "slot": "body", "warm": 1.5, "guard": 0.36, "plate": 340, "cost": {"ice_iron": 6, "dome_steel": 4, "steppe_horn": 3, "hide": 4, "tempered": 3}, "look": {"armour": 5}, "needs": "book_steppe", "text": "Ice iron on a frame of steppe horn, lined for the cold. The best plate there is, and it does not weigh on you."},
	# Old-world weave (bible, Peoples and factions: the Hearthless's "patched vests of old-world weave and helmets taken
	# from the dead"): taken from a dead Hearthless, or made at the armoury once the third beacon burns ("lit"). It
	# stops pistol rounds and buckshot where it covers, and not rifle rounds; it covers the chest and back only, and
	# the helmet the crown. "weave": what it is (WArms.plate_take); its "plate" is the weave's points.
	"weave_vest": {"name": "Weave Vest", "slot": "body", "guard": 0.06, "weave": "vest", "plate": 90, "lit": 3, "armoury": true,
		"cost": {"scrap": 14, "cloth": 8, "oil": 2, "fittings_fine": 2}, "look": {"armour": 6},
		"text": "Layers of old-world weave in a patched cover. Pistol rounds and buckshot stop in it; rifle rounds do not. The belly, the arms and under the arms are bare."},
	"weave_helmet": {"name": "Weave Helmet", "slot": "head", "guard": 0.05, "weave": "helmet", "plate": 60, "lit": 3, "armoury": true,
		"cost": {"scrap": 10, "cloth": 3, "fittings_fine": 1}, "look": {"head": 0, "helm": 1},
		"text": "A helmet of the old world, its cover sewn new. It stops a pistol round at the crown; the face is bare."},
	# The last word in weave: steel plates cut from a dome's skin slid into a vest, front and back. Late: the fifth beacon.
	"plated_vest": {"name": "Plated Weave Vest", "slot": "body", "guard": 0.1, "speed": 0.97, "weary": 1.08, "weave": "plated", "plate": 160, "lit": 5, "armoury": true,
		"cost": {"scrap": 20, "cloth": 8, "tempered": 3, "red_iron": 4, "fittings_rare": 2}, "look": {"armour": 7},
		"text": "A weave vest with a steel plate over the heart and another over the spine. The plates stop even a rifle round; around them the weave stops pistols. It weighs on you."},
	# Iron for the limbs: blows on an arm or a leg land on them (WArms.plate_take)
	"vambraces": {"name": "Iron Vambraces", "slot": "hands", "guard": 0.03, "plate": 40, "cost": {"bar_iron": 4, "hide": 2}, "look": {"hands": 2},
		"text": "Iron over the forearms, laced on leather gloves. A bite on the arm meets iron."},
	"greaves": {"name": "Iron Greaves", "slot": "feet", "guard": 0.04, "speed": 0.98, "plate": 50, "cost": {"bar_iron": 6, "hide": 2, "cloth": 1}, "look": {"shins": 1},
		"text": "Shin plates over boots. A bite on the leg meets iron. A little heavy to walk in."},
	"ember_cloak": {"name": "Ember Cloak", "slot": "cloak", "warm": 1.0, "guard": 0.03, "ward": "basalt", "cost": {"salt_crystal": 5, "tar": 4, "hide": 4}, "look": {"cloak": 1}, "text": "Wear it on the Basalt Heights. The heat of the stone no longer burns."},
	"travel_cloak": {"name": "Travelling Cloak", "slot": "cloak", "warm": 1.0, "guard": 0.03, "hunger": 0.92, "cost": {"cloth": 6, "hide": 2}, "look": {"cloak": 2}, "text": "Heavy wool against wind and ash. You hunger a little more slowly."},
	"fur_coat": {"name": "Fur Coat", "slot": "body", "warm": 2.0, "guard": 0.07, "cost": {"hide": 8, "cloth": 3, "bone": 2}, "look": {"coat": 2}, "needs": "book_furrier", "text": "Hides sewn fur-side in. Warm enough for the salt frost on its own."},
	"fur_hood": {"name": "Fur Hood", "slot": "head", "warm": 1.5, "guard": 0.03, "cost": {"hide": 3, "cloth": 1}, "look": {"head": 1}, "needs": "book_furrier", "text": "Lined with fur. Warmer than a pilgrim's hood."},
	"hide_gloves": {"name": "Hide Gloves", "slot": "hands", "warm": 0.5, "guard": 0.02, "gather": 1.15, "cost": {"hide": 3, "cloth": 1}, "look": {"hands": 1}, "text": "Tough hands. You gather a little more."},
	"tar_boots": {"name": "Tar Boots", "slot": "feet", "guard": 0.03, "ward": "marsh", "cost": {"heartwood": 4, "red_iron": 2, "hide": 3}, "text": "Wear them in the Tar Marsh. The tar no longer holds your feet."},
	"sheepskin": {"name": "Frostfolk Sheepskin", "slot": "cloak", "warm": 2.0, "guard": 0.04, "ward": "frost", "cost": {"hide": 6, "cloth": 2, "bone": 2}, "look": {"cloak": 2}, "text": "Wear it on the Frostmark. The cold no longer bites."},
	"water_gourd": {"name": "Water Gourd", "slot": "neck", "ward": "sun", "cost": {"hide": 3, "salt": 6, "herb": 2}, "look": {"neck": 1}, "text": "Wear it on the Sunward Reach. You no longer go thirsty by day."},
	"bone_compass": {"name": "Rider's Bone Compass", "slot": "hands", "ward": "steppe", "cost": {"bone": 6, "scrap": 3, "salt_crystal": 1}, "look": {"hands": 1}, "text": "Carry it on the Pale Steppe. It points true, and you are never lost."},
	# Never made: the far towns give it to one whose name they know (a renown reward). "needs" no book ever teaches.
	"far_mantle": {"name": "The Far-Walker's Mantle", "slot": "cloak", "warm": 2.0, "guard": 0.08, "weary": 0.9, "ward": "frost", "cost": {"white_pelt": 3, "wolf_pelt": 2, "cloth": 4}, "look": {"cloak": 2}, "needs": "renown_mantle",
		"text": "Sewn for you in Hearthholm from three lands' pelts. Warm as sheepskin, it turns a blow, keeps the Frostmark's cold off, and you tire more slowly."},
	"wraps": {"name": "Foot Wraps", "slot": "feet", "guard": 0.01, "speed": 1.03, "cost": {"cloth": 2}, "text": "Better than bare feet on hot ash."},
	# The ears (docs/gunshot_acoustics.md, "Hearing"): "ears" is what a piece does there. protect = the share of a
	# loud shot's harm it stops (WEars). att = the dB it takes off at 125, 250, 500, 1k, 2k, 4k and 8k Hz, as such
	# a thing measures (WEars applies a share of it). mic (the electronic pair) = the world heard through its
	# microphones instead: the band they pass (lo to hi Hz) and their gain.
	"cotton_plugs": {"name": "Cotton Plugs", "slot": "ears", "look": {"ears": 1}, "ears": {"protect": 0.35, "att": [3, 4, 5, 7, 10, 13, 15]}, "cost": {"cloth": 1},
		"text": "A twist of cotton in each ear. Better than nothing, and not by much: a loud gun still rings them."},
	"earplugs": {"name": "Earplugs", "slot": "ears", "look": {"ears": 2}, "ears": {"protect": 0.9, "att": [24, 26, 30, 30, 34, 43, 42]}, "cost": {"cloth": 1, "oil": 1},
		"text": "Waxed cloth rolled tight and pushed deep. Shots become thuds, and so does everything else: steps and voices are hard to hear."},
	"earmuffs": {"name": "Earmuffs", "slot": "ears", "look": {"ears": 3}, "ears": {"protect": 0.85, "att": [18, 23, 35, 41, 35, 42, 40]}, "cost": {"scrap": 4, "hide": 2, "cloth": 2},
		"text": "Padded cups on an iron band. They keep the guns from your ears, and dull the world with them: the highs go first, and low sounds still come through."},
	"electronic_earmuffs": {"name": "Electronic Earmuffs", "slot": "ears", "look": {"ears": 4}, "ears": {"protect": 0.85, "att": [13, 16, 23, 29, 32, 36, 37], "mic": {"lo": 50.0, "hi": 12000.0, "gain_db": 3.0}},
		"cost": {"scrap": 6, "hide": 2, "fittings_fine": 1, "oil": 1},
		"text": "Muffs with a listening piece from before the fall. You hear the world through it, a little louder than bare ears and thin at the top. A shot shuts it off for a moment, and the cups take the rest."},
	"boots": {"name": "Hobnail Boots", "slot": "feet", "warm": 0.5, "guard": 0.04, "speed": 1.05, "cost": {"cloth": 2, "bone": 2, "scrap": 3}, "text": "Sure footing. You walk faster."},
}
const WEAR_SLOTS := [["head", "Head"], ["eyes", "Eyes"], ["ears", "Ears"], ["face", "Face"], ["neck", "Neck"], ["body", "Body"], ["cloak", "Cloak"], ["hands", "Hands"], ["feet", "Feet"]]


## The sum of what is worn: guard, and the speed, hunger and weariness it brings.
static func worn(a: Dictionary) -> Dictionary:
	var out := {"guard": 0.0, "speed": 1.0, "hunger": 1.0, "weary": 1.0, "gather": 1.0, "wards": [], "warm": 0.0, "covered": false, "ears": {}}
	for slot in a.get("wear", {}):
		var it: Dictionary = WEAR.get(str(a.wear[slot]), {})
		out.warm += float(it.get("warm", 0.0))
		# Something over the mouth keeps the ash out in a storm
		if not it.is_empty() and slot in ["face", "neck"]:
			out.covered = true
		# Broken plate still covers a little, but not much
		out.guard += float(it.get("guard", 0.0)) * (0.35 if plate_left(a, slot) == 0.0 else 1.0)
		for k in ["speed", "hunger", "weary", "gather"]:
			out[k] *= float(it.get(k, 1.0))
		if it.has("ward"):
			out.wards.append(it.ward)
		if it.has("ears"):
			out.ears = it.ears
	out.guard = minf(out.guard, 0.45)
	return out

## (0.52, the systems review B1) Where on a pilgrim a round struck, by its height above their feet (crouched, the
## body is lower): "head" above HEAD_AT of their height, "trunk" above LEGS_AT, "leg" below; at trunk height but
## out to the side, "arm".
const HEAD_AT := 0.86    ## of a standing height of 1.8 m: 1.55 m
const LEGS_AT := 0.5     ## 0.9 m
const ARM_OUT := 0.2     ## m from the body's middle
static func place_at(p: Node3D, at: Vector3) -> String:
	var tall := 1.8 * (1.0 - 0.35 * float(p.get("crouch_k") if p.get("crouch_k") != null else 0.0))
	var h := (at.y - p.global_position.y) / tall
	if h > HEAD_AT:
		return "head"
	if h < LEGS_AT:
		return "leg"
	var side := Vector2(at.x - p.global_position.x, at.z - p.global_position.z)
	var fwd := -p.global_transform.basis.z
	var flat_fwd := Vector2(fwd.x, fwd.z).normalized()
	var out := absf(side.x * flat_fwd.y - side.y * flat_fwd.x)   # across the body, not along its facing
	return "arm" if out > ARM_OUT else "trunk"


## (B2) What guards a place: only what is worn over it, each piece by PLACE_K (it takes every blow there, where its
## guard was a share of every blow anywhere), at most GUARD_PLACE_MAX. A coat or plate guards the trunk and half an
## arm; a helm or a mask the head; vambraces the arms; greaves and boots the legs; a cloak a little of all.
const PLACE_K := {"head": 3.0, "face": 2.0, "body": 1.6, "hands": 3.0, "feet": 3.0, "cloak": 1.0}
const PLACE_SLOTS := {"head": {"head": 1.0, "face": 1.0, "cloak": 0.5}, "trunk": {"body": 1.0, "cloak": 1.0},
	"arm": {"hands": 1.0, "body": 0.5, "cloak": 1.0}, "leg": {"feet": 1.0, "cloak": 0.5}}
const GUARD_PLACE_MAX := 0.6
static func guard_at(a: Dictionary, place: String) -> float:
	var g := 0.0
	var on: Dictionary = PLACE_SLOTS.get(place, {})
	for slot in a.get("wear", {}):
		if not on.has(slot):
			continue
		var it: Dictionary = WEAR.get(str(a.wear[slot]), {})
		g += float(it.get("guard", 0.0)) * (0.35 if plate_left(a, slot) == 0.0 else 1.0) * float(PLACE_K.get(slot, 1.0)) * float(on[slot])
	return minf(g, GUARD_PLACE_MAX)


## What is left of the plate worn in a slot: -1 if it has none, else the points it can still soak.
static func plate_left(a: Dictionary, slot: String) -> float:
	# Kept by the piece, not the slot, so taking it off and on mends nothing
	var id := str(a.get("wear", {}).get(slot, ""))
	var it: Dictionary = WEAR.get(id, {})
	if not it.has("plate"):
		return -1.0
	return float(a.get("plate", {}).get(id, it.plate))


## A blow on worn plate: it soaks part of the harm and is worn down. Returns the harm that gets
## through, whether a plate broke, and what it met ("plate", "weave" when a round stopped in weave, "" for
## nothing). A blow to the head lands on the helm; the rest on the body, or now and then on an arm or a leg where
## iron is worn there. how: what struck (Wasteland.damage_player); gun: whose round, when a gun's (its speed
## decides whether weave stops it). roll (0..1, testing aid): where on the body; -1 for chance.
static func plate_take(a: Dictionary, amount: float, head: bool, how := "", gun := "", roll := -1.0, place := "") -> Array:
	var r := randf() if roll < 0.0 else roll
	var slot := "head" if head else "body"
	if place in ["arm", "leg"]:
		slot = "hands" if place == "arm" else "feet"   # (B1) a round on a limb meets only what is worn there
	elif not head and place == "":
		if r < 0.18 and plate_left(a, "hands") > 0.0:
			slot = "hands"
		elif r >= 0.18 and r < 0.36 and plate_left(a, "feet") > 0.0:
			slot = "feet"
	var left := plate_left(a, slot)
	if left <= 0.0:
		return [amount, false, ""]
	if not a.has("plate"):
		a["plate"] = {}
	var id := str(a.wear[slot])
	var it: Dictionary = WEAR[id]
	if it.has("weave"):
		var w := weave_soak(str(it.weave), amount, how, gun, r)
		if float(w[0]) >= amount:
			return [amount, false, ""]   # (it missed the weave: the belly, under the arms, the face)
		a.plate[id] = maxf(0.0, left - float(w[2]))
		return [float(w[0]), a.plate[id] <= 0.0, "weave" if w[1] else "plate"]
	var soak := amount * 0.5
	a.plate[id] = maxf(0.0, left - soak)
	return [amount - soak * 0.6, a.plate[id] <= 0.0, "plate"]


## What weave does with a blow, as FoeArmour does for the Hearthless: [harm through, whether a round stopped,
## points worn away]. kind: "vest", "plated" or "helmet"; r (0..1): where the blow went in. A vest covers the chest
## and back and not the belly, the shoulders or under the arms (about two blows in three that land on the body); a
## helmet, the crown and sides (not the face: about one in two). A round slower than FoeArmour.RIFLE_V stops in it,
## bruising (TRAUMA); a rifle's goes through, but a plated vest's plates (over the heart and the spine, most of
## what the vest covers) stop even that.
static func weave_soak(kind: String, amount: float, how: String, gun: String, r: float) -> Array:
	var covers := 0.5 if kind == "helmet" else 0.66
	var at := fposmod(r * 7.31, 1.0)   # (a second number from the one roll: where across the body)
	if at >= covers:
		return [amount, false, 0.0]
	match how:
		"shot", "":
			if how == "" and gun == "":
				return [amount * 0.6, false, amount * 0.3]   # a bite or a claw: the weave turns some of it
			var v := float(Calibres.row(gun).get("v_ref_ms", 900.0)) if gun != "" else 900.0
			if v <= FoeArmour.RIFLE_V:
				return [amount * FoeArmour.TRAUMA, true, FoeArmour.WEAR]
			if kind == "plated" and at < covers * 0.75:
				return [amount * 0.15, true, FoeArmour.WEAR * 1.5]   # the plate: a rifle round stops, and dents it
			return [amount * FoeArmour.RIFLE_THROUGH, false, FoeArmour.WEAR * 0.4]
		"blade", "bite":
			return [amount * FoeArmour.BLADE_THROUGH, false, amount * 0.3]
	return [amount * FoeArmour.BLUNT_THROUGH, false, amount * 0.2]


## Beats the plate in a slot back to whole.
static func mend(a: Dictionary, slot: String) -> void:
	if a.has("plate"):
		a.plate.erase(str(a.get("wear", {}).get(slot, "")))


## What mending a slot's plate back to whole costs: scrap by the damage done.
static func mend_cost(a: Dictionary, slot: String) -> Dictionary:
	var it: Dictionary = WEAR.get(str(a.get("wear", {}).get(slot, "")), {})
	if not it.has("plate"):
		return {}
	var missing := float(it.plate) - plate_left(a, slot)
	if missing < 1.0:
		return {}
	return {"scrap": maxi(1, int(ceil(missing / 12.0)))}


## What each thing costs to make.
const MAKE := {
	"revolver": {"scrap": 24, "wood": 6},
	"pistol9": {"scrap": 30, "oil": 2, "red_iron": 2, "clockwork": 1},
	"smg": {"scrap": 45, "oil": 3, "red_iron": 3, "clockwork": 2},
	"autoshotgun": {"scrap": 65, "wood": 4, "oil": 5, "red_iron": 4, "tempered": 1, "clockwork": 2},
	"machine_gun": {"scrap": 60, "wood": 10, "oil": 4, "red_iron": 4, "tempered": 1, "clockwork": 1},
	"lmg": {"scrap": 75, "wood": 6, "oil": 8, "red_iron": 6, "tempered": 2, "clockwork": 2},
	"sniper": {"scrap": 50, "wood": 16, "cloth": 6, "heartwood": 4, "clockwork": 2},
	"rocket": {"scrap": 80, "oil": 10, "coin": 20, "salt_crystal": 6, "clockwork": 3},
	"minigun": {"scrap": 90, "oil": 14, "coin": 30, "obsidian": 6, "tempered": 3, "clockwork": 3},
	"flamer": {"scrap": 55, "oil": 12, "tar": 8, "salt_crystal": 3, "clockwork": 2},
	# Blades are forged, so they want bar iron from a furnace; guns and their parts are put together from salvage
	"knife": {"bar_iron": 3, "cloth": 1},
	"machete": {"bar_iron": 5, "wood": 4},
	"sword": {"bar_iron": 9, "red_iron": 4, "hide": 2, "tempered": 1},
	"sledge": {"bar_iron": 10, "stone": 14, "wood": 6, "red_iron": 2},
	"glaive": {"bar_iron": 15, "obsidian": 6, "heartwood": 3, "hide": 2, "tempered": 3},
	"battle_axe": {"bar_iron": 14, "heartwood": 4, "salt_crystal": 4, "hide": 2, "tempered": 2},
	# The far arms: only the far lands' stuff will make them
	"carbine": {"scrap": 60, "sunglass": 6, "dome_steel": 2, "tempered": 2, "clockwork": 3},
	"hand_cannon": {"scrap": 40, "dome_steel": 6, "lens_glass": 2, "tempered": 2, "clockwork": 1},
	"war_pick": {"bar_iron": 15, "ice_iron": 6, "steppe_horn": 3, "hide": 2, "tempered": 3},
	"flare": {"oil": 1, "cloth": 2, "scrap": 2},
	"mine": {"scrap": 8, "salt": 12},
}

## Gun parts. The better ones want the stuff of the harder lands (see Wasteland.LAND_STUFF).
const PARTS := {
	"red_dot": {"scrap": 14, "oil": 2, "cloth": 2},
	"foregrip": {"scrap": 10, "wood": 6},
	"suppressor": {"scrap": 18, "cloth": 4, "oil": 1},
	"ext_mag": {"scrap": 20, "bone": 4},
	"scope": {"scrap": 22, "oil": 3, "red_iron": 2},
	"reflex": {"scrap": 16, "oil": 2, "salt_crystal": 1},
	"holo": {"scrap": 20, "oil": 3, "salt_crystal": 2},
	"combat_scope": {"scrap": 26, "oil": 3, "red_iron": 2, "salt_crystal": 1},
	"heavy_suppressor": {"scrap": 30, "cloth": 6, "oil": 2, "red_iron": 2},
	"compensator": {"scrap": 16, "red_iron": 1},
	"muzzle_brake": {"scrap": 22, "red_iron": 3},
	"flash_hider": {"scrap": 14, "oil": 1},
	"angled_grip": {"scrap": 10, "wood": 4, "hide": 1},
	"slim_grip": {"scrap": 8, "wood": 6},
	"bipod": {"scrap": 12, "wood": 4, "red_iron": 1},
	"long_barrel": {"scrap": 24, "oil": 2, "red_iron": 2},
	"sawn_barrel": {"scrap": 12},
	"heavy_barrel": {"scrap": 30, "stone": 10, "red_iron": 4},
	"light_stock": {"scrap": 16, "cloth": 3},
	"padded_stock": {"wood": 12, "hide": 4},
	"heavy_stock": {"wood": 14, "heartwood": 3, "scrap": 4},
	"rapid_receiver": {"scrap": 30, "oil": 4, "red_iron": 3},
	"heavy_receiver": {"scrap": 34, "bone": 8, "heartwood": 2},
	"smooth_receiver": {"scrap": 24, "oil": 6, "salt_crystal": 2},
	"piercing_rounds": {"scrap": 24, "stone": 6, "salt_crystal": 3},
	"hollow_rounds": {"scrap": 14, "bone": 6, "tar": 2},
	"gun_light": {"scrap": 12, "oil": 2, "cloth": 1, "fittings_fine": 1},   # (its lamp is old-world work, as the electronic earmuffs' piece is)
	# The far parts: each land's own, made of its stuff once its gun-book is read (FAR_PARTS)
	"whalebone_stock": {"walrus_ivory": 2, "ice_iron": 2, "hide": 2},
	"ice_iron_barrel": {"ice_iron": 4, "scrap": 10, "tempered": 1},
	"sunglass_sight": {"sunglass": 4, "scrap": 8, "clockwork": 1},
	"sun_receiver": {"sunglass": 2, "sun_disc": 1, "scrap": 14, "oil": 2},
	"horn_grip": {"steppe_horn": 3, "wolf_pelt": 1},
	"rider_stock": {"steppe_horn": 3, "hide": 2, "cloth": 2},
	"lens_sight": {"lens_glass": 3, "scrap": 8, "clockwork": 1},
	"hush_barrel": {"lens_glass": 2, "scrap": 14, "cloth": 4},
	"dome_receiver": {"dome_steel": 4, "scrap": 10, "tempered": 1},
	"dome_rounds": {"dome_steel": 2, "scrap": 10},
}
## The far lands' own parts, by land, and the gun-book that teaches each land's. A gun takes a far part
## wherever it takes the waste's part it grows from (ArmsDB.part_look); the rounds go in any gun that takes a load.
const FAR_PARTS := {
	"frost": ["whalebone_stock", "ice_iron_barrel"], "sun": ["sunglass_sight", "sun_receiver"], "steppe": ["horn_grip", "rider_stock"],
	"quiet": ["lens_sight", "hush_barrel"], "domes": ["dome_receiver", "dome_rounds"],
}
const FAR_PART_LOOK := {"dome_rounds": "piercing_rounds"}


## The gun-book a far part wants read first ("" for the waste's own parts).
static func part_needs(m: String) -> String:
	var land := str(ArmsDB.ATTACHMENTS.get(m, {}).get("far", ""))
	return "book_fit_" + land if land != "" else ""

## Which of the waste's own parts each gun can take.
const FRAME := {
	"smg": ["long_barrel", "heavy_barrel", "rapid_receiver", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "reflex", "compensator", "flash_hider"],
	"autoshotgun": ["long_barrel", "heavy_barrel", "light_stock", "padded_stock", "heavy_stock", "rapid_receiver", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "reflex", "holo", "compensator", "muzzle_brake", "heavy_suppressor", "angled_grip", "slim_grip"],
	"shotgun": ["long_barrel", "sawn_barrel", "heavy_barrel", "light_stock", "padded_stock", "heavy_stock", "rapid_receiver", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "reflex", "holo", "compensator", "muzzle_brake", "heavy_suppressor", "angled_grip", "slim_grip"],
	"machine_gun": ["long_barrel", "heavy_barrel", "light_stock", "padded_stock", "heavy_stock", "rapid_receiver", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "reflex", "holo", "combat_scope", "compensator", "muzzle_brake", "flash_hider", "heavy_suppressor", "angled_grip", "slim_grip", "bipod"],
	"lmg": ["heavy_barrel", "light_stock", "padded_stock", "heavy_stock", "rapid_receiver", "heavy_receiver", "piercing_rounds", "hollow_rounds", "reflex", "holo", "combat_scope", "compensator", "muzzle_brake", "flash_hider", "angled_grip", "slim_grip", "bipod"],
	"sniper": ["long_barrel", "heavy_barrel", "light_stock", "padded_stock", "heavy_stock", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "combat_scope", "compensator", "muzzle_brake", "flash_hider", "heavy_suppressor", "bipod"],
	"rocket": ["smooth_receiver"],
	"minigun": ["heavy_barrel", "slim_grip", "angled_grip", "rapid_receiver", "heavy_receiver", "piercing_rounds", "hollow_rounds"],
	"pistol": ["long_barrel", "heavy_barrel", "rapid_receiver", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "reflex", "compensator", "flash_hider"],
	"pistol9": ["long_barrel", "heavy_barrel", "rapid_receiver", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "reflex", "compensator", "flash_hider"],
	"revolver": ["long_barrel", "sawn_barrel", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "reflex", "compensator"],
	"flamer": ["long_barrel", "rapid_receiver", "heavy_receiver", "smooth_receiver"],
	"carbine": ["long_barrel", "heavy_barrel", "light_stock", "padded_stock", "heavy_stock", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "reflex", "holo", "combat_scope", "compensator", "muzzle_brake", "flash_hider", "heavy_suppressor", "angled_grip", "slim_grip", "bipod"],
	"hand_cannon": ["sawn_barrel", "heavy_receiver", "smooth_receiver", "piercing_rounds", "hollow_rounds", "reflex", "compensator"],
}

## Grades of a part. A part made plainly at the bench is Plain; fittings found in the waste rework it
## into a better grade, each with more traits, drawn at random.
const GRADES := [
	{"name": "Plain", "color": Color(0.85, 0.83, 0.78), "traits": 0, "power": 0.0},
	{"name": "Fine", "color": Color(0.45, 0.8, 0.4), "traits": 1, "power": 1.0},
	{"name": "Rare", "color": Color(0.4, 0.62, 0.95), "traits": 2, "power": 1.3},
	{"name": "Storied", "color": Color(0.95, 0.75, 0.3), "traits": 3, "power": 1.6},
]
## The fittings that rework a part into each grade (by grade index).
const FITTINGS := {1: "fittings_fine", 2: "fittings_rare", 3: "fittings_storied"}

## Traits a graded part may carry. Each pushes one thing a little; a higher grade pushes it further.
const TRAITS := {
	"keen": {"name": "Keen", "mods": {"dmg": 1.07}, "text": "harm"},
	"swift": {"name": "Swift", "mods": {"rate": 0.94}, "text": "fire rate"},
	"steady": {"name": "Steady", "mods": {"kick": 0.85}, "text": "less kick"},
	"true": {"name": "True", "mods": {"spread": 0.88}, "text": "tighter spread"},
	"far": {"name": "Far-reaching", "mods": {"range": 1.15}, "text": "range"},
	"nimble": {"name": "Nimble", "mods": {"reload": 0.88}, "text": "faster loading"},
	"ready": {"name": "Ready", "mods": {"aim": 1.15}, "text": "faster aim"},
	"deadeye": {"name": "Deadeye", "mods": {"crit": 1.12}, "text": "head shots"},
	"deep": {"name": "Deep", "mods": {"mag": 1.15}, "text": "rounds held"},
}
## Storied parts take a name of their own.
const STORIED := ["Ashwalker's", "Cinder-wife's", "The Hermit's", "Saltborn", "Last Light", "Ninth Vision", "Old Iron", "Dawnkeeper's", "Graveborn", "Wellspring"]
const MOD_KEYS := ["dmg", "rate", "spread", "range", "reload", "kick", "aim", "crit", "mag", "pierce"]


## Every part a gun can take here: its trial mounts and the waste's own.
static func mounts_for(g: String) -> Array:
	var out: Array = ArmsDB.GUNS[g].mounts.duplicate()
	out.append_array(FRAME.get(g, []))
	# The far parts, wherever the part each grows from fits
	for land in FAR_PARTS:
		for m in FAR_PARTS[land]:
			if str(FAR_PART_LOOK.get(m, ArmsDB.part_look(m))) in out and not m in out:
				out.append(m)
	return out


## The grade of one part on one gun: {"r": grade, "t": [traits], "n": storied name}.
static func grade_of(a: Dictionary, g: String, m: String) -> Dictionary:
	var gr = a.get("grade", {}).get("%s/%s" % [g, m], {})
	return gr if gr is Dictionary else {}


static func part_name(a: Dictionary, g: String, m: String) -> String:
	var gr := grade_of(a, g, m)
	var nm: String = ArmsDB.ATTACHMENTS[m].name
	return "%s %s" % [gr.n, nm] if str(gr.get("n", "")) != "" else nm


## A great one's own fittings ("fit_<land>"): the name a part reworked with them bears, and the trait it always has.
const NAMED := {
	"kraken": ["Bell-Wound's", "deep"], "ash": ["Matron's", "keen"], "dunes": ["Choir's", "true"], "salt": ["White Disc's", "far"],
	"forest": ["Watcher's", "deadeye"], "basalt": ["Idol's", "steady"], "marsh": ["Tar Mother's", "deep"], "quiet": ["Archivist's", "ready"],
	"domes": ["Lantern-Breaker's", "swift"], "frost": ["Glacier", "nimble"], "sun": ["Dry River", "far"], "steppe": ["Spine-King's", "keen"],
}
## What the far arms and the fifth step of work need read first (the far great ones leave the books).
## What the armoury can make grows with the beacons lit in the world (WBuildTiers' "fires"): the number here
## is the beacons it waits for. What is not listed is open from the start, so the first beacon can be met with
## a revolver, a blade and the plain parts (sights, grips, a long magazine, stocks, a sawn barrel). The far
## arms and parts also want their land's book (MAKE_NEEDS, part_needs).
const OPENS := {
	"pistol9": 1, "smg": 1, "sword": 1, "sledge": 1,
	"suppressor": 1, "flash_hider": 1, "angled_grip": 1, "compensator": 1, "long_barrel": 1, "scope": 1, "reflex": 1, "hollow_rounds": 1, "bipod": 1, "gun_light": 1,
	"autoshotgun": 2, "machine_gun": 2, "sniper": 2,
	"holo": 2, "combat_scope": 2, "muzzle_brake": 2, "heavy_suppressor": 2, "heavy_barrel": 2, "heavy_stock": 2, "rapid_receiver": 2, "smooth_receiver": 2, "piercing_rounds": 2,
	"lmg": 3, "flamer": 3, "rocket": 3, "glaive": 3, "battle_axe": 3, "heavy_receiver": 3,
	"minigun": 4,
}


static func opens_at(id: String) -> int:
	return int(OPENS.get(id, 0))

const MAKE_NEEDS := {"carbine": "book_sun", "hand_cannon": "book_domes", "war_pick": "book_frost"}
const TIER_NEEDS := {4: "book_quiet"}


## Draws a new grade for a part: its traits, and a name if it is storied. With a great one's
## fittings (named: its land), it is storied, bears that great one's name and always has its trait.
static func roll_grade(r: int, rng: RandomNumberGenerator = null, named := "") -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var pool: Array = TRAITS.keys()
	var t: Array = []
	if NAMED.has(named):
		r = 3
		t.append(NAMED[named][1])
		pool.erase(NAMED[named][1])
	for i in int(GRADES[r].traits) - t.size():
		var k: String = pool[rng.randi() % pool.size()]
		pool.erase(k)
		t.append(k)
	var out := {"r": r, "t": t}
	if r >= 3:
		out["n"] = NAMED[named][0] if NAMED.has(named) else STORIED[rng.randi() % STORIED.size()]
	return out


## What everything fitted to a gun does to it, as multipliers (1.0 is unchanged).
static func mods(a: Dictionary, g: String) -> Dictionary:
	var out := {}
	for k in MOD_KEYS:
		out[k] = 1.0
	if not ArmsDB.GUNS.has(g):
		return out
	for m in a.get("mounts", {}).get(g, []):
		var at: Dictionary = ArmsDB.ATTACHMENTS.get(m, {})
		var md: Dictionary = at.get("mods", {})
		for k in md:
			out[k] *= float(md[k])
		var gr := grade_of(a, g, m)
		var pw: float = GRADES[clampi(int(gr.get("r", 0)), 0, 3)].power
		for tid in gr.get("t", []):
			var tm: Dictionary = TRAITS.get(tid, {}).get("mods", {})
			for k in tm:
				out[k] *= 1.0 + (float(tm[k]) - 1.0) * pw
	return out


## Plain words for a set of mods, e.g. "+8% harm, -15% kick".
static func mods_text(md: Dictionary) -> String:
	var words := {"dmg": "harm", "rate": "fire rate", "spread": "spread", "range": "range", "reload": "loading", "kick": "kick", "aim": "aim speed", "crit": "head shots", "mag": "rounds", "pierce": "through plate"}
	var parts: Array = []
	for k in MOD_KEYS:
		var v := float(md.get(k, 1.0))
		if is_equal_approx(v, 1.0):
			continue
		var pct := (v - 1.0) * 100.0
		if k in ["rate", "reload"]:
			pct = (1.0 / v - 1.0) * 100.0   # less time is more speed
		parts.append("%+d%% %s" % [int(round(pct)), words[k]])
	return ", ".join(parts)

const TIERS := ["Worn", "Cleaned", "Tempered", "Master-worked", "Far-forged"]
## (R5) Bursts that take steps of work as guns and blades do: a better fill and a notched casing. As with a gun's work it
## tells only on foes (Arms.blast foe_k): what reaches a pilgrim is the burst as it is.
const WORKED_BURSTS := ["frag", "mine"]
## The stuff of the far lands. Far-forged work, far plate and the far arms want it; none of it is ever cheapened.
const FAR_STUFF := ["ice_iron", "sunglass", "steppe_horn", "lens_glass", "dome_steel"]
const KINDS := [["blades", "melee", "Blade"], ["thrown", "grenade", "Thrown"], ["kits", "gadget", "Kit"]]


## Each step of work adds 15% to a gun's or a blade's harm (Master-worked: x1.45, Far-forged: x1.60).
static func tier_mult(t: int) -> float:
	return 1.0 + 0.15 * t


## What working an arm up to step t costs. Arms that came to hand at the start cost the least; those
## made of the stuff of the harder lands cost half again or twice as much.
static func tier_cost(t: int, id := "") -> Dictionary:
	var c := {"scrap": 20 * t, "salt": 40 * t}
	if t >= 2:
		c["red_iron"] = 3 * (t - 1)
	if t == 3:
		c["oil"] = 4
		c["obsidian"] = 2
	if t >= 4:
		# Far-forged: the far lands' stuff, guns from the isles, blades from the Far Shores
		c["oil"] = 6
		c["tempered"] = 2
	var k := craft_k(id)
	if k != 1.0:
		for key in c:
			c[key] = int(ceil(int(c[key]) * k))
	if t >= 4:
		if ArmsDB.GUNS.has(id):
			c["dome_steel"] = 3
			c["lens_glass"] = 2
		else:
			c["ice_iron"] = 3
			c["steppe_horn"] = 2
	return c


## How far along the road an arm is made: x1 for what one starts with or makes of common stuff,
## x1.5 for the middle arms, x2 for those that want obsidian, salt crystal or much clockwork.
static func craft_k(id: String) -> float:
	if not MAKE.has(id):
		return 1.0
	var m: Dictionary = MAKE[id]
	for key in FAR_STUFF:
		if m.has(key):
			return 2.5
	if m.has("obsidian") or m.has("salt_crystal") or int(m.get("clockwork", 0)) >= 3:
		return 2.0
	for key in m:
		if not key in ["scrap", "wood", "cloth", "stone"]:
			return 1.5
	return 1.0


static func table(list: String) -> Dictionary:
	return {"blades": ArmsDB.MELEE, "thrown": ArmsDB.GRENADES, "kits": ArmsDB.GADGETS}[list]


## Makes saved arms whole again: nothing unknown, nothing carried that is not owned.
static func clean(d) -> Dictionary:
	var a: Dictionary = START.duplicate(true)
	if not d is Dictionary:
		return a
	for g in d.get("owned", []):
		if ArmsDB.GUNS.has(g) and not g in a.owned:
			a.owned.append(g)
	for k in KINDS:
		for id in d.get(k[0], []):
			if table(k[0]).has(id) and not id in a[k[0]]:
				a[k[0]].append(id)
		if str(d.get(k[1], "")) in a[k[0]]:
			a[k[1]] = str(d[k[1]])
	for slot in ["primary", "secondary"]:
		var g := str(d.get(slot, ""))
		if g in a.owned and ArmsDB.GUNS[g].slot == slot:
			a[slot] = g
	# A second long gun, carried beside the first
	var g2 := str(d.get("primary2", ""))
	if g2 in a.owned and ArmsDB.GUNS[g2].slot == "primary" and g2 != a.primary:
		a.primary2 = g2
	for key in ["parts", "mounts"]:
		var src = d.get(key, {})
		if src is Dictionary:
			for g in src:
				if not ArmsDB.GUNS.has(g) or not src[g] is Array:
					continue
				var keep: Array = []
				for m in src[g]:
					if m in mounts_for(g) and not m in keep and (key == "parts" or m in a.parts.get(g, [])):
						keep.append(m)
				if not keep.is_empty():
					a[key][g] = keep
	for r in d.get("relics", []):
		if RELICS.has(r) and not r in a.relics:
			a.relics.append(r)
	var wr = d.get("wear", {})
	if wr is Dictionary:
		for slot in wr:
			var wid := str(wr[slot])
			# Kept in the slot it belongs in now, should that have moved (the gas mask went to the face)
			if WEAR.has(wid) and not a.wear.has(WEAR[wid].slot):
				a.wear[WEAR[wid].slot] = wid
	var el := str(d.get("ears_last", ""))
	if WEAR.has(el) and WEAR[el].slot == "ears":
		a.ears_last = el
	var gd = d.get("grade", {})
	if gd is Dictionary:
		for key in gd:
			var bits := str(key).split("/")
			var v = gd[key]
			if bits.size() == 2 and bits[1] in a.parts.get(bits[0], []) and v is Dictionary:
				var r := clampi(int(v.get("r", 0)), 0, 3)
				var tr: Array = []
				for x in v.get("t", []):
					if TRAITS.has(str(x)) and not str(x) in tr:
						tr.append(str(x))
				var keep := {"r": r, "t": tr}
				if str(v.get("n", "")) != "":
					keep["n"] = str(v.n)
				a.grade[str(key)] = keep
	# Each gun's wear (100 new) and the setting its selector was left at (0.40)
	var cd = d.get("cond", {})
	if cd is Dictionary:
		for g in cd:
			if ArmsDB.GUNS.has(g):
				a.cond[g] = clampf(float(cd[g]), 0.0, 100.0)
	var fm = d.get("fmode", {})
	if fm is Dictionary:
		for g in fm:
			if ArmsDB.GUNS.has(g) and str(fm[g]) in ["auto", "burst", "semi"]:
				a.fmode[g] = str(fm[g])
	var t = d.get("tier", {})
	if t is Dictionary:
		for g in t:
			if ArmsDB.GUNS.has(g) or ArmsDB.MELEE.has(g) or g in WORKED_BURSTS:
				a.tier[g] = clampi(int(t[g]), 0, TIERS.size() - 1)
	# Before 0.6 the sniper carried its glass built in; a rifle from then keeps it, now as a fitted scope
	if not d.has("glass") and "sniper" in a.owned:
		var parts: Array = a.parts.get("sniper", [])
		if not "scope" in parts:
			parts.append("scope")
			a.parts["sniper"] = parts
		var on: Array = a.mounts.get("sniper", [])
		var has_sight := false
		for m in on:
			if ArmsDB.ATTACHMENTS[m].slot == "sight":
				has_sight = true
		if not has_sight:
			on.append("scope")
			a.mounts["sniper"] = on
	var pl = d.get("plate", {})
	if pl is Dictionary:
		a["plate"] = {}
		for slot in pl:
			if WEAR.has(str(slot)):
				a.plate[str(slot)] = maxf(0.0, float(pl[slot]))
	return a


## The guns carried on the road, in the order of the bar: the long gun, the second long gun ("" if none),
## the side arm.
static func carried(a: Dictionary) -> Array:
	return [str(a.get("primary", "")), str(a.get("primary2", "")), str(a.get("secondary", ""))]


## Takes up gun g into a place: "primary", "primary2" or "secondary". A long gun already in the other
## long place trades places with what was there.
static func carry(a: Dictionary, g: String, place: String) -> void:
	if ArmsDB.GUNS[g].slot == "secondary":
		a.secondary = g
		return
	var other := "primary2" if place == "primary" else "primary"
	if str(a.get(other, "")) == g:
		a[other] = str(a.get(place, ""))
	a[place] = g
	if str(a.get("primary", "")) == "":
		a.primary = str(a.get("primary2", ""))
		a.primary2 = ""


## Lays a second long gun down (the first can only be traded, never left empty).
static func put_away(a: Dictionary, g: String) -> void:
	if str(a.get("primary2", "")) == g:
		a.primary2 = ""
	elif str(a.get("primary", "")) == g and str(a.get("primary2", "")) != "":
		a.primary = a.primary2
		a.primary2 = ""
