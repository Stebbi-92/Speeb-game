class_name Items
extends RefCounted
## Everything that may be carried in the Ashen Waste: what it is, how much of it a pack will hold, and its worth in salt.

## kind: material, food, medicine, tool, ammo, trinket, trophy, quest
const DB := {
	"wood": {"name": "Deadwood", "kind": "material", "stack": 60, "value": 1, "color": Color(0.45, 0.33, 0.22), "text": "Gray timber from trees that died standing."},
	"stone": {"name": "Stone", "kind": "material", "stack": 60, "value": 1, "color": Color(0.5, 0.48, 0.45), "text": "Broken rock. Heavy, and patient."},
	"scrap": {"name": "Scrap Iron", "kind": "material", "stack": 40, "value": 2, "color": Color(0.45, 0.3, 0.22), "text": "Iron from before the fall. Better than anything dug since."},
	"salt": {"name": "Salt", "kind": "material", "stack": 200, "value": 1, "color": Color(0.92, 0.9, 0.86), "text": "The coin of the waste. It also cleanses oil and keeps meat."},
	"cloth": {"name": "Cloth", "kind": "material", "stack": 40, "value": 2, "color": Color(0.6, 0.55, 0.45), "text": "Rags, sacking and old vestments."},
	"herb": {"name": "Ash-bloom", "kind": "material", "stack": 40, "value": 3, "color": Color(0.7, 0.72, 0.6), "text": "A pale flower of the lee slopes. Bitter, and it heals."},
	"bone": {"name": "Bone", "kind": "material", "stack": 40, "value": 1, "color": Color(0.85, 0.82, 0.72), "text": "There is no shortage of it."},
	"fittings_fine": {"name": "Fine Fittings", "kind": "part", "stack": 10, "value": 25, "color": Color(0.45, 0.8, 0.4), "text": "Springs, pins and good steel. At an armoury, rework a gun part into a Fine one."},
	"fittings_rare": {"name": "Rare Fittings", "kind": "part", "stack": 10, "value": 60, "color": Color(0.4, 0.62, 0.95), "text": "Machined before the fall. At an armoury, rework a gun part into a Rare one."},
	"fittings_storied": {"name": "Storied Fittings", "kind": "part", "stack": 5, "value": 150, "color": Color(0.95, 0.75, 0.3), "text": "Fittings with a name and a past. At an armoury, rework a gun part into a Storied one."},
	"fit_kraken": {"name": "Bell-Wound's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Bell-Wound. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Deep trait."},
	"fit_ash": {"name": "Cinder Matron's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Cinder Matron. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Keen trait."},
	"fit_dunes": {"name": "Sand Choir's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Sand Choir. At an armoury, rework a gun part into a Storied one that bears its name, and always has the True trait."},
	"fit_salt": {"name": "White Disc's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the White Disc. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Far-reaching trait."},
	"fit_forest": {"name": "Long Watcher's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Long Watcher. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Deadeye trait."},
	"fit_basalt": {"name": "Basalt Idol's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Basalt Idol. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Steady trait."},
	"fit_marsh": {"name": "Tar Mother's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Tar Mother. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Deep trait."},
	"fit_quiet": {"name": "Archivist's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Archivist. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Ready trait."},
	"fit_domes": {"name": "Lantern-Breaker's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Lantern-Breaker. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Swift trait."},
	"fit_frost": {"name": "Glacier Mother's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Glacier Mother. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Nimble trait."},
	"fit_sun": {"name": "Dry River's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Dry River. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Far-reaching trait."},
	"fit_steppe": {"name": "Spine-King's Fittings", "kind": "part", "stack": 5, "value": 180, "color": Color(0.95, 0.75, 0.3), "text": "Left by the Spine-King. At an armoury, rework a gun part into a Storied one that bears its name, and always has the Keen trait."},
	"oil": {"name": "Lamp Oil", "kind": "material", "stack": 20, "value": 6, "color": Color(0.75, 0.55, 0.2), "text": "Drawn from the Well. It burns yellow and smoky."},
	"bell_ichor": {"name": "Bell-Wound Ichor", "kind": "material", "stack": 10, "value": 60, "color": Color(0.25, 0.5, 0.42), "text": "Green and slow, from the thing in the Kraken-Bell. Rendered with lamp oil, it makes Deep Oil."},
	"deep_oil": {"name": "Deep Oil", "kind": "quest", "stack": 5, "value": 80, "color": Color(0.35, 0.75, 0.6), "text": "Lamp oil and the Bell-Wound's ichor. A bowl the Mouth has fouled takes it: the key to the sixth fire."},
	"fleet_log": {"name": "The Fleet Log", "kind": "quest", "stack": 5, "value": 80, "color": Color(0.55, 0.42, 0.3), "text": "The Drowned Fleet's last log, taken from the flagship wrecked on Quietglass when her captain let go of it. Its last page names the bowls. The key to the seventh fire."},
	"ketil_letter": {"name": "Ketil's Letter", "kind": "quest", "stack": 1, "value": 2, "color": Color(0.85, 0.8, 0.7), "text": "Folded small, and spelled the way a boy spells. For his grandmother on Hrafnsey."},
	"olive_manifest": {"name": "The Olive Ship's Book", "kind": "quest", "stack": 1, "value": 20, "color": Color(0.45, 0.4, 0.3), "text": "The master's book of the olive ship wrecked on Kalaja. The last page tells of a lamp on Brine Cove that should not have been lit."},
	"captain_ring": {"name": "The Captain's Ring", "kind": "quest", "stack": 1, "value": 40, "color": Color(0.8, 0.7, 0.4), "text": "A heavy ring with the Lamp Fleet's wick cut in it, from the captain of the Lamp-Mother."},
	"lens_blank": {"name": "The Order's Lens Blank", "kind": "quest", "stack": 1, "value": 40, "color": Color(0.8, 0.88, 0.92), "text": "A round of raw lens glass as wide as a cartwheel, poured by the Order for the Still Star and never ground. For Teodor at Lens Camp."},
	"plate_ebbe": {"name": "Ebbe's Name-Plate", "kind": "quest", "stack": 1, "value": 30, "color": Color(0.78, 0.62, 0.3), "text": "A keeper's brass plate, cold to the touch: EBBE HARROW, BELL-KEEPER OF THE NINTH. For Brynja the skald at Hearthholm, who keeps names."},
	"plate_saltire": {"name": "Mother Saltire's Name-Plate", "kind": "quest", "stack": 1, "value": 30, "color": Color(0.78, 0.62, 0.3), "text": "A keeper's brass plate, oily still: SALTIRE, OIL-KEEPER OF THE NINTH. For Brynja the skald at Hearthholm, who keeps names."},
	"plate_ottilie": {"name": "Ottilie's Name-Plate", "kind": "quest", "stack": 1, "value": 30, "color": Color(0.78, 0.62, 0.3), "text": "A keeper's brass plate, sooted by a lamp: OTTILIE, LAMPLIGHTER OF THE NINTH. For Brynja the skald at Hearthholm, who keeps names."},
	# A settler's favour (WSettlers.favour; WQuests.FAVOURS)
	"salter_pick": {"name": "The Salt-Digger's Pick", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.82, 0.84, 0.86), "text": "An old pick, its head white with salt. A settler at your fire wants it back."},
	"pit_belt": {"name": "Sule's Belt", "kind": "trinket", "stack": 1, "value": 200, "color": Color(0.62, 0.2, 0.16), "text": "Red leather and brass, cut down from a dead gunwright's bandolier. Sule gives it to whoever climbs the whole ladder of his pit, once, and never asks for it back."},
	"tusk": {"name": "Tusker's Tusk", "kind": "trinket", "stack": 10, "value": 8, "color": Color(0.9, 0.86, 0.74), "text": "A curved tusk from an ash tusker. Good for handles."},
	"revolver_frame": {"name": "Revolver Frame", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.45, 0.45, 0.48), "text": "The frame of an old revolver, out of a caravan wreck. A scavenger could make something of it."},
	"skald_harp": {"name": "The Skald's Harp", "kind": "quest", "stack": 1, "value": 40, "color": Color(0.6, 0.45, 0.3), "text": "A small harp of black wood, its strings gone. The verses were cut into the frame."},
	"heart_quiet": {"name": "Heart of the Archivist", "kind": "quest", "stack": 5, "value": 90, "color": Color(0.75, 0.85, 1.0), "text": "The heart of a far isle's great one. The eighth bowl wants more than this: a great heart of the Far Shores."},
	"heart_domes": {"name": "Heart of the Lantern-Breaker", "kind": "quest", "stack": 5, "value": 90, "color": Color(0.5, 0.45, 0.4), "text": "The heart of a far isle's great one. The eighth bowl wants more than this: a great heart of the Far Shores."},
	"heart_frost": {"name": "Heart of the Glacier Mother", "kind": "quest", "stack": 5, "value": 90, "color": Color(0.65, 0.85, 1.0), "text": "A great heart of the Far Shores. Any one of the three is the key to the eighth fire."},
	"heart_sun": {"name": "Heart of the Dry River", "kind": "quest", "stack": 5, "value": 90, "color": Color(0.85, 0.45, 0.25), "text": "A great heart of the Far Shores. Any one of the three is the key to the eighth fire."},
	"heart_steppe": {"name": "Heart of the Spine-King", "kind": "quest", "stack": 5, "value": 90, "color": Color(0.9, 0.86, 0.75), "text": "A great heart of the Far Shores. Any one of the three is the key to the eighth fire."},
	"coal_frost": {"name": "Frostmark Coal", "kind": "quest", "stack": 3, "value": 60, "color": Color(0.6, 0.8, 1.0), "text": "A coal from the shrine-bowl of the Frostmark. With one from each Far Shore, the ninth bowl will take."},
	"coal_sun": {"name": "Sunward Coal", "kind": "quest", "stack": 3, "value": 60, "color": Color(1.0, 0.55, 0.25), "text": "A coal from the shrine-bowl of the Sunward Reach. With one from each Far Shore, the ninth bowl will take."},
	"coal_steppe": {"name": "Steppe Coal", "kind": "quest", "stack": 3, "value": 60, "color": Color(0.95, 0.9, 0.7), "text": "A coal from the shrine-bowl of the Pale Steppe. With one from each Far Shore, the ninth bowl will take."},
	"ice_iron": {"name": "Ice Iron", "kind": "material", "stack": 40, "value": 30, "color": Color(0.62, 0.78, 0.9), "text": "Iron smelted out of the Frostmark's stone. Far-forged blades, far plate and the war-pick want it."},
	"sunglass": {"name": "Sunglass", "kind": "material", "stack": 40, "value": 30, "color": Color(1.0, 0.72, 0.3), "text": "Sand of the Sunward Reach, fused clear by the sun. The carbine's sights are ground from it."},
	"steppe_horn": {"name": "Steppe Horn", "kind": "material", "stack": 40, "value": 30, "color": Color(0.9, 0.85, 0.7), "text": "Horn of the Pale Steppe's great beasts. Light and hard: hafts, grips and far plate."},
	"lens_glass": {"name": "Lens Glass", "kind": "material", "stack": 40, "value": 30, "color": Color(0.75, 0.88, 1.0), "text": "Ground glass from the Archive of Quietglass. Far-forged guns want it."},
	"dome_steel": {"name": "Dome Steel", "kind": "material", "stack": 40, "value": 30, "color": Color(0.5, 0.48, 0.46), "text": "Steel from the Thousand Domes, made before the fall. Far-forged guns and the hand cannon want it."},
	"beacon_oil": {"name": "Beacon Oil", "kind": "quest", "stack": 5, "value": 40, "color": Color(1.0, 0.95, 0.75), "text": "Oil rendered in the old measure. It burns white, and the night draws back from it."},
	"raw_meat": {"name": "Raw Meat", "kind": "food", "stack": 10, "value": 3, "color": Color(0.7, 0.28, 0.26), "heal": -4.0, "food": 10.0, "smokes": "smoked_meat", "text": "From a hunted beast. Cook it first, or hang it a day in a smokehouse."},
	"smoked_meat": {"name": "Smoked Meat", "kind": "food", "stack": 10, "value": 8, "color": Color(0.36, 0.2, 0.14), "heal": 12.0, "food": 75.0, "meal": {"hp": 14, "mins": 30}, "text": "Hung a day in a smokehouse, dark and dry. It keeps you fed half again as long as a roast. A meal: more health for a long while."},
	"roast": {"name": "Roast Meat", "kind": "food", "stack": 10, "value": 7, "color": Color(0.5, 0.3, 0.18), "heal": 15.0, "food": 50.0, "meal": {"hp": 20, "mins": 20}, "text": "Cooked over a cooking station. A meal: more health for a while."},
	"hide": {"name": "Hide", "kind": "material", "stack": 20, "value": 3, "color": Color(0.55, 0.42, 0.3), "text": "A beast's skin. Cuts into cloth."},
	"meat": {"name": "Salted Meat", "kind": "food", "stack": 10, "value": 4, "color": Color(0.55, 0.25, 0.2), "heal": 15.0, "food": 30.0, "meal": {"hp": 8, "stam": 10, "mins": 12}, "text": "Do not ask from what. A small meal: a little more health and breath."},
	"tuber": {"name": "Ash Tuber", "kind": "food", "stack": 20, "value": 2, "color": Color(0.55, 0.45, 0.32), "heal": 4.0, "food": 18.0, "text": "Grows in poor ground. Better cooked."},
	"stew": {"name": "Tuber Stew", "kind": "food", "stack": 10, "value": 9, "color": Color(0.6, 0.38, 0.22), "heal": 30.0, "food": 70.0, "meal": {"hp": 15, "regen": 0.5, "mins": 25}, "text": "Hot, thick and filling. A meal: more health, and wounds close faster."},
	"tea": {"name": "Bloom Tea", "kind": "food", "stack": 10, "value": 8, "color": Color(0.72, 0.7, 0.45), "heal": 5.0, "food": 10.0, "meal": {"stam": 30, "breath": 0.3, "mins": 15}, "text": "Bitter and clear. A meal: more breath, and it comes back faster."},
	"broth": {"name": "Bone Broth", "kind": "food", "stack": 10, "value": 8, "color": Color(0.82, 0.72, 0.5), "heal": 10.0, "food": 35.0, "meal": {"regen": 1.2, "mins": 20}, "text": "Boiled down from bones and salt. A meal: wounds close much faster."},
	"pie": {"name": "Salt-crust Pie", "kind": "food", "stack": 10, "value": 18, "color": Color(0.78, 0.6, 0.35), "heal": 25.0, "food": 80.0, "meal": {"hp": 30, "stam": 15, "mins": 30}, "text": "Meat and tuber under a crust of salt. A great meal: much more health, and more breath."},
	"tuber_seed": {"name": "Tuber Eyes", "kind": "seed", "stack": 30, "value": 2, "color": Color(0.5, 0.42, 0.3), "grows": "tuber", "yield": [3, 5], "hours": 14.0, "text": "Plant in a planter box. A day later there are tubers."},
	"ash_leaf_seed": {"name": "Ash-leaf Seed", "kind": "seed", "stack": 30, "value": 3, "color": Color(0.55, 0.5, 0.36), "grows": "ash_leaf", "yield": [3, 5], "hours": 20.0, "text": "Plant in a planter box. The broad leaf dries to smoke."},
	"herb_seed": {"name": "Ash-bloom Seed", "kind": "seed", "stack": 30, "value": 3, "color": Color(0.65, 0.7, 0.58), "grows": "herb", "yield": [2, 4], "hours": 18.0, "text": "Plant in a planter box. The bloom heals."},
	"torchwood": {"name": "Torch", "kind": "material", "stack": 20, "value": 2, "color": Color(0.85, 0.55, 0.25), "text": "Pitch-soaked wood. Makes a torch."},
	"milk": {"name": "Bowl of Milk", "kind": "medicine", "stack": 5, "value": 14, "color": Color(0.95, 0.94, 0.9), "heal": 55.0, "text": "Speeb's own comfort. Restores much health."},
	"papers": {"name": "Rolling Papers", "kind": "material", "stack": 60, "value": 2, "color": Color(0.94, 0.92, 0.86), "text": "Thin papers from before. Roll ash-leaf at a bench."},
	"ash_leaf": {"name": "Ash-leaf", "kind": "material", "stack": 40, "value": 2, "color": Color(0.6, 0.5, 0.3), "cures": "cured_leaf", "hours": 24.0, "text": "Broad and brown, dried in the hot wind. Rolled at a bench, it smokes. Hung on a curing rack, it mellows."},
	"salt_leaf": {"name": "Salt-leaf", "kind": "material", "stack": 40, "value": 3, "color": Color(0.7, 0.68, 0.58), "text": "Grey leaf from the shore, crusted with salt. It burns slow."},
	"ember_leaf": {"name": "Ember-leaf", "kind": "material", "stack": 40, "value": 4, "color": Color(0.66, 0.3, 0.16), "text": "Red leaf from the far lands. Short and strong."},
	"cured_leaf": {"name": "Cured Leaf", "kind": "material", "stack": 40, "value": 4, "color": Color(0.45, 0.32, 0.18), "text": "Ash-leaf hung a day on a rack. Rolls a smoother smoke."},
	"cigarettes": {"name": "Cigarettes", "kind": "smoke", "stack": 20, "value": 2, "color": Color(0.88, 0.84, 0.74), "text": "Light one and keep at your work: it burns down on its own."},
	"cig_salt": {"name": "Salt-leaf Cigarettes", "kind": "smoke", "stack": 20, "value": 3, "color": Color(0.8, 0.82, 0.8), "pack": Color(0.3, 0.42, 0.5), "text": "Slow-burning. One lasts much longer."},
	"cig_ember": {"name": "Ember-leaf Cigarettes", "kind": "smoke", "stack": 20, "value": 4, "color": Color(0.85, 0.6, 0.45), "pack": Color(0.75, 0.42, 0.1), "text": "Short and strong. Your hands go steadier still."},
	"cig_fine": {"name": "Cured Cigarettes", "kind": "smoke", "stack": 20, "value": 4, "color": Color(0.82, 0.74, 0.6), "pack": Color(0.2, 0.3, 0.2), "text": "Rolled from cured leaf. The calm stays a while after."},
	"rust_leaf": {"name": "Rust-leaf", "kind": "material", "stack": 40, "value": 4, "color": Color(0.62, 0.32, 0.18), "text": "Wild leaf of the Rust Dunes, dry as the sand. It catches at the first strike."},
	"hollow_leaf": {"name": "Hollow-leaf", "kind": "material", "stack": 40, "value": 4, "color": Color(0.42, 0.44, 0.3), "text": "Wild leaf from the roots of the Dead Forest. Shared, its calm goes twice as far."},
	"basalt_leaf": {"name": "Basalt-leaf", "kind": "material", "stack": 40, "value": 4, "color": Color(0.32, 0.3, 0.3), "text": "Tough black leaf of the Basalt Heights. Wind does not hurry it, and rain is slow to put it out."},
	"tar_leaf": {"name": "Tar-leaf", "kind": "material", "stack": 40, "value": 4, "color": Color(0.2, 0.18, 0.15), "text": "Sticky leaf of the Tar Marsh. Its smoke is thick: rings hold, and a smoke sign stands twice as long."},
	"rust_leaf_seed": {"name": "Rust-leaf Seed", "kind": "seed", "stack": 30, "value": 4, "color": Color(0.6, 0.36, 0.22), "grows": "rust_leaf", "yield": [3, 5], "hours": 24.0, "text": "Plant in a planter box. Rust-leaf from far off, grown at home."},
	"hollow_leaf_seed": {"name": "Hollow-leaf Seed", "kind": "seed", "stack": 30, "value": 4, "color": Color(0.45, 0.46, 0.34), "grows": "hollow_leaf", "yield": [3, 5], "hours": 24.0, "text": "Plant in a planter box. Hollow-leaf from far off, grown at home."},
	"basalt_leaf_seed": {"name": "Basalt-leaf Seed", "kind": "seed", "stack": 30, "value": 4, "color": Color(0.38, 0.36, 0.35), "grows": "basalt_leaf", "yield": [3, 5], "hours": 24.0, "text": "Plant in a planter box. Basalt-leaf from far off, grown at home."},
	"tar_leaf_seed": {"name": "Tar-leaf Seed", "kind": "seed", "stack": 30, "value": 4, "color": Color(0.28, 0.25, 0.2), "grows": "tar_leaf", "yield": [3, 5], "hours": 24.0, "text": "Plant in a planter box. Tar-leaf from far off, grown at home."},
	"salt_leaf_seed": {"name": "Salt-leaf Seed", "kind": "seed", "stack": 30, "value": 3, "color": Color(0.7, 0.68, 0.6), "grows": "salt_leaf", "yield": [3, 5], "hours": 22.0, "text": "Plant in a planter box. Grey shore leaf, grown at home."},
	"blend_leaf": {"name": "Blend Leaf", "kind": "material", "stack": 40, "value": 5, "color": Color(0.5, 0.36, 0.2), "text": "Two leaves cured together on one rack: your own blend. Rolled at a bench, it makes your house cigarettes."},
	"cig_rust": {"name": "Rust-leaf Cigarettes", "kind": "smoke", "stack": 20, "value": 4, "color": Color(0.86, 0.66, 0.5), "pack": Color(0.55, 0.22, 0.12), "text": "Dry and quick: a match never fails it."},
	"cig_hollow": {"name": "Hollow-leaf Cigarettes", "kind": "smoke", "stack": 20, "value": 4, "color": Color(0.78, 0.78, 0.66), "pack": Color(0.3, 0.36, 0.22), "text": "Made for sharing: the calm goes twice as far when given."},
	"cig_basalt": {"name": "Basalt-leaf Cigarettes", "kind": "smoke", "stack": 20, "value": 4, "color": Color(0.72, 0.72, 0.72), "pack": Color(0.16, 0.16, 0.18), "text": "Holds in any wind, and the rain is slow to put it out."},
	"cig_tar": {"name": "Tar-leaf Cigarettes", "kind": "smoke", "stack": 20, "value": 4, "color": Color(0.7, 0.64, 0.56), "pack": Color(0.1, 0.09, 0.08), "text": "Thick, heavy smoke. Rings hold their shape; signs stand twice as long."},
	"cig_house": {"name": "House Blend Cigarettes", "kind": "smoke", "stack": 20, "value": 5, "color": Color(0.86, 0.78, 0.62), "pack": Color(0.42, 0.18, 0.3), "text": "Rolled from your own blend, under your own brand. Both leaves' ways at once."},
	"lighter_black": {"name": "Black Lighter", "kind": "material", "stack": 1, "value": 30, "color": Color(0.12, 0.12, 0.14), "lighter": true, "light": true, "text": "Left by a cold fire, with no tracks about it. It is warm to the touch. Lights a smoke in any weather."},
	"matches": {"name": "Matches", "kind": "material", "stack": 60, "value": 1, "light": true, "color": Color(0.85, 0.75, 0.5), "text": "Strike one to light a smoke. Wind and rain blow them out."},
	"lighter": {"name": "Brass Lighter", "kind": "material", "stack": 1, "value": 20, "color": Color(0.85, 0.66, 0.3), "lighter": true, "light": true, "text": "Lights a smoke in any weather."},
	"lighter_steel": {"name": "Steel Lighter", "kind": "material", "stack": 1, "value": 20, "color": Color(0.7, 0.72, 0.75), "lighter": true, "light": true, "text": "Lights a smoke in any weather. Plain and sure."},
	"lighter_bone": {"name": "Bone Lighter", "kind": "material", "stack": 1, "value": 20, "color": Color(0.9, 0.86, 0.74), "lighter": true, "light": true, "text": "A flint in a carved bone. Lights a smoke in any weather."},
	"crate_hen": {"name": "Crated Hen", "kind": "animal", "stack": 1, "value": 10, "color": Color(0.72, 0.55, 0.35), "text": "A hen in a slatted crate. Let her loose at a coop."},
	"crate_rooster": {"name": "Crated Rooster", "kind": "animal", "stack": 1, "value": 12, "color": Color(0.6, 0.3, 0.16), "text": "A rooster in a slatted crate. With him in the coop, a hen will sit on eggs."},
	"grain": {"name": "Grain", "kind": "material", "stack": 40, "value": 1, "color": Color(0.85, 0.72, 0.4), "text": "Hard little seeds. Birds live on it: one feeds a flock half a day. A bake oven makes bread of it."},
	"grain_seed": {"name": "Grain Seed", "kind": "seed", "stack": 30, "value": 2, "color": Color(0.78, 0.66, 0.38), "grows": "grain", "yield": [4, 6], "hours": 18.0, "text": "Plant in a planter box. A day later there is grain for the birds."},
	"egg": {"name": "Egg", "kind": "food", "stack": 12, "value": 2, "color": Color(0.93, 0.88, 0.76), "heal": 3.0, "food": 10.0, "text": "From your own hens. Better cooked."},
	"fried_egg": {"name": "Fried Eggs", "kind": "food", "stack": 10, "value": 5, "color": Color(0.98, 0.85, 0.35), "heal": 20.0, "food": 30.0, "text": "Two eggs in a hot pan. Simple and good."},
	"skewers": {"name": "Ash Skewers", "kind": "food", "stack": 10, "value": 8, "color": Color(0.58, 0.32, 0.2), "heal": 14.0, "food": 35.0, "meal": {"hp": 12, "stam": 15, "mins": 20}, "text": "Meat and tuber on sticks, charred over a grill. A meal: more health and breath for a while."},
	"bread": {"name": "Hearth Bread", "kind": "food", "stack": 10, "value": 6, "color": Color(0.8, 0.62, 0.38), "heal": 8.0, "food": 45.0, "meal": {"stam": 20, "breath": 0.2, "mins": 30}, "text": "Grain and salt, baked in an oven. It keeps. A meal: more breath, and it comes back faster."},
	"oven_roast": {"name": "Oven Roast", "kind": "food", "stack": 10, "value": 16, "color": Color(0.52, 0.3, 0.17), "heal": 25.0, "food": 75.0, "meal": {"hp": 25, "regen": 0.4, "mins": 35}, "text": "Meat and tuber roasted slow under an oven's roof. A great meal: much more health, and wounds close faster."},
	"hash": {"name": "Tuber Hash", "kind": "food", "stack": 10, "value": 7, "color": Color(0.72, 0.55, 0.3), "heal": 15.0, "food": 40.0, "meal": {"hp": 10, "stam": 15, "mins": 20}, "text": "Tuber and egg fried hard in a pan. A meal: a little more health and breath."},
	"egg_pie": {"name": "Egg Pie", "kind": "food", "stack": 10, "value": 14, "color": Color(0.85, 0.62, 0.3), "heal": 25.0, "food": 60.0, "meal": {"hp": 20, "stam": 10, "mins": 30}, "text": "Eggs, tuber and salt in a crust. A meal: more health and breath for a while."},
	"feather": {"name": "Feather", "kind": "material", "stack": 40, "value": 1, "color": Color(0.9, 0.88, 0.82), "text": "Light and soft. Enough of them make a bed worth waking in."},
	"cig_case": {"name": "Cigarette Case", "kind": "material", "stack": 1, "value": 10, "color": Color(0.6, 0.6, 0.62), "text": "Keeps your smokes dry: they light at once, rain or no."},
	"bandage": {"name": "Bandage", "kind": "medicine", "stack": 10, "value": 5, "color": Color(0.85, 0.82, 0.75), "heal": 35.0, "text": "Clean cloth, boiled. Closes a small bleed and restores health."},
	"tourniquet": {"name": "Tourniquet", "kind": "aid", "stack": 10, "value": 4, "color": Color(0.5, 0.36, 0.26), "text": "A strap and a stick to twist it. Stops a deep bleed in an arm or a leg."},
	"ash_moss": {"name": "Ash-Moss", "kind": "aid", "stack": 10, "value": 4, "color": Color(0.46, 0.5, 0.42), "text": "It grows in ash, and it stops blood. Packed into a deep wound in the body."},
	"splint": {"name": "Splint", "kind": "aid", "stack": 10, "value": 5, "color": Color(0.62, 0.48, 0.32), "text": "Two sticks and cloth. Holds a broken bone still until it knits."},
	"wax_patch": {"name": "Wax Patch", "kind": "aid", "stack": 10, "value": 7, "color": Color(0.86, 0.74, 0.44), "text": "A waxed cloth. Laid over a chest wound, it keeps the air out so you can breathe."},
	"first_aid_kit": {"name": "First Aid Kit", "kind": "aid", "stack": 1, "value": 24, "color": Color(0.66, 0.24, 0.2), "text": "Holds twelve small things for wounds, so they do not fill your pack. Carried, it fills by itself."},
	"salts": {"name": "Smelling Salts", "kind": "aid", "stack": 5, "value": 12, "color": Color(0.88, 0.86, 0.8), "text": "Held under the nose of a fallen companion. Raises them faster, and stronger."},
	"salve": {"name": "Ash-bloom Salve", "kind": "medicine", "stack": 5, "value": 14, "color": Color(0.6, 0.7, 0.55), "heal": 80.0, "text": "Closes what a bandage cannot. Restores much health."},
	"shells": {"name": "Shotgun Shells", "kind": "ammo", "stack": 120, "value": 1, "color": Color(0.75, 0.2, 0.12), "text": "Paper and brass, packed with shot. For the pump shotgun."},
	"rounds": {"name": "Pistol Rounds", "kind": "ammo", "stack": 150, "value": 1, "color": Color(0.8, 0.65, 0.3), "text": "Short brass rounds. For the pistol, the auto pistol and the revolver."},
	"rifle": {"name": "Rifle Rounds", "kind": "ammo", "stack": 300, "value": 1, "color": Color(0.6, 0.55, 0.35), "text": "For the machine gun, belt gun, sniper rifle and carbine."},
	# (0.52, the systems review W1) The Minigun's round hurts as any 7.62 does, so it pays as a real one does: in what
	# it eats. It is fed only from belts, linked by hand at a bench from rifle rounds and good fittings, and nobody
	# sells them.
	"belt": {"name": "Linked Belt", "kind": "ammo", "stack": 600, "value": 2, "color": Color(0.7, 0.58, 0.3), "text": "Rifle rounds linked into a belt, for the minigun. It eats twenty a second. Linked at a bench; nobody sells them."},
	"fuel": {"name": "Lamp Fuel", "kind": "ammo", "stack": 400, "value": 1, "color": Color(0.55, 0.4, 0.15), "text": "Thinned oil and tar. For the flamethrower."},
	"tempered": {"name": "Tempered Steel", "kind": "material", "stack": 30, "value": 12, "color": Color(0.62, 0.66, 0.72), "text": "Bar iron and red iron, folded and quenched at a furnace. A smith makes it cheaply; anyone else pays three times over. The best blades and plate need it."},
	"clockwork": {"name": "Clockwork", "kind": "material", "stack": 30, "value": 12, "color": Color(0.8, 0.65, 0.3), "text": "A tinker makes it cheaply; anyone else pays three times over. The great guns and the finer fittings need it."},
	"feast": {"name": "Wayfarer's Feast", "kind": "food", "stack": 10, "value": 30, "color": Color(0.85, 0.55, 0.3), "heal": 40.0, "food": 100.0, "meal": {"hp": 40, "stam": 25, "regen": 0.8, "mins": 40}, "text": "Only a cook can make it. The best meal there is: much more health and breath, and wounds close."},
	"elixir": {"name": "Restoring Elixir", "kind": "medicine", "stack": 10, "value": 25, "color": Color(0.55, 0.9, 0.7), "heal": 60.0, "text": "Only an alchemist can make it. Heals a great deal, and ends burning and tar."},
	"jpage_1": {"name": "Brelm's Journal, leaf 1", "kind": "book", "stack": 1, "value": 20, "color": Color(0.7, 0.62, 0.48), "text": "I took the Vow today. I own a coat, a bowl and this book. It is enough."},
	"jpage_2": {"name": "Brelm's Journal, leaf 2", "kind": "book", "stack": 1, "value": 20, "color": Color(0.7, 0.62, 0.48), "text": "The first fire. I sat by it all night and was not afraid. Something in the dark was watching, and it was kind."},
	"jpage_3": {"name": "Brelm's Journal, leaf 3", "kind": "book", "stack": 1, "value": 20, "color": Color(0.7, 0.62, 0.48), "text": "The salt-folk gave me bread and asked nothing. I wrote their names here so someone keeps them."},
	"jpage_4": {"name": "Brelm's Journal, leaf 4", "kind": "book", "stack": 1, "value": 20, "color": Color(0.7, 0.62, 0.48), "text": "Rust in the wind. I walked until my feet bled and then I walked on them. The Vow does not ask for comfort."},
	"jpage_5": {"name": "Brelm's Journal, leaf 5", "kind": "book", "stack": 1, "value": 20, "color": Color(0.7, 0.62, 0.48), "text": "A dead wood. Every tree is a question. I did not answer any of them."},
	"jpage_6": {"name": "Brelm's Journal, leaf 6", "kind": "book", "stack": 1, "value": 20, "color": Color(0.7, 0.62, 0.48), "text": "The tar pulls at your feet like a hand. I let it hold me a while. Then I went on."},
	"jpage_7": {"name": "Brelm's Journal, leaf 7", "kind": "book", "stack": 1, "value": 20, "color": Color(0.7, 0.62, 0.48), "text": "Up on the black stone the stars are very close. I counted eight. I could not find the ninth."},
	"jpage_8": {"name": "Brelm's Journal, leaf 8", "kind": "book", "stack": 1, "value": 20, "color": Color(0.7, 0.62, 0.48), "text": "I have seen eight of his faces now. Each one looked at me as if I were the only thing there."},
	"jpage_9": {"name": "Brelm's Journal, leaf 9", "kind": "book", "stack": 1, "value": 20, "color": Color(0.7, 0.62, 0.48), "text": "I will leave the last page blank. What comes next is not mine to write. Whoever finds this: keep it."},
	"spirit_ember": {"name": "Ember-Cat Relic", "kind": "spirit", "stack": 1, "value": 60, "color": Color(1.0, 0.55, 0.25), "text": "A shrine cat's ghost. Call it up and it fights beside you for a while. Rest by a fire to kindle it again."},
	"spirit_ash": {"name": "Ash-Cat Relic", "kind": "spirit", "stack": 1, "value": 80, "color": Color(0.8, 0.85, 0.95), "text": "A quick, pale ghost of a cat. Many small bites. Rest by a fire to kindle it again."},
	"spirit_grave": {"name": "Grave-Cat Relic", "kind": "spirit", "stack": 1, "value": 120, "color": Color(0.55, 0.75, 1.0), "text": "A great cat's ghost, from the Kraken-Bell. Slow, heavy blows. Rest by a fire to kindle it again."},
	"brew_mend": {"name": "Draught of Mending", "kind": "brew", "stack": 10, "value": 15, "color": Color(0.75, 0.3, 0.3), "text": "Brewed at a fire. Drink it: wounds close for a few minutes."},
	"brew_breath": {"name": "Draught of Long Breath", "kind": "brew", "stack": 10, "value": 15, "color": Color(0.5, 0.75, 0.85), "text": "Brewed at a fire. Drink it: breath comes back fast for a few minutes."},
	"brew_swift": {"name": "Draught of Swiftness", "kind": "brew", "stack": 10, "value": 15, "color": Color(0.85, 0.8, 0.4), "text": "Brewed at a fire. Drink it: a faster stride for a few minutes."},
	"brew_ward": {"name": "Draught of Warding", "kind": "brew", "stack": 10, "value": 15, "color": Color(0.55, 0.6, 0.7), "text": "Brewed at a fire. Drink it: a quarter less harm for a few minutes."},
	"brew_keen": {"name": "Draught of Keenness", "kind": "brew", "stack": 10, "value": 15, "color": Color(0.85, 0.45, 0.2), "text": "Brewed at a fire. Drink it: harder blows and shots for a few minutes."},
	"brew_fireskin": {"name": "Draught of Fireskin", "kind": "brew", "stack": 10, "value": 15, "color": Color(0.9, 0.55, 0.3), "text": "Brewed at a fire. Drink it: fire does not take you for a few minutes."},
	"ale_bloom": {"name": "Bloom Ale", "kind": "brew", "stack": 10, "value": 6, "color": Color(0.86, 0.66, 0.28), "text": "Grain malted over the coals, made bitter with ash-bloom. Pale and sharp. One takes the edge off; a few more, and the ground leans."},
	"ale_dark": {"name": "Tuber Dark", "kind": "brew", "stack": 10, "value": 7, "color": Color(0.3, 0.18, 0.1), "text": "Black, thick and sweetish, from grain and roasted tuber. Nearly a meal, and a little stronger than it tastes."},
	"ale_shore": {"name": "Shore Ale", "kind": "brew", "stack": 10, "value": 6, "color": Color(0.82, 0.78, 0.55), "text": "Thin, sour and salted, the way the shore folk drink it after hauling. It puts some wind back in you."},
	"ale_heartwood": {"name": "Heartwood Ale", "kind": "brew", "stack": 10, "value": 14, "color": Color(0.55, 0.28, 0.12), "text": "Strong brown ale steeped on heartwood. Tastes of smoke and a long winter. Two of these, and you will not walk home."},
	"rockets": {"name": "PG-7VL Rocket", "kind": "ammo", "stack": 10, "value": 12, "color": Color(0.35, 0.4, 0.28), "text": "A finned warhead with a shaped charge, for the rocket launcher. Its jet goes through what it strikes. It arms only after a few metres."},
	"rockets_og": {"name": "OG-7V Rocket", "kind": "ammo", "stack": 10, "value": 16, "color": Color(0.3, 0.36, 0.3), "text": "A rocket with a notched steel sleeve round a small charge. It throws heavy fragments far. Turn to it with the fire mode key."},
	"rockets_tbg": {"name": "TBG-7V Rocket", "kind": "ammo", "stack": 10, "value": 22, "color": Color(0.42, 0.36, 0.24), "text": "A fat rocket full of fuel mix that burns the air it bursts in. Its wave is long and its fire wide. Turn to it with the fire mode key."},
	# Grenades (0.43) are carried and spent like rounds: none come back on their own, and a fall leaves them in the grave
	"frag": {"name": "Frag Grenade", "kind": "ammo", "stack": 6, "value": 14, "color": Color(0.35, 0.4, 0.3), "text": "Salt-powder in an iron can, on a stick. Thrown with G. Bursts after a moment."},
	"incendiary": {"name": "Fire Grenade", "kind": "ammo", "stack": 6, "value": 10, "color": Color(0.6, 0.3, 0.15), "text": "Oil in a stoppered bottle, a rag in its neck. Thrown with G. Leaves the ground burning a while."},
	"pick": {"name": "Pick", "kind": "tool", "stack": 1, "value": 25, "color": Color(0.4, 0.4, 0.42), "text": "Stone and salt come away twice as fast."},
	"red_iron": {"name": "Red Iron", "kind": "material", "stack": 40, "value": 6, "color": Color(0.62, 0.3, 0.2), "text": "Caravan iron with the rust burned out of it. Smelted from red ore at a furnace, or found already worked in chests and caravans."},
	# Smelting (0.43): what the ground gives is ore, and a furnace burns it clean with charcoal
	"bar_iron": {"name": "Bar Iron", "kind": "material", "stack": 40, "value": 5, "color": Color(0.4, 0.4, 0.43), "text": "Scrap melted down in a furnace with charcoal and drawn out into bars. Blades, plate, helms, tool heads and heavy ironwork are forged from it."},
	"charcoal": {"name": "Charcoal", "kind": "material", "stack": 60, "value": 2, "color": Color(0.16, 0.15, 0.15), "text": "Deadwood burned down slow in a furnace, black and light. It burns hot enough to melt iron."},
	"red_ore": {"name": "Red Ore", "kind": "material", "stack": 40, "value": 3, "color": Color(0.55, 0.32, 0.24), "text": "Wreck iron from the Rust Dunes, eaten to red crust. Smelt it with charcoal at a furnace for red iron."},
	"ice_ore": {"name": "Ice Ore", "kind": "material", "stack": 40, "value": 14, "color": Color(0.5, 0.6, 0.68), "text": "Frostmark stone with iron frozen in its veins. Smelt it with charcoal at a furnace for ice iron."},
	"heartwood": {"name": "Heartwood", "kind": "material", "stack": 40, "value": 6, "color": Color(0.36, 0.24, 0.16), "text": "The dark core of a tree of the Dead Forest. It does not rot."},
	"salt_crystal": {"name": "Salt Crystal", "kind": "material", "stack": 40, "value": 9, "color": Color(0.85, 0.92, 0.98), "text": "Clear salt from deep in the Salt Flats."},
	"tar": {"name": "Tar", "kind": "material", "stack": 40, "value": 9, "color": Color(0.12, 0.1, 0.09), "text": "Black and sticky. Gathered in the Tar Marsh."},
	"obsidian": {"name": "Obsidian", "kind": "material", "stack": 40, "value": 14, "color": Color(0.1, 0.09, 0.12), "text": "Black glass from the Basalt Heights. Sharper than iron."},
	"hatchet": {"name": "Hatchet", "kind": "tool", "stack": 1, "value": 20, "color": Color(0.4, 0.4, 0.42), "text": "Deadwood comes away twice as fast."},
	"mallet": {"name": "Mallet", "kind": "tool", "stack": 1, "value": 15, "color": Color(0.55, 0.38, 0.24), "text": "A wooden maul with an iron band. Mending what you have built costs half as much while you carry it."},
	"ash_radio": {"name": "Ash-Radio", "kind": "tool", "stack": 1, "value": 40, "color": Color(0.5, 0.45, 0.35), "text": "Carried, it picks up the waste's broadcasts: who is in trouble out there, and what the night will bring."},
	"prybar": {"name": "Pry Bar", "kind": "tool", "stack": 1, "value": 30, "color": Color(0.35, 0.35, 0.38), "text": "Opens what was sealed: iron chests and vault doors."},
	# The Drowned Fleet's keepsakes (0.34): one in each grey ship's hold, the first time it is boarded
	"fleetfind_0": {"name": "The Patient Wick's Lantern", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.75, 0.8, 0.7), "text": "A ship's lantern, dry inside. Its wick was never lit. From a grey ship of the Drowned Fleet: kept, or sold well."},
	"fleetfind_1": {"name": "The Mercy's Bell", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.5, 0.6, 0.55), "text": "A small ship's bell. It rings once at dusk, by itself. From a grey ship of the Drowned Fleet: kept, or sold well."},
	"fleetfind_2": {"name": "The Long Vigil's Watch-Glass", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.7, 0.75, 0.8), "text": "An hourglass whose sand has stopped halfway. From a grey ship of the Drowned Fleet: kept, or sold well."},
	"fleetfind_3": {"name": "The Ember Oath's Muster Roll", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.7, 0.62, 0.5), "text": "The crew's names, each struck through but the watchman's. From a grey ship of the Drowned Fleet: kept, or sold well."},
	"fleetfind_4": {"name": "The Star-Seeker's Chart", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.55, 0.6, 0.75), "text": "A chart of the night sky with one star ringed: the Still Star. It is not where the chart says. From a grey ship of the Drowned Fleet: kept, or sold well."},
	"fleetfind_5": {"name": "The Last Lamp's Pennant", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.65, 0.68, 0.7), "text": "The flagship's pennant, grey with salt. It still stands out in no wind. From a grey ship of the Drowned Fleet: kept, or sold well."},
	# The open sea toward the Bell-Wound (0.37, WOpenSea): its rare places' finds, what its events leave, Ronja's tale
	"sea_bell_tongue": {"name": "The Fleet's First Name-Plate", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.4, 0.55, 0.45), "text": "A plate of green copper from the Fleet's bell-buoy, with the first name the Lamp Fleet ever lost cut into it. Hold it near water and you hear bells. A rare find: kept, or sold very well."},
	"sea_eagle_hood": {"name": "The Eyrie-Keeper's Hood", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.5, 0.36, 0.24), "text": "A sea-eagle's hood of tooled leather, with the Lamp Fleet's mark on the crown. The last eagle carried word from the stack to the isles. A rare find: kept, or sold very well."},
	"sea_ebb_censer": {"name": "The Ebb Chapel's Censer", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.7, 0.6, 0.4), "text": "A brass censer, crusted with salt. The widows burned lamp oil in it at low water for the ones who did not come home. A rare find: kept, or sold very well."},
	"ghost_wick": {"name": "A Ghost-Light's Wick", "kind": "trinket", "stack": 10, "value": 60, "color": Color(0.7, 0.95, 0.85), "text": "A burnt wick that will not go cold. Left behind by a light that ran over the Grey Sea at night. Sold well."},
	"ambergris": {"name": "Ambergris", "kind": "trinket", "stack": 10, "value": 70, "color": Color(0.62, 0.6, 0.52), "text": "Waxy grey lumps from the sea, found where the whales sound. They smell of salt and something sweet. The traders pay well for it."},
	"ansel_horn": {"name": "Ansel's Ferry-Horn", "kind": "quest", "stack": 1, "value": 10, "color": Color(0.6, 0.5, 0.35), "text": "A brass horn, dented, with a mouthpiece worn bright. Ansel Greywake blew it in every fog for twenty years. For his sister on the Grey Ferry."},
	"ronja_chart": {"name": "Ronja's Chart", "kind": "trinket", "stack": 1, "value": 90, "color": Color(0.75, 0.7, 0.55), "text": "The Greywakes' own chart of the open sea between the near isles and the Bell-Wound: the bell-buoy, the Ebb Chapel and the sea-stack marked in brown ink. Kept, or sold well."},
	"find_barrow_0": {"name": "Barrow-Wife's Brooch", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.7, 0.8, 0.9), "text": "Silver, cold as the mound. Found on the Frostmark, under a barrow. A delve's find: kept, or sold well."},
	"find_barrow_1": {"name": "Drowned Jarl's Ring", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.65, 0.75, 0.85), "text": "A heavy ring, green with old sea. Found on the Frostmark, under a barrow. A delve's find: kept, or sold well."},
	"find_barrow_2": {"name": "Rime-Bound Horn", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.85, 0.9, 0.95), "text": "A drinking horn frozen shut. Found on the Frostmark, under a barrow. A delve's find: kept, or sold well."},
	"find_archive_0": {"name": "The Index's Last Page", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.85, 0.82, 0.7), "text": "It lists what the archive kept, and stops mid-word. Found in a sunk archive of Quietglass. A delve's find: kept, or sold well."},
	"find_archive_1": {"name": "The Archivist's Spectacles", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.7, 0.8, 0.9), "text": "Two lenses, one cracked. Found in a sunk archive of Quietglass. A delve's find: kept, or sold well."},
	"find_bunker_0": {"name": "A Shelter-Keeper's Tag", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.6, 0.6, 0.55), "text": "A stamped tin tag on a chain. Found in a bunker of the Thousand Domes. A delve's find: kept, or sold well."},
	"find_bunker_1": {"name": "The Last Ration Tin", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.55, 0.5, 0.4), "text": "Still sealed. No one ever came back to eat it. Found in a bunker of the Thousand Domes. A delve's find: kept, or sold well."},
	"find_kurgan_0": {"name": "Horse-Lord's Bit", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.85, 0.7, 0.35), "text": "A bridle bit of beaten gold. Found in a kurgan of the Pale Steppe. A delve's find: kept, or sold well."},
	"find_kurgan_1": {"name": "Gold Deer Plaque", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.95, 0.78, 0.3), "text": "A running deer, its legs folded under it. Found in a kurgan of the Pale Steppe. A delve's find: kept, or sold well."},
	"find_kurgan_2": {"name": "Kurgan Bowl", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.7, 0.55, 0.35), "text": "A wide clay bowl, still smelling of mare's milk. Found in a kurgan of the Pale Steppe. A delve's find: kept, or sold well."},
	"find_cistern_0": {"name": "Water-Priest's Cup", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.75, 0.6, 0.4), "text": "A cup no one has drunk from in an age. Found in a dry cistern of the Sunward Reach. A delve's find: kept, or sold well."},
	"find_cistern_1": {"name": "Dry River Ledger", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.8, 0.65, 0.45), "text": "Water owed and paid, in a careful hand. Found in a dry cistern of the Sunward Reach. A delve's find: kept, or sold well."},
	"find_cistern_2": {"name": "Sun-Bleached Ladle", "kind": "trinket", "stack": 1, "value": 120, "color": Color(0.9, 0.85, 0.75), "text": "Bone-white wood. Found in a dry cistern of the Sunward Reach. A delve's find: kept, or sold well."},
	"coin": {"name": "Order Coin", "kind": "trinket", "stack": 50, "value": 8, "color": Color(0.85, 0.7, 0.3), "text": "Struck by the Order of the Silent Clerics. Worth salt at the Crossing."},
	"icon": {"name": "Painted Icon", "kind": "trinket", "stack": 10, "value": 30, "color": Color(0.75, 0.55, 0.35), "text": "A white cat, painted on wood. Its eyes are open."},
	"bell": {"name": "Silver Bell", "kind": "trinket", "stack": 10, "value": 45, "color": Color(0.8, 0.82, 0.85), "text": "It rings very clearly. Too clearly, at night."},
	"ledger": {"name": "Order Ledger", "kind": "trinket", "stack": 10, "value": 25, "color": Color(0.4, 0.3, 0.22), "text": "Lists of names, and what was owed by each."},
	"letter": {"name": "Sealed Letter", "kind": "quest", "stack": 5, "value": 0, "color": Color(0.85, 0.8, 0.65), "text": "Not yours to open."},
	"goods": {"name": "Bundle of Goods", "kind": "quest", "stack": 5, "value": 0, "color": Color(0.55, 0.45, 0.3), "text": "Wrapped and corded. Promised to someone."},
	"keepsake": {"name": "Keepsake", "kind": "quest", "stack": 5, "value": 0, "color": Color(0.7, 0.6, 0.5), "text": "Something lost, that someone wants back."},
	"piet_ring": {"name": "Piet's Ring", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.8, 0.7, 0.4), "text": "A potter's ring, thumb-worn. Ysolde will know it."},
	"t_kraken": {"name": "Drowned Clapper", "kind": "trophy", "stack": 5, "value": 260, "color": Color(0.3, 0.45, 0.38), "text": "The tongue of the Kraken-Bell, green with the sea. Hold it to your ear and it rings."},
	"t_ash": {"name": "Matron's Ember", "kind": "trophy", "stack": 5, "value": 220, "color": Color(1.0, 0.45, 0.2), "text": "A coal from the Cinder Matron. It has not cooled, and does not burn the hand."},
	"t_dunes": {"name": "Choir Tongue", "kind": "trophy", "stack": 5, "value": 200, "color": Color(0.85, 0.6, 0.35), "text": "Dried and cracked. Some nights it still hums the note it knew."},
	"t_salt": {"name": "White Shard", "kind": "trophy", "stack": 5, "value": 240, "color": Color(0.9, 0.92, 0.95), "text": "A piece of the White Disc. Light passes through it, and comes out colder."},
	"t_forest": {"name": "Watcher's Eye", "kind": "trophy", "stack": 5, "value": 260, "color": Color(0.5, 0.55, 0.6), "text": "Glass, or something like it. Do not look into it for long."},
	"t_basalt": {"name": "Idol's Gilt", "kind": "trophy", "stack": 5, "value": 280, "color": Color(0.95, 0.78, 0.3), "text": "Gold leaf from the Basalt Idol's face. The face beneath was not stone."},
	"t_marsh": {"name": "Tar Pearl", "kind": "trophy", "stack": 5, "value": 220, "color": Color(0.15, 0.12, 0.1), "text": "Black, smooth, warm. Found where the Tar Mother's heart was."},
	"t_quiet": {"name": "The Archivist's Lens", "kind": "trophy", "stack": 5, "value": 320, "color": Color(0.8, 0.9, 1.0), "text": "A round of clear glass. Through it, faces you have never seen look back."},
	"t_domes": {"name": "The Keeper's Hook", "kind": "trophy", "stack": 5, "value": 300, "color": Color(0.35, 0.33, 0.3), "text": "A long iron hook from a lighthouse. It still smells of oil."},
	"t_frost": {"name": "Glacier Heart", "kind": "trophy", "stack": 5, "value": 340, "color": Color(0.7, 0.85, 1.0), "text": "Blue ice that does not melt in the hand."},
	"t_sun": {"name": "Dry River Scale", "kind": "trophy", "stack": 5, "value": 320, "color": Color(0.8, 0.4, 0.25), "text": "Red, hard and warm, like a stone left in the sun."},
	"t_steppe": {"name": "Spine-King's Horn", "kind": "trophy", "stack": 5, "value": 340, "color": Color(0.9, 0.88, 0.8), "text": "Old white horn, light as a bird's bone. Cats follow it."},
	"t_mouth": {"name": "The Keeper's Lamp", "kind": "trophy", "stack": 5, "value": 400, "color": Color(0.85, 0.92, 1.0), "text": "One of the lamps the Mouth swallowed with the ninth beacon's keepers. It came back up lit, white and cold, and needs no oil."},
	"raft": {"name": "Raft", "kind": "boat", "stack": 1, "value": 30, "color": Color(0.45, 0.35, 0.24), "text": "Logs and rope, ready to lash together. Launch it from the shore. Two can ride; paddle it with the walking keys."},
	"longboat": {"name": "Longboat", "kind": "boat", "stack": 1, "value": 220, "color": Color(0.3, 0.22, 0.16), "text": "A long boat in pieces, with oars and a mast. Launch it from the shore. Eight can ride."},
	"sloop": {"name": "Sloop", "kind": "boat", "stack": 1, "value": 120, "color": Color(0.32, 0.24, 0.18), "text": "A small boat with a mast, in pieces. Launch it from the shore. Four can ride, and it runs before the wind."},
	"sloop_keel": {"name": "Sloop Keel", "kind": "boat", "stack": 1, "value": 30, "color": Color(0.36, 0.27, 0.19), "text": "A sloop's backbone of heartwood, with its stem and stern posts. Lay it down on the shore by deep water; then add the ribs, the planking, the mast and the sail there. Anyone may bring a stage."},
	"longboat_keel": {"name": "Longboat Keel", "kind": "boat", "stack": 1, "value": 50, "color": Color(0.31, 0.23, 0.17), "text": "A long keel of heartwood for eight oars. Lay it down on the shore by deep water; then add the ribs, the planking, the oars and mast, and the sail there. Anyone may bring a stage."},
	# Lost books (0.8): found in ruins, read once to teach the whole fellowship something
	"book_frost": {"name": "The Ice-Smith's Notes", "kind": "book", "stack": 1, "value": 80, "color": Color(0.5, 0.62, 0.75), "text": "Left by the Glacier Mother. Teaches the Ice-iron War-pick."},
	"book_sun": {"name": "The Glass-Grinder's Book", "kind": "book", "stack": 1, "value": 80, "color": Color(0.5, 0.62, 0.75), "text": "Left by the Dry River. Teaches the Sunglass Carbine."},
	"book_steppe": {"name": "The Horn-Wright's Pattern", "kind": "book", "stack": 1, "value": 80, "color": Color(0.5, 0.62, 0.75), "text": "Left by the Spine-King. Teaches Far Plate."},
	"book_domes": {"name": "The Dome Foundry Book", "kind": "book", "stack": 1, "value": 80, "color": Color(0.5, 0.62, 0.75), "text": "Left by the Lantern-Breaker. Teaches the Dome-steel Hand Cannon."},
	# The far lands' gun-books: each teaches its land's own gun parts (see WArms.FAR_PARTS)
	"book_fit_frost": {"name": "The Ice-Smith's Gun-Marks", "kind": "book", "stack": 1, "value": 90, "color": Color(0.62, 0.78, 0.9), "text": "Eydis's marks for gun-work in whale-bone and ice iron. Teaches the Whale-bone Stock and the Ice-iron Barrel."},
	"book_fit_sun": {"name": "The Mirror-Wright's Notes", "kind": "book", "stack": 1, "value": 90, "color": Color(1.0, 0.72, 0.3), "text": "How the caravans ground sunglass and cast bronze. Teaches the Sunglass Scope and the Sun-bronze Receiver."},
	"book_fit_steppe": {"name": "The Rider's Gun-Lore", "kind": "book", "stack": 1, "value": 90, "color": Color(0.9, 0.85, 0.7), "text": "Horn-work for shooting from a running cat. Teaches the Horn Grip and the Rider's Stock."},
	"book_fit_quiet": {"name": "The Lens-Cutter's Leaf", "kind": "book", "stack": 1, "value": 90, "color": Color(0.75, 0.88, 1.0), "text": "A glass-cutter's working notes. Teaches the Lens-glass Sight and the Hushed Barrel."},
	"book_fit_domes": {"name": "Dren's Armoury Sheets", "kind": "book", "stack": 1, "value": 90, "color": Color(0.5, 0.48, 0.46), "text": "Stamped and numbered, from the Command Dome. Teaches the Dome-steel Receiver and Dome-steel Rounds."},
	"book_quiet": {"name": "The Archive of Forging", "kind": "book", "stack": 1, "value": 80, "color": Color(0.5, 0.62, 0.75), "text": "Left by the Archivist. Teaches the fifth step of work on arms: Far-forged."},
	"book_ship": {"name": "The Shipwright's Folio", "kind": "book", "stack": 1, "value": 40, "color": Color(0.3, 0.38, 0.5), "text": "The Sloop-wright's drawings, salt-stained. Teaches the Sloop: its keel is made at a workbench and the boat is built on the shore. The fifth fire brings it."},
	"book_longboat": {"name": "The Longboat-wright's Book", "kind": "book", "stack": 1, "value": 60, "color": Color(0.28, 0.34, 0.46), "text": "Eight oars and a long keel. Teaches the Longboat: its keel is made at a workbench and the boat is built on the shore. The sixth fire brings it."},
	"book_rigging": {"name": "Storm Rigging", "kind": "book", "stack": 1, "value": 40, "color": Color(0.35, 0.45, 0.55), "text": "Knots and sail plans for heavy weather. Your boats run a fifth faster."},
	"book_furrier": {"name": "The Furrier's Pattern", "kind": "book", "stack": 1, "value": 40, "color": Color(0.5, 0.38, 0.26), "text": "How to cut and sew hides fur-side in. Teaches the Fur Coat and Fur Hood."},
	"book_herbal": {"name": "The Herbwife's Notes", "kind": "book", "stack": 1, "value": 40, "color": Color(0.4, 0.5, 0.32), "text": "Pressed flowers and careful measures. Teaches a cheaper salve."},
	"book_gunwright": {"name": "The Gunwright's Ledger", "kind": "book", "stack": 1, "value": 40, "color": Color(0.42, 0.42, 0.45), "text": "Tolerances, springs and filing. Teaches rare fittings from fine ones."},
	"book_salter": {"name": "The Salter's Receipts", "kind": "book", "stack": 1, "value": 40, "color": Color(0.85, 0.82, 0.74), "text": "Brines and cures. Teaches salted meat that keeps, in plenty."},
	"book_lamp": {"name": "The Lamplighter's Primer", "kind": "book", "stack": 1, "value": 40, "color": Color(0.8, 0.6, 0.3), "text": "Wicks and pitch. Teaches six torches from a little oil."},
	"book_saga": {"name": "The Smoke Saga", "kind": "book", "stack": 1, "value": 60, "color": Color(0.2, 0.22, 0.2), "text": "A tale from Hrafnsey of fire in black glass. Teaches rockets from obsidian."},
	"book_hymnal": {"name": "The Drowned Hymnal", "kind": "book", "stack": 1, "value": 60, "color": Color(0.22, 0.24, 0.18), "text": "Its pages are still wet. Teaches a bog salve from tar."},
	"book_kanun": {"name": "The Keeper's Law", "kind": "book", "stack": 1, "value": 60, "color": Color(0.66, 0.62, 0.55), "text": "The old law of the hill keeps of Kalaja. Teaches storied fittings from red iron."},
	"book_engine": {"name": "The Engine Book", "kind": "book", "stack": 1, "value": 60, "color": Color(0.6, 0.45, 0.2), "text": "Diagrams of Cogwright's wheels. Teaches fine fittings from scrap and salt crystal."},
	# The Lamp-Horse (0.45, WHorse): Wendel Brand's ledger and engine block from his shed on the salt flats, and the
	# five parts made from the ledger at a workbench. The frame is set down from the pack; the rest are fitted to it
	"book_ironhorse": {"name": "The Ledger of the Iron Horse", "kind": "book", "stack": 1, "value": 90, "color": Color(0.62, 0.4, 0.24), "text": "Wendel Brand's ledger, salt in its spine. \"Ottilie says an engine needs a stoker. Mine needs a fool to hold on. I am the fool. Day nine: the wheel holds.\" Teaches the five parts of the Lamp-Horse, made at a workbench."},
	"wendel_block": {"name": "Wendel's Engine Block", "kind": "quest", "stack": 1, "value": 60, "color": Color(0.24, 0.23, 0.22), "text": "A finned iron block from before the fall, bored for one great piston. Wendel found a crate of them before the fall; nobody could make another. The heart of the Lamp-Horse's engine."},
	"horse_frame": {"name": "Lamp-Horse Frame", "kind": "horse", "stack": 1, "value": 40, "color": Color(0.48, 0.22, 0.14), "text": "Red iron tubes, forks and bars. Set it down on open ground and fit the other parts to it."},
	"horse_wheel": {"name": "Lamp-Horse Wheel", "kind": "horse", "stack": 2, "value": 18, "color": Color(0.36, 0.24, 0.16), "text": "A heartwood rim on iron spokes, tyred in hide. It takes two. The hide wears through in some six hours of riding: re-tyre it where it stands."},
	"horse_tank": {"name": "Lamp-Horse Tank", "kind": "horse", "stack": 1, "value": 20, "color": Color(0.2, 0.19, 0.18), "text": "Scrap iron sheet sealed with tar. Holds three flasks of lamp oil."},
	"horse_engine": {"name": "Lamp-Horse Engine", "kind": "horse", "stack": 1, "value": 90, "color": Color(0.78, 0.6, 0.3), "text": "Wendel's block with clockwork in it, primed with lamp oil. Loud."},
	"horse_seat": {"name": "Lamp-Horse Seat and Bags", "kind": "horse", "stack": 1, "value": 16, "color": Color(0.42, 0.3, 0.2), "text": "A hide saddle and two cloth-lined bags. The last part."},
	# The Rag-Bag (WAirship): the Wrights' Lift-Book, which Gaffer Brine gives once a near isle is finished, and the
	# five parts made from it at a workbench. The hull is set down from the pack; the rest are fitted to it
	"book_lift": {"name": "The Wrights' Lift-Book", "kind": "book", "stack": 1, "value": 80, "color": Color(0.5, 0.5, 0.46), "text": "Drawings the Wrights made for Castellan Dren, salt-stained from an olive dome. \"Dren asks how high it goes. High enough to see what is coming. He did not like that answer.\" Teaches the five parts of the Rag-Bag, made at a workbench."},
	"ragbag_hull": {"name": "Rag-Bag Hull", "kind": "ragbag", "stack": 1, "value": 30, "color": Color(0.3, 0.22, 0.16), "text": "A short boat's hull, with rings for ropes. Set it down on open ground or at the shore and fit the other parts to it."},
	"ragbag_bag": {"name": "Rag-Bag Bag", "kind": "ragbag", "stack": 1, "value": 40, "color": Color(0.47, 0.47, 0.45), "text": "Old grey sailcloth sewn into a bag, patched with hide, its seams tarred. Folded, it fills a pack."},
	"ragbag_rigging": {"name": "Rag-Bag Rigging", "kind": "ragbag", "stack": 1, "value": 16, "color": Color(0.52, 0.45, 0.33), "text": "Rope, a net for the bag's crown and iron rings. Hangs the hull under the bag."},
	"ragbag_burner": {"name": "Rag-Bag Burner", "kind": "ragbag", "stack": 1, "value": 45, "color": Color(0.28, 0.27, 0.26), "text": "A scrap-iron firepot and a little tank, with clockwork to feed it. Burns lamp oil, and roars."},
	"ragbag_screw": {"name": "Rag-Bag Ballast and Propeller", "kind": "ragbag", "stack": 1, "value": 24, "color": Color(0.36, 0.24, 0.16), "text": "Sandbags, a rudder board and a hand-cranked propeller. The last part."},
	"hakon_letter": {"name": "Hakon's Letter", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.85, 0.86, 0.9), "text": "Folded small, from the coat of Hakon the Cold. On the outside: Thora, at Hearthholm. It was never sent."},
	"nur_skin": {"name": "Nur's Water-skin", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.7, 0.55, 0.35), "text": "A runner's skin, full and heavy. Not with water: with the Sun Bowl's oil."},
	"arslan_kit": {"name": "A Cat's Kit", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.8, 0.7, 0.55), "text": "In a basket, asleep. Its mother was Arslan White-Lamp's cat. Bair kept it."},
	"arslan_saddle": {"name": "Arslan's Saddle", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.5, 0.4, 0.3), "text": "A rider's saddle with a cold lamp still hanging from it."},
	"ambrin_page": {"name": "Ambrin's Page", "kind": "book", "stack": 1, "value": 0, "color": Color(0.9, 0.88, 0.8), "text": "Lookout, masthead. The Star clear in the north at the first watch. At the second, gone. I called it down and nobody believed me. I have looked for it every night since. Tonight it is there, where it should always have been. I can stop looking now."},
	"page_1": {"name": "The Tenth Page, I. The Blank", "kind": "book", "stack": 1, "value": 0, "color": Color(0.88, 0.85, 0.76), "text": "Nine pages he filled, and the tenth he left white. The High Cleric of the Oath said: a man does not carry a blank page four hundred leagues by accident. The High Cleric of Stillness said: perhaps he does. We did not listen to her."},
	"page_2": {"name": "The Tenth Page, II. The Reasoning", "kind": "book", "stack": 1, "value": 0, "color": Color(0.88, 0.85, 0.76), "text": "We reasoned that Speeb has ten faces and showed Brelm nine. We reasoned that the tenth was withheld because Brelm was one man, and we were many. I wrote this reasoning down. I am ashamed of how good it sounded."},
	"page_3": {"name": "The Tenth Page, III. The Ferry", "kind": "book", "stack": 1, "value": 0, "color": Color(0.88, 0.85, 0.76), "text": "Under Gallowmere there is a lake that has never had light on it. A ferryman took us across. He would not take coin. He said: pay me by coming back. Five of us got into the boat."},
	"page_4": {"name": "The Tenth Page, IV. The Hall", "kind": "book", "stack": 1, "value": 0, "color": Color(0.88, 0.85, 0.76), "text": "There is a hall on the far shore, cut by no hand. There are no images on its walls. We lit a lamp. The light did not reach the walls."},
	"page_5": {"name": "The Tenth Page, V. The Asking", "kind": "book", "stack": 1, "value": 0, "color": Color(0.88, 0.85, 0.76), "text": "Something asked us a question. It did not use a voice. It asked: are you not tired of being looked at? The High Cleric of Restraint wept. He had fasted for thirty years. He said yes."},
	"page_6": {"name": "The Tenth Page, VI. The Writing", "kind": "book", "stack": 1, "value": 0, "color": Color(0.88, 0.85, 0.76), "text": "They sat down to write the tenth page. Each wrote what he most wished Speeb had never seen him do. When the page was full it was white again. They kept writing. I ran. I am the only one who paid the ferryman."},
	"page_7": {"name": "The Tenth Page, VII", "kind": "book", "stack": 1, "value": 0, "color": Color(0.88, 0.85, 0.76), "text": "Blank, but for one line at the foot, in a different hand: It asked us not to look at it, and we were so tired of looking."},
	"ferry_log": {"name": "Ferryman's Log", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.5, 0.4, 0.3), "text": "Salt-stained pages. Crossings, names and fares, in a careful hand."},
	"chapel_bell": {"name": "Chapel Bell", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.7, 0.55, 0.3), "text": "A small bronze bell, green with the fen. It still rings true."},
	"vault_engines": {"name": "Crated Engine Blocks", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.33, 0.32, 0.3), "text": "Three iron engine blocks in a crate, cast in the Engine Vault for engines nobody built. Heavy: they go by road and sea."},
	"engine_key": {"name": "Engine Key", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.55, 0.5, 0.45), "text": "A heavy iron key with too many teeth. Something on Cogwright was locked with it."},
	"olive_cask": {"name": "Cask of Olives", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.45, 0.5, 0.3), "text": "Sealed with pitch. Orla has not tasted one since she was a girl."},
	"keep_roll": {"name": "Muster Roll", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.75, 0.7, 0.55), "text": "The names of the keep's garrison, every one marked present, every day for sixty years."},
	"sea_iron": {"name": "Sea Iron", "kind": "quest", "stack": 3, "value": 0, "color": Color(0.4, 0.4, 0.42), "text": "Good iron from a wreck, rusted only on the skin."},
	"saga_rubbing": {"name": "Stone Rubbing", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.3, 0.3, 0.32), "text": "Charcoal on cloth: the names cut into one of the Saga Stones."},
	"fen_moss": {"name": "Fen Moss", "kind": "quest", "stack": 3, "value": 0, "color": Color(0.35, 0.45, 0.3), "text": "Grey-green and damp. Tamsin says it closes a wound that will not close."},
	"lamp_lens": {"name": "Lamp Lens", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.85, 0.9, 0.95), "text": "A thick glass lens from the Old Keep's lamp room. Not one scratch on it."},
	"coal_chart": {"name": "Coal Chart", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.25, 0.22, 0.2), "text": "A chart of the sea, with Cogwright marked in black and the words: coal here."},
	"order_seal": {"name": "Seal of the Inward Vault", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.6, 0.6, 0.65), "text": "Cold to the touch. It was pressed from the inside of a door."},
	# The far lands' tales (0.33)
	"law_staff": {"name": "Law-Staff", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.45, 0.38, 0.3), "text": "Ash wood, cut with the laws of the Frostmark in tiny runes. The ravens kept it."},
	"oath_ring": {"name": "Oath-Ring", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.75, 0.75, 0.8), "text": "A heavy silver arm-ring. Oaths were sworn on it at the Thing-field. Cold through a glove."},
	"stored_light": {"name": "Jar of Stored Light", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.95, 0.92, 0.7), "text": "A glass jar, warm to hold. Cover it and it glows."},
	"teacher_loupe": {"name": "Old Loupe", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.7, 0.78, 0.85), "text": "A lens-cutter's loupe in a brass ring. Not a scratch on the glass."},
	"pay_roll": {"name": "Dren's Pay Roll", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.7, 0.68, 0.6), "text": "Names of the dome-builders, and what each was owed. The last pay never went out."},
	"eel_grease": {"name": "Eel-Grease", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.3, 0.27, 0.2), "text": "A pot of grease rendered from marsh eels. It stinks. Tamsin wants it."},
	"layers_book": {"name": "Gun-Layer's Book", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.4, 0.42, 0.35), "text": "Every shell in the trench, row by row, ticked sound or crossed a dud."},
	"caravan_bell": {"name": "Caravan Bell", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.75, 0.55, 0.3), "text": "A drover's bell with a red mark on it. The lead beast wore it."},
	"cistern_seal": {"name": "Cistern Seal", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.6, 0.45, 0.3), "text": "A clay seal, pressed with a keeper's mark. It closed a cistern when it ran dry."},
	"rider_bag": {"name": "Rider's Saddle-Bag", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.5, 0.4, 0.28), "text": "Felt and horn, worn thin by a long ride. A rag is tied to the strap."},
	# The Order's day-books, wanted on the beacon road: one in each keep on the edges of the hard lands
	"salt_daybook": {"name": "Day-Book of the Salt Keep", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.85, 0.82, 0.74), "text": "The Salt Keep's day-book. A line for every night the fire burned, in a dozen hands. Ione wants it."},
	"marsh_daybook": {"name": "Day-Book of the Marsh Keep", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.32, 0.3, 0.24), "text": "The Marsh Keep's day-book, its edges black with tar. A line for every night the fire burned. Ione wants it."},
	"basalt_daybook": {"name": "Day-Book of the Basalt Keep", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.22, 0.22, 0.25), "text": "The Basalt Keep's day-book, bound in black leather. A line for every night the fire burned. Ione wants it."},
	"post_bell": {"name": "Post Bell", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.7, 0.6, 0.4), "text": "A bell from Hornring's bell posts. It rang once on the way out of the mound."},
	# The far lands' own small finds, in their ruins (LOOT "far_<land>"): sold well, and asked for in their towns
	"walrus_ivory": {"name": "Walrus Ivory", "kind": "trinket", "stack": 10, "value": 40, "color": Color(0.92, 0.9, 0.82), "text": "A tusk from the north sea, carved with a running line of ships. From the Frostmark."},
	"arm_ring": {"name": "Silver Arm-Ring", "kind": "trinket", "stack": 10, "value": 55, "color": Color(0.8, 0.82, 0.86), "text": "A chief gave these to the ones who kept faith. Twisted silver, heavy. From the Frostmark."},
	"sun_disc": {"name": "Sun Disc", "kind": "trinket", "stack": 10, "value": 45, "color": Color(0.95, 0.72, 0.3), "text": "A bronze disc polished to throw the sun. The caravans signalled with them. From the Sunward Reach."},
	"glass_beads": {"name": "Desert Glass Beads", "kind": "trinket", "stack": 20, "value": 30, "color": Color(0.9, 0.6, 0.3), "text": "Beads of sun-fused sand on a string. Every bead is a different colour. From the Sunward Reach."},
	"felt_charm": {"name": "Felt Horse Charm", "kind": "trinket", "stack": 10, "value": 30, "color": Color(0.7, 0.45, 0.3), "text": "A little red felt horse, sewn for a child's saddle so the rider comes home. From the Pale Steppe."},
	"gold_plaque": {"name": "Small Gold Plaque", "kind": "trinket", "stack": 10, "value": 55, "color": Color(0.95, 0.78, 0.3), "text": "A curled beast in beaten gold, the size of a thumb. From the Pale Steppe."},
	"clear_stone": {"name": "Clear Stone", "kind": "trinket", "stack": 10, "value": 50, "color": Color(0.8, 0.9, 1.0), "text": "A stored seeing: hold it to the light and a room long gone shows inside. From Quietglass."},
	"sleeper_token": {"name": "Sleeper's Token", "kind": "trinket", "stack": 10, "value": 35, "color": Color(0.7, 0.78, 0.85), "text": "A glass tag with a name and a date to be woken. The date is long past. From Quietglass."},
	"dome_tag": {"name": "Shelter Tag", "kind": "trinket", "stack": 10, "value": 35, "color": Color(0.6, 0.6, 0.56), "text": "A stamped tin tag: a name, a dome number, and Dren's mark. From the Thousand Domes."},
	"gunner_cards": {"name": "Gunner's Cards", "kind": "trinket", "stack": 10, "value": 30, "color": Color(0.75, 0.7, 0.6), "text": "A deck soft as cloth from use. The queen of lamps is missing. From the Thousand Domes."},
	# The far beasts' pelts: warm, light, and wanted in the far towns
	"white_pelt": {"name": "White Pelt", "kind": "material", "stack": 20, "value": 18, "color": Color(0.94, 0.95, 0.97), "text": "Thick white fur from the Frostmark. Warm enough to sleep in the snow. Cuts into cloth, or sells well in the far towns."},
	"dune_pelt": {"name": "Dune Cat Pelt", "kind": "material", "stack": 20, "value": 18, "color": Color(0.82, 0.64, 0.42), "text": "A sand-coloured pelt from the Sunward Reach. It keeps the sun off as well as the cold. Cuts into cloth, or sells well in the far towns."},
	"pale_pelt": {"name": "Pale Pelt", "kind": "material", "stack": 20, "value": 18, "color": Color(0.88, 0.91, 0.94), "text": "Fur from Quietglass, white with a sheen like frosted glass. The lens-seekers sew it into hoods. Cuts into cloth, or sells well in the far towns."},
	"crab_shell": {"name": "Grey Crab Shell", "kind": "material", "stack": 30, "value": 10, "color": Color(0.5, 0.54, 0.52), "text": "A grey crab's back from the Thousand Domes' shore. The salvagers grind it to a grit for mending steel. One grinds down to three scrap, or sell them to the Domes."},
	"wolf_pelt": {"name": "Steppe Wolf Pelt", "kind": "material", "stack": 20, "value": 18, "color": Color(0.5, 0.48, 0.44), "text": "Grey wolf fur from the Pale Steppe. The riders line their coats with it. Cuts into cloth, or sells well in the far towns."},
	# The rare places' finds: one each, kept or sold very well (see WRares)
	"rare_sunstone": {"name": "The Helmsman's Sun-Stone", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.85, 0.92, 1.0), "text": "A clear stone that finds the sun through cloud. The helmsman of the longship in the ice held it to the sky. A rare find: kept, or sold very well."},
	"rare_lawstick": {"name": "The Law-Speaker's Tally", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.6, 0.5, 0.38), "text": "A long stick notched for every law of the Thing, read out once a year. The last notch is for the fires. A rare find: kept, or sold very well."},
	"rare_mirror": {"name": "The First Caravan's Mirror", "kind": "trinket", "stack": 1, "value": 220, "color": Color(1.0, 0.8, 0.4), "text": "A sunglass mirror in a bronze ring. It answered the Hanging Town's mirror-fire before there was a town. A rare find: kept, or sold very well."},
	"rare_barge_seal": {"name": "The Barge-Master's Seal", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.7, 0.55, 0.38), "text": "A clay seal with a fish on it, from the last barge on the river that dried. A rare find: kept, or sold very well."},
	"rare_torc": {"name": "The Horse-King's Torc", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.95, 0.75, 0.25), "text": "A neck-ring of twisted gold ending in two horse heads. The king who wore it is still under the cairn. A rare find: kept, or sold very well."},
	"rare_herd_bell": {"name": "The Herd-Mother's Bell", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.75, 0.65, 0.45), "text": "A bronze bell worn by the lead mare of the first herd. The stone horses turned when it rang. A rare find: kept, or sold very well."},
	"rare_glass_rose": {"name": "A Glass Rose", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.8, 0.9, 1.0), "text": "A rose blown from lens glass, with a little stored light in its heart. The gardener kept it for the day the sleepers wake. A rare find: kept, or sold very well."},
	"rare_last_order": {"name": "The Last Order", "kind": "trinket", "stack": 1, "value": 220, "color": Color(0.62, 0.6, 0.55), "text": "Dren's last order to the domes, sealed. On the outside: open when the light at sea is lit. Sigrun at Hearthholm wants it read before the ninth fire. A rare find: kept, or sold very well."},
	# The home lands' rare finds, the stations of the Round: each, carried, of small lasting use (see WRares.HOME_WARDS)
	"home_hook": {"name": "The Lamplighter's Hook", "kind": "trinket", "stack": 1, "value": 160, "color": Color(0.55, 0.5, 0.42), "text": "A long iron hook for reaching lamps on high posts, worn bright at the grip. Carried, every place you come to for the first time teaches you half as much again. A find of the Round."},
	"home_veil": {"name": "The Innkeeper's Veil", "kind": "trinket", "stack": 1, "value": 160, "color": Color(0.9, 0.82, 0.65), "text": "Fine gauze the innkeeper of the Sunk Caravanserai gave to pilgrims at the gate. Carried, it keeps the heat of the dunes off you, as a Dust Veil does. A find of the Round."},
	"home_linen": {"name": "The Sleepers' Linen", "kind": "trinket", "stack": 1, "value": 160, "color": Color(0.85, 0.85, 0.78), "text": "A sleeper's face-cloth from the Sleepers' Oak, folded small. Carried, the forest's spores do not take you, as with a Spore Mask. A find of the Round."},
	"home_glass": {"name": "The Overseer's Smoked Glass", "kind": "trinket", "stack": 1, "value": 160, "color": Color(0.3, 0.3, 0.32), "text": "Two discs of smoked glass on a cord. The White Choir's overseer watched the pans through them. Carried, the salt's glare does not burn you, as with goggles. A find of the Round."},
	"home_pattens": {"name": "The Door-Keeper's Pattens", "kind": "trinket", "stack": 1, "value": 160, "color": Color(0.45, 0.35, 0.25), "text": "Wooden overshoes on iron rings, from the Causeway of Doors. Carried, the tar does not hold your feet, as with tar boots. A find of the Round."},
	"home_apron": {"name": "The Forge-Mother's Apron", "kind": "trinket", "stack": 1, "value": 160, "color": Color(0.4, 0.3, 0.25), "text": "A leather apron scorched black, from the Glass Forge. Carried, the stone's heat does not burn you, as with an ember cloak. A find of the Round."},
	# The Round-Walker's tale (WWayfarer)
	"round_bead": {"name": "The Dunes Bead", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.85, 0.7, 0.4), "text": "A sand-coloured bead from the Sunk Caravanserai's strongbox, with the Round's ring cut in it. Hob's string is missing one."},
	"round_string": {"name": "Hob's String of Beads", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.6, 0.5, 0.4), "text": "Six beads on a cord, one from each station of the Round. Hob's wife walked it with them. They are to hang at the last station."},
}

## What may be made, and from what. "bench" recipes need a workbench close by, "fire" ones a lit cooking
## station, "furnace" ones a furnace, where they take "hours" of the world's time a piece (WUI._draw_furnace).
const RECIPES := [
	{"id": "charcoal", "n": 2, "cost": {"wood": 3}, "bench": false, "furnace": true, "hours": 1.0},
	{"id": "red_iron", "n": 1, "cost": {"red_ore": 1, "charcoal": 1}, "bench": false, "furnace": true, "hours": 0.5},
	{"id": "ice_iron", "n": 1, "cost": {"ice_ore": 1, "charcoal": 2}, "bench": false, "furnace": true, "hours": 0.75},
	{"id": "bar_iron", "n": 2, "cost": {"scrap": 3, "charcoal": 1}, "bench": false, "furnace": true, "hours": 0.5},
	{"id": "bandage", "n": 1, "cost": {"cloth": 2}, "bench": false},
	{"id": "tourniquet", "n": 1, "cost": {"cloth": 1, "wood": 1}, "bench": false},
	{"id": "splint", "n": 1, "cost": {"wood": 2, "cloth": 1}, "bench": false},
	{"id": "wax_patch", "n": 1, "cost": {"cloth": 1, "oil": 1}, "bench": false},
	{"id": "first_aid_kit", "n": 1, "cost": {"hide": 2, "cloth": 2, "scrap": 2}, "bench": false},
	{"id": "tempered", "n": 1, "cost": {"bar_iron": 2, "red_iron": 1, "charcoal": 1}, "bench": false, "furnace": true, "hours": 1.0, "trade": "smith"},
	{"id": "clockwork", "n": 1, "cost": {"scrap": 3, "oil": 1, "salt_crystal": 1}, "bench": true, "trade": "tinker"},
	{"id": "feast", "n": 1, "cost": {"raw_meat": 2, "tuber": 2, "herb": 2, "salt": 3}, "bench": false, "fire": true, "trade": "cook"},
	{"id": "elixir", "n": 1, "cost": {"herb": 2, "salt_crystal": 1, "heartwood": 1}, "bench": false, "fire": true, "trade": "alchemist"},
	{"id": "salve", "n": 1, "cost": {"cloth": 1, "herb": 3}, "bench": false},
	{"id": "salts", "n": 1, "cost": {"salt": 3, "herb": 2}, "bench": false},
	{"id": "meat", "n": 2, "cost": {"bone": 2, "salt": 4}, "bench": false},
	{"id": "shells", "n": 6, "cost": {"scrap": 1, "salt": 3}, "bench": false},
	{"id": "shells", "n": 24, "cost": {"scrap": 3, "salt": 8}, "bench": true},
	{"id": "rounds", "n": 15, "cost": {"scrap": 1, "salt": 3}, "bench": false},
	{"id": "rounds", "n": 60, "cost": {"scrap": 3, "salt": 8}, "bench": true},
	{"id": "rifle", "n": 80, "cost": {"scrap": 4, "salt": 10}, "bench": true},
	{"id": "rockets", "n": 2, "cost": {"scrap": 6, "oil": 2, "salt": 10}, "bench": true},
	{"id": "rockets_og", "n": 2, "cost": {"scrap": 9, "oil": 2, "salt": 12}, "bench": true, "fires": 4},
	{"id": "rockets_tbg", "n": 1, "cost": {"scrap": 5, "oil": 3, "tar": 2, "salt_crystal": 2}, "bench": true, "fires": 5},
	{"id": "frag", "n": 1, "cost": {"scrap": 3, "salt": 6}, "bench": true},
	{"id": "incendiary", "n": 1, "cost": {"oil": 1, "cloth": 1, "scrap": 1}, "bench": false},
	{"id": "fuel", "n": 60, "cost": {"oil": 1, "tar": 1}, "bench": true},
	{"id": "belt", "n": 100, "cost": {"rifle": 100, "bar_iron": 2, "fittings_fine": 1}, "bench": true, "fires": 4},
	{"id": "pick", "n": 1, "cost": {"wood": 4, "bar_iron": 2}, "bench": true},
	{"id": "hatchet", "n": 1, "cost": {"wood": 3, "bar_iron": 2}, "bench": true},
	{"id": "mallet", "n": 1, "cost": {"wood": 3, "bar_iron": 1}, "bench": true},
	{"id": "prybar", "n": 1, "cost": {"bar_iron": 4}, "bench": true},
	{"id": "ash_radio", "n": 1, "cost": {"scrap": 6, "fittings_fine": 1, "oil": 1}, "bench": true},
	{"id": "roast", "n": 1, "cost": {"raw_meat": 1}, "bench": false, "fire": true},
	{"id": "stew", "n": 1, "cost": {"tuber": 2, "raw_meat": 1, "salt": 1}, "bench": false, "fire": true},
	{"id": "tea", "n": 2, "cost": {"herb": 2}, "bench": false, "fire": true},
	{"id": "broth", "n": 1, "cost": {"bone": 3, "salt": 1, "tuber": 1}, "bench": false, "fire": true},
	{"id": "pie", "n": 1, "cost": {"raw_meat": 2, "tuber": 2, "salt": 2, "herb": 1}, "bench": false, "fire": true},
	{"id": "stew", "n": 1, "cost": {"tuber": 2, "meat": 1}, "bench": false, "fire": true},
	{"id": "meat", "n": 3, "cost": {"raw_meat": 2, "salt": 3}, "bench": false},
	{"id": "cloth", "n": 3, "cost": {"hide": 2}, "bench": false},
	{"id": "cloth", "n": 9, "cost": {"white_pelt": 1}, "bench": false},
	{"id": "cloth", "n": 9, "cost": {"dune_pelt": 1}, "bench": false},
	{"id": "cloth", "n": 9, "cost": {"wolf_pelt": 1}, "bench": false},
	{"id": "cloth", "n": 9, "cost": {"pale_pelt": 1}, "bench": false},
	{"id": "scrap", "n": 3, "cost": {"crab_shell": 1}, "bench": false},
	{"id": "meat", "n": 1, "cost": {"tuber": 2}, "bench": false, "fire": true},
	{"id": "torchwood", "n": 3, "cost": {"wood": 2, "oil": 1}, "bench": false},
	{"id": "tuber_seed", "n": 2, "cost": {"tuber": 2}, "bench": false},
	{"id": "ash_leaf_seed", "n": 2, "cost": {"ash_leaf": 2}, "bench": false},
	{"id": "cigarettes", "n": 4, "cost": {"ash_leaf": 2, "papers": 2}, "bench": true},
	{"id": "cigarettes", "n": 3, "cost": {"ash_leaf": 2, "cloth": 1}, "bench": true},
	{"id": "cig_salt", "n": 4, "cost": {"salt_leaf": 2, "papers": 2}, "bench": true},
	{"id": "cig_ember", "n": 4, "cost": {"ember_leaf": 2, "papers": 2}, "bench": true},
	{"id": "cig_fine", "n": 4, "cost": {"cured_leaf": 2, "papers": 2}, "bench": true},
	{"id": "cig_rust", "n": 4, "cost": {"rust_leaf": 2, "papers": 2}, "bench": true},
	{"id": "cig_hollow", "n": 4, "cost": {"hollow_leaf": 2, "papers": 2}, "bench": true},
	{"id": "cig_basalt", "n": 4, "cost": {"basalt_leaf": 2, "papers": 2}, "bench": true},
	{"id": "cig_tar", "n": 4, "cost": {"tar_leaf": 2, "papers": 2}, "bench": true},
	{"id": "cig_house", "n": 4, "cost": {"blend_leaf": 2, "papers": 2}, "bench": true},
	{"id": "rust_leaf_seed", "n": 2, "cost": {"rust_leaf": 2}, "bench": false},
	{"id": "hollow_leaf_seed", "n": 2, "cost": {"hollow_leaf": 2}, "bench": false},
	{"id": "basalt_leaf_seed", "n": 2, "cost": {"basalt_leaf": 2}, "bench": false},
	{"id": "tar_leaf_seed", "n": 2, "cost": {"tar_leaf": 2}, "bench": false},
	{"id": "salt_leaf_seed", "n": 2, "cost": {"salt_leaf": 2}, "bench": false},
	{"id": "matches", "n": 10, "cost": {"wood": 1, "salt": 1}, "bench": false},
	{"id": "lighter", "n": 1, "cost": {"scrap": 3, "oil": 1}, "bench": true},
	{"id": "lighter_bone", "n": 1, "cost": {"bone": 3, "oil": 1, "scrap": 1}, "bench": true},
	{"id": "cig_case", "n": 1, "cost": {"scrap": 2, "cloth": 1}, "bench": true},
	{"id": "fried_egg", "n": 1, "cost": {"egg": 2}, "bench": false, "fire": true},
	{"id": "egg_pie", "n": 1, "cost": {"egg": 2, "tuber": 1, "salt": 1}, "bench": false, "fire": true},
	# Cooking by hand (0.51): what only a grill or an oven cooks ("at"), and a pan dish for any kitchen (WKitchen)
	{"id": "skewers", "n": 2, "cost": {"raw_meat": 1, "tuber": 2, "herb": 1}, "bench": false, "fire": true, "at": ["grill"]},
	{"id": "bread", "n": 2, "cost": {"grain": 4, "salt": 1}, "bench": false, "fire": true, "at": ["oven"]},
	{"id": "oven_roast", "n": 1, "cost": {"raw_meat": 2, "tuber": 2, "herb": 1, "salt": 1}, "bench": false, "fire": true, "at": ["oven", "far_hearth"]},
	{"id": "hash", "n": 1, "cost": {"tuber": 2, "egg": 1, "salt": 1}, "bench": false, "fire": true},
	{"id": "salve", "n": 3, "cost": {"herb": 4, "cloth": 1}, "bench": false, "needs": "book_herbal"},
	{"id": "fittings_rare", "n": 1, "cost": {"fittings_fine": 3, "scrap": 4, "clockwork": 1}, "bench": true, "needs": "book_gunwright"},
	{"id": "meat", "n": 5, "cost": {"raw_meat": 3, "salt": 4}, "bench": false, "needs": "book_salter"},
	{"id": "torchwood", "n": 6, "cost": {"wood": 4, "oil": 1}, "bench": false, "needs": "book_lamp"},
	{"id": "rockets", "n": 3, "cost": {"scrap": 4, "obsidian": 2, "oil": 1}, "bench": true, "needs": "book_saga"},
	{"id": "salve", "n": 5, "cost": {"herb": 3, "tar": 1, "cloth": 1}, "bench": false, "needs": "book_hymnal"},
	{"id": "fittings_storied", "n": 1, "cost": {"fittings_rare": 2, "red_iron": 6, "clockwork": 2}, "bench": true, "needs": "book_kanun"},
	{"id": "fittings_fine", "n": 2, "cost": {"scrap": 8, "salt_crystal": 2}, "bench": true, "needs": "book_engine"},
	{"id": "raft", "n": 1, "cost": {"wood": 16, "cloth": 4}, "bench": true},
	{"id": "horse_frame", "n": 1, "cost": {"red_iron": 8, "scrap": 10}, "bench": true, "needs": "book_ironhorse"},
	{"id": "horse_wheel", "n": 1, "cost": {"heartwood": 4, "scrap": 4, "hide": 3}, "bench": true, "needs": "book_ironhorse"},
	{"id": "horse_tank", "n": 1, "cost": {"scrap": 6, "tar": 2}, "bench": true, "needs": "book_ironhorse"},
	{"id": "horse_engine", "n": 1, "cost": {"wendel_block": 1, "clockwork": 3, "oil": 2}, "bench": true, "needs": "book_ironhorse"},
	{"id": "horse_seat", "n": 1, "cost": {"hide": 4, "cloth": 4}, "bench": true, "needs": "book_ironhorse"},
	{"id": "ragbag_hull", "n": 1, "cost": {"wood": 14, "heartwood": 2, "cloth": 2}, "bench": true, "needs": "book_lift"},
	{"id": "ragbag_bag", "n": 1, "cost": {"cloth": 10, "hide": 3, "tar": 2}, "bench": true, "needs": "book_lift"},
	{"id": "ragbag_rigging", "n": 1, "cost": {"cloth": 4, "scrap": 4}, "bench": true, "needs": "book_lift"},
	{"id": "ragbag_burner", "n": 1, "cost": {"scrap": 6, "clockwork": 1, "oil": 1}, "bench": true, "needs": "book_lift"},
	{"id": "ragbag_screw", "n": 1, "cost": {"wood": 4, "clockwork": 1, "scrap": 2}, "bench": true, "needs": "book_lift"},
	# Boat building (0.53): the books teach a keel; the rest of the boat is built on the shore (WBoat.STAGES)
	{"id": "sloop_keel", "n": 1, "cost": {"wood": 8, "heartwood": 4}, "bench": true, "needs": "book_ship"},
	{"id": "longboat_keel", "n": 1, "cost": {"wood": 12, "heartwood": 6}, "bench": true, "needs": "book_longboat"},
	{"id": "beacon_oil", "n": 1, "cost": {"oil": 2, "salt": 10, "herb": 4}, "bench": true, "needs": "oilcraft"},
	{"id": "deep_oil", "n": 1, "cost": {"oil": 2, "bell_ichor": 1}, "bench": true, "needs": "oilcraft"},
]

## The pieces of a shelter. Size and cost; hp is how long it holds against the night.
## The pieces a camp is built from. Size and cost; hp is how long it holds against the night.
const PIECES := {
	"floor": {"name": "Floor", "group": "Frame", "cost": {"wood": 4}, "hp": 400.0, "text": "Level ground to build on."},
	"wall": {"name": "Timber Wall", "group": "Frame", "cost": {"wood": 6}, "hp": 350.0, "text": "Stands on a floor's edge."},
	"window": {"name": "Window Wall", "group": "Frame", "cost": {"wood": 6}, "hp": 300.0, "text": "A wall you can see and shoot through."},
	"stonewall": {"name": "Stone Wall", "group": "Frame", "cost": {"stone": 14, "wood": 2}, "hp": 900.0, "text": "Slow to build. Slow to fall."},
	"doorway": {"name": "Doorway", "group": "Frame", "cost": {"wood": 5}, "hp": 300.0, "text": "A wall with a gap. Hang a door in it."},
	"door": {"name": "Door", "group": "Frame", "cost": {"wood": 4, "scrap": 1}, "hp": 300.0, "text": "Set into a doorway."},
	"roof": {"name": "Roof", "group": "Frame", "cost": {"wood": 4}, "hp": 300.0, "text": "Sits atop the walls."},
	"stairs": {"name": "Stairs", "group": "Frame", "cost": {"wood": 6}, "hp": 300.0, "text": "Up to a roof or a second floor."},
	"campfire": {"name": "Campfire", "group": "Camp", "cost": {"wood": 3, "stone": 3}, "hp": 200.0, "text": "Makes a camp. Lit or not, no enemies rise within 40 paces of it, nor near anything you build. With a roof over it and walls about it, a snug camp: the night stays off 40 paces about it, and you sleep sound. Sleep here."},
	"cookpot": {"name": "Cooking Station", "group": "Camp", "cost": {"wood": 4, "stone": 4, "scrap": 2}, "hp": 160.0, "text": "Cook raw food here, by hand: a pot, a spit and a pan over an open fire. It stews to Fine; it roasts and fries only to Good, and bakes in the coals only to Plain."},
	"grill": {"name": "Grill", "group": "Camp", "cost": {"stone": 6, "bar_iron": 2, "scrap": 2}, "hp": 200.0, "text": "An iron grate over a bed of coals, quick to heat. Only a grill roasts meat to Fine, and only a grill makes skewers. Burns wood."},
	"oven": {"name": "Bake Oven", "group": "Camp", "cost": {"stone": 14, "wood": 4, "bar_iron": 1}, "hp": 340.0, "text": "A domed oven of stone. It heats slowly and holds its heat. Only an oven bakes bread and the slow oven roast, and bakes pies to Fine. Burns wood."},
	"torch": {"name": "Torch", "group": "Camp", "cost": {"torchwood": 1}, "hp": 80.0, "ward": 15.0, "text": "While lit, no enemies spawn within 15 paces."},
	"bedroll": {"name": "Bedroll", "group": "Camp", "cost": {"cloth": 3}, "hp": 120.0, "text": "Rest here. You wake here if you fall."},
	"chest": {"name": "Storage Chest", "group": "Camp", "cost": {"wood": 8}, "hp": 250.0, "text": "Sixteen places to keep things."},
	"coop": {"name": "Coop", "group": "Camp", "cost": {"wood": 8, "cloth": 2, "scrap": 2}, "hp": 160.0, "text": "A home for up to six birds, with a trough and a nest box. Let crated hens loose here."},
	"featherbed": {"name": "Feather Bedroll", "group": "Camp", "cost": {"feather": 6, "cloth": 3}, "hp": 120.0, "text": "A bedroll stuffed with feathers. Rest here: you wake rested a little longer. A night in it halves the time cracked ribs and the like have left."},
	"rack": {"name": "Curing Rack", "group": "Camp", "cost": {"wood": 6, "cloth": 2}, "hp": 120.0, "text": "Hang ash-leaf here a day and it cures, or two kinds of leaf together for a blend of your own. Rain slows it, unless it stands under a roof."},
	"planter": {"name": "Planter Box", "group": "Camp", "cost": {"wood": 4, "stone": 2, "bone": 2}, "hp": 150.0, "fires": 3, "text": "Plant seeds here. Come back in a day."},
	"bench": {"name": "Workbench", "group": "Camp", "cost": {"wood": 6, "scrap": 4}, "hp": 300.0, "text": "Make ammunition, tools, wear and relics. Clean guns and mend plate."},
	"armoury": {"name": "Armoury", "group": "Camp", "cost": {"wood": 10, "scrap": 8, "stone": 4}, "hp": 400.0,
		"text": "A bench with a vice and a rack of guns. Make guns, blades and gun parts here, and rework parts. It works as a workbench too. What it can make grows with each beacon lit."},
	"lamp": {"name": "Oil Lamp", "group": "Camp", "cost": {"scrap": 2, "oil": 1}, "hp": 150.0, "text": "A tall light."},
	"portal": {"name": "Waystone", "group": "Camp", "cost": {"stone": 12, "scrap": 6, "oil": 2}, "hp": 600.0, "fires": 4, "text": "Name it. Two waystones of one name lead to each other."},
	"trophy_hall": {"name": "Trophy Hall", "group": "Camp", "cost": {"stone": 16, "wood": 10, "scrap": 4, "cloth": 4}, "hp": 600.0, "text": "Hang up to three great ones' trophies, one of each. Each gives a third of its power to all at this base."},
	"watch_fire": {"name": "Watch-fire", "group": "Camp", "cost": {"stone": 20, "bar_iron": 4, "oil": 4, "salt_crystal": 1}, "hp": 1200.0, "ward": 60.0, "text": "A village's own small beacon: oil burning in an iron bowl on a stone column. It is not one of the nine, but no foe rises within 60 paces of it and the night does not come into its ground, as in a town's watch. A village needs one."},
	"sentry": {"name": "Clockwork Sentry", "group": "Defence", "cost": {"clockwork": 2, "bar_iron": 4, "scrap": 6}, "trade": "tinker", "hp": 260.0, "text": "A small wound-spring gun on an iron post. At night it fires at foes within 30 paces, on pistol rounds from the chests within 12 paces, and stops when they run out. It will not hold a raid alone, and a base takes two at most. A tinker builds it at the normal cost; anyone else pays three times over."},
	"long_table": {"name": "Long Table", "group": "Home", "cost": {"wood": 12, "cloth": 2, "bar_iron": 1}, "trade": "cook", "hp": 220.0, "text": "A table for the whole fellowship. Lay one cooked meal on it and everyone who sits down to it gets that meal, until it is cleared four hours on. A cook builds it at the normal cost; anyone else pays three times over."},
	"oil_trench": {"name": "Oil Trench", "group": "Defence", "cost": {"stone": 4, "oil": 2}, "hp": 150.0, "text": "A stone-lined ditch of lamp oil. Light it with a shot, a torch or a fire bottle and it burns for 30 seconds, burning whatever crosses. Filling it again takes 2 oil."},
	"well": {"name": "Well", "group": "Camp", "cost": {"stone": 16, "wood": 4, "scrap": 2}, "hp": 700.0, "text": "A stone well with a windlass and a bucket. Drink from it to get your breath back. Makes a place snug."},
	"smokehouse": {"name": "Smokehouse", "group": "Camp", "cost": {"wood": 10, "stone": 6, "cloth": 2}, "hp": 300.0, "text": "A small shed over a smouldering fire. Hang four raw meat here a day and they come down smoked: smoked meat keeps you fed half again as long as a roast. Its own roof keeps the rain off."},
	"shrine": {"name": "Trophy Shrine", "group": "Camp", "cost": {"stone": 10, "bone": 4, "scrap": 2}, "hp": 400.0, "text": "Lay a great one's trophy here once. After that, kneel to take its power for a while."},
	"spikes": {"name": "Spike Barricade", "group": "Defence", "cost": {"wood": 4}, "hp": 220.0, "text": "Hurts what walks into it."},
	"bed": {"name": "Bed", "group": "Home", "cost": {"wood": 6, "cloth": 4}, "hp": 160.0, "text": "Sleep here. You wake here if you fall. Snugger than a bedroll. A night in it halves the time cracked ribs and the like have left."},
	"table": {"name": "Table", "group": "Home", "cost": {"wood": 5}, "hp": 140.0, "text": "A home is more than walls. Makes a place snug."},
	"chair": {"name": "Chair", "group": "Home", "cost": {"wood": 3}, "hp": 100.0, "text": "To sit and be still. Makes a place snug."},
	"shelf": {"name": "Shelf", "group": "Home", "cost": {"wood": 8, "scrap": 1}, "hp": 200.0, "text": "Sixteen places to keep things, like a chest."},
	"stove": {"name": "Iron Stove", "group": "Home", "cost": {"bar_iron": 3, "stone": 4}, "hp": 260.0, "text": "Cook here on a steady heat: it stews and fries to Fine and bakes to Good, but has no spit. Burns wood and warms the room."},
	"rug": {"name": "Rug", "group": "Home", "cost": {"cloth": 4, "hide": 1}, "hp": 60.0, "text": "Soft underfoot. Makes a place snug."},
	"floorlamp": {"name": "Standing Lamp", "group": "Home", "cost": {"scrap": 2, "oil": 1, "cloth": 1}, "hp": 80.0, "text": "A warm light for indoors."},
	"tent": {"name": "Canvas Tent", "group": "Camp", "cost": {"cloth": 6, "wood": 4}, "hp": 180.0, "text": "Rest here. You wake here if you fall. Easy to carry the makings of."},
	"barrel": {"name": "Barrel", "group": "Camp", "cost": {"wood": 5, "scrap": 1}, "hp": 200.0, "text": "Sixteen places to keep things, like a chest."},
	"anvil": {"name": "Anvil", "group": "Camp", "cost": {"bar_iron": 5, "red_iron": 4, "stone": 4}, "hp": 500.0, "text": "Work here as at a workbench. Arms are Master-worked and Far-forged only at an anvil. Hard to break."},
	"furnace": {"name": "Furnace", "group": "Camp", "cost": {"stone": 12, "wood": 4}, "hp": 450.0, "text": "A stone furnace with a bellows. Burn deadwood down to charcoal here, and smelt ore with the charcoal: red ore into red iron, ice ore into ice iron, scrap into bar iron. The work takes time, and goes on while you are away."},
	"palisade": {"name": "Palisade", "group": "Defence", "cost": {"wood": 12}, "hp": 650.0, "text": "Sharpened logs on a floor's edge. Tougher than a wall."},
	# Later pieces (see WBuildTiers for when each opens)
	"brazier": {"name": "Iron Brazier", "group": "Camp", "cost": {"bar_iron": 2, "stone": 6, "oil": 1}, "hp": 260.0, "ward": 15.0, "text": "Coals in an iron basket. While it stands, no enemies spawn within 15 paces, and it never wants wood. A light for a snug place."},
	"post_box": {"name": "Post Box", "group": "Camp", "cost": {"wood": 6, "cloth": 4, "bar_iron": 1}, "hp": 220.0, "slots": 8, "text": "Leave goods in it and choose another camp. A Guild Post rider carries them there by day, for a little salt."},
	"post_crate": {"name": "Post-Crate", "group": "", "cost": {}, "hp": 200.0, "slots": 16, "text": "A Guild Post crate, set down by a rider. It folds away once it is emptied."},
	"strongbox": {"name": "Strongbox", "group": "Camp", "cost": {"wood": 10, "bar_iron": 2, "stone": 2}, "hp": 420.0, "slots": 20, "text": "Twenty places to keep things, iron-bound. Counts as a chest for the base's stores and settlers' goods."},
	"watchtower": {"name": "Watchtower", "group": "Defence", "cost": {"wood": 20, "stone": 6, "scrap": 2}, "hp": 700.0, "text": "A lookout on stilts. Foes within 60 paces of it show through walls to anyone near its foot."},
	"ledger_board": {"name": "Ledger Board", "group": "Home", "cost": {"wood": 4, "cloth": 2}, "hp": 120.0, "text": "A board with the day's tally pinned to it: what your settlers brought at dawn, what they were paid, what was mended, and what they still want."},
	"chart_table": {"name": "Cartography Table", "group": "Home", "cost": {"wood": 8, "cloth": 3}, "hp": 160.0, "text": "A broad table with the fellowship's chart spread on it. Ink in the ground you have walked, and copy onto your map all that the others have inked. Every table shows the same chart, so one who joins late reads at once what the rest have charted."},
	"cat_basket": {"name": "Cat Basket", "group": "Home", "cost": {"wood": 4, "cloth": 3, "hide": 1}, "hp": 100.0, "text": "A low basket lined with cloth. Send your cat to it: a cat at its basket mends from its hurts, gets its breath back twice as fast, and is over a fall in half the time."},
	"cat_wheel": {"name": "Cat Wheel", "group": "Home", "cost": {"wood": 12, "bar_iron": 2, "hide": 2}, "hp": 220.0, "text": "A great slatted wheel on a timber frame, for a cat to run in. Set your cat running in it: a fed cat runs until it is winded, rests, and runs again, and the running gives it a deeper breath for good, up to half again what it had. A hungry cat will only sit in it."},
	"keepsake_shelf": {"name": "Keepsake Shelf", "group": "Home", "cost": {"wood": 10, "stone": 4, "cloth": 2}, "hp": 260.0, "text": "Lay your named finds here, where the fellowship can see them: the Round's, each far land's, the Bell-Wound's. Every shelf shows every find laid. A whole set laid out pays once, to all."},
	"banner": {"name": "Fellowship Banner", "group": "Home", "cost": {"cloth": 6, "wood": 4, "red_iron": 1}, "hp": 120.0, "text": "Wanderers see it from far off: at dawn a settler is likelier to come to a fire within 40 paces. Makes a place snug."},
	"barricade": {"name": "Iron-bound Barricade", "group": "Defence", "cost": {"wood": 8, "red_iron": 3, "scrap": 2}, "hp": 1100.0, "text": "Stakes bound in red iron, on a floor's edge. Tougher than a palisade, and it cuts what presses on it."},
	"lamppost": {"name": "Tar Lamp-post", "group": "Camp", "cost": {"tar": 2, "salt_crystal": 1, "scrap": 4, "stone": 2}, "hp": 300.0, "ward": 25.0, "text": "Tar burning behind salt glass. While it stands, no enemies spawn within 25 paces, and it never wants wood."},
	# The far rungs: the stuff of the far lands, built at home
	"lens_lamp": {"name": "Lens Lamp", "group": "Camp", "cost": {"lens_glass": 2, "dome_steel": 1, "stone": 4}, "hp": 500.0, "ward": 35.0, "text": "Stored light behind a Quietglass lens. While it stands, no enemies spawn within 35 paces. It never wants wood or oil."},
	"dome_barricade": {"name": "Dome-steel Barricade", "group": "Defence", "cost": {"dome_steel": 3, "scrap": 6, "stone": 4}, "hp": 2000.0, "text": "Curved plate cut from a dome, on a floor's edge. Nearly twice as tough as an iron-bound barricade, and its edges cut what presses on it."},
	"far_hearth": {"name": "Long-Hearth", "group": "Home", "cost": {"stone": 16, "ice_iron": 3, "steppe_horn": 1, "wood": 6}, "hp": 900.0, "ward": 30.0, "text": "A Frostmark long-fire of ice iron and stone, banked to burn for ever. Cook at it; it never wants wood, wards 30 paces, and a base with one is snugger by two."},
	"pelt_bed": {"name": "Pelt Bed", "group": "Home", "cost": {"wood": 6, "white_pelt": 2, "wolf_pelt": 1, "steppe_horn": 1}, "hp": 220.0, "text": "A rider's bed of horn and far pelts. Sleep here: you wake here if you fall, and rested twenty minutes longer. A night in it halves the time cracked ribs and the like have left."},
	# More of the frame (WBuildStyles draws them, in the camp's timber or a town's way)
	"slope": {"name": "Pitched Roof", "group": "Frame", "cost": {"wood": 5}, "hp": 300.0, "text": "Sits on the walls and slopes up across its square; [R] turns it. Set two back to back for a gabled roof, and close each end with gable ends."},
	"gable": {"name": "Gable End", "group": "Frame", "cost": {"wood": 4}, "hp": 300.0, "text": "Stands on a wall's top and closes the side of a pitched roof. [R] turns which end is high."},
	"half_wall": {"name": "Low Wall", "group": "Frame", "cost": {"wood": 3}, "hp": 220.0, "text": "A wall to the waist, on a floor's edge, for a porch or a yard. You can shoot over it."},
	"railing": {"name": "Railing", "group": "Frame", "cost": {"wood": 2}, "hp": 120.0, "text": "Posts and rails on a floor's edge, so nobody walks off a high floor."},
	"pillar": {"name": "Post", "group": "Frame", "cost": {"wood": 3}, "hp": 260.0, "text": "A squared post on a corner of the grid, to hold up a porch roof."},
	# Fittings: what makes a house look lived in, some of them learned from the towns
	"candles": {"name": "Candle Stand", "group": "Fittings", "cost": {"scrap": 1, "oil": 1}, "hp": 40.0, "text": "Candles on an iron stand. A small light for a quiet room."},
	"paw_stone": {"name": "Pawprint Stone", "group": "Fittings", "cost": {"stone": 6, "bone": 1}, "hp": 400.0, "text": "A smooth pale stone with Speeb's pawprint painted on it in gold. Makes a place snug."},
	"lantern": {"name": "Hanging Lantern", "group": "Fittings", "cost": {"scrap": 2, "oil": 1}, "hp": 80.0, "text": "A lantern on an iron bracket, as the Lantern Well hangs them by its doors. A warm light that never wants wood."},
	"chimney": {"name": "Chimney", "group": "Fittings", "cost": {"stone": 10, "wood": 2}, "hp": 400.0, "text": "A stone stack in Cinderwick's way, for a roof or a floor's corner. Smoke rises from it while a fire or a stove burns within ten paces."},
	"bell": {"name": "Bell Frame", "group": "Fittings", "cost": {"wood": 6, "bar_iron": 2, "red_iron": 1}, "hp": 250.0, "text": "A bell on a timber frame, as at Mourner's Rest. At night it rings when foes come within 40 paces of it, and you hear it within 150."},
	"gargoyle": {"name": "Gargoyle", "group": "Fittings", "cost": {"stone": 8, "obsidian": 1}, "hp": 300.0, "text": "A stone watcher for a roof's edge, carved in Gallowmere's dark way."},
	"fountain": {"name": "Fountain", "group": "Fittings", "cost": {"stone": 14, "scrap": 2}, "hp": 600.0, "text": "A round stone basin, its little jet leaping and spilling. Makes a place snug."},
	"awning": {"name": "Awning", "group": "Fittings", "cost": {"cloth": 4, "wood": 3}, "hp": 150.0, "text": "Striped cloth on two poles, as over Shadewell's doors. What stands under it keeps out of the rain and the sun."},
	"gate": {"name": "Yard Gate", "group": "Defence", "cost": {"wood": 5, "scrap": 1}, "hp": 260.0, "text": "A braced timber gate on a floor's or the ground's edge, for a way through a yard's palisade or fence. It opens and shuts like a door."},
	"tripwire": {"name": "Tripwire Flare", "group": "Defence", "cost": {"scrap": 2, "oil": 1, "wood": 2}, "hp": 60.0, "text": "A wire between two stakes, a flare at one end. At night a foe that crosses it sets off the flare: it lights the ground about it and shows every foe within 40 paces for twenty seconds. It is set again a minute later."},
	"iron_fence": {"name": "Iron Fence", "group": "Defence", "cost": {"bar_iron": 2, "stone": 2}, "hp": 500.0, "text": "Iron railings on a stone kerb, on a floor's edge. You can see and shoot through it."},
	# The grand pieces (0.53): for a hall, a hold or a palace, in pale smooth stone as the old temples were built (WBuildGrand)
	"paving": {"name": "Paving", "group": "Frame", "cost": {"stone": 3}, "hp": 400.0, "text": "Flagstones laid on the ground over a square, following its slope: a yard, a street, a square before a hall. Lay them in rows."},
	"column": {"name": "Stone Column", "group": "Frame", "cost": {"stone": 8}, "hp": 600.0, "text": "A round column of pale stone a storey high, on a corner of the grid, to hold up a porch, a gallery or a hall's roof."},
	"archway": {"name": "Stone Archway", "group": "Frame", "cost": {"stone": 12, "wood": 2}, "hp": 800.0, "text": "A round arch of pale stone on a floor's or the ground's edge, wide enough for two abreast. It counts as a wall, and walls and battlements stand on it."},
	"spire": {"name": "Tower Roof", "group": "Frame", "cost": {"wood": 6, "stone": 2}, "hp": 300.0, "text": "A steep four-sided roof of dark slate over a square, with a gold finial: the top of a tower."},
	"dome": {"name": "White Dome", "group": "Frame", "cost": {"stone": 18, "salt_crystal": 1, "red_iron": 1}, "hp": 900.0, "text": "A white dome on a low drum over a square, a ring of gold pawprints round its foot. It crowns a palace. Fifth fire."},
	"battlement": {"name": "Battlement", "group": "Defence", "cost": {"stone": 8}, "hp": 700.0, "text": "A parapet of three merlons, on a wall's top or a floor's edge. Stand behind it and shoot through the gaps."},
	"high_seat": {"name": "High Seat", "group": "Home", "cost": {"wood": 10, "stone": 6, "cloth": 4, "red_iron": 2}, "hp": 400.0, "text": "A high-backed seat on a stone dais, Speeb's pawprint in gold on its crest. Sit in it to hear how grand the place is. A hold needs one. Fifth fire."},
	"runner": {"name": "Carpet Runner", "group": "Home", "cost": {"cloth": 5, "hide": 1}, "hp": 60.0, "text": "A long red carpet with a gold border, for a hall's floor. Makes a place snug."},
	"chandelier": {"name": "Chandelier", "group": "Fittings", "cost": {"bar_iron": 2, "oil": 1, "scrap": 1}, "hp": 120.0, "text": "An iron ring of candles hung on a chain from the ceiling: set it on a floor with a roof or a floor over it. A bright light for a hall."},
	"hedge": {"name": "Hedge", "group": "Fittings", "cost": {"wood": 2, "herb": 1}, "hp": 150.0, "text": "A clipped hedge on a floor's or the ground's edge, chest high: for a garden, a walk, a yard."},
	"flower_bed": {"name": "Flower Bed", "group": "Fittings", "cost": {"stone": 3, "herb": 2}, "hp": 100.0, "text": "Ash-bloom and a few red heads in a kerb of pale stone. Makes a place snug."},
}
const PIECE_ORDER := ["campfire", "cookpot", "grill", "oven", "torch", "bedroll", "tent", "chest", "barrel", "strongbox", "post_box", "bench", "armoury", "anvil", "furnace", "planter", "rack", "coop", "featherbed", "portal", "lamp", "brazier", "lamppost", "shrine", "trophy_hall", "well", "smokehouse", "watch_fire",
	"floor", "wall", "window", "doorway", "door", "roof", "stairs", "stonewall", "spikes", "palisade", "barricade", "watchtower", "tripwire", "oil_trench", "sentry",
	"bed", "table", "chair", "shelf", "stove", "rug", "floorlamp", "keepsake_shelf", "banner", "ledger_board", "chart_table", "cat_basket", "cat_wheel", "long_table", "lens_lamp", "dome_barricade", "far_hearth", "pelt_bed",
	"slope", "gable", "half_wall", "railing", "pillar", "iron_fence", "gate",
	"candles", "paw_stone", "lantern", "chimney", "bell", "gargoyle", "fountain", "awning",
	"paving", "column", "archway", "spire", "dome", "battlement", "high_seat", "runner", "chandelier", "hedge", "flower_bed"]
const GROUPS := ["Camp", "Frame", "Home", "Fittings", "Defence"]

## The kit model that shows a thing: in the world (a quest's find, laid on its crate) and as its picture
## in the pack (see tools/icons.gd). [kit, model, tint]: a tint paints it the item's own colour.
const MODELS := {
	"beacon_oil": ["food", "bottle-oil"], "oil": ["food", "bottle-oil"], "goods": ["food", "bag"],
	"keepsake": ["grave", "urn-round"], "olive_cask": ["pirate", "barrel"], "tar": ["pirate", "barrel"],
	"sea_iron": ["pirate", "cannon-ball"], "lamp_lens": ["grave", "lantern-glass"],
	"ferry_log": ["furn", "books", true], "keep_roll": ["furn", "books", true], "pay_roll": ["furn", "books", true], "layers_book": ["furn", "books", true],
	"salt_daybook": ["furn", "books", true], "marsh_daybook": ["furn", "books", true], "basalt_daybook": ["furn", "books", true], "ledger": ["furn", "books", true],
	"book_engine": ["furn", "books", true], "book_ironhorse": ["furn", "books", true], "book_furrier": ["furn", "books", true], "book_gunwright": ["furn", "books", true],
	"book_herbal": ["furn", "books", true], "book_hymnal": ["furn", "books", true], "book_kanun": ["furn", "books", true],
	"book_lamp": ["furn", "books", true], "book_rigging": ["furn", "books", true], "book_saga": ["furn", "books", true],
	"book_salter": ["furn", "books", true], "book_ship": ["furn", "books", true], "book_longboat": ["furn", "books", true], "book_lift": ["furn", "books", true],
	"meat": ["food", "meat-ribs"], "raw_meat": ["food", "meat-raw"], "roast": ["food", "whole-ham"],
	"broth": ["food", "bowl-broth"], "stew": ["food", "pot-stew"], "pie": ["food", "pie"], "tea": ["food", "cup-tea"],
	"tuber": ["food", "beet"], "milk": ["food", "bowl"], "salt": ["food", "bag-flat"],
	"wood": ["castle", "tree-log"], "stone": ["castle", "rocks-small"],
}


## The great ones' powers, taken up at a Trophy Shrine (see the waste's take_power).
const POWERS := {
	"t_kraken": {"key": "bell", "name": "The Bell's Toll", "text": "Every eighth blow or shot you land rings, and strikes twice as hard."},
	"t_ash": {"key": "ember", "name": "Ember Heart", "text": "The cold does not bite you, and ash does not choke you."},
	"t_dunes": {"key": "hush", "name": "The Choir's Hush", "text": "Enemies see you at little more than half the distance."},
	"t_salt": {"key": "white", "name": "White Breath", "text": "Running, swinging and swimming cost far less breath."},
	"t_forest": {"key": "eye", "name": "The Watcher's Eye", "text": "Your blows and shots strike a fifth harder."},
	"t_basalt": {"key": "gilt", "name": "Gilded Skin", "text": "Every blow you take is a fifth lighter."},
	"t_marsh": {"key": "tar", "name": "Tar Lungs", "text": "You swim without tiring, and the sea cannot drown you."},
	"t_quiet": {"key": "lens", "name": "The Lens", "text": "Enemies near you show on your compass, through walls and hills."},
	"t_domes": {"key": "hook", "name": "The Keeper's Calm", "text": "Your lamp draws nothing: the dread does not rise about you."},
	"t_frost": {"key": "rime", "name": "Rime Touch", "text": "Your blows freeze weaker enemies where they stand, a moment."},
	"t_sun": {"key": "dry", "name": "Dry Blood", "text": "No heat touches you: not the sun, the dunes or the burning stone."},
	"t_steppe": {"key": "horn", "name": "The Rider's Horn", "text": "Your cat never tires."},
	"t_mouth": {"key": "still", "name": "Stillness", "text": "At night, every blow you take is a sixth lighter."},
}

## Loot tables: [item, weight, min, max]
const LOOT := {
	"caravan": [["tuber_seed", 2, 2, 5], ["herb_seed", 1, 1, 3], ["rounds", 3, 8, 20], ["rifle", 2, 15, 40], ["scrap", 5, 2, 5], ["cloth", 4, 2, 4], ["salt", 4, 6, 18], ["shells", 4, 6, 14], ["meat", 2, 1, 2], ["oil", 1, 1, 1], ["coin", 2, 1, 4], ["bandage", 2, 1, 2], ["cigarettes", 2, 4, 20], ["ash_leaf_seed", 2, 2, 4], ["papers", 2, 6, 16], ["fittings_fine", 1, 1, 1], ["salt_leaf", 2, 2, 5], ["matches", 2, 4, 12], ["grain", 2, 3, 8], ["grain_seed", 1, 2, 4], ["ale_shore", 2, 1, 3], ["ale_heartwood", 1, 1, 1]],
	"shrine": [["coin", 4, 1, 5], ["icon", 2, 1, 1], ["herb", 3, 2, 4], ["bell", 1, 1, 1], ["cloth", 2, 1, 3], ["salve", 1, 1, 1]],
	"order": [["rifle", 2, 20, 50], ["rounds", 2, 10, 24], ["ledger", 3, 1, 1], ["coin", 4, 2, 6], ["scrap", 3, 2, 4], ["icon", 1, 1, 1], ["shells", 3, 8, 16], ["oil", 1, 1, 2], ["bandage", 2, 1, 3], ["tourniquet", 1, 1, 2], ["fittings_fine", 2, 1, 2], ["fittings_rare", 1, 1, 1], ["ember_leaf", 1, 1, 3], ["lighter", 1, 1, 1], ["matches", 2, 4, 10], ["frag", 1, 1, 2]],
	"camp": [["tuber_seed", 2, 2, 4], ["rounds", 3, 6, 16], ["meat", 3, 1, 3], ["cloth", 3, 1, 3], ["wood", 2, 3, 8], ["shells", 4, 4, 12], ["bandage", 3, 1, 2], ["ash_moss", 1, 1, 2], ["cigarettes", 2, 2, 10], ["papers", 2, 3, 10], ["salt", 3, 4, 12], ["bone", 2, 2, 5], ["fittings_fine", 1, 1, 1], ["matches", 3, 3, 10], ["cig_case", 1, 1, 1], ["incendiary", 1, 1, 2], ["ale_bloom", 2, 1, 3], ["ale_dark", 1, 1, 2]],
	"vault": [["rockets", 1, 1, 2], ["rifle", 3, 30, 60], ["coin", 4, 4, 10], ["bell", 2, 1, 2], ["icon", 2, 1, 2], ["salve", 2, 1, 2], ["ledger", 2, 1, 2], ["oil", 2, 1, 2], ["shells", 3, 12, 24], ["milk", 1, 1, 1], ["fittings_rare", 2, 1, 1], ["fittings_storied", 1, 1, 1], ["ember_leaf", 2, 2, 4], ["lighter", 1, 1, 1], ["frag", 2, 1, 3]],
	"kurgan": [["hide", 3, 2, 4], ["bone", 3, 2, 5], ["coin", 3, 3, 8], ["bell", 2, 1, 2], ["cloth", 2, 1, 3], ["fittings_rare", 2, 1, 1], ["fittings_storied", 1, 1, 1], ["icon", 1, 1, 1]],
	# The far lands' own tables, for every far ruin's chests (their own stuff, far-tier ammunition and mending, the
	# land's trinkets, now and then a far fitting): richer than the waste's, as the far lands are harder
	"far_frost": [["book_fit_frost", 1, 1, 1], ["ice_iron", 3, 1, 3], ["walrus_ivory", 2, 1, 2], ["arm_ring", 1, 1, 1], ["hide", 2, 2, 4], ["white_pelt", 1, 1, 2], ["rifle", 3, 30, 60],
		["shells", 3, 14, 28], ["rockets", 1, 1, 2], ["salve", 2, 1, 2], ["bandage", 2, 2, 4], ["salts", 1, 1, 2], ["meat", 2, 2, 4], ["coin", 2, 4, 10],
		["fittings_fine", 2, 1, 2], ["fittings_rare", 1, 1, 1]],
	"far_sun": [["book_fit_sun", 1, 1, 1], ["sunglass", 3, 1, 3], ["sun_disc", 2, 1, 1], ["glass_beads", 2, 2, 5], ["dune_pelt", 1, 1, 2], ["rifle", 3, 30, 60], ["rounds", 2, 20, 40],
		["shells", 2, 14, 28], ["rockets", 1, 1, 2], ["salve", 2, 1, 2], ["milk", 1, 1, 2], ["bandage", 2, 2, 4], ["salt", 2, 20, 40], ["coin", 2, 4, 10],
		["fittings_fine", 2, 1, 2], ["fittings_rare", 1, 1, 1]],
	"far_steppe": [["book_fit_steppe", 1, 1, 1], ["steppe_horn", 3, 1, 3], ["felt_charm", 2, 1, 2], ["gold_plaque", 1, 1, 1], ["hide", 3, 2, 5], ["wolf_pelt", 1, 1, 2], ["rifle", 3, 30, 60],
		["shells", 3, 14, 28], ["rockets", 1, 1, 2], ["salve", 2, 1, 2], ["milk", 2, 1, 2], ["bandage", 2, 2, 4], ["meat", 2, 2, 4], ["coin", 2, 4, 10],
		["fittings_fine", 2, 1, 2], ["fittings_rare", 1, 1, 1]],
	"far_quiet": [["book_fit_quiet", 1, 1, 1], ["lens_glass", 3, 1, 3], ["clear_stone", 2, 1, 2], ["sleeper_token", 2, 1, 2], ["rifle", 3, 30, 60], ["rounds", 2, 20, 40], ["rockets", 1, 1, 2],
		["salve", 2, 1, 2], ["salts", 1, 1, 2], ["bandage", 2, 2, 4], ["clockwork", 1, 1, 1], ["coin", 2, 4, 10], ["fittings_fine", 2, 1, 2], ["fittings_rare", 1, 1, 1]],
	"far_domes": [["book_fit_domes", 1, 1, 1], ["dome_steel", 3, 1, 3], ["dome_tag", 2, 1, 2], ["gunner_cards", 1, 1, 1], ["rifle", 4, 30, 60], ["shells", 3, 14, 28], ["rockets", 2, 1, 3],
		["salve", 2, 1, 2], ["bandage", 3, 2, 4], ["meat", 2, 2, 4], ["coin", 2, 4, 10], ["fittings_fine", 2, 1, 2], ["fittings_rare", 1, 1, 1]],
	"corpse": [["rounds", 3, 4, 10], ["shells", 5, 3, 8], ["bone", 3, 1, 3], ["cloth", 3, 1, 2], ["salt", 3, 2, 8], ["coin", 1, 1, 2], ["meat", 1, 1, 1], ["cigarettes", 1, 1, 6], ["matches", 2, 2, 6]],
}

## Lost books found in the waste's ruins, in the order they turn up; and the one each isle keeps.
## The book each far great one leaves the first time it falls in a world.
const GREAT_BOOKS := {"frost": "book_frost", "sun": "book_sun", "steppe": "book_steppe", "domes": "book_domes", "quiet": "book_quiet"}
const LAND_BOOKS := ["book_furrier", "book_herbal", "book_rigging", "book_salter", "book_lamp", "book_gunwright"]
const ISLE_BOOKS := {"hrafn": "book_saga", "fen": "book_hymnal", "kala": "book_kanun", "cog": "book_engine"}

## What each trader keeps for sale, beyond what reputation opens.
const STOCK := {
	"trader": ["shells", "rounds", "cotton_plugs", "tuber_seed", "tuber", "bandage", "meat", "cloth", "scrap", "oil", "cigarettes", "ash_leaf_seed", "papers", "salt_leaf", "grain_seed", "crate_hen", "crate_rooster", "ale_bloom", "ale_shore"],
	"oilwright": ["oil", "herb", "beacon_oil", "incendiary"],
	"baker": ["pie", "stew", "tuber", "egg", "grain_seed", "ale_bloom"],   # (a stall under a loaf: no named baker)
	"smith": ["pick", "hatchet", "prybar", "mallet", "ash_radio", "scrap", "charcoal", "bar_iron", "shells", "rounds", "rifle", "rockets", "frag", "fittings_fine", "lighter_steel"],
	"healer": ["bandage", "tourniquet", "ash_moss", "splint", "wax_patch", "first_aid_kit", "salve", "salts", "herb", "herb_seed", "milk"],
	"quartermaster": ["shells", "rounds", "rifle", "meat", "cloth", "bandage", "tourniquet", "first_aid_kit", "scrap", "cigarettes", "cig_case", "frag", "ale_dark"],
}


## Which ammunition each gun takes.
const AMMO := {"shotgun": "shells", "autoshotgun": "shells", "smg": "rounds", "pistol": "rounds", "pistol9": "rounds", "revolver": "rounds", "machine_gun": "rifle", "lmg": "rifle", "sniper": "rifle", "minigun": "belt", "rocket": "rockets", "flamer": "fuel", "carbine": "rifle", "hand_cannon": "shells"}


## Things made in play rather than listed here: your own brand of cigarettes, another's brand a trader
## carries ("brand:<key>"), a loose hand-rolled one ("loose:<kind>"), a blend hung on a rack
## ("blend:<leaf>+<leaf>"). The world fills this in (see WSmokeWays).
static var dyn := {}


static func info(id: String) -> Dictionary:
	if dyn.has(id):
		return dyn[id]
	# A cooked dish's grade (0.51): "good:roast" is a Good Roast Meat (WKitchen)
	var grade := WKitchen.grade_in(id)
	if grade >= 0 and DB.has(WKitchen.base_of(id)):
		var gd := WKitchen.graded(DB[WKitchen.base_of(id)], grade)
		dyn[id] = gd
		return gd
	if id.begins_with("loose:") and DB.has(id.substr(6)):
		var base: Dictionary = DB[id.substr(6)].duplicate()
		base.name = "Loose " + str(base.name)
		base.value = maxi(1, int(base.value) - 1)
		base.text = "Rolled by hand, and loosely: it burns faster than it should."
		dyn[id] = base
		return base
	if id.begins_with("blend:"):
		var two := id.substr(6).split("+")
		if two.size() == 2 and DB.has(two[0]) and DB.has(two[1]):
			var b := {"name": "%s and %s" % [DB[two[0]].name, DB[two[1]].name], "kind": "material", "stack": 40, "value": 5, "color": Color(0.5, 0.36, 0.2), "cures": "blend_leaf", "hours": 24.0, "text": "Two leaves curing together."}
			dyn[id] = b
			return b
	if id.begins_with("wanted:"):
		# A named one's mark (WWanted names each one when its notice is known)
		return {"name": "A Named One's Mark", "kind": "quest", "stack": 1, "value": 0, "color": Color(0.62, 0.24, 0.18), "text": "Cut from a named one. Bring it to the town that put a price on it."}
	if id.begins_with("brand:"):
		var b2 := DB.cig_house.duplicate()
		b2.name = "Branded Cigarettes"
		return b2
	if WArms.WEAR.has(id):
		var wr: Dictionary = WArms.WEAR[id]
		return {"name": wr.name, "kind": "wear", "stack": 1, "value": 6 * wr.cost.values().reduce(func(a, b): return a + b, 0) / 3, "color": Color(0.55, 0.5, 0.45), "text": wr.text}
	return DB.get(id, {"name": id, "kind": "material", "stack": 99, "value": 0, "color": Color.GRAY, "text": ""})


static func iname(id: String) -> String:
	return info(id).name


static func stack_of(id: String) -> int:
	return int(info(id).stack)


## Breaking things down (0.43): made gear taken apart at a workbench or a furnace gives back half of
## what it was made from, rounded down. Smelted iron comes back as it went in only at a furnace, where
## it is melted down; at a bench each piece of it comes back as one scrap.
const BREAK_KINDS := ["tool", "wear", "part", "boat"]
const BREAK_IDS := ["lighter", "lighter_bone", "cig_case", "clockwork"]
const SMELTED := ["bar_iron", "red_iron", "ice_iron", "tempered"]


## What one of a thing was made from, as {"cost": {...}, "n": how many one making gives}, or {} when it
## was never made (found, bought, or not taken apart).
static func makings(id: String) -> Dictionary:
	var kind: String = str(info(id).get("kind", ""))
	if not (kind in BREAK_KINDS or id in BREAK_IDS):
		return {}
	if WArms.WEAR.has(id):
		return {"cost": WArms.WEAR[id].cost, "n": 1}
	for r in RECIPES:
		if r.id == id:
			return {"cost": r.cost, "n": int(r.n)}
	if OLD_MAKINGS.has(id):
		return {"cost": OLD_MAKINGS[id], "n": 1}
	return {}


## Things once made whole at a bench that are made another way now, as they were made then: a sloop or a
## longboat carried in a pack from before boat building still breaks down for half of it.
const OLD_MAKINGS := {
	"sloop": {"wood": 30, "heartwood": 6, "cloth": 10, "scrap": 6},
	"longboat": {"wood": 50, "heartwood": 12, "cloth": 14, "scrap": 10, "salt_crystal": 2},
}


## What breaking down q of a thing gives: an [id, n] list. At a furnace smelted iron melts back down;
## elsewhere it comes back as scrap. Always something, so a thing is never broken for nothing.
static func break_yield(id: String, q: int, furnace: bool) -> Array:
	var m := makings(id)
	if m.is_empty() or q <= 0:
		return []
	var got := {}
	var most := ""
	for k in m.cost:
		var c: int = int(m.cost[k])
		if most == "" or c > int(m.cost[most]):
			most = k
		var back: int = c * q / (2 * maxi(1, int(m.n)))
		if back <= 0:
			continue
		var to: String = k if furnace or not k in SMELTED else "scrap"
		got[to] = int(got.get(to, 0)) + back
	if got.is_empty():
		got[most if furnace or not most in SMELTED else "scrap"] = 1
	var out: Array = []
	for k in got:
		out.append([k, got[k]])
	return out


static func cost_text(cost: Dictionary) -> String:
	var parts: Array = []
	for k in cost:
		parts.append("%d %s" % [cost[k], iname(k)])
	return ", ".join(parts)


## Rolls a table: n draws, each an [item, count].
static func roll(table: String, draws: int, rng: RandomNumberGenerator) -> Array:
	var t: Array = LOOT.get(table, LOOT.camp)
	var total := 0
	for row in t:
		total += int(row[1])
	var out: Array = []
	for i in draws:
		var r := rng.randi_range(1, total)
		for row in t:
			r -= int(row[1])
			if r <= 0:
				out.append([row[0], rng.randi_range(int(row[2]), int(row[3]))])
				break
	return out
