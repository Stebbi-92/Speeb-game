class_name LesserSpeeb
extends CharacterBody3D
## A lesser form of Speeb, hostile to the seeker.
## rusher: closes in to bite.  spitter: keeps its distance and casts bolts.
## idol: gilded, slow, its face proof against shot; strike it from the side or behind.
## swarm: small and quick, comes in numbers.  elite: a great form, one to a land.
## spider: a cat head on eight legs; it skitters along the ground and leaps.
## saucer: a disc of the lesser that hovers out of reach and lets down mites, small forms that swarm.
## unseen: a tall thing that is barely there. It does not move while it is looked upon.

signal died

## Each kind: its name, its numbers, how it fights, and what it fears ("weak") or shrugs off ("tough"),
## by the kind of harm: shot (pellets), bullet, blast, fire, blade. "body" is "cat" for those that walk
## on four legs; the rest are heads that drift through the air.
## The danger a form first walks at: the weak are met near home, the worst only far out.
## A land sends only the forms its danger allows, so new kinds come in one step at a time.
const FORM_TIER := {
	# (0.52) The six commons rise in every land from the first night. Everything else has a home land or isle of
	# its own and comes in one danger at a time there, so the bestiary fills with the road (forms_at, debug_foecurve).
	"box_cat": 1, "rusher": 1, "spitter": 1, "swarm": 1, "spider": 1, "howler": 1, "mite": 1, "hollow": 1,
	"saltbone": 2, "bloater": 2, "idol": 2, "lurker": 2, "drowned": 2, "wisp": 2, "saltrifle": 2, "unlit_gun": 2, "unlit_blade": 2, "unlit_flame": 2,
	"vigil": 3, "deacon": 3, "brute": 3, "warden": 3, "unlit_mark": 3, "unseen": 2, "elite": 3, "saucer": 2,
	"colossus": 4, "knight": 4, "unlit_brute": 3,
	"cinder_hound": 2, "rust_stalker": 2, "bog_crawler": 2, "rime_bones": 3, "bile_elder": 3, "mourner": 2,
	"dirge_howler": 4, "iron_idol": 3, "pyre_sack": 3, "sand_maw": 3, "tar_giant": 3, "glass_crawler": 3, "cinder_hauler": 4,
	# 0.52: the armoured forms of the deep lands and the near isles, each with plate that wants a piercing load,
	# a heavy blow or a blast (see VARIANTS)
	"wagon_back": 4, "salt_hauler": 4, "scalded": 4, "stone_carrier": 4, "muster_sergeant": 4, "unlit_stoker": 4,
	# 0.10: the forms of the far lands. Each has a way of its own (see FoeTraits).
	"flicker": 3, "archivist_hand": 3, "tunnel_unlit": 3, "kelp_drowner": 3, "weed_eel": 3, "geyser_wight": 3, "canyon_strider": 3,
	"dust_choir": 3, "grass_stalker": 3, "raven_mask": 4, "rime_walker": 4, "glass_husk": 4, "mound_guard": 4, "herd_ghost": 4,
	# 0.12: the old tales of the themed isles
	"nykur": 2, "draugr": 3, "shtriga": 3, "kulshedra": 4,
	"ash_weaver": 3, "gaunt": 3, "harrow": 4,
	# 0.36: the Sunk Fen's own, the beast in its channel, and the Lamp-Mother's captain
	"mire_grabber": 3, "bog_light": 3, "mossback": 4, "drowned_captain": 4,
	# 0.39: the ninth beacon's keepers, worn by the Mouth and sent out over the Far Shores (WHeralds)
	"herald_frost": 4, "herald_sun": 4, "herald_steppe": 4,
}

## Kin of the common forms, bred hard by their own lands: each moves and fights as its "base" does,
## with its own name, numbers and colour. Met further out than the form they come from.
const VARIANTS := {
	"box_cat": {"base": "rusher", "name": "Box Cat", "hp": 16.0, "size": 0.55, "speed": 7.4, "bite": 6.0, "radius": 0.3,
		"weak": {"shot": 1.5, "fire": 1.5}, "tough": {}, "text": "A cat in a box. They come at night in screaming packs. One is nothing."},
	"cinder_hound": {"base": "rusher", "name": "Cinder Hound", "hp": 40.0, "speed": 6.4, "bite": 12.0, "tint": Color(0.95, 0.45, 0.15),
		"weak": {"bullet": 1.3}, "tough": {"fire": 0.4}, "text": "Lean and quick, warm to the touch. Fire does little to it."},
	"rust_stalker": {"base": "rusher", "name": "Rust Stalker", "hp": 78.0, "size": 1.15, "bite": 20.0, "tint": Color(0.6, 0.25, 0.15),
		"text": "A stalker of the dunes, heavier and redder."},
	"bog_crawler": {"base": "spider", "name": "Bog Crawler", "hp": 70.0, "bite": 16.0, "size": 0.95, "tint": Color(0.25, 0.4, 0.2),
		"text": "Slick with marsh water. Fire still undoes it."},
	"glass_crawler": {"base": "spider", "name": "Glass Crawler", "hp": 95.0, "bite": 20.0, "tint": Color(0.08, 0.06, 0.1),
		"weak": {"blast": 1.5, "blade": 1.3}, "tough": {"bullet": 0.6, "fire": 0.8}, "text": "Its back is black glass. Rounds glance off it."},
	"bile_elder": {"base": "spitter", "name": "Bile Elder", "hp": 85.0, "size": 1.1, "tint": Color(0.55, 0.65, 0.25),
		"text": "An old voice of the choir. It spits further."},
	"dirge_howler": {"base": "howler", "name": "Dirge Howler", "hp": 140.0, "size": 1.4, "bite": 20.0, "tint": Color(0.35, 0.3, 0.45),
		"text": "Its cry carries over the hills and brings the rest at a run."},
	"mourner": {"base": "hollow", "name": "Hollow Mourner", "hp": 110.0, "bite": 22.0, "size": 1.15, "tint": Color(0.4, 0.42, 0.35),
		"text": "One of the Hollowed that still weeps. Slow, and hard to stop."},
	"rime_bones": {"base": "saltbone", "name": "Rime-Bones", "hp": 72.0, "bite": 18.0, "speed": 6.4, "tint": Color(0.7, 0.85, 1.0),
		"text": "Salt-Bones furred with frost. Faster than they look."},
	"pyre_sack": {"base": "bloater", "name": "Pyre Sack", "hp": 70.0, "size": 1.5, "tint": Color(0.9, 0.3, 0.1),
		"text": "A great sack of embers. Its burst is wide. Shoot it far off."},
	"iron_idol": {"base": "idol", "name": "Iron Idol", "hp": 165.0, "bite": 34.0, "size": 1.35, "tint": Color(0.45, 0.45, 0.5),
		"text": "An idol with an iron face. Go round it, or bring a blast."},
	"cinder_hauler": {"base": "brute", "name": "Cinder Hauler", "hp": 330.0, "bite": 40.0, "size": 1.8, "tint": Color(0.3, 0.15, 0.1),
		"tough": {"shot": 0.6, "bullet": 0.8, "fire": 0.5}, "text": "A hauler of the heights, charred black. Its charge breaks walls."},
	"sand_maw": {"base": "lurker", "name": "Sand Maw", "hp": 150.0, "bite": 34.0, "size": 1.35, "tint": Color(0.75, 0.5, 0.3),
		"text": "A lurker grown huge. The ground opens under you."},
	"bellwound": {"base": "serpent", "name": "The Bell-Wound", "hp": 2400.0, "size": 5.0, "bite": 46.0, "radius": 2.2, "speed": 5.6,
		"text": "Wound about the drowned tower of the Kraken-Bell. It pulls boats down."},
	# 0.10: the forms of the far lands, each with one way to learn ("trait", see FoeTraits)
	"flicker": {"base": "wisp", "name": "Flicker", "hp": 55.0, "bite": 14.0, "trait": "phase", "tint": Color(0.75, 0.85, 1.0),
		"weak": {"blade": 1.6, "shot": 1.4}, "tough": {"bullet": 0.3, "fire": 0.0}, "text": "Here, then gone, then behind you. Keep turning. A blade finds it best."},
	"archivist_hand": {"base": "hollow", "name": "Archivist's Hand", "hp": 65.0, "speed": 4.4, "bite": 10.0, "trait": "thief", "tint": Color(0.55, 0.5, 0.35),
		"text": "It grabs at your rounds and runs. Slay it and you get them back."},
	"tunnel_unlit": {"base": "unlit_gun", "name": "Tunnel Unlit", "hp": 75.0, "trait": "burrow", "tint": Color(0.4, 0.33, 0.25),
		"text": "Goes into the ground and comes up at your back. Listen for the earth breaking."},
	"weed_eel": {"base": "serpent", "name": "Weed Eel", "hp": 120.0, "size": 1.0, "bite": 14.0, "slow": 4.0, "speed": 6.5, "radius": 0.6, "tint": Color(0.22, 0.32, 0.18),
		"text": "Long and thin, wound in kelp. It comes up under swimmers in the Kelp Forest and pulls them down."},
	"kelp_drowner": {"base": "drowned", "name": "Kelp Drowner", "hp": 95.0, "bite": 16.0, "slow": 5.0, "tint": Color(0.2, 0.35, 0.25),
		"text": "Wrapped in weed from the deep. Its grip holds you a long while. Burn it."},
	"rime_walker": {"base": "colossus", "name": "Rime Walker", "hp": 300.0, "bite": 34.0, "freeze": 1.5, "tint": Color(0.75, 0.88, 1.0),
		"weak": {"fire": 1.8, "blast": 1.4}, "tough": {"bullet": 0.7, "blade": 0.8}, "text": "A giant of the frost. Its blow freezes you where you stand. Fire undoes it."},
	"geyser_wight": {"base": "hollow", "name": "Geyser Wight", "hp": 80.0, "bite": 14.0, "trait": "vent", "tint": Color(0.85, 0.8, 0.7),
		"weak": {"shot": 1.3}, "tough": {"fire": 0.3}, "text": "Sleeps in hot ground and bursts up in scalding steam. Do not stand near the vents."},
	"raven_mask": {"base": "unlit_blade", "name": "Raven Mask", "hp": 160.0, "bite": 24.0, "trait": "ravens", "tint": Color(0.1, 0.1, 0.12),
		"text": "It calls ravens to your face, and strikes while you cannot see. Close in fast."},
	"canyon_strider": {"base": "rusher", "name": "Canyon Strider", "hp": 120.0, "speed": 8.5, "bite": 22.0, "trait": "leap", "size": 1.2, "tint": Color(0.7, 0.45, 0.3),
		"text": "Springs at you from far off. Step aside as it leaps."},
	"dust_choir": {"base": "spitter", "name": "Dust Choir", "hp": 90.0, "trait": "choir", "pack": 3, "tint": Color(0.8, 0.7, 0.5),
		"text": "Comes in threes. While it sings, the forms about it heal. Kill the singers first."},
	"glass_husk": {"base": "idol", "name": "Glass Husk", "hp": 260.0, "bite": 30.0, "trait": "split", "size": 1.4, "tint": Color(0.7, 0.9, 0.95),
		"weak": {"blunt": 1.8, "blast": 1.5}, "tough": {"shot": 0.6}, "text": "Cracks into two when it falls. A heavy blow breaks it best."},
	"grass_stalker": {"base": "rusher", "name": "Grass Stalker", "hp": 70.0, "bite": 18.0, "trait": "stealth", "tint": Color(0.55, 0.6, 0.3),
		"text": "You cannot see it in the grass until it is close. Watch the grass move."},
	"mound_guard": {"base": "knight", "name": "Mound Guard", "hp": 280.0, "trait": "pair", "pack": 2, "tint": Color(0.35, 0.3, 0.25),
		"weak": {"blunt": 1.5, "blast": 1.3}, "tough": {"blade": 0.6, "shot": 0.7}, "text": "They guard the old mounds in pairs, and strike harder side by side. Part them."},
	"herd_ghost": {"base": "brute", "name": "Herd Ghost", "hp": 400.0, "speed": 7.0, "bite": 34.0, "trait": "stampede", "pack": 4, "tint": Color(0.85, 0.85, 0.9),
		"tough": {"bullet": 0.45, "shot": 0.5, "blade": 0.7, "fire": 0.7, "blast": 0.7}, "text": "A stampede of the dead. Do not stand in its line. It fades after a while."},
	"tar_giant": {"base": "drowned", "name": "Tar Giant", "hp": 170.0, "bite": 24.0, "size": 1.45, "tint": Color(0.12, 0.1, 0.08),
		"text": "Something drowned long ago and grown in the tar. It clings."},
	# 0.12: the old tales of the themed isles. Hrafnsey keeps the north's dead; Kalaja the south's night things.
	"draugr": {"base": "hollow", "name": "Draugr", "hp": 190.0, "bite": 28.0, "size": 1.4, "speed": 3.6, "tint": Color(0.32, 0.4, 0.45),
		"weak": {"fire": 1.8, "blunt": 1.4}, "tough": {"bullet": 0.6, "blade": 0.8}, "text": "A dead man of the north who would not lie in his mound. Heavy and slow. Burn him."},
	"nykur": {"base": "rusher", "name": "Nykur", "hp": 95.0, "bite": 18.0, "size": 1.3, "speed": 7.8, "slow": 3.0, "tint": Color(0.62, 0.64, 0.66),
		"weak": {"bullet": 1.3}, "tough": {"shot": 0.8}, "text": "A grey horse by the water, its hooves turned backward. Its bite drags at your legs."},
	"shtriga": {"base": "deacon", "name": "Shtriga", "hp": 120.0, "bite": 20.0, "speed": 5.4, "drain": 1.6, "tint": Color(0.42, 0.3, 0.45),
		"weak": {"fire": 2.0, "blade": 1.3}, "tough": {"bullet": 0.8}, "text": "A night witch of the keep. She drinks from you, and each sip heals her. Fire undoes her."},
	"kulshedra": {"base": "elite", "name": "Kulshedra", "hp": 460.0, "bite": 34.0, "size": 2.4, "wings": true, "tint": Color(0.45, 0.18, 0.1),
		"weak": {"blast": 1.5, "bullet": 1.2}, "tough": {"fire": 0.1, "shot": 0.7}, "text": "The she-dragon of the south. She breathes fire in a fan. Get behind stone."},
	# 0.36: the Sunk Fen's own. The grabber waits under the black water; the light walks you to it.
	"mire_grabber": {"base": "drowned", "name": "Mire-Grabber", "hp": 110.0, "bite": 16.0, "size": 1.1, "speed": 3.2, "trait": "mire", "root": 1.4,
		"tint": Color(0.16, 0.2, 0.12), "weak": {"fire": 1.8, "blade": 1.2}, "tough": {"bullet": 0.8, "shot": 0.8},
		"text": "It lies under the black water of the fen and rises at your feet, and holds your legs fast. Do not stand still in the reeds. Burn it."},
	"bog_light": {"base": "wisp", "name": "Bog-Light", "hp": 50.0, "bite": 6.0, "burn": 1.0, "speed": 3.8, "trait": "lure",
		"tint": Color(0.55, 0.95, 0.55), "weak": {"shot": 1.6, "blade": 1.4}, "tough": {"fire": 0.0, "bullet": 0.7},
		"text": "A small cold light over the water. Look at it too long and your feet walk you toward it, into the deep places where the grabbers wait. Look away, or shoot it."},
	"mossback": {"base": "serpent", "name": "Old Mossback", "hp": 1500.0, "size": 3.4, "bite": 30.0, "radius": 1.5, "speed": 6.0, "slow": 3.0,
		"tint": Color(0.3, 0.42, 0.22), "text": "The old thing in the deep channel off the Sunk Fen, green with weed. It takes the hermit's eel-traps, and now and then a boat."},
	"drowned_captain": {"base": "drowned", "name": "The Drowned Captain", "hp": 520.0, "bite": 30.0, "size": 1.45, "speed": 3.4, "slow": 4.0,
		"tint": Color(0.42, 0.5, 0.55), "weak": {"fire": 1.6, "blunt": 1.3}, "tough": {"bullet": 0.7, "shot": 0.7},
		"text": "The captain of the Lamp-Mother, flagship of the Lamp Fleet. Sixty years at her wheel, steering for the Still Star, with the Fleet Log under his arm."},
	# 0.39: the Mouth's heralds, the three keepers of the ninth beacon it swallowed with the tower (WHeralds)
	"herald_frost": {"base": "warden", "name": "Ebbe the Bell-Keeper", "hp": 700.0, "bite": 34.0, "size": 1.35, "speed": 3.4,
		"tint": Color(0.78, 0.84, 0.9), "weak": {"fire": 1.4, "blunt": 1.2}, "tough": {"bullet": 0.75},
		"text": "The ninth beacon's bell-keeper, swallowed with the tower and sent back up by the Mouth to walk the Frostmark. He rings his hand-bell, and the shore's forms come."},
	"herald_sun": {"base": "deacon", "name": "Mother Saltire the Oil-Keeper", "hp": 620.0, "bite": 30.0, "size": 1.3, "speed": 4.4, "burn": 1.0,
		"tint": Color(0.9, 0.82, 0.62), "weak": {"blade": 1.3, "shot": 1.2}, "tough": {"fire": 0.3},
		"text": "The ninth beacon's oil-keeper, worn by the Mouth and sent out over the Sunward Reach. She pours oil that is not there, and the dust sings where it falls."},
	"herald_steppe": {"base": "knight", "name": "Ottilie the Lamp-Keeper", "hp": 660.0, "bite": 32.0, "size": 1.35, "speed": 3.8,
		"tint": Color(0.82, 0.86, 0.8), "weak": {"fire": 1.3, "blast": 1.3}, "tough": {"bullet": 0.8, "blade": 0.8},
		"text": "The ninth beacon's lamplighter, thirty years at its bowl, sent back up by the Mouth to walk the Pale Steppe putting lamps out."},
	# 0.52: the armoured forms. Each keeps doing the last thing it did, and what it did left it plated. Its plate
	# soaks shot and cuts until it breaks: piercing rounds (the second fire), the Sledge (the first), a blast or a
	# head shot open it. Met only far out in its own land, or on its own isle.
	"wagon_back": {"base": "spider", "name": "Wagon-Back", "hp": 150.0, "bite": 24.0, "size": 1.25, "speed": 5.2, "radius": 0.75, "plate": 160.0,
		"tint": Color(0.5, 0.24, 0.14), "weak": {"blast": 1.6, "blunt": 1.5, "fire": 1.3}, "tough": {"shot": 0.7},
		"text": "A caravan driver who crawled under the wagon when the night came, and still carries it. Red iron on its back turns shot and rounds. Get under the edge with a heavy blow, or a blast."},
	"salt_hauler": {"base": "brute", "name": "Salt-Crusted Hauler", "hp": 260.0, "bite": 36.0, "size": 1.75, "plate": 150.0,
		"tint": Color(0.92, 0.92, 0.88), "weak": {"blunt": 1.6, "blast": 1.4}, "tough": {"bullet": 0.75, "fire": 0.6},
		"text": "A salt carter, still dragging blocks from the pans. The salt has grown over it in a white crust a hand thick. Break the crust with a heavy blow, then cut."},
	"scalded": {"base": "deacon", "name": "Scalded Penitent", "hp": 150.0, "bite": 22.0, "size": 1.05, "speed": 4.2, "plate": 110.0, "burn": 2.0, "drain": 0.6,
		"tint": Color(0.78, 0.42, 0.36), "weak": {"blunt": 1.5, "blade": 1.2}, "tough": {"fire": 0.2, "bullet": 0.8},
		"text": "A cleric who came to Hrafnsey's springs to heal, and was in the water when it boiled. Its skin set hard as horn. Its touch scalds, and each scald mends it a little."},
	"stone_carrier": {"base": "idol", "name": "Stone-Carrier", "hp": 170.0, "bite": 30.0, "size": 1.3, "speed": 2.4, "plate": 130.0,
		"tint": Color(0.5, 0.52, 0.5), "weak": {"blunt": 1.6, "blast": 1.5}, "tough": {"shot": 0.5, "bullet": 0.7},
		"text": "One of the fen-folk who carried the graves uphill, a hand a year. It holds a gravestone before it like a shield. Go round the stone."},
	"muster_sergeant": {"base": "knight", "name": "Muster Sergeant", "hp": 230.0, "bite": 32.0, "size": 1.3, "speed": 3.6, "plate": 180.0,
		"tint": Color(0.82, 0.78, 0.66), "weak": {"blunt": 1.5, "blast": 1.4}, "tough": {"shot": 0.6, "blade": 0.8},
		"text": "Salt-kept bones in a warden's plate. It called Kalaja's Muster Roll every morning for sixty years, and it is calling it still. Piercing rounds or a heavy blow open the plate."},
	"unlit_stoker": {"base": "unlit_brute", "name": "Unlit Stoker", "hp": 220.0, "bite": 32.0, "size": 1.3, "plate": 200.0, "burn": 3.0,
		"tint": Color(0.3, 0.26, 0.24), "weak": {"blast": 1.5, "blunt": 1.2}, "tough": {"fire": 0.1, "shot": 0.7},
		"text": "One of the Unlit who went into Cogwright's furnace halls to bank the engines, in a Wright's furnace-plate against the heat. The fires would not go out. Its shovel is red-hot."},
	# 0.12: forms with scanned bodies of their own (see SCANS)
	"ash_weaver": {"base": "spider", "name": "Ash Weaver", "hp": 150.0, "bite": 26.0, "size": 1.0, "speed": 6.0, "radius": 0.8,
		"weak": {"fire": 1.8}, "tough": {"bullet": 0.8}, "text": "A spider the size of a cart. It climbs what you build. Fire still undoes it."},
	"harrow": {"base": "unseen", "name": "The Harrow", "hp": 170.0, "bite": 36.0, "size": 1.0, "radius": 0.5,
		"weak": {"fire": 1.4, "blade": 1.2}, "tough": {}, "text": "A man with a spider's legs on his back. It comes only when you look away."},
	"gaunt": {"base": "lurker", "name": "The Gaunt", "hp": 120.0, "bite": 28.0, "size": 1.0, "speed": 6.4, "radius": 0.45,
		"weak": {"shot": 1.3}, "tough": {"bullet": 0.8}, "text": "Thin as a rake and taller than a man. It waits under the ash and stands up at your feet."},
}

## What a form is made of, by the sound a hit makes on it: [sound, pitch]. Flesh when not named.
const MATTER := {
	"metal": ["hit_metal", 1.0], "glass": ["hit_metal", 1.7], "bone": ["chop", 1.45], "ghost": ["whoosh", 1.6], "shell": ["hit_flesh", 1.3],
	"iron": ["hit_metal", 0.8], "wood": ["chop", 0.8],   ## the shooting range's steel and wood
}
const MATTER_OF := {
	"idol": "metal", "saucer": "metal", "knight": "metal", "iron_idol": "metal", "mound_guard": "metal",
	"glass_crawler": "glass", "glass_husk": "glass",
	"saltbone": "bone", "rime_bones": "bone", "saltrifle": "bone", "draugr": "bone",
	"vigil": "ghost", "wisp": "ghost", "flicker": "ghost", "herd_ghost": "ghost",
	"spider": "shell", "bog_crawler": "shell", "ash_weaver": "shell", "swarm": "shell",
}


func matter() -> String:
	if plate > 0.0:
		return "metal"
	return str(MATTER_OF.get(variant, MATTER_OF.get(kind, "flesh")))


## Scanned bodies (CC-BY 4.0, see CREDITS): [model, height in metres, animation, pace the walk is made for (0: it stands),
## where the head is (up and forward, as parts of the height)]. The form keeps its base's ways; only the body is new.
const SCANS := {
	# The great ones' own bodies (CC-BY 4.0, see CREDITS.md), each with its own head (the Speeb heads once worn
	# on their necks read as stuck on):
	# [file, height at size 1, walking clip, walking pace, head (height, forward) as parts of its height,
	#  {bone: the head bone the face rides, shrink: its own head hidden, own_head: its own head kept and no Speeb's
	#  head worn (the head bone still marks where a head shot lands), idle: standing clip, tint, turn}]
	# (sculpt: drawn in code, SculptForm's kind, in place of the file, which stays for forms=old)
	"boss_ash": ["res://assets/models/foes/magma_hound/magma_hound.glb", 1.15, "Walk", 1.6, Vector2(0.8, 0.45),
		{"bone": "head_0137", "own_head": true, "idle": "Idle", "head_k": 0.55, "head_off": Vector3(0, 0.05, 0.08), "bone_bounds": true,
		"sculpt": "gmatron", "sculpt_tall": 1.45}],
	"boss_dunes": ["res://assets/models/foes/sandworm/sandworm.glb", 6.0, "Sandworm|SandwormWiggle", 0.0, Vector2(0.95, 0.2),
		{"own_head": true, "bone": "Bone.010_010", "idle": "Sandworm|SandwormIdle", "head_k": 0.7, "tint": Color(0.85, 0.72, 0.52), "bone_bounds": true, "by_long": true, "turn": PI / 2,
		"sculpt": "gchoir", "sculpt_own": true}],
	"boss_basalt": ["res://assets/models/foes/golem/golem.glb", 1.3, "Walk", 1.2, Vector2(0.9, 0.1),
		{"own_head": true, "bone": "Head_0", "idle": "Idle", "head_k": 0.6, "tint": Color(0.42, 0.4, 0.42), "bone_bounds": true,
		"feet": ["Leglow.l_6", "Leglow.r_5"], "sculpt": "gbasalt", "sculpt_tall": 2.1, "sculpt_own": true}],
	# (the Long Watcher's clip is a walk; its feet are named for Stride, as its bones' names do not say so. The Tar
	# Mother's clip only breathes on her rock: her eight legs step by a LegStepper)
	"boss_forest": ["res://assets/models/foes/criatura/criatura.glb", 2.0, "", 1.5, Vector2(0.62, 1.05), {"own_head": true, "head_k": 0.5, "bone_bounds": true, "lift": -0.36, "turn": PI,
		"feet": ["joint5_05", "joint5_08", "joint31_032", "joint31_035"], "feet_ahead": Vector3(0, 0, -1),
		"sculpt": "gwatch", "sculpt_tall": 2.6, "sculpt_own": true}],
	"boss_marsh": ["res://assets/models/foes/widow/widow.glb", 1.4, "", 2.0, Vector2(0.55, 0.42),
		{"own_head": true, "head_k": 0.75, "tint": Color(0.16, 0.13, 0.12), "bone_bounds": true, "only_skinned": true, "legs": 8,
		"sculpt": "gtar", "sculpt_own": true}],
	# (lift, in metres for each of its size: its one clip holds the Watcher's feet well up off its rest's floor, measured)
	# The far great ones wear the near ones' bodies, changed: glass, ice, red bone and old white bone
	"boss_quiet": ["res://assets/models/foes/criatura/criatura.glb", 2.4, "", 1.5, Vector2(0.62, 1.05), {"own_head": true, "head_k": 0.5, "bone_bounds": true, "lift": -0.48, "turn": PI, "tint": Color(0.75, 0.85, 0.95),
		"feet": ["joint5_05", "joint5_08", "joint31_032", "joint31_035"], "feet_ahead": Vector3(0, 0, -1)}],
	"boss_frost": ["res://assets/models/foes/golem/golem.glb", 1.3, "Walk", 1.2, Vector2(0.9, 0.1),
		{"own_head": true, "bone": "Head_0", "idle": "Idle", "head_k": 0.6, "tint": Color(0.72, 0.84, 0.95), "bone_bounds": true,
		"feet": ["Leglow.l_6", "Leglow.r_5"]}],
	"boss_sun": ["res://assets/models/foes/sandworm/sandworm.glb", 6.0, "Sandworm|SandwormWiggle", 0.0, Vector2(0.95, 0.2),
		{"own_head": true, "bone": "Bone.010_010", "idle": "Sandworm|SandwormIdle", "head_k": 0.7, "tint": Color(0.75, 0.38, 0.25), "bone_bounds": true, "by_long": true, "turn": PI / 2}],
	"boss_steppe": ["res://assets/models/foes/magma_hound/magma_hound.glb", 1.15, "Walk", 1.6, Vector2(0.8, 0.45),
		{"bone": "head_0137", "own_head": true, "idle": "Idle", "head_k": 0.55, "head_off": Vector3(0, 0.05, 0.08), "tint": Color(0.88, 0.86, 0.8), "bone_bounds": true}],
	# The Voice Below (the ninth vigil): the great worm's body again, black as the Mouth, risen out of it
	"boss_mouth": ["res://assets/models/foes/sandworm/sandworm.glb", 6.0, "Sandworm|SandwormWiggle", 0.0, Vector2(0.95, 0.2),
		{"own_head": true, "bone": "Bone.010_010", "idle": "Sandworm|SandwormIdle", "head_k": 0.7, "tint": Color(0.16, 0.15, 0.19), "bone_bounds": true, "by_long": true, "turn": PI / 2}],
}
static var _scan_bounds := {}


const KINDS := {
	"rusher": {"name": "Ash Stalker", "hp": 90.0, "size": 1.0, "speed": 5.6, "bite": 18.0, "radius": 0.45, "body": "cat",
		"weak": {"blade": 1.3}, "tough": {}, "text": "Circles at the edge of a spring and waits. It comes when you reload or look away."},
	"spitter": {"name": "Bile Choir", "hp": 55.0, "size": 0.85, "speed": 3.2, "bite": 0.0, "radius": 0.4,
		"weak": {"bullet": 1.4}, "tough": {"shot": 0.7}, "text": "Keeps its distance and lobs bile that burns where it lands. Keep moving, and pick it off."},
	"idol": {"name": "Gilt Idol", "hp": 90.0, "size": 1.25, "speed": 2.6, "bite": 26.0, "radius": 0.55, "body": "cat",
		"weak": {"blast": 1.6, "blade": 1.4}, "tough": {"shot": 0.6}, "text": "Its golden face turns shot. Strike from the side, or with a blade or a blast."},
	"swarm": {"name": "Cinder Mote", "hp": 18.0, "size": 0.5, "speed": 7.0, "bite": 7.0, "radius": 0.25,
		"weak": {"shot": 1.5, "fire": 2.0}, "tough": {}, "text": "Small, quick and many, and each bursts into embers when it dies. Clear them before they reach you."},
	"elite": {"name": "Ash Lion", "hp": 320.0, "size": 2.0, "speed": 4.0, "bite": 30.0, "radius": 0.9, "body": "cat",
		"weak": {"blast": 1.5}, "tough": {"shot": 0.75, "fire": 0.7}, "text": "Great and slow to fall. It spits fire in a fan."},
	"saucer": {"name": "Watching Disc", "hp": 150.0, "size": 1.0, "speed": 4.5, "bite": 0.0, "radius": 1.6,
		"weak": {"bullet": 1.3, "blast": 1.3}, "tough": {"fire": 0.5}, "text": "Hangs above and lets down its brood."},
	"mite": {"name": "Mite", "hp": 9.0, "size": 0.42, "speed": 7.6, "bite": 5.0, "radius": 0.22,
		"weak": {"shot": 1.5}, "tough": {}, "text": "Let down by the discs."},
	"spider": {"name": "Tar Crawler", "hp": 66.0, "size": 0.8, "speed": 6.4, "bite": 14.0, "radius": 0.55,
		"weak": {"fire": 2.0}, "tough": {"bullet": 0.8}, "text": "Spits tar that holds your feet, then springs. Climbs what you build. Fire undoes it."},
	"unseen": {"name": "The Unseen", "hp": 140.0, "size": 1.3, "speed": 5.0, "bite": 34.0, "radius": 0.6,
		"weak": {"fire": 1.5}, "tough": {}, "text": "Moves only when not watched. Keep your eyes on it."},
	"brute": {"name": "Bone Hauler", "hp": 210.0, "size": 1.6, "speed": 2.8, "bite": 32.0, "radius": 0.8, "body": "cat",
		"weak": {"blade": 1.5, "blast": 1.3}, "tough": {"shot": 0.6, "bullet": 0.8}, "text": "Slow, until it charges. Step aside and cut at it."},
	"howler": {"name": "Howler", "hp": 105.0, "size": 1.1, "speed": 4.6, "bite": 14.0, "radius": 0.5, "body": "cat",
		"weak": {"bullet": 1.5}, "tough": {"fire": 0.6}, "text": "Stands back and screams. The cry hurts and drives the others on. Badly hurt, it runs and calls the waste down on you: finish it."},
	"bloater": {"name": "Ember Sack", "hp": 30.0, "size": 1.15, "speed": 2.4, "bite": 0.0, "radius": 0.55,
		"weak": {"bullet": 1.5}, "tough": {"blade": 0.5}, "text": "Bursts into fire when it reaches you, or when it dies. Shoot it far off."},
	"lurker": {"name": "Dune Lurker", "hp": 80.0, "size": 1.0, "speed": 6.0, "bite": 24.0, "radius": 0.5, "body": "cat",
		"weak": {"shot": 1.4}, "tough": {"bullet": 0.7}, "text": "Swims under the sand and rises at your feet."},
	# Not lesser forms: men and the dead, with bodies of their own (see FoeBody)
	"unlit_gun": {"name": "Unlit Gunman", "hp": 60.0, "size": 1.0, "speed": 4.2, "bite": 9.0, "radius": 0.45, "body": "model", "role": "gun", "head_y": 0.62, "plate": 30.0, "gun": "carbine",
		"weak": {"bullet": 1.2, "blade": 1.3}, "tough": {}, "text": "One of those who put out the beacons. Keeps its distance and shoots. Close in, or out-shoot it."},
	"unlit_blade": {"name": "Unlit Blade", "hp": 85.0, "size": 1.0, "speed": 5.0, "bite": 20.0, "radius": 0.45, "body": "model", "role": "melee", "head_y": 0.65, "plate": 50.0,
		"weak": {"blast": 1.4}, "tough": {}, "text": "Guards against shots from the front. Strike when it swings, or turn its blade with your own guard."},
	"unlit_brute": {"name": "Unlit Breaker", "hp": 200.0, "size": 1.3, "speed": 3.4, "bite": 34.0, "radius": 0.6, "body": "model", "role": "melee", "head_y": 0.95, "plate": 120.0,
		"weak": {"blade": 1.3}, "tough": {"shot": 0.8}, "text": "A great maul, a slow swing, and thick plate. Step out of the swing, then strike."},
	"hollow": {"name": "The Hollowed", "hp": 55.0, "size": 1.0, "speed": 2.4, "bite": 15.0, "radius": 0.45, "body": "model", "role": "melee", "head_y": 0.7,
		"weak": {"fire": 1.8, "shot": 1.2}, "tough": {}, "text": "Pilgrims the night took. Slow, and never alone."},
	"saltbone": {"name": "Salt-Bones", "hp": 40.0, "size": 0.9, "speed": 6.0, "bite": 13.0, "radius": 0.4, "body": "model", "role": "melee", "head_y": 0.62,
		"weak": {"blade": 1.6, "blast": 1.5, "shot": 1.3}, "tough": {"bullet": 0.6}, "text": "Bones the salt kept. Quick, and bullets slip through them. Use shot or the blade."},
	"vigil": {"name": "Lost Vigil", "hp": 70.0, "size": 1.0, "speed": 3.4, "bite": 12.0, "radius": 0.5, "body": "model", "role": "float", "head_y": 0.5,
		"weak": {"fire": 1.6, "blade": 1.6}, "tough": {"bullet": 0.3, "shot": 0.4}, "text": "A beacon-keeper who never left the dark. It drifts through, and steals warmth. Rounds pass through it: use fire or a blade."},
	"warden": {"name": "Gravewarden", "hp": 260.0, "size": 1.4, "speed": 3.0, "bite": 30.0, "radius": 0.7, "body": "model", "role": "melee", "head_y": 1.1,
		"weak": {"fire": 1.4}, "tough": {"bullet": 0.8}, "text": "It keeps the Hollowed. Where it walks, more of them rise."},
	# 0.7: more of the waste's foes. Each has one thing to learn about it.
	"unlit_mark": {"name": "Unlit Marksman", "hp": 55.0, "size": 1.0, "speed": 3.8, "bite": 24.0, "radius": 0.45, "body": "model", "role": "gun", "head_y": 0.62,
		"sight": 220.0, "keep": 90.0, "burst": 1, "aim": 1.4, "mag": 5, "aimed": 0.55,
		"weak": {"bullet": 1.2, "blade": 1.5}, "tough": {}, "text": "Shoots from far off, one careful shot at a time. Watch for the glint, then move."},
	"unlit_flame": {"name": "Unlit Firebrand", "hp": 75.0, "size": 1.0, "speed": 5.2, "bite": 14.0, "radius": 0.45, "body": "model", "role": "melee", "head_y": 0.65,
		"burn": 4.0, "weak": {"shot": 1.3}, "tough": {"fire": 0.2}, "text": "Its blade is lit. A cut sets you burning for a while."},
	"deacon": {"name": "Pale Deacon", "hp": 110.0, "size": 1.0, "speed": 4.6, "bite": 18.0, "radius": 0.45, "body": "model", "role": "melee", "head_y": 0.7,
		"drain": 1.0, "weak": {"fire": 1.8, "blade": 1.3}, "tough": {"bullet": 0.8}, "text": "It walks only by night, and every wound it gives closes its own."},
	"drowned": {"name": "Tar-Drowned", "hp": 70.0, "size": 1.0, "speed": 2.8, "bite": 12.0, "radius": 0.45, "body": "model", "role": "melee", "head_y": 0.7,
		"slow": 3.0, "weak": {"fire": 2.0}, "tough": {"bullet": 0.8, "shot": 0.8}, "text": "Risen from the marsh, still dripping. Its grip leaves tar on your legs and slows you."},
	"colossus": {"name": "Hollow Colossus", "hp": 480.0, "size": 1.8, "speed": 2.2, "bite": 42.0, "radius": 0.9, "body": "model", "role": "melee", "head_y": 1.6,
		"weak": {"blast": 1.6, "fire": 1.3}, "tough": {"bullet": 0.7, "blade": 0.8}, "text": "Many Hollowed, grown into one. Slow, and each blow lands like a falling wall. Keep away."},
	"wisp": {"name": "Ember Wisp", "hp": 45.0, "size": 0.9, "speed": 4.6, "bite": 8.0, "radius": 0.45, "body": "model", "role": "float", "head_y": 0.45,
		"burn": 3.0, "weak": {"shot": 1.6, "blade": 1.4}, "tough": {"fire": 0.0, "bullet": 0.7}, "text": "A live coal with a will. It drifts close and sets you burning."},
	"serpent": {"name": "Grey Wyrm", "hp": 420.0, "size": 2.2, "speed": 7.0, "bite": 26.0, "radius": 1.0,
		"weak": {"blast": 1.5, "bullet": 1.2}, "tough": {"fire": 0.3}, "text": "It lives under the Grey Sea and follows boats that stray far from land. Shoot it as it rises."},
	"lampeater": {"name": "Lamp-Eater", "hp": 1300.0, "size": 4.2, "speed": 5.2, "bite": 42.0, "radius": 1.8,
		"weak": {"blast": 1.4, "fire": 1.3}, "tough": {"shot": 0.6}, "text": "A huge pale thing of the deep sea. It rises under any boat that carries a lit lamp at night. Sail dark, and it does not come."},
	"knight": {"name": "Ashen Knight", "hp": 240.0, "size": 1.4, "speed": 3.2, "bite": 30.0, "radius": 0.7, "body": "model", "role": "melee", "head_y": 1.1, "plate": 160.0,
		"weak": {"blast": 1.3}, "tough": {"shot": 0.7}, "text": "Old iron, filled with ash. Its plate turns most things; piercing rounds or a blast will open it."},
	# The man in the coat: met alone, rarely, by those who roam the open waste at night. He speaks in riddles,
	# and draws a shotgun on anyone who comes too close. Leave him be, and he goes his way.
	"stranger": {"name": "The Man in the Coat", "hp": 240.0, "size": 1.0, "speed": 4.6, "bite": 5.4, "radius": 0.45, "body": "model", "role": "gun", "head_y": 0.68,
		"sight": 24.0, "burst": 1, "aim": 0.55, "mag": 2, "pellets": 9, "keep": 7.0, "gun": "hand_cannon",
		"weak": {"blade": 1.2}, "tough": {}, "text": "He walks the waste at night and speaks in riddles. Keep your distance, and he lets you go."},
	"saltrifle": {"name": "Salt Rifleman", "hp": 45.0, "size": 0.9, "speed": 4.4, "bite": 11.0, "radius": 0.4, "body": "model", "role": "gun", "head_y": 0.62,
		"weak": {"blade": 1.6, "blast": 1.5, "shot": 1.3}, "tough": {"bullet": 0.6}, "text": "A soldier the salt kept, still holding its rifle. Bullets slip through; use shot."},
	# The Hearthless (bible, Peoples and factions): folk who could not keep a town's law, out on the road between the
	# towns. Guns from before the fall, badly kept ("jam": the share of pulls that jam), patched vests of old-world
	# weave and helmets taken from the dead (FoeArmour: "vest", "helmet", in points of weave). One or two to a band
	# carry a knife or a spear, hang back, and rush in once the shooters are down (FoeTactics.hold_back).
	"hl_rifle": {"name": "Hearthless Rifleman", "hp": 65.0, "size": 1.0, "speed": 4.3, "bite": 12.0, "radius": 0.45, "body": "model", "role": "gun", "head_y": 0.62,
		"gun": "carbine", "burst": 2, "mag": 10, "aim": 0.9, "keep": 40.0, "sight": 100.0, "jam": 0.05, "vest": 60.0, "helmet": 40.0,
		"weak": {"blade": 1.2}, "tough": {}, "text": "Cast out of a town, and living off the road. A weave vest stops pistol rounds: aim for the belly, the neck or the legs, or use a rifle."},
	"hl_pistol": {"name": "Hearthless Gunman", "hp": 60.0, "size": 1.0, "speed": 4.6, "bite": 8.0, "radius": 0.45, "body": "model", "role": "gun", "head_y": 0.62,
		"gun": "pistol", "burst": 3, "mag": 8, "aim": 0.6, "keep": 22.0, "sight": 55.0, "jam": 0.07, "vest": 50.0,
		"weak": {"blade": 1.2}, "tough": {}, "text": "An old pistol and a patched vest. The vest stops pistol rounds, but not under the arms, and not below the ribs."},
	"hl_shot": {"name": "Hearthless Shotgunner", "hp": 70.0, "size": 1.05, "speed": 4.4, "bite": 4.0, "radius": 0.47, "body": "model", "role": "gun", "head_y": 0.64,
		"gun": "shotgun", "pellets": 9, "burst": 1, "mag": 2, "aim": 0.7, "keep": 9.0, "sight": 24.0, "jam": 0.06, "vest": 60.0, "helmet": 40.0,
		"weak": {"blade": 1.2}, "tough": {}, "text": "Comes close with a sawn-off. A helmet and a vest, but the face is bare. Keep your distance and shoot low."},
	"hl_bow": {"name": "Hearthless Bowman", "hp": 58.0, "size": 0.95, "speed": 4.5, "bite": 20.0, "radius": 0.43, "body": "model", "role": "gun", "head_y": 0.6,
		"bow": true, "burst": 1, "mag": 99, "aim": 1.1, "keep": 35.0, "sight": 75.0, "vest": 50.0,
		"weak": {"blade": 1.2}, "tough": {}, "text": "His gun failed long ago; he carries a bow. It makes no sound: watch for the arrow's arc, and keep moving."},
	"hl_knife": {"name": "Hearthless Knifeman", "hp": 55.0, "size": 0.95, "speed": 5.8, "bite": 16.0, "radius": 0.42, "body": "model", "role": "melee", "head_y": 0.6,
		"weak": {"bullet": 1.1}, "tough": {}, "text": "Hangs back while the others shoot. When they are down, he comes at you all at once."},
	"hl_spear": {"name": "Hearthless Spearman", "hp": 60.0, "size": 1.0, "speed": 5.4, "bite": 18.0, "radius": 0.45, "body": "model", "role": "melee", "head_y": 0.62,
		"throw": 28.0, "weak": {"bullet": 1.1}, "tough": {}, "text": "Hangs back with his spear, then throws it as he rushes in. Step aside when his arm goes back."},
}

## The Hearthless kinds (their looks, and their voices, are a person's).
const HEARTHLESS := ["hl_rifle", "hl_pistol", "hl_shot", "hl_bow", "hl_knife", "hl_spear"]

## Whether it is a person: one of the Unlit or the Hearthless (they cry out, and say where they are hurt, as people).
func human() -> bool:
	return kind.begins_with("unlit") or kind.begins_with("hl_")
## Its nerves stopped (a brain hit): it dies as it stands and drops limp at once (Limp). Whoever
## strikes the killing blow sets it before die(); a puppet is told it with its death (Net.foe_died).
var cns_drop := false
var _limp: Limp             ## its body gone limp, knocked out or dead
var _fainted := false       ## knocked out: down, and alive (faint_pose)
var _wound := Vector4.ZERO  ## how it carries its wounds (wound_pose)
var _run_on := 0.0          ## the Ash Stalker's legs, going on without it: seconds left
var _run_v := Vector3.ZERO
var _scan_walked := 0.0
var _grow_tw: Tween
var _wound_tw: Tween
## What is inside it, and its wounds (Anatomy). Only the host reckons them; a puppet is told how it stands
## (_told: how it carries itself, whether it is down, how fast it bleeds and what colour).
var body: Anatomy.Body
var _told := []
var _carry := [0.0, 0.0, 0.0, 0.0]   ## leg, back, arm, weak (wound_pose), as it is now
var _pace_k := 1.0
var _down_t := 0.0
var _drip := 0.0
var _pooled := false
## The ways the shots now being dealt go through what they strike: foe or beast -> [[where in, which way, how deep in
## flesh it can go, its share of the harm], ...]. Set beside harm_kind; a blow without one has no way to follow.
static var harm_ways := {}
## The kind of harm now being dealt. Set by whatever deals it, just before it does.
static var harm_kind := ""
static var harm_head := false    ## the blow is a head shot: it goes over any plate
## Every form has a quarter more health since rounds keep their real energy at range (0.45): gunfire at
## middle range hits harder than it did. Blades, blasts and fire are a quarter harder too, so only guns change.
const HP_K := 1.25
static var harm_pierce := 1.0    ## the load's bite on plate: above 1 goes through, below 1 is stopped more
static var harm_heavy := false   ## the blow is a heavy, wound-up one: it breaks a foe's footing twice as fast
static var harm_arm := ""        ## the arm the blow came from, where it matters (the far arms)
static var harm_by := -1         ## the pilgrim (peer id) the blow came from, when a friend's blow is handed on; else this machine's

## Poise: how much a foe can take before its footing breaks. Every blow wears it (blades more, heavy and
## blunt blows twice as much, a close shotgun blast a little more); left alone two seconds it comes back.
## Broken, the foe reels a moment and takes more harm: so a big foe is opened by heavy blows and teamwork,
## not by a stream of small ones.
const POISE_FRAC := 0.4
const POISE_FRAC_HEAVY := 0.6
const POISE_BACK := 2.0
const BROKEN_SECS := 1.5
const BROKEN_HARM := 1.3
var poise := -1.0
var _poise_t := 0.0
var _broken := 0.0
static var _smoke: Texture2D
static var _blot: Texture2D
static var blood_shown := 0   ## for the tests

## What each kind bleeds: the ash forms run dark, the gilded ones shed gold, the discs only spark.
const BLOOD := {
	"idol": Color(0.85, 0.65, 0.2), "saucer": Color(0.9, 0.85, 0.6), "mite": Color(0.9, 0.85, 0.6),
	"swarm": Color(0.95, 0.45, 0.1), "bloater": Color(0.95, 0.45, 0.1), "spider": Color(0.08, 0.06, 0.05),
	"unseen": Color(0.1, 0.1, 0.12), "spitter": Color(0.45, 0.5, 0.12),
}


## A puff of smoke (Kenney Particle Pack, CC0); a soft round dot if the picture is missing.
## Smoke and dust fade away as the eye comes into them, and take the light of the hour, so standing in a
## plume never fills the view with a lit sheet.
## It hands back a new material (world/soft_puff.gdshader) with m's picture and colour: use that one, not m.
## The engine's own soft edge (proximity_fade) must not be used: see the shader for why.
static func soften(m: BaseMaterial3D, near := 0.4, clear := 2.5) -> ShaderMaterial:
	var p := ShaderMaterial.new()
	p.shader = preload("res://world/soft_puff.gdshader")
	p.set_shader_parameter("albedo", m.albedo_color)
	p.set_shader_parameter("puff", m.albedo_texture)
	p.set_shader_parameter("own_color", m.vertex_color_use_as_albedo)
	p.set_shader_parameter("near", near)
	p.set_shader_parameter("clear", clear)
	return p


static func smoke_tex() -> Texture2D:
	if _smoke == null and ResourceLoader.exists("res://assets/textures/particles/smoke_a.png"):
		_smoke = load("res://assets/textures/particles/smoke_a.png")
	if _smoke == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
				img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 2))
		_smoke = ImageTexture.create_from_image(img)
	return _smoke


## The great ones of the waste, one to a land, each in its lair. Each wears the body of a lesser kind
## ("base") grown vast, and has ways of its own: slam (the ground breaks around it), brood (it brings
## forth lesser forms), volley (a fan of bolts), blink (watched too long, it is suddenly elsewhere).
## (0.52) "hp_k" in a line below gives that great one more health than its "hp" (danger tier and fellowship size
## still apply on top). None has one yet: the prayer, which undid a great one outright, was why they fell so fast.
const BOSSES := {
	"boss_ash": {"name": "The Cinder Matron", "base": "elite", "hp": 2400.0, "size": 3.2, "speed": 3.2, "bite": 40.0, "radius": 1.6, "grow": 1.0, "ways": ["slam", "brood", "charge"], "brood": "swarm", "land": "ash", "weak": {"blast": 1.5}, "tough": {"fire": 0.2}, "shell": {"on": ["high"], "gap": ["low"], "k": 0.3, "gap_k": 1.3}, "text": "Her back is a crust of cinder that turns rounds. Her belly glows through it: get low and shoot under her, or crack her with a blast. Fire feeds her."},
	"boss_dunes": {"name": "The Sand Choir", "base": "spitter", "hp": 1700.0, "size": 2.6, "speed": 4.0, "bite": 0.0, "radius": 1.3, "grow": 1.0, "ways": ["volley", "brood", "rain"], "brood": "spider", "land": "dunes", "weak": {"blast": 1.3}, "tough": {"fire": 0.5}, "shell": {"on": ["body"], "gap": ["head"], "k": 0.3, "gap_k": 1.5}, "text": "Its rings are sand-scoured plate. Its mouth is open while it sings: shoot into it."},
	"boss_salt": {"name": "The White Disc", "base": "saucer", "hp": 2000.0, "size": 1.0, "speed": 4.0, "bite": 0.0, "radius": 3.2, "grow": 2.0, "ways": ["volley", "rain", "charge"], "land": "salt", "weak": {"bullet": 1.25}, "tough": {"shot": 0.5}, "text": "It keeps high and far. Buckshot scatters before it reaches; a rifle's round does not."},
	"boss_forest": {"name": "The Long Watcher", "base": "unseen", "hp": 1600.0, "size": 1.3, "speed": 5.5, "bite": 50.0, "radius": 1.1, "grow": 1.9, "ways": ["blink", "charge"], "land": "forest", "weak": {"shot": 1.4, "blade": 1.3}, "tough": {"bullet": 0.75}, "text": "Thin, and hard to hit from far off. When it is suddenly behind you, it is close: a shotgun or a blade."},
	"boss_basalt": {"name": "The Basalt Idol", "base": "idol", "hp": 2600.0, "size": 3.0, "speed": 2.2, "bite": 45.0, "radius": 1.5, "grow": 1.0, "ways": ["slam", "volley", "charge"], "land": "basalt", "weak": {"blunt": 1.7, "blast": 1.6}, "tough": {"fire": 0.3}, "shell": {"on": ["thick"], "gap": ["thin"], "k": 0.25, "gap_k": 1.2}, "text": "Stone over all its bulk. Its joints are not: shoot the limbs where they bend, or break the stone with heavy blows and blasts."},
	"boss_marsh": {"name": "The Tar Mother", "base": "spider", "hp": 1800.0, "size": 0.8, "speed": 6.0, "bite": 35.0, "radius": 1.3, "grow": 2.6, "ways": ["brood", "rain", "charge"], "brood": "spider", "land": "marsh", "weak": {"fire": 2.0, "blast": 1.3}, "tough": {"bullet": 0.6, "shot": 0.8}, "text": "Rounds sink into her tar and stop. Tar burns."},
	# The great ones of the far sea and the Far Shores (0.16): land is the isle they keep
	"boss_quiet": {"name": "The Archivist", "base": "unseen", "hp": 2600.0, "size": 1.5, "speed": 5.0, "bite": 46.0, "radius": 1.2, "grow": 2.1, "ways": ["line", "volley", "ambush"], "land": "quiet", "weak": {"shot": 1.5, "blunt": 1.4}, "tough": {"bullet": 0.7}, "text": "A single round passes through glass and does little. A spread of shot, or a heavy blow, shatters it."},
	"boss_domes": {"name": "The Lantern-Breaker", "base": "unlit_brute", "hp": 2800.0, "size": 1.7, "speed": 4.2, "bite": 48.0, "radius": 1.1, "grow": 1.0, "ways": ["charge", "brood", "volley"], "brood": "tunnel_unlit", "land": "domes", "plate": 900.0, "weak": {"blade": 1.2}, "tough": {"shot": 0.8}, "text": "Oilskins over iron. Shoot over the plate at his head, or wear the plate away with piercing rounds and heavy blows."},
	"boss_frost": {"name": "The Glacier Mother", "base": "idol", "hp": 3400.0, "size": 3.4, "speed": 2.0, "bite": 52.0, "radius": 1.7, "grow": 1.0, "ways": ["slam", "quake", "rain"], "land": "frost", "weak": {"fire": 1.8, "blast": 1.4, "blunt": 1.4}, "shell": {"on": ["thick"], "gap": ["thin"], "k": 0.25, "gap_k": 1.2}, "text": "Ice over all its bulk; its joints are bare. Fire melts it, and heavy blows crack it."},
	"boss_sun": {"name": "The Dry River", "base": "spitter", "hp": 2900.0, "size": 2.8, "speed": 4.2, "bite": 0.0, "radius": 1.4, "grow": 1.0, "ways": ["volley", "rain", "brood"], "brood": "canyon_strider", "land": "sun", "weak": {"blast": 1.5}, "tough": {"fire": 0.25}, "shell": {"on": ["body"], "gap": ["head"], "k": 0.3, "gap_k": 1.5}, "text": "Sun-baked plate down all its length. Shoot into its mouth, or blast it. It does not burn."},
	"boss_steppe": {"name": "The Spine-King", "base": "elite", "hp": 3200.0, "size": 3.4, "speed": 3.6, "bite": 50.0, "radius": 1.7, "grow": 1.0, "ways": ["charge", "slam", "brood"], "brood": "grass_stalker", "land": "steppe", "weak": {"shot": 1.3}, "shell": {"on": ["high"], "gap": ["low"], "k": 0.3, "gap_k": 1.3}, "text": "Spines of bone along its back turn rounds. Its belly is soft, and it charges close: meet it with a shotgun."},
	# The ninth vigil's: what the Mouth sends up to put out the last fire (see WMouth). It pours itself over the
	# bowl ("smother"), calls up the fouled, and is held to the lip it rose from
	"boss_mouth": {"name": "The Voice Below", "base": "spitter", "hp": 3600.0, "size": 3.4, "speed": 3.4, "bite": 0.0, "radius": 1.7, "grow": 1.0, "ways": ["smother", "volley", "rain", "brood", "line", "quake"], "brood": ["drowned", "kelp_drowner", "drowned"], "land": "mouth", "weak": {"blast": 1.3, "fire": 1.3}, "tough": {"shot": 0.7}, "shell": {"on": ["body"], "gap": ["head"], "k": 0.35, "gap_k": 1.4}, "text": "Black plate the length of it. Its mouth is the way in. Blasts and fire bite."},
}
const IDOL_CODES := ["goldspeeb", "marblespeeb", "jadespeeb", "obsidianspeeb", "fossilspeeb"]

var code := ""
var kind := "rusher"
var hp := 40.0
var level: Level
var head: LesserHead
var _legs: Array = []
var _leap_cd := 2.0
var _wing := 0.0         ## a winged one in flight: seconds of glide left
var _wing_cd := 6.0      ## before it may take wing again
var _air_t := 0.0        ## seconds off the ground (its flying clip shows after a moment)
var spec: Dictionary
var variant := ""      ## a kin of the base form, if it is one (see VARIANTS)
var _sk := ""          ## its own scanned body, if it has one (see SCANS): a great one's, or its kin's
var _attack_cd := 1.0
var _flash := 0.0
var _alive := true
var _t := 0.0
var _knock := Vector3.ZERO
var _knock_on := Vector3.ZERO   ## the push already in the velocity, so it is added once and not every frame
var _shot_slow := 0.0            ## a heavy form under fire slows for a moment, and keeps coming
var _strafe := 1.0
var _disc: Node3D
var _beam: MeshInstance3D
var _mites: Array = []
var _cry_cd := 0.0
var boss := ""        ## the great one this is, or "" for a lesser form
var max_hp := 1.0
var hp_frac := 1.0    ## for puppets, as the host tells it
var _pat_i := 0          ## which step of its pattern a great one is on
var _combo: Array = []   ## the ways of the step now under way, one after another
var _gap := 3.0          ## the breath between steps: the time to strike back
var _reach_wait := 0.0
var _busy := 0.0      ## a great one winding up a way: it does nothing else meanwhile
var _charge_t := 0.0  ## running down a line
var _charge_dir := Vector3.ZERO
var _charge_hit := {}
var plate := 0.0      ## iron on the body: it soaks shots and cuts until it breaks
var vest := 0.0       ## a vest of old-world weave over the chest and back (FoeArmour): points left before it gives
var helmet := 0.0     ## a helmet taken from the dead (FoeArmour): the crown, sides and back of the head
var _spent := 0.0     ## worn out after a charge or a slam: it stands still and takes more harm
var _wroth := false   ## past half its life: quicker in all its ways
var _last := false    ## (a great one with a third loop) under a quarter of its life: its last loop
var _smother := 0.0   ## the Voice Below pouring itself over the bowl: seconds until it lands
var _smother_hp := 0.0
var _brood: Array = []
var _watched_t := 0.0
var _bar: MeshInstance3D
var _bar_sent := Vector2(-1.0, -1.0)   ## the bar's shown and frac last sent to the renderer
var _bar_t := 0.0
static var _bar_mat: ShaderMaterial
var _shimmer: ShaderMaterial
var _seen := 0.08
var _watched := false
var _breath_cd := 0.0
# In a fellowship the host runs every form; the others see puppets that follow what the host tells them
var net_id := 0
var _wind := 0.0          ## a bite gathering: seconds until it lands. Step out of reach and it misses
var _wind_total := 0.0
var _stagger := 0.0       ## reeling from heavy harm: it neither moves on you nor bites
## What a foe of the waste has in mind: "calm" (keeps to its place), "search" (goes to look where
## something was heard or last seen), "hunt" (knows where you are) or "flee" (hurt, and running).
## Lesser forms and great ones always hunt; so do raiders sent against a base.
var mind := "hunt"
var _home := Vector3.ZERO
var _last_known := Vector3.ZERO
var _lost_t := 0.0
var _search_t := 0.0
var _look_t := 0.0
var _wander := Vector3.ZERO
var _fled := false
var _flee_t := 0.0
var _flee_to := Vector3.INF   ## the cover a hurt man falls back to
var _flee_look := 0.0          ## seconds until he looks again for cover to fall back to
var _mark: Label3D
var _mark_t := 0.0
var _flank := 0.0         ## which side it swings out to as it closes
var _tac: FoeTactics      ## how it fights: cover, flanking, round what is in its way (made when first needed)
var _head_base := Vector3.ONE
## How long each kind gathers itself before it bites. The quick ones barely pause; the heavy ones show it.
const WINDUP := {"rusher": 0.38, "idol": 0.6, "swarm": 0.2, "mite": 0.18, "elite": 0.55, "spider": 0.3,
	"brute": 0.65, "howler": 0.4, "lurker": 0.3, "unlit_blade": 0.45, "unlit_brute": 0.85, "hollow": 0.6, "saltbone": 0.35, "vigil": 0.4, "warden": 0.8,
	"unlit_flame": 0.45, "deacon": 0.4, "drowned": 0.6, "colossus": 1.1, "wisp": 0.35, "knight": 0.8}
var puppet := false
var hidden := false   ## under the ground, or between places (FoeTraits): not seen, not struck
var credit := false
var last_hitter := 1
var threat := {}                 ## peer id -> how much harm that pilgrim has done it of late (it fades): see _choose_prey
var _prey: Node3D = null         ## the pilgrim it goes for just now
var _prey_t := 0.0               ## till it thinks again whom to go for
var _threat_age := 0.0           ## since what it remembers of the harm last faded
var heard_at := 0
var _net_to := Vector3.ZERO
var _net_body_y := 0.0
var _net_head := Vector2.ZERO
var _net_v := Vector3.ZERO


func setup(c: String, k: String, lvl: Level) -> LesserSpeeb:
	if BOSSES.has(k):
		boss = k
		k = BOSSES[k].base
	if VARIANTS.has(k):
		variant = k
		k = VARIANTS[k].base
	kind = k
	_sk = boss if SCANS.has(boss) else (variant if SCANS.has(variant) else (kind if SCANS.has(kind) else ""))
	code = IDOL_CODES[randi() % IDOL_CODES.size()] if k == "idol" else c
	level = lvl
	spec = BOSSES[boss] if boss != "" else KINDS[k]
	if variant != "":
		spec = KINDS[k].duplicate(true)
		for key in VARIANTS[variant]:
			spec[key] = VARIANTS[variant][key]
	hp = spec.hp * Game.difficulty_scale("hp") * HP_K
	if boss != "":
		hp *= float(spec.get("hp_k", 1.0))
		hp *= WCrowd.boss(lvl) if Game.wasteland else 1.0 + 0.6 * maxi(0, lvl.targets().size() - 1)
	max_hp = hp
	_early_range()
	_pick_rank()
	return self


## (0.52, the systems review W3, W4, F4) One shooting model for every gun in the waste. A gunman aims and fires
## through the same Marksman cone a pilgrim does, at a rank of its own (FOE_RANKS: the Hearthless' guns badly kept
## and badly held, the Unlit drilled, the Unlit Marksman a match shot), with nerves (foe_nerves: a round cracking
## past it, a wound, a friend falling) and its stance (aimed when it stands, from the hip on the move). Its round
## hurts as the same round from a pilgrim's gun does, by ROUND_K (a pilgrim is harder to drop than a foe of the
## waste, and wears what it found: the rule in the Gameplay bible, "One shooting model"). Before, a foe's miss was
## a box at the target, the same at every rank, under fire or not, and a rifle round from it did a tenth of a
## pilgrim's.
const FOE_RANKS := {"hl_": [2, 4], "unlit_gun": [4, 7], "saltrifle": [4, 7], "unlit_mark": [10, 12], "stranger": [9, 9]}
const FOE_RANK := [3, 5]   ## any other gunman
const ROUND_K := 0.45
var shot_rank := -1
var _shaken_t := 99.0   ## seconds since a pilgrim's round cracked past it
var _hurt_since := 99.0 ## and since it was hurt
var _fell_t := 99.0     ## and since one of its band fell near it

func _pick_rank() -> void:
	if str(spec.get("role", "")) != "gun":
		return
	var r: Array = FOE_RANK
	for key in FOE_RANKS:
		if kind == key or variant == key or (str(key).ends_with("_") and kind.begins_with(key)):
			r = FOE_RANKS[key]
	# (from its own id, not the world's dice: a new foe must not change what else the dice give)
	shot_rank = int(r[0]) + absi(hash(get_instance_id())) % (int(r[1]) - int(r[0]) + 1)


## Its nerves, Marksman's L: FIGHT_NERVES in a fight, a step more for each of a round past it, a wound and a friend
## down, up to 3. A gunman that is shooting is in a gunfight with an armed pilgrim, which is "one close" on Marksman's
## scale and more, not calm (the danger curve's CURVE_FOE_NERVES is the same): this is why real fights miss so much.
const FIGHT_NERVES := 1.5
func foe_nerves() -> float:
	var l := FIGHT_NERVES
	if _shaken_t < 3.0:
		l += 1.0
	if _hurt_since < 3.0:
		l += 1.0
	if _fell_t < 5.0:
		l += 1.0
	return minf(l, 3.0)


## The gun a gunman fires, for the Marksman tables and its round's harm.
func foe_gun() -> String:
	if spec.get("bow", false):
		return "carbine"
	return str(spec.get("gun", "shotgun" if int(spec.get("pellets", 1)) > 1 else ("sniper" if float(spec.get("aimed", 1.0)) < 0.8 else "lmg")))


## The hand's cone (mrad) of a shooter of this rank with this gun: aimed, with nerves L; or from the hip, moving.
static func aim_sigma(g: String, rank: int, l: float, moving: bool) -> float:
	var nv := 1.0 + l * Marksman.nerves_k(rank)
	if moving:
		return Marksman.hip_sigma(g, rank) * float(Marksman.HANDLE.get(ArmsDB.look(g), 1.0)) * sqrt(nv)
	var mech := float(Marksman.MECH.get(ArmsDB.look(g), 0.5))
	var trig := Marksman.trigger_sigma(g, rank) * nv
	var sway := Marksman.sway_sigma(g, rank) * 0.5
	var aimed := sqrt(mech * mech + trig * trig + sway * sway)
	# Frightened, a shooter stops looking through the sights and points the gun (point shooting): the more so the
	# greener the hand. This is most of why real gunfights miss so much (street shooters land 6 to 8 rounds in a
	# hundred, police 18 to 35), and why fire sent back at a gunman, close past it, spoils its aim.
	var point := clampf((l - 0.5) / 2.5, 0.0, 1.0) * (1.0 - float(clampi(rank, 0, 20)) / 20.0)
	var hip := Marksman.hip_sigma(g, rank) * float(Marksman.HANDLE.get(ArmsDB.look(g), 1.0)) * sqrt(nv)
	return lerpf(aimed, hip, point)


## What one round (or one pellet) of this gun does to a pilgrim it strikes, before the land, the night and armour.
static func round_harm(sp: Dictionary, g: String) -> float:
	if sp.get("bow", false) or not ArmsDB.GUNS.has(g):
		return float(sp.get("bite", 8.0))
	return float(ArmsDB.GUNS[g].dmg) * ROUND_K


## A pilgrim's round went by: every gunman it passed within SHAKEN_NEAR m of is shaken a while.
const SHAKEN_NEAR := 2.0
static func shot_past(lvl: Node, from: Vector3, dir: Vector3, reach: float) -> void:
	var foes = lvl.get("enemies") if lvl != null else null
	if not foes is Array:
		return
	for e in foes:
		if not is_instance_valid(e) or not e is LesserSpeeb or e.shot_rank < 0:
			continue
		var c: Vector3 = e.global_position + Vector3.UP
		var along := (c - from).dot(dir)
		if along < 0.0 or along > reach:
			continue
		if (from + dir * along).distance_to(c) < SHAKEN_NEAR:
			e._shaken_t = 0.0


## (0.52, the systems review F1) Before the first fire nobody fires on a pilgrim from rifle range: a gunman of the
## people (the Unlit, the Hearthless) opens fire within EARLY_SIGHT and keeps EARLY_KEEP, as a pistol does. The first
## nights' pilgrim has a green hand, a pump gun and a pistol; the long fights come with the long guns, at the first fire.
const EARLY_SIGHT := 55.0
const EARLY_KEEP := 22.0

func _early_range() -> void:
	if boss != "" or str(spec.get("role", "")) != "gun" or not level or not level.has_method("most_lit") or int(level.most_lit()) >= 1:
		return
	if float(spec.get("sight", SIGHT)) <= EARLY_SIGHT and float(spec.get("keep", KEEP)) <= EARLY_KEEP:
		return
	spec = spec.duplicate(true)
	spec["sight"] = minf(float(spec.get("sight", SIGHT)), EARLY_SIGHT)
	spec["keep"] = minf(float(spec.get("keep", KEEP)), EARLY_KEEP)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0 if puppet else (1 | 2 | WCat.SOLID_LAYER)
	_net_to = position
	heard_at = Game.ms()
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED if walks() else CharacterBody3D.MOTION_MODE_FLOATING
	var cs := CollisionShape3D.new()
	if kind == "saucer":
		var cy := CylinderShape3D.new()
		cy.radius = spec.radius
		cy.height = 1.5
		cs.shape = cy
		cs.position.y = 0.15
	else:
		var s := SphereShape3D.new()
		s.radius = spec.radius
		cs.shape = s
	add_child(cs)
	head = LesserHead.new().setup(code, spec.size)
	head.position.y = 0.42 if kind == "saucer" else -0.05 * spec.size
	add_child(head)
	if kind == "idol":
		head.set_gild(1.0)
	if kind == "unseen":
		_build_unseen()
		var uf: String = "gharrow" if variant == "harrow" else "uunseen"
		if _sk == "" and SculptForm.ready_for(uf):
			# Drawn in code (SculptGreat): its own body in place of the bent light, which gives way
			for c in get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).visible = false
			_body_node = Node3D.new()
			add_child(_body_node)
			head.reparent(_body_node, false)
			_sculpt_body(float(spec.size), uf, -float(spec.radius) / float(spec.size))
	if _sk != "":
		_build_scan(cs)
	elif kind == "spider":
		_build_spider()
	if variant == "box_cat":
		_build_box_cat()
	elif spec.get("body", "") == "cat" and _sk == "":
		_build_cat()
	elif kind in WINGED and _sk == "":
		if SculptForm.ready_for(SCULPT_FLY[kind]):
			_build_flyer(SCULPT_FLY[kind])   # (with forms=old, the bare drifting head of before)
	if kind == "bloater":
		_build_sack()
	var sea_k: String = {"bellwound": "sbell", "weed_eel": "seel"}.get(variant, {"serpent": "swyrm", "lampeater": "slamp"}.get(kind, ""))
	if sea_k != "" and _sk == "" and SculptForm.ready_for(sea_k):
		# Drawn in code (SculptGreat): its back at the surface, humps and fins riding above the swell
		_body_node = Node3D.new()
		add_child(_body_node)
		head.reparent(_body_node, false)
		var ss := float(spec.size)
		_sculpt_body(ss, sea_k, (0.15 * float(SCULPT_K[sea_k]) * ss - 0.4) / ss)
	elif _sk != "":
		pass
	elif variant == "bellwound":
		_build_serpent(Color(0.2, 0.16, 0.22), 2.6, 11)
	elif kind == "serpent":
		_build_serpent()
	if kind == "lampeater" and _sk == "" and _sculpt == null:
		_build_serpent(Color(0.78, 0.76, 0.7), 1.9, 7)
	if spec.get("body", "") == "model":
		_fb = FoeBody.make(kind, variant)
		_fb.position.y = -float(spec.radius)
		add_child(_fb)
		if _fb.form and not _fb._float:
			_fb.form.ground_at = _ground_fn()   # drawn in code: its feet find the ground
		if _fb.form and not _scan:
			_fit_form_hits(_fb.form)
		if kind == "stranger" and _fb.form:
			_fb.form.stowed = true   # his shotgun stays under his coat until he draws
		elif kind == "stranger" and _fb.muzzle:
			_fb.muzzle.get_parent().visible = false
		head.visible = false
		if _scan:
			# A scanned body of its own: the kind's body still keeps its ways, unseen
			_fb.visible = false
		else:
			head.position.y = float(spec.head_y)
		_flank = randf_range(-PI, PI)
		_ammo = int(spec.get("mag", 9))   # its own magazine from the first: the man in the coat's two shells, a marksman's five
		if Game.wasteland and boss == "":
			mind = "calm"
			_home = global_position
			_wander = global_position
		plate = float(spec.get("plate", 0.0))
		vest = float(spec.get("vest", 0.0))
		helmet = float(spec.get("helmet", 0.0))
		if _fb and _fb.look_head >= 0:
			# (people of many looks) a helmet is worn by those whose look has one, whatever their kind
			helmet = maxf(helmet, 40.0) if _fb.look_head == SculptFolk.P_HELMET else 0.0
		# The knight's and the breaker's own armour is their plate: it soaks the same, with nothing drawn over it
		if plate > 0.0 and not kind in ["knight", "unlit_brute"]:
			_fb.wear_plate(false)
		if not _scan:
			_fit_shape(cs)
			# Once its arms and plate are on and it has found its stance, fitted again
			get_tree().create_timer(0.4, false).timeout.connect(_fit_shape.bind(cs))   # (bound, not a lambda: a form freed first is simply not called)
	elif spec.has("plate"):
		plate = float(spec.plate)   # (0.52) a lesser form's own plate (the Wagon-Back's wagon, a Stone-Carrier's stone)
	if kind != "unseen":
		_make_name()
	if kind == "saucer":
		_build_saucer()
	if boss != "":
		_grow_into_boss()
		if boss == "boss_mouth":
			WMouth.dress(self)
	body = Anatomy.Body.new(kind)
	body.hardy = float(spec.hp) >= Anatomy.HARDY or bool(body.plan.get("hardy", false))
	if _fb:
		_lift_tags()
		# Its gear is fitted a moment later, so it is measured once more then
		get_tree().create_timer(0.5, false).timeout.connect(_lift_tags)
	if spec.has("tint"):
		_tint(spec.tint)
	_remember_head()
	scale = Vector3.ONE * 0.01
	_grow_tw = create_tween()
	_grow_tw.tween_property(self, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_strafe = 1.0 if randf() < 0.5 else -1.0
	_attack_cd = randf_range(1.0, 2.5)
	_cry_cd = randf_range(0.5, 2.0)
	if boss != "":
		level.sfx("great_roar", 6, global_position, 0.9)
		level.sfx("horror_deep", 0, global_position, 0.8)
	elif kind == "elite":
		level.sfx(_voiced("roar"), 2, global_position, 0.9)
	elif kind == "saucer":
		var hum := AudioStreamPlayer3D.new()
		var st = load("res://assets/audio/saucer_hum.ogg").duplicate()
		st.loop = true
		hum.stream = st
		hum.unit_size = 14
		hum.max_distance = 90.0
		hum.volume_db = -2
		hum.autoplay = true
		add_child(hum)
	elif kind == "spider":
		_cry("critter_%d" % (randi() % 3), -2)
	elif kind == "unseen":
		level.sfx("unseen_call", 2, global_position, randf_range(0.9, 1.05))
		_cry_cd = randf_range(12.0, 20.0)
	elif kind != "mite":
		_cry("growl_%d" % (randi() % 3), -4)
	if not puppet and spec.has("trait"):
		_trait_start.call_deferred()


func _trait_start() -> void:
	if _alive:
		FoeTraits.start(self)


## Out of sight and out of reach (a Flicker between places, a Tunneller under the ground), or back.
func set_hidden(on: bool) -> void:
	hidden = on
	visible = not on
	if _alive:
		collision_layer = 0 if on else 2
	if on:
		_wind = 0.0
		_show_wind(-1.0)


## A cry from the lesser form, pitched by its size: the small shriek high, the great ones low.
func _remember_head() -> void:
	if head:
		_head_base = head.scale
	_flank = randf_range(-1.0, 1.0)


## A Box Cat's scream: a cat's shriek, high and harsh, louder as it strikes.
static var box_screams := 0   ## (for the tests)
func _box_scream(vol: float) -> void:
	box_screams += 1
	level.sfx("shriek_%d" % (randi() % 4), vol, global_position, randf_range(1.9, 2.4))


## Voices that were a person's: pitched by little, whatever the body's size, so they stay a person's.
const HUMAN_CRIES := ["unlit_death", "pain_human", "hollow_death"]

func _cry(sound: String, vol := 0.0, human := false) -> void:
	sound = _voiced(sound)
	if sound == "":
		return   # this one has no voice for it
	var pitch: float = (clampf(1.0 / spec.size, 0.6, 1.7) if not human else 1.0) * randf_range(0.85, 1.15) * (1.0 if not human else 0.97)
	if VOICE.has(_voice_key()):
		pitch = clampf(pitch, 0.8, 1.25)   # its own voice was made at its own size: only a little of the body's pitch
	level.sfx(sound, vol, global_position, pitch)


## The far forms and the sea's things in voices of their own (tools/make_mob_voices.py; 2026-12-26). Each had
## borrowed its base form's cries: a Nykur shrieked like an Ash Stalker, the Grey Wyrm was silent until it
## hissed as it died. "swap" turns a base form's cry into its own ("" silences it); "last" is its last cry;
## "idle" is a sound it makes on its own while a pilgrim is near: [sound, dB, least s, most s, reach m];
## "rise" is the Gaunt standing up out of the ash; "gather" replaces the three hummed notes before fire.
## Keyed by variant first, then kind (so the Weed Eel and Bell-Wound are not heard as the Grey Wyrm).
const VOICE := {
	"gaunt": {"swap": {"growl": "gaunt_shriek", "shriek": "gaunt_shriek", "screech": "gaunt_shriek", "pain_beast": "gaunt_shriek"},
		"last": "gaunt_death", "idle": ["gaunt_click", -2.0, 2.5, 5.0, 14.0], "rise": "gaunt_rise"},
	"draugr": {"swap": {"growl": "draugr_moan", "troll": "draugr_moan"}, "last": "draugr_death",
		"idle": ["draugr_moan", -2.0, 6.0, 11.0, 24.0]},
	"nykur": {"swap": {"growl": "nykur_snort", "shriek": "nykur_scream", "death_shriek": "nykur_death", "pain_beast": "nykur_snort"},
		"last": "nykur_death", "idle": ["nykur_snort", -3.0, 4.0, 8.0, 18.0]},
	"kulshedra": {"swap": {"roar": "kulshedra_roar", "growl": "kulshedra_hiss", "pain_beast": "", "saucer_hum": "kulshedra_hiss"},
		"last": "kulshedra_death", "gather": "kulshedra_hiss"},
	"bloater": {"swap": {"growl": "sack_moan"}, "idle": ["sack_slosh", 0.0, 1.2, 2.4, 12.0], "moan": "sack_moan"},
	"weed_eel": {"swap": {"growl": "eel_hiss", "hiss": "eel_hiss", "pain_beast": "eel_hiss"}, "last": "eel_hiss",
		"idle": ["eel_hiss", -3.0, 3.0, 6.0, 14.0]},
	"bellwound": {"swap": {"growl": "bellwound_toll", "hiss": "bellwound_death", "pain_beast": ""}, "last": "bellwound_death",
		"idle": ["bellwound_toll", 4.0, 9.0, 15.0, 90.0]},
	"serpent": {"swap": {"growl": "wyrm_chorus", "hiss": "wyrm_death", "pain_beast": ""}, "last": "wyrm_death",
		"idle": ["wyrm_chorus", 0.0, 7.0, 13.0, 50.0]},
	"lampeater": {"swap": {"growl": "lampeater_bellow", "pain_beast": ""}, "last": "lampeater_bellow",
		"idle": ["lampeater_bellow", 4.0, 9.0, 16.0, 80.0]},
	# 0.52: the armoured forms, each with the sound of what it carries over a throat of its own
	"wagon_back": {"swap": {"skitter": "wagonback_idle", "chitter": "wagonback_cry", "spider_hiss": "wagonback_cry", "growl": "wagonback_cry"},
		"last": "wagonback_cry", "idle": ["wagonback_idle", -3.0, 3.0, 6.0, 16.0]},
	"salt_hauler": {"swap": {"growl": "salthauler_cry", "troll": "salthauler_cry", "pain_brute": "salthauler_cry", "roar": "salthauler_cry"},
		"last": "salthauler_cry", "idle": ["salthauler_idle", -2.0, 4.0, 8.0, 20.0]},
	"scalded": {"swap": {"growl": "scalded_cry", "whispers": "scalded_idle"}, "last": "scalded_cry", "idle": ["scalded_idle", -3.0, 3.5, 7.0, 14.0]},
	"stone_carrier": {"swap": {"growl": "stonecarrier_cry", "shriek": "stonecarrier_cry", "pain_brute": "stonecarrier_cry"},
		"last": "stonecarrier_cry", "idle": ["stonecarrier_idle", -2.0, 4.0, 9.0, 18.0]},
	"muster_sergeant": {"swap": {"growl": "sergeant_cry", "troll": "sergeant_call"}, "last": "sergeant_cry",
		"idle": ["sergeant_call", 0.0, 6.0, 12.0, 40.0]},
	"unlit_stoker": {"swap": {}, "idle": ["stoker_idle", -3.0, 3.0, 6.0, 14.0]},
}
static var voices_heard := {}   ## (for the check) its own sounds heard, by sound

func _voice_key() -> String:
	return variant if VOICE.has(variant) else kind


## A cry in this one's own voice, if it has one for it (a family's member, growl_1, counts as growl).
func _voiced(sound: String) -> String:
	var v: Dictionary = VOICE.get(_voice_key(), {})
	if v.is_empty():
		return sound
	var root := sound
	if root.length() > 2 and root.substr(root.length() - 2, 1) == "_" and root.right(1).is_valid_int():
		root = root.substr(0, root.length() - 2)
	var out: String = v.get("swap", {}).get(root, sound)
	if out != sound and out != "":
		voices_heard[out] = int(voices_heard.get(out, 0)) + 1
	return out


var _idle_cd := -1.0
var _was_buried := 0.0

## Its own sounds made unasked, near a pilgrim (each machine its own), and the Gaunt's rising.
func _voice_tick(delta: float, dist: float) -> void:
	var v: Dictionary = VOICE.get(_voice_key(), {})
	if v.is_empty():
		return
	if v.has("rise"):
		if _was_buried > 0.5 and _buried <= 0.5 and dist < 30.0:
			_cry_own(str(v.rise), 2.0)
		_was_buried = _buried
	if not v.has("idle"):
		return
	var idle: Array = v.idle
	if _idle_cd < 0.0:
		_idle_cd = randf_range(0.5, float(idle[3]))   # not all at once when a band appears
	_idle_cd -= delta
	if _idle_cd <= 0.0:
		_idle_cd = randf_range(float(idle[2]), float(idle[3]))
		if dist < float(idle[4]) and _buried < 0.5:
			# the Ember Sack's moan now and then among its sloshing: the oil-taster still in it
			var snd: String = str(v.moan) if v.has("moan") and randf() < 0.3 else str(idle[0])
			_cry_own(snd, float(idle[1]))


func _cry_own(sound: String, vol: float) -> void:
	voices_heard[sound] = int(voices_heard.get(sound, 0)) + 1
	level.sfx(sound, vol, global_position, randf_range(0.92, 1.08))



var _near_d := 0.0   ## how far its prey was at its last full step (for _think_every)
var _lod_n := 0       ## physics steps since its last full one
var _lod_dt := 0.0    ## and the time they held


## A foe far from every pilgrim thinks every second or third physics step, and only coasts on (moves as it
## last chose, and falls) between: its choices do not change much at that distance, and a raid's sixty cost
## a third as much. Near ones, great ones, and any charging, struck or flinching think every step.
## With many about, those past a few strides think every other step, and when the machine takes more than one physics step
## to a drawn frame, each thinks and is posed once for the frame that is drawn: what lies between is never seen, and it
## fed on itself (a raid's slow frame asked for four or five steps, each as dear as the first).
func _think_every() -> int:
	if puppet or boss != "" or _charge_t > 0.0 or _stagger > 0.0 or _flash > 0.0 or _flinch != Vector2.ZERO:
		return 1
	if _near_d < 30.0:
		return 2 if _near_d > CROWD_NEAR and level.foes.size() > CROWD and _grounded() else 1
	return 2 if _near_d < 60.0 else 3


static var thrifty := true ## (the checks turn it off, to set it beside every step taken)
const CROWD := 16          ## foes about, past which...
const CROWD_NEAR := 10.0   ## (m) ...those further off than this think every other step
const MOST_HELD := 5       ## steps it may coast through for want of a drawn frame
var _thought_in := -1      ## the drawn frame it last took a full step in
var _posed_in := -1        ## and was last posed in
var _steps_held := 1       ## how many physics steps this full one stands for


## Whether it only coasts through this physics step.
func _coasts() -> bool:
	if not _alive or level.player == null or puppet:
		return false
	if _lod_n < _think_every():
		return true
	return boss == "" and _charge_t <= 0.0 and _lod_n < MOST_HELD and _thought_in == Engine.get_process_frames() and _grounded()


var _owed := 0             ## steps it has stood by for, and goes with its next
var _moved_in := -1        ## the drawn frame it last moved in
static var slides_spared := 0   ## (for the checks)
static var walks_spared := 0


## Whether it need not even move in this step: it has moved once already for the frame that is to be drawn. It goes the
## whole way with its next step, in one slide.
func _stands_by() -> bool:
	return thrifty and boss == "" and _charge_t <= 0.0 and _owed < MOST_HELD and _moved_in == Engine.get_process_frames() and _grounded()


## Not in a leap or a fall, which each full step reckons by its own time.
func _grounded() -> bool:
	return is_on_floor() or motion_mode != CharacterBody3D.MOTION_MODE_GROUNDED \
			or (velocity.y <= 0.0 and get_slide_collision_count() > 0 and absf(get_real_velocity().y) < 1.0)   # (held up between others' shoulders)


var _lap := 0   ## (bench only) when the part of its step being timed began


## (bench only) The part of its step since the last mark took this long: added to the bench's costs as
## "foe." + what, so a run shows whether thinking, moving, animating or its looks cost the most.
func _lap_mark(what: String) -> void:
	var now := Time.get_ticks_usec()
	WPerf.add("foe." + what, now - _lap)
	_lap = now


## move_and_slide, with the moving that came before it and the slide timed apart (bench only). What it is owed (see
## _stands_by) it goes in the one slide.
func _slide(before := "move") -> void:
	if _owed > 0:
		var k := 1.0 + _owed
		_owed = 0
		velocity *= k
		_slide(before)
		velocity /= k
		return
	if WPerf.on:
		_lap_mark(before)
		move_and_slide()
		_lap_mark("slide")
	else:
		move_and_slide()


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec() if WPerf.on else 0
	_lap = t0
	_lod_n += 1
	_lod_dt += delta
	if _coasts():
		if _stands_by():
			_owed += 1
			slides_spared += 1
		else:
			_moved_in = Engine.get_process_frames()
			_coast(delta)
	else:
		_moved_in = Engine.get_process_frames()
		var dt := _lod_dt
		_steps_held = _lod_n
		_thought_in = Engine.get_process_frames()
		_lod_n = 0
		_lod_dt = 0.0
		_physics_tick(dt)
		_owed = 0
		if WPerf.on: _lap_mark("tail")
		_strides(dt)
		if WPerf.on: _lap_mark("strides")
		if _fb or _scan_anim:
			# Posed as often as it thinks; out of sight, a few times a second is enough
			var every := _think_every()
			var cam := get_viewport().get_camera_3d()
			if cam and boss == "" and not cam.is_position_in_frustum(global_position + Vector3(0, 1.0, 0)) \
					and not cam.is_position_in_frustum(global_position):
				every = maxi(every, 4)
			if _fb:
				_fb.anim_every = every
			_pose_every = every
	if _scan_anim:
		_scan_pose(delta)
	if WPerf.on:
		_lap_mark("rest")
		WPerf.took_over("foe:" + kind, t0)


var _stride := 0.0          ## ground covered since its last footfall (m)
static var _steps_frame := -1   ## the frame the footfalls below were counted in...
static var _steps_heard := 0    ## ...and how many were played in it (a pack running in is a few, not forty)
static var steps_played := {}   ## (for the checks) footfalls played, by sound


## Its feet heard as it goes, when it is near enough to hear: a soft pad and claws for most, the heavy tread
## of the great ones. A spider's feet are its skitter, a drifting thing has none.
func _strides(dt: float) -> void:
	if not _alive or motion_mode != CharacterBody3D.MOTION_MODE_GROUNDED or kind == "spider" or (not is_on_floor() and absf(velocity.y) > 1.5):   # (a gait's small bounds still land)
		return
	var sp := Vector2(velocity.x, velocity.z).length()
	if sp < 0.6:
		return
	_stride += sp * dt
	var size := float(spec.get("size", 1.0))
	var stride_len := 0.55 + 0.75 * size
	if _stride < stride_len:
		return
	_stride = fmod(_stride, stride_len)
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) > 26.0 * 26.0:
		return
	var f := Engine.get_physics_frames()
	if f != _steps_frame:
		_steps_frame = f
		_steps_heard = 0
	if _steps_heard >= 3:
		return
	_steps_heard += 1
	var heavy := size >= 1.7 or boss != ""
	steps_played["heavy_step" if heavy else "foe_step"] = int(steps_played.get("heavy_step" if heavy else "foe_step", 0)) + 1
	level.sfx("heavy_step" if heavy else "foe_step", (-4.0 if heavy else -8.0) + 3.0 * clampf(size - 1.0, -0.6, 1.0) + (2.0 if sp > 5.0 else 0.0),
		global_position, clampf(1.0 / sqrt(size), 0.7, 1.4) * randf_range(0.92, 1.08))


## Between its full steps: on as it was going, held to the ground (as _physics_tick moves it).
func _coast(delta: float) -> void:
	# Many about: with its feet down and nothing in its way it is only set a hand's breadth on, and its next full step's
	# slide holds it to the ground and off whatever it has come up against
	if thrifty and _owed == 0 and level.foes.size() > CROWD and is_on_floor() and not is_on_wall() and velocity.length_squared() < 64.0:
		global_position += Vector3(velocity.x, 0.0, velocity.z) * (level.enemy_time * delta)
		walks_spared += 1
		return
	var real_v := velocity
	if motion_mode == CharacterBody3D.MOTION_MODE_GROUNDED and not is_on_floor():
		real_v.y -= 20.0 * delta
	velocity = real_v * level.enemy_time
	_slide()
	if is_on_floor() and real_v.y < 0.0:
		real_v.y = -1.0
	velocity = real_v


func _physics_tick(delta: float) -> void:
	if not _alive and _run_on > 0.0:
		_run_on_tick(delta)
	if not _alive or level.player == null:
		return
	if _flinch != Vector2.ZERO:
		# Struck, it rocks away from the blow and comes back
		_flinch = _flinch.lerp(Vector2.ZERO, minf(1.0, delta * 9.0))
		if _flinch.length() < 0.004:
			_flinch = Vector2.ZERO
		rotation.x = _flinch.x
		rotation.z = _flinch.y
	FoeTraits.look(self, delta)
	if WPerf.on: _lap_mark("look")
	if puppet:
		_tick_dt = delta
		_puppet_tick(delta)
		return
	delta *= level.enemy_time
	_tick_dt = delta
	if _wounds_tick(delta):
		velocity = Vector3.ZERO
		return
	_t += delta
	seen_t -= delta
	smoke_t -= delta
	# It hunts the pilgrim nearest it or most dangerous to it, and leaves one already beset to the others; with none, it waits
	var p: Node3D = _choose_prey(delta)
	if WPerf.on: _lap_mark("target")
	var idle := p == null
	_prowl = false
	if not level.combat_frozen and _homeward(delta, p):
		# It has given the chase up: back to its own place, at a walk, striking at nothing (see may_give_up)
		idle = false
		p = _home_to
		_prowl = true
	elif idle and gives_up():
		# Done with fighting, he goes on his way whoever may be hunted: with every pilgrim in a town's watch he stood
		# where he was for good
		idle = false
		p = level.nearest_shut_out(global_position, INF)
		if p == null:
			p = level.player
	if idle and not homing and not level.combat_frozen and _shut_out(delta):
		# Its prey is within a town's watch: it prowls about the edge, or goes back into the waste (see _shut_out)
		idle = false
		p = _prowl_mark
	elif idle:
		p = level.player
	if not _alive:
		return   # (gone back into the waste, or taken by the watch it could not leave)
	# A form that falls from the world, or strays too far from it, is simply unmade
	# (a bowl's warden rises on the far side of the bowl from a keeper at its edge, and comes to it: not unmade)
	if global_position.y < level.kill_y or (not idle and not level.get("foes_kept") and global_position.distance_to(p.global_position) > lost_at()):
		die(false)
		return
	_amble = HOME_PACE if homing else 1.0
	_ambling = homing
	if not idle and not _prowl and _fb == null and mind != "hunt" and has_meta("unaware") and not level.combat_frozen:
		# (0.51, stealth) Met unawares, a lesser form keeps to its own business until it notices a pilgrim: it goes
		# where that takes it as a prowler goes (striking at nothing), only at its own pace
		var at = _unaware_tick(delta, p)
		if at != null:
			_ambling = true
			_prowl = true
			_amble_mark().global_position = at
			p = _amble_mark()
	var target := p.global_position + Vector3(0, 1.3, 0)
	_rescue(delta, idle or _prowl, p)
	if WPerf.on: _lap_mark("rescue")
	var to := target - global_position
	var dist := to.length()
	_near_d = dist
	var dir := to / maxf(dist, 0.01)
	var busy_trait: bool = not idle and not _prowl and not level.combat_frozen and FoeTraits.tick(self, delta, p, dist)
	if WPerf.on: _lap_mark("traits")
	if busy_trait:
		velocity = Vector3.ZERO
		return
	var turn := 1.5 if kind == "idol" else 12.0
	head.rotation.y = lerp_angle(head.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * turn))
	head.rotation.x = -asin(clampf(dir.y, -0.6, 0.6)) * 0.6
	var want := Vector3.ZERO
	if _broken > 0.0:
		_broken -= delta
	_poise_t += delta
	if _poise_t > POISE_BACK and poise >= 0.0:
		poise = poise_max()
	if _stagger > 0.0:
		_stagger -= delta
		head.rotation.z = sin(_t * 18.0) * 0.25 * minf(1.0, _stagger * 2.0)
	elif head.rotation.z != 0.0:
		head.rotation.z = 0.0
	_reel_tick(delta)
	if _spent > 0.0:
		_spent -= delta
		head.rotation.x = 0.5 * minf(1.0, _spent * 2.0)
	if _charge_t > 0.0 and not level.combat_frozen:
		if boss != "":
			_check_wroth()
		_charge_tick(delta)
		return
	var frozen: bool = level.combat_frozen or idle or _stagger > 0.0 or _spent > 0.0 or _busy > 0.0
	if boss != "" and not level.combat_frozen and not idle and not _prowl and not level.completed:
		_boss_tick(delta, p, dist)
	if _fb:
		_foe_move(delta, p, dist, dir, frozen)
		return
	if walks():
		_spider_move(delta, p, dist, frozen)
		return
	var speed: float = spec.speed * Game.difficulty_scale("speed") * (0.55 if _shot_slow > 0.0 else 1.0) * _rush(dist) * _pace_k * _amble
	if not frozen:
		match "" if _prowl else kind:
			"spitter":
				var side := dir.cross(Vector3.UP) * _strafe * 2.2
				if dist > 14.0:
					want = dir * speed + side
				elif dist < 8.0:
					want = -dir * speed * 0.9 + side
				else:
					want = side
				want.y += (target.y + 1.5 - global_position.y) * 1.2
			"saucer":
				var ang := _t * 0.3 * _strafe
				var hover := p.global_position + Vector3(cos(ang) * 11.0, 7.5, sin(ang) * 11.0)
				want = (hover - global_position).limit_length(speed)
			"elite":
				want = dir * speed if dist > 4.0 else dir.cross(Vector3.UP) * _strafe * 3.0
				want.y += (target.y + 0.8 - global_position.y) * 1.0
			"serpent", "lampeater":
				# It swims at the surface, then rears up out of the water to strike
				want = dir * speed * (1.0 if dist > 5.0 else 0.4)
				var sy := WIsles.SEA_Y + 0.4 if dist > 7.0 else target.y - 0.8
				want.y = (sy - global_position.y) * 2.5
			"unseen":
				# Still as a post while it is watched; when the eye leaves it, it comes on fast
				var w := dist < 30.0 and _is_watched(p)
				if w and not _watched and dist < 22.0:
					level.sfx("unseen_click", -3, global_position, randf_range(0.9, 1.1))
				_watched = w
				if not w:
					want = dir * speed * (1.7 if dist > 9.0 else 1.0)
					want.y = (target.y - 0.2 - global_position.y) * 2.0
			_:
				# They come at you from the sides as well as the front, closing straight only near
				var d2 := dir.rotated(Vector3.UP, _flank * 0.7) if dist > 7.0 and not _ambling and (not Game.wasteland or WRules.flanks()) else dir
				want = d2 * speed
				if not _ambling:
					want += dir.cross(Vector3.UP) * sin(_t * 2.0 + _strafe) * (2.5 if kind == "swarm" else 1.2)
	# One held to a place (the Voice Below, to the lip it rose from) turns back once it strays from it
	if has_meta("tether") and not frozen:
		var off: Vector3 = global_position - (get_meta("tether") as Vector3)
		off.y = 0.0
		if off.length() > 22.0:
			want.x = -off.x / off.length() * speed
			want.z = -off.z / off.length() * speed
	# A form in a body of its own walks on the ground: it does not hover at your height as the old heads did
	var walker: bool = (_scan != null or (kind in ["unseen", "bloater"] and _sculpt != null)) and not spec.get("wings", false) and str(spec.get("role", "")) != "float" \
			and not kind in ["serpent", "lampeater", "saucer", "spitter"]
	if kind == "unseen":
		_shade_tick(delta, dist)
		if _watched:
			velocity = Vector3.ZERO
	elif not walker:
		want.y += sin(_t * 2.6) * 0.4
	if kind == "serpent" or kind == "lampeater":
		_coil_tick()
	_shot_slow = maxf(0.0, _shot_slow - delta)
	var vy_was := velocity.y
	velocity = (velocity - _knock_on).lerp(want, minf(1.0, delta * (8.0 if kind == "unseen" else 3.0))) + _knock
	if walker:
		if motion_mode != CharacterBody3D.MOTION_MODE_GROUNDED:
			motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		velocity.y = (-1.0 if is_on_floor() and vy_was <= 0.0 else vy_was - 20.0 * delta) + _knock.y
	_knock_on = _knock
	_knock = _knock.lerp(Vector3.ZERO, minf(1.0, delta * 6.0))
	var real_v := velocity
	velocity *= level.enemy_time
	_slide()
	velocity = real_v
	if _sculpt and not walker:
		_sculpt_tick(Vector2(velocity.x, velocity.z).length())   # a flying form drawn in code: its wings and its sway
	if walker or (_scan and kind == "spitter"):
		# (and the great worms, which swim through the air low over the sand: head first)
		_scan_walk_tick(delta, dir)
		if WPerf.on: _lap_mark("anim")
	if is_on_wall():
		if may_climb():
			velocity.y += 6.0 * delta * 10.0
		_claw_at_wall()
	_flash = maxf(0.0, _flash - delta * 5.0)
	_show_flash()
	_bar_tick(delta)
	if WPerf.on: _lap_mark("looks")
	if frozen or _prowl or level.completed or level.failing:
		return
	_attack_cd -= delta
	_cry_cd -= delta
	_voice_tick(delta, dist)
	if kind == "unseen":
		_unseen_noise(delta, dist)
	# The forms scream as they close on him; a Box Cat screams high and loud the whole way in
	if variant == "box_cat" and _cry_cd <= 0.0 and dist < 45.0:
		level.sfx("shriek_%d" % (randi() % 4), 4, global_position, randf_range(1.9, 2.4))
		_cry_cd = randf_range(1.2, 2.6)
	elif _cry_cd <= 0.0 and dist < 16.0:
		match kind:
			"rusher", "swarm", "idol":
				_cry("shriek_%d" % (randi() % 4), 0 if kind != "swarm" else -6)
				_cry_cd = randf_range(3.5, 7.0)
			"mite":
				_cry("chitter", -4)
				_cry_cd = randf_range(1.5, 3.5)
			"elite":
				level.sfx(_voiced("roar"), 0, global_position, randf_range(0.85, 1.05))
				_cry_cd = randf_range(7.0, 11.0)
			"spitter":
				_cry("growl_%d" % (randi() % 3), -2)
				_cry_cd = randf_range(5.0, 9.0)
	if kind == "bloater" and dist < 2.4:
		last_hitter = 0   # it burst itself: no one slew it
		die(true)
		return
	var reach: float = 1.0 + spec.radius
	if kind == "unseen" and spec.bite > 0.0 and dist < reach and _attack_cd <= 0.0:
		# The Unseen gives no warning: its warning is that you looked away
		_attack_cd = 0.9
		level.sfx("bite", -2, global_position)
		level.sfx("unseen_scream", 2, global_position, randf_range(0.9, 1.1))
		_seen = 1.0
		level.hurt_target(p, spec.bite, global_position)
		_knock = -dir * 6.0
	elif spec.bite > 0.0 and kind != "unseen":
		_bite_tick(delta, p, dist, dir, reach, 1.3 if kind == "idol" else 0.9, spec.bite)
	if kind == "saucer":
		_disc.rotation.y += delta * 2.5
		_mites = _mites.filter(func(m): return is_instance_valid(m) and m.is_alive())
		if _attack_cd <= 0.0:
			_attack_cd = randf_range(5.0, 6.5)
			if _mites.size() < 6:
				_let_down()
		return
	if (kind == "spitter" or kind == "elite") and _attack_cd <= 0.0 and dist < 26.0 and _can_see(target) and _spit_wind <= 0.0:
		_attack_cd = randf_range(1.5, 2.3)
		_gather_spit(p, kind == "elite")


var _coils: Array = []


## A long dark body trailing behind the face, in coils that rise and fall as it swims.
var _coil_gap := 1.3


func _build_serpent(col := Color(0.14, 0.17, 0.17), girth := 1.0, segs := 9) -> void:
	_coil_gap = 1.3 * girth
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.4
	m.metallic = 0.2
	for i in segs:
		var seg := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := 0.9 * girth * (1.0 - i * 0.08)
		sm.radius = r
		sm.height = r * 2.0
		seg.mesh = sm
		seg.material_override = m
		add_child(seg)
		seg.position = Vector3(0, -0.3, -_coil_gap * (i + 1))
		_coils.append(seg)
	head.set_flash(0.0)


func _coil_tick() -> void:
	var back := -Vector3(velocity.x, 0, velocity.z).normalized() if Vector2(velocity.x, velocity.z).length() > 0.3 else Vector3(0, 0, -1)
	for i in _coils.size():
		var seg: MeshInstance3D = _coils[i]
		var along := back * _coil_gap * (i + 1)
		seg.position = Vector3(along.x, -0.3 + sin(_t * 3.0 - i * 0.8) * 0.6 - i * 0.05, along.z)


## Eight legs about a dark abdomen, the head carried low in front.
func _build_spider() -> void:
	if variant == "ash_weaver" and SculptForm.ready_for("aweaver"):
		# Drawn in code: high on eight stilt legs, ash-furred, walking in a wave (SculptGreat)
		_body_node = Node3D.new()
		add_child(_body_node)
		head.reparent(_body_node, false)
		_sculpt_body(float(spec.size), "aweaver", -float(spec.radius) / float(spec.size))
		return
	if SculptForm.ready_for("crawler"):
		# Drawn in code: wet tar, eight legs with small fingers, six eyes in the marsh's warning hue
		_body_node = Node3D.new()
		add_child(_body_node)
		head.reparent(_body_node, false)
		_sculpt_body(float(spec.size), "crawler", -float(spec.radius) / float(spec.size))
		return
	head.position = Vector3(0, 0.1, 0.25)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = head.fur.darkened(0.85)
	dark.roughness = 0.5
	dark.metallic = 0.2
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.8
	body.mesh = sm
	body.material_override = dark
	body.position = Vector3(0, 0.15, -0.5)
	body.scale = Vector3(1.0, 0.8, 1.25)
	add_child(body)
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(1.0, 0.08, 0.04)
	var mark := MeshInstance3D.new()
	var mm := PrismMesh.new()
	mm.size = Vector3(0.22, 0.2, 0.05)
	mark.mesh = mm
	mark.material_override = red
	mark.position = Vector3(0, 0.5, -0.55)
	mark.rotation.x = -PI / 2
	add_child(mark)
	for side in [-1.0, 1.0]:
		for i in 4:
			var hip := Node3D.new()
			hip.position = Vector3(side * 0.22, 0.15, 0.05 - i * 0.22)
			add_child(hip)
			var knee := Vector3(side * 0.55, 0.38, 0.28 - i * 0.18)
			var foot := knee + Vector3(side * 0.35, -1.05, 0.16 - i * 0.1)
			_segment(hip, Vector3.ZERO, knee, 0.05, dark)
			_segment(hip, knee, foot, 0.035, dark)
			_legs.append({"pivot": hip, "phase": i * 1.6 + (0.0 if side > 0 else PI)})


func _segment(parent: Node3D, from: Vector3, to: Vector3, r: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r * 0.7
	c.bottom_radius = r
	c.height = from.distance_to(to)
	c.radial_segments = 6
	c.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	var y := (to - from).normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	var z := x.cross(y)
	mi.transform = Transform3D(Basis(x, y, z), (from + to) * 0.5)
	parent.add_child(mi)


## The forms that walk in to fight close and share the ring about their prey with the others on it (FoeTactics):
## the stalker, the crawler, the idol and the hauler. The lion, the howler and the lurker keep their own ways.
const RING_KINDS := ["rusher", "spider", "idol", "brute"]

## Whether it takes a place in the ring about its prey just now: hunting, fighting close, on its own legs, and not a
## great one, one gone home, one prowling a town's edge, one still unaware, or a knifeman a band keeps back.
func rings() -> bool:
	if not _alive or puppet or hidden or boss != "" or homing or _prowl or _fled or mind != "hunt" or has_meta("unaware"):
		return false
	if _fb:
		return str(spec.get("role", "melee")) == "melee" and not (_tac != null and _tac.state == "hold")
	return kind in RING_KINDS and _buried < 0.5


func walks() -> bool:
	return kind == "spider" or spec.get("body", "") == "cat" or (spec.get("body", "") == "model" and spec.get("role", "") != "float")


var _buried := 0.0       ## a lurker under the sand: 1 hidden, 0 risen
var _fb: FoeBody         ## the body of a foe that is not a lesser form
var _ammo := 9           ## a gunman's rounds before it must reload
static var jams := 0     ## (for the tests) pulls that jammed
var _aim := 0.0          ## a gunman drawing a bead: seconds left before it fires
var _burst := 0          ## shots left in the burst
var _guard := false      ## an Unlit Blade with its blade up: shots from the front are turned
var _charge := 0.0       ## a hauler's charge, seconds left
var _howl_cd := 4.0
## The starting lands' forms each fight their own way (0.40): the stalker circles till you are open, the crawler
## spits tar, the howler runs and calls when badly hurt (the mote's embers and the choir's bile are in die and Bolt)
const STALK_WAIT := 5.0   ## longest a stalker circles before it comes anyway
var _stalk := 0.0
var _stalk_go := false
var _howl_fled := false
var _howl_flee_t := 0.0
var _tar_cd := 0.4        ## a crawler's spit: it opens with one as it comes, then every few seconds
var seen_t := 0.0        ## shown by a flare or the censer: its name stands over it and it is marked
var smoke_t := 0.0       ## in the censer's smoke: it chokes and slows, and cannot hide under the sand


## A flare's light or the censer's smoke shows it for a while; smoke also chokes it.
func reveal(secs: float, smoke := false) -> void:
	seen_t = maxf(seen_t, secs)
	if smoke:
		smoke_t = maxf(smoke_t, secs)


## Those that walk run the ground, legs rippling, and spring when near. Each kind has its own way.
func _spider_move(delta: float, p: Node3D, dist: float, frozen: bool) -> void:
	var flat := p.global_position - global_position
	flat.y = 0
	var fd := flat.length()
	var dir := flat / maxf(fd, 0.01)
	var speed: float = spec.speed * Game.difficulty_scale("speed") * (0.65 if smoke_t > 0.0 else 1.0) * (0.55 if _shot_slow > 0.0 else 1.0) * _rush(fd) * _pace_k * _amble
	_shot_slow = maxf(0.0, _shot_slow - delta)
	var on_floor := is_on_floor()
	var cat := kind != "spider"
	if _charge <= 0.0:
		# A body of its own (see SCANS) faces the way it goes while it goes, so its walk carries it forward and not
		# crabwise when it flanks or weaves; standing, it faces its prey
		var fv := Vector2(velocity.x, velocity.z)
		var face := atan2(velocity.x, velocity.z) if _scan and fv.length() > 1.0 and _buried < 0.5 else atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, face, minf(1.0, delta * (10.0 if kind != "brute" else 4.0)))
	if not frozen:
		var d2 := dir.rotated(Vector3.UP, _flank * 0.7) if fd > 7.0 and kind in ["rusher", "spider", "idol"] and (not Game.wasteland or WRules.flanks()) else dir
		var want := d2 * speed + dir.cross(Vector3.UP) * sin(_t * 3.0 + _strafe) * (2.5 if not cat else 1.0)
		if _ambling:
			want = dir * speed   # about its own business: straight to where it is going, at its own pace
		match "" if _prowl else kind:   # (prowling a town's edge, each goes as any does)
			"rusher":
				# It stalks: it circles at the edge of a spring, and comes in when its prey is open (reloading, or
				# looking away), when it is struck, or when it has waited long enough
				if not _stalk_go and not _prowl:
					_stalk += delta
					if _stalk > STALK_WAIT or (fd < 16.0 and _prey_open(p)):
						_stalk_go = true
						_cry("growl_%d" % (randi() % 3), 0)
					elif fd < 16.0:
						want = dir.cross(Vector3.UP) * _strafe * speed * 0.8 + dir * clampf(fd - 11.0, -3.0, 3.0) * 0.8
			"howler":
				# It keeps to the middle distance, where its cry carries; badly hurt, it runs a while
				if _howl_flee_t > 0.0:
					_howl_flee_t -= delta
					want = -dir * speed * 1.3
				elif fd < 9.0:
					want = -dir * speed * 0.8 + dir.cross(Vector3.UP) * _strafe * 2.0
				elif fd < 15.0:
					want = dir.cross(Vector3.UP) * _strafe * 2.5
			"lurker":
				var under := fd > 6.0 and seen_t <= 0.0
				_buried = move_toward(_buried, 1.0 if under else 0.0, delta * (1.5 if under else 3.0))
				if under:
					want = dir * speed * 1.3
			"brute":
				if _charge > 0.0:
					_charge -= delta
					want = Vector3(sin(rotation.y), 0, cos(rotation.y)) * speed * 4.2
		if not _prowl and not _ambling and _charge <= 0.0 and _wing <= 0.0:
			var tac := FoeTactics.of(self)
			# Several on one prey: each comes in from its own place in the ring about it (a stalker once it has
			# done circling), so a pack surrounds you instead of queueing in front (FoeTactics.ring_want)
			if kind in RING_KINDS and (kind != "rusher" or _stalk_go):
				var placed = tac.ring_want(self, p, fd, dir, speed)
				if placed != null:
					want = placed
			# and it goes round a wall, a wreck or a house in its way (a crawler climbs it, as it always has)
			if kind != "spider":
				want = tac.go_round(self, want, delta)
		if on_floor:
			velocity.x = lerpf(velocity.x, want.x, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, want.z, minf(1.0, delta * 8.0))
		_leap_cd -= delta
		_tar_cd -= delta
		if _pounce > 0.0:
			# A tell before the spring (bible: "it sets its load down before it charges"): it stops, faces its
			# prey and gathers, so a pilgrim who reads it can step aside (polish pass, 3.1)
			_pounce -= delta
			velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
			velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
			var face := _pounce_dir if _pounce_kind == "charge" else dir   # a charge's lane is fixed as it is marked
			rotation.y = lerp_angle(rotation.y, atan2(face.x, face.z), minf(1.0, delta * 10.0))
			_show_wind(1.0 - _pounce / maxf(_pounce_total, 0.01))
			if _pounce <= 0.0:
				_show_wind(-1.0)
				if _pounce_kind == "charge":
					rotation.y = atan2(_pounce_dir.x, _pounce_dir.z)
					_charge = 1.1
					level.sfx("roar", 2, global_position, 0.9)
				elif on_floor:
					velocity = dir * 11.0 + Vector3(0, 6.5, 0)
					_cry("spider_hiss" if kind == "spider" else "shriek_%d" % (randi() % 4), 0)
		elif _prowl:
			pass   # (prowling a town's edge, it springs at nothing)
		elif kind == "brute":
			if on_floor and fd < 16.0 and fd > 4.0 and _leap_cd <= 0.0 and _charge <= 0.0:
				_leap_cd = randf_range(4.0, 6.0)
				_begin_pounce("charge", dir)
				level.sfx("roar", 0, global_position, 0.75)   # the warning: it sets its load down
		elif kind == "spider" and on_floor and fd > 4.5 and fd < 15.0 and _tar_cd <= 0.0 and _wind <= 0.0 \
				and _can_see(p.global_position + Vector3(0, 1.0 - _low(p), 0)):
			# The crawler spits tar from out of reach, and springs while its prey is held
			_tar_cd = randf_range(4.5, 6.5)
			_spit_tar(p)
		elif kind in ["rusher", "spider", "lurker", "elite"]:
			if on_floor and fd < (15.0 if spec.get("trait", "") == "leap" else 7.5) and fd > 2.0 and _leap_cd <= 0.0 and _buried < 0.5 and _wind <= 0.0 \
					and (kind != "rusher" or _stalk_go) and (not kind in RING_KINDS or FoeTactics.in_place(self, p)):
				_leap_cd = randf_range(2.0, 3.5) * (1.6 if kind == "elite" else 1.0)
				_begin_pounce("leap", dir)
				_cry("spider_hiss" if kind == "spider" else "growl_%d" % (randi() % 3), -3)   # it crouches, and you hear it
		# The winged ones cross open ground in a long low glide, and come down near
		if spec.get("wings", false):
			_wing_cd -= delta
			if _wing <= 0.0 and on_floor and fd > 20.0 and _wing_cd <= 0.0 and _wind <= 0.0 and not _prowl:
				_wing = clampf(fd / 13.0, 1.5, 4.0)
				_wing_cd = randf_range(10.0, 16.0)
				velocity.y = 6.5
				_cry("roar", 0)
			if _wing > 0.0:
				_wing -= delta
				velocity.x = dir.x * 13.0
				velocity.z = dir.z * 13.0
				if fd < 9.0:
					# Down in front of you, not on top of you
					_wing = 0.0
					velocity.x *= 0.3
					velocity.z *= 0.3
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * 20.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 20.0)
	if _wing > 0.0:
		velocity.y = maxf(velocity.y - 6.0 * delta, -1.5)
	else:
		velocity.y -= 22.0 * delta
	velocity += _knock - _knock_on
	_knock_on = _knock
	_knock = _knock.lerp(Vector3.ZERO, minf(1.0, delta * 6.0))
	var real_v := velocity
	velocity *= level.enemy_time
	_slide()
	velocity = real_v
	if is_on_wall():
		_claw_at_wall()
		_charge = 0.0
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = 0.0
	_air_t = 0.0 if is_on_floor() else _air_t + delta
	# Spiders climb what stands in their way; cats scramble over the low things
	if is_on_wall() and not frozen and may_climb():
		velocity.y = 4.5 if not cat else 3.0
	# The legs ripple with its pace
	var pace := Vector2(velocity.x, velocity.z).length()
	for leg in _legs:
		var ph: float = _t * (6.0 + pace * 2.0) + leg.phase
		if cat:
			leg.pivot.rotation.x = sin(ph) * minf(0.7, 0.1 + pace * 0.08)
		else:
			var amp := minf(0.4, 0.08 + pace * 0.05)
			leg.pivot.rotation.y = sin(ph) * amp
			leg.pivot.rotation.x = maxf(0.0, cos(ph)) * amp * -0.6
	if _scan:
		# In metres under its middle: a great one's grown body (see _grow_into_boss) is grown about its own
		# origin, which stays at its feet; only what was set at build time was shrunk for the growing
		_scan.position.y = -float(spec.radius) + _lift + _seat + float((SCANS[_sk][5] as Dictionary).get("lift", 0.0) if SCANS[_sk].size() > 5 else 0.0) * float(spec.size) - _buried * 1.6 * float(SCANS[_sk][1])
		_scan.visible = _buried < 0.95
		_scan_tick(pace)
		if _seat_t < SEAT_TIME:
			_seat_measure(delta)
		if _dust:
			_dust.emitting = _buried > 0.3 and pace > 1.0
	if _box:
		_box_tick(delta, pace)
	if _tail:
		_tail.rotation.x = -0.6 + sin(_t * 2.2) * 0.25
		_tail.rotation.y = sin(_t * 1.7) * 0.4
	if WPerf.on: _lap_mark("tail")
	_cat_tick(pace)
	if WPerf.on: _lap_mark("pose")   # (0.53: its drawn body posed, the dearest part of a beast's step; it was in "tail")
	if _body_node:
		_body_node.position.y = _lift - _buried * 1.6 * spec.size
		_body_node.visible = _buried < 0.95
		if _dust:
			_dust.emitting = _buried > 0.3 and pace > 1.0
	head.rotation.y = 0.0
	head.rotation.x = -asin(clampf((p.global_position.y + 1.3 - global_position.y) / maxf(dist, 0.1), -0.6, 0.6)) * 0.5
	_flash = maxf(0.0, _flash - delta * 5.0)
	_show_flash()
	_bar_tick(delta)
	if frozen or _prowl or level.completed or level.failing:
		return
	_attack_cd -= delta
	_cry_cd -= delta
	if variant == "box_cat" and _cry_cd <= 0.0 and dist < 45.0:
		_box_scream(2.0)
		_cry_cd = randf_range(1.2, 2.6)
	elif _cry_cd <= 0.0 and dist < 18.0 and _buried < 0.5:
		_cry_cd = randf_range(1.2, 3.0) if not cat else randf_range(3.5, 7.0)
		if cat:
			_cry("growl_%d" % (randi() % 3) if randf() < 0.5 else "shriek_%d" % (randi() % 4), -2)
		else:
			_cry("skitter" if randf() < 0.5 else "critter_%d" % (randi() % 3), -2)
	if kind == "howler":
		_howl_cd -= delta
		if _howl_cd <= 0.0 and not (body and body.silent) and dist < 18.0 and _can_see(p.global_position + Vector3(0, 1.3 - _low(p), 0)):
			_howl_cd = randf_range(5.0, 7.0)
			_howl(p)
	if kind == "elite" and _attack_cd <= 0.0 and dist < 22.0 and dist > 4.0 and _can_see(p.global_position + Vector3(0, 1.3 - _low(p), 0)) and _spit_wind <= 0.0:
		_attack_cd = randf_range(2.0, 3.0)
		_gather_spit(p, true)
		return
	var reach: float = 1.2 + spec.radius
	if _charge > 0.0:
		# A hauler's charge strikes as it comes, with no pause: the roar before it was the warning. It lands on one
		# who stays in its lane whatever its bite was doing (a bite's wait let a charge run through a pilgrim
		# unharmed, now and then; polish pass): once, for the charge ends with it.
		if dist < reach:
			_attack_cd = 1.4
			level.sfx("bite", -2, global_position)
			level.hurt_target(p, spec.bite * 1.8, global_position, "blunt")
			if p == level.player:
				level.player.velocity += dir * 14.0 + Vector3(0, 5, 0)
			_charge = 0.0
			_knock = -dir * 5.0
	elif _buried < 0.3:
		_bite_tick(delta, p, dist, dir, reach, 0.8 if kind != "brute" else 1.4, spec.bite)


## The howler's cry: it hurts what hears it close, and the forms near it come on faster a while.
func _howl(p: Node3D) -> void:
	level.sfx("howl", 2, global_position, randf_range(0.96, 1.04))   # its scream rings about 1.4 s, the act's length
	_sculpt_act(1.4)   # its head thrown forward, the jaw dropped
	head.set_flash(1.0)
	var d := global_position.distance_to(p.global_position)
	if d < 14.0:
		level.hurt_target(p, 10.0 * (1.0 - d / 16.0) + 4.0, global_position, "fire")   # (a scream leaves no wound)
		if p == level.player:
			level.player.shake(0.6)
	for e in level.enemies:
		if is_instance_valid(e) and e != self and e.is_alive() and e.global_position.distance_to(global_position) < 16.0:
			e._knock += (p.global_position - e.global_position).normalized() * 3.0
			e._leap_cd = 0.0


var _legs_m: Material
var _tail: Node3D
var _body_node: Node3D
var _lift := 0.0
var _dust: CPUParticles3D
## A scanned body is set down on its feet: over its first steps the lowest point of its skin is watched (skinned
## here, from the points that stand lowest), and the body moved so that point meets the ground. Its rest pose's
## bounds are not where a walk puts its feet, and a bone sits inside the foot, some way above the sole. Measured
## once for each kind of body, then kept.
var _seat := 0.0
var _seat_t := 0.0
var _seat_next := 0.0
var _seat_lows: Array = []
var _seat_pts: Array = []
const SEAT_TIME := 2.0
static var _seats := {}


func _seat_key() -> String:
	return "%s:%s:%s" % [_sk, str(spec.size), boss]


func _seat_measure(delta: float) -> void:
	var o: Dictionary = SCANS[_sk][5] if SCANS[_sk].size() > 5 else {}
	# Not for what flies, swims or lies under the sand, nor what has been set by hand
	if not o.get("bone_bounds", false) or o.get("by_long", false) or o.has("lift") or spec.get("wings", false) \
			or str(spec.get("role", "")) == "float":
		_seat_t = SEAT_TIME
		return
	if _seats.has(_seat_key()):
		_seat = float(_seats[_seat_key()])
		_seat_t = SEAT_TIME
		return
	if _buried > 0.0 or Game.ms() < _scan_busy or is_on_wall() or absf(velocity.y) > 1.0:
		return   # under the sand, in a swing, climbing or leaping: not how it stands
	# Stood on the ground (not every way of walking keeps the floor flag, so look down for it)
	var base := global_position.y - float(spec.radius)
	var down := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
		global_position, Vector3(global_position.x, base - 0.3, global_position.z), 1))
	if down.is_empty() or absf((down.position as Vector3).y - base) > 0.2:
		return
	_seat_t += delta
	if _seat_pts.is_empty():
		_seat_pts = _sole_points(_scan)
		if _seat_pts.is_empty():
			_seat_t = SEAT_TIME
			return
	_seat_next -= delta
	if _seat_next <= 0.0:
		_seat_next = 0.2
		var lo := _sole_low(_seat_pts)
		if lo < 1e8:
			_seat_lows.append(lo - (base + _seat))
	if _seat_t >= SEAT_TIME:
		if _seat_lows.size() >= 4:
			# Where its lowest point mostly is as it goes (a heel's dip or a lifted stride is not its stand)
			_seat_lows.sort()
			var tall := float(SCANS[_sk][1]) * float(spec.size)
			_seat = clampf(-float(_seat_lows[_seat_lows.size() / 2]), -tall * 0.4, tall * 0.4)
			_seats[_seat_key()] = _seat
		else:
			_seat_t = SEAT_TIME * 0.5   # too little seen yet: watch a while longer
		_seat_lows.clear()


## The points of a body's skin that could be its soles: those in the lowest quarter of it as it now stands (its
## rest may hold its legs up), with their bones and weights. [[mesh, skeleton, points, bones, weights, per point], ...]
static func _sole_points(top: Node3D) -> Array:
	var out := []
	var lo := INF
	var hi := -INF
	var parts := []
	for mi in top.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		var sk := mm.get_node_or_null(mm.skeleton) as Skeleton3D if mm.mesh else null
		if mm.mesh == null or mm.skin == null or sk == null:
			continue
		var shown := true
		var up: Node = mm
		while up and up != top:
			if up.is_queued_for_deletion() or up is Node3D and not (up as Node3D).visible:
				shown = false   # a part it does not wear (hidden, or on its way out)
			up = up.get_parent()
		if not shown:
			continue
		for si in mm.mesh.get_surface_count():
			var arr: Array = mm.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if v.is_empty() or arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / v.size()
			var ys := PackedFloat32Array()
			ys.resize(v.size())
			for i in v.size():
				var q := Vector3.ZERO
				var ws := 0.0
				for j in per:
					var wj := wts[i * per + j]
					var bi := bones[i * per + j]
					if wj <= 0.0 or bi >= mm.skin.get_bind_count():
						continue
					var bone := _skin_bone(mm.skin, sk, bi)
					if bone < 0:
						continue
					q += (sk.global_transform * sk.get_bone_global_pose(bone) * mm.skin.get_bind_pose(bi) * v[i]) * wj
					ws += wj
				ys[i] = q.y / ws if ws > 0.0 else INF
				if ws > 0.0:
					lo = minf(lo, ys[i])
					hi = maxf(hi, ys[i])
			parts.append([mm, sk, v, bones, wts, per, ys])
	if parts.is_empty() or lo == INF:
		return out
	var cut := lo + (hi - lo) * 0.25
	for pt in parts:
		var keep_v := PackedVector3Array()
		var keep_b := PackedInt32Array()
		var keep_w := PackedFloat32Array()
		var per: int = pt[5]
		var v: PackedVector3Array = pt[2]
		var ys: PackedFloat32Array = pt[6]
		for i in v.size():
			if ys[i] <= cut:
				keep_v.append(v[i])
				for j in per:
					keep_b.append((pt[3] as PackedInt32Array)[i * per + j])
					keep_w.append((pt[4] as PackedFloat32Array)[i * per + j])
		if not keep_v.is_empty():
			out.append([pt[0], pt[1], keep_v, keep_b, keep_w, per])
	return out


static func _skin_bone(skin: Skin, sk: Skeleton3D, bi: int) -> int:
	var bone := skin.get_bind_bone(bi)
	return sk.find_bone(skin.get_bind_name(bi)) if bone < 0 else bone


## The lowest of those points as the body now stands, in the world or in the space given (INF when it has none).
static func _sole_low(pts: Array, to := Transform3D()) -> float:
	var lo := INF
	for pt in pts:
		var mm: MeshInstance3D = pt[0]
		var sk: Skeleton3D = pt[1]
		if not is_instance_valid(mm) or not is_instance_valid(sk):
			continue
		var v: PackedVector3Array = pt[2]
		var bones: PackedInt32Array = pt[3]
		var wts: PackedFloat32Array = pt[4]
		var per: int = pt[5]
		var mats := {}
		for i in v.size():
			var q := Vector3.ZERO
			var ws := 0.0
			for j in per:
				var wj := wts[i * per + j]
				if wj <= 0.0:
					continue
				var bi := bones[i * per + j]
				if not mats.has(bi):
					var bone := _skin_bone(mm.skin, sk, bi) if bi < mm.skin.get_bind_count() else -1
					mats[bi] = null if bone < 0 else to * sk.global_transform * sk.get_bone_global_pose(bone) * mm.skin.get_bind_pose(bi)
				if mats[bi] == null:
					continue
				q += (mats[bi] as Transform3D) * v[i] * wj
				ws += wj
			if ws > 0.0:
				lo = minf(lo, q.y / ws)
	return lo


## Four legs and a long back under the head, a tail that will not keep still: a cat gone wrong.
## The Box Cat ("Box Cat" by mellting, CC-BY 4.0): a model of its own that hops as it runs.
var _box: Node3D

func _build_box_cat() -> void:
	head.visible = false
	var path := "res://assets/models/foes/box_cat/box_cat.glb"
	if not ResourceLoader.exists(path):
		_build_cat()
		head.visible = true
		return
	_box = Node3D.new()
	var m: Node3D = (FoeBody.kept(path) as PackedScene).instantiate()
	# Measured through the model's own nodes (its file shrinks it a hundredfold), then brought to about a metre
	if not _scan_bounds.has(path):
		var bb := AABB()
		var first := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = Arms._chain(mi, m) * (mi as MeshInstance3D).get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		_scan_bounds[path] = bb
	var b: AABB = _scan_bounds[path]
	var k := 0.97 * float(spec.size) / 0.55 / maxf(b.size.y, 0.0001)
	var c0 := b.get_center()
	# Turned about to face the way it runs, feet on the ground
	m.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), Vector3(-c0.x * k, -b.position.y * k, -c0.z * k))
	_box.add_child(m)
	_box.position.y = -float(spec.radius)
	add_child(_box)
	_box_tall = k * b.size.y
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# Its file draws it unlit and faintly glowing, so at night it shone white across the waste: lit like the rest
		for si in mm.mesh.get_surface_count():
			var mat := mm.get_active_material(si)
			if mat is StandardMaterial3D:
				if not _box_lit.has(mat):
					var lit := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					lit.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
					lit.emission_enabled = false
					lit.metallic = 0.0
					lit.roughness = 0.95
					lit.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
					_box_lit[mat] = lit
				mm.set_surface_override_material(si, _box_lit[mat])
	_box_hits()


## The Box Cat's way of going, all its own (its model has no bones): it hops, a hop to so much ground, so the hops
## keep time with its pace; it squashes as it lands and stretches at the top; it leans into its run and rocks side to
## side with each hop; at rest it breathes and now and then cocks its box of a head. Before a bite it crouches low
## over the wind-up, and it springs forward as the bite lands. Its squash is the model's alone (its hit parts keep
## their shape).
var _box_ph := 0.0
var _box_lunge := 0.0
var _box_base := Transform3D.IDENTITY
func _box_tick(delta: float, pace: float) -> void:
	var m := _box.get_child(0) as Node3D
	if _box_base == Transform3D.IDENTITY:
		_box_base = m.transform
	var run := minf(1.0, pace / 5.0)
	var hop_len := 0.9 * float(spec.size) / 0.55
	_box_ph = fposmod(_box_ph + delta * (pace / hop_len if pace > 0.3 else 0.0), 1.0)
	var arc := sin(_box_ph * PI)   # 0 on the ground, 1 at the top of the hop
	var crouch := 0.0
	if _wind > 0.0 and _wind_total > 0.0:
		crouch = SculptForm._sm(0.0, 1.0, 1.0 - _wind / _wind_total)   # gathering itself to spring
	_box_lunge = move_toward(_box_lunge, 0.0, delta * 3.0)
	var lunge := sin(minf(_box_lunge, 1.0) * PI)
	_box.position.y = -float(spec.radius) + arc * 0.16 * run + lunge * 0.12
	_box.position.z = lunge * 0.3
	_box.rotation.x = 0.16 * run + 0.25 * crouch - 0.2 * lunge
	var breathe := sin(_t * 2.4) * (1.0 - run)
	var tilt := sin(_t * 0.7) * sin(_t * 0.23) * 0.12 * (1.0 - run)
	_box.rotation.z = sin(_box_ph * TAU) * 0.1 * run + tilt
	# squash and stretch: flattened as it lands and in its crouch, drawn up at the top of the hop
	var land := (1.0 - smoothstep(0.0, 0.18, arc)) * run
	var sy := 1.0 + 0.07 * arc * run - 0.14 * land - 0.18 * crouch + 0.015 * breathe + 0.1 * lunge
	var sxz := 1.0 / sqrt(maxf(sy, 0.5))
	m.transform = Transform3D(Basis.from_scale(Vector3(sxz, sy, sxz)), Vector3.ZERO) * _box_base
	_box_follow()


## (0.52) The Box Cat's body, in shares of its height from its feet (measured from its model): a great box of a head
## on a small upright body, short legs and little arms. Its head is most of it.
const BOX_HEAD := [Vector3(0, 0.665, 0), Vector3(0.5, 0.43, 0.33)]    ## centre, size
const BOX_SKULL_R := 0.17     ## the round skull inside the box, and the brain in that (Anatomy.brain_of)
const BOX_HIPS := 0.2
const BOX_NECK := 0.45
const BOX_TRUNK_R := 0.11
const BOX_LEGS := [[Vector3(0.07, 0.2, 0), Vector3(0.07, 0.02, 0)], [Vector3(-0.07, 0.2, 0), Vector3(-0.07, 0.02, 0)]]
const BOX_LEG_R := 0.06
const BOX_ARMS := [[Vector3(0.16, 0.41, 0), Vector3(0.28, 0.3, 0.02)], [Vector3(-0.16, 0.41, 0), Vector3(-0.28, 0.3, 0.02)]]
const BOX_ARM_R := 0.045
static var _box_lit := {}     ## the model's own material -> the lit one every Box Cat wears
var _box_tall := 1.0          ## its height, in metres of its own (the box node's) measure
var _box_hb: AnimatableBody3D


## Where a shot lands on a Box Cat: its head and trunk, on the hit layer, riding its hop and sway (see
## past_posts: shots pass over its upright post, which stood in the air beside its little body and over its ears).
func _box_hits() -> void:
	var t := _box_tall
	var hb := AnimatableBody3D.new()
	hb.sync_to_physics = false
	hb.name = "Hits"
	hb.collision_layer = SculptForm.HIT_LAYER
	hb.collision_mask = 0
	hb.set_meta("foe", self)
	add_child(hb)
	_box_hb = hb
	var head := CollisionShape3D.new()
	head.name = "Hit"
	var bx := BoxShape3D.new()
	bx.size = (BOX_HEAD[1] as Vector3) * t
	head.shape = bx
	head.position = (BOX_HEAD[0] as Vector3) * t
	hb.add_child(head)
	# (its legs and arms are struck as every form's are, by its frame's limbs: Anatomy.leg_ray)
	for pt in [[Vector3(0, BOX_HIPS - 0.02, 0), Vector3(0, BOX_NECK, 0), BOX_TRUNK_R]]:
		var a: Vector3 = (pt[0] as Vector3) * t
		var b: Vector3 = (pt[1] as Vector3) * t
		var cs := CollisionShape3D.new()
		cs.name = "Hit"
		var c := CapsuleShape3D.new()
		c.radius = float(pt[2]) * t
		c.height = a.distance_to(b) + 2.0 * c.radius
		cs.shape = c
		cs.transform = SculptForm._hit_place(a, b)
		hb.add_child(cs)
	_box_follow()


func _box_follow() -> void:
	if _box_hb:
		_box_hb.transform = _box.transform
		_box_hb.collision_layer = SculptForm.HIT_LAYER if _alive and not hidden else 0


## Where its parts are, for its wounds (Anatomy.frame_of), when it has no drawn form or bones to ask: {} for any but a
## Box Cat. Its frame rides its hop and sway; its legs and arms are the little ones it has.
func anat_frame() -> Dictionary:
	if _box == null or not is_instance_valid(_box):
		return {}
	var t := _box.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * _box_tall), Vector3.ZERO)
	var limbs := []
	for l in BOX_LEGS:
		var a: Vector3 = t * (l[0] as Vector3)
		var b: Vector3 = t * (l[1] as Vector3)
		limbs.append({"at": [a, a.lerp(b, 0.5), b, b], "r": BOX_LEG_R * _box_tall * _box.global_basis.get_scale().x, "leg": true})
	for l in BOX_ARMS:
		var a: Vector3 = t * (l[0] as Vector3)
		var b: Vector3 = t * (l[1] as Vector3)
		limbs.append({"at": [a, a.lerp(b, 0.5), b, b], "r": BOX_ARM_R * _box_tall * _box.global_basis.get_scale().x, "leg": false})
	var c: Vector3 = BOX_HEAD[0]
	var fr := Anatomy._frame(t * Vector3(0, BOX_HIPS, 0), t * Vector3(0, BOX_NECK, 0), t * c, _box.global_basis.z.normalized(), limbs)
	var hd := (BOX_HEAD[1] as Vector3).z * 0.5
	fr.skull = [t * (c - Vector3(0, 0, hd * 0.6)), t * (c + Vector3(0, 0, hd * 0.6))]
	fr.head = fr.skull[0]
	fr.head_r = BOX_SKULL_R * _box_tall * _box.global_basis.get_scale().x
	fr.head_up = _box.global_basis.y.normalized()
	return fr


## A body of its own, scanned, in place of the drawn one: brought to its height, feet on the ground, walking as it goes.
var _scan: Node3D
var _scan_anim: AnimationPlayer

var _scan_bone := -1
var _scan_skel: Skeleton3D
var _scan_legs: LegStepper   ## a scanned body's legs stepped for it (SCANS "legs"), its clip having no walk
var _scan_walk := ""
var _scan_idle := ""
var _scan_gait := ""

func _build_scan(cs: CollisionShape3D) -> void:
	var sc: Array = SCANS[_sk]
	if not ResourceLoader.exists(sc[0]):
		return
	var opt: Dictionary = sc[5] if sc.size() > 5 else {}
	if opt.has("sculpt") and SculptForm.ready_for(str(opt.sculpt)):
		_build_scan_form(cs, sc, opt)
		return
	var with_head: bool = sc.size() > 5 and not bool(opt.get("own_head", false))
	head.visible = with_head
	for c in get_children():
		if c is MeshInstance3D:   # the unseen's own bent-light body gives way
			(c as MeshInstance3D).visible = false
	var m: Node3D = (FoeBody.kept(sc[0]) as PackedScene).instantiate()
	if opt.get("only_skinned", false):
		# The model came as a scene (the widow on her rock, with leaves and egg sacs): only the beast is kept
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).skin == null:
				mi.get_parent().remove_child(mi)
				mi.free()
	if not _scan_bounds.has(sc[0]):
		var bb := AABB()
		var first := true
		var sks := m.find_children("*", "Skeleton3D", true, false)
		if opt.get("bone_bounds", false) and not sks.is_empty():
			# Its skin's stored bounds are not where it stands: measured by skinning its points as they rest
			bb = _skinned_bounds(m)
		else:
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				var a: AABB = Arms._chain(mi, m) * (mi as MeshInstance3D).get_aabb()
				bb = a if first else bb.merge(a)
				first = false
		_scan_bounds[sc[0]] = bb
	var b: AABB = _scan_bounds[sc[0]]
	# A great one is grown afterwards (see _grow_into_boss); its shape for collision is set here at full size
	var g := float(spec.get("grow", 1.0)) if boss != "" else 1.0
	var tall := float(sc[1]) * float(spec.size)
	var k := tall / maxf(b.size.y, 0.001)
	if opt.get("by_long", false):
		# A long thing (the worm) is sized by its length; its height is what that leaves
		k = tall / maxf(maxf(b.size.x, b.size.z), 0.001)
		tall = b.size.y * k
	var c0 := b.get_center()
	# A scan faces +Z, as a form does when it walks
	var turn := Basis(Vector3.UP, float(opt.get("turn", 0.0)))
	m.transform = Transform3D(turn.scaled(Vector3.ONE * k), turn * Vector3(-c0.x * k, -b.position.y * k, -c0.z * k))
	m.position += (opt.get("shift", Vector3.ZERO) as Vector3) * tall
	_scan = Node3D.new()
	_scan.add_child(m)
	_scan.position.y = -float(spec.radius) / g + float(opt.get("lift", 0.0)) * float(spec.size) / g
	add_child(_scan)
	for h in opt.get("hide", []):
		for n in m.find_children(str(h), "Node3D", true, false):
			n.queue_free()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if opt.has("coat") and mm.mesh:
			# A coat of its own colour in place of the model's markings, keeping the hair's lie
			for si in mm.mesh.get_surface_count():
				var sm := mm.mesh.surface_get_material(si)
				if sm is StandardMaterial3D and sm.resource_name == str(opt.coat[0]):
					var t := (sm as StandardMaterial3D).duplicate() as StandardMaterial3D
					t.albedo_texture = null
					t.albedo_color = opt.coat[1]
					mm.set_surface_override_material(si, t)
		if opt.has("tint") and mm.mesh:
			# Tinted to its land: ash, sand, basalt, tar
			for si in mm.mesh.get_surface_count():
				var sm := mm.mesh.surface_get_material(si)
				if sm is StandardMaterial3D and mm.get_surface_override_material(si) == null:
					var t := (sm as StandardMaterial3D).duplicate() as StandardMaterial3D
					t.albedo_color = t.albedo_color * (opt.tint as Color)
					mm.set_surface_override_material(si, t)
	var aps := m.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		_scan_anim = aps[0]
		if opt.has("moves") and ResourceLoader.exists(str(opt.moves)) and not _scan_anim.has_animation_library("moves"):
			# Clips it lacks, baked onto its own bones from another body (see SCANS)
			_scan_anim.add_animation_library("moves", FoeBody.kept(str(opt.moves)))
		var names := _scan_anim.get_animation_list()
		_scan_walk = str(sc[2]) if sc[2] is String and str(sc[2]) != "" else str(names[int(sc[2]) if sc[2] is int else 0])
		_scan_idle = str(opt.get("idle", ""))
		for an in [_scan_walk, _scan_idle]:
			if an != "" and _scan_anim.has_animation(an):
				_scan_anim.get_animation(an).loop_mode = Animation.LOOP_LINEAR
		_scan_gait = ""
		_scan_play(_scan_walk)
		_scan_anim.seek(randf() * _scan_anim.get_animation(_scan_walk).length, true)
	var hp: Vector2 = sc[4]
	head.position = Vector3(0, tall * hp.x - float(spec.radius), tall * hp.y)
	if with_head:
		head.scale = Vector3.ONE * float(opt.get("head_k", 0.6))
	elif opt.has("weak_k"):
		# Its own head kept, the unseen Speeb's head sized to it: the mark a head shot must come near
		head.scale = Vector3.ONE * float(opt.weak_k)
	# Its skeleton, for its head bone and for the pace of its walk (Stride)
	var sks := m.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		_scan_skel = sks[0]
		if opt.has("feet"):
			# (its walk's way, given in the model's own frame, is told to Stride in the skeleton's)
			var rel := m.global_transform.affine_inverse() * _scan_skel.global_transform if m.is_inside_tree() else Transform3D()
			var ah: Vector3 = opt.get("feet_ahead", Vector3.ZERO)
			Stride.set_feet(_scan_skel, opt.feet, rel.basis.inverse() * ah if ah != Vector3.ZERO else Vector3.ZERO)
		if opt.has("legs"):
			_scan_legs = LegStepper.new()
			_scan_skel.add_child(_scan_legs)
			_scan_legs.face = self
			# its feet on the ground under each, where the land is known; else level with where it stands
			_scan_legs.ground_at = func(x: float, z: float) -> float:
				# (not the land far over its head, in a deep vault or the Tenth Hall: there, level with where it stands)
				var tr = level.get("terrain")
				var feet := global_position.y - float(spec.radius)
				var gy: float = float(tr.height_at(x, z)) if tr != null and tr.has_method("height_at") else feet
				return gy if absf(gy - feet) < 20.0 else feet
			if not _scan_legs.find_legs(int(opt.legs)):
				_scan_legs.queue_free()
				_scan_legs = null
	if opt.has("bone"):
		if _scan_skel:
			_scan_bone = _scan_skel.find_bone(str(opt.bone))
			if _scan_bone >= 0 and opt.get("shrink", false):
				_scan_skel.set_bone_pose_scale(_scan_bone, Vector3.ONE * 0.05)
				# Its own head's scale gives way in every clip, so the shrink holds
				var hpath := "%s:%s" % [str(_scan_anim.get_node(_scan_anim.root_node).get_path_to(_scan_skel)), str(opt.bone)] if _scan_anim else ""
				if _scan_anim:
					for an in _scan_anim.get_animation_list():
						var a := _scan_anim.get_animation(an)
						for t in range(a.get_track_count() - 1, -1, -1):
							if a.track_get_type(t) == Animation.TYPE_SCALE_3D and str(a.track_get_path(t)) == hpath:
								a.remove_track(t)
	# Struck anywhere up its height, not only about the feet
	var r := float(spec.radius)
	var cap := CapsuleShape3D.new()
	cap.radius = r
	cap.height = maxf(2.0 * r, tall * g * (0.75 if hp.y > 0.3 else 1.0))
	cs.shape = cap
	cs.position.y = -r + cap.height * 0.5
	if opt.has("hits"):
		_add_hits(opt.hits, g, float(spec.size) / g if opt.get("hits_k", false) else 1.0)
	if boss != "" and _scan_skel:
		_fit_bone_hits(m)


## A great one drawn in code (SCANS "sculpt"): a SculptForm in place of the scanned body, sized and set as a scan
## is, its bones struck as a scan's are (_fit_bone_hits), posed by its own gaits and its own slam (_scan_tick,
## _scan_strike) and always drawn as itself, near or far.
var _scan_form: SculptForm
var _scan_strike_ms := 1.0


func _build_scan_form(cs: CollisionShape3D, sc: Array, opt: Dictionary) -> void:
	head.visible = false
	for c in get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	var fk := str(opt.sculpt)
	var f := SculptForm.new()
	f.keep_near = true
	f.setup(fk, 1.0)
	var g := float(spec.get("grow", 1.0)) if boss != "" else 1.0
	# its height at size 1 (its body's, not its raised parts': the pot is over it), given or measured
	var rest_tall := float(opt.get("sculpt_tall", 0.0))
	var bb := _skinned_bounds(f) if rest_tall <= 0.0 else AABB()
	if rest_tall <= 0.0:
		rest_tall = bb.size.y
	var tall := float(sc[1]) * float(spec.size)
	var k := tall / maxf(rest_tall, 0.001)
	if opt.get("by_long", false):
		# a long thing (the worm) is sized by its length; its height is what that leaves
		k = tall / maxf(maxf(bb.size.x, bb.size.z), 0.001)
		tall = bb.size.y * k
	f.scale = Vector3.ONE * k
	_scan = Node3D.new()
	_scan.add_child(f)
	# (a scan's "lift" set its file's feet to the ground; a form stands on its own)
	_scan.position.y = -float(spec.radius) / g + float(opt.get("sculpt_lift", 0.0)) * float(spec.size) / g
	add_child(_scan)
	f.ground_at = _ground_fn()
	if opt.has("tint") and not opt.has("sculpt_own"):
		# tinted to its land, as a scan's is: its hide's colour only (a kind drawn for its land already wears it)
		var m := (FormCrowd.skin_material(fk).duplicate() as ShaderMaterial)
		m.set_shader_parameter("hide", (SculptForm.data(fk).get("hide", Color(1, 1, 1)) as Color) * (opt.tint as Color))
		f.mesh.material_override = m
	_scan_form = f
	_scan_skel = f.skel
	_scan_bone = f.skel.find_bone("head")
	var hp: Vector2 = sc[4]
	head.position = Vector3(0, tall * hp.x - float(spec.radius), tall * hp.y)
	var r := float(spec.radius)
	var capsh := CapsuleShape3D.new()
	capsh.radius = r
	capsh.height = maxf(2.0 * r, tall * g * (0.75 if hp.y > 0.3 else 1.0))
	cs.shape = capsh
	cs.position.y = -r + capsh.height * 0.5
	if opt.has("hits"):
		_add_hits(opt.hits, g, float(spec.size) / g if opt.get("hits_k", false) else 1.0)
	if boss != "":
		_fit_bone_hits(f)


## (0.52) A great one is struck where its body is, as it is posed: a capsule about each of its bones' share of its
## skin, measured once at rest (the main axis of the points each bone carries most), on a moving body on the hit
## layer that follows the bones every frame. Before, a great one was one upright post of its radius: the Sand
## Choir's long worm was struck in the air about its middle and not along its body or at its head.
## Shots pass over the post of a great one that has these (past_posts), so only its body is struck.
const SHELL_TURNS := ["bullet", "shot", "blade"]   ## what a great one's shell turns; blasts, fire and heavy blows are not turned
static var shell_rang := 0   ## (for the tests) blows a shell turned
static var shell_gaps := 0   ## (for the tests) blows that found a gap
var _shell_ring_ms := 0
const BONE_HIT_MIN := 0.015   ## a bone carrying less of its skin than this gives its points to its parent's
const BONE_HIT_MOST := 28     ## at most this many capsules
const BONE_HIT_R := 0.85      ## a capsule's radius takes in this share of its points
static var _bone_hit_fits := {}   ## a model's path -> its capsules [bone, a, b, radius] in each bone's rest space
var _bone_hits := []          ## [shape, bone, a, b, radius in the skeleton's measure]
var _bone_hit_body: AnimatableBody3D


func _fit_bone_hits(m: Node3D) -> void:
	var path: String = SCANS[_sk][0] if not _scan_form else "sculpt:" + _scan_form.kind
	if not _bone_hit_fits.has(path):
		var opt: Dictionary = SCANS[_sk][5]
		if _scan_form:   # (drawn in code: its head bone is "head", and it already faces +Z)
			_bone_hit_fits[path] = _measure_bone_hits(m, _scan_skel, "head", 0.0)
		else:
			_bone_hit_fits[path] = _measure_bone_hits(m, _scan_skel, str(opt.get("bone", "")), float(opt.get("turn", 0.0)))
	var fits: Array = _bone_hit_fits[path]
	if fits.is_empty():
		return
	var hb := AnimatableBody3D.new()
	hb.sync_to_physics = false
	hb.name = "Hits"
	hb.collision_layer = SculptForm.HIT_LAYER
	hb.collision_mask = 0
	hb.set_meta("foe", self)
	add_child(hb)
	_bone_hit_body = hb
	for f in fits:
		var cs := CollisionShape3D.new()
		cs.name = "Hit"
		var c := CapsuleShape3D.new()
		c.radius = 0.1
		c.height = 0.3
		cs.shape = c
		hb.add_child(cs)
		_bone_hits.append([cs, int(f[0]), f[1], f[2], float(f[3]), f[4], Vector3.ZERO, Vector3.ZERO])


## Its capsules, from its skin at rest: each point goes to the bone that carries most of it, a bone with too few
## points gives them to its parent, and each bone's points are fitted with a capsule along their longest way.
static func _measure_bone_hits(m: Node3D, sk: Skeleton3D, head_bone := "", turn := 0.0) -> Array:
	var pts := {}   # bone -> Array of points, in the skeleton's rest space (an Array: a packed one would be copied)
	var total := 0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		if mm.mesh == null or mm.skin == null or mm.get_node_or_null(mm.skeleton) != sk:
			continue
		var skin := mm.skin
		for si in mm.mesh.get_surface_count():
			var arr: Array = mm.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones = arr[Mesh.ARRAY_BONES]
			var wts = arr[Mesh.ARRAY_WEIGHTS]
			if bones == null or wts == null or v.is_empty():
				continue
			var per: int = (bones.size() / v.size())
			for i in range(0, v.size(), 2):
				var p: Vector3 = v[i]
				var sum := Vector3.ZERO
				var wsum := 0.0
				var top := -1
				var top_w := 0.0
				for j in per:
					var bi: int = bones[i * per + j]
					var wj: float = wts[i * per + j]
					if wj <= 0.0 or bi >= skin.get_bind_count():
						continue
					var bone := skin.get_bind_bone(bi)
					if bone < 0:
						bone = sk.find_bone(skin.get_bind_name(bi))
					if bone < 0:
						continue
					sum += (sk.get_bone_global_rest(bone) * skin.get_bind_pose(bi) * p) * wj
					wsum += wj
					if wj > top_w:
						top_w = wj
						top = bone
				if top < 0 or wsum <= 0.0:
					continue
				if not pts.has(top):
					pts[top] = []
				(pts[top] as Array).append(sum / wsum)
				total += 1
	if total == 0:
		return []
	# Too few points for a bone of their own: to its parent (the smallest first, so that a chain gathers upward)
	var floor_n := int(ceil(total * BONE_HIT_MIN))
	while true:
		var small := -1
		for b in pts:
			if (pts[b] as Array).size() < floor_n and sk.get_bone_parent(b) >= 0 and (small < 0 or (pts[b] as Array).size() < (pts[small] as Array).size()):
				small = b
		if small < 0:
			if pts.size() <= BONE_HIT_MOST:
				break
			floor_n = int(floor_n * 1.5) + 1
			continue
		var up := sk.get_bone_parent(small)
		if not pts.has(up):
			pts[up] = []
		(pts[up] as Array).append_array(pts[small])
		pts.erase(small)
	var out := []
	for b in pts:
		var ps: Array = pts[b]
		if ps.size() < 4:
			continue
		var c := Vector3.ZERO
		for q: Vector3 in ps:
			c += q
		c /= ps.size()
		# Its longest way: the first axis of its spread, by a few rounds of the power method
		var xx := 0.0; var xy := 0.0; var xz := 0.0; var yy := 0.0; var yz := 0.0; var zz := 0.0
		for q: Vector3 in ps:
			var d := q - c
			xx += d.x * d.x; xy += d.x * d.y; xz += d.x * d.z
			yy += d.y * d.y; yz += d.y * d.z; zz += d.z * d.z
		var ax := Vector3(1, 0.7, 0.3).normalized()
		for it in 12:
			var n := Vector3(xx * ax.x + xy * ax.y + xz * ax.z, xy * ax.x + yy * ax.y + yz * ax.z, xz * ax.x + yz * ax.y + zz * ax.z)
			if n.length() < 1e-9:
				break
			ax = n.normalized()
		var lo := INF
		var hi := -INF
		var off := PackedFloat32Array()
		for q: Vector3 in ps:
			var t := (q - c).dot(ax)
			lo = minf(lo, t)
			hi = maxf(hi, t)
			off.append(((q - c) - ax * t).length())
		off.sort()
		var r: float = maxf(off[int((off.size() - 1) * BONE_HIT_R)], 0.001)
		# (the capsule's round ends reach to the points' ends)
		var a_t := minf(lo + r, (lo + hi) * 0.5)
		var b_t := maxf(hi - r, (lo + hi) * 0.5)
		var rest := sk.get_bone_global_rest(b).affine_inverse()
		out.append([b, rest * (c + ax * a_t), rest * (c + ax * b_t), r, [], c])
	_tag_bone_hits(out, m, sk, head_bone, turn)
	return out


## Where on the body each capsule is, for a great one's shell: "head" (about its head bone, or the one furthest
## ahead), "high" and "low" (the top and bottom third of its height), "thick" and "thin" (against its thickest
## part: thin is a limb, a joint, a tail), and "body" (all but the head).
static func _tag_bone_hits(out: Array, m: Node3D, sk: Skeleton3D, head_bone: String, turn: float) -> void:
	if out.is_empty():
		return
	var to_m := Arms._chain(sk, m)
	var ahead := Basis(Vector3.UP, turn).inverse() * Vector3(0, 0, 1)
	var lo := INF
	var hi := -INF
	var most_r := 0.0
	for f in out:
		var c: Vector3 = to_m * (f[5] as Vector3)
		lo = minf(lo, c.y - float(f[3]))
		hi = maxf(hi, c.y + float(f[3]))
		most_r = maxf(most_r, float(f[3]))
	var hb := sk.find_bone(head_bone) if head_bone != "" else -1
	var head_at := to_m * sk.get_bone_global_rest(hb).origin if hb >= 0 else Vector3.ZERO
	var head_i := -1
	var best := INF
	for i in out.size():
		var c: Vector3 = to_m * (out[i][5] as Vector3)
		var score := c.distance_to(head_at) if hb >= 0 else -c.dot(ahead)
		if score < best:
			best = score
			head_i = i
	for i in out.size():
		var f: Array = out[i]
		var c: Vector3 = to_m * (f[5] as Vector3)
		var y := (c.y - lo) / maxf(hi - lo, 0.001)
		var tags: Array = []
		tags.append("head" if i == head_i else "body")
		if y > 0.62:
			tags.append("high")
		elif y < 0.38:
			tags.append("low")
		tags.append("thin" if float(f[3]) < most_r * 0.5 else "thick")
		f[4] = tags
		f.resize(5)


## (0.52) What a great one's insides do. It is hardy (Anatomy.HARDY): no one wound fells it. A blow to what would
## fell a lesser form (its brain, its heart, its spine, every leg of a spider) is a deep wound instead: it loses
## GREAT_VITAL of its life and reels, and its body is whole again for the next. Stunned (a skull, a cord), it reels.
const GREAT_VITAL := 0.12
const GREAT_BLEED := 0.5      ## of its blood lost, the share of its life it loses
const GREAT_REEL_MOST := 2.5
static var great_vitals := 0  ## (for the tests)

var _great_reel_ms := -100000

func _great_wounds() -> void:
	if body.out_t > 0.0:
		# (not again for a while: a stream of head shots does not hold it reeling)
		if Game.ms() - _great_reel_ms > 6000:
			_great_reel_ms = Game.ms()
			_stagger = maxf(_stagger, minf(body.out_t, GREAT_REEL_MOST))
		body.out_t = 0.0
	if body.dead or body.nerve or body.cut:
		great_vitals += 1
		hp -= max_hp * GREAT_VITAL
		_stagger = maxf(_stagger, 1.5)
		level.sfx("great_roar", 4, global_position, 1.1)
		var h := body.hardy
		body = Anatomy.Body.new(kind)
		body.hardy = h


## Where a great one's parts are now, from its hit capsules (Anatomy.frame_of): its head where its weak point is, its
## trunk the thick capsules from nearest its head (neck) to furthest (hips), its limbs the thin ones.
func great_frame() -> Dictionary:
	if _bone_hits.is_empty() or not is_instance_valid(_bone_hit_body):
		return {}
	var wp := weak_point()
	var hd: Vector3 = wp[0] if not wp.is_empty() else global_position
	var tr := _bone_hit_body.global_transform
	var trunk := []
	var thin := []
	for h in _bone_hits:
		var tags: Array = h[5]
		if tags.has("head"):
			continue
		var a: Vector3 = tr * (h[6] as Vector3)
		var b: Vector3 = tr * (h[7] as Vector3)
		(thin if tags.has("thin") else trunk).append([a, b, (h[0].shape as CapsuleShape3D).radius, tags.has("low")])
	if trunk.is_empty():
		trunk = thin
		thin = []
	if trunk.is_empty():
		return {}
	var neck: Vector3 = trunk[0][0]
	var hips: Vector3 = trunk[0][0]
	for c in trunk:
		for p in [c[0], c[1]]:
			if (p as Vector3).distance_to(hd) < neck.distance_to(hd):
				neck = p
			if (p as Vector3).distance_to(hd) > hips.distance_to(hd):
				hips = p
	var mid := hips.lerp(neck, 0.5)
	var limbs := []
	for c in thin:
		var a: Vector3 = c[0]
		var b: Vector3 = c[1]
		if b.distance_to(mid) < a.distance_to(mid):
			var t := a
			a = b
			b = t
		limbs.append({"at": [a, a.lerp(b, 0.5), b, b], "r": float(c[2]), "leg": bool(c[3])})
	return Anatomy._frame(hips, neck, hd, global_transform.basis.z.normalized(), limbs)


## Where a blow went in (its first way's entry), as the tags of the nearest of its capsules; [] if none is known.
func _struck_tags(ways: Array) -> Array:
	if _bone_hits.is_empty() or ways.is_empty() or not is_instance_valid(_bone_hit_body):
		return []
	var at: Vector3 = _bone_hit_body.to_local(ways[0][0])
	var best := INF
	var tags: Array = []
	for h in _bone_hits:
		var a: Vector3 = h[6]
		var b: Vector3 = h[7]
		var ab := b - a
		var t := clampf((at - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var d := at.distance_to(a + ab * t) - (h[0].shape as CapsuleShape3D).radius
		if d < best:
			best = d
			tags = h[5]
	return tags


static func _has_any(tags: Array, want: Array) -> bool:
	for t in want:
		if tags.has(t):
			return true
	return false


## Its capsules follow its bones as it is posed.
func _follow_bone_hits() -> void:
	if _bone_hits.is_empty() or not is_instance_valid(_scan_skel) or not _scan_skel.is_inside_tree():
		return
	_bone_hit_body.collision_layer = SculptForm.HIT_LAYER if _alive and not hidden else 0
	var to_hb := _bone_hit_body.global_transform.affine_inverse() * _scan_skel.global_transform
	var k := to_hb.basis.get_scale().x
	for h in _bone_hits:
		var t: Transform3D = to_hb * _scan_skel.get_bone_global_pose(int(h[1]))
		var a: Vector3 = t * (h[2] as Vector3)
		var b: Vector3 = t * (h[3] as Vector3)
		var cs := h[0] as CollisionShape3D
		var c := cs.shape as CapsuleShape3D
		var r: float = float(h[4]) * k
		var ht := maxf(a.distance_to(b) + 2.0 * r, 2.0 * r + 0.01)
		if absf(c.radius - r) > 0.01 * r or absf(c.height - ht) > 0.01 * ht:
			c.radius = r
			c.height = ht
		cs.transform = SculptForm._hit_place(a, b)
		h[6] = a
		h[7] = b


## A ray's first strike, past the upright post of any foe whose drawn body has hit parts of its own (a "Hits" body on
## the hit layer that follows its pose): the post is only what it stands and is pushed by, so a shot that would meet it
## in the air beside a man, above a beast's back or beside a Box Cat flies on to the body itself, or past it (0.52:
## measured by debug_anataudit, a man was struck some 32 cm before his skin, and a shot a hand beside him still struck).
## Its legs and arms are struck by its frame's limbs (Anatomy.leg_ray), as before. blow: a swing of a blade or a club,
## which sweeps where its one ray does not, still meets a lesser form's post; only a great one's is passed over.
static func past_posts(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D, blow := false) -> Dictionary:
	var r := space.intersect_ray(q)
	for i in 4:
		if r.is_empty() or not (r.collider is LesserSpeeb) or not (r.collider as LesserSpeeb)._struck_by_parts() \
				or (blow and (r.collider as LesserSpeeb).boss == ""):
			return r
		var ex := q.exclude
		ex.append((r.collider as LesserSpeeb).get_rid())
		q.exclude = ex
		r = space.intersect_ray(q)
	return r


## The kinds whose hit parts do not yet keep up with their drawn bodies (the flyers' bob, the sea forms' swell: a shot at
## a Mite or a Weed Eel met none of them, debug_anataudit): their post still takes the shot.
const POST_STANDS := ["spitter", "swarm", "mite", "serpent", "lampeater"]

func _struck_by_parts() -> bool:
	# (a great one's bone-following capsules, _fit_bone_hits; any other form's drawn parts)
	return not _bone_hits.is_empty() or (get_node_or_null("Hits") != null and (boss != "" or not kind in POST_STANDS))


## A long body is struck where it is, not only up a post through its middle: its own shapes, measured from its
## posed silhouette (see SCANS), in metres at the form's size with the ground at 0 and its head ahead (+Z).
## ["capsule", radius, from, to], ["sphere", radius, centre], ["box", size, centre].
func _add_hits(hits: Array, g: float, k := 1.0) -> void:
	var lift := Vector3(0, -float(spec.radius) / g + float((SCANS[_sk][5] as Dictionary).get("lift", 0.0)) * float(spec.size) / g, 0)
	for h in hits:
		var cs := CollisionShape3D.new()
		cs.name = "Hit"
		match str(h[0]):
			"capsule":
				var a: Vector3 = (h[2] as Vector3) * k
				var b: Vector3 = (h[3] as Vector3) * k
				var c := CapsuleShape3D.new()
				c.radius = float(h[1]) * k
				c.height = maxf(a.distance_to(b) + 2.0 * c.radius, 2.0 * c.radius + 0.01)
				cs.shape = c
				var mid := (a + b) * 0.5
				var up := (b - a).normalized() if a.distance_to(b) > 0.001 else Vector3.UP
				var side := up.cross(Vector3.RIGHT) if absf(up.dot(Vector3.RIGHT)) < 0.9 else up.cross(Vector3.FORWARD)
				cs.transform = Transform3D(Basis(side.cross(up).normalized(), up, side.normalized()).orthonormalized(), mid + lift)
			"sphere":
				var sp := SphereShape3D.new()
				sp.radius = float(h[1]) * k
				cs.shape = sp
				cs.position = (h[2] as Vector3) * k + lift
			"box":
				var bx := BoxShape3D.new()
				bx.size = (h[1] as Vector3) * k
				cs.shape = bx
				cs.position = (h[2] as Vector3) * k + lift
		# A shape that reaches the ground would stand the whole body on it, lifting it clear of the floor:
		# each is kept a hand above its feet (the body's own post stands it)
		var low := cs.position.y
		match str(h[0]):
			"capsule":
				var hh: float = (cs.shape as CapsuleShape3D).height * 0.5
				var r: float = (cs.shape as CapsuleShape3D).radius
				low -= absf(cs.transform.basis.y.normalized().y) * (hh - r) + r
			"sphere":
				low -= (cs.shape as SphereShape3D).radius
			"box":
				low -= (cs.shape as BoxShape3D).size.y * 0.5
		var floor_y := -float(spec.radius) + 0.12
		if low < floor_y:
			cs.position.y += floor_y - low
		add_child(cs)


## The true bounds of a skinned model at rest: each point carried by its bones, as the skin would draw it.
static func _skinned_bounds(m: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		if mm.mesh == null:
			continue
		var sk := mm.get_node_or_null(mm.skeleton) as Skeleton3D
		var skin := mm.skin
		var to_m := Arms._chain(mm, m)
		for si in mm.mesh.get_surface_count():
			var arr: Array = mm.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones = arr[Mesh.ARRAY_BONES]
			var wts = arr[Mesh.ARRAY_WEIGHTS]
			var per := 4 if bones == null or v.is_empty() else (bones as Array).size() / v.size() if bones is Array else (bones as PackedInt32Array).size() / v.size()
			for i in range(0, v.size(), 3):
				var p: Vector3 = v[i]
				var q := to_m * p
				if sk and skin and bones != null and wts != null:
					var sum := Vector3.ZERO
					var wsum := 0.0
					for j in per:
						var bi: int = bones[i * per + j]
						var wj: float = wts[i * per + j]
						if wj <= 0.0 or bi >= skin.get_bind_count():
							continue
						var bone := skin.get_bind_bone(bi)
						if bone < 0:
							bone = sk.find_bone(skin.get_bind_name(bi))
						if bone < 0:
							continue
						sum += (sk.get_bone_global_rest(bone) * skin.get_bind_pose(bi) * p) * wj
						wsum += wj
					if wsum > 0.0:
						q = Arms._chain(sk, m) * (sum / wsum)
				bb = AABB(q, Vector3.ZERO) if first else bb.expand(q)
				first = false
	return bb


var _scan_busy := 0   ## until when (msec) its own swing is playing


## A scanned body with a swing of its own (SCANS "strike": [clip, when the blow lands]) swings it, timed so the
## blade comes down as the wind-up ends.
func _scan_strike(wind: float) -> void:
	if _scan_form:
		# its own strike gait, timed so the blow comes down (a little past the middle of it) as the wind-up ends
		_scan_strike_ms = 1000.0 * maxf(wind, 0.3) / 0.56
		_scan_busy = Game.ms() + int(_scan_strike_ms)
		return
	if not _scan_anim or SCANS[_sk].size() < 6 or not (SCANS[_sk][5] as Dictionary).has("strike"):
		return
	var st: Array = SCANS[_sk][5].strike
	if not _scan_anim.has_animation(str(st[0])):
		return
	var sp := clampf(float(st[1]) / maxf(wind, 0.05), 0.6, 2.5)
	_scan_gait = str(st[0])
	_scan_anim.play(str(st[0]), 0.1)
	_scan_anim.speed_scale = sp
	_scan_busy = Game.ms() + int(1000.0 * _scan_anim.get_animation(str(st[0])).length / sp)


var _pose_every := 1   ## how often a scanned body is posed: every frame near and in sight, less far off or unseen
var _scan_dt := 0.0
var _scan_n := 0


## A scanned body near and in sight is posed by the engine each frame; far off or out of sight it is stepped
## here every few physics steps instead, as the bodies in parts are (FoeBody.anim_every). A raid's forty
## scanned bodies were each posed every frame wherever they stood (0.44).
func _scan_pose(delta: float) -> void:
	if _pose_every <= 1 or not _alive:   # (fallen, it is left to the engine as it always was)
		if _scan_anim.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE:
			if _scan_dt > 0.0:
				_scan_anim.advance(_scan_dt)
			_scan_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
			_scan_dt = 0.0
			_scan_n = 0
		return
	if _scan_anim.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
		_scan_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_scan_dt += delta
	_scan_n += 1
	if _scan_n >= _pose_every:
		var t0 := Time.get_ticks_usec() if WPerf.on else 0
		_scan_anim.advance(_scan_dt)
		if WPerf.on:
			WPerf.add("foe.scanpose", Time.get_ticks_usec() - t0)
		_scan_dt = 0.0
		_scan_n = 0


func _scan_play(an: String) -> void:
	if _scan_anim and an != "" and an != _scan_gait and _scan_anim.has_animation(an):
		_scan_gait = an
		_scan_anim.play(an, 0.3)


## A scanned body that walks the way the floating forms are steered (the Unseen, the Harrow, the Long Watcher):
## it turns its body the way it goes (or to its prey, standing) and steps at its pace. Its head is kept looking
## at the prey, as the floating forms' heads do.
func _scan_walk_tick(delta: float, dir: Vector3) -> void:
	var v := Vector2(velocity.x, velocity.z)
	var face := atan2(velocity.x, velocity.z) if v.length() > 0.5 else (atan2(dir.x, dir.z) if Vector2(dir.x, dir.z).length() > 0.05 and not _watched else rotation.y)
	rotation.y = lerp_angle(rotation.y, face, minf(1.0, delta * 8.0))
	head.rotation.y = wrapf(atan2(dir.x, dir.z) - rotation.y, -PI, PI)
	if _sculpt:
		_sculpt.held = kind == "unseen" and _watched and _pounce <= 0.0   # seen, it is held as it stood
		_sculpt_tick(v.length())
		return
	_scan_tick(v.length())


## Its body walks with its pace (or stands, if it has a standing clip), and its Speeb's head rides its neck.
func _scan_tick(pace: float) -> void:
	if _wound != Vector4.ZERO and has_meta("scan_stood"):
		_scan_walked += pace * _tick_dt
		WoundPose.carry(_scan, get_meta("scan_stood"), _wound, -1.0 if net_id % 2 == 0 else 1.0, 1.5 * float(spec.get("size", 1.0)), _scan_walked)
	if _scan_form:
		var now := Game.ms()
		_scan_form.pace = pace
		_scan_form.strike = clampf(1.0 - float(_scan_busy - now) / _scan_strike_ms, 0.0, 0.999) if now < _scan_busy else -1.0
		_scan_form.look_to = _prey.global_position + Vector3(0, 1.4, 0) if is_instance_valid(_prey) and _alive and not hidden else Vector3.INF
		_scan_form.tick(_tick_dt)
	elif _scan_anim and Game.ms() < _scan_busy:
		pass   # its swing plays through
	elif _scan_anim:
		var walk: float = SCANS[_sk][3]
		var o: Dictionary = SCANS[_sk][5] if SCANS[_sk].size() > 5 else {}
		var flying: bool = o.has("air") and _air_t > 0.35
		if o.has("air"):
			# Leaning into the glide, then upright again on the ground
			_scan.rotation.x = lerpf(_scan.rotation.x, 0.45 if flying and _wing > 0.0 else 0.0, minf(1.0, get_process_delta_time() * 4.0))
		if flying:
			# Off the ground a while: its wings
			_scan_play(str(o.air))
			_scan_anim.speed_scale = 1.0
		elif _scan_idle != "" and pace < 0.3:
			_scan_play(_scan_idle)
			_scan_anim.speed_scale = 1.0
		else:
			# Its walk and run, each played as fast as its steps carry it over the ground (measured from the
			# clips where its feet can be found; the paces written down where not)
			var ws := Stride.of(_scan_skel, _scan_anim, _scan_walk)
			var rs := Stride.of(_scan_skel, _scan_anim, str(o.run[0])) if o.has("run") else 0.0
			if ws < 0.05:
				ws = walk
			if o.has("run") and rs < 0.05:
				rs = float(o.run[1])
			if o.has("run") and pace > ws * 1.6:
				_scan_play(str(o.run[0]))
				_scan_anim.speed_scale = clampf(pace / rs, 0.5, 2.6)
			else:
				_scan_play(_scan_walk)
				_scan_anim.speed_scale = clampf(pace / ws, 0.35, 2.4) if ws > 0.0 else 1.0
		if _scan_legs:
			# its legs step at its pace over its clip, which plays as it is
			_scan_legs.pace = pace
			_scan_anim.speed_scale = 1.0
	_follow_bone_hits()
	if _scan_skel and _scan_bone >= 0:
		var opt: Dictionary = SCANS[_sk][5]
		var at: Vector3 = (_scan_skel.global_transform * _scan_skel.get_bone_global_pose(_scan_bone)).origin
		head.position = to_local(at) + (opt.get("head_off", Vector3.ZERO) as Vector3) * float(SCANS[_sk][1]) * float(spec.size)


func _build_cat() -> void:
	var s: float = spec.size
	var coat: Color = head.coat if head.coat != Color() else head.fur.darkened(0.8)
	var fur := StandardMaterial3D.new()
	fur.albedo_color = coat
	fur.roughness = 0.95
	fur.rim_enabled = true
	fur.rim = 0.25
	fur.rim_tint = 0.0
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color(0.25, 0.04, 0.02)
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.28, 0.08)
	ember.emission_energy_multiplier = 1.4
	_legs_m = fur
	_body_node = Node3D.new()
	add_child(_body_node)
	head.reparent(_body_node, false)
	head.position = Vector3(0, 0.15 * s, 0.55 * s)
	head.scale = Vector3.ONE * 0.72
	var torso: Node3D
	var drawn: String = VARIANT_SCULPT.get(variant, SCULPT_OF.get(kind, ""))
	if drawn != "" and SculptForm.ready_for(drawn):
		# drawn in code (SculptForm): its own body, hide and paint
		torso = _sculpt_body(s, drawn)
		if kind == "brute" and spec.get("trait", "") != "stampede":
			_make_load.call_deferred()   # the hauler's load behind it
	else:
		push_warning("LesserSpeeb: no drawn body baked for %s" % kind)   # (tools/make_forms.gd)
		torso = Node3D.new()
		_body_node.add_child(torso)
	# Cracks of ember along the spine: the mark of a lesser form
	for i in (0 if _sculpt else 4):
		var c := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.03, 0.16) * s
		c.mesh = bm
		c.material_override = ember
		c.position = Vector3(sin(i * 2.3) * 0.06 * s, 0.25 * s, (0.2 - i * 0.2) * s)
		c.rotation.y = sin(i * 1.7) * 0.5
		_body_node.add_child(c)
	if kind == "idol" and not _sculpt:
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.85, 0.66, 0.3)
		gold.metallic = 0.9
		gold.roughness = 0.3
		for mi in torso.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = gold
		fur = gold
	if kind == "brute" and not _sculpt:
		# Plates of bone over the shoulders
		var bone := StandardMaterial3D.new()
		bone.albedo_color = Color(0.82, 0.78, 0.68)
		for sx in [-1.0, 1.0]:
			var pl := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.25, 0.1, 0.45) * s
			pl.mesh = bm
			pl.material_override = bone
			pl.position = Vector3(sx * 0.18 * s, 0.22 * s, 0.2 * s)
			pl.rotation.z = sx * 0.5
			_body_node.add_child(pl)
	if kind == "lurker":
		_dust = CPUParticles3D.new()
		_dust.amount = 24
		_dust.lifetime = 0.9
		_dust.emitting = false
		_dust.direction = Vector3.UP
		_dust.spread = 40.0
		_dust.initial_velocity_min = 1.0
		_dust.initial_velocity_max = 2.5
		_dust.gravity = Vector3(0, -4, 0)
		var dq := QuadMesh.new()
		dq.size = Vector2.ONE * 0.3
		var dm := StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		dm.albedo_texture = smoke_tex()
		dm.albedo_color = Color(0.7, 0.6, 0.45, 0.6)
		dq.material = soften(dm)
		_dust.mesh = dq
		_dust.position.y = -0.6 * s
		add_child(_dust)
		_buried = 1.0
	# It stands on its legs: lift the body so the feet meet the ground below the round of its collision
	_lift = 0.74 * s - float(spec.radius)
	_body_node.position.y = _lift
	if puppet:
		_buried = 0.0


var _back_step := false   ## backing away from its foe, still facing it: its walk plays backward


const WINGED := ["spitter", "swarm", "mite"]
## The flying forms drawn in code, in place of the bat's wings
const SCULPT_FLY := {"spitter": "choir", "swarm": "mote", "mite": "mite"}


## A form drawn in code that flies: hung about its middle, the lesser's head hidden but riding its skull.
func _build_flyer(k: String) -> void:
	_body_node = Node3D.new()
	add_child(_body_node)
	head.reparent(_body_node, false)
	_sculpt_body(float(spec.size), k, 0.0)


## The Ash Stalker drawn wholly in code (SculptForm): bones, one sculpted skin, and its feet set on the ground
## by its own stepping. Its own cat's skull carries its face, so the lesser's head is hidden but still rides
## its head (where a head-shot lands).
var _sculpt: SculptForm
var _tick_dt := 0.0   ## the time this think covered (summed when far, slowed with the foes' time), for its legs
const SCULPT_K := {"stalker": 1.12, "hauler": 0.82, "crawler": 1.15, "howler": 1.0, "lurker": 1.12, "lion": 0.78, "idol": 0.95,
	"choir": 1.25, "mote": 1.6, "mite": 1.5, "aweaver": .8, "gharrow": 1.0, "uunseen": .85, "ggaunt": 1.0, "hnykur": .68, "kkulsh": .8, "esack": .95, "swyrm": .9, "seel": .9, "slamp": .9, "sbell": .9}    ## each form's size to the lesser's
## The cat-bodied kinds drawn in code, and their forms (the crawler is built in _build_spider)
## Kin with a form of their own in place of their kind's (the Gaunt, a lurker in its ways; the Nykur, a rusher)
const VARIANT_SCULPT := {"gaunt": "ggaunt", "nykur": "hnykur", "kulshedra": "kkulsh"}
const SCULPT_OF := {"rusher": "stalker", "brute": "hauler", "howler": "howler", "lurker": "lurker", "elite": "lion", "idol": "idol"}
var _act_t := 0.0       ## a form's own act playing out (a howler's scream, a lion's breath, an idol's hand to its face): seconds left
var _act_total := 1.0


func _sculpt_act(t: float) -> void:
	if _sculpt:
		_act_t = t
		_act_total = t


## floor: where the ground is below the body node, which it stands on.
func _sculpt_body(s: float, k := "stalker", floor_y := -0.74) -> Node3D:
	_sculpt = SculptForm.new()
	_body_node.add_child(_sculpt)
	_sculpt.setup(k, float(SCULPT_K[k]) * s)
	_sculpt.position = Vector3(0, floor_y * s, 0)
	_sculpt.ground_at = _ground_fn()
	head.visible = false
	_fit_form_hits(_sculpt)
	return _sculpt


## Shots land where a drawn form is, not only on the round at its feet that it walks on: a capsule about each of
## its soft parts (SculptForm.hits), set where the form stands.
func _fit_form_hits(f: SculptForm) -> void:
	SculptForm.fit_hits(self, f)


## (x, z) -> the ground's height there, for a form's feet (where it stands, if the land is far off or missing).
func _ground_fn() -> Callable:
	return func(x: float, z: float) -> float:
		var tr = level.get("terrain")
		var feet := global_position.y - float(spec.radius)
		var gy: float = float(tr.height_at(x, z)) if tr != null and tr.has_method("height_at") else feet
		return gy if absf(gy - feet) < 20.0 else feet


## A bite or a blow in melee shown by the body: its kind's strike gathered over the wind-up (the first part of the
## strike, to its blow), then the blow and the recovery played as the bite lands. Only the kinds whose strike is a
## blow (a howler's is its scream, a lion's its fire, an idol's a hand to its face).
const MELEE_STRIKE := ["stalker", "hauler", "lurker", "crawler", "mite", "aweaver", "gharrow", "uunseen", "ggaunt", "hnykur", "hwild", "ddraugr"]
const STRIKE_BLOW := 0.45   ## where in a strike the blow falls
const SWING_S := 0.45       ## how long the blow and its recovery take, at size 1
var _swing_t := 0.0
var _winding := false


func _sculpt_tick(pace: float) -> void:
	_sculpt.pace = pace
	_sculpt.strike = (1.0 - _pounce / maxf(_pounce_total, 0.01)) * 0.42 if _pounce > 0.0 else -1.0
	if _act_t > 0.0 and _pounce <= 0.0:
		_act_t -= _tick_dt
		_sculpt.strike = clampf(1.0 - _act_t / _act_total, 0.0, 0.999) if _act_t > 0.0 else -1.0
	elif _pounce <= 0.0 and _sculpt.kind in MELEE_STRIKE:
		var winding := _wind > 0.0 and _stagger <= 0.0
		if _winding and not winding and _stagger <= 0.0:
			_swing_t = SWING_S * sqrt(maxf(float(spec.get("size", 1.0)), 0.3))   # (the wind-up is spent: the blow falls)
		_winding = winding
		if winding:
			_sculpt.strike = STRIKE_BLOW * clampf(1.0 - _wind / maxf(_wind_total, 0.05), 0.0, 1.0)
		elif _swing_t > 0.0:
			_swing_t -= _tick_dt
			var sw := SWING_S * sqrt(maxf(float(spec.get("size", 1.0)), 0.3))
			_sculpt.strike = lerpf(STRIKE_BLOW, 0.999, clampf(1.0 - _swing_t / sw, 0.0, 1.0)) if _swing_t > 0.0 else -1.0
	_sculpt.aloft = spec.get("wings", false) and _air_t > 0.35   # (the Kulshedra's glide)
	if kind == "spider":
		# Up a wall it climbs face first, its legs on the wall before it
		var up := is_on_wall() and velocity.y > 1.0 and not is_on_floor()
		_sculpt.climb = up
		_sculpt.rotation.x = lerpf(_sculpt.rotation.x, -1.15 if up else 0.0, minf(1.0, _tick_dt * 8.0))
	_sculpt.stride_of = _steps_held
	# its head follows the pilgrim it hunts (the body may be going round, or below, or above it)
	_sculpt.look_to = _prey.global_position + Vector3(0, 1.4, 0) if is_instance_valid(_prey) and _alive and not hidden else Vector3.INF
	_sculpt.unseen_yet = Engine.get_process_frames() == _posed_in
	var was := _sculpt.posed
	_sculpt.tick(_tick_dt)
	if _sculpt.posed != was:
		_posed_in = Engine.get_process_frames()
	if not _sculpt.far:
		head.position = _body_node.to_local(_sculpt.head_at())
	if _load:
		_haul_tick()


## The Bone Hauler's load (bible: "a massive figure built of bones, dragging a load... it sets its load down
## before it charges"): a sledge of barrels on a rope from its right hand. Let go when it marks a charge, it lies
## where it fell; the hauler takes it up again when it comes back by it, done charging.
var _load: MeshInstance3D
var _rope: MeshInstance3D
var _load_held := true
const LOAD_ROPE := 2.1   ## from the hand to the sledge's front, at size 1 of the form


func _make_load() -> void:
	var k := _sculpt.scale.x
	_load = MeshInstance3D.new()
	_load.mesh = SculptForm.load_mesh()
	_load.material_override = FormCrowd.skin_material("hauler")
	_load.top_level = true
	_load.visibility_range_end = 90.0
	add_child(_load)
	_load.scale = Vector3.ONE * k
	var back := -global_transform.basis.z.normalized()
	_load.global_position = _ground_under(global_position + back * (LOAD_ROPE + 1.2) * k)
	_load.rotation.y = rotation.y
	_rope = MeshInstance3D.new()
	_rope.mesh = SculptForm.rope_mesh()
	_rope.material_override = _load.material_override
	_rope.top_level = true
	_rope.visibility_range_end = 60.0
	add_child(_rope)


func _ground_under(p: Vector3) -> Vector3:
	return Vector3(p.x, float(_sculpt.ground_at.call(p.x, p.z)), p.z)


func _haul_tick() -> void:
	var k := _sculpt.scale.x
	if _pounce > 0.0 and _pounce_kind == "charge" or _charge > 0.0 or not _alive:
		_load_held = false   # it sets its load down
	elif not _load_held and global_position.distance_to(_load.global_position) < (LOAD_ROPE + 1.6) * k:
		_load_held = true
	var hand: Vector3 = _sculpt.hand_at(1) if not _sculpt.far else global_transform * Vector3(0.3 * k, 1.5 * k - float(spec.radius), 0.3 * k)
	if _load_held:
		var to := Vector3(hand.x - _load.global_position.x, 0, hand.z - _load.global_position.z)
		var reach := (LOAD_ROPE + 0.85) * k   # the rope, and the sledge from its middle to its front
		if to.length() > reach:
			_load.global_position = _ground_under(_load.global_position + to.normalized() * (to.length() - reach))
		if to.length() > 0.2:
			_load.rotation.y = lerp_angle(_load.rotation.y, atan2(to.x, to.z), minf(1.0, _tick_dt * 3.0))
	_rope.visible = _load_held
	if _load_held:
		var front := _load.global_transform * Vector3(0, 0.15, 0.9)
		var d := hand - front
		_rope.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(k, d.length(), k)), front)


## A lesser cat drawn in code: its gait by its pace, and its head where the form's is.
func _cat_tick(pace: float) -> void:
	if _sculpt:
		_sculpt_tick(pace)


## The ember sack: a head swollen with fire, glowing through its skin.
func _build_sack() -> void:
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.9, 0.35, 0.1, 0.55)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.4, 0.1)
	glow.emission_energy_multiplier = 2.0
	if _sk == "" and SculptForm.ready_for("esack"):
		# Drawn in code (SculptGreat): the oil-taster swollen to a bag of fire, on three legs; the fire's light in it
		for c in get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).visible = false
		_body_node = Node3D.new()
		add_child(_body_node)
		head.reparent(_body_node, false)
		_sculpt_body(float(spec.size), "esack", -float(spec.radius) / float(spec.size))
		var sl := OmniLight3D.new()
		sl.light_color = Color(1.0, 0.5, 0.2)
		sl.light_energy = 1.4
		sl.omni_range = 4.0
		sl.position = Vector3(0, -float(spec.radius) + 0.65 * float(spec.size), 0)
		add_child(sl)
		return
	if _sk != "":
		# Its own body: only the fire's light inside it
		var fl := OmniLight3D.new()
		fl.light_color = Color(1.0, 0.5, 0.2)
		fl.light_energy = 1.4
		fl.omni_range = 4.0
		fl.position = Vector3(0, -float(spec.radius) + 0.5 * float(spec.size), 0)
		add_child(fl)
		return
	var sack := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.42 * spec.size
	sm.height = 0.84 * spec.size
	sack.mesh = sm
	sack.material_override = glow
	sack.position = Vector3(0, -0.45 * spec.size, -0.1)
	add_child(sack)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 1.2
	l.omni_range = 4.0
	l.position = sack.position
	add_child(l)


var _name_l: Label3D


## Its name, shown in the colour of the forms when it is hurt or close by.
## Lays the kin's colour over all of it.
func _tint(c: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, 0.42)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if c.v < 0.2 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	for g in find_children("*", "GeometryInstance3D", true, false):
		if g is Label3D or g is CPUParticles3D or g is GPUParticles3D:
			continue
		(g as GeometryInstance3D).material_overlay = m


## Its name and bar float clear above the top of its body (horns, hood and raised arms too), never inside it.
func _lift_tags() -> void:
	if not is_instance_valid(_fb):
		return
	var top := _fb.position.y + _fb.top() * _fb.scale.y
	if _scan:
		top = head.position.y + 0.15 * float(spec.size)   # the crown of its own head
	if _name_l:
		_name_l.position.y = top + 0.42
	if _bar:
		_bar.position.y = top + 0.2


func _make_name() -> void:
	_name_l = Label3D.new()
	_name_l.text = str(spec.get("name", "")) if boss == "" else ""
	_name_l.font = load("res://assets/fonts/Marcellus-Regular.ttf")
	_name_l.font_size = 36
	_name_l.pixel_size = 0.005
	_name_l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_l.no_depth_test = false
	_name_l.modulate = Color(1.0, 0.55, 0.45, 0.0)
	_name_l.outline_size = 6
	_name_l.outline_modulate = Color(0, 0, 0, 0.0)
	_name_l.position.y = (1.4 if kind == "saucer" else 0.75 * spec.size + 0.55) + (1.1 if kind == "unseen" else 0.0)
	add_child(_name_l)


## The hull of a saucer: a spinning disc ringed with red lights, a glass dome over its head.
func _build_saucer() -> void:
	_disc = Node3D.new()
	add_child(_disc)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.32, 0.31, 0.33)
	steel.metallic = 0.85
	steel.roughness = 0.3
	var top := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.95
	tm.bottom_radius = 1.75
	tm.height = 0.32
	top.mesh = tm
	top.material_override = steel
	top.position.y = 0.0
	_disc.add_child(top)
	var under := MeshInstance3D.new()
	var um := CylinderMesh.new()
	um.top_radius = 1.75
	um.bottom_radius = 0.8
	um.height = 0.28
	under.mesh = um
	under.material_override = steel
	under.position.y = -0.3
	_disc.add_child(under)
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(1.0, 0.12, 0.06)
	for i in 10:
		var a := TAU * i / 10.0
		var lamp := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.09
		lm.height = 0.18
		lamp.mesh = lm
		lamp.material_override = red
		lamp.position = Vector3(cos(a) * 1.68, -0.16, sin(a) * 1.68)
		_disc.add_child(lamp)
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.78
	dm.height = 1.56
	dome.mesh = dm
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.2, 0.18, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.4
	glass.roughness = 0.05
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome.material_override = glass
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.position.y = 0.4
	add_child(dome)
	_beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.6
	bm.bottom_radius = 2.2
	bm.height = 7.0
	_beam.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(1.0, 0.2, 0.12, 0.0)
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam.material_override = bmat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position.y = -3.9
	add_child(_beam)
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.2, 0.1)
	spot.light_energy = 3.0
	spot.spot_range = 14.0
	spot.spot_angle = 28.0
	spot.rotation_degrees.x = -90
	add_child(spot)


## A red beam falls, and three mites are let down to swarm the seeker.
func _let_down() -> void:
	level.sfx("beam", 0, global_position)
	var m: StandardMaterial3D = _beam.material_override
	var tw := create_tween()
	tw.tween_property(m, "albedo_color:a", 0.35, 0.3)
	tw.tween_interval(0.9)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.5)
	for i in 3:
		var at := global_position + Vector3(randf_range(-0.8, 0.8), -1.2 - i * 0.6, randf_range(-0.8, 0.8))
		_mites.append(level.spawn_at("mite", at))


func _can_see(target: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position, target, 1)
	q.exclude = [get_rid(), level.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


const EMBER_REACH := 2.6
const EMBER_HARM := 7.0


## Its prey is open: reloading, or looking away from it.
func _prey_open(p: Node3D) -> bool:
	if not p is Player:
		return false
	var pl := p as Player
	if pl.weapon and pl.weapon._reloading:
		return true
	var to := global_position - pl.global_position
	to.y = 0.0
	var look := -pl.cam.global_transform.basis.z
	look.y = 0.0
	return look.normalized().dot(to.normalized()) < 0.45


## A gob of tar, straight and quick: it holds the feet of one it strikes (Player.tar_t).
func _spit_tar(p: Node3D) -> void:
	level.sfx("spit", -4, global_position, 0.7)
	_cry("spider_hiss", -2)
	var aim := p.global_position + Vector3(0, 1.0 - _low(p), 0)
	var from := global_position + Vector3(0, 0.5, 0)
	var b := Bolt.new()
	b.level = level
	b.look = "tar"
	b.damage = 6.0
	b.velocity = (aim - from).normalized() * 16.0
	level.add_child(b)
	b.global_position = from
	if Net.online:
		Net.bolt(b.global_position, b.velocity, b.damage, "tar")


func _spit(target: Vector3) -> void:
	level.sfx("spit", -6, global_position)
	if randf() < 0.6:
		_cry("screech", -2)
	var b := Bolt.new()
	b.level = level
	b.velocity = (target - global_position).normalized() * 14.0
	if kind == "spitter":
		# The choir lobs its bile high, to burn where it lands (Bolt "bile"): over cover, and on the spot you stand
		b.look = "bile"
		var flat := Vector3(target.x - global_position.x, 0, target.z - global_position.z)
		var t := clampf(flat.length() / 12.0, 0.4, 2.5)
		b.velocity = flat / t + Vector3(0, (target.y - 1.0 - global_position.y) / t + 0.5 * Bolt.BILE_FALL * t, 0)
	level.add_child(b)
	b.global_position = global_position + (target - global_position).normalized() * (spec.radius + 0.2)
	if Net.online:
		Net.bolt(b.global_position, b.velocity, b.damage, b.look)


var _plate_dir := Vector3.FORWARD   ## where the blow on the plate came from

## Returns true if the blow landed with force (false when a gilded face turned it aside).
## A blow that lands on the plate: most of it is soaked and the plate is worn. Piercing rounds go
## through nearly untouched, soft ones are stopped. The head is never covered.
func _on_plate(amount: float) -> float:
	var through := clampf(0.35 * harm_pierce * harm_pierce, 0.1, 1.0) if harm_kind != "blade" else clampf(0.5 * harm_pierce, 0.1, 1.0)
	var soak := minf(plate, amount * (1.0 - through))
	plate -= soak
	level.sfx("hit_metal", -6, global_position + Vector3(0, 0.4, 0))
	_sparks(global_position + Vector3(0, float(spec.get("radius", 0.5)) * 0.9, 0) - _plate_dir * float(spec.get("radius", 0.5)) * 0.6, _plate_dir)
	if plate <= 0.0:
		plate = 0.0
		if _fb:
			_fb.break_plate()
		level.sfx("hit_metal", 0, global_position + Vector3(0, 0.4, 0), 0.7)
	return amount - soak


## A struck form shows it. Most carry the flash on their floating head; one with a body of its own (the
## Unlit, the hollow, the knights) has its head hidden, so the flash is laid over the body itself (polish 3.3).
var _body_meshes: Array = []
var _body_glow: StandardMaterial3D
var _body_was := {}   ## each mesh's own overlay (a kin's tint) while the flash is laid over it
static var body_flashes := 0   ## (for the tests)


func _show_flash() -> void:
	if Game.film_ms > 0.0:
		head.set_flash(0.0)   # (in the trailer's dark even a faint one turns it into a flat grey shape)
		return
	head.set_flash(_flash)
	if head.visible:
		return
	if _flash <= 0.01:
		if _body_glow and _body_glow.albedo_color.a > 0.0:
			_body_glow.albedo_color.a = 0.0
			for m in _body_meshes:
				if is_instance_valid(m) and m.material_overlay == _body_glow:
					m.material_overlay = _body_was.get(m)   # a kin's tint comes back
		return
	if _body_glow == null:
		_body_glow = StandardMaterial3D.new()
		_body_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_body_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_body_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_body_glow.albedo_color = Color(1.0, 0.92, 0.8, 0.0)
	if _body_glow.albedo_color.a <= 0.0:
		body_flashes += 1
		_body_meshes = find_children("*", "MeshInstance3D", true, false).filter(func(m): return not head.is_ancestor_of(m) and not (_fb and m == _fb.head_node))   # (the head box is for shots, and never seen)
		_body_was.clear()
		for m in _body_meshes:
			_body_was[m] = m.material_overlay
			m.material_overlay = _body_glow
	_body_glow.albedo_color.a = clampf(_flash * 0.55, 0.0, 0.55)


## Iron rings and throws sparks where a blow is turned by plate or guard.
static var sparks_shown := 0   ## (for the tests)

func _sparks(at: Vector3, from_dir: Vector3) -> void:
	sparks_shown += 1
	if Net.dedicated or not is_inside_tree():
		return
	var sp := CPUParticles3D.new()
	sp.one_shot = true
	sp.emitting = false
	sp.amount = 10
	sp.lifetime = 0.25
	sp.explosiveness = 1.0
	sp.direction = -from_dir.normalized() if from_dir.length() > 0.01 else Vector3.UP
	sp.spread = 50.0
	sp.initial_velocity_min = 3.0
	sp.initial_velocity_max = 7.0
	sp.gravity = Vector3(0, -9.0, 0)
	sp.scale_amount_min = 0.5
	sp.scale_amount_max = 1.0
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	sp.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.8, 0.4)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.3)
	m.emission_energy_multiplier = 4.0
	q.material = m
	level.add_child(sp)
	sp.global_position = at
	sp.emitting = true
	get_tree().create_timer(1.0, false).timeout.connect(sp.queue_free)


var _flinch := Vector2.ZERO   ## the lean a blow gives it (about x, about z), fading
static var flinches := 0
static var dust_shown := 0   ## (for the tests)


## A blow rocks the body away from where it came from: harder for a hard blow, little for the great ones.
## The sound of a blow going home, by what the form is: a beast yelps, a heavy one grunts from its chest, one of
## the Unlit lets out a stifled breath (they never shout). The hollow, the swarms and the things of light and
## iron have no voice to hurt. At most one every 0.6 to 1.1 s, and not every blow, so a burst of fire doesn't
## make a chorus.
const PAIN_CRY := {"rusher": "pain_beast", "howler": "pain_beast", "lurker": "pain_beast", "elite": "pain_beast",
	"spitter": "pain_beast", "serpent": "pain_beast", "lampeater": "pain_beast", "idol": "pain_brute",
	"brute": "pain_brute", "colossus": "pain_brute", "warden": "pain_brute", "stranger": "pain_brute",
	"unlit_brute": "pain_human",
	"unlit_gun": "pain_human", "unlit_blade": "pain_human", "unlit_mark": "pain_human", "unlit_flame": "pain_human",
	"hl_bow": "pain_human", "hl_rifle": "pain_human", "hl_pistol": "pain_human", "hl_shot": "pain_human", "hl_knife": "pain_human", "hl_spear": "pain_human"}
var _pain_at := 0   ## when it may cry out again (ms)
static var pains_heard := 0   ## (for the check)

func _pain(amount: float) -> void:
	var c: String = PAIN_CRY.get(kind, "")
	if c == "" or amount < 3.0 or boss != "" or Game.ms() < _pain_at or randf() > 0.75:
		return
	_pain_at = Game.ms() + randi_range(600, 1100)
	pains_heard += 1
	_cry(c, -3.0 if c != "pain_human" else -1.0, c in HUMAN_CRIES)


## The breath behind a blow or a grab: the Unlit's stifled, the Hollowed's a groan, the rest a growl.
func _effort(vol: float) -> void:
	if human():
		_cry("pain_human", vol, true)
	elif kind in ["hollow", "drowned", "colossus"]:
		_cry("troll", vol)
	else:
		_cry("growl_%d" % (randi() % 3), vol)


func flinch(amount: float, from_dir: Vector3) -> void:
	if kind in ["saucer"] or from_dir.length() < 0.01 or _limp:
		return
	var k := clampf(amount / (25.0 + max_hp * 0.12), 0.06, 0.32)
	if boss != "" or kind in ["idol", "brute", "elite"]:
		k *= 0.35
	var d := global_transform.basis.inverse() * from_dir.normalized()
	_flinch = Vector2(clampf(_flinch.x + d.z * k, -0.4, 0.4), clampf(_flinch.y - d.x * k, -0.4, 0.4))
	flinches += 1


## On a body drawn in code, the part the round met is knocked the way it went (WoundPose.struck): each round of a
## load or a burst at the same moment is one knock, the hardest. A blow with no way through the body (a blade, a
## bite, a blast) knocks the trunk from the side it came from.
func _jolt(amount: float, from_dir: Vector3) -> void:
	var f: SculptForm = _sculpt if _sculpt else (_fb.form if _fb else _scan_form)
	if f == null or f.far or _limp or amount <= 0.0 or kind in ["saucer"]:
		return
	var k := clampf(amount / (25.0 + max_hp * 0.12), 0.06, 0.32) / 0.32
	if boss != "" or kind in ["idol", "brute", "elite"]:
		k *= 0.35
	var ways: Array = harm_ways.get(self, [])
	for w in ways.slice(0, 3):
		WoundPose.struck(f, w[0], w[1], k)
	if ways.is_empty() and from_dir.length() > 0.01:
		var mid := global_position.lerp(f.head_at(), 0.6)
		WoundPose.struck(f, mid - from_dir.normalized() * 0.2 * f.scale.x, from_dir.normalized(), k)
	jolts += 1


static var jolts := 0   ## (for the check)
var _iced_ms := 0       ## frozen by ice till then (a stagger that is a freeze, not a reel)


## Reeling shows on a drawn body (WoundPose.react): eased in while it staggers, out as it finds its feet. Not while it
## clutches a wound (that is its pose), nor while it is held in ice.
func _reel_tick(delta: float) -> void:
	var f: SculptForm = _sculpt if _sculpt else (_fb.form if _fb else _scan_form)
	if f == null:
		return
	var want := _stagger > 0.0 and _care_pose == 0 and not _fainted and Time.get_ticks_msec() > _iced_ms
	f.reel = move_toward(f.reel, 1.0 if want else 0.0, delta * (5.0 if want else 2.5))


func hurt(amount: float, from_dir: Vector3) -> bool:
	if not _alive or hidden:
		return false
	if not puppet and amount > 0.0:
		var by := harm_by if harm_by >= 0 else Net.me()
		threat[by] = float(threat.get(by, 0.0)) + amount   # it remembers who hurts it (see _choose_prey)
	flinch(amount, from_dir)
	_jolt(amount, from_dir)
	if amount > 0.5:
		_hurt_since = 0.0
	if boss == "" and amount > 4.0 and level.has_method("power_k") and randf() < level.power_k("rime"):
		_stagger = maxf(_stagger, 0.7)   # the Glacier Mother's power: struck, a lesser form freezes a moment
		_iced_ms = Time.get_ticks_msec() + 700
	if boss == "" and harm_arm == "war_pick":
		_stagger = maxf(_stagger, 0.6)   # ice iron: a lesser form freezes where it stands, a moment
		_iced_ms = Time.get_ticks_msec() + 600
	var raw := amount   # what a puppet sends on: the host weighs weakness, plate and guard itself
	if not harm_kind in ["bullet", "shot"]:
		amount *= HP_K   # the quarter more health is met only by gunfire: blades, blasts and fire bite as before
	if harm_kind != "":
		# A blunt blow is a blade's to a form that has no word on blunt harm (a great one's own words too, 0.52)
		var hk := harm_kind
		if hk == "dud":
			hk = "blunt"
		if hk == "blunt" and not spec.get("weak", {}).has("blunt") and not spec.get("tough", {}).has("blunt"):
			hk = "blade"
		amount *= float(spec.get("weak", {}).get(hk, 1.0)) * float(spec.get("tough", {}).get(hk, 1.0))
	if spec.has("trait"):
		set_meta("struck_t", 3.0)
	if kind == "lurker" and _buried > 0.5:
		amount *= 0.2
	var ways: Array = harm_ways.get(self, [])
	if harm_kind == "blast":
		_blasted()
	var full := true
	if kind == "idol":
		var facing := Vector3(sin(head.rotation.y), 0, cos(head.rotation.y))
		var incoming := -from_dir
		incoming.y = 0
		if facing.dot(incoming.normalized()) > 0.35:
			full = false
			if _act_t <= 0.0:
				_sculpt_act(0.9)   # bible: "it lifts a hand to its face when struck there"
	_bar_t = 8.0
	var plated := false
	if plate > 0.0 and harm_kind in ["bullet", "shot", "blade", "blunt"] and not harm_head:
		_plate_dir = from_dir
		amount = _on_plate(amount)
		plated = plate > 0.0
	elif (vest > 0.0 or helmet > 0.0) and harm_kind in FoeArmour.COVERS:
		# Weave: only where a vest or a helmet really covers (FoeArmour), and pistol rounds stop in it
		var part := FoeArmour.meets(self, ways, from_dir, harm_head)
		FoeArmour.last_where = part if part != "" else "open"
		if part != "":
			var got: Array = FoeArmour.soak(self, part, amount)
			amount = float(got[0])
			if got[1]:
				plated = true
				cns_drop = false   # (a round stopped in a helmet reaches no brain)
				level.sfx("gs_hit_armour_s" if harm_kind in ["bullet", "shot"] else "hit_metal", -10, global_position + Vector3(0, 0.5, 0), 0.7)
				_stagger = maxf(_stagger, 0.25 if part == "vest" else 0.5)   # it knocks the wind out of them, or rings the head
	if boss != "" and spec.has("shell") and harm_kind in SHELL_TURNS and not harm_head and not plated:
		# (0.52) A great one's shell turns rounds and edges; its gaps take them more (see _struck_tags)
		var tags := _struck_tags(ways)
		var sh: Dictionary = spec.shell
		if _has_any(tags, sh.get("gap", [])):
			amount *= float(sh.get("gap_k", 1.0))
			shell_gaps += 1
		elif _has_any(tags, sh.get("on", [])):
			amount *= minf(1.0, float(sh.k) * maxf(harm_pierce, 0.5))
			plated = true
			shell_rang += 1
			if Game.ms() - _shell_ring_ms > 120:
				_shell_ring_ms = Game.ms()
				level.sfx("hit_metal", -8, global_position + Vector3(0, 0.6, 0), 0.8)
				if not ways.is_empty():
					_sparks(ways[0][0], from_dir)
	if full and not plated and amount > 0.5:
		bleed(from_dir, amount)
	if puppet:
		# The blow is sent to the host, who alone decides whether the form is undone
		Net.hit(net_id, raw, from_dir, harm_kind, harm_head, harm_pierce, harm_heavy, harm_arm, ways_to(self, ways))
		_mark_wounds(ways, full and not plated)
		_flash = 1.0 if full else 0.3
		if full and not plated:
			_pain(raw)
		return full and not plated
	if not full:
		amount *= 0.12
	if plated:
		full = false   # the hit marker shows it rang off iron
	if _guard and harm_kind in ["bullet", "shot"]:
		var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
		var inc := -from_dir
		inc.y = 0.0
		if fwd.dot(inc.normalized()) > 0.4:
			amount *= 0.3
			full = false
			level.sfx("hit_metal", -4, global_position + Vector3(0, 0.6, 0))
			_sparks(global_position + Vector3(0, 0.6, 0) - from_dir.normalized() * float(spec.get("radius", 0.5)) * 0.7, from_dir)
	if _spent > 0.0:
		amount *= 1.6
	if _broken > 0.0:
		amount *= BROKEN_HARM
	if champion == "warded" and harm_kind in ["bullet", "shot"] and not harm_head:
		amount *= 0.5   # a ward turns shots to the body: aim for the head, or close in with a blade
	if mind != "hunt" and mind != "flee":
		# Struck unawares, it turns on whoever struck it (it was the nearest pilgrim before, 0.50.1)
		var by: Node3D = level.target_of(harm_by if harm_by >= 0 else Net.me())
		if by == null or not level.targets().has(by):
			by = level.nearest_target(global_position)
		elif not puppet:
			_prey = by
			_prey_t = PREY_EVERY * 2.0
		_alarm(by.global_position if by else global_position)
	var torn := amount
	if body and (boss == "" or not _bone_hits.is_empty() or _fb != null or kind == "saucer"):
		# (0.52) a great one too: what a round meets inside it counts (its organs, its limbs; see _great_wounds)
		torn = _inside(ways, amount, full and not plated)
		if boss != "":
			torn = maxf(torn, amount)   # (a great one's limbs and joints are where it is struck: they count whole)
		_mark_wounds(ways, full and not plated)
	hp -= torn
	if human() and boss == "":
		if _care:
			_care.struck(self)
		else:
			FoeCare.under_fire(self)
	if _tac:
		_tac.struck(torn / maxf(max_hp, 1.0))
	if boss != "" and body:
		_great_wounds()
	if boss == "" and body and body.dead:
		hp = 0.0
	_flash = 1.0 if full else 0.3
	if full and hp > 0.0:
		_pain(amount)   # (a killing blow has its last cry instead)
	if kind == "rusher":
		_stalk_go = true   # struck, it stops circling
	if kind == "howler" and not _howl_fled and hp > 0.0 and hp < max_hp * 0.5:
		# Badly hurt, it breaks off, and its cry calls every form near to the hunt
		_howl_fled = true
		_howl_flee_t = 4.0
		_howl_cd = 0.0
		level.noise(global_position, 45.0)
		level.sfx("howl", 5, global_position, 1.12)
	# Heavy forms barely give ground unless the blow is a heavy one; they slow under fire instead
	var heavy_blow := amount >= 60.0 or harm_kind == "blast" or harm_arm == "hand_cannon"   # the hand cannon staggers even the heavy
	var steady := kind in ["idol", "brute", "elite"]
	_knock += from_dir.normalized() * minf(amount, 80.0) * (0.0 if boss != "" else (0.03 if steady and not heavy_blow else (0.08 if kind == "elite" else 0.2)))
	if steady:
		_shot_slow = 0.6
	# Its footing wears with every blow; when it breaks, it reels, its blow is broken off, and it is open
	if boss == "" and not kind in ["saucer", "unseen"] and _broken <= 0.0:
		if poise < 0.0:
			poise = poise_max()
		var wear := amount
		if harm_kind == "blade":
			wear *= 1.5
		if harm_kind == "blunt" or harm_heavy or harm_kind == "blast":
			wear *= 2.0
		if harm_arm == "hand_cannon":
			wear *= 1.8
		if harm_kind == "shot":
			var near_t: Node3D = level.nearest_target(global_position)
			if near_t and near_t.global_position.distance_to(global_position) < 6.0:
				wear *= 1.3
		poise -= wear
		_poise_t = 0.0
		if poise <= 0.0:
			_break_poise(from_dir, steady and not heavy_blow)
	hp_frac = hp / max_hp
	if boss == "" and body and Anatomy.on_wound.is_valid():
		Anatomy.on_wound.call(self, body.report(harm_kind, amount, torn, hp / max_hp))
	if hp <= 0.0:
		die(true)
	return full


# ---------------------------------------------------------------- its wounds (Anatomy)

## What the shots' ways through it meet: its organs and limbs take their wounds, and what is left, the harm that tears
## its trunk, is handed back. open: they went in (not turned by plate or gold).
func _inside(ways: Array, amount: float, open: bool) -> float:
	if body.plan.get("spark", false) and amount > 0.5:
		body.dead = true   # a spark has no body: anything that strikes puts it out
		return amount
	if ways.is_empty() or not open:
		if open and harm_kind in ["blade", "bullet", "shot"] and amount > 3.0:
			body.open("flesh", clampf(amount / 25.0, 0.5, 3.0))
			if harm_kind == "blade" and randf() < clampf(amount / 220.0, 0.0, 0.35):
				body.open(["neck", "artery", "liver"][randi() % 3])   # a deep cut
		return amount
	var all := 0.0
	for w in ways:
		all += float(w[3])
	var fr := Anatomy.frame_of(self)
	body.legs = maxi(1, fr.limbs.filter(func(l): return l.leg).size())
	_limbs = fr.limbs.map(func(l): return l.leg)
	# A skull is thicker in a bigger body, and in one hardened over its kind
	var sz := float(spec.get("size", 1.0))
	var tough := maxf(1.0, sz * sz) * sqrt(maxf(1.0, max_hp / maxf(float(spec.hp) * HP_K, 1.0)))
	var left := 0.0
	for w in ways:
		var part: float = amount * float(w[3]) / maxf(all, 0.001)
		var wide := 0.006
		var bleeds := 1.0
		if harm_kind == "dud":   # two kilos of rocket at its speed: it crushes a way through, as wide as itself
			wide = 0.045
			bleeds = 3.0
		elif harm_pierce < 0.8 and randf() < 0.65:   # a hollow point opens two times in three
			wide = 0.016
			bleeds = 2.0
		elif harm_pierce >= 1.5:
			wide = 0.004
			bleeds = 0.7
		if body.plan.has("eye") and float(w[2]) > 0.2 and Geometry3D.get_closest_point_to_segment_uncapped(global_position, w[0], (w[0] as Vector3) + (w[1] as Vector3)).distance_to(global_position) < float(body.plan.eye):
			body.dead = true
			_teach({"organs": ["eye"], "limb": -1})
		var p := Anatomy.path(fr, body.plan, w[0], w[1], float(w[2]), wide, tough)
		if harm_kind == "dud" and int(p.limb) >= 0 and not p.through:
			bleeds = 1.0
		p.deep = float(w[2])
		p.harm = part
		body.met.append(p)
		_wound_sounds().struck(p, w[0])
		if not body.take(p, part / maxf(max_hp, 1.0), bleeds, _is_leg):
			# What strikes the head or the neck tears no trunk: it kills by the brain and the blood, or not at all. A
			# body without a brain to stop, or too great to be felled by one wound, is worn down by it as before
			if not ((p.head or p.neck) and body.plan.get("brain", false) and not body.hardy):
				left += part if harm_kind == "dud" else body.torn(part / maxf(max_hp, 1.0)) * max_hp
		if harm_kind == "dud":
			if int(p.limb) >= 0:
				body.limbs[int(p.limb)] = 1.0   # the limb is broken, and no use to it
			if (int(p.limb) < 0 or p.through) and not p.head:
				body.open("vessel")
				body.out_t = maxf(body.out_t, 0.0 if body.hardy else 6.0)
		if "sac" in p.organs:
			left += max_hp * 0.35   # its own bile burns it
		_teach(p)
		if _doubled == 0.0 and not body.hardy and body.plan.get("breath", false) and p.organs.any(func(o): return o in ["gut", "liver", "kidney"]):
			_doubled = 0.9
	_carry_wounds()
	return left


## The one whose blow it was learns what it met (FoeLore): the page of this form is written on their own machine.
func _teach(p: Dictionary) -> void:
	if last_hitter <= 0 or not level.has_method("_w_learnt"):
		return
	var met: Array = []
	for o in p.organs:
		met.append(str(o))
	var i := int(p.limb)
	if i >= 0:
		if p.artery:
			met.append("artery")
		if float(body.limbs.get(i, 0.0)) >= Anatomy.LIMB_LAMED:
			met.append("leg" if _is_leg(i) else "arm")
	var parts: Array = []
	for o in met:
		var n := FoeLore.part(kind, o)
		if n != "" and not n in parts and not [last_hitter, n] in _taught:
			parts.append(n)
			_taught.append([last_hitter, n])
	if not parts.is_empty():
		Net.call_peer(last_hitter, "_w_learnt", [variant if variant != "" else kind, parts])


var _taught := []   ## [who, part] already told of this one


## What its wounds are heard to do (WoundSounds), from its first.
var _wsnd: WoundSounds

func _wound_sounds() -> WoundSounds:
	if _wsnd == null:
		_wsnd = WoundSounds.new(self, level, Anatomy.plan_of(kind), float(spec.get("size", 1.0)), human())
	return _wsnd


var _limbs := []   ## of each of its limbs, whether it stands on it

func _is_leg(i: int) -> bool:
	return i < _limbs.size() and bool(_limbs[i])


## A burst's push and its fragments, struck home (Arms.blast: "blast_kpa", "blast_frags").
func _blasted() -> void:
	if puppet or body == null or boss != "":
		return
	var kpa := float(get_meta("blast_kpa", 0.0))
	if kpa > 100.0 and body.plan.get("breath", false):
		body.lungs += 1 if kpa < 200.0 else 2   # the push bruises the lungs
	if kpa > 80.0:
		body.out_t = maxf(body.out_t, randf_range(1.0, 4.0) * clampf(kpa / 200.0, 0.5, 2.0) * (0.3 if body.hardy else 1.0))
	var fr: Dictionary = get_meta("blast_frags", {})
	for i in mini(int(fr.get("n", 0)), 9):
		var at := randf()
		if at < 0.12:
			body.open(["lung", "liver", "neck", "artery"][randi() % 4])
		elif at < 0.4:
			body.open("gut")
		else:
			body.open("flesh")


## How it carries its wounds and how fast it goes, reckoned again when they change.
func _carry_wounds() -> void:
	var c: Array = body.pose(_is_leg)
	_pace_k = body.pace(c, _is_leg)
	if body.faint or body.out_t > 0.0:
		return   # (down, or going down: it takes up its new carriage as it gets up)
	if c != _carry:
		_carry = c
		wound_pose(c[0], c[1], c[2], c[3])


## Its wounds go on: it bleeds, its breath fails, it falls senseless and may come round. True while it is down.
func _wounds_tick(delta: float) -> bool:
	if body != null and boss != "" and body.wounded():
		# A great one bleeds as its wounds do, but does not faint nor bleed out: the blood it loses is life lost
		var was := body.blood
		body.tick(delta, Vector2(velocity.x, velocity.z).length() > 2.0)
		hp -= maxf(0.0, was - body.blood) * max_hp * GREAT_BLEED
		body.blood = 1.0
		body.air = 1.0
		body.faint = false
		if hp <= 0.0 and _alive:
			die(true)
			return true
		return false
	if body == null or boss != "" or not body.wounded():
		return false
	body.tick(delta, Vector2(velocity.x, velocity.z).length() > 2.0)
	_wound_t -= delta
	if _wound_t <= 0.0:
		_wound_t = 0.5
		_carry_wounds()
	if _doubled < 0.0:
		_doubled = minf(_doubled + delta, 0.0)   # (not again for a while)
	if body.reel > 0.0 and not body.faint:
		_stagger = maxf(_stagger, 0.25)   # it clutches at its throat, or doubles over, and does nothing else
		_clutch(WoundPose.THROAT if body.bleeds_from("neck") else WoundPose.BELLY)
	elif _doubled > 0.0 and not body.faint and body.out_t <= 0.0:
		_doubled -= delta
		if _doubled <= 0.0:
			_doubled = -6.0
		_stagger = maxf(_stagger, 0.2)
		_clutch(WoundPose.BELLY)
	elif _care_pose >= WoundPose.THROAT:
		_clutch(0)
	_leak(delta, body.rate(), body.tone, _fainted)
	_speak_wounds(delta, _carry, body.rate())
	_wound_sounds().tick(delta, _carry + [_fainted, body.rate(), body.tone], _speak_t > 5.0)
	var down := body.faint or body.out_t > 0.0
	if body.faint:
		_down_t += delta
	else:
		_down_t = 0.0
	body.slow = 0.3 if _of_the_road() else 1.0
	_ask_help(can_be_bound())
	_trail_tick(delta)
	if body.dead or _down_t > (FoeCare.LIE_S if can_be_bound() else 20.0):
		hp = 0.0
		cns_drop = false
		die(true)
		return true
	if down != _fainted:
		if not down:
			_carry_wounds()
		faint_pose(down)
		if down:
			_wind = 0.0
			_pounce = 0.0
			_burst = 0
			_aim = 0.0
			_show_wind(-1.0)
			if _care:
				_care._drop(self)
			FoeCare.loss(self)
		else:
			_stagger = maxf(_stagger, 1.9 if human() else 1.2)
	return down


# ---------------------------------------------------------------- care for the wounded (FoeCare)

var _care: FoeCare = null
var _care_pose := 0          ## what it is doing for a wound, as the others are told it (WoundPose.TIE_LEG ... DRAG)
var _lay_at := Vector3.INF
var _still_t := 0.0

func _drawn_form() -> SculptForm:
	return _sculpt if _sculpt else (_fb.form if _fb else null)


var _doubled := 0.0   ## struck in the belly: how long it is bent over it, and does nothing else

## Its hands go to the wound by themselves (not while it is about something else for it).
func _clutch(what: int) -> void:
	if _care_pose == 0 or _care_pose >= WoundPose.THROAT:
		care_pose(what)


func care_pose(what: int) -> void:
	if what == _care_pose:
		return
	_care_pose = what
	var f := _drawn_form()
	if f:
		f.care = what
	if what != 0 and what <= WoundPose.DRAG and level and not Net.dedicated:
		level.sfx({WoundPose.DRAG: "cloth", WoundPose.PRESS: "wound_seal", WoundPose.TEND: "wound_bind"}.get(what, "wound_strap"), -8, global_position)


## One of the Hearthless met on the open road or in a camp of theirs: their wounded can be helped, by each other or by a
## pilgrim. Not one of a raid.
func _of_the_road() -> bool:
	return kind.begins_with("hl_") and boss == "" and not has_meta("raid")


func is_down() -> bool:
	return _fainted


## Down, and not past help. (A puppet goes by what the host tells.)
func can_be_bound() -> bool:
	if not _alive or not _fainted or not kind.begins_with("hl_"):
		return false
	if puppet:
		return _told.size() >= 7 and int(_told[4]) == 2
	return _of_the_road() and body != null and body.can_be_saved()


## Whether it has done with fighting: it ran, or was bound.
func gives_up() -> bool:
	return has_meta("spared") or (_care != null and _care.state in ["broke", "spared"])


func _ask_help(on: bool) -> void:
	if on and not is_in_group("wounded"):
		add_to_group("wounded")
	elif not on and is_in_group("wounded"):
		remove_from_group("wounded")


## (group "wounded", WWounds) What it wants, from how it bleeds.
func wound_kind() -> String:
	if not can_be_bound():
		return ""
	var tone: String = body.tone if not puppet else str(_told[6])
	return {"froth": "chest", "gut": "belly", "dark": "belly"}.get(tone, "bleed")


func wound_name() -> String:
	return str(spec.get("name", ""))


## (group "wounded") A pilgrim has bound him.
func treated(by: int) -> void:
	if level.has_method("_rq_foe_bind"):
		level.shared("_rq_foe_bind", [by, net_id])


## (host) Someone has bound its wounds: it bleeds no more, and comes round.
func bound() -> void:
	body.save()
	_down_t = 0.0
	disarm(true)
	if _limp and is_instance_valid(_limp):
		var h: Vector3 = _limp.hips_at()   # (he gets up where he lies, not where he was held)
		haul_to(h)
		_lay_at = global_position


## His gun or his blade is out of his hands for good (as the others are told, with his wounds).
var _disarmed := false

func disarm(on: bool) -> void:
	_disarmed = on
	var f := _drawn_form()
	if f:
		f.disarmed = on


## It wants no more of this: nothing drawn, nothing aimed.
func _stand_down() -> void:
	_aim = 0.0
	_burst = 0
	_wind = 0.0
	_guard = false
	_pounce = 0.0
	mind = "flee"
	_flee_t = 9999.0
	_show_wind(-1.0)


## (host) Hauled along by another: where its body is, is where it is drawn to (_trail_tick, on every machine).
func haul_to(at: Vector3) -> void:
	global_position = Vector3(at.x, float(_limp_ground().call(at.x, at.z)) + float(spec.radius), at.z)


## Its limp body follows when it is moved: held by the collar, the rest trailing over the ground (Limp.haul).
func _trail_tick(delta: float) -> void:
	if not _fainted or _limp == null or not is_instance_valid(_limp):
		_lay_at = Vector3.INF
		return
	if _lay_at == Vector3.INF:
		_lay_at = global_position
		return
	var moved := Vector2(global_position.x - _lay_at.x, global_position.z - _lay_at.z).length()
	if moved > 0.02:
		_lay_at = global_position
		_still_t = 0.0
		_limp.haul(global_position + Vector3(0, 0.42 - float(spec.radius), 0))
	elif _still_t < 0.5:
		_still_t += delta
		if _still_t >= 0.5:
			_limp.let_lie()


var _wound_t := 0.0

## What runs from it: drops along its way, as many and as big as it bleeds, and a pool where it lies.
func _leak(delta: float, rate: float, tone: String, lying: bool) -> void:
	if rate <= 0.0 or Net.dedicated or level.player == null or global_position.distance_squared_to(level.player.global_position) > 3600.0:
		return
	var c := Anatomy.colour(BLOOD.get(kind, Color(0.27, 0.012, 0.01)), tone)
	if lying:
		if not _pooled:
			_pooled = true
			Stain.pool(level, global_position, c, clampf(0.6 + rate * 40.0, 0.6, 1.6) * float(spec.get("size", 1.0)), 14.0, 90.0)
		return
	_drip -= delta
	if _drip > 0.0:
		return
	_drip = clampf(0.0012 / rate, 0.1, 1.6) * randf_range(0.7, 1.3)
	Stain.drip(level, global_position + Vector3(randf_range(-0.15, 0.15), 0.1, randf_range(-0.15, 0.15)), c, clampf(0.06 + rate * 7.0, 0.07, 0.3))


var _speak_t := -1.0
var _words: Label3D
var said_wounds := []   ## what it has said of its wounds (for the check)

## Whose voice it speaks of its wounds in: one of the two Unlit, or one of the four men of the road (bible, Road lines,
## "The wounded"; the bodies drawn for the Hearthless are all unshaven men, so its two women wait for bodies of their
## own). By its number, so it is the same on every machine and those who rose together differ.
func wound_voice() -> String:
	if kind.begins_with("hl_"):
		return "road.bandit_%d" % (1 + absi(net_id) % 4)
	return "road.unlit_%d" % (1 + absi(str(name).hash()) % 2)


## One of the Unlit or the Hearthless who is hurt says so, in the wounded lines of its voice: first where it is hurt, then that it bleeds, or
## asks, or is going. Murmured, with the words over its head, until the lines are recorded (WVoices).
func _speak_wounds(delta: float, c: Array, rate: float) -> void:
	if not human() or Net.dedicated or level.player == null:
		return
	if _speak_t < 0.0:
		_speak_t = randf_range(0.8, 2.0)
	_speak_t -= delta
	var asks := can_be_bound()   # (down, and may yet be helped: he has breath enough to ask)
	if _speak_t > 0.0 or (_fainted and not asks) or global_position.distance_squared_to(level.player.global_position) > (900.0 if not asks else 225.0):
		return
	_speak_t = randf_range(7.0, 13.0)
	var what := "bleed" if rate > 0.004 else "plea"
	if asks:
		what = "plea" if randf() < 0.65 else "fading"
	elif float(c[3]) > 0.6:
		what = "fading"
	elif said_wounds.is_empty():
		if float(c[0]) > 0.3:
			what = "leg"
		elif float(c[2]) > 0.3:
			what = "arm"
		elif rate > 0.0:
			what = "chest"
	elif randf() < 0.4:
		what = "plea"
	say_wounded(what)


## One of its voice's lines of that kind, said, with its words over its head until it is recorded.
func say_wounded(what: String, line := "") -> void:
	if Net.dedicated or level.player == null:
		return
	var vid := wound_voice()
	if line == "":
		line = WVoices.wounded_line(vid, what)
	if line == "":
		return
	said_wounds.append(line)
	_say_line(vid, line)


func _say_line(vid: String, line: String) -> void:
	var v := WVoices.on(self, vid, vid)
	v.say(line, clampf(line.length() / 40.0, 0.7, 2.6))
	if is_instance_valid(_words):
		_words.queue_free()
	if WVoices.text_over_head(v):
		_words = Label3D.new()
		_words.text = line
		_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_words.font_size = 40
		_words.pixel_size = 0.005
		_words.modulate = Color(1.0, 0.95, 0.8)
		_words.outline_size = 8
		_words.width = 900
		_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(_words)
		_words.global_position = (head.global_position if head and is_instance_valid(head) else global_position + Vector3.UP * 1.6) + Vector3.UP * 0.45
		get_tree().create_timer(clampf(line.length() / 12.0, 3.0, 6.0), false).timeout.connect(_words.queue_free)


## A hole where each round went in.
func _mark_wounds(ways: Array, open: bool) -> void:
	if not open or Net.dedicated or not is_inside_tree():
		return
	var c: Color = BLOOD.get(kind, Color(0.27, 0.012, 0.01))
	for w in ways.slice(0, 2):
		Stain.wound(self, w[0], -(w[1] as Vector3), c, 0.45 if harm_pierce < 0.8 else 0.3)


## The ways told from one machine to another: in the body's own space, for it may stand a little elsewhere there.
static func ways_to(b: Node3D, ways: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var inv := b.global_transform.affine_inverse()
	for w in ways.slice(0, 12):
		var at: Vector3 = inv * (w[0] as Vector3)
		var d: Vector3 = (inv.basis * (w[1] as Vector3)).normalized()
		out.append_array([at.x, at.y, at.z, d.x, d.y, d.z, float(w[2]), float(w[3])])
	if b.has_meta("blast_kpa") or b.has_meta("blast_frags"):   # a burst's push and its fragments go as a way of no depth
		out.append_array([float(b.get_meta("blast_kpa", 0.0)), float(b.get_meta("blast_frags", {}).get("n", 0)), 0, 0, 0, 0, -1, 0])
	return out


static func ways_from(b: Node3D, a: PackedFloat32Array) -> Array:
	var out := []
	for i in range(0, mini(a.size(), 96) - 7, 8):
		var ok := true
		for j in 8:
			ok = ok and is_finite(a[i + j])
		if not ok:
			continue
		if a[i + 6] < 0.0:
			b.set_meta("blast_kpa", clampf(a[i], 0.0, 5000.0))
			b.set_meta("blast_frags", {"n": clampi(int(a[i + 1]), 0, 9)})
			continue
		var at := Vector3(a[i], a[i + 1], a[i + 2]).limit_length(12.0)
		out.append([b.global_transform * at, (b.global_basis * Vector3(a[i + 3], a[i + 4], a[i + 5])).normalized(), clampf(a[i + 6], 0.0, 3.0), clampf(a[i + 7], 0.0, 5000.0)])
	return out


## How much its footing can take: a share of its health (more for the heavy), as the world's foe skill sets.
func poise_max() -> float:
	var heavy: bool = kind in ["idol", "brute", "elite"] or float(spec.get("hp", 0.0)) >= 150.0
	var k := (WRules.stagger_at() / 0.3) if Game.wasteland else 1.0
	return max_hp * (POISE_FRAC_HEAVY if heavy else POISE_FRAC) * k


static var poise_breaks := 0   ## (for the tests)

## A spit is gathered before it comes (bible, the Bile Choir: "it hums before it spits: three notes, always
## the same three"; the Ash Lion's fan likewise): it rises, glows and hums, then lets fly at where its prey is
## then, so a pilgrim who hears it can duck or step behind cover (polish pass, 3.1).
## The sound a friend's machine plays when a foe begins to gather (name, dB, pitch).
const TELL_SOUND := {"spitter": ["saucer_hum", -5, 1.4], "elite": ["saucer_hum", -4, 1.2], "brute": ["roar", 0, 0.75],
	"rusher": ["growl_0", -4, 1.1], "spider": ["spider_hiss", -3, 1.0], "lurker": ["growl_1", -4, 1.0]}
const SPIT_WIND := {"spitter": 0.5, "elite": 0.65}
var _spit_wind := 0.0
static var spits_gathered := 0   ## (for the tests)

func _gather_spit(p: Node3D, fan: bool) -> void:
	if body and body.silent:
		return   # its throat is burst
	var t := float(SPIT_WIND.get(kind, 0.5)) / sqrt(Game.difficulty_scale("speed")) * (WRules.windup() if Game.wasteland else 1.0)
	_spit_wind = t
	spits_gathered += 1
	if kind == "elite":
		_sculpt_act(t / 0.5)   # the lion gathers, and its fire goes out at the middle of the act
	elif kind == "spitter":
		_sculpt_act(t / 0.7)   # the choir hums its three notes, then spits
	_flash = maxf(_flash, 0.6)
	var own_gather: String = VOICE.get(_voice_key(), {}).get("gather", "")
	if own_gather != "":
		_cry_own(own_gather, 0.0)   # the Kulshedra draws her fire in through her teeth
	else:
		for n in 3:   # three notes, rising
			get_tree().create_timer(t * n / 3.0, false).timeout.connect(func():
				if is_instance_valid(self) and _alive:
					level.sfx("saucer_hum", -6 + n, global_position, 1.3 + 0.18 * n))
	get_tree().create_timer(t, false).timeout.connect(func():
		_spit_wind = 0.0
		if not is_instance_valid(self) or not _alive or _stagger > 0.0 or not is_instance_valid(p) or hidden:
			return
		var aim := p.global_position + Vector3(0, 1.3 - _low(p), 0)
		if not _can_see(aim):
			return   # it has lost sight of its prey while it gathered
		if fan:
			for k in [-0.2, 0.0, 0.2]:
				_spit(global_position + Vector3(0, 0.8, 0) + (aim - global_position).rotated(Vector3.UP, k))
		else:
			_spit(aim))


## How long a spring is gathered before it comes: long enough to read and step aside, at the waste's
## own pace (the difficulty's speed and the world's rules shorten or lengthen it as they do bites).
const POUNCE := {"charge": 0.7, "leap": 0.32}
var _pounce := 0.0
var _pounce_total := 0.0
var _pounce_kind := ""
var _pounce_dir := Vector3.FORWARD
static var pounces := {}   ## (for the tests) springs gathered, by kind

func _begin_pounce(what: String, dir: Vector3) -> void:
	if float(_carry[0]) > 0.0 or float(_carry[1]) > 0.0 or (body and body.yoke):
		return   # (lamed, or its yoke broken: it cannot spring or charge)
	_pounce_kind = what
	if kind == "rusher":
		_stalk_go = false   # sprung: it falls back to circling, and waits for the next opening
		_stalk = 0.0
	_pounce_total = float(POUNCE[what]) / sqrt(Game.difficulty_scale("speed")) * (WRules.windup() if Game.wasteland else 1.0)
	_pounce = _pounce_total
	_pounce_dir = Vector3(dir.x, 0, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.01 else Vector3.FORWARD
	pounces[what] = int(pounces.get(what, 0)) + 1
	if what == "charge":
		var lane := 14.0
		level.shared("_w_warn", [global_position + dir * lane * 0.5, lane * 0.5, _pounce_total, 1, atan2(dir.x, dir.z), spec.radius + 0.8])


## Its footing gives: it reels, its gathering blow is lost, and for a moment it takes more harm.
func _break_poise(from_dir: Vector3, steady: bool) -> void:
	poise_breaks += 1
	_broken = BROKEN_SECS
	_stagger = BROKEN_SECS
	poise = poise_max()
	if _wind > 0.0 or _pounce > 0.0:
		_wind = 0.0
		_pounce = 0.0
		_show_wind(-1.0)
	if not steady:
		_knock += from_dir.normalized() * 3.0
	level.sfx("thud", -4, global_position, 0.7)


## Champions: in the harder lands, now and then a foe stands out from its kind with one way of its own,
## twice the health, and better pickings. Its name is gilded and its kind's colour is laid over it.
const CHAMPION := {
	"swift": {"name": "Swift", "tint": Color(0.95, 0.9, 0.55)},
	"plated": {"name": "Plated", "tint": Color(0.6, 0.62, 0.66)},
	"burning": {"name": "Burning", "tint": Color(1.0, 0.45, 0.12)},
	"splitting": {"name": "Splitting", "tint": Color(0.5, 0.85, 0.4)},
	"warded": {"name": "Warded", "tint": Color(0.45, 0.65, 1.0)},
}
var champion := ""


func become_champion(tr: String) -> void:
	if champion != "" or not CHAMPION.has(tr):
		return
	champion = tr
	set_meta("champion", tr)
	spec = spec.duplicate(true)
	if not puppet:
		max_hp *= 2.0
		hp = max_hp
	match tr:
		"swift":
			spec.speed = float(spec.speed) * 1.4
		"plated":
			if not puppet:
				plate += 40.0 + max_hp * 0.25
			if _fb and not kind in ["knight", "unlit_brute"]:
				_fb.wear_plate(true)
		"burning":
			spec["burn"] = 3.0
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.5, 0.2)
			l.light_energy = 1.0
			l.omni_range = 3.5
			l.position.y = 1.0
			add_child(l)
	_tint(CHAMPION[tr].tint)
	if _name_l:
		_name_l.text = "%s %s" % [CHAMPION[tr].name, str(spec.get("name", ""))]
		_name_l.modulate = Color(1.0, 0.82, 0.35, _name_l.modulate.a)


## A champion's own way, at its death: a splitting one breaks into two lesser of its kind.
func _champion_die() -> void:
	if champion != "splitting" or puppet or has_meta("shard"):
		return
	var lvl = level
	var k: String = variant if variant != "" else kind
	var at := global_position
	var raid := has_meta("raid")
	lvl.get_tree().create_timer(0.2, false).timeout.connect(func():
		for i in 2:
			var o = lvl.spawn_at(k, at + Vector3(randf_range(-2, 2), 0.3, randf_range(-2, 2)))
			if o:
				o.set_meta("shard", true)
				if raid:
					o.set_meta("raid", true)
				o.max_hp *= 0.5
				o.hp = o.max_hp)


func is_alive() -> bool:
	return _alive


## A spray where the blow landed and a stain on the ground under it, unless blood is turned off.
func bleed(from_dir: Vector3, amount: float) -> void:
	if Net.dedicated or not is_inside_tree():
		return
	if not Game.blood:
		# With blood off a blow still shows where it landed: a puff of the waste's dust off the body
		dust_shown += 1
		var d0 := from_dir.normalized() if from_dir.length() > 0.01 else Vector3.FORWARD
		level.puff(global_position + Vector3(0, float(spec.get("radius", 0.5)) * 0.9, 0) - d0 * float(spec.get("radius", 0.5)) * 0.5, -d0)
		return
	blood_shown += 1
	var c: Color = BLOOD.get(kind, Color(0.3, 0.015, 0.01))
	var r: float = spec.get("radius", 0.5)
	var d := from_dir.normalized() if from_dir.length() > 0.01 else Vector3.FORWARD
	# Where the round came out: the far side of the body, about chest high
	var at := global_position + Vector3(0, r * 0.9, 0) + d * r * 0.5
	var hard := clampf(amount / 20.0, 0.3, 1.5)
	# A quick wet mist, catching the light of the hour, gone in a blink
	var mist := CPUParticles3D.new()
	mist.one_shot = true
	mist.emitting = false
	mist.amount = 6
	mist.lifetime = 0.45
	mist.explosiveness = 1.0
	mist.direction = d
	mist.spread = 25.0
	mist.initial_velocity_min = 0.8
	mist.initial_velocity_max = 2.0
	mist.damping_min = 3.0
	mist.damping_max = 5.0
	mist.gravity = Vector3(0, -1.0, 0)
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.6))
	mist.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(c, 0.75))
	fade.set_color(1, Color(c, 0.0))
	mist.color_ramp = fade
	var mq := QuadMesh.new()
	mq.size = Vector2(0.35, 0.35) * hard
	mq.material = _blood_mat("mist")
	mist.mesh = mq
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Drops thrown out of the far side, falling as they go
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = clampi(int(amount * 0.8), 8, 26)
	p.lifetime = 0.9
	p.explosiveness = 0.9
	p.direction = (d + Vector3(0, 0.25, 0)).normalized()
	p.spread = 18.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	p.color = c
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	q.material = _blood_mat("drop")
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for fx in [mist, p]:
		level.add_child(fx)
		fx.global_position = at
		fx.emitting = true
		get_tree().create_timer(1.3, false).timeout.connect(fx.queue_free)
	if kind == "saucer":
		return
	# Where it lands: thrown on a wall close behind, or else on the ground beyond, its streaks pointing the way
	# the round went. Small blows leave a little, hard ones a lot.
	var space := get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + d * 3.5, 1))
	if not wall.is_empty() and absf((wall.normal as Vector3).y) < 0.6:
		var n: Vector3 = wall.normal
		_splat(wall.position, n, Vector3.UP.slide(n).normalized() * 0.3 - Vector3.UP, c, clampf(0.5 + amount * 0.03, 0.5, 1.6) * maxf(1.0, r))
	if amount >= 5.0 or randf() < 0.5:
		var g := global_position + d * randf_range(0.4, 1.4) * maxf(1.0, r)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 2, 0), g - Vector3(0, 6, 0), 1))
		if not hit.is_empty():
			_splat(hit.position, hit.normal, d, c, clampf(0.6 + amount * 0.03, 0.6, 1.6) * maxf(1.0, r * 1.3))


static var exit_sprays := 0   ## (for the tests)
static var _spray_ms: Array[int] = []   ## when the last sprays were made, so a held minigun does not flood the frame
const SPRAY_FAST := 300.0   ## a round leaving the body faster than this (m/s) throws a spray out of the exit wound
const SPRAY_MAX := 10       ## at most this many sprays a second

## A round has come out of this body at `at`, going along d at speed v: if it left fast, it throws a jet of
## blood out of the exit wound, a cone of drops and mist along its line, and a stain on what stands behind.
func exit_spray(at: Vector3, d: Vector3, v: float) -> void:
	if Net.dedicated or not is_inside_tree() or v < SPRAY_FAST or kind == "saucer":
		return
	var now := Game.ms()
	while not _spray_ms.is_empty() and now - _spray_ms[0] > 1000:
		_spray_ms.pop_front()
	if _spray_ms.size() >= SPRAY_MAX:
		return
	_spray_ms.append(now)
	exit_sprays += 1
	d = d.normalized()
	if not Game.blood:
		level.puff(at, d)
		return
	var c: Color = BLOOD.get(kind, Color(0.3, 0.015, 0.01))
	var k := clampf((v - SPRAY_FAST) / 500.0, 0.0, 1.0)   # 300 m/s: a short jet; a rifle's 800: a long one
	var jet := CPUParticles3D.new()
	jet.one_shot = true
	jet.emitting = false
	jet.amount = int(lerpf(14.0, 34.0, k))
	jet.lifetime = 0.8
	jet.explosiveness = 0.95
	jet.direction = d
	jet.spread = lerpf(16.0, 8.0, k)
	jet.initial_velocity_min = lerpf(3.0, 7.0, k)
	jet.initial_velocity_max = lerpf(7.0, 16.0, k)
	jet.damping_min = 1.0
	jet.damping_max = 3.0
	jet.gravity = Vector3(0, -9.8, 0)
	jet.scale_amount_min = 0.4
	jet.scale_amount_max = 1.4
	jet.color = c
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	q.material = _blood_mat("drop")
	jet.mesh = q
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mist := CPUParticles3D.new()
	mist.one_shot = true
	mist.emitting = false
	mist.amount = 8
	mist.lifetime = 0.6
	mist.explosiveness = 1.0
	mist.direction = d
	mist.spread = 12.0
	mist.initial_velocity_min = lerpf(2.0, 4.0, k)
	mist.initial_velocity_max = lerpf(4.0, 9.0, k)
	mist.damping_min = 6.0
	mist.damping_max = 9.0
	mist.gravity = Vector3(0, -0.6, 0)
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.3))
	grow.add_point(Vector2(1, 2.0))
	mist.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(c, 0.7))
	fade.set_color(1, Color(c, 0.0))
	mist.color_ramp = fade
	var mq := QuadMesh.new()
	mq.size = Vector2(0.3, 0.3)
	mq.material = _blood_mat("mist")
	mist.mesh = mq
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for fx in [jet, mist]:
		level.add_child(fx)
		fx.global_position = at
		fx.emitting = true
		get_tree().create_timer(1.2, false).timeout.connect(fx.queue_free)
	# Thrown onto what stands behind, within reach of the jet: a long stain running the way the round went
	var space := get_world_3d().direct_space_state
	var reach := lerpf(2.5, 6.0, k)
	var q2 := PhysicsRayQueryParameters3D.create(at, at + d * reach, 1)
	var wall := space.intersect_ray(q2)
	if not wall.is_empty():
		var n: Vector3 = wall.normal
		var way: Vector3 = d if absf(n.y) > 0.6 else Vector3.UP.slide(n).normalized() * 0.3 - Vector3.UP
		_splat(wall.position, n, way, c, lerpf(0.8, 1.6, k))
	else:
		var g := at + d * reach * 0.6
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 2, 0), g - Vector3(0, 6, 0), 1))
		if not hit.is_empty():
			_splat(hit.position, hit.normal, d, c, lerpf(0.8, 1.5, k))


## A stain laid on a surface (normal n), its throw running along `way`; it dries and fades after a while (Stain).
func _splat(pos: Vector3, n: Vector3, way: Vector3, c: Color, size: float) -> void:
	Stain.lay(level, pos, n, way, c, size)


static var _blood_tx := {}
static var _blood_mats := {}

## Blood's own pictures (made by tools/make_blood.py); the old round blot if one is missing.
static func _blood_tex(name: String) -> Texture2D:
	if not _blood_tx.has(name):
		var path := "res://assets/textures/blood/%s.png" % name
		_blood_tx[name] = load(path) if ResourceLoader.exists(path) else _blot_tex()
	return _blood_tx[name]


## The drops are wet and take the light; the mist is soft and fades near the eye.
static func _blood_mat(name: String) -> StandardMaterial3D:
	if not _blood_mats.has(name):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = _blood_tex(name)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		m.roughness = 0.25 if name == "drop" else 0.9
		if name == "mist":
			m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
			m.distance_fade_min_distance = 0.3
			m.distance_fade_max_distance = 1.5
		_blood_mats[name] = m
	return _blood_mats[name]


static func _blot_tex() -> Texture2D:
	if _blot:
		return _blot
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	var blobs: Array = [[Vector2(32, 32), 18.0]]
	for i in 7:
		blobs.append([Vector2(32, 32) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(10, 22), rng.randf_range(3, 8)])
	for y in n:
		for x in n:
			var a := 0.0
			for b in blobs:
				a = maxf(a, clampf(1.0 - (Vector2(x, y).distance_to(b[0]) - b[1]) / 3.0, 0.0, 1.0))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_blot = ImageTexture.create_from_image(img)
	return _blot


## Each kind's last sound as it falls, so a fight can be followed by ear: a rusher's shriek breaks and falls
## away, a brute groans, the Unlit cry out low and choked (they never shout), the Hollowed let out the pilgrim's
## long moan, the hollow keepers whisper out. Kinds not here (bursting, burning out, falling from the sky) end
## in their own way. (The voices: tools/make_mob_voices.py.)
const LAST_CRY := {"rusher": "death_shriek", "howler": "death_shriek", "spitter": "hiss", "serpent": "hiss",
	"spider": "spider_hiss", "swarm": "critter", "mite": "critter", "lurker": "screech", "elite": "roar",
	"brute": "troll", "unlit_brute": "unlit_death", "colossus": "troll", "lampeater": "growl", "unseen": "unseen_scream",
	"unlit_gun": "unlit_death", "unlit_blade": "unlit_death", "unlit_mark": "unlit_death", "unlit_flame": "unlit_death", "saltrifle": "growl",
	"hl_bow": "unlit_death", "hl_rifle": "unlit_death", "hl_pistol": "unlit_death", "hl_shot": "unlit_death", "hl_knife": "unlit_death", "hl_spear": "unlit_death",
	"knight": "troll", "warden": "troll", "stranger": "growl",
	"hollow": "hollow_death", "saltbone": "whispers", "drowned": "hollow_death", "deacon": "whispers", "vigil": "whispers"}
## The last cries heard, by sound (for the check).
static var last_cries := {}


## The great ones' last words (bible, Foes): who each was, and what they say as they fall. Spoken from where its
## head was, in the voice of the person it had been, when that line has been recorded (tools/voices); with no
## recording it falls with the cry it always had.
const LAST_WORDS := {
	"boss_ash": ["great.hilde", "Has everyone eaten?"],
	"boss_dunes": ["great.sunniva", "We only wanted to finish the verse."],
	"boss_salt": ["great.anselm", "Are they back? I cannot see from here."],
	"boss_forest": ["great.maelis", "I only looked away once."],
	"boss_basalt": ["great.ottokar", "Do not look at me like that."],
	"boss_marsh": ["great.agathe", "I counted them. I counted them all."]}
static var last_words_said := 0   ## (for the check)
## The bible's rule is that only a pilgrim who has read the lair's object (a ledger, a hymn sheet, a child's slate)
## hears the words. No lair has its object yet, so for now every great one speaks; when they come, set this and
## give the level a lair_known(kind) -> bool.
const LAST_WORDS_NEED_LAIR := false


## Says its last words where it fell. True if it did (then no cry); the voice stays a moment after the body.
func _last_word() -> bool:
	var lw = LAST_WORDS.get(boss)
	if lw == null or Game.get("spoken_voices") == false or WVoices.clip(lw[0], lw[1]) == null:
		return false
	if LAST_WORDS_NEED_LAIR and not (level.has_method("lair_known") and level.call("lair_known", boss)):
		return false
	var at := Node3D.new()
	level.add_child(at)
	at.global_position = (head.global_position if head and is_instance_valid(head) else global_position + Vector3(0, 2, 0))
	at.global_basis = global_basis
	var v := WVoices.on(at, lw[0], "", 0.0)
	var secs := v.say(lw[1])
	if level.get("hud") and level.hud.has_method("subtitle"):
		level.hud.subtitle(str(spec.get("name", "")), lw[1], secs + 0.5)
	get_tree().create_timer(secs + 1.0, false).timeout.connect(at.queue_free)
	last_words_said += 1
	return true


func _last_cry() -> void:
	if _last_word():
		return
	var c: String = LAST_CRY.get(kind, "")
	var own: String = VOICE.get(_voice_key(), {}).get("last", "")
	if own != "":
		last_cries[own] = int(last_cries.get(own, 0)) + 1
		_cry_own(own, -3.0)
		return
	if c == "":
		return
	last_cries[c] = int(last_cries.get(c, 0)) + 1
	_cry(c, -5.0 if c != "whispers" else -2.0, c in HUMAN_CRIES)


## The nearest of the Hearthless who saw him fall says so.
func _seen_to_fall() -> void:
	var near: LesserSpeeb = null
	var nd := 22.0
	for e in level.enemies:
		if is_instance_valid(e) and e is LesserSpeeb and e != self and e.is_alive() and e.kind.begins_with("hl_") and not e.is_down() and e._speak_t < 6.0:
			var d: float = e.global_position.distance_to(global_position)
			if d < nd:
				nd = d
				near = e
	if near and randf() < 0.7 and level.player and near.global_position.distance_to(level.player.global_position) < 40.0:
		near._speak_t = 9.0
		near.say_wounded("witness")


func die(slain: bool) -> void:
	if not _alive:
		return
	_alive = false
	if has_meta("band") and level and level.get("enemies") is Array:
		# its band's other guns see it fall (their nerves, foe_nerves)
		for e in level.enemies:
			if is_instance_valid(e) and e != self and e is LesserSpeeb and e.get_meta("band", null) == get_meta("band") and e.global_position.distance_to(global_position) < 40.0:
				e._fell_t = 0.0
	if slain and not puppet and boss == "" and not cns_drop:
		# Its brain stopped; or, of one that has none or is too great for that, a round to the head took the last of it
		cns_drop = (body != null and body.nerve) or (harm_head and harm_kind in ["bullet", "shot"] and (body == null or body.hardy or not body.plan.get("brain", false)))
	_bar_empty()
	if kind == "bloater" and slain and not puppet:
		_burst_fire()
	if kind == "swarm" and slain:
		# A mote bursts into embers: whoever stands close is burned (each pilgrim's own, so puppets too)
		Arms.blast_fx(level, global_position + Vector3(0, 0.3, 0), 1.2)
		var me: Node3D = level.get("player")
		if me and is_instance_valid(me) and me.global_position.distance_to(global_position) < EMBER_REACH:
			level.damage_player(EMBER_HARM * level.foe_harm(), global_position)
	if spec.has("trait"):
		FoeTraits.on_die(self, slain)
	if slain and champion != "":
		_champion_die()
	if has_meta("wanted") or has_meta("tale"):
		set_meta("fell_slain", slain)   # (a tale's beast too, WIsleFolk)   # a town's named one (WWanted): slain, or only gone
	collision_layer = 0
	if _box_hb:
		_box_hb.collision_layer = 0   # (a Box Cat goes flat at once: nothing is left to stop a round)
	level.sfx("dissolve", -4, global_position)
	if slain:
		if spec.get("size", 1.0) >= 1.5:
			level.sfx("fall_heavy", -4, global_position)
		if puppet and cns_drop:
			level.sfx("skull_hit", 0, global_position)   # (its own machine heard it as it was struck)
		if _wsnd and _wsnd.down and _wsnd.human:
			_wsnd.last()
		elif body == null or not body.silent:   # (a throat laid open cries no more)
			_last_cry()
	var mine := credit if puppet else last_hitter == Net.me()
	if Net.authority() and not puppet:
		level.foes.erase(net_id)   # solo too: only a host's net tick swept the list, so solo kept every freed foe
	if Net.is_host() and not puppet:
		Net.foe_died(net_id, slain, last_hitter, cns_drop)
	if slain and not puppet and has_meta("band"):
		FoeCare.loss(self)
	if slain and kind.begins_with("hl_"):
		_seen_to_fall()
	if slain:
		level.burst(global_position, head.fur)
		if mine:
			level.on_enemy_slain(self)
			if Game.find_emoji(code) and Game.lesser.has(code):
				var e: Dictionary = Game.lesser[code]
				level.hud.notify("Recorded in the Book of Emojis\n%s: %s" % [e.name, e.decree])
		elif not puppet:
			level.team_kill(self)
	died.emit()
	var way := _fall_way()
	if slain and (boss == "" or cns_drop or _limp) and _go_limp():
		return   # (every slain body with bones goes limp; the great ones keep their own falls)
	if slain and spec.get("size", 1.0) < 1.5:
		level.sfx("fall", -4, global_position)
	# A body made with its own fall plays it (a head shot or a heavy blow throws it back by its bones instead),
	# lies a while, and sinks into the ash
	if slain and _scan_form and _scan_form._d.gaits.has("fall"):
		# a great one drawn in code goes down its own way (bible: "the great ones keep their own falls"), lies a
		# while where it fell, and sinks
		_go_slack()
		_scan_form.fall_t = 0.0
		level.sfx("fall_heavy", -2, global_position)
		_sink_away(6.0)
		return
	var own_die := ""
	if _fb and _fb.clips.has("die") and not _scan:
		own_die = "fb"
	elif _scan_anim and SCANS.has(_sk) and SCANS[_sk].size() > 5 and (SCANS[_sk][5] as Dictionary).has("die"):
		own_die = "scan"
	if slain and own_die != "" and not (way == "back" and (harm_head or harm_heavy)):
		if own_die == "fb":
			_fb.act("die")
		else:
			var dc: String = SCANS[_sk][5].die
			if _scan_anim.has_animation(dc):
				_scan_anim.speed_scale = 1.0
				_scan_anim.play(dc, 0.15)
				var da := _scan_anim.get_animation(dc)
				da.loop_mode = Animation.LOOP_NONE
		_sink_away(2.6)
		return
	if slain and (kind in WINGED or kind == "saucer" or (spec.get("wings", false) and _air_t > 0.5)):
		_fall_from_sky()
		return
	if slain and not kind in ["saucer", "wisp", "mite"] and not (_fb and _fb._float):
		var sk := _bones()
		var sl: Slump = Slump.start(sk, way, net_id) if sk else null
		_topple(way, sl != null)
		return
	if slain and (kind == "wisp" or (_fb and _fb._float)):
		_burn_out()
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.4, 0.05, 1.4) if slain else Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(queue_free)


## A winged form or a disc, slain in the air, drops: wings still, turning as it falls, it strikes the ground
## (the disc bursts there), lies a moment and sinks.
func _fall_from_sky() -> void:
	if _sculpt:
		_sculpt.dead = true   # wings still, it falls as itself
		_sculpt.far = false
		_sculpt.visible = true
	var from := global_position
	var ground := from.y - 30.0
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space:
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 80.0, 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			ground = (hit.position as Vector3).y
	var lie := float(spec.radius) * (0.4 if kind == "saucer" else 0.6)
	var h := maxf(from.y - ground - lie, 0.0)
	var t := clampf(sqrt(2.0 * h / 9.8), 0.25, 2.4)
	var spin := randf_range(-1.0, 1.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "global_position:y", ground + lie, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:y", rotation.y + spin * 4.0, t)
	tw.tween_property(self, "rotation:z", rotation.z + (1.2 if kind == "saucer" else 2.6) * signf(spin + 0.01), t)
	tw.chain().tween_callback(func():
		level.sfx("fall_heavy" if kind == "saucer" else "fall", -2 if kind == "saucer" else -8, global_position)
		if kind == "saucer":
			level.sfx("boom", -2, global_position)
			level.burst(global_position, Color(1.0, 0.5, 0.2))
			level.burst(global_position + Vector3.UP * 0.5, Color(0.3, 0.28, 0.26)))
	tw.chain().tween_property(self, "rotation:x", rotation.x + 0.25, 0.15).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_interval(1.4)
	tw.chain().tween_property(self, "position:y", ground - 1.0 * float(spec.get("size", 1.0)), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)


## A ghost or a wisp burns out: it rises, drawn thin, sheds embers and fades.
func _burn_out() -> void:
	var col: Color = Color(1.0, 0.55, 0.2) if kind == "wisp" or spec.has("burn") else Color(0.7, 0.85, 1.0)
	level.burst(global_position + Vector3.UP * 0.6, col)
	for l in find_children("*", "OmniLight3D", true, false):
		create_tween().tween_property(l, "light_energy", 0.0, 0.9)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y + 1.4, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3(0.15, 1.7, 0.15), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:y", rotation.y + PI * 1.5, 1.0)
	tw.chain().tween_callback(func(): level.burst(global_position + Vector3.UP * 1.2, col))
	tw.chain().tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.15)
	tw.chain().tween_callback(queue_free)


## How the last blow drives it down: driven forward it crumples, driven back (from before it) it is thrown
## back, and struck from the side it twists as it goes (see Slump).
func _fall_way() -> String:
	if absf(_flinch.y) > absf(_flinch.x) * 1.5:
		return "twist"
	return "crumple" if _flinch.x >= 0.0 else "back"


## The skeleton of its body, if it has one a fall can be made by.
func _bones() -> Skeleton3D:
	var top: Node = _scan if _scan else (_fb if _fb and not _fb._float else null)
	if top == null:
		return null
	var sks := top.find_children("*", "Skeleton3D", true, false)
	return sks[0] if not sks.is_empty() else null


## A slain form falls the way the last blow drove it, lies a moment, and sinks into the ash. A body with
## bones folds by them first (bones: the knees give a moment before it tips).
func _topple(way := "crumple", bones := false) -> void:
	_go_slack()
	var side := 1.0 if way != "back" else -1.0
	var roll := clampf(_flinch.y * 2.0, -0.5, 0.5)
	var axis := "rotation:x"
	var tip := 1.45
	if way == "twist":
		axis = "rotation:z"
		side = 1.0 if _flinch.y >= 0.0 else -1.0
		roll = 0.0
	if bones:
		# The legs fold under it: it goes down more than over
		tip = 1.25 if way != "crumple" else 1.05
	var start: float = rotation.x if axis == "rotation:x" else rotation.z
	var big := float(spec.get("size", 1.0)) >= 1.5
	var fall := (0.75 if big else 0.5) + (0.15 if bones else 0.0)
	var tw := create_tween()
	if bones:
		tw.tween_interval(0.18)
	tw.set_parallel(true)
	tw.tween_property(self, axis, start + side * tip, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if axis == "rotation:x":
		tw.tween_property(self, "rotation:z", rotation.z + roll, fall)
	tw.chain().tween_property(self, axis, start + side * (tip - 0.12), 0.12).set_trans(Tween.TRANS_SINE)
	if bones:
		tw.parallel().tween_property(self, "position:y", position.y - 0.25 * float(spec.get("size", 1.0)), 0.2)
	tw.chain().tween_interval(1.6)
	tw.chain().tween_property(self, "position:y", position.y - 1.2 * float(spec.get("size", 1.0)), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)


## Its body stops being moved: its clip and its gait stay where they were, it is drawn as itself and never handed
## to the crowd, and what it dragged is let go.
func _go_slack() -> void:
	if _fb and _fb.anim:
		_fb.anim.speed_scale = 0.0   # the walk stops where it was: the body goes slack
	if _scan_anim:
		_scan_anim.speed_scale = 0.0
	if _scan_form:
		_scan_form.dead = true
	if _fb and _fb.form:
		_fb.form.dead = true
		_fb.form.far = false
		_fb.form.visible = true
	if _sculpt:
		_sculpt.dead = true   # the legs go slack where they were, and it falls as itself, never handed to the crowd
		_sculpt.far = false
		_sculpt.visible = true
	if _rope:
		_rope.visible = false   # the rope falls from its hand; the load stays where it lies


# ---------------------------------------------------------------- gone limp (Limp; bible, Gameplay 16)

## Slain, or its nerves stopped: it drops where it stands, under gravity, with no clip and no wait. False when it has a
## way of its own to go (one that floats burns out, a disc or a mote falls from the sky).
func _go_limp() -> bool:
	if _limp and _fainted:
		# struck dead where it lay knocked out: it only lies there
		_go_slack()
		_sink_away(2.6)
		return true
	if is_instance_valid(_limp):
		_limp.queue_free()   # (struck dead as it was getting up: down it goes again)
	_limp = null
	if kind in ["saucer", "wisp", "swarm", "mite", "serpent", "lampeater"] or _buried > 0.5 or (_fb and _fb._float) or Net.dedicated:
		return false
	if cns_drop and kind == "rusher" and variant == "" and _sculpt and boss == "" and _run_on <= 0.0:
		# (bible, Foes: "the runner's legs carry it two or three strides after the head is gone")
		var v := Vector3(velocity.x, 0, velocity.z)
		if puppet:
			v = Vector3(_net_v.x, 0, _net_v.z)
		if v.length() < 0.8:
			v = Vector3(sin(rotation.y), 0, cos(rotation.y))
		_run_v = v.normalized() * clampf(v.length(), 3.6, 6.5)
		var gt: Dictionary = _sculpt._d.gaits["run"]
		_run_on = clampf(2.5 / (float(gt.f) * clampf(_run_v.length() / (float(gt.v) * _sculpt.scale.x), 0.45, 2.2)), 0.4, 1.3)
		return true
	_drop_limp()
	return true


## The strides it takes with no head to take them: straight on, over the ground, until they are spent or something
## stands in the way.
func _run_on_tick(delta: float) -> void:
	_run_on -= delta
	var to := global_position + _run_v * delta
	var gy: float = _limp_ground().call(to.x, to.z)
	var stuck := absf(gy + float(spec.radius) - global_position.y) > 0.6
	if not stuck and is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.25, 0), to + _run_v.normalized() * 0.6 + Vector3(0, 0.25, 0), 1)
		stuck = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if not stuck:
		global_position = Vector3(to.x, lerpf(global_position.y, gy + float(spec.radius), minf(1.0, delta * 12.0)), to.z)
		if _sculpt:
			_sculpt.pace = _run_v.length()
			_sculpt.strike = -1.0
			_sculpt.tick(delta)
	if stuck or _run_on <= 0.0:
		_run_on = 0.0
		velocity = _run_v
		_drop_limp()


func _drop_limp() -> void:
	_go_slack()
	if _grow_tw:
		_grow_tw.kill()
		scale = Vector3.ONE
	if not _start_limp(false):
		_drop_plain()
	WoundSounds.drop(level, self, float(spec.get("size", 1.0)))
	_sink_away(3.4)


## Its bones given to Limp. False when it has none, or too many are falling, or it is too far off to see.
func _start_limp(knocked: bool) -> bool:
	var f: SculptForm = _sculpt if _sculpt else (_fb.form if _fb else _scan_form)
	var s: Skeleton3D = f.skel if f else _bones()
	if s == null:
		return false
	if _scan_anim:
		_scan_anim.pause()
	var stood := []
	if f == null:
		for b in s.get_bone_count():
			stood.append([s.get_bone_pose_position(b), s.get_bone_pose_rotation(b)])
	# the blow's way, as the body leans from it: a bullet moves a body very little
	var push := global_basis * Vector3(-_flinch.y, 0, _flinch.x) * 1.5
	push.y = 0.0
	var most := 0.6
	if harm_kind == "blast":
		push *= 4.0
		most = 2.4
	var v := velocity if not puppet else _net_v
	var g := _limp_ground()
	_limp = Limp.start(s, {"form": f, "ground": g, "push": push.limit_length(most), "vel": v, "force": knocked})
	if _limp == null:
		return false
	_limp.stood = stood
	_limp.keep_hits = knocked
	if knocked and _sculpt:
		_limp.moved = func() -> void:
			head.position = _body_node.to_local(_limp.head_at() if _limp else _sculpt.head_at())
	# a wall close before it: it slides down that, and not through
	var way := Vector3(push.x, 0, push.z).normalized() if push.length() > 0.05 else global_basis.z.normalized()
	var tall := 1.5 * float(spec.get("size", 1.0))
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + way * tall, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and absf((hit.normal as Vector3).y) < 0.4:
		_limp.wall(hit.position, hit.normal)
	return true


## (x, z) -> what lies under it: the land, or a floor, a deck or a roof where it stands on one.
func _limp_ground() -> Callable:
	var tr = level.get("terrain")
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	var from := global_position.y + 0.2
	var feet := global_position.y - float(spec.radius)
	var hy := feet
	if space:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(global_position.x, from, global_position.z), global_position + Vector3.DOWN * 60.0, 1))
		if not hit.is_empty():
			hy = (hit.position as Vector3).y
	if tr != null and tr.has_method("height_at") and absf(float(tr.height_at(global_position.x, global_position.z)) - hy) < 0.3:
		return tr.height_at
	return func(x: float, z: float) -> float:
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, from, z), Vector3(x, from - 60.0, z), 1)) if space else {}
		return (h.position as Vector3).y if not h.is_empty() else hy


## The plain fall, for a body with no bones to fall by, one of too many falling at once, or one far off: over it
## goes at gravity's pace, to lie along the ground, with its knees given if it has any (Slump).
func _drop_plain() -> void:
	var g := _limp_ground()
	var f: SculptForm = _sculpt if _sculpt else (_fb.form if _fb else null)
	var r := float(spec.radius)
	var crown := 1.3 * float(spec.get("size", 1.0))
	if f:
		crown = f.head_at().y - (global_position.y - r)
	elif head and is_instance_valid(head):
		crown = head.global_position.y - (global_position.y - r)
	var side := -1.0 if _fall_way() == "back" else 1.0
	var long: bool = f != null and f._d.legs.size() >= 4   # on all fours it goes over on its side
	var s: Skeleton3D = f.skel if f else _bones()
	var under: float = g.call(global_position.x, global_position.z)
	var secs := sqrt(2.0 * maxf(crown, 0.15) / Limp.G) + sqrt(2.0 * maxf(global_position.y - r - under, 0.0) / Limp.G)
	if s and not long:
		Slump.start(s, "back" if side < 0.0 else "twist", net_id, secs)
	# where its head comes down, so it lies along a slope and not over it
	var over := global_basis * (Vector3(side, 0, 0) if long else Vector3(0, 0, side))
	var tip := global_position + over.normalized() * crown * 0.8
	var lean := atan2(float(g.call(tip.x, tip.z)) - under, crown * 0.8)
	var thick := (0.2 if long else 0.13) * crown
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "rotation:z" if long else "rotation:x", (-side if long else side) * (PI * 0.5 - lean), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", position.y - (global_position.y - under) + thick, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Knocked out (on), it goes down limp as a dead one does, alive; and later (off) gets up again over about a second.
## The pose only: what it may do meanwhile is its owner's affair (it should not be moved or made to strike).
func faint_pose(on: bool) -> void:
	if on == _fainted or (on and not _alive):
		return
	_fainted = on
	if Net.dedicated:
		return
	var f: SculptForm = _sculpt if _sculpt else (_fb.form if _fb else null)
	if on:
		if _limp and is_instance_valid(_limp):
			_limp.queue_free()   # (knocked down again as it was getting up)
			_limp = null
		if f:
			if f._loc.is_empty():
				return
			f.limp = true
			f.far = false
			f.visible = true
		_flinch = Vector2.ZERO
		rotation.x = 0.0
		rotation.z = 0.0
		if not _start_limp(true) and f:
			f.limp = false
		WoundSounds.drop(level, self, float(spec.get("size", 1.0)))
	elif _limp and is_instance_valid(_limp):
		var l := _limp
		l.tree_exited.connect(func() -> void:
			if _limp == l:
				_limp = null)
		if f:
			f.limp = false
			f.posed = 0   # (posed at once, seen or not: it gets up into how it is now, not how it stood)
		l.rise(1.7 if f and f._d.legs.size() == 2 else 1.0)


## How it carries its wounds, each 0..1. leg: a limp, at 1 the leg dragged. back: its legs gone, it hauls itself on
## its arms, low to the ground. arm: an arm hangs. weak: bent, its head down, swaying a little. The pose only.
func wound_pose(leg: float, back: float, arm: float, weak: float) -> void:
	var w := Vector4(clampf(leg, 0.0, 1.0), clampf(back, 0.0, 1.0), clampf(arm, 0.0, 1.0), clampf(weak, 0.0, 1.0))
	if w == _wound:
		return
	_wound = w
	var f: SculptForm = _sculpt if _sculpt else (_fb.form if _fb else null)
	if f:
		if is_inside_tree() and not _fainted:
			if _wound_tw:
				_wound_tw.kill()
			_wound_tw = create_tween()
			_wound_tw.tween_property(f, "wound", w, 0.35)   # (it sinks into it: a body does not snap)
		else:
			f.wound = w
		f.wound_side = -1.0 if net_id % 2 == 0 else 1.0   # (the same side on every machine)
	elif _scan:
		if not has_meta("scan_stood"):
			set_meta("scan_stood", _scan.transform)
		WoundPose.carry(_scan, get_meta("scan_stood"), w, -1.0 if net_id % 2 == 0 else 1.0, 1.5 * float(spec.get("size", 1.0)), 0.0)


## A body that fell by its own clip lies a while, then sinks into the ash.
func _sink_away(lie: float) -> void:
	var tf := create_tween()
	tf.tween_interval(lie)
	tf.tween_property(self, "position:y", position.y - 1.3 * float(spec.get("size", 1.0)), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tf.tween_callback(queue_free)


## The ember sack bursts: fire on everything near, the forms included.
func _burst_fire() -> void:
	var at := global_position
	Arms.blast(level, at, 4.0, 40.0, null, "fire")
	Arms.Thrown.burn(level, at, 3.5, 10.0, 5.0, true)
	for t in level.targets():
		var d: float = t.global_position.distance_to(at)
		if d < 4.5:
			level.hurt_target(t, 28.0 * (1.0 - d / 5.5), at, "blast")


## A form pressed against something built tears at it.
func _claw_at_wall() -> void:
	if _attack_cd > 0.0 or spec.bite <= 0.0:
		return
	var c := get_last_slide_collision()
	if c and level.on_blocked(self, c.get_collider(), spec.bite * 1.5):
		_attack_cd = 0.9
		level.sfx("bite", -6, global_position, 0.7)


var _cut_off := 0.0
var _sight_t := 0.0


## How far from the nearest pilgrim a form may be before it is let go. One on the hunt follows further, so
## backing off a fight no longer simply erases it (polish 3.2). Past the furthest a fight begins (Wasteland.RISE).
const LOST_CALM := 250.0
const LOST_HUNT := 300.0

func lost_at() -> float:
	if has_meta("bowl_warden"):
		return WBowls.WARDEN_LOST
	return LOST_HUNT if mind == "hunt" else LOST_CALM


## (0.51.1) A foe of the waste does not follow a pilgrim for ever. One who keeps away from it (out of its reach, or
## past a gunman's keeping distance) for CHASE_FOR seconds, or draws it LEASH metres from the place it was about,
## is given up: it turns round and walks back there, striking at nothing, and settles to its own business again.
## Struck on the way, it turns on them once more. Before, it followed until it was unmade far off, or was cut off
## and set down again near its prey, which looked as if it had vanished and risen beside them (once inside them).
## Those sent against a place (a raid, a beacon's attackers, a bowl's warden, a trial) and the great ones never
## give up.
const CHASE_FOR := 25.0     ## seconds of following a pilgrim who keeps away before it gives up
const LEASH := 80.0         ## how far from its own place it follows before it gives up (on the flat)
const CHASE_NEAR := 14.0    ## a pilgrim nearer than this is being fought, not followed (a gunman: its keeping distance + 12)
const HOME_PACE := 0.55     ## its pace going home, as a share of its hunting pace
const HOME_AT := 3.0        ## this near its place, it is home
const HOME_MOST := 60.0     ## a way home it cannot finish in this long: it settles where it is
const HOME_REST := 8.0      ## home again, it takes no notice by sight for this long (it does not turn straight round)
var homing := false         ## it has given up the chase and goes back to its place
var _chase_t := 0.0
var _homing_t := 0.0
var _homing_hp := 0.0
var _home_rest := 0.0
var _home_set := false
var _home_to: Node3D

## Whether this one may give up a chase: a form of the waste that keeps a place of its own.
func may_give_up() -> bool:
	if not Game.wasteland or puppet or boss != "" or kind in NEVER_UNAWARE or kind == "stranger" or mind == "flee":
		return false
	if level.get("foes_kept") or gives_up():
		return false
	for m in ["raid", "night_raid", "rush", "bowl_warden", "tether", "trial", "parley"]:
		if has_meta(m):
			return false
	return true


## (0.51.1) No foe keeps its place, nor goes about its business, inside a pilgrim's base: a place there (a ruin's
## guard by a ruin built over, one that gave a chase up there) is moved out past the base's edge (out_of_base).
## Before, foes that gave up a chase walked home into the base, or stood about its edge, and fired on the pilgrim
## whenever they stepped out. It may still come in hunting.
const HOME_CLEAR := 30.0   ## and this far on past the edge, so it does not stand about the edge of the base
func keep_out(p: Vector3) -> Vector3:
	if not (Game.wasteland and level and level.has_method("out_of_base")):
		return p
	var q: Vector3 = level.out_of_base(p)
	var d := Vector2(q.x - p.x, q.z - p.z)
	if d.length() < 0.1:
		return q
	var on: Vector3 = level.out_of_base(q + Vector3(d.x, 0, d.y).normalized() * HOME_CLEAR)
	if level.get("terrain") and level.terrain.is_water(on.x, on.z, 0.3) != level.terrain.is_water(q.x, q.z, 0.3):
		return q   # (the sea beyond: just past the edge, then)
	if level.get("terrain"):
		on.y = level.terrain.height_at(on.x, on.z) + clampf(p.y - level.terrain.height_at(p.x, p.z), 0.0, 10.0)
	return on


## Gives up the chase: back to its place it goes.
func go_home() -> void:
	if not _home_set or _home == Vector3.ZERO or (level.has_method("sheltered_at") and level.sheltered_at(_home)):
		_home = global_position   # (no place of its own, or it lies in a town's watch: it settles where it is)
	_home = keep_out(_home)
	_home_set = true
	homing = true
	_homing_t = 0.0
	_homing_hp = hp
	_chase_t = 0.0
	_lost_t = 0.0
	mind = "calm"
	aware = 0.0
	_stalk = 0.0
	_stalk_go = false
	_wind = 0.0
	_show_wind(-1.0)
	if _home_to == null:
		_home_to = Node3D.new()
		_home_to.top_level = true
		add_child(_home_to)
	_home_to.global_position = _home


## Home, or as near as it will get: it keeps to its own business there.
func _settle_home() -> void:
	homing = false
	_chase_t = 0.0
	_home_rest = HOME_REST
	if _fb == null:
		var at := _home
		unaware()
		_home = keep_out(at if global_position.distance_to(at) < HOME_AT * 2.0 else global_position)
	else:
		mind = "calm"
		aware = 0.0
		_home = keep_out(global_position if global_position.distance_to(_home) > HOME_AT * 2.0 else _home)
		_wander = _home


## (Each tick) Whether it is going home this tick: it counts how long it has followed prey that keeps away, gives
## up when that or the way from its place is too long, and walks back. prey may be null (none it may hunt).
func _homeward(delta: float, prey: Node3D) -> bool:
	_home_rest = maxf(0.0, _home_rest - delta)
	if not _home_set:
		_home_set = true
		if _home == Vector3.ZERO:
			_home = global_position   # (sent out without a place of its own: where it rose)
		_home = keep_out(_home)
	if not may_give_up():
		homing = false
		return false
	if homing:
		if hp < _homing_hp - 0.01:
			# Struck on its way home: it turns on them again
			homing = false
			_home_rest = 0.0
			if prey:
				_alarm(prey.global_position)
			return false
		_homing_hp = hp
		_homing_t += delta
		var off := _home - global_position
		if Vector2(off.x, off.z).length() < HOME_AT or _homing_t > HOME_MOST:
			_settle_home()
			return false
		return true
	if prey == null or mind != "hunt":
		_chase_t = maxf(0.0, _chase_t - delta)
		return false
	var fd := Vector2(prey.global_position.x - global_position.x, prey.global_position.z - global_position.z).length()
	var near := CHASE_NEAR if spec.get("role", "") != "gun" else float(spec.get("keep", 18.0)) + 12.0
	if fd < near:
		_chase_t = maxf(0.0, _chase_t - delta * 2.0)   # fighting, not following
		return false
	_chase_t += delta
	var hd := Vector2(_home.x - global_position.x, _home.z - global_position.z).length()
	if _chase_t > CHASE_FOR or (hd > LEASH and _chase_t > 3.0):
		go_home()
		return true
	return false


## Whom it goes for (0.50.1). Alone, the one pilgrim. In a fellowship it weighs each standing pilgrim it may hunt:
## the nearest, less PREY_THREAT paces for the one who has hurt it most of late (as a share of its health), more
## PREY_CROWD paces for each other foe already going for them (so a fellowship is set on evenly, not one of them by
## all), and PREY_STICK paces for the one it already goes for, so it does not turn back and forth. It thinks again
## every PREY_EVERY seconds, or at once when its prey goes down or out of reach. Before, every foe went for whoever
## was nearest, frame by frame, whoever was shooting it.
const PREY_EVERY := 0.6
const PREY_THREAT := 25.0
const PREY_CROWD := 4.0
const PREY_CROWD_MAX := 5
const PREY_STICK := 6.0
const THREAT_FADE := 12.0   ## seconds for what it remembers of a pilgrim's harm to fall by about two thirds

func _choose_prey(delta: float) -> Node3D:
	_prey_t -= delta
	_threat_age += delta
	var ts: Array = level.targets()
	if ts.size() <= 1:
		_prey = level.nearest_target(global_position)
		return _prey
	if _prey_t > 0.0 and _prey != null and is_instance_valid(_prey) and ts.has(_prey) and not level.sheltered(_prey.global_position):
		return _prey
	var fade := exp(-_threat_age / THREAT_FADE)
	_threat_age = 0.0
	_prey_t = PREY_EVERY * randf_range(0.8, 1.2)
	for k in threat.keys():
		threat[k] = float(threat[k]) * fade
		if float(threat[k]) < 0.5:
			threat.erase(k)
	var hp_k := maxf(max_hp, 1.0)
	var best: Node3D = null
	var bs := INF
	for t in ts:
		if level.sheltered(t.global_position):
			continue
		var sc: float = global_position.distance_to(t.global_position)
		sc -= PREY_THREAT * clampf(float(threat.get(level.peer_of(t), 0.0)) / hp_k, 0.0, 1.0)
		var beset: int = level.beset_by(t) - (1 if t == _prey else 0)
		sc += PREY_CROWD * mini(beset, PREY_CROWD_MAX)
		if t == _prey:
			sc -= PREY_STICK
		if sc < bs:
			bs = sc
			best = t
	level.note_prey(_prey, best)
	_prey = best
	return _prey


## Where a walled-off form comes back: behind the pilgrim it was hunting, out of their sight (it came back by a
## random pilgrim before, in co-op perhaps a friend far off, and wherever, so it could appear in plain view).
func rescue_spot(p: Node3D):
	if level.has_method("rescue_toward"):
		return level.rescue_toward(p, global_position, kind == "saucer")   # the waste: from its own side, never behind you
	var fwd := -p.global_transform.basis.z
	if p is Node3D and p.get("yaw") != null:
		fwd = Vector3(-sin(float(p.yaw)), 0, -cos(float(p.yaw)))
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	return level.open_spot_near(p.global_position - fwd * 10.0, 0.0, 4.0, kind == "saucer")


const PROWL_FOR := 30.0    ## how long a form shut out of a town prowls about its edge before it gives it up
const PROWL_OUT := 6.0     ## how far beyond a town's watch it keeps as it goes about
const PROWL_GONE := 70.0   ## how far past that, giving the town up, it goes before it is lost in the waste
var _prowl := false        ## this tick, it prowls a town's edge: it goes to _prowl_mark and strikes at nothing
var _prowl_t := 0.0        ## how long it has prowled
var _prowl_in := 0.0       ## how long it has been within the watch while it prowls
var _prowl_mark: Node3D    ## where it goes next as it prowls


## Its prey gone in to a town's watch, where no foe may hunt them (WTowns: but for the pit's fights and the night at
## the wall, when the prey is open again and this is not asked): a form dragged to the town's edge does not stand
## there still. Within the watch it runs out of it the nearest way; outside it, it runs about the edge a while, its
## own way round, and then gives the town up and goes back into the waste, where it is lost. False when there is no
## such prey near, or it is one that keeps to its own place (a great one, or one held to a spot).
func _shut_out(delta: float) -> bool:
	if boss != "" or has_meta("tether") or has_meta("bowl_warden") or kind == "mite":
		return false
	var prey: Node3D = level.nearest_shut_out(global_position)
	if prey == null:
		_prowl_t = 0.0
		return false
	var ring: Vector3 = level.shelter_ring(prey.global_position)
	if ring == Vector3.INF:
		return false
	var c := Vector2(ring.x, ring.z)
	var off := Vector2(global_position.x, global_position.z) - c
	var r := off.length()
	var out := off / r if r > 0.1 else Vector2.RIGHT.rotated(_flank)
	var edge := ring.y + PROWL_OUT
	_prowl_t += delta
	var at: Vector2
	if r < ring.y:
		# Within the watch: out the nearest way, and if it cannot get out (walled in) it is taken, as the night's are
		_prowl_in += delta
		if _prowl_in > 15.0:
			die(false)
			return false
		at = c + out * (edge + 4.0)
	elif _prowl_t > PROWL_FOR:
		if may_give_up():
			_prowl_t = 0.0
			go_home()   # (0.51.1) it gives the town up and goes back to its own place, not into nothing
			return false
		if r > edge + PROWL_GONE:
			die(false)   # gone back into the waste
			return false
		at = c + out * (r + 12.0)
	else:
		_prowl_in = 0.0
		# About the edge, some ten metres on at a time, back to the edge if it has strayed out from it
		var ang := atan2(out.y, out.x) + _strafe * 10.0 / edge
		at = c + Vector2(cos(ang), sin(ang)) * edge
	if _prowl_mark == null:
		_prowl_mark = Node3D.new()
		_prowl_mark.top_level = true
		add_child(_prowl_mark)
	_prowl_mark.global_position = Vector3(at.x, prey.global_position.y, at.y)
	_prowl = true
	return true


## A form walled off from every pilgrim for long (taken shape behind a wall, or wandered through a gap)
## is drawn back into the open near them, so that every gathering can be finished.
func _rescue(delta: float, idle: bool, p: Node3D = null) -> void:
	if idle or kind == "mite" or level.get("foes_kept"):
		return   # (the shooting range keeps its foes where they were set out, however far)
	_sight_t -= delta
	if _sight_t > 0.0:
		return
	_sight_t = 0.5
	if level.reachable(global_position):
		_cut_off = 0.0
		return
	_cut_off += 0.5
	if _cut_off >= (6.0 if kind in ["elite", "saucer"] else 10.0):
		_cut_off = 0.0
		if mind == "hunt" and may_give_up():
			go_home()   # (0.51.1) a form of the waste cut off from its prey gives it up, and is not set down beside them
			return
		var spot = rescue_spot(p) if p else null
		if spot == null and not level.has_method("rescue_toward"):
			spot = level.open_spot_near(p.global_position if p else level.focus_pos(), 7.0, 14.0, kind == "saucer")
		# Walled off by a pilgrim's own base is what the walls are for: it is not drawn in past them (0.50.1)
		if spot != null and level.in_base(spot):
			spot = null
		if spot != null:
			global_position = spot
			velocity = Vector3.ZERO
			level.sfx("hiss", -6, spot)


## What the host tells the others of this form, fifteen times a second.
## A bite in two beats: it gathers itself (the head swells and glows), then lunges. Out of reach when it
## lands, it misses. Staggered, it does not bite at all.
func _bite_tick(delta: float, p: Node3D, dist: float, dir: Vector3, reach: float, cd: float, dmg: float) -> void:
	if _wind > 0.0:
		_wind -= delta
		_show_wind(1.0 - _wind / maxf(_wind_total, 0.01))
		if _wind <= 0.0:
			_show_wind(-1.0)
			_attack_cd = cd
			_knock += dir * 4.0
			if dist < reach + 0.7 and _perfect_guard(p):
				_parried(dir, p)
			elif dist < reach + 0.7:
				level.sfx("bite", -2, global_position)
				if variant == "box_cat":
					_box_scream(4.0)
					_box_lunge = 1.0
				elif randf() < 0.5:
					_cry("growl_%d" % (randi() % 3), 0)
				level.hurt_target(p, dmg * FoeTraits.bite_mult(self) * _arm_k(), global_position)
				_afflict(p)
				FoeTraits.on_bite(self, p)
				_knock = -dir * 5.0
			else:
				level.sfx("swing", -8, global_position, 1.4)
				if variant == "box_cat":
					_box_lunge = 1.0   # (it springs all the same, and misses)
		return
	if dist < reach + 0.4 and _attack_cd <= 0.0 and _stagger <= 0.0:
		_wind_total = float(WINDUP.get(kind, 0.35)) / sqrt(Game.difficulty_scale("speed")) * (WRules.windup() if Game.wasteland else 1.0)
		_wind = _wind_total
		if variant == "box_cat":
			_box_scream(6.0)   # it goes for you screaming
		else:
			_cry("growl_%d" % (randi() % 3), -4)


## A guard raised just as the blow lands (a quarter of a second): the blow is turned for nothing, and the
## foe reels open. A guard held up long before only blunts the blow, for stamina (see damage_player).
func _perfect_guard(p: Node3D) -> bool:
	if p is Companion:
		return level.friend_guarded(p, global_position)
	if p != level.player or level.player.weapon == null or not level.player.weapon.guarding:
		return false
	if float(level.player.weapon.get("guard_age")) > Arms.PERFECT_GUARD:
		return false
	var pf := -level.player.global_transform.basis.z
	var to := global_position - level.player.global_position
	to.y = 0.0
	return pf.dot(to.normalized()) > 0.3


## A torn arm strikes weaker; one with its neck broken at the base hardly at all.
func _arm_k() -> float:
	if body and body.arms:
		return 0.15
	return 1.0 - 0.5 * float(_carry[2])


static var parries := 0   ## (for the tests)

func _parried(dir: Vector3, by: Node3D = null) -> void:
	parries += 1
	_stagger = 1.3
	_wind = 0.0
	_show_wind(-1.0)
	_knock = -dir * 3.0
	if by is Companion and Net.online and level.has_method("_w_parried"):
		# A friend's guard turned it: they hear the ring of it and feel it in their own hands
		level.shared("_w_parried", [int(by.peer_id), global_position])
		return
	level.sfx("parry", 0, global_position)
	level.player.shake(0.2)
	level.hud.hitmarker(false, true)


## The swelling and glow of a gathering bite (k from 0 to 1), or back to rest (k below 0).
func _show_wind(k: float) -> void:
	if k < 0.0:
		head.scale = _head_base
		return
	head.scale = _head_base * (1.0 + 0.2 * sin(k * PI * 0.5))
	head.set_flash(maxf(_flash, 0.2 + 0.4 * k))


## A foe with a body is struck all over it, not only about its middle: a capsule from its feet to the
## crown of its head, as wide as it was (so it walks as it did).
const FIT_TOP := 3.2   ## the tallest a body-built form's post stands, in metres at size 1

func _fit_shape(cs: CollisionShape3D) -> void:
	var to_me := global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	var top := float(spec.radius)
	for mi in _fb.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or (m.is_inside_tree() and not m.is_visible_in_tree()):
			continue
		var ab: AABB = (to_me * m.global_transform) * m.get_aabb() if is_inside_tree() else m.get_aabb()
		top = maxf(top, ab.end.y)
	# No taller than a body of its size could be. The Salt-Bones' model holds parts whose bounds stand hundreds of
	# metres high, and its post went up with them: harmless under the open sky, but under a roof (a deep vault, the
	# Tenth Hall) the post struck the stone and the land overhead and was thrust out through the walls and floor.
	top = minf(top, FIT_TOP * maxf(float(spec.size), 1.0))
	var r := float(spec.radius)
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = maxf(2.0 * r, top + 0.12 + r)   # a little over the crown, so a shot at the top of the head lands
	cs.shape = c
	cs.position.y = -r + c.height * 0.5


## Where a shot does the most harm: the head, and how near to its middle counts.
func weak_point() -> Array:
	if _box and is_instance_valid(_box):
		# The Box Cat's head is the box (its drawn Speeb head is hidden)
		return [_box.global_transform * ((BOX_HEAD[0] as Vector3) * _box_tall), 0.5 * (BOX_HEAD[1] as Vector3).y * _box_tall * _box.global_basis.get_scale().x]
	if not is_instance_valid(head) or kind in ["saucer", "bloater"]:
		return []
	if _fb and not _scan and is_instance_valid(_fb.head_node) and _fb.head_node is MeshInstance3D:
		# The model's own head, wherever its walk and swing have carried it
		var mh: MeshInstance3D = _fb.head_node
		var ab: AABB = mh.global_transform * mh.get_aabb()
		return [ab.get_center(), 0.45 * maxf(ab.size.x, ab.size.y)]
	return [head.global_position, 0.42 * float(spec.size) * _head_base.x * scale.x]


func net_state() -> Array:
	return [net_id, boss if boss != "" else (variant if variant != "" else kind), code, global_position, rotation.y, head.rotation.y, head.rotation.x, _flash, hp / max_hp, _wind > 0.0 or _pounce > 0.0 or _spit_wind > 0.0, _stagger > 0.0, hidden, champion, str(get_meta("wanted_name", "")), _tell_wounds()]


## [leg, back, arm, weak, down, how fast it bleeds, its tone], or [] when it has no wounds.
func _tell_wounds() -> Array:
	if body == null or boss != "" or not (body.wounded() or _care_pose != 0):
		return []
	return _carry + [(2 if can_be_bound() else 1) if _fainted else 0, snappedf(body.rate(), 0.0005), body.tone, _care_pose, _disarmed]


func net_apply(st: Array) -> void:
	if st.size() > 14 and st[14] is Array:
		var was := _told
		_told = st[14]
		if _told != was and (_told.size() >= 7 or was.size() >= 7):
			var c: Array = _told if _told.size() >= 7 else [0.0, 0.0, 0.0, 0.0, false, 0.0, ""]
			wound_pose(c[0], c[1], c[2], c[3])
			_wound_sounds().told(was, _told)
			care_pose(int(_told[7]) if _told.size() > 7 else 0)
			_ask_help(int(c[4]) == 2)
			if _told.size() > 8 and bool(_told[8]) != _disarmed:
				disarm(bool(_told[8]))
			if bool(c[4]) != _fainted:
				faint_pose(bool(c[4]))
	var to: Vector3 = st[3]
	_net_v = (to - _net_to) * 15.0
	_net_to = to
	_net_body_y = st[4]
	_net_head = Vector2(st[5], st[6])
	_flash = maxf(_flash, st[7])
	if st.size() > 8:
		hp_frac = st[8]
	if st.size() > 10:
		if st[9] and _wind <= 0.0 and kind in TELL_SOUND:
			# A friend's machine hears the tell too (the host gathers it; the sound is each machine's own)
			var tell := _voiced(str(TELL_SOUND[kind][0]))
			if tell != "":
				level.sfx(tell, float(TELL_SOUND[kind][1]), global_position, float(TELL_SOUND[kind][2]) if tell == str(TELL_SOUND[kind][0]) else 1.0)
		_wind = 0.3 if st[9] else 0.0
		_stagger = 0.3 if st[10] else 0.0
	if st.size() > 12 and str(st[12]) != "" and champion == "":
		become_champion(str(st[12]))
	if st.size() > 13 and str(st[13]) != "" and not has_meta("wanted_name"):
		# A town's named one (WWanted): its name over its head
		set_meta("wanted_name", str(st[13]))
		if _name_l:
			_name_l.text = str(st[13])
	if st.size() > 11 and bool(st[11]) != hidden:
		set_hidden(bool(st[11]))
		if not hidden:
			global_position = to
			return
	if global_position.distance_to(to) > 6.0:
		global_position = to


## A puppet glides toward where the host says the form is, and keeps its cries and its legs.
func _puppet_tick(delta: float) -> void:
	_t += delta
	global_position = global_position.lerp(_net_to + _net_v * 0.03, minf(1.0, delta * 12.0))
	rotation.y = lerp_angle(rotation.y, _net_body_y, minf(1.0, delta * 12.0))
	head.rotation.y = lerp_angle(head.rotation.y, _net_head.x, minf(1.0, delta * 12.0))
	head.rotation.x = lerpf(head.rotation.x, _net_head.y, minf(1.0, delta * 12.0))
	if _told.size() >= 7:
		_leak(delta, float(_told[5]), str(_told[6]), _fainted)
		_speak_wounds(delta, _told, float(_told[5]))
		_wound_sounds().tick(delta, _told, _speak_t > 5.0)
		_trail_tick(delta)
		if _fainted:
			return
	_flash = maxf(0.0, _flash - delta * 5.0)
	_show_flash()
	if _sculpt:
		_cat_tick(Vector2(_net_v.x, _net_v.z).length())
	if _scan:
		_air_t = _air_t + delta if absf(_net_v.y) > 1.0 else 0.0
		_scan_tick(Vector2(_net_v.x, _net_v.z).length())
	if _fb:
		var pv := Vector2(_net_v.x, _net_v.z).length()
		_fb.pace_play(pv)
		if _wind > 0.0 and _fb._once <= 0.0:
			_fb.act("attack-melee-right")
			if Game.ms() >= _scan_busy:
				_scan_strike(0.6)
	if _wind > 0.0:
		_wind -= delta
		_show_wind(0.8)
		if _wind <= 0.0:
			_show_wind(-1.0)
	if _stagger > 0.0:
		_stagger -= delta
	head.rotation.z = sin(_t * 18.0) * 0.2 if _stagger > 0.0 else 0.0
	_reel_tick(delta)
	_bar_tick(delta)
	if kind == "saucer" and _disc:
		_disc.rotation.y += delta * 2.5
	if kind == "unseen":
		var d := global_position.distance_to(level.player.global_position)
		_shade_tick(delta, d)
		_unseen_noise(delta, d)
	if kind == "spider":
		var pace := Vector2(_net_v.x, _net_v.z).length()
		for leg in _legs:
			var ph: float = _t * (6.0 + pace * 2.0) + leg.phase
			var amp := minf(0.4, 0.08 + pace * 0.05)
			leg.pivot.rotation.y = sin(ph) * amp
			leg.pivot.rotation.x = maxf(0.0, cos(ph)) * amp * -0.6
	_cry_cd -= delta
	var dist := global_position.distance_to(level.player.global_position)
	if not level.combat_frozen:
		_voice_tick(delta, dist)
	if _cry_cd <= 0.0 and dist < 16.0 and not level.combat_frozen and kind != "unseen":
		_cry_cd = randf_range(3.5, 7.0)
		match kind:
			"rusher", "swarm", "idol":
				_cry("shriek_%d" % (randi() % 4), 0 if kind != "swarm" else -6)
			"mite":
				_cry("chitter", -4)
			"elite":
				level.sfx(_voiced("roar"), 0, global_position, randf_range(0.85, 1.05))
			"spitter":
				_cry("growl_%d" % (randi() % 3), -2)
			"spider":
				_cry("skitter" if randf() < 0.5 else "critter_%d" % (randi() % 3), -2)


## The unseen: a long dark figure of bent light, arms to its knees, a narrow head with no face.
func _build_unseen() -> void:
	head.visible = false
	_shimmer = ShaderMaterial.new()
	_shimmer.shader = load("res://scripts/shimmer.gdshader")
	var parts := [
		[CapsuleMesh, Vector3(0, -0.25, 0), Vector3(0.34, 2.3, 0), Vector3.ZERO],
		[CapsuleMesh, Vector3(0, 1.2, 0.04), Vector3(0.19, 0.62, 0), Vector3(0.2, 0, 0)],
		[CapsuleMesh, Vector3(0.42, -0.35, 0.1), Vector3(0.07, 2.1, 0), Vector3(0.15, 0, 0.12)],
		[CapsuleMesh, Vector3(-0.42, -0.35, 0.1), Vector3(0.07, 2.1, 0), Vector3(0.15, 0, -0.12)],
	]
	for pt in parts:
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = pt[2].x
		cm.height = pt[2].y
		mi.mesh = cm
		mi.position = pt[1]
		mi.rotation = pt[3]
		mi.material_override = _shimmer
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Does the one it hunts look upon it?
func _is_watched(p: Node3D) -> bool:
	var face: Vector3 = -p.global_transform.basis.z if p is Player else p.global_transform.basis.z
	if p is Player and p.cam:
		face = -p.cam.global_transform.basis.z
	var to_it := global_position - (p.global_position + Vector3(0, 1.5, 0))
	face.y = 0.0
	to_it.y = 0.0
	return face.normalized().dot(to_it.normalized()) > 0.85


## Near, or struck, it shows plainly; otherwise it is only a bending of the air.
func _shade_tick(delta: float, dist: float) -> void:
	var want := 0.08
	if dist < 7.0:
		want = lerpf(1.0, 0.08, dist / 7.0)
	want = maxf(want, _flash)
	_seen = lerpf(_seen, want, minf(1.0, delta * 3.0))
	_shimmer.set_shader_parameter("seen", _seen)
	_shimmer.set_shader_parameter("flash", _flash)
	if _sculpt and _sculpt.mesh:
		_sculpt.mesh.set_instance_shader_parameter("seen", _seen)   # (a ghost's skin: plain as it is seen)
	# It sways where it stands, as if listening
	rotation.z = sin(_t * 0.7) * 0.04


func _unseen_noise(delta: float, dist: float) -> void:
	_breath_cd -= delta
	if _cry_cd <= 0.0:
		level.sfx("unseen_call", 0, global_position, randf_range(0.85, 1.05))
		_cry_cd = randf_range(12.0, 20.0)
	if dist < 12.0 and _breath_cd <= 0.0:
		level.sfx("unseen_breath", -4, global_position, randf_range(0.9, 1.1))
		_breath_cd = randf_range(3.0, 5.0)


## A thin bar of life over the form, shown once it has been struck (great ones have theirs across the sight).
func _make_bar() -> void:
	if _bar_mat == null:
		_bar_mat = ShaderMaterial.new()
		_bar_mat.shader = load("res://scripts/foe_bar.gdshader")
	_bar = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(clampf(0.7 * spec.size + 0.3, 0.6, 1.6), 0.09)
	_bar.mesh = q
	_bar.material_override = _bar_mat
	_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar.position.y = (1.25 if kind == "saucer" else 0.75 * spec.size + 0.35) + (1.1 if kind == "unseen" else 0.0)
	_bar.set_instance_shader_parameter("shown", 0.0)
	_bar.visible = false
	add_child(_bar)


## Slain, its bar runs out before it goes: once it is dead nothing steps the bar on, and it would stand over
## the body showing the life it had before the last blow (0.40).
func _bar_empty() -> void:
	var bar := _bar if _bar and _bar.visible else null
	var lab := _name_l
	if bar == null and lab == null:
		return
	if bar:
		bar.set_instance_shader_parameter("frac", 0.0)
	get_tree().create_timer(0.35, false).timeout.connect(func():
		if is_instance_valid(bar):
			bar.visible = false
		if is_instance_valid(lab):
			lab.visible = false)


## Out in the night, past any light, a foe is only a shape: no name over it and no mark (0.44).
## Worked out twice a second; a flare or the censer still shows it.
var _dark := false
var _dark_t := 0.0


func _dark_tick(delta: float) -> void:
	_dark_t -= delta
	if _dark_t > 0.0:
		return
	_dark_t = 0.5 + randf() * 0.1
	_dark = in_dark()


## Whether it stands unlit in the night: not by a fire or in a town, not in the pilgrim's lantern, not close.
func in_dark() -> bool:
	if not Game.wasteland or not bool(level.get("night")) or seen_t > 0.0 or level.player == null:
		return false
	var d := global_position.distance_to(level.player.global_position)
	if d < DARK_SEEN:
		return false
	var rl = level.player.get("relics")
	if rl != null and bool(rl.get("lantern_lit")) and d < LANTERN_SEEN:
		return false
	return not (level.has_method("near_fire") and level.near_fire(global_position, 10.0))


const DARK_SEEN := 3.5      ## this close even the dark shows it
const LANTERN_SEEN := 13.0  ## as far as a lit lantern throws its light


func _bar_tick(delta: float) -> void:
	_dark_tick(delta)
	if _mark and _mark.visible and _dark:
		_mark.visible = false
	if _name_l:
		var near: bool = _alive and level.player != null and (seen_t > 0.0 or (not _dark and global_position.distance_to(level.player.global_position) < 10.0))
		var a := maxf(clampf(_bar_t, 0.0, 1.0) if _alive else 0.0, 0.85 if near else 0.0) * (1.0 - _buried)
		var na := move_toward(_name_l.modulate.a, a, delta * 3.0)
		if na != _name_l.modulate.a:   # (each change is sent to the renderer: none when nothing changes)
			_name_l.modulate.a = na
			_name_l.outline_modulate.a = na * 0.8
	_bar_t -= delta
	if _bar == null:
		return
	var show := clampf(_bar_t, 0.0, 1.0) if _alive else 0.0
	if _bar.visible != (show > 0.0):
		_bar.visible = show > 0.0
	if show > 0.0:
		var fr := clampf(hp_frac if puppet else hp / max_hp, 0.0, 1.0)
		if show != _bar_sent.x:
			_bar.set_instance_shader_parameter("shown", show)
		if fr != _bar_sent.y:
			_bar.set_instance_shader_parameter("frac", fr)
		_bar_sent = Vector2(show, fr)
	else:
		_bar_sent = Vector2(-1.0, -1.0)


## A great one is a lesser body made vast: its flesh, legs and disc are grown, its shape for collision set by spec.
func _grow_into_boss() -> void:
	var g: float = spec.get("grow", 1.0)
	if g == 1.0:
		return
	for c in get_children():
		if c is Node3D and not c is CollisionShape3D and not c is CollisionObject3D:   # (nor its hit parts: they follow its pose)
			c.scale *= g
			c.position *= g


func is_boss() -> bool:
	return boss != ""


## Each great one fights in a set order that can be learned: a loop of steps, each step one way or a
## few run back to back, every way shown before it lands, and a breath after each step to strike
## back in. Past half its life ("wroth") it turns to a harder loop with its own worst trick.
const PATTERNS := {
	"boss_ash": [[["charge"], ["slam"], ["brood"]], [["charge", "slam"], ["brood"], ["slam"]]],
	"boss_dunes": [[["volley"], ["rain"], ["brood"]], [["volley", "volley"], ["rain"], ["brood", "volley"]]],
	"boss_salt": [[["volley"], ["line"], ["charge"]], [["line", "line"], ["volley"], ["charge", "rain"]]],
	"boss_forest": [[["charge"], ["ambush"]], [["ambush", "charge"], ["charge"]]],
	"boss_basalt": [[["slam"], ["volley"], ["charge"]], [["quake"], ["volley"], ["charge", "slam"]]],
	"boss_marsh": [[["brood"], ["rain"], ["charge"]], [["charge", "charge"], ["rain"], ["brood"]]],
	"boss_quiet": [[["line"], ["ambush"], ["volley"]], [["ambush", "line"], ["volley", "volley"], ["line"]]],
	"boss_domes": [[["volley"], ["charge"], ["brood"]], [["brood", "volley"], ["charge", "charge"], ["volley"]]],
	"boss_frost": [[["slam"], ["rain"], ["quake"]], [["quake", "slam"], ["rain", "rain"], ["quake"]]],
	"boss_sun": [[["volley"], ["brood"], ["rain"]], [["rain", "volley"], ["brood"], ["rain", "rain"]]],
	"boss_steppe": [[["charge"], ["slam"], ["brood"]], [["charge", "charge"], ["slam", "brood"], ["charge"]]],
	# The Voice Below has three loops: risen (it goes for the flame), wroth (it calls up the fouled), and its
	# last (under a quarter: everything it has left, the smother sooner and shorter)
	"boss_mouth": [[["smother"], ["volley"], ["rain"], ["volley"]], [["brood"], ["smother"], ["line"], ["brood", "volley"], ["rain"]],
		[["smother", "quake"], ["brood", "rain"], ["line", "volley"], ["smother"], ["quake"]]],
}
const SMOTHER_BREAK := 0.04   ## harm, as a part of its whole life, that breaks a smother while it pours
const LAST_AT := 0.25          ## below this part of its life a great one with a third loop turns to it


## Whether a way can reach from here (otherwise the great one closes in, or gives the step up).
func _way_reaches(w: String, dist: float) -> bool:
	match w:
		"slam":
			return dist < 10.0 + spec.radius
		"quake":
			return dist < 16.0 + spec.radius
		"volley":
			return dist < 40.0
		"charge":
			return dist > 6.0 and dist < 34.0
		"rain", "line":
			return dist < 45.0
		"ambush":
			return dist < 40.0
		"smother":
			return has_meta("bowl")
	return true


func _do_way(w: String, p: Node3D) -> void:
	match w:
		"slam":
			_slam()
		"quake":
			_quake()
		"volley":
			# A breath drawn and a glow before the bolts fly
			_busy = 0.9
			_flash = 0.8
			level.sfx("hiss", -2, global_position, 1.3)
			get_tree().create_timer(0.55, false).timeout.connect(func():
				if not _alive or not is_instance_valid(p):
					return
				var target := p.global_position + Vector3(0, 1.2 - _low(p), 0)
				for k in ([-0.4, -0.2, 0.0, 0.2, 0.4] if _wroth else [-0.3, -0.15, 0.0, 0.15, 0.3]):
					_spit(global_position + (target - global_position).rotated(Vector3.UP, k)))
		"charge":
			_start_charge(p)
		"rain":
			_rain()
		"line":
			_line(p)
		"ambush":
			_ambush(p)
		"smother":
			_smother_start()
		"brood":
			_busy = 1.0
			_brood = _brood.filter(func(m): return is_instance_valid(m) and m.is_alive())
			if _brood.size() < 6:
				level.sfx("roar", -2, global_position, 1.3)
				for k in 3:
					var at := global_position + Vector3(randf_range(-3, 3), 0.5, randf_range(-3, 3))
					var bk = spec.get("brood", "swarm")
					var e: LesserSpeeb = level.spawn_at(str(bk[k % bk.size()]) if bk is Array else str(bk), at)
					if e:
						_brood.append(e)


## The ways of the great ones, run by the host.
func _boss_tick(delta: float, p: Node3D, dist: float) -> void:
	_busy = maxf(0.0, _busy - delta)
	_check_wroth()
	if _smother > 0.0:
		_smother_tick(delta)
	_boss_ways(delta, p, dist)


## Below half its strength a great one grows wroth: a roar, and its wroth loop of ways (even mid-charge).
func _check_wroth() -> void:
	if not _wroth and hp < max_hp * 0.5:
		_wroth = true
		level.sfx("great_roar", 8, global_position, 0.8)
		level.shared("_w_boss_wroth", [boss])
		_combo = []
		_pat_i = 0
		_gap = 1.5
	if _wroth and not _last and hp < max_hp * LAST_AT and (PATTERNS.get(boss, []) as Array).size() > 2:
		_last = true
		level.sfx("great_roar", 10, global_position, 0.65)
		if level.has_method("_w_boss_last"):
			level.shared("_w_boss_last", [boss])
		_combo = []
		_pat_i = 0
		_gap = 1.0


## The Voice Below pours itself over the bowl: a dark stream from its mouth to the flame, shown to all. Struck
## hard enough while it pours (SMOTHER_BREAK of its life), it breaks off and reels; let be, it lands, and the
## flame is driven back (the world counts it: see WMouth).
func _smother_start() -> void:
	if not has_meta("bowl"):
		return
	var secs := 5.0 if _last else (6.0 if _wroth else 7.0)
	_smother = secs
	_smother_hp = hp
	_busy = secs
	_flash = 1.0
	level.sfx("horror_deep", 6, global_position, 0.6)
	level.shared("_w_smother", [0, global_position + Vector3(0, 2.0, 0), get_meta("bowl"), secs])


func _smother_tick(delta: float) -> void:
	_busy = maxf(_busy, 0.1)
	if _smother_hp - hp >= max_hp * SMOTHER_BREAK:
		_smother = 0.0
		_busy = 0.0
		_spent = 3.0   # broken off: it hangs there, open, and takes more harm
		_flash = 1.0
		level.sfx("great_roar", 6, global_position, 1.3)
		level.shared("_w_smother", [1, global_position, get_meta("bowl"), 0.0])
		return
	_smother -= delta
	if _smother <= 0.0:
		_smother = 0.0
		_busy = 1.0
		level.shared("_w_smother", [2, global_position, get_meta("bowl"), 0.0])
		if level.has_method("mouth_smothered"):
			level.mouth_smothered()


func _boss_ways(delta: float, p: Node3D, dist: float) -> void:
	# One way at a time: nothing new while one is shown, run or recovered from
	if _busy <= 0.0 and _spent <= 0.0 and _charge_t <= 0.0:
		var pats: Array = PATTERNS.get(boss, [[spec.ways.map(func(x): return [x])]])
		var loop: Array = pats[2 if _last and pats.size() > 2 else (1 if _wroth and pats.size() > 1 else 0)]
		if _combo.is_empty():
			_gap -= delta * level.enemy_time
			if _gap <= 0.0:
				_combo = (loop[_pat_i % loop.size()] as Array).duplicate()
				_pat_i += 1
				_reach_wait = 0.0
		if not _combo.is_empty():
			var w: String = _combo[0]
			if _way_reaches(w, dist):
				_combo.pop_front()
				_do_way(w, p)
				if _combo.is_empty():
					_gap = 1.6 if _wroth else 2.6
			else:
				_reach_wait += delta * level.enemy_time
				if _reach_wait > 6.0:
					_combo = []
					_gap = 0.5
	if spec.ways.has("blink"):
		_watched_t = _watched_t + get_physics_process_delta_time() if _watched else 0.0
		if _watched_t > 4.5:
			_watched_t = 0.0
			var back := -p.global_transform.basis.z
			if p is Player and p.cam:
				back = -p.cam.global_transform.basis.z
			back.y = 0.0
			var to := p.global_position - back.normalized() * 7.0 + Vector3(0, 1.5, 0)
			if level.in_base(to):
				return   # it does not come into a pilgrim's base out of nowhere: it must walk (0.50.1)
			level.sfx("unseen_click", 2, global_position, 0.7)
			global_position = to
			level.sfx("unseen_scream", 0, to, 0.75)
			_seen = 1.0


## The great one strikes the ground: everything near is thrown down, and the earth is seen to break.
func _slam() -> void:
	level.sfx("great_roar", 4, global_position, 1.0)
	_flash = 1.0
	_busy = 1.0
	_scan_strike(0.9)   # (a body with a swing of its own brings it down as the ground breaks)
	var at := global_position
	var r: float = 9.0 + spec.radius
	level.shared("_w_warn", [at, r, 0.9, 0])
	get_tree().create_timer(0.9, false).timeout.connect(func():
		if not _alive:
			return
		_spent = 1.2
		level.sfx("boom", 4, at, 0.6)
		level.shared("_w_slam_fx", [at, r])
		for t in level.targets():
			var d: float = t.global_position.distance_to(at)
			if d < r and absf(t.global_position.y - at.y) < 6.0:
				level.hurt_target(t, lerpf(36.0, 12.0, d / r), at, "blunt"))


## The Basalt Idol's worst: the ground breaks in three rings, one after another, each further out.
## Stand where the last one broke.
func _quake() -> void:
	level.sfx("great_roar", 6, global_position, 0.8)
	_flash = 1.0
	_busy = 3.2
	var at := global_position
	var r0: float = spec.radius + 2.0
	for k in 3:
		var inner: float = r0 + k * 6.0
		var outer := inner + 6.0
		get_tree().create_timer(0.7 * k, false).timeout.connect(func():
			if _alive:
				level.shared("_w_warn", [at, outer, 0.9, 0]))
		get_tree().create_timer(0.7 * k + 0.9, false).timeout.connect(func():
			if not _alive:
				return
			level.sfx("boom", 2, at, 0.7 - k * 0.08)
			level.shared("_w_slam_fx", [at, outer])
			for t in level.targets():
				var d: float = Vector2(t.global_position.x - at.x, t.global_position.z - at.z).length()
				if d >= inner and d < outer and absf(t.global_position.y - at.y) < 6.0:
					level.hurt_target(t, 28.0, at, "blunt"))
	get_tree().create_timer(3.0, false).timeout.connect(func():
		if _alive:
			_spent = 1.4)


## Fire comes down in a line from the great one out past a pilgrim, one spot after another.
func _line(p: Node3D) -> void:
	_busy = 1.0
	_flash = 0.7
	level.sfx("beam", 0, global_position, 0.6)
	var d := p.global_position - global_position
	d.y = 0.0
	if d.length() < 0.5:
		d = Vector3.FORWARD
	var dir := d.normalized()
	var spots: Array = []
	for k in 9:
		var at := global_position + dir * (4.0 + k * 4.0)
		at.y = p.global_position.y
		spots.append(at)
		level.shared("_w_warn", [at, 2.4, 1.1 + k * 0.12, 2])
	for k in spots.size():
		var at: Vector3 = spots[k]
		get_tree().create_timer(1.1 + k * 0.12, false).timeout.connect(func():
			if not _alive:
				return
			level.shared("_w_slam_fx", [at, 2.8])
			level.sfx("boom", -6, at, 1.2)
			for t in level.targets():
				var off: Vector3 = t.global_position - at
				if Vector2(off.x, off.z).length() < 2.4 and absf(off.y) < 4.0:
					level.hurt_target(t, 22.0, at, "blunt"))


## The Long Watcher is gone, and then it is behind you. A click, a scream, and it runs at you.
func _ambush(p: Node3D) -> void:
	var back := -p.global_transform.basis.z
	if p is Player and p.cam:
		back = -p.cam.global_transform.basis.z
	back.y = 0.0
	if back.length() < 0.1:
		back = Vector3.FORWARD
	var to := p.global_position - back.normalized() * 12.0 + Vector3(0, 1.5, 0)
	to = level.out_of_base(to, global_position - to)   # behind you, but never inside your base (0.50.1)
	level.sfx("unseen_click", 2, global_position, 0.7)
	global_position = to
	level.sfx("unseen_scream", 2, to, 0.75)
	_seen = 1.0
	_busy = 0.8
	get_tree().create_timer(0.8, false).timeout.connect(func():
		if _alive and is_instance_valid(p):
			_busy = 0.0
			_start_charge(p))


## The great one marks a line toward a pilgrim, rears, then runs it down. It stands spent at the end.
func _start_charge(p: Node3D) -> void:
	var d := p.global_position - global_position
	d.y = 0.0
	if d.length() < 1.0:
		return
	_charge_dir = d.normalized()
	var reach := minf(d.length() + 8.0, 34.0)
	_busy = 0.9
	_flash = 1.0
	level.sfx("great_roar", 2, global_position, 1.1)
	level.shared("_w_warn", [global_position + _charge_dir * reach * 0.5, reach * 0.5, 0.85, 1, atan2(_charge_dir.x, _charge_dir.z), spec.radius + 1.0])
	get_tree().create_timer(0.85, false).timeout.connect(func():
		if not _alive:
			return
		_charge_t = reach / 24.0
		_charge_hit = {})


## Running the marked line: anyone in the way is struck once and thrown aside.
func _charge_tick(delta: float) -> void:
	_charge_t -= delta
	velocity = _charge_dir * 24.0 * level.enemy_time
	velocity.y = -4.0 if walks() or not kind in ["saucer", "unseen"] else 0.0
	_slide()
	if _scan and not _fb:
		# A body of its own runs the charge down, facing it, its legs as quick as they go
		rotation.y = lerp_angle(rotation.y, atan2(_charge_dir.x, _charge_dir.z), minf(1.0, delta * 10.0))
		_scan_tick(24.0)
	for t in level.targets():
		if _charge_hit.has(t):
			continue
		var off: Vector3 = t.global_position - global_position
		off.y = 0.0
		if off.length() < spec.radius + 1.3:
			_charge_hit[t] = true
			level.hurt_target(t, float(spec.bite) * 0.9 + 10.0, global_position, "blunt")
	if _charge_t <= 0.0 or is_on_wall():
		_charge_t = 0.0
		_spent = 1.6
		level.sfx("thud", 2, global_position, 0.6)
		level.shared("_w_slam_fx", [global_position, 4.0])


## Marks a burning circle under each pilgrim near, and a few about, then brings fire down on them.
func _rain() -> void:
	_busy = 0.5
	_flash = 0.7
	level.sfx("beam", -2, global_position, 0.7)
	var spots: Array = []
	for t in level.targets():
		if t.global_position.distance_to(global_position) < 50.0:
			spots.append(t.global_position)
			for k in (2 if _wroth else 1):
				spots.append(t.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
	for at in spots:
		level.shared("_w_warn", [at, 2.6, 1.3, 2])
	get_tree().create_timer(1.3, false).timeout.connect(func():
		if not _alive:
			return
		for at in spots:
			level.shared("_w_slam_fx", [at, 3.0])
			level.sfx("boom", -4, at, 1.2)
			for t in level.targets():
				var off: Vector3 = t.global_position - at
				if Vector2(off.x, off.z).length() < 2.6 and absf(off.y) < 4.0:
					level.hurt_target(t, 24.0, at, "blunt"))


## A spat bolt of burning light.
class Bolt extends Area3D:
	const MAX_LIT := 6
	static var lit := 0
	static var _mesh: SphereMesh
	static var _mat: StandardMaterial3D
	var _has_light := false
	var velocity := Vector3.ZERO
	var damage := 13.0
	var level: Level
	var life := 4.0
	const BILE_FALL := 7.0   ## a lobbed gob of bile falls this fast (m/s each second)
	const SPEAR_FALL := 9.81 ## a thrown spear falls as anything thrown does
	const TAR_HOLD := 3.0    ## seconds a gob of tar holds the feet
	var look := ""   ## "" a spat bolt; "round" a gunman's round: a quick bright streak you can step out of
	var gun := ""    ## (a round) whose gun it left, for the weave it may meet (Level.round_gun)
	var at_foes := false   ## (a round) a pilgrims' built gun's (the Clockwork Sentry): it strikes foes, and passes the fellowship by
	var skip: Array = []   ## (at_foes) the bodies it flies through: the fellowship's
	static var _round_mesh: CapsuleMesh
	static var _goo := {}   ## look -> [mesh, material], for tar and bile
	static var _round_mat: StandardMaterial3D

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var cs := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.22 if look != "round" else 0.16
		cs.shape = s
		add_child(cs)
		if look == "round":
			if _round_mesh == null:
				_round_mesh = CapsuleMesh.new()
				_round_mesh.radius = 0.035
				_round_mesh.height = 0.9
				_round_mat = StandardMaterial3D.new()
				_round_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				_round_mat.albedo_color = Color(1.0, 0.82, 0.4)
				_round_mat.emission_enabled = true
				_round_mat.emission = Color(1.0, 0.7, 0.3)
			var rm := MeshInstance3D.new()
			rm.mesh = _round_mesh
			rm.material_override = _round_mat
			rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rm.rotation.x = PI * 0.5   # lying along its flight
			add_child(rm)
			if velocity.length() > 0.1:
				look_at_from_position(position, position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.99 else Vector3.RIGHT)
			return   # (no Area hits: _fly sweeps a ray along each step)
		if look == "arrow":
			# A Hearthless arrow: a thin shaft, grey feathers at its end, falling as it flies
			var ash := MeshInstance3D.new()
			var acy := CylinderMesh.new()
			acy.top_radius = 0.006
			acy.bottom_radius = 0.006
			acy.height = 0.75
			acy.radial_segments = 5
			ash.mesh = acy
			var am := StandardMaterial3D.new()
			am.albedo_color = Color(0.5, 0.42, 0.32)
			ash.material_override = am
			ash.rotation.x = PI * 0.5
			add_child(ash)
			var fl := MeshInstance3D.new()
			var fq := BoxMesh.new()
			fq.size = Vector3(0.05, 0.002, 0.12)
			fl.mesh = fq
			var fm := StandardMaterial3D.new()
			fm.albedo_color = Color(0.7, 0.7, 0.68)
			fl.material_override = fm
			fl.position.z = 0.3
			add_child(fl)
			body_entered.connect(_hit)
			return
		if look == "spear":
			# A Hearthless spear, thrown: an ash shaft with an iron head, turned along its flight as it falls
			var sh := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.018
			cy.bottom_radius = 0.022
			cy.height = 1.7
			sh.mesh = cy
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.42, 0.33, 0.24)
			sh.material_override = wood
			sh.rotation.x = PI * 0.5
			add_child(sh)
			var tip := MeshInstance3D.new()
			var cn := CylinderMesh.new()
			cn.top_radius = 0.0
			cn.bottom_radius = 0.035
			cn.height = 0.22
			tip.mesh = cn
			var iron := StandardMaterial3D.new()
			iron.albedo_color = Color(0.45, 0.44, 0.42)
			iron.metallic = 0.7
			iron.roughness = 0.45
			tip.material_override = iron
			tip.rotation.x = -PI * 0.5
			tip.position.z = -0.95
			add_child(tip)
			body_entered.connect(_hit)
			return
		if look in ["tar", "bile"]:
			# Tar, black and glossy; bile, sick yellow-green: no light of their own
			if not _goo.has(look):
				var gm := StandardMaterial3D.new()
				gm.albedo_color = Color(0.05, 0.04, 0.03) if look == "tar" else Color(0.62, 0.7, 0.12)
				gm.roughness = 0.15 if look == "tar" else 0.5
				if look == "bile":
					gm.emission_enabled = true
					gm.emission = Color(0.35, 0.45, 0.05)
				var sm := SphereMesh.new()
				sm.radius = 0.14
				sm.height = 0.28
				_goo[look] = [sm, gm]
			var gmi := MeshInstance3D.new()
			gmi.mesh = _goo[look][0]
			gmi.material_override = _goo[look][1]
			add_child(gmi)
			body_entered.connect(_hit)
			return
		# One mesh and one look shared by every bolt, and only a few carry a light: a swarm spitting
		# at once would otherwise light the night with dozens of lamps
		if _mesh == null:
			_mesh = SphereMesh.new()
			_mesh.radius = 0.16
			_mesh.height = 0.32
			_mat = StandardMaterial3D.new()
			_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_mat.albedo_color = Color(1.0, 0.35, 0.2)
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh
		mi.material_override = _mat
		add_child(mi)
		if lit < MAX_LIT:
			lit += 1
			_has_light = true
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.3, 0.15)
			l.light_energy = 1.2
			l.omni_range = 3.5
			add_child(l)
		body_entered.connect(_hit)

	func _exit_tree() -> void:
		if _has_light:
			lit -= 1
			_has_light = false

	func _physics_process(delta: float) -> void:
		if look == "round":
			_fly(delta * level.enemy_time)
			return
		if look == "bile":
			velocity.y -= BILE_FALL * delta * level.enemy_time
		elif look == "spear" or look == "arrow":
			velocity.y -= SPEAR_FALL * delta * level.enemy_time
			if velocity.length() > 0.1:
				look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.99 else Vector3.RIGHT)
		global_position += velocity * delta * level.enemy_time
		life -= delta * level.enemy_time
		if life <= 0.0:
			queue_free()

	## (0.50.1) A gunman's round flies as a pilgrim's does (Calibres: its own speed, drag and drop), swept along
	## each step so a fast one cannot pass through what it meets; it strikes what it lands in with its sound
	## (Level.sim_hit), and harms by the energy it still has.
	func _fly(dt: float) -> void:
		var was := velocity
		if Calibres.has(gun):
			velocity = Calibres.step(gun, velocity, dt)
		var step := (was + velocity) * 0.5 * dt
		var from := global_position
		var q := PhysicsRayQueryParameters3D.create(from, from + step, 1 if not at_foes else (1 | 2 | SculptForm.HIT_LAYER))
		if at_foes:
			q.collide_with_areas = false
			q.exclude = skip
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if at_foes:
			# (a foe out past every pilgrim's reach sleeps, its shapes left where it last moved: its post is looked
			# at too, the line from its feet to its crown, as thick as it is)
			var end: Vector3 = r.position if not r.is_empty() else from + step
			for e in level.enemies:
				if not is_instance_valid(e) or not e.is_alive() or e.hidden:
					continue
				var f: Vector3 = e.global_position
				if f.distance_to(from) > step.length() + 4.0:
					continue
				var k := float(e.spec.get("size", 1.0))
				var pts := Geometry3D.get_closest_points_between_segments(from, end, f, f + Vector3(0, 1.8 * k, 0))
				if pts[0].distance_to(pts[1]) < float(e.spec.get("radius", 0.4)) * k:
					r = {"position": pts[0], "collider": e}
					break
		if not r.is_empty():
			global_position = r.position
			if r.collider is Player and not at_foes:
				_hit(r.collider)
				return
			if at_foes:
				var foe = SculptForm.foe_of(r.collider)
				if foe is LesserSpeeb and foe.is_alive():
					_spent = true
					if Calibres.has(gun):
						damage *= clampf(Calibres.energy_k(gun, velocity.length()), 0.2, 1.0)
					foe.hurt(damage, velocity.normalized())
					queue_free()
					return
			if Game.sim_shots and level.has_method("sim_hit"):
				level.sim_hit(Calibres.mat_of(r.collider), gun, velocity.length(), r.position)
			if level.has_method("puff"):
				level.puff(r.position, r.normal)
			# (0.52, the systems review W8) A round goes through thin cover as a pilgrim's does (Arms.through): planks,
			# tin and straw, while it has the depth, and on, slower. Stone, earth and iron stop it.
			if look == "round" and Calibres.has(gun) and _through < 2:
				var dir := velocity.normalized()
				var thr := Arms.through(get_world_3d().direct_space_state, r.position, dir, Calibres.pine_m(gun, velocity.length()) - _used, Calibres.steel_k(gun), r.collider)
				if not thr.is_empty():
					_through += 1
					_used += float(thr.thick)
					velocity *= sqrt(float(thr.k))
					damage *= float(thr.k)
					global_position = thr.out + dir * 0.02
					return
			# (the gun drill, quest drill1) Cover that took a round meant for this pilgrim, a few paces from them
			if level.player and r.position.distance_to(level.player.global_position + Vector3.UP) < 3.0:
				if level.get("quests") != null:
					level.quests.home_deed("cover")
				_near_me()
			_spent = true
			queue_free()
			return
		global_position = from + step
		if look == "round" and not at_foes and not _cracked and level.player and is_instance_valid(level.player):
			# (W5) it cracks past the pilgrim within a couple of metres
			var c: Vector3 = level.player.global_position + Vector3.UP
			var k := clampf((c - from).dot(step) / maxf(step.length_squared(), 0.0001), 0.0, 1.0)
			if (from + step * k).distance_to(c) < 2.0:
				_near_me()
		if velocity.length() > 0.1:
			look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.99 else Vector3.RIGHT)
		life -= dt
		if life <= 0.0 or velocity.length() < 40.0:
			queue_free()

	var _spent := false
	var _cracked := false
	var _through := 0      ## (W8) pieces of cover gone through
	var _used := 0.0       ## and the depth of timber they took

	func _near_me() -> void:
		if _cracked:
			return
		_cracked = true
		var w = level.player.get("weapon") if level.player else null
		if w and w.has_method("shot_at_me"):
			w.shot_at_me()

	func _hit(b: Node) -> void:
		if _spent:
			return
		_spent = true
		if look == "round" and Calibres.has(gun):
			damage *= clampf(Calibres.energy_k(gun, velocity.length()), 0.2, 1.0)
		# A pilgrim stepping aside as it comes lets it fly past: a thrown thing, a gob, an arrow. (0.52, the systems
		# review W7) Not a round: nobody steps out of the way of a bullet; the step only moves the body, which may
		# take it out of the round's line before it gets there.
		if b is Player and (b as Player).dodge_t > 0.0 and look != "round":
			_spent = false
			return
		if b is Player and not level.sheltered(b.global_position):
			level.round_gun = gun
			level.round_at = global_position if look == "round" else Vector3.INF
			level.damage_player(damage * level.foe_harm(), global_position - velocity.normalized() * 2.0, "fire" if look in ["tar", "bile"] else ("blade" if look in ["spear", "arrow"] else "shot"))
			level.round_gun = ""
			level.round_at = Vector3.INF
			if look == "tar" and b == level.player:
				(b as Player).tar_t = TAR_HOLD
				if level.hud:
					level.hud.notify("Tar holds your feet.")
		if look == "tar":
			Stain.tar(level, global_position, velocity, 1.1)
		if look == "bile":
			# It burns a while where it lands
			var pool := BilePool.new()
			pool.level = level
			level.add_child(pool)
			pool.global_position = global_position - Vector3(0, 0.15, 0)
		queue_free()


## Where a gob of bile lands it burns a while: standing in it hurts, a little at a time, so one keeps moving.
class BilePool extends Node3D:
	const RADIUS := 1.7
	const LAST := 5.0
	const HARM := 4.0   ## each half second stood in it
	var level: Level
	var _t := 0.0       ## its age (its look, BileSplash, goes by it)
	var _tick := 0.0
	func _ready() -> void:
		if level:
			level.sfx("hiss", -8, global_position)
			BileSplash.make.call_deferred(level, self, RADIUS, LAST)   # (once it has been put where it fell)

	func _process(delta: float) -> void:
		_t += delta * level.enemy_time
		if _t >= LAST:
			queue_free()
			return
		_tick -= delta
		var p: Node3D = level.player
		if _tick <= 0.0 and p and is_instance_valid(p):
			var off := p.global_position - global_position
			if absf(off.y) < 1.6 and Vector2(off.x, off.z).length() < RADIUS:
				_tick = 0.5
				level.harm_underfoot(HARM * level.foe_harm(), global_position)


# ------------------------------------------------------------------ foes with bodies of their own

## (0.51, stealth) A lesser form met unawares (a stray by day, a ruin's guard) keeps to its own business until it
## notices a pilgrim, as the Unlit and the dead always have: it ambles about the place it rose, stands, noses at
## the ground. It takes notice as they do (_take_notice); a noise, a struck one of its band or a wound wakes it.
## Those sent against you (a night's round, a raid, a vigil's wave) never are.
const AMBLE_R := 16.0            ## how far from where it rose it wanders
const NEVER_UNAWARE := ["unseen", "saucer", "mite", "elite", "serpent", "lampeater"]
var _amble := 1.0                ## its pace this tick, as a share of its hunting pace
var _ambling := false            ## this tick it goes about its own business
var _ambient := ""               ## what it is about: "walk", "stand" or "nose" (its head down at the ground)
var _ambient_t := 0.0
var _amble_at: Node3D

func unaware() -> void:
	if boss != "" or kind in NEVER_UNAWARE or puppet:
		return
	set_meta("unaware", true)
	mind = "calm"
	aware = 0.0
	_home = global_position
	_wander = global_position
	_ambient = ""
	_ambient_t = randf_range(0.5, 3.0)   # (a pair does not set off at once)


func _amble_mark() -> Node3D:
	if _amble_at == null:
		_amble_at = Node3D.new()
		_amble_at.top_level = true
		add_child(_amble_at)
	return _amble_at


## What it does this tick, unaware: where it goes (or looks, standing), or null once it hunts.
func _unaware_tick(delta: float, p: Node3D):
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.3
		if sees(p):
			_last_known = p.global_position
			_take_notice(p, 0.3)
		else:
			aware = maxf(0.0, aware - 0.3 * AWARE_FADE)
	if mind == "hunt" or mind == "flee":
		return null
	var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
	if mind == "search":
		_search_t -= delta
		if _search_t <= 0.0 and aware < AWARE_LOOK:
			mind = "calm"
			_ambient = "walk"   # nothing found: back to its own place (0.51.1)
			_ambient_t = 25.0
			_wander = _home
		else:
			# Something caught its eye, or its ear: it comes to look, and stands there looking about
			var to := _last_known - global_position
			to.y = 0.0
			if to.length() > 2.5:
				_amble = 0.55
				return _last_known
			_amble = 0.0
			return global_position + fwd.rotated(Vector3.UP, 0.1) * 3.0   # (turning slowly about)
	_ambient_t -= delta
	if _ambient_t <= 0.0 or (_ambient == "walk" and Vector2(_wander.x - global_position.x, _wander.z - global_position.z).length() < 1.5):
		var r := randf()
		if r < 0.45:
			_ambient = "walk"
			_ambient_t = 25.0   # (it gives up on a place it cannot reach)
			var a := randf() * TAU
			_wander = keep_out(_home + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, AMBLE_R))
			if level.get("terrain") and level.terrain.is_water(_wander.x, _wander.z, 0.3):
				_wander = _home
		elif r < 0.75:
			_ambient = "stand"
			_ambient_t = randf_range(4.0, 10.0)
		else:
			_ambient = "nose"
			_ambient_t = randf_range(3.0, 7.0)
	match _ambient:
		"walk":
			_amble = 0.28
			return Vector3(_wander.x, global_position.y, _wander.z)
		"nose":
			_amble = 0.0
			return global_position + fwd * 2.0 + Vector3(0, -3.0, 0)   # (the head bows to the ground)
	_amble = 0.0
	return global_position + fwd * 3.0


## How the Unlit and the dead move and fight. Melee foes close in and spread around their prey
## instead of queueing; a gunman keeps its distance, draws a bead and fires in bursts, reloads, and
## backs off when badly hurt; the Lost Vigil drifts through the air.
## Whether it can see the pilgrim: near enough (less at night, or crouched), in front of it
## (or very close), and nothing in the way.
func sees(p: Node3D) -> bool:
	var to := p.global_position - global_position
	var d := to.length()
	var reach := sight_reach(p)
	if d > reach:
		return false
	var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var flat := Vector3(to.x, 0, to.z).normalized()
	if d > 6.0 and fwd.dot(flat) < 0.2:
		return false
	# It looks for the chest, lower when crouched: a low wall, a rock or a crate hides one crouched behind it
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.8, 0), p.global_position + Vector3(0, 1.3 - _low(p), 0))
	q.exclude = [get_rid(), p.get_rid()] if p is CollisionObject3D else [get_rid()]
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## How far off it can make out this pilgrim: near enough (less at night, or crouched, or hushed), further for a gun.
func sight_reach(p: Node3D) -> float:
	var reach := maxf(120.0, float(spec.get("sight", SIGHT)) * 1.15) if spec.get("role", "") == "gun" else 60.0
	if level.get("night"):
		reach *= 0.6
	if (p == level.player and Game.held("soft")) or p.get("crouched") == true:
		reach *= 0.55   # a friend crouching far off counts too
	if p == level.player and level.has_method("power_k"):
		reach *= 1.0 - 0.45 * level.power_k("hush")
	if p == level.player and p.get("weapon") != null and p.weapon.has_method("glints") and p.weapon.glints():
		reach *= 1.4   # a sunglass scope raised by day throws the sun: they see it from far off
	if p == level.player and level.get("night") and p.get("weapon") != null and p.weapon.has_method("lit") and p.weapon.lit():
		reach *= 1.6   # a gun light shining in the dark: they see it as far as they would by day
	var ln = level.get("lands")
	if ln != null and ln.has_method("hide_at"):
		reach *= ln.hide_at(p.global_position)   # the Basalt Heights' black stone after dark (WLands)
	return reach


## (0.51, stealth) A calm foe does not know a pilgrim the moment one is in its sight: it takes notice, quicker
## the nearer they are. Close (AWARE_NEAR) it knows at once; at the edge of its sight it takes some seconds,
## and halfway there it stops what it was about and comes to look ("?"). Out of its sight, it settles again.
const AWARE_NEAR := 12.0
const AWARE_FAST := 2.5    ## how much of its notice fills each second, close
const AWARE_SLOW := 0.3    ## and at the edge of its sight (slower the further, most of all far off)
const AWARE_LOOK := 0.4    ## this much, and it comes to look
const AWARE_FADE := 0.12   ## how much it lets go each second it sees nothing
var aware := 0.0          ## 0 (knows nothing) to 1 (knows where you are, and hunts)

func _take_notice(p: Node3D, dt: float) -> void:
	if homing or _home_rest > 0.0:
		return   # (going home, or just home: it has given that one up for now)
	var d := global_position.distance_to(p.global_position)
	var reach := sight_reach(p)
	var k := clampf((d - AWARE_NEAR) / maxf(reach - AWARE_NEAR, 1.0), 0.0, 1.0)
	aware += dt * lerpf(AWARE_FAST, AWARE_SLOW, sqrt(k))
	if aware >= 1.0:
		_alarm(p.global_position)
	elif mind == "calm" and aware >= AWARE_LOOK:
		mind = "search"
		_search_t = 8.0
		_show_mark("?")


## How much lower one is for crouching (0 standing): where foes aim and look.
static func _low(p: Node3D) -> float:
	var d = p.get("crouch_drop")
	return float(d) if d != null else 0.0


## A beacon's attackers come from afar at a run, and slow to their fighting pace once they close in.
func _rush(d: float) -> float:
	return 1.5 if d > 16.0 and has_meta("rush") else 1.0


## A noise at a place, carrying radius far. Near, it knows where it came from; further, it goes to look.
func hear(at: Vector3, radius: float) -> void:
	if radius >= FoeCare.LOUD and not puppet and human() and global_position.distance_squared_to(at) < FoeCare.HEARD * FoeCare.HEARD:
		FoeCare.under_fire(self)
	if not _alive or puppet or mind == "hunt" or mind == "flee" or homing or (_fb == null and not has_meta("unaware")):
		return
	var d := global_position.distance_to(at)
	if d > radius:
		return
	if d < radius * 0.3:
		_alarm(at)
	else:
		mind = "search"
		_search_t = 14.0
		_last_known = at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * d * 0.15
		_show_mark("?")


## Sent to look somewhere (the night's walkers, drawn to the living).
func seek(at: Vector3, for_t: float) -> void:
	if (_fb == null and not has_meta("unaware")) or mind == "hunt" or homing:
		return
	mind = "search"
	_search_t = for_t
	_last_known = at


## It knows where the pilgrim is, and calls the others of its band near it.
func _alarm(at: Vector3, call := true) -> void:
	if mind == "hunt" or mind == "flee" or homing:
		return
	mind = "hunt"
	aware = 1.0
	_last_known = at
	_lost_t = 0.0
	_show_mark("!")
	if call:
		for e in level.enemies:
			if is_instance_valid(e) and e != self and (e.get("_fb") != null or e.has_meta("unaware")) and e.global_position.distance_to(global_position) < 22.0:
				e._alarm(at, false)


## The man in the coat's riddles: one is said as you come near. Short, and plain to read.
const RIDDLES := [
	"The more you take, the more you leave behind. Mind your steps.",
	"I have a mouth and never eat, a bed and never sleep. Listen for me.",
	"The one who makes it sells it. The one who buys it never uses it. The one who uses it never knows.",
	"Light me and I die. Leave me and I wait. What am I?",
	"I am always ahead of you, and you will never reach me.",
	"What grows heavier the emptier it gets? A pilgrim's pack, on the way home.",
	"What walks on four at dawn, two at noon, and three at dusk?",
	"What has a coat but is never warm, and a gun but no wish to use it?",
]
var _talk := 0        ## the man in the coat: 0 silent, 1 has spoken, 2 has warned, 3 has drawn, 4 is going
var _talk_t := 0.0
var _going_t := 0.0


## The man in the coat stands and watches. Come near and he speaks; nearer and he warns you; too near, or
## strike him, and he draws. Walk away and he says his last and is gone. At dawn he is gone too.
func _stranger_think(delta: float, p: Node3D, fd: float):
	_talk_t -= delta
	if _talk == 3:
		mind = "hunt"
		return null
	mind = "calm"
	if _talk == 4:
		_going_t -= delta
		if _going_t <= 0.0:
			die(false)
		return Vector3.ZERO
	var to := p.global_position - global_position
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta * 2.5))
	if hp < max_hp or fd < 7.0:
		_talk = 3
		_stranger_says("Then you have your answer." if fd < 7.0 else "So be it.")
		if _fb and _fb.form:
			_fb.form.stowed = false
		elif _fb and _fb.muzzle:
			_fb.muzzle.get_parent().visible = true
		_attack_cd = 0.4
		return null
	if Game.wasteland and not bool(level.get("night")) and not has_meta("raid"):
		_talk = 4
		_going_t = 1.0
		return Vector3.ZERO
	if _talk == 0 and fd < 26.0:
		_talk = 1
		_talk_t = 8.0
		_stranger_says(RIDDLES[randi() % RIDDLES.size()])
	elif _talk == 1 and fd < 14.0 and _talk_t <= 0.0:
		_talk = 2
		_talk_t = 5.0
		_stranger_says("Close enough, walker. No nearer.")
	elif _talk >= 1 and fd > 42.0:
		_talk = 4
		_going_t = 2.5
		_stranger_says("Wise. Another night, then.")
	return Vector3.ZERO


func _stranger_says(line: String) -> void:
	if level.has_method("_w_stranger_says"):
		level.shared("_w_stranger_says", [net_id, line])


func _show_mark(t: String) -> void:
	if _mark == null:
		_mark = Label3D.new()
		_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_mark.no_depth_test = true
		_mark.font_size = 96
		_mark.outline_size = 18
		_mark.pixel_size = 0.006
		_mark.position.y = float(spec.get("head_y", 1.0)) + 1.0
		add_child(_mark)
	_mark.text = t
	_mark.modulate = Color(1, 0.35, 0.2) if t == "!" else Color(1, 0.85, 0.4)
	_mark.visible = not _dark
	_mark_t = 2.5


## How badly hurt it is and feels, 0 (whole) to 1: its trunk torn; and for people, who feel the rest of it, the blood
## they have lost, the breath failing in them, and a leg or an arm that is no more use. Past NERVE they look to
## themselves: a gunman falls back or keeps behind cover, and any of them may break off and run.
const NERVE := 0.7
const HURT_BAD := 0.65   ## a gunman gives ground a little before that

func hurt_k() -> float:
	var h := 1.0 - hp / maxf(max_hp, 1.0)
	if body == null or boss != "" or not human():
		return h
	h = maxf(h, (1.0 - body.blood) / (1.0 - Anatomy.DOWN_BLOOD) * 0.95)
	if body.plan.get("breath", false):
		h = maxf(h, (1.0 - body.air) / (1.0 - Anatomy.DOWN_AIR) * 0.95)
	# A limb is not one's life: it takes a man out of the fight, and is not by itself the end of him
	var arm := float(_carry[2])
	h = maxf(h, NERVE + 0.05 if arm >= 0.9 else arm * 0.6)
	return maxf(h, NERVE if float(_carry[1]) > 0.0 else float(_carry[0]) * 0.67)   # (a ruined leg: to cover, not to run)


## How much of that it bears: the braver the world's foes (Enemy skill), the more.
func nerve_at(base: float) -> float:
	return base + ([-0.08, 0.0, 0.08][FoeTactics.rule()] if human() else 0.0)


## The foe's mind, each frame: what it notices, and where it goes when it is not hunting.
## Returns the way it wants to go, or null when it hunts and the usual closing in applies.
func _think(delta: float, p: Node3D, fd: float, speed: float):
	_mark_t -= delta
	if _mark and _mark_t <= 0.0:
		_mark.visible = false
	if kind == "stranger":
		return _stranger_think(delta, p, fd)
	if has_meta("raid") or not Game.wasteland or boss != "":
		mind = "hunt"
		return null
	if has_meta("parley"):
		# A road band's (WBands): it has hailed, or will, and waits for the answer; it holds fire and faces the pilgrim
		mind = "calm"
		var to := p.global_position - global_position
		to.y = 0.0
		if to.length() > 0.5:
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 3.0, 0.0, 1.0))
		return Vector3.ZERO
	if human() and body:   # (whatever is on its mind: a lull is when the pilgrim is out of sight)
		var c = FoeCare.of(self).think(self, delta, p, fd, speed)
		if c != null:
			return c
	_look_t -= delta
	var seen := false
	if _look_t <= 0.0:
		_look_t = 0.3
		seen = sees(p)
		if seen:
			_last_known = p.global_position
			_lost_t = 0.0
			if mind in ["calm", "search"]:
				_take_notice(p, 0.3)
		elif mind == "hunt":
			_lost_t += 0.3
		else:
			aware = maxf(0.0, aware - 0.3 * AWARE_FADE)
	if mind == "hunt" and fd < 5.0:
		_lost_t = 0.0   # close enough to hear its breathing
	# Badly hurt, a person falls back, once, to something that will hide him, and fights on from there (one who can
	# only crawl does not try). (0.53 playtest: he used to turn and run straight off across the open waste, his
	# back to the gun, which nobody under fire does: with no cover near he stands and fights for his life.)
	_flee_look -= delta
	if mind == "hunt" and not _fled and _flee_look <= 0.0 and human() and float(_carry[1]) <= 0.0 and hurt_k() > nerve_at(NERVE):
		_flee_look = 2.0
		var spot := FoeTactics.of(self)._find_cover(self, p, fd, float(spec.get("keep", 16.0)))
		if spot != Vector3.INF and fd > 5.0:
			_fled = true
			_flee_to = spot
			mind = "flee"
			_flee_t = 6.0
	match mind:
		"flee":
			_flee_t -= delta
			if _flee_t <= 0.0:
				mind = "hunt"
				_flee_to = Vector3.INF
				return null
			if _flee_to == Vector3.INF:
				# (a thief off with what it took, and the like: simply away)
				var away := global_position - p.global_position
				away.y = 0.0
				return away.normalized() * speed * 1.15
			var to_c := _flee_to - global_position
			to_c.y = 0.0
			if to_c.length() < 0.8:
				mind = "hunt"   # there: it fights from behind it
				_flee_to = Vector3.INF
				return null
			return FoeTactics.of(self).go_round(self, to_c.normalized() * speed * 1.15, delta)
		"hunt":
			if _lost_t > 7.0:
				mind = "search"
				_search_t = 12.0
				_show_mark("?")
			return null
		"search":
			_search_t -= delta
			if _search_t <= 0.0:
				# Nothing found: it goes back to its own place (0.51.1: before, wherever it stood became its place)
				mind = "calm"
				if _home == Vector3.ZERO:
					_home = global_position
				_wander = _home
				return Vector3.ZERO
			var to := _last_known - global_position
			to.y = 0.0
			if to.length() > 2.0:
				return to.normalized() * speed * 0.7
			# There: it turns about, looking
			rotation.y += delta * 1.2
			return Vector3.ZERO
		_:
			if has_meta("ambush"):
				# Lying in wait (a Hearthless at a ford, or at a bend in the road): still until it sees you, or is hit
				return Vector3.ZERO
			if has_meta("roam"):
				# A roaming band: all go the band's way across the land at a walk, each a step off the line
				var way: Vector3 = get_meta("roam")
				return (way + way.cross(Vector3.UP) * sin(_t * 0.3 + _flank) * 0.25).normalized() * speed * 0.32
			var to := _wander - global_position
			to.y = 0.0
			if to.length() < 1.0:
				if randf() < delta * 0.25:
					_wander = keep_out(_home + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)))
				return Vector3.ZERO
			return to.normalized() * speed * 0.3


## Whether what it has come up against can be climbed: a wall, a rock, a wreck, and not another body. (Pressed together
## about a pilgrim they went up one another's backs, and half a raid hung in a heap some metres above the ground.)
func _at_what_stands() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		for k in c.get_collision_count():
			if absf(c.get_normal(k).y) < 0.71 and not c.get_collider(k) is CharacterBody3D:
				return true
	return false


## Whether a form pressed against a wall may climb it. Out on the waste it goes up and over what stands in its
## way; under a roof (a deep vault, the Tenth Hall, a house) the wall goes up to the roof, and it climbed until it
## hung against the stone overhead. Looked for a few times a second.
const CLIMB_ROOM := 9.0   ## a roof nearer overhead than this, and it does not climb
var _climb_t := 0.0
var _climb_ok := true

func may_climb() -> bool:
	if not _at_what_stands():
		return false
	var now := Game.ms()
	if now < _climb_t:
		return _climb_ok
	_climb_t = now + 250
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3(0, CLIMB_ROOM, 0), 1)
	q.exclude = [get_rid()]
	_climb_ok = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	return _climb_ok


func _foe_move(delta: float, p: Node3D, dist: float, dir: Vector3, frozen: bool) -> void:
	var role: String = spec.get("role", "melee")
	if WPerf.on: _lap_mark("steer")
	if _scan:
		_scan_tick(Vector2(velocity.x, velocity.z).length())
	if WPerf.on: _lap_mark("anim")
	var flat := p.global_position - global_position
	flat.y = 0.0
	var fd := flat.length()
	var fdir := flat / maxf(fd, 0.01)
	var speed: float = spec.speed * Game.difficulty_scale("speed") * (0.55 if _shot_slow > 0.0 else 1.0) * (0.6 if _guard else 1.0) * _rush(fd) * _pace_k * _amble
	_shot_slow = maxf(0.0, _shot_slow - delta)
	_flash = maxf(0.0, _flash - delta * 5.0)
	_show_flash()   # (this way of moving let the flash fade unseen: the body-built foes never showed a hit)
	_bar_tick(delta)
	if WPerf.on: _lap_mark("looks")
	var want := Vector3.ZERO
	var hurt_bad := hurt_k() > nerve_at(HURT_BAD)
	var away = null if frozen or _prowl else _think(delta, p, fd, speed)
	if WPerf.on: _lap_mark("think")
	if away != null:
		# Not hunting: it goes its own way, faces where it walks, and strikes at nothing
		_guard = false
		if role == "float":
			away.y = sin(_t * 1.7) * 0.4
			velocity = velocity.lerp(away, minf(1.0, delta * 3.0))
		else:
			velocity.x = lerpf(velocity.x, away.x, minf(1.0, delta * 6.0))
			velocity.z = lerpf(velocity.z, away.z, minf(1.0, delta * 6.0))
			velocity.y -= 22.0 * delta
		if Vector2(away.x, away.z).length() > 0.2 and not (_care and _care.facing):
			rotation.y = lerp_angle(rotation.y, atan2(away.x, away.z), minf(1.0, delta * 6.0))
		_slide()
		if is_on_floor() and velocity.y < 0.0:
			velocity.y = 0.0
		if is_on_wall() and role != "float" and may_climb():
			velocity.y = 3.5
		var pc := Vector2(velocity.x, velocity.z).length()
		_fb.pace_play(pc)
		return
	if _prowl:
		# Prowling a town's edge: straight on to the next place about it, facing the way it goes
		want = fdir * speed
		if role == "float":
			want.y = (p.global_position.y + 1.2 - global_position.y) * 1.5 + sin(_t * 1.7) * 0.6
		if role == "float":
			velocity = velocity.lerp(want, minf(1.0, delta * 3.0))
		elif is_on_floor():
			velocity.x = lerpf(velocity.x, want.x, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, want.z, minf(1.0, delta * 8.0))
		_back_step = false
		_guard = false
		rotation.y = lerp_angle(rotation.y, atan2(fdir.x, fdir.z), minf(1.0, delta * 8.0))
	elif not frozen:
		match role:
			"gun":
				# Keeps its range, takes cover when pressed or loading, leans out to shoot (FoeTactics)
				var keep := maxf(30.0, float(spec.get("keep", KEEP))) if hurt_bad else float(spec.get("keep", KEEP))
				var side := fdir.cross(Vector3.UP) * _strafe
				want = FoeTactics.of(self).gun_want(self, p, fd, fdir, speed, keep, side, delta)
				if (_aim > 0.0 or _burst > 0) and not hurt_bad and FoeTactics.of(self)._cover == Vector3.INF:
					want = Vector3.ZERO   # (0.51.1) in the open it stands to take aim and fire, its gun up and on them, not from the hip
				if randf() < delta * 0.3:
					_strafe = -_strafe
			"float":
				want = fdir * speed
				want.y = (p.global_position.y + 1.2 - global_position.y) * 1.5 + sin(_t * 1.7) * 0.6
			_:
				# Close from its own side: behind and beside its prey, each foe to its own place about it, jinking
				# from a gun held on it; a knifeman of a band keeps back until the band's guns are down (FoeTactics)
				var tac := FoeTactics.of(self)
				var held = tac.hold_back(self, p, fd, fdir, speed, delta) if has_meta("band") else null
				if held != null:
					want = held
				else:
					want = tac.close_want(self, p, fd, fdir, speed, _flank / PI, delta, kind in HEAVY_MOVERS or kind == "unlit_blade")
				if fd < 1.2 + spec.radius:
					want = Vector3.ZERO
				# An Unlit Blade raises its guard against a gun pointed at it
				if kind == "unlit_blade":
					var aim_at: bool = p == level.player and fd > 3.5 and fd < 18.0 and (-level.player.cam.global_transform.basis.z).dot(-fdir) > 0.93
					_guard = aim_at and _wind <= 0.0
		if human():
			# One of the people runs clear of a grenade come down near it, and steps out of fire (FoeTactics)
			var clear = FoeTactics.of(self).clear_want(self, speed, delta)
			if clear != null:
				want = clear
		if role != "float":
			want = FoeTactics.of(self).go_round(self, want, delta)   # round a wall, a wreck, a house: not up it
		if role == "float":
			velocity = velocity.lerp(want, minf(1.0, delta * 3.0))
		elif is_on_floor():
			velocity.x = lerpf(velocity.x, want.x, minf(1.0, delta * 8.0))
			velocity.z = lerpf(velocity.z, want.z, minf(1.0, delta * 8.0))
		# It faces its foe while it closes or backs away (stepping backward then); going across, it turns the
		# way it goes, so its legs never walk one way while the body slides another
		var face_y := atan2(fdir.x, fdir.z)
		var wv := Vector2(want.x, want.z)
		_back_step = false
		var firing := role == "gun" and (_aim > 0.0 or _burst > 0)   # (0.51.1) a gunman turns to face what it shoots at
		if wv.length() > 0.8 and not firing:
			var off := absf(angle_difference(face_y, atan2(want.x, want.z)))
			if off > PI * 0.65:
				_back_step = true
			elif off > PI * 0.33:
				face_y = atan2(want.x, want.z)
		rotation.y = lerp_angle(rotation.y, face_y, minf(1.0, delta * 8.0))
	else:
		_back_step = false
		velocity.x = move_toward(velocity.x, 0.0, delta * 20.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 20.0)
	if role != "float":
		velocity.y -= 22.0 * delta
	velocity += _knock - _knock_on
	_knock_on = _knock
	_knock = _knock.lerp(Vector3.ZERO, minf(1.0, delta * 6.0))
	var real_v := velocity
	velocity *= level.enemy_time
	_slide()
	velocity = real_v
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = 0.0
	if is_on_wall() and not frozen and role != "float" and may_climb():
		velocity.y = 3.5
	var pace := Vector2(velocity.x, velocity.z).length()
	if pace <= 0.4 and role == "gun" and fd < maxf(40.0, float(spec.get("sight", SIGHT))):
		# (0.51.1) Its gun up wherever it may open fire: the old 40 m left a gunman keeping 40 m off with it lowered
		_fb.play("holding-both")
	else:
		_fb.pace_play(pace, _back_step)
	if WPerf.on: _lap_mark("pace")
	if frozen or _prowl or level.completed or level.failing:
		return
	_attack_cd -= delta
	_cry_cd -= delta
	if _cry_cd <= 0.0 and dist < 18.0:
		_cry_cd = randf_range(4.0, 8.0)
		match kind:
			"hollow", "warden":
				_cry("troll", -6)
			"vigil":
				_cry("whispers", -8)
			"saltbone":
				_cry("skitter", -4)
	if role == "gun":
		_gun_tick(delta, p, dist)
		return
	if spec.has("throw") and _throw_tick(delta, p, dist):
		return
	var reach: float = 1.3 + spec.radius
	_foe_strike(delta, p, dist, dir, reach)


## A bowman looses an arrow: no report (nothing for the ears, nothing for the foes to hear), a thrum heard close by,
## and the arrow flies in an arc that can be seen, led a little ahead of a running mark.
const ARROW_SPEED := 46.0
static var arrows_loosed := 0   ## (for the tests)

func _loose_arrow(p: Node3D, from: Vector3, at: Vector3) -> void:
	arrows_loosed += 1
	if p is CharacterBody3D:
		at += Vector3(p.velocity.x, 0, p.velocity.z) * from.distance_to(at) / ARROW_SPEED * 0.5
	var flat := Vector3(at.x - from.x, 0, at.z - from.z)
	var t := maxf(flat.length() / ARROW_SPEED, 0.1)
	var v := flat / t
	v.y = (at.y - from.y + 0.5 * Bolt.SPEAR_FALL * t * t) / t
	level.sfx("whoosh", -14, from, 1.6)
	var b := Bolt.new()
	b.level = level
	b.look = "arrow"
	b.damage = float(spec.bite)
	b.life = 4.0
	b.velocity = v
	level.add_child(b)
	b.global_position = from
	if Net.online:
		Net.bolt(from, b.velocity, b.damage, "arrow")


## A spearman throws his spear once, as he rushes in: his arm goes back (the warning), then it flies in an arc. A
## spearman of a band holds it while the band's guns still stand (FoeTactics.hold_back).
const THROW_NEAR := 4.5
const THROW_FAR := 17.0
const THROW_SPEED := 21.0
var _thrown := false
var _throw_wind := 0.0
static var spears_thrown := 0   ## (for the tests)

func _throw_tick(delta: float, p: Node3D, dist: float) -> bool:
	if _throw_wind > 0.0:
		_throw_wind -= delta
		if _throw_wind <= 0.0:
			_throw_spear(p)
		return true
	if _thrown or _attack_cd > 0.0 or _wind > 0.0 or (has_meta("band") and not has_meta("rushing")):
		return false
	if dist < THROW_NEAR or dist > THROW_FAR or not _can_see(p.global_position + Vector3(0, 1.2, 0)):
		return false
	_throw_wind = 0.65 / sqrt(Game.difficulty_scale("speed"))
	_fb.act("attack-melee-right", 0.5)
	level.sfx("swing", -8, global_position, 0.7)
	_effort(-4)
	return true


func _throw_spear(p: Node3D) -> void:
	if not is_instance_valid(p) or not _alive:
		return
	_thrown = true
	_attack_cd = 1.2
	spears_thrown += 1
	var from := global_position + Vector3(0, 0.9, 0)
	var at := p.global_position + Vector3(0, 1.1 - _low(p), 0)
	if p is CharacterBody3D:
		at += Vector3(p.velocity.x, 0, p.velocity.z) * from.distance_to(at) / THROW_SPEED * 0.6   # it leads a running mark
	var flat := Vector3(at.x - from.x, 0, at.z - from.z)
	var t := maxf(flat.length() / THROW_SPEED, 0.15)
	var v := flat / t
	v.y = (at.y - from.y + 0.5 * Bolt.SPEAR_FALL * t * t) / t
	v = v.rotated(Vector3.UP, randf_range(-0.04, 0.04))
	level.sfx("whoosh", -4, from, 0.8)
	var b := Bolt.new()
	b.level = level
	b.look = "spear"
	b.damage = float(spec.get("throw", 25.0))
	b.life = 3.0
	b.velocity = v
	level.add_child(b)
	b.global_position = from
	if Net.online:
		Net.bolt(from, b.velocity, b.damage, "spear")


## A melee foe's blow: it raises its arm (the warning), and strikes if you are still in reach. A
## pilgrim who turns the blow with a raised guard staggers it, and it stands open a while.
func _foe_strike(delta: float, p: Node3D, dist: float, dir: Vector3, reach: float) -> void:
	if _wind > 0.0:
		_wind -= delta
		if _wind <= 0.0:
			_attack_cd = 2.2 if kind in HEAVY_MOVERS else 1.3
			match _move:
				"sweep":
					_land_sweep(reach)
				"lunge":
					_land_lunge(p, dir, reach)
				"grab":
					_land_grab(p, dist, dir, reach)
				_:
					_land_strike(p, dist, dir, reach)
			_move = ""
		return
	if _attack_cd > 0.0 or _stagger > 0.0:
		return
	var heavy: bool = kind in HEAVY_MOVERS
	# A heavy one far enough off may lunge the gap; close in, it may sweep all round it or grab
	if heavy and dist > reach + 2.0 and dist < 9.0 and randf() < delta * 0.6:
		_begin_move("lunge", 0.9, dir)
		return
	if dist < reach + 0.4:
		var roll := randf()
		if heavy and roll < 0.25:
			_begin_move("sweep", 1.3, dir, reach)
		elif heavy and roll < 0.45:
			_begin_move("grab", 0.85, dir)
		else:
			_begin_move("", 1.0, dir)


## The heavy foes (and the knight, lich and walking dead) have three ways besides the plain blow, each
## with its own tell: a sweep (a ring on the ground round it), a lunge (a lane on the ground toward you),
## and a grab (it raises both arms and roars). Step out of the ring, off the lane, or away.
const HEAVY_MOVERS := ["unlit_brute", "knight", "warden", "colossus", "deacon", "hollow", "drowned"]
var _move := ""
static var moves_seen := {}   ## (for the tests)


func _begin_move(m: String, k: float, dir: Vector3, reach := 0.0) -> void:
	_move = m
	moves_seen[m] = int(moves_seen.get(m, 0)) + 1
	_wind_total = float(WINDUP.get(kind, 0.5)) * k / sqrt(Game.difficulty_scale("speed")) * (WRules.windup() if Game.wasteland else 1.0)
	_wind = _wind_total
	_guard = false
	match m:
		"sweep":
			level.shared("_w_warn", [global_position, reach + 1.5, _wind_total, 0])
			_fb.act("attack-melee-right", 0.4 / maxf(_wind_total, 0.2))
			level.sfx("swing", -6, global_position, 0.6)
		"lunge":
			var lane := 8.0
			level.shared("_w_warn", [global_position + dir * lane * 0.5, lane * 0.5, _wind_total, 1, atan2(dir.x, dir.z), spec.radius + 0.8])
			_effort(-2)
		"grab":
			_fb.act("holding-both", 1.0)
			_effort(-2)
			_flash = 1.0
		_:
			_fb.act("attack-melee-right", 0.55 / maxf(_wind_total, 0.2))
			level.sfx("swing", -10, global_position, 0.8)
	if m != "lunge":
		_scan_strike(_wind_total)


func _land_strike(p: Node3D, dist: float, dir: Vector3, reach: float) -> void:
	if dist < reach + 0.7:
		if _perfect_guard(p):
			_parried(dir, p)
		else:
			level.sfx("chop" if human() or kind in ["warden", "knight"] else "bite", -3, global_position)
			level.hurt_target(p, spec.bite * FoeTraits.bite_mult(self), global_position)
			_afflict(p)
			FoeTraits.on_bite(self, p)
	else:
		level.sfx("swing", -6, global_position, 0.9)


## All round it, everyone within the ring: less than a full blow, and it cannot be parried, only left.
func _land_sweep(reach: float) -> void:
	level.sfx("swing", -2, global_position, 0.55)
	level.shared("_w_slam_fx", [global_position, reach + 1.5])
	for t in level.targets():
		var off: Vector3 = t.global_position - global_position
		if Vector2(off.x, off.z).length() < reach + 1.5 and absf(off.y) < 3.0:
			level.hurt_target(t, spec.bite * 0.8 * FoeTraits.bite_mult(self), global_position, "blunt")   # (a pair's bonus in every blow)


## Across the gap in a rush along the lane it showed: a hard blow at the end of it.
func _land_lunge(p: Node3D, dir: Vector3, reach: float) -> void:
	level.sfx("whoosh", -2, global_position, 0.8)
	var to: Vector3 = p.global_position - global_position
	to.y = 0.0
	var go := minf(to.length() - reach * 0.6, 8.0)
	if go > 0.0:
		var tw := create_tween()
		tw.tween_property(self, "global_position", global_position + dir * go, 0.25).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.27, false).timeout.connect(func():
		if not _alive or not is_instance_valid(p):
			return
		var d := global_position.distance_to(p.global_position)
		if d < reach + 1.0:
			if _perfect_guard(p):
				_parried(dir, p)
			else:
				level.sfx("chop", -2, global_position)
				level.hurt_target(p, spec.bite * 1.3 * FoeTraits.bite_mult(self), global_position)
				_afflict(p))   # (R6) a Firebrand's lunge burns, a Deacon's drinks (the sweep leaves none, as before)


## Close in, both arms: held fast a moment (the legs locked), and hurt less than a blow.
func _land_grab(p: Node3D, dist: float, dir: Vector3, reach: float) -> void:
	if dist >= reach + 0.5:
		level.sfx("swing", -6, global_position, 0.7)
		return
	if _perfect_guard(p):
		_parried(dir, p)
		return
	if p == level.player and level.player.dodge_t > 0.0:
		return
	level.sfx("bite", -2, global_position, 0.8)
	level.hurt_target(p, spec.bite * 0.6 * FoeTraits.bite_mult(self), global_position)
	if not level.sheltered(p.global_position):
		FoeTraits._afflict_target(self, p, "held", 1.2)


## What a blow leaves behind: fire, tar on the legs, or the foe's own wounds closing.
func _afflict(p: Node3D) -> void:
	if spec.has("drain"):
		hp = minf(max_hp, hp + float(spec.bite) * float(spec.drain))
		if body:
			body.mend(float(spec.bite) * float(spec.drain) / maxf(max_hp, 1.0))
	if not level.has_method("afflict"):
		return
	for what in ["burn", "slow", "freeze", "root"]:
		if spec.has(what):
			FoeTraits._afflict_target(self, p, what, float(spec[what]))


## A gunman: it draws a bead with a glint at the muzzle (the warning), then fires a short burst.
## Each shot may miss, more so at range and against a moving target. It reloads after nine.
func _gun_tick(delta: float, p: Node3D, dist: float) -> void:
	_shaken_t += delta
	_hurt_since += delta
	_fell_t += delta
	if float(_carry[2]) >= 0.9:
		return   # its arm is gone: it cannot raise the gun
	if _aim > 0.0:
		_aim -= delta
		if _aim <= 0.0:
			_burst = int(spec.get("burst", 3))
			_attack_cd = 0.0
		return
	if _burst > 0:
		_attack_cd -= delta
		if _attack_cd <= 0.0:
			_attack_cd = 0.16
			_burst -= 1
			if randf() < float(spec.get("jam", 0.0)):
				# A gun badly kept: it clicks, and it is cleared before it fires again
				_burst = 0
				_attack_cd = randf_range(1.6, 2.4)
				level.sfx("gaunt_click", -4, global_position, 1.5)
				level.sfx("pump_rack", -10, global_position, 1.2)
				FoeTactics.of(self).reloading(_attack_cd)
				jams += 1
				return
			_ammo -= 1
			_shoot_at(p, dist)
			if _ammo <= 0:
				_ammo = int(spec.get("mag", 9))
				_burst = 0
				_attack_cd = 2.6
				level.sfx("pump", -6, global_position, 0.9)
				FoeTactics.of(self).reloading(2.6)
			elif _burst == 0:
				_attack_cd = randf_range(1.4, 2.4)
		return
	if _attack_cd <= 0.0 and dist < float(spec.get("sight", SIGHT)) and _can_see(p.global_position + Vector3(0, 1.3 - _low(p), 0)):
		_aim = float(spec.get("aim", 0.75))
		if spec.get("bow", false):
			level.sfx("swing", -16, global_position, 0.45)   # (a bow throws no glint: only the creak of the draw, near)
		else:
			level.shared("_w_glint", [net_id])


## (0.52, the systems review F2) A gunman's fire as the danger curve weighs it, from the same figures _gun_tick and
## _shoot_at use: rounds a second over a whole fight (the draw, the burst, the pause, the reload), and the share of
## them that strike a pilgrim stood at `dist` m (a body 0.35 m round and 1.8 m tall, the aim at 1.2 m).
static func fire_rate(sp: Dictionary) -> float:
	var burst := float(sp.get("burst", 3))
	var cycle := float(sp.get("aim", 0.75)) + 0.16 * (burst - 1.0) + 1.9
	var mag := float(sp.get("mag", 9))
	return burst / (cycle + 2.6 * burst / maxf(mag, 1.0)) * (1.0 - float(sp.get("jam", 0.0)))


static func shot_odds(sp: Dictionary, dist: float, rank := -1, l := 1.0) -> float:
	var g := str(sp.get("gun", "shotgun" if int(sp.get("pellets", 1)) > 1 else ("sniper" if float(sp.get("aimed", 1.0)) < 0.8 else "lmg")))
	if sp.get("bow", false):
		g = "carbine"
	if rank < 0:
		rank = 4
	var s := aim_sigma(g, rank, l, false)
	if int(sp.get("pellets", 1)) > 1:
		var pat := float(Marksman.PELLETS.get(ArmsDB.look(g), 9.0))
		s = sqrt(s * s + pat * pat)
	# a pilgrim: 0.35 m to the side, about 0.9 m up and down from the aim (Rayleigh on a 0.45 m mark)
	return Marksman.hit_chance(s, dist, 0.45) * float(sp.get("pellets", 1))


## (0.50.1) How far a gunman with no figures of its own (the Unlit gunman, the Salt Rifleman) opens fire, and the
## range it keeps: a rifle's, so a fight with one is a fight at range (it was 45 and 18 m, inside a pistol's reach)
const SIGHT := 100.0
const KEEP := 40.0


## How fast a foe's round leaves its gun (0.50.1): its calibre's own speed (Calibres), as a pilgrim's would; `old`
## for a gun the calibres do not know.
static func round_speed(g: String, old: float) -> float:
	return Calibres.speed(g, []) if Calibres.has(g) else old


const LEAD := 0.6         ## the share of the lead a gunman gives a moving pilgrim (W11)
const LEAD_MARKS := 0.85  ## and a marksman
static var rounds_fired := 0   ## (testing aid) every gunman's round, of every foe, since the start

func _shoot_at(p: Node3D, dist: float) -> void:
	rounds_fired += 1
	var from: Vector3 = _fb.muzzle.global_position if _fb and _fb.muzzle else global_position + Vector3(0, 0.6, 0)
	var at := p.global_position + Vector3(0, 1.2 - _low(p), 0)
	var moving := 0.0
	if p is CharacterBody3D:
		moving = Vector2(p.velocity.x, p.velocity.z).length()
	# A real round: it goes where the gunman aimed, at its calibre's speed (round_speed), so being hard to aim at,
	# or stepping aside as it fires, is how it is beaten. A marksman's flies truer.
	var aimed := float(spec.get("aimed", 1.0))
	# (0.52, the systems review W11) It leads a pilgrim who is moving, as a shooter does: by the time its round
	# takes to get there, but only by a share of it (LEAD; an Unlit Marksman better), so a pilgrim who turns or
	# stops as it fires still slips the round
	var gid := foe_gun()
	if p is CharacterBody3D and not spec.get("bow", false):
		var mv := Vector3(p.velocity.x, 0, p.velocity.z)
		if mv.length() > 0.3:
			at += mv * dist / maxf(round_speed(gid, 300.0), 1.0) * float(spec.get("lead", LEAD if aimed >= 0.8 else LEAD_MARKS))
	# The miss: the Marksman cone of its rank, nerves and stance, at the distance (a hurt arm shakes it more)
	var moving_self := Vector2(velocity.x, velocity.z).length() > 0.4
	var sig := aim_sigma(gid, shot_rank if shot_rank >= 0 else 4, foe_nerves(), moving_self) * 0.001 * maxf(at.distance_to(from), 1.0) \
		* (1.0 + 2.0 * float(_carry[2]) + float(_carry[3]))
	# (0.51.1) A target on the move is hard to hold (up to twice as hard at a run), and one fired at before the gun
	# has come round to it is harder still
	var to_p := Vector2(at.x - global_position.x, at.z - global_position.z)
	var off_face := absf(angle_difference(rotation.y, atan2(to_p.x, to_p.y)))
	sig *= (1.0 + clampf(moving / 6.0, 0.0, 1.0)) * (1.0 + clampf((off_face - 0.25) * 3.0, 0.0, 3.0))
	var line := (at - from).normalized()
	var side := line.cross(Vector3.UP).normalized() if absf(line.y) < 0.99 else Vector3.RIGHT
	at += side * randfn(0.0, sig) + side.cross(line).normalized() * randfn(0.0, sig)
	if Vector2(velocity.x, velocity.z).length() < 0.4:
		_fb.act("holding-both-shoot")   # (on the move it fires from the hip, its legs still walking)
	if spec.get("bow", false):
		_loose_arrow(p, from, at)
		return
	var pellets := int(spec.get("pellets", 1))
	if pellets > 1:
		# A shotgun: a spray of shot, hard close up and thin far off. (0.52, the systems review W6) The load goes
		# where the gunman aimed, with that aim's miss, and opens round it as the player's own does: a plain bore's
		# pattern (Marksman.PELLETS, about 7 mrad; a sawn-off's 11). It opened eight times as wide before.
		var aim_at := at - Vector3(0, 0.1, 0)
		level.foe_shot(str(spec.get("gun", "shotgun")), from, true, (aim_at - from).normalized())
		var pat := float(Marksman.PELLETS.get(ArmsDB.look(gid), 9.0)) * 0.001 * maxf(dist, 1.0)
		for i in pellets:
			var sp := aim_at + Vector3(randfn(0.0, pat), randfn(0.0, pat), randfn(0.0, pat))
			var pb := Bolt.new()
			pb.level = level
			pb.look = "round"
			pb.gun = str(spec.get("gun", "shotgun"))
			pb.damage = round_harm(spec, gid)
			pb.life = 0.9
			pb.velocity = (sp - from).normalized() * round_speed(pb.gun, 55.0)
			level.add_child(pb)
			pb.global_position = from
			if Net.online:
				Net.bolt(from, pb.velocity, pb.damage, "round")
		return
	# A marksman's heavy single round, or a gunman's rifle
	var marks := aimed < 0.8
	level.foe_shot(str(spec.get("gun", "sniper" if marks else "lmg")), from, true, (at - from).normalized())
	var speed := round_speed(str(spec.get("gun", "sniper" if marks else "lmg")), 40.0 / clampf(aimed, 0.5, 1.2))
	var b := Bolt.new()
	b.level = level
	b.look = "round"
	b.gun = str(spec.get("gun", "sniper" if marks else "lmg"))
	b.damage = round_harm(spec, gid)
	b.life = 3.0
	b.velocity = (at - from).normalized() * speed
	level.add_child(b)
	b.global_position = from
	if Net.online:
		Net.bolt(from, b.velocity, b.damage, "round")
