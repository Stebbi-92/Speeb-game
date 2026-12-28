class_name WTownRoads
extends RefCounted
## The roads about each town and what they mean: how safe they are (0 to 100) and who kept them, the standing a
## pilgrim earns there and what it buys (titles, beds, prices, stock), the pleas a town sends when its roads
## grow dangerous, its gates, and the militia that walks the roads of a Peaceful town. Moved out of
## world/wasteland.gd as it was (overhaul Phase 2 groundwork): nothing here plays any differently. The
## fellowship's shared calls (_w_safety, _w_safety_all, _w_plea, _w_plea_kept) still arrive at the waste by
## name, and it hands them on here.

var w: Wasteland


func _init(world: Wasteland) -> void:
	w = world


## Each town knows how safe its roads are, from 0 to 100. Foes slain near it, bands put down and raid
## camps broken make it safer; days pass and it slips back, faster while a raid camp stands near. Its
## folk remember who did it: every ten points a pilgrim earns there is one more step of standing (better
## prices, and they greet you warmly). Safe roads bring fewer fights near the town; dangerous ones, more.
const SAFETY_START := 40
const SAFETY_REACH := 500.0   ## paces from a town's heart that count as its roads
const SAFETY_KILL := 1
const SAFETY_ELITE := 3
const SAFETY_BAND := 5
const SAFETY_CAMP := 15
const SAFETY_DECAY := 3       ## a day: roads not kept slip back
const SAFETY_FLED := 6        ## a band left alone digs in
const SAFETY_CAMP_DECAY := 8  ## a day, for each raid camp standing near
const BEACON_HOLD := 700.0    ## a town this near a lit beacon has its roads kept by the fire: they slip only
const SAFETY_HELD_DECAY := 1  ## this much a day (raid camps near still cost it), so a lit land asks fewer pleas
const SAFETY_PLEA := 25       ## under this a town's roads are Dangerous, and it may send a plea


## Pleas (0.38): a town whose roads have gone dangerous sends word, but not every dawn. A town kept by a lit
## beacon does not go dangerous by days alone (only a raid camp standing near takes it under SAFETY_PLEA); a land
## has one plea open at a time, and sends no new one within PLEA_WEEK days of its last (nor any land within PLEA_GAP
## days of the last plea anywhere). Each plea is a small tale
## (PLEA_TALES): what went wrong on the road, at a spot out on its roads (PLEA_OUT): a band rises there when the
## fellowship comes near, and putting it down answers the plea (as does raising the roads to Uneasy any other way).
const PLEA_WEEK := 7
const PLEA_GAP := 3           ## and no plea at all within this many days of the last, anywhere: one at a time
const PLEA_COIN := 12
const PLEA_REP := 2
const PLEA_OUT := 260.0       ## how far out on a town's roads its plea's trouble is
const PLEA_RISE := 140.0      ## its band rises when one of the fellowship comes this near
var _plea_bands := {}         ## host: town -> {foes, slain, away}: a plea's band, risen
const PLEA_TALES := [
	{"ask": "A carter set out from %s two days ago and has not come in. They will not go looking while the roads are like this.",
		"kept": "The carter is found under his own cart, thirsty and furious, and brought home. %s sends what it can spare.", "gift": [["salve", 2]]},
	{"ask": "The well-diggers of %s will not walk out to the far well. The town is drinking the cistern's dregs.",
		"kept": "The diggers go out again at first light, and come back singing. %s fills a skin for you, and a purse.", "gift": [["tea", 3]]},
	{"ask": "Something took two goats from the pens of %s, and a boy who went after them. They found the boy. Not the goats.",
		"kept": "The pens are mended and the boy is out with the goats again, with a stick. %s's herders send you their thanks.", "gift": [["bandage", 4]]},
	{"ask": "The trader who brings %s its salt turned back at the last ridge. Its stores are running low.",
		"kept": "The salt trader comes over the ridge with a full sledge. %s gives you the first measure, and coin.", "gift": [["salt", 20]]},
	{"ask": "A burial party from %s was set on before it could reach the cairns. The dead are still waiting by the road.",
		"kept": "The dead of %s are laid in the cairns at last. The mourners leave something for you at the gate.", "gift": [["cloth", 8]]},
	{"ask": "The night lamps on the road out of %s have been put out, one by one, and nobody will go out to light them.",
		"kept": "The road lamps of %s burn again, all the way to the ridge. The lamp-keeper pays you from her own oil.", "gift": [["oil", 3]]},
	{"ask": "A peddler's girl from %s saw lights in the scrub and ran home. Since then nobody goes past the last field.",
		"kept": "The fields of %s are worked to the edge again. The peddler's girl brings you a bag of rounds she has been saving.", "gift": [["rounds", 30]]},
	{"ask": "The old watch-fire above %s went out, and the folk say the dark has come down to the walls.",
		"kept": "The watch-fire above %s is lit again, and the walls are quiet. Its folk send you away with full pockets.", "gift": [["shells", 8]]},
]
var pleas := {}               ## town -> {day, tale}: the pleas sent and not yet answered (host's, told to all)
var plea_day := {}            ## land -> the day its last plea was sent
const DEED_STEP := 10         ## safety earned for one more step of standing
var safety := {}              ## town -> 0..100
var deeds := {}               ## town -> {name: points not yet counted toward standing}
var gates := {}               ## town -> [{leaf, body, knock}]
var gates_shut := {}          ## town -> true while barred
var _gate_open_t := {}        ## "town:i" -> seconds a gate stands open for a known pilgrim
const SAFETY_WORDS := [[90, "Peaceful"], [60, "Safe"], [25, "Uneasy"], [0, "Dangerous"]]


func safety_of(town: String) -> int:
	return int(safety.get(town, SAFETY_START))


static func safety_word(v: int) -> String:
	for sw in SAFETY_WORDS:
		if v >= int(sw[0]):
			return str(sw[1])
	return "Dangerous"


## The town whose roads this place is on, or "".
func town_near(p: Vector3, reach: float) -> String:
	var best := ""
	var bd := reach
	for k in WPlaces.SETTLEMENTS:
		var d := Vector2(p.x, p.z).distance_to(WPlaces.spos(k))
		if d < bd:
			bd = d
			best = k
	return best


## A deed on a town's roads: safer roads, and the folk remember who.
func _w_safety(town: String, amount: int, who: String) -> void:
	if not WPlaces.SETTLEMENTS.has(town):
		return
	var before := safety_of(town)
	safety[town] = clampi(before + amount, 0, 100)
	if before >= 25 and safety_of(town) < 25:
		w._w_stage("standing")
	if before >= SAFETY_PLEA and safety_of(town) < SAFETY_PLEA and Net.authority():
		_pleas_check()
	if pleas.has(town) and safety_of(town) >= SAFETY_PLEA and Net.authority():
		w.shared("_w_plea_kept", [town, who])
	WBuildStyles.roads_changed(w, town, safety_of(town))   # Safe roads: the town's builders show their way
	if amount <= 0 or who == "":
		return
	var dd: Dictionary = deeds.get(town, {})
	dd[who] = int(dd.get(who, 0)) + amount
	var up := 0
	while int(dd[who]) >= DEED_STEP:
		dd[who] = int(dd[who]) - DEED_STEP
		up += 1
	deeds[town] = dd
	if up > 0:
		var rb := int(w.rep.get(town, 0))
		w.rep[town] = rb + up
		if who == Net.my_name() and not Net.dedicated:
			w.hud.notify("Word reaches %s of what you have done on its roads. Its folk think better of you." % WPlaces.SETTLEMENTS[town].name)
			_honour_check(town, rb)
	if not Net.dedicated and safety_word(before) != safety_word(safety_of(town)) and safety_of(town) > before:
		w.hud.notify("The roads about %s are %s now." % [WPlaces.SETTLEMENTS[town].name, safety_word(safety_of(town)).to_lower()])


## Each dawn the roads slip back a little (less where a lit beacon stands near the town), and more where raid
## camps stand near: keeping a town safe means going out and clearing its roads.
func _safety_dawn() -> void:
	if not Net.authority():
		return   # the host keeps the count, and tells everyone, so a late joiner's towns agree with it
	for k in WPlaces.SETTLEMENTS:
		var held := beacon_keeps(k)
		var drop := SAFETY_HELD_DECAY if held else SAFETY_DECAY
		var camp := false
		if w.events:
			for id in w.events.active:
				var e: Dictionary = w.events.active[id]
				if e.kind == "camp" and Vector2(e.pos.x, e.pos.z).distance_to(WPlaces.spos(k)) < SAFETY_REACH + 100.0:
					drop += SAFETY_CAMP_DECAY
					camp = true
		var s0 := safety_of(k)
		safety[k] = maxi(0, s0 - drop)
		if held and not camp:
			safety[k] = maxi(safety[k], mini(s0, SAFETY_PLEA))   # the fire keeps its roads from going dangerous by days alone
	if Net.online:
		w.shared("_w_safety_all", [safety.duplicate()])
	_pleas_check()


## (Host) Whether a town's land may send a plea now: none open in that land, and none sent within PLEA_WEEK days.
func _plea_land_free(land: String) -> bool:
	if plea_day.has(land) and w.day - int(plea_day[land]) < PLEA_WEEK:
		return false
	for t in pleas:
		if WPlaces.SETTLEMENTS.has(t) and w.land_at(w.gpos(WPlaces.spos(t))) == land:
			return false
	return true


## (Host) The towns come to whose roads have gone dangerous: the worst of each land free to ask sends its plea.
func _pleas_check() -> void:
	if not Net.authority():
		return
	for t in pleas.keys():
		if not WPlaces.SETTLEMENTS.has(t) or safety_of(t) >= SAFETY_PLEA:
			pleas.erase(t)   # kept some other way (a gift of the roads, a save from before)
	var worst := {}
	for k in WPlaces.SETTLEMENTS:
		if not w.visited.has(k) or pleas.has(k) or safety_of(k) >= SAFETY_PLEA:
			continue
		var land := w.land_at(w.gpos(WPlaces.spos(k)))
		if not worst.has(land) or safety_of(k) < safety_of(worst[land]):
			worst[land] = k
	var lands: Array = worst.keys()
	lands.sort_custom(func(a, b): return safety_of(worst[a]) < safety_of(worst[b]))
	for land in lands:
		if not _plea_land_free(land):
			continue
		var last := -99999
		for l in plea_day:
			last = maxi(last, int(plea_day[l]))
		if w.day - last < PLEA_GAP:
			break
		var k: String = worst[land]
		var n := absi(hash([w.world_seed, k, w.day])) % PLEA_TALES.size()
		plea_day[land] = w.day
		var sp := _plea_spot(k)
		w.shared("_w_plea", [k, {"day": w.day, "tale": n, "spot": [sp.x, sp.y]}, plea_day.duplicate()])


## Where a town's trouble is: a spot of dry ground out on its roads, PLEA_OUT from its heart.
func _plea_spot(town: String) -> Vector2:
	var c := WPlaces.spos(town)
	var a0 := float(absi(hash([w.world_seed, town, w.day, "plea"])) % 628) / 100.0
	for k in 16:
		var q := c + Vector2.from_angle(a0 + k * TAU / 16.0) * PLEA_OUT * (1.0 if k < 8 else 0.7)
		if w.terrain and not w.terrain.is_water(q.x, q.y, 6.0) and w.settlement_at(w.gpos(q), Wasteland.TOWN_SAFE) == "":
			return q
	return c + Vector2.from_angle(a0) * PLEA_OUT


## Where a town's plea sends the fellowship: its trouble's spot, or the town (an older save's plea).
func plea_at(town: String) -> Vector3:
	var sp = pleas.get(town, {}).get("spot")
	if sp is Array and sp.size() == 2:
		return w.gpos(Vector2(float(sp[0]), float(sp[1])))
	return w.gpos(WPlaces.spos(town))


## (Host, every ten seconds) A plea's band rises when the fellowship comes near its spot; put down, the plea is
## answered; left alone a while, it goes back into the dark (and rises again when they come back).
func _pleas_tick() -> void:
	if not Net.authority():
		return
	for town in _plea_bands.keys():
		if not pleas.has(town):
			for f in _plea_bands[town].foes:
				if is_instance_valid(f) and f.is_alive():
					f.die(false)
			_plea_bands.erase(town)
	for town in pleas.keys():
		var at := plea_at(town)
		var near := w.targets().any(func(t): return t.global_position.distance_to(at) < PLEA_RISE)
		if not _plea_bands.has(town):
			if not near:
				continue
			var roster: Array = w.forms_at(at)
			var foes: Array = []
			for k in randi_range(4, 6):
				var f = w._spawn_one(roster[randi() % roster.size()], at, 3.0, 14.0, true)
				if f:
					foes.append(f)
			if w.tier_at(at) >= 2:
				var boss = w._spawn_one("elite", at, 2.0, 6.0, true)
				if boss:
					foes.append(boss)
			if foes.is_empty():
				continue   # no room for them just now: next time
			var b := {"foes": foes, "slain": 0, "away": 0.0}
			for f in foes:
				f.tree_exiting.connect(func():
					if f.hp <= 0.0:
						b.slain = int(b.slain) + 1)
			_plea_bands[town] = b
			continue
		var bd: Dictionary = _plea_bands[town]
		var alive := (bd.foes as Array).filter(func(f): return is_instance_valid(f) and f.is_alive())
		if alive.is_empty():
			_plea_bands.erase(town)
			if int(bd.slain) > 0 or (bd.foes as Array).any(func(f): return is_instance_valid(f) and f.hp <= 0.0):
				var who := Net.my_name()
				if Net.online:
					var wd := 1e9
					for id in Net.players:
						var p = w.player.global_position if id == Net.me() and not Net.dedicated else (w.avatars[id].global_position if w.avatars.has(id) and is_instance_valid(w.avatars[id]) else null)
						if p != null and (p as Vector3).distance_to(at) < wd:
							wd = (p as Vector3).distance_to(at)
							who = Net.name_of(id)
				w.shared("_w_safety", [town, maxi(SAFETY_BAND, SAFETY_PLEA + 5 - safety_of(town)), who])
			continue
		bd.away = 0.0 if near or w.targets().any(func(t): return t.global_position.distance_to(at) < 400.0) else float(bd.away) + 10.0
		if float(bd.away) >= 120.0:
			for f in alive:
				f.die(false)
			_plea_bands.erase(town)


## A town's plea sent: told to all, and a banner with what has gone wrong there.
func _w_plea(town: String, d: Dictionary, pd: Dictionary) -> void:
	if not WPlaces.SETTLEMENTS.has(town):
		return
	pleas[town] = d
	plea_day = pd.duplicate()
	w._w_stage("standing")
	if not Net.dedicated:
		w.hud.alert_banner("A plea from %s" % WPlaces.SETTLEMENTS[town].name, plea_ask(town) + " Its gates are barred at night now, and its traders ask more.")


## What a town's open plea says, or "".
func plea_ask(town: String) -> String:
	if not pleas.has(town) or not WPlaces.SETTLEMENTS.has(town):
		return ""
	var t: Dictionary = PLEA_TALES[clampi(int(pleas[town].get("tale", 0)), 0, PLEA_TALES.size() - 1)]
	return str(t.ask) % WPlaces.SETTLEMENTS[town].name


## A plea answered: the town's roads Uneasy again. Its folk's thanks, coin and the tale's gift to each pilgrim,
## and standing.
func _w_plea_kept(town: String, who: String) -> void:
	if not pleas.has(town) or not WPlaces.SETTLEMENTS.has(town):
		return
	var t: Dictionary = PLEA_TALES[clampi(int(pleas[town].get("tale", 0)), 0, PLEA_TALES.size() - 1)]
	pleas.erase(town)
	var before := int(w.rep.get(town, 0))
	w.rep[town] = before + PLEA_REP
	if Net.dedicated:
		return
	w.give([["coin", PLEA_COIN]] + (t.gift as Array).duplicate(true))
	w.hud.alert_banner("%s's plea is answered" % WPlaces.SETTLEMENTS[town].name, str(t.kept) % WPlaces.SETTLEMENTS[town].name)
	_honour_check(town, before)


## Whether a lit beacon stands near enough to a town to keep its roads (they slip back more slowly).
func beacon_keeps(town: String) -> bool:
	if not WPlaces.SETTLEMENTS.has(town):
		return false
	for i in w.lit:
		if WPlaces.spos(town).distance_to(WPlaces.bpos(int(i))) < BEACON_HOLD:
			return true
	return false


func _w_safety_all(d: Dictionary) -> void:
	if not Net.authority():
		safety = d.duplicate()

# ---- what safe and dangerous roads mean

const DANGER_PRICE := 1.25    ## at Dangerous, traders ask more
const HONOUR_FRIEND := 5      ## standing for a title, and a free bed at the inn
const HONOUR_BED := 5
const HONOUR_GIFT := 8        ## standing for the town's gift, once
const HONOUR_WARDEN := 12
const BOUNTY_COIN := 6
const BOUNTY_REP := 2


## What a town calls one who has done well by it, or "".
func honour_title(k: String) -> String:
	var st := int(w.rep.get(k, 0))
	if not WPlaces.SETTLEMENTS.has(k):
		return ""
	if st >= HONOUR_WARDEN:
		return "Warden of %s" % WPlaces.SETTLEMENTS[k].name
	if st >= HONOUR_FRIEND:
		return "Friend of %s" % WPlaces.SETTLEMENTS[k].name
	return ""


## Said when standing in a town crosses a step of honour; the gift is given once.
func _honour_check(k: String, before: int) -> void:
	var st := int(w.rep.get(k, 0))
	if Net.dedicated or st <= before:
		return
	var nm: String = WPlaces.SETTLEMENTS[k].name
	if before < HONOUR_FRIEND and st >= HONOUR_FRIEND:
		w.hud.title_card("Friend of %s" % nm, "Its inn's beds are yours, free")
	if before < HONOUR_GIFT and st >= HONOUR_GIFT and not w.flags.has("honour_gift_" + k):
		w.flags["honour_gift_" + k] = true
		w.shared("_w_flag", ["honour_gift_" + k])   # the whole fellowship's world keeps that it was given
		w.give([["fittings_rare", 1], ["coin", 10]])
		w.hud.notify("The folk of %s send you a gift for what you have done for them: a rare fitting and ten coin." % nm)
	if before < HONOUR_WARDEN and st >= HONOUR_WARDEN:
		w.hud.title_card("Warden of %s" % nm, "Its roads are yours to keep")


## Traders at a town with safe roads have more to sell: things that come only by road from far off.
const SAFE_STOCK := {
	"trader": ["salve", "fittings_fine"], "smith": ["tempered", "clockwork", "fittings_rare"],
	"quartermaster": ["rockets", "fittings_fine"], "healer": ["elixir"], "oilwright": ["tar"],
}


func stock_at(role: String, k: String) -> Array:
	var out: Array = Items.STOCK.get(role, []).duplicate()
	if role == "trader" and w.smokeways:
		out.append_array(w.smokeways.stocked_at(k))   # pilgrims' own brands, where they have been sold
	# A far town's smith (or, with none, its trader) keeps the land's gun-book (see WArms.FAR_PARTS)
	var shore := str(WPlaces.SETTLEMENTS.get(k, {}).get("shore", ""))
	if shore != "" and WArms.FAR_PARTS.has(shore) and (role == "smith" or (role == "trader" and not _town_has_role(k, "smith"))):
		out.append("book_fit_" + shore)
	if WPlaces.SETTLEMENTS.has(k) and safety_of(k) >= 60:
		for id in SAFE_STOCK.get(role, []):
			if Items.DB.has(id) and not id in out:
				out.append(id)
	return out


func _town_has_role(k: String, role: String) -> bool:
	for pk in WPlaces.PEOPLE:
		if str(WPlaces.PEOPLE[pk].get("at", "")) == k and str(WPlaces.PEOPLE[pk].get("role", "")) == role:
			return true
	return false


## What a town's traders ask, against the usual, by how safe its roads are.
func price_mult_at(k: String) -> float:
	return (DANGER_PRICE if WPlaces.SETTLEMENTS.has(k) and safety_of(k) < 25 else 1.0) * (Wasteland.FEAST_PRICE if k == w.feast_town(w.day) else 1.0) * far_friend_mult(k)


## What a renown reward brings at once, beyond what WSkills keeps: the mantle is given into the pack.
func renown_taken(r: String) -> void:
	match r:
		"mantle":
			w.give([["far_mantle", 1]])
			w.hud.notify("A rider brings a bundle from Hearthholm: the Far-Walker's Mantle, sewn for you.")
		"title":
			w.hud.notify("In the far towns they call you %s now." % WSkills.TITLE)
		"far_friend":
			w.hud.notify("The far towns' traders know your name. They sell to you a fifth cheaper.")
		"hearth_right":
			w.hud.notify("Hearth-right: in any far town you sleep as at an inn.")
		"hearthstone":
			w.hud.notify("A rider brings a flat grey stone from Sigrun's hearth, warm still. Set by your fire, it makes the base a keeper's.")
		"cat_torc":
			w.hud.notify("The riders of Stillwater send a torc of grey horn for your cat. It holds its head higher, and runs further.")
		"far_trophy":
			w.hud.notify("A far trophy comes for your hall: a ship's lamp from Lens Camp, a bell from Hearthholm, a mirror from the Reach. One more place, and the hall's powers reach you more strongly.")
		"gift":
			w.give([["coin", 6], ["fittings_storied", 1]])
			w.hud.notify("The towns that know your name send what they can spare.")


## A friend of the far towns (a renown reward) buys a fifth cheaper in them.
const FAR_FRIEND := 0.8


func far_friend_mult(k: String) -> float:
	return FAR_FRIEND if w.skills and w.skills.has_reward("far_friend") and far_town(k) else 1.0


## Whether a town stands in the far lands (the Far Shores, Lens Camp, Hatch Post).
func far_town(k: String) -> bool:
	return str(WPlaces.SETTLEMENTS.get(k, {}).get("shore", "")) != ""

# ---- militia: at Peaceful, the town's watch walks its roads and shoots what comes near

const MILITIA_AT := 90
const MILITIA_N := 2
const MILITIA_SHOT := 16.0
const MILITIA_RANGE := 35.0
var militia: Array = []       ## everyone: {town, node, t}


func _militia_tick(delta: float) -> void:
	for m in militia.duplicate():
		if not is_instance_valid(m.node) or safety_of(m.town) < MILITIA_AT - 10:
			if is_instance_valid(m.node):
				m.node.queue_free()
			militia.erase(m)
	for k in WPlaces.SETTLEMENTS:
		if safety_of(k) < MILITIA_AT:
			continue
		var have := militia.filter(func(m): return m.town == k).size()
		for slot in range(have, MILITIA_N):
			_militia_add(k, slot)
	# The host's watch shoots
	_militia_shoot(delta)


func _militia_add(k: String, have: int) -> void:
	var a := float(hash(k + str(have))) / 1000.0
	var at := w.gpos(WPlaces.spos(k) + Vector2(cos(a), sin(a)) * 140.0)
	var f := WTownsfolk.new().setup(w, at, 40.0, hash(k) + have)
	f.lines = ["The watch of %s. The roads are safe while we walk them." % WPlaces.SETTLEMENTS[k].name, "We shoot what comes near. Mind you don't."]
	w.add_child(f)
	f.global_position = at
	militia.append({"town": k, "node": f, "t": 0.0})


func _militia_shoot(delta: float) -> void:
	if not Net.authority():
		return
	for m in militia:
		m.t = float(m.t) - delta
		if float(m.t) > 0.0 or not is_instance_valid(m.node):
			continue
		m.t = 1.3
		var mp: Vector3 = m.node.global_position + Vector3(0, 1.5, 0)
		for e in w.enemies:
			if is_instance_valid(e) and e.is_alive() and not e.puppet and e.global_position.distance_to(mp) < MILITIA_RANGE:
				var was := [LesserSpeeb.harm_kind, LesserSpeeb.harm_head]
				LesserSpeeb.harm_kind = "bullet"
				LesserSpeeb.harm_head = false
				e.hurt(MILITIA_SHOT * LesserSpeeb.HP_K, (e.global_position - mp).normalized())
				LesserSpeeb.harm_kind = was[0]
				LesserSpeeb.harm_head = was[1]
				w.folk_shot("pistol9", mp, e.global_position + Vector3(0, 1.0, 0), "pistol9", Arms.shot_db("pistol9") + Arms.FOE_DB)   # the watch's 9 mm
				break
