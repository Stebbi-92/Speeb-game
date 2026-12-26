class_name WHeaps
extends RefCounted
## The plate grind's named places (review 3). Old Hal says what to make; these say where. One old ruin of the Salt
## Flats (a camp or a wreck, the nearest the Kiln) keeps a heap of salt crystal, and one of the Basalt Heights (a
## tower) a heap of obsidian. Each is kept by a guard of its land that rises the first time anyone comes near, and its
## chest gives the heap once, to the one who opens it (flag heap_<key>). No new places: the ruins are the world's own,
## picked by no dice, so an older world gets them too. Hal's tales name them ({heap_<key>} in their words).

const HEAPS := {
	"salt": {"land": "salt", "kinds": ["camp", "wreck"], "item": "salt_crystal", "n": 6, "extra": [["scrap", 6]],
		"title": "The salt heap", "where": "the Salt Flats",
		"guard": ["saltbone", "saltbone", "saltrifle", "vigil"],
		"wake": "Salt-crusted dead climb out of the heap. They have kept it a long time.",
		"found": "Salt crystal from the pans, heaped and left. Enough for a Salt-crust Plate.",
		"goal": "Salt crystal lies heaped here. Something keeps it."},
	"obsidian": {"land": "basalt", "kinds": ["tower"], "item": "obsidian", "n": 8, "extra": [["tempered", 1]],
		"title": "The black-glass heap", "where": "the Basalt Heights",
		"guard": ["idol", "idol", "wisp", "brute"],
		"wake": "The stones of the heap shift. Things climb out where the glass was stacked.",
		"found": "Black glass, knapped and stacked by someone who never came back for it. Enough for Obsidian Plate.",
		"goal": "Black glass lies heaped here. Something keeps it."},
}

## A squatter given a meal tells of a salvage heap in the nearest other ruin: scrap, once, to whoever opens its
## chest first. Told and taken are world flags (salvtip_<ruin>, salvage_<ruin>), so the fellowship shares them.
const SALVAGE := [8, 12]
static var salvage_found := 0   ## (for the tests)

var w
var at := {}   ## key -> the ruin's id


func _init(world) -> void:
	w = world


## Each heap's ruin: of the near waste's nameless ruins in its land, one of its kinds nearest the Kiln (else any kind).
func plan() -> void:
	at.clear()
	var kiln: Vector2 = WPlaces.spos("kiln")
	for key in HEAPS:
		var hd: Dictionary = HEAPS[key]
		var best = null
		var bd := INF
		for pass_i in 2:
			for r in w.ruins:
				if str(r.get("far", "")) != "" or r.has("rare") or r.has("isle") or r.kind == "keep" or WPlaces.NAMED_RUINS.has(r.id):
					continue
				if pass_i == 0 and not str(r.kind) in hd.kinds:
					continue
				if w.terrain.biome_name(r.pos.x, r.pos.z) != str(hd.land) or at.values().has(r.id):
					continue
				var d: float = Vector2(r.pos.x, r.pos.z).distance_to(kiln)
				if d < bd:
					bd = d
					best = r
			if best != null:
				break
		if best != null:
			at[key] = str(best.id)
			WPlaces.ruin_at["heap_" + key] = Vector2(best.pos.x, best.pos.z)


func ruin(key: String) -> Dictionary:
	if not at.has(key):
		return {}
	for r in w.ruins:
		if r.id == at[key]:
			return r
	return {}


func taken(key: String) -> bool:
	return w.flags.has("heap_" + key)


func key_of(ruin_id: String) -> String:
	for key in at:
		if at[key] == ruin_id:
			return key
	return ""


## The words of a tale with its heaps named: {heap_salt} -> "the Bitter Pan, north-east of the Kiln".
func fill(v):
	if v is String:
		var s: String = v
		for key in HEAPS:
			var tag := "{heap_%s}" % key
			if tag in s:
				var r := ruin(key)
				s = s.replace(tag, ("%s, <dir:R:heap_%s:kiln> of the Kiln" % [r.name, key]) if not r.is_empty() else str(HEAPS[key].where))
		return s
	if v is Array:
		return (v as Array).map(func(x): return fill(x))
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = fill(v[k])
		return out
	return v


## (host, _day_watch) A heap's ruin, first come near: its own guard rises instead of the usual. True if it did.
func guard(r: Dictionary, n: int) -> bool:
	var key := key_of(str(r.id))
	if key == "" or taken(key):
		return false
	var gd: Array = HEAPS[key].guard
	var woke := 0
	for k in n + 2:
		if w._spawn_near(gd[k % gd.size()], r.pos, 4.0, 11.0, true):
			woke += 1
	if woke > 0:
		w.shared("_w_note", [str(HEAPS[key].wake)])
	return true


## (host, _rq_open) The heap's chest, the first time: the heap goes in, and the opener is told.
func on_open(by: int, crate_id: String) -> void:
	if not crate_id.ends_with("_0") or not w.containers.has(crate_id):
		return
	var key := key_of(crate_id.trim_suffix("_0"))
	if key == "" or taken(key):
		return
	var hd: Dictionary = HEAPS[key]
	var bag := Inventory.new(14)
	bag.from_data(w.containers[crate_id])
	var over: Array = []   # a chest stuffed full: what will not go in goes to the opener, never lost
	for it in [[str(hd.item), int(hd.n)]] + hd.extra:
		var left: int = bag.add(str(it[0]), int(it[1]))
		if left > 0:
			over.append([str(it[0]), left])
	w.containers[crate_id] = bag.to_data()
	if not over.is_empty():
		Net.call_peer(by, "_w_give", [over])
	w.shared("_w_flag", ["heap_" + key])
	Net.call_peer(by, "_w_heap_found", [key])


## (host) A fed squatter's tip: the ruin is marked for all, and the one who fed them hears where.
func tip(by: int, r: Dictionary, from: Vector3) -> void:
	var rid := str(r.id)
	if w.flags.has("salvage_" + rid):
		return
	if not w.flags.has("salvtip_" + rid):
		w.shared("_w_flag", ["salvtip_" + rid])
	var where := WPlaces.dir_word(Vector2(from.x, from.z), Vector2(r.pos.x, r.pos.z))
	Net.call_peer(by, "_w_note", ["'And there is a heap of salvage at %s, %s of here. Nobody has had the nerve.'\nIt is marked on your way." % [str(r.name), where]])


## (host, _rq_open) A tipped ruin's chest, the first time: the salvage goes in.
func salvage_open(by: int, crate_id: String) -> void:
	if not crate_id.ends_with("_0") or not w.containers.has(crate_id):
		return
	var rid := crate_id.trim_suffix("_0")
	if not w.flags.has("salvtip_" + rid) or w.flags.has("salvage_" + rid):
		return
	var bag := Inventory.new(14)
	bag.from_data(w.containers[crate_id])
	var left: int = bag.add("scrap", randi_range(SALVAGE[0], SALVAGE[1]))
	w.containers[crate_id] = bag.to_data()
	if left > 0:
		Net.call_peer(by, "_w_give", [[["scrap", left]]])
	salvage_found += 1
	w.shared("_w_flag", ["salvage_" + rid])
	Net.call_peer(by, "_w_note", ["The squatter's salvage: scrap, sorted and bundled, as they said."])


## The tipped salvage still lying (ruin ids).
func salvage_open_tips() -> Array:
	var out: Array = []
	for f in w.flags:
		var fs := str(f)
		if fs.begins_with("salvtip_") and not w.flags.has("salvage_" + fs.trim_prefix("salvtip_")):
			out.append(fs.trim_prefix("salvtip_"))
	return out


## (the finder) A milestone: a card, the word, a little experience, the play log.
func found(key: String) -> void:
	if not HEAPS.has(key) or Net.dedicated:
		return
	var hd: Dictionary = HEAPS[key]
	w.hud.title_card(str(hd.title), "Found")
	w.hud.notify(str(hd.found))
	w.award("ruin", 2.0)
	WPlaylog.note("Found %s" % str(hd.title).to_lower())


## Whether a heap is wanted now: the salt while Hal's second measure is open (or a settler asks of the salt camp),
## the black glass once it is done.
func wanted_now(key: String) -> bool:
	if taken(key) or not at.has(key):
		return false
	var q: Dictionary = w.quests.quests
	match key:
		"salt":
			return str(q.get("story_smith2", {}).get("state", "")) == "active" or (w.settlers != null and w.settlers.has_method("favour_open") and w.settlers.favour_open("salter"))
		"obsidian":
			return w.flags.has("done_smith2")
	return false


## For What Now: the nearest heap wanted now.
func goal(me: Vector3) -> Dictionary:
	var out := {}
	var nd := INF
	for rid in salvage_open_tips():
		for r in w.ruins:
			if str(r.id) == rid:
				var sp: Vector3 = w.gpos(Vector2(r.pos.x, r.pos.z))
				if sp.distance_to(me) < nd:
					nd = sp.distance_to(me)
					out = {"kind": "near", "title": "Salvage (%s)" % str(r.name), "text": "A squatter told of a heap of salvage here.", "at": sp}
	for key in HEAPS:
		if not wanted_now(key):
			continue
		var r := ruin(key)
		if r.is_empty():
			continue
		var p: Vector3 = w.gpos(Vector2(r.pos.x, r.pos.z))
		if p.distance_to(me) < nd:
			nd = p.distance_to(me)
			out = {"kind": "near", "title": "%s (%s)" % [str(HEAPS[key].title), str(r.name)], "text": str(HEAPS[key].goal), "at": p}
	return out
