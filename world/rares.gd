class_name WRares
extends RefCounted
## The far lands' rare places: one of a kind each, with a name, a short scene told when it is first come to,
## and one named find. Some are kept by a guard that rises when the fellowship comes near (the find is in the
## chest); at the others a small rite is done (lay something down, or come by day) and the find is given then.
## Laid last of all, after the keeps, by their own dice and with their own ids, so an older world gets them and
## keeps every place it had (see WWaste._plan_rares).

## id -> {land, kind, name, find, story, and either guard (the kinds that rise) and wake (said as they do), or
## rite: {item, n (what is laid down; none for a rite of the hour), day (only while the sun is up), prompt, want
## (said at the chest before), done (said when it is done)}}
const RARES := {
	"rare_longship": {"land": "frost", "kind": "longship", "name": "The Ice-Bound Longship", "find": "rare_sunstone",
		"story": "A longship held in a tongue of the glacier, oars out, as if it rowed into the ice and the ice closed over it. The crew are still at the oars. The helmsman's chest is lashed at the stern.",
		"guard": ["draugr", "draugr", "rime_bones"], "wake": "Rime falls from the oarsmen as they stand. The crew of the longship are awake."},
	"rare_lawrock": {"land": "frost", "kind": "lawrock", "name": "The Law-Rock", "find": "rare_lawstick",
		"story": "The Law-Rock of the old Thing-field. Every summer the whole law was spoken from it, by heart. The turf benches round it are empty. A hollow in its top is worn smooth by oath-rings.",
		"rite": {"item": "arm_ring", "n": 1, "prompt": "Lay a Silver Arm-Ring in the hollow of the Law-Rock",
			"want": "The law-speaker's chest is bound to the rock. An oath-ring was laid in the hollow when the law was spoken. The Frostmark's ruins still hold such rings.",
			"done": "The ring rings once against the stone, and the law-speaker's tally comes loose from under the rock. Someone kept the law here after all."}},
	"rare_mirror": {"land": "sun", "kind": "mirrortower", "name": "The Mirror Tower", "find": "rare_mirror",
		"story": "A tower of red stone with a great sunglass mirror on top, for talking across the Reach by day. It was here before the Hanging Town. The mirror is turned to the ground.",
		"rite": {"day": true, "prompt": "Turn the great mirror toward the Hanging Town",
			"want": "The watcher's box at the foot of the tower is shut fast. The mirror above it is turned to the ground.",
			"night": "The mirror throws nothing by night. Come back when the sun is up.",
			"done": "The mirror catches the sun and throws it across the Reach. Far off, a mirror-fire answers. The watcher's box falls open, and his own small mirror is in it."}},
	"rare_barge": {"land": "sun", "kind": "barge", "name": "The Stranded Barge", "find": "rare_barge_seal",
		"story": "A river barge high and dry on the sand, a day's walk from any water. The river went out from under it in one night. Its hold is still shut, and the sand sings round it.",
		"guard": ["dust_choir", "glass_husk", "canyon_strider"], "wake": "The sand round the barge stands up and begins to sing."},
	"rare_kingcairn": {"land": "steppe", "kind": "kingcairn", "name": "The Horse-King's Cairn", "find": "rare_torc",
		"story": "A cairn of white stones as high as a tent, ringed by horse skulls on stakes, all looking out. A horse-king lies under it with his gold, and his guard never lay down.",
		"guard": ["mound_guard", "mound_guard", "grass_stalker"], "wake": "The stones of the cairn shift. The king's guard climb out, two by two."},
	"rare_stoneherd": {"land": "steppe", "kind": "stoneherd", "name": "The Stone Herd", "find": "rare_herd_bell",
		"story": "Nine horses of grey stone stand in a ring, heads to the middle, round a mare with a bell at her neck. The riders say the first herd stood still here to wait for their people. Rags hang from every neck but hers.",
		"rite": {"item": "cloth", "n": 1, "prompt": "Tie a rag on the lead mare's neck (1 Cloth)",
			"want": "Rags hang from every stone neck but the mare's. The riders tie one for the ones who came home.",
			"done": "The rag lifts in a wind you cannot feel. The bell at the mare's neck comes loose into your hand."}},
	"rare_garden": {"land": "quiet", "kind": "glassgarden", "name": "The Glass Garden", "find": "rare_glass_rose",
		"story": "A garden where every flower is glass, in beds edged with stone. A sleeper's bench, and a gardener's lamp on a post, gone dry. A note is tied to the post: light it, and they will wake.",
		"rite": {"item": "oil", "n": 1, "prompt": "Fill and light the gardener's lamp (1 Lamp Oil)",
			"want": "The gardener's lamp is dry, and the glass flowers are dark.",
			"done": "The lamp takes. All through the garden the glass flowers light from inside, and one rose comes off its stem into your hand."}},
	"rare_command": {"land": "domes", "kind": "commanddome", "name": "The Command Dome", "find": "rare_last_order",
		"story": "The biggest dome on the coast, a mast on its top and guns at its door. Dren gave his orders from here. The order-safe is still bolted to the floor.",
		"guard": ["tunnel_unlit", "unlit_gun", "tunnel_unlit"], "wake": "Hatches in the floor bang open. The Unlit come up out of the dark, rifles first."},
	# The home lands' rare places (0.37): one in each land of the waste, the six stations of the Round, the pilgrims'
	# road the Order walked before the fires went out (see the wanderer, WWayfarer). Danger 1 to 3, met between the
	# third fire and the fourth. Each find, carried, is of small lasting use ("use", see WWaste.home_find_use);
	# "hint" is told at the nearest ruins of the waste, <rare> filled with the way there; "danger" is where it wants
	# to stand. "night" on a rite: only after dark.
	"rare_ash": {"land": "ash", "home": true, "danger": 1, "kind": "lampgrave", "name": "The Lamplighter's Grave", "find": "home_hook",
		"story": "An Order lamp-post bent double, and under it a long cairn of white ash-stones. A lamplighter of the Round fell here on her rounds, and they buried her where she fell. Her lamp-hook is wired to the post.",
		"hint": "Six marks scratched in a ring on a stone, and the first one blacked in with soot. An arrow under it: <rare>.",
		"rite": {"item": "herb", "n": 3, "prompt": "Lay ash-bloom on the lamplighter's cairn (3 Ash-bloom)",
			"want": "The hook is wired to the post with wire gone hard as stone. The pilgrims of the Round laid ash-bloom on her cairn as they passed.",
			"done": "The ash-bloom curls on the warm stones. The wire on the post lets go, and the lamplighter's hook drops into your hand."}},
	"rare_dunes": {"land": "dunes", "home": true, "danger": 2, "kind": "caravanserai", "name": "The Sunk Caravanserai", "find": "home_veil",
		"story": "The roof and gate of a caravan inn stand out of a dune; the rest of it is under the sand. Over the gate, the Round's sign: six marks in a ring. The innkeeper's strongbox is still in the gate-house.",
		"hint": "A pilgrim's water-mark on the wall: a cup, and six marks in a ring. Water and a bed at <rare>, it says, for those who walk the Round.",
		"guard": ["rust_stalker", "lurker", "saltbone"], "wake": "The sand in the gateway heaves. Whatever sleeps in the buried rooms comes up through it."},
	"rare_forest": {"land": "forest", "home": true, "danger": 2, "kind": "hollowoak", "name": "The Sleepers' Oak", "find": "home_linen",
		"story": "An oak too big for four people to reach round, dead and hollow, with a shelf cut inside for a candle. The spore-sick of the Round slept in its roots, and someone lit a candle for them every night.",
		"hint": "Moss scraped off a stone to show six marks in a ring. Under them: sleep at <rare>, and the spores will not follow you in.",
		"rite": {"night": true, "prompt": "Light the candle in the hollow of the oak",
			"want": "A candle-stub stands on the shelf in the hollow, unlit. The sleepers were given a light after dark.",
			"day": "The candle will not take by day. The sleepers kept their hours in the dark. Come back after nightfall.",
			"done": "The candle takes. For a moment the hollow is full of the breathing of people asleep, and then it is only you. A folded linen lies where the candle stood."}},
	"rare_salt": {"land": "salt", "home": true, "danger": 3, "kind": "saltchoir", "name": "The White Choir", "find": "home_glass",
		"story": "Forty salt-diggers stand in rows on the pan, crusted white to the crown, mouths open as if singing. The brine came up round them one night, and they did not move. Their overseer's box stands before them on a step of salt.",
		"hint": "Salt crusted over a pilgrim's mark, six in a ring. Someone has scratched beside it: they are still singing at <rare>. Do not listen.",
		"guard": ["saltbone", "saltrifle", "rime_bones"], "wake": "The crust on the front row cracks. The choir steps down off the pan."},
	"rare_marsh": {"land": "marsh", "home": true, "danger": 3, "kind": "causeway", "name": "The Causeway of Doors", "find": "home_pattens",
		"story": "A causeway of old doors laid end to end runs out over the tar to one door still standing in its frame, with nothing behind it. The Order salted that threshold every year, so that nothing would come through.",
		"hint": "A door nailed flat over the mud, and six marks in a ring cut in it. More doors go on toward <rare>, one after the other.",
		"rite": {"item": "salt", "n": 5, "prompt": "Salt the threshold of the standing door (5 Salt)",
			"want": "The threshold of the standing door is black with tar. The Order kept it white.",
			"done": "The salt hisses on the tar and goes white. Behind the door the tar settles and is still. On the latch hang the door-keeper's pattens, dry."}},
	"rare_basalt": {"land": "basalt", "home": true, "danger": 3, "kind": "glassforge", "name": "The Glass Forge", "find": "home_apron",
		"story": "An Order forge cut into the black stone, where they drew beacon-glass out of the heights' own heat. The forge is cold. The bellows still breathe on their own, very slowly.",
		"hint": "Six marks in a ring, burned into the black stone, the last of the Round. The smoke-stain on the rock points to <rare>.",
		"guard": ["idol", "wisp", "pyre_sack"], "wake": "The cold forge brightens from inside. Things climb out of the stone where the heat was."},
	# Wendel's Shed (0.45): the Lamp-Horse's ruin story on the salt flats (docs/bible/02-gameplay.md). Not a station
	# of the Round: planned by plan_shed, its strongbox gives up the ledger and the engine block at four fires
	"rare_shed": {"land": "salt", "shed": true, "danger": 3, "kind": "wendelshed", "name": "Wendel's Shed", "find": "book_ironhorse",
		"story": "A shed of salt blocks and ship's planks on the hard white flats, its door off. Inside stands a half-built iron horse: a frame, one wheel, and a heavy engine block bolted to a bench. Behind the shed is a cairn of salt blocks with a lamp on top, and the lamp is full."},
}
## Wendel's Shed: what its strongbox gives up once four fires burn (WHorse), and the word before that.
const SHED_FIRES := 4
const SHED_SHUT := "Wendel's strongbox is crusted shut with salt, hard as stone. The salt flats give nothing up until the fourth fire burns."

## The home lands, each with its rare place's ward: carried, the find keeps out its land's hardship as the ward does
## (the Lamplighter's Hook has none to keep out: every place first found teaches more with it, HOOK_XP).
const HOME_WARDS := {"home_veil": "dunes", "home_linen": "forest", "home_glass": "salt", "home_pattens": "marsh", "home_apron": "basalt"}
const HOOK_XP := 1.5

## The kinds of place each makes (one each), for WPlaces.RUIN_KINDS and the dressing below.
const KINDS := ["longship", "lawrock", "mirrortower", "barge", "kingcairn", "stoneherd", "glassgarden", "commanddome",
	"lampgrave", "caravanserai", "hollowoak", "saltchoir", "causeway", "glassforge", "wendelshed"]
## Where each one's chest stands, in its own frame; and where its rite is done.
const CHEST := {"longship": Vector3(5.2, 0, -6.0), "lawrock": Vector3(0.0, 0, 3.6), "mirrortower": Vector3(2.6, 0, 1.6),
	"barge": Vector3(3.4, 0, 2.0), "kingcairn": Vector3(0.0, 0, 5.4), "stoneherd": Vector3(0.0, 0, 9.4), "glassgarden": Vector3(0.0, 0, -3.4),
	"commanddome": Vector3(0.0, 0, 1.0),
	"lampgrave": Vector3(2.4, 0, 2.2), "caravanserai": Vector3(0.0, 0, 3.4), "hollowoak": Vector3(-2.6, 0, 2.4), "saltchoir": Vector3(0.0, 0, 6.2),
	"causeway": Vector3(1.6, 0, -9.4), "glassforge": Vector3(2.8, 0, 2.4), "wendelshed": Vector3(-1.6, 0, -1.2)}
const RITE_AT := {"lawrock": Vector3(0.0, 1.2, 2.4), "mirrortower": Vector3(1.4, 0.0, 1.4), "stoneherd": Vector3(0.0, 0.0, 0.0), "glassgarden": Vector3(1.6, 0.0, -1.0),
	"lampgrave": Vector3(0.0, 0.0, 1.6), "hollowoak": Vector3(0.0, 0.0, 1.9), "causeway": Vector3(0.0, 0.0, -7.6)}


static func of(id: String) -> Dictionary:
	return RARES.get(id, {})


static func in_land(land: String) -> Array:
	return RARES.keys().filter(func(k): return RARES[k].land == land)


## The home lands' rare places, in order.
static func home_ids() -> Array:
	return RARES.keys().filter(func(k): return RARES[k].get("home", false))


## The rare find in a rare place's chest (crate id), "" for any other chest or a place whose find is given at its rite.
static func chest_find(crate_id: String) -> String:
	if not crate_id.ends_with("_0"):
		return ""
	var rd: Dictionary = of(crate_id.trim_suffix("_0"))
	if rd.get("shed", false):
		return ""   # (Wendel's strongbox: WHorse.shed_finds, once four fires burn)
	return str(rd.find) if not rd.is_empty() and not rd.has("rite") else ""


# ------------------------------------------------------------------ where they stand

## Each far land's rare places, on its own ground: level and dry, clear of every place, lair, bowl, landmark and
## node, each by its own dice (its id's), first on the most even ground, then on rougher. A land with no room for
## one goes without it.
const PASSES := [[0.93, 1.2, 160.0], [0.9, 1.8, 130.0], [0.86, 2.6, 100.0]]
const REACH := 10.0   ## how far a rare place spreads from its middle

static func plan(w) -> void:
	for id in RARES:
		var rd: Dictionary = RARES[id]
		var il := {}
		for x in w.terrain.isles:
			if str(x.key) == str(rd.land):
				il = x
		if il.is_empty():
			continue
		var r := RandomNumberGenerator.new()
		r.seed = int(w.world_seed) + 5151 + hash(id)
		var at = null
		for ps in PASSES:
			for t in 900:
				var a := r.randf() * TAU
				var q: Vector2 = Vector2(il.c) + Vector2(cos(a), sin(a)) * sqrt(r.randf()) * float(il.r) * 0.78
				if _fits(w, q, str(rd.land), ps):
					at = q
					break
			if at != null:
				break
		if at == null:
			continue
		var v: Vector2 = at
		w.ruins.append({"id": id, "name": rd.name, "kind": rd.kind, "pos": Vector3(v.x, w.terrain.height_at(v.x, v.y), v.y), "guard_day": 0,
			"far": rd.land, "rare": true})
		WPlaces.ruin_at[id] = v


static func _fits(w, p: Vector2, land: String, ps: Array) -> bool:
	var here: Dictionary = w.terrain.isle_at(p.x, p.y, 1.0)
	if here.is_empty() or str(here.key) != land:
		return false
	var y0: float = w.terrain.height_at(p.x, p.y)
	if y0 < WIsles.SEA_Y + 2.0 or w.terrain.normal_at(p.x, p.y).y < float(ps[0]) or w.terrain.is_water(p.x, p.y, REACH + 4.0):
		return false
	for k in 12:
		var q := p + Vector2.from_angle(k * TAU / 8.0) * (REACH if k < 8 else REACH * 0.5)
		if absf(w.terrain.height_at(q.x, q.y) - y0) > float(ps[1]):
			return false
	if not w._clear_of_places(p, 160.0, float(ps[2])):
		return false
	if Vector2(il_c(w, land)).distance_to(p) < 40.0 or w.terrain.isle_heart(here).distance_to(p) < 70.0:
		return false   # the landing and the heart stay open
	if w.lairs.any(func(l): return Vector2(l.pos.x, l.pos.z).distance_to(p) < 120.0):
		return false
	if w.shrine_bowls.any(func(sb): return Vector2(sb.pos.x, sb.pos.z).distance_to(p) < 80.0):
		return false
	if w._landmark_spots.any(func(q): return (q as Vector2).distance_to(p) < 80.0):
		return false
	for nd in w.nodes:
		var np: Vector3 = nd.pos
		if absf(np.x - p.x) < REACH + 3.0 and absf(np.z - p.y) < REACH + 3.0:
			return false
	return true


static func il_c(w, land: String) -> Vector2:
	for x in w.terrain.isles:
		if str(x.key) == land:
			return x.c
	return Vector2.INF


# ------------------------------------------------------------------ the home lands' (the Round)

## Each home land's rare place, on level dry ground of that land alone, in danger 1 to 3, clear of every place,
## lair, landmark, wayside, road, pool, node and whatever the fellowship had built. Laid last of all (after the near isles' dwellings), by their own
## dice and ids, so an older world gets them and keeps every place it had. The tries, in turn: [past the near
## waste's cover only, no more than its own danger, least upright ground, most rise across it].
const HOME_PASSES := [[true, true, 0.93, 1.6], [false, true, 0.93, 1.6], [true, false, 0.9, 2.4], [false, false, 0.88, 2.8],
	[false, false, 0.84, 3.6], [false, false, 0.78, 5.0]]
const HOME_INNER := 1010.0   ## the near waste's cover, scrub and trees reach to 950
const HOME_R := 11.0

static func plan_home(w) -> void:
	var edge: float = WTerrain.N * WTerrain.CELL * 0.5 - 80.0
	for id in home_ids():
		var rd: Dictionary = RARES[id]
		var r := RandomNumberGenerator.new()
		r.seed = int(w.world_seed) + 5353 + hash(id)
		var at = null
		for ps in HOME_PASSES:
			for t in 1200:
				var q := Vector2(r.randf_range(-edge, edge), r.randf_range(-edge, edge))
				if ps[0] and maxf(absf(q.x), absf(q.y)) < HOME_INNER * WPlaces.K:
					continue
				if _home_fits(w, q, str(rd.land), int(rd.danger) if ps[1] else 3, float(ps[2]), float(ps[3])):
					at = q
					break
			if at != null:
				break
		if at == null:
			continue
		var v: Vector2 = at
		w.ruins.append({"id": id, "name": rd.name, "kind": rd.kind, "pos": Vector3(v.x, w.terrain.height_at(v.x, v.y), v.y), "guard_day": 0,
			"land": rd.land, "rare": true, "home": true})
		WPlaces.ruin_at[id] = v
	plan_shed(w)


## Wendel's Shed, on the salt flats by its own dice, where a home rare place would fit (after them, so older
## worlds keep theirs). A world with no room on the salt goes without it.
static func plan_shed(w) -> void:
	var edge: float = WTerrain.N * WTerrain.CELL * 0.5 - 80.0
	for id in RARES:
		var rd: Dictionary = RARES[id]
		if not rd.get("shed", false):
			continue
		var r := RandomNumberGenerator.new()
		r.seed = int(w.world_seed) + 5353 + hash(id)
		var at = null
		for ps in HOME_PASSES:
			for t in 1200:
				var q := Vector2(r.randf_range(-edge, edge), r.randf_range(-edge, edge))
				if ps[0] and maxf(absf(q.x), absf(q.y)) < HOME_INNER * WPlaces.K:
					continue
				if _home_fits(w, q, str(rd.land), int(rd.danger) if ps[1] else 3, float(ps[2]), float(ps[3])):
					at = q
					break
			if at != null:
				break
		if at == null:
			continue
		var v: Vector2 = at
		w.ruins.append({"id": id, "name": rd.name, "kind": rd.kind, "pos": Vector3(v.x, w.terrain.height_at(v.x, v.y), v.y), "guard_day": 0,
			"land": rd.land, "rare": true})
		WPlaces.ruin_at[id] = v


static func _home_fits(w, p: Vector2, land: String, most: int, upright: float, rise: float) -> bool:
	var p3 := Vector3(p.x, 0, p.y)
	if w.terrain.biome_name(p.x, p.y) != land or w.land_at(p3) != land:
		return false
	var t: int = w.tier_at(p3)
	if t > most or t > 3:
		return false
	if not w.terrain.isle_at(p.x, p.y, 1.3).is_empty() or w.terrain.is_water(p.x, p.y, HOME_R + 6.0):
		return false
	var y0: float = w.terrain.height_at(p.x, p.y)
	if y0 < WIsles.SEA_Y + 2.0 or w.terrain.normal_at(p.x, p.y).y < upright or w.terrain.road_at(p.x, p.y) > 0.01:
		return false
	for k in 16:
		var q := p + Vector2.from_angle(k * TAU / 8.0) * (HOME_R if k < 8 else HOME_R * 0.5)
		if w.terrain.biome_name(q.x, q.y) != land or absf(w.terrain.height_at(q.x, q.y) - y0) > rise or w.terrain.road_at(q.x, q.y) > 0.01:
			return false
	if not w._clear_of_places(p, 200.0, 110.0):
		return false
	if w.lairs.any(func(l): return Vector2(l.pos.x, l.pos.z).distance_to(p) < 140.0):
		return false
	if w.shrine_bowls.any(func(sb): return Vector2(sb.pos.x, sb.pos.z).distance_to(p) < 80.0):
		return false
	if w._landmark_spots.any(func(q): return (q as Vector2).distance_to(p) < 90.0):
		return false
	if (w.get_meta("barn_spots", []) as Array).any(func(q): return (q as Vector2).distance_to(p) < 60.0):
		return false
	if w.waysides.any(func(wd): return Vector2(wd.pos.x, wd.pos.z).distance_to(p) < 45.0):
		return false
	if w._built_at.any(func(b): return (b as Vector2).distance_to(p) < 50.0):
		return false   # an older world's fellowship built here: the station keeps clear of their walls
	for tp in w._tar_at:
		var o: Vector3 = (tp as Transform3D).origin
		if absf(o.x - p.x) < 30.0 and absf(o.z - p.y) < 30.0:
			return false
	for k in WPlaces.ruin_at:
		if (WPlaces.ruin_at[k] as Vector2).distance_to(p) < 80.0:
			return false   # the pier, the wrecks and the like: no ruin of the waste's list, but a place all the same
	for nd in w.nodes:
		var np: Vector3 = nd.pos
		if absf(np.x - p.x) < HOME_R + 3.0 and absf(np.z - p.y) < HOME_R + 3.0:
			return false
	return true


## A home rare place's word at the ruins of the waste nearest it (two each, of the plain kinds): its "hint", with
## the way there filled in. "" for any other ruin.
const HINT_RUINS := 2
const HINT_REACH := 700.0

static func home_hint(w, r: Dictionary) -> String:
	if not _hint_kind(r):
		return ""
	var here := Vector2(r.pos.x, r.pos.z)
	for o in w.ruins:
		if not o.get("home", false):
			continue
		var there := Vector2(o.pos.x, o.pos.z)
		var d := here.distance_to(there)
		if d > HINT_REACH:
			continue
		# Is this ruin among the nearest few of the plain ruins to it?
		var nearer := 0
		for x in w.ruins:
			if x.id != r.id and _hint_kind(x) and Vector2(x.pos.x, x.pos.z).distance_to(there) < d:
				nearer += 1
				if nearer >= HINT_RUINS:
					break
		if nearer < HINT_RUINS:
			return str(RARES[o.id].hint).replace("<rare>", "%s, to the %s" % [str(o.name), WPlaces.dir_word(here, there)])
	return ""


static func _hint_kind(r: Dictionary) -> bool:
	return not r.has("far") and not r.has("isle") and not r.has("rare") and r.kind != "keep" and not WPlaces.NAMED_RUINS.has(r.id) \
		and WPlaces.RUIN_KINDS.has(r.kind) and r.kind in ["wreck", "shrine", "tower", "camp", "vault", "stones"]


# ------------------------------------------------------------------ how they look

static func dress(w, kind: String, n: Node3D, rr: RandomNumberGenerator) -> void:
	match kind:
		"longship":
			_longship(w, n, rr)
		"lawrock":
			_lawrock(w, n, rr)
		"mirrortower":
			_mirror_tower(w, n, rr)
		"barge":
			_barge(w, n, rr)
		"kingcairn":
			_king_cairn(w, n, rr)
		"stoneherd":
			_stone_herd(w, n, rr)
		"glassgarden":
			_glass_garden(w, n, rr)
		"commanddome":
			_command_dome(w, n, rr)
		"lampgrave":
			_lamp_grave(w, n, rr)
		"caravanserai":
			_caravanserai(w, n, rr)
		"hollowoak":
			_hollow_oak(w, n, rr)
		"saltchoir":
			_salt_choir(w, n, rr)
		"causeway":
			_causeway(w, n, rr)
		"glassforge":
			_glass_forge(w, n, rr)
		"wendelshed":
			_wendel_shed(w, n, rr)


static func _g(w, n: Node3D, off: Vector3) -> Vector3:
	return WDress.ground(w, n, off)


## A longship frozen into a long ridge of ice, its prow up, shields along its sides, oars out into the ice.
static func _longship(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var ice := WDress.rime(w)
	var wood: Material = w._m.darkwood
	var base := _g(w, n, Vector3.ZERO)
	# The ice it rowed into: a long low ridge, and blocks heaped about the bow
	for k in 5:
		var at := base + Vector3(rr.randf_range(-1.0, 1.0), 0.2, -9.0 + k * 4.5)
		var blk := WDress._block(w, n, at, Vector3(rr.randf_range(5.5, 7.0), rr.randf_range(1.4, 2.2), 4.6), ice, true, Vector3(0, rr.randf_range(-0.2, 0.2), rr.randf_range(-0.08, 0.08)))
		blk.visibility_range_end = 400.0
	# The hull: a keel, two sides leaning out, and the prow and stern curling up
	WDress._block(w, n, base + Vector3(0, 1.6, 0), Vector3(0.4, 0.4, 15.0), wood, true)
	for side in [-1.0, 1.0]:
		WDress._block(w, n, base + Vector3(side * 1.25, 2.3, 0), Vector3(0.18, 1.3, 13.0), w._m.wood, true, Vector3(0, 0, side * 0.35))
		for k in 6:
			var z := -5.0 + k * 2.0
			var sh: MeshInstance3D = w.cyl(Vector3.ZERO, 0.42, 0.08, [w._m.rust, w._m.cloth, w._m.wood][k % 3], false, -1.0, 10)
			WDress._own(n, sh)
			sh.position = base + Vector3(side * 1.55, 2.55, z)
			sh.rotation.z = PI * 0.5 + side * 0.35
			var oar := WDress._block(w, n, base + Vector3(side * 3.0, 1.8, z + 0.5), Vector3(3.4, 0.08, 0.12), w._m.wood, false, Vector3(0, 0, side * 0.3))
			oar.rotation.y = side * 0.15
	for end in [-1.0, 1.0]:
		for k in 6:
			var lift := k * 0.55
			WDress._block(w, n, base + Vector3(0, 2.0 + lift, end * (7.4 + k * 0.32 - k * k * 0.03)), Vector3(0.36, 0.6, 0.5), wood, k < 2, Vector3(end * -0.25 * k, 0, 0))
	# The dragon's head on the prow, rimed over
	WDress._block(w, n, base + Vector3(0, 5.3, 8.8), Vector3(0.5, 0.6, 1.0), ice, false)
	# The mast stump and its fallen sail, frozen into the ice
	var mast: MeshInstance3D = w.cyl(Vector3.ZERO, 0.22, 4.0, wood, true, 0.16, 8)
	WDress._own(n, mast)
	mast.position = base + Vector3(0, 3.6, 0.5)
	WDress._block(w, n, base + Vector3(1.8, 2.1, 1.2), Vector3(3.6, 0.05, 2.6), w._m.cloth, false, Vector3(0.2, 0.3, 0.5))
	# The crew at their oars: bones in the ice
	for k in 4:
		WDress.kp(n, "grave", "character-skeleton", base + Vector3(-0.5 + (k % 2), 2.2, -4.0 + k * 2.4), rr.randf() * TAU, 1.6)
	WDress.steam(n, base + Vector3(0, 0.5, -10.0), 0.5, 4)


## A great grey rock with a flat top on the Thing-field, a ring of turf benches before it, a pole with rags.
static func _lawrock(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := _g(w, n, Vector3.ZERO)
	var rock: MeshInstance3D = w.cyl(Vector3.ZERO, 2.6, 2.4, w._m.darkstone, true, 2.0, 9)
	WDress._own(n, rock)
	rock.position = base + Vector3(0, 1.0, 0)
	var hollow: MeshInstance3D = w.cyl(Vector3.ZERO, 0.4, 0.06, w._m.cold, false, -1.0, 10)
	WDress._own(n, hollow)
	hollow.position = base + Vector3(0, 2.23, 0)
	# The benches, in a half ring facing the rock
	for k in 7:
		var a := PI * 0.2 + PI * 0.6 * k / 6.0
		var at := Vector3(cos(a), 0, sin(a)) * 8.0
		var b := WDress._block(w, n, _g(w, n, at) + Vector3(0, 0.25, 0), Vector3(2.6, 0.6, 0.9), WDress.turf(w), true)
		b.rotation.y = -a + PI * 0.5
	# A pole with a raven carved on it, and the rags of those who came to be heard
	var pole: MeshInstance3D = w.cyl(Vector3.ZERO, 0.1, 4.2, w._m.darkwood, false, 0.08, 6)
	WDress._own(n, pole)
	pole.position = _g(w, n, Vector3(-3.4, 0, -1.2)) + Vector3(0, 2.0, 0)
	n.add_child(WDress.raven(w._m.cold, _g(w, n, Vector3(-3.4, 0, -1.2)) + Vector3(0, 4.15, 0), rr.randf() * TAU))
	for k in 3:
		WDress._block(w, n, _g(w, n, Vector3(-3.25, 0, -1.2)) + Vector3(0, 3.2 - k * 0.5, 0.05), Vector3(0.04, 0.4, 0.3), WDress.ribbon(w, k), false)


## A red stone tower, square, with a great round mirror of sunglass on top tilted to the ground; a box at its foot.
static func _mirror_tower(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var stone := WDress.sandstone(w)
	var base := _g(w, n, Vector3.ZERO)
	WDress._block(w, n, base + Vector3(0, 3.6, 0), Vector3(2.6, 8.0, 2.6), stone, true)
	WDress._block(w, n, base + Vector3(0, 7.7, 0), Vector3(3.2, 0.3, 3.2), WDress.sandstone_dark(w), false)
	var ring: MeshInstance3D = w.cyl(Vector3.ZERO, 1.6, 0.18, WDress.bronze(w), false, -1.0, 16)
	WDress._own(n, ring)
	ring.position = base + Vector3(0, 9.0, 0)
	ring.rotation.x = 1.2   # turned down at the ground
	var glass: MeshInstance3D = w.cyl(Vector3.ZERO, 1.45, 0.1, WDress.sunglass(), false, -1.0, 16)
	WDress._own(n, glass)
	glass.position = ring.position + Vector3(0, 0.02, 0)
	glass.rotation.x = 1.2
	# The crank that turns it, at the tower's foot, and a watcher's shade
	WDress._block(w, n, base + Vector3(1.4, 0.6, 1.4), Vector3(0.3, 1.2, 0.3), w._m.wood, true)
	WDress._block(w, n, base + Vector3(1.4, 1.2, 1.7), Vector3(0.1, 0.1, 0.8), w._m.iron, false)
	for k in 4:
		var a := TAU * k / 4.0 + 0.6
		WDress._drift(w, n, _g(w, n, Vector3(cos(a), 0, sin(a)) * 6.0), rr.randf_range(1.6, 2.6), rr.randf() * TAU)


## A long flat river barge sitting on the sand, a deckhouse aft, its steering pole fallen, sand drifted to its rails.
static func _barge(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var wood: Material = w._m.wood
	var base := _g(w, n, Vector3.ZERO)
	WDress._block(w, n, base + Vector3(0, 0.6, 0), Vector3(4.0, 1.2, 13.0), wood, true, Vector3(0, 0, 0.06))
	WDress._block(w, n, base + Vector3(0, 1.25, 0), Vector3(4.2, 0.12, 13.2), w._m.darkwood, false, Vector3(0, 0, 0.06))
	for end in [-1.0, 1.0]:
		WDress._block(w, n, base + Vector3(0, 1.0, end * 7.0), Vector3(3.6, 0.9, 1.4), wood, true, Vector3(end * 0.35, 0, 0.06))
	WDress._block(w, n, base + Vector3(0, 2.4, -3.8), Vector3(3.0, 2.2, 3.0), w._m.darkwood, true, Vector3(0, 0, 0.06))
	WDress._block(w, n, base + Vector3(0, 3.6, -3.8), Vector3(3.4, 0.15, 3.4), w._m.cloth, false, Vector3(0, 0, 0.06))
	var pole := WDress._block(w, n, base + Vector3(2.4, 0.3, 1.5), Vector3(0.12, 0.12, 7.0), w._m.darkwood, false)
	pole.rotation.y = 0.3
	# The fish painted on its bow, faded
	WDress._block(w, n, base + Vector3(0, 1.0, 7.75), Vector3(1.2, 0.5, 0.05), WDress.sandstone_dark(w), false)
	for k in 6:
		var side := -1.0 if k % 2 == 0 else 1.0
		WDress._drift(w, n, _g(w, n, Vector3(side * 2.6, 0, -6.0 + k * 2.4)), rr.randf_range(1.4, 2.4), rr.randf_range(-0.3, 0.3))
	for k in 3:
		WDress.kp(n, "pirate", "barrel", _g(w, n, Vector3(rr.randf_range(-1.2, 1.2), 0, 1.0 + k * 1.4)) + Vector3(0, 1.3, 0), rr.randf() * TAU, 1.0)


## A tall cairn of pale stones, horse skulls on stakes all round it looking out, standing stones beyond.
static func _king_cairn(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := _g(w, n, Vector3.ZERO)
	var pale: StandardMaterial3D = w.mat(Color(0.8, 0.78, 0.72), 0.95, 0.35, 0.4)
	for k in 14:
		var lay := int(k / 5.0)
		var a := rr.randf() * TAU
		var rad := (2.6 - lay * 0.9) * rr.randf_range(0.4, 1.0)
		var st: MeshInstance3D = w.sphere(Vector3.ZERO, 1.25 - lay * 0.25, pale, k < 5, 0.7)
		WDress._own(n, st)
		st.position = base + Vector3(cos(a) * rad, 0.5 + lay * 1.1, sin(a) * rad)
	for k in 12:
		var a := TAU * k / 12.0
		WDress.skull_stake(w, n, _g(w, n, Vector3(cos(a), 0, sin(a)) * 4.4), -a + PI * 0.5, 2.2)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var at := _g(w, n, Vector3(cos(a), 0, sin(a)) * 8.5)
		WDress._block(w, n, at + Vector3(0, 1.2, 0), Vector3(0.9, 3.0, 0.6), w._m.stone, true, Vector3(0, -a, rr.randf_range(-0.08, 0.08)))
	WDress.kp(n, "grave", "candle", _g(w, n, Vector3(0.6, 0, 4.8)), 0.0, 1.6)


## Nine horses of grey stone in a ring, heads to the middle, round the lead mare; rags on their necks.
static func _stone_herd(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	n.add_child(body)
	var grey: Material = w._m.stone
	for k in 10:
		var lead := k == 9
		var a := TAU * k / 9.0
		var at := Vector3.ZERO if lead else Vector3(cos(a), 0, sin(a)) * 6.5
		var g := _g(w, n, at)
		var horse := Node3D.new()
		n.add_child(horse)
		horse.position = g
		horse.rotation.y = 0.0 if lead else atan2(-at.x, -at.z)   # facing in, to the mare
		var s := 1.15 if lead else rr.randf_range(0.9, 1.05)
		_stone_horse(w, horse, grey, s)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.8, 1.8, 2.2) * s
		cs.shape = bs
		cs.position = g + Vector3(0, 0.9 * s, 0)
		cs.rotation.y = horse.rotation.y
		body.add_child(cs)
		if not lead:
			WDress._block(w, horse, Vector3(0, 1.5 * s, 0.75 * s), Vector3(0.5, 0.3, 0.06), WDress.ribbon(w, k), false)
		else:
			var bell: MeshInstance3D = w.cyl(Vector3.ZERO, 0.08, 0.18, WDress.bronze(w), false, 0.12, 8)
			WDress._own(horse, bell)
			bell.position = Vector3(0, 1.25 * s, 0.95 * s)


static func _stone_horse(w, h: Node3D, m: Material, s: float) -> void:
	WDress._block(w, h, Vector3(0, 1.15, 0) * s, Vector3(0.62, 0.7, 1.6) * s, m, false)
	WDress._block(w, h, Vector3(0, 1.65, 0.85) * s, Vector3(0.32, 0.8, 0.4) * s, m, false, Vector3(0.5, 0, 0))
	WDress._block(w, h, Vector3(0, 2.0, 1.2) * s, Vector3(0.28, 0.3, 0.62) * s, m, false, Vector3(0.3, 0, 0))
	for x in [-0.2, 0.2]:
		for z in [-0.6, 0.6]:
			WDress._block(w, h, Vector3(x, 0.42, z) * s, Vector3(0.16, 0.84, 0.16) * s, m, false)


## Beds of glass flowers edged with stone, a dry stone basin in the middle, a bench, and the gardener's lamp.
static var bloom_m: StandardMaterial3D   ## the glass flowers' own glass: it lights when the gardener's lamp does

static func _glass_garden(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var glass := WDress.glass(w)
	if bloom_m == null:
		bloom_m = glass.duplicate() as StandardMaterial3D
	var bloom := bloom_m
	var base := _g(w, n, Vector3.ZERO)
	var basin: MeshInstance3D = w.cyl(Vector3.ZERO, 1.6, 0.6, w._m.stone, true, 1.8, 12)
	WDress._own(n, basin)
	basin.position = base + Vector3(0, 0.25, 0)
	for bed in 4:
		var a := TAU * bed / 4.0 + PI * 0.25
		var c := Vector3(cos(a), 0, sin(a)) * 5.0
		var edge := WDress._block(w, n, _g(w, n, c) + Vector3(0, 0.12, 0), Vector3(3.2, 0.25, 1.8), w._m.darkstone, false)
		edge.rotation.y = -a
		for k in 7:
			var off := c + Vector3(rr.randf_range(-1.2, 1.2), 0, rr.randf_range(-0.6, 0.6)).rotated(Vector3.UP, -a)
			var h := rr.randf_range(0.5, 1.2)
			var stem: MeshInstance3D = w.cyl(Vector3.ZERO, 0.025, h, glass, false, -1.0, 5)
			WDress._own(n, stem)
			stem.position = _g(w, n, off) + Vector3(0, h * 0.5 + 0.2, 0)
			var head: MeshInstance3D = w.sphere(Vector3.ZERO, rr.randf_range(0.12, 0.2), bloom, false, 0.6)
			WDress._own(n, head)
			head.position = stem.position + Vector3(0, h * 0.5, 0)
	WDress.kp(n, "grave", "bench-damaged", _g(w, n, Vector3(-2.2, 0, -2.4)), PI, 2.0, true)
	var post: MeshInstance3D = w.cyl(Vector3.ZERO, 0.07, 2.2, w._m.iron, false, -1.0, 6)
	WDress._own(n, post)
	post.position = _g(w, n, Vector3(1.6, 0, -1.0)) + Vector3(0, 1.1, 0)
	WDress.kp(n, "grave", "lantern-candle", _g(w, n, Vector3(1.6, 0, -1.0)) + Vector3(0, 2.2, 0), 0.0, 1.4)


## The biggest dome on the coast: a mast on its top, a door with sandbags, two guns before it.
static func _command_dome(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var con := WDress.concrete(w)
	var base := _g(w, n, Vector3.ZERO)
	var shell: MeshInstance3D = w.sphere(Vector3.ZERO, 7.0, con, false, 0.55)
	WDress._own(n, shell)
	shell.position = base + Vector3(0, -0.4, -6.0)
	var hold := WDress._slab(w, n, base + Vector3(0, 1.6, -6.0), Vector3(9.0, 3.2, 9.0), con, true)
	hold.visible = false
	var mast: MeshInstance3D = w.cyl(Vector3.ZERO, 0.12, 6.0, w._m.iron, false, 0.05, 6)
	WDress._own(n, mast)
	mast.position = base + Vector3(0, 6.5, -6.0)
	WDress._block(w, n, base + Vector3(0, 8.0, -6.0), Vector3(2.4, 0.08, 0.08), w._m.iron, false)
	# The door, open, and the yard before it, where the order-safe was dragged out
	WDress._block(w, n, base + Vector3(0, 1.3, -1.6), Vector3(2.4, 2.6, 0.3), w._m.cold, false)
	WDress._block(w, n, base + Vector3(1.8, 1.3, -1.4), Vector3(1.2, 2.6, 0.15), w._m.rust, false, Vector3(0, 0.8, 0))
	WDress._sandbags(w, n, Vector3(0, 0, 0.6), 4.2, 0.3, PI - 0.3, rr)
	for side in [-1.0, 1.0]:
		WDress.gun(w, n, _g(w, n, Vector3(side * 5.6, 0, 2.4)), PI + side * 0.3)
	WDress.scatter(w, n, "dunes", rr, 3, 9.0, 13.0)


## An Order lamp-post bent double over a long cairn of pale ash-stones; a few lesser stones of others who fell.
static func _lamp_grave(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := _g(w, n, Vector3.ZERO)
	var pale: StandardMaterial3D = w.mat(Color(0.78, 0.76, 0.72), 0.95, 0.3, 0.4)
	for k in 11:
		var st: MeshInstance3D = w.sphere(Vector3.ZERO, rr.randf_range(0.35, 0.6), pale, k < 4, 0.6)
		WDress._own(n, st)
		st.position = _g(w, n, Vector3(rr.randf_range(-0.7, 0.7), 0, -1.4 + k * 0.3)) + Vector3(0, 0.25 + (0.25 if k % 3 == 1 else 0.0), 0)
	# The post, bent over the head of the cairn, its lamp hanging low
	var post: MeshInstance3D = w.cyl(Vector3.ZERO, 0.09, 3.2, w._m.iron, true, 0.07, 6)
	WDress._own(n, post)
	post.position = _g(w, n, Vector3(0, 0, 2.2)) + Vector3(0, 1.6, 0)
	WDress._block(w, n, _g(w, n, Vector3(0, 0, 1.5)) + Vector3(0, 3.0, 0), Vector3(0.12, 0.12, 1.5), w._m.iron, false, Vector3(0.5, 0, 0))
	WDress.kp(n, "grave", "lantern-candle", _g(w, n, Vector3(0, 0, 0.9)) + Vector3(0, 2.1, 0), 0.0, 1.3)
	for k in 3:
		WDress.kp(n, "grave", ["gravestone-round", "gravestone-broken", "gravestone-cross"][k], _g(w, n, Vector3(-4.0 + k * 4.0, 0, -4.5)), rr.randf_range(-0.3, 0.3), 1.4, true)
	WDress.scatter(w, n, "ash", rr, 4, 6.0, 10.0)


## The roof and gate of a caravan inn standing out of a dune; a gate-house, the Round's ring over the gate.
static func _caravanserai(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var stone := WDress.sandstone(w)
	var base := _g(w, n, Vector3.ZERO)
	for side in [-1.0, 1.0]:
		WDress._block(w, n, base + Vector3(side * 2.4, 1.6, 4.4), Vector3(1.2, 3.4, 1.2), stone, true)
	WDress._block(w, n, base + Vector3(0, 3.5, 4.4), Vector3(6.0, 0.6, 1.4), WDress.sandstone_dark(w), true)
	var ring: MeshInstance3D = w.cyl(Vector3.ZERO, 0.7, 0.08, WDress.bronze(w), false, -1.0, 12)
	WDress._own(n, ring)
	ring.position = base + Vector3(0, 4.4, 4.9)
	ring.rotation.x = PI * 0.5
	# The roof, half under the sand, and the gate-house beside the gate
	WDress._block(w, n, base + Vector3(0, 0.9, -2.5), Vector3(10.0, 0.4, 8.0), w._m.darkwood, true, Vector3(0.12, 0, 0.04))
	WDress._block(w, n, base + Vector3(3.6, 1.1, 2.8), Vector3(2.6, 2.2, 2.4), stone, true)
	WDress._block(w, n, base + Vector3(3.6, 2.3, 2.8), Vector3(2.9, 0.2, 2.7), w._m.cloth, false)
	for k in 7:
		var a := rr.randf() * TAU
		WDress._drift(w, n, _g(w, n, Vector3(cos(a), 0, sin(a)) * rr.randf_range(4.0, 8.0)), rr.randf_range(1.6, 2.8), rr.randf() * TAU)
	for k in 2:
		WDress.kp(n, "pirate", "barrel", _g(w, n, Vector3(-2.0 + k * 1.1, 0, 3.0)), rr.randf() * TAU, 1.0)


## A great dead oak, hollow, a candle shelf cut inside it; roots like walls, a few bedrolls rotted in them.
static func _hollow_oak(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var bark: Material = w._m.darkwood
	var base := _g(w, n, Vector3.ZERO)
	# The trunk: a ring of thick staves round a hollow, open on one side
	for k in 9:
		var a := TAU * k / 10.0 + PI * 0.6
		var st: MeshInstance3D = w.cyl(Vector3.ZERO, 0.55, rr.randf_range(6.0, 8.0), bark, true, 0.4, 7)
		WDress._own(n, st)
		st.position = base + Vector3(cos(a) * 1.7, 3.2, sin(a) * 1.7)
		st.rotation = Vector3(rr.randf_range(-0.06, 0.06), 0, rr.randf_range(-0.06, 0.06))
	# Great limbs, dead, and roots across the ground
	for k in 4:
		var a := TAU * k / 4.0 + rr.randf_range(-0.3, 0.3)
		var limb := WDress._block(w, n, base + Vector3(cos(a) * 3.2, 7.2, sin(a) * 3.2), Vector3(0.5, 0.5, 4.8), bark, false, Vector3(0.5, -a + PI * 0.5, 0))
		limb.rotation.y = -a + PI * 0.5
		var root := WDress._block(w, n, _g(w, n, Vector3(cos(a + 0.4), 0, sin(a + 0.4)) * 3.4) + Vector3(0, 0.2, 0), Vector3(0.6, 0.5, 3.4), bark, true)
		root.rotation.y = -(a + 0.4) + PI * 0.5
	# The candle shelf in the hollow, and the sleepers' bedrolls between the roots
	WDress._block(w, n, base + Vector3(0, 1.1, 1.0), Vector3(0.8, 0.08, 0.4), w._m.wood, false)
	WDress.kp(n, "grave", "candle", base + Vector3(0, 1.15, 1.0), 0.0, 1.2)
	for k in 3:
		WDress._block(w, n, _g(w, n, Vector3(-3.6 + k * 1.2, 0, 3.6)) + Vector3(0, 0.08, 0), Vector3(0.8, 0.14, 1.9), w._m.cloth, false, Vector3(0, rr.randf_range(-0.3, 0.3), 0))
	WDress.scatter(w, n, "forest", rr, 4, 7.0, 11.0)


## Rows of salt-crusted figures on the pan, mouths open, facing a step of salt with the overseer's box on it.
static func _salt_choir(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var crust: Material = w._m.salt
	var base := _g(w, n, Vector3.ZERO)
	for row in 4:
		for k in 7:
			var at := _g(w, n, Vector3(-4.5 + k * 1.5 + (0.75 if row % 2 == 1 else 0.0), 0, -4.5 + row * 1.7))
			var h := rr.randf_range(1.5, 1.85)
			var body: MeshInstance3D = w.cyl(Vector3.ZERO, 0.28, h, crust, row == 0, 0.22, 7)
			WDress._own(n, body)
			body.position = at + Vector3(0, h * 0.5, 0)
			var head: MeshInstance3D = w.sphere(Vector3.ZERO, 0.2, crust, false, 1.0)
			WDress._own(n, head)
			head.position = at + Vector3(0, h + 0.15, 0)
	WDress._block(w, n, _g(w, n, Vector3(0, 0, 5.8)) + Vector3(0, 0.3, 0), Vector3(3.0, 0.6, 1.6), crust, true)
	WDress._block(w, n, _g(w, n, Vector3(0, 0, 5.8)) + Vector3(0, 0.75, -0.4), Vector3(1.2, 0.3, 0.1), w._m.darkwood, false)
	for k in 5:
		var a := rr.randf() * TAU
		WDress._block(w, n, _g(w, n, Vector3(cos(a), 0, sin(a)) * rr.randf_range(7.0, 10.0)) + Vector3(0, 0.1, 0), Vector3(rr.randf_range(1.0, 2.0), 0.2, rr.randf_range(1.0, 2.0)), crust, false, Vector3(0, rr.randf() * TAU, 0))


## Old doors laid end to end over the tar, out to one door standing in its frame with nothing behind it.
static func _causeway(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var base := _g(w, n, Vector3.ZERO)
	for k in 8:
		var z := 6.0 - k * 1.8
		var at := _g(w, n, Vector3(rr.randf_range(-0.2, 0.2), 0, z)) + Vector3(0, 0.12, 0)
		WDress._block(w, n, at, Vector3(1.0, 0.1, 1.9), [w._m.wood, w._m.darkwood][k % 2], true, Vector3(rr.randf_range(-0.04, 0.04), rr.randf_range(-0.12, 0.12), rr.randf_range(-0.05, 0.05)))
	# The door that stands, in its frame, facing back along the causeway
	var dz := -8.4
	var foot := _g(w, n, Vector3(0, 0, dz))
	for side in [-1.0, 1.0]:
		WDress._block(w, n, foot + Vector3(side * 0.75, 1.3, 0), Vector3(0.2, 2.6, 0.2), w._m.darkwood, true)
	WDress._block(w, n, foot + Vector3(0, 2.65, 0), Vector3(1.7, 0.2, 0.25), w._m.darkwood, false)
	WDress._block(w, n, foot + Vector3(0.1, 1.2, 0), Vector3(1.25, 2.3, 0.08), w._m.wood, false, Vector3(0, 0.25, 0))
	WDress._block(w, n, foot + Vector3(0, 0.05, 0.6), Vector3(1.4, 0.1, 0.5), w._m.darkstone, false)
	# Posts with the Order's lanterns, gone out, along the way
	for k in 3:
		var at := _g(w, n, Vector3(1.4, 0, 4.0 - k * 4.5))
		var pole: MeshInstance3D = w.cyl(Vector3.ZERO, 0.08, 2.4, w._m.darkwood, false, 0.06, 6)
		WDress._own(n, pole)
		pole.position = at + Vector3(0, 1.2, 0)
		WDress.kp(n, "grave", "lantern-glass", at + Vector3(0, 2.4, 0), 0.0, 1.1)
	WDress.scatter(w, n, "marsh", rr, 3, 6.0, 10.0)


## A forge cut into a face of black stone: a hearth, an anvil, the great bellows, glass in drips on the floor.
static func _glass_forge(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var rock: Material = w._m.darkstone
	var base := _g(w, n, Vector3.ZERO)
	WDress._block(w, n, base + Vector3(0, 2.2, -4.0), Vector3(9.0, 5.0, 2.4), rock, true)
	for side in [-1.0, 1.0]:
		WDress._block(w, n, base + Vector3(side * 4.2, 1.6, -1.6), Vector3(1.2, 3.6, 3.4), rock, true)
	# The hearth in the face, the chimney cut up through the stone, the anvil and the bellows before it
	WDress._block(w, n, base + Vector3(0, 0.6, -2.6), Vector3(2.6, 1.2, 1.4), w._m.stone, true)
	WDress._block(w, n, base + Vector3(0, 1.3, -2.6), Vector3(1.8, 0.1, 1.0), w._m.rust, false)
	WDress._block(w, n, _g(w, n, Vector3(-1.8, 0, 0.4)) + Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 0.5), w._m.iron, true)
	WDress._block(w, n, _g(w, n, Vector3(-1.8, 0, 0.4)) + Vector3(0, 0.95, 0), Vector3(1.1, 0.22, 0.45), w._m.iron, false)
	WDress._block(w, n, _g(w, n, Vector3(1.9, 0, -0.6)) + Vector3(0, 0.6, 0), Vector3(1.0, 0.7, 1.8), w._m.cloth, true, Vector3(0.15, 0, 0))
	var glass := WDress.glass(w)
	for k in 6:
		var drip: MeshInstance3D = w.sphere(Vector3.ZERO, rr.randf_range(0.12, 0.3), glass, false, 0.5)
		WDress._own(n, drip)
		drip.position = _g(w, n, Vector3(rr.randf_range(-2.5, 2.5), 0, rr.randf_range(-1.0, 1.5))) + Vector3(0, 0.08, 0)
	WDress.steam(n, base + Vector3(0, 4.8, -4.0), 0.4, 4)
	WDress.scatter(w, n, "basalt", rr, 3, 7.0, 11.0)


## A small low pillbox of grey stone with a gun slit to the sea, sandbags at its door (the Domes' third kind).
static func pillbox(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var con := WDress.concrete(w)
	var base := WDress.ground(w, n, Vector3.ZERO)
	var shell: MeshInstance3D = w.sphere(Vector3.ZERO, 2.6, con, false, 0.6)
	WDress._own(n, shell)
	shell.position = base + Vector3(0, 0.1, 0)
	var hold := WDress._slab(w, n, base + Vector3(0, 0.9, 0), Vector3(3.6, 1.8, 3.6), con, true)
	hold.visible = false
	WDress._block(w, n, base + Vector3(0, 1.1, -2.2), Vector3(1.8, 0.22, 0.4), w._m.cold, false)
	WDress._block(w, n, base + Vector3(0, 0.8, 2.3), Vector3(1.0, 1.6, 0.2), w._m.rust, false, Vector3(0, 0.4, 0))
	WDress._sandbags(w, n, Vector3(0, 0, 3.6), 1.8, 0.2, PI - 0.2, rr)
	WDress.scatter(w, n, "dunes", rr, 3, 6.0, 10.0)


# ------------------------------------------------------------------ the rites

## Where a rare place's rite is done, in the world.
static func rite_pos(r: Dictionary) -> Vector3:
	var off: Vector3 = RITE_AT.get(str(r.kind), Vector3.ZERO)
	return (r.pos as Vector3) + off.rotated(Vector3.UP, float(r.get("yaw", 0.0)))


## A rite done shows: the gardener's lamp lit and the flowers with it, the mirror throwing the sun, a light at the
## mare's neck or in the law-rock's hollow. Drawn on every machine (when the rite is done, or as the world is built).
static func show_done(w, r: Dictionary) -> void:
	var at := rite_pos(r)
	var l := OmniLight3D.new()
	l.omni_range = 7.0
	l.light_energy = 1.4
	match str(r.kind):
		"glassgarden":
			l.light_color = Color(0.75, 0.88, 1.0)
			at += Vector3(0, 2.3, 0)
			if bloom_m != null:
				bloom_m.emission = Color(0.7, 0.85, 1.0)
				bloom_m.emission_energy_multiplier = 2.5
		"mirrortower":
			l.light_color = Color(1.0, 0.8, 0.45)
			l.omni_range = 10.0
			at = (r.pos as Vector3) + Vector3(0, 9.0, 0)
			# The thrown sun: a long thin beam toward the Hanging Town
			var beam := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.25
			cm.bottom_radius = 0.6
			cm.height = 60.0
			beam.mesh = cm
			var bm := StandardMaterial3D.new()
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.albedo_color = Color(1.0, 0.85, 0.5, 0.18)
			beam.material_override = bm
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.add_child(beam)
			var town: Vector3 = w.gpos(WPlaces.spos("hanging"))
			var dir := Vector3(town.x - at.x, 0, town.z - at.z).normalized()
			if dir == Vector3.ZERO:
				dir = Vector3.FORWARD
			beam.global_position = at + dir * 30.0 + Vector3(0, 2.0, 0)
			beam.look_at(at + dir * 60.0 + Vector3(0, 4.0, 0), Vector3.UP)
			beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			beam.visibility_range_end = 900.0
		"stoneherd":
			l.light_color = Color(1.0, 0.85, 0.6)
			at += Vector3(0, 1.6, 0)
		"lampgrave", "hollowoak":
			l.light_color = Color(1.0, 0.78, 0.45)
			at += Vector3(0, 1.4, 0)
		"causeway":
			l.light_color = Color(0.95, 0.95, 0.9)
			at += Vector3(0, 1.0, 0)
		_:
			l.light_color = Color(0.85, 0.9, 1.0)
			at += Vector3(0, 0.6, 0)
	w.add_child(l)
	l.global_position = at


## Wendel's Shed: salt-block walls and ship's planks, the door off, a bench with the half-built iron horse inside
## (its frame, one wheel, the engine block), and behind it a cairn of salt blocks with a filled lamp on top.
static func _wendel_shed(w, n: Node3D, rr: RandomNumberGenerator) -> void:
	var salt: Material = w._m.salt
	var plank: Material = w._m.darkwood
	var iron: Material = w._m.iron
	var floor_y := _g(w, n, Vector3.ZERO).y
	# Walls of cut salt, three sides and the front half open where the door hung
	for k in 5:
		WDress._block(w, n, Vector3(-3.0 + k * 1.5, floor_y + 1.1, -3.0), Vector3(1.45, 2.2, 0.5), salt, true)
	for side in [-1, 1]:
		for k in 4:
			WDress._block(w, n, Vector3(side * 3.4, floor_y + 1.1, -2.2 + k * 1.5), Vector3(0.5, 2.2, 1.45), salt, true)
	for x in [-2.7, -1.2, 2.2]:
		WDress._block(w, n, Vector3(x, floor_y + 1.1, 3.0), Vector3(1.4, 2.2, 0.5), salt, true)
	# The plank roof, sagging, two planks fallen in
	for k in 7:
		WDress._block(w, n, Vector3(0, floor_y + 2.35 - (0.18 if k == 3 else 0.0), -2.7 + k * 0.95), Vector3(7.4, 0.12, 0.85), plank, false, Vector3(0.06 if k == 3 else 0.0, 0, 0.04))
	WDress._block(w, n, Vector3(0.8, floor_y + 0.6, 1.4), Vector3(0.18, 0.12, 3.0), plank, false, Vector3(0.5, 0.3, 0))
	# The door, off its hinges, on the salt outside
	WDress._block(w, n, Vector3(0.6, floor_y + 0.06, 4.6), Vector3(1.2, 0.1, 2.1), plank, false, Vector3(0, 0.4, 0))
	# The bench along the back wall, and the engine block bolted to it
	WDress._block(w, n, Vector3(-1.2, floor_y + 0.45, -2.3), Vector3(3.2, 0.9, 0.9), plank, true)
	WDress._block(w, n, Vector3(-1.4, floor_y + 1.12, -2.3), Vector3(0.7, 0.45, 0.55), iron, false)
	for k in 4:
		WDress._block(w, n, Vector3(-1.4, floor_y + 1.4 + k * 0.07, -2.3), Vector3(0.78, 0.03, 0.62), iron, false)
	# The half-built frame on blocks, its one wheel on, the other rim leaning on the wall
	var frame := Node3D.new()
	WDress._own(n, frame)
	frame.position = Vector3(1.0, floor_y, -0.2)
	frame.rotation.y = 0.35
	WHorse.draw_frame(w, frame, ["frame", "front"])
	WDress._block(w, n, Vector3(1.3, floor_y + 0.2, 0.6), Vector3(0.4, 0.4, 0.4), salt, false)
	var rim := Node3D.new()
	WDress._own(n, rim)
	rim.position = Vector3(2.85, floor_y + 0.58, 1.6)
	rim.rotation = Vector3(0, 0, 0.25)
	WHorse.draw_wheel(w, rim, 0.55)
	# The cairn behind, salt blocks stacked, and its lamp on top: someone still fills it
	for k in 9:
		var row := 0 if k < 5 else (1 if k < 8 else 2)
		var x := -1.0 + (k if row == 0 else (k - 5 if row == 1 else 0)) * 0.5 + row * 0.25
		WDress._block(w, n, Vector3(x, floor_y + 0.22 + row * 0.42, -5.6), Vector3(0.46, 0.4, 0.9 - row * 0.2), salt, row == 0)
	WDress.kp(n, "grave", "lantern-candle", Vector3(0.0, floor_y + 1.35, -5.6), 0.0, 1.1)
	for k in 5:
		var a := rr.randf() * TAU
		WDress._block(w, n, _g(w, n, Vector3(cos(a), 0, sin(a)) * rr.randf_range(6.5, 9.0)) + Vector3(0, 0.1, 0), Vector3(rr.randf_range(0.8, 1.6), 0.2, rr.randf_range(0.8, 1.6)), salt, false, Vector3(0, rr.randf() * TAU, 0))
