class_name WBowls
extends RefCounted
## The shrine-bowl trials: the ninth fire's three coals. Each Far Shore keeps a bowl the Order built beside its
## heart. Poured with lamp oil it wakes, and the shore's own forms come to put it out, and last of all the one
## that has kept the bowl since the Order's keepers stopped coming. Kept until it holds, the bowl gives one
## coal (one for each flame kept), and the first keeping pays: standing in the shore's towns, the shore's
## thanks, a title card and the journal. Carried, a coal is trailed at night by the shore's forms until it
## leaves the shore. One of the shore's people tells of the bowl (a tale opened by the eighth fire).
## The host keeps the vigil; the world's flags keep the rest: shrine_<land> (it has burned), bowlcoal_<land>
## (a coal waits in it), trial_<land> (its first keeping is done).
## Each bowl is kept its own way (trial, 0.40; WTrials): the Frost Bowl is a hold, its flame kept against the cold
## things while Hrimkell breathes on it; the Sun Bowl takes oil only under the sun and gives its coal at once, to be
## carried across the Reach to a town's shade ahead of the dust wall it stands up, with the Glass Abbess in the way;
## the Horn Bowl's flame is taken by Old Tarkhan's ghost herd, which must be ridden down (on the cat) and its rider
## put down, and the flame runs home to the bowl. The same flags keep them all, so an older world keeps its bowls.

const VIGIL := 105.0          ## seconds the flame must be kept
const WAVE_EVERY := 8.0       ## a wave this often while there is room for it
const WARDEN_AT := 30.0       ## the warden comes with this many seconds left
const NEAR := 50.0            ## a keeper this near the bowl keeps it burning
const WARDEN_HP := 1.5        ## on top of the champion's own doubling
const WARDEN_LOST := 150.0    ## a warden drawn this far off has given the bowl up
const PURSUE_EVERY := 16.0    ## at night the shore's forms come at a coal-bearer this often
const XP_MULT := 0.6          ## of a beacon's
const REP := 3                ## standing in each town of the shore, for the first keeping
const FIRES := 8              ## the tellers speak of their bowls once this many fires have burned
## The Frost Bowl's warden, Hrimkell: he breathes on the flame this often while he stands; a breath left alone
## (no keeper in the bowl's light) blows back this many seconds of its keeping
const BREATH_EVERY := 11.0
const BREATH_WARN := 2.5
const BREATH_LIGHT := 8.0
const BREATH_COST := 12.0
## The Sun Bowl's carry: the dust wall stands up round the bowl this long after the coal is lifted and spreads at
## WALL_SPEED (a walker keeps ahead of it; one who stops to fight long does not); the coal is safe this near the
## town's middle. The Abbess stands up in the bearer's road this far along it; each glare of hers throws the wall on.
const CARRY_HEAD := 20.0
const WALL_SPEED := 3.0
const CARRY_SAFE := 32.0
const CARRY_FAR := 1100.0     ## a town further than this from the bowl is no goal (a nearer place of the shore is)
const ABBESS_AT := 0.35
const GLARE_EVERY := 10.0
const GLARE_SURGE := 22.0
const CARRY_FORMS_EVERY := 9.0
## The Horn Bowl's chase: the herd runs round the bowl this far out, faster than a runner and slower than the cat;
## a rider this near its lead mare this long (all told) cuts her out, and Tarkhan stands to fight. Uncaught this
## long, the herd goes into the mound with the flame.
const HERD_RING := 200.0
const HERD_SPEED := 8.0
const HERD_CATCH := 16.0
const HERD_CATCH_SECS := 5.0
const HERD_MAX := 200.0
const HORN_EVERY := 14.0
const TRIAL_LOST := 420.0     ## nobody this near the bowl for TRIAL_GONE seconds: the trial is given up
const TRIAL_GONE := 20.0

const BOWLS := {
	"frost": {"name": "The Frost Bowl", "shore": "the Frostmark", "by": "the Ice Hall",
		"teller": "halvard", "helper": "orm", "towns": ["hearthholm", "rimefold"], "tale": "bowl_frost",
		"forms": ["rime_walker", "geyser_wight", "geyser_wight", "raven_mask"],
		"warden": "rime_walker", "trait": "warded", "warden_name": "Hrimkell the Bowl-Keeper",
		"card": "burns on the Frostmark", "material": "ice_iron", "trial": "hold", "move": "breath",
		"move_text": "Hrimkell draws a long breath. Stand in the bowl's light, or it will blow the flame back down.",
		"shore_word": "Sigrun's word has gone round the Frostmark ahead of you. A boy on the rocks shouts your name toward Hearthholm before you are out of the water."},
	"sun": {"name": "The Sun Bowl", "shore": "the Sunward Reach", "by": "the Sun Clock",
		"teller": "marah", "helper": "ennis", "towns": ["shadewell", "hanging"], "tale": "bowl_sun",
		"forms": ["canyon_strider", "canyon_strider", "dust_choir", "glass_husk"],
		"warden": "glass_husk", "trait": "plated", "warden_name": "The Glass Abbess",
		"card": "burns on the Sunward Reach", "material": "sunglass", "trial": "carry", "goal": ["shadewell", "hanging"],
		"move": "glare", "move_text": "The Abbess lifts her glass to the sun. The dust wall leaps after the light.",
		"shore_word": "A water-trader is waiting on the strand with a skin of water. \"Marah at Shadewell had your name from over the sea,\" she says. \"Drink first. The Reach will still be here. So will the white light walking on it.\""},
	"steppe": {"name": "The Horn Bowl", "shore": "the Pale Steppe", "by": "the Spine",
		"teller": "ileana", "helper": "yeva", "towns": ["stillwater", "hornring"], "tale": "bowl_steppe",
		"forms": ["grass_stalker", "grass_stalker", "herd_ghost", "mound_guard"],
		"warden": "mound_guard", "trait": "swift", "warden_name": "Old Tarkhan of the Mound",
		"card": "burns on the Pale Steppe", "material": "steppe_horn", "trial": "chase", "move": "horn",
		"move_text": "Old Tarkhan's horn: the herd turns on itself, and the grass stands up ahead of you.",
		"shore_word": "A rider sits her horse where the grass meets the sand, watching the sea. \"Mother Ileana said a stranger would come over the water before the eighth fire,\" she says, and turns for Stillwater without waiting to see if you follow."},
}


static func of(land: String) -> Dictionary:
	return BOWLS.get(land, {})


## The shore's forms that come to a bowl or after its coal, once each.
static func kinds(land: String) -> Array:
	var out: Array = []
	for k in of(land).get("forms", []):
		if not k in out:
			out.append(k)
	return out


## How a shore's bowl is kept: "hold", "carry" or "chase".
static func trial(land: String) -> String:
	return str(of(land).get("trial", "hold"))
