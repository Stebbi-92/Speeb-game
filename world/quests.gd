class_name WQuests
extends Node
## The work of the waste: the beacons, the stories of its people, and the daily labour of keeping alive.
## The host keeps the record; every pilgrim of a fellowship shares it, and shares its rewards.

const MAX_ACTIVE := 6
const OFFERS_PER := 3
const KEY_HINT := "Next: "   ## the start of a hint that names a fouled bowl's key

var w
var quests := {}
var offers := {}
var next_id := 1
var tracked := "main"
var _sent := {}
var nests := {}
var finds := {}
var marks := {}   ## quest -> the crate its find is shown on
var homes := {}   ## (each machine) a "find" quest -> its lost one, home again in the giver's town (WLost.home_folk)

## The beacon road. Each step: t (reach, talk, kindle, count, books), and what is said.
## A save's main quest keeps its stage as an index here: MAIN_V says which list it counts in (see _main_moved).
const MAIN_V := 4
## Where steps went into MAIN since the first list: [version that has them, index of the first one, how many].
## Each index counts in the list as it was just before those steps went in, so they are applied in order.
## (2: Ione's day-books, two steps after the fourth fire; 3: Dren's last order, two steps after the eighth; 4: the
## three shores, before the eighth fire's count: a save already at that count keeps it and is not sent back)
const MAIN_INSERTS := [[2, 7, 2], [3, 17, 2], [4, 16, 1]]
## The Far Shores looked on for the "shores" step (WBowls' lands), before the eighth fire
const SHORES := ["frost", "sun", "steppe"]
## A near isle is finished once its heart has been searched and its lost book found (any isle, any order):
## the Rag-Bag's tale waits on the first of these.
const ISLE_DONE := ["found_book_saga", "found_book_hymnal", "found_book_kanun", "found_book_engine"]
## (0.41) A shore counts for the step once set foot on, or once sailed in close under it (at sea, within this many of
## its rounds from its middle), where its herald's white light shows from the deck. The step passes too once a heart
## of the Far Shores is in the pack: the choice is made, and the shores not yet seen stay on the step after as goals.
const SHORE_SEA := 1.3
const LAST_ORDER := "rare_last_order"   ## the find in the Command Dome's order-safe (WRares), wanted on the road
const MAIN := [
	{"t": "reach", "at": "cinderwick", "text": "There is smoke to the <dir:S:cinderwick:start>. Find shelter before nightfall."},
	{"t": "talk", "who": "maud", "text": "Speak with the elder of Cinderwick.",
		"ask": "I was cast out. I have nowhere else to go.",
		"say": "Then you are one of us. Everyone here was thrown away by somebody.\n\nListen. When I was a girl there were nine fires on the high places, tended by the Order, and the night did not come within sight of them. One by one they went dark. Now it comes everywhere.\n\nThere is a dead beacon on the ridge to the west. I have kept one jar of the old oil for forty years, waiting for someone foolish enough to carry it there. Take it. Pour it in the bowl, and keep the flame alive until it holds. Do not leave it, whatever comes.",
		"give": [["beacon_oil", 1]]},
	{"t": "kindle", "beacon": 0, "text": "Kindle the Beacon of Restraint, <dir:B:0:cinderwick> of Cinderwick, and keep the flame until it holds."},
	{"t": "talk", "who": "maud", "text": "Return to Maud.",
		"ask": "The beacon burns.",
		"say": "I saw it from the wall. I wept, and I am not ashamed of it.\n\nThere is no more of the old oil. But the Lantern Well still draws lamp oil from the deep, and Benedek the oilwright knows the measure his father used for the Order. Go to the Well, <dir:S:lanternwell:cinderwick> of here. Ask him to teach you."},
	{"t": "talk", "who": "benedek", "text": "Find Benedek the oilwright at the Lantern Well.",
		"ask": "Maud sent me. I need beacon oil.",
		"say": "So the ridge fire was you. I wondered who had been fool enough.\n\nThe measure is this: two of lamp oil, ten of salt to cleanse it, four of ash-bloom to make it burn white. Render it slowly, at a proper bench, with a fire close by. Here. Take what I have made, and learn to make the rest yourself. There are eight more bowls out there, and I am too old to carry anything up a hill.\n\nOne thing more. The Order warded two of the bowls with a great one's fire, and you will know them when you come to them. They will not take oil until a great one's trophy goes in first, and a different great one for each.",
		"give": [["beacon_oil", 1]], "flag": "oilcraft"},
	{"t": "count", "n": 4, "text": "Kindle more of the dead beacons. Render beacon oil at a workbench from lamp oil, salt and ash-bloom."},
	{"t": "talk", "who": "ione", "text": "Something about the beacons is wrong. The gravekeeper of Mourner's Rest listens to the dead. Ask her.",
		"ask": "The beacons were made to burn forever. Why did they go out?",
		"say": "I asked the dead the same thing, the night your third fire was lit. They were very quiet for a long time.\n\nThey will not say it plainly. But they remember the Order's three keeps, on the edges of the hard lands: one on the Salt Flats, one on the Tar Marsh, one on the Basalt Heights. Every night the keepers wrote in a day-book. The night a fire was put out, they wrote that too, and who carried the sand.\n\nBring me the three day-books. I have marked the keeps on your map. The dead will not lie to their own hand.\n\nBut the dead say none of the three lies waiting on a shelf. The Salt Keep's last keeper never left his cellar. The Marsh Keep's keeper hid hers from the tar, and told only the dead where: ask me, and I will ask them. And the Basalt keepers wrote only by their own night fire.",
		"reveal": "keeps"},
	{"t": "books", "who": "ione", "text": "Bring Ione the day-books of the Order's three keeps: put down the Salt Keep's keeper, answer the Marsh Keep's riddle, keep the Basalt Keep's fire one night.",
		"ask": "The day-book of %s.",
		"say": "Leave it with me. I will read it tonight, with the others listening.",
		"last": "That is the last of them. Sit with me a while. I have read them already, in the dark, with the dead reading over my shoulder."},
	{"t": "talk", "who": "ione", "text": "Ione has read the day-books. Hear what the dead remember.",
		"ask": "What do the day-books say?",
		"say": "Every keeper wrote the same thing, the night their fire went out. Not wind. Not rain. People came up the hill with sand and wet sacking, and the keepers let them in, because they knew them.\n\nThe beacons did not fail. They were put out, by hand, one by one. The same names are in all three books, and the dead say the hands came from Gallowmere, on the dry lake to the <dir:S:gallowmere:mourners>.\n\nGo carefully. People who will put out a light are people who have made a bargain with the dark."},
	{"t": "talk", "who": "corvin", "text": "Go to Gallowmere, on the dry lake far to the <dir:S:gallowmere:cinderwick>, and speak with its warden.",
		"ask": "You put out the beacons.",
		"say": "Yes. I did. My father did. His father before him.\n\nYou think the night comes from nowhere. It comes up out of a mouth in the earth, <dir:B:8:gallowmere> of here, where the ninth beacon stood. When the ninth was lit, the mouth was quiet. Then it swallowed the beacon whole, tower and bowl and keepers, and it began to speak.\n\nIt asked for the other eight. It said: put them out, and I will leave Gallowmere standing. So we did. And we are standing. Do you understand? Every fire you light, it will want back. Light all eight, and it will have to come up and take them itself. Perhaps then you can do what we could not."},
	{"t": "count", "n": 5, "text": "Kindle a fifth beacon. Five fires, and the dark will have to turn and look at you."},
	{"t": "talk", "who": "corvin", "text": "Five fires burn, and the sea has opened. Return to the warden of Gallowmere.",
		"ask": "Five are burning. The sea has opened.",
		"say": "And the mouth breathed. Did you feel it? Every bowl still dark has been fouled. Oil will slide off it now like water off tar.\n\nA fouled bowl wants something from beyond the shore before it will take. The first is Deep Oil. My grandfather spoke of it: lamp oil, rendered at a bench with the ichor of the thing in the Kraken-Bell. The Bell-Wound. Bring it down and it bleeds green.\n\nThe sea took everything from us once. Now you have to go and take something back from it."},
	{"t": "count", "n": 6, "key": "deep_oil", "text": "Kindle a sixth beacon. A fouled bowl wants Deep Oil first: lamp oil and the Bell-Wound's ichor, rendered at a bench."},
	{"t": "talk", "who": "ione", "text": "Six fires. The gravekeeper of Mourner's Rest has heard the dead again.",
		"ask": "The sixth bowl took the Deep Oil.",
		"say": "The drowned are talking now. They have never talked before.\n\nThey were the Fleet. They sailed to Quietglass with the Order's last ships, and kept a log to the end. Its last page names the bowls, one by one, as they were fouled. They say a bowl will remember its name if you read it the page.\n\nThe log is still in Quietglass. Light the lane there first, or the deep will have you before the glass does."},
	{"t": "count", "n": 7, "key": "fleet_log", "text": "Kindle a seventh beacon. A fouled bowl wants the Fleet Log, from the Fleet's flagship wrecked on Quietglass, reached by a lit sea lane."},
	{"t": "talk", "who": "sigrun", "text": "Seven fires. Sail to Hearthholm on the Frostmark and speak with its law-speaker.",
		"ask": "Seven fires burn across the sea.",
		"say": "We saw the seventh from the Thing-field. The old men wept, and the young ones asked why.\n\nThe eighth is the hard one. The law says: what the Mouth breathes on, a great heart of the far shores must warm. Not the things of the glass isle or the domes; they were never more than the Order's leavings. The shores have three great ones: the Ice Hall's mother, the Dry River under the Reach, and the Spine-King on the grass. Take the heart of one of them, and carry it home to your bowl.\n\nWe will speak your name here while you are gone. We keep names.\n\nBut do not choose your great one blind. Look on all three shores first: here, the Sunward Reach and the Pale Steppe. Land if you like; I have sent word over to Marah at Shadewell and Mother Ileana at Stillwater that you are coming. Or sail in close under them. The Mouth's heralds walk all three now, under thin white lights, and you will see them from the deck. Look at them. Then choose. If your heart is set on one before you have seen them all, take it; the law does not wait on looking."},
	{"t": "shores", "text": "Look on each of the three Far Shores before the eighth fire: the Frostmark, the Sunward Reach and the Pale Steppe. Set foot on each, or sail in close under it, where a herald's white light walks; Sigrun has sent word ahead to Marah at Shadewell and Mother Ileana at Stillwater. A great one's heart in your pack ends the looking."},
	{"t": "count", "n": 8, "key": "heart", "text": "Kindle an eighth beacon. A fouled bowl wants the heart of a great one of the Far Shores: the Glacier Mother, the Dry River or the Spine-King."},
	{"t": "recover", "crate": "rare_command_0", "item": LAST_ORDER, "text": "Eight fires burn. Word comes over the sea from Sigrun at Hearthholm: Dren of the Thousand Domes left a last order for the night the Mouth comes up. Find it in the order-safe of the Command Dome, <dir:R:rare_command:gallowmere> across the sea, and bring it to her."},
	{"t": "talk", "who": "sigrun", "text": "Bring Dren's last order to Sigrun, the law-speaker of Hearthholm on the Frostmark.",
		"ask": "Dren's last order. It is still sealed.",
		"say": "\"Open when the light at sea is lit.\" Well, it is lit. Give me the knife.\n\nHe writes like a man counting shells. To every dome: when the ninth fire is lit again, the thing below will come up to put it out. It does not put out a fire with its hands. It breathes on it, three times, and each breath must be broken at the bowl, by someone standing in the light. Never step out of the light. It puts out only what is left alone.\n\nAnd at the end: we built these domes to hide in. Do not hide. Go up the hill.\n\nKeep the paper. I have it by heart now; we keep words here. Go to your warden at Gallowmere. He will know what the ninth bowl wants.\n\nBut sit with Halvard by the hearth before you sail. He keeps the Order's old bargain with the Frost Bowl, out by the Ice Hall, and the ninth fire took a coal from it every winter. It is a short walk from here, and a long way back."},
	{"t": "talk", "who": "corvin", "text": "Eight fires burn, and Dren's order is read. Return to the warden of Gallowmere.",
		"ask": "Eight are burning. What now?",
		"say": "Now it is angry. I have not heard it this loud since I was a boy.\n\nThe ninth bowl stands at the lip of the mouth, <dir:B:8:gallowmere> of here, choked with earth and fouled besides. It wants a coal from every far shore: the Frostmark, the Sunward Reach, the Pale Steppe. Each has a shrine-bowl the Order built, and the people there still remember how it was kept. Ask them. Light the bowls, keep them, and carry one coal from each.\n\nThen pour the oil. The thing below will come up to put it out. If you keep that flame, it will have to go back down, and stay down.\n\nTake this. It is the last oil Gallowmere hid from the dark. I never had the courage to use it. Gallowmere will stand with you on the lip. That is the least we owe.",
		"give": [["beacon_oil", 2]]},
	{"t": "kindle", "beacon": 8, "key": "coals", "text": "Bring a coal from the shrine-bowl of each Far Shore (Halvard at Hearthholm, Marah at Shadewell and Mother Ileana at Stillwater can tell you of them), then kindle the Beacon of Stillness at the lip of the mouth, and keep it while the thing below comes up to put it out."},
	{"t": "talk", "who": "maud", "text": "It is done. Return to Cinderwick.",
		"ask": "The ninth burns. The mouth is quiet.",
		"say": "I know. The whole camp came out to look. You can see it from here, a white thread in the <dir:B:8:cinderwick>, like the one I remember.\n\nThe nights will still come. The waste is still the waste. Forms will still walk out of the dark where the fires do not reach. But they will not come for everything, and they will not come forever.\n\nThe waste is not saved, survivor. It is kept. And now there is someone to keep it."},
]

## The people's own stories. They are told once.
const STORIES := {
	"wagon": {"title": "The Gully Wagon", "giver": "tobin", "at": "cinderwick",
		"pitch": "There is a wagon down in the gully <dir:R:tobin_wagon:cinderwick> of here. I knew the driver. Will you go and look?",
		"steps": [
			{"t": "reach", "ruin": "tobin_wagon", "text": "Find the wagon in the gully, <dir:R:tobin_wagon:cinderwick> of Cinderwick."},
			{"t": "recover", "crate": "tobin_wagon_0", "item": "keepsake", "text": "Search the wagon for anything of the driver's."},
			{"t": "talk", "who": "tobin", "text": "Bring what you found to Tobin.", "ask": "I found these in the wagon. Prayer beads.",
				"say": "Hers. She counted them every night on the road. Forty-one beads, one for every year she drove.\n\nI will put them with the salt. It keeps things. Thank you. Here, take this. It was hers too, and she would want it used.", "take": ["keepsake", 1]},
		], "reward": {"salt": 40, "items": [["hatchet", 1]], "rep": 2}},
	"piet": {"title": "Piet's Jar", "giver": "ysolde", "at": "kiln",
		"pitch": "My brother Piet went out <dir:R:piet_camp:kiln> of here, toward a dead beacon. He never came back. I cannot make his jar until I know.",
		"steps": [
			{"t": "reach", "ruin": "piet_camp", "text": "Find Piet's last camp, <dir:R:piet_camp:kiln> of the Quiet Kiln."},
			{"t": "nest", "ruin": "piet_camp", "text": "Something has nested in the camp. Burn it out."},
			{"t": "recover", "crate": "piet_camp_0", "item": "piet_ring", "text": "Search the camp for anything of Piet's."},
			{"t": "talk", "who": "ysolde", "text": "Bring Piet's ring to Ysolde.", "ask": "I found this at his camp. He did not suffer long, I think.",
				"say": "His ring. He wore it on his thumb because his hands were too big for anything else.\n\nI will make his jar tonight. Red clay, his favourite. I will put the ring inside it, and write his name, and then he will be at the Kiln with all the others, and I can stop looking at the door.\n\nThank you.", "take": ["piet_ring", 1]},
		], "reward": {"salt": 60, "items": [["salve", 2]], "rep": 3}},
	"seal": {"title": "The Inward Seal", "giver": "ione", "at": "mourners",
		"pitch": "There is a vault in the hills where the Order put its dead. The dead in it are not quiet. Something was sealed in from the inside.",
		"steps": [
			{"t": "reach", "ruin": "sealed_vault", "text": "Find the Vault of the Inward Seal, <dir:R:sealed_vault:mourners> of Mourner's Rest."},
			{"t": "kill", "ruin": "sealed_vault", "n": 8, "text": "Kill the enemies guarding the vault."},
			{"t": "recover", "crate": "sealed_vault_1", "item": "order_seal", "text": "Force the iron chest within the vault (it wants a pry bar)."},
			{"t": "talk", "who": "ione", "text": "Bring the seal to Ione.", "ask": "This was pressed into the door from the inside.",
				"say": "The Silent Clerics who sealed themselves in. I had heard it, but not believed it.\n\nWhen the beacons began to die, some of the Order did not run. They walled themselves in with their dead and kept silence until the end, so that the dark would find nothing to speak to. The seal says: we did not answer.\n\nKeep the oil I give you. Light something with it. That is the only answer worth giving.", "take": ["order_seal", 1]},
		], "reward": {"salt": 50, "items": [["beacon_oil", 1]], "rep": 3}},
	"archive": {"title": "The Archive Tower", "giver": "hesk_marro", "at": "hesk",
		"pitch": "The Order kept its records in a tower <dir:R:order_tower:hesk> of the Crossing. The ledgers would be worth a great deal to me. And to you.",
		"steps": [
			{"t": "reach", "ruin": "order_tower", "text": "Find the Archive Tower, <dir:R:order_tower:hesk> of Saint Hesk's Crossing."},
			{"t": "recover", "crate": "order_tower_0", "item": "keepsake", "text": "Search the tower for the Order's ledgers."},
			{"t": "talk", "who": "hesk_marro", "text": "Bring the ledgers to Marro.", "ask": "Your ledgers.",
				"say": "Hm. Accounts of oil carried, salt paid, and keepers fed, beacon by beacon. And here: a map of where each bowl stood, drawn by someone who had walked to every one.\n\nCopy it. You will want it more than I will. The rest I will sell to someone who misses the past.", "take": ["keepsake", 1], "reveal": "beacons"},
		], "reward": {"salt": 80, "items": [["coin", 4]], "rep": 2}},
	"caravans": {"title": "The Salt-Pan Caravans", "giver": "wren", "at": "cinderwick",
		"pitch": "The caravans <dir:R:salt_caravans:cinderwick> of the camp died in one night. Forms roost in the wagons now. They come down at dusk and test our wall.",
		"steps": [
			{"t": "kill", "ruin": "salt_caravans", "n": 10, "text": "Kill the enemies roosting in the Salt-Pan Caravans, <dir:R:salt_caravans:cinderwick> of Cinderwick."},
			{"t": "talk", "who": "wren", "text": "Tell Wren it is done.", "ask": "The caravans are clear.",
				"say": "Good. I will not thank you; we are past that. Take these. You will need them more than I will, tonight."},
		], "reward": {"salt": 30, "items": [["shells", 40], ["bandage", 2]], "rep": 2}},
	# The first hours' own (fix 3): Old Hal measures the pilgrim for iron, a piece at a time ("shows": a talk step
	# offered only to one who carries or wears one of those), and a camp on the way to a second fire in hard ground.
	"smith1": {"title": "The Smith's Measure", "giver": "hal", "at": "kiln", "fires": 1,
		"pitch": "You lit the ridge fire in a coat. I saw you go past. The next fires stand further out, and further out the waste has teeth.\n\nI will not make your iron for you. I will teach you to make it, a piece at a time, and you will show me each piece. That is how my master did it with me.\n\nScrap is in every ruin. Red iron is in the old wrecks of the Rust Dunes, rusted to ore. Build a furnace, burn deadwood to charcoal in it and smelt the ore clean. It takes a while. Let it.",
		"steps": [
			{"t": "talk", "who": "hal", "shows": ["scrap_plate", "salt_plate", "obsidian_plate", "far_plate"],
				"text": "Make Scrap Plate at a workbench (18 scrap, 4 cloth, 3 red iron: red ore from the Rust Dunes, smelted with charcoal at a furnace) and show it to Old Hal at the Quiet Kiln.",
				"ask": "Scrap Plate. I made it myself.",
				"say": "Turn round. Lift your arms. Hm. The straps are wrong, but the iron is good.\n\nIt will turn a claw. It will not turn the glare on the salt, or the heat of the black stone, or the tar. For that you want a ward. Every hard land has one."},
			{"t": "talk", "who": "hal", "shows": ["veil", "spore_mask", "gas_mask", "goggles", "tar_boots", "ember_cloak"],
				"text": "Make a ward for a hard land (a Dust Veil, Spore Mask, Salt Goggles, Tar Boots or an Ember Cloak) and show it to Old Hal.",
				"ask": "A ward, for the land I go to next.",
				"say": "Good. Wear it before you cross into that land, not after. The land does not wait for you to dress.\n\nThat is the first measure. Here: a smith's fittings, and something for the next piece. Come back when you have salt in your iron."},
		], "reward": {"salt": 40, "items": [["fittings_fine", 1], ["red_iron", 3]], "rep": 2}},
	"smith2": {"title": "Salt in the Iron", "giver": "hal", "at": "kiln", "after": "done_smith1", "fires": 2,
		"pitch": "Scrap plate is for the near waste. Past the second ring the forms are older and harder, and they will open scrap like a tin.\n\nOut on the Salt Flats the crystal grows in the pans. Cure iron in it and it turns a blade. Make me a Salt-crust Plate and show me.\n\nThere is a heap of crystal at {heap_salt}. Something keeps it. Go armed.",
		"steps": [
			{"t": "talk", "who": "hal", "shows": ["salt_plate", "obsidian_plate", "far_plate"],
				"text": "Make Salt-crust Plate at a workbench (12 bar iron smelted from scrap at a furnace, 8 stone, 4 hide, 6 salt crystal: a heap lies at {heap_salt}) and show it to Old Hal.",
				"ask": "Salt-crust Plate. The crystal came out of the pans.",
				"say": "Now that is iron. You could walk into the Heights in that, and walk out again.\n\nThe last measure is black glass, from the Heights themselves, and I cannot teach it. Nobody here has ever come back with enough. If you want to try, there is a heap of it at {heap_obsidian}.\n\nTake this. You have earned the Kiln's good fittings."},
		], "reward": {"salt": 60, "items": [["fittings_storied", 1], ["tempered", 2]], "rep": 3}},
	# A second fire in hard ground ("way": the next dark beacon from Cinderwick after the first, at danger 3 or more):
	# forms have camped on the way to it, at {A} (a ruin of the near waste by the way there); {B.n} is that fire,
	# {T} its danger, {A.dir} where the camp lies from Cinderwick.
	"way2": {"title": "The Camp on the Way", "giver": "wren", "at": "cinderwick", "way": true,
		"pitch": "Your next fire will be {B.n}. I can see it in how you look at the map. It stands in hard country: danger {T} out there, and nothing on the way to rest at.\n\nAnd forms have camped at {A.n}, {A.dir} of here, right on the road to it. They will be at your back the whole way. Break the camp first.\n\nThen go and see Old Hal at the Kiln. Nobody walks into danger {T} in a coat.",
		"steps": [
			{"t": "reach", "ruin": "{A}", "text": "Find the forms' camp at {A.n}, {A.dir} of Cinderwick, on the way to {B.n}."},
			{"t": "kill", "ruin": "{A}", "n": 8, "text": "Break the camp at {A.n}: put down the forms that keep it."},
			{"t": "talk", "who": "wren", "text": "Tell Wren at Cinderwick the way is open.", "ask": "The camp at {A.n} is broken.",
				"say": "Then the road to {B.n} is yours as far as {A.n}. Past it, you are on your own.\n\nTake these. Red iron, from the last wagon that came through. Hal will know what to do with it."},
		], "reward": {"salt": 40, "items": [["red_iron", 4], ["bandage", 2]], "rep": 2}},
	"well": {"title": "What Turns at the Bottom", "giver": "benedek", "at": "lanternwell", "after": "oilcraft",
		"pitch": "The well is low. If I am to keep making oil for your fires, I need ash-bloom, and a great deal of it.",
		"steps": [
			{"t": "gather", "item": "herb", "n": 10, "who": "benedek", "text": "Bring Benedek ten ash-bloom.", "ask": "Ash-bloom, as you asked.",
				"say": "Good. Good. Here: two measures of beacon oil, fresh rendered. And do not ask me what I heard turning at the bottom of the well last night. I do not know, and I would rather not."},
		], "reward": {"salt": 20, "items": [["beacon_oil", 2]], "rep": 2}},
	# The town quest lines: each tale opens the next when it is done (after: done_<tale>)
	"ferry1": {"title": "The Last Crossing", "giver": "ash_lena", "at": "gallowmere",
		"pitch": "Before the lake died, my husband rowed people out to the isles. His boat went down off Hrafnsey, <dir:R:wreck_hrafn_0:gallowmere> of here, across the sea. His log was aboard.",
		"steps": [
			{"t": "recover", "crate": "wreck_hrafn_0", "item": "ferry_log", "text": "Find the ferryman's wreck on the shore of Hrafnsey, <dir:R:wreck_hrafn_0:gallowmere> across the sea, and search it."},
			{"t": "talk", "who": "ash_lena", "text": "Bring the log to Lena at Gallowmere.", "ask": "His log. It was dry, under the seat.",
				"say": "His hand. Every crossing, every name, every fare. He wrote down the weather too, like it mattered to anyone.\n\nThe last page is not a crossing. It says: the chapel on the fen rings by itself at night. Someone must take the bell away, or it will call them all. Then nothing.", "take": ["ferry_log", 1]},
		], "reward": {"salt": 60, "items": [["cloth", 6], ["wood", 20]], "rep": 2}},
	"ferry2": {"title": "The Bell on the Fen", "giver": "ash_lena", "at": "gallowmere", "after": "done_ferry1",
		"pitch": "He wrote that the Drowned Chapel rings by itself, and that the bell calls the dead up out of the water. Will you go and take it down?",
		"steps": [
			{"t": "kill", "ruin": "isle_fen", "n": 8, "text": "Kill the drowned guarding the chapel on the Sunk Fen, <dir:R:isle_fen:gallowmere> across the sea."},
			{"t": "recover", "crate": "isle_fen_0", "item": "chapel_bell", "text": "Search the Drowned Chapel for its bell."},
			{"t": "talk", "who": "ash_lena", "text": "Bring the bell to Lena.", "ask": "The bell. It did not ring once on the way back.",
				"say": "Good. Then it is only a bell now.\n\nI will hang it at the edge of the dry lake, where the jetty was. If it rings, I will know it is only the wind.\n\nThere is one more page. He saw lights on the iron isle, and a door that opened with a key. He never went in. I would like to know what was there.", "take": ["chapel_bell", 1]},
		], "reward": {"salt": 80, "items": [["bandage", 3]], "rep": 3}},
	"ferry3": {"title": "What the Ferryman Saw", "giver": "ash_lena", "at": "gallowmere", "after": "done_ferry2",
		"pitch": "The iron isle, Cogwright, <dir:R:isle_cog:gallowmere> across the sea. He saw a lit door there. Find out what is behind it.",
		"steps": [
			{"t": "reach", "ruin": "isle_cog", "text": "Find the Engine Vault on Cogwright, <dir:R:isle_cog:gallowmere> across the sea."},
			{"t": "kill", "ruin": "isle_cog", "n": 10, "text": "Clear the Engine Vault of what keeps it."},
			{"t": "recover", "crate": "isle_cog_1", "item": "engine_key", "text": "Force the iron chest in the vault (it wants a pry bar)."},
			{"t": "talk", "who": "ash_lena", "text": "Tell Lena what you found.", "ask": "Engines, still turning. Nobody tends them. This key locked them.",
				"say": "Engines. He thought it was a church.\n\nKeep the key. Keep the boat too, and use it. He would have liked that someone still crosses.", "take": ["engine_key", 1]},
		], "reward": {"salt": 150, "items": [["coin", 6]], "rep": 4}},
	# The end of the road: after the ninth fire, Lena takes the fellowship down to the Tenth Hall
	"ferryway": {"title": "The Ferryman's Way", "giver": "ash_lena", "at": "gallowmere", "after": "done_main",
		"pitch": "Under Gallowmere there is a lake that has never had light on it. Aron rowed five men across it. One came back. Now the ninth fire burns, I can take you.",
		"steps": [
			{"t": "talk", "who": "ash_lena", "text": "Tell Lena you will go down.", "ask": "Take me across.",
				"say": "Then go to the Lake Stair, by the ninth fire. I will be waiting at the bottom with his boat and his lantern.\n\nAron used to say the far shore was a hall nobody built. He would not go past the boat. Neither will I."},
			{"t": "reach", "ruin": "lake_stair", "text": "Go to the Lake Stair by the ninth beacon, <dir:B:8:gallowmere> of Gallowmere. Lena waits below with the boat."},
			{"t": "reach", "ruin": "tenth_shore", "text": "Go down the Lake Stair, and cross the dark water with Lena."},
			{"t": "kill", "ruin": "tenth_hall", "n": 12, "text": "Something in the hall does not want you near the page. Hold your ground."},
			{"t": "page", "ruin": "tenth_page", "text": "Go to the page at the head of the table."},
		], "reward": {"salt": 200, "items": [["coin", 10]], "rep": 5}},
	"olives": {"title": "Salt for Olives", "giver": "orla", "at": "hesk",
		"pitch": "When I was a girl, ships came from Kalaja with olives. One of them never made it in. It lies on Kalaja's shore, <dir:R:wreck_kala_0:hesk> of here, across the sea.",
		"steps": [
			{"t": "recover", "crate": "wreck_kala_0", "item": "olive_cask", "text": "Search the wreck on Kalaja's shore, <dir:R:wreck_kala_0:hesk> across the sea."},
			# (polish pass: one of six "fetch it from a wreck" tales; this one is a choice)
			{"t": "choose", "item": "olive_cask", "text": "Bring the cask to Orla, who remembers the ships, or sell it to Marro the Factor, who knows what sixty-year olives fetch.",
				"opts": [
					{"who": "orla", "ask": "One cask, still sealed.", "rep": ["hesk", 2],
						"say": "Sealed with pitch, and stamped with the keep's mark. My father paid three salt a cask for these.\n\nThe keep sold them to keep its garrison fed. I wonder who it was feeding all those years, after the ships stopped."},
					{"who": "hesk_marro", "ask": "A cask from the olive ship. Still sealed. What will you give?", "give": [["coin", 6]],
						"say": "Kalaja olives, under the keep's own stamp. There is a house in Saltreach that will pay anything for these.\n\nOrla will not thank you. She has been telling that story since before I came. Here. And if she asks, I found it."},
				]},
		], "reward": {"salt": 70, "items": [["stew", 2]], "rep": 2}},
	"keep": {"title": "The Garrison of the Old Keep", "giver": "orla", "at": "hesk", "after": "done_olives",
		"pitch": "The Old Keep on Kalaja had a garrison waiting for an enemy that never came. Go and see who is still standing watch.",
		"steps": [
			{"t": "reach", "ruin": "isle_kala", "text": "Find the Old Keep on Kalaja, <dir:R:isle_kala:hesk> across the sea."},
			{"t": "kill", "ruin": "isle_kala", "n": 10, "text": "Relieve the Old Keep's watch. They will not stand down."},
			{"t": "recover", "crate": "isle_kala_1", "item": "keep_roll", "text": "Search the keep for its muster roll."},
			{"t": "talk", "who": "orla", "text": "Bring the roll to Orla.", "ask": "They were all present. Every day, for sixty years.",
				"say": "Sixty years at their posts, and the enemy was the night all along. It came from behind them.\n\nI will sell copies of this roll at the Crossing. People should know their names.", "take": ["keep_roll", 1]},
		], "reward": {"salt": 120, "items": [["coin", 4]], "rep": 3}},
	# The Guild Post (0.50, WPost): once the Engine Vault is open, Orla wants its spare engine blocks for riders
	"guild_post": {"title": "The Guild Post", "giver": "orla", "at": "hesk", "after": "done_ferry3",
		"pitch": "Lena says the engines on Cogwright still turn. Then whoever kept them cast spares. Bring me three blocks, and I will put riders on the road.",
		"steps": [
			{"t": "recover", "crate": "isle_cog_1", "item": "vault_engines", "text": "Search the iron chest in the Engine Vault on Cogwright, <dir:R:isle_cog:hesk> across the sea, for spare engine blocks."},
			{"t": "talk", "who": "orla", "text": "Bring the blocks to Orla at the Crossing, by sea and road. They will not pass a waystone.", "ask": "Three engine blocks, crated. Someone cast them by hand.",
				"say": "Three wagons took me thirty years. Three of these will do a day's road by noon.\n\nThe Guild will pay for the horses. Come to my yard by day, and my riders will bring goods to your fire.", "take": ["vault_engines", 1]},
		], "reward": {"salt": 60, "items": [["coin", 6]], "rep": 3}},
	"seairon": {"title": "Iron from the Sea", "giver": "hal", "at": "kiln",
		"pitch": "My forge is starving. There is good iron in the wrecks off Cogwright, <dir:R:wreck_cog_1:kiln> across the sea. Ship iron rusts only on the skin.",
		"steps": [
			# (polish pass: a fetch tale given a fight of its own: the hull is not empty)
			{"t": "nest", "crate": "wreck_cog_1", "text": "Something has nested in the hull of the wreck off Cogwright, <dir:R:wreck_cog_1:kiln> across the sea. Burn it out."},
			{"t": "recover", "crate": "wreck_cog_1", "item": "sea_iron", "text": "Search the burnt-out hull for its iron."},
			{"t": "talk", "who": "hal", "text": "Bring the sea iron to Old Hal.", "ask": "Ship iron, as you asked.",
				"say": "Look at that. Rust on the skin and sound underneath, like I said.\n\nThis will make a good blade, or a better hinge. I will give you one of the first things I make with it.", "take": ["sea_iron", 1]},
		], "reward": {"salt": 60, "items": [["scrap", 20], ["prybar", 1]], "rep": 2}},
	"saga": {"title": "Names on the Stones", "giver": "ione", "at": "mourners", "after": "done_seal",
		"pitch": "The dead tell me there are stones on Hrafnsey with names cut into them. Names nobody has said in a hundred years. Bring me one.",
		"steps": [
			{"t": "reach", "ruin": "isle_hrafn", "text": "Find the Saga Stones on Hrafnsey, <dir:R:isle_hrafn:mourners> across the sea."},
			{"t": "kill", "ruin": "isle_hrafn", "n": 8, "text": "Kill what guards the stones."},
			{"t": "recover", "crate": "isle_hrafn_0", "item": "saga_rubbing", "text": "Search by the stones for something to take the names on."},
			{"t": "talk", "who": "ione", "text": "Bring the names to Ione.", "ask": "Charcoal on cloth. These were cut into the tallest stone.",
				"say": "I will read them out tonight, one at a time, slowly. The dead like to hear the old names. It reminds them there were people before the night, and there will be people after it.", "take": ["saga_rubbing", 1]},
		], "reward": {"salt": 90, "items": [["beacon_oil", 1]], "rep": 3}},
	"moss": {"title": "The Fen Cure", "giver": "tamsin", "at": "saltreach",
		"pitch": "A wound that will not close is closing too many of my patients. There is a moss on the Sunk Fen, <dir:R:wreck_fen_0:saltreach> across the sea. The old books swear by it.",
		"steps": [
			{"t": "recover", "crate": "wreck_fen_0", "item": "fen_moss", "text": "Search the wreck on the Sunk Fen's shore, <dir:R:wreck_fen_0:saltreach> across the sea, where the moss grows thick."},
			{"t": "talk", "who": "tamsin", "text": "Bring the moss to Tamsin at Saltreach.", "ask": "Fen moss, damp still.",
				"say": "That is it. Grey-green, and it smells of nothing at all.\n\nGive me an hour. There. A dressing of it, the first. Wren on the wall at Cinderwick has had a bite in her arm since the thaw, and it will not close. Take it to her before it costs her the arm.", "take": ["fen_moss", 1], "give": [["salve", 1]]},
			# (polish pass: a fetch tale that ends with someone to help, not a counter)
			{"t": "deliver", "item": "salve", "who": "wren", "text": "Carry Tamsin's moss dressing to Wren on the wall at Cinderwick.", "ask": "From Tamsin at Saltreach. Fen moss. Hold still.",
				"say": "It stings. Good. Nothing has stung in a month; I thought the arm was already gone.\n\nTell Tamsin I will carry her salt for a year. Tell her I said it in front of you."},
		], "reward": {"salt": 50, "items": [["salve", 3], ["bandage", 3]], "rep": 2}},
	"lens": {"title": "A Lamp Across the Water", "giver": "aud", "at": "lastlight",
		"pitch": "The Old Keep on Kalaja had a lamp room. Its lens could throw light ten miles over water. Mine is cracked, and the night is getting closer.",
		"steps": [
			{"t": "recover", "crate": "isle_kala_0", "item": "lamp_lens", "text": "Search the Old Keep on Kalaja, <dir:R:isle_kala:lastlight> across the sea, for its lamp lens."},
			{"t": "talk", "who": "aud", "text": "Bring the lens to Aud at Lastlight.", "ask": "The lens. Not a scratch on it.",
				"say": "Look at it. Hold it to the sun and it throws a spot you could not look at.\n\nTonight the lamp will be seen from the sea. If anyone is still out there, they will know where the shore is. And so will everything else. Stay the night with me.", "take": ["lamp_lens", 1]},
			# (polish pass: a fetch tale that ends by keeping what was fetched)
			{"t": "watch", "at": "lastlight", "n": 6, "text": "Keep Lastlight through the new lamp's first night: put down six of what comes to the light."},
			{"t": "talk", "who": "aud", "text": "Speak with Aud at dawn.", "ask": "The lamp held.",
				"say": "It held. And at the turn of the night, a light answered from the water, far out. Only once.\n\nI do not know who. But someone out there knows where the shore is now."},
		], "reward": {"salt": 100, "items": [["oil", 4]], "rep": 3}},
	"coal": {"title": "The Coal Ship", "giver": "gorm", "at": "emberhollow",
		"pitch": "My grandfather's coal ship went down off Cogwright. There was a chart aboard showing where the good seam was. With it I could keep these fires lit for a generation.",
		"steps": [
			{"t": "recover", "crate": "wreck_cog_0", "item": "coal_chart", "text": "Search the wreck off Cogwright, <dir:R:wreck_cog_0:emberhollow> across the sea, for the coal chart."},
			{"t": "talk", "who": "gorm", "text": "Bring the chart to Gorm at Emberhollow.", "ask": "The chart. Coal, it says, here.",
				"say": "On Cogwright itself. So that is what fed the engines.\n\nI will send men when the sea is calm. You have done the hollow a great service, and it will not forget.", "take": ["coal_chart", 1]},
		], "reward": {"salt": 90, "items": [["coin", 3], ["torchwood", 4]], "rep": 3}},
	# The far lands' own tales (0.33): each land's people tell two, the second opening when the first is done.
	# Their places differ from world to world: "pick" names a land's kind of place, and {A}, {A.n} in the words
	# stand for the one nearest the teller (see story()).
	"frost1": {"title": "The Law-Staff", "giver": "sigrun", "at": "hearthholm", "pick": {"A": ["frost", "raventree"]},
		"pitch": "When the Thing-field fell, the last law-speaker hung his staff in a raven tree, {A.n}, <dir:R:{A}:hearthholm> of here, so the dead would not take it. I would speak the law again. I need the staff.",
		"steps": [
			{"t": "reach", "ruin": "{A}", "text": "Find {A.n}, <dir:R:{A}:hearthholm> of Hearthholm."},
			{"t": "recover", "crate": "{A}_0", "item": "law_staff", "text": "Search {A.n} for the law-speaker's staff."},
			{"t": "talk", "who": "sigrun", "text": "Bring the staff to Sigrun at Hearthholm.", "ask": "The staff. The ravens let me take it.",
				"say": "They knew it was not theirs. Ravens keep better law than men.\n\nOne thing is missing. The law is sworn on a ring, and the ring went into a barrow with the last man who wore it. Eydis at Rimefold knows the barrows. Ask her.", "take": ["law_staff", 1]},
		], "reward": {"salt": 80, "items": [["ice_iron", 3]], "rep": 3}},
	"frost2": {"title": "The Oath-Ring", "giver": "eydis", "at": "rimefold", "after": "done_frost1", "pick": {"B": ["frost", "barrow"]},
		"pitch": "Sigrun sent you. The ring is in {B.n}, <dir:R:{B}:rimefold> of here. Its dead do not like the forge, and they will not like you.",
		"steps": [
			{"t": "reach", "ruin": "{B}", "text": "Find {B.n}, <dir:R:{B}:rimefold> of Rimefold."},
			{"t": "recover", "crate": "{B}_0", "item": "oath_ring", "text": "Go down into {B.n} and take the oath-ring from its chest."},
			{"t": "talk", "who": "sigrun", "text": "Bring the oath-ring to Sigrun at Hearthholm.", "ask": "The ring. It was cold through my glove.",
				"say": "It always was. On the next clear day I will stand on the Thing-field and speak the law, the whole of it, from memory. The dead may listen if they like.\n\nTake this. It is from the town's own chest. We do not give it lightly.", "take": ["oath_ring", 1]},
		], "reward": {"salt": 120, "items": [["fittings_storied", 1], ["coin", 4]], "rep": 4}},
	"quiet1": {"title": "Stored Light", "giver": "wenna", "at": "lenscamp", "pick": {"A": ["quiet", "archive"]},
		"pitch": "Cogwright paid me to find a jar of stored light. There is one in {A.n}, <dir:R:{A}:lenscamp> of the camp, if the archive still keeps it. I never had the nerve to go down.",
		"steps": [
			{"t": "reach", "ruin": "{A}", "text": "Find {A.n}, <dir:R:{A}:lenscamp> of Lens Camp."},
			{"t": "recover", "crate": "{A}_0", "item": "stored_light", "text": "Go down into {A.n} and find the jar of stored light."},
			{"t": "talk", "who": "wenna", "text": "Bring the jar to Wenna at Lens Camp.", "ask": "The jar. It is warm, and it glows when you cover it.",
				"say": "So it is real. Thirty years I said it was.\n\nI will not sell it to Cogwright. I will keep it by my bed. Teodor has been asking after you. Something about his teacher.", "take": ["stored_light", 1]},
		], "reward": {"salt": 80, "items": [["lens_glass", 3]], "rep": 3}},
	"quiet2": {"title": "The Teacher's Loupe", "giver": "teodor", "at": "lenscamp", "after": "done_quiet1", "pick": {"B": ["quiet", "sleepers"]},
		"pitch": "My teacher went into {B.n}, <dir:R:{B}:lenscamp> of here, to cut one last lens. He did not come out. I would like his loupe. It is the only thing he never lent me.",
		"steps": [
			{"t": "reach", "ruin": "{B}", "text": "Find {B.n}, <dir:R:{B}:lenscamp> of Lens Camp."},
			{"t": "nest", "ruin": "{B}", "text": "Something has nested where he lay. Burn it out."},
			{"t": "recover", "crate": "{B}_0", "item": "teacher_loupe", "text": "Search {B.n} for the teacher's loupe."},
			{"t": "talk", "who": "teodor", "text": "Bring the loupe to Teodor at Lens Camp.", "ask": "His loupe. The glass is not even scratched.",
				"say": "Of course not. He would sooner have scratched his eye.\n\nThank you. I will grind you something with it one day. For now, take this. He would want it used, not kept.", "take": ["teacher_loupe", 1]},
		], "reward": {"salt": 120, "items": [["fittings_storied", 1], ["coin", 4]], "rep": 4}},
	"domes1": {"title": "Dren's Pay Roll", "giver": "brann", "at": "hatchpost", "pick": {"A": ["domes", "bunker"]},
		"pitch": "Dren paid the dome-builders from a strongroom in {A.n}, <dir:R:{A}:hatchpost> of here. The last pay never went out. My grandmother's name is on that roll.",
		"steps": [
			{"t": "reach", "ruin": "{A}", "text": "Find {A.n}, <dir:R:{A}:hatchpost> of Hatch Post."},
			{"t": "recover", "crate": "{A}_0", "item": "pay_roll", "text": "Go into {A.n} and search its strongroom for the pay roll."},
			{"t": "talk", "who": "brann", "text": "Bring the roll to Brann at Hatch Post.", "ask": "The roll, and no pay with it.",
				"say": "The pay I never expected. The roll I did. There. Hatch, Ada. Forty days owing.\n\nMira wants a word with you. She has been looking at the trenches again.", "take": ["pay_roll", 1]},
		], "reward": {"salt": 80, "items": [["dome_steel", 3]], "rep": 3}},
	"domes2": {"title": "The Gun-Layer's Book", "giver": "mira", "at": "hatchpost", "after": "done_domes1", "pick": {"B": ["domes", "trench"]},
		"pitch": "The battery trench at {B.n}, <dir:R:{B}:hatchpost> of the post, still has its gun-layer's book. It says which shells are duds. I would like to stop guessing.",
		"steps": [
			{"t": "reach", "ruin": "{B}", "text": "Find {B.n}, <dir:R:{B}:hatchpost> of Hatch Post."},
			{"t": "recover", "crate": "{B}_0", "item": "layers_book", "text": "Search {B.n} for the gun-layer's book."},
			{"t": "talk", "who": "mira", "text": "Bring the book to Mira at Hatch Post.", "ask": "The book. Every shell, every row, ticked or crossed.",
				"say": "Ticked is sound, crossed is a dud. Somebody kept this to the last day.\n\nNow we can clear the trenches without losing hands. Take this, with the post's thanks.", "take": ["layers_book", 1]},
		], "reward": {"salt": 120, "items": [["fittings_storied", 1], ["coin", 4]], "rep": 4}},
	"sun1": {"title": "Twelve Bells", "giver": "asha", "at": "hanging", "pick": {"A": ["sun", "bonearch"]},
		"pitch": "Twelve beasts, twelve bells, lost on the Long Road. The drovers say one bell hangs from {A.n}, <dir:R:{A}:hanging> of here. I want it back.",
		"steps": [
			{"t": "reach", "ruin": "{A}", "text": "Find {A.n}, <dir:R:{A}:hanging> of the Hanging Town."},
			{"t": "recover", "crate": "{A}_0", "item": "caravan_bell", "text": "Search {A.n} for the caravan bell."},
			{"t": "talk", "who": "asha", "text": "Bring the bell to Asha at the Hanging Town.", "ask": "One bell. It still has your mark on it.",
				"say": "My mother's mark. That was the lead beast's bell.\n\nEleven more are out there. One is enough for now. Tobiah has been asking for you. He says the rock is talking about a cistern.", "take": ["caravan_bell", 1]},
		], "reward": {"salt": 80, "items": [["sunglass", 3]], "rep": 3}},
	"sun2": {"title": "The Singing Cistern", "giver": "tobiah", "at": "hanging", "after": "done_sun1", "pick": {"B": ["sun", "cistern"]},
		"pitch": "The rock tells me {B.n}, <dir:R:{B}:hanging> of here, is singing. A dry cistern should not sing. Go down and stop it, and take what you find to Marah at Shadewell. She keeps the cisterns.",
		"steps": [
			{"t": "reach", "ruin": "{B}", "text": "Find {B.n}, <dir:R:{B}:hanging> of the Hanging Town."},
			{"t": "nest", "ruin": "{B}", "text": "Something sings in the cistern's dust. Burn out its nest."},
			{"t": "recover", "crate": "{B}_0", "item": "cistern_seal", "text": "Search the cistern's store for its keeper's seal."},
			{"t": "talk", "who": "marah", "text": "Bring the seal to Marah at Shadewell.", "ask": "A cistern-keeper's seal. The cistern has stopped singing.",
				"say": "This was my grandmother's sister's cistern. She sealed it when it ran dry, and walked here with nothing.\n\nWater first, then trade. That is the law. Drink, then take this.", "take": ["cistern_seal", 1]},
		], "reward": {"salt": 120, "items": [["fittings_storied", 1], ["coin", 4]], "rep": 4}},
	"steppe1": {"title": "Kestrel's Father", "giver": "kestrel", "at": "stillwater", "pick": {"A": ["steppe", "lonetree"]},
		"pitch": "My father rode out to the Spine and did not come back. They found his cat by {A.n}, <dir:R:{A}:stillwater> of here. His saddle-bag was not on it.",
		"steps": [
			{"t": "reach", "ruin": "{A}", "text": "Find {A.n}, <dir:R:{A}:stillwater> of Stillwater."},
			{"t": "recover", "crate": "{A}_0", "item": "rider_bag", "text": "Search {A.n} for the rider's saddle-bag."},
			{"t": "talk", "who": "kestrel", "text": "Bring the saddle-bag to Kestrel at Stillwater.", "ask": "His saddle-bag. There is a rag tied to the tree, too.",
				"say": "He tied one every time he passed. So he got that far.\n\nI will still ride to the Spine. But not alone, and not yet. Doran at Hornring knew him. He would want to hear this.", "take": ["rider_bag", 1]},
		], "reward": {"salt": 80, "items": [["steppe_horn", 3]], "rep": 3}},
	"steppe2": {"title": "The Stolen Bell", "giver": "doran", "at": "hornring", "after": "done_steppe1", "pick": {"B": ["steppe", "kurgan"]},
		"pitch": "Kestrel's father carried a bell from my posts, to find his way home. The guard of {B.n}, <dir:R:{B}:hornring> of here, took it down into the mound. Bring it back up.",
		"steps": [
			{"t": "reach", "ruin": "{B}", "text": "Find {B.n}, <dir:R:{B}:hornring> of Hornring."},
			{"t": "recover", "crate": "{B}_0", "item": "post_bell", "text": "Go down into {B.n} and take back the bell."},
			{"t": "talk", "who": "doran", "text": "Bring the bell to Doran at Hornring.", "ask": "Your bell. It rang once, on the way out of the mound.",
				"say": "Then it knew it was going home.\n\nI will hang it on the post nearest Stillwater. Kestrel can hear it from there. Take this, with the ring's thanks.", "take": ["post_bell", 1]},
		], "reward": {"salt": 120, "items": [["fittings_storied", 1], ["coin", 4]], "rep": 4}},
	# The near isles' own people (0.36, WIsleFolk): each tale asks something besides a fetch. A tale told at one of
	# their dwellings is only offered where the world found room for it.
	"croft1": {"title": "The Mainland", "giver": "solveig", "at": "croft",
		"pitch": "Ketil wants the mainland. He has wanted it since he could walk. I am too old to row him, and he is too young to row himself past what lives in the water.\n\nTake him across in your boat, to the old pier on the waste's shore, <dir:R:pier_hrafn:croft> of here. Keep him close. Then let him go.",
		"steps": [
			{"t": "reach", "ruin": "pier_hrafn", "with": "ketil", "flag": "ketil_left", "text": "Take Ketil across the sea in your boat to the old pier on the waste's shore, <dir:R:pier_hrafn:croft> of Keeper's Croft. Keep him close: he will not swim, and he waits where you leave him."},
			{"t": "talk", "who": "maud", "text": "Ketil walked on toward Cinderwick. Ask Maud whether he came in.", "ask": "A boy from Hrafnsey. Ketil. Did he come in?",
				"say": "He did, with his boots full of water and his eyes as big as plates. He asked how many people live here, and then he counted them.\n\nWe will find him work. He wrote this for his grandmother. Carry it back across, would you? Nobody here crosses.", "give": [["ketil_letter", 1]]},
			{"t": "talk", "who": "solveig", "text": "Carry Ketil's letter back to Solveig at Keeper's Croft on Hrafnsey.", "ask": "A letter from Ketil. He reached Cinderwick.",
				"say": "Read it to me. My eyes are for the sea, not for his spelling.\n\nWalls. He says they have walls, and a fire in the middle, and a woman called Maud who shouts. Good. Good.\n\nTake my father's oil. I was keeping it for the lamp on the point, and nobody is going to light the lamp on the point.", "take": ["ketil_letter", 1]},
		], "reward": {"salt": 80, "items": [["oil", 6], ["fittings_fine", 1]], "rep": 2}},
	"cove1": {"title": "The Wages of the Drowned", "giver": "nell", "at": "cove",
		"pitch": "The little ship on our strand, <dir:R:wreck_kala_1:cove> of the cove. Every night her crew come up out of the water for their wages, and every night Gaffer will not go near her.\n\nHold her for one night, till the dawn, and we can strip her by day. I will make it worth it.",
		"steps": [
			{"t": "reach", "ruin": "wreck_kala_1", "text": "Go to the little wreck on Kalaja's strand, <dir:R:wreck_kala_1:cove> of Brine Cove."},
			{"t": "watch", "ruin": "wreck_kala_1", "n": 8, "text": "Hold the little wreck through the night: kill 8 of her drowned crew as they come up for their wages. It holds at dawn."},
			{"t": "talk", "who": "nell", "text": "Tell Nell at Brine Cove that the wreck held till dawn.", "ask": "The little ship held till dawn. Her crew are back in the water.",
				"say": "I watched from the cove. I have never seen the strand so busy, or so quiet after.\n\nWe will strip her today. This is your share, and it is a fair one. I did the counting, not Gaffer."},
		], "reward": {"salt": 70, "items": [["scrap", 20], ["cloth", 6], ["coin", 3]], "rep": 2}},
	"cove2": {"title": "The Olive Ship's Book", "giver": "gaffer", "at": "cove", "after": "done_cove1",
		"pitch": "You held the little one. Good. Now the big one, the olive ship, <dir:R:wreck_kala_0:cove> of here. Her master kept a book, and the book says things about a lamp on this strand that I would rather the sea kept.\n\nBring it to me. Unread, if you have any sense. I will pay better than anyone else will.",
		"steps": [
			{"t": "recover", "crate": "wreck_kala_0", "item": "olive_manifest", "text": "Search the olive ship on Kalaja's strand, <dir:R:wreck_kala_0:cove> of Brine Cove, for her master's book."},
			{"t": "choose", "item": "olive_manifest", "text": "The master's last page says a lamp was lit on Brine Cove the night she struck, and that the keeper of Hrafnsey drowned rowing out to her. Give the book to Gaffer Brine to burn, or give it to Nell to send across the water to Solveig at Keeper's Croft.",
				"opts": [
					{"who": "gaffer", "ask": "Here is the olive ship's book. Burn it.", "flag": "cove_burned", "give": [["coin", 10], ["fittings_storied", 1]],
						"say": "Into the stove with it. There. Sixty years, and it burns in a minute.\n\nYou did right by the cove. The cove will remember. Take this, and do not tell Nell what it cost."},
					# Told: Nell sends the book over with the next eel-boat, and Solveig's answer comes back by letter at dawn
					# (WQuests.letters), with her father's beacon oil. No crossing of the whole sea for it.
					{"who": "nell", "ask": "Send this to Solveig at Keeper's Croft. She should read the last page.", "flag": "cove_told", "give": [["salve", 1]],
						"say": "The olive ship's book. You read it, then. So did I, when I was twelve, and Gaffer took it off me.\n\nThe eel-boat goes over to Hrafnsey at first light. I will put it in Solveig's hands myself, and I will not let Gaffer see me go. Her answer will come back with the boat.\n\nHere. For your trouble. It is the only thing on this strand that was never anyone else's."},
				]},
		], "reward": {"salt": 60, "items": [], "rep": 2}},
	# The Rag-Bag (WAirship, canon 26 December 2026): once a pilgrim has finished a near isle (its heart searched and
	# its lost book found, in any order), Gaffer has the Wrights' Lift-Book for them, for a price
	"cove_lift": {"title": "The Wrights' Lift-Book", "giver": "gaffer", "at": "cove", "after_any": ISLE_DONE,
		"pitch": "You saw one isle through. See the rest from above.\n\nThe Castellan up the hill had the Wrights make him a bag that flew, on a rope over the keep, so his lookout could see what was coming. The garrison laughed. A gale took it. I found their book in an olive dome, with what was left of the bag.\n\nIt is yours for ten scrap. Fair is fair.",
		"steps": [
			{"t": "gather", "item": "scrap", "n": 10, "who": "gaffer", "text": "Bring Gaffer Brine at Brine Cove ten scrap for the Wrights' Lift-Book.", "ask": "Ten scrap, for the Wrights' book.",
				"say": "Here. Mind the pages; the olives got at them.\n\nFive parts, made at a bench. A hull, a bag, rope, a burner and a screw to push it. It goes where the wind goes. It does not carry cargo, so do not ask it to.\n\nRead it, and the whole fellowship knows it.", "give": [["book_lift", 1]]},
		], "reward": {"salt": 20, "items": [], "rep": 1}},
	"stilts1": {"title": "Old Mossback", "giver": "osk", "at": "stilts",
		"pitch": "Something takes my eel-traps, line and stake and all. Old Mossback, the fen calls it, though the fen calls everything something.\n\nIt lies in the deep channel <dir:R:fen_channel:stilts> of my house. Take a boat out over it and it will come up to see what you are. Then kill it, if you can. I cannot.",
		"steps": [
			{"t": "kill", "ruin": "fen_channel", "beast": "mossback", "n": 1, "text": "Take a boat out over the deep channel <dir:R:fen_channel:stilts> of the Stilt House, and kill Old Mossback when it rises."},
			{"t": "talk", "who": "osk", "text": "Tell Brother Osk at the Stilt House that Old Mossback is dead.", "ask": "Old Mossback is dead. It went down slowly.",
				"say": "I felt the water go still from here. Thirty years I have listened to it turning over down there.\n\nThe fen will find something else to call by that name. It always does. But not this year. Take these. I made them from the moss, the way the chapel used to."},
		], "reward": {"salt": 90, "items": [["salve", 4], ["fittings_storied", 1]], "rep": 2}},
	# The far camps' and towns' late-comers (0.36)
	"corra1": {"title": "The Lamp-Mother's Captain", "giver": "corra", "at": "lenscamp", "lane": "quiet",
		"pitch": "My great-grandmother sailed on the Lamp-Mother. She came ashore. The captain did not. He is still at her wheel, on the strand <dir:R:fleet_flagship:lenscamp> of the camp, and he keeps her log.\n\nYou want the log for your fire. I want his ring. Bring me both stories back, and the ring.",
		"steps": [
			{"t": "reach", "ruin": "fleet_flagship", "text": "Go down to the Lamp-Mother on the strand of Quietglass, <dir:R:fleet_flagship:lenscamp> of Lens Camp."},
			{"t": "kill", "ruin": "fleet_flagship", "beast": "drowned_captain", "n": 1, "text": "Face the Lamp-Mother's drowned captain, and beat him."},
			{"t": "recover", "crate": "fleet_flagship_0", "item": "captain_ring", "text": "Search the captain's chest on the Lamp-Mother for his ring."},
			{"t": "talk", "who": "corra", "text": "Bring the captain's ring to Corra at Lens Camp.", "ask": "His ring. He let go of the wheel at the end.",
				"say": "Then he can rest, and so can she.\n\nMy great-grandmother said he was kind, and very stubborn, and that he would not leave the ship until the Still Star was found. I suppose nobody told him.\n\nTake this. It came ashore with her.", "take": ["captain_ring", 1]},
		], "reward": {"salt": 110, "items": [["lens_glass", 3], ["fittings_storied", 1]], "rep": 3}},
	"skald1": {"title": "The Burnt Hall", "giver": "brynja", "at": "hearthholm", "pick": {"A": ["frost", "longhouse"]},
		"pitch": "My teacher kept nine hundred names in {A.n}, <dir:R:{A}:hearthholm> of here, before the dead came in and sat at his benches. He cut the hardest verses into the frame of his harp, so they would outlast him.\n\nThey did. He did not. Bring me the harp.",
		"steps": [
			{"t": "reach", "ruin": "{A}", "text": "Find {A.n}, <dir:R:{A}:hearthholm> of Hearthholm."},
			{"t": "kill", "ruin": "{A}", "n": 8, "text": "The dead still sit at the benches of {A.n}. Clear the hall."},
			{"t": "recover", "crate": "{A}_0", "item": "skald_harp", "text": "Search {A.n} for the skald's harp."},
			{"t": "talk", "who": "brynja", "text": "Bring the harp to Brynja at Hearthholm.", "ask": "The harp. The verses are still in the frame.",
				"say": "Four hundred names. I can read four hundred names in this. I thought them gone.\n\nYours goes in too, at the end, where he would have put it. Take this from the hall's chest."},
		], "reward": {"salt": 100, "items": [["ice_iron", 3], ["fittings_storied", 1]], "rep": 3}},
	"sabri1": {"title": "The Mirror-Fire by Night", "giver": "sabri", "at": "hanging",
		"pitch": "The mirror-fire on the rim should burn by night, so the caravans can find the town. Every time I light it, the forms climb up to put it out.\n\nStand on the rim with me for one night. Keep them off it till dawn, and it will burn every night after, because they will have learned.",
		"steps": [
			{"t": "watch", "at": "hanging", "n": 10, "text": "Keep the Hanging Town through the night while Sabri tends the mirror-fire: kill 10 enemies within sight of it."},
			{"t": "talk", "who": "sabri", "text": "Tell Sabri the mirror-fire burned till dawn.", "ask": "The fire burned all night.",
				"say": "Two caravans came in by the rim before the sun was up. Two. Asha cried, and then she said it was the dust.\n\nTake this, from the mirror's stores. It burns again tonight."},
		], "reward": {"salt": 110, "items": [["sunglass", 3], ["fittings_storied", 1]], "rep": 3}},
	# Hob the Round-Walker's tales (0.37, WWayfarer): told at whichever station of the Round he stands by, each going
	# out to the next land's station; he walks on ahead to the station after as each is taken up, and hears its end
	# there, so the Round is walked once round and never back. The first from the third fire; the second waits at the
	# Sleepers' Oak till five burn and the sea is open (0.38: the road to the fourth and fifth fires was long enough).
	"round1": {"title": "A Bead Short", "giver": "hob", "at": "round", "fires": 3,
		"pitch": "You walk the waste with your eyes open. So did the pilgrims of the Round, before the fires went out: six stations, one in every land, and a bead from each on a string.\n\nMy wife and I walked it forty times. Her string is one bead short. The second station is the Sunk Caravanserai in the dunes, <dir:R:rare_dunes:round> of here. The innkeeper kept the beads in her strongbox, and things live in the rooms under it now. Fetch me a bead.\n\nI will not wait here for it. I will walk on ahead to the third station, the Sleepers' Oak in the forest, <dir:R:rare_forest:round> of here, and you can bring it to me there. It is on your way round.",
		"steps": [
			{"t": "recover", "crate": "rare_dunes_0", "item": "round_bead", "text": "Search the strongbox in the gate-house of the Sunk Caravanserai, <dir:R:rare_dunes:round> of Hob, for a bead of the Round."},
			{"t": "talk", "who": "hob", "text": "Bring the bead to Hob, who has walked on ahead to the Sleepers' Oak in the forest.", "ask": "A bead from the Caravanserai's strongbox.",
				"say": "Sand-coloured, and the ring cut deep. That is the one. She lost hers in the dunes the year the wells went bad, and would not let me go back for it.\n\nThere. Five and one. The Oak is a good station; the spores keep off it, and so does most else. I will sit here a good while.\n\nThe next station is a hard one, and you have fires to light. When five of them burn and the sea is open, come back to the Oak, and I will tell you about the White Choir.", "take": ["round_bead", 1]},
		], "reward": {"salt": 50, "items": [["coin", 3], ["salve", 2]], "rep": 0}},
	"round2": {"title": "The Night at the White Choir", "giver": "hob", "at": "round", "after": "done_round1", "fires": 5,
		"pitch": "The fourth station is the White Choir on the Salt Flats, <dir:R:rare_salt:round> of here. The diggers stand in rows there, and on a clear night they come down off the pan. My wife held the Choir one night, dusk to dawn, so a caravan could cross. Nobody has held it since, and the caravans go the long way round.\n\nHold it for one night. I will walk on ahead to the fifth station, the Causeway of Doors in the marsh, <dir:R:rare_marsh:round> of here. Come and tell me there what they sang.",
		"steps": [
			{"t": "watch", "ruin": "rare_salt", "n": 8, "text": "Hold the White Choir on the Salt Flats, <dir:R:rare_salt:round> of Hob, through one night: kill 8 that come to it after dark. It holds at dawn."},
			{"t": "talk", "who": "hob", "text": "Tell Hob, who has walked on ahead to the Causeway of Doors in the marsh, that the White Choir held till dawn.", "ask": "The Choir held till dawn.",
				"say": "And what did they sing? The names of the stations, I expect. They always did, one after the other, and never got to the end.\n\nThe caravans will cross again. I told them so, as I came. This is the fifth, the Causeway: doors standing in the water, opening on nothing. I like it here."},
		], "reward": {"salt": 70, "items": [["salt_crystal", 4], ["bandage", 3]], "rep": 0}},
	"round3": {"title": "The Last Station", "giver": "hob", "at": "round", "after": "done_round2",
		"pitch": "The fifth station. My knees are slow on the Heights now; the stone is hot and I am old.\n\nThe last is the Glass Forge on the Basalt Heights, <dir:R:rare_basalt:round> of here. When the Round was walked the pilgrims hung their strings at the forge and went home. Take hers. Go on ahead and hang it there, with the others, where she would have. I will come up behind you, slowly, and be at the forge by the time it is hung.",
		"hands": [["round_string", 1]],
		"steps": [
			{"t": "reach", "ruin": "rare_basalt", "leave": ["round_string", 1], "left": "You hang the string on the forge's hook, among the others. Some of them have been there a hundred years.",
				"text": "Carry Hob's string of beads to the Glass Forge on the Basalt Heights, <dir:R:rare_basalt:round> of Hob, and hang it at the forge."},
			{"t": "talk", "who": "hob", "text": "Tell Hob, who has come up slowly behind you to the Glass Forge, that the string hangs there.", "ask": "Her string hangs at the forge, with the others.",
				"say": "With the others. Good. Then the Round is walked, the forty-first time, and I did not have to do the hard part.\n\nI will sit by it a while. A pedlar can sell from any station. Take these. I was keeping them for her."},
		], "reward": {"salt": 100, "items": [["fittings_storied", 1], ["coin", 6]], "rep": 0}},
	# The open sea's own (0.37, WOpenSea): Ronja Greywake, met on her barge out on the water toward the Bell-Wound.
	# Offered only where the world found room on the water for the ferry, the bell-buoy and the chapel.
	"ronja1": {"title": "The Ferry-Horn", "giver": "ronja", "at": "ferry",
		"pitch": "Ansel went down off the Bell-Wound in the spring, with his boat and the two lads who rowed for him. The sea gave nothing back.\n\nBut the old widows said the drowned of this water go to the Ebb Chapel at low tide, and take with them what they could not let go of. Ansel never let go of his horn in his life.\n\nFind the bell-buoy first, <dir:R:sea4_buoy:ferry> of here, and see if his name is on it. If it is, he is in the chapel.",
		"steps": [
			{"t": "reach", "ruin": "sea4_buoy", "text": "Sail to the Drowned Bell-Buoy, <dir:R:sea4_buoy:ferry> of the Grey Ferry, and look for Ansel's name on its float."},
			{"t": "recover", "crate": "sea4_chapel_0", "item": "ansel_horn", "text": "Ansel's name is cut fresh on the float, with a mark for the Ebb Chapel beside it. At low water, go to the chapel, <dir:R:sea4_chapel:ferry> of the ferry, and take his horn from its chest. His crew will be at the benches."},
			{"t": "talk", "who": "ronja", "flag": "sea4_vane", "text": "Bring Ansel's horn to Ronja Greywake on the Grey Ferry.", "ask": "Ansel's horn. It was in the chapel, with his crew sitting round it.",
				"say": "Give it here.\n\nHe blew this in every fog for twenty years, so the isles would know the ferry was coming. I will blow it once, for him, and then it goes on the mast.\n\nNow. His vane is no use to me with no second boat. I will fit it to yours: it finds the wind before you do, and you will feel it. And take my chart. The buoy, the chapel and the stack are on it, and a few things that are not on anyone else's.", "take": ["ansel_horn", 1]},
		], "reward": {"salt": 100, "items": [["ronja_chart", 1], ["fittings_storied", 1]], "rep": 2}},
	# The Still Star (0.39, WStillStar): after the Fleet Log, Lens Camp raises the light the Fleet sailed for, over three
	# tales: the lens and the panes from the sixth fire, the lamp's iron and its first night from the eighth; it stands
	# by the camp, and rises as each is done.
	"star1": {"title": "The Still Star", "giver": "corra", "at": "lenscamp", "after": "done_corra1", "fires": 6, "pick": {"A": ["quiet", "lenswork"]},
		"pitch": "You gave the captain his rest. Now give him what he was steering for.\n\nThe Still Star was a light the Order swore to raise here on Quietglass, so that ships could find the far shores by night. They drew it, they cut the stone for it, and then the fires went out and nobody came. The Fleet sailed sixty years for a star that was never lit.\n\nWe will light it. Teodor can finish a great lens if he has the blank the Order poured for it, and it never left {A.n}, <dir:R:{A}:lenscamp> of here. Teodor says someone still oils the wheels there. Go and see who.",
		"steps": [
			{"t": "reach", "ruin": "{A}", "text": "Find {A.n}, <dir:R:{A}:lenscamp> of Lens Camp."},
			{"t": "kill", "ruin": "{A}", "n": 6, "text": "Whatever keeps the wheels of {A.n} turning does not want them stopped. Clear the works."},
			{"t": "recover", "crate": "{A}_0", "item": "lens_blank", "text": "Search {A.n} for the Order's great lens blank."},
			{"t": "talk", "who": "teodor", "text": "Bring the lens blank to Teodor at Lens Camp.", "ask": "The Order's lens blank. It was still in its frame.",
				"say": "Look at the size of it. They poured this to be seen from the far shores, and then left it in the dark for a hundred years.\n\nI will grind it, and I will curse every hour of it. Corra has the camp digging the footing already, out on the edge where the ships will see it. Ask me again in the morning: the lamp room will want something of you.", "take": ["lens_blank", 1]},
		], "reward": {"salt": 110, "items": [["lens_glass", 3], ["fittings_storied", 1]], "rep": 3}},
	"star2": {"title": "Panes for the Lamp Room", "giver": "teodor", "at": "lenscamp", "after": "done_star1", "fires": 6,
		"pitch": "The lens is ground. Do not touch it.\n\nThe camp is raising the tower from the old towers' own stone; there is no shortage of that here. But the lamp room wants panes, thick ones, that will let the light out and keep the sea in. Lens glass. Six of it. The archives and the signs are full of it, and the Archivist's Hands that steal from you have pockets full of it too.",
		"steps": [
			{"t": "gather", "item": "lens_glass", "n": 6, "who": "teodor", "text": "Bring Teodor at Lens Camp six Lens Glass for the panes of the Still Star's lamp room (Quietglass's archives, signs and Hands have it).", "ask": "Lens glass for the panes.",
				"say": "Good. Clear all through, and not a bubble in it. I will cut the panes tonight.\n\nGo and tell Corra. She has been standing at the footing since dawn, and she will not come in to eat until somebody tells her it is going up."},
			{"t": "talk", "who": "corra", "text": "Tell Corra at Lens Camp that the panes are being cut.", "ask": "Teodor is cutting the panes.",
				"say": "Then it goes up. Look at them. Wenna has never carried a stone in her life.\n\nOne thing more, and Teodor will tell you what. When eight fires burn, come back to me with it, and we will light the Star. Not before: my great-grandmother said the Fleet would come to it when the sea was lit, and it is not lit enough yet."},
		], "reward": {"salt": 90, "items": [["coin", 5], ["salve", 2]], "rep": 3}},
	"star3": {"title": "The First Night of the Star", "giver": "corra", "at": "lenscamp", "after": "done_star2", "fires": 8,
		"pitch": "Eight fires burn across the water. The sea is as lit as it has been since the Fleet sailed.\n\nThe tower is up and the lens is in it. Teodor says the lamp wants a cage of ice iron, from the Frostmark's smiths, or the cold off the sea will crack it the first winter. Bring him that, and then stand at the Star's foot with me till dawn. The drowned will come up the strand for it, the way they came for every light the Fleet ever lit. Keep them off it, and it will burn every night after.",
		"steps": [
			{"t": "gather", "item": "ice_iron", "n": 4, "who": "teodor", "text": "Bring Teodor at Lens Camp four Ice Iron for the cage of the Still Star's lamp (the Frostmark's smiths, chests and errands have it).", "ask": "Ice iron for the lamp's cage.",
				"say": "It rings when you strike it, like their bells. Good. It will not crack.\n\nGo up to Corra. It is nearly dark."},
			{"t": "watch", "ruin": "star_site", "n": 10, "text": "Hold the Still Star by Lens Camp through its first night: kill 10 of the drowned who come up the strand for it. It holds at dawn."},
			{"t": "talk", "who": "corra", "text": "Tell Corra the Still Star burned till dawn.", "ask": "The Star burned till dawn.",
				"say": "I know. I did not sleep. Nobody did.\n\nAnd before the light came, they came in. The grey ships, all six, in a line out of the fog. They dropped anchor off the strand where the Lamp-Mother lies, and nobody stood on their decks. When the sun came up they were gone.\n\nThey found it. Sixty years late, but they found it. Take these. They came ashore with her, and she would want them to go to whoever lit the Star."},
		], "reward": {"salt": 160, "items": [["fittings_storied", 1], ["lens_glass", 4], ["coin", 8]], "rep": 4}},
	# The Ninth's Keepers (0.39, WHeralds): from the seventh fire the Mouth's heralds walk the Far Shores, the three
	# keepers of the ninth beacon it swallowed. Brynja keeps each one's name-plate at Hearthholm as it is brought (each
	# tale is handed in where it was given: Stefan, 26 December); with all three she goes south to Gallowmere, hangs them
	# on a post at the warden's gate and tells the Lay of the Ninth, and stands on the lip to say their names while the
	# ninth flame is kept.
	"keeper_frost": {"title": "The Bell-Keeper", "giver": "brynja", "at": "hearthholm", "fires": 7,
		"pitch": "The seventh fire took, and the Mouth sent out its heralds. You have seen the white lights walking the shores.\n\nThey are the ninth beacon's keepers. Three were in the tower the night the Mouth swallowed it: the bell-keeper, the oil-keeper and the lamplighter. Gallowmere cut their names out of every book, so that nobody would ask. The Mouth wears them now.\n\nThe bell-keeper walks our own Frostmark. Put him down, and bring me his name: it will be on his plate.\n\nI will keep the plates here until all three are home. Then I take them south, to Gallowmere, where they cut those names out of the books, and hang them at the warden's own gate.",
		"steps": [
			{"t": "kill", "ruin": "herald_frost", "beast": "herald_frost", "n": 1, "text": "Find Ebbe the Bell-Keeper on the Frostmark, where a thin white light stands over one of its places (he moves on every second dawn), and put him down."},
			{"t": "talk", "who": "brynja", "text": "Bring Ebbe's name-plate to Brynja at Hearthholm.", "ask": "Ebbe's name-plate. The bell-keeper is down.",
				"say": "Ebbe Harrow, bell-keeper of the Ninth. There. It hangs on my post until the others come, and then it goes to Corvin's gate.\n\nHe rang the bell for the lamp every dusk. My teacher's teacher heard it once, from the sea, and put it in a verse without knowing whose hand it was. Now I can put his name beside it.", "take": ["plate_ebbe", 1]},
		], "reward": {"salt": 100, "items": [["ice_iron", 3], ["coin", 3]], "rep": 2}},
	"keeper_sun": {"title": "The Oil-Keeper", "giver": "brynja", "at": "hearthholm", "fires": 7,
		"pitch": "The ninth beacon's oil-keeper walks the Sunward Reach. The water-traders have seen her, pouring out oil that is not there, and the dust stands up and sings where it falls.\n\nPut her down, and bring me her name-plate. I keep the names a town cannot afford to lose, and the keepers were the town of the ninth fire. Nobody else is left to keep theirs.\n\nBring it to me here. When all three are home, I take them to Gallowmere's gate. That is where her name was cut out; that is where it goes back up.",
		"steps": [
			{"t": "kill", "ruin": "herald_sun", "beast": "herald_sun", "n": 1, "text": "Find Mother Saltire the Oil-Keeper on the Sunward Reach, where a thin white light stands over one of its places (she moves on every second dawn), and put her down."},
			{"t": "talk", "who": "brynja", "text": "Bring Mother Saltire's name-plate to Brynja at Hearthholm.", "ask": "Mother Saltire's name-plate. The oil-keeper is down.",
				"say": "Saltire. Mother Saltire, oil-keeper of the Ninth. The Order wrote her as 'the old woman with the jars'. I will not.\n\nShe rendered every measure that ninth bowl ever burned. Benedek's father learned the measure from somebody. I think it was her.", "take": ["plate_saltire", 1]},
		], "reward": {"salt": 100, "items": [["sunglass", 3], ["coin", 3]], "rep": 2}},
	"keeper_steppe": {"title": "The Lamplighter of the Ninth", "giver": "brynja", "at": "hearthholm", "fires": 7,
		"pitch": "The ninth beacon's lamplighter walks the Pale Steppe, putting out lamps that are not there. The riders say the grass lies down where she has been.\n\nPut her down, and bring me her name-plate. She lit that bowl every night for thirty years. She should be remembered for that, and not for this.\n\nBring it to me here. When all three are home, I take them south; the names go back up where they were cut out.",
		"steps": [
			{"t": "kill", "ruin": "herald_steppe", "beast": "herald_steppe", "n": 1, "text": "Find Ottilie the Lamp-Keeper on the Pale Steppe, where a thin white light stands over one of its places (she moves on every second dawn), and put her down."},
			{"t": "talk", "who": "brynja", "text": "Bring Ottilie's name-plate to Brynja at Hearthholm.", "ask": "Ottilie's name-plate. The lamplighter is down.",
				"say": "Ottilie, lamplighter of the Ninth. Thirty years, and one night she did not come down the hill.\n\nThere. On the post, with the others. The children will ask who she was, and somebody will have to tell them. That is how a name is kept.", "take": ["plate_ottilie", 1]},
		], "reward": {"salt": 100, "items": [["steppe_horn", 3], ["coin", 3]], "rep": 2}},
	"lay1": {"title": "The Lay of the Ninth", "giver": "brynja", "at": "hearthholm", "after_all": ["done_keeper_frost", "done_keeper_sun", "done_keeper_steppe"],
		"pitch": "Three names on the post. Ebbe, Saltire, Ottilie: the keepers of the Ninth.\n\nI have made the lay. It is not long; it does not need to be. When you go up the hill to the last bowl, the Mouth will come up out of the dark to put it out, and it will be wearing what it swallowed. Let me stand on the lip and say their names to it. A thing that wears a name does not like to hear it said.\n\nAnd when it is done, the post. Corvin walks past it every morning and does not look. He may want it gone from his gate, or he may want it to stay. You carried the plates over the sea. You say where they hang.",
		"steps": [
			{"t": "talk", "who": "brynja", "flag": WHeralds.LIP_FLAG, "text": "Tell Brynja at Gallowmere that she may stand on the lip of the Mouth.", "ask": "Come to the lip, then. Say their names.",
				"say": "Corvin has said I may stand with his people. He did not look at the post when he said it. He will.\n\nI will be on the lip with Gallowmere before you are, and I will not step out of the light.\n\nGo and light it. When it breathes on the flame, I will answer it."},
			# The post with the keepers' names (WHeralds): it stays at Corvin's gate when Brynja goes home after the ninth,
			# or goes home with her to Hearthholm. Each pays its own way; where the post stands shows it.
			{"t": "choose", "item": "", "text": "Say where the keepers' names will hang once the ninth is lit: tell Corvin they stay at his gate in Gallowmere, where they were cut out, or tell Brynja to carry them home to Hearthholm, where names are kept.",
				"opts": [
					{"who": "corvin", "ask": "When the ninth burns, the keepers' names stay at your gate, Warden.", "flag": "names_gallowmere", "rep": ["gallowmere", 4],
						"give": [["beacon_oil", 1], ["fittings_rare", 1]],
						"say": "At my gate. Where my grandfather cut them out.\n\n... Yes. Let them stay. Let every child in Gallowmere walk past them and ask, and let someone tell them the truth for once. It will not be me at first. It will be, later.\n\nTake this. The last jar we hid, and something from the warden's chest. The ninth flame will want everything you have."},
					{"who": "brynja", "ask": "When the ninth burns, take the names home to Hearthholm.", "flag": "names_hearthholm", "rep": ["hearthholm", 4],
						"give": [["fittings_storied", 1], ["coin", 6]],
						"say": "Home, then. They will hang in the hall beside the law-staff, and the law-speakers will say them at every Thing, with the rest of our names. Gallowmere can come and read them if it wants to. It will have to cross the sea to do it.\n\nTake this. Hearthholm pays its debts to people who carry names."},
				]},
			{"t": "kindle", "beacon": 8, "text": "Kindle the Beacon of Stillness at the lip of the Mouth, with Brynja there to say the keepers' names, and keep it while the thing below comes up to put it out."},
		], "reward": {"salt": 150, "items": [["fittings_storied", 1], ["coin", 8]], "rep": 4}},
	# The shrine-bowl trials (WBowls): once eight fires burn, one of each Far Shore's people tells of its bowl,
	# another keeps its oil, and the coal is had by the bowl's own trial ("trial": WBowls/WTrials; the Frost Bowl's
	# vigil, the Sun Bowl's carry, the Horn Bowl's chase).
	"bowl_frost": {"title": "The Frost Bowl", "giver": "halvard", "at": "hearthholm", "fires": 8,
		"pitch": "So the eighth fire is yours, and now you want a coal. Sit. This takes a little telling.\n\nThe Order built a bowl beside the Ice Hall before Hearthholm had a wall. Every winter their keepers came over the sea, took one coal from it, and carried it home to the ninth fire. We fed the bowl between times. That was the whole bargain, and we kept it.\n\nNobody has fed it since the ninth went down. The cold things stand round it now, and they think it is theirs. Light it and they will come to put it out: the rime-walkers, the wights out of the vents, the raven masks. Last comes Hrimkell. He kept the bowl once. He keeps it still, his own way: he breathes on the flame, and only someone standing in its light will break the breath.\n\nOrm at Rimefold has the bowl-oil. He has kept it forty years. Go to him first.",
		"steps": [
			{"t": "talk", "who": "orm", "text": "Ask Orm at Rimefold for the Frost Bowl's oil.", "ask": "Halvard says you keep the bowl's oil.",
				"say": "I do. Forty years, two jars, and nobody to pour them. Here.\n\nOne for the bowl, and one for when it goes out the first time. It will. Stand close to it. The dark only puts out what is left alone.",
				"give": [["oil", 2]]},
			{"t": "trial", "land": "frost", "text": "Keep the Frost Bowl's flame beside the Ice Hall on the Frostmark until it holds, and take its coal."},
			{"t": "choose", "item": "", "text": "Tell Halvard at Hearthholm or Orm at Rimefold that the Frost Bowl burns. Whoever hears it first will feed the bowl from now on: Hearthholm, as the old bargain was, or Rimefold, which kept its oil.",
				"opts": [
					{"who": "halvard", "ask": "The Frost Bowl burns. Hrimkell is down. Hearthholm should feed it, as the bargain was.", "flag": "bowlkeep_frost",
						"give": [["fittings_storied", 1], ["ice_iron", 4]],
						"say": "Then the old bargain is kept once more, and by a stranger. My grandfather would not have believed it.\n\nCarry the coal close, and get it on a boat before dark if you can. The cold things will follow it to the water. They know it is leaving.\n\nTake this. Glacier iron, and a fitting I made for nobody in particular. Now it is for you"},
					{"who": "orm", "ask": "The Frost Bowl burns. Rimefold kept its oil forty years. Let Rimefold feed it.", "flag": "bowlfed_frost", "rep": ["rimefold", 4],
						"give": [["oil", 2], ["ice_iron", 2]],
						"say": "Rimefold? Halvard will not like that. Good. Let him not like it.\n\nWe will carry oil out to it every new moon, the old way, and stand with it until it takes. If you ever want a coal from it again, you will find it fed and waiting for you. No oil wanted. Just stand close.\n\nTake these two jars back. You have earned more than the bowl has."},
				]},

		], "reward": {"salt": 120, "items": [], "rep": 3}},
	"bowl_sun": {"title": "The Sun Bowl", "giver": "marah", "at": "shadewell", "fires": 8,
		"pitch": "Water first, then the bowl. Drink.\n\nThe Order built a bowl beside the Sun Clock, out on the Reach. Their keepers came at midsummer for a coal and took it home over the sea to their ninth fire. My grandmother's grandmother sold them water for the road. They paid in oil, and the oil went in the bowl.\n\nThe bowl has been cold since the ninth went down. The Order's keepers never stood at that bowl. They lifted the coal in the tongs and ran for our shade with it, and the dust stood up behind them and came after. That was the custom; the Reach keeps it.\n\nThe striders and the dust choir hold the bowl now, and something of glass that sings louder than all of them. We call it the Abbess. Nobody remembers why.\n\nEnnis keeps the last of the bowl-oil down in the cistern, where it stays cool. Ask him.",
		"steps": [
			{"t": "talk", "who": "ennis", "text": "Ask Ennis at Shadewell for the Sun Bowl's oil.", "ask": "Marah says you keep the bowl-oil.",
				"say": "Down in the cool, behind the water jars. I am not supposed to say so.\n\nTwo jars. Pour one by day: the bowl takes oil only under the sun. Keep one, because the dust will put out the first. Then run for the nearest shade and do not stop. When the singing starts, break the song before it breaks you.",
				"give": [["oil", 2]]},
			{"t": "trial", "land": "sun", "text": "Light the Sun Bowl beside the Sun Clock on the Sunward Reach by day, and carry its coal into the shade of a Reach town before the dust wall comes over you."},
			{"t": "choose", "item": "", "text": "Tell Marah at Shadewell or Ennis in the cistern that the Sun Bowl burns. Whoever hears it first will feed the bowl from now on: Marah's water-traders, or the cistern that kept its oil.",
				"opts": [
					{"who": "marah", "ask": "The Sun Bowl burns. The Abbess is broken glass. Let the water-traders feed it.", "flag": "bowlkeep_sun",
						"give": [["fittings_storied", 1], ["sunglass", 4]],
						"say": "I heard it stop singing from here, and I saw the dust come up the road behind you and lie down at the gate. The whole town went out on the ledge to look.\n\nWater first, then trade. That is the law, and you have kept it for us. Take this. Sunglass, and a fitting from my mother's chest. Get the coal off the Reach before night. The striders will run after it"},
					{"who": "ennis", "ask": "The Sun Bowl burns. You kept its oil in the cool. Let the cistern feed it.", "flag": "bowlfed_sun", "rep": ["shadewell", 4],
						"give": [["oil", 2], ["sunglass", 2]],
						"say": "Me? I am the one who is not supposed to say where the oil is.\n\nAll right. I will take a jar out to it at every new moon, before dawn, and run back ahead of the dust like the old keepers did. My mother will say I am a fool. If you want a coal from it again, it will be fed: no oil wanted. You only have to run.\n\nTake these. And the town will hear it was the cistern that feeds the bowl now. That has not been said in Shadewell for a long time."},
				]},

		], "reward": {"salt": 120, "items": [], "rep": 3}},
	"bowl_steppe": {"title": "The Horn Bowl", "giver": "ileana", "at": "stillwater", "fires": 8,
		"pitch": "You want the coal from the Horn Bowl. Sit down, then. The grass does not hurry and neither do I.\n\nThe Order built that bowl under the Spine and asked us to keep it. We said yes, because a fire on the grass is a thing a rider can steer by. Once a year their keepers rode out for a coal, badly, and carried it home over the sea.\n\nNow the stalkers lie round it in the grass, and the mound-guard Tarkhan keeps it with the ghost herd. Light it, and the herd will take the flame out of the bowl and run with it, and he will ride among them. He was a rider. He swore to keep the bowl, and he still does, though there is nothing left of him but the oath.\n\nYeva at Hornring keeps the bowl-oil in a horn. She will give it to you if you eat with her first.",
		"steps": [
			{"t": "talk", "who": "yeva", "text": "Ask Yeva at Hornring for the Horn Bowl's oil.", "ask": "Mother Ileana sent me for the bowl-oil.",
				"say": "Then you have eaten already? No? Eat. Guests eat first.\n\nHere. Two horns of oil. My mother filled them for a keeper who never came. Pour one, and keep one by. And take your cat: nobody on foot has ever caught the herd. Ride close to the lead mare, the one with the light in her mane, and stay close until she breaks.",
				"give": [["oil", 2]]},
			{"t": "trial", "land": "steppe", "text": "Light the Horn Bowl under the Spine on the Pale Steppe, ride down Old Tarkhan's ghost herd when it takes the flame, put him down, and take the coal."},
			{"t": "choose", "item": "", "text": "Tell Mother Ileana at Stillwater or Yeva at Hornring that the Horn Bowl burns. Whoever hears it first will feed the bowl from now on: Stillwater, which gave the Order its word, or Hornring, which kept the oil.",
				"opts": [
					{"who": "ileana", "ask": "The Horn Bowl burns. Tarkhan lies down at last. Stillwater gave the word; let Stillwater feed it.", "flag": "bowlkeep_steppe",
						"give": [["fittings_storied", 1], ["steppe_horn", 4]],
						"say": "Good. Let him rest. He kept his word longer than anyone asked him to.\n\nRide hard for the water with that coal. The stalkers will follow it through the grass after dark, and they are quieter than you are. Take this, from the riders. A horn of the grey herd, and a fitting for your cat's harness. You still ride badly. Less badly"},
					{"who": "yeva", "ask": "The Horn Bowl burns. Tarkhan lies down at last. Your mother filled the horns; let Hornring feed it.", "flag": "bowlfed_steppe", "rep": ["hornring", 4],
						"give": [["oil", 2], ["steppe_horn", 2]],
						"say": "Hornring? Then Hornring will. The young ones will fight over who rides out with the horn.\n\nSit. Eat. Then listen: if you ever want a coal from it again, it will be fed. No oil wanted. The herd will still take the flame. That is between you and the herd.\n\nHere. The horns back, full, and two from the grey mares."},
				]},

		], "reward": {"salt": 120, "items": [], "rep": 3}},
	# After the page (0.40, WAfter): three tales that open once the page is settled, however it was. Lena's ferry on the
	# water that came back to Gallowmere's dry lake, Ketil's lamp on the point at Keeper's Croft, and Hob's Round walked
	# once more with the fires lit. Their spots by no dice (WAfter.plan): an older world, ended already, has them too.
	"lena_ferry": {"title": "Lena's Ferry", "giver": "ash_lena", "at": "gallowmere", "after": "ending",
		"pitch": "There is water in the lake bed again. Since the page. A hand's depth at first, and now it is over my boots by the old jetty, and it is not black. It is only water.\n\nAron would have had a boat on it by now. I am going to build one. Not his; his is down below, with the lantern. A ferry for Gallowmere, so the children can say they crossed something.\n\nI need timber, and tar to seal her. And then I need somebody on the shore the first night she is on the water. The old lake had its own dead, and they will come up to see who rows.",
		"steps": [
			{"t": "gather", "item": "wood", "n": 30, "who": "ash_lena", "text": "Bring Lena at Gallowmere thirty wood for the ferry's hull.", "ask": "Timber for the ferry.",
				"say": "Good, straight wood. Corvin's people are going to help me plank her, and pretend they are not.\n\nNow tar. The marsh has it. Without it she is a basket."},
			{"t": "gather", "item": "tar", "n": 6, "who": "ash_lena", "text": "Bring Lena six tar from the Tar Marsh to seal the ferry.", "ask": "Tar, to seal her.",
				"say": "That smell. Aron came home smelling of it every spring.\n\nShe goes in the water tonight, off the old jetty. Stand on the shore there. Whatever comes up, it comes up to look at her, and I would rather it looked at you."},
			{"t": "watch", "ruin": "lena_jetty", "n": 10, "text": "Keep the old jetty on Gallowmere's lake, <dir:R:lena_jetty:gallowmere> of the town, through the ferry's first night on the water: kill 10 of what comes up out of the old lake. It holds at dawn."},
			{"t": "talk", "who": "ash_lena", "text": "Tell Lena the ferry's first night held.", "ask": "The ferry rode out the night.",
				"say": "I know. I sat in her all night with his lantern in my lap, unlit.\n\nAt dawn I rowed her across and back. Nobody was waiting on the far side. Nobody needed to be. Aron used to say five men went across with him and one came back, and he never said which one. I think now it was him that came back, and the rest of him stayed down there with them.\n\nThe children are fighting over who crosses first. Let them. Take this. It is the fare, for the one who kept the shore."},
		], "reward": {"salt": 160, "items": [["fittings_storied", 1], ["coin", 6]], "rep": 4}},
	"ketil_home": {"title": "The Lamp on the Point", "giver": "maud", "at": "cinderwick", "after": "ending", "after_all": ["done_croft1"],
		"pitch": "Ketil came to me last night. You remember him: boots full of water, counting heads. He is taller than my door now, and he has read his grandmother's book, the one her father kept.\n\nHe wants to go home. He says there is a lamp on the point at Keeper's Croft that nobody has lit since his great-grandfather rowed out to a wreck and did not row back, and that the sea is quiet enough now to light it.\n\nHe has the lamp and no oil. Bring me lamp oil for him. He will not ask you himself. He is from Hrafnsey.",
		"steps": [
			{"t": "gather", "item": "oil", "n": 4, "who": "maud", "text": "Bring Maud at Cinderwick four lamp oil for Ketil's lamp.", "ask": "Lamp oil, for Ketil.",
				"say": "Four. That will burn a week, and by then he will have found more; he is that kind.\n\nHe has gone over on the eel-boat already. Go to his grandmother. She should hear it from someone who is not him, and he will want somebody on the point tonight who can hold a gun."},
			{"t": "talk", "who": "solveig", "text": "Cross to Keeper's Croft on Hrafnsey and tell Solveig that Ketil has come home to light the lamp on the point.", "ask": "Ketil has come home. He means to light the lamp on the point.",
				"say": "I saw the eel-boat. I saw who was in it.\n\nMy father's lamp. I have kept the wick dry sixty years, and told myself it was for nothing.\n\nStay. The point is no place to stand alone the first night a lamp burns on it. The drowned off Kalaja's rocks remember that light, and what it cost them."},
			{"t": "watch", "ruin": "croft_point", "n": 8, "text": "Keep the point by Keeper's Croft through the night while Ketil keeps the lamp lit: kill 8 of the drowned who come up the rocks to it. It holds at dawn."},
			{"t": "talk", "who": "solveig", "text": "Tell Solveig the lamp burned till dawn.", "ask": "The lamp burned till dawn. Ketil is asleep on the rocks.",
				"say": "Let him sleep. His great-grandfather never got to.\n\nGaffer Brine rowed past at first light, and he took his hat off. Sixty years, and he took his hat off. I will not forgive him. But I saw it.\n\nTake this. It is the last thing in the house that was my father's, except the lamp, and the lamp is Ketil's now."},
		], "reward": {"salt": 140, "items": [["fittings_storied", 1], ["beacon_oil", 1], ["coin", 5]], "rep": 3}},
	"round4": {"title": "The Round by Firelight", "giver": "hob", "at": "round", "after": "ending", "after_all": ["done_round3"],
		"pitch": "So the page is settled. I did not ask how, and you need not tell me. The fires burn, either way.\n\nForty-one times I walked the Round in the dark. I would like it walked once with the fires lit. Not for beads. Only so somebody sees the stations by their light, and tells me how they looked, and I can tell her.\n\nGo round ahead of me, the way you did before: the Lamplighter's Grave, the Sleepers' Oak, the White Choir, the Causeway of Doors. Stand at each a while. I will be here at the forge when you come back round. I am slow now, but the forge is warm.",
		"steps": [
			{"t": "reach", "ruin": "rare_ash", "text": "Stand a while at the Lamplighter's Grave, <dir:R:rare_ash:round> of Hob, the first station of the Round."},
			{"t": "reach", "ruin": "rare_forest", "text": "Stand a while at the Sleepers' Oak in the forest, <dir:R:rare_forest:round> of Hob, the third station."},
			{"t": "reach", "ruin": "rare_salt", "text": "Stand a while at the White Choir on the Salt Flats, <dir:R:rare_salt:round> of Hob, the fourth station."},
			{"t": "reach", "ruin": "rare_marsh", "text": "Stand a while at the Causeway of Doors in the marsh, <dir:R:rare_marsh:round> of Hob, the fifth station."},
			{"t": "talk", "who": "hob", "text": "Go back round to Hob at the Glass Forge and tell him how the stations looked with the fires lit.", "ask": "I have walked the Round. The fires were lit behind every station.",
				"say": "Were they. All of them?\n\nThe lamplighter's post, with a fire on the hill behind it. The oak, with the spores lying down in the light. The Choir quiet. The doors standing open on the marsh with nothing coming through.\n\nShe always said the Round was not for the stations. It was for the walking between, so you would know the waste was one place and not six. I will tell her you knew it.\n\nTake these. A pedlar always has something left at the bottom of the pack."},
		], "reward": {"salt": 120, "items": [["fittings_storied", 1], ["coin", 8]], "rep": 0}},
	# The home's own (0.42): tales that teach the camp, the fields, the hens, the cat and the waystones by doing them,
	# a step at a time, each step a thing done at your own fire ("home" steps, see HOME below). Each opens with the
	# fire that opens what it teaches: the cooking station and the cat at the first, the bed at the second, planters
	# and coops at the third, waystones at the fourth.
	# (0.52, the systems review G1) The gun taught by doing it, before the first fire: Wren on her wall steps, with the
	# rifle Old Hal made. Down the sights standing, then kneeling, then rested with a held breath, each on something
	# that lives 25 paces off or more; then a gunman's glint, and cover. Drill steps are deeds (HOME_DEEDS, DRILLS).
	"drill1": {"title": "Notches on the Step", "giver": "wren", "at": "cinderwick",
		"pitch": "You're in my light. I'm cleaning.\n\nNo. Stay. You carry that gun like a spade. I have watched pilgrims walk out of that gate holding guns like spades for eighteen years, and I have notched the things that ate them.\n\nA gun does what the body under it does. Stand still and it stands still. Kneel and it wanders half as far. Rest it on a wall, let the breath out and hold it, and it hardly wanders at all. Nobody believes me until they have missed something from close enough to smell it.\n\nGo out past the gate. Shoot something that is far enough off to be safe. Standing first. Then on a knee. Then rested. Then come back and tell me what you learned, and I will tell you if it is true.",
		"steps": [
			{"t": "home", "do": "shot_stand", "n": 3, "text": "Out past the gate, land three shots on a foe twenty-five paces off or more, standing still and down the sights. Hold {aim}, stop moving, and let the sights settle before you press {fire}."},
			{"t": "home", "do": "shot_kneel", "n": 3, "text": "Now kneel: hold {soft} and stay still, down the sights, and land three more from twenty-five paces or more. A knee takes about a third of the wander out of a long gun."},
			{"t": "home", "do": "shot_rest", "n": 3, "text": "Now rest the gun: stand close to a low wall, a rock or a crate with the gun up, so the barrel lies on it (the sights steady), and hold your breath with {run} as you press. Land three more from twenty-five paces or more."},
			{"t": "home", "do": "cover", "text": "A gunman's muzzle glints just before it fires. The next time you see a glint, get stone, earth or a wall between you before the shot: a round that strikes your cover a few paces from you counts."},
			{"t": "talk", "who": "wren", "text": "Tell Wren at Cinderwick what you learned out past the gate.", "ask": "Standing, it wanders. On a knee, less. Rested, with the breath held, hardly at all. And when it glints, you get behind something.",
				"say": "True. All of it.\n\nHere is the rest. Fear makes it wander. So does running. So does a gun you have never fired before. The first two you can do something about. The third goes away if you keep shooting.\n\nThe folk on the road who carry guns are not good shots. Nobody is, after eighteen years of this. But they shoot often. Get behind something before you get clever.\n\nTake the box. Rounds for the pistol, shells for the pump gun. Bring me something to notch. Not yourself."},
		], "reward": {"salt": 25, "items": [["rounds", 24], ["shells", 12]], "rep": 2}},
	"home1": {"title": "Walls Against the Night", "giver": "wren", "at": "cinderwick", "fires": 1,
		"pitch": "Eighteen years I have watched pilgrims' fires from this wall. A little light out on the ash with nothing round it, and the forms walking circles at the edge of it. Most of those fires were out before dawn.\n\nThe further you go from a town's wall, the worse the night gets. A bare fire keeps a few paces. A fire with a roof over it and walls about it keeps the night off, near enough.\n\nBuild yourself one. Sleep in it. Then come and tell me you woke up.",
		"steps": [
			{"t": "home", "do": "snug", "text": "Build a camp the night respects: a campfire with a roof over it and three walls about it (doorways and doors count). Press {build} to build: a floor first, walls on its edges, a roof on top. Keep the fire lit."},
			{"t": "home", "do": "built", "kinds": ["bedroll", "chest"], "text": "Lay a bedroll and a storage chest in your camp. You wake at your bedroll if you fall, and every chest within a campfire's ground counts as your pack when you make or build there."},
			{"t": "home", "do": "cook", "text": "Build a cooking station (it opens with the first fire) and cook a hot meal on it: a stew, a broth, a pie or fried eggs. Cooked food fills you far better than raw, and a meal gives you strength for a while."},
			{"t": "home", "do": "rested", "text": "Sleep the night through in your camp, by its fire and bedroll, and wake rested. The snugger the place, the better you sleep."},
			{"t": "talk", "who": "wren", "text": "Tell Wren at Cinderwick you slept behind your own walls.", "ask": "I slept behind my own walls, and woke.",
				"say": "Good. Then you know more than most who come through that gate.\n\nA roof, walls, a fire, a light, a bed. Each one is worth something to a body that sleeps there. An inn bed is worth more than all of them. Rested, you learn faster. Go without, and you start seeing things on the road that are not there.\n\nTake these. Torches, for the corners. Nothing rises where a light is burning."},
		], "reward": {"salt": 30, "items": [["torchwood", 4], ["cloth", 4]], "rep": 2}},
	"home2": {"title": "Room at the Fire", "giver": "maud", "at": "cinderwick", "after": "done_home1", "fires": 2,
		"pitch": "Every soul in this camp came to that wall with nothing, or was born to someone who did. We let them in. You know what I say about this camp.\n\nYour fire can be the same. People walk the waste with nowhere to go. They look for a fire with a roof and walls, a light, and a bed nobody is using. Make room, and one will come to you at dawn.\n\nThey do not come for nothing. Each keeps a trade, and brings what the trade brings.",
		"steps": [
			{"t": "home", "do": "beds", "n": 2, "text": "Lay a second bed at your fire, so there is one nobody is using: a bed (it opens with the second fire), a bedroll or a tent. A settler wants a bed beyond your own."},
			{"t": "home", "do": "comfort", "n": 4, "text": "Make your camp snug enough to stay in. A lit fire, a roof, walls, a light, a bed and furniture (a table, a chair, a rug) each make it snugger."},
			{"t": "home", "do": "settler", "text": "Keep the fire lit and wait. Now and then at dawn a wanderer comes to a snug fire with a spare bed, and stays."},
			{"t": "talk", "who": "maud", "text": "Tell Maud at Cinderwick that someone has come to your fire to stay.", "ask": "Someone has come to my fire to stay.",
				"say": "Then you are an elder now. I am sorry.\n\nListen to what they ask for. Leave it in the chest at your fire. At dawn it is taken, and something good is left in its place. The first of each trade teaches you something of it. Let the fire die, and they go, and they do not come back.\n\nIf two stay, and there is food in the chests, a child may come. Name it well.\n\nHere. Cinderwick's share of the salt, and cloth for the beds."},
		], "reward": {"salt": 50, "items": [["cloth", 6]], "rep": 3}},
	"farm1": {"title": "Poor Ground", "giver": "tobin", "at": "cinderwick", "fires": 3,
		"pitch": "Everything Cinderwick eats comes in on a cart or out of a snare. The pans grow salt, and you cannot eat salt, whatever Old Marl tells the children.\n\nBut the Order grew things. I have seen their boxes in the old camps: planks, a bit of stone, bone ground into the soil. Three fires burn now. Somebody should try it again.\n\nHere. Tuber eyes and grain seed, off the last caravan. I was going to sell them to you. I will sell you the next lot instead.",
		"hands": [["tuber_seed", 2], ["grain_seed", 2]],
		"steps": [
			{"t": "home", "do": "built", "kinds": ["planter"], "near": "campfire", "text": "Build a planter box at your camp (4 deadwood, 2 stone, 2 bone). It opens with the third fire."},
			{"t": "home", "do": "sown", "near": "planter", "text": "Plant Tobin's tuber eyes in it: look at the planter box and press {interact}."},
			{"t": "home", "do": "harvest", "near": "planter", "text": "Come back when the crop is grown (tubers take about 14 hours; the planter shows how long is left) and take it in. Half the time a seed comes back with it."},
			{"t": "home", "do": "harvest", "item": "grain", "near": "planter", "text": "Now plant the grain seed, and take in the grain when it is grown (about 18 hours). Grain is what birds eat."},
			{"t": "talk", "who": "tobin", "shows": ["grain"], "text": "Show Tobin at Cinderwick the grain you grew.", "ask": "Grain, out of my own box.",
				"say": "Well. Look at that. Grain, in the ash, and not a cart in sight.\n\nDo not eat it. Grain is for birds. You have the grain now, so you can have the birds. Come and see me when you want them.\n\nAnd keep two tubers back from the pot. Cut them by hand and they give you two eyes again, so you never have to buy seed twice. I am a poor trader to tell you that."},
		], "reward": {"salt": 40, "items": [["herb_seed", 2], ["ash_leaf_seed", 2]], "rep": 2}},
	"farm2": {"title": "Hens at the Fire", "giver": "tobin", "at": "cinderwick", "after": "done_farm1",
		"pitch": "Grain in a box is half of it. The other half eats the grain.\n\nThe caravans bring crated birds now and then. I took two hens and a rooster off the last one, against a debt, and they have pecked at my door every night since. Take them. Build them a coop at your fire, feed them, and keep a light by it. Things come out of the dusk for birds.\n\nThe Order's camps all kept hens. Pim has never seen an egg. Bring her some.",
		"hands": [["crate_hen", 2], ["crate_rooster", 1]],
		"steps": [
			{"t": "home", "do": "built", "kinds": ["coop"], "near": "campfire", "text": "Build a coop at your camp (8 deadwood, 2 cloth, 2 scrap iron). It holds up to six birds."},
			{"t": "home", "do": "loose", "n": 3, "near": "coop", "text": "Let the birds loose: carry a crated bird to the coop and press {interact}."},
			{"t": "home", "do": "fed", "near": "coop", "text": "Fill the trough with grain, or tubers if you have no grain. One grain feeds the flock half a day, and a full trough lasts two. Hungry hens stop laying, but they never die of it."},
			{"t": "home", "do": "guarded", "near": "coop", "text": "Keep a light by the coop (a torch, lamp or brazier), or walls close round it. Raids and dusk scavengers take birds from a coop left dark."},
			{"t": "home", "do": "eggs", "n": 3, "near": "coop", "text": "Take eggs from the nest box at the coop. A fed hen lays about one egg a day."},
			{"t": "home", "do": "sit", "near": "coop", "text": "With a rooster in the coop, a hen will sit on an egg left in the nest box: at the coop, choose to let her sit."},
			{"t": "home", "do": "chick", "near": "coop", "text": "Keep the flock fed and wait. An egg sat on hatches in about two days, and the chick is grown in three."},
			{"t": "gather", "item": "egg", "n": 3, "who": "tobin", "text": "Bring Tobin at Cinderwick three eggs, for Pim.", "ask": "Three eggs, for Pim.",
				"say": "Three. She will want to keep them, not eat them. I will tell her they hatch if a hen sits on them, and then I will have to stop her trying it herself.\n\nYou are a keeper of hens now. Crate them if you move camp. The old ones lay half as much past twenty days, and an old bird is still meat. Keep the feathers. Six of them and some cloth make a better bedroll.\n\nHere. The debt those birds were for is paid, as far as I am concerned."},
		], "reward": {"salt": 60, "items": [["grain_seed", 4], ["coin", 2]], "rep": 3}},
	"cat1": {"title": "A Cat for the Road", "giver": "orla", "at": "hesk", "fires": 1,
		"pitch": "Three wagons, nine guards, a hundred miles of nothing. Do you know what crosses a hundred miles faster than a wagon? A cat.\n\nThe great strays come in near the towns by day, now there is a fire on the ridge again. They shy from running feet. Walk up soft and feed one meat, three times, and it is yours, and it will not leave you.\n\nI would have one myself, but they do not like the smell of mules.",
		"steps": [
			{"t": "home", "do": "cat", "text": "Tame a great stray near a town: walk up softly, without running, and feed it meat three times."},
			{"t": "home", "do": "ride", "text": "Ride your cat: press {interact} on it. Hold {run} to run it until it is out of breath. It walks faster than you can run."},
			{"t": "talk", "who": "orla", "text": "Ride to Orla at Saint Hesk's Crossing and show her your cat.", "ask": "I have a cat. I rode it here.",
				"say": "So I see. It is looking at my mules.\n\nWhat hurts you while you ride, it shares. Too much, and it throws you and must rest, or be fed. Barding turns some of it aside: hide, bone or iron. Hold your hand on it a while and you can put barding on it, and give it a name.\n\nIt waits where you leave it, and comes when you whistle. Leave it fed at your fire or in a town for three dawns, and it may give you a kit.\n\nTake this. Enough for hide barding. A caravan's leavings."},
		], "reward": {"salt": 30, "items": [["hide", 6], ["cloth", 2], ["meat", 3]], "rep": 2}},
	"way1": {"title": "Two Stones of One Name", "giver": "benedek", "at": "lanternwell", "fires": 4,
		"pitch": "I measure everything in paces. From the Well to Cinderwick is a great many of them, and I have walked every one, carrying oil.\n\nThe Order did not walk. They set stones, two of a name, and went from one to the other between one breath and the next. Four fires burn. The stones will answer you now. They want lamp oil in the making.\n\nSet one at your fire and one far off, and give them the same name. Walk through. Then come and tell me how many paces it was.",
		"steps": [
			{"t": "home", "do": "waystones", "n": 2, "text": "Build two waystones (12 stone, 6 scrap iron, 2 lamp oil each): one at your camp, one far off. Give both the same name."},
			{"t": "home", "do": "travel", "text": "Step through one waystone to the other: walk up to it and press {interact}."},
			{"t": "talk", "who": "benedek", "text": "Tell Benedek at the Lantern Well how many paces it was.", "ask": "None. Not one pace.",
				"say": "None. Forty years I have carried oil up and down that road.\n\nSet as many pairs as you like, but a name joins only two stones. A name with one stone goes nowhere. And mind what you bring. A cat will not pass a stone, nor will cargo, nor an ember.\n\nHere. Oil. Your stones were made with it."},
		], "reward": {"salt": 40, "items": [["oil", 3]], "rep": 2}},
}

## A settler's favour (review 3): each trade's one small ask, at its first dawn at the fire, once a world. Leave the
## thing in the base's chest; at dawn it is taken, and it pays (WSettlers.FAVOUR_PAY). Where it is had is told in the ask.
const FAVOURS := {
	"salter": {"item": "salter_pick", "n": 1,
		"ask": "My old pick is still at {heap_salt}, where I dug before. Something sits on that heap now. Bring the pick back?",
		"thanks": "My pick. It knows the salt better than I do."},
	"hunter": {"item": "tusk", "n": 1,
		"ask": "Bring me a tusker's tusk. The grey boars of the ash carry them. I make good handles from them.",
		"thanks": "A good tusk. That will make three handles, and one of them is yours."},
	"scavenger": {"item": "revolver_frame", "n": 1,
		"ask": "Every caravan wreck has a gun in it somewhere. Find me a revolver frame and I will make it worth your while.",
		"thanks": "A frame, and not too rusted. I can make this shoot again."},
	"woodcutter": {"item": "heartwood", "n": 1,
		"ask": "Bring me one log of heartwood from the Dead Forest. I have not cut good wood in years.",
		"thanks": "Heartwood. Smell it. I had forgotten."},
	"keeper": {"item": "oil", "n": 2,
		"ask": "Benedek at Lanternwell sells lamp oil. Bring me two flasks, and the fire will burn steadier.",
		"thanks": "Good oil. The fire will not go out on my watch."},
}

const KEEPSAKES := ["a child's carved cat", "her mother's prayer beads", "the bell from our chapel", "a box of letters", "my father's knife", "a painted icon of Speeb", "the deed to our well", "his spectacles"]
const LOST := ["Anselm", "Brigid", "Coll", "Dermot", "Elspeth", "Frida", "Gisla", "Hamo", "Ilse", "Jory", "Kester", "Lysa"]
const KIN := ["son", "daughter", "brother", "sister", "husband", "wife", "father", "apprentice"]
## The far towns' errands ask for their own land's goods ([item, fewest, most]) and pay as danger 5 does: FAR_PAY
## times the salt, the land's own stuff or trinkets besides, sometimes a fitting.
const FAR_GOODS := {
	"frost": [["ice_iron", 3, 6], ["white_pelt", 3, 6], ["walrus_ivory", 2, 4], ["hide", 8, 14], ["meat", 6, 12]],
	"sun": [["sunglass", 3, 6], ["dune_pelt", 3, 6], ["glass_beads", 4, 8], ["sun_disc", 1, 3], ["hide", 6, 12]],
	"steppe": [["steppe_horn", 3, 6], ["wolf_pelt", 3, 6], ["felt_charm", 2, 4], ["hide", 8, 14], ["meat", 6, 12]],
	"quiet": [["lens_glass", 3, 6], ["clear_stone", 2, 4], ["sleeper_token", 2, 4], ["clockwork", 2, 3], ["pale_pelt", 3, 6]],
	"domes": [["dome_steel", 3, 6], ["dome_tag", 2, 4], ["rifle", 60, 120], ["scrap", 10, 20], ["crab_shell", 4, 8]],
}
const FAR_TRINKETS := {"frost": "walrus_ivory", "sun": "sun_disc", "steppe": "felt_charm", "quiet": "clear_stone", "domes": "dome_tag"}
const FAR_PAY := 2.5


func main_stage() -> int:
	return int(quests.main.stage) if quests.has("main") else 0


func start_new() -> void:
	quests["main"] = {"id": "main", "title": "The Dead Beacons", "giver": "maud", "main": true, "steps": MAIN, "stage": 0, "have": 0, "state": "active", "reward": {}, "mv": MAIN_V}


# ------------------------------------------------------------------ the record

func to_data() -> Dictionary:
	return {"quests": quests, "offers": offers, "next": next_id}


func from_data(d: Dictionary) -> void:
	# What the old quests set out in the world goes first
	for qid in marks.keys() + nests.keys() + finds.keys():
		_clear_things(qid, true)
	for qid in homes:
		if is_instance_valid(homes[qid]):
			homes[qid].queue_free()
	homes.clear()
	quests = d.get("quests", {})
	offers = d.get("offers", {})
	next_id = int(d.get("next", 1))
	if not quests.has("main"):
		start_new()
	quests.main.stage = _main_moved(int(quests.main.stage), int(quests.main.get("mv", 1)))
	quests.main.mv = MAIN_V
	quests.main.steps = MAIN
	if quests.main.state == "done":
		w.flags["done_main"] = true
	# Hob's tales offered or under way in an older save: their words as now (he walks on ahead to hear their end)
	var hobs: Array = quests.values()
	for k in offers:
		hobs.append_array(offers[k])
	for hq in hobs:
		if hq is Dictionary and str(hq.get("story", "")) in WWayfarer.TALES and hq.get("steps", []).size() == STORIES[str(hq.story)].steps.size():
			hq.steps = story(str(hq.story)).steps.duplicate(true)
			hq.pitch = story(str(hq.story)).pitch
	for qid in quests:
		_place_things(qid)
	offer_stories()   # a tale that came due since the last dawn (an older save past the eighth fire)
	refresh_hud()


## A main stage kept by an older list (version mv), counted in this one: past where steps went in, it moves on
## by as many. A save at the step where they went in now comes to them (it had not yet done that step).
static func _main_moved(stage: int, mv: int) -> int:
	for ins in MAIN_INSERTS:
		if mv < int(ins[0]) and stage >= int(ins[1]):
			stage += int(ins[2])
	return stage


# ------------------------------------------------------------------ the Order's day-books (the "books" step)

## The keeps this world has, in order: [{land, id, name, book, pos}]. A world where a land had no room for its
## keep has fewer, and that book is not wanted (none at all: the step passes by itself).
func keeps() -> Array:
	var out: Array = []
	if w == null:
		return out
	for land in WPlaces.KEEPS:
		var kd: Dictionary = WPlaces.KEEPS[land]
		for r in w.ruins:
			if r.id == kd.id:
				out.append({"land": land, "id": kd.id, "name": r.name, "book": kd.book, "pos": r.pos, "way": str(kd.get("way", ""))})
				break
	return out


## The day-books still owed to Ione on a books step.
func books_left(q: Dictionary) -> Array:
	var gave: Array = q.get("gave", [])
	return keeps().filter(func(k): return not gave.has(k.book))


## Handing one day-book to Ione: it leaves the pack here, and the host counts it.
func _give_book(qid: String, stage: int, item: String, s: Dictionary) -> String:
	var key := "book:%s:%d:%s" % [qid, stage, item]
	if _sent.has(key) and Time.get_ticks_msec() - int(_sent[key]) < 8000:
		return ""
	_sent[key] = Time.get_ticks_msec()
	if w.inv.count(item) <= 0:
		return ""
	w.inv.take(item, 1)
	var last := quests.has(qid) and books_left(quests[qid]).size() <= 1
	w.shared("_rq_qbook", [Net.me(), qid, stage, item])
	return WPlaces.words(str(s.get("last" if last else "say", "")))


## The host counts a day-book handed in; with the last of them the step is done.
func rq_book(qid: String, stage: int, item: String) -> void:
	if not Net.authority() or not quests.has(qid):
		return
	var q: Dictionary = quests[qid]
	if int(q.stage) != stage or q.state != "active" or step_of(q).get("t", "") != "books":
		return
	var gave: Array = q.get("gave", [])
	if not gave.has(item) and keeps().any(func(k): return k.book == item):
		gave.append(item)
	q.gave = gave
	q.have = gave.size()
	if books_left(q).is_empty():
		advance(qid, stage)
	else:
		w.shared("_w_quest", [qid, q])


# ------------------------------------------------------------------ each keep its own way (WPlaces.KEEPS "way")
# The book is in each keep's chest only once its way is done ("open_<land>" on the main quest, kept by the host):
# the Salt Keep's keeper put down, the Marsh Keep's riddle answered at Ione's, the Basalt Keep's fire kept by night.
# A book already taken from its chest ("cached_<book>", an older save) is never asked again.

const KEEPER_NEAR := 40.0    ## how near the Salt Keep a pilgrim comes before its keeper rises
const KEEPER_HP := 1.6       ## the keeper's health, on top of a champion's own
const KEEPER_ESCORT := 3     ## the dead of the cellar that rise with him
const HOLD_N := 8            ## forms put down by night about the Basalt Keep before its fire holds
const HOLD_R := 45.0         ## how near the keep a pilgrim stands to keep the fire, and the forms count
const HOLD_AT_ONCE := 4      ## the most that come up the hill at once
const RIDDLE_ASK := "Where did the Marsh Keep's keeper hide her day-book?"
const RIDDLE := "Ione shuts her eyes. When she speaks, it is not quite her voice.\n\n\"I kept it where the tar could not climb and the damp could not reach. Not high, for the roof let the rain in. Not low, for the tar came up the stair. I kept it where the fire kept it dry, under the stone that stayed warm all night.\"\n\nShe opens her eyes. \"Well? Where?\""
const RIDDLE_ANSWERS := [["In the bell-loft, above the tar.", false], ["Under the hearthstone, below the chest.", true], ["In the cellar, at the foot of the stair.", false]]
const RIDDLE_WRONG := "Ione listens, and shakes her head. \"No. She laughs at that. Think where it stayed warm.\""
const RIDDLE_RIGHT := "\"Yes. Under the hearthstone. She says it is still dry.\"\n\nYou will have to move her chest to come at it. She asks you to put it back after."

var _keeper := {}          ## (host) land -> the keeper risen there
var _keep_t := {}          ## (host) land -> seconds until the next may rise or come
var _keep_told := {}       ## (host) land -> the day its rising was last told
var _riddle_heard := false ## this pilgrim has heard Ione's riddle: the answers are offered


## Whether a keep's way is done, so its chest keeps its book.
func keep_open(q: Dictionary, k: Dictionary) -> bool:
	if str(k.get("way", "")) in ["delve", "riddle", "hold"]:
		return bool(q.get("open_" + str(k.land), false))
	return true


## (Host) what is told to whoever opens a keep's chest before its way is done (else "").
func keep_why(crate_id: String) -> String:
	if not quests.has("main"):
		return ""
	var q: Dictionary = quests.main
	if q.state != "active" or step_of(q).get("t", "") != "books":
		return ""
	for k in books_left(q):
		if crate_id == str(k.id) + "_0" and not q.get("cached_" + str(k.book), false) and not keep_open(q, k):
			return WPlaces.words(str(WPlaces.KEEPS[k.land].get("shut", "")))
	return ""


## (Host, each second) the Salt Keep's keeper rises when someone comes near; the Basalt Keep's fire draws the
## dark up the hill by night while someone keeps it.
func keep_tick() -> void:
	if not Net.authority() or w == null or not w.ready_world:
		return
	watch_tick()
	if not quests.has("main"):
		return
	var q: Dictionary = quests.main
	if q.state != "active" or step_of(q).get("t", "") != "books":
		return
	for k in books_left(q):
		if q.get("cached_" + str(k.book), false) or keep_open(q, k):
			continue
		var land := str(k.land)
		_keep_t[land] = float(_keep_t.get(land, 0.0)) - 1.0
		if float(_keep_t[land]) > 0.0:
			continue
		match str(k.way):
			"delve":
				var e = _keeper.get(land)
				if e != null and is_instance_valid(e) and e.is_alive():
					continue
				if _pilgrim_near(k.pos, KEEPER_NEAR):
					_keep_t[land] = 20.0
					_rise_keeper(k)
			"hold":
				if w.night and _pilgrim_near(k.pos, HOLD_R):
					_keep_t[land] = 4.0
					_hold_wave(k)


# ------------------------------------------------------------------ a town's wall kept by night (a "watch" with "at")
# A town's own ground is safe by night (its watch, and further with the warden's lamps up), so the night's walkers
# are never sent there, and at Saint Hesk's Crossing that ground reaches past the whole of what a watch counted:
# "The Wall of Hesk" could not be kept at all (review, part 5). The town's watch step now brings its own: while a
# pilgrim stands the wall by night, a few of the land's forms come in at a time from just past the safe ground,
# and every form put down out to WATCH_PAST beyond it counts.

const WATCH_PAST := 40.0     ## paces past a town's safe ground (watch and lamps) that still count for its wall
const WATCH_EVERY := 12.0    ## seconds between those that come at the wall while a pilgrim stands it
const WATCH_AT_ONCE := 5     ## the most of them up at once
var _watch_t := {}           ## (host) town -> seconds until the next come

## How far from a town's centre its wall's kills count (and a pilgrim stands it): past its safe ground.
static func watch_reach(k: String) -> float:
	var s: Dictionary = WPlaces.SETTLEMENTS.get(k, {})
	return float(s.get("radius", 30.0)) + Wasteland.TOWN_SAFE + WTowns.LAMPS_REACH + WATCH_PAST


## (Host, each second) For every town watch under way by night with a pilgrim at the wall: two of the land's
## forms come in from the dark beyond the safe ground, on the side that pilgrim stands, now and then.
func watch_tick() -> void:
	if not w.night:
		return
	var towns := {}
	for q in active():
		var s := step_of(q)
		if s.get("t", "") == "watch" and s.has("at") and not s.has("ruin") and WPlaces.SETTLEMENTS.has(str(s.at)):
			towns[str(s.at)] = true
	for k in towns:
		_watch_t[k] = float(_watch_t.get(k, 0.0)) - 1.0
		if float(_watch_t[k]) > 0.0:
			continue
		var c: Vector3 = w.gpos(WPlaces.spos(k))
		var reach := watch_reach(k)
		var who = null
		for t in w.targets():
			if Vector2(t.global_position.x, t.global_position.z).distance_to(Vector2(c.x, c.z)) < reach:
				who = t
				break
		if who == null:
			continue
		_watch_t[k] = WATCH_EVERY
		var up: int = w.enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("wall") and str(e.get_meta("wall")) == k).size()
		if up >= WATCH_AT_ONCE:
			continue
		var dir := Vector2(who.global_position.x - c.x, who.global_position.z - c.z)
		dir = (dir.normalized() if dir.length() > 1.0 else Vector2.RIGHT).rotated(randf_range(-0.6, 0.6))
		var out := float(WPlaces.SETTLEMENTS[k].radius) + Wasteland.TOWN_SAFE + WTowns.LAMPS_REACH + 10.0
		var at2 := Vector2(c.x, c.z) + dir * out
		var at := Vector3(at2.x, w.terrain.height_at(at2.x, at2.y), at2.y)
		var roster: Array = w.forms_at(at).filter(func(f): return not f in ["saucer", "unseen", "elite", "box_cat", "harrow", "stranger"] and not LesserSpeeb.BOSSES.has(f))
		if roster.is_empty():
			continue
		for i in mini(2, WATCH_AT_ONCE - up):
			var e = w._spawn_near(str(roster[randi() % roster.size()]), at, 2.0, 10.0, true)
			if e:
				e.set_meta("raid", true)
				e.set_meta("wall", k)
				if e.has_method("seek"):
					e.seek(who.global_position, 60.0)


func _pilgrim_near(at: Vector3, r: float) -> bool:
	return w.targets().any(func(t): return Vector2(t.global_position.x, t.global_position.z).distance_to(Vector2(at.x, at.z)) < r)


func _keep_roster(at: Vector3) -> Array:
	return w.forms_at(at).filter(func(f): return not f in ["saucer", "unseen", "elite", "box_cat"] and not LesserSpeeb.BOSSES.has(f))


## (Host) the keep's last keeper gets up in its cellar, a champion with the cellar's dead about him.
func _rise_keeper(k: Dictionary):
	var kd: Dictionary = WPlaces.KEEPS[k.land]
	var pos: Vector3 = k.pos
	pos.y = w.terrain.height_at(pos.x, pos.z) + 1.4
	var roster := _keep_roster(pos)
	if roster.is_empty():
		return null
	var e = w.spawn_at("saltbone" if roster.has("saltbone") else str(roster[randi() % roster.size()]), pos)
	if e == null:
		return null
	if e.champion == "":
		e.become_champion("plated")
	e.max_hp *= KEEPER_HP
	e.hp = e.max_hp
	e.set_meta("keeper", str(k.land))
	e.set_meta("tale", "keep_" + str(k.land))   # (so its fall says whether it was slain or only gone)
	e.set_meta("wanted_name", str(kd.get("keeper", "The Keeper")))
	if e._name_l:
		e._name_l.text = str(kd.get("keeper", "The Keeper"))
	e.died.connect(_keeper_fell.bind(str(k.land), e))
	_keeper[str(k.land)] = e
	for i in KEEPER_ESCORT:
		w._spawn_near(roster[randi() % roster.size()], pos, 3.0, 9.0, true)
	if int(_keep_told.get(k.land, -1)) != int(w.day):
		_keep_told[k.land] = int(w.day)
		w.shared("_w_note", [str(kd.get("rise", ""))])
	return e


## (Host) the keeper down (slain, not only gone at dawn): the keep's chest is open.
func _keeper_fell(land: String, e) -> void:
	if not is_instance_valid(e) or not bool(e.get_meta("fell_slain", float(e.hp) <= 0.0)):
		return
	_open_keep(land)


## (Host, by night with a pilgrim at the Basalt Keep's fire) another comes up the hill, if few are there yet.
func _hold_wave(k: Dictionary) -> void:
	var at: Vector3 = k.pos
	var here: int = w.enemies.filter(func(x): return is_instance_valid(x) and x.is_alive() and Vector2(x.global_position.x, x.global_position.z).distance_to(Vector2(at.x, at.z)) < HOLD_R).size()
	if int(_keep_told.get(k.land, -1)) != int(w.day):
		_keep_told[k.land] = int(w.day)
		w.shared("_w_note", [str(WPlaces.KEEPS[k.land].get("rise", ""))])
	if here >= HOLD_AT_ONCE:
		return
	var roster := _keep_roster(at)
	if not roster.is_empty():
		w._spawn_near(roster[randi() % roster.size()], at, 16.0, 26.0, true)


## (Host) a form put down by night near a keep whose fire is kept: one toward its holding.
func _hold_kill(p: Vector3) -> void:
	if not quests.has("main") or not w.night:
		return
	var q: Dictionary = quests.main
	if q.state != "active" or step_of(q).get("t", "") != "books":
		return
	for k in books_left(q):
		if str(k.way) != "hold" or keep_open(q, k) or q.get("cached_" + str(k.book), false):
			continue
		if Vector2(p.x, p.z).distance_to(Vector2(k.pos.x, k.pos.z)) < HOLD_R:
			q["held_" + str(k.land)] = int(q.get("held_" + str(k.land), 0)) + 1
			if int(q["held_" + str(k.land)]) >= HOLD_N:
				_open_keep(str(k.land))
			else:
				w.shared("_w_quest", ["main", q])


## (Host, at dawn) a keep's fire not held through the night goes out: the next night starts again.
func _hold_dawn() -> void:
	if not quests.has("main"):
		return
	var q: Dictionary = quests.main
	var any := false
	for land in WPlaces.KEEPS:
		if q.get("held_" + land, 0) and not q.get("open_" + land, false):
			q["held_" + land] = 0
			any = true
	if any:
		w.shared("_w_quest", ["main", q])


## (Host) a keep's way is done: its chest keeps its book now, and everyone is told.
func _open_keep(land: String) -> void:
	if not quests.has("main") or not WPlaces.KEEPS.has(land):
		return
	var q: Dictionary = quests.main
	if q.state != "active" or step_of(q).get("t", "") != "books" or q.get("open_" + land, false):
		return
	q["open_" + land] = true
	w.shared("_w_quest", ["main", q])
	w.shared("_w_note", [str(WPlaces.KEEPS[land].get("open", ""))])


## Ione and the Marsh Keep's riddle: heard, then answered (a wrong answer may be tried again).
func _hear_riddle() -> String:
	_riddle_heard = true
	return RIDDLE


func _answer_riddle(qid: String, stage: int, land: String, i: int) -> String:
	if not bool(RIDDLE_ANSWERS[i][1]):
		return RIDDLE_WRONG
	_riddle_heard = false
	w.shared("_rq_qriddle", [Net.me(), qid, stage, land])
	return RIDDLE_RIGHT


## (Host) the riddle answered.
func rq_riddle(qid: String, stage: int, land: String) -> void:
	if not Net.authority() or qid != "main" or not quests.has(qid) or int(quests[qid].stage) != stage:
		return
	if str(WPlaces.KEEPS.get(land, {}).get("way", "")) == "riddle":
		_open_keep(land)


## The keep a books step points to next: the nearest whose book is still to find (a riddle not yet answered points
## to Ione), as [where, keep], or [null, {}] once every book still owed is in the pack.
func _books_next(q: Dictionary) -> Array:
	var best = null
	var bk := {}
	var bd := INF
	var me: Vector3 = w.player.global_position if w.player else Vector3.ZERO
	for k in books_left(q):
		if w.inv.count(k.book) > 0:
			continue
		var at: Vector3 = k.pos
		if str(k.way) == "riddle" and not keep_open(q, k) and not q.get("cached_" + str(k.book), false) and w.people.has("ione"):
			at = w.people.ione.pos
		var d: float = at.distance_to(me)
		if d < bd:
			bd = d
			best = at
			bk = k
	return [best, bk]


## What a keep still wants, for What Now (else "").
func _keep_hint(q: Dictionary, k: Dictionary) -> String:
	if k.is_empty() or keep_open(q, k) or q.get("cached_" + str(k.book), false):
		return ""
	var nm := str(k.name).replace("The ", "the ")
	match str(k.way):
		"delve":
			return "Next: put down the last keeper of %s, in its cellar. Its chest is shut till then." % nm
		"riddle":
			return "Next: ask Ione where the keeper of %s hid her day-book, and answer the dead's riddle." % nm
		"hold":
			return "Next: keep the fire of %s by night (%d / %d put down)." % [nm, int(q.get("held_" + str(k.land), 0)), HOLD_N]
	return ""


func step_of(q: Dictionary) -> Dictionary:
	var st: Array = q.steps
	var i := int(q.stage)
	return st[i] if i < st.size() else {}


func active() -> Array:
	var out: Array = []
	for qid in quests:
		if quests[qid].state == "active":
			out.append(quests[qid])
	out.sort_custom(func(a, b): return a.get("main", false) and not b.get("main", false))
	return out


## Where the current step of a quest wants you to go.
func target_of(q: Dictionary):
	var s := step_of(q)
	if s.is_empty():
		return null
	match s.t:
		"reach":
			if s.has("at"):
				return w.gpos(WPlaces.spos(s.at))
			if s.has("ruin"):
				return _ruin_pos(s.ruin)
			return s.get("pos")
		"talk", "gather", "deliver":
			var who: String = s.who
			return w.people[who].pos if w.people.has(who) else null
		"kill", "nest", "recover", "find", "page":
			if s.has("ruin"):
				return _ruin_pos(s.ruin)
			if s.has("crate"):
				return w.crates[s.crate].pos if w.crates.has(s.crate) else null
			return s.get("pos")
		"books":
			# The nearest keep whose book is still to find (Ione, for a riddle to answer); with every one left in
			# the pack, Ione
			var best = _books_next(q)[0]
			if best != null:
				return best
			var who: String = s.who
			return w.people[who].pos if w.people.has(who) else null
		"kindle":
			var kh := _key_wanted(int(s.beacon))
			if kh.size() == 2 and kh[1] != null:
				return kh[1]
			return w.beacon_nodes[int(s.beacon)].pos
		"count":
			# A fouled bowl: what it wants first, and where that is
			var nb: int = w.next_dark_beacon(w.player.global_position)
			if nb >= 0 and nb < 8:
				var kh := _key_wanted(nb)
				if kh.size() == 2 and kh[1] != null:
					return kh[1]
			# No oil and none to make it from: the Lantern Well first
			if w.inv.count("beacon_oil") <= 0 and w.inv.count("oil") < 2:
				return w.gpos(WPlaces.spos("lanternwell"))
			var best = null
			var bd := INF
			for i in 8:
				if not i in w.lit:
					var d: float = w.beacon_nodes[i].pos.distance_to(w.player.global_position)
					if d < bd:
						bd = d
						best = w.beacon_nodes[i].pos
			return best
		"watch":
			if s.has("ruin"):
				return _ruin_pos(s.ruin)
			return w.gpos(WPlaces.spos(s.at))
		"choose":
			# Whichever of those it may go to is nearer
			var best = null
			var me: Vector3 = w.player.global_position if w.player else Vector3.ZERO
			for o in s.opts:
				if w.people.has(str(o.who)) and (best == null or me.distance_to(w.people[str(o.who)].pos) < me.distance_to(best)):
					best = w.people[str(o.who)].pos
			return best
		"shores":
			var left := shores_left()
			if left.is_empty():
				return null
			var best = null
			var me: Vector3 = w.player.global_position if w.player else Vector3.ZERO
			for land in left:
				var at = shore_target(str(land))
				if at != null and (best == null or me.distance_to(at) < me.distance_to(best)):
					best = at
			return best
		"trial":
			return w.trial_target(str(s.land)) if w.has_method("trial_target") else null
		"home":
			return _home_target(s)
	return null


## The Far Shores this pilgrim has not yet looked on (those this world has): set foot on, or seen from the deck.
func shores_left() -> Array:
	var out: Array = []
	if w == null or w.terrain == null:
		return out
	for land in SHORES:
		if w.terrain.isles.any(func(il): return str(il.key) == land) and not w.visited.has("isle_" + land) and not w.visited.has("shore_seen_" + land):
			out.append(land)
	return out


## Whether a heart of the Far Shores that fits the eighth bowl is in the pack (the "shores" step's choice made).
func heart_held() -> bool:
	return w != null and w.has_method("_has_key") and w._has_key([["heart", 1]])


## (0.41) At sea, close in under a Far Shore not yet looked on, while Sigrun's word stands: it is looked on from the deck.
func _shore_from_sea(p: Vector3) -> void:
	if w.terrain == null or not w.terrain.is_water(p.x, p.z, 0.5):
		return
	var il: Dictionary = w.terrain.isle_at(p.x, p.z, SHORE_SEA)
	var land := str(il.get("key", ""))
	if not land in SHORES or w.visited.has("isle_" + land) or w.visited.has("shore_seen_" + land):
		return
	w.visited["shore_seen_" + land] = true
	if w.hud:
		var lit_: bool = w.get("heralds") != null and w.heralds.out() and not w.heralds.felled("herald_" + land)
		w.hud.notify("%s, from the deck%s\nSigrun will count it as looked on." % [str(il.name), ": a thin white light walks it" if lit_ else ""])


## Where a shore's step sends one: its herald's white light, once the heralds walk (WHeralds), else the town of the
## shore's teller, who has had Sigrun's word.
func shore_target(land: String):
	if w.get("heralds") != null and w.heralds.out() and not w.heralds.felled("herald_" + land):
		var hs: Vector2 = w.heralds.spot("herald_" + land)
		if hs != Vector2.INF:
			return w.gpos(hs)
	var teller := str(WBowls.of(land).get("teller", ""))
	if WPlaces.PEOPLE.has(teller):
		return w.gpos(WPlaces.spos(str(WPlaces.PEOPLE[teller].at)))
	return null


func _ruin_pos(id: String):
	if w.hall:
		match id:
			"lake_stair":
				return w.hall.stair_top
			"tenth_shore":
				return w.hall.shore_b
			"tenth_hall":
				return w.hall.mid
			"tenth_page":
				return w.hall.page_pos
	if WHeralds.HERALDS.has(id) and w.get("heralds") != null:
		var hs: Vector2 = w.heralds.spot(id)
		return w.gpos(hs) if hs != Vector2.INF else null   # where it walks today (WHeralds)
	for r in w.ruins:
		if r.id == id:
			return r.pos
	# A place that is not a ruin: a wreck, a pier, the near isles' own spots (WIsleFolk)
	if WPlaces.ruin_at.has(id):
		return w.gpos(WPlaces.ruin_at[id])
	return null


## A fouled bowl's key, if this pilgrim lacks it: [what to do, where] (else []).
func _key_wanted(i: int) -> Array:
	if i < 0 or not w.has_method("key_for"):
		return []
	var k: Array = w.key_for(i)
	if k.is_empty() or w._has_key(k):
		return []
	return w.key_hint(i)


func step_text(q: Dictionary) -> String:
	var s := step_of(q)
	if s.is_empty():
		return ""
	var t: String = shown_text(s.text)
	match s.t:
		"home":
			if home_need(s) > 1:
				t += "   %d / %d" % [mini(home_have(q), home_need(s)), home_need(s)]
		"kill", "watch":
			t += "   %d / %d" % [int(q.have), int(s.n)]
		"count":
			t += "   %d / %d" % [w.lit.size(), int(s.n)]
			if int(s.n) == 8 and q.get("main", false) and w.lit.size() < 8:
				var left := shores_left()
				if not left.is_empty():
					# The heart taken before every shore was seen: the rest stay as goals on the way
					t += "\nStill to look on, for Sigrun: %s." % ", ".join(left.map(func(l): return str(WIsles.THEMES[l].name).replace("The ", "the ")))
		"gather":
			t += "   %d / %d" % [mini(w.inv.count(s.item), int(s.n)), int(s.n)]
		"books":
			var all := keeps().size()
			t += "   %d / %d" % [all - books_left(q).size(), all]
		"shores":
			t += "   %d / %d" % [SHORES.size() - shores_left().size(), SHORES.size()]
	return t


## The step as the quest card at the top left shows it (0.51): its first sentence and its count. The how of it,
## and any line beneath, stay in the journal.
func short_step(q: Dictionary) -> String:
	var t := step_text(q).split("\n")[0]
	var count := ""
	var at := t.rfind("   ")
	if at > 0 and t.substr(at).strip_edges().contains(" / "):
		count = t.substr(at)
		t = t.substr(0, at)
	return first_sentence(t) + count


static func first_sentence(t: String) -> String:
	for i in range(1, t.length() - 1):
		if t[i] in ".!?" and t[i + 1] == " ":
			return t.substr(0, i + 1)
	return t


## The small next thing on a long beacon step: carry the oil you have, or make it, or fetch what it takes.
func next_hint(q: Dictionary) -> String:
	var s := step_of(q)
	if not s.is_empty() and s.t == "books":
		var held := books_left(q).filter(func(k): return w.inv.count(k.book) > 0).size()
		var left := books_left(q).size()
		if held > 0 and held == left:
			return "Next: carry the day-book%s to Ione at Mourner's Rest." % ("" if held == 1 else "s")
		var kh := _keep_hint(q, _books_next(q)[1])
		if kh != "":
			return kh
		return "Next: search the keeps for the day-books (%d in your pack)." % held if held > 0 else ""
	if not s.is_empty() and s.t == "shores":
		var left := shores_left()
		if left.is_empty():
			return ""
		var names: Array = left.map(func(l): return str(WIsles.THEMES[l].name).replace("The ", "the "))
		return "Next: %s (land, or sail in close under %s: a white light walks %s)." % [", ".join(names), "each" if left.size() > 1 else "it", "each" if left.size() > 1 else "it"]
	if s.is_empty() or not s.t in ["count", "kindle"]:
		return ""
	var nb: int = int(s.beacon) if s.t == "kindle" else w.next_dark_beacon(w.player.global_position)
	if nb >= 0:
		var kh := _key_wanted(nb)
		if kh.size() == 2 and str(kh[0]) != "":
			return KEY_HINT + str(kh[0])
	if s.t == "kindle":
		return ""
	var jars: int = w.inv.count("beacon_oil")
	if jars > 0:
		var t = target_of(q)
		var name := "the nearest dark beacon"
		for i in 8:
			if t is Vector3 and w.beacon_nodes[i].pos.distance_to(t) < 1.0:
				name = WPlaces.BEACONS[i].name.replace("The ", "the ")
		return "Next: carry your oil (%d) to %s." % [jars, name]
	var oil: int = w.inv.count("oil")
	var salt: int = w.inv.count("salt")
	var herb: int = w.inv.count("herb")
	if oil < 2:
		return "Next: get lamp oil at the Lantern Well (%d / 2)." % oil
	if herb < 4:
		return "Next: pick ash-bloom on the lee slopes (%d / 4)." % herb
	if salt < 10:
		return "Next: find salt (%d / 10)." % salt
	return "Next: make beacon oil at a workbench."


func refresh_hud() -> void:
	if not w or not w.hud:
		return
	if not quests.has(tracked) or quests[tracked].state != "active":
		tracked = "main" if quests.has("main") and quests.main.state == "active" else ""
		if tracked == "" and not active().is_empty():
			tracked = active()[0].id
	if tracked == "":
		w.hud.set_objective("")
		return
	var q: Dictionary = quests[tracked]
	var line := "%s\n%s" % [q.title, short_step(q)]
	var hint := next_hint(q)
	if hint != "":
		line += "\n" + hint
	# How far, and which way
	var t = target_of(q)
	if t is Vector3 and w.player:
		var me: Vector3 = w.player.global_position
		var d := Vector2(t.x - me.x, t.z - me.z).length()
		if d > 15.0:
			line += "\n%d m %s" % [int(d), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(t.x, t.z))]
	w.hud.set_objective(line)
	_check_recover()
	_check_home()


# ------------------------------------------------------------------ what happens in the waste

func on_event(kind: String, data: Dictionary) -> void:
	match kind:
		"kill":
			if not Net.authority():
				return
			var p: Vector3 = data.pos
			_hold_kill(p)
			for q in active():
				var s := step_of(q)
				if s.t == "kill":
					if s.has("beast"):
						continue   # only that one beast's fall counts (WIsleFolk)
					var c = target_of(q)
					if c != null and p.distance_to(c) < 70.0:
						_progress(q.id, 1, int(s.n))
				elif s.t == "watch" and w.night:
					var wc = target_of(q)
					if wc != null and Vector2(p.x, p.z).distance_to(Vector2(wc.x, wc.z)) < (50.0 if s.has("ruin") else watch_reach(str(s.get("at", "")))):
						_progress(q.id, 1, int(s.n))
		"move":
			var p: Vector3 = data.pos
			for q in active():
				var s := step_of(q)
				if s.t == "shores" or (s.t == "count" and int(s.n) == 8 and q.get("main", false)):
					_shore_from_sea(p)   # (and the shores left as goals once a heart is held)
					if s.t == "shores" and (shores_left().is_empty() or heart_held()):
						ask_advance(q.id)
				elif s.t == "reach":
					var c = target_of(q)
					var r := 40.0 if s.has("at") else 25.0
					var down: bool = c != null and w.hall != null and (w.hall.inside(c) or w.hall.inside(p))
					if c != null and (p.distance_to(c) < r if down else Vector2(p.x, p.z).distance_to(Vector2(c.x, c.z)) < r):
						if s.has("with") and w.isle_folk and not w.isle_folk.beside(str(s.with), p):
							continue   # the one to be brought is not here yet
						ask_advance(q.id)
		"lit":
			if not Net.authority():
				return
			for q in active():
				var s := step_of(q)
				if (s.t == "kindle" and int(s.beacon) == int(data.beacon)) or (s.t == "count" and w.lit.size() >= int(s.n)):
					advance(q.id, int(q.stage))
				elif s.t == "shores" and w.lit.size() >= 8:
					advance(q.id, int(q.stage))   # the eighth lit before every shore was seen: the step has had its day
		"bowl":
			if not Net.authority():
				return
			for q in active():
				var s := step_of(q)
				if s.t == "trial" and str(s.land) == str(data.land):
					advance(q.id, int(q.stage))
		"dawn":
			if not Net.authority():
				return
			letters()
			_hold_dawn()
			_bell_nudge()
			for q in active():
				var s := step_of(q)
				if s.t == "watch" and int(q.have) >= int(s.n):
					advance(q.id, int(q.stage))
	refresh_hud()


## (Host, at dawn) The long way from the fifth fire to the sixth (review part 5; Stefan chose a nudge, 26 December):
## while the road waits on Deep Oil and nobody of the fellowship has begun on it, every BELL_EVERY dawns the
## Kraken-Bell is heard across the water, so the road's next goal is not lost under the sea's other work.
const BELL_EVERY := 2
const BELL_HEARD := "In the night the Kraken-Bell rang, far out on the water. The Bell-Wound is up. Its ichor makes the Deep Oil the sixth bowl wants."

func _bell_nudge() -> void:
	if not quests.has("main") or quests.main.state != "active":
		return
	var s := step_of(quests.main)
	if s.get("t", "") != "count" or str(s.get("key", "")) != "deep_oil" or w.lit.size() >= int(s.n):
		return
	if w.inv.count("bell_ichor") > 0 or w.inv.count("deep_oil") > 0:
		return
	var since := int(w.flags.get("bell_heard_day", -1))
	if since >= 0 and int(w.day) - since < BELL_EVERY:
		return
	if since < 0:
		w.flags["bell_heard_day"] = int(w.day)   # (the first dawn after the turn: Corvin has just told it)
		return
	w.flags["bell_heard_day"] = int(w.day)
	w.shared("_w_note", [BELL_HEARD])


# ------------------------------------------------------------------ the home's own steps (0.42)
# A "home" step is done by doing a thing at your own fire, not by going anywhere: the home tales (home1, home2,
# farm1, farm2, cat1, way1) teach the camp, the fields, the hens, the cat and the waystones a step at a time.
# Its "do" names what. Most are a state of the world, looked at as each pilgrim goes (built: every piece of "kinds"
# stands; snug: a lit snug camp; beds and comfort: at the best lit fire; settler; sown: a planter with a crop in it;
# loose, fed, guarded, chick: at the best coop; cat, ride: this pilgrim's own; waystones: a named pair; rested).
# A state already true when the step comes passes at once: a camp built before the tale was told still counts.
# The rest are deeds (HOME_DEEDS), counted by the host as they are done, by anyone of the fellowship. "n" is how
# many (1 by default; for built, every kind); "item" narrows a harvest to its crop; "near" is the piece the
# compass points to (the nearest of that kind, else the nearest campfire).

const HOME_DEEDS := ["harvest", "eggs", "sit", "cook", "travel", "shot_stand", "shot_kneel", "shot_rest", "cover"]
## The gun drill's deeds (drill1): done out in the waste, not at a fire, so the compass points nowhere for them.
const DRILLS := ["shot_stand", "shot_kneel", "shot_rest", "cover"]

static func home_need(s: Dictionary) -> int:
	if str(s.get("do", "")) == "built" and not s.has("n"):
		return (s.get("kinds", []) as Array).size()
	return int(s.get("n", 1))


## How far a home step stands: the deeds counted so far, or the state as it is now.
func home_have(q: Dictionary) -> int:
	var s := step_of(q)
	var what := str(s.get("do", ""))
	if what in HOME_DEEDS:
		return int(q.get("have", 0))
	var pieces: Dictionary = w.pieces
	match what:
		"built":
			var n := 0
			for k in s.get("kinds", []):
				for pid in pieces:
					if str(pieces[pid].kind) == str(k) or WBuilder.acts(str(pieces[pid].kind)) == str(k):
						n += 1
						break
			return n
		"snug":
			for pid in pieces:
				if pieces[pid].kind == "campfire" and w.burning(pid) and w.snug_fire(pid):
					return 1
			return 0
		"beds", "comfort":
			var best := 0
			for pid in pieces:
				if pieces[pid].kind != "campfire" or not w.burning(pid):
					continue
				if what == "beds":
					best = maxi(best, w.settlers.beds_at(pid) if w.get("settlers") else 0)
				else:
					best = maxi(best, w.comfort(pieces[pid].pos))
			return best
		"settler":
			return (w.settlers.list as Array).size() if w.get("settlers") else 0
		"sown":
			for pid in pieces:
				if pieces[pid].kind == "planter" and str(pieces[pid].get("crop", "")) != "":
					return 1
			return 0
		"loose", "fed", "guarded", "chick":
			var best := 0
			if w.get("flock") == null:
				return 0
			for pid in pieces:
				if pieces[pid].kind != "coop":
					continue
				var f: Dictionary = w.flock.of(pid)
				var birds: int = (f.get("birds", []) as Array).size()
				match what:
					"loose":
						best = maxi(best, birds)
					"fed":
						if birds > 0 and w.flock.feed_left(f) > 0.0:
							best = 1
					"guarded":
						if birds > 0 and w.coop_guarded(pieces[pid].pos):
							best = 1
					"chick":
						if WFlock.count(f, "chick") > 0:
							best = 1
			return best
		"cat":
			return 1 if w.cat != null else 0
		"ride":
			return 1 if w.player != null and w.player.mount != null else 0
		"waystones":
			var best := 0
			for pid in pieces:
				if pieces[pid].kind == "portal":
					best = maxi(best, 2 if w.portal_pair(pid) >= 0 else 1)
			return best
		"rested":
			return 1 if float(w.rested) > 0.0 else 0
	return 0


## (Each pilgrim, as the HUD is drawn) A home step whose state is reached is asked to move on.
func _check_home() -> void:
	for q in active():
		var s := step_of(q)
		if not s.is_empty() and s.t == "home" and not str(s.get("do", "")) in HOME_DEEDS and home_have(q) >= home_need(s):
			ask_advance(q.id)


## A deed done at home, by this pilgrim: told to the host, who counts it (see home_did).
func home_deed(what: String, n := 1, item := "") -> void:
	if not _home_wanted(what):
		return
	w.shared("_rq_qdid", [Net.me(), what, n, item])


func _home_wanted(what: String) -> bool:
	for q in active():
		var s := step_of(q)
		if not s.is_empty() and s.t == "home" and str(s.get("do", "")) == what:
			return true
	return false


## (Host) A deed done at home: each home step that wants it counts it.
func home_did(what: String, n := 1, item := "") -> void:
	if not Net.authority():
		return
	for q in active():
		var s := step_of(q)
		if s.is_empty() or s.t != "home" or str(s.get("do", "")) != what:
			continue
		if s.has("item") and str(s.item) != item:
			continue
		_progress(q.id, n, home_need(s))


## Where a home step's compass points: the nearest piece it names, else the nearest campfire (none if none).
func _home_target(s: Dictionary):
	if w.player == null or str(s.get("do", "")) in DRILLS:
		return null
	var me: Vector3 = w.player.global_position
	var best = null
	for k in [str(s.get("near", "campfire")), "campfire"]:
		for pid in w.pieces:
			var pc: Dictionary = w.pieces[pid]
			if (str(pc.kind) == k or WBuilder.acts(str(pc.kind)) == k) and (best == null or me.distance_to(pc.pos) < me.distance_to(best)):
				best = pc.pos
		if best != null:
			return best
	return null


## A step's words as shown: its directions filled in, and {action} written as the key that does it.
static func shown_text(text: String) -> String:
	var t := WPlaces.words(text)
	if not "{" in t:
		return t
	var re := RegEx.create_from_string("\\{([a-z_]+)\\}")
	for m in re.search_all(t):
		if InputMap.has_action(m.get_string(1)):
			t = t.replace(m.get_string(0), "[%s]" % Game.key_text(m.get_string(1)))
	return t


## (Host, at dawn) Letters that come over the water: Solveig's answer to the olive ship's book, sent to her by Nell
## (WQuests "cove2"), comes the first dawn after, once for the world, and pays everyone as a step does.
const SOLVEIG_LETTER := "A letter comes over from Hrafnsey on the eel-boat, in a hand that shakes.\n\nSolveig writes: A lamp on the cove. I knew. I always knew, and I could never say it, because who would believe the keeper's girl over the Brines? I will not go over there. I am too old to hate anybody properly. But I will keep this book, and Ketil will read it when he is grown.\n\nWith it, wrapped in oilcloth: the last of her father's beacon oil. He would want it to light something true."
const SOLVEIG_GIVE := [["beacon_oil", 1], ["fittings_rare", 1], ["salve", 2]]

func letters() -> void:
	if w.flags.has("cove_told") and not w.flags.has("cove_letter"):
		w.shared("_w_flag", ["cove_letter"])
		w.shared("_w_letter", ["solveig"])


## (every machine) A letter come: its words, and what came with it.
func letter_came(who: String) -> void:
	if who != "solveig":
		return
	w.flags["cove_letter"] = true
	w.give(SOLVEIG_GIVE)
	if w.hud:
		w.hud.say(SOLVEIG_LETTER, 12.0)


func _progress(qid: String, n: int, need: int) -> void:
	var q: Dictionary = quests[qid]
	q.have = int(q.have) + n
	if int(q.have) >= need and step_of(q).t != "watch":
		advance(qid, int(q.stage))
	else:
		w.shared("_w_quest", [qid, q])


## Recovered things are counted the moment they are in someone's pack.
func _check_recover() -> void:
	# Several errands may want the same thing (a keepsake): each one found counts for one errand only
	var owed := {}
	var waiting := {}
	for q in active():
		var s := step_of(q)
		if s.is_empty():
			continue
		var key := "%s:%d" % [q.id, int(q.stage)]
		if s.t == "talk" and not (s.get("take", []) as Array).is_empty():
			owed[s.take[0]] = int(owed.get(s.take[0], 0)) + int(s.take[1])
		elif s.t == "choose" and str(s.item) != "":
			owed[s.item] = int(owed.get(s.item, 0)) + 1
		elif s.t == "recover" and _sent.has(key) and Time.get_ticks_msec() - int(_sent[key]) < 3000:
			owed[s.item] = int(owed.get(s.item, 0)) + 1
			waiting[q.id] = true
	for q in active():
		var s := step_of(q)
		if s.is_empty() or s.t != "recover" or waiting.has(q.id):
			continue
		if w.inv.count(s.item) > int(owed.get(s.item, 0)):
			owed[s.item] = int(owed.get(s.item, 0)) + 1
			ask_advance(q.id)


func ask_advance(qid: String) -> void:
	if not quests.has(qid):
		return
	var key := "%s:%d" % [qid, int(quests[qid].stage)]
	if _sent.has(key) and Time.get_ticks_msec() - int(_sent[key]) < 3000:
		return
	_sent[key] = Time.get_ticks_msec()
	w.shared("_rq_qadvance", [qid, int(quests[qid].stage)])


## The host moves a quest on by one step, if it is still at the step the asker saw.
func advance(qid: String, stage: int) -> void:
	if not Net.authority() or not quests.has(qid):
		return
	var q: Dictionary = quests[qid]
	if int(q.stage) != stage or q.state != "active":
		return
	var s := step_of(q)
	_moved_at["%s:%d" % [qid, stage]] = Time.get_ticks_msec()
	q.stage = stage + 1
	q.have = 0
	if s.has("flag"):
		w.flags[s.flag] = true
	if int(q.stage) >= q.steps.size():
		q.state = "done"
	w.shared("_w_quest", [qid, q])
	w.shared("_w_qstep", [qid, stage])


## Everyone hears a step completed, and is given what it gives.
func step_done(qid: String, stage: int) -> void:
	if not quests.has(qid):
		return
	var q: Dictionary = quests[qid]
	var st: Array = q.steps
	if stage >= st.size():
		return
	var s: Dictionary = st[stage]
	if s.has("flag"):
		w.flags[s.flag] = true
	# A tale let go and taken up again gives each step's things once only (so it is never a way to farm them)
	var gave_key := "tale_gave_" + str(q.get("story", ""))
	var gives_again: bool = q.has("story") and int(w.flags.get(gave_key, -1)) >= stage
	if q.has("story") and not gives_again:
		w.flags[gave_key] = stage
	if s.has("give") and not gives_again:
		w.give(s.give)
	if pays_away(q):
		w.steps_paid[qid] = maxi(int(w.steps_paid.get(qid, 0)), stage + 1)
	if s.has("leave") and w.inv.count(str(s.leave[0])) > 0:
		w.inv.take(str(s.leave[0]), int(s.leave[1]))   # left where the step was done (Hob's string at the Glass Forge)
		if s.has("left"):
			w.hud.notify(str(s.left))
	if s.get("t", "") == "choose" and q.has("chose_%d" % stage):
		var o: Dictionary = s.opts[clampi(int(q["chose_%d" % stage]), 0, s.opts.size() - 1)]
		if o.has("flag"):
			w.flags[str(o.flag)] = true
		if not gives_again:
			w.give(o.get("give", []))
		if o.has("rep") and not gives_again:
			w.rep[str(o.rep[0])] = int(w.rep.get(str(o.rep[0]), 0)) + int(o.rep[1])
		# Who had it of you remembers, and so does the one who did not (WKnown)
		var whos: Array = (s.opts as Array).map(func(x): return str(x.get("who", ""))).filter(func(x): return WPlaces.PEOPLE.has(x))
		var chosen := str(o.get("who", ""))
		if chosen in whos:
			for other in whos:
				if other != chosen:
					WKnown.note(w, chosen, "chose", str(q.title), str(WPlaces.PEOPLE[other].name))
					WKnown.note(w, other, "passed", str(q.title), str(WPlaces.PEOPLE[chosen].name))
	if s.get("reveal", "") == "beacons":
		for bp in WPlaces.beacon_points():
			w.reveal_place(bp, 60.0)
		w.hud.notify("The beacons are marked on your map.")
	if s.get("reveal", "") == "keeps" and not keeps().is_empty():
		for k in keeps():
			w.reveal_place(Vector2(k.pos.x, k.pos.z), 40.0)
			w.known_ruins[k.id] = true
		w.hud.notify("The Order's keeps are marked on your map.")
	if q.state == "done":
		_finish(q)
	else:
		var nxt := step_of(q)
		if not nxt.is_empty() and (q.id == tracked or q.get("main", false)):
			w.hud.notify("%s\n%s" % [q.title, shown_text(nxt.text)])
		_place_things(qid)
	refresh_hud()


# ------------------------------------------------------------------ what a pilgrim away is owed (polish 1.4)
# The main road's and the told tales' steps give things (the old oil, Benedek's measure) to each pilgrim on hand
# when the step is done, and a tale's end its reward. A friend who was away when the fellowship went on fell
# behind for good on a world that keeps going. Each character remembers how far each tale had paid it; on its
# next coming the rest is paid. The people's daily work is not: what was earned by others' errands stays theirs.

## Whether a tale's gifts are kept for a pilgrim who was away: the main road and the told tales.
static func pays_away(q: Dictionary) -> bool:
	return bool(q.get("main", false)) or q.has("story") or str(q.get("id", "")).begins_with("story_")


## The things one step gives this pilgrim: its own, and the chosen way's.
static func step_items(q: Dictionary, stage: int) -> Array:
	var out: Array = []
	if stage < 0 or stage >= (q.steps as Array).size():
		return out
	var s: Dictionary = q.steps[stage]
	out.append_array(s.get("give", []))
	if s.get("t", "") == "choose" and q.has("chose_%d" % stage):
		var o: Dictionary = s.opts[clampi(int(q["chose_%d" % stage]), 0, s.opts.size() - 1)]
		out.append_array(o.get("give", []))
	return out


static func end_items(q: Dictionary) -> Array:
	var r: Dictionary = q.get("reward", {})
	var out: Array = []
	if int(r.get("salt", 0)) > 0:
		out.append(["salt", int(r.salt)])
	out.append_array(r.get("items", []))
	return out


## How far each kept tale stands now (stages done, and one more once its end is paid): a new pilgrim's
## reckoning, so nothing from before their time is paid to them.
func paid_now() -> Dictionary:
	var out := {}
	for qid in quests:
		var q: Dictionary = quests[qid]
		if pays_away(q):
			out[qid] = q.steps.size() + 1 if q.state == "done" else int(q.stage)
	return out


## What this pilgrim is owed for the steps and ends done while they were away; marks it paid. Returns the
## things given.
func pay_owed() -> Array:
	var items: Array = []
	for qid in quests:
		var q: Dictionary = quests[qid]
		if not pays_away(q):
			continue
		var had := int(w.steps_paid.get(qid, -1))
		if had < 0:
			had = 0   # a tale begun while away: its steps all came after this pilgrim's time
		var upto := int(q.stage)
		for st in range(had, mini(upto, q.steps.size())):
			items.append_array(step_items(q, st))
		var now := upto
		if q.state == "done":
			if had <= q.steps.size():
				items.append_array(end_items(q))
			now = q.steps.size() + 1
		w.steps_paid[qid] = maxi(had, now)
	return items


func _finish(q: Dictionary) -> void:
	if WPlaces.PEOPLE.has(str(q.get("giver", ""))):
		WKnown.note(w, str(q.giver), "done", str(q.title))
	if q.has("story"):
		w.flags["done_" + str(q.story)] = true
	if q.get("main", false):
		w.flags["done_main"] = true
	w.sfx("choir", -6)
	var r: Dictionary = q.get("reward", {})
	var items: Array = []
	if int(r.get("salt", 0)) > 0:
		items.append(["salt", int(r.salt)])
	for it in r.get("items", []):
		items.append(it)
	w.give(items)
	if pays_away(q):
		w.steps_paid[str(q.id)] = q.steps.size() + 1
	var at: String = q.get("at", "")
	if at != "" and int(r.get("rep", 0)) > 0:
		w.rep[at] = int(w.rep.get(at, 0)) + int(r.rep)
	if q.get("main", false):
		w.hud.say("The Dead Beacons is complete. The waste goes on, and so do you.", 6.0)
	else:
		w.hud.notify("Done: %s" % q.title)
	_clear_things(q.id)


# ------------------------------------------------------------------ the people's work, offered fresh each dawn

func refresh_offers() -> void:
	if not Net.authority():
		return
	var rr := RandomNumberGenerator.new()
	rr.randomize()
	for k in WPlaces.SETTLEMENTS:
		var list: Array = offers.get(k, [])
		# Old offers fade if not taken
		list = list.filter(func(o): return rr.randf() < 0.5)
		while list.size() < OFFERS_PER:
			list.append(_make_offer(k, rr))
		offers[k] = list
	_offer_stories()
	w.shared("_w_offers", [offers])


## (Host) the tales whose tellers are ready, offered now (as at dawn) and told to all: for when a tale opens
## between dawns (the eighth fire opens the shrine-bowls' tellers) or a save comes back with one due.
func offer_stories() -> void:
	if not Net.authority():
		return
	if _offer_stories():
		w.shared("_w_offers", [offers])


## Stories open when their teller is ready. Whether any was put up.
func _offer_stories() -> bool:
	var any := false
	for sid in STORIES:
		var st: Dictionary = STORIES[sid]
		if quests.has("story_" + sid):
			continue
		if st.has("after") and not w.flags.has(st.after):
			continue
		if st.has("after_all") and not (st.after_all as Array).all(func(f): return w.flags.has(str(f))):
			continue
		if st.has("after_any") and not (st.after_any as Array).any(func(f): return w.flags.has(str(f))):
			continue
		if st.has("fires") and (not w.has_method("most_lit") or w.most_lit() < int(st.fires)):
			continue
		if st.has("lane") and (w.get("lights") == null or not w.lights.lane_lit(str(st.lane))):
			continue
		if WIsleFolk.HAMLETS.has(str(st.at)) and (w.get("isle_folk") == null or not w.isle_folk.placed(str(st.at))):
			continue   # a dwelling this world had no room for
		if not WIsleFolk.tale_ready(w, sid):
			continue   # a place it goes to that this world has not got
		if str(st.at) == "ferry" and (w.get("open_sea") == null or not w.open_sea.tale_ready()):
			continue   # the Grey Ferry, or a place its tale goes to, had no room on this world's water
		var list: Array = offers.get(st.at, [])
		var has := false
		for o in list:
			if o.get("story", "") == sid:
				has = true
		if not has and not story(sid).is_empty():
			list.append(_story_offer(sid))
			offers[st.at] = list
			any = true
	return any


func _story_offer(sid: String) -> Dictionary:
	var st: Dictionary = story(sid)
	var o := {"id": "story_" + sid, "story": sid, "title": st.title, "giver": st.giver, "at": st.at, "pitch": st.pitch,
		"steps": st.steps, "reward": st.reward, "stage": 0, "have": 0, "state": "offered"}
	if st.has("hands"):
		o.hands = st.hands   # given to the one who takes it up (Hob's string)
	return o


## A tale as this world tells it: a far tale's places are picked here, each the nearest of its kind of place
## to the teller's town (another of that land if the world has none of the kind), and filled into its words.
## Empty if the world has no such land.
func story(sid: String) -> Dictionary:
	var st: Dictionary = STORIES[sid].duplicate(true)
	if w and w.heaps and "{heap_" in str(st):
		st = w.heaps.fill(st)   # the plate grind's heaps, named (WHeaps)
	if st.get("way", false):
		var subs := way_pick()
		if subs.is_empty():
			return {}
		st.erase("way")
		return _filled(st, subs)
	if not st.has("pick"):
		return st
	var home := WPlaces.spos(st.at)
	var subs := {}
	var used := {}
	for key in st.pick:
		var want: Array = st.pick[key]
		var r = _far_pick(str(want[0]), str(want[1]), home, used)
		if r == null:
			return {}
		used[r.id] = true
		subs["{%s}" % key] = str(r.id)
		subs["{%s.n}" % key] = str(r.name)
	st.erase("pick")
	return _filled(st, subs)


## The second fire in hard ground, and a camp on the way to it ("way" tales): after the first fire and before the
## third, the next dark beacon from Cinderwick, if it stands at danger 3 or more; the camp, a plain ruin of the near
## waste (danger 2 at most) by the way there (between a fifth and four fifths of it, nearest the line). As the
## words to fill in ({A}, {A.n}, {A.dir}, {B.n}, {T}), or {} if this world has none.
func way_pick(min_tier := 3) -> Dictionary:
	if w == null or not w.has_method("most_lit") or w.most_lit() < 1 or w.most_lit() > 2:
		return {}
	var home: Vector2 = WPlaces.spos("cinderwick")
	var bi: int = w.next_dark_beacon(w.gpos(home))
	if bi < 0 or bi >= 8:
		return {}
	var bp: Vector2 = WPlaces.bpos(bi)
	var tier: int = w.tier_at(Vector3(bp.x, 0, bp.y))
	if tier < min_tier:
		return {}
	var way := bp - home
	var best = null
	var bd := 260.0
	for r in w.ruins:
		if str(r.get("far", "")) != "" or r.has("rare") or r.kind == "keep" or WPlaces.NAMED_RUINS.has(r.id) or w.tier_at(r.pos) > 2:
			continue
		var p := Vector2(r.pos.x, r.pos.z)
		var t: float = (p - home).dot(way) / maxf(1.0, way.length_squared())
		if t < 0.2 or t > 0.8:
			continue
		var d: float = p.distance_to(home + way * t)
		if d < bd:
			bd = d
			best = r
	if best == null:
		return {}
	var rp := Vector2(best.pos.x, best.pos.z)
	return {"{A}": str(best.id), "{A.n}": str(best.name), "{A.dir}": WPlaces.dir_word(home, rp), "{B.n}": str(WPlaces.BEACONS[bi].name), "{T}": str(tier)}


## Whether a pilgrim carries or wears one of these (a "shows" step: a piece shown to the one who asked for it).
func shows_one(ids: Array) -> bool:
	var worn: Array = (w.arms.get("wear", {}) as Dictionary).values() if w.get("arms") is Dictionary else []
	return ids.any(func(id): return w.inv.count(str(id)) > 0 or worn.has(str(id)))


## Whether a task at hand still asks for this thing (it is not sold off with the trinkets).
func wants_item(id: String) -> bool:
	for q in active():
		var s := step_of(q)
		if s.is_empty():
			continue
		if str(s.get("item", "")) == id or (s.get("take", []) as Array).size() > 0 and str(s.take[0]) == id:
			return true
		if id in (s.get("shows", []) as Array):
			return true
	return false


func _far_pick(land: String, kind: String, home: Vector2, used: Dictionary):
	var best = null
	var bd := INF
	var other = null
	var od := INF
	for r in w.ruins:
		if str(r.get("far", "")) != land or used.has(r.id) or r.has("rare"):
			continue
		var d := home.distance_to(Vector2(r.pos.x, r.pos.z))
		if r.kind == kind and d < bd:
			best = r
			bd = d
		if d < od:
			other = r
			od = d
	return best if best != null else other


func _filled(v, subs: Dictionary):
	if v is String:
		var out: String = v
		for k in subs:
			out = out.replace(k, subs[k])
		return out
	if v is Array:
		return (v as Array).map(func(x): return _filled(x, subs))
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _filled(v[k], subs)
		return d
	return v


func _make_offer(k: String, rr: RandomNumberGenerator) -> Dictionary:
	var givers: Array = []
	for pid in WPlaces.PEOPLE:
		if WPlaces.PEOPLE[pid].at == k and not WPlaces.PEOPLE[pid].get("no_quests", false):   # (the city's trades of the attractions give no errands: their voices are not cut)
			givers.append(pid)
	var giver: String = givers[rr.randi() % givers.size()]
	var gname: String = WPlaces.PEOPLE[giver].name
	var home: Vector2 = WPlaces.spos(k)
	var ruin: Dictionary = _ruin_near(home, 120.0, 520.0, rr)
	var kinds := ["gather", "gather", "hunt", "recover", "deliver", "scout", "nest", "watch", "find"]
	var kind: String = kinds[rr.randi() % kinds.size()]
	var land := str(WPlaces.SETTLEMENTS[k].get("shore", ""))
	var far_town := FAR_GOODS.has(land)
	var o := {"id": "", "giver": giver, "at": k, "stage": 0, "have": 0, "state": "offered", "kind": kind}
	var salt := 20
	var back := {"t": "talk", "who": giver, "text": "Return to %s at %s." % [gname, WPlaces.SETTLEMENTS[k].name]}
	match kind:
		"gather":
			var opts: Array = FAR_GOODS[land] if far_town else [["wood", 15, 30], ["stone", 15, 30], ["scrap", 6, 12], ["meat", 6, 12], ["cloth", 6, 12], ["herb", 5, 10], ["bone", 8, 16]]
			var g: Array = opts[rr.randi() % opts.size()]
			var n := rr.randi_range(g[1], g[2])
			var nm := Items.iname(g[0])
			o.title = "%s for %s" % [nm, WPlaces.SETTLEMENTS[k].name]
			o.pitch = ["We are short of %s, and the nights are long. Bring me %d, and I will make it worth your trouble." % [nm.to_lower(), n],
				"I need %d %s before the week is out. I will not ask where you find it." % [n, nm.to_lower()],
				"The wall needs mending and the stores are bare. %d %s would see us through." % [n, nm.to_lower()]][rr.randi() % 3]
			o.steps = [{"t": "gather", "item": g[0], "n": n, "who": giver, "text": "Bring %d %s to %s." % [n, nm, gname], "ask": "Here is the %s you asked for." % nm.to_lower(),
				"say": "Good. That will keep us another while."}]
			salt = int(Items.info(g[0]).value * n * 1.6) + 10
			if far_town:
				salt = int((int(Items.info(g[0]).value * n * 1.4) + 30) / FAR_PAY)   # (the far goods are dear already)
		"hunt":
			var n := rr.randi_range(6, 12)
			o.title = "Enemies at %s" % ruin.name
			o.pitch = "Forms have been gathering at %s. They come closer every night. Undo %d of them there, before they come all the way." % [ruin.name, n]
			o.steps = [{"t": "kill", "ruin": ruin.id, "n": n, "text": "Kill %d enemies at %s." % [n, ruin.name]}, back.merged({"ask": "%s is quiet, for now." % ruin.name, "say": "For now is all any of us get. Thank you."})]
			salt = 25 + n * 3
		"recover":
			var thing: String = KEEPSAKES[rr.randi() % KEEPSAKES.size()]
			o.title = "Something Left at %s" % ruin.name
			o.pitch = "We left %s behind at %s, the night we ran. It is foolish to want it. I want it." % [thing, ruin.name]
			o.steps = [{"t": "recover", "crate": "%s_0" % ruin.id, "item": "keepsake", "text": "Search %s for %s." % [ruin.name, thing]},
				back.merged({"ask": "I found it. %s." % thing.capitalize(), "say": "You found it. I did not think anyone would go. Here, take this, and my thanks.", "take": ["keepsake", 1]})]
			salt = 35
		"deliver":
			var others: Array = []
			for pid in WPlaces.PEOPLE:
				# (a far town sends only to the other far towns: no one carries a letter back over the sea)
				if WPlaces.PEOPLE[pid].at != k and WPlaces.in_town(pid) and (not far_town or WPlaces.on_shore(str(WPlaces.PEOPLE[pid].at))):
					others.append(pid)
			var to: String = others[rr.randi() % others.size()]
			var tp: Dictionary = WPlaces.PEOPLE[to]
			var item := "letter" if rr.randf() < 0.5 else "goods"
			o.title = "Carried to %s" % WPlaces.SETTLEMENTS[tp.at].name
			o.pitch = "This must reach %s at %s. I cannot leave the camp, and there is no one else I trust on the road." % [tp.name, WPlaces.SETTLEMENTS[tp.at].name]
			o.steps = [{"t": "deliver", "item": item, "who": to, "text": "Carry the %s to %s at %s." % [Items.iname(item).to_lower(), tp.name, WPlaces.SETTLEMENTS[tp.at].name],
				"ask": "%s sent this, from %s." % [gname, WPlaces.SETTLEMENTS[k].name], "say": "From %s? I had thought them dead. Thank you for carrying it. Take this for the road." % gname, "take": [item, 1]}]
			o.hands = [[item, 1]]
			salt = 20 + int(home.distance_to(WPlaces.spos(tp.at)) / 20.0)
		"scout":
			var far: Dictionary = _ruin_near(home, 300.0, 800.0, rr)
			o.title = "A Look at %s" % far.name
			o.pitch = "No one has come back from %s in a month. Go and look upon it. Tell me if anyone is left." % far.name
			o.steps = [{"t": "reach", "ruin": far.id, "text": "Go and look upon %s." % far.name},
				back.merged({"ask": "I have been to %s." % far.name, "say": "And? No. Do not tell me. I can see it in your face. Here, for your trouble."})]
			salt = 20 + int(home.distance_to(Vector2(far.pos.x, far.pos.z)) / 15.0)
			o.rid = far.id
		"nest":
			o.title = "A Nest at %s" % ruin.name
			o.pitch = "Something is swelling at %s, a nest of the lesser forms. If it is left, it will burst. Burn it out." % ruin.name
			o.steps = [{"t": "nest", "ruin": ruin.id, "text": "Destroy the nest at %s." % ruin.name},
				back.merged({"ask": "The nest at %s is burned." % ruin.name, "say": "Then we will sleep tonight, some of us. Thank you."})]
			salt = 45
		"watch":
			var n := rr.randi_range(8, 14)
			o.title = "The Wall of %s" % WPlaces.SETTLEMENTS[k].name
			o.pitch = "Stand the wall with us tonight. We are too few. Undo %d of the forms that come for %s, and see us to the dawn." % [n, WPlaces.SETTLEMENTS[k].name]
			o.steps = [{"t": "watch", "at": k, "n": n, "text": "Keep %s through the night: kill %d enemies within sight of it." % [WPlaces.SETTLEMENTS[k].name, n]},
				back.merged({"ask": "We kept the wall.", "say": "We did. I have not slept so well in a month as I did after the dawn. Take this."})]
			salt = 30 + n * 3
		"find":
			var nm: String = LOST[rr.randi() % LOST.size()]
			var kin: String = KIN[rr.randi() % KIN.size()]
			o.title = "Finding %s" % nm
			o.pitch = "My %s, %s, went to %s to scavenge and has not come back. Please. Find them." % [kin, nm, ruin.name]
			o.steps = [{"t": "find", "ruin": ruin.id, "name": nm, "text": "Find %s at %s." % [nm, ruin.name]},
				back.merged({"ask": "%s is alive. They are coming home." % nm, "say": "Alive. Alive. I have nothing worth what you have done. Take what I have."})]
			salt = 40
	o.reward = {"salt": salt, "items": _bonus(rr), "rep": 1}
	if far_town:
		o.reward = {"salt": int(salt * FAR_PAY), "items": _far_bonus(land, rr), "rep": 2}
		o["far"] = land
	return o


## What a far town adds to its pay: the land's own stuff or a trinket of it, mending or rifle rounds, and now
## and then a fitting.
func _far_bonus(land: String, rr: RandomNumberGenerator) -> Array:
	var stuff: String = str(Wasteland.FAR_FINDS.get(land, "scrap"))
	var pool := [[stuff, rr.randi_range(2, 4)], [str(FAR_TRINKETS.get(land, "coin")), 1], ["salve", 2], ["rifle", 40], ["fittings_fine", 1]]
	var out: Array = [pool[0] if rr.randf() < 0.5 else pool[rr.randi() % pool.size()]]
	if rr.randf() < 0.5:
		out.append(pool[rr.randi() % pool.size()])
	if rr.randf() < 0.2:
		out.append(["fittings_rare", 1])
	return out


func _bonus(rr: RandomNumberGenerator) -> Array:
	var pool := [["shells", 20], ["bandage", 2], ["meat", 3], ["oil", 1], ["cloth", 4], ["scrap", 4], ["salve", 1], ["coin", 2]]
	var out: Array = [pool[rr.randi() % pool.size()]]
	if rr.randf() < 0.35:
		out.append(pool[rr.randi() % pool.size()])
	return out


func _ruin_near(home: Vector2, rmin: float, rmax: float, rr: RandomNumberGenerator) -> Dictionary:
	var c: Array = []
	for r in w.ruins:
		var d := home.distance_to(Vector2(r.pos.x, r.pos.z))
		if d > rmin and d < rmax and not WPlaces.NAMED_RUINS.has(r.id) and not r.has("rare"):
			c.append(r)
	if c.is_empty():
		# None in the ring: the nearest fit one past it (it used to be any ruin in the world, named or rare, so a far
		# camp's errand could point across the sea; review, part 5)
		var best: Dictionary = {}
		var bd := INF
		for r in w.ruins:
			var d := home.distance_to(Vector2(r.pos.x, r.pos.z))
			if d > rmin * 0.5 and d < bd and not WPlaces.NAMED_RUINS.has(r.id) and not r.has("rare"):
				bd = d
				best = r
		return best if not best.is_empty() else w.ruins[rr.randi() % w.ruins.size()]
	return c[rr.randi() % c.size()]


func offers_from(pid: String) -> Array:
	var out: Array = []
	var k: String = WPlaces.PEOPLE[pid].at
	for o in offers.get(k, []):
		if o.giver == pid:
			out.append(o)
	return out


## Tales that are not let go: Hob's round (he walks on ahead, station by station) and the Ferryman's Way (the page).
const KEEP_HELD := ["round1", "round2", "round3", "round4", "ferryway"]

## Whether a task can be let go: the people's daily work, and a told tale (Stefan, 26 December: it goes back to
## its teller and can be taken up again from the start). The beacon road cannot, nor the tales in KEEP_HELD.
static func can_drop(q: Dictionary) -> bool:
	if q.get("main", false) or str(q.get("state", "")) != "active":
		return false
	return not str(q.get("story", "")) in KEEP_HELD


## (Host) A task let go: it leaves the journal of the whole fellowship and frees its place, so work that has
## gone wrong never holds a place for good (polish pass, 2.1). The people offer new work at dawn as ever.
func rq_drop(by: int, qid: String) -> void:
	if not Net.authority() or not quests.has(qid) or not can_drop(quests[qid]):
		return
	var title: String = quests[qid].title
	var who: String = str(Net.players[by].name) if Net.online and Net.players.has(by) and by != Net.me() else ""
	w.shared("_w_qdrop", [qid, who, title])
	if qid.begins_with("story_"):
		offer_stories()   # the teller has it to tell again


## (Everyone) The task is gone from the journal.
func on_drop(qid: String, who: String, title: String) -> void:
	if not quests.has(qid):
		return
	if WPlaces.PEOPLE.has(str(quests[qid].get("giver", ""))):
		WKnown.note(w, str(quests[qid].giver), "dropped", title)
	_clear_things(qid)
	quests.erase(qid)
	if tracked == qid:
		tracked = "main" if quests.has("main") else ""
	w.hud.notify(("%s let go of: %s" % [who, title]) if who != "" else "Let go: %s" % title)
	refresh_hud()


func accept(o: Dictionary) -> void:
	w.shared("_rq_accept", [Net.me(), o.at, o.id if o.id != "" else o.title])


func _find_offer(k: String, key: String) -> int:
	var list: Array = offers.get(k, [])
	for i in list.size():
		var o: Dictionary = list[i]
		if o.id == key or (o.id == "" and o.title == key):
			return i
	return -1


func rq_accept(by: int, k: String, key: String) -> void:
	if not Net.authority():
		return
	var i := _find_offer(k, key)
	if i < 0:
		return
	var side := 0
	for q in active():
		if not q.get("main", false):
			side += 1
	if side >= MAX_ACTIVE:
		Net.call_peer(by, "_w_note", ["You carry too much work already. Finish something first."])
		return
	var o: Dictionary = offers[k][i]
	offers[k].remove_at(i)
	var qid: String = o.id if o.id != "" else "q%d" % next_id
	next_id += 1
	o.id = qid
	o.state = "active"
	quests[qid] = o
	w.shared("_w_offers", [offers])
	w.shared("_w_quest", [qid, o])
	if o.has("hands"):
		Net.call_peer(by, "_w_give", [o.hands])
	# Quests belong to the whole fellowship: everyone hears of it and follows it
	w.shared("_w_taken", [by, qid])


func _place_things(qid: String) -> void:
	var q: Dictionary = quests[qid]
	_home_again(q)
	if q.state != "active":
		_clear_things(qid)
		return
	var s := step_of(q)
	if marks.has(qid + "#lost") and found_at(q, wanted_item(s)) != str(marks[qid + "#lost"]):
		var lc: String = marks[qid + "#lost"]
		marks.erase(qid + "#lost")
		if not marks.values().has(lc):
			w.crate_unmark(lc)   # handed in at last, or the tale moved on: the lost thing's light goes out
	if s.is_empty():
		return
	if s.t == "nest" and not nests.has(qid):
		var c = target_of(q)
		if c != null:
			nests[qid] = w.make_nest(qid, c + Vector3(3, 0, 2))
	if s.t == "find" and not finds.has(qid):
		var c = target_of(q)
		if c != null:
			finds[qid] = w.make_lost(qid, c + Vector3(-2, 0, 3), s.name)
	if marks.has(qid) and (s.t != "recover" or marks[qid] != s.get("crate", "")):
		# Unless another quest still shows its find on the same crate
		var c: String = marks[qid]
		marks.erase(qid)
		if not marks.values().has(c):
			w.crate_unmark(c)
	if s.t == "recover" and not marks.has(qid) and w.crates.has(s.crate):
		marks[qid] = s.crate
		w.crate_mark(s.crate, s.item)
	# A books step shows each keep's day-book on its chest, until it is handed in
	var want_books := {}
	if s.t == "books":
		for k in books_left(q):
			want_books["%s#%s_0" % [qid, k.id]] = k.book
	for mk in marks.keys():
		if str(mk).begins_with(qid + "#") and not want_books.has(mk):
			var c: String = marks[mk]
			marks.erase(mk)
			if not marks.values().has(c):
				w.crate_unmark(c)
	for mk in want_books:
		var c: String = str(mk).get_slice("#", 1)
		if not marks.has(mk) and w.crates.has(c):
			marks[mk] = c
			w.crate_mark(c, want_books[mk])
	if s.t == "books" and books_left(q).is_empty():
		advance(qid, int(q.stage))   # (the host) a world with no keeps, or every book in: the step passes
	if s.t == "recover" and q.get("main", false) and (w.flags.has("rarefind_" + str(s.crate).trim_suffix("_0")) or not w.crates.has(s.crate)):
		advance(qid, int(q.stage))   # (the host) Dren's order found already, or a world with no Command Dome
	if s.t == "shores" and (w.lit.size() >= 8 or shores_left().is_empty() or heart_held()):
		advance(qid, int(q.stage))   # (the host) eight fires already, every shore known (or none in this world), or a heart held
	if s.t == "count" and q.get("main", false) and w.lit.size() >= int(s.n):
		advance(qid, int(q.stage))   # (the host) its fires lit while an earlier step stood (the shores)
	if s.t == "trial" and w.flags.has("trial_" + str(s.land)):
		advance(qid, int(q.stage))   # (the host) its bowl was kept already, before the tale was taken up
	if s.t == "kill" and s.has("beast") and w.flags.has("tale_felled_" + str(s.beast)):
		advance(qid, int(q.stage))   # (the host) that one was beaten already
	if s.t == "kindle" and not q.get("main", false) and int(s.beacon) in w.lit:
		advance(qid, int(q.stage))   # (the host) a tale's fire lit already (the Lay of the Ninth)
	if s.t != "nest" and nests.has(qid):
		if is_instance_valid(nests[qid]):
			nests[qid].queue_free()
		nests.erase(qid)
	if s.t != "find" and finds.has(qid):
		_send_home(qid)


## The lost one of a "find" quest whose step has passed: they get up, say goodbye and walk off home (WLost.leave),
## and pass from sight on the road by themselves.
func _send_home(qid: String) -> void:
	var f = finds.get(qid)
	finds.erase(qid)
	if f != null and is_instance_valid(f):
		if f.has_method("leave"):
			f.leave()
		else:
			f.queue_free()


## A "find" quest past its find step (or done): the one it found is home, near the one who asked. The newest
## few in each town (WLost.HOME_PER_TOWN).
func _home_again(q: Dictionary) -> void:
	var qid := str(q.get("id", ""))
	if q.get("kind", "") != "find" or homes.has(qid) or Net.dedicated or w.terrain == null:
		return
	if q.state == "active" and step_of(q).get("t", "") == "find":
		return
	if q.state != "active" and q.state != "done":
		return
	var newer := 0
	for o in quests.values():
		if o.get("kind", "") == "find" and str(o.get("at", "")) == str(q.get("at", "")) and str(o.id) != qid \
				and int(str(o.id).trim_prefix("q")) > int(qid.trim_prefix("q")) and (o.state == "done" or (o.state == "active" and step_of(o).get("t", "") != "find")):
			newer += 1
	if newer >= WLost.HOME_PER_TOWN:
		return
	var n = WLost.home_folk(w, q)
	if n != null:
		homes[qid] = n


func _clear_things(qid: String, hard := false) -> void:
	for mk in marks.keys():
		if str(mk).begins_with(qid + "#"):
			var c: String = marks[mk]
			marks.erase(mk)
			if not marks.values().has(c):
				w.crate_unmark(c)
	if marks.has(qid):
		var c: String = marks[qid]
		marks.erase(qid)
		if not marks.values().has(c):
			w.crate_unmark(c)
	if finds.has(qid) and not hard:
		_send_home(qid)   # (a quest done or dropped while they still stood there: they go home all the same)
	for d in [nests, finds]:
		if d.has(qid):
			if is_instance_valid(d[qid]):
				d[qid].queue_free()
			d.erase(qid)


## A crate opened for a quest holds what the quest is looking for.
func cache_items(crate_id: String) -> Array:
	var out: Array = []
	for q in active():
		var s := step_of(q)
		if s.t == "recover" and s.crate == crate_id and WRares.chest_find(crate_id) == str(s.item):
			continue   # a rare place's chest gives its own find, once (Dren's last order on the beacon road)
		if s.t == "recover" and s.crate == crate_id and not q.get("cached_%d" % int(q.stage), false):
			q["cached_%d" % int(q.stage)] = true
			out.append([s.item, 1])
		elif s.t in ["talk", "choose", "deliver"]:
			# A thing found for this tale and lost since (dropped, a satchel gone to the dust, or in the pack
			# of a friend who has gone home) is where it was found again, once a day: no tale waits for good
			var it := wanted_item(s)
			var src := found_at(q, it)
			if it != "" and src == crate_id and int(q.get("refound_day", -1)) != w.day and not _container_has(crate_id, it):
				q["refound_day"] = w.day
				out.append([it, 1])
		elif s.t == "books":
			# A keep's chest keeps its day-book, once (each keep its own)
			for k in books_left(q):
				if crate_id == str(k.id) + "_0" and not q.get("cached_" + str(k.book), false) and keep_open(q, k):
					q["cached_" + str(k.book)] = true
					out.append([k.book, 1])
	return out


## The thing a step wants handed over, or "".
static func wanted_item(s: Dictionary) -> String:
	match str(s.get("t", "")):
		"talk":
			var take: Array = s.get("take", [])
			return str(take[0]) if not take.is_empty() else ""
		"choose", "deliver":
			return str(s.get("item", ""))
	return ""


## Every item an active step waits to have handed over (a tale's find, a herald's name-plate, a book).
func wanted_items() -> Dictionary:
	var out := {}
	for q in active():
		var it := wanted_item(step_of(q))
		if it != "":
			out[it] = true
	return out


## The crate an earlier step of this quest found a thing in, or "".
func found_at(q: Dictionary, item: String) -> String:
	if item == "":
		return ""
	var steps: Array = q.steps
	for k in range(mini(int(q.stage), steps.size()) - 1, -1, -1):
		var e: Dictionary = steps[k]
		if str(e.get("t", "")) == "recover" and str(e.get("item", "")) == item:
			return str(e.crate)
	return ""


func _container_has(crate_id: String, item: String) -> bool:
	if not w.containers.has(crate_id):
		return false
	var b := Inventory.new(14)
	b.from_data(w.containers[crate_id])
	return b.count(item) > 0


## What a person may say about the work at hand: [label, callable].
func talk_options(pid: String) -> Array:
	var out: Array = []
	for q in active():
		var s := step_of(q)
		if not s.is_empty() and s.t == "choose" and (str(s.item) == "" or w.inv.count(str(s.item)) > 0):
			# A choice: each of those it may go to offers to take it, and what follows differs
			for k in s.opts.size():
				if str(s.opts[k].who) == pid:
					out.append([WPlaces.words(str(s.opts[k].ask)), _choose.bind(q.id, int(q.stage), k, s)])
			continue
		if s.is_empty() or not s.has("who") or s.who != pid:
			continue
		match s.t:
			"talk":
				var take: Array = s.get("take", [])
				if s.has("shows") and not shows_one(s.shows):
					continue   # a piece to show, not yet made
				if take.is_empty() or w.inv.count(take[0]) >= int(take[1]):
					out.append([WPlaces.words(s.ask), _turn_in.bind(q.id, int(q.stage), s)])
				elif found_at(q, str(take[0])) != "":
					out.append([LOST_ASK, _lost_it.bind(str(q.id), found_at(q, str(take[0])), str(take[0]))])
			"gather":
				if w.inv.count(s.item) >= int(s.n):
					out.append([WPlaces.words(s.ask), _turn_in.bind(q.id, int(q.stage), s)])
			"deliver":
				if w.inv.count(s.item) > 0:
					out.append([WPlaces.words(s.ask), _turn_in.bind(q.id, int(q.stage), s)])
			"books":
				for k in books_left(q):
					if w.inv.count(k.book) > 0:
						out.append([str(s.ask) % str(k.name).replace("The ", "the "), _give_book.bind(q.id, int(q.stage), str(k.book), s)])
					elif str(k.way) == "riddle" and not keep_open(q, k) and not q.get("cached_" + str(k.book), false):
						# The Marsh Keep's riddle: asked, then its answers
						if not _riddle_heard:
							out.append([RIDDLE_ASK, _hear_riddle])
						else:
							for i in RIDDLE_ANSWERS.size():
								out.append([str(RIDDLE_ANSWERS[i][0]), _answer_riddle.bind(q.id, int(q.stage), str(k.land), i)])
	return out


## A pilgrim who has lost what a tale found can ask, and is sent back to where it was found (polish pass).
const LOST_ASK := "I've lost it."
const LOST_SAY := "Then go back where you found it. Things like that find their way home. It will be there again."

func _lost_it(qid: String, crate_id: String, item: String) -> String:
	if not marks.has(qid + "#lost"):
		marks[qid + "#lost"] = crate_id
		w.crate_mark(crate_id, item)
	return LOST_SAY


func _turn_in(qid: String, stage: int, s: Dictionary) -> String:
	# Once per step: a second click before the host's word comes back must not pay twice
	var key := "turn:%s:%d" % [qid, stage]
	if _sent.has(key) and Time.get_ticks_msec() - int(_sent[key]) < 8000:
		return ""
	_sent[key] = Time.get_ticks_msec()
	match s.t:
		"gather":
			w.inv.take(s.item, int(s.n))
		_:
			var take: Array = s.get("take", [])
			if not take.is_empty():
				w.inv.take(take[0], int(take[1]))
			elif s.t == "deliver":
				w.inv.take(s.item, 1)
	w.shared("_rq_qturn", [Net.me(), qid, stage])
	return WPlaces.words(s.get("say", ""))


## What a hand-in step takes from the pack ([] for none).
static func turn_items(s: Dictionary) -> Array:
	match str(s.get("t", "")):
		"gather":
			return [[str(s.item), int(s.n)]]
		"deliver":
			var tk: Array = s.get("take", [])
			return [[str(tk[0]), int(tk[1])]] if not tk.is_empty() else [[str(s.item), 1]]
		_:
			var take: Array = s.get("take", [])
			return [[str(take[0]), int(take[1])]] if not take.is_empty() else []


const TURN_LATE := 10.0   ## seconds after a step moved on that a hand-in for it is still a near miss, given back
var _moved_at := {}       ## (host) "qid:stage" -> msec that step was done
var _given_back := {}     ## (host) "by:qid:stage" -> true: a near miss given back once

## (Host) A hand-in: the step moves on; if it had moved on a moment before (a friend handed in first, or two
## clicks), what this pilgrim handed over goes back to them, once (review part 5: it used to be lost).
func rq_turn(by: int, qid: String, stage: int) -> void:
	if not Net.authority() or not quests.has(qid):
		return
	var q: Dictionary = quests[qid]
	if int(q.stage) == stage and q.state == "active":
		advance(qid, stage)
		return
	var key := "%s:%d" % [qid, stage]
	var gk := "%d:%s" % [by, key]
	if not _moved_at.has(key) or _given_back.has(gk) or (Time.get_ticks_msec() - int(_moved_at[key])) / 1000.0 > TURN_LATE:
		return
	if stage < 0 or stage >= (q.steps as Array).size():
		return
	var back := turn_items(q.steps[stage])
	if back.is_empty():
		return
	_given_back[gk] = true
	Net.call_peer(by, "_w_give", [back])
	Net.call_peer(by, "_w_note", ["Someone was there before you. What you brought is back in your pack."])


## A choice made: the thing goes to the one chosen, and the host keeps which (it decides what follows).
func _choose(qid: String, stage: int, k: int, s: Dictionary) -> String:
	var key := "turn:%s:%d" % [qid, stage]
	if _sent.has(key) and Time.get_ticks_msec() - int(_sent[key]) < 8000:
		return ""
	_sent[key] = Time.get_ticks_msec()
	if str(s.item) != "":
		w.inv.take(str(s.item), 1)   # (a choice with no thing handed over is only words: who is told)
	w.shared("_rq_qchoose", [qid, stage, k])
	return WPlaces.words(str(s.opts[k].get("say", "")))


## The host: a choice is kept with the tale, then it moves on.
func rq_choose(qid: String, stage: int, k: int) -> void:
	if not Net.authority() or not quests.has(qid):
		return
	var q: Dictionary = quests[qid]
	var s := step_of(q)
	if int(q.stage) != stage or q.state != "active" or s.get("t", "") != "choose" or k < 0 or k >= (s.opts as Array).size():
		return
	q["chose_%d" % stage] = k
	advance(qid, stage)
