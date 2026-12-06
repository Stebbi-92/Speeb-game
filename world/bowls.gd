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

const BOWLS := {
	"frost": {"name": "The Frost Bowl", "shore": "the Frostmark", "by": "the Ice Hall",
		"teller": "halvard", "helper": "orm", "towns": ["hearthholm", "rimefold"], "tale": "bowl_frost",
		"forms": ["rime_walker", "geyser_wight", "geyser_wight", "raven_mask"],
		"warden": "rime_walker", "trait": "warded", "warden_name": "Hrimkell the Bowl-Keeper",
		"card": "burns on the Frostmark", "material": "ice_iron"},
	"sun": {"name": "The Sun Bowl", "shore": "the Sunward Reach", "by": "the Sun Clock",
		"teller": "marah", "helper": "ennis", "towns": ["shadewell", "hanging"], "tale": "bowl_sun",
		"forms": ["canyon_strider", "canyon_strider", "dust_choir", "glass_husk"],
		"warden": "glass_husk", "trait": "plated", "warden_name": "The Glass Abbess",
		"card": "burns on the Sunward Reach", "material": "sunglass"},
	"steppe": {"name": "The Horn Bowl", "shore": "the Pale Steppe", "by": "the Spine",
		"teller": "ileana", "helper": "yeva", "towns": ["stillwater", "hornring"], "tale": "bowl_steppe",
		"forms": ["grass_stalker", "grass_stalker", "herd_ghost", "mound_guard"],
		"warden": "mound_guard", "trait": "swift", "warden_name": "Old Tarkhan of the Mound",
		"card": "burns on the Pale Steppe", "material": "steppe_horn"},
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
