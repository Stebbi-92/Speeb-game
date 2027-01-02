class_name WBandTalk
## How a written band's story ended, as the towns talk of it (the road ledger, 1: "a rumour in town"; the Calendar,
## section 7: "A band broken or spared: the nearest two towns"). Each end is heard in its own town at once, in the
## two towns nearest it the next day, and is kept a season (WNews.RUMOUR_DAYS). The day each end came is noted with
## its flag (Wasteland._w_flag notes "news:bandend_<band>_<end>:"), so every machine hears the same.

## Each end: the town it is heard in first (or where to find it: [the band's module on the world, its method or field
## for a place], nearest town to that place), and what the folk say of it.
const TALK := {
	# The home lands (WBands' written bands)
	"bandend_cold_pans_inside": {"town": "cinderwick", "line": "Garrow Pike's back on the pans. Maud let him in at the west gate, at dawn."},
	"bandend_sand_captains_orla": {"town": "hesk", "line": "Ruel Dask stood at Orla's wagons again. She said it wasn't his fault, in front of every driver."},
	"bandend_sand_captains_marro": {"town": "hesk", "line": "They found Ruel Dask dead in a dune. Nobody's asking how."},
	"bandend_ford_lot_keepers": {"town": "hesk", "line": "Somebody keeps the old ford for Orla now. No toll, if you're hers."},
	"bandend_ford_lot_wardens": {"town": "hesk", "line": "The Wardens cleared the old ford. No more tolls below the bridge."},
	"bandend_seventh_gate_pardon": {"town": "hesk", "line": "Sergeant Brask came in off the flats, pardoned. And the gate opens to the cast-out now, if a town speaks for them."},
	"bandend_gallows_widows_davey": {"town": "gallowmere", "line": "Brenna Stook has her boy back. The Widows mend roofs now, not purses."},
	"bandend_gallows_widows_told": {"town": "gallowmere", "line": "The Wardens took the Widows at the old inn. The Stook boy went to the pit."},
	"bandend_gilt_hands_share": {"band": "gilt_hands", "line": "The Gilt-Hands came down off the heights with their pockets full. They paid for their bread, too."},
	"bandend_causeway_folk_moss": {"town": "saltreach", "line": "Mab's leg is closing, out on the causeway. Tamsin's fen moss did it."},
	"bandend_unhearthed_named": {"town": "hearthholm", "line": "Sigrun said Bjarni's hearth aloud at the Thing. An outlaw's hearth, lit again."},
	"bandend_grey_mares_herders": {"town": "hornring", "line": "Kasim herds the old mares for Yeva now. He laughs all day, and the mares don't mind."},
	"bandend_cistern_takers_spring": {"town": "shadewell", "line": "Zara's people found water under their own rock. They won't want ours now."},
	# The written bands of their own (the road ledger, 4 to 24)
	"bandend_lamp_walk_sent": {"town": "lanternwell", "line": "One of Hanne's walkers went back out into the ash. Their lamps stay lit now."},
	"bandend_lamp_walk_agna": {"town": "lanternwell", "line": "Sister Agna sat up all night with one of Hanne's walkers. Not a lamp of theirs has gone out since."},
	"bandend_lamp_walk_let": {"town": "lanternwell", "line": "Hanne's walkers still lose a lamp a night. She just lights it again."},
	"bandend_quiet_choir_force": {"at": ["quiet_choir", "camp"], "line": "Somebody fought the Quiet Choir for the lampman. The forest road's lit again."},
	"bandend_quiet_choir_talk": {"at": ["quiet_choir", "camp"], "line": "The Quiet Choir walked out of the forest. Ivar's lamps stay lit now."},
	"bandend_quiet_choir_went": {"at": ["quiet_choir", "camp"], "line": "Ivar the Lampman went into the trees with the Choir. Somebody else will have to light that road."},
	"bandend_rook_brothers_went": {"at": ["rook_brothers", "ground"], "line": "The Rook brothers got their tusker, with a pilgrim along. Abe's hide is open to them now."},
	"bandend_rook_brothers_alone": {"at": ["rook_brothers", "ground"], "line": "Corl Rook went after the Watcher alone. Abe's still out there calling for him."},
	"bandend_long_line_through": {"town": "hesk", "line": "Bertil brought the long line home. Marro paid well for one crate, they say."},
	"bandend_long_line_orla": {"town": "hesk", "line": "Orla wants to know who Marro sells to. Jory brought her a crate."},
	"bandend_long_line_broke": {"town": "hesk", "line": "Bertil's done driving. A crate split on the road, and there was an icon in it with its eyes open."},
	"bandend_penitents_truth": {"town": "gallowmere", "line": "Aldo Kross walked off to the Kiln alone. Saul hasn't said a word since."},
	"bandend_penitents_home": {"town": "gallowmere", "line": "The Penitents came home at dawn, all four. They went out again at dusk."},
	"bandend_penitents_lip": {"town": "gallowmere", "line": "The Penitents say they'll stand on the lip when the ninth is lit. Saul's drilling them himself."},
	"bandend_lampless_benedek": {"town": "lanternwell", "line": "Mattie Sorrel's back at the Well. Benedek said he was wrong. Benedek!"},
	"bandend_lampless_broken": {"town": "lanternwell", "line": "The Lampless are done. No more marks on the barrels."},
	"bandend_lampless_measure": {"town": "lanternwell", "line": "Mattie Sorrel's Unlit have the measure now. Check your barrels."},
	"bandend_dark_sailers_lanes": {"at": ["dark_sailers", "cove"], "line": "Edda Mor's sloop sails with her lamps lit now, and she's drawing a ship, they say."},
	"bandend_dark_sailers_sander": {"at": ["dark_sailers", "cove"], "line": "Old Sander rowed off for Lens Camp alone. He's got something to tell Corra."},
	"bandend_low_brines_out": {"at": ["low_brines", "cave"], "line": "Somebody knocked the Brines' red lamp into the sea. The rocks off Kalaja are only rocks again."},
	"bandend_low_brines_solveig": {"at": ["low_brines", "cave"], "line": "A Brine and a keeper's daughter, talking on the strand. Sixty years, and they're talking."},
	"bandend_low_brines_share": {"at": ["low_brines", "cave"], "line": "There's Brine salt going round. Don't ask whose ship it came off."},
	"bandend_gull_stack_rowed": {"town": "lenscamp", "line": "Ambrin came down off the Gull Stack. Sixty years up there, and he came down."},
	"bandend_gull_stack_told": {"town": "lenscamp", "line": "There's a lamp on the Gull Stack at night now. Ambrin keeps it."},
	"bandend_bell_followers_burned": {"town": "hearthholm", "line": "Hakon's hearth is still lit, and still nobody comes home to it."},
	"bandend_bell_followers_thora": {"town": "hearthholm", "line": "Thora put out Hakon's hearth and lit it again for his son. The whole hall said the name."},
	"bandend_dry_hands_ennis": {"town": "shadewell", "line": "The cistern feeds the Sun Bowl now. Ennis poured the oil in, slow as you like."},
	"bandend_dry_hands_idris": {"town": "hanging", "line": "Idris brought Nur's water-skin home to her mother. Ran the whole way."},
	"bandend_ottilies_riders_kit": {"town": "hornring", "line": "Arslan White-Lamp broke his cold lamp on a stone and rode east. Nobody's seen him since."},
	"bandend_ottilies_riders_saddle": {"town": "stillwater", "line": "Mother Ileana burned Arslan's saddle on the prow fire. She didn't say a word."},
	# Varro's Second Patrol (the road ledger, 11)
	"bandend_second_patrol_held": {"town": "hesk", "line": "The Second came home, every rider. A pilgrim rode with them."},
	"bandend_second_patrol_fallen": {"town": "hesk", "line": "Ilse rode into the Crossing alone. The rest of the Second didn't."},
}


## The town an end is heard in first.
static func town_of(w, e: Dictionary) -> String:
	if e.has("town"):
		return str(e.town)
	var p = null
	if e.has("band"):
		var b = w.get("bands")
		if b != null and b.rows.has(str(e.band)):
			p = b.rows[str(e.band)].get("camp")
	elif e.has("at"):
		var m = w.get(str(e.at[0]))
		if m != null:
			p = m.call(str(e.at[1])) if m.has_method(str(e.at[1])) else m.get(str(e.at[1]))
	return WNews.town_near(w, p)


## What the folk of town k have heard of the bands' ends.
static func heard(w, k: String) -> Array:
	var out: Array = []
	if w == null or w.get("flags") == null or k == "":
		return out
	for f in TALK:
		var ago := WNews.since(w, f)
		if ago < 0 or ago > WNews.RUMOUR_DAYS:
			continue
		var t := town_of(w, TALK[f])
		if t == k or (ago >= 1 and t != "" and WNews.near_towns(t).has(k)):
			out.append(str(TALK[f].line))
	return out
