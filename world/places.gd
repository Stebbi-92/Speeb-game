class_name WPlaces
extends RefCounted
## The Ashen Waste: where its people dwell, where its beacons stand dead, and what lies broken between them.
## Positions are on the ground plane (x, z). The waste runs from -2048 to 2048 on each side.
## The old middle (to a thousand paces out) holds the story; the far reaches beyond it hold more to find.

## How much wider than the first wide waste this world is laid out (0.41): 1 for a world begun before, 1.25 for a
## world begun since (a waste five kilometres across). Everything laid out across the land is laid out wider by it:
## the towns, the beacons, the ruins, the land's own hills and biomes, the coast and the isles beyond.
static var K := 1.0
static var SIZE := 4096.0
static var HALF := 2048.0
const OLD_HALF := 1000.0   ## the rim of the waste as it was first known (at K 1)


## Sets how wide this world is laid out (see K).
static func set_scale(k: float) -> void:
	K = k
	SIZE = 4096.0 * k
	HALF = 2048.0 * k
	WIsles.INLAND = 1760.0 * k
	WIsles.MAP_HALF = 6600.0 * k

## The settlements. Each keeps a few souls worth speaking with.
const SETTLEMENTS := {
	"cinderwick": {
		"name": "Cinderwick", "pos": Vector2(60, 620), "radius": 34.0, "wall": Color(0.36, 0.3, 0.26),
		"blurb": "A walled camp of salt-diggers, the first to take in the cast-out.",
	},
	"lanternwell": {
		"name": "The Lantern Well", "pos": Vector2(-480, 300), "radius": 30.0, "wall": Color(0.42, 0.36, 0.28),
		"blurb": "A village gathered about a deep well, where the last oil of the waste is drawn and rendered.",
	},
	# The Crossing grew into the waste's one city (0.41): its old palisade is the inner ward ("inner"), and a stone wall
	# a hundred paces out holds the quarters that grew up round it. Its gates shut at dusk.
	"hesk": {
		"name": "Saint Hesk's Crossing", "pos": Vector2(430, 190), "radius": 110.0, "inner": 36.0, "city": true, "wall": Color(0.4, 0.33, 0.27),
		"blurb": "The last city: a market at the meeting of the old roads, walled in stone. Everything has a price here, and salt pays it.",
	},
	"kiln": {
		"name": "The Quiet Kiln", "pos": Vector2(-320, -330), "radius": 30.0, "wall": Color(0.33, 0.28, 0.26),
		"blurb": "Smiths and potters working in the shell of a great kiln that has not been cold in forty years.",
	},
	"mourners": {
		"name": "Mourner's Rest", "pos": Vector2(530, -420), "radius": 30.0, "wall": Color(0.3, 0.3, 0.32),
		"blurb": "A camp among the graves, kept by those who still bury the dead in the old way.",
	},
	"gallowmere": {
		"name": "Gallowmere", "pos": Vector2(20, -720), "radius": 34.0, "wall": Color(0.28, 0.24, 0.22),
		"blurb": "A hard outpost on the dry bed of a lake. Its people put out the beacons, and they know it.",
	},
	# The far reaches, beyond the old rim
	"saltreach": {
		"name": "Saltreach", "pos": Vector2(1400, 600), "radius": 30.0, "wall": Color(0.46, 0.42, 0.38), "far": true,
		"blurb": "The last salt-camp before nothing. The caravans used to turn back here.",
	},
	"emberhollow": {
		"name": "Ember Hollow", "pos": Vector2(-1400, -600), "radius": 30.0, "wall": Color(0.3, 0.24, 0.22), "far": true,
		"blurb": "Coal-diggers in a crater that has stayed warm since the fall.",
	},
	"lastlight": {
		"name": "Last Light", "pos": Vector2(0, 1500), "radius": 28.0, "wall": Color(0.38, 0.34, 0.3), "far": true,
		"blurb": "A watchtower at the far rim that never let its lamp go out.",
	},
	# The towns of the Far Shores (0.16), each on its own shore past the far sea
	"hearthholm": {
		"name": "Hearthholm", "radius": 32.0, "wall": Color(0.26, 0.24, 0.22), "shore": "frost",
		"blurb": "Turf-roofed longhouses round a hot spring under the glacier. Forty-one hearths, each with a name.",
	},
	# A second, smaller place on a Far Shore, on its own clearing away from the first (0.31)
	"rimefold": {
		"name": "Rimefold", "radius": 24.0, "wall": Color(0.22, 0.21, 0.2), "shore": "frost", "second": true,
		"blurb": "A steading of turf halls on the lava field, where the ice iron is worked. Steam from the forge, day and night.",
	},
	# A camp of the living on each of the two far isles, on its own level clearing (0.31)
	"lenscamp": {
		"name": "Lens Camp", "radius": 20.0, "wall": Color(0.46, 0.5, 0.52), "shore": "quiet", "camp": true,
		"blurb": "Tents under the dead glass towers. The lens-seekers came for the stored light, and stayed for the quiet.",
	},
	"hatchpost": {
		"name": "Hatch Post", "radius": 22.0, "wall": Color(0.42, 0.41, 0.37), "shore": "domes", "camp": true,
		"blurb": "Salvagers in a ring of cleared domes. They cut dome steel by day and bar the hatches by night.",
	},
	"shadewell": {
		"name": "Shadewell", "radius": 24.0, "wall": Color(0.48, 0.3, 0.2), "shore": "sun", "second": true,
		"blurb": "A cistern camp in the shade of a mesa. The water traders keep the last full cistern in the Reach.",
	},
	"hanging": {
		"name": "The Hanging Town", "radius": 30.0, "wall": Color(0.5, 0.3, 0.2), "shore": "sun",
		"blurb": "Rooms cut into red rock, and a mirror-fire on the rim that signals to the caravans by day.",
	},
	"stillwater": {
		"name": "Stillwater", "radius": 30.0, "wall": Color(0.4, 0.38, 0.32), "shore": "steppe",
		"blurb": "A town of riverfolk and cat-riders on the slow water. Lamps on every post.",
	},
	"hornring": {
		"name": "Hornring", "radius": 24.0, "wall": Color(0.44, 0.4, 0.32), "shore": "steppe", "second": true,
		"blurb": "A herders' ring of felt tents out on the grass, inside a fence of stakes. Bells on every gate.",
	},
}

## The souls of the waste. "at" is a settlement; "off" places them within it.
## role: elder, trader, smith, healer, oilwright, gravekeeper, warden, scout, wanderer
const PEOPLE := {
	"maud": {
		"name": "Maud", "title": "Elder of Cinderwick", "at": "cinderwick", "off": Vector2(0, -8), "role": "elder", "robe": Color(0.42, 0.34, 0.3),
		"greet": "You walked out of the dust alive. Few do. Sit, if you can still bend.",
		"about": "I have kept this camp through thirty winters and eleven hundred nights. I buried my husband under the east wall, and my daughter under the west. I will not bury anyone else if I can help it.",
		"rumors": [
			"There is a dead beacon on the high ground <dir:B:0:cinderwick> of here. When it burned, nothing came out of the dark within a mile of it.",
			"The flats <dir:R:salt_caravans:cinderwick> of the camp are thick with scrap. The old caravans died there in a single night.",
			"Hesk's Crossing pays in salt for anything that was made before the fall. Keep what you find.",
		],
	},
	"tobin": {
		"name": "Tobin", "title": "Salt-digger", "at": "cinderwick", "off": Vector2(-12, 6), "role": "trader", "robe": Color(0.5, 0.45, 0.38),
		"greet": "Mind the pans. The crust breaks and the brine takes your boots.",
		"about": "I dig salt and I sell salt. When the night comes I pray with salt in my mouth. My mother said it keeps the voice of the forms out of your head. It has not yet failed me.",
		"rumors": [
			"A wagon went down in the gully <dir:R:tobin_wagon:cinderwick> of here. The driver is still in it, I think. I have not had the stomach to look.",
			"Dead trees burn hot and long. Cut them before the night and you will be glad of it.",
		],
	},
	"wren": {
		"name": "Wren", "title": "Watch of the Wall", "at": "cinderwick", "off": Vector2(14, 4), "role": "scout", "robe": Color(0.32, 0.36, 0.3),
		"greet": "Another mouth. Can you hold a gun, or only eat?",
		"about": "I keep the wall at night. I have counted every form I have put down since my brother died. The number is very large and it does not help.",
		"rumors": [
			"The forms come thickest in the hour before dawn. Save something for it.",
			"Build where you can see. A wall you cannot see over is a wall that something is already climbing.",
		],
	},
	"benedek": {
		"name": "Benedek", "title": "Oilwright of the Well", "at": "lanternwell", "off": Vector2(0, -6), "role": "oilwright", "robe": Color(0.48, 0.38, 0.22),
		"greet": "Do not bring a naked flame within ten paces of my vats.",
		"about": "My father rendered beacon oil for the Order before the Order failed. He taught me the measure of it: lamp oil, salt to cleanse it, and the ash-bloom to make it burn white. I have made very little of it since. There was no one left to carry it.",
		"rumors": [
			"Ash-bloom grows on the lee side of the dunes, where the wind cannot strip it.",
			"The well goes down further than any rope we have. On still nights you can hear something turning over at the bottom.",
		],
	},
	"sister_agna": {
		"name": "Sister Agna", "title": "Healer", "at": "lanternwell", "off": Vector2(-10, 8), "role": "healer", "robe": Color(0.62, 0.6, 0.56),
		"greet": "You are bleeding somewhere. You always are, out there.",
		"about": "I was a novice of the Silent Clerics when the night came down. The Order taught me to bind wounds and to keep silence. I have kept the first.",
		"rumors": [
			"Bind wounds with clean cloth and ash-bloom. A salve made of them will close what a bandage cannot.",
			"There was a hermit once who walked the nine trials. They say he came this way at the end of it. No one saw him leave.",
		],
	},
	"hesk_marro": {
		"name": "Marro", "title": "Factor of the Crossing", "at": "hesk", "off": Vector2(0, -10), "role": "trader", "robe": Color(0.5, 0.3, 0.24),
		"greet": "Welcome to the Crossing. Everything is for sale, and nothing is free.",
		"about": "My family has held the Crossing since before the beacons died. We traded with the Order, then with the raiders, then with whatever was left. We are still here. That is the whole of our wisdom.",
		"rumors": [
			"There is a tower <dir:R:order_tower:hesk> of the Crossing where the Order kept its records. The stair is gone but the vault is not.",
			"Gallowmere buys shells by the hundred. I would like to know why, and so would you.",
		],
	},
	"orla": {
		"name": "Orla", "title": "Caravan Mistress", "at": "hesk", "off": Vector2(12, 4), "role": "quartermaster", "robe": Color(0.36, 0.3, 0.4),
		"greet": "If you want work, I have work. If you want pity, try the Well.",
		"about": "I run the last caravan on the old roads. Three wagons, nine guards, a hundred miles of nothing. The guards change. The miles do not.",
		"rumors": [
			"The road to the Kiln passes near a field of standing stones. Do not camp among them.",
			"Things that were not forms have been seen on the salt at night. Taller, and quiet. They do not come close. Yet.",
		],
	},
	# The city's quarters (0.41), out between the Crossing's old palisade and the stone wall
	"odile": {
		"name": "Odile", "title": "Reeve of the Market", "at": "hesk", "off": Vector2(72.9, 8.5), "role": "trader", "robe": Color(0.46, 0.36, 0.2), "city": true,
		"greet": "Every stall here pays me a tithe of salt. You do not have a stall, so you pay me in patience.",
		"about": "I keep the weights honest. That is all a market is: a place where the weights are honest. When they stop being honest, it is a crowd, and crowds burn.",
		"rumors": [
			"The caravans come in at dusk or not at all. If you see a cart on the road after dark, do not go near it. It is not a cart any more.",
			"Salt crystal from the flats sells here for twice what it fetches anywhere else. Nobody asks why, and you should not either.",
		],
	},
	"iska": {
		"name": "Iska", "title": "Gunwright of the Row", "at": "hesk", "off": Vector2(43.8, 43.8), "role": "smith", "robe": Color(0.28, 0.27, 0.26), "city": true,
		"greet": "Put it on the bench. Barrel toward the wall. Always toward the wall.",
		"about": "My mother made guns for the Order. I mend them for anyone who pays. She would not have liked that, but she would have liked that they still fire.",
		"rumors": [
			"A gun that has been cleaned in the field is a gun that has been wiped. Bring it to the Row and I will take it down to the pins.",
			"The Basalt Keep's day-book says the Order's last gunwright walked into the heat and did not come out. I would like her tools.",
		],
	},
	"brother_pell": {
		"name": "Brother Pell", "title": "Keeper of the Archive", "at": "hesk", "off": Vector2(-43.8, -43.8), "role": "archivist", "robe": Color(0.5, 0.46, 0.4), "city": true,
		"greet": "Quietly. The paper hears you.",
		"about": "The Order wrote down everything. Where it built, where it buried, where it lost men. Most of it burned. What did not burn, I keep, and for a little coin I will read it to you.",
		"rumors": [
			"The archive has a map of the waste as it was before the fall. Half the roads on it are gone. The other half lead somewhere the Order did not want found.",
			"Brelm passed through here once, years before he went to the caves. He asked for a book about cats. We did not have one.",
		],
	},
	"varro": {
		"name": "Captain Varro", "title": "Captain of the Wall", "at": "hesk", "off": Vector2(58.0, -58.0), "role": "captain", "robe": Color(0.3, 0.32, 0.28), "city": true,
		"greet": "The gates shut at the bell. If you are outside when they shut, you stay outside. I do not open them for anyone I do not know.",
		"about": "Sixty on the wall, forty in the barracks, and the rest asleep or dead. The wall has never fallen. It has come close twice, and I was on it both times.",
		"rumors": [
			"Out past the dark country there is nothing that answers to a bell. Camp under a roof, behind walls, or do not camp.",
			"When the bell on our wall rings at night, every hand that can hold a gun comes up. Yours too, if you are inside.",
		],
	},
	"sule": {
		"name": "Sule", "title": "Master of the Pit", "at": "hesk", "off": Vector2(-34.0, 48.0), "role": "pitmaster", "robe": Color(0.42, 0.22, 0.2), "city": true,
		"greet": "You want to watch, it is a copper. You want to fight, it is free, and I pay you.",
		"about": "We keep forms in cages under the pit. The wardens bring them in from the dark country. People pay to see them die, and people pay more to see who dies with them.",
		"rumors": [
			"Three rounds in the pit, and you come out with coin and a fitting. Nobody has come out of the fourth. There is no fourth.",
			"The forms in the cages go quiet before a great night. We have learned to count on it.",
		],
	},
	"margery": {
		"name": "Margery", "title": "Keeper of the Lamplit Inn", "at": "hesk", "off": Vector2(-60.7, -6.4), "role": "elder", "robe": Color(0.5, 0.4, 0.34), "city": true,
		"greet": "A bed, a bowl, and a door that locks. That is what the city is for, in the end.",
		"about": "I came in through the south gate with nothing, thirty years ago, the night before they started shutting it at dusk. I have not been outside the wall since. I do not miss it.",
		"rumors": [
			"Travellers who sleep out past the towns come in grey and shaking. A night here and they are themselves again.",
			"The cast-out are not welcome in the quarters, not at first. Do something for the little towns, and word gets here before you do.",
		],
	},
	# The city's attractions (0.52): the bookmaker, the butcher's bounty board, the pawnbroker, the toll bridge, the river steps
	"crispin": {
		"name": "Crispin", "title": "Sule's Bookmaker", "at": "hesk", "off": Vector2(-50.5, 49.5), "no_quests": true, "role": "bookmaker", "robe": Color(0.34, 0.3, 0.22), "city": true,
		"greet": "Odds on anything. On the pit, on the weather, on you. Mostly on you.",
		"about": "I take every bet in the city and I know what every factor owes. Sule fights them; I count them. Between us the Crossing never has a dull afternoon.",
		"rumors": [
			"Red Anneka fights for Cinderwick's doors with a red rag on her fist. She wants Sule's Best. So do I: the book on that bout would keep me a year.",
			"Young Saltash owes me more than his father knows. His mother pays it. Don't tell either of them I said so.",
		],
	},
	"dagny": {
		"name": "Dagny", "title": "the Bonecutter", "at": "hesk", "off": Vector2(-32.5, 63.1), "no_quests": true, "role": "butcher", "robe": Color(0.46, 0.2, 0.18), "city": true,
		"greet": "If it walked in the dark and it's dead, I'll buy it. If it's still walking, I'll pay you to change that.",
		"about": "My shop's on the craft row, over the meat. My wall's the best in the city: every great one the fellowships ever brought down, chalked with who did it. I post the bounties. Rufus cuts what comes in, even the things that are not meat.",
		"rumors": [
			"A great one goes back to its lair and gets up again in three days. I pay for one a week. You'd be surprised how few collect.",
			"Pelts from the far side of the waste fetch double on Cloth-day. Not from me. From people with more money than sense.",
		],
	},
	"percival": {
		"name": "Percival", "title": "Pawnbroker", "at": "hesk", "off": Vector2(60.5, 9.0), "no_quests": true, "role": "pawnbroker", "robe": Color(0.3, 0.28, 0.34), "city": true,
		"greet": "Everything here was somebody's. Now it's for sale.",
		"about": "I hold what the city cannot pay for: rings, guns, once a beacon plaque. Most who pledge come back. Some do not. What they leave turns over on Cloth-day, when the carts bring new debts.",
		"rumors": [
			"There is a box behind the grille that I do not sell. The man who pledged it went out on the north road and the road kept him. Marro has asked to see it twice.",
			"Vincent the locksmith made my grille's lock. He says he keeps no copies. I keep my own key on a string round my neck.",
		],
	},
	"corrigan": {
		"name": "Corrigan", "title": "Toll-keeper", "at": "hesk", "off": Vector2(3.6, -119.2), "no_quests": true, "role": "tollkeeper", "robe": Color(0.36, 0.34, 0.3),
		"greet": "Name, and where from. It goes in the book. Everything goes in the book.",
		"about": "The toll began on the Hesk, the sixth day of the year, and on that day I take none. I sit on the bridge with nothing to do. I take the toll from dawn and lock the bar at dusk, and I write every name that crosses.",
		"rumors": [
			"The water under my bridge comes down the Sluice from the citadel's cistern. The Order cut that race. The Guild charges to ride it. That is the Crossing in one sentence.",
			"Desmond binds my toll books. He reads them first. Everybody in this city reads everything first.",
		],
	},
	"old_mag": {
		"name": "Old Mag", "title": "Washerwoman", "at": "hesk", "off": Vector2(27.3, -83.2), "no_quests": true, "role": "washer", "robe": Color(0.56, 0.52, 0.46), "city": true,
		"greet": "Mind the lines. Mind the steps. Mind your mouth near the water; it carries.",
		"about": "Fifty years on these steps. I've washed the Guild's linen and the Wall's and the wall lane's when they can pay. You hear everything said over a wall, washing. I repeat none of it. Nearly none.",
		"rumors": [
			"The children ride the Sluice when the clerk's at his dinner. Wynn holds the best time and tells everyone. Beat it, and he'll sulk a week.",
			"The Guild house lamp burns late most nights. Hedda Vane carries packets she does not open. That's all I'll say, and I've said it to nobody.",
		],
	},
	"hal": {
		"name": "Old Hal", "title": "Smith of the Kiln", "at": "kiln", "off": Vector2(0, -6), "role": "smith", "robe": Color(0.3, 0.26, 0.24),
		"greet": "Close the door. The heat is the only thing we own.",
		"about": "I have fed this kiln for forty years. It has never gone out, not once, not on the worst night. When it goes out I will go with it.",
		"rumors": [
			"Scrap from the old wagons is better iron than anything dug up now. Bring it to me.",
			"A workbench and a fire will let you make most of what you need. A good wall will let you live to use it.",
		],
	},
	"ysolde": {
		"name": "Ysolde", "title": "Potter", "at": "kiln", "off": Vector2(-12, 6), "role": "wanderer", "robe": Color(0.55, 0.42, 0.34),
		"greet": "Mind the jars. Each one holds someone's ashes.",
		"about": "When the dead cannot be buried, they are burned, and the ashes are given to me. I make them a jar. I write their name on it. There are four thousand jars at the Kiln.",
		"rumors": [
			"My brother went out <dir:R:piet_camp:kiln> of here to see if it could be lit. He did not come back. His name is Piet. I have not made his jar.",
		],
	},
	"ione": {
		"name": "Ione", "title": "Gravekeeper", "at": "mourners", "off": Vector2(0, -6), "role": "gravekeeper", "robe": Color(0.22, 0.22, 0.26),
		"greet": "You walk like someone who has been told they are alive and has not yet believed it.",
		"about": "I keep the graves and the names. I listen to the dead because no one else will. Lately they have had a great deal to say.",
		"rumors": [
			"The ground at Mourner's Rest is quiet at night. The forms do not walk on graves. I do not know why, and I do not ask.",
			"There are sealed vaults in the hills where the Order put its dead. Some were sealed from the inside.",
		],
	},
	"corvin": {
		"name": "Corvin", "title": "Warden of Gallowmere", "at": "gallowmere", "off": Vector2(0, -8), "role": "warden", "robe": Color(0.26, 0.2, 0.2),
		"greet": "You have the look of someone who has been lighting fires. Sit down before someone puts you out.",
		"about": "Gallowmere keeps the old bargain. We give the night what it asks, and it leaves us standing. You think that is cowardice. Come back when you have buried as many as I have.",
		"rumors": [
			"There is a mouth in the earth <dir:B:8:gallowmere> of here. The ninth beacon stands over it. That one was not put out. It was swallowed.",
		],
	},
	"brannoch": {
		"name": "Brannoch", "title": "Salt-boss of Saltreach", "at": "saltreach", "off": Vector2(0, -8), "role": "trader", "robe": Color(0.52, 0.48, 0.42),
		"greet": "Far from home, are you? Everyone here is.",
		"about": "I came out to dig the deep pans. Nobody else would. The salt is cleaner here and the forms are hungrier.",
		"rumors": [
			"The Crossing is <dir:S:hesk:saltreach> of here. They pay half what it is worth.",
			"Out past the pans there are wrecks nobody has picked over. Bring a big pack.",
		],
	},
	"tamsin": {
		"name": "Tamsin", "title": "Bone-setter", "at": "saltreach", "off": Vector2(-11, 6), "role": "healer", "robe": Color(0.6, 0.56, 0.5),
		"greet": "Sit. Show me where it hurts. It always hurts somewhere.",
		"about": "I set bones for diggers who fall into the pans. Most of them climb back out. I count that as a good year.",
		"rumors": [
			"Brine closes a wound faster than you would think. It also stings worse than you would think.",
		],
	},
	"gorm": {
		"name": "Gorm", "title": "Coal-master", "at": "emberhollow", "off": Vector2(0, -7), "role": "smith", "robe": Color(0.24, 0.2, 0.18),
		"greet": "Mind your step. The ground is warm for a reason.",
		"about": "The crater burns underneath. We dig the coal it has not eaten yet. It forges the best iron in the waste.",
		"rumors": [
			"The Kiln is <dir:S:kiln:emberhollow> of here. Hal and I trade iron when the roads are quiet.",
			"Something big sleeps in the hot rock. The forms walk around the Hollow, never through it.",
		],
	},
	"pell": {
		"name": "Pell", "title": "Lamp-trimmer", "at": "emberhollow", "off": Vector2(11, 5), "role": "oilwright", "robe": Color(0.46, 0.36, 0.22),
		"greet": "Coal smoke, lamp oil. You get used to both.",
		"about": "I trim the lamps down the shafts so the diggers can see. When a lamp goes out down there, someone has to go and find out why.",
		"rumors": [
			"Oil burns longer if you strain it through salt. Old trick from the Well.",
		],
	},
	"aud": {
		"name": "Aud", "title": "Keeper of the Lamp", "at": "lastlight", "off": Vector2(0, -7), "role": "warden", "robe": Color(0.3, 0.3, 0.34),
		"greet": "You came a long way to see a lamp.",
		"about": "My mother kept this lamp. Hers before her. Nobody told us to stop, so we never did.",
		"rumors": [
			"Cinderwick is <dir:S:cinderwick:lastlight> of here. The cast-out always come from that way.",
			"From the top of the tower you can see the whole rim. It is very empty, and not as empty as it looks.",
		],
	},
	"fen": {
		"name": "Fen", "title": "Provisioner", "at": "lastlight", "off": Vector2(-10, 6), "role": "quartermaster", "robe": Color(0.4, 0.36, 0.3),
		"greet": "Shells, meat, cloth. Pick fast, the wind is coming.",
		"about": "I keep the tower fed. The road out here is long and the carts come twice a year if we are lucky.",
		"rumors": [
			"A waystone at each end saves the walk. Name them the same and step through.",
		],
	},
	"sigrun": {
		"name": "Sigrun", "title": "Law-speaker of Hearthholm", "at": "hearthholm", "off": Vector2(0, -8), "role": "elder", "robe": Color(0.3, 0.32, 0.36),
		"greet": "You came over the sea. Sit by the fire, then, and say your name. We keep names here.",
		"about": "The old law was spoken on the Thing-field. Now the dead stand on it. I would speak there again before I die.",
		"rumors": [
			"Your beacons were a light we saw on clear nights, far off. The Order wanted it paid for. We never paid.",
			"The Ice Hall is at the glacier's foot. Something sleeps in the ice there, and the ice is her skin.",
		],
	},
	"halvard": {
		"name": "Halvard Grim", "title": "Smith", "at": "hearthholm", "off": Vector2(11, 5), "role": "smith", "robe": Color(0.24, 0.22, 0.2),
		"greet": "Bring me something you made that broke. A thing that never broke was never used.",
		"about": "Glacier iron is blue and very hard. It wants a slow fire and a patient hand.",
		"rumors": [
			"The geysers on the high ground are not all water. Some of them have something living in the vent.",
		],
	},
	"eydis": {
		"name": "Eydis", "title": "Ice-smith of Rimefold", "at": "rimefold", "off": Vector2(0, -7), "role": "smith", "robe": Color(0.26, 0.3, 0.34),
		"greet": "Mind the anvil. It is older than the town, and it has opinions.",
		"about": "Halvard taught me, then sent me out here, where the ice iron is. He says it was to spare the town the noise.",
		"rumors": [
			"The barrows on the lava field are older than Hearthholm. The dead in them do not like the forge.",
			"Sit in a hot spring when the cold gets into you. It is the only thing out here that is kind for nothing.",
			"The ravens in the dead trees carry word. Whose word, nobody says.",
		],
	},
	"orm": {
		"name": "Orm", "title": "Steading-keeper", "at": "rimefold", "off": Vector2(-9, 4), "role": "quartermaster", "robe": Color(0.36, 0.32, 0.26),
		"greet": "Meat, rope, shells. Ice iron, if Eydis is in a good mood.",
		"about": "Three halls, nine hearths, one forge. We count everything twice out here.",
		"rumors": [
			"When the vents all roar at once, the wights come up with the steam. Stay off the lava field that night.",
		],
	},
	"wenna": {
		"name": "Wenna Lisle", "title": "Lens-seeker", "at": "lenscamp", "off": Vector2(0, -6), "role": "trader", "robe": Color(0.42, 0.46, 0.5),
		"greet": "Wipe your boots. The glass dust gets in everything, even the tea.",
		"about": "Cogwright paid me to find their lost lenses. Then the pay stopped, and I found I did not want to leave.",
		"rumors": [
			"The archives under the towers still keep their stored light. Something in there keeps it too.",
			"When every sign in the city goes dark at once, do not stand in the street. That is when the Flickers walk.",
			"The sleepers in the towers are not dead. They are not alive either. Do not wake them.",
		],
	},
	"teodor": {
		"name": "Teodor", "title": "Glass-cutter", "at": "lenscamp", "off": Vector2(-7, 4), "role": "smith", "robe": Color(0.3, 0.32, 0.34),
		"greet": "Bring me lens glass and I will make you something that sees further than you do.",
		"about": "I ground lenses on Cogwright for thirty years. These were better. I hate them for it.",
		"rumors": [
			"The lens works by the shore still have their wheels. Somebody has been oiling them.",
		],
	},
	"brann": {
		"name": "Brann Hatch", "title": "Salvage-boss", "at": "hatchpost", "off": Vector2(0, -7), "role": "quartermaster", "robe": Color(0.38, 0.36, 0.3),
		"greet": "You walk light for someone on this coast. Good. The domes hear boots.",
		"about": "My grandmother lived in a dome. My mother cut her way out of one. I sell them by the pound.",
		"rumors": [
			"Two of the big bunkers still have their doors. The Unlit sleep in them by day.",
			"When the hatches all bang open at once, the tunnels are emptying. Get to high ground.",
			"The battery trenches still have shells in them. Most of them are duds. Most.",
		],
	},
	"mira": {
		"name": "Mira", "title": "Dome-wright", "at": "hatchpost", "off": Vector2(8, 3), "role": "smith", "robe": Color(0.3, 0.3, 0.27),
		"greet": "Dome steel bends once. After that it would rather break. So would I.",
		"about": "Dren poured these domes to last a thousand years. I am trying to make them useful for ten.",
		"rumors": [
			"The Lantern-Breaker kept the light on the point. He put it out himself. Ask him why, if you can get close.",
		],
	},
	"marah": {
		"name": "Marah", "title": "Water-trader of Shadewell", "at": "shadewell", "off": Vector2(0, -7), "role": "trader", "robe": Color(0.6, 0.38, 0.24),
		"greet": "Water first, then trade. That is the law under the mesa.",
		"about": "My mother kept this cistern, and hers before her. Asha buys from us. She says she does not.",
		"rumors": [
			"The old cisterns out on the Reach went dry long ago. Something still sings down in them.",
			"When the sky goes red to the west, a dust wall is coming. Get under rock, or get a wagon round you.",
			"The stones with the long shadows tell the hour. The old ones cut them so the caravans kept time.",
		],
	},
	"ennis": {
		"name": "Ennis", "title": "Cistern-keeper", "at": "shadewell", "off": Vector2(-9, 4), "role": "quartermaster", "robe": Color(0.5, 0.42, 0.3),
		"greet": "Shells, rope, dried meat. Water is Marah's. Do not ask me for water.",
		"about": "I keep the cistern clean and the dust out. It is the whole job. It is enough.",
		"rumors": [
			"Climb a lookout rock and you can see half the Reach. Someone always leaves something up there.",
		],
	},
	"asha": {
		"name": "Asha Redwater", "title": "Caravan-mistress", "at": "hanging", "off": Vector2(0, -8), "role": "trader", "robe": Color(0.55, 0.3, 0.2),
		"greet": "Share my water first, then we can talk about price.",
		"about": "I lost a caravan on the Long Road. Twelve bells, twelve beasts. I pay well for the bells.",
		"rumors": [
			"Under the canyon floor something swims through the sand. We call it the Dry River. It is not a river.",
			"Carry a water gourd here. By noon the sun takes what you have.",
		],
	},
	"tobiah": {
		"name": "Tobiah", "title": "Water-finder", "at": "hanging", "off": Vector2(-11, 5), "role": "healer", "robe": Color(0.45, 0.38, 0.3),
		"greet": "I hear you. I hear the water behind the rock, too.",
		"about": "I was born blind. The rock talks to me instead. Lately it says something I do not like.",
		"rumors": [
			"Three singers walk the canyons together. While one sings, the others heal. Break the song first.",
		],
	},
	"ileana": {
		"name": "Mother Ileana", "title": "Elder of the Riders", "at": "stillwater", "off": Vector2(0, -8), "role": "elder", "robe": Color(0.42, 0.4, 0.3),
		"greet": "You ride a cat. Badly. We can mend that, for a price in deeds.",
		"about": "We have ridden the great cats on the steppe since before your Order had a name. The grass keeps its own law.",
		"rumors": [
			"Something lies across three hills out on the grass. The Spine. It was not always lying down.",
			"Without a bone compass the steppe turns you round. Follow the standing stones.",
		],
	},
	"kestrel": {
		"name": "Kestrel", "title": "Young rider", "at": "stillwater", "off": Vector2(11, 5), "role": "quartermaster", "robe": Color(0.5, 0.45, 0.35),
		"greet": "Shells, meat, rope. I am riding to the Spine soon. Alone, if I have to.",
		"about": "Everyone says the Spine is death. Everyone says that about everything.",
		"rumors": [
			"The ghost herds run at dusk. Do not stand in front of them. Do not stand at all.",
		],
	},
	# The Far Shores' road bands' own (the road ledger, 17 to 19; their voices, the bible's town voices)
	"thora": {
		"name": "Thora", "title": "Fisher", "at": "hearthholm", "off": Vector2(6, -13), "role": "wanderer", "robe": Color(0.36, 0.34, 0.3),
		"greet": "Smoked fish? It keeps a season. You look like you need it.",
		"about": "My mother fished this river. Same bend. Same stone. I smoke for the Thing. Nobody goes hungry while the law is said.",
		"rumors": [
			"Cold river, glacier water. The fish taste of ice.",
			"Brynja's song got the fish wrong. I still like it.",
		],
	},
	"idris": {
		"name": "Idris", "title": "Water-runner", "at": "hanging", "off": Vector2(-6, -13), "role": "wanderer", "robe": Color(0.6, 0.5, 0.36),
		"greet": "Drink? Go on. I'll fetch more.",
		"about": "Never spilled a drop. Not one. Ever. Aunt Asha's Long Road. One day I ride it with her.",
		"rumors": [
			"Jalil walks the bridges without holding. I just run them.",
			"Run in the shade, sleep in the sun. No. The other way.",
		],
	},
	"bair": {
		"name": "Bair", "title": "Cat-keeper", "at": "stillwater", "off": Vector2(-11, 5), "role": "wanderer", "robe": Color(0.46, 0.42, 0.36),
		"greet": "Let her smell you. Slowly. Good.",
		"about": "Fur on everything. Don't mind it. I learned the cats from Kestrel's father. Long ago.",
		"rumors": [
			"That one's Sorrel. That one's Mouse. She bites.",
			"I sleep with them. They're warm. They don't talk.",
		],
	},
	"yeva": {
		"name": "Yeva", "title": "Herd-mother of Hornring", "at": "hornring", "off": Vector2(0, -7), "role": "trader", "robe": Color(0.5, 0.42, 0.3),
		"greet": "Sit by the fire. Guests eat first, then we talk about horn.",
		"about": "We follow the herds from water to water. Stillwater stays put. We do not.",
		"rumors": [
			"The mounds on the grass are the old riders' graves. Their guard still stands inside, two by two.",
			"Stand in a ring of stones at night and listen. The stones hum, and your breath comes easy.",
			"Tie a rag on a lone tree as you pass. It costs nothing, and the grass remembers.",
		],
	},
	"doran": {
		"name": "Doran", "title": "Bell-keeper", "at": "hornring", "off": Vector2(-8, 5), "role": "healer", "robe": Color(0.38, 0.36, 0.3),
		"greet": "You came by the bells? Good. Most who get lost never hear them.",
		"about": "I keep the bell posts. When the grass turns you round, walk toward a bell.",
		"rumors": [
			"When the ghost herd crosses, the grass lies down flat. Get out of its way, then take what it leaves.",
		],
	},
	# Late-comers to the far camps and towns (0.36): one more soul each, with a tale of their own
	"corra": {
		"name": "Corra Hale", "title": "Fleet-born", "at": "lenscamp", "off": Vector2(7, 4), "role": "healer", "robe": Color(0.34, 0.4, 0.44),
		"greet": "You came by the lit lane. My great-grandmother came the dark way, with the Fleet, and did not go back.",
		"about": "The Lamp Fleet sailed here looking for the Still Star. The Lamp-Mother led them, and her captain kept the log. The ship lies on the strand now. He is still aboard. I have watched her from the dunes all my life and never gone down to her.",
		"rumors": [
			"The Lamp-Mother lies on the strand of Quietglass, heeled over, her lamps all out. Her captain will not give up the log to anyone who has not beaten him.",
			"The grey ships you meet at night are the Fleet's own. They still sail in line, as if the Lamp-Mother led them.",
		],
	},
	"brynja": {
		"name": "Brynja", "title": "Skald of Hearthholm", "at": "hearthholm", "off": Vector2(-10, 5), "role": "trader", "robe": Color(0.4, 0.3, 0.32),
		"greet": "Say your name slowly. I will need it for the verse.",
		"about": "A skald keeps the names a town cannot afford to lose. My teacher kept nine hundred. The dead took him in his own hall, and half of the names with him.",
		"rumors": [
			"The burnt longhouses on the lava field were halls once, with skalds of their own. The dead sit at the benches still.",
			"Sigrun speaks the law. I speak the rest. Between us we remember most of it.",
		],
	},
	"sabri": {
		"name": "Sabri", "title": "Mirror-tender", "at": "hanging", "off": Vector2(11, 5), "role": "quartermaster", "robe": Color(0.6, 0.42, 0.28),
		"greet": "Mind your eyes. The mirror throws the sun further than you would think.",
		"about": "By day the mirror-fire talks to the caravans. By night it should burn, so they can find the rim. It has not burned at night since the forms learned to climb.",
		"rumors": [
			"When the mirror-fire burns at night, the caravans come in by the rim and not the canyon. Fewer of them die.",
			"The Mirror Tower out on the Reach was here before the Hanging Town. Someone turned its mirror to the ground.",
		],
	},
	# The near isles' own few (0.36): a keeper's kin, a wrecker family and a hermit, each in a small dwelling of
	# their own (WIsleFolk.HAMLETS), not a town. They trade a little and each has a tale.
	"solveig": {
		"name": "Solveig", "title": "The keeper's daughter", "at": "croft", "off": Vector2(0, -5), "role": "oilwright", "robe": Color(0.3, 0.32, 0.3),
		"greet": "A boat. We hear a boat about once a year. Come in out of the wind.",
		"about": "My father kept the lamp on the point, before the lamp went out and he went with it. He rowed out one night to a ship on the rocks of Kalaja and did not row back. I kept his oil. I keep his grandson. That is all the keeping I have left in me.",
		"rumors": [
			"The stones on the heights have names cut in them. Ione at Mourner's Rest would give a lot to hear them read.",
			"The Brines on Kalaja call themselves salvagers. My father had another word for them.",
			"The hermit on the fen is kind, and mad, and knows every plant on the isles.",
		],
	},
	"ketil": {
		"name": "Ketil", "title": "Solveig's grandson", "at": "croft", "off": Vector2(5, 2), "role": "trader", "robe": Color(0.38, 0.36, 0.3),
		"greet": "Is it true there are towns over there? With walls? And more than four people?",
		"about": "I was born on this rock. I have seen the mainland every clear day of my life and never set foot on it. Gran says the water is full of teeth. I have a knife.",
		"rumors": [
			"There is a horse by the water at dusk sometimes. Its hooves are on backwards. Gran says not to look at it.",
		],
	},
	"gaffer": {
		"name": "Gaffer Brine", "title": "Salvager of Brine Cove", "at": "cove", "off": Vector2(0, -5), "role": "quartermaster", "robe": Color(0.32, 0.28, 0.24),
		"greet": "What the sea brings in is anybody's. That is the law of the strand, and I am the one who wrote it.",
		"about": "Four generations of Brines on this cove, and never one went hungry. People say things about how. People say things about everyone.",
		"rumors": [
			"The ships on our strand still have plenty in them. It is the crews you want to mind.",
			"The keep up the hill bought our olives once. Then it stopped paying, and then it stopped answering.",
		],
	},
	"nell": {
		"name": "Nell Brine", "title": "Gaffer's granddaughter", "at": "cove", "off": Vector2(-5, 3), "role": "trader", "robe": Color(0.42, 0.34, 0.28),
		"greet": "If Gaffer sold you anything, check it for weed. If I sold you anything, it is clean.",
		"about": "I strip the wrecks. Gaffer counts. One day I will row out of here and he can count the gulls.",
		"rumors": [
			"The little ship on our strand has a crew that comes up for their wages every night. Nobody has paid them in sixty years.",
			"On the fen there are lights that walk. Do not follow them. Gaffer's brother did.",
		],
	},
	"osk": {
		"name": "Brother Osk", "title": "Hermit of the Fen", "at": "stilts", "off": Vector2(0, -4), "role": "healer", "robe": Color(0.28, 0.32, 0.24),
		"greet": "Step where I step. The fen has opinions about boots.",
		"about": "I was a brother of the Drowned Chapel when it was dry. Then the sea came up and the brothers went, and I stayed to keep the bell. Lena took the bell. I keep the fen now. It keeps me.",
		"rumors": [
			"Something in the black water takes your legs and holds them. The fen calls them mire-grabbers. Do not stand still in the reeds.",
			"The little lights over the water are bog-lights. Do not look at them long. They walk you into the deep places.",
			"Old Mossback lies in the deep channel off my house. It takes my eel-traps. One day it will take me.",
		],
	},
	# The Grey Ferry's keeper (0.37, WOpenSea): met out on the open water toward the Bell-Wound, on her own barge.
	"ronja": {
		"name": "Ronja Greywake", "title": "Ferrywoman of the Grey Sea", "at": "ferry", "off": Vector2(0, 0), "role": "trader", "robe": Color(0.3, 0.33, 0.36),
		"greet": "Tie up alongside, and mind the paint. What there is of it.",
		"about": "Greywakes have run a ferry on this water since there was a Lamp Fleet to wave at. My brother Ansel ran it with me. The Bell-Wound took his boat in the spring, and the sea gave nothing back. So I keep her moored out here, where he would look for her.",
		"rumors": [
			"There is a bell-buoy out on the open water that the Fleet set for its dead. Ring it at night and you will hear the others answer.",
			"At low water a chapel comes up out of the sea. The widows went there to burn oil. Some of the drowned go there still.",
			"Something nests on the sea-stack. It wears feathers, and it is not a bird.",
			"Lights on the water at night that run from you are not boats. Run after them anyway. They leave things behind.",
		],
	},
	"ash_lena": {
		"name": "Lena", "title": "Ferryman's Widow", "at": "gallowmere", "off": Vector2(-12, 5), "role": "trader", "robe": Color(0.4, 0.34, 0.3),
		"greet": "There is no water left to ferry. I sell what the lake gave back when it died.",
		"about": "My husband carried people across this lake when it was a lake. When the water went, the boats went with it, and so did he. I stayed. Someone ought to remember it was blue.",
		"rumors": [
			"Corvin was the one who put out the eighth beacon. He wept while he did it. I was there.",
		],
	},
	# A wanderer of the home lands (0.37, WWayfarer): he stands by whichever station of the Round his tales have
	# reached, and walks on to the next as each is told. His place is "round" (WPlaces.settle_at, set as he walks).
	"hob": {
		"name": "Hob", "title": "Pedlar of the Round", "at": "round", "off": Vector2.ZERO, "role": "trader", "robe": Color(0.46, 0.4, 0.3),
		"greet": "Buttons, needles, salt in twists, a little lamp oil. And news from every station of the Round, if you have the time.",
		"about": "Before the fires went out the pilgrims walked the Round: six stations, one in every land of the waste, a bead from each on a string. My wife and I walked it forty times and sold needles all the way. She is dead. I am still walking. Habit, mostly.",
		"rumors": [
			"Every station of the Round has the same mark somewhere near it: six scratches in a ring. Look for it on the old stones, and it will point you the rest of the way.",
			"The innkeeper of the Sunk Caravanserai gave pilgrims a veil at the gate. The dunes have not been kind to anyone since she stopped.",
			"There is a door standing on its own out in the tar marsh. The Order salted its step every year. Nobody remembers what was on the other side.",
			"The diggers on the White Choir sing on clear nights. Do not stand and listen.",
		],
	},
}

## The nine dead beacons. Each kindled pushes the night back from the land around it.
const BEACONS := [
	{"name": "The Beacon of Restraint", "pos": Vector2(-150, 430), "vision": "speebbang"},
	{"name": "The Beacon of Humility", "pos": Vector2(-720, 560), "vision": "emospeeb"},
	{"name": "The Beacon of Bounty", "pos": Vector2(730, 600), "vision": "speebchef"},
	{"name": "The Beacon of the Swift Cast", "pos": Vector2(-770, -40), "vision": "speebyeet"},
	{"name": "The Beacon of the Rift", "pos": Vector2(170, -70), "vision": "glitchspeeb"},
	{"name": "The Beacon of Discernment", "pos": Vector2(790, -110), "vision": "speebsnek"},
	{"name": "The Beacon of Wakefulness", "pos": Vector2(-650, -650), "vision": "floofspeeb"},
	{"name": "The Beacon of the Oath", "pos": Vector2(640, -770), "vision": "runespeeb"},
	{"name": "The Beacon of Stillness", "pos": Vector2(-180, -900), "vision": "chillspeeb"},
]
const BEACON_SAFE := 140.0
const BEACON_NIGHT := 60.0   ## the ground a lit beacon keeps the night off, after it has caught (0.41)

## What happened at a ruin, told the first time you come to it: one of a few for each kind of ruin. A far
## place's line may point at another: <near> (the nearest other place of its land), <rare> (its land's nearest
## rare place, or <near> where it has none), filled in as it is told (WWaste.ruin_tale).
const RUIN_STORIES := {
	"kurgan": [
		"A rider was laid here with his horses round him. The horses are still at the door.",
		"Grass over timber over the dead. The mound is round and very quiet.",
		"The slab is rolled back from the door. From the inside.",
		"Two guards were set at the door when the mound was closed. They are still there.",
		"A felt saddle-cloth lies on the slab, its gold thread picked out. Whoever took the gold left the cloth.",
		"Gold dust in the cracks of the timber room. The robbers were careful. Not careful enough.",
		"Hoofprints in a ring round the mound, pressed deep and fresh. No horse is in sight.",
		"The guard stand two by two in the passage, spears crossed. One pair has let its spears fall.",
		"A line of white stones runs from the door toward <rare>.",
	],
	"singring": [
		"Nine grey stones with holes through them. At night the wind sings in the holes.",
		"The grass in the ring is short and soft. Something keeps it that way.",
		"Herders sleep here when they are tired. They say the stones give back their breath.",
		"A bowl on the middle stone, and the ring of a cup beside it. Someone was here last night.",
		"Rags are tied through the holes, so the wind sings softer. Someone did not like the song.",
		"Hoof-marks in a circle outside the ring. Inside, none. The horses would not go in.",
		"One stone has fallen. The others lean toward it, as if listening.",
		"The herders say the stones sing a different note for each rider who died. There are a great many notes.",
		"Sight through the holes of the tallest stone and you are looking at <near>.",
	],
	"lonetree": [
		"One tree, alone for a day's ride. Every rider who passed tied a rag to it.",
		"Coins pressed into the bark, and bowls at its foot. Nobody takes them.",
		"The tree leans away from the wind. Its rags point the way home.",
		"A horse's skull under the tree, its face to the east, where the sun comes up.",
		"A child's sling hangs from the lowest branch, and a ring of small stones lies under it, all thrown short.",
		"The bark is scored by horn, chest-high. Something big rubs here in the spring.",
		"A rider's bow hangs unstrung in the branches, with its quiver. Nobody took it. Nobody would.",
		"The rags on the windward side are torn to threads. The rags on the lee side are new.",
		"Its longest branch points at <near>, and the rags tied along it show the way.",
	],
	"ford": [
		"Stepping stones across the slow river. Some are new, some very old.",
		"A skull on a post marks the ford. It looks across the water, watching.",
		"The herds cross here in spring. The bank is trodden flat by hooves.",
		"Someone dropped a pack in the shallows. The river did not give it back.",
		"Hoof-marks go down into the water and come up on the far bank. Wolf-prints go down and do not come up.",
		"A fish-trap of woven willow is set in the shallows. Something is in it.",
		"A cairn on each bank, so the crossing can be found in high water. One cairn has fallen.",
		"The river is slow and very clear. On the bottom, something gold catches the light.",
		"Cart ruts lead up out of the water toward <near>.",
	],
	"bellpost": [
		"Bells on a tall post, so the lost can find the way. Ring and listen.",
		"The bells ring when the wind is up. Herders steer by them in fog.",
		"Rags and horse-hair hang from the crossbar. One for each rider who came home.",
		"The post is old, the bells are new. Someone still keeps them.",
		"One bell has a crack in it. It rings flat, and the herders steer away from it.",
		"Notches cut in the post: one for every rider brought home in the fog. The last notch is fresh.",
		"Wolves have gnawed the foot of the post. The bells kept ringing, and the wolves went.",
		"A rider's name is burned into the crossbar, and under it: rang for nine days.",
		"On a still day you can hear the next bells, off toward <near>.",
	],
	"barrow": [
		"A chieftain was laid here with his ship's prow and his dogs. The dogs are still at the door.",
		"Turf over stone over the dead. Someone has dug at the side and stopped, all at once.",
		"The door stone is carved with a man holding a fire. The fire is scratched out.",
		"Rime on the inside of the passage, never the outside. Whatever is down there is colder than the hill.",
		"Whalebone stands round the door like ribs. The barrow was built to look like a ship turned over.",
		"Grave-goods by the door: a comb, a whetstone, a pair of iron shears. The dead were to keep themselves tidy.",
		"Runes on the lintel, cut deep: whoever opens this hill feeds this hill.",
		"A raven feather is tucked into every crack of the door. The ravens' word was to keep out.",
		"The passage tilts down toward <rare>, as if the dead wanted to face it.",
	],
	"hotspring": [
		"Steam over still green water. The stones about it are worn smooth by a thousand winters of sitting.",
		"Someone kept a bench here, and a cup on a nail. The cup is still on the nail.",
		"The water smells of eggs and iron. It is the warmest thing for a day's walk.",
		"Bathers left their marks on the rock: names, and a count of winters beside each one.",
		"A tub of planks sunk in the warm mud, and a bundle of birch twigs to beat the cold out.",
		"Eggs were set in the hot gravel to cook, long ago. The shells are still there, in a neat row.",
		"Wet footprints lead out of the water and away, then stop, the way prints stop when the snow is fresh.",
		"The steam freezes on the dead grass round it, and the grass stands up white like a fence.",
		"From the water you can see <near> through the steam.",
	],
	"longhouse": [
		"The turf roof fell in on the hall. The long hearth down its middle is still lined with stones.",
		"Benches along both walls, for forty sleepers. They did not leave in a hurry. They did not leave.",
		"A loom stands in the corner, the cloth half woven. The pattern is a beacon, burning.",
		"The door faces south, away from the ice. The ice came anyway.",
		"A high seat at the end of the hall, its posts carved with snakes. Nobody sat in it after the chief.",
		"A sword hangs over the door, its edge turned to the ice. Halvard would say it was never used.",
		"Barrels of soured whey along the wall, frozen solid. The household meant to last the winter.",
		"Names are carved on the bench-ends, one for each sleeper. Forty names. The last is half carved.",
		"The door looks out on <near>. The snow is trodden flat all the way there.",
	],
	"raventree": [
		"A dead ash, black with ravens. They watch you come and do not trouble to fly.",
		"Rags and small bones hang from every branch: gifts, so the birds would carry word to someone.",
		"Ravens on the high branches, and one carved on the trunk with a beacon in its beak.",
		"The birds say a word you nearly know. It sounds like the name of the ninth fire.",
		"A rag is tied high with a name on it: Halvard. Someone is asking the birds about the smith.",
		"Two ravens sit apart from the rest, very still. They watch the road, not you.",
		"Under the tree, a heap of bright things the birds have brought: buttons, a ring, a bit of lens glass.",
		"Carved low on the trunk: a ship held in ice. The birds have carried that word before.",
		"The ravens lift all at once and turn toward <rare>, then settle again.",
	],
	"vent": [
		"The ground breathes here: steam out of cracks in the black stone, and ice on every edge of them.",
		"A ring of stones round the biggest crack, as if someone hoped to cook on it. Someone did.",
		"The vents roar, then sleep, then roar. Old bones in the cracks say not everyone timed it.",
		"Warm stone and frozen air. The moss grows thick and green right up to the edge.",
		"Ice iron shows in the black stone, blue where the steam has cleaned it. Someone has been chipping at it.",
		"Bread was baked in a pit by the vent, and a cloth laid over it. The cloth is stiff. The bread is stone.",
		"A wight's mask lies dropped in the cracks. The face behind it went somewhere else.",
		"When the vents roar the ground hums under your boots, and the frost on your sleeves melts.",
		"The steam goes up in a line from here to <near>. The ground is warm the whole way.",
	],
	"archive": [
		"A stair down under a glass tower. The rooms below are lined with shelves of clear stones, each one faintly lit.",
		"Stored seeing: a crystal on a stand shows a street at noon, years ago. People are walking in it.",
		"The archive door was sealed from the inside. The seal is broken from the inside too.",
		"Faces scratched off every picture on the walls, neatly, one by one.",
		"A reading desk, a lens on an arm swung down over an empty page.",
		"Clear stones in rows, each with a date. The dates go back a thousand years, and stop.",
		"Something has been reading here. The dust is wiped off one shelf, stone by stone.",
		"A stored seeing of a sleeper's face, eyes open. Under it: \"Wake me when it is time.\"",
		"A map in glass on the wall. One place is marked, and it is <rare>.",
	],
	"sign": [
		"A sign the height of three men, lit with no fire behind it. It flickers a word nobody here can read.",
		"The sign goes dark, then bright, then dark. The dark lasts a little longer each time.",
		"Glass panels fallen from the frame lie in the grass, still glowing faintly from the inside.",
		"Someone painted over the sign. The light comes through the paint.",
		"Under the sign, a bench, and a cup of cold tea full of glass dust.",
		"The sign shows a word, then a face, then the word again. The face looks like someone you know.",
		"Moths die against the glass by the hundred. Their wings make a carpet under it.",
		"A Flicker's shape is burned into the glass, standing, mid-step.",
		"Watch it long enough and the word becomes an arrow, pointing at <near>.",
	],
	"lenswork": [
		"A grinding wheel the size of a cart, and a lens on the bench ground perfectly on one side.",
		"Lens-makers' tools hung in rows, each with a name. The names are of children, not the makers.",
		"The works face the sea. A lens set in the wall throws a white spot that walks across the floor all day.",
		"Glass dust on everything, fine as flour. Footprints in it that go in and do not come out.",
		"A rack of lenses ground for eyes, every size, from a child's to a giant's.",
		"A burning-glass on a stand, aimed at a black spot on the bench. At noon it still smokes.",
		"Wages chalked on a board: lens glass by the weight, paid in stored light.",
		"A lens so big it was never taken from its frame. Through it, the sea looks very close.",
		"The wheels turn by themselves when the wind is up. The belts run off toward <near>.",
	],
	"sleepers": [
		"A glass tower, its door ajar. Inside, cots in rows, and a shape under every blanket.",
		"They went in to sleep until the light came back. A lamp over the door is still waiting for it.",
		"A note on the door: \"Do not wake us. We will know when.\"",
		"Dust on every blanket but one. That cot is empty, and still warm.",
		"Each sleeper has a lamp at the head of the cot. One lamp in three is still lit.",
		"A list nailed to the post: who sleeps, and who keeps watch. The watchers' names are crossed out.",
		"Breath on the window, from the inside. It fades as you look.",
		"Toys at the foot of a small cot, set out in a careful row for the morning.",
		"One sleeper's hand hangs out of the cot, pointing at <rare>.",
	],
	"bunker": [
		"A steel door in the dune, and a stair down into the dark. Fresh boot prints go both ways.",
		"Bunks for forty, a map of the coast on the wall, and the sea marked as the enemy.",
		"The bunker smells of lamp oil and wet sand. Someone was here last night.",
		"Dren's sign over the door: a dome, and under it, \"Ready.\" Somebody added \"For what?\"",
		"A ration store, every tin opened, cleaned and stacked. Someone counted them twice.",
		"A radio on the desk, its dial set to one number. Dren's men never got an answer.",
		"A tunnel runs on past the last room. It was bricked up from this side, in a hurry.",
		"The bunks are made, the blankets folded square. The discipline lasted longer than the men.",
		"Stencilled on the wall: next shelter, and an arrow to <near>. Under it someone drew a skull.",
	],
	"opendome": [
		"A dome cracked open like an egg. Whatever hatched has gone.",
		"A family lived in this dome for a generation. Their marks on the wall count the years. They stop at forty.",
		"The gun slit faces the sea. Somebody stuck a flower in it.",
		"Sandbags round a dome door, and a chair for whoever was waiting. Waiting was the job.",
		"Lamps hang from the cracked roof on wire, so the dome would look lived-in from the sea.",
		"A garden in tins on the sill. All dead but one stubborn thorn.",
		"The dome door stands open, its wheel rusted fast. It will never close now.",
		"Children drew the sea on the wall in chalk, with no ships on it. The grown-ups drew the ships.",
		"Through the crack in the shell you can see <near> along the dunes.",
	],
	"trench": [
		"A trench along the dune with its guns still pointed out to sea. Rust has them now.",
		"Shell casings, brass gone green, in a heap by every gun. They fired at something. The log does not say what.",
		"The battery's orders are nailed to a post: \"Fire on any light at sea.\"",
		"A trench full of sand to the knee, and a helmet with a pine seedling growing out of it.",
		"Range marks painted on the parapet, out to the edge of the sea. Somebody fired at a lighthouse.",
		"A gunner's stool, a pipe and a deck of cards, one card face up: the queen of lamps.",
		"The trench floods at high tide. The water leaves shells behind, the other kind.",
		"A shell stood on its end, a name painted on it. It was never fired. It may still go off.",
		"The trench runs on toward <rare>, half full of sand.",
	],
	"pillbox": [
		"A low dome of grey stone with a slit for a gun. The gun is gone. The slit still looks out to sea.",
		"Inside it is very small. Two men lived here. They scratched a board for a game on the floor.",
		"The door is a steel plate that slides. It is stuck half open, and the sand has come in to the knee.",
		"Dren's crest over the slit, and under it a tally of nights. It goes round the whole wall.",
		"A bedroll, a helmet and a lamp, laid out as if for inspection. Nobody came to inspect.",
		"Spent cases in a heap under the slit, green with age. The sea out there gave them nothing to hit.",
		"Someone wrote on the ceiling, where an officer would not look: the domes are not for us.",
		"Built into the dune so well it looks like a rock. The gulls nest on it.",
		"A wire runs from the slit along the sand toward <near>. A bell hung on it once.",
	],
	"cistern": [
		"Steps down into a stone tank, cut for water. It has held only dust for a hundred years.",
		"A line on the wall where the water stood. Below it, scratches, as if something tried to climb.",
		"At the bottom, a store with a stone door. Someone sealed it from the inside.",
		"The dust down here sings when the wind crosses the top. Some of the singing is not the wind.",
		"Water-priests' marks on the wall: a cup, a drop, a closed eye. The eye has been scratched open.",
		"Clay jars along the steps, stoppered and sealed with wax. Every one holds dust.",
		"Rope burns on the lip of the shaft, worn deep. Water was drawn here a very long time.",
		"A ledger cut in stone by the door: who drew, how much, who paid. The last line is unpaid.",
		"A channel cut in the rock runs off toward <rare>. It has not run in a lifetime.",
	],
	"lookout": [
		"A rock with steps cut up it, and a shade on top. From here you can see half the Reach.",
		"Old marks on the top stone: arrows, and a count of caravans seen.",
		"A mirror of sunglass on a post, for signals. It still throws the light a day's walk.",
		"The watcher's bedroll is still under the shade. The watcher is not.",
		"A heap of dry brush on top, ready to light, and a flint beside it. Nobody lit it.",
		"A water skin hangs in the shade, long empty, still where a hand could reach it.",
		"Rows of pebbles on the top stone: a caravan for each, black or white. The last ones are black.",
		"Bird bones on the top, and a sling. The watchers ate what flew too close.",
		"From up here <near> is plain to see, and beyond it <rare>, catching the sun.",
	],
	"sundial": [
		"A tall stone and a ring of small ones. Its shadow walks round the ring, hour by hour.",
		"Each hour stone has a mark: a cup, a wagon, a sleeping man. Noon is a sleeping man.",
		"The caravans set their days by this stone. Somebody broke the dusk stone.",
		"The shadow points at you. It is only the hour. It still feels like being pointed at.",
		"Someone set a cup on the noon stone and a bowl on the dusk stone. The cup is full of sand.",
		"The hour stones are carved with caravan beasts, one for each hour of a day's march.",
		"Shadow-lines cut in the ground for the long days and the short. The short-day line is worn deepest.",
		"One stone is for the hour of the river, with a fish on it. No one has seen a fish here in an age.",
		"At the hour of rest, the tall stone's shadow points at <near>.",
	],
	"bonearch": [
		"Ribs of something huge, standing in the sand like a gate. The road went through them once.",
		"Travellers hung charms on the bones for luck. The charms are old. So is the luck.",
		"The sand has worn the bones smooth as glass. Nobody knows what it was. Nobody wants to.",
		"Walk under the ribs and the wind goes quiet. The caravans said it was good to rest here.",
		"A rib has fallen across the road. The caravans went round it, and wore a new road.",
		"Teeth as long as a man's arm lie in the sand by the arch. They are not from the same beast.",
		"Names cut into the bone, and the beasts each caravan drove under it.",
		"Bells tied to the ribs, scoured silver by the sand. They ring when the dust wall comes.",
		"Look along the spine of the arch and it points at <rare>.",
	],
	"drywell": [
		"A well, a crank, a rope, and a bucket of dust at the bottom.",
		"Someone dug past the old bottom with their hands. They did not find water.",
		"A trough by the well, cracked in three. The beasts that drank here are bones nearby.",
		"Drop a stone down and count. Nothing. Then, far down, something moves.",
		"The rope is frayed through at the lip. Its other end is down there with the bucket.",
		"A bucket of sunglass beads left on the wall to cool. They never cooled.",
		"Words scratched on the stone: dig here, the water is close. Nothing is close.",
		"The crank is wrapped in rags so it would not squeak. Someone drew water here by night, in secret.",
		"A dry stream-bed leads from the well toward <near>. It ran, once.",
	],
	"wreck": [
		"The wagons are drawn into a ring. Whatever came, it came from inside the ring.",
		"The oxen were cut loose. The drivers were not so lucky.",
		"Someone scratched a tally into the axle: nine nights. There is no tenth mark.",
		"The cargo was salt. It is still here. Nobody came back for it.",
		"A child's shoe, a broken lamp, and the cart turned over to make a wall.",
		"The lead wagon's lamp is still hung on its pole, wick trimmed, glass whole. Nobody lit it.",
		"The wheel ruts run on past the wreck toward <near>. Whoever fled took the road.",
		"Bolts of red cloth, unrolled across the ash like a road. Something dragged them.",
		"The drivers' names are chalked on the tailboards, and the price of salt that year. Both have washed half away.",
		"A dog's collar on the shaft, buckled shut, the strap chewed through.",
	],
	"shrine": [
		"The face of Speeb has been chipped from the stone, carefully, by someone with time to spare.",
		"Offerings are still left here: salt, a ribbon, a bullet. Someone still comes.",
		"The roof fell in on the last service. The pews are still full.",
		"Candle wax a hand deep on the altar. They prayed here a long time before the end.",
		"A name is cut into the step, over and over, in different hands.",
		"A pilgrim's staff leans by the door, its foot worn to a point. The pilgrim went on without it.",
		"The bell is down in the nave, cracked through. They rang it until it broke.",
		"Someone has swept the steps. The broom is still here, and the dust is a day old.",
		"A path of white pebbles runs from the altar toward <near>, as if the shrine were sending someone there.",
		"Every candle-niche has a stub in it, and every stub was lit for a name. The names are scratched beside them.",
	],
	"tower": [
		"The Order watched the road from here. The last watchman's log ends in the middle of a word.",
		"The stair was broken from above, so nothing could climb up. It did not help.",
		"Arrow slits face out. The scratches on the door face in.",
		"The beacon bowl on the roof is full of sand, poured in by hand.",
		"Bunks for twelve. Twelve packs, still on their pegs.",
		"A signal mirror on the parapet, turned toward <near>. It was the last thing they did up here.",
		"The door was barred with a pike. The pike is snapped. The bar held.",
		"Charcoal on the wall: a tally of fires seen from the top, night after night, until there were none.",
		"A pot of glue and a stack of new arrow-shafts, never fletched. They ran short of feathers before time.",
		"The watch-bell's rope was cut, high up, by someone on the stair.",
	],
	"camp": [
		"The fire was kicked out in a hurry. The pot is still on it.",
		"Tents for a family. Footprints leading away, then running.",
		"They dug a trench round the camp and filled it with oil. The oil was never lit.",
		"A letter, unsent: we will wait here one more day for you.",
		"Bones by the fire, picked clean and neatly stacked. Forms do not stack bones.",
		"Washing on a line between two poles, bleached white. Nobody took it in.",
		"A map on a flat stone, held down at the corners. A ring is drawn round <near>.",
		"The bedrolls are laid out in a star, feet to the fire. One is rolled up and tied, ready to go.",
		"A pot of beans soaked and never cooked, and a ladle sticking up out of the mould.",
		"Someone kept a garden here, three rows of tubers in a box of ash. The leaves came up and died.",
	],
	"vault": [
		"The Order sealed its dead in here, and some of its living.",
		"The door was locked from both sides.",
		"Shelves of jars, each one labelled with a name and a date. All the dates are the same.",
		"Iron and stone, built to keep something out. Or in.",
		"The seal is the Order's, but the lead is new. Someone opened it, and closed it again behind them.",
		"A list on the door of who is inside. The last name is written in a different hand, very small.",
		"Cold air comes up out of the dark, and the smell of lamp oil. Someone keeps a lamp in there.",
		"The steps down are worn in the middle. The keepers came every day, for a long time.",
		"A brass key hangs on a nail by the door. It does not fit this lock. It fits one toward <near>.",
		"Chalk marks on the lintel, one for each who went in to tend the dead. They stop at forty.",
	],
	"stones": [
		"A ring of stones older than the Order. The forms will not stand inside it at noon.",
		"Names are cut into every stone, so worn they can only be felt.",
		"The stones lean outward, as if something pushed up from the middle.",
		"Someone has been keeping the grass cut here. Recently.",
		"A hearth in the middle of the ring, cold. The stones are black on the side that faced it.",
		"Sight along the two tallest stones and they point at <near>.",
		"Ribbons are tied round the smallest stone, so many the stone is hidden. A child's height, about.",
		"The forms have dug at the foot of every stone, and stopped at the same depth every time.",
		"Each stone has a cup cut into its top. After rain they hold water, and the birds come.",
		"An old wagon road runs straight through the ring. The wheel ruts bend round the middle stone.",
	],
}
## The isles' ruins have their own.
const ISLE_STORIES := {
	"isle_hrafn": "The Saga Stones. The names of the first folk who sailed here, and of everyone who came after. The last name was cut the year the beacons died.",
	"isle_fen": "The Drowned Chapel. The sea came up a hand a year, and the folk kept praying until it reached the altar. The bell still rings at night.",
	"isle_kala": "The Old Keep. Built against an enemy from the sea, and manned for sixty years. The enemy never sailed. The night came from behind.",
	"isle_cog": "The Engine Vault. The engines that turn every wheel on Cogwright. Nobody stokes them. They turn anyway.",
}


## The Order's three keeps on the edges of the hard lands (one in each, see WWaste._plan_keeps): where the
## keepers wrote their day-books, wanted on the beacon road (WQuests.MAIN, the "books" step).
## Each keep gives up its book its own way ("way", see WQuests keep_tick): the Salt Keep's last keeper still
## keeps its cellar ("delve": put him down), the Marsh Keep's hid hers and left Ione a riddle ("riddle": answer
## it at Mourner's Rest), and the Basalt Keep's book is only written by its night fire ("hold": keep the fire
## one night against what comes for it). "shut" is told to whoever opens the chest before then.
const KEEPS := {
	"salt": {"id": "keep_salt", "name": "The Salt Keep", "book": "salt_daybook", "way": "delve",
		"keeper": "Brother Aske, Salt-Cured",
		"rise": "Something gets up in the Salt Keep's cellar. It still wears the Order's grey, crusted white.",
		"shut": "The chest is crusted shut with salt, and something below the floor is keeping it. Put down the keep's last keeper first.",
		"open": "The keeper of the Salt Keep lies down at last. The salt on the chest cracks and falls away.",
		"story": "The Order's keep on the Salt Flats. The keepers wrote here every night, and the salt kept the pages. The last of them never left."},
	"marsh": {"id": "keep_marsh", "name": "The Marsh Keep", "book": "marsh_daybook", "way": "riddle",
		"shut": "Only tar and a scrap of paper in the keeper's hand: \"Not here. Ask the dead where I keep it.\" Ione at Mourner's Rest listens to the dead.",
		"open": "Ione has the answer from the dead: the Marsh Keep's day-book lies under the hearthstone, below its chest.",
		"story": "The Order's keep on the Tar Marsh. The tar has come up to the door. Its keeper hid the day-book from the tar, and told only the dead where."},
	"basalt": {"id": "keep_basalt", "name": "The Basalt Keep", "book": "basalt_daybook", "way": "hold",
		"shut": "The day-book is not in the chest by day. The Basalt keepers wrote only by their night fire. Come back after dark and keep the fire.",
		"rise": "The keepers' fire in the Basalt Keep catches by itself. The dark comes up the hill to put it out. Keep it.",
		"open": "The Basalt Keep's fire holds. In its light the day-book lies open on the chest, as if someone had just stopped writing.",
		"story": "The Order's keep on the Basalt Heights. Black stone on black stone. From its tower the keepers could count three fires, and they wrote only by their own."},
}


static func ruin_story(id: String, kind: String) -> String:
	if ISLE_STORIES.has(id):
		return ISLE_STORIES[id]
	if WRares.RARES.has(id):
		return str(WRares.RARES[id].story)
	if kind == "keep":
		for land in KEEPS:
			if KEEPS[land].id == id:
				return KEEPS[land].story
	var pool: Array = RUIN_STORIES.get(kind, [])
	if pool.is_empty():
		return ""
	return pool[absi(hash(id)) % pool.size()]


## Kinds of ruin, and what may be found in them.
const RUIN_KINDS := {
	"wreck": {"name": "Caravan wreck", "loot": "caravan", "crates": 2},
	"shrine": {"name": "Fallen shrine", "loot": "shrine", "crates": 1},
	"tower": {"name": "Broken tower", "loot": "order", "crates": 2},
	"camp": {"name": "Abandoned camp", "loot": "camp", "crates": 2},
	"vault": {"name": "Sealed vault", "loot": "vault", "crates": 3},
	"stones": {"name": "Standing stones", "loot": "shrine", "crates": 1},
	# The Order's keeps on the edges of the hard lands (one each in the salt, the marsh and the basalt)
	"keep": {"name": "Order keep", "loot": "order", "crates": 1},
	# The Frostmark's own
	"barrow": {"name": "Barrow", "loot": "vault", "crates": 1},
	"hotspring": {"name": "Hot spring", "loot": "shrine", "crates": 1},
	"longhouse": {"name": "Sunk longhouse", "loot": "camp", "crates": 2},
	"raventree": {"name": "Raven tree", "loot": "shrine", "crates": 1},
	"vent": {"name": "Steam vents", "loot": "camp", "crates": 1},
	# Quietglass's own
	"archive": {"name": "Sunk archive", "loot": "vault", "crates": 1},
	"sign": {"name": "Lit sign", "loot": "camp", "crates": 1},
	"lenswork": {"name": "Lens works", "loot": "order", "crates": 2},
	"sleepers": {"name": "Sleepers' tower", "loot": "shrine", "crates": 1},
	# The Thousand Domes' own
	"bunker": {"name": "Bunker", "loot": "vault", "crates": 1},
	"opendome": {"name": "Open dome", "loot": "camp", "crates": 1},
	"trench": {"name": "Battery trench", "loot": "order", "crates": 2},
	"pillbox": {"name": "Pillbox", "loot": "order", "crates": 1},
	# The Sunward Reach's own
	"cistern": {"name": "Dry cistern", "loot": "vault", "crates": 1},
	"lookout": {"name": "Lookout rock", "loot": "order", "crates": 1},
	"sundial": {"name": "Sun-dial stones", "loot": "shrine", "crates": 1},
	"bonearch": {"name": "Bone arch", "loot": "shrine", "crates": 1},
	"drywell": {"name": "Dry well", "loot": "camp", "crates": 1},
	# The Pale Steppe's own
	"kurgan": {"name": "Kurgan", "loot": "kurgan", "crates": 1},
	"singring": {"name": "Singing stones", "loot": "shrine", "crates": 1},
	"lonetree": {"name": "Lone tree", "loot": "shrine", "crates": 1},
	"ford": {"name": "Ford", "loot": "camp", "crates": 1},
	"bellpost": {"name": "Bell post", "loot": "camp", "crates": 1},
	# The rare places, one of each in all the far lands (see WRares)
	"longship": {"name": "Frozen longship", "loot": "vault", "crates": 1},
	"lawrock": {"name": "Law-rock", "loot": "shrine", "crates": 1},
	"mirrortower": {"name": "Mirror tower", "loot": "order", "crates": 1},
	"barge": {"name": "Stranded barge", "loot": "caravan", "crates": 1},
	"kingcairn": {"name": "King's cairn", "loot": "kurgan", "crates": 1},
	"stoneherd": {"name": "Stone herd", "loot": "shrine", "crates": 1},
	"glassgarden": {"name": "Glass garden", "loot": "shrine", "crates": 1},
	"commanddome": {"name": "Command dome", "loot": "vault", "crates": 1},
	# The home lands' rare places, the six stations of the Round (see WRares)
	"lampgrave": {"name": "Lamplighter's grave", "loot": "shrine", "crates": 1},
	"caravanserai": {"name": "Sunk caravanserai", "loot": "caravan", "crates": 1},
	"hollowoak": {"name": "Hollow oak", "loot": "shrine", "crates": 1},
	"saltchoir": {"name": "Salt choir", "loot": "order", "crates": 1},
	"causeway": {"name": "Causeway of doors", "loot": "camp", "crates": 1},
	"glassforge": {"name": "Glass forge", "loot": "order", "crates": 1},
	"wendelshed": {"name": "Engine shed", "loot": "caravan", "crates": 1},   # Wendel's Shed (WRares, WHorse)
}

## A handful of named ruins for the stories. The rest of the waste is scattered with nameless ones.
const NAMED_RUINS := {
	"tobin_wagon": {"name": "The Gully Wagon", "kind": "wreck", "pos": Vector2(260, 560)},
	"order_tower": {"name": "The Archive Tower", "kind": "tower", "pos": Vector2(640, 260)},
	"stone_field": {"name": "The Field of Standing Stones", "kind": "stones", "pos": Vector2(-60, -150)},
	"sealed_vault": {"name": "The Vault of the Inward Seal", "kind": "vault", "pos": Vector2(330, -560)},
	"piet_camp": {"name": "Piet's Last Camp", "kind": "camp", "pos": Vector2(-560, -560)},
	"salt_caravans": {"name": "The Salt-Pan Caravans", "kind": "wreck", "pos": Vector2(120, 470)},
}

## Rough names, for ruins the waste has forgotten.
const RUIN_WORDS_A := ["Ashen", "Broken", "Salt", "Hollow", "Silent", "Rust", "Gray", "Weeping", "Low", "Bitter", "Pale", "Sunken"]
const RUIN_WORDS_B := ["Rise", "Hollow", "Crossing", "Hill", "Gully", "Flat", "Pan", "Steps", "Ridge", "Cairn", "Bend", "Reach"]


# ================================================================== where things stand in this world

## Where the settlements, beacons and storied ruins stand: drawn afresh from each world's seed.
static var settle_at := {}
static var beacon_at: Array = []
static var ruin_at := {}
static var start := Vector2.ZERO


static func spos(k: String) -> Vector2:
	return settle_at.get(k, Vector2.ZERO)


## What a place where people live is called: a town, or one of the near isles' small dwellings (WIsleFolk).
static func place_name(k: String) -> String:
	if SETTLEMENTS.has(k):
		return str(SETTLEMENTS[k].name)
	if k == "round":
		return "the Round"   # Hob's (WWayfarer): he walks the home lands' stations
	if k == "ferry":
		return str(WOpenSea.FERRY.name)   # the Grey Ferry, moored on the open sea (WOpenSea)
	return str(WIsleFolk.HAMLETS.get(k, {}).get("name", k))


## Whether a soul lives in a town (not in one of the near isles' dwellings).
static func in_town(pid: String) -> bool:
	return PEOPLE.has(pid) and SETTLEMENTS.has(str(PEOPLE[pid].at))


static func bpos(i: int) -> Vector2:
	return beacon_at[i] if i < beacon_at.size() else Vector2.ZERO


static func beacon_points() -> Array:
	return beacon_at


static func rpos(k: String) -> Vector2:
	return ruin_at.get(k, Vector2.ZERO)


## Lays out the world. probe(p) gives the raw land's height and steepness there as Vector2(height, slope).
static func lay_out(seed: int, world_probe: Callable, gen := 3) -> void:
	# Laid out as on the first wide waste, then spread out by K (the land is spread out by K the same way)
	var probe := func(p: Vector2) -> Vector2: return world_probe.call(p * K)
	_lay_out(seed, probe, gen)
	for k in settle_at:
		settle_at[k] *= K
	for i in beacon_at.size():
		beacon_at[i] *= K
	for k in ruin_at:
		ruin_at[k] *= K
	start *= K


static func _lay_out(seed: int, probe: Callable, gen := 3) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed * 7919 + 13
	settle_at.clear()
	beacon_at.clear()
	ruin_at.clear()
	var keys: Array = SETTLEMENTS.keys()
	var placed: Array = []
	# The first camp of the cast-out, toward one edge; the others spread apart from it and from each other
	var edge := r.randf() * TAU
	var first := _good(r, probe, func(): return Vector2(cos(edge), sin(edge)) * r.randf_range(480, 680) + Vector2(r.randf_range(-120, 120), r.randf_range(-120, 120)), placed, 0.0)
	placed.append(first)
	var others: Array = []
	for i in 5:
		var p := _good(r, probe, func(): return Vector2(r.randf_range(-780, 780), r.randf_range(-780, 780)), placed, 430.0)
		placed.append(p)
		others.append(p)
	# Gallowmere is the farthest from where the cast-out begin; the rest are dealt out in turn
	others.sort_custom(func(a, b): return a.distance_to(first) > b.distance_to(first))
	settle_at["cinderwick"] = first
	settle_at["gallowmere"] = others[0]
	var rest := ["lanternwell", "hesk", "mourners", "kiln"]
	others.remove_at(0)
	others.sort_custom(func(a, b): return a.distance_to(first) < b.distance_to(first))
	for i in rest.size():
		settle_at[rest[i]] = others[i]
	# Where the cast-out wake, a walk from the first camp
	start = _good(r, probe, _ring.bind(r, first, 150.0, 200.0), [], 0.0, placed, 90.0)
	# The beacons: the first near the camp, the ninth beyond Gallowmere, the rest wide apart
	var all: Array = placed.duplicate()
	var b0 := _good(r, probe, _ring.bind(r, first, 200.0, 300.0), [], 0.0, all, 120.0)
	var g: Vector2 = settle_at.gallowmere
	var away := (g - first).normalized()
	var b8 := _good(r, probe, func(): return g + away.rotated(r.randf_range(-0.9, 0.9)) * r.randf_range(170, 260), [], 0.0, all, 120.0)
	beacon_at.resize(9)
	beacon_at[0] = b0
	beacon_at[8] = b8
	all.append_array([b0, b8])
	if gen >= 4:
		# Worlds begun from 0.32: one more beacon in the old middle, and the other six out across the wide waste,
		# round the rim of the land, so the road crosses every land before the sea opens
		var p1 := _good(r, probe, func(): return Vector2(r.randf_range(-700, 700), r.randf_range(-700, 700)), all, 380.0)
		beacon_at[1] = p1
		all.append(p1)
		var turn := r.randf() * TAU
		for i in range(2, 8):
			var a := turn + (i - 2) * TAU / 6.0
			var p := _good(r, probe, func():
				var aa := a + r.randf_range(-0.3, 0.3)
				return Vector2(cos(aa), sin(aa)) * r.randf_range(1100.0, 1500.0), all, 650.0, [], 0.0, 1560.0)
			beacon_at[i] = p
			all.append(p)
	else:
		for i in range(1, 8):
			var p := _good(r, probe, func(): return Vector2(r.randf_range(-850, 850), r.randf_range(-850, 850)), all, 300.0)
			beacon_at[i] = p
			all.append(p)
	# The ruins that have stories, near the ones who tell them
	var near := {"tobin_wagon": "cinderwick", "salt_caravans": "cinderwick", "order_tower": "hesk", "piet_camp": "kiln", "sealed_vault": "mourners", "stone_field": "lanternwell"}
	for k in near:
		var home: Vector2 = settle_at[near[k]]
		var p := _good(r, probe, _ring.bind(r, home, 170.0, 280.0), [], 0.0, all, 80.0)
		ruin_at[k] = p
		all.append(p)


## The old roads: [from, to, points]. Neighbouring towns are joined, as people joined them before the fall.
static var roads: Array = []


## Lays the roads: the shortest web that joins every town, and a few more between near neighbours.
## Each road winds a little and keeps off steep ground where it can.
static func plan_roads(seed: int, probe: Callable) -> void:
	roads.clear()
	var keys: Array = settle_at.keys().filter(func(k): return not on_shore(k))   # no road runs over the sea
	var pairs: Array = []
	var linked := [keys[0]]
	while linked.size() < keys.size():
		var best := []
		var bd := INF
		for a in linked:
			for b in keys:
				if b in linked:
					continue
				var d: float = settle_at[a].distance_to(settle_at[b])
				if d < bd:
					bd = d
					best = [a, b]
		pairs.append(best)
		linked.append(best[1])
	var extra: Array = []
	for a in keys:
		for b in keys:
			if str(a) < str(b) and not pairs.any(func(pp): return (pp[0] == a and pp[1] == b) or (pp[0] == b and pp[1] == a)):
				extra.append([a, b, settle_at[a].distance_to(settle_at[b])])
	extra.sort_custom(func(x, y): return x[2] < y[2])
	for k in mini(3, extra.size()):
		if extra[k][2] < 1300.0 * K:
			pairs.append([extra[k][0], extra[k][1]])
	var r := RandomNumberGenerator.new()
	r.seed = seed * 4049 + 7
	for pp in pairs:
		roads.append([pp[0], pp[1], _wind(r, probe, settle_at[pp[0]], settle_at[pp[1]], SETTLEMENTS[pp[0]].radius, SETTLEMENTS[pp[1]].radius)])


static func _wind(r: RandomNumberGenerator, probe: Callable, a: Vector2, b: Vector2, ra: float, rb: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var p := a + (b - a).normalized() * (ra - 4.0)
	pts.append(p)
	var heading := (b - a).angle()
	for guard in 400:
		if p.distance_to(b) < rb + 30.0:
			break
		var want := (b - p).angle()
		var best := want
		var best_cost := INF
		for k in 7:
			var ang := want + (k - 3) * 0.18 + r.randf_range(-0.05, 0.05)
			var q := p + Vector2(cos(ang), sin(ang)) * 30.0
			var hs: Vector2 = probe.call(q)
			var here: Vector2 = probe.call(p)
			var cost := absf(hs.x - here.x) * 1.5 + hs.y * 120.0 + absf(wrapf(ang - want, -PI, PI)) * 6.0 + absf(wrapf(ang - heading, -PI, PI)) * 4.0
			if cost < best_cost:
				best_cost = cost
				best = ang
		heading = best
		p += Vector2(cos(best), sin(best)) * 30.0
		pts.append(p)
	pts.append(b + (p - b).normalized() * (rb - 4.0))
	# Round off the corners
	for pass_i in 2:
		var sm := PackedVector2Array([pts[0]])
		for k in pts.size() - 1:
			sm.append(pts[k].lerp(pts[k + 1], 0.25))
			sm.append(pts[k].lerp(pts[k + 1], 0.75))
		sm.append(pts[pts.size() - 1])
		pts = sm
	return pts


## The towns of the Far Shores stand in a clearing kept for them on their shore (see WTerrain._shore_raw).
static func lay_out_shores(isles: Array) -> void:
	for k in SETTLEMENTS:
		var sh := str(SETTLEMENTS[k].get("shore", ""))
		if sh == "":
			continue
		for il in isles:
			if il.key == sh:
				if SETTLEMENTS[k].get("camp", false):
					settle_at[k] = WIsles.camp_spot(il)
				else:
					settle_at[k] = WIsles.second_spot(il) if SETTLEMENTS[k].get("second", false) else WIsles.town_spot(il)


## Whether a town stands on a Far Shore, across the sea from the waste.
static func on_shore(k: String) -> bool:
	return SETTLEMENTS.has(k) and SETTLEMENTS[k].has("shore")


## The far settlements stand beyond the old rim, spread apart around it. Drawn from their own dice so that
## a world begun before the waste grew keeps every place it had.
static func lay_out_far(seed: int, world_probe: Callable) -> void:
	var probe := func(p: Vector2) -> Vector2: return world_probe.call(p * K)
	var far: Array = []
	_lay_out_far(seed, probe, far)
	for k in far:
		settle_at[k] *= K


static func _lay_out_far(seed: int, probe: Callable, out: Array) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed * 6271 + 29
	var turn := r.randf() * TAU
	var i := 0
	for k in SETTLEMENTS:
		if not SETTLEMENTS[k].get("far", false):
			continue
		var a := turn + i * TAU / 3.0
		settle_at[k] = _good(r, probe, func():
			var aa := a + r.randf_range(-0.4, 0.4)
			var d := Vector2(cos(aa), sin(aa))
			# Out beyond the rim on whichever face it points to
			return d / maxf(absf(d.x), absf(d.y)) * r.randf_range(1250.0, 1700.0), [], 0.0, [], 0.0, 1800.0)
		out.append(k)
		i += 1


## A point from make() that is level, not too high, inside the waste, and far enough from what is already placed.
static func _good(r: RandomNumberGenerator, probe: Callable, make: Callable, near: Array, apart: float, avoid: Array = [], avoid_r := 0.0, bound := 860.0) -> Vector2:
	var best := Vector2.ZERO
	var best_score := -INF
	for attempt in 300:
		var p: Vector2 = make.call()
		p = p.clamp(Vector2(-bound, -bound), Vector2(bound, bound))
		var hs: Vector2 = probe.call(p)
		var score := -hs.y * 40.0 - maxf(hs.x - 30.0, 0.0)
		var ok := hs.y < 0.18 and hs.x < 45.0
		for q in near:
			var d: float = p.distance_to(q)
			if d < apart:
				ok = false
			score -= maxf(apart - d, 0.0)
		for q in avoid:
			var d: float = p.distance_to(q)
			if d < avoid_r:
				ok = false
			score -= maxf(avoid_r - d, 0.0)
		if ok:
			return p
		if score > best_score:
			best_score = score
			best = p
	return best


static func _ring(r: RandomNumberGenerator, c: Vector2, rmin: float, rmax: float) -> Vector2:
	var a := r.randf() * TAU
	return c + Vector2(cos(a), sin(a)) * r.randf_range(rmin, rmax)


const COMPASS := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]


static func dir_word(from: Vector2, to: Vector2) -> String:
	var d := to - from
	var ang := atan2(d.x, -d.y)
	return COMPASS[posmod(roundi(ang / (TAU / 8.0)), 8)]


## Fills in the directions in a line of talk: <dir:S:place:from> for settlements, B for beacons, R for ruins.
static func words(text: String) -> String:
	if not "<dir:" in text:
		return text
	var out := text
	while "<dir:" in out:
		var i := out.find("<dir:")
		var j := out.find(">", i)
		var parts := out.substr(i + 5, j - i - 5).split(":")
		var to := _where(parts[0], parts[1])
		var from := start if parts[2] == "start" else spos(parts[2])
		out = out.substr(0, i) + dir_word(from, to) + out.substr(j + 1)
	return out


static func _where(kind: String, id: String) -> Vector2:
	match kind:
		"S":
			return start if id == "start" else spos(id)
		"B":
			return bpos(int(id))
		"R":
			return rpos(id)
	return Vector2.ZERO
