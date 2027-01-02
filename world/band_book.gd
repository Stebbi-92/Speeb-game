class_name WBandBook
extends RefCounted
## The journal's book of the written bands (overhaul, "Nothing unfinished": the journal holds every band met). The
## raider bands of the road ledger are WBands' rows; the rest keep their own ways (WLampWalk, WQuietChoir,
## WRookBrothers, WLongLine, WPenitents, WLampless, WDarkSailers, WLowBrines, WGullStack, WNinthBands, the Second Patrol in
## WWardens, and the Sweetwater Mariachi in WRoadshow). Each is written here once, with how each of its written ends is
## come to (the bible's road ledger, as built) and what is heard when it is.
##
## Everything here is read from the world's flags (bandmet_<id>, bandend_<id>_<end>, the turns' own flags), the same on
## every machine; nothing is saved for it.

## The bands that keep their own ways, by id: name, leader, the rest of them, where they keep, the line for how they
## stand once met (and once turned: [flag, line]), and their written ends: [end key, how it is come to, what is heard].
## {who} in a "how" is the one to see, with their town.
const OWN := {
	"lamp_walk": {"name": "The Lamp-Walk", "leader": "Sister Hanne", "folk": ["Old Galt", "Pia", "Jonas", "Brother Wim", "Ida", "Seth"],
		"where": "Beacon to beacon, slowly, by day. They sleep at the beacon they reach, in a ring of small lamps.",
		"met": "They walk to pray at every lit beacon before Old Galt dies.",
		"turn": ["lampwalk_turn", "A lamp of their ring goes out every night they camp. One of them is doing it."],
		"ends": [
			["sent", "Name the one who puts the lamps out, and Hanne sends them away.", "The Unlit among them was sent away. The walk goes on, and Hanne's blessing keeps you a night."],
			["agna", "Name the one, and take them to {who}, who can talk them out.", "Sister Agna sat with Seth until dawn. The Lamp-Walk goes on whole, and no lamp goes out again.", "sister_agna"],
			["let", "Let them be.", "The lamps kept going out, and one of the pilgrims was lost in the night."],
		]},
	"quiet_choir": {"name": "The Quiet Choir", "leader": "Deacon Lisbet Vey", "folk": ["Ivar the Lampman, whose lamps they put out"],
		"where": "A ring of dead oaks beside the Dead Forest's road. No fire.",
		"met": "They walk out behind Ivar the Lampman at dusk and put his lamps out as they pass.",
		"turn": ["", "Ivar is gone from the road. His ladder lies where he dropped it, and he sits among them."],
		"ends": [
			["force", "Take Ivar back by force.", "The Choir fought, and fell. Ivar keeps the forest road lit."],
			["talk", "Take him back by talk. Lisbet only listens to one who has Mother Ruth's pact.", "Lisbet let Ivar go, and the Choir walked out of the forest."],
			["went", "Let him go with them.", "Ivar went with the Choir into the trees. The forest road was dark until a new lampman took up his ladder."],
		]},
	"rook_brothers": {"name": "The Rook Brothers", "leader": "Abe and Corl Rook", "folk": ["three dogs"],
		"where": "A hide in a hollow oak at the Dead Forest's edge. By day they walk the edge after the tuskers.",
		"met": "Hunters, who sell pelts and warnings.",
		"turn": ["", "Met again, they want heartwood from where the Long Watcher stands, by their sister's grave, and you with them."],
		"ends": [
			["went", "Go with them to the Watcher's ground.", "You went with the Rooks. They cut their heartwood and laid a stone at Maelis's feet. There is a pelt and a warning for you whenever they are met."],
			["alone", "Refuse them.", "Corl went to the Watcher's ground alone and did not come back. Abe walks the forest calling his name."],
		]},
	"second_patrol": {"name": "Varro's Second Patrol", "leader": "Warden-Sergeant Ilse Marten", "folk": ["Tomas", "Gudrun", "Hal and Hob Oak", "Petrik"],
		"where": "A circuit of the Crossing's roads, over four days.",
		"met": "They ride the roads between the lit towns, and ask your town before your name.",
		"ends": [
			["held", "Ride with them, and hold when they are ambushed.", "Every rider came home. The Second will ride to your fire on a Hunger Night."],
			["fallen", "Let them fall.", "Ilse came home alone, and never rode out again."],
		]},
	"long_line": {"name": "Orla's Long Line", "leader": "Bertil Crane", "folk": ["Tess", "Gammer Holt", "Jory Wain", "nine guards"],
		"where": "Three wagons under Orla's red, from the Crossing to Cinderwick, the Lantern Well, the Kiln and back, over eight days.",
		"met": "Walk a leg with them, and Bertil pays at the yard gate.",
		"turn": ["longline_turn", "One of Marro's sealed crates on the third wagon is an Order thing, bound for the Unlit."],
		"ends": [
			["through", "Let the crate go through.", "The crate went through. Marro's customers were pleased, and Bertil passed on Marro's thanks."],
			["orla", "Send the crate to Orla.", "The crate went back to Orla. She wants to know who is buying."],
			["broke", "Break the crate open on the road.", "You broke the crate open on the road. Bertil was put off the wagons for it, and keeps your fire now."],
		]},
	"penitents": {"name": "The Penitents", "leader": "Aldo Kross", "folk": ["Teo", "Hesper", "Ban"],
		"where": "Gallowmere by day. By night they walk its roads, in black coats with a white strip at the cuff.",
		"met": "Gallowmere's young. They guard pilgrims who do not want them, to pay for what their grandparents did.",
		"turn": ["penitents_turn", "Corvin wants them sent home before something tells Aldo what his great-grandmother Ebba wrote."],
		"ends": [
			["truth", "Tell Aldo the truth about Ebba's bowl. He will go to see it at {who}.", "Aldo went to the Kiln to read the inside of Hal's bowl. Hal knows what is in his bell now.", "hal"],
			["home", "Send them home.", "The Penitents still walk Gallowmere's roads at night. They do not walk with you."],
			["lip", "Let them walk with you to the lip at the ninth vigil.", "The Penitents will stand on the lip with Gallowmere when the ninth is lit."],
		]},
	"lampless": {"name": "The Lampless", "leader": "Mattie Sorrel", "folk": ["Grue", "Dwyn", "Annet"],
		"where": "A dry well south of the Lantern Well. They walk its cart roads by night.",
		"met": "They want Benedek's measure, to make oil that will not catch.",
		"turn": ["lampless_turn", "A barrel of the Well's beacon oil would not light at the vigil. There was an eye cut in its lid."],
		"ends": [
			["benedek", "Bring Mattie to {who}.", "Benedek said the words he had forgotten. Mattie is his apprentice again, and the Well renders you beacon oil.", "benedek"],
			["broken", "Break the Lampless at their well.", "The Lampless are broken. The Well's oil is safe, and Benedek never knew why."],
			["measure", "Give Mattie the measure. Only one with Mother Ruth's pact may.", "You gave Mattie the measure. The Unlit fouled a flask of your beacon oil."],
		]},
	"dark_sailers": {"name": "The Dark-Sailers", "leader": "Captain Edda Mor", "folk": ["Sander", "Hild", "Rasmus", "Kari", "Kell"],
		"where": "A cove on the near coast where the Lighthouse chain sets out. They sail the chain by night, dark.",
		"met": "They want the sea lanes lit again.",
		"turn": ["darksail_turn", "A lighthouse of the chain burns again, and Edda has shown you the rest of it."],
		"ends": [
			["lanes", "Light every lighthouse of the chain.", "Every lane is lit. Edda gave you her grandmother's flagship plans."],
			["sander", "Let Sander go and tell {who} the truth of the night the star went out.", "Sander rowed to Lens Camp and told his niece Corra the truth about the night the star went out.", "corra"],
		]},
	"low_brines": {"name": "The Low Brines", "leader": "Cobb Brine", "folk": ["Wat", "Hew", "Old Effie"],
		"where": "A cave under Brine Cove. On dark nights a false red lamp burns on the rocks off Kalaja.",
		"met": "Wreckers. They say the sea owes them.",
		"turn": ["lowbrine_turn", "Nell Brine wants her cousins' lamp put out for good."],
		"ends": [
			["out", "Put the red lamp out, on the rocks, by night.", "The red lamp went into the sea. Nell and Solveig spoke for the first time in sixty years."],
			["solveig", "Tell {who}.", "Solveig rowed to the cave under Brine Cove herself.", "solveig"],
			["share", "Take a share from Cobb.", "You took a share of the Brines' last ship. The Keeper's Croft will not trade with you again."],
		]},
	"gull_stack": {"name": "The Gull Stack Hermit and his Keepers", "leader": "Ambrin", "folk": ["two road-hermits in white, who row him eggs and water"],
		"where": "A sea stack off the Quietglass lane. He will not come down.",
		"met": "The Lamp Fleet's last lookout. He wants to see the Still Star lit before he dies.",
		"turn": ["done_star3", "The Still Star burns at Lens Camp."],
		"ends": [
			["rowed", "Row him to Lens Camp to see it.", "Ambrin sat by the Still Star a night, and died there glad. His keepers gave you a page from his book."],
			["told", "Tell him from the foot of the stack.", "Ambrin stays on Gull Stack, and lights a lamp there each night."],
		]},
	"bell_followers": {"name": "The Bell-Followers", "leader": "Hakon the Cold", "folk": ["five Frostfolk who left their hearths"],
		"where": "Round the Frost Bowl, every second dawn.",
		"met": "The Ninth's men, in pale coats with a cold lamp. They do not hail. They fight.",
		"turn": ["ninthbeaten_bell_followers", "In Hakon's coat there was a letter to his sister Thora, never sent."],
		"ends": [
			["thora", "Carry Hakon's letter to {who}.", "Thora put out Hakon's hearth and named it again for his son.", "thora"],
			["burned", "Burn the letter.", "The letter burned. Hakon's hearth stays lit for a man who is gone."],
		]},
	"dry_hands": {"name": "The Dry Hands", "leader": "Kemal Dry-Hand", "folk": ["five water-runners who went over, Nur among them"],
		"where": "By the Sun Bowl.",
		"met": "The Ninth's men, in pale scarves with a cold lamp. They do not hail. They fight.",
		"turn": ["ninthbeaten_dry_hands", "Nur's skin, taken from her body, is full of the Sun Bowl's oil."],
		"ends": [
			["ennis", "Bring the oil to {who}.", "The cistern at Shadewell feeds the Sun Bowl now. It wants no oil.", "ennis"],
			["idris", "Bring Nur's skin to her cousin, {who}.", "Idris ran Nur's skin to her mother. The Reach thinks better of you.", "idris"],
		]},
	"ottilies_riders": {"name": "Ottilie's Riders", "leader": "Arslan White-Lamp", "folk": ["four riders"],
		"where": "Round the Horn Bowl, fast.",
		"met": "The Ninth's men, with a cold lamp on a saddle. They do not hail. They charge.",
		"turn": ["ninth_kit", "Bair the cat-keeper kept the kit of Arslan's dying cat."],
		"ends": [
			["kit", "Bring the kit from {who} to the fight.", "Arslan saw the kit, broke his cold lamp on a stone, and rode away east. No one has seen him since.", "bair"],
			["saddle", "Beat him, and bring his saddle to {who}.", "Mother Ileana burned Arslan's saddle on the prow fire.", "ileana"],
		]},
	"roadshow": {"name": "The Sweetwater Mariachi", "leader": "Ramiro Sol", "folk": ["Jacinto Mora", "Paloma Aranda", "Chayo Rubio", "Luz Sol", "Benito Cruz"],
		"where": "From one town to its neighbour each day, by the old road. They play at its fire from dusk.",
		"met": "Travelling players. They want to play once at every fire the Long Night did not put out.",
		"ends": []},
}

## How each of the raider bands' written ends (WBands.ENDS) is come to, by "band:end". {who} is the one told.
const HOW := {
	"cold_pans:inside": "Speak for them to {who}, once the town trusts you.",
	"sand_captains:orla": "Take the letter about the eleventh wagon to {who}.",
	"sand_captains:marro": "Take the letter to {who}, whose mark is on it.",
	"ford_lot:keepers": "Tell {who} they could keep a crossing the Guild won't see.",
	"ford_lot:wardens": "Tell {who} where they take their tolls.",
	"seventh_gate:pardon": "Ask {who} to pardon Brask, once you are Kin to the Wall.",
	"gallows_widows:davey": "Ask {who} for Davey Stook, once you are Kin to the Wall.",
	"gallows_widows:told": "Tell {who} where they camp.",
	"gilt_hands:share": "Fell the Basalt Idol. They come for its gilt, and take a share.",
	"unhearthed:named": "Find the true Oath-Ring, then tell {who} Bjarni's oath was sworn on a false one.",
	"grey_mares:herders": "Vouch for them to {who}.",
	"cistern_takers:spring": "Ask {who} to listen for water under their rock.",
	"causeway_folk:moss": "Ask {who} for fen moss for Mab's leg, and bring the marsh's eel-grease for it.",
}
const BREAK_HOW := "Break them on the road."
const BREAK_NOTE := "Broken on the road. They are not on it any more."
const NO_END := "Their road has no end written yet. They play on."


## The bands of the book, every one: the raider bands first (when the ledger is on), then the rest.
static func ids(w) -> Array:
	var out: Array = []
	if w.get("bands") != null and WBands.on():
		out.append_array(w.bands.rows.keys())
	out.append_array(OWN.keys())
	return out


## Whether a band has been met.
static func met(w, id: String) -> bool:
	return w.flags.has("bandmet_" + id)


## The bands met, the raider bands in the ledger's order and the rest after.
static func met_ids(w) -> Array:
	return ids(w).filter(func(id): return met(w, str(id)))


## Whether it is one of the raider bands (WBands' rows) rather than one with its own ways.
static func is_row(w, id: String) -> bool:
	return w.get("bands") != null and (w.bands.rows as Dictionary).has(id)


static func name_of(w, id: String) -> String:
	if is_row(w, id):
		return str(w.bands.rows[id].name)
	return str(OWN.get(id, {}).get("name", id))


static func leader_of(w, id: String) -> String:
	if is_row(w, id):
		return str(w.bands.rows[id].leader)
	return str(OWN.get(id, {}).get("leader", ""))


## The one to see, with their town: "Maud at Cinderwick".
static func who_at(pid: String) -> String:
	var pd: Dictionary = WPlaces.PEOPLE.get(pid, {})
	if pd.is_empty():
		return ""
	return "%s at %s" % [str(pd.name), WPlaces.place_name(str(pd.at))]


## Each written end of a band: [key, how, what is heard, state], where state is "done" (the end it came to), "open"
## (it may still come to this) or "shut" (it came to another). A drawn band has no written ends.
static func ends_of(w, id: String) -> Array:
	var out: Array = []
	var any_done := ""
	if is_row(w, id):
		if not bool(w.bands.rows[id].get("written", false)):
			return out
		for e in WBands.ENDS:
			if str(e.band) != id or str(e.goes) == "":
				continue
			var key := "%s:%s" % [id, str(e.end)]
			var how := str(HOW.get(key, ""))
			if how == "":
				continue
			out.append([str(e.end), how.replace("{who}", who_at(str(e.who))), str(e.note), ""])
			if w.flags.has("bandend_%s_%s" % [id, str(e.end)]):
				any_done = str(e.end)
		out.append(["broken", BREAK_HOW, BREAK_NOTE, ""])
		if any_done == "" and w.flags.has("bandslain_" + id):
			any_done = "broken"
	else:
		for e in OWN.get(id, {}).get("ends", []):
			var who := str(e[3]) if (e as Array).size() > 3 else ""
			out.append([str(e[0]), str(e[1]).replace("{who}", who_at(who)), str(e[2]), ""])
			if w.flags.has("bandend_%s_%s" % [id, str(e[0])]):
				any_done = str(e[0])
	for e in out:
		e[3] = "done" if str(e[0]) == any_done else ("shut" if any_done != "" else "open")
	return out


## The end a band came to, or "".
static func ended(w, id: String) -> String:
	for e in ends_of(w, id):
		if str(e[3]) == "done":
			return str(e[0])
	return ""


## Whether a band's turn has come (its own flag; for the Choir, any day Ivar went missing).
static func turned(w, id: String) -> bool:
	var t: Array = OWN.get(id, {}).get("turn", [])
	if t.is_empty():
		return false
	match id:
		"quiet_choir":   # (Ivar held at their ring, from the second dusk after they were met)
			return w.get("quiet_choir") != null and w.quiet_choir.taken()
		"rook_brothers":   # (met on an earlier day: the next meeting asks)
			return w.get("rook_brothers") != null and w.rook_brothers.met_day() >= 0 and w.rook_brothers.met_day() < int(w.day)
	return w.flags.has(str(t[0]))


## How a band with its own ways stands, in a line: the end it came to, else its turn, else what it is.
static func stands(w, id: String) -> String:
	var o: Dictionary = OWN.get(id, {})
	for e in ends_of(w, id):
		if str(e[3]) == "done":
			return str(e[2])
	if turned(w, id):
		return str(o.turn[1])
	return str(o.get("met", ""))
